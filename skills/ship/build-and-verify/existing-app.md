# Existing app

The skill assumes the `new-ios-app` template. For any other app, find the
equivalent of each tool once, write it into the app's `CLAUDE.md`, and use
it from then on.

| Template tool | Find in an existing app |
| --- | --- |
| `project.yml` | The `.xcodeproj` or `.xcworkspace`. List schemes: `xcodebuild -list -project App.xcodeproj` |
| `tools/sim.sh` | `xcrun simctl list devices available`, then `xcrun simctl bootstatus <udid> -b` |
| `tools/build.sh` | `xcodebuild build -scheme App -destination "id=<udid>" -derivedDataPath ~/Library/Developer/App/DerivedData` |
| `tools/build.sh --run` | `xcrun simctl install <udid> <path>/App.app && xcrun simctl launch <udid> <bundle id>` |
| `tools/test.sh` | `xcodebuild test -scheme App -destination "id=<udid>" -resultBundlePath /tmp/App.xcresult` |
| `tools/snap.sh` | None. Copy `UITests/SnapshotTests.swift` and `AppLauncher.swift` from the template into the app's UI test target |
| `-APP_STORE memory` | None. Add a launch argument that swaps the store for an in-memory one before any test touches data |

## Things to check first

- **Workspace or project.** CocoaPods and some SPM setups need
  `-workspace App.xcworkspace`, not `-project`.
- **The app's UI test target.** No target: add one. In a plain Xcode project
  that is a GUI step (File > New > Target > UI Testing Bundle); ask the user,
  or move the project to XcodeGen.
- **Moving to XcodeGen.** Worth it when an agent will add files often. Write
  `project.yml` with the same targets, bundle ids, and build settings
  (`xcodebuild -showBuildSettings` lists them), generate, build, and diff the
  settings before you delete the old project.
- **DerivedData inside the repo or Dropbox.** Pass `-derivedDataPath` to a
  folder in `~/Library/Developer/`.
- **Swift 5 language mode.** Leave it. Strict concurrency is its own
  migration (`swift-swiftui` skill).
