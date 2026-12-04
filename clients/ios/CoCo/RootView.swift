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
    @State private var chatSettingsPresented = false
    @State private var devicePresented = false

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                NavigationStack {
                    AskView(isObscured: sidebarShown || chatSettingsPresented || settingsPresented || devicePresented || libraryPresented || searchPresented || outlinePresented)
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
                                    Button("Find in Chat", systemImage: "magnifyingglass") { searchPresented = true }
                                        .disabled(store.currentChat.messages.isEmpty)
                                    Button("Chat outline", systemImage: "list.bullet") { outlinePresented = true }
                                        .disabled(store.currentChat.messages.isEmpty)
                                    Button("Chat settings", systemImage: "slider.horizontal.3") { chatSettingsPresented = true }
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
        .sheet(isPresented: $chatSettingsPresented) { ChatSettingsView() }
        .sheet(isPresented: $searchPresented) { ChatSearchView(chatID: store.selectedChatID) }
        .sheet(isPresented: $libraryPresented) { LibraryView() }
        .sheet(isPresented: $settingsPresented) { SettingsView() }
        .sheet(isPresented: $devicePresented) {
            NavigationStack {
                DeviceView().navigationTitle("Your CoCo").navigationBarTitleDisplayMode(.inline)
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { devicePresented = false } } }
            }
        }
        .alert("Couldn’t complete the change", isPresented: Binding(
            get: { store.errorMessage != nil }, set: { if !$0 { store.errorMessage = nil } }
        )) { Button("OK") { store.errorMessage = nil } } message: { Text(store.errorMessage ?? "") }
        .onChange(of: notifications.pending, initial: true) { _, value in
            guard let value else { return }
            sidebarShown = false; outlinePresented = false; libraryPresented = false; searchPresented = false; settingsPresented = false; devicePresented = false
            store.openMessage(chatID: value.chatID, messageID: value.messageID)
            notifications.pending = nil
        }
        .task(id: phase) {
            if phase == .background { speech.stop(); reading.stop(); store.stopGeneration(); store.saveDraft() }
        }
    }

    private func showSidebar() { speech.stop(); sidebarShown = true }
}
