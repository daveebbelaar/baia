# Plant care

Keep a photo of every plant, how often it needs water, and get a reminder on the morning one is due. Replaces: Planta, Greg.

## Brief

```markdown
# Sprout

A watering log for house plants: a photo and a schedule for each plant, a
Today list of the ones that need water, and a reminder on the morning a plant
is due. For one person with more plants than memory.

## Replaces
Planta, Greg, sticky notes on the pots

## Main jobs
1. Add a plant with a photo, a name, and how often it needs water.
2. See which plants need water today and mark each one watered with one tap.
3. Get a reminder on the morning a plant is due.

## Data
- Plant: name, room, photo (JPEG data), water every N days, last watered day, notes, created.
- Watering: plant, date.

## Shape
Tab bar with Today, Plants, Settings. iPhone, iOS 26 or later, portrait.
Local data (SwiftData). Works offline. No accounts.

## Outside the app
Local notifications: one per plant, on the morning it is due.

## Reaches the phone
Simulator now, TestFlight later.

## Reference
Planta, for the Today list. No assets or words copied.

## Look
Native iOS 26, leaf green accent. Plants show as photo cards in a two-column
grid; a plant without a photo shows a leaf symbol on a soft green fill.

## Not in version one
- Fertilizing, repotting, and misting schedules
- Identifying a plant from a photo
- Taking a photo with the camera (the library picker covers it)
- Widgets
```

## How it works

| Part | API | Permission or entitlement |
| --- | --- | --- |
| Plants and waterings | SwiftData `@Model`: `Plant`, `Watering`; photo as `@Attribute(.externalStorage) var photo: Data?` | None |
| Pick a photo | `PhotosPicker(selection:matching: .images)`, `loadTransferable(type: Data.self)` | None, it runs outside the app |
| Shrink the photo | `UIImage(data:)`, `preparingThumbnail(of:)`, `jpegData(compressionQuality: 0.8)` | None |
| Reminders | `UNCalendarNotificationTrigger` on the due date at the reminder time | User approves once |
| Show a banner while the app is open, open Today on tap | `UNUserNotificationCenterDelegate` in an app delegate | None |
| Permission state | `UNUserNotificationCenter.current().notificationSettings()`, `UIApplication.openSettingsURLString` | None |
| Watered haptic | `.sensoryFeedback(.success, trigger:)` | None |

Recipes: [photos and camera](../skills/code/ios-integrations/recipes.md#photos-and-camera), [local notifications](../skills/code/ios-integrations/recipes.md#local-notifications), [app delegate for notification taps](../skills/code/ios-integrations/recipes.md#app-delegate-for-notification-taps).

Main types in `Packages/SproutKit/`, all unit tested:

- `DayKey`: year, month, day, with `adding(days:)`, `days(until:)`, and `Comparable`.
- `Schedule`: `nextDue(lastWatered: DayKey, every: Int) -> DayKey` and `status(today:) -> .overdue(days) / .dueToday / .inDays(n)`.
- `TodayList.build(plants:today:)`: plants due today or overdue, most overdue first, then by name.
- `ReminderPlan.requests(plants:time:now:calendar:) -> [ReminderRequest]`: one per plant, id `water.<plant id>`, at most 60.
- `PhotoSize.target(for: CGSize, maxSide: 1024) -> CGSize`.

Main types in `App/`:

- `PlantStore`: `add`, `edit`, `water(plant, on:)`, `undoWatering(plant)`, `delete`. Each calls `context.save()` and then `Reminders.sync`.
- `Reminders`: asks for permission at the first reminder, removes every pending `water.*` request, and adds the current plan.
- `AppDelegate`: the notification delegate, set at launch.

Behaviors that matter:

- **Due day.** `nextDue = lastWatered + every`. A plant watered Monday every 3 days is due Thursday. A new plant is due on the day the user picks as "last watered" plus its interval; the default last watered day is today.
- **Status.** Due today, overdue by n days, or in n days. Today lists due and overdue plants; overdue rows say "2 days late".
- **Water.** Sets last watered to today, adds a `Watering`, and moves the plant out of Today. An Undo button shows for 5 seconds and puts the old last watered day back.
- **Reminders.** One notification per plant at its next due day, at the reminder time (default 09:00, a setting). If that time today has passed, or the plant is already overdue, the reminder goes to tomorrow at that time. Every change rebuilds the whole set, so there are never stale reminders.
- **Notification text.** "Water the Monstera" with the room as the body ("Living room"). Several plants due the same morning each get their own notification.
- **Tap a reminder.** Opens the app on Today.
- **Photo.** Load the picked item as `Data`, shrink so the longest side is at most 1024 px, store as JPEG at quality 0.8. The grid shows the image scaled to fill a square card.
- **Interval choices.** 1 to 60 days, with quick picks for 3, 7, 10, and 14.

## Stories

```markdown
# Sprout stories

Checks: `[unit]` SproutKit test, `[ui]` FlowTests, `[snap]` a SnapshotTests
screen in light and dark, `[manual]` try it on a phone.

## M1 Core loop

### S-001 Add a plant
As the user, I add a plant with a name, a room, and how often it needs water.
Screens: plants-empty, plant-editor
Acceptance:
- [snap] The empty Plants tab says what the app does and shows "Add Plant".
- [ui] Tap Add Plant, type "Monstera", room "Living room", every 7 days, Save: "Monstera" shows in the grid with "in 7 days".
- [ui] Save stays off while the name is empty.
UX: The editor is a sheet: photo well at the top, then name, room, "Water every" with quick picks, and "Last watered" (today by default).
Status: todo

### S-002 Add a photo of the plant
As the user, I pick a photo from my library for a plant.
Screens: plant-editor, plants
Depends: S-001
Acceptance:
- [unit] A 4032 x 3024 image shrinks to 1024 x 768; a 800 x 600 image stays the same.
- [manual] After `xcrun simctl addmedia booted plant.jpg`, picking it in the editor shows it in the photo well and on the plant's card.
- [snap] A plant without a photo shows the leaf symbol on a green fill.
Status: todo

### S-003 See which plants need water today
As the user, I open Today and see every plant that is due or late.
Screens: today, today-empty
Depends: S-001
Acceptance:
- [unit] A plant watered on 1 June every 3 days is due on 4 June and 2 days late on 6 June.
- [unit] Today lists overdue plants first, most overdue on top, then plants due today by name.
- [snap] Rows show the photo, the name, the room, and "Due today" or "2 days late"; nothing due shows "All watered".
Status: todo

### S-004 Mark a plant watered
As the user, I tap the water button on a Today row and the plant leaves the list.
Screens: today
Depends: S-003
Acceptance:
- [ui] Tapping the water button on "Monstera" removes it from Today, and its card on Plants says "in 7 days".
- [ui] Undo, within 5 seconds, brings it back to Today.
- [ui] Data survives a relaunch: a watered plant stays watered after the app restarts.
- [manual] Marking a plant watered plays a success haptic.
UX: A drop symbol button, 44 pt, on the trailing edge of each row. Undo shows as a small bar at the bottom.
Status: todo

### S-005 See all my plants
As the user, I see every plant as a photo card with when it needs water next.
Screens: plants
Depends: S-001
Acceptance:
- [snap] A two-column grid of square photo cards with the name and "in 3 days", "Due today", or "2 days late".
- [ui] Tapping a card opens the plant.
Status: todo

### S-006 Look at one plant
As the user, I open a plant and see its schedule, its notes, and when I watered it.
Screens: plant-detail
Depends: S-004
Acceptance:
- [snap] The plant screen shows the photo, "Every 7 days", "Next: Thursday", the notes, and the last 10 waterings with dates.
- [ui] Edit opens the editor with the plant's values; changing the interval to 5 days updates "Next".
- [ui] Delete asks for confirmation and removes the plant.
Status: todo

### S-007 Get a reminder when a plant is due
As the user, I get a notification on the morning a plant needs water.
Depends: S-004
Acceptance:
- [unit] A plant due 4 June with a 09:00 reminder gets one request at 4 June 09:00, id `water.<id>`.
- [unit] An overdue plant, or one due today after 09:00, gets its request tomorrow at 09:00.
- [unit] With 70 plants, the plan holds the 60 soonest requests.
- [manual] The first plant saved asks for notification permission once.
- [manual] With the reminder time set 2 minutes ahead and a plant due today, a banner "Water the Monstera" arrives; tapping it opens Today.
Status: todo

### S-008 Pick the reminder time
As the user, I set the reminder time and see whether notifications are on.
Screens: settings
Depends: S-007
Acceptance:
- [ui] Changing the time to 18:30 shows 18:30 in Settings after a relaunch.
- [unit] Changing the time moves every pending reminder to the new time.
- [snap] Settings shows "Notifications: On" or "Off" with an "Open Settings" button when off.
Status: todo

## M2 Organize

### S-009 Group plants by room
As the user, I see my plants grouped by room on the Plants tab.
Screens: plants
Depends: S-005
Acceptance:
- [snap] Plants show under a header per room, rooms in name order, plants without a room last.
- [ui] The room field suggests rooms already used.
Status: todo

### S-010 Water from the notification
As the user, I long-press a reminder and tap Watered without opening the app.
Depends: S-007
Acceptance:
- [manual] The reminder has a "Watered" action; tapping it marks the plant watered, and the app shows it on opening.
- [unit] Watering from the notification schedules the next reminder.
Status: todo

### S-011 Push a watering to tomorrow
As the user, I swipe a Today row and tap Tomorrow when the soil is still wet.
Depends: S-004
Acceptance:
- [ui] Tomorrow removes the plant from Today and its card says "in 1 day".
- [unit] Snoozing moves the next due day, not the last watered day.
Status: todo

## Later
- Fertilizing and repotting schedules
- Take a photo with the camera
- A photo timeline per plant
- Home Screen widget with today's plants

## Dropped
- Plant identification and care tips from a server: the app works offline.
- Accounts, a community feed, sharing plants.
```

## Gotchas

- Photos straight from the library are 12 MP or more. Storing them as they come makes the store huge and the grid stutter. Shrink to 1024 px on the longest side before saving, and mark the property `@Attribute(.externalStorage)` so SwiftData keeps the bytes in a file.
- `loadTransferable` is async and can take a second for an iCloud photo. Show a progress view in the photo well, and keep the sheet's Save working with or without the photo.
- `PhotosPicker` runs outside the app, so XCUITest cannot pick a photo reliably. Seed the library with `xcrun simctl addmedia` and make photo picking a `[manual]` check; seed data can carry bundled sample photos for snapshots.
- iOS keeps only the 64 soonest pending notifications per app. One per plant fits most homes. Cap the plan at 60 and rebuild it on `scenePhase == .active`.
- Rebuild the whole reminder set after every change: remove every pending `water.*` id, then add the plan. Patching single reminders leaves a stale one behind sooner or later.
- Without a notification delegate set at launch, iOS shows nothing while the app is open and a tap from a cold start does not reach the app.
- `xcrun simctl privacy` cannot grant notifications. UI tests pass `-APP_NO_PROMPTS 1` so the app never asks; the real prompt is a manual check.
- Due days are calendar days. Comparing `Date` values with 24-hour steps marks a plant due an hour early or late on the daylight saving day. Use `DayKey` and `Calendar`.
- Seed data must be relative to today: some plants late, some due today, some later. Fixed dates show "45 days late" on every snapshot a month from now.

Done when a fresh install adds three plants with photos, shows the due ones on Today, marks one watered with undo, keeps everything after a relaunch, sends a "Water the Monstera" reminder at the chosen time that opens Today, and `tools/test.sh` passes.
