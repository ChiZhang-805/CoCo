import SwiftUI

struct AuthGateView: View {
    @Environment(DroneDreamAccount.self) private var account
    @Environment(\.scenePhase) private var phase

    var body: some View {
        Group {
            if account.restoring {
                ProgressView("Signing in…").frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color("Background"))
            } else if account.authenticated, let user = account.user {
                AuthenticatedWorkspace(ownerID: user.id).id(user.id)
            } else {
                LoginView()
            }
        }
        .task { await account.restore() }
        .onChange(of: phase) { _, value in
            if value == .active && !account.restoring { Task { await account.restore() } }
        }
    }
}

private struct AuthenticatedWorkspace: View {
    @State private var store: TaskStore
    @State private var ai: AISettings
    @State private var speech = SpeechInput()
    @State private var reading = ReadingController()

    init(ownerID: UUID) {
        _store = State(initialValue: TaskStore(ownerID: ownerID))
        _ai = State(initialValue: AISettings(ownerID: ownerID))
    }

    var body: some View {
        RootView().environment(store).environment(ai).environment(speech).environment(reading)
            .onDisappear {
                speech.stop(); reading.stop(); store.stopGeneration(); store.saveDraft()
                store.pauseReminders()
            }
    }
}
