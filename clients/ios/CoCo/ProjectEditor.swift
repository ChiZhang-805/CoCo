import SwiftUI

struct ProjectEditor: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var project: ChatProject

    init(project: ChatProject) { _project = State(initialValue: project) }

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
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { store.saveProject(project); dismiss() }
                        .disabled(project.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .accessibilityIdentifier("save-project")
                }
            }
        }
    }
}
