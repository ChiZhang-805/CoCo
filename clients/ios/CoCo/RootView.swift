import SwiftUI

struct RootView: View {
    @Environment(TaskStore.self) private var store
    @Environment(SpeechInput.self) private var speech
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var sidebarShown = false
    @State private var settingsPresented = false
    @State private var devicePresented = false
    @State private var renaming = false
    @State private var deleting = false
    @State private var proposedTitle = ""

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                NavigationStack {
                    AskView(isObscured: sidebarShown)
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
                    }, openDevice: {
                        sidebarShown = false; devicePresented = true
                    })
                    .frame(width: typeSize.isAccessibilitySize ? geometry.size.width - 20 : min(360, geometry.size.width - 48))
                    .frame(maxHeight: .infinity)
                    .background(Color("Background"))
                    .clipShape(.rect(bottomTrailingRadius: 26, topTrailingRadius: 26))
                    .shadow(color: .black.opacity(0.12), radius: 20, x: 8)
                    .transition(reduceMotion ? .opacity : .move(edge: .leading))
                    .simultaneousGesture(DragGesture(minimumDistance: 30).onEnded { value in
                        if value.translation.width < -60 && abs(value.translation.height) < 60 { sidebarShown = false }
                    })
                    .accessibilityAction(.escape) { sidebarShown = false }
                }
            }
            .animation(reduceMotion ? nil : .smooth(duration: 0.22), value: sidebarShown)
        }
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
        .task(id: phase) {
            if phase == .active { store.refresh() }
            else if phase == .background { speech.stop(); store.saveDraft() }
        }
    }

    private func showSidebar() { speech.stop(); sidebarShown = true }
}
