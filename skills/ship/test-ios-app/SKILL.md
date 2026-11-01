---
name: test-ios-app
description: Test an iPhone app at three levels, from Swift Testing unit tests in the logic package to XCUITest flows that tap through the real app in the simulator, plus manual checks on a phone. Use when adding logic, fixing a bug, before a TestFlight build, or when the user asks for tests, end-to-end checks, or "make sure it works".
---

# Test an iOS app

Three levels, cheapest first. Each story gets the cheapest level that can
prove its acceptance lines. A bug fix starts with a test that fails.

| Level | Proves | Speed | Tag in STORIES.md |
| --- | --- | --- | --- |
| Unit tests (Swift Testing, `Packages/<App>Kit/`) | Rules, math, parsing, dates | Seconds, on the Mac | `[unit]` |
| UI flows (XCUITest, `UITests/FlowTests.swift`) | A person's path through real screens, data that survives a relaunch | 10 to 30 s per test | `[ui]` |
| Snapshots (`UITests/SnapshotTests.swift`) | How every screen looks, light and dark | A few minutes | `[snap]` |
| On a phone (TestFlight) | Haptics, notifications, background, the camera, real speed | Minutes, by a person | `[manual]` |

```bash
tools/test.sh          # unit, then UI flows
tools/test.sh unit     # Kit only
tools/test.sh ui       # all FlowTests
tools/test.sh ui FlowTests/testLogAWorkoutEndToEnd    # one test
```

## 1. Unit tests

Logic lives in `Packages/<App>Kit/`, a Swift package with no UI. Its tests
run on the Mac with `swift test`: no simulator, no app launch.

```swift
import Testing
@testable import RepsKit

@Test("Epley one-rep max", arguments: [(100.0, 1, 100.0), (100.0, 10, 133.333), (0.0, 5, 0.0)])
func oneRepMax(weight: Double, reps: Int, expected: Double) {
    #expect(abs(Strength.oneRepMax(weightKg: weight, reps: reps) - expected) < 0.01)
}
```

- Move a rule into the Kit the moment it has a branch. A view should only
  call it.
- Pass the clock and the locale in: `now: Date`, `locale: Locale = .current`.
  A Mac set to Dutch formats 62.5 as "62,5", and a test that assumes "." fails
  only on that Mac.
- Timers store when they end, not how much is left. Then a test can prove
  "the app was in the background for five minutes" with two dates.
- Table tests (`arguments:`) for anything with more than three cases.

## 2. UI flows

One test per user story, named after what the person can do
(`testMakeMyOwnRoutine`). The test launches the app, taps by
`accessibilityIdentifier`, and checks what a person would see.

```swift
@MainActor
func testMakeMyOwnRoutine() {
    let app = XCUIApplication.launched()
    app.buttons["workouts.add"].tapWhenReady()
    let save = app.buttons["editor.save"]
    XCTAssertFalse(save.isEnabled)
    app.textFields["editor.name"].tapWhenReady()
    app.typeText("Arms")
    ...
}
```

Rules that keep flows green:

- **Launch clean.** `XCUIApplication.launched()` in `UITests/AppLauncher.swift`
  passes `-APP_STORE memory`, a pinned accent, and a pinned language and
  region (`-AppleLanguages (en) -AppleLocale en_US`). UserDefaults survive
  between launches in the simulator, so pin every setting a test can change.
- **Query by type to read state.** `app.buttons["editor.save"].isEnabled`, not
  a query over any element type: that can match a toolbar wrapper that is
  always enabled. Read a field's text with `.value`, a button's with `.label`.
- **Wait, never sleep.** `waitForExistence(timeout:)` and
  `waitForNonExistence(timeout:)`. `tapWhenReady()` fails with the id when the
  element never shows.
- **Lists load lazily.** A row below the fold does not exist yet. Search,
  scroll, or pick a row near the top.
- **Save on every important action.** SwiftData autosaves later. A test that
  terminates the app right after a tap catches the data loss a person sees
  when iOS kills the app between sets: call `try? context.save()` in the
  action.
- **Relaunch tests** need a store on disk. The template's pattern:
  `-APP_STORE_NAME <unique name>` keeps a separate store in Application
  Support, so the test never touches real data.
- **System prompts** (notifications, camera) block taps. Skip the request in
  tests with a launch argument the app reads (`-APP_NO_PROMPTS 1`), and test
  the real prompt by hand.
- **Navigation-link pickers** can stay open after a choice on iOS 26. Tap
  back if the back button is still there.
- **Isolation.** The UI test target uses `SWIFT_DEFAULT_ACTOR_ISOLATION:
  nonisolated` and each test is `@MainActor`, like Xcode's own template.

When a flow fails, read the log first (`tools/test.sh` names it). The result
bundle has a screenshot of every failure:

```bash
xcrun xcresulttool get test-results tests --path /tmp/<App>-tests.xcresult
xcrun xcresulttool export attachments --path /tmp/<App>-tests.xcresult --output-path /tmp/<App>-failures --only-failures
```

To see the screen at a step, add `print(app.debugDescription)` before the
failing line: it prints the whole element tree with ids, labels, and values.

## 3. Snapshots

`tools/snap.sh` (`build-and-verify` skill). A screen that only a flow can
reach still gets a snapshot entry: the entry opens it with taps.

## 4. On a phone

Some things the simulator cannot prove: haptics, notification delivery with
the app in the background, Live Activities on the Lock Screen, HealthKit with
real data, the camera, and how fast it feels. Mark them `[manual]` in the
story and list them in the TestFlight notes ("What to Test") so the user
checks them on the phone.

## Before a TestFlight build

```bash
tools/test.sh && tools/snap.sh && tools/grid-lint.sh
```

All three pass, or there is no build.

Done when every acceptance line of the story maps to a passing unit test, a
passing flow, a snapshot you looked at, or a named manual check, and a bug
fix has a test that failed before the fix.
