---
name: new-ios-app
description: Create a native iPhone app in SwiftUI from a working template (XcodeGen project, SwiftData, a logic package, UI tests, snapshot tests, an Icon Composer icon, build and release scripts, git), driven from the command line. Use when the user wants to start a new iOS app or scaffold an iPhone project.
argument-hint: "<AppName> <bundle-id> [parent-folder] [team-id]"
allowed-tools: Bash(*/new-app.sh *) Bash(git *) Bash(tools/*) Bash(xcrun simctl *) Read Write Edit
---

# New iOS app

The template builds, tests, and snapshots as is. The first run proves the
toolchain works before you write feature code.

## What the template is

An XcodeGen spec that generates the Xcode project, so an agent edits plain
text and never a `.pbxproj`. Every file is readable and every step runs from
the terminal. You can still open the project in Xcode any time.

```text
<AppName>/
  project.yml            XcodeGen: app + UI test targets, iOS 26, Swift 6, main-actor default
  ExportOptions.plist    TestFlight upload settings (internal testing only)
  CLAUDE.md              build, test, and design rules for agents
  App/
    <AppName>App.swift   entry point
    AppConfig.swift      launch arguments, database location
    Models.swift         SwiftData model, the tabs
    ContentView.swift    TabView with the Tab API
    ItemsView.swift      list, empty state, add sheet, swipe to delete
    SettingsView.swift   Form: accent color, version
    SeedData.swift       sample data for snapshots and UI tests
    Log.swift            os.Logger with your bundle id as subsystem
    PrivacyInfo.xcprivacy  the privacy manifest
    UI/Theme.swift       accent colors, Palette, Radius, Motion
    UI/Grid.swift        Space: the 4 pt scale, 44 pt hit target
  Packages/<AppName>Kit/ logic with no UI; `swift test` on the Mac in seconds
  UITests/
    AppLauncher.swift    launches with an in-memory database, finds controls by id
    FlowTests.swift      end-to-end flows, one per story
    SnapshotTests.swift  every screen, light and dark, PNGs to /tmp
  Icon/AppIcon.icon      Icon Composer file: JSON plus SVG layers
  tools/
    sim.sh               picks and boots one simulator, status bar at 9:41
    build.sh             xcodegen + xcodebuild; --run installs and launches
    test.sh              unit, then UI flows
    snap.sh              runs SnapshotTests, writes /tmp/<AppName>-shots/
    grid-lint.sh         flags spacing off the 4 pt grid
    icon_review.sh       renders every icon look into one PNG
    release.sh           --archive for a local archive, --upload to send it to Apple
```

## Steps

1. Check the toolchain:

   ```bash
   xcodebuild -version              # Xcode 26 or later
   xcodegen --version               # brew install xcodegen
   xcrun simctl list devices available | grep iPhone
   ```

   No iPhone simulators: `xcodebuild -downloadPlatform iOS`.

2. Pick the name (one UpperCamelCase word) and bundle id (reverse DNS,
   `com.yourname.app`). If `docs/BRIEF.md` exists, use its name. The bundle
   id is permanent once the app is on App Store Connect.

3. Run the script with the parent folder. It copies the template, fills in
   the name, bundle id, and team, runs `git init`, and commits. It keeps a
   folder that holds only `docs/`.

   ```bash
   "${CLAUDE_SKILL_DIR}/scripts/new-app.sh" Tasks com.yourname.tasks ~/Developer
   ```

   The team id comes from the fourth argument, or from the first "Apple
   Development" certificate in the keychain. With two teams (a company and a
   personal one), pass the one that should own the app. Find team ids with
   `security find-certificate -a -c "Apple Development" -p | openssl x509 -noout -subject`
   (the `OU=` field). No team is fine for the simulator.

4. Build and run it in the simulator:

   ```bash
   cd ~/Developer/Tasks && tools/build.sh --run -APP_STORE memory -APP_SEED 1
   ```

   Check: `BUILD OK` and `RUNNING`. To watch, `tools/sim.sh --open`, or the
   simulator panel in the Claude desktop app (`drive-simulator` skill).

5. Run the checks the template ships with, then look at the snapshots
   (`build-and-verify` skill):

   ```bash
   tools/test.sh      # UNIT OK, UI OK
   tools/snap.sh      # SNAPSHOT done: 10 images in /tmp/Tasks-shots
   ```

6. If `docs/BRIEF.md` exists, rename `Item` to the brief's main type and the
   tabs to the brief's tabs. Nothing else: features go through
   `improve-loop`, one story at a time. Build, test, snapshot, commit.

## Rules the template encodes

- **One simulator.** `tools/sim.sh` picks `SIM_DEVICE` (default iPhone 17 Pro)
  and every tool uses its UDID. Tests, snapshots, and the user's view then
  agree. `booted` picks at random when two are up.
- **Never the real database.** Tests, snapshots, and agents pass
  `-APP_STORE memory`. UserDefaults reads `-KEY value` launch arguments, so
  the same flags work from XCUITest, `simctl launch`, and `tools/build.sh --run`.
- **Build output outside the repo.** `~/Library/Developer/<AppName>/`. Inside
  Dropbox or iCloud Drive, DerivedData syncs gigabytes and slows every build.
- **The project file is generated.** `tools/build.sh` reruns `xcodegen` when
  `project.yml` or the file list changes. A new Swift file needs no edit
  anywhere else.
- **Every control has an `accessibilityIdentifier`**, named
  `<screen>.<thing>`. UI tests, AXe, and the simulator panel find it.

## When the build fails

- `cannot find 'X' in scope` for a file you just added: the project was not
  regenerated. Run `xcodegen generate` and build again.
- `main actor-isolated ... nonisolated overridden declaration` in UI tests:
  the UI test target must keep `SWIFT_DEFAULT_ACTOR_ISOLATION: nonisolated`
  and mark each test `@MainActor`. The template does this.
- `No available simulator named ...`: set `SIM_DEVICE` to a name from
  `xcrun simctl list devices available`.
- Signing errors on `--device` or `release.sh`: the `testflight` skill.
- Concurrency errors: call the Skill tool with `swift-swiftui`.

Done when `tools/build.sh --run` shows the app in the simulator, `tools/test.sh`
prints UNIT OK and UI OK, the snapshots show every screen in light and dark,
and the first commit exists.
