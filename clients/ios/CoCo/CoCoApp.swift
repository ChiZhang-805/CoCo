import SwiftUI

@main
struct CoCoApp: App {
    @State private var store = TaskStore()
    @State private var speech = SpeechInput()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(speech)
                .tint(Color("AccentColor"))
                .transformEnvironment(\.accessibilityReduceMotion) { value in
                    if ProcessInfo.processInfo.arguments.contains("--ui-testing") && ProcessInfo.processInfo.arguments.contains("--reduce-motion") {
                        value = true
                    }
                }
        }
    }
}
