#!/bin/zsh
# Builds the app for the simulator.
# Usage: tools/build.sh                 build only
#        tools/build.sh --run [args]    build, install, and launch; extra args go to the app,
#                                       like: tools/build.sh --run -APP_STORE memory -APP_SEED 1
#        tools/build.sh --device        build for a real iPhone (checks signing; no install)
# Prints only errors and warnings, then "BUILD OK" or "BUILD FAILED".
set -euo pipefail
source ${0:A:h}/common.sh
generate
mode=${1:-}
[[ $# -gt 0 ]] && shift
log=$derived/build.log
if [[ "$mode" == "--device" ]]; then
  destination="generic/platform=iOS"
  extra=(-allowProvisioningUpdates)
else
  udid=$(sim_udid)
  destination="id=$udid"
  extra=()
fi
if ! xcodebuild build -project "$project" -scheme "$app" -configuration Debug \
     -destination "$destination" -derivedDataPath "$derived" "${extra[@]}" > "$log" 2>&1; then
  grep -E "error:|fatal|BUILD FAILED" "$log" | sort -u | head -40 || true
  echo "BUILD FAILED (full log: $log)"
  exit 1
fi
grep -E "warning:" "$log" | grep -v "appintentsmetadataprocessor" | sort -u | head -20 || true
echo "BUILD OK"
if [[ "$mode" == "--run" ]]; then
  bundlepath="$derived/Build/Products/Debug-iphonesimulator/$app.app"
  xcrun simctl install "$udid" "$bundlepath"
  xcrun simctl terminate "$udid" "$bundle" 2>/dev/null || true
  xcrun simctl launch "$udid" "$bundle" "$@" >/dev/null
  echo "RUNNING $app on $udid"
fi
