import Foundation
import PDFKit
import Vision
import UniformTypeIdentifiers

actor AttachmentTextExtractor {
    static let shared = AttachmentTextExtractor()
    struct Result: Sendable { let text: String; let note: String }
    func extract(_ file: ChatAttachment) throws -> Result {
        let type = UTType(file.contentType)
        var text = ""
        var note = "Extracted on this iPhone. Review before inserting."
        if type?.conforms(to: .pdf) == true {
            guard let document = PDFDocument(url: file.url) else { throw ExtractionError.unreadable }
            let limit = min(document.pageCount, 20)
            text = (0..<limit).compactMap { document.page(at: $0)?.string }.joined(separator: "\n\n")
            note = "Text from the first \(limit) PDF pages. Scanned pages need image OCR."
        } else if type?.conforms(to: .image) == true {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.automaticallyDetectsLanguage = true
            request.usesLanguageCorrection = true
            try VNImageRequestHandler(url: file.url).perform([request])
            text = request.results?.compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n") ?? ""
            note = "Recognized on this iPhone. OCR can make mistakes; review the text."
        } else {
            let data = try Data(contentsOf: file.url)
            guard let decoded = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .utf16) else { throw ExtractionError.unreadable }
            text = decoded
        }
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw ExtractionError.noText }
        if text.count > 20_000 { text = String(text.prefix(20_000)); note += " Limited to 20,000 characters." }
        return Result(text: text, note: note)
    }
    enum ExtractionError: LocalizedError {
        case unreadable, noText
        var errorDescription: String? { self == .unreadable ? "This file could not be read." : "No readable text found. Try a clear image or a text-based PDF." }
    }
}
