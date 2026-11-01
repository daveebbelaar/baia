import XCTest

/// Starts the app the same way every time: an in-memory database, so a test
/// never sees real data or another test's leftovers.
@MainActor
extension XCUIApplication {
    static func launched(seed: Bool = false, tab: String? = nil, appearance: String? = nil,
                         extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        // UserDefaults survive between launches in the simulator. Pin the accent,
        // so a test that picks one does not change the next test's snapshots.
        app.launchArguments = ["-APP_STORE", "memory", "-APP_ACCENT", "default"]
        if seed { app.launchArguments += ["-APP_SEED", "1"] }
        if let tab { app.launchArguments += ["-APP_TAB", tab] }
        if let appearance { app.launchArguments += ["-APP_APPEARANCE", appearance] }
        app.launchArguments += extra
        app.launch()
        return app
    }

    /// A control by its accessibilityIdentifier, whatever its type.
    func control(_ id: String) -> XCUIElement {
        descendants(matching: .any).matching(identifier: id).firstMatch
    }
}

@MainActor
extension XCUIElement {
    /// Waits for the element, then taps it. Fails the test with the id if it never shows.
    func tapWhenReady(timeout: TimeInterval = 5, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(waitForExistence(timeout: timeout), "\(identifier) never appeared", file: file, line: line)
        tap()
    }
}
