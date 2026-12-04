import SwiftUI

struct EditMessageView: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let message: ChatMessage
    let chatID: UUID
    @State private var text: String
    @State private var issue: String?
    init(message: ChatMessage, chatID: UUID) {
        self.message = message; self.chatID = chatID
        _text = State(initialValue: message.text)
    }
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextEditor(text: $text).frame(minHeight: 180).accessibilityIdentifier("edited-message")
                } footer: { Text("Creates a new draft with the conversation before this message. Your original chat stays intact. Review the draft before sending.") }
                if !message.attachments.isEmpty {
                    Section("Files kept in the draft") {
                        ForEach(message.attachments) { file in Label(file.name, systemImage: file.symbol) }
                    }
                }
            }
            .navigationTitle("Edit message").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create draft") {
                        if store.editMessageDraft(chatID: chatID, messageID: message.id, text: text) { dismiss() }
                        else { issue = store.errorMessage; store.errorMessage = nil }
                    }.disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && message.attachments.isEmpty)
                        .accessibilityIdentifier("create-edited-draft")
                }
            }
            .alert("Couldn’t create draft", isPresented: Binding(get: { issue != nil }, set: { if !$0 { issue = nil } })) { Button("OK") { issue = nil } } message: { Text(issue ?? "") }
        }
    }
}
