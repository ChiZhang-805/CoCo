import Foundation

struct Conversation: Codable, Identifiable, Equatable {
    var id = UUID()
    var title = "New chat"
    var createdAt = Date.now
    var updatedAt = Date.now
    var isPinned = false
    var parentChatID: UUID?
    var parentMessageID: UUID?
    var projectID: UUID?
    var archivedAt: Date?
    var replyStyle: String?
    var draftReference: MessageReference?
    var draft = ""
    var attachments: [ChatAttachment] = []
    var messages: [ChatMessage] = []

    var taskIDs: [UUID] { messages.compactMap(\.taskID) }
    var isEmpty: Bool { messages.isEmpty && draft.isEmpty && attachments.isEmpty && draftReference == nil }
}
