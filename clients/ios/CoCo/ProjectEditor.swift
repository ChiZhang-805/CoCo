import SwiftUI

struct ProjectEditor: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var project: ChatProject

    init(project: ChatProject) { _project = State(initialValue: project) }

    @State private var issue: String?
    @State private var editingNote: ProjectNote?

    var body: some View {
        NavigationStack {
            Form {
                TextField("Project name", text: $project.name).accessibilityIdentifier("project-name")
                Section {
                    TextEditor(text: $project.instructions).frame(minHeight: 180).accessibilityIdentifier("project-instructions")
                } header: { Text("Instructions") } footer: {
                    Text("Included with connected AI requests in this project. Keep sensitive information out of shared instructions.")
                }
                Section {
                    ForEach(project.notes ?? []) { note in
                        Button { editingNote = note } label: {
                            Label(note.title, systemImage: note.isEnabled ? "doc.text" : "pause.circle").foregroundStyle(.primary)
                        }.accessibilityIdentifier("project-note")
                        .swipeActions { Button("Delete", role: .destructive) { project.notes?.removeAll { $0.id == note.id } } }
                    }
                    Button("Add reference note", systemImage: "plus") { editingNote = ProjectNote() }
                        .disabled((project.notes ?? []).count >= 8).accessibilityIdentifier("add-project-note")
                } header: { Text("Reference notes") } footer: {
                    Text("\((project.notes ?? []).filter(\.isEnabled).count) enabled · Included only with AI requests in this project. Changes take effect when you save the project.")
                }
            }
            .sheet(item: $editingNote) { note in
                ProjectNoteEditor(note: note) { revised in
                    var updated = project
                    if let index = updated.notes?.firstIndex(where: { $0.id == revised.id }) { updated.notes?[index] = revised }
                    else { updated.notes = (updated.notes ?? []) + [revised] }
                    guard updated.notesAreValid else { return false }
                    project = updated; return true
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
