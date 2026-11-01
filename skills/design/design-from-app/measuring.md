# Measuring a screenshot

Recipes for step 3 and the traps to expect. All commands take points and
`--scale 3` by default (`--scale 2` for an iPhone SE capture).

## Contents

- Recipes
- Text sizes
- Traps
- A measured example

## Recipes

**Margins and columns.** Run `hline` through an empty band of a row or a
card. Each run of one color is a margin, a card, or a gap:

```text
swift measure.swift hline shot.png 300 --tolerance 3
0..15.6667  (16 pt)  #F2F2F7     <- screen margin
16..385.667  (370 pt)  #FFFFFF  <- card
386..401.667  (16 pt)  #F2F2F7  <- screen margin
```

**Row pitch.** `rows` over a narrow column of icons and labels lists
every row's content band. The distance between band centers is the row
pitch. Start below the navigation bar, or the bar counts as content.

**Left edges.** `cols` across one row lists where the checkbox, the text,
and the details start. Do it for two rows to confirm a shared edge.

**Cards and hairlines.** Run `vline` and `hline` through a card with
`--tolerance 4` to find its edges. Dividers show up in a `vline` as runs
of a third of a point (one pixel at 3x) in a light gray.

**Corner radius.** `crop` the corner at zoom 8 and count where the curve
meets the straight edge. iOS corners are continuous, so the curve starts
further out than a plain circle of the same radius would.

**Colors.** `ink` ignores the background and reports the strongest color
of the text or icon in a box. Sample each kind of text: primary,
secondary, accent, and each status color.

## Text sizes

A band from `rows` over a word is its cap or ascender height, not its font
size, and the letters change it. Do not convert it with a formula.
Instead:

1. Build the screen with a first guess (17 pt body, the iPhone default).
2. Measure the same word in both images: band height and width.
3. Scale the size by the ratio of the widths. Repeat once.
4. Map the result to the nearest text style (design-rules.md rule 30 in
   `ios-design`). Keep a custom size only when no style is close, and
   then scale it with `.custom(_:size:relativeTo:)`.

If every ratio comes out the same (1.12, say), the reference phone ran at
a different text size or with Display Zoom on. Ask for new screenshots at
the defaults, or divide every measured size by that one factor.

## Traps

- **Status bar.** The time, signal, and battery differ, and the simulator
  shows 9:41. Compare the region below the status bar.
- **Dynamic Island and home indicator.** They belong to the device, not
  the app. Never measure or copy them.
- **Glass bars.** A tab bar or navigation bar on Liquid Glass takes its
  color from the content behind it. Sample its color over a plain area
  only, and rebuild it with the system bar, not a solid fill.
- **Scroll position.** A large title shrinks as people scroll. Take the
  reference at the top of the scroll, and snap the rebuild at the top.
- **Sheets.** A partial sheet floats inset with its own corner radius on
  iOS 26. Measure the sheet's content, not its outline.
- **Two kinds of detail line.** A date line and a description line can
  look the same but have different space below. When one row is off and
  the others match, look for a different part, not a different number.
- **Selected icons.** Tab bars and selected rows often use the filled
  form of the icon.
- **Compressed screenshots.** JPEG, HEIC, and WebP shift colors by a few
  steps. Ask for PNG, round to the nearest clean value, and sample large
  flat areas.
- **Antialiasing.** Edges of text and icons blend with the background.
  Read sizes from `rows` and `cols` with `--tolerance 30` or more, and
  colors from `ink`, not from single pixels.

## A measured example

How detailed the numbers get. This one comes from the Mac sibling of this
skill: a light task app rebuilt from one window screenshot, which reached
1.3% different pixels with every row within 1.5 pt. An iPhone kit records
the same kinds of values, in points.

| Token | Value |
| --- | --- |
| sidebar width | 219 |
| sidebar row pitch | 26.5, pill 200 x 26.5 inset 9.5, radius 5 |
| content column | 625 wide, centered |
| title | 20.5 bold, frame top 51 |
| task row | top 9, checkbox 14.5, text at +21, divider 0.5 |
| bottom space | 10.5 plain, 7 with a date, 11 with a description |
| type | system font, body 10.75, meta 9.25 (web sizes x 0.77) |
| colors | sidebar #F9FBFC, text #202020, secondary #666666, accent #287ABC, selection #DFEDFA, date #247236 |
