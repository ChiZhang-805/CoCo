import Foundation

enum RefineAction: String, CaseIterable, Identifiable {
    case shorter = "Make shorter", explain = "Explain simply", steps = "Turn into steps", translate = "Translate"
    var id: String { rawValue }
    func instruction(language: String = "English") -> String {
        switch self {
        case .shorter: "Rewrite the quoted text more concisely. Preserve its meaning and important details."
        case .explain: "Explain the quoted text in plain language, with a short concrete example when useful."
        case .steps: "Turn the quoted text into clear, ordered next steps. Do not invent completed actions or missing facts."
        case .translate: "Translate the quoted text into \(language.trimmingCharacters(in: .whitespacesAndNewlines)). Preserve names, numbers and formatting."
        }
    }
}
