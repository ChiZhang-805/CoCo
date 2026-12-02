import Foundation

struct FollowUp: Codable, Identifiable, Equatable {
    var id = UUID()
    var chatID: UUID
    var messageID: UUID?
    var title: String
    var createdAt = Date.now
    var dueDate: Date?
    var completedAt: Date?
    var reminderScheduled = false
    var notificationID: String { "coco.followup.\(id.uuidString)" }
}
