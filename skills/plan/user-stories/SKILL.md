---
name: user-stories
description: Prioritized backlog of user stories with checkable acceptance criteria (docs/STORIES.md) for an iPhone app, built from a brief, research, or screen index. Use after app-brief or clone, or when the user asks for user stories, a backlog, a feature list, or "what do we build first".
---

# User stories

Screens show what an app looks like. Stories say what a person does with
it. You build and test stories, not screens.

Read `docs/BRIEF.md`, `docs/research/*.md`, and `docs/screens/INDEX.md`
where they exist. Write `docs/STORIES.md`.

## Story format

```markdown
### S-012 Complete a task with a swipe
As the user, I swipe a task row to the right to complete it.
Screens: 01-today.png, 02-upcoming.png
Depends: S-004
Acceptance:
- [snap] The checkbox fills and the row leaves the list within half a second.
- [ui] An "Undo" button shows for five seconds; tapping it brings the row back.
- [unit] A recurring task moves to its next date.
Status: todo
```

- One action per story. "Rename a project from its long-press menu", not
  "Manage projects".
- Every acceptance line starts with how it is checked: `[snap]` a screen in
  `tools/snap.sh`, light and dark; `[unit]` a Swift Testing test in
  `Packages/<App>Kit/`; `[ui]` a flow in `UITests/FlowTests.swift`, which
  finds controls by `accessibilityIdentifier`; `[manual]` a person must
  try it on a phone (haptics, notifications, the camera, a widget on the
  Home Screen). "Works well" is not checkable.
- `Screens:` links reference screenshots, so `improve-loop` knows what to
  compare. Without a reference app, name the snapshot screens that will
  show the story. A sheet, a menu, or an alert needs its own snapshot
  screen.
- `Depends:` (optional) lists stories that must be done first.
- Keep a control and the only surface that shows it in one story: a date
  field that lives only in the quick-add sheet ships with the sheet.
- Status: `todo`, `doing`, `done`, or `dropped`.

## Milestones

Each milestone ends with an app the user can use for a day.

1. **M1 Core loop**: the one thing the app is for, end to end. Data
   survives a relaunch.
2. **M2 Organize**: the tabs, navigation, lists, moving items between them.
3. **M3 Time**: dates, Today and Upcoming, recurrence, reminders and local
   notifications.
4. **M4 Speed**: a quick-add sheet, swipe actions, long-press menus,
   search, natural language input.
5. **M5 System**: widgets, Live Activities, the Share sheet, Shortcuts and
   App Intents, Spotlight.
6. **M6 Polish**: empty states, Dynamic Type at large sizes, haptics, drag
   to reorder, icon, settings.

Rename milestones to fit the app. Inside a milestone, stories that others
depend on come first.

## Seed data

`-APP_SEED 1` fills the app with sample data for snapshots and UI tests.
Every attribute the seed data sets (symbols, colors, notes) is something a
story lets the user create in the app. Otherwise snapshots show features
no one can use.

## Leave things out

Drop what exists only for other people or for the vendor: accounts,
sharing, teams, integrations, upgrade prompts, ratings prompts,
gamification. List them under `## Dropped`, one line each, so the decision
is visible.

## UX notes

For each M1 story that adds a screen, an action, or words, call the Skill
tool with `ux-design`. It adds a `UX:` block under the acceptance lines and
starts `docs/GLOSSARY.md`, so every story uses the same names. Later
milestones get their UX notes in `improve-loop`, just before they are built.

## Size check

M1 has 5 to 10 stories. Over 60 stories in total means version one is too
big: move stories to `## Later`.

Done when every main job in the brief, every "Version one: yes" row in the
research matrix, and every screen in the index maps to a story or a
`Dropped` line, and every M1 story with UI has a `UX:` block.
