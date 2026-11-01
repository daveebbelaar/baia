---
name: layout-grid
description: Grid and alignment rules for an iPhone SwiftUI app, with checks that catch misalignment (a lint for off-grid numbers, edge measurements on the snapshots, and an optional grid overlay). Use when building or reviewing a custom screen, card, row, form, or sheet, after every build that touched layout, or when the user says something looks misaligned, crooked, cramped, or unevenly spaced.
---

# Layout grid

Agents guess numbers. A guessed `.padding(13)` looks almost right and
makes the whole app feel slightly off. This skill replaces guessing with
one scale and checks that fail when something is off.

The template has the scale in `App/UI/Grid.swift` and the lint in
`tools/grid-lint.sh`. For an app made before this skill, copy both from
the `new-ios-app` skill's template.

## The rules

1. Every padding, spacing, and size comes from `Space`: `xs 4`, `sm 8`,
   `md 12`, `lg 16`, `xl 20`, `xxl 24`, `section 32`. Raw numbers are
   0, 1, 2, or a multiple of 4.
2. Screens have a 16 pt side margin (`Space.margin`, the same inset as a
   system `List`). Cards pad 16 (`Space.lg`). Related controls sit 8
   apart, groups 20 to 24, sections 32.
3. Each column has one leading edge. Titles, text, cards, and buttons in a
   column start on the same x, and custom content lines up with the
   system list on the same screen. Indent on purpose, by a step of the
   scale.
4. Let containers do the aligning:
   - Labels with controls: `Form` with `Section`s.
   - Rows and columns of values: `Grid` and `GridRow`.
   - A label with a value: `LabeledContent`.
   - Text of different sizes in one row: `HStack(alignment: .firstTextBaseline)`.
   - Numbers in a column: `.monospacedDigit()`, trailing aligned.
   - An icon with text: `Label`.
5. Every tap target is at least 44 x 44 pt (`Space.hitTarget`). Controls
   take their height from their content and padding, never from a fixed
   height below 44.
6. Respect the safe area. Use `.safeAreaInset` or `.safeAreaPadding` for
   bars of your own. Never a fixed top or bottom padding that guesses the
   height of the Dynamic Island or the home indicator.
7. No fixed screen widths (375, 402). Use `maxWidth: .infinity`, and cap
   long text at a readable width on the largest iPhones.
8. Nested corners are concentric: inner radius = outer radius - padding.
9. `.offset` and `.position` move a view after layout, so nothing lines up
   with it. Use them only for motion and drag previews, with
   `// grid: ok <why>` on the line.
10. Text wraps. At AX5 text nothing clips, and a row that runs out of room
    stacks (ios-design patterns.md, "Layout that follows the text size").

## Check 1: lint the code

Run it after every build that touched views:

```bash
tools/grid-lint.sh
# App/TaskRow.swift:14: off grid (10): .padding(.horizontal, 10)
# FAIL grid-lint: 1 lines off the grid
```

Fix each line with a `Space` token. The token files (`Theme.swift`,
`Grid.swift`, a design kit's `Tokens.swift`) are skipped.

## Check 2: measure the snapshots

Run `tools/snap.sh` and open the PNGs in `/tmp/<App>-shots/` with the
Read tool. Look at each custom screen for:

- Edges: text, cards, and buttons in one column start on one x.
- Margins: content starts 16 pt from the screen edge, like the list rows
  on other screens.
- Rhythm: gaps between groups are equal, and larger than gaps inside a
  group.
- Clipping: nothing cut off at the trailing edge, under the tab bar at
  rest, or in the home indicator area.

When an edge looks off, measure it. The `design-from-app` skill's
`measure.swift` reads a PNG in points (`--scale 3` for most iPhones,
`--scale 2` for the iPhone SE):

```bash
m="${CLAUDE_SKILL_DIR}/../design-from-app/scripts/measure.swift"
swift "$m" cols /tmp/<App>-shots/today-light.png 180 200 --scale 3 --tolerance 30
# background #F2F2F7
# 16..120  size 104        <- the title starts at 16 pt
swift "$m" rows /tmp/<App>-shots/today-light.png 16 380 --scale 3 --tolerance 30
```

`cols` lists where content starts across a band of rows; `rows` lists the
vertical bands, so gaps can be read off. Every left edge is 16 pt or 16
plus a step of the scale, and every gap is a multiple of 4.

Check the smallest iPhone too: `SIM_DEVICE="iPhone SE (3rd generation)"
SNAP_DIR=/tmp/<App>-shots-se tools/snap.sh`.

## Check 3: look at the grid (optional)

When a check fails and the cause is not clear, draw the grid over the
app. The template does not ship this; add it to `App/UI/Grid.swift` when
you need it:

```swift
/// Draws the 8 pt grid and the screen margins over the app.
///   tools/build.sh --run -APP_STORE memory -APP_SEED 1 -APP_GRID 1
struct GridOverlay: View {
    static let enabled = UserDefaults.standard.bool(forKey: "APP_GRID")

    var body: some View {
        Canvas { context, size in
            var grid = Path()
            for x in stride(from: 0, through: size.width, by: 8) {
                grid.addRect(CGRect(x: x, y: 0, width: 0.5, height: size.height))
            }
            for y in stride(from: 0, through: size.height, by: 8) {
                grid.addRect(CGRect(x: 0, y: y, width: size.width, height: 0.5))
            }
            context.fill(grid, with: .color(.cyan.opacity(0.15)))
            let margins = Path(CGRect(x: Space.margin, y: 0,
                                      width: size.width - 2 * Space.margin, height: size.height))
            context.stroke(margins, with: .color(.pink.opacity(0.7)), lineWidth: 1)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
```

In `<App>App.swift`, on the root view:
`.overlay { if GridOverlay.enabled { GridOverlay() } }`. The overlay
starts at the top of the safe area, like the content. Run the app with
`-APP_GRID 1` and take a screenshot:

```bash
tools/build.sh --run -APP_STORE memory -APP_SEED 1 -APP_GRID 1
xcrun simctl io "$(tools/sim.sh --udid)" screenshot /tmp/<App>-grid.png
```

Open it with the Read tool. Content edges sit on the pink margin lines,
and gaps span whole grid cells or half cells.

## Fix a failure

| What you see | Usual cause | Fix |
| --- | --- | --- |
| a view starts 23 pt in | a raw padding on one child | remove it, use the stack's `Space` padding |
| 2 leading edges in one column | a centered stack, or one child with extra padding | `alignment: .leading` on the stack |
| a 10 pt gap | `spacing: 10`, or a `Spacer(minLength:)` | a `Space` token |
| content touches the screen edge | a missing margin, or a fixed width wider than the screen | `.padding(.horizontal, Space.margin)`, `maxWidth` instead of `width` |
| overlap | `.offset`, `.position`, or a fixed height | remove it, let the stack size the view |
| text cut off at AX5 | `.lineLimit(1)` or a fixed height | let it wrap, stack the row at accessibility sizes |
| a button hard to hit | a small icon with no frame | `.frame(minWidth: Space.hitTarget, minHeight: Space.hitTarget)` and `.contentShape(.rect)` |

Done when `tools/grid-lint.sh` passes, and the snapshots of every screen
you touched (default iPhone, iPhone SE, and AX5 text) show one leading edge
per column, 16 pt margins, gaps on the 4 pt grid, and nothing clipped.
