#!/bin/zsh
# Saves a PNG of the iPhone Mirroring window (the phone screen as the Mac shows it).
# Usage: mirror-shot.sh <out.png>
#   mirror-shot.sh docs/screens/01-home.png
# Finds the window by bundle id, so it works in any system language.
# Needs Screen Recording permission for the terminal (or Claude) that runs it.
# The image is the window's size on the Mac, smaller than the phone's own pixels.
set -euo pipefail
out=${1:?usage: mirror-shot.sh <out.png>}
id=$(swift - <<'SWIFT' 2>/dev/null
import AppKit
import CoreGraphics
let pids = Set(NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.ScreenContinuity").map { Int($0.processIdentifier) })
let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
let windows = list.filter { pids.contains($0[kCGWindowOwnerPID as String] as? Int ?? -1) && ($0[kCGWindowLayer as String] as? Int) == 0 }
let largest = windows.max { a, b in
    let ra = a[kCGWindowBounds as String] as? [String: Double] ?? [:]
    let rb = b[kCGWindowBounds as String] as? [String: Double] ?? [:]
    return (ra["Width"] ?? 0) * (ra["Height"] ?? 0) < (rb["Width"] ?? 0) * (rb["Height"] ?? 0)
}
if let id = largest?[kCGWindowNumber as String] as? Int { print(id) }
SWIFT
)
[[ -n "$id" ]] || { echo "no iPhone Mirroring window on screen (open iPhone Mirroring, lock the iPhone, keep the window visible)"; exit 1; }
mkdir -p "${out:h}"
screencapture -x -o -l "$id" "$out"
[[ -s "$out" ]] || { echo "capture failed: allow Screen Recording for this terminal in System Settings"; exit 1; }
echo "$out"
