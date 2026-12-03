import Foundation

struct ChatArchive: Codable {
    var draft: String?
    var conversations: [Conversation]?
    var selectedChatID: UUID?
    var projects: [ChatProject]?
    var prompts: [SavedPrompt]?
    var followUps: [FollowUp]?

    func restoredChats() -> [Conversation] {
        (conversations ?? []).map { source in
            var chat = source
            // Older versions produced local assistant replies and task cards without a service result.
            chat.messages.removeAll { $0.taskID != nil || ($0.role == .assistant && $0.source == "local") }
            chat.attachments.removeAll { $0.name == "Demo receipt.txt" }
            for index in chat.messages.indices {
                chat.messages[index].attachments.removeAll { $0.name == "Demo receipt.txt" }
                if chat.messages[index].generationState == "streaming" {
                    chat.messages[index].generationState = "stopped"
                    chat.messages[index].failure = "Interrupted when CoCo closed. You can retry."
                }
            }
            return chat
        }
    }
}
