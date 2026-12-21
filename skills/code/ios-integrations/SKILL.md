---
name: ios-integrations
description: iOS system features for a native iPhone app, such as notifications, widgets, Live Activities, App Intents and Siri, HealthKit, background work, spoken audio cues, photos and camera, sharing, deep links, iCloud sync, in-app purchases, and push, with the entitlement, Info.plist key, and simulator test each one needs. Use when an app must reach outside its own screen, when a feature needs a permission or capability in project.yml, or when a feature works in the app but breaks once it goes to the background.
---

# iOS integrations

For spoken cues over music, use the [workout coach recipe](coach.md).

An iPhone app reaches people through more than its screen: the Lock
Screen, the Dynamic Island, widgets, Siri, Shortcuts, notifications, and
Health. This skill picks the API for each entry point, what it costs in
permissions and entitlements, how to add it to `project.yml`, and how to
test it from the command line. Code for every row is in
[recipes.md](recipes.md).

## Pick the API

| Want | API | Needs | Simulator |
| --- | --- | --- | --- |
| Reminder at a time or after a delay | `UNUserNotificationCenter` local notification | User approves once | Yes |
| Alert at each phase of a timer while the phone is locked | Local notifications scheduled up front (64 pending at most) | User approves once | Yes |
| Home Screen and Lock Screen widget | WidgetKit extension target | App Group to share data | Yes |
| Live status on the Lock Screen and Dynamic Island | ActivityKit Live Activity, UI in the widget extension | `NSSupportsLiveActivities` | Yes |
| Actions in Siri, Shortcuts, Spotlight, the Action button | `AppIntent` plus `AppShortcutsProvider` | None | Shortcuts app yes, Siri voice on a device |
| Button or toggle in Control Center | `ControlWidget` in the widget extension | None | Yes |
| App content in Spotlight search | Core Spotlight `CSSearchableIndex` | None | Yes |
| Read or save workouts, weight, steps | HealthKit | `com.apple.developer.healthkit` entitlement, two usage strings | Yes, with sample data typed into the Health app |
| Tap feedback | `.sensoryFeedback`, `UIImpactFeedbackGenerator` | None | No, device only |
| Refresh data while the app is closed | `BGTaskScheduler` with `.backgroundTask(.appRefresh)` | `UIBackgroundModes: fetch`, `BGTaskSchedulerPermittedIdentifiers` | No, device only |
| Timer that stays right after backgrounding | Clock math, not a ticking counter | None | Yes |
| Spoken cues over the user's music | `AVAudioSession` with `.playback`, `.voicePrompt`, `.duckOthers` | `UIBackgroundModes: audio` only to speak while in the background | Plays, but check mixing on a device |
| Pick photos | `PhotosPicker` | None, it runs outside the app | Yes, add photos with `simctl addmedia` |
| Take a photo | `UIImagePickerController` with `.camera` | `NSCameraUsageDescription` | No camera, device only |
| Save an image to Photos | `UIImageWriteToSavedPhotosAlbum` | `NSPhotoLibraryAddUsageDescription` | Yes |
| Share sheet | `ShareLink` | None | Yes |
| Links into the app from scripts and other apps | `CFBundleURLTypes` plus `.onOpenURL` | None | Yes, `simctl openurl` |
| Web links that open the app | Universal links | Associated Domains entitlement plus a file on your server | Check on a device |
| Sync across devices | SwiftData with CloudKit | iCloud entitlements, push, model rules | Prove on two devices |
| In-app purchase or subscription | StoreKit 2 | No entitlement key | Yes, with a `.storekit` file |
| Push notifications from a server | APNs | `aps-environment` entitlement and a server | `simctl push` fakes delivery |
| Keep the screen on during a session | `UIApplication.shared.isIdleTimerDisabled` | None | Yes |

Prefer the row with no permission when two rows solve the same job.

## Add it in project.yml

Usage strings, background modes, and entitlements all live in
`project.yml`. XcodeGen writes `App/Info.plist` and `App/App.entitlements`
from it on every run.

```yaml
targets:
  <App>:
    info:
      path: App/Info.plist
      properties:
        NSHealthShareUsageDescription: "Reads your weight to estimate calories."
        NSHealthUpdateUsageDescription: "Saves your workouts to Health."
        UIBackgroundModes: [audio]
    entitlements:
      path: App/App.entitlements
      properties:
        com.apple.developer.healthkit: true
```

1. Add the keys, then run `xcodegen generate` and `tools/build.sh`. Check:
   `plutil -p` on the built app's `Info.plist` (under
   `~/Library/Developer/<App>/`) shows every new key.
2. A widget, Live Activity, or control needs an extension target. The
   shape is in [recipes.md](recipes.md) (Widget extension target). Check:
   the build output contains `<App>Widgets.appex` inside the app's
   `PlugIns` folder.
3. Every extension's bundle id is the app's bundle id plus a suffix
   (`com.you.app.widgets`). Set `MARKETING_VERSION` and
   `CURRENT_PROJECT_VERSION` once in the project's `settings:` so the app
   and its extensions always match. App Store Connect flags a mismatch at
   upload.
4. Code both targets run (Live Activity attributes, an App Intent a widget
   button fires, the shared store reader) goes in both targets' `sources`,
   or in `Packages/<App>Kit/` with both targets depending on it.

## Permissions

- Ask at the moment of use, with one line on what it unlocks. The
  exception: an app whose core job needs the permission asks during
  onboarding.
- Every usage string must be in place before the first request, or the
  app crashes.
- iOS shows each prompt once. After a denial the prompt never returns, so
  show the state on the app's Settings screen with a button that opens
  `UIApplication.openSettingsURLString`.
- Check the state again on `scenePhase == .active`. The person may have
  changed it in Settings while the app was away.
- HealthKit hides read permission on purpose.
  `authorizationStatus(for:)` reports sharing (writing) only. A denied
  read looks the same as no data, so treat "no samples" as a normal state.
- In the simulator, `xcrun simctl privacy booted grant photos com.you.app`
  sets a permission and `xcrun simctl privacy booted reset all com.you.app`
  brings the first-run prompts back. `xcrun simctl help privacy` lists the
  services this Xcode supports. Notifications and Health are not among
  them: tap those prompts with the `drive-simulator` skill, or erase the
  simulator for a true first run.

## Test from the command line

`tools/sim.sh` boots one simulator, so `booted` names it.

| Check | Command |
| --- | --- |
| Deep link or URL action | `xcrun simctl openurl booted yourapp://action/start` |
| Push notification | `xcrun simctl push booted com.you.app payload.apns` |
| Photos for the picker | `xcrun simctl addmedia booted ~/Desktop/photo.jpg` |
| Permission state | `xcrun simctl privacy booted grant\|revoke\|reset <service> com.you.app` |
| Lock Screen, Dynamic Island, widgets | Start it in the app, go Home with `drive-simulator`, then `xcrun simctl io booted screenshot /tmp/<App>-shots/live.png` |
| Health data | Open the Health app in the simulator and add samples by hand |
| Clean install | `xcrun simctl uninstall booted com.you.app`, then `tools/build.sh --run` |

Widgets and Live Activity views also render in Xcode previews
(`#Preview(as: .systemSmall)`), which `tools/snap.sh` cannot reach. Snapshot
the in-app screens with `tools/snap.sh` and the system surfaces with
`simctl io`.

**Device only.** Haptics, the camera, background tasks, background audio
mixed with music through headphones, Siri by voice, universal links,
CloudKit sync between devices, real Health data from a Watch, and how
notifications sound on a locked phone. List these as open checks in the
report. A simulator pass is not evidence for them.

## Widgets, Live Activities, and controls

- A widget shows one idea from the app's purpose, with content that
  changes through the day. Families: small, medium, large on the Home
  Screen, and `.accessoryCircular`, `.accessoryRectangular`,
  `.accessoryInline` on the Lock Screen. Never a whole app squeezed into a
  widget.
- A tap deep-links to the exact place: `.widgetURL` for a small widget,
  `Link` for regions of a larger one. Buttons and toggles run App Intents.
- Every widget view sets `.containerBackground(for: .widget)`. Without it,
  iOS shows a placeholder instead of the widget.
- Lock Screen widgets and tinted Home Screens drop your colors. The widget
  must read in one color.
- A widget runs no code on a timer. It shows a timeline of entries. After
  the app changes data, call `WidgetCenter.shared.reloadAllTimelines()`.
  iOS limits how often a widget refreshes, so never rely on a reload for
  second-by-second changes.
- A Live Activity is for a task with a clear start and end: a workout, a
  timer, a delivery. It lasts up to eight hours, then the system ends it.
  Show countdowns with `Text(timerInterval:countsDown:)`, so the system
  ticks them while the app is suspended.
- In the Dynamic Island, compact leading and trailing hold a glyph and a
  number. The expanded view holds the one action that matters.
- A control is one action or one toggle, with an SF Symbol and a short
  title.
- A snippet is the view an App Intent shows in Siri, Spotlight, or
  Shortcuts. It is a result (with Done) or a confirmation (Cancel plus a
  button that names the action, never "OK"), readable in light and dark,
  and clear without the spoken text.

## Keep time right in the background

iOS suspends an app a few seconds after it leaves the screen. Timers and
`Task.sleep` stop until it comes back. Tabata's interval timer stays right
with these rules:

- Never count ticks. Store when the run started and compute elapsed from
  the clock on every redraw. Use `ContinuousClock`, which keeps counting
  while the phone sleeps.
- Checkpoint on every phase change, every pause, and on `.background`:
  elapsed time, a wall-clock `savedAt: Date`, and whether it was running.
  A force quit passes through the background first, so the checkpoint is
  there.
- On `.active`, recompute from the clock and refill the notifications.
- On relaunch after a kill, restore the session paused and credit
  `Date.now - savedAt`. If the app was gone longer than the time left plus
  a margin (Tabata uses 10 minutes), end the session at the last
  checkpoint and mark it recovered, instead of claiming it was finished.
- For alerts at phase boundaries while locked, schedule local
  notifications when the run starts or resumes. iOS keeps 64 pending per
  app, so schedule about 60 and refill on return.
- Keep the app honest: no silent audio and no background mode just to
  stay alive. App Review rejects it, and Tabata ships without it.
- Keep the screen on with `isIdleTimerDisabled` while the timer runs.

## Signing and capabilities

- Simulator builds sign to run locally. A device build needs
  `DEVELOPMENT_TEAM` in `project.yml` and automatic signing, which
  registers HealthKit, App Groups, iCloud, push, and Associated Domains on
  the App ID. The `testflight` skill runs that build.
- HealthKit needs only `com.apple.developer.healthkit: true`. Never add
  `com.apple.developer.healthkit.access`: it requests Verifiable Health
  Records, which needs Apple's approval. Tabata's export failed until the
  key was removed.
- Do not list `healthkit` in `UIRequiredDeviceCapabilities` when Health is
  optional. It hides the app from devices without Health.
- An App Group id is `group.<bundle-id>`, the same string in the app and
  every extension.
- An iCloud container id is `iCloud.<bundle-id>`. TestFlight and App Store
  builds use CloudKit's production environment: deploy the schema there
  in CloudKit Console before the first upload, or sync fails for testers.

## Make every feature reachable three ways

Each feature gets a control in the app, a URL (`yourapp://action/<name>`),
and an App Intent (which also feeds Siri, Shortcuts, Spotlight, the Action
button, and controls). The same action enum backs all three, so a new
action shows up everywhere at once. App Intent titles must be literals, so
they can drift from button titles: add a test that they match. The URL also
lets `test-ios-app` and `drive-simulator` run the feature with
`xcrun simctl openurl`.

Done when every integration the brief and stories ask for works in the
simulator from a clean install, every permission has its usage string and
a state row on the app's Settings screen, and the report lists each
device-only check as open.
