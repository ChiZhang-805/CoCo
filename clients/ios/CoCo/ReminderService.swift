import Foundation
import UserNotifications

actor ReminderService {
    static let shared = ReminderService()

    enum ReminderError: LocalizedError {
        case permission, pastDate
        var errorDescription: String? {
            switch self {
            case .permission: "Notifications are off. Enable them in iPhone Settings, or save this follow-up without a reminder."
            case .pastDate: "Choose a reminder time in the future."
            }
        }
    }

    func schedule(_ item: FollowUp) async throws {
        guard let date = item.dueDate, date > .now else { throw ReminderError.pastDate }
        let center = UNUserNotificationCenter.current()
        let allowed = try await center.requestAuthorization(options: [.alert, .sound])
        guard allowed else { throw ReminderError.permission }
        let content = UNMutableNotificationContent()
        content.title = "Follow-up"
        content.body = item.title
        content.sound = .default
        content.userInfo = ["chatID": item.chatID.uuidString, "messageID": item.messageID?.uuidString ?? ""]
        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        try await center.add(UNNotificationRequest(identifier: item.notificationID, content: content,
                                                  trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
    }

    func cancel(_ item: FollowUp) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [item.notificationID])
        center.removeDeliveredNotifications(withIdentifiers: [item.notificationID])
    }
}
