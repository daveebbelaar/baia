import XCTest
final class SnapshotTests: XCTestCase {
    @MainActor
    func testScreens() throws {
        let dir = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SNAP_DIR"] ?? "/tmp/Tabata-shots")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        func save(_ name: String) throws {
            Thread.sleep(forTimeInterval: 0.8)
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: dir.appendingPathComponent(name + ".png"))
        }
        let app = XCUIApplication.launched(extra: ["--test-workout", "-voiceEnabled", "NO"])
        try save("workouts")
        app.control("workout.Single kettlebell").tapWhenReady()
        try save("preset")
        app.control("startWorkout").tapWhenReady()
        Thread.sleep(forTimeInterval: 15)
        try save("swing")
        Thread.sleep(forTimeInterval: 34)
        try save("rest")
    }
}
