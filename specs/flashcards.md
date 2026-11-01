# Flashcards

Make decks of cards and study the ones that are due, on a spaced repetition schedule that shows a card again just before you would forget it. Replaces: Anki, Quizlet.

## Brief

```markdown
# Recall

A flashcard app with spaced repetition: make a deck, add cards with a front
and a back, and study the cards that are due today. Each answer sets when the
card comes back. For one person learning a language, a course, or anything
with facts to remember.

## Replaces
Anki, Quizlet, a stack of paper cards with a rubber band

## Main jobs
1. Make a deck and add cards with a front and a back.
2. Study today's due cards: see the front, tap to show the back, and grade how well I knew it.
3. See how many cards are due in each deck and when the next ones come back.

## Data
- Deck: name, created.
- Card: deck, front, back, ease (starts at 2.5), interval in days, repetitions, lapses, due day, created.
- Review: card, date, grade, interval before, interval after.

## Shape
Tab bar with Decks, Today, Settings. Studying is a full-screen cover. iPhone,
iOS 26 or later, portrait. Local data (SwiftData). Works offline. No accounts.

## Outside the app
None

## Reaches the phone
Simulator now, TestFlight later.

## Reference
Anki, for the four grade buttons and the schedule. No assets or words copied.

## Look
Native iOS 26, indigo accent. The card is a large rounded surface with the
text centered in a big, readable size.

## Not in version one
- Images and audio on cards
- Cloze deletions
- Anki deck import
- iCloud sync
```

## How it works

| Part | API | Permission or entitlement |
| --- | --- | --- |
| Decks, cards, reviews | SwiftData `@Model`: `Deck`, `Card`, `Review` | None |
| Study screen | `fullScreenCover`, a tap to flip with `rotation3DEffect` | None |
| Grade feedback | `.sensoryFeedback(.selection, trigger:)` | None |
| Add cards fast | A sheet that stays open after Add, `@FocusState` back on the front field | None |
| Import pasted text | `TextEditor`, parsed in the Kit | None |

No permission and no extension. Everything interesting is in the Kit.

Main types in `Packages/RecallKit/`, all unit tested:

- `Grade`: `again`, `hard`, `good`, `easy`, mapped to SM-2 quality 2, 3, 4, and 5.
- `CardState`: ease, interval days, repetitions, lapses, due `DayKey`.
- `SM2.review(_ state: CardState, grade: Grade, today: DayKey) -> CardState`.
- `StudyQueue`: builds today's queue from due cards and new cards, puts "again" cards back at the end, reports what is left.
- `DayKey`: year, month, day, with `adding(days:)` and `Comparable`.
- `Importer.parse(_ text: String) -> [(front: String, back: String)]`: one card per line, front and back split by a tab or " - ".

Main types in `App/`:

- `CardStore`: `addDeck`, `addCard`, `edit`, `delete`, `record(review)`. Each calls `context.save()`.
- `StudySession`: `@Observable`. Holds the queue, the card on screen, whether the back shows, and the counts for the done screen.

Behaviors that matter:

- **SM-2, exactly.** Quality q from the grade. If q < 3 (Again): repetitions = 0, interval = 1 day, lapses + 1. Else: repetitions 0 gives 1 day, repetitions 1 gives 6 days, after that `round(interval x ease)`; repetitions + 1. Ease after every grade: `ease + (0.1 - (5 - q) x (0.08 + (5 - q) x 0.02))`, never below 1.3.
- **What that means.** Good keeps the ease. Easy adds 0.10. Hard takes off 0.14. Again takes off 0.32. A new card graded Good three times comes back after 1, 6, and 15 days.
- **Days, not hours.** Due is a calendar day: `due = today + interval`. A card is due when `due <= today`. Reviewing at 23:50 or 00:10 gives the same schedule as at noon.
- **The queue.** Due review cards first, oldest due first, then up to 20 new cards a day (a setting). A card graded Again goes back to the end of today's queue and comes up again before the session ends. Its schedule is saved right away.
- **New cards per day** count cards studied for the first time today, across all decks.
- **Reveal.** The front shows alone. A tap anywhere on the card, or the Show Answer button, flips it. The four grade buttons appear only with the back, each with the interval it would give ("Good 6d").
- **Done screen.** Cards reviewed, how many were Again, and when the next card is due ("Next: tomorrow, 8 cards").
- **Deleting a deck** asks for confirmation with the card count and deletes its cards and reviews.

## Stories

```markdown
# Recall stories

Checks: `[unit]` RecallKit test, `[ui]` FlowTests, `[snap]` a SnapshotTests
screen in light and dark, `[manual]` try it on a phone.

## M1 Core loop

### S-001 Make a deck
As the user, I make a deck called "Spanish".
Screens: decks-empty, decks
Acceptance:
- [snap] The empty Decks tab says what the app does and shows "New Deck".
- [ui] Tap New Deck, type "Spanish", Save: "Spanish" shows with "0 cards".
- [ui] Save stays off while the name is empty.
UX: New Deck is a small sheet with one field. A deck row shows its name, the card count, and a due badge.
Status: todo

### S-002 Add cards
As the user, I add cards to a deck one after another without closing the sheet.
Screens: deck, card-editor
Depends: S-001
Acceptance:
- [ui] In "Spanish", tap Add Card, type "perro" and "dog", tap Add, type "gato" and "cat", tap Add, Done: the deck lists 2 cards.
- [ui] After Add, the fields clear and the cursor is back in Front.
- [unit] A new card is due today with ease 2.5, interval 0, and repetitions 0.
UX: The sheet has Front and Back fields and two buttons: Add (keeps the sheet open) and Done.
Status: todo

### S-003 Study a card
As the user, I tap Study on a deck, see the front of a card, and tap to see the back.
Screens: study-front, study-back
Depends: S-002
Acceptance:
- [ui] Tap Study: the first card's front shows and the grade buttons are hidden; tap the card: the back shows with Again, Hard, Good, and Easy.
- [snap] The front and the back of a card, each with a progress line "3 of 12".
UX: Study is a full-screen cover with a Close button. The grade buttons sit at the bottom, within thumb reach, colored from red (Again) to green (Easy).
Status: todo

### S-004 Grade a card and schedule it
As the user, I grade a card, and it comes back after the right number of days.
Screens: study-back
Depends: S-003
Acceptance:
- [unit] A new card graded Good, Good, Good gets intervals of 1, 6, and 15 days.
- [unit] Easy raises the ease by 0.10, Hard lowers it by 0.14, Again by 0.32; the ease never goes below 1.3.
- [unit] Again sets repetitions to 0, the interval to 1 day, and adds a lapse.
- [unit] Reviewed at 23:50 or at 00:10 the next day, a card graded Good with a 6-day interval is due 6 calendar days after the review day.
- [snap] Each grade button shows the interval it would give: "Again 1d", "Good 6d".
Status: todo

### S-005 See a missed card again today
As the user, I grade a card Again and it shows up again before the session ends.
Depends: S-004
Acceptance:
- [unit] A queue of 3 cards where the first is graded Again has 3 cards left, with that card last.
- [ui] With 2 cards, grade the first Again and the second Good: the first card shows again.
Status: todo

### S-006 Finish a session
As the user, I grade the last card and see what I did and when the next cards are due.
Screens: study-done
Depends: S-005
Acceptance:
- [snap] The done screen shows cards reviewed, how many were Again, and "Next: tomorrow, 8 cards".
- [ui] Done closes the study screen and the deck shows 0 due.
- [ui] Data survives a relaunch: after a review, the deck still shows 0 due when the app restarts.
Status: todo

### S-007 See what is due
As the user, I see on the Decks tab how many cards are due in each deck.
Screens: decks
Depends: S-004
Acceptance:
- [unit] Due count includes cards with due day today or earlier and new cards up to the daily limit.
- [snap] Each deck row shows a badge with its due count; a deck with nothing due shows "Done for today".
Status: todo

### S-008 Edit or delete a card
As the user, I fix a typo on a card or delete it.
Screens: deck, card-editor
Depends: S-002
Acceptance:
- [ui] Tap "perro", change the back to "the dog", Save: the list shows "the dog".
- [ui] Swiping a card left deletes it.
- [unit] Editing the text keeps the card's schedule.
Status: todo

## M2 Speed

### S-009 Study every deck at once
As the user, I open the Today tab and study all due cards from every deck.
Screens: today
Depends: S-007
Acceptance:
- [snap] Today shows the total due, the count per deck, and a Study All button.
- [unit] The new-card limit counts across all decks.
Status: todo

### S-010 Paste a list of cards
As the user, I paste lines like "perro - dog" into a deck and get a card for each line.
Screens: import
Depends: S-002
Acceptance:
- [unit] "perro\tdog", "gato - cat", and an empty line give 2 cards; a line without a separator is skipped and counted.
- [ui] Pasting 3 lines and tapping Import adds 3 cards; the sheet reports "3 cards added".
Status: todo

### S-011 Set new cards per day
As the user, I change how many new cards I get each day.
Screens: settings
Acceptance:
- [ui] Setting 5 shows at most 5 new cards in the next session.
- [unit] The limit is clamped to 0 to 200.
Status: todo

## Later
- Images and audio on cards
- Cloze cards and reversed cards
- Import an Anki deck
- A daily reminder notification
- Review stats chart

## Dropped
- Shared decks, a marketplace, accounts: one user, local data.
- Streaks and points: the due count is the goal.
```

## Gotchas

- Schedules by hours drift. A card due "in 24 hours" reviewed at 21:00 is not due at 9:00 the next morning. Schedule in calendar days with `DayKey` and compare days, never `Date` values.
- Ease is a `Double`, and 2.5 - 0.14 is not exactly 2.36. Round the interval once, at the end, with `.rounded()`, and pin the expected intervals in unit tests, so a refactor cannot quietly shift everyone's schedule by a day.
- Write the schedule on every grade, with `context.save()`. A student who closes the app mid-session expects the cards they already graded to be scheduled.
- An Again card must come back today. Put it at the end of the in-memory queue; do not wait for its due day, which is tomorrow.
- Seed data must be relative to today: some cards due today, some tomorrow, some new. Fixed dates make the snapshots show "Done for today" a week later.
- Render only the side that is showing, so VoiceOver never reads the answer early. Give the card the accessibility hint "Double tap to show the answer".
- Long card text at large Dynamic Type sizes overflows a fixed card. Put the text in a `ScrollView` inside the card.
- Lists load lazily. In a deck with 100 seed cards, a card below the fold does not exist for XCUITest. Test with a card near the top.

Done when a fresh install makes a "Spanish" deck, adds cards in one sheet, studies them with reveal and four grades, shows a missed card again in the same session, schedules Good, Good, Good at 1, 6, and 15 days, keeps the due counts after a relaunch, and `tools/test.sh` passes.
