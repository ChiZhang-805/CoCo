import SwiftUI

struct PromptEditor: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var prompt: SavedPrompt

    init(prompt: SavedPrompt) { _prompt = State(initialValue: prompt) }

    @State private var issue: String?

    var body: some View {
        NavigationStack {
            Form {
                TextField("Shortcut name", text: $prompt.title).accessibilityIdentifier("prompt-title")
                Section { TextEditor(text: $prompt.text).frame(minHeight: 180).accessibilityIdentifier("prompt-text") } header: { Text("Prompt") } footer: { Text("Use {{topic}} or {{audience}} for fields to fill each time. Up to 8 fields. Inserting a shortcut never sends it automatically.") }
            }
            .navigationTitle("Prompt shortcut").navigationBarTitleDisplayMode(.inline)
            .alert("Couldn’t save", isPresented: Binding(get: { issue != nil }, set: { if !$0 { issue = nil } })) { Button("OK") { issue = nil } } message: { Text(issue ?? "") }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { if store.savePrompt(prompt) { dismiss() } else { issue = store.errorMessage; store.errorMessage = nil } }
                        .disabled(prompt.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || prompt.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .accessibilityIdentifier("save-prompt")
                }
            }
        }
    }
}
