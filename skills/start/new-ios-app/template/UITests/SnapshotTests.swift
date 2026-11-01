import XCTest

/// Walks every screen in light and dark and saves a PNG of each.
/// Run it with `tools/snap.sh`, which passes SNAP_DIR (default /tmp/__APP_NAME__-shots).
/// SNAP_SCREENS=items,settings limits the screens.
/// Add a screen: one entry in `screens`, which opens it from a fresh launch.
final class SnapshotTests: XCTestCase {
    private struct Screen {
        let name: String
        var seed = true
        var tab: String?
        var open: @MainActor (XCUIApplication) -> Void = { _ in }
    }

    private let screens: [Screen] = [
        Screen(name: "items"),
        Screen(name: "items-empty", seed: false),
        Screen(name: "editor", open: { app in
            app.control("items.add").tapWhenReady()
            app.typeText("Pick up the bike")
        }),
        Screen(name: "settings", tab: "settings"),
        Screen(name: "settings-accent", tab: "settings", open: { app in
            app.control("settings.accent").tapWhenReady()
        }),
    ]

    @MainActor
    func testSnapshotEveryScreen() throws {
        let env = ProcessInfo.processInfo.environment
        let dir = URL(fileURLWithPath: env["SNAP_DIR"] ?? "/tmp/__APP_NAME__-shots")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let names = (env["SNAP_SCREENS"] ?? "").split(separator: ",").map(String.init)
        let only = names.isEmpty ? nil : Set(names)

        for screen in screens where only?.contains(screen.name) ?? true {
            for appearance in ["light", "dark"] {
                let app = XCUIApplication.launched(seed: screen.seed, tab: screen.tab, appearance: appearance)
                screen.open(app)
                // Let sheets and keyboards finish moving before the capture.
                Thread.sleep(forTimeInterval: 0.8)
                let file = dir.appendingPathComponent("\(screen.name)-\(appearance).png")
                try XCUIScreen.main.screenshot().pngRepresentation.write(to: file)
                print("SNAPSHOT \(file.path)")
                app.terminate()
            }
        }
    }
}
