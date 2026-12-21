# Rounds

A small version of the [interval timer](../../specs/interval-timer.md). Two exercises, a single spoken countdown and a pause button. Keep it open during a workout. Leaving the app pauses the timer.

## Run it

From the directory containing your BAIA checkout, run these macOS commands. The script makes a new Git project next to BAIA and stops if Rounds already exists. Pass your own unique bundle ID as the first argument for a phone build.

```bash
./baia/examples/rounds/create.sh
cd Rounds
tools/sim.sh --open
tools/build.sh --run
tools/test.sh
tools/snap.sh
```

Tap Start. The ring counts down three seconds, then the app times a squat for 20 seconds, rest for 10 and a swing for 20. The countdown restarts if interrupted. Pausing an exercise preserves elapsed time. The final swing ends the workout.

## Record your own cues

The system voice works without a key. For different delivery, select **Alex - Basketball Coach** in the [ElevenLabs](https://try.elevenlabs.io/datalumina) Voice Library. The public voice ID in `coach.py` selects that voice. Compare the same sentence with and without `[excited]`. Use `[calmly]` on the rest cue. Generate the count in one take. Check that you hear “one” before three seconds.

From Rounds, use Python 3 on the Mac. The first command only prints the request. Each command with `--generate` spends credits and prompts privately for your API key unless your secret manager supplies `ELEVENLABS_API_KEY`. Never save the key in the app. Keep takes out of source control.

```bash
python3 ../baia/examples/rounds/coach.py plain
mkdir -p .build/takes
cd .build/takes
for take in plain go rest countdown; do
  python3 ../../../baia/examples/rounds/coach.py "$take" --generate || break
done
afplay plain.mp3
afplay go.mp3
afplay rest.mp3
afplay countdown.mp3
```

For a softer take, run `python3 ../../../baia/examples/rounds/coach.py upbeat --generate` and listen with `afplay upbeat.mp3`. Try `gentle` to change only the tag. Each additional take uses credits.

Keep your preferred work line as `go.mp3`. From the takes folder, copy your selection and rebuild.

```bash
cp go.mp3 rest.mp3 countdown.mp3 ../../App/
cd ../..
tools/build.sh --run
```

`Coach.swift` plays the files from the app bundle. Swing and completion use system speech unless you generate the optional `swing` and `done` takes and add their MP3s to App too. On a real iPhone, start a playlist in another app and check it keeps playing over the transitions. The example uses audio mixing and has no Spotify dependency.

## Change one thing

Ask the agent to add a switch that hides the next exercise during rest. Check both settings, then rerun the tests. The longer personal workout is based on [Samuel Jordan’s kettlebell session](https://www.youtube.com/watch?v=ptdB52ggDvo). This short practice sequence uses different timing and order.
