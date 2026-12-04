import Foundation

struct ChatAttachment: Codable, Identifiable, Equatable, Sendable {
    let id: UUID
    let name: String
    let storedName: String
    let byteCount: Int
    let contentType: String

    var url: URL { Self.directory.appending(path: storedName) }
    var sizeLabel: String { ByteCountFormatter.string(fromByteCount: Int64(byteCount), countStyle: .file) }
    var symbol: String { contentType.hasPrefix("public.image") || ["public.jpeg", "public.png", "public.heic"].contains(contentType) ? "photo" : "doc" }
    static var directory: URL {
        URL.applicationSupportDirectory.appending(path: "CoCo", directoryHint: .isDirectory)
            .appending(path: ProcessInfo.processInfo.arguments.contains("--ui-testing") ? "TestAttachments" : "Attachments", directoryHint: .isDirectory)
    }
}
