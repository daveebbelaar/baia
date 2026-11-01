# Interval timer

A Tabata, HIIT, and EMOM timer that calls out every interval over your music, runs your own exercise lists, and keeps a history. Replaces: Seconds Pro, SmartWOD. Taken from Tabata, my own interval timer.

## Brief

```markdown
# Rounds

An interval timer for home and gym workouts: pick Tabata, 40/20, or EMOM, or
build your own list of exercises, and a voice tells you when to go, when to
rest, and what comes next. For one person who trains with music in their ears.

## Replaces
Seconds Pro, SmartWOD, a stopwatch and counting in your head

## Main jobs
1. Start an interval workout from a preset (Tabata 20/10 x 8, 40/20 x 10, EMOM) or my own settings, and follow a big countdown.
2. Hear spoken cues over my music: a countdown, "Go" with the exercise name, "Rest" with what comes next.
3. Save a named list of exercises, and see every finished or partial session in History.

## Data
- Workout: name, work seconds, rest seconds, rounds, prep seconds, final rest on or off, ordered steps.
- Step: exercise name, order.
- Session: workout name, start, end, active seconds, intervals done, intervals planned, status (completed, partial, recovered).

## Shape
Tab bar with Timer, Workouts, History, Settings. The running timer is a
full-screen cover. iPhone, iOS 26 or later, portrait. Local data (SwiftData).
Works offline. No accounts.

## Outside the app
Local notifications at each phase change while the phone is locked.

## Reaches the phone
Simulator now, TestFlight later.

## Reference
Tabata (Dave's own app), for the timing rules and the cue flow.

## Look
Native iOS 26. Dark content with a lime accent for work and cyan for rest. A
large countdown ring with monospaced digits, readable from two meters away
(decided by the agent: the phone lies on the floor during a workout).

## Not in version one
- Recorded coach voices (Tabata uses ElevenLabs packs); v1 uses the system voice
- Spotify playback controls
- Apple Health workouts
- Guided stretching sessions
- Live Activity
```

## How it works

| Part | API | Permission or entitlement |
| --- | --- | --- |
| Timing | `ContinuousClock` for elapsed time, plus a checkpoint with a wall-clock `Date` | None |
| Redraw | `TimelineView(.periodic(from: .now, by: 0.1))` | None |
| Spoken cues | `AVSpeechSynthesizer`, `AVSpeechUtterance` | None |
| Lower the music during a cue | `AVAudioSession` category `.playback`, mode `.voicePrompt`, option `.duckOthers` | None. v1 speaks in the foreground only, so no `UIBackgroundModes: audio` |
| Phase alerts while locked | `UNTimeIntervalNotificationTrigger`, about 60 scheduled up front | User approves once |
| Calls and alarms | `AVAudioSession.interruptionNotification` | None |
| Screen stays on | `UIApplication.shared.isIdleTimerDisabled` while running | None |
| Haptic at each phase | `UIImpactFeedbackGenerator(style: .heavy)` | None |
| Background, return, kill | `scenePhase`, checkpoint file written with `.atomic` | None |

Recipes: [timer that survives backgrounding](../skills/code/ios-integrations/recipes.md#timer-that-survives-backgrounding), [audio session for spoken cues](../skills/code/ios-integrations/recipes.md#audio-session-for-spoken-cues), [local notifications](../skills/code/ios-integrations/recipes.md#local-notifications), [haptics](../skills/code/ios-integrations/recipes.md#haptics).

Main types in `Packages/RoundsKit/`, all unit tested:

- `IntervalPlan`: work, rest, rounds, prep, final rest, exercises. `phases` returns the full list of `Phase` values.
- `Phase`: kind (`prep`, `work`, `rest`), exercise name, interval number, start offset, duration.
- `Position`: `IntervalPlan.position(at: elapsed)` returns the phase index, seconds left in the phase, and whether the plan is done.
- `Cue`: `IntervalPlan.cues` returns every spoken cue as (offset, text).
- `Presets`: Tabata 20/10 x 8, 40/20 x 10, EMOM 60/0 x 10.
- `Checkpoint`: elapsed seconds, `savedAt: Date`, was running. `Recovery.resolve(checkpoint, plan, now:)` returns resume paused or end as recovered.
- `NotificationPlan`: the next phase changes after an elapsed time, at most 60, each with a title and a fire offset.

Main types in `App/`:

- `IntervalTimer`: `@Observable`. Banked duration plus `runningSince: ContinuousClock.Instant?`. `start`, `pause`, `resume`, `end`, `checkpoint()`.
- `RunModel`: owns the timer and the plan, fires cues and haptics when the phase changes, schedules notifications, writes checkpoints, saves the `Session`.
- `CoachVoice`: one `AVSpeechSynthesizer`, the audio session, the 1.5 s hold, interruptions.
- `PhaseAlerts`: schedules and clears the phase notifications.

Behaviors that matter:

- **The plan.** Prep, then work and rest for every interval. Tabata 20/10 x 8 with 10 s prep is 10 + 8 x 20 + 7 x 10 = 240 s, because the final rest is off by default. With final rest on, 250 s.
- **Exercises rotate.** Interval n gets exercise `(n - 1) % count`. A list of 5 exercises with 10 rounds runs it twice. With no exercises, the work phase says "Work".
- **EMOM.** Work 60 s, rest 0, rounds = minutes. A phase of 0 s is skipped, never shown.
- **Clock, not ticks.** `elapsed = banked + (now - runningSince)`. Every redraw asks the plan for the position at `elapsed`. A late redraw lands in the right phase.
- **Cues.** At 3, 2, and 1 s before each work phase: "Three", "Two", "One". At work start: "Go. Burpees". At rest start: "Rest. Next: Squats". At the end: "Workout complete". Each cue fires once, when its offset is crossed. After a return from the background, cues whose offset passed more than 1 s ago are skipped, so the app never speaks a backlog.
- **Ducking.** Activate the session before a cue, keep it active 1.5 s after the last utterance ends, then deactivate with `.notifyOthersOnDeactivation`. The countdown and "Go" share one dip in the music.
- **Pause.** Banks the elapsed time, clears every pending phase notification, writes a checkpoint. Resume schedules them again from the new position.
- **Notifications.** On start and resume, schedule the next 60 phase changes as time-interval triggers, ids `phase-<index>`. On `.active`, clear delivered ones and refill.
- **Checkpoint** on every phase change, every pause, and on `.background`: elapsed, `savedAt`, was running. A force quit passes through the background first.
- **Recovery after a kill.** On launch with a checkpoint, restore the run paused. If it was running, credit `now - savedAt`. If the app was gone longer than the time left plus 10 minutes, save the session as ended at the last checkpoint with status `recovered`.
- **Ending.** Finishing every interval saves `completed`. Active seconds is running time, pauses excluded. End early asks for confirmation, then saves `partial` with the intervals done. A session under 10 s of active time is not saved.

## Stories

```markdown
# Rounds stories

Checks: `[unit]` RoundsKit test, `[ui]` FlowTests, `[snap]` a SnapshotTests
screen in light and dark, `[manual]` try it on a phone.

## M1 Core loop

### S-001 Start a Tabata from a preset
As the user, I open the Timer tab, tap Tabata, tap Start, and the timer counts down the 10 s prep.
Screens: timer, run-prep
Acceptance:
- [snap] The Timer tab shows three preset cards (Tabata 20/10 x 8, 40/20 x 10, EMOM 10 min) with their total time, and a Start button.
- [unit] Tabata 20/10 x 8 with 10 s prep and no final rest totals 240 s; with final rest, 250 s.
- [ui] Tap Tabata, tap Start: the run screen shows "Get Ready" and a countdown that starts at 0:10.
UX: The run screen is a full-screen cover. One huge countdown in a ring, the phase name above it, "Interval 3 of 8" below.
Status: todo

### S-002 Follow the work and rest phases
As the user, I see which phase I am in, how long is left, and what comes next.
Screens: run-work, run-rest
Depends: S-001
Acceptance:
- [unit] At 12 s elapsed in Tabata, the position is work, interval 1, 18 s left.
- [unit] At 30 s elapsed, the position is rest, interval 1, 10 s left.
- [snap] Work shows the lime ring and the exercise name; rest shows the cyan ring and "Next: <exercise>".
- [manual] The screen stays on for the whole workout, and a heavy haptic plays at each phase change.
UX: The ring empties over the phase. A thin bar under it shows progress over the whole workout.
Status: todo

### S-003 Hear the cues over my music
As the user, I play music in another app, start a workout, and hear the countdown and each cue while the music dips and comes back.
Depends: S-002
Acceptance:
- [unit] Tabata cues include "Three" at 7 s, "Two" at 8 s, "One" at 9 s, and "Go" at 10 s.
- [unit] A rest cue names the next exercise: "Rest. Next: Squats".
- [manual] With Music playing through headphones, the music lowers for the countdown and "Go" in one dip, then returns to full volume.
- [manual] A cue still plays with the silent switch on.
Status: todo

### S-004 Pause, resume, and end early
As the user, I pause the timer, resume it, or end the workout early.
Screens: run-paused, run-end-confirm
Depends: S-002
Acceptance:
- [unit] Pausing at 45 s and resuming 60 s later keeps the position at 45 s.
- [ui] Pause shows "Paused" and a Resume button; Resume continues from the same time.
- [ui] End asks "End this workout?"; confirming closes the run and saves a partial session.
UX: Pause is the big button under the ring. End lives in the top-right menu, so a sweaty tap cannot end the workout.
Status: todo

### S-005 Keep the right time after locking the phone
As the user, I lock the phone for 30 s during a workout and the timer is right when I unlock it.
Depends: S-002
Acceptance:
- [unit] `position(at:)` for any elapsed time returns the same phase as stepping through every phase in order.
- [unit] Cues whose offset passed more than 1 s before the return are skipped.
- [manual] Lock the phone in interval 2 of a Tabata for 30 s: on unlock, the timer shows interval 3 and no backlog of cues plays.
Status: todo

### S-006 Get an alert at each phase while locked
As the user, I lock the phone and still get an alert when work or rest starts.
Depends: S-005
Acceptance:
- [unit] `NotificationPlan` for a 20-interval workout returns at most 60 requests, in time order, the first at the next phase change.
- [unit] Pausing clears every pending phase request; resuming schedules them again from the new position.
- [manual] With the phone locked, a banner with sound arrives as each work phase starts: "Work. Burpees, interval 3 of 8".
- [manual] The first Start asks for notification permission; Settings shows the state and opens iOS Settings when it is off.
Status: todo

### S-007 Save every session to History
As the user, I finish or end a workout and it shows up in History as completed or partial.
Screens: history, session-detail
Depends: S-004
Acceptance:
- [ui] Finishing the short test plan (`-APP_TEST_PLAN 3/2/3`: 3 s work, 2 s rest, 3 rounds, no prep) adds a "Completed" row to History.
- [ui] Data survives a relaunch: the session is still in History after the app restarts.
- [snap] History rows show the workout name, the date, the active time, and "8 of 8 intervals" or "5 of 8 intervals".
- [unit] A session under 10 s of active time is not saved.
Status: todo

### S-008 Set my own work, rest, and rounds
As the user, I change work, rest, rounds, and prep on the Timer tab and start a custom workout.
Screens: timer-custom
Depends: S-001
Acceptance:
- [ui] Set work 30, rest 15, rounds 6, prep 5: the total reads 4:20 and Start runs that plan.
- [unit] A rest of 0 s skips every rest phase; the plan has no zero-length phase.
- [unit] Work is clamped to 5 to 600 s, rest to 0 to 600 s, rounds to 1 to 50.
UX: Steppers with a number you can tap and type. The total time updates as you change any value.
Status: todo

## M2 Workouts and safety

### S-009 Save a named list of exercises
As the user, I build a workout called "Kettlebell" with my own exercises in order and save it.
Screens: workouts, workout-editor
Depends: S-008
Acceptance:
- [ui] Tap +, name it "Kettlebell", add Swing, Goblet Squat, Press, set 40/20 x 2 rounds, Save: it shows on the Workouts tab.
- [unit] With 3 exercises and 6 intervals, intervals 1 and 4 are Swing.
- [ui] Steps reorder by drag and delete with a swipe.
Status: todo

### S-010 Start a saved workout
As the user, I tap a saved workout and Start, and the run uses its exercises and timing.
Depends: S-009
Acceptance:
- [ui] Starting "Kettlebell" shows "Swing" in the first work phase.
- [snap] Workouts rows show the name, the exercise count, and the total time.
Status: todo

### S-011 Come back after the app was closed
As the user, iOS kills the app mid-workout, and when I open it again the run is back, paused, at the right time.
Depends: S-005
Acceptance:
- [unit] A checkpoint saved running at 60 s, reopened 30 s later, restores paused at 90 s.
- [unit] Reopened longer than the time left plus 10 minutes, the session ends at the last checkpoint with status recovered.
- [ui] Terminate the app during a run (store on disk) and relaunch: the run screen shows "Paused".
Status: todo

### S-012 Turn the voice off
As the user, I mute the cues from the run screen menu and keep only haptics and the screen.
Depends: S-003
Acceptance:
- [ui] The menu has a Voice toggle; it is remembered for the next workout.
- [manual] With Voice off, the music never dips.
Status: todo

### S-013 Delete a session
As the user, I swipe a History row left to delete it.
Depends: S-007
Acceptance:
- [ui] Swiping deletes the row, and it stays gone after a relaunch.
Status: todo

## Later
- Recorded coach voice packs instead of the system voice
- Spotify playback controls on the run screen
- Save sessions to Apple Health
- Guided stretching sessions
- Live Activity with the current phase on the Lock Screen
- Halfway cue in long work phases

## Dropped
- Accounts, sharing workouts, leaderboards: one user, local data.
- Silent audio to stay alive in the background: App Review rejects it, and Tabata ships without it.
```

## Gotchas

- iOS suspends the app a few seconds after the screen locks. A `Timer` or `Task.sleep` loop stops, and a countdown that adds up ticks comes back wrong. Compute the position from `ContinuousClock` on every redraw.
- `ContinuousClock` instants do not survive a relaunch. The checkpoint stores a `Date` for that.
- Without a background audio mode, the voice stops when the phone locks. That is the honest design: the notifications carry the phase changes while locked. Never play silent audio to stay alive; App Review rejects it.
- iOS keeps only the 64 soonest pending notifications per app. Schedule about 60 and refill on `.active`. Very long workouts need the app opened once to top them up.
- Keep a strong reference to the `AVSpeechSynthesizer`. A synthesizer created inside a function is released and the speech cuts off.
- Separate cues each dip the music and bring it back, which sounds like a pumping volume knob. Hold the audio session open 1.5 s after a cue, so the countdown and "Go" share one dip. Deactivate with `.notifyOthersOnDeactivation`, or the music stays quiet.
- `.playback` plays with the silent switch on, which is what a workout timer wants. `.ambient` would respect the switch and stay silent.
- A phone call or an alarm interrupts the audio session. Watch `interruptionNotification` and pause the run on `.began`.
- Speech delegate callbacks (`AVSpeechSynthesizerDelegate`) are `nonisolated`. Hop back with `Task { @MainActor in ... }`, or Swift 6 refuses to build.
- Fire a cue when the position crosses its offset, never from a second timer. Two clocks drift apart, and "Go" lands half a second after the ring turns green.
- A UI test cannot wait through a real Tabata. The app reads `-APP_TEST_PLAN 3/2/3` (work/rest/rounds, no prep), which bypasses the 5 s minimum, and UI tests skip the notification prompt with `-APP_NO_PROMPTS 1`.
- The simulator plays speech, but whether it ducks Music through headphones, and how the haptics feel, are device checks.

Done when a Tabata from the preset runs from prep to "Workout complete" with spoken cues over music, stays right after a 30 s lock with a banner at each phase, a saved "Kettlebell" workout calls out its exercises in order, every run lands in History as completed or partial, and `tools/test.sh` passes.
