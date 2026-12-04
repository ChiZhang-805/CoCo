import Foundation

/// Local list parsing only. Every proposed step remains editable and requires confirmation.
enum ChecklistSuggestions {
    static func from(_ text: String) -> [String] {
        var suggestions: [String] = []
        var insideCode = false
        for raw in text.prefix(60_000).components(separatedBy: .newlines) {
            let line = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.hasPrefix("```") || line.hasPrefix("~~~") { insideCode.toggle(); continue }
            guard !insideCode, let prefix = line.range(of: #"^(?:[-*•]\s+|\d+[.)]\s+)(?:\[[ xX]\]\s*)?"#, options: .regularExpression) else { continue }
            let value = String(line[prefix.upperBound...].prefix(200)).trimmingCharacters(in: .whitespacesAndNewlines)
            if !value.isEmpty && !suggestions.contains(value) { suggestions.append(value) }
            if suggestions.count == 12 { break }
        }
        return suggestions
    }
}
