# Spoken workout cues

1. Keep the timer independent of the audio. Derive remaining seconds from elapsed time on a monotonic clock. Test skipped ticks, pause, replay and the final transition.
2. Speak the whole countdown once. Check its duration against the preparation window. Test after a pause so an old cue cannot overlap the new one.
3. Start with AVSpeechSynthesizer. For fixed cues, generate MP3s on the Mac and bundle only the chosen takes. Reserve keys for the generating process. Get approval for credit use.
4. Use [mixWithOthers](https://developer.apple.com/documentation/avfaudio/avaudiosession/categoryoptions-swift.struct/mixwithothers) for uninterrupted music. For ducking, release the audio session when playback ends. Handle interruptions and test a missing clip.
5. Declare what happens on lock. The [example](../../../examples/tabata/) keeps time in the background. Speech runs in the foreground. Notifications are optional. Test over music on an iPhone with headphones. Simulator can verify the timer and layout.

Done when the count plays once, work and rest cues match the display, and the tester hears their playlist through the transition.
