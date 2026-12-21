#!/bin/zsh
# Picks one simulator, boots it, and gives it a clean status bar (9:41, full battery).
# Usage: tools/sim.sh            boot and print the device
#        tools/sim.sh --udid     print only the UDID (other tools use this)
#        tools/sim.sh --open     also open Device Hub or Simulator
#        SIM_DEVICE="iPhone 17e" tools/sim.sh   another model (default: iPhone 17 Pro)
# One simulator for everything: builds, tests, and snapshots then agree, and
# Claude Code's simulator panel shows the same screen the tests use.
set -euo pipefail
# Choose an installed, compatible iPhone. An explicit name must match exactly.
line=$(xcrun simctl list devices available | awk -v want="${SIM_DEVICE:-}" '
  /^-- / { ok = $2 == "iOS" && $3+0 >= 26; next }
  ok && /^ +iPhone/ {
    sub(/^ +/, "")
    name=$0; sub(/ \([0-9A-F-]+\).*/, "", name)
    if (want && name != want) next
    score=($0 ~ /Booted/ ? 2 : 0) + (name == "iPhone 17 Pro")
    if (!best || score > high) { best=$0; high=score }
  }
  END { if (best) print best }')
[[ -n "$line" ]] || { echo "No matching iPhone on iOS 26+. Check xcrun simctl list devices available" >&2; exit 1; }
device=$(echo "$line" | sed -E 's/ \([0-9A-F-]{36}\).*//')
udid=$(echo "$line" | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/')
if [[ "$line" != *"(Booted)"* ]]; then
  xcrun simctl boot "$udid" 2>/dev/null || true
fi
xcrun simctl bootstatus "$udid" -b >/dev/null
xcrun simctl status_bar "$udid" override --time "9:41" --batteryState charged --batteryLevel 100 \
  --cellularBars 4 --wifiBars 3 2>/dev/null || true
if [[ "${1:-}" == "--open" ]]; then
  developer=${DEVELOPER_DIR:-$(xcode-select -p)}
  if [[ -d "$developer/../Applications/DeviceHub.app" ]]; then
    open "$developer/../Applications/DeviceHub.app"
    echo "Select $device in Device Hub to see the running simulator."
  else
    open "$developer/Applications/Simulator.app" --args -CurrentDeviceUDID "$udid"
  fi
fi
if [[ "${1:-}" == "--udid" ]]; then echo "$udid"; else echo "booted $device $udid"; fi
