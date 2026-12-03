import SwiftUI

struct ChatMessageView: View {
    @Environment(TaskStore.self) private var store
    @Environment(ReadingController.self) private var reading
    @Environment(SpeechInput.self) private var speech
    @Environment(AISettings.self) private var ai
    @Environment(DroneDreamAccount.self) private var account
    @State private var addingFollowUp = false
    @State private var editingMessage = false
    @State private var makingChecklist = false
    @State private var savingReference = false
    @State private var readingMessage = false
    @State private var refiningMessage = false
    @Environment(\.cocoReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var textSize = 16.0
    let message: ChatMessage
    let chatID: UUID

    private var task: TaskRecord? { store.tasks.first { $0.id == message.taskID } }

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            if message.role == .user { Spacer(minLength: 40) }
            VStack(alignment: .leading, spacing: 12) {
                if message.role == .assistant {
                    HStack(spacing: 6) {
                        Image(systemName: "sparkle").foregroundStyle(Color("AccentColor")).accessibilityHidden(true)
                        Text("CoCo").font(.subheadline.weight(.semibold))
                        if task != nil { Text("Demo").font(.caption).foregroundStyle(Color("SecondaryText")) }
                        if let model = message.model { Text(model).font(.caption).foregroundStyle(Color("SecondaryText")) }
                        if message.isSaved == true { Image(systemName: "bookmark.fill").font(.caption).accessibilityLabel("Saved") }
                    }
                }
                if let reference = message.reference { ReferenceView(reference: reference) }
                if task?.status != .processing && !message.text.isEmpty {
                    MarkdownMessageView(text: task?.status == .cancelled ? "Demo stopped. Nothing was ordered." : message.text)
                }
                if message.generationState == "streaming" {
                    HStack(spacing: 8) {
                        if !reduceMotion { ProgressView().controlSize(.small) }
                        Text(message.text.isEmpty ? "Thinking…" : "Writing…").font(.caption).foregroundStyle(.secondary)
                    }.accessibilityIdentifier("ai-streaming")
                }
                if let failure = message.failure { Text(failure).font(.footnote).foregroundStyle(.secondary) }
                if message.source == "ai", message.generationState != "streaming", store.currentChat.messages.last?.id == message.id {
                    Button("Retry reply", systemImage: "arrow.clockwise") { store.retryReply(message, settings: ai, account: account) }
                        .disabled(!(ai.configuration.enabled ? ai.isReady : account.isReady) || store.generatingChatID != nil).frame(minHeight: 44).font(.footnote)
                }
                if !message.text.isEmpty && task?.status != .processing {
                    Menu("Message actions", systemImage: "ellipsis") {
                        Button("Read message", systemImage: "doc.text.magnifyingglass") { readingMessage = true }
                        Button("Refine message…", systemImage: "wand.and.stars") { refiningMessage = true }
                            .disabled(message.generationState == "streaming")
                        Button("Reply with quote", systemImage: "quote.bubble") { store.quote(message, chatID: chatID) }
                        Button("Save as project note…", systemImage: "doc.text") { savingReference = true }
                        Button("Copy", systemImage: "doc.on.doc") { UIPasteboard.general.string = message.text }
                        ShareLink(item: message.text) { Label("Share", systemImage: "square.and.arrow.up") }
                        Button(message.isSaved == true ? "Unsave" : "Save message", systemImage: "bookmark") { store.toggleSaved(message.id) }
                        Button(reading.messageID == message.id ? "Stop reading" : "Read aloud", systemImage: "speaker.wave.2") {
                            if reading.messageID == message.id { reading.stop() } else { if speech.isRecording { speech.stop() }; reading.read(message) }
                        }
                        Button("Make checklist…", systemImage: "list.bullet.rectangle") { makingChecklist = true }
                        Button("Follow up…", systemImage: "checklist") { addingFollowUp = true }
                        Button("Branch from here", systemImage: "arrow.triangle.branch") { store.branch(at: message.id) }
                        if message.role == .user {
                            Button("Edit in new chat…", systemImage: "pencil") { editingMessage = true }
                            Button("Reuse message", systemImage: "square.and.pencil") { store.insertText(message.text) } }
                    }.labelStyle(.iconOnly).font(.callout).frame(width: 44, height: 44).foregroundStyle(Color("SecondaryText"))
                        .accessibilityIdentifier("message-actions-\(message.id.uuidString)")
                }
                ForEach(store.followUps.filter { $0.chatID == store.selectedChatID && $0.messageID == message.id }) { followUp in
                    Button {
                        store.toggleFollowUp(followUp)
                    } label: {
                        Label(followUp.title, systemImage: followUp.completedAt == nil ? "circle" : "checkmark.circle.fill")
                            .font(.footnote).strikethrough(followUp.completedAt != nil).frame(minHeight: 44)
                    }
                }
                ForEach(message.attachments) { file in AttachmentChip(file: file) }
                if let task {
                    if task.status == .processing { PreparationView(task: task) }
                    else { TaskCardView(task: task) }
                }
            }
            .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: task?.status)
            .padding(message.role == .user ? 14 : 0)
            .background(message.role == .user ? Color("Surface") : Color.clear, in: .rect(cornerRadius: 22))
            if message.role == .assistant { Spacer(minLength: 0) }
        }
        .frame(maxWidth: .infinity, alignment: message.role == .user ? .trailing : .leading)
        .sheet(isPresented: $readingMessage) { MessageReaderView(message: message) }
        .sheet(isPresented: $refiningMessage) { RefineMessageView(message: message, chatID: chatID) }
        .sheet(isPresented: $savingReference) { SaveProjectNoteView(message: message) }
        .sheet(isPresented: $editingMessage) { EditMessageView(message: message, chatID: chatID) }
        .sheet(isPresented: $makingChecklist) { ChecklistEditor(message: message, chatID: chatID) }
        .sheet(isPresented: $addingFollowUp) { FollowUpEditor(message: message) }
    }
}
