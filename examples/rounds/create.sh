#!/bin/zsh
# Run from the folder that should contain Rounds.
set -eu
here=$0:A:h
[[ ! -e Rounds ]] || { echo "Choose a folder without an existing Rounds project."; exit 1; }
"$here/../../skills/start/new-ios-app/scripts/new-app.sh" Rounds "${1:-com.example.rounds}" "$PWD"
cd Rounds
cp "$here"/{ContentView,Coach}.swift App/
cp "$here"/FlowTests.swift UITests/
cp "$here"/Interval.swift Packages/RoundsKit/Sources/RoundsKit/
cp "$here"/IntervalTests.swift Packages/RoundsKit/Tests/RoundsKitTests/
sed -i '' '/private let screens:/,/^    ]/c\
    private let screens = [Screen(name: "workout")]' UITests/SnapshotTests.swift
echo 'App/*.mp3' >> .gitignore
git add App UITests Packages .gitignore
git commit -qm "Build the two-exercise workout"
echo "cd Rounds && tools/build.sh --run"
