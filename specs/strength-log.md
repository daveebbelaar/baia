# Strength log

Start a routine, log every set with weight and reps, rest between sets, and see your lifts go up. Replaces: Strong, Hevy. Built end to end with BAIA as Reps, from the brief to a signed TestFlight build.

## Brief

```markdown
# Reps

A strength training log for the gym: start a routine, log every set with
weight and reps, rest between sets, and see your lifts go up. For one person
who lifts and wants Strong or Hevy without the account, the feed, or the
subscription.

## Replaces
Strong, Hevy, a notes app full of "Bench 60x8 60x8 62.5x6"

## Main jobs
1. Start a workout from a routine and log each set (weight, reps) with one tap per set.
2. Rest between sets with a timer that buzzes when it is time to lift again.
3. See past workouts and the progress of each exercise: best set, estimated one-rep max, a chart.

## Data
- Routine: name, ordered exercises, sets per exercise, rest seconds. Starter routines on first use.
- Exercise: name, muscle group. A built-in list plus the user's own.
- Session: routine name, start, end, logged sets. One active session at a time.
- LoggedSet: exercise name, order, weight (kg), reps, done.

## Shape
Tab bar with Workouts, History, Progress, Settings. iPhone, iOS 26 or later,
portrait. Local data (SwiftData). Works offline. No accounts.

## Outside the app
A local notification when rest ends while the app is in the background.
Later: a Live Activity for the rest timer.

## Reaches the phone
TestFlight, internal testing only (decided by the agent: Dave asked for it).

## Reference
Strong and Hevy, for the flow only. No assets or words copied.

## Look
Native iOS 26 with Liquid Glass bars, accent color "Ember" orange, big
monospaced numbers for weights and the timer (decided by the agent: a gym
app is read at arm's length, between sets).

## Not in version one
- Live Activity and Dynamic Island rest timer
- Apple Health workouts
- Supersets, drop sets, RPE
- Plate calculator
- iCloud sync
```

## How it works

| Part | API | Permission or entitlement |
| --- | --- | --- |
| Routines, workouts, sets | SwiftData `@Model`: `Routine`, `RoutineExercise`, `Session`, `LoggedSet` | None |
| Workout clock in the toolbar | `TimelineView(.periodic(from: session.startedAt, by: 1))` | None |
| Rest countdown | `RestTimer` stores `endsAt`; `.task(id: rest?.endsAt)` sleeps until then | None |
| Buzz at the end of rest | `.sensoryFeedback(.impact(weight: .heavy, intensity: 1), trigger:)` | None |
| Rest alert in the background | `UNTimeIntervalNotificationTrigger`, one request with a fixed id | User approves once |
| Progress chart | Swift Charts `LineMark` | None |
| Units and default rest | `@AppStorage` | None |
| TestFlight | `tools/release.sh` (`testflight` skill) | Paid Apple Developer Program |

Recipes: [local notifications](../skills/code/ios-integrations/recipes.md#local-notifications), [haptics](../skills/code/ios-integrations/recipes.md#haptics), [timer that survives backgrounding](../skills/code/ios-integrations/recipes.md#timer-that-survives-backgrounding).

Main types in `Packages/RepsKit/`, all unit tested:

- `Catalog`: 46 built-in exercises, each with a muscle group (Chest, Shoulders, Back, Legs, Arms, Core, Full Body), `search(_:)` that ignores case and accents, and the three starter routines.
- `RoutinePlan`: a routine before it is saved. The starter routines and the editor both produce one.
- `RestTimer`: `endsAt`, `total`, `remaining(at:)`, `isOver(at:)`, `adjust(by:now:)`, `progress(at:)`.
- `Strength`: `oneRepMax(weightKg:reps:)` (Epley) and `volume(_:)` over done sets.
- `Prefill`: the weight and reps for a new set, from history.
- `Records`: heaviest weight, best estimated 1RM, best session volume, and `oneRepMaxTrend(_:)` for the chart.
- `WeightUnit`: `kg` and `lb`, display rounding, and `format(_:locale:)`.
- `Format`: `duration(_:)` ("1:05", "1:02:05") and `volume(_:unit:)`.

Main types in `App/`:

- `WorkoutStore`: every action that changes workouts: `start`, `finish`, `discard`, `addSet`, `addStarters`, `history`, `activeSession`. Each one calls `context.save()`.
- `RestAlerts`: schedules and cancels the rest notification.
- `SeedData`: the sample data behind `-APP_SEED 1`.
- `AppConfig`: launch arguments and the `ModelContainer`.
- `AppTab`: `workouts`, `history`, `progress`, `settings`. `-APP_TAB` and the snapshot tests use the raw values.

Behaviors that matter:

- **Starter routines.** Push, Pull, Legs, five exercises each, 3 sets, rest 120 s (Legs 150 s), with beginner weights (Bench Press 60 kg x 8, Squat 80 kg x 6, Deadlift 100 kg x 5).
- **One workout at a time.** A session with `endedAt == nil` is in progress. `start` returns that session instead of starting a second one.
- **Start.** Copies every routine exercise and its sets, in order, into `LoggedSet` rows. Each row also stores last time's weight and reps as a hint.
- **Prefill.** Take the most recent finished session that had the exercise. Use its set with the same set number; if it had fewer sets, its last set. If the exercise was never done, use the routine's weight and reps.
- **Rest.** Checking a set starts rest with the session's rest seconds. -15 s and +15 s move `endsAt`, never before now. Skip ends it. The notification uses one id (`rest.end`), so adjusting replaces it, and Skip, Finish, and Discard cancel it. In the foreground the haptic does the job.
- **Finish.** Deletes sets that were never checked, sets `endedAt`, saves. Volume is weight times reps over done sets.
- **Units.** The database stores kilograms. kg shows to the nearest 0.25, lb converts with 2.20462 and shows to the nearest 0.5. A value typed in lb converts back to kg before it is saved.
- **Records.** Over done sets of finished sessions only. The trend is the best estimated 1RM per session, oldest first.
- **Every model property has a default**, so a database from an older build still opens.
- **Seed data.** The starter routines plus four weeks of Push, Pull, and Legs, 2.5 kg heavier each week, the last set of each exercise one rep short, the last workout yesterday. History and Progress have something to show.
- **Launch arguments beyond the template.** `-APP_NO_PROMPTS 1` skips the notification request. `-APP_STORE_NAME <name>` keeps a separate store on disk for relaunch tests. `-prefs.units kg` pins the unit.

## Stories

```markdown
# Reps stories

Checks: `[unit]` RepsKit test, `[ui]` FlowTests, `[snap]` a SnapshotTests
screen in light and dark, `[manual]` try it on a phone.

## M1 Core loop

### S-001 Add the starter routines
As a new user, I tap one button on the empty Workouts tab and get three starter routines (Push, Pull, Legs).
Screens: workouts-empty, workouts
Acceptance:
- [snap] The empty Workouts tab says what the app does and shows "Add Starter Routines".
- [ui] Tapping it shows Push, Pull, and Legs, each with its exercise count.
- [unit] Each starter routine has 4 to 6 exercises with 3 sets and a rest time.
UX: Workouts is a list of routine cards. Empty state: ContentUnavailableView with the dumbbell symbol and the button.
Status: todo

### S-002 Start a workout from a routine
As the user, I tap a routine and tap Start, and the workout opens with every exercise and its sets.
Screens: routine, workout
Depends: S-001
Acceptance:
- [ui] Tap Push, tap Start: the workout screen shows the first exercise and its 3 set rows.
- [snap] Each set row shows the set number, last time's weight and reps, and fields for weight and reps.
- [unit] Starting a session copies the routine's exercises and sets in order.
UX: The workout is a full-screen cover, so the tab bar cannot pull you out mid-set. A timer at the top counts the workout time.
Status: todo

### S-003 Log a set with one tap
As the user, I check off a set, and its weight and reps are saved. The weight and reps come prefilled from last time.
Screens: workout
Depends: S-002
Acceptance:
- [ui] Tapping a set's check marks it done and starts the rest timer.
- [ui] Weight and reps are number fields; a typed value is kept when the set is checked.
- [unit] Prefill uses the last finished session's set with the same exercise and set number, else the routine default.
UX: The check is a 44 pt circle at the trailing edge. Done rows tint with the accent.
Status: todo

### S-004 Rest between sets
As the user, I see a rest countdown after each set, and the phone buzzes when it ends.
Screens: workout-resting
Depends: S-003
Acceptance:
- [snap] A rest bar shows the time left, -15 s, +15 s, and Skip.
- [unit] The timer counts from wall-clock time, so it stays right after the app was in the background.
- [manual] At zero the phone plays a haptic; in the background a notification says "Rest is over".
Status: todo

### S-005 Finish and save a workout
As the user, I tap Finish, see a summary, and the workout is saved to History.
Screens: workout-summary, history
Depends: S-003
Acceptance:
- [ui] Finish shows the summary with duration, sets done, and total volume; Done closes it.
- [unit] Volume is the sum of weight times reps over done sets only. Undone sets are not saved.
- [ui] Data survives a relaunch: the session is in History after the app restarts.
Status: todo

### S-006 Look back at a past workout
As the user, I open History and tap a session to see every set I did.
Screens: history, session
Depends: S-005
Acceptance:
- [snap] History groups sessions by week, newest first, each with routine name, date, duration, and volume.
- [ui] Tapping a session shows its exercises with every set as "60 kg × 8".
- [ui] Swiping a session left deletes it.
Status: todo

### S-007 See progress for an exercise
As the user, I open Progress, pick an exercise, and see my best set and a chart of estimated one-rep max over time.
Screens: progress, exercise-progress
Depends: S-005
Acceptance:
- [unit] Estimated 1RM uses the Epley formula, weight × (1 + reps / 30), and equals the weight for 1 rep.
- [unit] Personal records: the heaviest weight, the best estimated 1RM, and the most volume in one session.
- [snap] The exercise screen shows the three records and a line chart.
Status: todo

### S-008 Pick units and default rest
As the user, I choose kg or lb and the default rest time in Settings.
Screens: settings
Acceptance:
- [unit] Weights are stored in kg; lb shows weight × 2.20462 rounded to 0.5.
- [ui] Switching to lb changes the weights shown on a workout.
- [snap] Settings shows Units, Default Rest, and Accent Color.
Status: todo

### S-009 Make my own routine
As the user, I create a routine: a name, exercises picked from a searchable list, sets per exercise, and a rest time.
Screens: routine-editor, exercise-picker
Depends: S-001
Acceptance:
- [ui] Tap +, type "Arms", add Barbell Curl from the picker, Save: Arms shows on the Workouts tab with 1 exercise.
- [ui] Save stays off until the routine has a name and one exercise.
- [unit] The exercise list has at least 40 exercises, each with a muscle group, and search ignores case.
- [snap] The editor and the picker in light and dark.
Status: todo

## Later
- Live Activity for the rest timer
- Edit an existing routine
- Apple Health workouts
- Plate calculator
- Notes per set and per workout

## Dropped
- Accounts, social feed, sharing workouts: one user, local data.
- Streaks and badges: progress charts say enough.
```

## Gotchas

- The simulator follows the Mac's language and region. On a Dutch Mac, "67.5" shows as "67,5" and a UI test that looks for "60 kg × 8" fails. Pin `-AppleLanguages (en) -AppleLocale en_US` in `AppLauncher.swift`, and pass `locale:` into every formatter in the Kit, so unit tests can pin it too.
- SwiftData autosaves later, not now. iOS can kill the app between sets, and the last checked set was gone. Call `try? context.save()` in every action that matters: start, check a set, finish, discard, delete. A relaunch test that terminates the app right after a tap catches it.
- A rest timer that stores "seconds left" and counts down with a `Timer` stops while the app is suspended and comes back wrong. Store `endsAt` and compute the time left from the clock on every redraw.
- Lists load lazily. A History row below the fold does not exist for XCUITest yet. Pick a row near the top, search, or scroll first.
- `xcrun simctl privacy` cannot grant notifications, and the system prompt blocks every tap after it. UI tests pass `-APP_NO_PROMPTS 1`, the app skips `requestAuthorization`, and the real prompt is a `[manual]` check.
- UserDefaults survive between launches in the simulator. A test that switches to lb leaves the next test in lb. Pin every setting a test can change (`-prefs.units kg`, `-APP_ACCENT default`).
- `descendants(matching: .any)[id]` can match a toolbar wrapper that is always enabled. Read `isEnabled` from `app.buttons[id]`, and a field's text from `.value`.
- A relaunch test needs a store on disk, but never the real one. `-APP_STORE_NAME <unique name>` opens a separate store in Application Support.
- With no notification delegate, iOS shows no banner for the app in front. That is fine here: the foreground gets the haptic, the background gets the banner. The simulator plays no haptics, so the buzz is a device check.
- Weights live in kg and convert only at the edges. Converting the stored value on a unit switch drifts it a little every time.

Done when a fresh install adds the starter routines, logs a Push workout with a rest timer after each set, finishes it, still shows it in History after a relaunch, shows the Bench Press records and chart in Progress, switches to lb, and `tools/test.sh` passes.
