import XCTest
import UIKit
import Vision

@MainActor
final class CoCoUITests: XCTestCase {
    private func launch(reset: Bool = true, signIn: Bool = true, email: String = "owner@example.test") -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--network-fixture"] + (reset ? ["--reset"] : [])
        app.launch()
        if signIn && !app.buttons["open-sidebar"].waitForExistence(timeout: 3) {
            authenticate(app, email: email)
        }
        XCTAssertTrue((signIn ? app.buttons["open-sidebar"] : app.buttons["auth-submit"]).waitForExistence(timeout: 15))
        return app
    }

    private func authenticate(_ app: XCUIApplication, email: String = "owner@example.test", password: String = "Test-password-123") {
        let emailField = app.textFields["auth-email"]
        XCTAssertTrue(emailField.waitForExistence(timeout: 10))
        XCTAssertTrue(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "isHittable == true AND isEnabled == true"), object: emailField)], timeout: 5) == .completed)
        emailField.tap()
        let keyboard = app.keyboards.firstMatch
        // The returning sign-in view can be visible while the previous sheet's
        // keyboard dismissal is finishing. Wait for a real keyboard before typing.
        if !keyboard.waitForExistence(timeout: 5) {
            capture("sign-in-before-keyboard-refocus")
            emailField.tap()
        }
        XCTAssertTrue(keyboard.waitForExistence(timeout: 5))
        emailField.typeText(email)
        XCTAssertEqual(emailField.value as? String, email)
        app.secureTextFields["auth-password"].tap(); app.secureTextFields["auth-password"].typeText(password)
        app.buttons["auth-submit"].tap()
        if password == "Test-password-123" {
            XCTAssertTrue(app.buttons["open-sidebar"].waitForExistence(timeout: 15))
            dismissSystemIntroduction(app, waitForPassword: true)
        }
    }

    private func waitForReply(_ app: XCUIApplication) {
        XCTAssertTrue(app.buttons["Retry reply"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Response from test server."].firstMatch.waitForExistence(timeout: 5))
    }

    private func chatSettings(_ app: XCUIApplication) {
        app.buttons["chat-options"].tap(); app.buttons["Chat settings"].tap()
        XCTAssertTrue(app.navigationBars["Chat settings"].waitForExistence(timeout: 5))
    }

    private func signOut(_ app: XCUIApplication) {
        dismissSystemIntroduction(app)
        app.buttons["open-sidebar"].tap()
        let settings = app.buttons["sidebar-settings"]
        if !settings.waitForExistence(timeout: 3) {
            dismissSystemIntroduction(app)
            app.buttons["open-sidebar"].tap()
        }
        XCTAssertTrue(settings.waitForExistence(timeout: 5))
        settings.tap()
        app.buttons["DroneDream account"].tap(); app.buttons["sign-out"].tap()
        let confirmation = app.sheets["Sign out on this iPhone?"].buttons["confirm-sign-out"].firstMatch
        XCTAssertTrue(confirmation.waitForExistence(timeout: 5))
        confirmation.tap()
        XCTAssertTrue(confirmation.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["auth-submit"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5))
    }

    private func dismissSystemIntroduction(_ app: XCUIApplication, waitForPassword: Bool = false) {
        let notNow = app.buttons["Not Now"].firstMatch
        let systemNotNow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Not Now"].firstMatch
        // The app becomes visible before the remote Passwords service finishes
        // presenting its first-use card. Wait for that service after sign-in.
        if waitForPassword { _ = notNow.waitForExistence(timeout: 10) }
        for attempt in 0..<3 {
            if notNow.exists && notNow.isHittable {
                if attempt == 0 { notNow.tap() }
                else { notNow.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
                if notNow.waitForNonExistence(timeout: 3) { break }
            } else if systemNotNow.exists && systemNotNow.isHittable {
                systemNotNow.tap()
                if systemNotNow.waitForNonExistence(timeout: 3) { break }
            } else if app.buttons["open-sidebar"].exists && !app.buttons["open-sidebar"].isHittable {
                // Only invoke Vision for an actually obscured app. Its cold
                // initialization can outlast the remote card's presentation;
                // re-query the now-visible controls on the next iteration.
                dismissVisiblePasswordCard(app)
            } else { break }
        }
        XCTAssertTrue(notNow.waitForNonExistence(timeout: 5))
        XCTAssertTrue(systemNotNow.waitForNonExistence(timeout: 5))
        // The first-use keyboard sheet can arrive after the first field tap.
        let introduction = app.buttons["Continue"]
        if app.keyboards.firstMatch.exists && introduction.waitForExistence(timeout: 1) {
            introduction.tap()
            XCTAssertTrue(introduction.waitForNonExistence(timeout: 5))
        }
    }

    private func dismissVisiblePasswordCard(_ app: XCUIApplication) {
        guard let image = XCUIScreen.main.screenshot().image.cgImage else { return }
        let recognition = VNRecognizeTextRequest()
        recognition.recognitionLevel = .accurate
        recognition.recognitionLanguages = ["en-US"]
        recognition.usesLanguageCorrection = false
        guard (try? VNImageRequestHandler(cgImage: image).perform([recognition])) != nil else { return }
        let labels = (recognition.results ?? []).compactMap { observation -> (CGRect, String)? in
            guard let candidate = observation.topCandidates(1).first, candidate.confidence > 0.8 else { return nil }
            return (observation.boundingBox, candidate.string.lowercased())
        }
        guard labels.contains(where: { $0.1 == "save password?" }),
              let button = labels.first(where: { $0.1 == "not now" }) else { return }
        capture("system-password-card")
        app.coordinate(withNormalizedOffset: CGVector(dx: button.0.midX, dy: 1 - button.0.midY)).tap()
        let reachable = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: app.buttons["open-sidebar"])
        XCTAssertEqual(XCTWaiter.wait(for: [reachable], timeout: 10), .completed)
        capture("system-password-card-dismissed")
    }

    private func field(_ app: XCUIApplication) -> XCUIElement {
        dismissSystemIntroduction(app)
        return app.textFields["request-field"].exists ? app.textFields["request-field"] : app.textViews["request-field"]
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
        chatSettings(app)
        app.buttons["Rename Chat…"].tap()
        XCTAssertTrue(app.alerts["Rename chat"].waitForExistence(timeout: 15))
        let rename = app.alerts["Rename chat"].textFields.firstMatch
        XCTAssertTrue(rename.waitForExistence(timeout: 15))
        rename.tap()
        rename.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: (rename.value as? String ?? "").count))
        rename.typeText(title)
        app.alerts.buttons["Save"].tap()
        app.navigationBars["Chat settings"].buttons["Done"].tap()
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
        field(app).tap(); field(app).typeText(source); app.buttons["submit-task"].tap(); waitForReply(app)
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
        chatSettings(app); app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Reply style")).firstMatch.tap(); app.buttons["Detailed"].tap(); app.navigationBars["Chat settings"].buttons["Done"].tap()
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
        chatSettings(restored); restored.buttons["Original Chat"].tap()
        XCTAssertTrue((field(restored).value as? String ?? "").contains("Keep this original draft"))
    }

    func testChatOutlineNavigation() throws {
        let app = launch()
        field(app).tap(); field(app).typeText("First stop: library entrance"); app.buttons["submit-task"].tap(); waitForReply(app)
        field(app).tap(); field(app).typeText("Second stop: student center"); app.buttons["submit-task"].tap(); waitForReply(app)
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
        XCTAssertFalse(app.buttons["sample-task"].exists)
        capture("chat-home")
        field(app).tap(); field(app).typeText("Help plan tomorrow"); app.buttons["submit-task"].tap(); waitForReply(app)
        waitForReply(app)
        XCTAssertTrue(app.staticTexts["Response from test server."].exists)
        app.buttons["chat-options"].tap()
        XCTAssertTrue(app.buttons["Chat settings"].exists)
        XCTAssertFalse(app.buttons["Delete Chat…"].exists)
        XCTAssertFalse(app.buttons["Library"].exists)
        capture("chat-menu")
        app.tapCoordinate(x: 0.1, y: 0.75)
        app.buttons["open-sidebar"].tap(); capture("sidebar")
        app.buttons["sidebar-settings"].tap(); capture("profile")
        app.terminate()
        let restored = launch(reset: false)
        XCTAssertTrue(restored.staticTexts["Response from test server."].waitForExistence(timeout: 10))
    }


    func testChatHistoryAndAttachments() throws {
        let app = launch()
        field(app).tap(); field(app).typeText("First conversation"); app.buttons["submit-task"].tap(); waitForReply(app)
        renameChat(app, to: "Saved conversation")
        app.buttons["chat-options"].tap(); app.buttons["New Chat"].tap()
        app.buttons["add-attachment"].tap()
        XCTAssertFalse(app.buttons["Demo Receipt"].exists)
        capture("attachment-menu")
        app.tapCoordinate(x: 0.5, y: 0.3)
        field(app).tap(); field(app).typeText("Unsent draft")
        app.buttons["open-sidebar"].tap()
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Saved conversation")).firstMatch.tap()
        XCTAssertTrue(app.staticTexts["First conversation"].waitForExistence(timeout: 5))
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
        app.buttons["submit-task"].tap(); waitForReply(app)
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
        dismissSystemIntroduction(restored)
        // Dismiss the keyboard before interacting with the form's date control.
        restored.navigationBars["Follow-up"].tap()
        // SwiftUI exposes the form row as an outer switch and its real thumb as a child.
        let thumb = schedule.switches.firstMatch
        XCTAssertTrue(thumb.waitForExistence(timeout: 5))
        thumb.tap()
        let scheduled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "1"), object: schedule)
        XCTAssertEqual(XCTWaiter.wait(for: [scheduled], timeout: 5), .completed)
        capture("followup-date-enabled")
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
        app.buttons["submit-task"].tap(); waitForReply(app)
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
        field(app).tap(); field(app).typeText("Save this planning note"); app.buttons["submit-task"].tap(); waitForReply(app)
        let scroll = app.scrollViews["chat-scroll"]
        let action = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "message-actions-")).firstMatch
        reveal(action, in: scroll, above: app.otherElements["composer"])
        action.tap(); app.buttons["Save message"].tap()
        // Exercise a genuinely scrollable conversation. Three compact follow-up
        // rows can fit entirely on an iPhone 15 Plus, so swiping that short chat
        // cannot move the original message out of view.
        for index in 1...3 {
            field(app).tap()
            field(app).typeText("Planning step \(index)\nCheck the meeting point.\nReview the route.\nPack a charger.\nConfirm the time.")
            app.buttons["submit-task"].tap()
            let replies = app.staticTexts.matching(identifier: "Response from test server.")
            let finished = XCTNSPredicateExpectation(predicate: NSPredicate(format: "count == %d", index + 1), object: replies)
            XCTAssertEqual(XCTWaiter.wait(for: [finished], timeout: 15), .completed)
        }
        let original = app.staticTexts.matching(identifier: "Save this planning note").firstMatch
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
        app.buttons["submit-task"].tap(); waitForReply(app)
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
        chatSettings(app); app.buttons["Original Chat"].tap()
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
        let eventTitle = app.textFields.matching(NSPredicate(format: "value == %@", "Review the campus route")).firstMatch
        XCTAssertTrue(eventTitle.waitForExistence(timeout: 5))
        capture("calendar-draft")
        app.buttons.matching(identifier: "Cancel").firstMatch.tap()
        let discard = app.buttons["Discard Changes"]
        if discard.waitForExistence(timeout: 5) { discard.tap() }
        XCTAssertTrue(app.navigationBars["New Event"].waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.buttons["complete-followup"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["complete-followup"].label, "Complete follow-up")
        // Cancelling the system editor must leave the CoCo task intact. Reopen
        // it and save through EventKit UI to exercise both delegate outcomes.
        app.buttons["followup-options"].tap(); app.buttons["Add to Calendar…"].tap()
        XCTAssertTrue(app.navigationBars["New Event"].waitForExistence(timeout: 15))
        XCTAssertTrue(eventTitle.waitForExistence(timeout: 5))
        // EventKit on iOS 26 exposes its save control as Done (done-button).
        let addEvent = app.navigationBars["New Event"].buttons["done-button"]
        XCTAssertTrue(addEvent.waitForExistence(timeout: 5))
        XCTAssertTrue(addEvent.isEnabled)
        addEvent.tap()
        XCTAssertTrue(app.navigationBars["New Event"].waitForNonExistence(timeout: 15))
        XCTAssertTrue(app.buttons["complete-followup"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["complete-followup"].label, "Complete follow-up")
        capture("calendar-saved-returned-to-task")
        app.buttons["Done"].tap()
        field(app).tap(); field(app).typeText("Continue after calendar")
        XCTAssertEqual(field(app).value as? String, "Continue after calendar")
        app.buttons["open-sidebar"].tap(); app.buttons["sidebar-settings"].tap()
        app.buttons["Voice & reading"].tap()
        XCTAssertTrue(app.buttons["Faster"].waitForExistence(timeout: 5))
        app.buttons["Faster"].tap()
        capture("voice-reading")
    }

    func testModelUnavailablePreservesDraft() throws {
        let app = launch(email: "nomodel@example.test")
        field(app).tap(); field(app).typeText("Keep this unsent request")
        app.buttons["submit-task"].tap()
        XCTAssertTrue(app.alerts["Couldn’t complete the change"].waitForExistence(timeout: 5))
        app.alerts.buttons["OK"].tap()
        XCTAssertTrue((field(app).value as? String ?? "").contains("Keep this unsent request"))
        XCTAssertFalse(app.staticTexts["Response from test server."].exists)
    }


    func testAuthenticationAndAccountIsolation() throws {
        let app = launch(signIn: false)
        XCTAssertFalse(app.buttons["open-sidebar"].exists)
        capture("sign-in")
        authenticate(app, password: "wrong")
        XCTAssertTrue(app.staticTexts["auth-error"].waitForExistence(timeout: 30))
        XCTAssertTrue(app.staticTexts["auth-error"].label.contains("Email or password"))
        XCTAssertFalse(app.buttons["open-sidebar"].exists)
        capture("sign-in-error")
        app.secureTextFields["auth-password"].tap()
        app.secureTextFields["auth-password"].typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 5) + "Test-password-123")
        app.buttons["auth-submit"].tap()
        XCTAssertTrue(app.buttons["open-sidebar"].waitForExistence(timeout: 10))
        dismissSystemIntroduction(app, waitForPassword: true)
        field(app).tap(); field(app).typeText("Private owner draft")
        XCTAssertEqual(field(app).value as? String, "Private owner draft")
        capture("owner-input-after-sign-in")
        signOut(app)
        authenticate(app, email: "second@example.test")
        XCTAssertFalse((field(app).value as? String ?? "").contains("Private owner draft"))
        field(app).tap(); field(app).typeText("Second account draft")
        XCTAssertEqual(field(app).value as? String, "Second account draft")
        capture("second-account-isolated-draft")
        signOut(app)
        authenticate(app)
        XCTAssertEqual(field(app).value as? String, "Private owner draft")
        // Explicitly place the caret after the restored, single-line draft.
        // A center tap may put it before the text after focus restoration.
        let restoredDraft = field(app)
        restoredDraft.coordinate(withNormalizedOffset: CGVector(dx: 0.98, dy: 0.5)).tap()
        restoredDraft.typeText(" restored")
        XCTAssertEqual(field(app).value as? String, "Private owner draft restored")
        capture("owner-draft-restored-and-editable")
        app.terminate()
        let restored = launch(reset: false)
        XCTAssertEqual(field(restored).value as? String, "Private owner draft restored")
        signOut(restored)
        authenticate(restored, email: "second@example.test")
        XCTAssertEqual(field(restored).value as? String, "Second account draft")
    }

    func testRegistrationWaitsForEmailConfirmation() throws {
        let app = launch(signIn: false)
        app.buttons["auth-switch"].tap()
        capture("create-account")
        app.textFields["auth-email"].tap(); app.textFields["auth-email"].typeText("new@example.test")
        app.secureTextFields["auth-password"].tap(); app.secureTextFields["auth-password"].typeText("Test-password-123")
        app.buttons["auth-submit"].tap()
        XCTAssertTrue(app.staticTexts["auth-notice"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["auth-notice"].label.contains("confirm"))
        XCTAssertFalse(app.buttons["open-sidebar"].exists)
    }

    func testEmailCodeSignIn() throws {
        let app = launch(signIn: false)
        app.buttons["auth-use-code"].tap()
        app.textFields["auth-email"].tap(); app.textFields["auth-email"].typeText("owner@example.test")
        app.buttons["auth-submit"].tap()
        XCTAssertTrue(app.textFields["auth-code"].waitForExistence(timeout: 10))
        app.textFields["auth-code"].tap(); app.textFields["auth-code"].typeText("123456")
        app.buttons["auth-submit"].tap()
        XCTAssertTrue(app.buttons["open-sidebar"].waitForExistence(timeout: 10))
    }


    func testDarkAppearance() throws {
        let app = launch(signIn: false)
        capture("sign-in-dark")
        authenticate(app)
        capture("chat-dark")
        app.buttons["open-sidebar"].tap(); app.buttons["sidebar-settings"].tap()
        capture("profile-dark")
    }


    func testPermissionDenialKeepsDraft() throws {
        let app = launch()
        field(app).tap(); field(app).typeText("Keep my typed draft")
        app.buttons["microphone"].tap()
        XCTAssertTrue(app.buttons["Keep typing"].waitForExistence(timeout: 10))
        capture("permission-denied")
        app.buttons["Keep typing"].tap()
        XCTAssertTrue((field(app).value as? String ?? "").contains("Keep my typed draft"))
    }

    func testLargeTextKeepsPrimaryActionReachable() throws {
        let app = launch(signIn: false)
        reveal(app.buttons["auth-submit"], in: app.scrollViews.firstMatch)
        XCTAssertGreaterThanOrEqual(app.buttons["auth-submit"].frame.height, 54)
        capture("sign-in-large-text")
        app.scrollViews.firstMatch.swipeDown()
        authenticate(app)
        field(app).tap(); field(app).typeText("Plan my day")
        XCTAssertTrue(app.buttons["submit-task"].isHittable)
        capture("large-text-draft")
        app.buttons["submit-task"].tap(); waitForReply(app)
        capture("large-text-chat")
    }


}

extension XCUIApplication {
    func tapCoordinate(x: CGFloat, y: CGFloat) {
        coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)).tap()
    }
}
