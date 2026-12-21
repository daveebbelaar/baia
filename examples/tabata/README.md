# Tabata

Tabata times work and rest intervals, announces the next exercise and saves each session. Try the preset based on [Samuel Jordan’s kettlebell workout](https://www.youtube.com/watch?v=ptdB52ggDvo) or create your own routine.

We’ll run the SwiftUI app in Xcode’s Simulator, then use ElevenLabs to record a countdown and exercise cues. The app plays the recordings offline and lowers the music while the coach speaks.

## Run it

From the directory containing the BAIA checkout, run these macOS commands. The script creates a project next to BAIA. For your phone, pass your own unique bundle ID to `create.sh`.

```bash
./baia/examples/tabata/create.sh
cd Tabata
tools/sim.sh --open
tools/build.sh --run
tools/test.sh
tools/snap.sh
```

Tap **Single kettlebell → Start Workout**. After five seconds of prep, do 40 seconds of swings. Rest for 20 seconds, then start goblet squats. Ten exercises twice with no final rest take 19:40 plus preparation.

## Choose a coach

Start with iPhone speech. In the [ElevenLabs](https://try.elevenlabs.io/datalumina) Voice Library, select **Alex - Basketball Coach**. The first command below prints the Eleven v4 request without spending credits. Each `--generate` call uses credits. Supply your key at the hidden prompt or through a secret manager as `ELEVENLABS_API_KEY`. Keep it on your Mac.

From the generated Tabata project, run the following.

```bash
python3 ../baia/examples/tabata/coach.py plain
mkdir -p .build/takes
cd .build/takes
coach=../../../baia/examples/tabata/coach.py
python3 "$coach" plain --generate
python3 "$coach" go --generate
python3 "$coach" upbeat --generate
afplay plain.mp3
afplay go.mp3
afplay upbeat.mp3
```

Compare the plain take with `[excited]` and `[calm and upbeat]`. Pick one take for the goblet squat. These commands use the third take and add the other cues for the opening minute.

```bash
for take in ready countdown swing rest; do
  python3 "$coach" "$take" --generate || break
done
afplay countdown.mp3
afinfo countdown.mp3 | grep duration
```

Listen for one continuous “Three, two, one” that finishes within three seconds. Move a take aside before regenerating it.

```bash
for take in ready countdown swing rest upbeat; do
  python3 "$coach" "$take" --install ../../App || break
done
cd ../..
tools/build.sh --run
```

In Settings, turn Voice Cues on, choose Alex and tap Preview Workout Coach. The script names each MP3 using the exact line from `Workout.swift`. Installing another take for the same line replaces it. Unrecorded cues use system speech. The iPhone needs no API key.

Start music in another app and return to Tabata. Listen for a dip while the coach speaks and a return to normal volume between cues. Keep Tabata in front for speech. The timer continues when locked, with optional interval notifications.
