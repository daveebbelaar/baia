---
name: ios-design
description: Design rules that make a SwiftUI app look and feel like a native iPhone app on iOS 26 and later, from Apple's eight design principles to Liquid Glass, tab bars, navigation, sheets, lists, toolbars, search, touch, type, color, and dark mode. Use when building or reviewing any screen, tab bar, toolbar, sheet, list, form, or settings screen, or when the user asks for a more native, Apple-like, or better designed app.
---

# iOS design

Apple already designed your app. Pick the right system parts, arrange them,
and stay out of their way. Use the system first. Add custom design only
where the system has nothing.

- The full checklist with sources: [design-rules.md](design-rules.md).
  Use it for reviews.
- Copyable SwiftUI code: [patterns.md](patterns.md).
- Tabs, navigation stacks, toolbars, search, and menus:
  [navigation.md](navigation.md).
- The Settings screen: [settings.md](settings.md).
- Apple's current text on one topic, when a rule here is not enough:
  `"${CLAUDE_SKILL_DIR}/scripts/hig.sh" <topic> --ios` (for example
  `tab-bars`, `sheets`). It prints the HIG page as plain text.
- App-wide tokens (colors, radii, motion): call the Skill tool with
  `design-system`.
- How a feature works and what it says (names, flow, modals, errors,
  accessibility): call the Skill tool with `ux-design`.
- Spacing, alignment, and the checks that catch misalignment: call the
  Skill tool with `layout-grid`.
- Parts of your own instead of Apple's: call the Skill tool with
  `design-kit`, or `design-from-app` to match an app the user names.

## Apple's eight principles

Use them as the review lens for every screen (HIG Design principles, 2026):

1. **Purpose**: each feature costs people time, attention, and trust. Cut what does not earn it.
2. **Agency**: people choose their path. Undo forgives mistakes. No forced tours.
3. **Responsibility**: ask for permissions at first use, keep data private, guard AI output.
4. **Familiarity**: things that look the same work the same. Standard parts, standard symbols.
5. **Flexibility**: every iPhone size, every text size, one hand or two. People can customize what they use daily.
6. **Simplicity**: simple is not minimal. Hierarchy comes from order, space, and contrast.
7. **Craft**: instant response, smooth scrolling, aligned edges, layouts that survive the smallest iPhone and the largest text.
8. **Delight**: the sum of the other seven, aimed at one feeling. Never decoration added at the end.

Every screen answers: Where am I? What can I do? Where can I go?

## Before you write views

Write these five under `## Design plan` in `docs/BRIEF.md`, or in
`docs/DESIGN.md` when the brief would pass one page:

1. **Archetype**: tab app, single-stack app, or one-screen utility. Most
   personal apps are a tab app with two to four tabs. An app with one
   main list and its details is a single `NavigationStack`, no tab bar.
2. **Information architecture**: the tabs, and what each pushes. At most
   three levels deep in one tab.
3. **Action map**: every action and where it lives (toolbar, swipe,
   context menu, row button), plus the one action people do most.
4. **Empty states**: what each screen shows before there is data.
5. **Feeling**: the one feeling the app aims for (calm, quick, confident).
   Motion, words, color, and haptics all reinforce it.

## Entry points first

An iPhone app is used in short visits, often from outside the app: a
widget, a Control Center control, a Shortcut, the Share sheet, a
notification. Design the shortest path to the most frequent action first.
A to-do app lives in its add sheet.

- The most frequent action is one tap from the first screen, in the top
  bar's trailing spot or the empty state's button.
- **Optimistic UI**: on Save, close the sheet and show the result at once.
  Save in the background. Offer Undo, not a spinner.
- Widgets, controls, App Intents, and the Share extension: call the Skill
  tool with `ios-integrations`.

## Layout

- `TabView` with the `Tab` API for top-level places. Each tab holds its
  own `NavigationStack`. Search gets its own tab (`Tab(role: .search)`).
  Rules and code: [navigation.md](navigation.md).
- Push (`NavigationLink`, `.navigationDestination`) to drill into an item.
  A sheet for a short task that finishes or cancels.
- Content runs edge to edge under the bars. Controls and text stay inside
  the safe area. Only backgrounds use `.ignoresSafeArea()`.
- Nothing you can tap sits in the home indicator area. Use
  `.safeAreaInset(edge: .bottom)` for a bar of your own.
- Spacing from `Space` in `App/UI/Grid.swift`, on a 4 pt grid: 16 pt
  screen margins (`Space.margin`, the same as a system `List`), 8 pt
  between related controls, 20 to 24 pt between groups.
- Every screen works from the iPhone SE (375 x 667 pt) to the Pro Max
  (440 x 956 pt). The template is portrait only.
- Progressive disclosure: an empty screen shows one
  `ContentUnavailableView` with the first action. Filters appear once
  there is content.

## SDK and accessibility check

Read the deployment target from `project.yml` and run `xcodebuild -version` and
`xcrun --sdk iphoneos --show-sdk-version`. Check [Apple’s current adoption guide](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass)
and the [HIG](https://developer.apple.com/design/human-interface-guidelines/) before a redesign.
Use the latest installed stable SDK. Guard newer APIs with availability checks.
Run both the minimum supported runtime and the latest available one. Report missing runtimes.

On a timer, keep the digits and exercise on a plain surface. Give Start the prominent
system glass style. Keep Reset secondary, with a spoken label and a separate hit target.
Check VoiceOver order, text and contrast with Reduce Transparency, Reduce Motion and
Increase Contrast. Read the exercise and phase without color. Avoid announcing every tick.
Test with a long exercise name, the largest text size and the smallest supported screen.

## Liquid Glass

- Glass is the navigation and control layer: the tab bar, navigation
  bars, toolbars, sheets, and floating buttons. Content (rows, cards,
  documents) gets none.
- Standard components get glass on their own. Delete custom backgrounds
  behind bars and sheets: no `.toolbarBackground`, no
  `.presentationBackground` unless the brief needs it.
- `.glassEffect()` only on a custom floating control. Never glass on glass.
  Group neighboring custom glass in `GlassEffectContainer`.
- Tint glass only to carry meaning. Interactive glass (`.interactive()`)
  only on controls.
- Long reading screens let the tab bar shrink on scroll:
  `.tabBarMinimizeBehavior(.onScrollDown)`.

## Bars and toolbars

- The navigation bar shows the screen's title. Large title on a tab's
  root screen, inline title on pushed screens and sheets.
- Top bar trailing: the screen's main action (Add, Edit). Top bar leading
  in a sheet: Cancel. Few items, monochrome SF Symbols, each with a title
  (`Button("Add Item", systemImage: "plus")`) so VoiceOver reads it.
- `ToolbarSpacer(.fixed)` splits groups with different jobs. At most one
  prominent action per screen, only for a completing action like Save or
  Send.
- Extra actions go in a `Menu` with the `ellipsis` symbol. The main
  actions never hide in it.
- Full rules and the bottom toolbar: [navigation.md](navigation.md).

## Sheets and covers

- A sheet for one short task: a few fields, Cancel and Save. Detents fit
  the content: `.medium` for a few fields, `.large` for a form. Add
  `.presentationDragIndicator(.visible)` when it resizes.
- A partial sheet floats inset on glass in iOS 26. At full height it
  becomes opaque. Keep the system background.
- `.fullScreenCover` only for an immersive task: a camera, a player, a
  multi-step flow that needs all the attention.
- One modal at a time. A sheet never opens a sheet.
- The keyboard shows only where typing is the screen's one job: an add
  sheet focuses its field on appear. Other screens open with no focus.

## Touch first

- Hit targets are at least 44 x 44 pt (`Space.hitTarget`). A small icon
  gets `.frame(minWidth: Space.hitTarget, minHeight: Space.hitTarget)`
  and `.contentShape(.rect)`.
- Swipe actions on list rows: trailing for Delete, leading for a toggle
  (Done, Pin). The first trailing action runs on a full swipe.
- `.contextMenu` on every item people can act on. It holds the same
  actions as the swipe and the toolbar, never the only copy of one.
- `.refreshable` only for content that changes outside the app.
- Haptics with `.sensoryFeedback`, tied to a state change: `.success` when
  a task completes, `.selection` when a picker value changes. Few and
  meaningful.
- The main actions sit in reach of the thumb: the bottom half, or the top
  bar's trailing spot for a single action.

## Color, type, dark mode

- Text is `.primary`, `.secondary`, `.tertiary`. System backgrounds
  (`Color(.systemBackground)`, `Color(.systemGroupedBackground)`). No fixed
  white, black, or gray.
- One accent color, from `Palette` in `App/UI/Theme.swift`. Status color
  always comes with an icon or a word.
- iOS text styles: Body is 17 pt, nothing under 11 pt. Always a text style
  (`.body`, `.headline`), never `.system(size:)`, so Dynamic Type scales it.
  Full table: design-rules.md rule 30.
- Every screen works at the largest accessibility text size (AX5): text
  wraps, rows grow, and an `HStack` that runs out of room becomes a
  `VStack` (patterns.md, "Layout that follows the text size").
- Dark mode is its own palette with more distance between tones. Check
  both in every snapshot.
- Accent-colored text uses `Palette.accentText`. Text and symbols on an
  accent fill use `Palette.onAccent`, never a fixed white.
- `Label` for icon and text, SF Symbols for every icon.

## Interaction

- Relaunch brings back the tab and the navigation path (`@SceneStorage`).
- Undo for every destructive or bulk action: a toast with Undo in place,
  registered on `@Environment(\.undoManager)` (patterns.md, "Undo toast
  with SwiftData").
- A destructive action people did not just choose asks first with a
  `.confirmationDialog`. A delete people chose with a swipe acts at once
  and offers Undo.
- Ask for a permission at the moment of first use, never at launch.
- Respect Reduce Motion and Reduce Transparency. Label icon-only buttons.
- Every control has an `.accessibilityIdentifier("<screen>.<control>")`.
  UI tests and agents find controls by it.

## When to customize

Custom chrome is fine when it makes the app clearly better at its one job,
like a quick-entry bar or a calendar grid. Write why in a code comment, and
match the system: concentric radii, system fonts, system spacing.

## Review set

Run `tools/snap.sh`. It writes `/tmp/<App>-shots/<screen>-light.png` and
`-dark.png` for every screen listed in `UITests/SnapshotTests.swift`. Add
a screen there for each tab, pushed detail, sheet at each detent, empty
state, and the keyboard up on each form. Then check by hand:

- Pick the smallest supported iPhone available in `xcrun simctl list devices available`.
  Example: `SIM_DEVICE="iPhone 17e" SNAP_DIR=/tmp/<App>-shots-small tools/snap.sh`.
- The largest text: `xcrun simctl ui "$(tools/sim.sh --udid)"
  content_size accessibility-extra-extra-extra-large`, then
  `SNAP_DIR=/tmp/<App>-shots-ax5 tools/snap.sh`, then restore the previous
  size. Record it before changing the simulator.

Open the PNGs with the Read tool. Look for clipped or truncated text,
controls under the home indicator, content hidden behind bars at rest,
custom backgrounds behind glass, and empty bands under short sheets.

Done when every rule in [design-rules.md](design-rules.md) holds on the
light and dark snapshots of every screen, on the smallest iPhone, and at
AX5 text, or has a code comment saying why not.
