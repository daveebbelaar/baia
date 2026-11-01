---
name: debug-ios-app
description: Find the cause of a bug in an iPhone app before fixing it, from a failing test or a repro in the simulator, with unified logs, crash reports, the debugger, the app's data files, and device logs. Use when the app crashes, hangs, shows wrong data, a test fails, or something works in the simulator but not on the phone.
allowed-tools: Bash(tools/*) Bash(xcrun *) Bash(log *) Read
---

# Debug an iOS app

Find the cause before you change code. The loop:

```text
reproduce -> make it fail on command -> read the evidence -> one cause -> fix -> the failing check passes -> keep the check
```

## 1. Reproduce on command

A bug you cannot trigger with one command is a bug you cannot prove fixed.

- Logic bug: a unit test in `Packages/<App>Kit/` that fails.
- Flow bug: a `FlowTests` test that fails (`tools/test.sh ui FlowTests/testX`).
- Looks wrong: a snapshot entry that shows it (`SNAP_SCREENS=x tools/snap.sh`).
- Only on the phone: write down the exact steps, the iOS version, and the
  build number from Settings in the app, and go to step 5.

The step is done when one command shows the bug.

## 2. Read the logs

The template logs with `os.Logger` (`App/Log.swift`), subsystem = bundle id.

```bash
U=$(tools/sim.sh --udid)
xcrun simctl spawn $U log stream --level debug --predicate 'subsystem == "<bundle id>"'
xcrun simctl spawn $U log show --last 5m --predicate 'subsystem == "<bundle id>"'
```

`print` goes nowhere once the app runs outside Xcode. Add `Log.app.debug`
lines on the path you suspect, rebuild, repeat. Mark values
`privacy: .public` or they show as `<private>`.

## 3. Read the crash

A crash in the simulator writes a report on the Mac:

```bash
ls -t ~/Library/Logs/DiagnosticReports/ | grep -i <App> | head -3
```

Open the newest `.ips` with the Read tool. Look for the crashed thread and
the first frame in your own code. Common causes:

| Report says | Usual cause |
| --- | --- |
| `Fatal error: Unexpectedly found nil` | A force unwrap. Find the `!` on that line |
| `Index out of range` | A list changed while a view held an old index (deleting in `onDelete` from a filtered array) |
| `EXC_BREAKPOINT` in SwiftData | A model used after it was deleted, or a `#Predicate` the store cannot translate |
| `Could not open the database` from `AppConfig` | A new non-optional property with no default value |
| `dispatch_assert_queue` / main actor | UI touched off the main actor |

## 4. Look at the data

The app's files in the simulator, including the SwiftData store and
UserDefaults:

```bash
D=$(xcrun simctl get_app_container $U <bundle id> data)
ls "$D/Library/Application Support/"           # default.store, -wal, -shm
plutil -p "$D/Library/Preferences/<bundle id>.plist"
sqlite3 "$D/Library/Application Support/default.store" '.tables'
```

Read only. Tests and snapshots use `-APP_STORE memory`; this is for a bug the
user saw with real data in the simulator.

## 5. Works in the simulator, not on the phone

The simulator is the Mac: fast CPU, lots of memory, no real background
limits, no real notifications timing. On the phone:

- **See the device log** with the phone on USB or Wi-Fi, trusted:
  `xcrun devicectl list devices`, then Console.app (pick the iPhone, filter by
  the bundle id), or run the app from Xcode and read the console.
- **TestFlight crashes** show up in App Store Connect > TestFlight > Crashes,
  and in Xcode > Window > Organizer > Crashes, already symbolicated because
  `release.sh` uploads symbols.
- **Background**: iOS suspends the app seconds after it leaves the screen.
  Timers stop. Store when something ends (a date), not how much is left.
- **Permissions**: a denied permission on the phone looks like "no data".
  Check the authorization status before reading.
- **Release build differences**: the TestFlight build is Release. Reproduce
  with `xcodebuild -configuration Release` in the simulator before guessing.

## 6. The debugger

For state you cannot log: run the app from Xcode (`open <App>.xcodeproj`, pick
the simulator, Run) and set a breakpoint, or attach LLDB to the simulator
process:

```bash
xcrun simctl launch --wait-for-debugger $U <bundle id>
lldb -n <App>       # then: continue, bt, frame variable
```

MobileBuildMCP (`drive-simulator` skill) gives an agent the same through MCP
tools.

## 7. Fix and keep the check

Change one thing. Run the failing check: it passes. Run `tools/test.sh`: all
pass. Keep the new test, and if the cause was a rule worth remembering, add a
line to `docs/FIXLOG.md`: symptom, cause, fix, `Rule: ...`.

Done when one command showed the bug, the cause is named in one sentence, the
same command now passes, and the full test run is green.
