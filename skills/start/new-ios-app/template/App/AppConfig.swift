import SwiftData
import SwiftUI

/// Launch arguments for tests, snapshots, and agents. UserDefaults reads
/// `-KEY value` pairs from the command line, so these work from
/// `xcrun simctl launch`, XCUITest's `launchArguments`, and `tools/build.sh --run`.
///
///   -APP_STORE memory          an in-memory database: nothing touches real data
///   -APP_SEED 1                fill an empty database with SeedData
///   -APP_TAB settings          open on a tab (AppTab raw value)
///   -APP_APPEARANCE dark       force light or dark, for snapshots
enum AppConfig {
    private static let defaults = UserDefaults.standard

    static var usesMemoryStore: Bool { defaults.string(forKey: "APP_STORE") == "memory" }
    static var seeds: Bool { defaults.bool(forKey: "APP_SEED") }
    static var startTab: AppTab { defaults.string(forKey: "APP_TAB").flatMap(AppTab.init) ?? .items }

    static var colorScheme: ColorScheme? {
        switch defaults.string(forKey: "APP_APPEARANCE") {
        case "light": .light
        case "dark": .dark
        default: nil
        }
    }

    /// The real database lives in Application Support. Tests and snapshots
    /// pass `-APP_STORE memory` and never open it.
    static func makeContainer() -> ModelContainer {
        let schema = Schema([Item.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: usesMemoryStore)
        do {
            let container = try ModelContainer(for: schema, configurations: [configuration])
            if seeds { SeedData.fillIfEmpty(container.mainContext) }
            return container
        } catch {
            fatalError("Could not open the database: \(error)")
        }
    }
}
