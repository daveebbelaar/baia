import XCTest

/// End-to-end flows: real taps on the real app in the simulator.
/// One test per user story. Name each test after what the person can do.
final class FlowTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testAddCompleteAndDeleteAnItem() {
        let app = XCUIApplication.launched()

        // Empty state invites the first action.
        app.control("items.empty.add").tapWhenReady()

        // Save stays off until the title has text. Query buttons as buttons:
        // `control` can match a toolbar wrapper that is always enabled.
        let save = app.buttons["editor.save"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        XCTAssertFalse(save.isEnabled)
        app.control("editor.title").typeText("  Buy   milk ")
        XCTAssertTrue(save.isEnabled)
        save.tap()

        // The cleaned title shows in the list.
        let row = app.control("item.Buy milk")
        XCTAssertTrue(row.waitForExistence(timeout: 5))

        // Tap marks it done.
        row.tap()
        XCTAssertEqual(row.value as? String, "Done")

        // Swipe to delete brings back the empty state.
        row.swipeLeft()
        app.buttons["Delete"].tapWhenReady()
        XCTAssertTrue(app.control("items.empty.add").waitForExistence(timeout: 5))
    }

    @MainActor
    func testCancelAddsNothing() {
        let app = XCUIApplication.launched(seed: true)
        let before = app.control("items.list").cells.count
        app.control("items.add").tapWhenReady()
        app.control("editor.title").tapWhenReady()
        app.typeText("Never saved")
        app.control("editor.cancel").tap()
        XCTAssertFalse(app.control("item.Never saved").exists)
        XCTAssertEqual(app.control("items.list").cells.count, before)
    }

    @MainActor
    func testPickAnAccentColor() {
        let app = XCUIApplication.launched(tab: "settings")
        app.control("settings.accent").tapWhenReady()
        app.buttons["Mint"].tapWhenReady()
        // A navigation-link picker may stay open after the tap. Go back if it did.
        let back = app.navigationBars.buttons["BackButton"]
        if back.waitForExistence(timeout: 1) { back.tap() }
        // The picker row reads "Accent Color" with the choice as its value.
        let row = app.buttons["settings.accent"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertTrue("\(row.label) \(row.value ?? "")".contains("Mint"), "row reads \(row.label) \(row.value ?? "")")
    }
}
