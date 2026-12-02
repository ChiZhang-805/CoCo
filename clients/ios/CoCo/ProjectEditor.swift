import SwiftUI

struct ProjectEditor: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var project: ChatProject

    init(project: ChatProject) { _project = State(initialValue: project) }

    @State private var issue: String?

    var body: some View {
        NavigationStack {
            Form {
                TextField("Project name", text: $project.name).accessibilityIdentifier("project-name")
                Section {
                    TextEditor(text: $project.instructions).frame(minHeight: 180).accessibilityIdentifier("project-instructions")
                } header: { Text("Instructions") } footer: {
                    Text("Included with connected AI requests in this project. Keep sensitive information out of shared instructions.")
                }
            }
            .navigationTitle("Project").navigationBarTitleDisplayMode(.inline)
            .alert("Couldn’t save", isPresented: Binding(get: { issue != nil }, set: { if !$0 { issue = nil } })) { Button("OK") { issue = nil } } message: { Text(issue ?? "") }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { if store.saveProject(project) { dismiss() } else { issue = store.errorMessage; store.errorMessage = nil } }
                        .disabled(project.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .accessibilityIdentifier("save-project")
                }
            }
        }
    }
}
