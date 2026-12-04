import SwiftUI

struct FollowUpEditor: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let message: ChatMessage?
    let existing: FollowUp?
    @State private var title: String
    @State private var remind = false
    @State private var hasDate = false
    @State private var date = Date.now.addingTimeInterval(3600)
    @State private var saving = false
    @State private var issue: String?

    init(message: ChatMessage? = nil, existing: FollowUp? = nil) {
        self.message = message
        self.existing = existing
        _hasDate = State(initialValue: existing?.dueDate != nil)
        _remind = State(initialValue: existing?.reminderScheduled == true && existing?.completedAt == nil)
        _date = State(initialValue: existing?.dueDate ?? .now.addingTimeInterval(3600))
        _title = State(initialValue: existing?.title ?? String((message?.text.components(separatedBy: "\n").first ?? "").prefix(120)))
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("What’s next?", text: $title, axis: .vertical).accessibilityIdentifier("followup-title")
                Section {
                    Toggle("Schedule a date", isOn: $hasDate).disabled(existing?.completedAt != nil).accessibilityIdentifier("schedule-followup")
                    if hasDate {
                        DatePicker("When", selection: $date).disabled(existing?.completedAt != nil)
                        Toggle("Remind me", isOn: $remind).disabled(existing?.completedAt != nil)
                    }
                } footer: {
                    Text("Dates organize your agenda without notification access. Turn on Remind me for an alert. CoCo won’t perform the task automatically.")
                }
            }
            .navigationTitle("Follow-up").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.disabled(saving) }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saving = true
                        Task {
                            let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
                            let saved: Bool
                            if let existing { saved = await store.updateFollowUp(existing, title: cleanTitle, dueDate: hasDate ? date : nil, remind: hasDate && remind) }
                            else { saved = await store.addFollowUp(title: cleanTitle, messageID: message?.id, dueDate: hasDate ? date : nil, remind: hasDate && remind) }
                            if saved { dismiss() }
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
