# __APP_NAME__

A native iPhone app in SwiftUI. Data stays on the phone in a local SwiftData
database. No server, no account.

## Layout

- `App/` the app. `__APP_NAME__App.swift` is the entry point; `AppConfig.swift` reads the launch arguments and opens the database.
- `Packages/__APP_NAME__Kit/` rules and data logic with no UI. Its tests run on the Mac with `swift test`.
- `UITests/FlowTests.swift` end-to-end flows; `UITests/SnapshotTests.swift` every screen in light and dark.
- `project.yml` the XcodeGen spec. `__APP_NAME__.xcodeproj` is generated from it and stays out of git. Change settings in `project.yml`, never in Xcode.
- `Icon/AppIcon.icon` the app icon, an Icon Composer file (JSON plus SVG layers). Xcode compiles it. `tools/icon_review.sh` renders every look into one PNG.
- `docs/` the brief, the screen index, and the user stories, when they exist.
- Build output goes to `~/Library/Developer/__APP_NAME__/`, never into the repo.

## Build and check

- Simulator: `tools/sim.sh` boots one (`SIM_DEVICE`, default iPhone 17 Pro) and fixes the status bar at 9:41. Every tool uses that one.
- Build: `tools/build.sh`. Run in the simulator: `tools/build.sh --run -APP_STORE memory -APP_SEED 1`. Fix every warning.
- Unit tests: `tools/test.sh unit`. UI flows: `tools/test.sh ui`. Both: `tools/test.sh`. Every story with logic adds a unit test; every story with a flow adds a test to `FlowTests.swift`.
- Snapshots: `tools/snap.sh` writes `/tmp/__APP_NAME__-shots/<screen>-light.png` and `-dark.png`. Open them with the Read tool and look. A new screen gets an entry in `SnapshotTests.swift`.
- Grid: `tools/grid-lint.sh` prints PASS.
- Launch arguments: `-APP_STORE memory` (in-memory database), `-APP_SEED 1` (sample data), `-APP_TAB <tab>`, `-APP_APPEARANCE light|dark`, `-APP_ACCENT <id>`.
- Tests, snapshots, and agents always pass `-APP_STORE memory`. Never test against the real database.
- A change is done when the build has no errors or warnings, the tests pass, the grid lint passes, and you looked at the light and dark snapshots of every screen you touched.

## Driving the app

- Find controls by `accessibilityIdentifier`. Every button, field, row, and tab has one, named `<screen>.<thing>`.
- Screenshot the running simulator: `xcrun simctl io booted screenshot /tmp/__APP_NAME__-now.png`.
- Logs: `xcrun simctl spawn booted log stream --level debug --predicate 'subsystem == "__BUNDLE_ID__"'`.

## Design rules

- Apple's controls and system styles first: `TabView`, `NavigationStack`, `List`, `Form`, sheets with detents, toolbars.
- Only the accent color is custom: `App/UI/Theme.swift`. Views use `.tint`, `Palette.accent`, `Palette.accentText`, and `Palette.onAccent`. Never hard-code colors, radii, or durations: use `Palette`, `Radius`, and `Motion`.
- Spacing comes from `Space` in `App/UI/Grid.swift`, on a 4 pt grid. Tap targets are at least 44 pt.
- Text uses Dynamic Type styles (`.body`, `.headline`). Never fixed font sizes for text people read.
- Colors: `.primary`, `.secondary`, `.tint`, and system colors. Never fixed grays or white for text.
- `Label` for icon and text pairs. SF Symbols for icons.
- `ContentUnavailableView` for empty states, with a button for the first action.
- Liquid Glass belongs to bars and floating controls, never to content.

## Ship

- TestFlight: `tools/release.sh --upload` archives and uploads (testflight skill).
- App Store: the app-store skill.
- `PrivacyInfo.xcprivacy` lists every required-reason API and data type the app uses. Update it with the feature.

## Skills

The baia plugin has a skill for each step: `ios-design`, `design-system`,
`layout-grid`, `ux-design`, `swift-swiftui`, `ios-integrations`,
`performance`, `build-and-verify`, `drive-simulator`, `test-ios-app`,
`debug-ios-app`, `app-icon`, `user-stories`, `improve-loop`, `testflight`,
and `app-store`. Use them.

## Git

- Commit after each working change, with a message that says what the user can now do.
