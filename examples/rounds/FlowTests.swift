import XCTest

final class FlowTests: XCTestCase {
    @MainActor
    func testWorkout() {
        let app = XCUIApplication.launched()
        let timer = app.control("timer")
        timer.tapWhenReady()
        XCTAssertTrue(app.staticTexts["Goblet squat"].waitForExistence(timeout: 7))
        timer.tap()
        XCTAssertEqual(timer.label, "Resume")
        timer.tap()
        XCTAssertTrue(app.staticTexts["Rest"].waitForExistence(timeout: 24))
        XCTAssertTrue(app.staticTexts["Next up, swing"].exists)
        XCTAssertTrue(app.staticTexts["Swing"].waitForExistence(timeout: 14))
        app.control("reset").tapWhenReady()
        XCTAssertEqual(timer.label, "Start")
    }
}
