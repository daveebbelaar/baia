---
name: performance
description: Make an iPhone app fast by measuring launch time, hangs, scrolling hitches, memory, and energy, then moving work off the main thread. Use when the app launches slowly, freezes after a tap, a list stutters while scrolling, memory grows or the app gets killed, the phone gets warm, or the user asks to optimize or profile.
---

# Performance

Fast means four numbers, measured on a device:

- The first frame after a tap shows in under 100 ms.
- Nothing on the main thread blocks for more than 50 ms. Apple counts
  250 ms as a hang.
- Scrolling has a hitch ratio under 5 ms per second.
- A cold launch shows its first screen in under 400 ms.

Every change in this skill starts and ends with a **measurement**, so you
know it helped. Symptom-by-symptom fixes are in [recipes.md](recipes.md).
For camera, video, audio, Metal, or large image pipelines, also read
[gpu-media.md](gpu-media.md).

## Simulator or device

The simulator runs on the Mac's CPU and memory. It finds the slow line,
but its numbers are not a phone's numbers: it has no memory limit, no
thermal limit, and different GPU timing. Use it to find the cause, and a
device for the before and after. With no device, say so in the commit
message ("simulator numbers").

## The loop

```text
reproduce -> measure (release build) -> find the line -> fix -> measure again -> commit with the numbers
```

1. **Reproduce.** Write the exact steps, or a performance test in
   `UITests/` that runs them with an `XCTMetric` (see "XCTest metrics" in
   [recipes.md](recipes.md), and the `test-ios-app` skill). Launch with
   `-APP_STORE memory -APP_SEED 1` so every run starts from the same data.
2. **Measure the release build.** Debug Swift is 3 to 10 times slower and
   points at the wrong code. Build commands are in "Measuring" in
   [recipes.md](recipes.md).
3. **Find the line.** Pick the tool for the symptom. Every `xctrace` line
   takes `--device <UDID>` for a simulator or a phone (`xcrun xctrace list
   devices`), and `--output /tmp/<App>-<what>.trace`.

   | Symptom | Tool |
   | --- | --- |
   | Freezes after a tap | `xcrun xctrace record --template 'Time Profiler' --attach <App> --time-limit 10s`; its Hangs track marks each hang. On the simulator, also `sample <App> 5` |
   | Slow launch | `XCTApplicationLaunchMetric` in a UI test; `--template 'App Launch'` for the cause |
   | Scrolling stutters | `--template 'Animation Hitches'` on a device; `XCTOSSignpostMetric.scrollingAndDecelerationMetric` in a UI test |
   | Views update too often | `--template 'SwiftUI'`; `let _ = Self._printChanges()` at the top of a `body` |
   | Memory grows, app gets killed | `--template 'Allocations'`, `--template 'Leaks'`, `XCTMemoryMetric` |
   | Phone gets warm, battery drains | The power template `xcrun xctrace list templates` shows for a device; MetricKit from TestFlight builds |

   Read traces as text, not in the Instruments GUI: see "Traces as text"
   in [recipes.md](recipes.md). Delete every `.trace` after reading. A
   trace stores the app's full environment, and an app opened from an
   agent's shell inherits that shell's tokens. Never commit or share one.

4. **Fix** with the matching recipe.
5. **Measure again** with the same steps on the same target. Put before
   and after in the commit message: "Library tab opens in 60 ms, was
   480 ms (iPhone 15, release)".

## The rules that fix most problems

- **Main thread does UI only.** File, network, database, JSON, image
  decoding, and camera or audio session setup go elsewhere. A blocked main
  thread at launch gets the app killed by the system watchdog.
- **Show first, work after.** Push the screen or present the sheet in the
  same frame as the tap, then load. Never make the UI wait for the work.
- **Launch does the least.** The `App` initializer and the first screen
  read nothing they do not show. Everything else starts after the first
  frame.
- **Decode at display size.** A 48 MP photo is about 190 MB once decoded.
  Downsample with ImageIO to the size on screen, and cache in `NSCache`.
- **Let SwiftData filter.** Sort and filter in the `@Query` or the
  `FetchDescriptor`, not in `body`.
- **Stop work no one sees.** Timers, location, and animations stop when the
  screen goes away or the app leaves the foreground.

## Field data

Once the app is on TestFlight, real phones report numbers the lab cannot:

- **MetricKit**: subscribe with `MXMetricManager.shared.add(_:)`. Phones
  deliver launch times, hang times, memory, and energy at most once a day,
  plus `MXDiagnosticPayload` with hang and crash call stacks. Device only;
  the simulator sends nothing.
- **Xcode Organizer** shows launch time, hang rate, memory, and battery for
  TestFlight and App Store builds.
- **On the user's phone**: Settings > Developer > Hang Detection shows a
  notification for every hang in a development or TestFlight build.

Done when the slow action has a measured before and after, the after meets
the numbers at the top (or says why it cannot), and the commit message
names both and the device they came from.
