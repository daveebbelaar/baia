# Architecture for apps that grow

The template starts with one app target in `App/` and one package,
`Packages/<App>Kit/`, with logic and no UI. Move to this shape when the app
gets an extension (widget, App Intents, Share), an engine (media, sync,
parsing), or a second contributor.

## Contents

- Targets and dependency direction
- Edits as pure operations
- Split state by update rate
- Seams with two adapters
- Engines report counters, not exceptions
- Safe saves
- Errors
- File size norms
- Gotchas

## Targets and dependency direction

```text
App and extensions (SwiftUI, screens) -> Kit feature and engine targets -> Core
```

Never the reverse. Core knows nothing about SwiftUI, UIKit, AVFoundation,
or Metal.

```swift
// Packages/<App>Kit/Package.swift
.library(name: "<App>Kit", targets: ["<App>Core", "<App>Store", "<App>Engine"]),
.target(name: "<App>Core"),                                     // values, rules, math
.target(name: "<App>Store", dependencies: ["<App>Core"]),       // SwiftData models, persistence, sync
.target(name: "<App>Engine", dependencies: ["<App>Core"]),      // media, parsing, heavy work
.testTarget(name: "<App>CoreTests", dependencies: ["<App>Core"]),
```

The Kit keeps building for macOS, so `swift test` runs it on the Mac
without a simulator. A widget or App Intents extension that imports the
same Kit keeps it free of app code by force: the extension cannot see
`App/`. The app target stays thin: screens and one `@MainActor` model per
screen or tab.

Extensions are targets in `project.yml`. An extension that reads the app's
data needs an App Group, and the SwiftData store lives in the group's
container, so both open the same file.

## Edits as pure operations

Every change to the user's data is an operation applied to a value. One
entry point serves the UI, Undo, App Intents, and tests.

```swift
public enum EditOp: Codable, Sendable { case rename(id: ID, to: String), move(id: ID, to: Int) }

public extension Document {
    func apply(_ ops: [EditOp]) throws -> Document   // all or nothing, returns a new value
}

@discardableResult func perform(_ ops: [EditOp], named name: String) -> Bool {
    do {
        let next = try doc.apply(ops)
        guard next != doc else { return false }
        pushUndo(name); doc = next; scheduleSave(); return true
    } catch { errorMessage = error.localizedDescription; return false }
}
```

With SwiftData models, the same rule holds one level up: one function per
user action in the store, called by the screen, the App Intent, and the
test alike.

## Split state by update rate

A value that changes many times a second (a timer, a progress value, a
playhead) lives in its own small observable object. Only the views that
show it observe it. Putting it on the screen model re-renders every view
on the screen.

```swift
@MainActor @Observable final class ElapsedClock { var seconds = 0 }

struct ElapsedLabel: View {
    let clock: ElapsedClock
    var body: some View { Text("\(clock.seconds)").monospacedDigit() }
}
```

Engines own their real-time state. The UI reads snapshots at the rate a
person can see: 15 Hz for meters, 1 Hz for status text.

## Seams with two adapters

Add a protocol only where you swap behavior: network, clock, file system,
an external service, a system store (EventKit, HealthKit). Give it a
production adapter and a test adapter on day one.

```swift
public protocol Transport: Sendable {
    func data(for request: URLRequest) async throws -> (Data, HTTPURLResponse)
}
struct URLSessionTransport: Transport { ... }
struct RecordedTransport: Transport { ... }    // tests: replays saved responses
```

The launch arguments are the app's seam for UI tests: `-APP_STORE memory`
swaps the store, `-APP_SEED 1` swaps in sample data. Add new test seams in
`App/AppConfig.swift`, not inside screens.

## Engines report counters, not exceptions

Real-time paths never throw. They count what went wrong and expose a
snapshot.

```swift
public struct WriterStats: Sendable { var appended = 0, stalls = 0, dropped = 0, fallbacks = 0 }
public func snapshot() -> WriterStats { lock.withLock { stats } }
```

A unit test or benchmark run prints the counters. A non-zero `dropped`
fails it.

## Safe saves

SwiftData saves its own store. For your own files, write with
`data.write(to: url, options: .atomic)`: a temp file, then a rename. Keep a
revision number; when the file changed under you, reload and replay unsaved
operations. Never overwrite an output another feature points at: write a
new version.

## Errors

A typed `enum` per module that conforms to `LocalizedError`. The UI shows
`errorMessage`. Media and real-time paths degrade (drop a preview frame,
lower the resolution) and count it.

## File size norms

Library files mostly 100 to 450 lines. A file over 600 lines is a check-in
signal. View models over 1,000 lines are the first refactor targets. Test
hooks live in a test target or behind a launch argument read in
`App/AppConfig.swift`, not in screens.

## Gotchas

- Synthesized `Codable` can change the bytes of old files when you add a
  property (it writes `"items": []`). Keep a test that loads and re-saves
  an old file byte for byte.
- Changing a SwiftData `@Model` changes the store's schema. Before a
  refactor that renames or moves a model property, keep a store file from
  the old build and check that the new build opens it with the data intact.
- `model.child?.field = f(model.child)` on an `@Observable` type can crash
  with an exclusivity violation. Read into a `let` first.
- A huge function can crash the release optimizer. Split it.
- XcodeGen reads the folders when it generates the project. After moving
  or adding files, regenerate (`xcodegen generate`) if the build script
  does not, or the build misses them.
- Two agents building one package at once break each other. New types
  land in new files that compile on their own; never add an empty target.
- Async job queues: give each job a generation number and claim it before
  starting, so a retry never runs a paid job twice.
