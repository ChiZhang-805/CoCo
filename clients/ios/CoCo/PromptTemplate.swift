import Foundation

struct PromptTemplate {
    enum Issue: LocalizedError {
        case invalid, tooMany, missing, tooLong
        var errorDescription: String? {
            switch self {
            case .invalid: "Use {{field name}} with 1–40 letters, numbers, spaces, underscores or hyphens."
            case .tooMany: "Use up to 8 different fields."
            case .missing: "Fill in every field before inserting the draft."
            case .tooLong: "Keep the filled prompt within 20,000 characters."
            }
        }
    }
    private enum Part { case text(String), field(String) }
    private var parts: [Part] = []
    private(set) var fields: [String] = []

    init(_ text: String) throws {
        var remaining = text[...]
        while let start = remaining.range(of: "{{") {
            let prefix = String(remaining[..<start.lowerBound])
            guard !prefix.contains("}}"), let end = remaining[start.upperBound...].range(of: "}}") else { throw Issue.invalid }
            parts.append(.text(prefix))
            let field = remaining[start.upperBound..<end.lowerBound].trimmingCharacters(in: .whitespacesAndNewlines)
            let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: " _-"))
            guard !field.isEmpty, field.count <= 40, field.unicodeScalars.allSatisfy({ allowed.contains($0) }) else { throw Issue.invalid }
            if !fields.contains(field) { fields.append(field) }
            guard fields.count <= 8 else { throw Issue.tooMany }
            parts.append(.field(field)); remaining = remaining[end.upperBound...]
        }
        guard !remaining.contains("}}") else { throw Issue.invalid }
        parts.append(.text(String(remaining)))
    }

    func render(_ values: [String: String]) throws -> String {
        var result = ""
        for part in parts {
            switch part {
            case .text(let text): result += text
            case .field(let name):
                guard let value = values[name]?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else { throw Issue.missing }
                result += value
            }
        }
        guard result.count <= 20_000 else { throw Issue.tooLong }
        return result
    }
}
