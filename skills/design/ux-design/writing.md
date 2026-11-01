# Writing patterns

Patterns for the words in an iPhone app. Each one has a rule and a before
and after. Most rules come from Apple's HIG pages on writing, alerts, and
modality.

## Contents

- Voice
- Names
- Buttons and menu items
- Titles
- Empty states
- Errors
- Alerts
- Confirmations
- Undo
- Settings
- Fields and placeholders
- Permissions
- Notifications
- Progress
- Accessibility labels and hints
- Counts and plurals
- Words to cut

## Voice

Pick three words for the app's voice and keep them in `docs/GLOSSARY.md`
under `## Voice`, for example "calm, direct, brief". Tone changes with the
moment: plain and serious for errors, a little warmer for a finished goal.

- Talk to people as "you". Never "the user".
- Say "tap" and "swipe" on iPhone, never "click".
- No idioms or jokes that do not translate. Explain a technical term the
  first time, or drop it.
- Short. An iPhone screen at AX5 text shows a few words per line.

## Names

A good name fits the app's other words, sets the right expectation, and
works in every language and market (WWDC26-290).

- Name a feature by what it does for the person, not by the technology:
  "Enhance Dialogue", not "Isolate Vocals" or "Voice Separation".
- A toggle gets a verb phrase that answers "what" and "for whom".
- Avoid clever names that raise questions. A label must not sound like a
  judgment when its value is low or zero ("Spending Power: $0").
- Where trust matters (money, health, privacy), use the industry word
  ("Balance", not "Current Funds").
- Reuse words already in the app. A new name for an old idea is a bug.
- Test each name in sentences: "Turn on Enhance Dialogue", "Search for
  it in Recent". If the sentence sounds odd, the name is wrong.

To find a name: write who it is for, then three lists of words, what the
feature makes people think, feel, and do. Group them into themes, cut what
fails the rules above, and try the rest in sentences.

## Buttons and menu items

Start with a verb. Name the object when the verb alone is unclear.

| Before | After |
| --- | --- |
| OK | Save |
| Let's go! | Create Project |
| New | New Task |
| Submit | Send |
| Tap here to learn more | Learn About Smart Lists |

- Title case on buttons, menu items, and tab names.
- A menu item that asks for more input before it acts ends in an ellipsis
  ("Rename…"). Buttons and items that act at once have none.
- Multi-step flows start with "Get Started" or "Continue", move with
  "Continue", and end with "Done". Keep the same words in every flow.
- A sheet's confirm button names the action: "Add", "Save", "Send". Its
  other button is "Cancel".

## Titles

Screen titles name the content, not the app. Sheet titles name the task.

| Before | After |
| --- | --- |
| Taskly | Today |
| Edit | Rename Project |
| Item Details | Call Mom |

## Empty states

Say what the screen is for and give the first action as a button.

| Before | After |
| --- | --- |
| Nothing here. | No Tasks. Tasks you add appear here. [Add Task] |
| Your inbox is empty! 🎉 | All Done. New tasks land here first. |

Keep critical information out of empty states. They disappear.

## Errors

Say what happened and how to fix it, next to the problem, without blame.

| Before | After |
| --- | --- |
| Oops! Something went wrong. | Unable to save the task. Your iPhone is out of storage. |
| Invalid name. | Use letters and numbers only. |
| Password too short. | Choose a password with at least 8 characters. |
| Error 401 | Your session ended. Sign in again. |
| We're having trouble loading this. | Unable to load tasks. |

Say what to do, not what is forbidden: "Use only letters for your name",
not "Numbers are not allowed".

When the same error keeps happening to many people, change the design, not
the message.

## Alerts

- A title that is a full sentence uses sentence case and ends with a
  period. A fragment uses title case and no period: "Unable to Export".
  A question uses title case: "Delete 3 Tasks?"
- At most two lines. Never "Error", "Warning", or an error code as the title.
- The message never explains the buttons. The buttons name the action.

## Confirmations

Ask only for rare actions that cannot be undone. The title is a question
with the verb. The button repeats the verb.

| Before | After |
| --- | --- |
| Are you sure? [Yes] [No] | Delete 3 Tasks? [Delete] [Cancel] |
| Warning! This cannot be undone. [OK] | Delete All Data? You can't undo this action. [Delete All Data] [Cancel] |

## Undo

Name every undoable action, so the undo prompt reads "Undo Complete Task",
not "Undo". A toast says what happened in a few words, with one button,
"Undo".

```swift
undoManager?.setActionName("Complete Task")
```

| Before | After |
| --- | --- |
| Item has been successfully deleted | Deleted "Call mom" [Undo] |

## Settings

Label the setting by what it does. Describe the on state only; people
infer the off state. Link to a setting instead of describing where it is.

| Before | After |
| --- | --- |
| Enable notifications for tasks that are due if the app is not open | Notify me when a task is due |
| Sync | Keep tasks on all my devices |

## Fields and placeholders

Every field has a visible label. The placeholder shows an example or the
format, never the only label. In a `Form`, the field's title is the
label; the `prompt:` is the example.

| Before | After |
| --- | --- |
| (placeholder only) Email | Label "Email", placeholder "name@example.com" |
| Enter date | Label "Due Date", placeholder "Tomorrow, Friday, Oct 30" |

## Permissions

Ask at the moment of first use, after the person taps the feature, never
at launch, unless the app cannot work at all without it. The purpose
string in `project.yml` (`INFOPLIST_KEY_NSCameraUsageDescription` and the
like) is one short, complete sentence in the active voice, in sentence
case, ending with a period. It says how and why.

| Before | After |
| --- | --- |
| This app needs access to improve your experience | Snap uses the camera to scan receipts. |
| Microphone access required | Recordings use the microphone to capture your voice. |

A screen shown before the system prompt explains the reason and has one
button, "Continue". No Cancel, no Allow: the system prompt is where people
decide.

The system prompt shows only once. After a denial, the feature explains
what it needs in place and offers one button, "Open Settings", which opens
the app's page in the Settings app.

## Notifications

A notification says what happened, in a short sentence, without the app's
name (the system shows it). It never says "open the app to see", never
repeats one already shown, and never advertises.

| Before | After |
| --- | --- |
| Taskly: You have a new reminder! Open the app to see it. | Call mom is due at 5:00 PM. |

## Progress

Say what is happening, with a count when there is one.

| Before | After |
| --- | --- |
| Loading... | Importing 12 photos... |
| Processing | Summarizing your notes... |
| Please wait | Exporting "Q3 Report"... |

## Accessibility labels and hints

A label names the control. A hint, when needed, says what happens.

- Label: a word or short phrase, capitalized, no period, without the
  control type. "Add Task", not "Add task button". It matches the words
  on screen, so Voice Control users can say what they see.
- Hint: only when the label does not make the result clear. Starts with
  a verb in the third person, leaves out the subject, ends with a period:
  "Adds a task to this list."
- Value: the current state, read after the label ("Done", "50%").

| Before | After |
| --- | --- |
| (label) plus | Add Task |
| (label) Button to add a new task | Add Task |
| (hint) Tap to delete | Deletes the task. You can undo this. |

## Counts and plurals

Use automatic grammar agreement so counts read right in every language.

```swift
Text("^[\(count) task](inflect: true) left")
```

## Words to cut

- "we", "our": unclear who that is. "Unable to sync", not "We couldn't sync".
- "Oops", "Uh-oh", "Whoops": sound insincere in an error.
- "Simply", "just", "easily": they blame people who find it hard.
- "Please": once in a while is fine, every message is noise.
- "Your", "my": "Favorites" already means yours.
- Code words: entity, record, payload, null, sync token, 404.
