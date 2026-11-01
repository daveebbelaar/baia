<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/banner-dark.png">
  <source media="(prefers-color-scheme: light)" srcset="docs/assets/banner-light.png">
  <img alt="BAIA: Build Any iOS App" src="docs/assets/banner-light.png" width="860">
</picture>

### Describe an app. Have it on your iPhone tonight.

Agent skills that take a native iPhone app from idea to TestFlight.<br>
Swift and SwiftUI. Local data. Your agent drives Xcode and the simulator.

[![iOS 26+](https://img.shields.io/badge/iOS-26%2B-000000?style=flat-square&logo=apple&logoColor=white)](#requirements)
[![Swift 6.2](https://img.shields.io/badge/Swift-6.2-F05138?style=flat-square&logo=swift&logoColor=white)](#requirements)
[![24 skills](https://img.shields.io/badge/skills-24-5E5CE6?style=flat-square)](#skills)
[![Claude Code plugin](https://img.shields.io/badge/Claude_Code-plugin-D97757?style=flat-square&logo=claude&logoColor=white)](#install)
[![Codex plugin](https://img.shields.io/badge/Codex-plugin-10A37F?style=flat-square)](#install)
[![MIT license](https://img.shields.io/badge/license-MIT-F4C430?style=flat-square)](LICENSE)

**[Quick start](#quick-start) · [How it works](#how-it-works) · [The simulator](#how-your-agent-drives-the-simulator) · [Your phone](#from-the-simulator-to-your-phone) · [Skills](#skills) · [Specs](#specs) · [Install](#install)**

</div>

## Quick start

```bash
npx skills@latest add daveebbelaar/baia
```

Then ask your agent:

```text
Build me a strength training log for the gym as an iPhone app.
Write the user stories, build milestone 1, test it end to end, and get it on TestFlight.
```

Not sure where to start? Type `/baia`. It looks at your project and picks the next skill.

## How it works

<table>
<tr>
<td width="33%" valign="top">

**1. Plan**

Your agent writes a one-page brief and user stories with checkable acceptance lines, in milestones. Or it clones an app you like from its screenshots.

</td>
<td width="33%" valign="top">

**2. Build**

It scaffolds a SwiftUI app that builds and tests on the first run, then builds one story per commit. Before each commit it runs the tests and snapshots every screen in light and dark.

</td>
<td width="33%" valign="top">

**3. Ship**

It archives a signed build and uploads it to TestFlight. Open TestFlight on your iPhone and the app is there. When you want, it prepares the App Store listing too.

</td>
</tr>
</table>

Every app starts from the same template: an XcodeGen project (plain text, no
`.pbxproj` edits), a SwiftData database, a logic package with unit tests that
run on the Mac in seconds, XCUITest flows that tap through the real app,
snapshot tests, an Icon Composer icon, and scripts for every step:

```bash
tools/build.sh --run -APP_STORE memory -APP_SEED 1   # build, install, launch with sample data
tools/test.sh                                         # unit tests + end-to-end UI flows
tools/snap.sh                                         # every screen, light and dark, as PNGs
tools/release.sh                                      # signed archive, uploaded to TestFlight
```

## How your agent drives the simulator

The iOS Simulator is a Mac process, so an agent can do everything a person
does with it, without a person at the keyboard:

- **The Claude desktop app** has a built-in simulator panel. Claude builds the
  app, launches it, and you watch every tap live next to the chat. It drives
  the simulator directly: no screen recording or accessibility permission.
- **`xcrun simctl`** boots devices, installs and launches the app, opens deep
  links, sends push notifications, grants permissions, switches dark mode and
  text size, sets the status bar to 9:41, takes screenshots, and streams logs.
- **[AXe](https://github.com/cameroncooke/AXe)** taps and types by
  accessibility identifier from any agent's shell.
- **[MobileBuildMCP](https://github.com/getsentry/MobileBuildMCP)** (formerly
  XcodeBuildMCP) adds build, run, and debug tools over MCP for Claude Code and
  Codex.
- **XCUITest** turns every flow worth keeping into a test, so it stays fixed.

The [`drive-simulator`](skills/ship/drive-simulator/SKILL.md) skill picks the
right one, and every control in a BAIA app has an `accessibilityIdentifier`
so all of them can find it.

## From the simulator to your phone

| Where | What you need | Good for |
| --- | --- | --- |
| The simulator | A Mac with Xcode 26 | Building and testing, every day |
| Your iPhone, plugged in | A free Apple Account | A quick try. The install expires after 7 days |
| **TestFlight** | **Apple Developer Program, US$99 a year** | **Personal apps. No review, no listing, each build runs 90 days, updates install on their own** |
| The App Store | The same membership, a privacy policy, App Review | Apps other people find and install |

For an app only you use, TestFlight is all you need. The
[`testflight`](skills/ship/testflight/SKILL.md) skill covers the membership,
signing, the one-time App Store Connect record, the upload, and the tester
group. The [`app-store`](skills/ship/app-store/SKILL.md) skill takes it the
rest of the way: the review guideline check, privacy label and manifest, age
rating, screenshots from the simulator, the listing, and submission.

## Skills

<table>
<tr><th>Stage</th><th>Skill</th><th>What it does</th></tr>
<tr><td rowspan="3" valign="top"><b>Start</b></td><td nowrap><a href="skills/start/baia/SKILL.md"><samp>baia</samp></a></td><td>Router: finds where you are and calls the right skill</td></tr>
<tr><td nowrap><a href="skills/start/app-brief/SKILL.md"><samp>app-brief</samp></a></td><td>Turns an idea into a one-page brief</td></tr>
<tr><td nowrap><a href="skills/start/new-ios-app/SKILL.md"><samp>new-ios-app</samp></a></td><td>A working app from a template: XcodeGen, SwiftData, a logic package, UI and snapshot tests, an icon, build and release scripts, git</td></tr>
<tr><td rowspan="3" valign="top"><b>Plan</b></td><td nowrap><a href="skills/plan/research/SKILL.md"><samp>research</samp></a></td><td>Parallel researcher agents: market, users, features, design, iOS APIs</td></tr>
<tr><td nowrap><a href="skills/plan/clone/SKILL.md"><samp>clone</samp></a></td><td>Screenshots every screen of an app you like (iPhone Mirroring, App Store screenshots, or a web app), writes a screen index</td></tr>
<tr><td nowrap><a href="skills/plan/user-stories/SKILL.md"><samp>user-stories</samp></a></td><td>A backlog with checkable acceptance criteria, in milestones</td></tr>
<tr><td rowspan="4" valign="top"><b>Code</b></td><td nowrap><a href="skills/code/swift-swiftui/SKILL.md"><samp>swift-swiftui</samp></a></td><td>Swift 6 concurrency, state, SwiftData, navigation, XcodeGen, compiler errors</td></tr>
<tr><td nowrap><a href="skills/code/ios-integrations/SKILL.md"><samp>ios-integrations</samp></a></td><td>Notifications, widgets, Live Activities, App Intents and Shortcuts, HealthKit, haptics, background timers, audio, iCloud, StoreKit</td></tr>
<tr><td nowrap><a href="skills/code/performance/SKILL.md"><samp>performance</samp></a></td><td>Measure, then fix: launch time, hitches, hangs, memory, energy, Instruments from the command line</td></tr>
<tr><td nowrap><a href="skills/code/improve-architecture/SKILL.md"><samp>improve-architecture</samp></a></td><td>Finds hot spots as the app grows and refactors one step per commit, with behavior proven unchanged</td></tr>
<tr><td rowspan="7" valign="top"><b>Design</b></td><td nowrap><a href="skills/design/ux-design/SKILL.md"><samp>ux-design</samp></a></td><td>Names, flow, where each feature opens (push, sheet, full screen), words, and accessibility, before code</td></tr>
<tr><td nowrap><a href="skills/design/ios-design/SKILL.md"><samp>ios-design</samp></a></td><td>Liquid Glass, tab bars, navigation, sheets, lists, Dynamic Type, haptics, dark mode</td></tr>
<tr><td nowrap><a href="skills/design/design-system/SKILL.md"><samp>design-system</samp></a></td><td>Native look with an accent color people pick in Settings, then one set of tokens and one rules page</td></tr>
<tr><td nowrap><a href="skills/design/layout-grid/SKILL.md"><samp>layout-grid</samp></a></td><td>A 4 pt grid with a lint that fails on spacing off the grid</td></tr>
<tr><td nowrap><a href="skills/design/design-kit/SKILL.md"><samp>design-kit</samp></a></td><td>Your own parts, not Apple's: token layers, type, icons, every part in every state, and a parts gallery</td></tr>
<tr><td nowrap><a href="skills/design/design-from-app/SKILL.md"><samp>design-from-app</samp></a></td><td>Rebuilds the look of an app you like from its screenshots: measures sizes, type, and colors, then compares pixel by pixel</td></tr>
<tr><td nowrap><a href="skills/design/app-icon/SKILL.md"><samp>app-icon</samp></a></td><td>A Liquid Glass icon written as an Icon Composer file, checked in all six looks</td></tr>
<tr><td rowspan="7" valign="top"><b>Ship</b></td><td nowrap><a href="skills/ship/build-and-verify/SKILL.md"><samp>build-and-verify</samp></a></td><td>Build, test, snapshot every screen in light and dark, look at them</td></tr>
<tr><td nowrap><a href="skills/ship/drive-simulator/SKILL.md"><samp>drive-simulator</samp></a></td><td>The Claude simulator panel, simctl, AXe, and MobileBuildMCP: watch, tap, and set up the simulator</td></tr>
<tr><td nowrap><a href="skills/ship/test-ios-app/SKILL.md"><samp>test-ios-app</samp></a></td><td>Swift Testing in seconds, XCUITest flows end to end, snapshot checks, what to try on a phone</td></tr>
<tr><td nowrap><a href="skills/ship/debug-ios-app/SKILL.md"><samp>debug-ios-app</samp></a></td><td>Reproduce on command, then logs, crash reports, the app's data, device logs, and LLDB</td></tr>
<tr><td nowrap><a href="skills/ship/improve-loop/SKILL.md"><samp>improve-loop</samp></a></td><td>Works through the backlog one story per commit until a milestone is done</td></tr>
<tr><td nowrap><a href="skills/ship/testflight/SKILL.md"><samp>testflight</samp></a></td><td>Membership, signing, the App Store Connect record, upload, tester group: the app on your phone</td></tr>
<tr><td nowrap><a href="skills/ship/app-store/SKILL.md"><samp>app-store</samp></a></td><td>Review guidelines, privacy, age rating, screenshots, listing, submission, phased release</td></tr>
</table>

## Specs

Not sure what to build? [specs/](specs/) has build plans for small iPhone apps
anyone can follow along with: a strength log, an interval timer, a habit
tracker with a widget, a focus timer with a Live Activity, flashcards, a trip
splitter, plant care, and a mood journal. The strength log was built end to end
with BAIA, from the brief to a signed TestFlight build. Copy one into an empty folder and tell
your agent:

```text
Build the app in strength-log.md with BAIA.
```

## Install

Pick one route per agent. Two routes install every skill twice.

<details open>
<summary><b>Claude Code</b></summary>

```text
/plugin marketplace add daveebbelaar/baia
/plugin install baia@baia
```

</details>

<details>
<summary><b>Codex</b></summary>

```bash
codex plugin marketplace add daveebbelaar/baia
codex plugin add baia@baia
```

</details>

<details>
<summary><b>Any other agent</b> (Cursor, Gemini CLI, Copilot, and more)</summary>

Uses [skills.sh](https://skills.sh). Install all skills, or one with `--skill`.

```bash
npx skills@latest add daveebbelaar/baia -a <agent>
npx skills@latest add daveebbelaar/baia --skill=testflight
```

</details>

<details>
<summary><b>By hand</b></summary>

```bash
git clone https://github.com/daveebbelaar/baia.git
baia/scripts/link-skills.sh       # links every skill into ~/.claude/skills and ~/.agents/skills
```

</details>

## Requirements

- A Mac with macOS 26 or later
- Xcode 26 or later (the agent drives it; you rarely open it)
- [XcodeGen](https://github.com/yonaskolb/XcodeGen): `brew install xcodegen`
- An agent that supports skills: Claude Code, Codex, Cursor, Gemini CLI
- For TestFlight and the App Store: the [Apple Developer Program](https://developer.apple.com/programs/)
- For the live simulator panel: the Claude desktop app on macOS

## Credits

- BAIA is the iPhone sibling of [BAMA: Build Any Mac App](https://github.com/daveebbelaar/bama)
  and BAWA: Build Any Windows App. The idea and the "any" promise come from
  [REA: Reverse Engineer Anything](https://github.com/morluto/rea) by morluto.
- Skill format and writing rules follow Matt Pocock's
  [skills](https://github.com/mattpocock/skills) and his
  `writing-for-agents` skill.
- Works well with [SwiftUI Pro](https://github.com/twostraws/SwiftUI-Agent-Skill)
  by Paul Hudson and [SwiftUI Expert](https://github.com/AvdLee/SwiftUI-Agent-Skill)
  by Antoine van der Lee.

## License

[MIT](LICENSE)
