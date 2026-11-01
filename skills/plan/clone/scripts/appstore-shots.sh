#!/bin/zsh
# Finds an app on the App Store and saves its iPhone screenshots.
# Usage:
#   appstore-shots.sh search "<app name>" [country]       lists matches with their ids
#   appstore-shots.sh get <id> <out dir> [country]         saves the screenshots
#   appstore-shots.sh get 904237743 docs/screens/appstore us
# Uses Apple's public iTunes Search API. Country is a two-letter store code (default us).
# Screenshots are the developer's marketing images: often framed, captioned, and few.
set -euo pipefail
cmd=${1:?usage: appstore-shots.sh search <name> [country] | get <id> <out dir> [country]}
tmp=$(mktemp -t appstore).json
trap 'rm -f "$tmp"' EXIT
case $cmd in
  search)
    term=${2:?usage: appstore-shots.sh search <name> [country]}
    cc=${3:-us}
    curl -fsSG "https://itunes.apple.com/search" --data-urlencode "term=$term" \
      -d entity=software -d limit=8 -d country="$cc" -o "$tmp"
    n=$(plutil -extract resultCount raw -o - "$tmp")
    (( n > 0 )) || { echo "no matches for \"$term\" in the $cc store"; exit 1; }
    for (( i = 0; i < n; i++ )); do
      id=$(plutil -extract results.$i.trackId raw -o - "$tmp")
      name=$(plutil -extract results.$i.trackName raw -o - "$tmp")
      seller=$(plutil -extract results.$i.sellerName raw -o - "$tmp" 2>/dev/null || echo "?")
      echo "$id  $name  ($seller)"
    done
    ;;
  get)
    id=${2:?usage: appstore-shots.sh get <id> <out dir> [country]}
    dir=${3:?usage: appstore-shots.sh get <id> <out dir> [country]}
    cc=${4:-us}
    curl -fsSG "https://itunes.apple.com/lookup" -d id="$id" -d country="$cc" -o "$tmp"
    (( $(plutil -extract resultCount raw -o - "$tmp") > 0 )) || { echo "no app with id $id in the $cc store"; exit 1; }
    plutil -extract results.0.trackName raw -o - "$tmp"
    n=$(plutil -extract results.0.screenshotUrls raw -o - "$tmp" 2>/dev/null || echo 0)
    (( n > 0 )) || { echo "no iPhone screenshots listed for $id"; exit 1; }
    mkdir -p "$dir"
    for (( i = 0; i < n; i++ )); do
      url=$(plutil -extract results.0.screenshotUrls.$i raw -o - "$tmp")
      ext=${url##*.}
      file=$(printf "%s/appstore-%02d.%s" "$dir" $((i + 1)) "$ext")
      # The last path part is the size (392x696bb.png). A large box returns the
      # full-size upload. Not documented by Apple: fall back to the listed size.
      curl -fsS "${url%/*}/9999x9999bb.$ext" -o "$file" 2>/dev/null || curl -fsS "$url" -o "$file"
      echo "$file  $(sips -g pixelWidth -g pixelHeight "$file" | awk '/pixel/ {printf "%s ", $2}')"
    done
    ;;
  *) echo "unknown command: $cmd"; exit 1 ;;
esac
