# Shared settings for the tools. Sourced, not run.
app=__APP_NAME__
bundle=__BUNDLE_ID__
repo=${0:A:h:h}
# Build output outside the repo: Dropbox and iCloud folders slow builds down and sync junk.
derived=~/Library/Developer/$app/DerivedData
project="$repo/$app.xcodeproj"

# Regenerates the Xcode project when project.yml or the file list changed.
generate() {
  command -v xcodegen >/dev/null || { echo "xcodegen not found: brew install xcodegen"; exit 1; }
  local stamp="$derived/.files"
  mkdir -p "$derived"
  local now=$(cd "$repo" && { cat project.yml; find App UITests Icon -type f -o -type d | sort; } | shasum)
  if [[ ! -d "$project" || ! -f "$stamp" || "$(cat "$stamp")" != "$now" ]]; then
    (cd "$repo" && xcodegen generate --quiet) && echo "$now" > "$stamp"
  fi
}

# Prints the UDID of the simulator to use, booting it first. SIM_DEVICE picks the model.
sim_udid() { "$repo/tools/sim.sh" --udid; }
