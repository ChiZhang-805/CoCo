import SwiftUI

struct RootView: View {
    @Environment(TaskStore.self) private var store
    @Environment(SpeechInput.self) private var speech
    @Environment(ReadingController.self) private var reading
    @Environment(NotificationRouter.self) private var notifications
    @Environment(DroneDreamAccount.self) private var account
    @Environment(\.scenePhase) private var phase
    @Environment(\.cocoReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var sidebarShown = ProcessInfo.processInfo.arguments.contains("--ui-testing") && ProcessInfo.processInfo.arguments.contains("--preview-sidebar")
    @State private var settingsPresented = false
    @State private var libraryPresented = false
    @State private var searchPresented = false
    @State private var outlinePresented = false
    @State private var editingProject: ChatProject?
    @State private var devicePresented = false
    @State private var renaming = false
    @State private var deleting = false
    @State private var proposedTitle = ""

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                NavigationStack {
                    AskView(isObscured: sidebarShown || renaming || deleting || settingsPresented || devicePresented || libraryPresented || searchPresented || outlinePresented)
                        .navigationTitle("CoCo")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .topBarLeading) {
                                Button("Open sidebar", systemImage: "line.3.horizontal") { showSidebar() }
                                    .accessibilityIdentifier("open-sidebar")
                            }
                            ToolbarItem(placement: .topBarTrailing) {
                                Menu("Chat options", systemImage: "ellipsis") {
                                    Button("New Chat", systemImage: "square.and.pencil") { speech.stop(); store.newChat() }
                                    Button("Rename Chat…", systemImage: "pencil") { proposedTitle = store.currentChat.title; renaming = true }
                                        .disabled(store.currentChat.isEmpty)
                                    Button(store.currentChat.isPinned ? "Unpin Chat" : "Pin Chat", systemImage: "pin") { store.togglePin() }
                                        .disabled(store.currentChat.isEmpty)
                                    if let project = store.projects.first(where: { $0.id == store.currentChat.projectID }) {
                                        Button("Project context…", systemImage: "doc.text") { editingProject = project }
                                    }
                                    Menu("Project", systemImage: "folder") {
                                        Button("No project") { store.assignProject(nil) }
                                        ForEach(store.projects) { project in Button(project.name) { store.assignProject(project.id) } }
                                    }
                                    Button(store.currentChat.archivedAt == nil ? "Archive Chat" : "Restore Chat", systemImage: "archivebox") { store.toggleArchive() }.disabled(store.currentChat.isEmpty)
                                    ShareLink(item: store.exportText) { Label("Export Chat", systemImage: "square.and.arrow.up") }
                                    Button("Chat outline", systemImage: "list.bullet") { outlinePresented = true }
                                        .disabled(store.currentChat.messages.isEmpty)
                                    Menu("Reply style", systemImage: "textformat.size") {
                                        ForEach(ReplyStyle.allCases) { style in
                                            Button { store.setReplyStyle(style) } label: {
                                                if store.currentChat.selectedReplyStyle == style { Label(style.rawValue, systemImage: "checkmark") }
                                                else { Text(style.rawValue) }
                                            }
                                        }
                                    }
                                    Button("Find in Chat", systemImage: "magnifyingglass") { searchPresented = true }
                                    if let parentID = store.currentChat.parentChatID, store.conversations.contains(where: { $0.id == parentID }) {
                                        Button("Original Chat", systemImage: "arrow.uturn.backward") { store.openMessage(chatID: parentID, messageID: store.currentChat.parentMessageID) }
                                    }
                                    Button("Library", systemImage: "books.vertical") { libraryPresented = true }
                                    Divider()
                                    Button("Delete Chat…", systemImage: "trash", role: .destructive) { deleting = true }
                                        .disabled(store.currentChat.isEmpty || store.currentTask != nil)
                                }
                                .accessibilityIdentifier("chat-options")
                            }
                        }
                }
                .accessibilityHidden(sidebarShown)
                .overlay(alignment: .leading) {
                    if !sidebarShown {
                        Color.clear.frame(width: 20).contentShape(.rect)
                            .gesture(DragGesture(minimumDistance: 20).onEnded { value in
                                if value.translation.width > 50 && abs(value.translation.height) < 80 { showSidebar() }
                            })
                            .accessibilityHidden(true)
                    }
                }
                if sidebarShown {
                    Button("Dismiss sidebar") { sidebarShown = false }
                        .font(.body).labelStyle(.iconOnly)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(.black.opacity(0.22))
                        .foregroundStyle(.clear)
                        .ignoresSafeArea()
                        .accessibilityIdentifier("close-sidebar-backdrop")
                    SidebarView(close: { sidebarShown = false }, openSettings: {
                        sidebarShown = false; settingsPresented = true
                    }, openLibrary: {
                        sidebarShown = false; libraryPresented = true
                    }, openDevice: {
                        sidebarShown = false; devicePresented = true
                    })
                    .frame(width: typeSize.isAccessibilitySize ? geometry.size.width - 20 : min(360, geometry.size.width - 48))
                    .frame(maxHeight: .infinity)
                    .background {
                        Color("Background").ignoresSafeArea(.container, edges: .vertical)
                    }
                    .transition(reduceMotion ? .opacity : .move(edge: .leading))
                    .simultaneousGesture(DragGesture(minimumDistance: 30).onEnded { value in
                        if value.translation.width < -60 && abs(value.translation.height) < 60 { sidebarShown = false }
                    })
                    .accessibilityAction(.escape) { sidebarShown = false }
                }
            }
            .animation(reduceMotion ? nil : .smooth(duration: 0.22), value: sidebarShown)
        }
        .sheet(isPresented: $outlinePresented) { ChatOutlineView(chatID: store.selectedChatID) }
        .sheet(item: $editingProject) { ProjectEditor(project: $0) }
        .sheet(isPresented: $searchPresented) { ChatSearchView(chatID: store.selectedChatID) }
        .sheet(isPresented: $libraryPresented) { LibraryView() }
        .sheet(isPresented: $settingsPresented) { SettingsView() }
        .sheet(isPresented: $devicePresented) {
            NavigationStack {
                DeviceView().navigationTitle("Your CoCo").navigationBarTitleDisplayMode(.inline)
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { devicePresented = false } } }
            }
        }
        .alert("Rename chat", isPresented: $renaming) {
            TextField("Chat name", text: $proposedTitle)
            Button("Save") { store.renameChat(proposedTitle) }
            Button("Cancel", role: .cancel) { }
        }
        .confirmationDialog("Delete this chat and its local attachments?", isPresented: $deleting, titleVisibility: .visible) {
            Button("Delete chat", role: .destructive) { speech.stop(); store.deleteChat() }
        }
        .alert("Couldn’t complete the change", isPresented: Binding(
            get: { store.errorMessage != nil }, set: { if !$0 { store.errorMessage = nil } }
        )) { Button("OK") { store.errorMessage = nil } } message: { Text(store.errorMessage ?? "") }
        .task { await account.restore() }
        .task(id: store.activeTask?.id) {
            if let id = store.activeTask?.id { await store.finishPreparation(id: id) }
        }
        .onChange(of: notifications.pending, initial: true) { _, value in
            guard let value else { return }
            sidebarShown = false; outlinePresented = false; libraryPresented = false; searchPresented = false; settingsPresented = false; devicePresented = false
            store.openMessage(chatID: value.chatID, messageID: value.messageID)
            notifications.pending = nil
        }
        .task(id: phase) {
            if phase == .active { store.refresh() }
            else if phase == .background { speech.stop(); reading.stop(); store.stopGeneration(); store.saveDraft() }
        }
    }

    private func showSidebar() { speech.stop(); sidebarShown = true }
}
