---
name: clone
description: Walk through an existing iPhone app (on the user's iPhone through iPhone Mirroring, from its App Store screenshots, or a web app at phone width), screenshot every screen, sheet, and menu, write a screen index, and turn it into user stories. Use when the user wants to clone, rebuild, replace, or copy the design of an app, or says "screenshot every screen".
argument-hint: "<app name, App Store link, or URL>"
---

# Clone

Output: a folder of screenshots, one index that describes everything the
app shows, and a backlog built from it.

```text
docs/screens/
  INDEX.md
  01-today.png
  02-upcoming.png
  ...
docs/STORIES.md      (from the user-stories skill)
```

## 1. Pick the route

App Store apps do not run in the iOS Simulator. You see a real app through
the user's phone, or through its store listing.

| The app is | Route | What you get |
| --- | --- | --- |
| On the user's iPhone | iPhone Mirroring on the Mac, driven with computer use (`mcp__computer-use__*`) | Every screen you can reach, at the size of the Mac window |
| On the user's iPhone, and Mirroring is not available | The user takes screenshots on the phone (side button and volume up) and AirDrops them to the Mac | Full-resolution screens, but the user does the walking |
| Only in the App Store | `scripts/appstore-shots.sh` | Up to 10 marketing images per app |
| A web app | A browser tool at phone width: the built-in browser, Claude in Chrome, or Playwright | Every screen |

Use two routes when you can: App Store screenshots first (fast, no
access needed), then a walk through Mirroring for everything they skip.

iPhone Mirroring needs macOS 15 or later, iOS 18 or later, a Mac with Apple
silicon or a T2 chip, the same Apple Account on both, and the iPhone locked
and near the Mac. Apple has not offered it in the EU. If the app will not
connect, use the AirDrop route.

Computer use needs a Pro or Max plan, and Accessibility and Screen
Recording permissions. Claude desktop: Settings > This computer > Enable
computer use. Claude Code CLI: `/mcp` > `computer-use` > Enable. Ask for
access to "iPhone Mirroring" only. In the mirrored window a click is a tap,
scrolling is a swipe, and the Mac keyboard types. Home Screen and App
Switcher are in its menu bar.

The step is done when one route works: a screenshot of the app's first
screen sits in `docs/screens/`.

## 2. Agree on privacy

Tell the user you will see everything on the phone while you walk:
messages in notifications, photos, account names. Suggest a Focus mode, a
demo account, or sample data. Look, do not touch: open screens, sheets, and
menus, then Cancel or swipe back. Type, create, change, delete, sign up,
buy, or answer a permission prompt only when the user says so.

The step is done when the user agreed to the walk and named anything that
is off limits.

## 3. Save real files

Computer use screenshots come to you downscaled, not to disk. Save each
screen at full window resolution with the script in this skill:

```bash
"${CLAUDE_SKILL_DIR}/scripts/mirror-shot.sh" docs/screens/01-today.png
```

It finds the iPhone Mirroring window by bundle id and captures it without
the shadow. The image is the phone screen at the Mac window's size, which
is smaller than the phone's own pixels. Write the iPhone model in
`INDEX.md`, so `design-from-app` can convert pixels to points.

For App Store screenshots, find the app id, then save the images:

```bash
"${CLAUDE_SKILL_DIR}/scripts/appstore-shots.sh" search "<app name>" us
"${CLAUDE_SKILL_DIR}/scripts/appstore-shots.sh" get <id> docs/screens/appstore us
```

It uses Apple's public iTunes Search API and prints each file with its
pixel size. Tell the user what you will download before you run `get`.

In a browser, set a phone viewport first (the built-in browser's `mobile`
preset, or 390 x 844), then use the tool's screenshot with a file path.

The step is done when each capture is a PNG or JPG on disk, not only an
image in the chat.

## 4. Walk the app in this order

1. The first screen after launch. Onboarding if it shows, without signing
   up.
2. Every tab, left to right. Each at the top and scrolled down, since large
   titles collapse and toolbars change.
3. Every view mode, sort menu, and filter menu in the toolbar.
4. One item opened in detail: the pushed screen, its fields, sub-items, and
   the screen behind it.
5. Creation flows: the add button, the sheet at each detent (medium and
   large), the keyboard up. Empty and half filled in, then Cancel.
6. Long-press menus on an item, and swipe actions in both directions on a
   row.
7. Search: the search field, results, and no results.
8. In-app settings: every screen. Then the app's own page in the iOS
   Settings app.
9. Empty states and alerts, as they appear.
10. Outside the app, if present: its widgets on the Home Screen, its entry
    in the Share sheet, its Shortcuts actions.
11. Dark mode: the two or three main screens again. Switch in Settings >
    Display & Brightness, and switch back after.
12. One main screen at a large text size (Settings > Display & Brightness >
    Text Size), to see how it reflows.

Name files `NN-screen-or-state.png` in capture order. The walk is
exhaustive when every tab, toolbar menu, sheet, and settings screen has a
file.

## What to expect

- Mirroring ends when someone unlocks the phone. Ask the user to leave it
  locked and on the desk until you are done.
- A long-press menu needs a held click. If computer use cannot hold it,
  ask the user to open the menu, then capture it.
- If background clicks (`app_*` tools) do not land in the mirrored screen,
  ask for full-screen control, and tell the user to keep off the mouse.
- Protected content can show as black. Note it in the index and move on.
- App Store screenshots are marketing images: often a device frame, a
  caption, and the best screens only. Mark them `Source: App Store` in the
  index and describe only what is clearly the app's own interface.
- Preview fields test behavior without saving. A date field that shows how
  it reads "next fri 9am" before anything is stored tells you more than
  the help pages.
- Note any change in the user's data during the walk, even if you are not
  sure you caused it, and tell them.

## 5. Write docs/screens/INDEX.md

Start with one line: the route, the iPhone model, and the iOS version.
Then one section per screenshot:

```markdown
## 03-upcoming.png

Screen: Upcoming. Reached from: tab bar > Upcoming.
Source: iPhone Mirroring.
Layout: large title "Upcoming" that collapses on scroll; week strip under
the navigation bar; tasks grouped by day, each day a section with a header;
add button at the bottom right.
Elements: task row (checkbox, title, note line, date, project tag,
priority color).
Actions: complete (tap checkbox, or swipe right), open (tap row),
reschedule (long-press menu), delete (swipe left).
Presents: sheet "New task" at medium detent.
```

End with three lists:

- **Navigation map**: every tab, the screens each pushes, and the sheets
  and alerts each presents.
- **Action map**: every toolbar button, menu item, swipe action, and
  long-press item.
- **Data model guess**: the nouns and fields you saw.

Describe structure and behavior. Take no text, logo, or icon from the app:
rebuilding for personal use is fine, copying a brand is not. Keep the
images out of public repos (add `docs/screens/**/*.png` and
`docs/screens/**/*.jpg` to `.gitignore`).

The step is done when every image has a section and the three lists exist.

## 6. Turn it into stories

Call the Skill tool with `user-stories`. Every screen in the index ends up
linked from at least one story, or listed under `## Dropped`.

Done when INDEX.md has a section per image, the three maps exist, and
`docs/STORIES.md` covers every screen.
