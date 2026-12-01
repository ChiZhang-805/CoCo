import SwiftUI

struct RootView: View {
    enum TabSelection: String { case ask, tasks, device }
    @Environment(TaskStore.self) private var store
    @Environment(SpeechInput.self) private var speech
    @Environment(\.scenePhase) private var phase
    @SceneStorage("selectedTab") private var selection = TabSelection.ask
    @State private var settingsPresented = false

    var body: some View {
        @Bindable var store = store
        TabView(selection: $selection) {
            Tab("Ask", systemImage: "bubble.left.and.bubble.right.fill", value: .ask) {
                NavigationStack {
                    AskView()
                        .navigationTitle("CoCo")
                        .toolbar {
                            ToolbarItem(placement: .topBarLeading) { DemoLabel() }
                            ToolbarItem(placement: .topBarTrailing) {
                                Button("Settings", systemImage: "slider.horizontal.3") { settingsPresented = true }
                            }
                        }
                }
            }
            Tab("Tasks", systemImage: "checklist", value: .tasks) {
                NavigationStack { TasksView().navigationTitle("Tasks") }
            }
            Tab("CoCo", systemImage: "airplane.circle.fill", value: .device) {
                NavigationStack { DeviceView().navigationTitle("Your CoCo") }
            }
        }
        .sheet(isPresented: $settingsPresented) { SettingsView() }
        .alert("Couldn’t save changes", isPresented: Binding(
            get: { store.errorMessage != nil },
            set: { if !$0 { store.errorMessage = nil } }
        )) {
            Button("OK") { store.errorMessage = nil }
        } message: { Text(store.errorMessage ?? "") }
        .task(id: phase) {
            if phase == .active {
                store.refresh()
                if store.activeTask?.status == .processing {
                    do { try await Task.sleep(for: .seconds(1)) } catch { return }
                    store.refresh()
                }
            } else if phase == .background {
                speech.stop()
                store.saveDraft()
            }
        }
    }
}
