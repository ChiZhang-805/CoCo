import SwiftUI

struct PromptFillView: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let prompt: SavedPrompt
    let chatID: UUID
    let inserted: () -> Void
    @State private var values: [String: String] = [:]
    @State private var issue: String?
    private var template: PromptTemplate? { try? PromptTemplate(prompt.text) }
    private var preview: String? { try? template?.render(values) }
    var body: some View {
        NavigationStack {
            Form {
                Section("Fill in the details") {
                    ForEach(template?.fields ?? [], id: \.self) { field in
                        TextField(field, text: Binding(get: { values[field] ?? "" }, set: { values[field] = $0 }), axis: .vertical)
                            .lineLimit(1...4).accessibilityIdentifier("template-field-\(field)")
                    }
                }
                Section("Draft preview") {
                    Text(preview ?? prompt.text).textSelection(.enabled).font(.body)
                }
                if values.values.contains(where: { $0.count > 20_000 }) { Text("Shorten the details to keep the filled draft within 20,000 characters.").font(.footnote) }
                Text("Inserts into your draft. Review it before sending.").font(.footnote).foregroundStyle(.secondary)
            }
            .navigationTitle(prompt.title).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Insert draft") {
                        guard let preview else { return }
                        if store.insertText(preview, into: chatID) { dismiss(); inserted() }
                        else { issue = store.errorMessage; store.errorMessage = nil }
                    }.disabled(preview == nil).accessibilityIdentifier("insert-template")
                }
            }
            .alert("Couldn’t insert", isPresented: Binding(get: { issue != nil }, set: { if !$0 { issue = nil } })) { Button("OK") { issue = nil } } message: { Text(issue ?? "") }
        }
    }
}
