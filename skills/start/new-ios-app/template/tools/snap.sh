#!/bin/zsh
# Saves a PNG of every screen in light and dark, with sample data:
#   /tmp/__APP_NAME__-shots/<screen>-light.png and <screen>-dark.png
# Usage: tools/snap.sh
#        SNAP_SCREENS=items,settings tools/snap.sh     only these screens
#        SIM_DEVICE="iPhone 17e" tools/snap.sh         a small phone
# The screens are listed in UITests/SnapshotTests.swift.
set -euo pipefail
source ${0:A:h}/common.sh
generate
udid=$(sim_udid)
dir=${SNAP_DIR:-/tmp/$app-shots}
# A full run starts clean; a partial run (SNAP_SCREENS) keeps the other screens.
[[ -z "${SNAP_SCREENS:-}" ]] && rm -rf "$dir"
mkdir -p "$dir"
log=$derived/snap.log
# TEST_RUNNER_ variables reach the test process without the prefix.
if TEST_RUNNER_SNAP_DIR="$dir" TEST_RUNNER_SNAP_SCREENS="${SNAP_SCREENS:-}" \
   xcodebuild test -project "$project" -scheme "$app" -destination "id=$udid" \
     -derivedDataPath "$derived" -only-testing:"${app}UITests/SnapshotTests" > "$log" 2>&1; then
  count=$(ls "$dir" | grep -c '\.png$' || true)
  [[ $count -gt 0 ]] || { echo "SNAPSHOT FAILED: the test passed but wrote no PNGs (log: $log)"; exit 1; }
  ls "$dir"/*.png | sed 's/^/SNAPSHOT /'
  echo "SNAPSHOT done: $count images in $dir"
else
  grep -E "error:|failed|never appeared" "$log" | sort -u | head -20 || true
  echo "SNAPSHOT FAILED (log: $log)"
  exit 1
fi
