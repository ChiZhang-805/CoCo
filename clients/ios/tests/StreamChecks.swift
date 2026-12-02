import Foundation

@main struct StreamChecks {
    static func main() throws {
        func expect(_ condition: @autoclosure () -> Bool, _ message: String) throws {
            if !condition() { throw NSError(domain: message, code: 1) }
        }
        var decoder = AILineDecoder()
        var parser = AIStreamParser()
        var events: [AIStreamParser.Event] = []
        let stream = ": heartbeat\r\ndata: {\"choices\":[{\"delta\":{\"content\":\"你好 👋\"}}]}\r\n\r\ndata: {\"choices\":[]}\n\ndata: [DONE]\n\n"
        for byte in stream.utf8 {
            if let line = try decoder.consume(byte) {
                let event = try parser.consume(line)
                if event != .none { events.append(event) }
            }
        }
        try expect(events == [.text("你好 👋"), .done], "UTF-8, CRLF, heartbeat, usage and completion")
        var multiline = AIStreamParser()
        _ = try multiline.consume("data: {\"choices\":")
        _ = try multiline.consume("data: [{\"delta\":{\"content\":\"ok\"}}]}")
        let value = try multiline.consume("")
        try expect(value == .text("ok"), "Multi-line SSE frame")
        var malformed = AIStreamParser()
        _ = try malformed.consume("data: {\"error\":{\"message\":\"private provider details\"}}")
        do { _ = try malformed.consume(""); throw NSError(domain: "Expected rejection", code: 1) }
        catch AIError.malformed { }
        var config = AIConfiguration(); config.model = "configured-model"
        _ = try config.validatedURL()
        for endpoint in ["http://example.com/chat", "https://key@example.com/chat", "https://example.com/chat?key=private", "file:///secret"] {
            config.endpoint = endpoint
            do { _ = try config.validatedURL(); throw NSError(domain: "Unsafe endpoint accepted", code: 1) }
            catch AIError.configuration { }
        }
        let oldMessage = #"{"id":"11111111-1111-1111-1111-111111111111","role":"user","text":"Original","createdAt":0,"attachments":[]}"#
        let message = try JSONDecoder().decode(ChatMessage.self, from: Data(oldMessage.utf8))
        try expect(message.isSaved == nil && message.generationState == nil && message.text == "Original", "Existing message compatibility")
        let roundTrip = try JSONDecoder().decode(ChatMessage.self, from: JSONEncoder().encode(message))
        try expect(roundTrip == message, "Message round trip")
        print("PASS: SSE framing, Unicode, malformed provider errors, endpoint validation, and legacy message persistence")
    }
}
