import Foundation

struct ChatProject: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var instructions: String
    var notes: [ProjectNote]?
}
