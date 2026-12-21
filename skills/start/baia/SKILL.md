---
name: baia
description: Build any iOS app. Start here to pick the next skill for a native iPhone app.
disable-model-invocation: true
---

# Build any iOS app

Find where the user is on the path below, then call the Skill tool with the
skill for that step. One skill per call.

```text
idea -> research -> clone (optional) -> app-brief -> user-stories -> new-ios-app
     -> ios-design + design-system + app-icon -> improve-loop (ux, code, design, verify, commit) -> repeat
     -> testflight (your phone) -> app-store (everyone)
```

Pick the app's name first (app-brief, step 1) and create
`<parent>/<AppName>/docs/` before research, so every skill writes into the
same folder. Design comes right after the scaffold: tokens from the first
screen, and the real icon on the simulator's Home Screen.

## What you need

| To | You need |
| --- | --- |
| Build and run in the simulator | A Mac with Xcode 26 or later, `brew install xcodegen` |
| Run on your own iPhone for 7 days at a time | A free Apple Account signed in to Xcode |
| TestFlight on your iPhone, up to 90 days per build | The Apple Developer Program, US$99 a year |
| The App Store | The same membership, plus a privacy policy URL and an App Review pass |

For a solo beta, check that only the owner receives the internal build. Ask before uploading.
Use the installed SDK for the build and check availability against the deployment target.
For a workout coach, see the [audio recipe](../../code/ios-integrations/coach.md).

## Plan

| The user has | Skill |
| --- | --- |
| A vague idea, or asks "what should I build" | `research`, then `app-brief` |
| An app they want to replace or rebuild | `clone` |
| A brief or a screen index, no backlog | `user-stories` |
| A spec from BAIA's `specs/` folder | `app-brief` (it copies the spec) |

## Build

| The user wants to | Skill |
| --- | --- |
| Start a new project | `new-ios-app` |
| Write or fix Swift and SwiftUI code | `swift-swiftui` |
| Hook into iOS: notifications, widgets, Live Activities, HealthKit, Shortcuts | `ios-integrations` |
| Make it fast: launch time, hitches, memory, battery | `performance` |
| Refactor, clean up, or check the code as it grows | `improve-architecture` |

## Design

| The user wants to | Skill |
| --- | --- |
| Decide how a feature works and what it says: names, flow, sheets, accessibility | `ux-design` |
| Make it look and feel like an iPhone app | `ios-design` |
| An accent or brand color, tokens | `design-system` |
| Their own parts and feel, not Apple's: buttons, cards, tab bar | `design-kit` |
| The look of an app they name, or screenshots of one | `design-from-app` |
| Fix spacing and alignment | `layout-grid` |
| An app icon | `app-icon` |

## Ship

| The user wants to | Skill |
| --- | --- |
| Build it and look at every screen | `build-and-verify` |
| Watch the app, tap through it, or let an agent drive the simulator | `drive-simulator` |
| Tests: unit, UI flows, end to end | `test-ios-app` |
| A crash, a hang, wrong data, or "it works in the simulator but not on my phone" | `debug-ios-app` |
| Work through the backlog on its own | `improve-loop` |
| The app on their own iPhone | `testflight` |
| The app on the App Store | `app-store` |

## Done when

You named the step, called its skill, and told the user which skill comes
after it.
