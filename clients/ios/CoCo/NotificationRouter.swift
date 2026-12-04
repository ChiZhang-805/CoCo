import UIKit
import UserNotifications
import Observation

@MainActor @Observable
final class NotificationRouter: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    struct Destination: Equatable { let chatID: UUID; let messageID: UUID? }
    var pending: Destination?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let info = response.notification.request.content.userInfo
        guard let chat = info["chatID"] as? String, let chatID = UUID(uuidString: chat) else { return }
        let messageID = (info["messageID"] as? String).flatMap(UUID.init(uuidString:))
        await MainActor.run { pending = Destination(chatID: chatID, messageID: messageID) }
    }
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions { [.banner, .sound] }
}
