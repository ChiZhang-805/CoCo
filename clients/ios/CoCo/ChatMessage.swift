import Foundation

struct ChatMessage: Codable, Identifiable, Equatable {
    enum Role: String, Codable { case user, assistant }
    let id: UUID
    let role: Role
    var text: String
    let createdAt: Date
    var taskID: UUID?
    var isSaved: Bool?
    var source: String?
    var generationState: String?
    var model: String?
    var failure: String?
    var reference: MessageReference?
    var attachments: [ChatAttachment] = []
}
