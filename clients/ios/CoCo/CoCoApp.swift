import SwiftUI

@main
struct CoCoApp: App {
    @State private var store = TaskStore()
    @State private var speech = SpeechInput()
    @State private var reading = ReadingController()
    @State private var ai = AISettings()
    @UIApplicationDelegateAdaptor(NotificationRouter.self) private var notifications

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(speech)
                .environment(reading)
                .environment(ai)
                .environment(notifications)
                .tint(Color("AccentColor"))

        }
    }
}
