import Foundation

enum AIError: LocalizedError {
    case configuration(String), http(Int), malformed, interrupted, empty, tooLong
    var errorDescription: String? {
        switch self {
        case .configuration(let message): message
        case .http(let status): "The provider returned HTTP \(status). Check the model, key, balance and endpoint in Settings."
        case .malformed: "This endpoint did not return a supported text stream. Use a Chat Completions endpoint."
        case .interrupted: "The connection ended before the reply finished. Your partial reply is saved."
        case .empty: "The provider returned no text. Try another model or retry."
        case .tooLong: "This request is too long. Shorten the latest message, quoted reference or project context."
        }
    }
}

struct AIRequestMessage: Encodable, Sendable {
    let role: String
    let content: String
}

/// Parses complete SSE frames, including multi-line data and a provider's terminal marker.
struct AIStreamParser {
    enum Event: Equatable { case text(String), done, none }
    private var lines: [String] = []
    mutating func consume(_ line: String) throws -> Event {
        if line.isEmpty {
            guard !lines.isEmpty else { return .none }
            let payload = lines.joined(separator: "\n"); lines.removeAll(keepingCapacity: true)
            if payload == "[DONE]" { return .done }
            struct Chunk: Decodable {
                struct Choice: Decodable {
                    struct Delta: Decodable { let content: String?; let refusal: String? }
                    let delta: Delta?
                }
                let choices: [Choice]?
            }
            guard let data = payload.data(using: .utf8),
                  let chunk = try? JSONDecoder().decode(Chunk.self, from: data), let choices = chunk.choices else { throw AIError.malformed }
            let text = choices.first?.delta?.content ?? choices.first?.delta?.refusal ?? ""
            return text.isEmpty ? .none : .text(text)
        }
        if line.hasPrefix("data:") {
            let data = String(line.dropFirst(5))
            guard lines.reduce(0, { $0 + $1.utf8.count }) + data.utf8.count <= 1_048_576 else { throw AIError.malformed }
            lines.append(data.hasPrefix(" ") ? String(data.dropFirst()) : data)
        }
        return .none
    }
}

final class AIRedirectGuard: NSObject, URLSessionTaskDelegate, Sendable {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

actor AIClient {
    static let shared = AIClient()

    func stream(configuration: AIConfiguration, key: String, messages: [AIRequestMessage],
                onText: @escaping @MainActor @Sendable (String) -> Void) async throws {
        let url = try configuration.validatedURL()
        struct Body: Encodable { let model: String; let messages: [AIRequestMessage]; let stream = true }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer " + key, forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        request.httpBody = try JSONEncoder().encode(Body(model: configuration.model, messages: messages))
        let settings = URLSessionConfiguration.ephemeral
        settings.timeoutIntervalForRequest = 60
        settings.timeoutIntervalForResource = 300
        settings.httpShouldSetCookies = false
        let session = URLSession(configuration: settings, delegate: AIRedirectGuard(), delegateQueue: nil)
        defer { session.invalidateAndCancel() }
        let (bytes, response) = try await session.bytes(for: request)
        guard let response = response as? HTTPURLResponse else { throw AIError.malformed }
        guard response.statusCode == 200 else { throw AIError.http(response.statusCode) }
        guard response.mimeType == "text/event-stream" else { throw AIError.malformed }
        var parser = AIStreamParser()
        var received = false
        var count = 0
        var decoder = AILineDecoder()
        for try await byte in bytes {
            try Task.checkCancellation()
            guard let line = try decoder.consume(byte) else { continue }
            switch try parser.consume(line) {
            case .text(let text):
                count += text.count
                guard count <= 200_000 else { throw AIError.configuration("Reply limit reached. The partial reply has been kept.") }
                received = true
                await onText(text)
            case .done:
                guard received else { throw AIError.empty }
                return
            case .none: break
            }
        }
        if let final = try decoder.finish() { _ = try parser.consume(final) }
        if try parser.consume("") == .done, received { return }
        throw AIError.interrupted
    }
}

/// Preserve blank SSE separators and UTF-8 scalars across arbitrary network chunks.
struct AILineDecoder {
    private var buffer: [UInt8] = []
    mutating func consume(_ byte: UInt8) throws -> String? {
        if byte == 10 { return try finish() ?? "" }
        guard buffer.count < 1_048_576 else { throw AIError.malformed }
        buffer.append(byte)
        return nil
    }
    mutating func finish() throws -> String? {
        guard !buffer.isEmpty else { return nil }
        if buffer.last == 13 { buffer.removeLast() }
        guard let line = String(bytes: buffer, encoding: .utf8) else { throw AIError.malformed }
        buffer.removeAll(keepingCapacity: true)
        return line
    }
}
