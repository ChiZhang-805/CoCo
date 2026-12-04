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
        let list = "Overview\n- Review route\n2. Pack charger\n* [x] Call Sam\n- Review route\n```sh\n- ignore code\n```\n• Check weather"
        try expect(ChecklistSuggestions.from(list) == ["Review route", "Pack charger", "Call Sam", "Check weather"], "Checklist selection excludes prose and fenced code and deduplicates")
        try expect(ChecklistSuggestions.from((1...20).map { "- Step \($0)" }.joined(separator: "\n")).count == 12, "Checklist cap")
        try expect(ChecklistSuggestions.from("Plain prose").isEmpty, "No invented tasks from prose")
        let template = try PromptTemplate("Explain {{topic}} to {{ audience }}; revisit {{topic}}.")
        try expect(template.fields == ["topic", "audience"], "Fields ordered and deduplicated")
        let filled = try template.render(["topic": "{{audience}}", "audience": "students"])
        try expect(filled == "Explain {{audience}} to students; revisit {{audience}}.", "User values never recursively expanded")
        do { _ = try template.render(["topic": "x"]); throw NSError(domain: "Missing field accepted", code: 1) } catch PromptTemplate.Issue.missing { }
        for invalid in ["{{}}", "{{a", "x }}", "{{a!}}", "{{a{{b}}"] {
            do { _ = try PromptTemplate(invalid); throw NSError(domain: "Invalid placeholder accepted", code: 1) } catch PromptTemplate.Issue.invalid { }
        }
        do { _ = try PromptTemplate((1...9).map { "{{field\($0)}}" }.joined()); throw NSError(domain: "Too many fields accepted", code: 1) } catch PromptTemplate.Issue.tooMany { }
        do { _ = try template.render(["topic": String(repeating: "x", count: 20_000), "audience": "a"]); throw NSError(domain: "Oversized draft accepted", code: 1) } catch PromptTemplate.Issue.tooLong { }
        let reference = MessageReference(chatID: UUID(), message: message)
        var quoted = message; quoted.reference = reference; quoted.text = "Why?"
        try expect(quoted.requestContent.contains("> Original") && quoted.requestContent.hasSuffix("Why?"), "Actual model content includes quote and current question")
        let restoredQuote = try JSONDecoder().decode(ChatMessage.self, from: JSONEncoder().encode(quoted))
        try expect(restoredQuote == quoted, "Quote persistence")
        var long = message; long.text = String(repeating: "👨‍👩‍👧‍👦", count: 4_001)
        let excerpt = MessageReference(chatID: UUID(), message: long)
        try expect(excerpt.isExcerpt && excerpt.text.count == 4_000, "Excerpt bound preserves graphemes")
        let legacyProject = #"{"id":"11111111-1111-1111-1111-111111111111","name":"Original","instructions":"Keep concise"}"#
        var project = try JSONDecoder().decode(ChatProject.self, from: Data(legacyProject.utf8))
        try expect(project.notes == nil && project.referenceContext.isEmpty, "Legacy projects remain readable")
        project.notes = [ProjectNote(title: "Route", text: "Use east gate"), ProjectNote(title: "Private", text: "Excluded", isEnabled: false)]
        try expect(project.notesAreValid && project.referenceContext.contains("east gate") && !project.referenceContext.contains("Excluded"), "Disabled notes never included")
        project.notes?.append(ProjectNote(title: "Large", text: String(repeating: "a", count: 8_000)))
        try expect(!project.notesAreValid, "Project context budget counts disabled notes and titles")
        var calendar = Calendar(identifier: .gregorian); calendar.timeZone = TimeZone(identifier: "America/New_York")!
        let now = calendar.date(from: DateComponents(year: 2026, month: 3, day: 8, hour: 12))!
        let midnight = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))!
        let chatID = UUID()
        let agenda = [FollowUp(chatID: chatID, title: "Overdue", dueDate: now.addingTimeInterval(-60)), FollowUp(chatID: chatID, title: "Today", dueDate: now.addingTimeInterval(60)), FollowUp(chatID: chatID, title: "Tomorrow", dueDate: midnight), FollowUp(chatID: chatID, title: "Anytime"), FollowUp(chatID: chatID, title: "Done", completedAt: now)]
        try expect(FollowUpAgenda.groups(agenda, scope: .today, now: now, calendar: calendar).flatMap(\.items).map(\.title) == ["Overdue", "Today"], "Today includes overdue, excludes next day across DST")
        try expect(FollowUpAgenda.groups(agenda, scope: .all, now: now, calendar: calendar).map(\.title) == ["Overdue", "Today", "Upcoming", "Anytime", "Completed"], "Agenda groups complete and unscheduled separately")
        let mixed = agenda + [FollowUp(chatID: chatID, title: "Older completion", dueDate: now.addingTimeInterval(120), completedAt: now.addingTimeInterval(-60)), FollowUp(chatID: chatID, title: "Newer completion", dueDate: now.addingTimeInterval(-120), completedAt: now.addingTimeInterval(60))]
        try expect(FollowUpAgenda.groups(Array(mixed.reversed()), scope: .all, now: now, calendar: calendar).last?.items.map(\.title) == ["Newer completion", "Done", "Older completion"], "Completion order remains stable among mixed dated and undated tasks")
        let legacyChat = #"{"id":"11111111-1111-1111-1111-111111111111","title":"Old chat","createdAt":0,"updatedAt":0,"isPinned":false,"draft":"Preserved","attachments":[],"messages":[]}"#
        var chat = try JSONDecoder().decode(Conversation.self, from: Data(legacyChat.utf8))
        try expect(chat.selectedReplyStyle == .automatic && chat.draft == "Preserved", "Legacy chats retain draft and default style")
        chat.replyStyle = "Future style"
        try expect(chat.selectedReplyStyle.resolved(fallback: "Concise") == "Concise", "Unknown styles fall back to saved global preference")
        chat.replyStyle = ReplyStyle.detailed.rawValue
        let restoredChat = try JSONDecoder().decode(Conversation.self, from: JSONEncoder().encode(chat))
        try expect(restoredChat.selectedReplyStyle.resolved(fallback: "Concise") == "Detailed", "Per-chat style survives persistence and overrides global setting")
        try expect(RefineAction.translate.instruction(language: "  French  ").contains("into French."), "Translation instruction trims language")
        try expect(RefineAction.steps.instruction().contains("Do not invent"), "Refinement does not claim task execution")
        try expect(AuthFailure(code: "invalid_credentials", status: 400).localizedDescription.contains("Email or password"), "Authentication errors do not mention model keys")
        try expect(AuthFailure(code: "email_not_confirmed", status: 400).localizedDescription.contains("Confirm"), "Email confirmation is actionable")
        try expect(AuthFailure(code: "refresh_token_not_found", status: 400).endsSession, "Expired refresh returns to sign-in")
        var legacy = Conversation()
        legacy.draft = "Keep my own draft"
        legacy.messages = [ChatMessage(id: UUID(), role: .user, text: "Real question", createdAt: .now), ChatMessage(id: UUID(), role: .assistant, text: "Canned", createdAt: .now, source: "local"), ChatMessage(id: UUID(), role: .assistant, text: "Simulated", createdAt: .now, taskID: UUID()), ChatMessage(id: UUID(), role: .assistant, text: "Actual response", createdAt: .now, source: "ai", generationState: "complete")]
        let clean = ChatArchive(conversations: [legacy]).restoredChats()[0]
        try expect(clean.messages.map(\.text) == ["Real question", "Actual response"] && clean.draft == legacy.draft, "Migration removes synthetic messages and retains real text")
        print("PASS: templates, quoted context, note privacy/budgets, agenda/DST, legacy persistence, checklist and SSE")
    }
}
