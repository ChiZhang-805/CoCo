import SwiftUI

struct ChatSettingsView: View {
    @Environment(TaskStore.self) private var store
    @Environment(SpeechInput.self) private var speech
    @Environment(\.dismiss) private var dismiss
    @State private var renaming = false
    @State private var deleting = false
    @State private var title = ""
    @State private var editingProject: ChatProject?

    var body: some View {
        NavigationStack {
            Form {
                Section("Conversation") {
                    Button("Rename Chat…", systemImage: "pencil") { title = store.currentChat.title; renaming = true }
                        .disabled(store.currentChat.isEmpty)
                    Toggle("Pin Chat", isOn: Binding(get: { store.currentChat.isPinned }, set: { _ in store.togglePin() }))
                        .disabled(store.currentChat.isEmpty)
                    Picker("Project", selection: Binding(get: { store.currentChat.projectID }, set: { store.assignProject($0) })) {
                        Text("No project").tag(nil as UUID?)
                        ForEach(store.projects) { Text($0.name).tag(Optional($0.id)) }
                    }
                }
                Section("Replies & context") {
                    Picker("Reply style", selection: Binding(get: { store.currentChat.selectedReplyStyle }, set: { store.setReplyStyle($0) })) {
                        ForEach(ReplyStyle.allCases) { Text($0.rawValue).tag($0) }
                    }
                    if let project = store.projects.first(where: { $0.id == store.currentChat.projectID }) {
                        Button("Project context…", systemImage: "doc.text") { editingProject = project }
                    }
                    if let parentID = store.currentChat.parentChatID, store.conversations.contains(where: { $0.id == parentID }) {
                        Button("Original Chat", systemImage: "arrow.uturn.backward") {
                            store.openMessage(chatID: parentID, messageID: store.currentChat.parentMessageID); dismiss()
                        }
                    }
                }
                Section("Manage chat") {
                    ShareLink(item: store.exportText) { Label("Export Chat", systemImage: "square.and.arrow.up") }
                    Button(store.currentChat.archivedAt == nil ? "Archive Chat" : "Restore Chat", systemImage: "archivebox") {
                        store.toggleArchive(); dismiss()
                    }.disabled(store.currentChat.isEmpty)
                    Button("Delete Chat…", systemImage: "trash", role: .destructive) { deleting = true }.disabled(store.currentChat.isEmpty)
                }
            }.navigationTitle("Chat settings").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
                .sheet(item: $editingProject) { ProjectEditor(project: $0) }
                .alert("Rename chat", isPresented: $renaming) {
                    TextField("Chat name", text: $title)
                    Button("Save") { store.renameChat(title) }; Button("Cancel", role: .cancel) { }
                }
                .confirmationDialog("Delete this chat and its local attachments?", isPresented: $deleting, titleVisibility: .visible) {
                    Button("Delete chat", role: .destructive) { speech.stop(); store.deleteChat(); dismiss() }
                }
        }
    }
}
