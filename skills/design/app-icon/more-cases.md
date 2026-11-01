# App icon: more cases

## Contents

- A plain Xcode project
- XcodeGen
- Convert a flat icon
- Alternate icons people pick
- Layer tricks

## A plain Xcode project

Xcode 26 compiles a `.icon` with no script.

1. Drag `AppIcon.icon` into the project navigator and add it to the app
   target. It goes next to the code, not into the asset catalog.
2. Delete `AppIcon.appiconset` from the asset catalog. Two icons named
   AppIcon clash.
3. In the target's General tab, App Icon is `AppIcon`
   (`ASSETCATALOG_COMPILER_APPICON_NAME`).

## XcodeGen

The template lists the icon as one file in the resources phase:

```yaml
sources:
  - path: App
  - path: Icon/AppIcon.icon
    type: file
    buildPhase: resources
```

Without `type: file`, XcodeGen can walk into the folder and add `icon.json`
and the SVGs one by one, and Xcode never sees an icon.

## Convert a flat icon

A flat icon (a 1024 PNG with the background and the glyph drawn in) becomes
layers:

- Keep only the shapes: the object, its parts, the accent. Drop the rounded
  body, drop shadows, sheens, and glows. The background color moves to
  `fill`.
- Trace each shape as SVG on the 1024 canvas. One shape per layer when it
  should catch its own light.
- Check at 29 pt: flat icons often carry detail that glass turns to mush.

## Alternate icons people pick

iOS lets people switch the Home Screen icon from inside the app with
`UIApplication.shared.setAlternateIconName(_:)`. Each alternate is its own
icon in the build, listed in `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES`,
and the app shows a system alert when it changes. Build one alternate,
switch to it in the simulator, and screenshot the Home Screen before you
make the rest: the build setting and the file type have to agree, and the
build does not fail when they do not.

## Layer tricks

- Depth without clutter: the main shape at full opacity, a disc or plate
  behind it at 0.2 to 0.4.
- A tilt of 30 to 45 degrees makes a long object (a dumbbell, a pencil, a
  key) fill the square.
- Round every end (`rx` of half the bar's height). Square ends look cut off
  under glass.
