---
name: build-and-verify
description: Build a SwiftUI iPhone app from the command line, run it in the simulator, and check light and dark snapshots of every screen before calling a change done. Use after any UI code change, when a build fails, or when the user asks to run, screenshot, or check the app.
allowed-tools: Bash(tools/*) Bash(xcrun simctl *) Bash(xcodegen *) Read
---

# Build and verify

A change is done when five things are true:

1. `tools/build.sh` prints `BUILD OK` with no warnings.
2. `tools/test.sh` prints `UNIT OK` and `UI OK`.
3. You looked at the light and dark snapshots of every screen you touched.
4. The snapshots match what the user story or reference screenshot asks for.
5. `tools/grid-lint.sh` prints PASS (`layout-grid` skill).

App not made from the `new-ios-app` template (a hand-made Xcode project,
CocoaPods, Swift 5)? Map the commands below with
[existing-app.md](existing-app.md) first.

Do not report a UI change as done from the code alone. SwiftUI that compiles
can still render a clipped title, an empty list, or white text on white.

## 1. Build

```bash
tools/build.sh                                          # simulator build, errors and warnings only
tools/build.sh --run -APP_STORE memory -APP_SEED 1      # also install and launch with sample data
tools/build.sh --device                                 # a real iPhone build: checks signing
```

Fix the first error first: later errors often come from it. The full log is
in `~/Library/Developer/<App>/DerivedData/build.log`. A file that is "not in
scope" right after you made it: run `xcodegen generate`.

## 2. Snapshot

`tools/snap.sh` runs `UITests/SnapshotTests.swift`. For each screen it
launches the app fresh with sample data and an in-memory database, opens the
screen with real taps, and saves a PNG in light and in dark:

```bash
tools/snap.sh
# SNAPSHOT /tmp/<App>-shots/workouts-light.png
# ...
# SNAPSHOT done: 26 images in /tmp/<App>-shots
SNAP_SCREENS=history,settings tools/snap.sh     # only these; keeps the others
SIM_DEVICE="iPhone 17e" tools/snap.sh            # the smallest current iPhone
```

A new screen, sheet, or state gets one `Screen(...)` entry that opens it from
a fresh launch. A sheet, an alert, a keyboard, and a running timer each need
their own entry: they are what breaks.

How it works, so you can fix it:

- The test process writes straight to `/tmp` on the Mac: simulator processes
  share the Mac's file system. `TEST_RUNNER_SNAP_DIR` reaches the test as
  `SNAP_DIR`.
- `-APP_APPEARANCE dark` sets `.preferredColorScheme` on the root view, so
  bars, sheets, and the keyboard follow. `xcrun simctl ui <udid> appearance
  dark` switches the whole simulator instead.
- The status bar shows 9:41 and full bars because `tools/sim.sh` sets
  `simctl status_bar override`.
- A row below the fold does not exist for XCUITest yet: lists load lazily.
  Search for it, scroll to it, or pick one near the top.

### Seed data

Empty screens only show empty states. `App/SeedData.swift` fills an empty
database when `-APP_SEED 1` is set. Grow it with the app: long and short
names, every state, dates in the past, and only what a person can create in
the app. Charts need at least four points to show a trend.

## 3. Check the grid

```bash
tools/grid-lint.sh
```

PASS, or call the Skill tool with `layout-grid`.

## 4. Look

Open the PNGs with the Read tool. Twenty-six full-size iPhone shots are a lot
of tokens: join them into one sheet first (a short Swift script with AppKit
that draws each PNG into a grid works well), then open single shots where
something looks off. Check, in this order:

- Nothing is blank, clipped, or overlapping. Long names wrap or truncate on
  purpose. The tab bar and the home indicator do not cover content.
- Dark mode is readable. No fixed white or black surfaces.
- Text inside a `Button` is not tinted by accident: inside a button, `.primary`
  resolves to the tint. Use `Color.primary` for plain text there.
- The screen matches the story or reference screenshot (layout, labels, order).
- The `ios-design` rules hold: system bars, glass only on floating controls,
  one accent, SF Symbols, Dynamic Type styles, empty states with an action.

Describe what you see in one or two sentences per screen in your report, and
name the PNG paths so the user can open them.

## 5. Behavior

Snapshots show state, not behavior. Every story with a flow gets a test in
`UITests/FlowTests.swift`; every rule gets a unit test in the Kit. The
`test-ios-app` skill has the patterns.

## 6. Commit

When the build is clean, the tests pass, and the snapshots look right, commit
with a message that says what the user can now do: "Log a set with one tap",
not "Update views".

Done when the five conditions at the top hold and the change is committed.
