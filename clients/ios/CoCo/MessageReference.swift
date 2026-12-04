import Foundation

struct MessageReference: Codable, Equatable {
    let chatID: UUID
    let messageID: UUID
    let author: String
    let text: String
    let isExcerpt: Bool

    init(chatID: UUID, message: ChatMessage) {
        self.chatID = chatID; messageID = message.id
        author = message.role == .user ? "You" : "CoCo"
        text = String(message.text.prefix(4_000)); isExcerpt = message.text.count > 4_000
    }
}

extension ChatMessage {
    var requestContent: String {
        guard let reference else { return text }
        return "Quoted reference from \(reference.author)\(reference.isExcerpt ? " (excerpt)" : ""):\n> " + reference.text.replacingOccurrences(of: "\n", with: "\n> ") + "\n\nCurrent message:\n" + text
    }
}
