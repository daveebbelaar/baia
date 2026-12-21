---
name: drive-simulator
description: Drive the iOS Simulator from an agent, with the Claude desktop simulator panel, simctl, AXe, and MobileBuildMCP, to watch the app, tap through it, read its screen, and set up device state. Use when the user wants to see the app running, asks the agent to try a flow by hand, needs a permission, push, deep link, location, or appearance set in the simulator, or picks a simulator tool.
allowed-tools: Bash(xcrun simctl *) Bash(tools/*) Bash(axe *) Read
---

# Drive the simulator

The simulator is a Mac process. An agent can boot it, install the app, tap,
type, read the screen, and change the device's state, all without a person
at the keyboard. Pick the tool by what you need.

| Need | Tool |
| --- | --- |
| The user watches the app live while you work | Claude desktop simulator panel |
| Boot, install, launch, deep links, appearance, permissions, push, status bar, logs, screenshots | `xcrun simctl` (always there) |
| Tap and type by accessibility id from a shell, in any agent | AXe |
| Build, run, and debug through MCP tools in Claude Code or Codex | MobileBuildMCP |
| A repeatable flow that must keep working | XCUITest (`test-ios-app` skill), not hand taps |

Hand taps find bugs; tests keep them fixed. When a hand-driven flow finds a
bug, write it into `UITests/FlowTests.swift` before you fix it.

## 1. One simulator

```bash
tools/sim.sh            # boots SIM_DEVICE (default iPhone 17 Pro), status bar 9:41
tools/sim.sh --udid     # prints the UDID; use it, not "booted"
tools/sim.sh --open     # opens Device Hub (Xcode 27) or Simulator
```

`booted` picks any booted device when two are up. Every command below takes
the UDID: `U=$(tools/sim.sh --udid)`.

In [Device Hub](https://developer.apple.com/documentation/xcode/managing-your-simulated-and-physical-devices-in-device-hub), select the device printed by the script.

## 2. The Claude desktop simulator panel

In the Claude desktop app (macOS, Code tab), Claude has a built-in simulator
tool. It streams the simulator into a panel next to the chat, so the user
sees every tap. It drives the simulator directly: no computer use, no
Accessibility or Screen Recording permission. It works on simulators only,
not on a physical iPhone. The first use of a device asks the user once.

1. **Attach first**, before you build: the panel opens at once on a booted
   simulator. Nothing booted: run `tools/sim.sh`, then attach.
2. Build with `tools/build.sh`, then **launch** the built `.app`
   (`~/Library/Developer/<App>/DerivedData/Build/Products/Debug-iphonesimulator/<App>.app`).
3. **Screenshot, tap, swipe, type** in device points (origin top left). Take
   a screenshot first and tap in its frame. A swipe that starts within 4 pt
   of an edge is a system gesture (back, Home, Control Center); start further
   in to scroll.
4. Pass launch arguments for test data the same way the tests do:
   `-APP_STORE memory -APP_SEED 1`. Screenshots leave the Mac: never sign in
   to a real account on a simulator the panel shows.

From the terminal CLI there is no panel: use simctl and AXe, or computer use
on the simulator window as a last resort. Docs:
https://code.claude.com/docs/en/desktop-ios-simulator

## 3. simctl

```bash
xcrun simctl install $U <App>.app
xcrun simctl launch --terminate-running-process $U <bundle id> -APP_STORE memory -APP_SEED 1
SIMCTL_CHILD_API_BASE=http://localhost:8080 xcrun simctl launch $U <bundle id>   # env var reaches the app as API_BASE
xcrun simctl terminate $U <bundle id>
xcrun simctl openurl $U "myapp://workout/push"              # deep links and universal links
xcrun simctl io $U screenshot /tmp/now.png                  # what is on screen right now
xcrun simctl io $U recordVideo --codec=h264 /tmp/run.mov    # stop with Ctrl-C (SIGINT) or the file is empty
xcrun simctl ui $U appearance dark                          # light | dark
xcrun simctl ui $U content_size accessibility-extra-extra-extra-large   # Dynamic Type
xcrun simctl ui $U increase_contrast enabled
xcrun simctl privacy $U grant photos <bundle id>            # also: location, contacts, calendar, microphone, motion...
xcrun simctl push $U <bundle id> payload.json               # a push notification; JSON with "aps", 4 KB max
xcrun simctl location $U set 52.37,4.89                     # GPS
xcrun simctl get_app_container $U <bundle id> data          # the app's files: databases, UserDefaults plist
xcrun simctl spawn $U log stream --level debug --predicate 'subsystem == "<bundle id>"'
xcrun simctl status_bar $U override --time 9:41 --batteryState charged --batteryLevel 100
xcrun simctl erase $U                                       # factory reset (shut it down first)
```

Gotchas:

- `privacy grant` has no camera and no notifications service. Those prompts
  must be tapped, or skipped in tests with a launch argument the app reads
  (the template's `-APP_NO_PROMPTS 1` pattern).
- Arguments after the bundle id go to the app's UserDefaults. Environment
  variables need the `SIMCTL_CHILD_` prefix.
- UserDefaults, the keychain, and granted permissions survive app launches
  and reinstalls. Uninstall the app, or pass the value as a launch argument,
  to start clean.
- The simulator follows the Mac's language and region. Pin them per launch:
  `-AppleLanguages "(en)" -AppleLocale en_US`.

## 4. AXe: tap by id from any agent

AXe is a single CLI that drives the simulator through Apple's accessibility
APIs. It reads the screen as a tree and taps by `accessibilityIdentifier`,
so it does not break when the layout moves.

```bash
brew install cameroncooke/axe/axe
axe describe-ui --udid $U                      # every element: id, label, value, frame
axe tap --id workouts.add --udid $U            # by accessibilityIdentifier
axe tap --label "Start Workout" --udid $U      # by label
axe type 'Upper Body' --udid $U                # US keyboard characters only
axe swipe --start-x 200 --start-y 600 --end-x 200 --end-y 200 --udid $U
axe gesture scroll-down --udid $U
axe button home --udid $U
axe screenshot --output /tmp/now.png --udid $U
```

`axe init --client claude` installs AXe's own agent skill. idb (Meta) does
similar work but taps by coordinates only; prefer AXe.

## 5. MobileBuildMCP

MobileBuildMCP (formerly XcodeBuildMCP, now maintained by Sentry) gives an
agent MCP tools to build, run, test, read logs, and debug on simulators and
devices.

```bash
claude mcp add MobileBuildMCP -- npx -y mobilebuildmcp@latest mcp
codex mcp add MobileBuildMCP -- npx -y mobilebuildmcp@latest mcp
```

The template's scripts already cover building and testing. Add the MCP when
the user wants an agent to debug interactively (breakpoints, logs) or works
in a project without the scripts. Blog posts that say `xcodebuildmcp` are
out of date.

## 6. A hand-driven check, step by step

1. `tools/build.sh --run -APP_STORE memory -APP_SEED 1`.
2. Read the screen: a screenshot (panel or `simctl io`), or `axe describe-ui`
   for ids and values.
3. Act: tap by id, type, swipe. After each action, read the screen again.
   Never chain taps blind: a sheet that did not open makes every later tap
   land on the wrong screen.
4. Check the result against the story's acceptance line.
5. Write what you did as a `FlowTests` test if it should keep working.

Done when the app ran in the simulator with test data, you read the screen
after every action, and any flow worth keeping is now a UI test.
