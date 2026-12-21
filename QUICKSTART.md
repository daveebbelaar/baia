# Build an iPhone workout timer

To run Tabata on your own iPhone for free, skip steps 3–5 and stop at step 6.

[Set up Xcode and XcodeGen](README.md#requirements), [install BAIA](README.md#install) in Claude Code or Codex, then clone and open this repo.

**1. Describe the workout.** Paste this into your coding assistant.

> Use BAIA to run the Tabata example in Simulator. Create the project beside this repo with a unique bundle ID. Keep the Single kettlebell preset. I want five seconds to get ready, 40 seconds of swings, 20 seconds of rest, then goblet squats.

**2. Test the timer.** Tap **Single kettlebell → Start Workout**. Pause during swings, wait and resume. Check that the timer picks up where it stopped and you can read it at arm’s length.

**3. Pick a coach (optional).** Tabata starts with iPhone speech. For the voice in the video, choose [Alex - Basketball Coach](https://elevenlabs.io/app/voice-library?search=ePEc9tlhrIO7VRkiOlQN) in the ElevenLabs Voice Library. Use Eleven v4.

**4. Compare three takes.** [Generate the clips](examples/tabata/README.md#choose-a-coach) on your Mac. This uses credits. Try “Goblet squat. Go!” plain, then with `[excited]` and `[calm and upbeat]`. Record “Three, two, one” in one take.

**5. Add the audio.** Install your picks and rebuild. Keep the API key on your Mac. In Tabata, open **Settings → Workout Coach → Alex**, then **Preview Workout Coach**.

**6. Run on your iPhone.** Sign in to Xcode with a [free Apple Account](https://developer.apple.com/help/account/basics/about-your-developer-account/). Ask BAIA to set your Personal Team in `project.yml` and regenerate the project. Connect and unlock your phone. Open `Tabata.xcodeproj`, select your phone, enable Developer Mode if prompted and press **⌘R**. Play music during a workout. Listen for the volume to dip and recover. Run again from Xcode after seven days.

**7. Install via TestFlight (optional).** Join the [Apple Developer Program](https://developer.apple.com/programs/) for US$99 a year. Switch to your paid team. [Register the bundle ID and create the app record](skills/ship/testflight/SKILL.md#steps) once. Check automatic distribution. Archive and upload as **TestFlight Internal Only**. Assign the build to a group containing only you. Open the invitation on your iPhone and tap **Install** in [TestFlight](https://apps.apple.com/us/app/testflight/id899247664). Each build lasts [up to 90 days](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/).

**8. Add a feature.** Ask BAIA for a ten-minute Stretch routine. Test in Simulator, then run again from Xcode or upload a new build to the same group and tap **Update** in TestFlight.
