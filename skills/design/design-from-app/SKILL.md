---
name: design-from-app
description: Rebuild the look of an app the user likes as a native SwiftUI design kit for iPhone, by measuring its screenshots (sizes, spacing, type, colors, icons), building its parts, and comparing pixel by pixel until they match. Use when the user names an app whose look they want, shares iPhone screenshots of one, or says "make it look like X".
argument-hint: "<app name or screenshot paths>"
---

# Design from app

Look at an app, measure it, and rebuild its design system in SwiftUI. The
result is a design kit (`design-kit` skill) with the reference app's
numbers, and one reference screen that matches the screenshot.

Guessing gets close. Measuring gets it right. Two scripts do the
measuring, next to this skill. They run on the Mac and read any PNG:

- `scripts/measure.swift`: sizes, positions, text heights, and colors from
  a screenshot.
- `scripts/compare.swift`: a side-by-side, a diff, and the share of pixels
  that differ.

Run them with `swift "${CLAUDE_SKILL_DIR}/scripts/measure.swift" ...`.
All coordinates are points. Both scripts take `--scale`: 3 (the default)
for every current iPhone, 2 for the iPhone SE. An iPhone 17 Pro screenshot
is 1206 x 2622 px, which is 402 x 874 pt.

## 1. Get the screenshots

Ask the user for screenshots from their iPhone (AirDrop them to the Mac),
or take them with the `clone` skill. You need:

- Full-screen PNGs, straight from the phone, at Display Zoom "Default"
  and the default text size. Save them in `design/reference/`.
- One screen with the most parts on it (a list, a tab bar, a navigation
  bar), plus close-ups of sheets, menus, and dark mode if they matter.
- The screen size: `measure.swift info shot.png`.

Pick the simulator with the same size in points, so the rebuild's
snapshots match pixel for pixel:

| Points | Simulator (`SIM_DEVICE`) |
| --- | --- |
| 375 x 667 (at 2x) | iPhone SE (3rd generation) |
| 390 x 844 | iPhone 17e |
| 402 x 874 | iPhone 17 Pro or iPhone 17 |
| 420 x 912 | iPhone Air |
| 440 x 956 | iPhone 17 Pro Max |

Check: `info` prints a size from the table, and every screenshot uses the
same size and scale.

## 2. List the parts

Look at each screenshot and name every distinct part: navigation bar,
large title, tab bar, section header, list row, checkbox, date chip, icon
button, floating button, divider, sheet. Start `design/KIT.md` from the
`design-kit` skill's kit-spec.md with one section per part.

Check: every visible element on the main screenshot belongs to a part.

## 3. Measure

Fill `design/KIT.md` with numbers, not estimates. The recipes and the
traps are in [measuring.md](measuring.md). In short:

| To find | Command |
| --- | --- |
| Margins, columns | `hline shot.png <y in an empty area>` |
| Row positions and pitch | `rows shot.png <x0> <x1> [y0 y1]` |
| Left edges, gaps | `cols shot.png <y0> <y1> [x0 x1]` |
| Cards, pills, dividers | `vline` and `hline` through it, `--tolerance 4` |
| Text and icon colors | `ink shot.png x y w h` |
| Surface colors | `palette shot.png x y w h` |
| A close look | `crop shot.png x y w h out.png 4` |

Check: every token and every part size in `design/KIT.md` has a number
from a command.

## 4. Find the font and the icons

- Most iPhone apps use the system font (SF Pro), even many web-based
  ones. Start there. When the letters differ (a, g, t, digits), name the
  font and pick it or an open alternative with a license that allows
  bundling.
- Text sizes come from step 6: build, measure the same word in both
  images, scale. Then map each size to the nearest text style, so the kit
  still scales with Dynamic Type.
- Icons: note the size, stroke weight, corners, and whether selected tabs
  or rows switch to a filled form. Match with SF Symbols first; draw the
  ones that do not match as shapes (`design-kit` parts.md, Icons).

Check: `design/KIT.md` names the font, the text style behind each size,
the icon source, and the icon size and weight.

## 5. Build the kit and one screen

Call the Skill tool with `design-kit` and build the tokens, the parts,
the screen chrome, and the gallery from `design/KIT.md`. Then build the
main screenshot's screen from kit parts only, with the same data in
`SeedData.swift`. Add it to `UITests/SnapshotTests.swift` and snap on the
matching simulator:

```bash
SIM_DEVICE="iPhone 17 Pro" SNAP_SCREENS=<screen> tools/snap.sh
```

Check: `measure.swift info` gives the snapshot and the reference the same
size in pixels.

## 6. Compare until it matches

The status bar differs (the simulator shows 9:41), so compare the region
below it. Measure its height once with `rows` (62 pt in the example, an
iPhone 17 Pro).

```bash
c="${CLAUDE_SKILL_DIR}/scripts/compare.swift"
swift "$c" design/reference/main.png /tmp/<App>-shots/<screen>-light.png /tmp/<App>-compare 0 62 402 812
swift "$c" design/reference/main.png /tmp/<App>-shots/<screen>-light.png /tmp/<App>-compare-row 0 200 402 60
```

Open `side-by-side.png` and `diff.png` with the Read tool. Then measure
the same rows, edges, and words in both images, and fix the tokens, not
the views. Order: margins and left edges, text sizes, row heights,
colors, icons, then the bars.

Check: under 2% of pixels differ below the status bar, and every row and
left edge is within 1.5 pt of the reference.

## 7. Make it yours

Before the app ships to anyone else, replace what belongs to the other
company: its name, logo, illustrations, and any font or icon it owns.
Keep the structure, the spacing, and the feel. Write the replacements in
`design/KIT.md`.

Done when `design/KIT.md` has a measured number for every token and part,
the kit's gallery shows every part, the reference screen passes step 6,
and step 7 lists what was replaced.
