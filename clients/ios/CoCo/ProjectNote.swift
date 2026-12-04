import Foundation

struct ProjectNote: Codable, Identifiable, Equatable {
    var id = UUID()
    var title = ""
    var text = ""
    var isEnabled = true
}

extension ChatProject {
    var referenceContext: String {
        (notes ?? []).filter(\.isEnabled).map { "Reference: \($0.title)\n\($0.text)" }.joined(separator: "\n\n")
    }
    var notesAreValid: Bool {
        let values = notes ?? []
        return values.count <= 8 && values.reduce(0) { $0 + $1.text.count + $1.title.count } <= 8_000 && values.allSatisfy {
            !$0.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && $0.title.count <= 80 && !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }
}
