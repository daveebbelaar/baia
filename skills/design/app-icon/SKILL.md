---
name: app-icon
description: Liquid Glass iPhone app icon made as an Icon Composer file (Icon/AppIcon.icon, JSON plus SVG layers), compiled by Xcode, and reviewed in every look (default, dark, tinted, clear) with ictool. Use when the user wants an app icon, a better icon, or a Home Screen icon.
allowed-tools: Bash(tools/icon_review.sh) Bash(tools/build.sh *) Bash(xcrun simctl *) Read Edit Write
---

# App icon

The icon is an Icon Composer file in git: `Icon/AppIcon.icon`, a folder
with `icon.json` and SVG layers in `Assets/`. You write both by hand. iOS
adds the glass, the highlights, the shadow, the mask, and the dark, tinted,
and clear looks. You never draw those yourself.

- Xcode compiles the `.icon` on its own: `project.yml` lists it as a resource
  of the app target, and `ASSETCATALOG_COMPILER_APPICON_NAME` is `AppIcon`.
  Xcode also renders the fallback PNGs for older iOS versions.
- `tools/icon_review.sh` renders it with `ictool` (Icon Composer's command
  line tool, inside Xcode) into one contact sheet you read.

Older app or a plain Xcode project: [more-cases.md](more-cases.md).

## The file

```text
Icon/AppIcon.icon/
  icon.json
  Assets/front.svg     1024 x 1024 canvas, same as the icon
  Assets/back.svg
```

```json
{
  "fill" : { "automatic-gradient" : "srgb:0.94902,0.38431,0.18039,1.00000" },
  "groups" : [
    {
      "layers" : [
        { "glass" : true, "image-name" : "front.svg", "name" : "front" },
        { "glass" : true, "image-name" : "back.svg", "name" : "back", "opacity" : 0.28 }
      ],
      "shadow" : { "kind" : "neutral", "opacity" : 0.5 },
      "translucency" : { "enabled" : true, "value" : 0.5 }
    }
  ],
  "supported-platforms" : { "circles" : [ "watchOS" ], "squares" : "shared" }
}
```

- `fill` is the background: `solid`, `automatic-gradient` (one color, the
  system adds a soft gradient), or `linear-gradient` with two colors.
  Colors are `srgb:r,g,b,a` or `display-p3:r,g,b,a`.
- The first layer in the list sits on top.
- Shadow `kind`: `neutral`, `layer-color`, or `none`.
- `"squares" : "shared"` makes one icon for iPhone, iPad, and Mac.
- A different look per appearance goes in `<key>-specializations`, for
  example `fill-specializations` with an entry for `dark`.
- The art fills the whole square. Never draw the rounded square, a margin,
  a shadow, or a sheen: the system adds them.

## What makes it look like Apple made it

1. One idea. One object that says what the app does: a dumbbell for a gym
   log, a check for tasks, a waveform for audio.
2. No text, no letters, no screenshots of the UI.
3. The glyph is your own drawing. Never use an SF Symbol, or a shape that
   looks like one: the SF Symbols license forbids symbols in app icons.
4. Two or three layers, each one flat shape in white or one tint. Glass
   gives the depth. Put the main shape on top, a softer one behind it.
5. The glyph is large: about 50 to 60 percent of the canvas width. Thin
   parts vanish at 29 pt in Settings and Spotlight.
6. Filled shapes only. A stroke on an open path leaves a faint glass line.
7. One background hue, the app's accent. `automatic-gradient` looks right
   almost every time.
8. Distinct from the apps around it on the Home Screen: look at the
   simulator's Home Screen with the new icon on it.

## Steps

1. Read `docs/BRIEF.md`. Write three icon concepts in one line each: the
   object, the background color, the layers. Pick one with the user, or
   pick the one that is easiest to recognize at 29 pt.

   Check: one concept is chosen and it uses no SF Symbol.

2. Write the layers as SVG files in `Icon/AppIcon.icon/Assets/`, on a
   1024 x 1024 canvas, white filled shapes (`rect` with `rx`, `circle`,
   `path`; a `<g transform="rotate(-35 512 512)">` tilts a group). Write
   `icon.json` to list them. Delete layer files you no longer use.

   Check: every `image-name` in `icon.json` has a file in `Assets/`.

3. Review every look:

   ```bash
   tools/icon_review.sh
   # wrote /tmp/<AppName>-icon.png
   ```

   Read the PNG. It shows Default, Dark, Tinted Light, Tinted Dark, Clear
   Light, and Clear Dark at 256 pt, then Default at 60 pt (Home Screen) and
   29 pt (Settings). The glyph reads in every look and is still
   recognizable at 29 pt. If not, make it bigger, bolder, or simpler.

4. Iterate two or three times. Change one thing per round: glyph size,
   stroke weight of a bar, layer opacity, background color.

5. Build, install, and look at the Home Screen:

   ```bash
   tools/build.sh --run
   U=$(tools/sim.sh --udid); xcrun simctl terminate $U <bundle id>
   xcrun simctl io $U screenshot /tmp/<AppName>-home.png
   ```

   Check: the built app has `Assets.car` and `AppIcon60x60@2x.png`, its
   `Info.plist` has `CFBundleIcons` with `CFBundleIconName` = `AppIcon`, and
   the screenshot shows the icon on the Home Screen.

The user can fine-tune the file by hand in Icon Composer:
`open -a "Icon Composer" Icon/AppIcon.icon`. Rebuild after they save.

## Gotchas

- The folder must be named `AppIcon.icon` and match
  `ASSETCATALOG_COMPILER_APPICON_NAME`. With another name the build still
  succeeds and the Home Screen shows a blank icon.
- A missing layer file: `ictool` exits 0 and renders an empty background.
  Check the `image-name` list against `Assets/` first.
- PDF layers do not render. Use SVG or PNG.
- `xcrun ictool` is a different tool. Icon Composer's `ictool` lives at
  `$(xcode-select -p)/../Applications/Icon Composer.app/Contents/Executables/ictool`.
- An old `AppIcon.appiconset` in an asset catalog clashes with the `.icon`.
  Delete it.
- App Store Connect takes the store icon from the build. There is no
  separate upload.

Done when the contact sheet shows a clear glyph in all six looks and at 29
pt, the icon uses no SF Symbol, and the simulator's Home Screen shows it.
