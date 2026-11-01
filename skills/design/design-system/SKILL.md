---
name: design-system
description: Accent color and design system for an iPhone app, from the app's accent and the accent picker in Settings to Swift tokens in App/UI/Theme.swift plus a design/DESIGN-SYSTEM.md that says which token to use when. Use when the user wants a brand or accent color, wants people to pick a color, when an app has more than a few screens, when screens drift apart or animations feel inconsistent, or when the user asks for themes, a style guide, or design tokens.
---

# Design system

A design system is a short list of **tokens** in code and one page that
says which token to use when. Every screen uses tokens, never raw values.
Then a change in one place changes the whole app, and an agent can review a
screen against one page.

Start from `ios-design`. Tokens cover only what the system does not:
the accent, custom surfaces, radii, motion, toasts, and custom controls.

The app keeps Apple's look. Only the accent color changes. For parts of
your own (custom buttons, rows, cards, icons), call the Skill tool with
`design-kit`. To copy the look of an app the user names, call it with
`design-from-app`.

The template already has the base in `App/UI/`:

- `Theme.swift`: the accent colors (`Theme.all`), the saved choice
  (`ThemeStore`), the tokens `Palette.accent`, `Palette.accentText`,
  `Palette.onAccent`, the radii (`Radius.sm`, `.md`, `.lg`), the motion
  (`Motion.quick`, `.standard`), and `.themed()`, which tints the whole
  app from the root view.
- `SettingsView.swift`: the Settings tab, where people pick the accent.
  Light and dark mode follow the iPhone. Apple advises against an
  app-specific mode setting; add a System/Light/Dark picker only when the
  owner asks for one, with System as the default. [HIG Dark Mode]
- `Grid.swift`: spacing (see the `layout-grid` skill).

## 1. Pick the accent

Read `## Look` in `docs/BRIEF.md`. With no color named, keep `system`: it
uses the app's default accent, system blue.

For a brand color, add a `Theme` at the top of `Theme.all` with three
shades: `light` (accent text in dark mode), `base` (fills and tint), and
`deep` (accent text in light mode). Set `darkText: true` when white text
on `base` is hard to read (yellow, mint, cyan). Set
`ThemeStore.defaultID` to its id. Keep the picker in Settings unless the
brief says the brand color is fixed.

Use brand color sparingly: the app icon, an empty state, one hero element
in the content, the tint of controls. Keep it off large backgrounds.
[HIG Branding]

To compare colors, run the app with another accent and take a screenshot,
for two or three candidates, in both modes:

```bash
tools/build.sh --run -APP_STORE memory -APP_SEED 1 -APP_ACCENT mint -APP_APPEARANCE dark
xcrun simctl io "$(tools/sim.sh --udid)" screenshot /tmp/<App>-accent-mint-dark.png
```

Show the user the PNGs.

Check: `ThemeStore.defaultID` names the chosen theme, and `tools/snap.sh`
shows the accent on buttons, toggles, tab bar selection, and links in
light and dark mode.

## 2. Collect

New app with no views yet? Skip this step: write the tokens with the
defaults below before the first view.

Existing app: read every view. List each raw value you find: hex colors,
opacities, corner radii, paddings, frame sizes, animation durations and
curves, custom button styles. Group them. Most apps have 3 to 5 of each
where 1 or 2 are meant.

## 3. Write the tokens

Accent, radius, and motion values live in `Theme.swift`. Spacing lives in
`Grid.swift`. Other groups get one file each in `App/UI/`. Add each token
when the app first needs it:

| File | Holds |
| --- | --- |
| `Theme.swift` | the accents, `ThemeStore`, `.themed()`, `Palette` (`accent`, `onAccent` for text and symbols on accent fills, `accentText` for accent-colored text), `Radius` (`sm 8` chips and small controls, `md 12` cards and tiles, `lg 20` sheets of your own and big cards), `Motion` (`quick` for presses and small flips, `standard` for moves; add `appear`, `dismiss`, `select`, `numberRoll`, `listChange`, and loops like `pulse` that stop under Reduce Motion) |
| `Grid.swift` | the spacing scale (`Space`), `Space.margin`, `Space.hitTarget` |
| `Surfaces.swift` | `card`, `cardPressed`, `hairline`, one warning color |
| `Layout.swift` | `readableWidth` (the longest comfortable line on a Pro Max), fixed sizes like `avatar`, custom sheet detent heights |
| `Components.swift` | control styles: a pressable card, chips, a toast |
| `Haptics.swift` | one `SensoryFeedback` per meaning (`completed`, `failed`, `changed`), so every screen says "done" the same way |

Surfaces adapt to light and dark. Views read the accent through `.tint` or
`Palette`, so a new choice in Settings redraws the whole app.

## 4. Write design/DESIGN-SYSTEM.md

One section per file above. Each section says which token to use when, and
the rules that go with it. Keep it under 100 lines. Rules that transfer to
most apps:

- Never hard-code a hex accent. Use `.tint` or `Palette.accent`.
- Every custom color has four values: light, dark, and a stronger one of
  each for Increase Contrast. Extend `Color(light:dark:)` in `Theme.swift`
  to read `traits.accessibilityContrast`. [HIG Color]
- Never redefine or copy a semantic color (`.separator` as text, a label
  color as a fill). Their values change per release.
- A custom surface starts from a system background
  (`Color(.secondarySystemGroupedBackground)` on a grouped screen), so it
  sits right next to a `List` or `Form`.
- A custom font only for headings. Body and captions stay in the system
  font. Every custom font scales with Dynamic Type
  (`.custom(_:size:relativeTo:)`) and has a bold weight for the Bold Text
  setting.
- Accent-colored text uses `Palette.accentText`. Text on an accent fill
  uses `Palette.onAccent`, never a fixed white.
- Style controls with `ButtonStyle` and `ToggleStyle`. Never rebuild a
  control from shapes with a tap gesture: it loses VoiceOver, Voice
  Control, and the pressed state.
- Inner corners are concentric: inner radius = outer radius - inset.
- Every animation goes through `Motion`, so Reduce Motion and any
  per-feature "Full, Fast, Off" setting apply everywhere.
- Search results do not animate. Speed wins.
- Units ("KB/s", "%") never animate. Only the number does
  (`.contentTransition(.numericText())`).
- Never animate a view's first layout. Toasts and overlays wait one frame,
  then animate opacity, scale, and a few points of travel.
- Leave room around glass for its shadow (about 3 times the shadow radius).
- One prominent button per screen or card.

## 5. Migrate

Replace raw values screen by screen, one commit per screen. After each,
build and snapshot (`build-and-verify` skill). The screen looks the same or
better, never worse.

## 6. Point agents at it

Add one line to the app's `CLAUDE.md` (create the file if it is missing):
"Design rules: `design/DESIGN-SYSTEM.md`. Use its tokens; never raw colors,
radii, or durations."

Done when this finds no hits outside `App/UI/Theme.swift`:

```bash
grep -rnE 'cornerRadius: [0-9]{1,2}\b|duration: [0-9]|\.spring\(response|\.snappy\b|\.easeInOut|\.easeOut\(|Color\(hex:|Color\(red:' App/ \
  | grep -v 'App/UI/Theme.swift'
```

(hex strings in data and comments are fine), and DESIGN-SYSTEM.md has a
section for every token file.
