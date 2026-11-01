---
name: design-kit
description: Custom design system for an iPhone SwiftUI app with its own parts, not Apple's, covering three token layers, type that scales with Dynamic Type, an icon set, every part in every state, custom screen chrome, a parts gallery, and checks. Use when the user wants the app to have its own look and feel, a brand, or custom buttons, rows, cards, and tab bars, when design-from-app has measured a reference app, or when the user asks for a design system or component library.
---

# Design kit

A native look comes from Apple's parts. A custom look comes from your own
parts: your row, your button, your checkbox, your icons. SwiftUI draws all
of them. A kit is those parts, the numbers behind them, and one screen
that shows every part in every state.

Most apps keep Apple's parts and only pick an accent color (`design-system`
skill). Build a kit when the parts themselves must change. To copy the
look of an existing app, call the Skill tool with `design-from-app` first:
it measures the app and then comes back here.

Everything lives in `App/DesignKit/`. Code for every step:
[parts.md](parts.md).

## 1. Write the spec

Write `design/KIT.md` from [kit-spec.md](kit-spec.md): three words for the
feel, the tokens, the type scale, the icon rules, the screen chrome, and
one section per part with its sizes and states. Agents build from this
page and review against it.

Check: every part the app's screens need has a section with its sizes and
its states.

## 2. Tokens in three layers

`DesignKit/Tokens.swift` (`tools/grid-lint.sh` skips it):

1. **KitPalette**: raw colors as hex, named by hue and step (`gray50`,
   `blue600`). Only this file reads it.
2. **Meaning**: `Ink.text`, `Ink.accent`, `Ink.selection`, `Ink.divider`,
   with a light and a dark value each, built with the template's
   `Color(light:dark:)`. Parts read only this layer.
3. **Scales**: `KitType` (type roles), `Metric` (sizes), `KitMotion`
   (named intents like `press` and `check`).

The `Kit` prefixes keep clear of the template's `Palette` and `Motion` in
`Theme.swift`, which stay for the accent picker and system screens.

A rebrand changes the palette. A dark mode fix changes the meaning layer.
Neither touches a part.

Check: `grep -rn 'KitPalette\.' App/ | grep -v Tokens.swift` finds nothing.

## 3. Type

Name styles by role (`title`, `body`, `label`, `section`, `meta`), never
by size. Every role scales with Dynamic Type: a measured size is the size
at the default text size, tied to the nearest text style with
`@ScaledMetric(relativeTo:)` (parts.md, Type). Use the system font unless
the brand needs its own. A bundled font goes in `App/Fonts/`, is listed
under `UIAppFonts` in the Info.plist through `project.yml`, and is used
with `.custom(_:size:relativeTo:)`.

Check: views set fonts only through `.kitType(...)`, and the AX5 snapshot
shows every role larger and nothing clipped.

## 4. Icons

Icons decide the feel more than color does. Views name a `KitIcon`, never
an SF Symbol or a file, so the whole set can change in one place.

- Start from SF Symbols at a fixed size and weight.
- For a set of your own, draw each icon as a SwiftUI `Shape` from its SVG
  path, or make custom symbols in the SF Symbols app.
- One size, one stroke weight, one corner style for the whole set.
- A selected tab or row may switch to the filled form.

Check: `grep -rn 'systemName:' App/ | grep -v DesignKit/` finds nothing.

## 5. Parts

One file per family in `DesignKit/Components/`: buttons, rows, cards,
fields, tab bar. Each part:

- Is a real control. Style a `Button` with a `ButtonStyle`, a `Toggle`
  with a `ToggleStyle`, a field with a modifier. Never a shape with a tap
  gesture: it loses VoiceOver, Voice Control, and the pressed state.
- Is at least 44 x 44 pt to tap, even when it draws smaller.
- Has every state: rest, pressed, selected, focused (fields), disabled,
  in light and dark. Pressed uses `configuration.isPressed`, disabled
  reads `isEnabled`.
- Takes a forced state for the gallery, so pressed shows up in a
  snapshot.
- Reads only meaning tokens, `KitType`, `Metric`, `KitMotion`, and
  `KitIcon`.
- Has an `.accessibilityIdentifier` where it is used, like every control.

Check: the part matches its section in `design/KIT.md` in every state.

## 6. Screen chrome

Keep the system tab bar and navigation bar when you can: they bring
Liquid Glass, the search tab, the shrinking tab bar, the back swipe, and
VoiceOver for free. Restyle what sits inside them (titles, symbols,
tint) first.

When the brand needs its own chrome:

- A custom header: hide the bar with `.toolbar(.hidden, for:
  .navigationBar)` and draw the header in `.safeAreaInset(edge: .top)`.
  Check that the edge swipe still goes back on pushed screens; if it does
  not, keep the system bar on those screens.
- A custom tab bar: keep `TabView(selection:)` so each tab keeps its
  state, hide the system bar inside each tab with `.toolbar(.hidden,
  for: .tabBar)`, and put the kit's bar in `.safeAreaInset(edge:
  .bottom)`. Each tab is a real button with the selected trait and an
  identifier `tab.<name>` (parts.md, Tab bar).
- Keep sheets, alerts, menus, context menus, the keyboard, and the share
  sheet native. People depend on them.

Check: on the snapshots the custom chrome clears the Dynamic Island and the
home indicator, the tab bar shows the selected tab, and on the Simulator a
pushed screen still goes back with an edge swipe.

## 7. Gallery

`DesignKit/KitGallery.swift` shows every part in every state, in light and
dark, the way a storybook does. The app shows it instead of its tabs when
launched with `-APP_KIT_GALLERY <family>` (`all`, `buttons`, `rows`). To
snapshot it:

1. In `<App>App.swift`: `if KitGallery.family != nil { KitGallery() }
   else { ContentView() }`.
2. In `UITests/SnapshotTests.swift`: add `var extra: [String] = []` to
   `Screen`, pass `extra: screen.extra` to `XCUIApplication.launched`, and
   add one screen per family, like
   `Screen(name: "kit-buttons", extra: ["-APP_KIT_GALLERY", "buttons"])`.
3. Run `tools/snap.sh`.

One family per screen, so each fits one iPhone screenshot. Review a new
part here before it goes into a screen.

Check: the `kit-*` snapshots show every part from `design/KIT.md`, and the
user has seen them.

## 8. Checks

```bash
tools/grid-lint.sh
grep -rnE 'Color\(hex|Color\(red|\.font\(\.system|systemName:' App/ | grep -vE 'DesignKit/|App/UI/Theme.swift'
```

Both come back clean. Then build, snapshot, and run the `layout-grid`
checks on the screens (`build-and-verify` skill).

Done when `design/KIT.md` covers every part, every part is a real control
with every state, the gallery snapshots show them all in light and dark,
and the checks above come back clean.
