import SwiftUI

struct PromptEditor: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var prompt: SavedPrompt

    init(prompt: SavedPrompt) { _prompt = State(initialValue: prompt) }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Shortcut name", text: $prompt.title).accessibilityIdentifier("prompt-title")
                Section("Prompt") { TextEditor(text: $prompt.text).frame(minHeight: 180).accessibilityIdentifier("prompt-text") }
            }
            .navigationTitle("Prompt shortcut").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { store.savePrompt(prompt); dismiss() }
                        .disabled(prompt.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || prompt.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .accessibilityIdentifier("save-prompt")
                }
            }
        }
    }
}
