import Foundation

enum ReplyStyle: String, CaseIterable, Identifiable {
    case automatic = "Default", concise = "Concise", balanced = "Balanced", detailed = "Detailed"
    var id: String { rawValue }
    func resolved(fallback: String) -> String { self == .automatic ? fallback : rawValue }
}

extension Conversation {
    var selectedReplyStyle: ReplyStyle { replyStyle.flatMap(ReplyStyle.init(rawValue:)) ?? .automatic }
}
