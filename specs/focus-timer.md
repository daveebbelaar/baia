# Focus timer

A Pomodoro timer: 25 minutes of focus, a short break, a long break after four, with the countdown on the Lock Screen and in the Dynamic Island. Replaces: Forest, Be Focused.

## Brief

```markdown
# Pomo

A Pomodoro timer for deep work: one tap starts 25 minutes of focus, the
countdown follows me to the Lock Screen and the Dynamic Island, and the app
tells me when to take a break. For one person who wants a timer, not a game.

## Replaces
Forest, Be Focused, a kitchen timer on the desk

## Main jobs
1. Start a focus session with one tap and see it count down in the app, on the Lock Screen, and in the Dynamic Island.
2. Take a short break after each focus session and a long break after every fourth.
3. See how many minutes I focused each day this week.

## Data
- FocusSession: kind (focus, short break, long break), start, planned seconds, ends at, paused seconds left, end, completed, tag.
- Tag: name, color. Optional, one per session.
- Settings in UserDefaults: focus 25 min, short break 5, long break 15, long break after 4.

## Shape
Tab bar with Timer, History, Settings. iPhone, iOS 26 or later, portrait.
Local data (SwiftData). Works offline. No accounts.

## Outside the app
Live Activity on the Lock Screen and in the Dynamic Island. A local
notification when a session ends.

## Reaches the phone
Simulator now, TestFlight later.

## Reference
Be Focused, for the focus and break rhythm. No assets or words copied.

## Look
Native iOS 26. Tomato red accent for focus, green for breaks. One large ring
with the time left in monospaced digits.

## Not in version one
- Buttons on the Live Activity (pause, skip)
- Blocking apps or turning on a Focus mode
- Home Screen widget
- iCloud sync
```

## How it works

| Part | API | Permission or entitlement |
| --- | --- | --- |
| Sessions and tags | SwiftData `@Model`: `FocusSession`, `Tag` | None |
| Countdown in the app | `TimelineView(.periodic(from: .now, by: 1))`, time left from `endsAt` | None |
| Lock Screen and Dynamic Island | ActivityKit `Activity<FocusAttributes>.request(attributes:content:)`, UI in a widget extension with `ActivityConfiguration` | `NSSupportsLiveActivities: true` in the app's Info.plist |
| Countdown while the app is suspended | `Text(timerInterval: startsAt...endsAt, countsDown: true)`, `ProgressView(timerInterval:countsDown:)` | None |
| Show "done" at zero | `ActivityContent(state:staleDate: endsAt)`, `context.isStale` in the view | None |
| Alert at the end | `UNTimeIntervalNotificationTrigger` at `endsAt` | User approves once |
| Week chart | Swift Charts `BarMark` | None |
| Haptic at the end, in the app | `.sensoryFeedback(.success, trigger:)` | None |

Recipes: [Live Activity](../skills/code/ios-integrations/recipes.md#live-activity), [widget extension target](../skills/code/ios-integrations/recipes.md#widget-extension-target), [local notifications](../skills/code/ios-integrations/recipes.md#local-notifications).

`project.yml` adds the extension and the Info.plist key. A Live Activity needs no App Group: the app sends all the data in the content state.

```yaml
targets:
  Pomo:
    dependencies:
      - target: PomoWidgets
    info:
      path: App/Info.plist
      properties:
        NSSupportsLiveActivities: true
  PomoWidgets:
    type: app-extension
    platform: iOS
    sources: [Widgets]
    dependencies:
      - package: PomoKit
    info:
      path: Widgets/Info.plist
      properties:
        NSExtension:
          NSExtensionPointIdentifier: com.apple.widgetkit-extension
```

Main types in `Packages/PomoKit/`, all unit tested:

- `Phase`: `focus`, `shortBreak`, `longBreak`, with a title and a default length.
- `Cycle`: `next(after: Phase, focusDoneSinceLongBreak: Int, longBreakEvery: Int) -> Phase`.
- `PhaseTimer`: `endsAt`, `pausedLeft: TimeInterval?`. `remaining(at:)`, `pause(at:)`, `resume(at:)`, `isOver(at:)`.
- `FocusAttributes`: the `ActivityAttributes` with a `ContentState` of phase, `startsAt`, `endsAt`, `pausedLeft`. Lives in the Kit, so the app and the extension both depend on it.
- `ActivityState.make(timer:phase:now:)`: builds a content state whose range is always valid.
- `Stats`: `minutesPerDay(sessions, week:calendar:)`, `todayMinutes`, `focusCountToday`.

Main types in `App/`:

- `TimerModel`: `@Observable`. Starts, pauses, resumes, stops, and finishes a phase; saves the `FocusSession`; starts, updates, and ends the Live Activity; schedules the end notification.
- `LiveActivities`: wraps ActivityKit, ends leftover activities at launch.
- `FocusLiveActivity` (extension): the Lock Screen view and the Dynamic Island regions.

Behaviors that matter:

- **One phase at a time.** A `FocusSession` with no `end` is the running phase. On launch, the app restores it from `endsAt` or `pausedLeft`.
- **Rhythm.** After a completed focus session: a long break when it was the fourth since the last long break, else a short break. After any break: focus. A stopped focus session does not count toward the four.
- **Each phase starts with a tap.** When a phase ends, the Timer tab offers the next one ("Start Short Break"). The app is suspended at zero, so it cannot start the next phase on its own.
- **Pause.** Stores the seconds left and clears `endsAt`. Resume sets `endsAt = now + left`. The Live Activity shows the paused time as static text with "Paused", and the end notification is removed.
- **Live Activity content.** Phase, `startsAt`, `endsAt`, `pausedLeft`. `staleDate` is `endsAt`. When stale, the view shows "Focus done" or "Break over" instead of 0:00.
- **Dynamic Island.** Compact leading: the phase symbol (brain for focus, cup for break). Compact trailing: the countdown, fixed width. Minimal: the symbol. Expanded: phase title, countdown, and a progress bar.
- **Finish.** At zero, or on the next foreground after zero, the session is saved as completed with `end = endsAt`, the activity ends, and the in-app haptic plays.
- **Stop.** Asks for confirmation. A focus session stopped after at least 1 minute is saved as not completed; under 1 minute it is deleted.
- **History.** Focus minutes per day for the current week, Monday first (follows the locale's first weekday), plus today's sessions.

## Stories

```markdown
# Pomo stories

Checks: `[unit]` PomoKit test, `[ui]` FlowTests, `[snap]` a SnapshotTests
screen in light and dark, `[manual]` try it on a phone.

## M1 Core loop

### S-001 Start a focus session
As the user, I tap Start on the Timer tab and a 25-minute countdown begins.
Screens: timer-idle, timer-focus
Acceptance:
- [snap] The idle Timer tab shows "Focus", a full ring with 25:00, and a Start button.
- [ui] Tapping Start changes the button to Pause and the time to 24:5x within 2 s.
- [unit] `PhaseTimer` started at t with 1500 s has 1440 s left at t + 60.
UX: One screen, one ring, one button. Four dots under the ring show focus sessions done since the last long break.
Status: todo

### S-002 Pause and resume
As the user, I pause the countdown and resume it later from the same time.
Screens: timer-paused
Depends: S-001
Acceptance:
- [unit] Paused at 600 s left, resumed 300 s later: 600 s left, and `endsAt` is resume time + 600.
- [ui] Pause shows "Paused" and Resume; Resume continues counting down.
Status: todo

### S-003 Know when a session ends
As the user, I get an alert when focus is over, even with the phone locked.
Depends: S-001
Acceptance:
- [unit] `isOver(at: endsAt)` is true; one second before, false.
- [manual] With the phone locked, a notification says "Focus done. Time for a short break." at zero.
- [manual] In the app, a success haptic plays at zero.
- [manual] The first Start asks for notification permission once; Settings shows the state.
Status: todo

### S-004 Take the right break
As the user, I tap Start Break after a focus session and get a short break, or a long one after every fourth.
Screens: timer-break-offer, timer-break
Depends: S-003
Acceptance:
- [unit] After focus sessions 1, 2, and 3: short break. After the 4th: long break. The count resets after a long break.
- [unit] A stopped focus session does not count toward the four.
- [ui] Finishing a focus session (test length 3 s) shows "Start Short Break"; tapping it shows a 5:00 countdown in green.
Status: todo

### S-005 See the countdown on the Lock Screen
As the user, I start focus, lock the phone, and see the phase and the countdown on the Lock Screen.
Depends: S-001
Acceptance:
- [unit] `ActivityState.make` never returns `endsAt` earlier than `startsAt`, also for a paused timer.
- [manual] The Lock Screen shows "Focus", the countdown, and a progress bar, ticking while the app is suspended.
- [manual] Pausing in the app shows "Paused" with the frozen time on the Lock Screen.
- [manual] At zero the Lock Screen shows "Focus done" instead of 0:00.
Status: todo

### S-006 See the countdown in the Dynamic Island
As the user, I start focus, go to the Home Screen, and see the countdown in the Dynamic Island.
Depends: S-005
Acceptance:
- [manual] On an iPhone 17 Pro simulator, the compact island shows the brain symbol and the countdown.
- [manual] A long press expands it to the phase title, the countdown, and a progress bar.
- [manual] Tapping the island opens the app on the Timer tab.
Status: todo

### S-007 Stop a session early
As the user, I stop a focus session I cannot finish.
Depends: S-001
Acceptance:
- [ui] Stop asks "Stop this focus session?"; confirming returns to the idle timer and ends the Live Activity.
- [unit] A session stopped after 1 minute or more is kept as not completed; under 1 minute it is deleted.
Status: todo

### S-008 Come back to a running timer
As the user, I close the app during focus, and when I open it again the timer is still right.
Depends: S-001
Acceptance:
- [ui] Start focus, terminate the app (store on disk), relaunch: the Timer tab shows the countdown still running.
- [ui] Relaunching after `endsAt` saves the session as completed and offers the break.
- [manual] No Live Activity is left on the Lock Screen after the session ends, also after a force quit and relaunch.
Status: todo

## M2 History and settings

### S-009 See focus minutes this week
As the user, I open History and see a bar for each day of this week.
Screens: history
Depends: S-004
Acceptance:
- [unit] Two 25-minute focus sessions and one stopped 10-minute session on Tuesday give Tuesday 60 minutes.
- [unit] Breaks never count as focus minutes.
- [snap] A bar chart for Monday to Sunday, today's total above it, and today's sessions in a list below.
Status: todo

### S-010 Change the lengths
As the user, I set focus, short break, and long break lengths, and how many focus sessions come before a long break.
Screens: settings
Acceptance:
- [ui] Setting focus to 50 minutes shows 50:00 on the idle Timer tab.
- [unit] Lengths are clamped: focus 5 to 90 min, breaks 1 to 60 min, long break after 2 to 8.
Status: todo

### S-011 Tag a session
As the user, I pick a tag ("Writing") before I start, and History shows minutes per tag.
Screens: timer-tag, history
Depends: S-009
Acceptance:
- [ui] Picking "Writing" shows it under the ring and on the Live Activity.
- [snap] History lists today's minutes per tag.
Status: todo

## Later
- Pause and skip buttons on the Live Activity
- Start the next phase automatically
- A Focus mode filter that turns on during focus
- Home Screen widget with today's minutes

## Dropped
- Virtual trees, coins, and leaderboards: one user, no game.
- Accounts and sync.
```

## Gotchas

- The app is suspended in the background, so it cannot update the Live Activity every second or at zero. Put `endsAt` in the content state and let `Text(timerInterval:countsDown:)` count. Set `staleDate` to `endsAt` and show the done state when `context.isStale` is true.
- `startsAt...endsAt` traps when `endsAt` is earlier than `startsAt`. A paused timer has no running range: show static text with `pausedLeft` and build every state through one function that is unit tested.
- `Activity.request` works only while the app is in the foreground. Start the activity on the Start tap, never from a background task.
- A force quit leaves the activity on the Lock Screen. At launch, end every leftover in `Activity<FocusAttributes>.activities` that does not match the running session.
- The attributes type must be the same in the app and the extension. Put it in `PomoKit` and depend on the Kit from both targets, or the activity never shows.
- Check `ActivityAuthorizationInfo().areActivitiesEnabled` before starting. People can turn Live Activities off per app in Settings, and the app should still work as a plain timer.
- The compact trailing countdown grows as the digits change unless it has a fixed width and `.monospacedDigit()`.
- Lock Screen views drop your colors in some styles. The countdown must read in one color.
- A UI test cannot wait 25 minutes. The app reads `-APP_FOCUS_SECONDS 3` to shorten every phase, and UI tests pass `-APP_NO_PROMPTS 1` to skip the notification prompt.
- `tools/snap.sh` cannot reach the Lock Screen or the Dynamic Island. Start a session, go Home or lock with the `drive-simulator` skill, and capture with `xcrun simctl io booted screenshot`. Live Activity views also render in Xcode previews.

Done when a fresh install runs a focus session that counts down in the app, on the Lock Screen, and in the Dynamic Island, pauses and resumes everywhere, alerts at zero, offers a short break and a long break after the fourth focus session, survives a relaunch, shows this week's minutes in History, and `tools/test.sh` passes.
