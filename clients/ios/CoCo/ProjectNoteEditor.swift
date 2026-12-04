import SwiftUI

struct ProjectNoteEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State var note: ProjectNote
    let save: (ProjectNote) -> Bool
    @State private var issue = false
    var body: some View {
        NavigationStack {
            Form {
                TextField("Note title", text: $note.title).accessibilityIdentifier("note-title")
                Section { TextEditor(text: $note.text).frame(minHeight: 200).accessibilityIdentifier("note-text") }
                header: { Text("Reference text") }
                footer: { Text("Keep all project notes within 8,000 characters in total. This note has \(note.text.count) characters.") }
                Toggle("Include in AI context", isOn: $note.isEnabled)
                Text("Enabled notes are sent with AI messages in this project through your selected connection. No background upload or cross-device sync.").font(.footnote).foregroundStyle(.secondary)
            }
            .navigationTitle("Reference note").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Keep note") { if save(note) { dismiss() } else { issue = true } }
                        .disabled(note.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || note.title.count > 80 || note.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || note.text.count > 8_000)
                        .accessibilityIdentifier("keep-note")
                }
            }
            .alert("Note couldn’t be added", isPresented: $issue) { Button("OK") {} }
            message: { Text("Use up to 8 notes and at most 8,000 characters across their titles and text.") }
        }
    }
}
