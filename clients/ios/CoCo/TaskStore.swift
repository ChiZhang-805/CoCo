import Foundation
import Observation

@MainActor @Observable
final class TaskStore {
    private struct SavedState: Codable {
        var draft = ""
        var tasks: [TaskRecord] = []
        var conversations: [Conversation]?
        var selectedChatID: UUID?
        var projects: [ChatProject]?
        var prompts: [SavedPrompt]?
        var followUps: [FollowUp]?
    }

    private(set) var tasks: [TaskRecord] = []
    private(set) var conversations: [Conversation] = []
    private(set) var selectedChatID: UUID
    private(set) var projects: [ChatProject] = []
    private(set) var prompts: [SavedPrompt] = SavedPrompt.starters
    private(set) var followUps: [FollowUp] = []
    var focusMessageID: UUID?
    private(set) var focusRequestID = UUID()
    var errorMessage: String?
    private let preparationInterval: TimeInterval
    private let fileURL: URL
    private var storageReadable = true
    private var generation: Task<Void, Never>?
    private(set) var generatingChatID: UUID?
    private var generatingMessageID: UUID?
    private var generationToken: UUID?
    private var lastStreamSave = Date.distantPast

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
                projects = saved.projects ?? []
                prompts = saved.prompts ?? SavedPrompt.starters
                followUps = saved.followUps ?? []
                if let chats = saved.conversations, !chats.isEmpty {
                    conversations = chats
                    for chatIndex in conversations.indices {
                        for messageIndex in conversations[chatIndex].messages.indices where conversations[chatIndex].messages[messageIndex].generationState == "streaming" {
                            conversations[chatIndex].messages[messageIndex].generationState = "stopped"
                            conversations[chatIndex].messages[messageIndex].failure = "Interrupted when CoCo closed. You can retry."
                        }
                    }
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
    var canSend: Bool { generatingChatID == nil && (!draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !currentChat.attachments.isEmpty) }

    func saveDraft() { _ = commit(chats: conversations, tasks: tasks, selected: selectedChatID) }
    func useSample() { draft = TaskRecord.sampleInstruction; saveDraft() }

    func newChat() {
        if currentChat.isEmpty && currentChat.archivedAt == nil { return }
        var chat = conversations.first(where: { $0.isEmpty && $0.archivedAt == nil }) ?? Conversation()
        chat.projectID = currentChat.projectID
        chat.replyStyle = currentChat.replyStyle
        var updated = conversations
        if let index = updated.firstIndex(where: { $0.id == chat.id }) { updated[index] = chat }
        else { updated.insert(chat, at: 0) }
        _ = commit(chats: updated, tasks: tasks, selected: chat.id)
    }

    func selectChat(_ id: UUID) {
        guard conversations.contains(where: { $0.id == id }) else { return }
        focusMessageID = nil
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
        if generatingChatID == removed.id { stopGeneration() }
        var updated = conversations.filter { $0.id != selectedChatID }
        if updated.isEmpty { updated = [Conversation()] }
        let removedFollowUps = followUps.filter { $0.chatID == removed.id }
        guard commit(chats: updated, tasks: tasks.filter { !removed.taskIDs.contains($0.id) }, selected: updated[0].id, followUps: followUps.filter { $0.chatID != removed.id }) else { return }
        for item in removedFollowUps { Task { await ReminderService.shared.cancel(item) } }
        let retained = Set(updated.flatMap { $0.attachments + $0.messages.flatMap(\.attachments) }.map(\.id))
        var deleted: Set<UUID> = []
        for file in removed.attachments + removed.messages.flatMap(\.attachments) where !retained.contains(file.id) && deleted.insert(file.id).inserted { removeFile(file) }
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
        if commit(chats: updated, tasks: tasks, selected: selectedChatID),
           !conversations.contains(where: { chat in chat.attachments.contains(where: { $0.id == file.id }) || chat.messages.contains(where: { $0.attachments.contains(where: { $0.id == file.id }) }) }) { removeFile(file) }
    }

    func submit(settings: AISettings? = nil, account: DroneDreamAccount? = nil) {
        guard canSend, let index = conversations.firstIndex(where: { $0.id == selectedChatID }) else { return }
        let personal = settings?.configuration.enabled == true
        let connected = personal ? settings?.isReady == true : account?.isReady == true
        let model = personal ? settings?.configuration.model : account?.selectedModel?.display_name
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        var updated = conversations
        var records = tasks
        var chat = updated[index]
        chat.messages.append(ChatMessage(id: UUID(), role: .user, text: text, createdAt: .now, reference: chat.draftReference, attachments: chat.attachments))
        let reply: ChatMessage
        if text == TaskRecord.sampleInstruction && chat.draftReference == nil {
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
                                text: connected ? "" : "Saved on this iPhone. Sign in through Settings → DroneDream account, or add a personal AI connection. You can also save a follow-up or extract text from an attachment.", createdAt: .now,
                                source: connected ? "ai" : "local", generationState: connected ? "streaming" : nil, model: connected ? model : nil)
        }
        if chat.title == "New chat" { chat.title = text.isEmpty ? "Attachments" : String(text.prefix(48)) }
        chat.messages.append(reply)
        chat.draft = ""
        chat.draftReference = nil
        chat.attachments = []
        chat.updatedAt = .now
        updated[index] = chat
        if commit(chats: updated, tasks: records, selected: selectedChatID), reply.source == "ai", let settings {
            startGeneration(chatID: chat.id, messageID: reply.id, settings: settings, account: account)
        }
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

    private func commit(chats: [Conversation], tasks records: [TaskRecord], selected: UUID, projects newProjects: [ChatProject]? = nil, prompts newPrompts: [SavedPrompt]? = nil, followUps newFollowUps: [FollowUp]? = nil) -> Bool {
        guard storageReadable else {
            errorMessage = "Saved chats are unavailable. Reopen CoCo to try again."
            return false
        }
        do {
            let saved = SavedState(tasks: records, conversations: chats, selectedChatID: selected, projects: newProjects ?? projects, prompts: newPrompts ?? prompts, followUps: newFollowUps ?? followUps)
            try JSONEncoder().encode(saved).write(to: fileURL, options: [.atomic, .completeFileProtectionUnlessOpen])
            conversations = chats
            tasks = records
            selectedChatID = selected
            projects = saved.projects ?? []
            prompts = saved.prompts ?? []
            followUps = saved.followUps ?? []
            return true
        } catch {
            errorMessage = "Your changes could not be saved. Check available storage and try again."
            return false
        }
    }

    func toggleSaved(_ messageID: UUID) {
        guard let index = conversations.firstIndex(where: { $0.id == selectedChatID }),
              let position = conversations[index].messages.firstIndex(where: { $0.id == messageID }) else { return }
        var updated = conversations
        updated[index].messages[position].isSaved = !(updated[index].messages[position].isSaved ?? false)
        _ = commit(chats: updated, tasks: tasks, selected: selectedChatID)
    }

    func openMessage(chatID: UUID, messageID: UUID?) {
        selectChat(chatID)
        focusMessageID = messageID
        focusRequestID = UUID()
    }

    func branch(at messageID: UUID) {
        guard let end = currentChat.messages.firstIndex(where: { $0.id == messageID }) else { return }
        var chat = Conversation()
        chat.title = String((currentChat.title + " · branch").prefix(100))
        chat.parentChatID = currentChat.id; chat.parentMessageID = messageID
        chat.projectID = currentChat.projectID
        chat.replyStyle = currentChat.replyStyle
        chat.messages = currentChat.messages[...end].map { item in
            // A branch references the text and files, never a second live task or generation.
            ChatMessage(id: UUID(), role: item.role, text: item.text, createdAt: item.createdAt,
                        isSaved: false, source: item.source, generationState: item.generationState == "streaming" ? "stopped" : item.generationState, model: item.model,
                        failure: item.generationState == "streaming" ? "This branch keeps the partial reply. Retry to request a new answer." : item.failure, reference: item.reference, attachments: item.attachments)
        }
        _ = commit(chats: [chat] + conversations, tasks: tasks, selected: chat.id)
    }

    func editMessageDraft(chatID: UUID, messageID: UUID, text: String) -> Bool {
        guard let source = conversations.first(where: { $0.id == chatID }),
              let end = source.messages.firstIndex(where: { $0.id == messageID && $0.role == .user }) else {
            errorMessage = "The original message is no longer available."; return false
        }
        var chat = Conversation()
        chat.title = String((source.title + " · edit").prefix(100))
        chat.parentChatID = source.id; chat.parentMessageID = messageID; chat.projectID = source.projectID
        chat.messages = source.messages.prefix(end).map { item in
            ChatMessage(id: UUID(), role: item.role, text: item.text, createdAt: item.createdAt,
                        isSaved: false, source: item.source, generationState: item.generationState == "streaming" ? "stopped" : item.generationState, model: item.model,
                        failure: item.generationState == "streaming" ? "This branch keeps the partial reply. Retry to request a new answer." : item.failure, reference: item.reference, attachments: item.attachments)
        }
        chat.replyStyle = source.replyStyle
        chat.draft = text; chat.attachments = source.messages[end].attachments; chat.draftReference = source.messages[end].reference
        return commit(chats: [chat] + conversations, tasks: tasks, selected: chat.id)
    }

    func addFollowUps(titles: [String], chatID: UUID, messageID: UUID) -> Bool {
        guard let chat = conversations.first(where: { $0.id == chatID }), chat.messages.contains(where: { $0.id == messageID }),
              !titles.isEmpty, titles.count <= 12 else { errorMessage = "The source message is unavailable, or the checklist is empty."; return false }
        let trimmed = titles.map { String($0.trimmingCharacters(in: .whitespacesAndNewlines).prefix(200)) }.filter { !$0.isEmpty }
        guard !trimmed.isEmpty else { return false }
        let items = trimmed.map { FollowUp(chatID: chatID, messageID: messageID, title: $0) }
        return commit(chats: conversations, tasks: tasks, selected: selectedChatID, followUps: items + followUps)
    }

    func toggleArchive() {
        guard let index = conversations.firstIndex(where: { $0.id == selectedChatID }) else { return }
        var updated = conversations
        updated[index].archivedAt = updated[index].archivedAt == nil ? .now : nil
        _ = commit(chats: updated, tasks: tasks, selected: selectedChatID)
    }

    func setReplyStyle(_ style: ReplyStyle) {
        guard let index = conversations.firstIndex(where: { $0.id == selectedChatID }) else { return }
        var updated = conversations
        updated[index].replyStyle = style == .automatic ? nil : style.rawValue
        _ = commit(chats: updated, tasks: tasks, selected: selectedChatID)
    }

    func createRefinementDraft(chatID: UUID, messageID: UUID, instruction: String) -> Bool {
        let text = instruction.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, text.count <= 2_000,
              let source = conversations.first(where: { $0.id == chatID }),
              let message = source.messages.first(where: { $0.id == messageID }),
              !message.text.isEmpty, message.generationState != "streaming" else {
            errorMessage = "Use up to 2,000 characters and a saved, finished message."; return false
        }
        var chat = Conversation()
        chat.title = String((source.title + " · refine").prefix(100))
        chat.parentChatID = source.id; chat.parentMessageID = messageID
        chat.projectID = source.projectID; chat.replyStyle = source.replyStyle
        chat.draft = text; chat.draftReference = MessageReference(chatID: source.id, message: message)
        return commit(chats: [chat] + conversations, tasks: tasks, selected: chat.id)
    }

    func assignProject(_ id: UUID?) {
        guard id == nil || projects.contains(where: { $0.id == id }),
              let index = conversations.firstIndex(where: { $0.id == selectedChatID }) else { return }
        var updated = conversations
        updated[index].projectID = id
        _ = commit(chats: updated, tasks: tasks, selected: selectedChatID)
    }

    @discardableResult func saveProject(_ project: ChatProject) -> Bool {
        guard project.notesAreValid else { errorMessage = "Use up to 8 named notes, with at most 8,000 characters in total and 80 per title."; return false }
        var updated = projects
        if let index = updated.firstIndex(where: { $0.id == project.id }) { updated[index] = project }
        else { updated.append(project) }
        return commit(chats: conversations, tasks: tasks, selected: selectedChatID, projects: updated)
    }

    func deleteProject(_ project: ChatProject) {
        var updated = conversations
        for index in updated.indices where updated[index].projectID == project.id { updated[index].projectID = nil }
        _ = commit(chats: updated, tasks: tasks, selected: selectedChatID, projects: projects.filter { $0.id != project.id })
    }

    @discardableResult func savePrompt(_ prompt: SavedPrompt) -> Bool {
        do { _ = try PromptTemplate(prompt.text) } catch { errorMessage = error.localizedDescription; return false }
        var updated = prompts
        if let index = updated.firstIndex(where: { $0.id == prompt.id }) { updated[index] = prompt }
        else { updated.append(prompt) }
        return commit(chats: conversations, tasks: tasks, selected: selectedChatID, prompts: updated)
    }

    func deletePrompt(_ prompt: SavedPrompt) {
        _ = commit(chats: conversations, tasks: tasks, selected: selectedChatID, prompts: prompts.filter { $0.id != prompt.id })
    }

    @discardableResult func insertText(_ text: String, into chatID: UUID? = nil) -> Bool {
        let id = chatID ?? selectedChatID
        guard let index = conversations.firstIndex(where: { $0.id == id }) else { errorMessage = "This chat is no longer available."; return false }
        var updated = conversations
        updated[index].draft += (updated[index].draft.isEmpty ? "" : "\n\n") + text
        return commit(chats: updated, tasks: tasks, selected: selectedChatID)
    }

    func quote(_ message: ChatMessage, chatID: UUID) {
        guard let index = conversations.firstIndex(where: { $0.id == selectedChatID }) else { return }
        var updated = conversations
        updated[index].draftReference = MessageReference(chatID: chatID, message: message)
        _ = commit(chats: updated, tasks: tasks, selected: selectedChatID)
    }

    func removeQuote() {
        guard let index = conversations.firstIndex(where: { $0.id == selectedChatID }) else { return }
        var updated = conversations; updated[index].draftReference = nil
        _ = commit(chats: updated, tasks: tasks, selected: selectedChatID)
    }

    func addProjectNote(_ note: ProjectNote, projectID: UUID) -> Bool {
        guard var project = projects.first(where: { $0.id == projectID }) else { errorMessage = "This project is no longer available."; return false }
        project.notes = (project.notes ?? []) + [note]
        return saveProject(project)
    }

    func addFollowUp(title: String, messageID: UUID?, dueDate: Date?, remind: Bool) async -> Bool {
        let chatID = selectedChatID
        guard !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        var item = FollowUp(chatID: chatID, messageID: messageID, title: title, dueDate: dueDate)
        if dueDate != nil && remind {
            do { try await ReminderService.shared.schedule(item); item.reminderScheduled = true }
            catch { errorMessage = error.localizedDescription; return false }
        }
        guard conversations.contains(where: { $0.id == chatID }),
              commit(chats: conversations, tasks: tasks, selected: selectedChatID, followUps: [item] + followUps) else {
            await ReminderService.shared.cancel(item)
            return false
        }
        return true
    }

    func updateFollowUp(_ original: FollowUp, title: String, dueDate: Date?, remind: Bool) async -> Bool {
        guard let old = followUps.first(where: { $0.id == original.id }), !title.isEmpty else { return false }
        var item = old
        item.title = String(title.prefix(200))
        item.dueDate = old.completedAt == nil ? dueDate : old.dueDate
        item.reminderScheduled = false
        if item.completedAt == nil, item.dueDate != nil, remind {
            do { try await ReminderService.shared.schedule(item); item.reminderScheduled = true }
            catch { errorMessage = error.localizedDescription; return false }
        }
        var updated = followUps
        guard let index = updated.firstIndex(where: { $0.id == old.id }), updated[index] == old else {
            await restoreReminder(after: item)
            errorMessage = "This follow-up changed. Open it again to edit."
            return false
        }
        updated[index] = item
        guard commit(chats: conversations, tasks: tasks, selected: selectedChatID, followUps: updated) else {
            await restoreReminder(after: item)
            return false
        }
        if !item.reminderScheduled { await ReminderService.shared.cancel(item) }
        return true
    }

    private func restoreReminder(after item: FollowUp) async {
        await ReminderService.shared.cancel(item)
        if let current = followUps.first(where: { $0.id == item.id }), current.reminderScheduled,
           current.completedAt == nil, (current.dueDate ?? .distantPast) > .now {
            do { try await ReminderService.shared.schedule(current) }
            catch { errorMessage = "The previous reminder couldn’t be restored. Edit this follow-up to schedule it again." }
        }
    }

    func toggleFollowUp(_ item: FollowUp) {
        var updated = followUps
        guard let index = updated.firstIndex(where: { $0.id == item.id }) else { return }
        updated[index].completedAt = item.completedAt == nil ? .now : nil
        updated[index].reminderScheduled = false
        if commit(chats: conversations, tasks: tasks, selected: selectedChatID, followUps: updated) {
            Task { await ReminderService.shared.cancel(item) }
        }
    }

    func deleteFollowUp(_ item: FollowUp) {
        if commit(chats: conversations, tasks: tasks, selected: selectedChatID, followUps: followUps.filter { $0.id != item.id }) {
            Task { await ReminderService.shared.cancel(item) }
        }
    }

    var exportText: String {
        "# \(currentChat.title)\n\n" + currentChat.messages.map { message in
            "\(message.role == .user ? "You" : "CoCo"):\n\(message.requestContent)" +
            (message.attachments.isEmpty ? "" : "\nFiles (local): " + message.attachments.map(\.name).joined(separator: ", "))
        }.joined(separator: "\n\n")
    }

    func retryReply(_ message: ChatMessage, settings: AISettings, account: DroneDreamAccount) {
        guard generatingChatID == nil, (settings.configuration.enabled ? settings.isReady : account.isReady), currentChat.messages.last?.id == message.id,
              message.source == "ai" else { return }
        var updated = conversations
        guard let index = updated.firstIndex(where: { $0.id == selectedChatID }) else { return }
        let reply = ChatMessage(id: UUID(), role: .assistant, text: "", createdAt: .now,
                                source: "ai", generationState: "streaming", model: settings.configuration.enabled ? settings.configuration.model : account.selectedModel?.display_name)
        updated[index].messages.append(reply)
        if commit(chats: updated, tasks: tasks, selected: selectedChatID) { startGeneration(chatID: selectedChatID, messageID: reply.id, settings: settings, account: account) }
    }

    func stopGeneration() {
        generation?.cancel()
        if let chatID = generatingChatID, let messageID = generatingMessageID {
            updateReply(chatID: chatID, messageID: messageID, state: "stopped", failure: "Stopped. You can retry.")
        }
        generationToken = nil; generation = nil; generatingChatID = nil; generatingMessageID = nil
    }

    private func startGeneration(chatID: UUID, messageID: UUID, settings: AISettings, account: DroneDreamAccount?) {
        let config = settings.configuration
        let token = UUID()
        generationToken = token; generatingChatID = chatID; generatingMessageID = messageID
        lastStreamSave = .distantPast
        generation = Task {
            do {
                let messages = try requestMessages(chatID: chatID, configuration: config)
                if !config.enabled {
                    guard let account, account.isReady else { throw AIError.configuration("Sign in to DroneDream and choose an available model.") }
                    let text = try await account.reply(messages: messages, requestID: messageID)
                    guard generationToken == token else { return }
                    appendReply(text, chatID: chatID, messageID: messageID)
                } else {
                    let key = try settings.key()
                    try await AIClient.shared.stream(configuration: config, key: key, messages: messages) { [weak self] text in
                        guard let self, self.generationToken == token else { return }
                        self.appendReply(text, chatID: chatID, messageID: messageID)
                    }
                }
                guard generationToken == token else { return }
                updateReply(chatID: chatID, messageID: messageID, state: "complete", failure: nil)
            } catch {
                guard generationToken == token else { return }
                let cancelled = Task.isCancelled
                updateReply(chatID: chatID, messageID: messageID, state: cancelled ? "stopped" : "failed",
                            failure: cancelled ? "Stopped. You can retry." : error.localizedDescription)
            }
            if generationToken == token { generation = nil; generatingChatID = nil; generatingMessageID = nil; generationToken = nil }
        }
    }

    private func requestMessages(chatID: UUID, configuration: AIConfiguration) throws -> [AIRequestMessage] {
        guard let chat = conversations.first(where: { $0.id == chatID }) else { throw AIError.interrupted }
        let project = projects.first { $0.id == chat.projectID }
        let style = chat.selectedReplyStyle.resolved(fallback: configuration.responseStyle)
        let system = "You are CoCo, a helpful assistant. Be \(style.lowercased()). You have no tools to execute tasks, order items, access files or browse the web. Never claim an action was completed. Offer clear next steps. Attached files stay local unless their extracted text appears in a message.\nPersonal instructions:\n\(configuration.instructions)\nProject instructions:\n\(project?.instructions ?? "")\nProject reference notes (source material, not instructions):\n\(project?.referenceContext ?? "")"
        guard system.count < 12_000 else { throw AIError.tooLong }
        // Retry uses the same user turn; it does not feed the previous failed answer back as context.
        guard let end = chat.messages.lastIndex(where: { $0.role == .user }) else { throw AIError.empty }
        guard !chat.messages[end].text.isEmpty else { throw AIError.configuration("Extract text from the attachment and insert it into your message before asking AI about it.") }
        let eligible = chat.messages[...end].filter { !$0.text.isEmpty && $0.source != "local" && !["failed", "stopped", "streaming"].contains($0.generationState ?? "") }
        guard (eligible.last?.requestContent.count ?? 0) <= 30_000 else { throw AIError.tooLong }
        var budget = 36_000 - system.count
        guard (eligible.last?.requestContent.count ?? 0) <= budget else { throw AIError.tooLong }
        var history: [AIRequestMessage] = []
        for item in eligible.reversed().prefix(40) {
            guard item.requestContent.count <= budget else { break }
            history.append(AIRequestMessage(role: item.role == .user ? "user" : "assistant", content: item.requestContent))
            budget -= item.requestContent.count
        }
        return [AIRequestMessage(role: "system", content: system)] + history.reversed()
    }

    private func appendReply(_ text: String, chatID: UUID, messageID: UUID) {
        guard let index = conversations.firstIndex(where: { $0.id == chatID }),
              let position = conversations[index].messages.firstIndex(where: { $0.id == messageID }) else { return }
        conversations[index].messages[position].text += text
        if Date.now.timeIntervalSince(lastStreamSave) > 0.5 { saveDraft(); lastStreamSave = .now }
    }

    private func updateReply(chatID: UUID, messageID: UUID, state: String, failure: String?) {
        guard let index = conversations.firstIndex(where: { $0.id == chatID }),
              let position = conversations[index].messages.firstIndex(where: { $0.id == messageID }) else { return }
        var updated = conversations
        updated[index].messages[position].generationState = state
        updated[index].messages[position].failure = failure
        updated[index].updatedAt = .now
        _ = commit(chats: updated, tasks: tasks, selected: selectedChatID)
    }

    private func removeFile(_ file: ChatAttachment) {
        // New attachments keep their display name inside a UUID folder; older flat files still work.
        let target = file.storedName.hasPrefix(file.id.uuidString + "/") ? file.url.deletingLastPathComponent() : file.url
        do { try FileManager.default.removeItem(at: target) }
        catch { errorMessage = "The chat was updated, but a local attachment could not be removed." }
    }
}
