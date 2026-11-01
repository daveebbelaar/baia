# Performance recipes

Each recipe names the symptom, the cause, and the fix.

## Contents

- Main thread
- Show first, work after
- Launch
- Scrolling and lists
- Images
- SwiftUI updates
- SwiftData
- Background work with Swift concurrency
- Memory
- Timers, location, and energy
- Measuring

## Main thread

**Symptom:** the app freezes after a tap, or the system kills it at launch.
**Cause:** a call on the main thread that waits on something slow.

- `AVCaptureSession.startRunning()` blocks until the camera runs. Apple's
  docs say to call it off the main queue. Fix: a serial session queue that
  owns all session setup.
- `Data(contentsOf:)` or `String(contentsOf:)` with a web URL waits on the
  network. Fix: `URLSession.shared.data(from:)` in a `.task`.
- File reads and JSON decoding in `body`, `init`, or `onAppear`. Fix: load
  in a `.task { }` that awaits a `nonisolated` `@concurrent` function.
- Thousands of SwiftData inserts on the main `ModelContext`. Fix: a
  `@ModelActor` with its own context (see "SwiftData").

Find the frozen call on the simulator, where the app is a Mac process:

```bash
sample <App> 5 -file /tmp/<App>-sample.txt   # 5 s of stacks
grep -A30 "Thread_.*main" /tmp/<App>-sample.txt | head -60
```

On a device, record Time Profiler and read the main thread under each
Hangs interval. `sample` helps for freezes, not for events under 100 ms.
Use a trace around a repeated action instead.

## Show first, work after

**Symptom:** a tap feels slow even when the work is fast.
**Cause:** the UI waits for the work before it moves.

Push the screen or present the sheet in the same frame as the tap. The
new screen shows its layout with placeholders, loads in `.task`, and fills
in when the data lands.

```swift
struct ProjectScreen: View {
    let id: Project.ID
    @State private var model = ProjectModel()
    var body: some View {
        List(model.rows) { RowView(row: $0) }
            .overlay { if model.isLoading { ProgressView() } }
            .task { await model.load(id) }    // cancelled when the screen goes away
    }
}
```

Optimistic UI is the same rule for data: dismiss the sheet on Save, show
the new row, save in the background, offer Undo.

## Launch

**Symptom:** the launch screen stays up, or the first screen pops in late.
**Cause:** work in the `App` initializer or the first `body` that the first
screen does not need.

- The `App` initializer creates the `ModelContainer` and reads
  `AppConfig`. Imports, migrations of your own files, network calls, and
  analytics start after the first frame, in a `.task` on the root view.
- Each tab loads its own data in its own `.task`, so the first screen does
  not wait for the others.
- iOS can prewarm the app process before the user taps the icon. Time from
  the tap to the first frame (`XCTApplicationLaunchMetric`, the App Launch
  template), not from process start or `main`.
- A launch that blocks too long gets killed by the watchdog. The crash
  report shows the code `0x8badf00d`.

## Scrolling and lists

**Symptom:** a list stutters or drops frames while scrolling.
**Cause:** row bodies that do too much, or rows built that are not on
screen.

- `List` and `LazyVStack` build rows on demand. A `VStack` in a
  `ScrollView` builds every row up front. Count row `body` calls
  (`Self._printChanges()`, or a counter in a debug build) before you trust
  that a list is lazy.
- Row bodies stay cheap: no `DateFormatter` or `NumberFormatter` made per
  row. `Text(date, format: .dateTime.day().month())` uses cached format
  styles.
- Images in rows are decoded at row size, off the main thread (see
  "Images").
- One shadow on the container, not one per row. Materials and blurs per
  row cost the most.
- `.drawingGroup()` flattens a complex static view (many shapes,
  gradients) into one Metal texture. Do not put it on views with text
  fields or system controls.
- Stable identity: `ForEach` over `Identifiable` values with stable ids.
  Never `.id(UUID())` on a row: every update rebuilds it.
- Never `ForEach($array)` over data the user can delete. A row can read an
  index that no longer exists and crash. Iterate values, and look up a
  binding by id.
- Live lists (search results as you type) do not animate. Speed wins over
  motion. Rows cross-fade in place at most.

## Images

- Thumbnails: decode at the size you show with ImageIO, not with a full
  `UIImage(data:)`:

  ```swift
  nonisolated func thumbnail(at url: URL, maxPixels: Int) -> CGImage? {
      let source = CGImageSourceCreateWithURL(url as CFURL,
          [kCGImageSourceShouldCache: false] as CFDictionary)
      guard let source else { return nil }
      return CGImageSourceCreateThumbnailAtIndex(source, 0, [
          kCGImageSourceCreateThumbnailFromImageAlways: true,
          kCGImageSourceShouldCacheImmediately: true,
          kCGImageSourceCreateThumbnailWithTransform: true,
          kCGImageSourceThumbnailMaxPixelSize: maxPixels] as CFDictionary)
  }
  ```

  `maxPixels` is the view size in points times the screen scale (3 on
  most iPhones). Call it from a `@concurrent` function.
- For a `UIImage` you already hold, `await image.byPreparingThumbnail(ofSize:)`
  decodes a small copy off the main thread.
- Photos from `PhotosPicker`: load the `Data`, write it to a file, and
  downsample from the file. Keep the full image out of memory.
- Cache decoded thumbnails in an `NSCache` keyed by id and size. It empties
  itself when memory runs low.
- `AsyncImage` gives no control over decode size. For long lists or large
  images, load and downsample yourself.

## SwiftUI updates

- One `@Observable` model per area. A view reads only the properties it
  shows, so a change re-renders only those views. Mark caches and
  timers `@ObservationIgnored`.
- `let _ = Self._printChanges()` as the first line of `body` prints why
  the view updated (`@self`, `@identity`, or a property name). Remove it
  before you commit.
- A value that changes many times a second (a timer, a progress value)
  lives in its own small object, read only by the view that shows it.
- Sort and filter in the model or the query, not in `body`. `body` runs
  often.

## SwiftData

- Filter and sort in the query: `@Query(filter: #Predicate<Todo> { !$0.isDone },
  sort: \Todo.due)`. A `filter` in `body` loads every object first.
- Big stores: `@Query(descriptor)` with a `FetchDescriptor` that sets
  `fetchLimit`, and pages with `fetchOffset`. Counts:
  `modelContext.fetchCount(descriptor)`, not `.count` on a fetched array.
- Min and max: a `FetchDescriptor` with a sort and `fetchLimit = 1`, not a
  fetch of every object.
- Add `#Index<Todo>([\.due])` for properties you filter or sort on often.
- A list that shows two fields of a large model: set `propertiesToFetch`
  on the descriptor. Relationships the rows show: set
  `relationshipKeyPathsForPrefetching`.
- Read sort keys once, then sort. Reading `@Model` properties inside a sort
  comparator costs an observation and a fault per comparison.
- A `body` that reads thousands of model properties pays observation
  tracking for each one. Map to plain structs for big lists.
- Bulk work (import, cleanup) runs in a `@ModelActor` with its own context
  and saves in batches. Check that the visible list updates after the
  save.
- `persistentModelID` changes on the first save. Select and look up by your
  own `uid: UUID` property.

## Background work with Swift concurrency

The template uses main-actor default isolation: everything runs on the main
actor unless you say otherwise.

- Heavy pure work: a `nonisolated` function marked `@concurrent` runs on the
  shared pool. Await it from the view or model.
- Shared mutable state used off the main thread: an `actor`.
- `Task.detached` only when the work must not inherit the caller's actor or
  priority.
- Hand results back to the main actor before you touch UI state.
- Prefer `.task` to `Task { }` in `onAppear`: SwiftUI cancels it when the
  view goes away. Check `Task.isCancelled` in long loops.

## Memory

**Symptom:** the app vanishes without a crash report, often after photos
or a long session.
**Cause:** it went over the phone's memory limit, and the system killed it.
The phone logs a `JetsamEvent` report under Settings > Privacy & Security >
Analytics & Improvements > Analytics Data.

- The simulator has no memory limit. Measure memory on a device, or watch
  `XCTMemoryMetric` and the Allocations template grow on the simulator.
- `os_proc_available_memory()` returns the bytes left before the limit.
  Log it around a heavy step.
- Caches answer memory warnings. `NSCache` does it on its own. Your own
  caches observe `UIApplication.didReceiveMemoryWarningNotification`.
  Simulator app: Debug > Simulate Memory Warning.
- Leaks: a closure stored on a model that captures the model, or a `Task`
  that loops forever and holds `self`. Capture `[weak self]`, or keep the
  task in `.task` so it ends with the view. Find them with the Leaks
  template.

## Timers, location, and energy

- Stop work when the app leaves the foreground: read `scenePhase` and stop
  timers, animations, and location updates when it is not `.active`.
- Give every repeating timer a tolerance (`timer.tolerance = interval / 10`)
  so iOS can group wake-ups.
- Location: ask for the lowest accuracy that works, and stop updates when
  the screen that needs them goes away.
- Background refresh runs when iOS decides (`BGTaskScheduler`). Plan for
  hours, not minutes, and do not try to keep the app awake.
- No polling a server. Fetch on open and on pull to refresh, or use push.
- Check `ProcessInfo.processInfo.isLowPowerModeEnabled` and
  `thermalState`. At `.serious` or `.critical`, lower frame rates and
  pause optional work.

## Measuring

Measure the release build. Debug builds are 3 to 10 times slower in
Swift and lie about where the time goes.

### Release build on the simulator

`tools/sim.sh` boots the simulator. Then:

```bash
UDID=$(xcrun simctl list devices booted | grep -Eo '[0-9A-F-]{36}' | head -1)
xcodebuild -project <App>.xcodeproj -scheme <App> -configuration Release \
  -destination "id=$UDID" -derivedDataPath ~/Library/Developer/<App>/Release build
xcrun simctl install "$UDID" \
  ~/Library/Developer/<App>/Release/Build/Products/Release-iphonesimulator/<App>.app
xcrun simctl launch "$UDID" <bundle id> -APP_STORE memory -APP_SEED 1
```

### Release build on a device

The phone needs Developer Mode on and a signing team in `project.yml`.

```bash
xcrun devicectl list devices                     # name and identifier
xcodebuild -project <App>.xcodeproj -scheme <App> -configuration Release \
  -destination 'generic/platform=iOS' -allowProvisioningUpdates \
  -derivedDataPath ~/Library/Developer/<App>/Release build
xcrun devicectl device install app --device "<name>" \
  ~/Library/Developer/<App>/Release/Build/Products/Release-iphoneos/<App>.app
xcrun devicectl device process launch --device "<name>" <bundle id>
```

### Traces

```bash
xcrun xctrace list templates
xcrun xctrace list devices
# CPU and hangs
xcrun xctrace record --template 'Time Profiler' --device "$UDID" --attach <App> \
  --time-limit 10s --output /tmp/<App>.trace
# Scrolling, on a device
xcrun xctrace record --template 'Animation Hitches' --device "<name>" --attach <App> \
  --time-limit 15s --output /tmp/<App>-hitches.trace
```

App Launch needs xctrace to start the app itself (`--launch`). Check
`xcrun xctrace help record` for the target form your Xcode accepts.

### Traces as text

```bash
xcrun xctrace export --input /tmp/<App>.trace --toc
xcrun xctrace export --input /tmp/<App>.trace \
  --xpath '/trace-toc/run[@number="1"]/data/table[@schema="time-profile"]' > /tmp/profile.xml
```

The XML refers to repeated frames by `ref` id. A short script that resolves
the ids and prints the callee tree under one function shows the cause in
one step. Delete the `.trace` and the XML afterwards: they hold the app's
environment, secrets included.

### Signposts

Wrap the work you want to time, so traces show it by name in the Points of
Interest track:

```swift
let signposter = OSSignposter(subsystem: "<bundle id>", category: .pointsOfInterest)
let state = signposter.beginInterval("loadLibrary")
// ...
signposter.endInterval("loadLibrary", state)
```

### First frame from a script

"Feels slow" is a number once you log the time from a tap to the first
frame committed after it. In the app, in the tap handler:

```swift
let start = CACurrentMediaTime()
let observer = CFRunLoopObserverCreateWithHandler(nil,
    CFRunLoopActivity.beforeWaiting.rawValue, false, CFIndex.max) { obs, _ in
    log.notice("frame \((CACurrentMediaTime() - start) * 1000) ms")   // after Core Animation's commit
    CFRunLoopRemoveObserver(CFRunLoopGetMain(), obs, .commonModes)
}
CFRunLoopAddObserver(CFRunLoopGetMain(), observer, .commonModes)
```

`log` is a `Logger(subsystem: "<bundle id>", category: "perf")`. Read it
from the simulator:

```bash
xcrun simctl spawn booted log stream --predicate 'subsystem == "<bundle id>"'
```

Run it six times. The first run is the cold one; report it apart.

### XCTest metrics

A performance test turns a number into a check that runs again after every
change. Put it in `UITests/PerfTests.swift`:

```swift
import XCTest

@MainActor
final class PerfTests: XCTestCase {
    func testLaunch() {
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }

    func testScrollLibrary() {
        let app = XCUIApplication()
        app.launchArguments = ["-APP_STORE", "memory", "-APP_SEED", "1"]
        app.launch()
        let list = app.collectionViews["library.list"]   // accessibilityIdentifier
        let options = XCTMeasureOptions()
        options.invocationOptions = [.manuallyStop]
        measure(metrics: [XCTOSSignpostMetric.scrollingAndDecelerationMetric],
                options: options) {
            list.swipeUp(velocity: .fast)
            stopMeasuring()
            list.swipeDown(velocity: .fast)
        }
    }
}
```

Other metrics: `XCTClockMetric` (wall time), `XCTCPUMetric`,
`XCTMemoryMetric`, and `XCTOSSignpostMetric(subsystem:category:name:)` for
your own signposts. Run only these tests, in release:

```bash
xcodebuild test -project <App>.xcodeproj -scheme <App> -configuration Release \
  -destination "id=$UDID" -derivedDataPath ~/Library/Developer/<App>/Release \
  -only-testing:<UI test target>/PerfTests
```

The log prints the average and the relative standard deviation per metric.
Take the UI test target name from `project.yml`.
