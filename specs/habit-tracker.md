# Habit tracker

Check off daily habits with one tap, keep a streak for each, and see today's progress in a Home Screen widget. Replaces: Streaks, Habitify.

## Brief

```markdown
# Habits

A daily habit tracker: a short list of things I want to do every day, one tap
to check each off, a streak that grows, and a widget that shows how today is
going. For one person who wants the streak without the subscription.

## Replaces
Streaks, Habitify, a paper grid on the fridge

## Main jobs
1. Check off today's habits with one tap.
2. See the current streak and the last twelve weeks of each habit.
3. See today's progress on the Home Screen, and check off a habit from the widget.

## Data
- Habit: name, SF Symbol, color, days of the week it is due (every day by default), order, created, archived.
- CheckIn: habit, day (year, month, day), created.

## Shape
Tab bar with Today, Habits, Settings. iPhone, iOS 26 or later, portrait.
Local data (SwiftData) in an App Group container, so the widget can read it.
Works offline. No accounts.

## Outside the app
Home Screen widget, small and medium. The medium widget checks off habits.

## Reaches the phone
Simulator now, TestFlight later.

## Reference
Streaks, for the one-tap check and the streak count. No assets or words copied.

## Look
Native iOS 26, system accent. Each habit has its own color and symbol; a
checked habit fills with its color.

## Not in version one
- Habits done more than once a day (8 glasses of water)
- Reminders per habit
- Lock Screen widgets
- iCloud sync
```

## How it works

| Part | API | Permission or entitlement |
| --- | --- | --- |
| Habits and check-ins | SwiftData `@Model`: `Habit`, `CheckIn` | None |
| Store the widget can open | `ModelConfiguration(groupContainer: .identifier("group.<bundle-id>"))` | App Group entitlement on the app and the widget |
| Widget | WidgetKit extension target `HabitsWidgets`, `StaticConfiguration` with a `TimelineProvider` | Same App Group |
| Check off from the widget | `Button(intent: ToggleHabit(id:))`, an `AppIntent` in both targets | None |
| Refresh the widget after a change | `WidgetCenter.shared.reloadAllTimelines()` | None |
| Open the app on the right tab | `.widgetURL(URL(string: "habits://today"))`, `CFBundleURLTypes`, `.onOpenURL` | None |
| Twelve-week grid | `LazyVGrid` of day cells | None |
| Check haptic | `.sensoryFeedback(.success, trigger:)` | None |

Recipes: [widget extension target](../skills/code/ios-integrations/recipes.md#widget-extension-target), [widget with shared data](../skills/code/ios-integrations/recipes.md#widget-with-shared-data), [deep links](../skills/code/ios-integrations/recipes.md#deep-links).

`project.yml` adds the extension and the App Group to both targets:

```yaml
targets:
  Habits:
    dependencies:
      - target: HabitsWidgets
    entitlements:
      path: App/App.entitlements
      properties:
        com.apple.security.application-groups: [group.com.you.habits]
  HabitsWidgets:
    type: app-extension
    platform: iOS
    sources: [Widgets, App/Shared]
    dependencies:
      - package: HabitsKit
    entitlements:
      path: Widgets/Widgets.entitlements
      properties:
        com.apple.security.application-groups: [group.com.you.habits]
```

Main types in `Packages/HabitsKit/`, all unit tested:

- `DayKey`: year, month, day. `DayKey(date, calendar:)`, `date(in:)`, `adding(days:)`. `Comparable`, `Codable`.
- `Schedule`: a set of weekdays. `isDue(on: DayKey, calendar:)`.
- `Streak`: `current(checkIns:schedule:today:)`, `longest(checkIns:schedule:)`.
- `Progress`: `today(habits:checkIns:today:)` returns done and due counts. `rate(last: 30, ...)` returns the share of due days that were checked.
- `WeekGrid`: the 84 days ending today, each as checked, missed, not due, or future.

Main types in `App/`:

- `Shared/Store.swift` (both targets): opens the `ModelContainer` in the App Group, or in memory with `-APP_STORE memory`.
- `Shared/ToggleHabit.swift` (both targets): the `AppIntent` that adds or removes today's check-in, saves, and reloads timelines.
- `HabitStore`: `add`, `toggle(habit, day:)`, `archive`, `move`. Each saves and calls `WidgetCenter.shared.reloadAllTimelines()`.
- `TodayWidget`: small (ring with "3 of 5") and medium (up to four habits with check buttons).

Behaviors that matter:

- **Days, not dates.** A check-in stores a `DayKey` in the calendar and time zone of the moment it was made. Fly from Amsterdam to New York and yesterday's check-ins stay on yesterday.
- **Toggle.** Tapping a habit adds today's check-in; tapping again removes it. At most one check-in per habit per day.
- **Current streak.** Count back from today over due days. A due day with a check-in adds one. A day that is not due is skipped and does not break the streak. Today without a check-in does not break it yet: the streak counts up to yesterday until midnight.
- **Longest streak.** The longest run of checked due days, same rules.
- **Today's progress.** Only habits due today and not archived count: "3 of 5".
- **Rate.** Checked due days over due days in the last 30 days, since the habit was created if that is shorter.
- **Past days.** In the habit's grid, tapping one of the last 7 days toggles that day. Older days are read only.
- **Widget timeline.** One entry now and one at the next midnight, so the widget resets for a new day without the app. Policy `.after(next midnight)`.
- **Archive, not delete.** Archived habits leave Today and the widget but keep their check-ins. Delete is in the habit's menu with a confirmation.

## Stories

```markdown
# Habits stories

Checks: `[unit]` HabitsKit test, `[ui]` FlowTests, `[snap]` a SnapshotTests
screen in light and dark, `[manual]` try it on a phone.

## M1 Core loop

### S-001 Add a habit
As the user, I add a habit with a name, a symbol, a color, and the days it is due.
Screens: today-empty, habit-editor
Acceptance:
- [snap] The empty Today tab says what the app does and shows "Add Habit".
- [ui] Tap Add Habit, type "Read", pick the book symbol and blue, Save: "Read" shows on Today.
- [ui] Save stays off while the name is empty or only spaces.
UX: The editor is a sheet with a name field, a symbol grid, a color row, and seven weekday toggles, all on by default.
Status: todo

### S-002 Check off a habit for today
As the user, I tap a habit on Today and it is done for the day.
Screens: today
Depends: S-001
Acceptance:
- [ui] Tapping "Read" marks it done; tapping again marks it not done.
- [unit] Toggling twice on the same day leaves no check-in.
- [ui] Data survives a relaunch: a checked habit is still checked after the app restarts.
- [manual] A check plays a success haptic.
UX: Each habit is a large row with its symbol in a circle on the leading edge. Done fills the circle with the habit's color and shows a checkmark.
Status: todo

### S-003 See how today is going
As the user, I see how many of today's habits are done at the top of Today.
Screens: today
Depends: S-002
Acceptance:
- [unit] With five habits, one not due on Sundays, on a Sunday with two checked, progress is 2 of 4.
- [snap] A ring and "2 of 4 done" sit above the list; all done shows "All done for today".
Status: todo

### S-004 See my streak
As the user, I see the current streak next to each habit.
Screens: today
Depends: S-002
Acceptance:
- [unit] Checked on the last 5 days including today: streak 5.
- [unit] Checked yesterday and the 4 days before, not yet today: streak 5.
- [unit] A weekday-only habit checked Friday and Monday has a streak of 2 on Monday; the weekend does not break it.
- [unit] The streak does not break across the daylight saving change in Europe/Amsterdam on 29 March 2026.
- [snap] The row shows a flame symbol and the number; a streak of 0 shows nothing.
Status: todo

### S-005 See the last twelve weeks of a habit
As the user, I tap a habit's info button and see a grid of the last 84 days, the current and longest streak, and the 30-day rate.
Screens: habit-detail
Depends: S-004
Acceptance:
- [unit] `WeekGrid` returns 84 cells ending today, marking days that are not due and days before the habit existed.
- [unit] Rate: 3 checked of 4 due days since creation is 75%.
- [snap] The grid fills checked days with the habit's color and dims days that are not due.
UX: A push from the row's info button, so the row itself stays one tap to check.
Status: todo

### S-006 Fix a day I forgot
As the user, I tap yesterday in the habit's grid to mark it done.
Screens: habit-detail
Depends: S-005
Acceptance:
- [ui] Tapping yesterday's cell fills it, and the streak on Today goes up by one.
- [ui] Tapping a cell older than 7 days does nothing.
Status: todo

### S-007 Archive a habit
As the user, I archive a habit I stopped, and its history stays.
Screens: habits
Depends: S-001
Acceptance:
- [ui] Swipe "Read" on the Habits tab, tap Archive: it leaves Today and shows under "Archived".
- [ui] Restore puts it back on Today with its old streak.
- [snap] The Habits tab lists active habits, then an Archived section.
Status: todo

## M2 Widget

### S-008 See today on the Home Screen
As the user, I add the small widget and it shows how many habits are done today.
Depends: S-003
Acceptance:
- [manual] The small widget shows the ring and "2 of 4"; it updates within a few seconds of checking a habit in the app.
- [manual] After midnight the widget shows 0 done without opening the app.
- [manual] Tapping the widget opens the app on Today.
- [unit] The timeline has one entry now and one at the next midnight.
Status: todo

### S-009 Check off a habit from the widget
As the user, I tap a habit in the medium widget and it is done, without opening the app.
Depends: S-008
Acceptance:
- [manual] Tapping "Read" in the medium widget fills its circle, and the app shows it checked when opened.
- [manual] The medium widget shows the first four habits due today, in their order.
Status: todo

### S-010 Reorder habits
As the user, I drag habits on the Habits tab into the order I want.
Depends: S-007
Acceptance:
- [ui] Moving "Read" to the top puts it first on Today.
- [manual] The widget follows the new order.
Status: todo

## Later
- Habits with a count per day
- A reminder per habit at a chosen time
- Lock Screen widgets
- iCloud sync

## Dropped
- Accounts, friends, shared challenges: one user, local data.
- Badges and levels: the streak says enough.
```

## Gotchas

- The widget runs in its own process and cannot open the app's default store. Put the SwiftData store in the App Group container from the first build. Moving it later leaves existing data behind at the old path.
- The App Group id must be the same string in the app's and the widget's entitlements. A typo builds fine and the widget shows no data.
- A widget runs no code on a timer. It shows the entries its timeline gives. Without an entry at the next midnight, yesterday's "4 of 4" stays until iOS decides to refresh.
- Call `WidgetCenter.shared.reloadAllTimelines()` after every change in the app. iOS still limits refreshes, so never promise second-by-second updates.
- Every widget view needs `.containerBackground(for: .widget)`, or iOS shows a placeholder instead of the widget.
- The intent behind the widget's button runs in the widget process. Its file goes in both targets, it opens the store from the App Group, and it must call `context.save()` before it returns.
- Do not count on the app's `@Query` showing a change the widget made while the app was in the background. Refetch on `scenePhase == .active`.
- Streaks break on dates. Storing `Date` and comparing with 24-hour steps fails on the daylight saving day and after a flight. Store a `DayKey` and do day math with `Calendar`. Unit test with a pinned `Calendar` and time zone.
- Seed data must be relative to today (`-APP_SEED 1` makes streaks that end yesterday or today), or every snapshot shows broken streaks a week later.
- `tools/snap.sh` cannot reach the Home Screen. Widget views render in Xcode previews (`#Preview(as: .systemSmall)`); for the real Home Screen, add the widget by hand and capture it with `xcrun simctl io booted screenshot`.

Done when a fresh install adds three habits, checks them off with streaks that survive a relaunch, shows the twelve-week grid, fixes yesterday from the grid, checks off a habit from the medium widget on the Home Screen that the app then shows as done, and `tools/test.sh` passes.
