# Mood journal

A 10-second daily check-in: pick a mood, add a few tags and a line if you want, and see how the last 30 days went. Replaces: Daylio, How We Feel.

## Brief

```markdown
# Mood

A daily mood journal that takes ten seconds: one tap for how the day felt,
optional tags and a note, and a chart of the last 30 days. For one person who
wants to notice patterns without writing a diary.

## Replaces
Daylio, How We Feel, a notes app with a line per day

## Main jobs
1. Check in for today with one tap on one of five moods, then add tags and a note if I want.
2. Read back past days in a journal.
3. See my mood over the last 30 days and which tags go with better days.

## Data
- CheckIn: day (year, month, day), mood (1 to 5), tag names, note, created, updated.
- Tag: name, SF Symbol, order. Eight starter tags.

## Shape
Tab bar with Today, Journal, Trends, Settings. iPhone, iOS 26 or later,
portrait. Local data (SwiftData). Works offline. No accounts.

## Outside the app
A daily reminder notification at a chosen time. A "Log Mood" action in
Shortcuts and Siri (App Intents).

## Reaches the phone
Simulator now, TestFlight later.

## Reference
Daylio, for the one-tap check-in. No assets or words copied.

## Look
Native iOS 26, system accent. Five mood levels, each with an SF Symbol face
and a color from red to green, always shown with its word (Awful, Bad, Okay,
Good, Great), so color is never the only signal.

## Not in version one
- More than one check-in per day
- Photos on entries
- Saving to Apple Health
- Home Screen widget
- iCloud sync
```

## How it works

| Part | API | Permission or entitlement |
| --- | --- | --- |
| Check-ins and tags | SwiftData `@Model`: `CheckIn` (with `tagNames: [String]`), `Tag` | None |
| Trend chart | Swift Charts `LineMark`, `PointMark`, `chartYScale(domain: 1...5)` | None |
| Daily reminder | `UNCalendarNotificationTrigger(dateMatching: DateComponents(hour:minute:), repeats: true)` | User approves once |
| Open Today from the reminder | `UNUserNotificationCenterDelegate` in an app delegate | None |
| "Log Mood" in Shortcuts and Siri | `AppIntent` with a `@Parameter` of an `AppEnum`, `AppShortcutsProvider` | None |
| Check-in haptic | `.sensoryFeedback(.success, trigger:)` | None |

Recipes: [App Intents and App Shortcuts](../skills/code/ios-integrations/recipes.md#app-intents-and-app-shortcuts), [local notifications](../skills/code/ios-integrations/recipes.md#local-notifications), [app delegate for notification taps](../skills/code/ios-integrations/recipes.md#app-delegate-for-notification-taps).

Main types in `Packages/MoodKit/`, all unit tested:

- `MoodLevel`: 1 to 5 with a word, a symbol name, and a color name.
- `DayKey`: year, month, day, with `adding(days:)` and `Comparable`.
- `Trend.points(entries:days:today:)`: one point per day that has a check-in in the last N days.
- `Trend.segments(points)`: runs of consecutive days, so the line breaks where a day is missing.
- `Trend.rollingAverage(points:window: 7)`: the average of the check-ins in the 7 days ending on each day, only where at least 4 exist.
- `TagInsight.compute(entries:minDays: 3)`: for each tag, the average mood on days with it, minus the average on days without it.
- `Streak.current(days:today:)`: consecutive days with a check-in, counting up to yesterday until today has one.

Main types in `App/`:

- `MoodStore`: `checkIn(mood:on:)`, `setTags`, `setNote`, `delete`. Each calls `context.save()`.
- `AppModel.container`: the one shared `ModelContainer`, so the App Intent writes to the same store as the app.
- `LogMood`: the `AppIntent`. `MoodShortcuts`: the `AppShortcutsProvider`.
- `Reminder`: schedules and removes the daily reminder.

Behaviors that matter:

- **One check-in per day.** Tapping a mood on Today creates today's check-in or changes its mood. The tap saves at once; tags and a note are optional extras.
- **The day is the user's day.** A check-in stores a `DayKey` from the calendar at the moment it is made. A check-in at 00:30 belongs to the new day.
- **Missed days.** Today shows "Add yesterday" when yesterday has no check-in. The journal can add or edit any of the last 7 days.
- **Tags.** Eight starter tags: Slept well, Exercise, Outside, Friends, Family, Work, Reading, Screen time. Users add, rename, and reorder tags in Settings. A check-in stores tag names, so renaming a tag also updates past check-ins.
- **Trend.** The last 30 days, mood 1 to 5 on the y axis. Daily points joined only across consecutive days, and a 7-day average line where there are at least 4 check-ins in the window. Missing days are gaps, never zeros.
- **Tag insight.** Only tags used on at least 3 days and missing on at least 3. Shown as "+0.8 on days with Exercise". Sorted by the size of the difference.
- **Reminder.** Off until turned on in Settings. Daily at the chosen time (default 21:00): "How was today?". It fires every day, also after a check-in, because a repeating trigger cannot know. The text stays neutral for that reason.
- **Log Mood intent.** Parameter mood (Awful to Great). If Siri does not hear a mood, it asks "How are you feeling?". It saves today's check-in and replies "Saved: Good."

## Stories

```markdown
# Mood stories

Checks: `[unit]` MoodKit test, `[ui]` FlowTests, `[snap]` a SnapshotTests
screen in light and dark, `[manual]` try it on a phone.

## M1 Core loop

### S-001 Check in with one tap
As the user, I open the app, tap how today felt, and it is saved.
Screens: today-empty, today-done
Acceptance:
- [snap] Today shows "How was today?" and five mood buttons with their words.
- [ui] Tapping Good shows "Checked in: Good" and the tags and note below it.
- [unit] Checking in twice on the same day keeps one check-in with the second mood.
- [ui] Data survives a relaunch: today still shows Good after the app restarts.
- [manual] The tap plays a success haptic.
UX: Five large buttons in a row, each a face symbol over its word. After the tap, the row stays with Good selected, so changing it is one more tap.
Status: todo

### S-002 Add tags to today
As the user, I tap a few tags under today's mood.
Screens: today-done
Depends: S-001
Acceptance:
- [ui] Tapping Exercise and Outside highlights both; tapping Exercise again clears it.
- [ui] The tags stay after a relaunch.
- [snap] Tags show as a wrapping row of capsules with a symbol and a name.
Status: todo

### S-003 Add a note
As the user, I write a line about today.
Screens: today-done
Depends: S-001
Acceptance:
- [ui] Typing "Long walk by the river" and tapping Done keeps it on Today and in the Journal.
- [unit] A note of only spaces is saved as no note.
Status: todo

### S-004 Read the journal
As the user, I open Journal and see my past days, newest first.
Screens: journal, journal-empty
Depends: S-001
Acceptance:
- [snap] Days are grouped by month; each row shows the date, the mood symbol and word, the tags, and the first line of the note.
- [ui] Tapping a day opens it; its mood, tags, and note can be changed.
- [ui] Swiping a day left deletes it after a confirmation.
Status: todo

### S-005 Fill in a missed day
As the user, I add yesterday's mood when I forgot to check in.
Screens: today-done, journal
Depends: S-004
Acceptance:
- [ui] With no check-in yesterday, Today shows "Add yesterday"; tapping it and choosing Okay adds yesterday to the Journal.
- [unit] Days older than 7 days cannot be added.
Status: todo

### S-006 See the last 30 days
As the user, I open Trends and see my mood over the last 30 days.
Screens: trends, trends-empty
Depends: S-001
Acceptance:
- [unit] Check-ins on days 1, 2, 3, 5, and 6 give two segments: 1 to 3 and 5 to 6.
- [unit] The 7-day average exists only where at least 4 check-ins fall in the window.
- [snap] A line chart from Awful to Great with daily points, gaps for missing days, and a softer average line.
- [snap] With fewer than 3 check-ins, Trends says "Check in a few more days to see a trend."
Status: todo

### S-007 Keep a streak
As the user, I see how many days in a row I have checked in.
Screens: today-done
Depends: S-001
Acceptance:
- [unit] Check-ins on the last 4 days, not yet today: streak 4. Today checked: streak 5.
- [snap] Today shows "5 days in a row" under the mood row.
Status: todo

## M2 Patterns and reminders

### S-008 See which tags go with better days
As the user, I see on Trends which tags come with a better or a worse mood.
Screens: trends
Depends: S-006
Acceptance:
- [unit] Exercise on 4 days averaging 4.0 and absent on 6 days averaging 3.0 gives +1.0.
- [unit] A tag used on fewer than 3 days, or missing on fewer than 3, is left out.
- [snap] A list under the chart: "+1.0 on days with Exercise", sorted by size.
Status: todo

### S-009 Get a daily reminder
As the user, I turn on a reminder at 21:00 and get a notification every evening.
Screens: settings
Acceptance:
- [manual] Turning the reminder on asks for notification permission once.
- [manual] With the time set 2 minutes ahead, "How was today?" arrives; tapping it opens Today.
- [ui] The reminder time stays after a relaunch.
- [snap] Settings shows the reminder toggle, the time, and "Notifications: Off" with "Open Settings" when denied.
Status: todo

### S-010 Edit my tags
As the user, I add, rename, reorder, and delete tags in Settings.
Screens: settings-tags
Depends: S-002
Acceptance:
- [ui] Adding "Meditation" shows it on Today.
- [unit] Renaming "Outside" to "Nature" changes the tag on past check-ins.
Status: todo

## M3 System

### S-011 Log my mood from Shortcuts or Siri
As the user, I run "Log Mood" from the Shortcuts app or ask Siri, and today's check-in is saved.
Depends: S-001
Acceptance:
- [manual] In the simulator's Shortcuts app, the Mood app shows a "Log Mood" action; running it with Good saves today's check-in as Good.
- [manual] Running it when today already has a check-in changes the mood, and the app shows it on opening.
- [unit] The intent's mood options match the five words on the Today buttons.
- [manual] On a device, "Log my mood in Mood" asks for a mood and saves it.
Status: todo

## Later
- Several check-ins per day
- Save check-ins to Apple Health
- Home Screen and Lock Screen widgets
- Photos on entries
- Export as CSV

## Dropped
- Accounts, sharing entries, a community: a journal is private.
- Badges and goals: the streak is enough.
```

## Gotchas

- A check-in at 00:30 is tomorrow's, but people think of it as tonight. Pick one rule (the calendar day) and stick to it; the "Add yesterday" button covers the late-night case.
- Swift Charts joins every point in one series. Missing days become a straight line across the gap that looks like data. Split consecutive runs into separate series with `LineMark(..., series: .value("Run", index))`.
- Average only real check-ins. Treating a missing day as 0 drags the line down to Awful.
- An App Intent can run while the app is not on screen. It must use the same `ModelContainer` as the app (one shared instance), save before it returns, and the app must refetch on `scenePhase == .active` to show the new check-in.
- App Intent metadata is extracted at build time, so the action only shows up after `tools/build.sh` (an Xcode build). Every App Shortcut phrase must contain `\(.applicationName)`.
- App Intent titles and enum display names are literals and can drift from the button words. Keep the unit test that compares them.
- A repeating calendar trigger fires every day, even after a check-in. Keep the reminder text neutral ("How was today?"), never "You forgot to check in".
- Without a notification delegate set at launch, a tap on the reminder from a cold start opens the app but not Today.
- `xcrun simctl privacy` cannot grant notifications. UI tests pass `-APP_NO_PROMPTS 1`; the real prompt is a manual check.
- Seed data must be relative to today, with a few missing days, so the snapshots show gaps and an average line that look the same next month.

Done when a fresh install checks in with one tap, adds tags and a note, fills in yesterday, shows the 30-day trend with gaps and an average, keeps everything after a relaunch, saves a check-in from the Shortcuts app, and `tools/test.sh` passes.
