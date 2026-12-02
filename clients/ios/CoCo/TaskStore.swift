import Foundation
import Observation

@MainActor @Observable
final class TaskStore {
    private struct SavedState: Codable {
        var draft = ""
        var tasks: [TaskRecord] = []
        var conversations: [Conversation]?
        var selectedChatID: UUID?
    }

    private(set) var tasks: [TaskRecord] = []
    private(set) var conversations: [Conversation] = []
    private(set) var selectedChatID: UUID
    var errorMessage: String?
    private let preparationInterval: TimeInterval
    private let fileURL: URL
    private var storageReadable = true

    init() {
        let initial = Conversation()
        conversations = [initial]
        selectedChatID = initial.id
        let directory = URL.applicationSupportDirectory.appending(path: "CoCo", directoryHint: .isDirectory)
        let testing = ProcessInfo.processInfo.arguments.contains("--ui-testing")
        preparationInterval = testing && ProcessInfo.processInfo.arguments.contains("--motion-preview") ? 120 : 1
        fileURL = directory.appending(path: testing ? "ui-tests.json" : "tasks.json")
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            if testing && ProcessInfo.processInfo.arguments.contains("--reset"), FileManager.default.fileExists(atPath: fileURL.path) {
                try FileManager.default.removeItem(at: fileURL)
            }
            if FileManager.default.fileExists(atPath: fileURL.path) {
                let saved = try JSONDecoder().decode(SavedState.self, from: Data(contentsOf: fileURL))
                tasks = saved.tasks
                if let chats = saved.conversations, !chats.isEmpty {
                    conversations = chats
                    selectedChatID = chats.first(where: { $0.id == saved.selectedChatID })?.id ?? chats[0].id
                } else {
                    // Preserve task identities when opening the earlier task-only build.
                    conversations = saved.tasks.map { task in
                        var chat = Conversation()
                        chat.title = task.title
                        chat.createdAt = task.createdAt
                        chat.updatedAt = task.createdAt
                        chat.messages = [ChatMessage(id: UUID(), role: .user, text: task.instruction, createdAt: task.createdAt),
                                         ChatMessage(id: UUID(), role: .assistant, text: "Your saved demo task.", createdAt: task.createdAt, taskID: task.id)]
                        return chat
                    }
                    if !saved.draft.isEmpty || conversations.isEmpty {
                        var chat = Conversation()
                        chat.draft = saved.draft
                        conversations.insert(chat, at: 0)
                    }
                    selectedChatID = conversations[0].id
                }
            }
            if testing && ProcessInfo.processInfo.arguments.contains("--sample") { useSample() }
            // The native capture fixture extends only the existing local Demo, not normal app latency.
            if testing && ProcessInfo.processInfo.arguments.contains("--motion-preview") && currentChat.isEmpty {
                useSample()
                submit()
            }
        } catch {
            storageReadable = false
            errorMessage = "Saved chats could not be opened. Your saved file has been retained."
        }
    }

    var currentChat: Conversation { conversations.first(where: { $0.id == selectedChatID }) ?? conversations[0] }
    var draft: String {
        get { currentChat.draft }
        set {
            guard let index = conversations.firstIndex(where: { $0.id == selectedChatID }) else { return }
            conversations[index].draft = newValue
        }
    }
    var activeTask: TaskRecord? { tasks.first { $0.status != .cancelled } }
    var currentTask: TaskRecord? { tasks.first { currentChat.taskIDs.contains($0.id) && $0.status != .cancelled } }
    var canSend: Bool { !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !currentChat.attachments.isEmpty }

    func saveDraft() { _ = commit(chats: conversations, tasks: tasks, selected: selectedChatID) }
    func useSample() { draft = TaskRecord.sampleInstruction; saveDraft() }

    func newChat() {
        if currentChat.isEmpty { return }
        let chat = conversations.first(where: \.isEmpty) ?? Conversation()
        let updated = conversations.contains(where: { $0.id == chat.id }) ? conversations : [chat] + conversations
        _ = commit(chats: updated, tasks: tasks, selected: chat.id)
    }

    func selectChat(_ id: UUID) {
        guard conversations.contains(where: { $0.id == id }) else { return }
        _ = commit(chats: conversations, tasks: tasks, selected: id)
    }

    func renameChat(_ title: String) {
        let value = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty, let index = conversations.firstIndex(where: { $0.id == selectedChatID }) else { return }
        var updated = conversations
        updated[index].title = String(value.prefix(100))
        _ = commit(chats: updated, tasks: tasks, selected: selectedChatID)
    }

    func togglePin() {
        guard let index = conversations.firstIndex(where: { $0.id == selectedChatID }) else { return }
        var updated = conversations
        updated[index].isPinned.toggle()
        _ = commit(chats: updated, tasks: tasks, selected: selectedChatID)
    }

    func deleteChat() {
        guard currentTask == nil else {
            errorMessage = "Cancel this chat’s demo task before deleting the chat."
            return
        }
        let removed = currentChat
        var updated = conversations.filter { $0.id != selectedChatID }
        if updated.isEmpty { updated = [Conversation()] }
        guard commit(chats: updated, tasks: tasks.filter { !removed.taskIDs.contains($0.id) }, selected: updated[0].id) else { return }
        for file in removed.attachments + removed.messages.flatMap(\.attachments) { removeFile(file) }
    }

    func addAttachment(_ file: ChatAttachment, to chatID: UUID) {
        guard let index = conversations.firstIndex(where: { $0.id == chatID }) else { removeFile(file); return }
        guard conversations[index].attachments.count < 4 else {
            removeFile(file)
            errorMessage = "You can attach up to 4 files to a message."
            return
        }
        var updated = conversations
        updated[index].attachments.append(file)
        if !commit(chats: updated, tasks: tasks, selected: selectedChatID) { removeFile(file) }
    }

    func removeAttachment(_ file: ChatAttachment) {
        guard let index = conversations.firstIndex(where: { $0.id == selectedChatID }) else { return }
        var updated = conversations
        updated[index].attachments.removeAll { $0.id == file.id }
        if commit(chats: updated, tasks: tasks, selected: selectedChatID) { removeFile(file) }
    }

    func submit() {
        guard canSend, let index = conversations.firstIndex(where: { $0.id == selectedChatID }) else { return }
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        var updated = conversations
        var records = tasks
        var chat = updated[index]
        chat.messages.append(ChatMessage(id: UUID(), role: .user, text: text, createdAt: .now, attachments: chat.attachments))
        let reply: ChatMessage
        if text == TaskRecord.sampleInstruction {
            if let activeTask {
                reply = ChatMessage(id: UUID(), role: .assistant, text: "A pickup demo is already open. Find it in Tasks in the sidebar; cancel it before starting another.", createdAt: .now)
                if chat.taskIDs.contains(activeTask.id) {
                    // The existing task card remains the sole source of task state.
                    chat.updatedAt = .now
                }
            } else {
                let record = TaskRecord(id: UUID(), instruction: text, createdAt: .now, status: .processing, revision: 1, approvalID: UUID())
                records.insert(record, at: 0)
                reply = ChatMessage(id: UUID(), role: .assistant, text: "Here’s the pickup plan. Review the demo order to continue.", createdAt: .now, taskID: record.id)
                if chat.messages.count == 1 && chat.title == "New chat" { chat.title = record.title }
            }
        } else {
            reply = ChatMessage(id: UUID(), role: .assistant,
                                text: "Saved on this iPhone. AI replies and file analysis aren’t connected in this demo.", createdAt: .now)
        }
        if chat.title == "New chat" { chat.title = text.isEmpty ? "Attachments" : String(text.prefix(48)) }
        chat.messages.append(reply)
        chat.draft = ""
        chat.attachments = []
        chat.updatedAt = .now
        updated[index] = chat
        _ = commit(chats: updated, tasks: records, selected: selectedChatID)
    }

    func finishPreparation(id: UUID) async {
        guard let task = tasks.first(where: { $0.id == id }), task.status == .processing else { return }
        let remaining = max(0, preparationInterval - Date.now.timeIntervalSince(task.createdAt))
        do { try await Task.sleep(for: .seconds(remaining)) } catch { return }
        refresh()
    }

    func refresh() {
        var updated = tasks
        for index in updated.indices where updated[index].status == .processing {
            if Date.now.timeIntervalSince(updated[index].createdAt) >= preparationInterval {
                updated[index].status = .awaitingApproval
                updated[index].revision += 1
            }
        }
        guard updated != tasks else { return }
        _ = commit(chats: conversations, tasks: updated, selected: selectedChatID)
    }

    func approve(id: UUID, approvalID: UUID, revision: Int) {
        guard let index = tasks.firstIndex(where: { $0.id == id }) else { return }
        guard tasks[index].status == .awaitingApproval, tasks[index].approvalID == approvalID, tasks[index].revision == revision else {
            errorMessage = "This task changed. Review its latest details."
            return
        }
        var updated = tasks
        updated[index].status = .awaitingMerchant
        updated[index].confirmedAt = .now
        updated[index].revision += 1
        _ = commit(chats: conversations, tasks: updated, selected: selectedChatID)
    }

    func cancel(id: UUID) {
        guard let index = tasks.firstIndex(where: { $0.id == id }), tasks[index].status != .cancelled else { return }
        var updated = tasks
        updated[index].status = .cancelled
        updated[index].revision += 1
        _ = commit(chats: conversations, tasks: updated, selected: selectedChatID)
    }

    private func commit(chats: [Conversation], tasks records: [TaskRecord], selected: UUID) -> Bool {
        guard storageReadable else {
            errorMessage = "Saved chats are unavailable. Reopen CoCo to try again."
            return false
        }
        do {
            let saved = SavedState(tasks: records, conversations: chats, selectedChatID: selected)
            try JSONEncoder().encode(saved).write(to: fileURL, options: [.atomic, .completeFileProtectionUnlessOpen])
            conversations = chats
            tasks = records
            selectedChatID = selected
            return true
        } catch {
            errorMessage = "Your changes could not be saved. Check available storage and try again."
            return false
        }
    }

    private func removeFile(_ file: ChatAttachment) {
        // New attachments keep their display name inside a UUID folder; older flat files still work.
        let target = file.storedName.hasPrefix(file.id.uuidString + "/") ? file.url.deletingLastPathComponent() : file.url
        do { try FileManager.default.removeItem(at: target) }
        catch { errorMessage = "The chat was updated, but a local attachment could not be removed." }
    }
}
