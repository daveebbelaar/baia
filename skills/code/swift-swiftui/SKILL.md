---
name: swift-swiftui
description: Swift 6 and SwiftUI code rules for iPhone apps, covering concurrency, state, SwiftData, navigation, UIKit bridges, XcodeGen, and fixes for common compiler errors. Use when writing, reviewing, or debugging Swift code in an iOS app, on concurrency, Sendable, or isolation errors, on SwiftData models or queries, or on "cannot find in scope" right after adding a file.
---

# Swift and SwiftUI

The code is right when it builds with zero warnings in Swift 6 language
mode and the app does what the story says. For how it should look, call the
Skill tool with `ios-design`. For widgets, notifications, Health, and other
system features, call the Skill tool with `ios-integrations`.

## The project file

The template generates `<App>.xcodeproj` from `project.yml` with XcodeGen.
The project file stays out of git and is rebuilt on demand.

- After you add, move, rename, or delete a file, run `xcodegen generate`.
  Until then the build does not see the change. Check: the next
  `tools/build.sh` resolves the new type.
- Change build settings, Info.plist keys, and entitlements in
  `project.yml`, under `settings:`, `info: properties:`, and
  `entitlements: properties:`. XcodeGen rewrites the generated plist and
  entitlements files on every run, so edits made there or in Xcode are lost.
- Quote version numbers: `deploymentTarget: "26.0"`. YAML reads a bare
  `26.0` as a number.
- A folder of bundled files that code loads by subdirectory (audio clips,
  JSON fixtures) goes in as a source with `type: folder`. A plain group
  flattens it, and `Bundle.main.url(forResource:withExtension:subdirectory:)`
  returns nil.
- Logic with no UI lives in `Packages/<App>Kit/`. `swift test` runs it on
  the Mac in seconds, with no simulator. Move a rule there the moment it
  needs a test.

## Concurrency

The template sets `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` and
`SWIFT_APPROACHABLE_CONCURRENCY = YES`. Every type and function runs on the
main actor unless you say otherwise. UI code needs no annotations.

| Work | Put it in |
| --- | --- |
| Views, UI state, view models, SwiftData models and the model context | Default (main actor) |
| CPU-heavy pure work (parsing, image work, diffing) | A `@concurrent` function inside a `nonisolated` type |
| Values that cross actors (decoded rows, widget entries, Live Activity state) | A `nonisolated struct` that is `Sendable` |
| Shared mutable state used off the main thread | An `actor` |
| A delegate or callback that arrives on another queue (AVFoundation, CoreMotion, HealthKit) | A `nonisolated` method that copies Sendable values out and hops back with `Task { @MainActor in ... }` |

- With approachable concurrency, a plain `nonisolated async` function runs
  on the caller's actor. Called from a view, it runs on the main actor and
  can still freeze the screen. Mark it `@concurrent` to move it off.
- Under main-actor default, a type's conformances (`Codable`, `Hashable`,
  a WidgetKit or ActivityKit protocol) are main-actor isolated too. When
  the type is used off the main actor, the compiler rejects it. Mark the
  type `nonisolated`.
- Data that crosses actors is `Sendable`: structs and enums of `Sendable`
  values, or `final class` with only `let` properties.
- `MainActor.assumeIsolated { }` inside a callback you know runs on the main
  thread (a main run loop `Timer`, a main queue notification).
- `Task { }` inherits the actor. `Task.detached` only when it must not.
- Fix a concurrency error at its type, not with `@unchecked Sendable` or
  `nonisolated(unsafe)`. Those two are a last resort, with a comment why.
- **Runtime trap the compiler misses.** A closure created inside a
  main-actor type and passed to an API without a `@Sendable` closure
  parameter (`AVAudioNode.installTap`, CoreMotion handlers on your own
  `OperationQueue`, `DispatchSource.setEventHandler`) inherits the main
  actor. When it runs on a background queue, Swift 6 crashes the app. Write
  it as `{ @Sendable in ... }`, and run every background path once after
  any concurrency change.

```swift
nonisolated struct Row: Decodable, Sendable {
    let id: UUID
    let title: String
}

nonisolated enum Importer {
    @concurrent static func rows(from data: Data) async throws -> [Row] {
        try JSONDecoder().decode([Row].self, from: data)
    }
}

// In a view model (main actor): parse off the main actor, insert on it.
let rows = try await Importer.rows(from: data)
for row in rows { context.insert(Item(row)) }
```

## State

- `@Observable` classes for models. `@State` in the view that owns one,
  `@Bindable` to bind to its properties, `.environment(model)` to share it,
  `@Environment(Model.self)` to read it.
- `@ObservationIgnored` on caches, timers, and handles, so they never
  trigger a redraw.
- `@State` for view-local values. `@AppStorage` for small preferences.
  Keychain for secrets and tokens.
- A `@State` set from an init parameter keeps its first value. When the
  parent passes a new one, nothing changes. Use a plain `let` for values the
  parent owns.
- `ForEach(items)` over values, never `ForEach($items)` for data the user
  can delete: a row can read an index that no longer exists and crash. Get
  a binding by looking the item up by id.
- `.task { }` for async work tied to a view. SwiftUI cancels it when the
  view goes away. `.task(id: value)` restarts it when `value` changes.
- Read `@Environment(\.scenePhase)` in the `App` and react in
  `.onChange(of: scenePhase)`. `.inactive` is brief and frequent (Control
  Center, a system alert, the app switcher). Save and pause on
  `.background`, resume on `.active`. Tabata disconnected its music player
  on `.inactive`, and every system sheet broke playback.
- A screen people watch without touching (a timer, a workout) sets
  `UIApplication.shared.isIdleTimerDisabled = true` while running and back
  to `false` when paused, done, or closed.

## SwiftData

- `@Model` classes, `.modelContainer(...)` on the `WindowGroup`, `@Query`
  in views, `@Environment(\.modelContext)` to insert and delete.
- `App/AppConfig.swift` reads `-APP_STORE memory` and builds the container
  with `ModelConfiguration(isStoredInMemoryOnly: true)`. `-APP_SEED 1`
  fills it with sample data. UI tests and snapshots pass both, so they
  never touch real data.
- Previews use `.modelContainer(for: Item.self, inMemory: true)`.
- **Migrations by default values.** Every new property has a default value
  or is optional, so an existing store opens with lightweight migration.
  Rename with `@Attribute(originalName: "oldName")`. A bigger change (a new
  type for a property, a split model) needs a `VersionedSchema` and a
  `SchemaMigrationPlan`. Check: a store written by the previous build still
  opens.
- Give every model its own `uid: UUID`. `persistentModelID` changes on the
  first save, so it breaks selection and lookups.
- Big blobs (photos, audio) go in `@Attribute(.externalStorage) var photo: Data?`.
- Store an enum as its raw value (`var statusRaw: String`) with a computed
  property on top, so `#Predicate` can filter on it.
- Call `try context.save()` after a change that must survive a crash or a
  UI test that kills the app. Autosave runs on its own schedule, not after
  every change.
- Models and the `ModelContext` stay on the main actor. Pass a `uid` or a
  `PersistentIdentifier` across actors, never a model. For a big import,
  parse off the main actor (the `Importer` above) and insert on it.
- A widget or extension that reads the store needs it in an App Group from
  the first release (`ios-integrations`). Moving the store later strands
  existing data at the old path.

### `#Predicate` gotchas

- Copy values into local `let`s first, then use them in the predicate:
  `let id = selected.uid` and `#Predicate<Item> { $0.uid == id }`.
- Search with `localizedStandardContains`, not `lowercased()`.
- Build a filtered query in the view's `init`:

  ```swift
  init(search: String) {
      _items = Query(filter: #Predicate<Item> {
          search.isEmpty || $0.title.localizedStandardContains(search)
      }, sort: \Item.created, order: .reverse)
  }
  ```

- A predicate that compiles can still fail when the fetch runs. Run every
  new one once against the seeded in-memory store (`-APP_STORE memory
  -APP_SEED 1`) before you call it done.

## Navigation

- `NavigationStack(path: $path)` with a typed path:
  `enum Route: Hashable { case item(UUID), settings }`,
  `@State private var path: [Route] = []`, and
  `.navigationDestination(for: Route.self) { route in ... }`.
- Put `.navigationDestination` on the stack's root content, never inside a
  `List`, `LazyVStack`, or row. Inside a lazy container SwiftUI ignores it
  and logs a warning.
- Routes carry ids, not models. The destination looks the model up. A deep
  link or a test can then build any path.
- Pop to root with `path.removeAll()`.
- Sheets: `.sheet(item: $editing)` with an `Identifiable` value. Attach the
  sheet to the screen, not to a row or a `Section` in a `Form`. Tabata's
  sheet on a `Section` dismissed itself right after it opened.
- Tabs: `TabView(selection: $tab)` with
  `Tab("Home", systemImage: "house", value: .home) { ... }`. `AppConfig`
  sets the starting tab from `-APP_TAB <tab>`.
- Each tab owns its own `NavigationStack`, inside the tab. Never wrap a
  `TabView` in a stack.

## Names Swift already uses

Never name a type `Task`, `View`, `Color`, `Image`, `Text`, `Section`,
`Label`, `Menu`, `Group`, `Tab`, `Timer`, or `Transaction`. `Task` breaks
every `Task { }`. Use `Todo`, `TaskItem`, `NoteSection`, `IntervalTimer`.
SwiftUI and StoreKit both define `Transaction`: in a file that imports both,
write `StoreKit.Transaction`.

## UIKit bridges

SwiftUI covers screens, lists, forms, maps, photo picking, sharing, and
(since iOS 26) web views with `WebView` from WebKit. UIKit is still the
answer for:

- The camera: `UIViewControllerRepresentable` around
  `UIImagePickerController` with `.camera`. Recipe in `ios-integrations`.
- Text views with custom behavior: `UIViewRepresentable` around `UITextView`.
- App delegate callbacks (push token, notification taps):
  `@UIApplicationDelegateAdaptor(AppDelegate.self)` in the `App`.
- Haptics fired from model code: `UIImpactFeedbackGenerator`. In a view,
  use `.sensoryFeedback(_:trigger:)` instead.

Rules for every representable:

- Create the UIKit view in `make...`. Copy state into it in `update...`,
  and only when the value changed.
- Delegates live on a `Coordinator` from `makeCoordinator()`.
- Set `accessibilityIdentifier` on the UIKit view too, so UI tests and
  agents find it.

## Compiler errors

| Error | Fix |
| --- | --- |
| `cannot find 'X' in scope` right after adding a file | `xcodegen generate`, then build again |
| `Main actor-isolated ... from a nonisolated context` | Make the caller main-actor, or `await` the call |
| A conformance (`Codable`, a WidgetKit or ActivityKit protocol) is main actor-isolated and cannot be used here | `nonisolated` on the type |
| `Sending 'x' risks causing data races` | Make the type `Sendable`, or keep it on one actor |
| `The compiler is unable to type-check this expression` | Split the view into smaller subviews or `let` constants |
| `ambiguous use of 'Task'` | A type in your code is named `Task`; rename it |
| `'Transaction' is ambiguous for type lookup in this context` | Write `StoreKit.Transaction` or `SwiftUI.Transaction` |
| Static `let` of a non-Sendable type (`DateFormatter`) in a `nonisolated` type | Use a `FormatStyle` (`Date.FormatStyle`, `.number`), which is Sendable, or a computed `var` |
| Signing for `<App>` requires a development team | A device build needs `DEVELOPMENT_TEAM` in `project.yml`. Simulator builds do not |

Fix the first error first. Later errors often come from it.

## Runtime crashes the compiler misses

| Symptom | Fix |
| --- | --- |
| Crash on the first permission request; the log says the app accessed privacy-sensitive data without a usage description | Add the `NS...UsageDescription` key under `info: properties:`, then `xcodegen generate` |
| Crash in a background callback after a concurrency change | The runtime trap above. Mark the closure `@Sendable` |
| Crash in a list right after a delete | `ForEach($items)` over deletable data. Loop over values |
| A fetch fails on a new `#Predicate` | Unsupported expression. Copy captured values into `let`s, filter on raw values |
| The `ModelContainer` fails to load after a model change | A new non-optional property without a default value. Add one |

## Swift 6 errors in an older app

Moving a Swift 5 app to Swift 6 language mode takes several build rounds.
Fix by type, then hunt the runtime trap above.

| Error | Fix |
| --- | --- |
| Delegate method from AVFoundation, HealthKit, or CoreLocation called on another queue | `nonisolated func`, copy the values you need, then `Task { @MainActor in ... }` (Tabata's `CoachVoice` does this for `AVAudioPlayerDelegate`) |
| `sending 'note' risks causing data races` in a main-queue observer | Copy the Sendable parts out of the notification before `MainActor.assumeIsolated` |
| Observer token captured before it is assigned | Keep the token in a small main-actor class |
| "pattern that the region-based isolation checker does not understand" in a task group | Use an array of `Task { @MainActor in ... }` and await each one |
| Vars changed from background blocks under `NSLock` | `Mutex` from `Synchronization`, or `OSAllocatedUnfairLock(initialState:)` |
| `ObservableObject` with `@Published` everywhere | Still compiles. Move to `@Observable` one class at a time, with `@State` and `.environment` in place of `@StateObject` and `.environmentObject` |

Done when `tools/build.sh` builds with zero warnings in Swift 6 language
mode, every new `#Predicate` has run once against the seeded in-memory
store, and the story's acceptance checks pass.
