import Foundation
import UserNotifications

actor ReminderService {
    static let shared = ReminderService()

    enum ReminderError: LocalizedError {
        case permission, pastDate, limit
        var errorDescription: String? {
            switch self {
            case .permission: "Notifications are off. Enable them in iPhone Settings, or save this follow-up without a reminder."
            case .pastDate: "Choose a reminder time in the future."
            case .limit: "Complete or remove an existing reminder before scheduling another."
            }
        }
    }

    func schedule(_ item: FollowUp) async throws {
        guard let date = item.dueDate, date > .now else { throw ReminderError.pastDate }
        let center = UNUserNotificationCenter.current()
        let allowed = try await center.requestAuthorization(options: [.alert, .sound])
        guard allowed else { throw ReminderError.permission }
        let pending = await center.pendingNotificationRequests()
        guard pending.count < 60 || pending.contains(where: { $0.identifier == item.notificationID }) else { throw ReminderError.limit }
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
