#!/bin/zsh
# Creates a new iPhone app from the template next to this script.
# Usage: new-app.sh <AppName> <bundle-id> [parent-folder] [team-id]
#   new-app.sh Tasks com.yourname.tasks ~/Developer
#   new-app.sh Tasks com.yourname.tasks ~/Developer ABCDE12345
# Creates <parent-folder>/<AppName>. If that folder exists, it must not have a
# project.yml yet; existing files (like docs/BRIEF.md) are kept.
# AppName must be one word in UpperCamelCase (letters and digits only).
# team-id: your Apple Developer team. Without it, the script reads the team of
# the first "Apple Development" certificate in the keychain, or leaves it empty
# (the simulator needs no team; TestFlight does).
set -euo pipefail
name=${1:?usage: new-app.sh <AppName> <bundle-id> [parent-folder] [team-id]}
bundle=${2:?usage: new-app.sh <AppName> <bundle-id> [parent-folder] [team-id]}
parent=${3:-$PWD}
team=${4:-}
[[ "$name" =~ ^[A-Z][A-Za-z0-9]*$ ]] || { echo "AppName must be UpperCamelCase letters and digits, like Tasks or DailyLog"; exit 1; }
[[ "$bundle" =~ ^[A-Za-z0-9.-]+$ ]] || { echo "bundle id must be reverse DNS, like com.yourname.tasks"; exit 1; }
template=${0:A:h:h}/template
dest="$parent/$name"
[[ ! -e "$dest/project.yml" ]] || { echo "$dest already has a project.yml"; exit 1; }

if [[ -z "$team" ]]; then
  team=$(security find-certificate -a -c "Apple Development" -p 2>/dev/null \
    | openssl x509 -noout -subject 2>/dev/null | sed -nE 's/.*OU ?= ?([A-Z0-9]{10}).*/\1/p' | head -1 || true)
  if [[ -n "$team" ]]; then
    echo "team: $team (from your first Apple Development certificate; pass a team id to pick another)"
  else
    echo "team: none. The simulator works; set DEVELOPMENT_TEAM in project.yml before TestFlight."
  fi
fi

mkdir -p "$dest"
cp -R -n "$template/" "$dest/"
mv "$dest/App/__APP_NAME__App.swift" "$dest/App/${name}App.swift"
mv "$dest/Packages/__APP_NAME__Kit/Sources/__APP_NAME__Kit" "$dest/Packages/__APP_NAME__Kit/Sources/${name}Kit"
mv "$dest/Packages/__APP_NAME__Kit/Tests/__APP_NAME__KitTests" "$dest/Packages/__APP_NAME__Kit/Tests/${name}KitTests"
mv "$dest/Packages/__APP_NAME__Kit" "$dest/Packages/${name}Kit"
# Replace the placeholders in every text file.
grep -rlI "__APP_NAME__\|__BUNDLE_ID__\|__TEAM_ID__" "$dest" | while read -r f; do
  sed -i '' -e "s/__APP_NAME__/$name/g" -e "s/__BUNDLE_ID__/$bundle/g" -e "s/__TEAM_ID__/$team/g" "$f"
done
chmod +x "$dest"/tools/*.sh

cd "$dest"
[[ -d .git ]] || git init -q -b main
git add -A
git commit -qm "Create $name from the iOS app template"
echo "created $dest"
echo "next: cd \"$dest\" && tools/build.sh --run -APP_STORE memory -APP_SEED 1"
