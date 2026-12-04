import Foundation

struct SavedPrompt: Codable, Identifiable, Equatable {
    var id = UUID()
    var title: String
    var text: String

    static var starters: [SavedPrompt] {
        [SavedPrompt(title: "Plan my day", text: "Help me plan today. First ask about my priorities, available time, and any fixed commitments. Then propose a realistic plan."),
         SavedPrompt(title: "Compare options", text: "Help me choose between a few options. Ask what matters most to me, then compare the trade-offs and suggest a next step."),
         SavedPrompt(title: "Draft a reply", text: "Help me write a clear, concise reply. Ask me for the message, the recipient, and the tone I want.")]
    }
}
