import OSLog

/// Unified logging. Read it live from the simulator:
///   xcrun simctl spawn booted log stream --level debug --predicate 'subsystem == "__BUNDLE_ID__"'
/// Use `Log.app.debug("...")` instead of print: print is lost once the app runs outside Xcode.
enum Log {
    static let app = Logger(subsystem: "__BUNDLE_ID__", category: "app")
    static let data = Logger(subsystem: "__BUNDLE_ID__", category: "data")
}
