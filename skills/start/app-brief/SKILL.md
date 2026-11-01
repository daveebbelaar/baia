---
name: app-brief
description: One-page brief (docs/BRIEF.md) for a new iPhone app, written before any code. Use when the user has an app idea, wants to replace an app they pay for, or the research and clone skills are done.
argument-hint: "[idea in a few words]"
---

# App brief

Write `docs/BRIEF.md` in a folder named after the app
(`<parent>/<AppName>/docs/BRIEF.md`; ask for the parent folder, default
`~/Developer`). Every later skill reads it. Keep it to one page.

## 1. Name and read what exists

Pick the name first: one UpperCamelCase word (`Tasks`, `DailyLog`), not the
name of an app already on the user's iPhone, and a bundle id
`com.<yourname>.<appname>` in lowercase. The folder, the research, the
scaffold, and `project.yml` all use it.

If `docs/research/` or `docs/screens/INDEX.md` exist, read them first.
Skip every question they already answer.

If the user gives you a spec from BAIA's `specs/` folder (a file or a
link), it already holds the brief and the stories. Copy its **Brief** block
to `docs/BRIEF.md` and its **Stories** block to `docs/STORIES.md`. Keep the
rest of the spec as `docs/SPEC.md`, so later skills read its **How it
works** and **Gotchas**. Ask only what the user wants to change, then call
the Skill tool with `new-ios-app`.

The step is done when the name and bundle id are written down and every
existing doc is read.

## 2. Interview

Ask a few questions at a time. If the user asked you to decide everything,
answer each question yourself from the research, write the choice in the
brief, and note "decided by the agent" next to it.

1. What do you do today, and which app or habit does it replace?
2. What are the three things you do most often? These become the tabs or
   the main screens.
3. What data does it hold? Name the nouns: tasks, notes, recipes, workouts.
4. Is there a reference app you like? Then the `clone` skill comes next.
5. How is it shaped: a tab bar with two to five tabs, one navigation stack,
   or one screen? Does anything live outside the app: a widget, a Live
   Activity, a Share sheet entry, a Shortcuts action?
6. Does it need the internet? Default: no.
7. Which three things are out of scope for version one?
8. Should it look like a built-in iPhone app, or have its own look? Note a
   brand or accent color, and any app they name ("like Things"): the
   `design-from-app` skill rebuilds its look. No answer means native with
   the system blue accent.
9. How does it reach the phone: the simulator only, the user's own iPhone
   from the command line, or TestFlight? A free Apple account signs an app
   for 7 days at a time. TestFlight needs a paid Apple Developer Program
   membership. Default: the simulator now, TestFlight later.

The step is done when every question has an answer or a "decided by the
agent" note.

## 3. Cut scope

A personal app has one user. Remove what exists only for other users:
accounts, sharing, teams, sync servers, billing, onboarding, analytics. If
the user wants the same data on a Mac or an iPad, note "later: iCloud
sync".

Version one is one afternoon of agent time: one app target, two to five
tabs or main screens, one data model with two to four types. Smart lists
that filter one model (Today, Upcoming, Someday) count as one screen.
Portrait iPhone only, unless the user asks for more.

The step is done when every item left in scope maps to a main job or the
data list.

## 4. Write docs/BRIEF.md

```markdown
# <AppName>

One sentence: what it is and who it is for.

## Replaces
<app or habit>

## Main jobs
1. ...
2. ...
3. ...

## Data
- <Type>: <fields>

## Shape
<tab bar with: ... / one navigation stack / one screen>, iPhone, iOS 26 or
later, portrait. Local data (SwiftData). Works offline. No accounts.

## Outside the app
<widget, Live Activity, Share sheet, Shortcuts, notifications, or "none">

## Reaches the phone
<simulator only / own iPhone / TestFlight>

## Reference
<app name, or "none">

## Look
<native with an accent color (name it, or "system"), own parts, or "like <app>", and why>

## Not in version one
- ...
```

## 5. Hand off

Call the Skill tool with `user-stories`, or with `new-ios-app` if the user
wants to see the app running in the simulator first.

Done when `docs/BRIEF.md` exists, fits on one page, and has every section.
