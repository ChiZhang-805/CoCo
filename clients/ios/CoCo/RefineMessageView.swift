import SwiftUI

struct RefineMessageView: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let message: ChatMessage
    let chatID: UUID
    @State private var action = RefineAction.shorter
    @State private var language = "English"
    @State private var instruction = RefineAction.shorter.instruction()
    @State private var issue: String?
    private var valid: Bool {
        !instruction.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && instruction.count <= 2_000 &&
        (action != .translate || !language.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Action", selection: $action) { ForEach(RefineAction.allCases) { Text($0.rawValue).tag($0) } }
                    if action == .translate {
                        TextField("Target language", text: $language).accessibilityIdentifier("refine-language")
                    }
                }
                Section("Instructions") {
                    TextEditor(text: $instruction).frame(minHeight: 110).accessibilityIdentifier("refine-instructions")
                    if instruction.count > 2_000 { Text("Use no more than 2,000 characters.").foregroundStyle(.secondary) }
                }
                Section(message.text.count > 4_000 ? "Source excerpt · first 4,000 characters" : "Source") {
                    Text(String(message.text.prefix(4_000))).font(.callout).lineLimit(8).textSelection(.enabled)
                }
                Section {
                    Text("Creates a new draft with this reference. Your original chat is kept. Review and send to ask AI.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Refine message").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create draft") {
                        if store.createRefinementDraft(chatID: chatID, messageID: message.id, instruction: instruction) { dismiss() }
                        else { issue = store.errorMessage; store.errorMessage = nil }
                    }.disabled(!valid).accessibilityIdentifier("create-refinement")
                }
            }
            .onChange(of: action) { instruction = action.instruction(language: language) }
            .onChange(of: language) { if action == .translate { instruction = action.instruction(language: language) } }
            .alert("Couldn’t create draft", isPresented: Binding(get: { issue != nil }, set: { if !$0 { issue = nil } })) {
                Button("OK") { issue = nil }
            } message: { Text(issue ?? "") }
        }
    }
}
