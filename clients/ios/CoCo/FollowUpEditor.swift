import SwiftUI

struct FollowUpEditor: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let message: ChatMessage?
    @State private var title: String
    @State private var remind = false
    @State private var date = Date.now.addingTimeInterval(3600)
    @State private var saving = false
    @State private var issue: String?

    init(message: ChatMessage? = nil) {
        self.message = message
        _title = State(initialValue: String((message?.text.components(separatedBy: "\n").first ?? "").prefix(120)))
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("What’s next?", text: $title, axis: .vertical).accessibilityIdentifier("followup-title")
                Section {
                    Toggle("Remind me", isOn: $remind)
                    if remind { DatePicker("When", selection: $date, in: Date.now...) }
                } footer: {
                    Text("A personal follow-up, linked to this chat. CoCo won’t perform it automatically.")
                }
            }
            .navigationTitle("Follow-up").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.disabled(saving) }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saving = true
                        Task {
                            if await store.addFollowUp(title: title.trimmingCharacters(in: .whitespacesAndNewlines), messageID: message?.id, dueDate: remind ? date : nil) { dismiss() }
                            else { issue = store.errorMessage; store.errorMessage = nil }
                            saving = false
                        }
                    }.disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || saving)
                        .accessibilityIdentifier("save-followup")
                }
            }
            .interactiveDismissDisabled(saving)
            .alert("Couldn’t save follow-up", isPresented: Binding(get: { issue != nil }, set: { if !$0 { issue = nil } })) { Button("OK") { issue = nil } } message: { Text(issue ?? "") }
        }
    }
}
