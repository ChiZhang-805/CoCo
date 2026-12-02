import Foundation
import UniformTypeIdentifiers

actor AttachmentStorage {
    static let shared = AttachmentStorage()
    static let limit = 20 * 1_024 * 1_024

    enum ImportError: LocalizedError {
        case tooLarge, unsupported
        var errorDescription: String? {
            switch self {
            case .tooLarge: "Choose a file smaller than 20 MB."
            case .unsupported: "Choose a photo, PDF, or text file."
            }
        }
    }

    func importFile(_ url: URL) throws -> ChatAttachment {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let values = try url.resourceValues(forKeys: [.fileSizeKey, .contentTypeKey, .isRegularFileKey])
        guard values.isRegularFile == true, let type = values.contentType,
              type.conforms(to: .image) || type.conforms(to: .pdf) || type.conforms(to: .plainText) else { throw ImportError.unsupported }
        guard (values.fileSize ?? 0) <= Self.limit else { throw ImportError.tooLarge }
        return try save(Data(contentsOf: url), name: url.lastPathComponent, type: type)
    }

    func save(_ data: Data, name: String, type: UTType) throws -> ChatAttachment {
        guard data.count <= Self.limit else { throw ImportError.tooLarge }
        let id = UUID()
        let folder = ChatAttachment.directory.appending(path: id.uuidString, directoryHint: .isDirectory)
        let filename = id.uuidString + "/" + URL(fileURLWithPath: name).lastPathComponent
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try data.write(to: ChatAttachment.directory.appending(path: filename), options: [.atomic, .completeFileProtectionUnlessOpen])
        return ChatAttachment(id: id, name: name, storedName: filename, byteCount: data.count, contentType: type.identifier)
    }

    func demoReceipt() throws -> ChatAttachment {
        let text = "CoCo — DEMO RECEIPT\nBoba milk tea · Regular\nStudent Center → Library entrance\nDemo total: CNY 18\nNot a purchase. No payment or merchant confirmation.\n"
        return try save(Data(text.utf8), name: "Demo receipt.txt", type: .plainText)
    }
}
