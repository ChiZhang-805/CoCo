import XCTest

@MainActor
final class CoCoUITests: XCTestCase {
    private func launch(reset: Bool = true) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing"] + (reset ? ["--reset"] : [])
        app.launch()
        XCTAssertTrue(app.buttons["open-sidebar"].waitForExistence(timeout: 15))
        return app
    }

    private func field(_ app: XCUIApplication) -> XCUIElement {
        app.textFields["request-field"].exists ? app.textFields["request-field"] : app.textViews["request-field"]
    }

    private func reveal(_ element: XCUIElement, in scroll: XCUIElement, above footer: XCUIElement? = nil) {
        let bottom = min(scroll.frame.maxY, footer?.frame.minY ?? scroll.frame.maxY)
        for _ in 0..<7 {
            if element.exists && element.isHittable && element.frame.minY >= scroll.frame.minY && element.frame.maxY < bottom { return }
            if element.exists && element.frame.minY < scroll.frame.minY { scroll.swipeDown() }
            else { scroll.swipeUp() }
        }
        XCTAssertTrue(element.isHittable)
        XCTAssertLessThan(element.frame.maxY, bottom)
    }

    private func renameChat(_ app: XCUIApplication, to title: String) {
        app.buttons["chat-options"].tap()
        app.buttons["Rename Chat…"].tap()
        XCTAssertTrue(app.alerts["Rename chat"].waitForExistence(timeout: 15))
        let rename = app.alerts["Rename chat"].textFields.firstMatch
        XCTAssertTrue(rename.waitForExistence(timeout: 15))
        rename.tap()
        rename.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: (rename.value as? String ?? "").count))
        rename.typeText(title)
        app.alerts.buttons["Save"].tap()
    }

    private func capture(_ name: String) {
        Thread.sleep(forTimeInterval: 1)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testReaderRefinementAndStyle() throws {
        let app = launch()
        let source = "Campus plan\n\nMeet at the east gate. Bring a charger and check the weather."
        field(app).tap(); field(app).typeText(source); app.buttons["submit-task"].tap()
        let action = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "message-actions-")).firstMatch
        XCTAssertTrue(action.waitForExistence(timeout: 5))
        action.tap(); app.buttons["Read message"].tap()
        XCTAssertTrue(app.buttons["reader-options"].waitForExistence(timeout: 5))
        capture("message-reader")
        app.buttons["reader-options"].tap(); app.buttons["Original text"].tap()
        XCTAssertTrue(app.staticTexts["reader-original"].waitForExistence(timeout: 5))
        app.buttons["reader-options"].tap(); app.buttons["Copy text"].tap()
        app.buttons["reader-options"].tap()
        XCTAssertTrue(app.buttons["Copied"].waitForExistence(timeout: 5))
        app.tapCoordinate(x: 0.1, y: 0.85)
        app.navigationBars["Read message"].buttons["Done"].tap()
        app.buttons["chat-options"].tap(); app.buttons["Reply style"].tap(); app.buttons["Detailed"].tap()
        XCTAssertTrue(app.staticTexts["Detailed replies"].waitForExistence(timeout: 5))
        field(app).tap(); field(app).typeText("Keep this original draft")
        app.scrollViews["chat-scroll"].tap()
        action.tap(); app.buttons["Refine message…"].tap()
        let actionPicker = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Action,")).firstMatch
        XCTAssertTrue(actionPicker.waitForExistence(timeout: 5))
        actionPicker.tap(); app.buttons["Explain simply"].tap()
        capture("refine-message")
        XCTAssertTrue((app.textViews["refine-instructions"].value as? String ?? "").contains("plain language"))
        app.buttons["create-refinement"].tap()
        XCTAssertTrue((field(app).value as? String ?? "").contains("plain language"))
        XCTAssertTrue(app.staticTexts["Detailed replies"].exists)
        XCTAssertFalse(app.otherElements["ai-streaming"].exists)
        capture("refinement-draft")
        app.terminate()
        let restored = launch(reset: false)
        XCTAssertTrue((field(restored).value as? String ?? "").contains("plain language"))
        XCTAssertTrue(restored.staticTexts["Detailed replies"].exists)
        restored.buttons["chat-options"].tap(); restored.buttons["Original Chat"].tap()
        XCTAssertTrue((field(restored).value as? String ?? "").contains("Keep this original draft"))
    }

    func testChatOutlineNavigation() throws {
        let app = launch()
        field(app).tap(); field(app).typeText("First stop: library entrance"); app.buttons["submit-task"].tap()
        field(app).tap(); field(app).typeText("Second stop: student center"); app.buttons["submit-task"].tap()
        app.buttons["chat-options"].tap(); app.buttons["Chat outline"].tap()
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "outline-message-"))
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(rows.count, 2)
        capture("chat-outline")
        app.buttons["Saved"].tap()
        XCTAssertTrue(app.staticTexts["No messages here"].waitForExistence(timeout: 5))
        app.buttons["Questions"].tap()
        app.searchFields.firstMatch.tap(); app.searchFields.firstMatch.typeText("library")
        XCTAssertEqual(rows.count, 1)
        rows.firstMatch.tap()
        XCTAssertTrue(app.buttons["chat-options"].waitForExistence(timeout: 5))
        let first = app.staticTexts["First stop: library entrance"]
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        XCTAssertTrue(first.isHittable)
    }

    func testNativePagesAndRecovery() throws {
        let app = launch()
        capture("chat-home")
        app.buttons["sample-task"].tap()
        field(app).tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        field(app).typeText(" ")
        capture("keyboard")
        app.buttons["submit-task"].tap()
        XCTAssertTrue(app.buttons["review-order"].waitForExistence(timeout: 10))
        XCTAssertGreaterThanOrEqual(app.buttons["review-order"].frame.height, 44)
        capture("task-ready")
        app.buttons["chat-options"].tap()
        XCTAssertTrue(app.buttons["Rename Chat…"].waitForExistence(timeout: 5))
        capture("chat-menu")
        // Dismiss below the expanded menu; its middle now contains real actions.
        app.tapCoordinate(x: 0.1, y: 0.95)
        app.buttons["open-sidebar"].tap()
        XCTAssertTrue(app.textFields["search-chats"].waitForExistence(timeout: 5))
        capture("sidebar")
        XCTAssertGreaterThan(app.buttons["sidebar-settings"].frame.minY, app.frame.height * 0.75)
        XCTAssertGreaterThanOrEqual(app.buttons["new-chat"].frame.height, 44)
        XCTAssertGreaterThanOrEqual(app.buttons["Close sidebar"].frame.height, 44)
        app.buttons["Close sidebar"].tap()
        let scroll = app.scrollViews["chat-scroll"]
        reveal(app.buttons["Task details"], in: scroll)
        XCTAssertGreaterThanOrEqual(app.buttons["Task details"].frame.height, 44)
        app.buttons["Task details"].tap()
        reveal(app.staticTexts["task-identity"], in: scroll)
        let identity = app.staticTexts["task-identity"].label
        XCTAssertTrue(identity.contains("Simulation"))
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(app.staticTexts["task-identity"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.staticTexts["task-identity"].label, identity)
        capture("restored")
        reveal(app.buttons["review-order"], in: scroll)
        app.buttons["review-order"].tap()
        XCTAssertTrue(app.buttons["confirm-order"].waitForExistence(timeout: 15))
        capture("review")
        app.buttons["confirm-order"].tap()
        XCTAssertTrue(app.staticTexts["Awaiting merchant"].waitForExistence(timeout: 5))
        capture("confirmed")
        app.terminate()
        let relaunched = launch(reset: false)
        XCTAssertTrue(relaunched.staticTexts["Awaiting merchant"].waitForExistence(timeout: 10))
        XCTAssertFalse(relaunched.buttons["review-order"].exists)
        relaunched.buttons["open-sidebar"].tap()
        relaunched.buttons["Your CoCo"].tap()
        XCTAssertTrue(relaunched.staticTexts["No robot connected"].waitForExistence(timeout: 5))
        capture("device")
    }

    func testChatHistoryAndAttachments() throws {
        let app = launch()
        app.buttons["sample-task"].tap()
        // Start the cold simulator keyboard through the composer before opening a text-entry alert.
        field(app).tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 15))
        field(app).typeText(" ")
        renameChat(app, to: "Campus pickup")
        app.buttons["add-attachment"].tap()
        capture("attachment-menu")
        app.buttons["Choose File…"].tap()
        // The system document provider starts in a separate process on a cold simulator.
        XCTAssertTrue(app.buttons["Cancel"].waitForExistence(timeout: 60))
        capture("file-picker")
        app.buttons["Cancel"].tap()
        app.buttons["add-attachment"].tap()
        app.buttons["Demo Receipt"].tap()
        let preview = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Preview Demo receipt.txt")).firstMatch
        XCTAssertTrue(preview.waitForExistence(timeout: 10))
        capture("attachment-draft")
        app.terminate()
        let restored = launch(reset: false)
        let restoredPreview = restored.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Preview Demo receipt.txt")).firstMatch
        XCTAssertTrue(restoredPreview.waitForExistence(timeout: 10))
        XCTAssertTrue((field(restored).value as? String ?? "").contains("Student Center"))
        restoredPreview.tap()
        XCTAssertTrue(restored.buttons["QLOverlayDoneButtonAccessibilityIdentifier"].waitForExistence(timeout: 30))
        XCTAssertTrue(restored.textViews["CoCo — DEMO RECEIPT"].waitForExistence(timeout: 30))
        capture("attachment-preview")
        restored.buttons["QLOverlayDoneButtonAccessibilityIdentifier"].tap()
        restored.buttons["submit-task"].tap()
        XCTAssertTrue(restored.buttons["review-order"].waitForExistence(timeout: 10))
        // Open the drawer using the left-edge gesture, not the toolbar shortcut.
        let start = restored.coordinate(withNormalizedOffset: CGVector(dx: 0.01, dy: 0.45))
        let end = restored.coordinate(withNormalizedOffset: CGVector(dx: 0.72, dy: 0.45))
        start.press(forDuration: 0.1, thenDragTo: end)
        XCTAssertTrue(restored.buttons["new-chat"].waitForExistence(timeout: 5))
        XCTAssertTrue(restored.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Campus pickup")).firstMatch.exists)
        restored.buttons["new-chat"].tap()
        field(restored).tap()
        field(restored).typeText("Meet at the west entrance")
        restored.buttons["submit-task"].tap()
        XCTAssertTrue(restored.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Saved on this iPhone.")).firstMatch.waitForExistence(timeout: 5))
        renameChat(restored, to: "West entrance")
        restored.buttons["chat-options"].tap()
        restored.buttons["Pin Chat"].tap()
        restored.buttons["open-sidebar"].tap()
        XCTAssertTrue(restored.staticTexts["Pinned"].waitForExistence(timeout: 5))
        capture("sidebar-history")
        restored.buttons["filter-tasks"].tap()
        XCTAssertTrue(restored.staticTexts["Task chats"].waitForExistence(timeout: 5))
        XCTAssertFalse(restored.staticTexts["Pinned"].exists)
        restored.buttons["filter-tasks"].tap()
        XCTAssertTrue(restored.staticTexts["Pinned"].waitForExistence(timeout: 5))
        let search = restored.textFields["search-chats"]
        search.tap(); search.typeText("Milk tea")
        let history = restored.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Campus pickup")).firstMatch
        XCTAssertTrue(history.waitForExistence(timeout: 5))
        capture("history-search")
        history.tap()
        XCTAssertTrue(restored.buttons["review-order"].waitForExistence(timeout: 5))
        XCTAssertTrue(restored.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Preview Demo receipt.txt")).firstMatch.exists)
    }

    private func openLibrary(_ app: XCUIApplication) {
        let sidebar = app.buttons["open-sidebar"]
        XCTAssertTrue(sidebar.waitForExistence(timeout: 10))
        sidebar.tap()
        let library = app.buttons["open-library"]
        // A native sheet can still be completing dismissal when its underlying toolbar reappears.
        // Opening the drawer is idempotent; retry navigation only, never a save/send operation.
        if !library.waitForExistence(timeout: 5), sidebar.isHittable { sidebar.tap() }
        XCTAssertTrue(library.waitForExistence(timeout: 10))
        library.tap()
        XCTAssertTrue(app.navigationBars["Library"].waitForExistence(timeout: 5))
    }

    func testQuotedDraftAndTemplate() throws {
        let app = launch()
        field(app).tap(); field(app).typeText("Meet at the east gate.")
        app.buttons["submit-task"].tap()
        let action = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "message-actions-")).firstMatch
        reveal(action, in: app.scrollViews["chat-scroll"], above: app.otherElements["composer"])
        action.tap(); app.buttons["Reply with quote"].tap()
        XCTAssertTrue(app.buttons["remove-quote"].waitForExistence(timeout: 5))
        capture("quoted-draft")
        app.terminate()
        let restored = launch(reset: false)
        XCTAssertTrue(restored.buttons["remove-quote"].waitForExistence(timeout: 10))
        openLibrary(restored); restored.buttons["Prompts"].tap(); restored.buttons["library-add"].tap()
        restored.textFields["prompt-title"].tap(); restored.textFields["prompt-title"].typeText("Explain simply")
        restored.textViews["prompt-text"].tap(); restored.textViews["prompt-text"].typeText("Explain {{topic}} for {{audience}}.")
        restored.buttons["save-prompt"].tap()
        XCTAssertTrue(restored.buttons["Explain simply"].waitForExistence(timeout: 5))
        restored.buttons["Explain simply"].tap()
        XCTAssertTrue(restored.buttons["insert-template"].waitForExistence(timeout: 5))
        XCTAssertFalse(restored.buttons["insert-template"].isEnabled)
        capture("prompt-template")
        let topic = restored.textFields["template-field-topic"].exists ? restored.textFields["template-field-topic"] : restored.textViews["template-field-topic"]
        let audience = restored.textFields["template-field-audience"].exists ? restored.textFields["template-field-audience"] : restored.textViews["template-field-audience"]
        topic.tap(); topic.typeText("the route")
        audience.tap(); audience.typeText("a visitor")
        restored.buttons["insert-template"].tap()
        XCTAssertTrue(restored.buttons["insert-template"].waitForNonExistence(timeout: 10))
        XCTAssertTrue(restored.buttons["open-sidebar"].waitForExistence(timeout: 10))
        XCTAssertTrue((field(restored).value as? String ?? "").contains("Explain the route for a visitor."))
        XCTAssertTrue(restored.buttons["remove-quote"].exists)
        restored.buttons["submit-task"].tap()
        XCTAssertFalse(restored.buttons["remove-quote"].exists)
        XCTAssertTrue(restored.buttons.matching(identifier: "quoted-reference").firstMatch.waitForExistence(timeout: 5))
        capture("quoted-message")
    }

    func testProjectReferenceNotesAndAgenda() throws {
        let app = launch()
        openLibrary(app); app.buttons["Projects"].tap(); app.buttons["library-add"].tap()
        app.textFields["project-name"].tap(); app.textFields["project-name"].typeText("Campus guide")
        let add = app.buttons["add-project-note"]
        app.swipeUp(); XCTAssertTrue(add.waitForExistence(timeout: 5)); add.tap()
        XCTAssertTrue(app.buttons["keep-note"].waitForExistence(timeout: 5))
        capture("project-reference-editor")
        app.textFields["note-title"].tap(); app.textFields["note-title"].typeText("Meeting point")
        app.textViews["note-text"].tap(); app.textViews["note-text"].typeText("Use the east gate after 6 pm.")
        app.buttons["keep-note"].tap()
        XCTAssertTrue(app.buttons["keep-note"].waitForNonExistence(timeout: 10))
        app.buttons["save-project"].tap()
        XCTAssertTrue(app.buttons["save-project"].waitForNonExistence(timeout: 10))
        app.terminate()
        let restored = launch(reset: false)
        openLibrary(restored); restored.buttons["Projects"].tap()
        restored.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Campus guide")).firstMatch.tap()
        restored.swipeUp()
        XCTAssertTrue(restored.buttons["project-note"].waitForExistence(timeout: 5))
        capture("project-reference-notes")
        restored.buttons["project-note"].tap()
        XCTAssertTrue((restored.textViews["note-text"].value as? String ?? "").contains("east gate"))
        restored.navigationBars["Reference note"].buttons["Cancel"].tap()
        XCTAssertTrue(restored.buttons["keep-note"].waitForNonExistence(timeout: 10))
        restored.buttons["save-project"].tap()
        XCTAssertTrue(restored.buttons["save-project"].waitForNonExistence(timeout: 10))
        restored.buttons["Tasks"].tap(); restored.buttons["library-add"].tap()
        let title = restored.textFields["followup-title"].exists ? restored.textFields["followup-title"] : restored.textViews["followup-title"]
        title.tap(); title.typeText("Check the meeting point")
        let schedule = restored.switches["schedule-followup"]
        XCTAssertTrue(schedule.waitForExistence(timeout: 5))
        // The accessibility frame includes the label; target the actual switch thumb.
        schedule.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        XCTAssertEqual(schedule.value as? String, "1")
        XCTAssertTrue(restored.switches["Remind me"].waitForExistence(timeout: 5))
        XCTAssertEqual(restored.switches["Remind me"].value as? String, "0")
        restored.buttons["save-followup"].tap()
        XCTAssertTrue(restored.buttons["complete-followup"].waitForExistence(timeout: 5))
        XCTAssertFalse(restored.staticTexts["Anytime"].exists, "The date must survive saving and appear in the agenda")
        capture("followup-agenda")
        XCTAssertFalse(restored.alerts.firstMatch.exists, "Scheduling alone must not request notification permission")
        restored.buttons["complete-followup"].tap()
        restored.buttons["agenda-filter"].tap(); restored.buttons["Open"].tap()
        XCTAssertFalse(restored.buttons["complete-followup"].exists)
        restored.buttons["agenda-filter"].tap(); restored.buttons["Completed"].tap()
        XCTAssertTrue(restored.buttons["complete-followup"].waitForExistence(timeout: 5))
        XCTAssertEqual(restored.buttons["complete-followup"].label, "Reopen follow-up")
    }

    func testWorkspaceToolsAndPersistence() throws {
        let app = launch()
        openLibrary(app)
        app.buttons["Projects"].tap()
        app.buttons["library-add"].tap()
        app.textFields["project-name"].tap(); app.textFields["project-name"].typeText("Campus life")
        app.textViews["project-instructions"].tap(); app.textViews["project-instructions"].typeText("Keep plans practical and concise.")
        app.buttons["save-project"].tap()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Campus life")).firstMatch.waitForExistence(timeout: 5))
        capture("library-projects")
        app.buttons["Prompts"].tap()
        app.buttons["library-add"].tap()
        app.textFields["prompt-title"].tap(); app.textFields["prompt-title"].typeText("Plan a study break")
        app.textViews["prompt-text"].tap(); app.textViews["prompt-text"].typeText("Help me plan a short study break near campus.")
        app.buttons["save-prompt"].tap()
        capture("library-prompts")
        app.buttons["Plan a study break"].tap()
        XCTAssertTrue((field(app).value as? String ?? "").contains("study break"))
        app.buttons["submit-task"].tap()
        let actions = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "message-actions-"))
        XCTAssertTrue(actions.firstMatch.waitForExistence(timeout: 5))
        reveal(actions.firstMatch, in: app.scrollViews["chat-scroll"], above: app.otherElements["composer"])
        actions.firstMatch.tap()
        app.buttons["Save message"].tap()
        openLibrary(app)
        XCTAssertTrue(app.buttons["saved-message"].waitForExistence(timeout: 5))
        capture("library-saved")
        app.buttons["Tasks"].tap()
        app.buttons["library-add"].tap()
        let title = app.textFields["followup-title"].exists ? app.textFields["followup-title"] : app.textViews["followup-title"]
        title.tap(); title.typeText("Choose a place after class")
        app.buttons["save-followup"].tap()
        XCTAssertTrue(app.buttons["complete-followup"].waitForExistence(timeout: 5))
        capture("library-followups")
        app.buttons["complete-followup"].tap()
        app.terminate()
        let restored = launch(reset: false)
        openLibrary(restored)
        XCTAssertTrue(restored.buttons["saved-message"].waitForExistence(timeout: 5))
        restored.buttons["Tasks"].tap()
        XCTAssertEqual(restored.buttons["complete-followup"].label, "Reopen follow-up")
        restored.buttons["Projects"].tap()
        XCTAssertTrue(restored.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Campus life")).firstMatch.exists)
        restored.buttons["Done"].tap()
        let restoredActions = restored.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "message-actions-")).firstMatch
        reveal(restoredActions, in: restored.scrollViews["chat-scroll"], above: restored.otherElements["composer"])
        restoredActions.tap(); restored.buttons["Branch from here"].tap()
        restored.buttons["open-sidebar"].tap()
        XCTAssertTrue(restored.buttons.matching(NSPredicate(format: "label CONTAINS %@", "branch")).firstMatch.waitForExistence(timeout: 5))
        capture("sidebar-project-branch")
    }

    func testSavedMessageReopensAtOriginal() throws {
        let app = launch()
        app.buttons["sample-task"].tap(); app.buttons["submit-task"].tap()
        XCTAssertTrue(app.buttons["review-order"].waitForExistence(timeout: 10))
        let scroll = app.scrollViews["chat-scroll"]
        reveal(app.buttons["Task details"], in: scroll)
        app.buttons["Task details"].tap()
        let action = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "message-actions-")).firstMatch
        reveal(action, in: scroll, above: app.otherElements["composer"])
        action.tap(); app.buttons["Save message"].tap()
        // Add real inline follow-ups so the original can scroll beyond the visible reading area.
        for _ in 0..<3 {
            reveal(action, in: scroll, above: app.otherElements["composer"])
            action.tap(); app.buttons["Follow up…"].tap()
            app.buttons["save-followup"].tap()
        }
        let original = app.staticTexts.matching(identifier: "Pick up my milk tea at the Student Center and meet me at the library entrance.").firstMatch
        for _ in 0..<2 {
            openLibrary(app)
            app.buttons["saved-message"].tap()
            XCTAssertTrue(original.waitForExistence(timeout: 5))
            XCTAssertGreaterThanOrEqual(original.frame.minY, scroll.frame.minY)
            XCTAssertLessThan(original.frame.maxY, app.otherElements["composer"].frame.minY)
            let top = app.navigationBars["CoCo"].frame.maxY
            for _ in 0..<4 {
                if original.frame.maxY <= top { break }
                scroll.swipeUp()
            }
            XCTAssertLessThanOrEqual(original.frame.maxY, top)
        }
    }

    func testChatEditingSearchAndChecklist() throws {
        let app = launch()
        field(app).tap(); field(app).typeText("- Review the route\n- Pack the charger")
        app.buttons["submit-task"].tap()
        let action = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "message-actions-")).firstMatch
        reveal(action, in: app.scrollViews["chat-scroll"], above: app.otherElements["composer"])
        action.tap(); app.buttons["Make checklist…"].tap()
        XCTAssertTrue(app.buttons["save-checklist"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["save-checklist"].label, "Add 2")
        capture("make-checklist")
        app.buttons["save-checklist"].tap()
        XCTAssertTrue(app.buttons["save-checklist"].waitForNonExistence(timeout: 10))
        openLibrary(app); app.buttons["Tasks"].tap()
        XCTAssertEqual(app.buttons.matching(identifier: "complete-followup").count, 2)
        app.buttons.matching(identifier: "followup-options").firstMatch.tap(); app.buttons["Edit follow-up"].tap()
        let title = app.textFields["followup-title"].exists ? app.textFields["followup-title"] : app.textViews["followup-title"]
        capture("edit-followup")
        title.tap(); title.typeText("Before noon: ")
        app.buttons["save-followup"].tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Before noon:")).firstMatch.waitForExistence(timeout: 5))
        app.buttons["Done"].tap()
        reveal(action, in: app.scrollViews["chat-scroll"], above: app.otherElements["composer"])
        action.tap(); app.buttons["Edit in new chat…"].tap()
        let editor = app.textViews["edited-message"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        capture("edit-message")
        editor.tap(); editor.typeText("Check the weather first.\n")
        app.buttons["create-edited-draft"].tap()
        XCTAssertTrue((field(app).value as? String ?? "").contains("Check the weather"))
        app.buttons["chat-options"].tap(); app.buttons["Original Chat"].tap()
        XCTAssertFalse((field(app).value as? String ?? "").contains("Check the weather"))
        app.buttons["chat-options"].tap(); app.buttons["Find in Chat"].tap()
        app.searchFields.firstMatch.tap(); app.searchFields.firstMatch.typeText("charger")
        XCTAssertTrue(app.buttons.matching(identifier: "message-search-result").firstMatch.waitForExistence(timeout: 5))
        capture("find-in-chat")
        app.buttons.matching(identifier: "message-search-result").firstMatch.tap()
        XCTAssertTrue(app.buttons["chat-options"].waitForExistence(timeout: 5))
    }

    func testCalendarAndReadingSettings() throws {
        let app = launch()
        openLibrary(app); app.buttons["Tasks"].tap(); app.buttons["library-add"].tap()
        let title = app.textFields["followup-title"].exists ? app.textFields["followup-title"] : app.textViews["followup-title"]
        title.tap(); title.typeText("Review the campus route")
        app.buttons["save-followup"].tap()
        app.buttons["followup-options"].tap(); app.buttons["Add to Calendar…"].tap()
        XCTAssertTrue(app.navigationBars["New Event"].waitForExistence(timeout: 15))
        capture("calendar-draft")
        app.buttons.matching(identifier: "Cancel").firstMatch.tap()
        let discard = app.buttons["Discard Changes"]
        if discard.waitForExistence(timeout: 5) { discard.tap() }
        XCTAssertTrue(app.navigationBars["New Event"].waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.buttons["complete-followup"].waitForExistence(timeout: 5))
        app.buttons["Done"].tap()
        app.buttons["open-sidebar"].tap(); app.buttons["sidebar-settings"].tap()
        app.buttons["Voice & reading"].tap()
        XCTAssertTrue(app.buttons["Faster"].waitForExistence(timeout: 5))
        app.buttons["Faster"].tap()
        capture("voice-reading")
    }

    func testLocalAttachmentTextExtraction() throws {
        let app = launch()
        app.buttons["add-attachment"].tap(); app.buttons["Demo Receipt"].tap()
        let preview = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Preview Demo receipt.txt")).firstMatch
        XCTAssertTrue(preview.waitForExistence(timeout: 10))
        preview.press(forDuration: 1)
        app.buttons["Extract text"].tap()
        XCTAssertTrue(app.buttons["insert-extracted-text"].waitForExistence(timeout: 15))
        capture("local-text-extraction")
        app.buttons["insert-extracted-text"].tap()
        XCTAssertTrue((field(app).value as? String ?? "").contains("Not a purchase"))
        app.terminate()
        let restored = launch(reset: false)
        XCTAssertTrue((field(restored).value as? String ?? "").contains("Text from Demo receipt.txt"))
        restored.buttons["open-sidebar"].tap(); restored.buttons["sidebar-settings"].tap()
        restored.buttons["AI connection"].tap()
        XCTAssertTrue(restored.textFields["ai-model"].waitForExistence(timeout: 5))
        capture("ai-connection")
    }

    func testPreparationCanStop() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--reset", "--motion-preview", "--reduce-motion"]
        app.launch()
        XCTAssertTrue(app.staticTexts["preparing-demo"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["review-order"].exists)
        // XCTest may report 43.99999999999997 for a 44pt frame after coordinate conversion.
        XCTAssertGreaterThanOrEqual(app.buttons["stop-preparing"].frame.height, 44 - 0.01)
        capture("preparing-reduced-motion")
        app.buttons["stop-preparing"].tap()
        XCTAssertTrue(app.staticTexts["Cancelled"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["preparing-demo"].exists)
        XCTAssertFalse(app.buttons["review-order"].exists)
        app.terminate()
        let restored = launch(reset: false)
        XCTAssertTrue(restored.staticTexts["Cancelled"].waitForExistence(timeout: 10))
        XCTAssertFalse(restored.staticTexts["preparing-demo"].exists)
        capture("preparation-stopped")
    }

    func testDarkAppearance() throws {
        let app = launch()
        app.buttons["sample-task"].tap()
        XCTAssertTrue(app.buttons["submit-task"].isHittable)
        capture("chat-dark")
        app.buttons["submit-task"].tap()
        XCTAssertTrue(app.buttons["review-order"].waitForExistence(timeout: 10))
        app.buttons["open-sidebar"].tap()
        XCTAssertTrue(app.textFields["search-chats"].waitForExistence(timeout: 5))
        capture("sidebar-dark")
    }

    func testPermissionDenialKeepsDraft() throws {
        let app = launch()
        app.buttons["sample-task"].tap()
        app.buttons["microphone"].tap()
        XCTAssertTrue(app.buttons["Keep typing"].waitForExistence(timeout: 10))
        capture("permission-denied")
        app.buttons["Keep typing"].tap()
        XCTAssertTrue((field(app).value as? String ?? "").contains("Student Center"))
    }

    func testLargeTextKeepsPrimaryActionReachable() throws {
        let app = launch()
        app.buttons["sample-task"].tap()
        capture("large-text-draft")
        XCTAssertTrue(app.buttons["submit-task"].isHittable)
        app.buttons["submit-task"].tap()
        XCTAssertTrue(app.buttons["review-order"].waitForExistence(timeout: 10))
        reveal(app.buttons["review-order"], in: app.scrollViews["chat-scroll"], above: app.otherElements["composer"])
        capture("large-text-task")
        app.buttons["review-order"].tap()
        let total = app.staticTexts["demo-total"]
        let confirm = app.buttons["confirm-order"]
        let scroll = app.scrollViews["order-scroll"]
        XCTAssertTrue(scroll.waitForExistence(timeout: 5))
        for _ in 0..<6 {
            if total.exists && total.frame.minY >= scroll.frame.minY && total.frame.maxY < confirm.frame.minY { break }
            scroll.swipeUp()
        }
        XCTAssertTrue(total.exists)
        XCTAssertGreaterThanOrEqual(total.frame.minY, scroll.frame.minY)
        XCTAssertLessThan(total.frame.maxY, confirm.frame.minY)
        XCTAssertTrue(confirm.isHittable)
        capture("large-text-review")
        confirm.tap()
        XCTAssertTrue(app.staticTexts["Awaiting merchant"].waitForExistence(timeout: 5))
        app.buttons["open-sidebar"].tap()
        XCTAssertTrue(app.buttons["Close sidebar"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["new-chat"].isHittable)
        XCTAssertTrue(app.buttons["sidebar-settings"].isHittable)
        capture("sidebar-large-text")
    }
}

private extension XCUIApplication {
    func tapCoordinate(x: CGFloat, y: CGFloat) {
        coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)).tap()
    }
}
