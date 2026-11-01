#!/bin/zsh
# Picks one simulator, boots it, and gives it a clean status bar (9:41, full battery).
# Usage: tools/sim.sh            boot and print the device
#        tools/sim.sh --udid     print only the UDID (other tools use this)
#        tools/sim.sh --open     also open Simulator.app so a person can watch
#        SIM_DEVICE="iPhone 17e" tools/sim.sh   another model (default: iPhone 17 Pro)
# One simulator for everything: builds, tests, and snapshots then agree, and
# Claude Code's simulator panel shows the same screen the tests use.
set -euo pipefail
device=${SIM_DEVICE:-iPhone 17 Pro}
line=$(xcrun simctl list devices available | grep -E "^ +$device \(" | head -1)
[[ -n "$line" ]] || { echo "No available simulator named \"$device\". See: xcrun simctl list devices available"; exit 1; }
udid=$(echo "$line" | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/')
if [[ "$line" != *"(Booted)"* ]]; then
  xcrun simctl boot "$udid" 2>/dev/null || true
fi
xcrun simctl bootstatus "$udid" -b >/dev/null
xcrun simctl status_bar "$udid" override --time "9:41" --batteryState charged --batteryLevel 100 \
  --cellularBars 4 --wifiBars 3 2>/dev/null || true
[[ "${1:-}" == "--open" ]] && open -a Simulator --args -CurrentDeviceUDID "$udid"
if [[ "${1:-}" == "--udid" ]]; then echo "$udid"; else echo "booted $device $udid"; fi
