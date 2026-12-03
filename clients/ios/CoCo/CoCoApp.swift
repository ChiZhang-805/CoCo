import SwiftUI

@main
struct CoCoApp: App {
    @State private var account = DroneDreamAccount()
    @UIApplicationDelegateAdaptor(NotificationRouter.self) private var notifications

    var body: some Scene {
        WindowGroup {
            AuthGateView()
                .environment(account)
                .environment(notifications)
                .tint(Color("AccentColor"))
        }
    }
}
