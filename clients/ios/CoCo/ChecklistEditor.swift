import SwiftUI

struct ChecklistEditor: View {
    struct Step: Identifiable { let id = UUID(); var title: String; var selected = true }
    @Environment(TaskStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let message: ChatMessage
    let chatID: UUID
    @State private var steps: [Step]
    @State private var issue: String?
    init(message: ChatMessage, chatID: UUID) {
        self.message = message; self.chatID = chatID
        let suggested = ChecklistSuggestions.from(message.text)
        _steps = State(initialValue: suggested.isEmpty ? [Step(title: "")] : suggested.map { Step(title: $0) })
    }
    private var selectedTitles: [String] {
        steps.filter(\.selected).map { $0.title.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    }
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach($steps) { $step in
                        HStack {
                            Button(step.selected ? "Exclude step" : "Include step", systemImage: step.selected ? "checkmark.circle.fill" : "circle") { step.selected.toggle() }
                                .labelStyle(.iconOnly).buttonStyle(.plain).frame(width: 44, height: 44)
                            TextField("Next step", text: $step.title, axis: .vertical).accessibilityIdentifier("checklist-step")
                        }
                    }.onDelete { steps.remove(atOffsets: $0) }
                    Button("Add step", systemImage: "plus") { steps.append(Step(title: "")) }.disabled(steps.count >= 12)
                } footer: { Text("Review the steps, then save them as follow-ups linked to this message. Nothing runs automatically.") }
            }
            .navigationTitle("Make a checklist").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add \(selectedTitles.count)") {
                        if store.addFollowUps(titles: selectedTitles, chatID: chatID, messageID: message.id) { dismiss() }
                        else { issue = store.errorMessage; store.errorMessage = nil }
                    }.disabled(selectedTitles.isEmpty).accessibilityIdentifier("save-checklist")
                }
            }
            .alert("Couldn’t save checklist", isPresented: Binding(get: { issue != nil }, set: { if !$0 { issue = nil } })) { Button("OK") { issue = nil } } message: { Text(issue ?? "") }
        }
    }
}
