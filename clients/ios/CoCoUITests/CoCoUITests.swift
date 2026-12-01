import XCTest

@MainActor
final class CoCoUITests: XCTestCase {
    private func launch(reset: Bool = true) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing"] + (reset ? ["--reset"] : [])
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Ask"].waitForExistence(timeout: 10))
        app.tabBars.buttons["Ask"].tap()
        return app
    }

    private func capture(_ name: String) {
        // Let native keyboard, tab bar and sheet compositing settle before capture.
        Thread.sleep(forTimeInterval: 1)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testNativePagesAndRecovery() throws {
        let app = launch()
        XCTAssertTrue(app.buttons["sample-task"].waitForExistence(timeout: 10))
        capture("ask")
        app.tabBars.buttons["Tasks"].tap()
        capture("tasks-empty")
        app.tabBars.buttons["CoCo"].tap()
        capture("device")
        app.tabBars.buttons["Ask"].tap()
        app.buttons["sample-task"].tap()
        let field = app.textFields["request-field"].exists ? app.textFields["request-field"] : app.textViews["request-field"]
        XCTAssertTrue(field.exists)
        field.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        field.typeText(" ")
        capture("keyboard")
        app.buttons["submit-task"].tap()
        XCTAssertTrue(app.buttons["review-order"].waitForExistence(timeout: 10))
        capture("task-ready")
        app.buttons["Task details"].tap()
        let identity = app.staticTexts["task-identity"].label
        XCTAssertFalse(identity.isEmpty)
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(app.buttons["review-order"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.staticTexts["task-identity"].label, identity)
        capture("restored")
        app.buttons["review-order"].tap()
        capture("review")
        let confirmation = app.buttons["confirm-order"]
        if !confirmation.isHittable { app.swipeUp() }
        XCTAssertTrue(confirmation.waitForExistence(timeout: 5))
        confirmation.tap()
        XCTAssertTrue(app.staticTexts["Awaiting merchant"].waitForExistence(timeout: 5))
        capture("confirmed")
        app.terminate()
        let relaunched = launch(reset: false)
        relaunched.tabBars.buttons["Tasks"].tap()
        XCTAssertTrue(relaunched.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Milk tea pickup")).firstMatch.waitForExistence(timeout: 5))
        capture("tasks-persisted")
    }

    func testPermissionDenialKeepsDraft() throws {
        let app = launch()
        app.buttons["sample-task"].tap()
        // CI sets the simulator's real microphone permission to denied using simctl.
        app.buttons["microphone"].tap()
        XCTAssertTrue(app.buttons["Keep typing"].waitForExistence(timeout: 10))
        capture("permission-denied")
        app.buttons["Keep typing"].tap()
        let field = app.textFields["request-field"].exists ? app.textFields["request-field"] : app.textViews["request-field"]
        XCTAssertTrue((field.value as? String ?? "").contains("Student Center"))
    }

    // Run separately after simctl sets the actual system content-size category.
    func testLargeTextKeepsPrimaryActionReachable() throws {
        let app = launch()
        XCTAssertTrue(app.buttons["sample-task"].waitForExistence(timeout: 10))
        app.buttons["sample-task"].tap()
        capture("large-text-draft")
        XCTAssertTrue(app.buttons["submit-task"].isHittable)
        app.buttons["submit-task"].tap()
        XCTAssertTrue(app.buttons["review-order"].waitForExistence(timeout: 10))
        capture("large-text-task")
        app.buttons["review-order"].tap()
        let total = app.staticTexts["demo-total"]
        let confirm = app.buttons["confirm-order"]
        let scroll = app.scrollViews["order-scroll"]
        XCTAssertTrue(scroll.exists)
        // SwiftUI may report offscreen text as hittable; require the full amount
        // to be inside the viewport and above the fixed confirmation button.
        for _ in 0..<6 {
            if total.exists && total.frame.minY >= scroll.frame.minY
                && total.frame.maxY < confirm.frame.minY { break }
            scroll.swipeUp()
        }
        XCTAssertTrue(total.exists)
        XCTAssertGreaterThanOrEqual(total.frame.minY, scroll.frame.minY)
        XCTAssertLessThan(total.frame.maxY, confirm.frame.minY)
        XCTAssertTrue(confirm.isHittable)
        capture("large-text-review")
        confirm.tap()
        XCTAssertTrue(app.staticTexts["Awaiting merchant"].waitForExistence(timeout: 5))
    }
}
