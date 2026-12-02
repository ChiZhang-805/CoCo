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

        }
    }
}
