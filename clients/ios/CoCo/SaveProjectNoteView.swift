import SwiftUI

struct SaveProjectNoteView: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let message: ChatMessage
    @State private var projectID: UUID?
    @State private var note = ProjectNote()
    @State private var issue: String?
    var body: some View {
        NavigationStack {
            Form {
                if store.projects.isEmpty {
                    ContentUnavailableView("Create a project first", systemImage: "folder", description: Text("Open Library → Projects to create a home for your reference notes."))
                } else {
                    Picker("Project", selection: $projectID) {
                        Text("Choose project").tag(Optional<UUID>.none)
                        ForEach(store.projects) { Text($0.name).tag(Optional($0.id)) }
                    }
                    TextField("Note title", text: $note.title).accessibilityIdentifier("note-title")
                    TextEditor(text: $note.text).frame(minHeight: 180).accessibilityIdentifier("note-text")
                    Toggle("Include in AI context", isOn: $note.isEnabled)
                    Text("Enabled notes are sent with future AI requests in this project. Edit or disable them in Library → Projects.").font(.footnote).foregroundStyle(.secondary)
                    if message.text.count > 8_000 { Text("This message is too long for a note. Shorten it before saving.").font(.footnote) }
                }
            }
            .navigationTitle("Save reference").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save note") {
                        if let projectID, store.addProjectNote(note, projectID: projectID) { dismiss() }
                        else { issue = store.errorMessage; store.errorMessage = nil }
                    }.disabled(projectID == nil || note.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || note.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || note.text.count > 8_000 || note.title.count > 80)
                    .accessibilityIdentifier("save-reference-note")
                }
            }
            .onAppear { note.text = message.text; projectID = store.currentChat.projectID }
            .alert("Couldn’t save", isPresented: Binding(get: { issue != nil }, set: { if !$0 { issue = nil } })) { Button("OK") { issue = nil } } message: { Text(issue ?? "") }
        }
    }
}
