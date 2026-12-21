#!/bin/zsh
set -eu
here=$0:A:h
[[ ! -e Tabata ]] || { echo "Choose a directory without a Tabata project."; exit 1; }
"$here/../../skills/start/new-ios-app/scripts/new-app.sh" Tabata "${1:-com.example.tabata}" "$PWD"
cd Tabata
# Only the unmodified files from the starter just created above.
git rm -qr App/UI App/{AppConfig,ContentView,ItemsView,Log,Models,SeedData,SettingsView}.swift
git rm -q Packages/TabataKit/{Sources/TabataKit/ItemTitle,Tests/TabataKitTests/ItemTitleTests}.swift
cp "$here"/{TabataApp,Workout,WorkoutRunner,WorkoutStore,CoachVoice}.swift App/
cp "$here"/PrivacyInfo.xcprivacy App/
cp "$here"/{FlowTests,SnapshotTests}.swift UITests/
mkdir -p App/CoachAudio/Alex Packages/TabataKit/{Sources/TabataKit,Tests/TabataKitTests}
ln -s ../../../../App/Workout.swift Packages/TabataKit/Sources/TabataKit/Workout.swift
cp "$here"/WorkoutTests.swift Packages/TabataKit/Tests/TabataKitTests/
echo 'App/CoachAudio/' >> .gitignore
sed -i '' -e '/^      - path: App$/a\
        excludes: [CoachAudio]\
      - path: App/CoachAudio\
        type: folder\
        buildPhase: resources
' -e 's/category.productivity/category.healthcare-fitness/' project.yml
git add App UITests Packages project.yml .gitignore
git commit -qm "Add Tabata workouts, voice cues and session history"
echo "cd Tabata && tools/build.sh --run"
