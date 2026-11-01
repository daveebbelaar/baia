---
name: ux-design
description: UX pass for one feature of an iPhone app, covering names, flow, where it opens (inline, push, sheet, full-screen cover, alert), states, words, discoverability, accessibility, and AI features. Use before coding a story that adds a screen, an action, or text, when user-stories or improve-loop call it, or when the user asks for a UX review, clearer wording, better names, or whether something should be a sheet.
argument-hint: "[story ID or screen]"
---

# UX design

A feature that works can still confuse people. This pass decides what
things are called, how a person moves through the feature, where it opens,
and what it says, before any code exists.

Run it once per story that adds a screen, an action, or words. The output
is a `UX:` block in the story in `docs/STORIES.md`, plus new terms in
`docs/GLOSSARY.md`. To review a built screen, run the same steps against
its snapshot in `/tmp/<App>-shots/` and list what fails, most serious
first.

## 0. Read

Read `docs/BRIEF.md`, `docs/GLOSSARY.md` (create it if missing), the story,
and its reference screenshots.

## 1. Name it

Every thing in the app has exactly one name, and every name lives in the
glossary.

```markdown
| Term | Means | Not |
| --- | --- | --- |
| Task | One thing to do, with an optional due date | to-do, item, entry |
| Complete | Mark a task done; it leaves the list | check, finish, close |
```

- Name the things first (the nouns in the brief), then the actions on them.
- Use the user's words, not the code's: "Task", not "TaskEntity" or "record".
- Use Apple's words for system actions: Settings, Cancel, Done, Undo,
  Share, Delete.
- One word per idea across buttons, menus, titles, VoiceOver labels, and
  errors.
- Name a feature for what it does for the person, not the technology. A
  toggle gets a verb phrase that says what and for whom ("Enhance
  Dialogue", not "Isolate Vocals"). Say the name in a sentence out loud.
  Method: [writing.md](writing.md#names).

Check: every noun and verb the story puts on screen is in the glossary,
and no glossary term has a second name anywhere.

## 2. Map the flow

Write the flow as one line, from every way in to a clear end.

```text
toolbar +, empty-state Add Task, widget -> sheet, title field has focus -> Save closes, row appears, success haptic -> Undo in a toast
```

- List every entry point: toolbar button, empty state, swipe, context
  menu, widget, Shortcut, deep link, Share sheet.
- Cut steps: fill in good defaults, ask only for what you cannot guess.
- Every step has a way back: Cancel or a swipe down closes a sheet, the
  back button or an edge swipe pops a push, Undo reverses a change.
- The end is visible: the new row, a checkmark, the sheet closing, a
  haptic.

Check: the flow fits on one line, and each step names its way back.

## 3. Pick the surface

Go down this list and use the first one that fits. Lighter is better.

| The feature | Use |
| --- | --- |
| Changes one value on something already on screen | Inline (field, toggle, menu in the row) |
| Shows more of one item people picked | Push onto the navigation stack |
| A few related choices tied to one control | Menu |
| One short task that must finish or cancel before going on | Sheet, with detents that fit it |
| Results or tools people use together with the screen behind (a map) | Sheet at a small detent, background stays usable |
| An immersive or multi-step task that needs the whole screen | Full-screen cover |
| A place people come back to, like a list or a collection | Tab |
| A few actions on what people just tapped, one of them destructive | Confirmation dialog |
| A problem people must act on right now | Alert |

- Show one modal at a time. Never open a sheet from a sheet.
- A sheet's title names its task: "New Task", not "Edit".
- Cancel sits on the leading side, the confirming action on the trailing
  side, and the confirm button names the action ("Add", "Save").
- Ask before closing only when people would lose what they typed.
- Information that needs no action goes inline, never in an alert.

Details and SwiftUI code for each surface: [presentation.md](presentation.md).

Check: the `UX:` block names the surface and the table row that picked it.

## 4. Cover the states

Every view the story touches has words and a look for each state:

- **Empty**: what it is for, plus the first action as a button
  (`ContentUnavailableView` with `actions:`).
- **Loading**: only when it can take longer than half a second. Show
  cached content first. A bar when the length is known, with words for
  what is happening ("Importing 12 photos"), and Cancel when it is safe.
- **Error**: inline, next to the problem, with the fix.
- **Offline**: cached content stays, with a quiet note.
- **Too much**: long names wrap or truncate with the full text one tap
  away; a thousand rows still scroll smoothly.
- **Done**: visible feedback in the same frame, a haptic where it means
  something, and Undo where it applies.

Check: each state has a screen in `UITests/SnapshotTests.swift` (for
example `Screen(name: "items-empty", seed: false)`) and a PNG from
`tools/snap.sh`.

## 5. Write the words

- Buttons and menu items start with a verb: "Add Task", "Share".
- Title case for buttons, menu items, tab names, and screen titles.
  Sentence case for labels, footers, and messages.
- Errors say what happened and how to fix it, without blame. Write
  "Unable to load tasks", never "We're having trouble".
- Confirmations repeat the action: "Delete 3 Tasks?" with buttons "Delete"
  and "Cancel", never "Yes" and "No".
- Say "tap", never "click".

Patterns and before and after examples: [writing.md](writing.md).

A feature that uses AI (a summary, generated text, a model's suggestion)
also follows [ai-features.md](ai-features.md).

Check: read every string aloud. Each one is short, uses glossary terms
only, and a new user could say what each button does.

## 6. Make it discoverable

An iPhone has no hover and no tooltips. People find features by what they
see.

- Every icon-only button has a title (`Button("Add Task", systemImage:
  "plus")`). VoiceOver and Voice Control use it.
- The main actions are visible buttons. Swipes and long presses are
  shortcuts to actions that also live somewhere visible.
- A hidden gesture or a feature people miss gets one contextual tip
  (TipKit), shown once, at the moment it helps.
- `.accessibilityHint` only when the label alone does not say what
  happens: "Adds a task to this list." Rules:
  [writing.md](writing.md#accessibility-labels-and-hints).
- Information people need is always visible. A context menu preview only
  adds detail.

Check: on the snapshot, every action in the story has a visible way in,
and every icon-only control has a title.

## 7. Check accessibility

- VoiceOver reads every control with the same words as the screen, in a
  logical order, and every row reads as one element with its actions.
- Every control has an `.accessibilityIdentifier("<screen>.<control>")`.
  UI tests and agents find controls by it.
- Text uses text styles and works at every Dynamic Type size up to AX5.
- Meaning never rests on color alone: add an icon or a word.
- Hit targets are at least 44 x 44 pt.
- Reduce Motion replaces slides and bounces with fades.
- Every custom control has a label, a value, actions, and feedback.

The audit steps and SwiftUI modifiers: [accessibility.md](accessibility.md).

Check: `performAccessibilityAudit()` passes on the new screens in a UI
test, the AX5 snapshots show no clipped text, and every new control has an
identifier.

## 8. Write the UX block

Add the result under the story's acceptance lines:

```markdown
UX:
- Flow: toolbar +, empty-state Add Task -> sheet, title focused -> Save closes, row appears, haptic -> Undo toast
- Surface: sheet at .medium (one short task that must finish or cancel)
- States: empty "No Tasks" with "Add Task"; error "Give the task a title." under the field
- Words: "New Task", "Add", "Cancel", toast "Added “Call mom”" with "Undo"
- Access: VoiceOver "Add Task"; ids items.add, editor.title, editor.save; AX5 checked
```

Done when the story has a `UX:` block, every term it uses is in
`docs/GLOSSARY.md`, and steps 1 to 7 pass on its snapshots.
