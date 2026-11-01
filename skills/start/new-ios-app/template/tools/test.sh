#!/bin/zsh
# Runs the tests. Exit 0 when all pass.
# Usage: tools/test.sh            unit tests, then UI flows
#        tools/test.sh unit       Kit unit tests only (swift test on the Mac, seconds)
#        tools/test.sh ui         UI flows only (FlowTests in the simulator)
#        tools/test.sh ui FlowTests/testCancelAddsNothing   one test
# The UI run keeps its result bundle at /tmp/__APP_NAME__-tests.xcresult
# (screenshots of failures: xcrun xcresulttool export attachments).
set -euo pipefail
source ${0:A:h}/common.sh
what=${1:-all}
if [[ "$what" == "all" || "$what" == "unit" ]]; then
  log=~/Library/Developer/$app/unit.log
  mkdir -p ${log:h}
  if (cd "$repo/Packages/${app}Kit" && swift test --scratch-path ~/Library/Developer/$app/kit-build > "$log" 2>&1); then
    grep -E "^✔ Test run|passed after" "$log" | tail -10 || true
    echo "UNIT OK"
  else
    grep -E "✘|error:|failed" "$log" | head -30 || true
    echo "UNIT FAILED (log: $log)"
    exit 1
  fi
fi
if [[ "$what" == "all" || "$what" == "ui" ]]; then
  generate
  udid=$(sim_udid)
  only=${2:-FlowTests}
  result=/tmp/$app-tests.xcresult
  rm -rf "$result"
  log=$derived/test.log
  if xcodebuild test -project "$project" -scheme "$app" -destination "id=$udid" \
       -derivedDataPath "$derived" -only-testing:"${app}UITests/$only" \
       -resultBundlePath "$result" > "$log" 2>&1; then
    grep -E "^Test Case .* (passed|failed)" "$log" | tail -40 || true
    echo "UI OK"
  else
    grep -E "^Test Case .* failed|error:" "$log" | sort -u | head -40 || true
    echo "UI FAILED (log: $log, results: $result)"
    exit 1
  fi
fi
