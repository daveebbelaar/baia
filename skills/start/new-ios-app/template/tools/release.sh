#!/bin/zsh
# Archives a Release build and uploads it to App Store Connect for TestFlight.
# Usage: tools/release.sh --upload   archive and upload
#        tools/release.sh --archive  archive only (checks signing, uploads nothing)
# Needs: a paid Apple Developer team (DEVELOPMENT_TEAM in project.yml), Xcode
# signed in to that Apple Account (Xcode > Settings > Accounts), and an app
# record in App Store Connect with this bundle id. The testflight skill has the steps.
# ExportOptions.plist uploads for internal testing only and lets App Store
# Connect pick the next build number.
set -euo pipefail
if [[ $# != 1 || ( "$1" != --upload && "$1" != --archive ) ]]; then
  echo "Choose --archive to archive locally or --upload to send a build to Apple." >&2
  exit 2
fi
source ${0:A:h}/common.sh
generate
archive=~/Library/Developer/$app/$app.xcarchive
log=$derived/release.log
rm -rf "$archive"
echo "archiving..."
if ! xcodebuild archive -project "$project" -scheme "$app" -configuration Release \
     -destination "generic/platform=iOS" -derivedDataPath "$derived" \
     -archivePath "$archive" -allowProvisioningUpdates > "$log" 2>&1; then
  grep -E "error:|BUILD FAILED|ARCHIVE FAILED" "$log" | sort -u | head -30 || true
  echo "ARCHIVE FAILED (log: $log)"
  exit 1
fi
echo "ARCHIVE OK $archive"
[[ "${1:-}" == "--archive" ]] && exit 0
echo "uploading..."
if ! xcodebuild -exportArchive -archivePath "$archive" -exportOptionsPlist "$repo/ExportOptions.plist" \
     -exportPath ~/Library/Developer/$app/export -allowProvisioningUpdates >> "$log" 2>&1; then
  grep -E "error|Error|failed" "$log" | sort -u | tail -20 || true
  if grep -q "Error Downloading App Information" "$log"; then
    echo "App Store Connect has no app with the bundle id $bundle yet. The API cannot create one."
    echo "Make it once at https://appstoreconnect.apple.com/apps (+ > New App), then run this again."
    echo "Register the bundle id first if it is not in the list: https://developer.apple.com/account/resources/identifiers/add/bundleId"
  fi
  echo "UPLOAD FAILED (log: $log)"
  exit 1
fi
grep -E "Upload succeeded|EXPORT SUCCEEDED|Uploaded" "$log" | tail -3 || true
echo "UPLOAD OK: App Store Connect is processing the build. It shows in TestFlight in 5 to 30 minutes."
