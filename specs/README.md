# Specs

Build plans for small iPhone apps you can build today with BAIA. Each spec
is one app. Give it to your agent and it builds the app for you, from the
command line, in the iOS Simulator. Pick one and follow along.

Two of them come from real apps. The strength log was built end to end with
BAIA as Reps, my gym log, from the brief to a signed TestFlight build. Its brief and stories
are the ones the agent built from. The interval timer comes from Tabata, the
interval timer I use for my own workouts, cut down to what fits in version
one. The rest are the apps people ask for most: habits, focus, flashcards,
trips, plants, and mood. Each one teaches one part of iOS that the others
don't.

## Build one

Install BAIA, copy a spec into an empty folder, open your agent there, and
tell it:

```text
Build the app in strength-log.md with BAIA.
```

A link works too:
`https://github.com/daveebbelaar/baia/blob/main/specs/strength-log.md`.

The agent copies the spec's **Brief** into `docs/BRIEF.md` and its
**Stories** into `docs/STORIES.md`, keeps the rest as `docs/SPEC.md`, then
runs `new-ios-app` and `improve-loop`. Change the name, the colors, or the
scope first if you want. A spec is a starting point, not a contract.

Every app runs in the simulator with no Apple account. To put it on your own
iPhone, a free Apple account signs it for 7 days at a time. TestFlight needs
a paid Apple Developer Program membership; the `testflight` skill does the
upload.

## The specs

| Spec | What it does | Replaces | Teaches |
| --- | --- | --- | --- |
| [strength-log.md](strength-log.md) | Log sets with weight and reps, rest between sets, and watch your lifts go up | Strong, Hevy | SwiftData, a timer that survives the background, Swift Charts |
| [interval-timer.md](interval-timer.md) | Tabata, HIIT, and EMOM timer with spoken cues and your own exercise lists | Seconds Pro, SmartWOD | Clock math, spoken cues over music, alerts while locked |
| [habit-tracker.md](habit-tracker.md) | Check off daily habits, keep streaks, see today on the Home Screen | Streaks, Habitify | A WidgetKit extension and an App Group |
| [focus-timer.md](focus-timer.md) | Pomodoro sessions with a countdown on the Lock Screen and in the Dynamic Island | Forest, Be Focused | A Live Activity with ActivityKit |
| [flashcards.md](flashcards.md) | Decks of cards, studied on a spaced repetition schedule | Anki, Quizlet | A real algorithm (SM-2), unit tested in the Kit |
| [trip-splitter.md](trip-splitter.md) | Split shared costs on a trip and settle up with the fewest payments | Splitwise, Tricount | Money in cents, a settle-up algorithm, ShareLink |
| [plant-care.md](plant-care.md) | Plants with photos and watering schedules, with a reminder when one is due | Planta, Greg | PhotosPicker, local notifications on a schedule |
| [mood-journal.md](mood-journal.md) | A 10-second daily check-in, notes, and a 30-day trend | Daylio, How We Feel | Swift Charts, App Intents and Shortcuts |

Start with the strength log. It was built end to end with BAIA, so every
story in it is known to work, and you can compare your app with Reps. It
also covers what most of these apps need: SwiftData, a tab bar, logic in the
Kit with unit tests, a timer that stays right in the background, and a local
notification. If you want something smaller first, build the flashcards app.
It needs no permission and no extension.

## What a spec holds

Every spec has the same parts, in this order:

1. **Brief**: the `app-brief` format, filled in. The agent skips the
   interview.
2. **How it works**: the iOS APIs, the permission or entitlement each one
   needs, the main types, and the behaviors that matter.
3. **Stories**: the `user-stories` format, in milestones. Every acceptance
   line says how to check it: `[unit]`, `[ui]`, `[snap]`, or `[manual]`.
4. **Gotchas**: what goes wrong on iOS, so your agent gets it right the
   first time.
5. **Done when**: the check that the app is finished.

## Write your own

Copy a spec that's close to your idea and change it. Keep the five parts.
Keep version one small: two to four tabs, one data model with two to four
types, and 5 to 10 stories in the first milestone. Put logic in
`Packages/<App>Kit/`, where `swift test` checks it on the Mac in seconds.
