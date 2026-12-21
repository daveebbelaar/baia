<div align="center">

<img alt="BAIA · Build Any iOS App" src="docs/assets/banner-frost.png" width="860">

### Build iOS apps with Claude Code or Codex

BAIA includes 24 skills, a SwiftUI starter project and a working example you can run in Xcode.

[![iOS 26+](https://img.shields.io/badge/iOS-26%2B-000000?style=flat-square&logo=apple&logoColor=white)](#requirements)
[![Swift 6](https://img.shields.io/badge/Swift-6-F05138?style=flat-square&logo=swift&logoColor=white)](#requirements)
[![24 skills](https://img.shields.io/badge/skills-24-5E5CE6?style=flat-square)](#skills)
[![Claude Code plugin](https://img.shields.io/badge/Claude_Code-plugin-D97757?style=flat-square&logo=claude&logoColor=white)](#install)
[![Codex plugin](https://img.shields.io/badge/Codex-plugin-10A37F?style=flat-square)](#install)
[![MIT license](https://img.shields.io/badge/license-MIT-F4C430?style=flat-square)](LICENSE)

**[Quick start](#quick-start) | [How it works](#how-it-works) | [The simulator](#test-in-simulator) | [Your phone](#from-the-simulator-to-your-phone) | [Skills](#skills) | [Specs](#specs) | [Install](#install)**

</div>

## Quick start

[Follow the video in eight steps, from the first prompt to running Tabata on your iPhone.](QUICKSTART.md)

**Tabata** is an iPhone workout timer. You can set work and rest intervals, follow a kettlebell routine or create your own.

We’ll build the app in SwiftUI with Claude Code or Codex, then use [ElevenLabs](https://try.elevenlabs.io/datalumina) to add a voice coach that counts down and calls out the next exercise over your music.

<p align="center">
  <img src="docs/assets/tabata.png" width="216" alt="Tabata with the 19 minute 40 second kettlebell preset">
  <img src="docs/assets/swing.png" width="216" alt="The first swing interval with goblet squats up next">
  <img src="docs/assets/break.png" width="216" alt="Rest between the swing and the goblet squat">
</p>

On a Mac with [Xcode, an iPhone runtime and XcodeGen](#requirements), open a terminal in an empty folder.

```bash
git clone https://github.com/daveebbelaar/baia.git
./baia/examples/tabata/create.sh
cd Tabata
tools/sim.sh --open
tools/build.sh --run
```

Tap **Single kettlebell → Start Workout**. After five seconds of prep, do 40 seconds of swings. Rest for 20 seconds, then start goblet squats.

The example starts with the iPhone’s built-in voice. Choose a voice in [ElevenLabs](https://try.elevenlabs.io/datalumina) and [add the recordings](examples/tabata/README.md#choose-a-coach) to play them offline.

**Build your own app.** [Install one plugin](#install). Open a fresh folder in Claude Code or Codex and try this prompt.

```text
Use BAIA to build a SwiftUI interval timer.
Start with one exercise. Add pause and resume.
Run it in Simulator and test both buttons.
Stop before signing or uploading.
```

## How it works

1. **Plan.** Pick the first feature and write down how to test it.
2. **Build.** Create the SwiftUI project with XcodeGen. Run it in Simulator after each change.
3. **Test on your iPhone.** Install from Xcode or invite yourself to a private TestFlight beta.

## Test in Simulator

Xcode includes Simulator. In Claude Desktop, you can open it next to the chat. In Codex, run `tools/sim.sh --open`. On Xcode 27, select the iPhone listed in the terminal in Device Hub.

| Task | Command |
| --- | --- |
| Run the app | `tools/build.sh --run` |
| Run unit and UI tests | `tools/test.sh` |
| Save screenshots | `tools/snap.sh` |
| Archive locally | `tools/release.sh --archive` |

For Tabata, pause the timer mid-swing. Wait a few seconds and resume. Check that the time held while paused. Test music and headphones on an iPhone.

## From the simulator to your phone

| Where | What you need | Good for |
| --- | --- | --- |
| The simulator | A Mac with Xcode 26 or later and an iOS 26+ runtime | Building and testing, every day |
| Your iPhone, plugged in | A free Apple Account | A quick try. The install expires after 7 days |
| **TestFlight** | **Apple Developer Program, US$99 a year** | Private internal testing for up to 90 days per build. Automatic updates are optional. |
| The App Store | The same membership, a privacy policy, App Review | Apps other people find and install |

For a solo beta, choose **TestFlight Internal Only** and assign the build to a group containing just you. Check all other groups and automatic distribution first. The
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
with BAIA, from the brief to a build on TestFlight. Copy one into an empty folder and tell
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
baia/scripts/link-skills.sh
```

</details>

## Requirements

- A Mac with macOS 26 or later and Git configured for local commits
- [Xcode](https://developer.apple.com/xcode/system-requirements/) 26 or later with an iOS 26+ simulator runtime. Open Xcode once to finish setup. Tested with Xcode 27.3 and an iOS 26.5 iPhone 17 Pro simulator.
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
