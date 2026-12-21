import XCTest
final class FlowTests: XCTestCase {
    @MainActor
    func testKettlebell() {
        let app = XCUIApplication.launched(extra: ["--test-workout", "-voiceEnabled", "NO"])
        app.control("workout.Single kettlebell").tapWhenReady()
        app.control("startWorkout").tapWhenReady()
        func waitForPhase(_ value: String, timeout: TimeInterval) {
            let phase = app.control("timerPhase")
            let expected = NSPredicate(format: "label == %@", value)
            let match = XCTNSPredicateExpectation(predicate: expected, object: phase)
            XCTAssertEqual(XCTWaiter.wait(for: [match], timeout: timeout), .completed, value)
        }
        waitForPhase("Work", timeout: 10)
        let pause = app.control("pauseWorkout")
        pause.tapWhenReady()
        waitForPhase("Paused", timeout: 5)
        pause.tapWhenReady()
        waitForPhase("Work", timeout: 5)
        XCTAssertEqual(app.control("nextExercise").label, "Goblet squat")
        waitForPhase("Rest", timeout: 48)
        XCTAssertEqual(app.control("nextExercise").label, "Goblet squat")
    }
}
