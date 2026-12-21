import AVFoundation
import RoundsKit

final class Coach {
    private let speech = AVSpeechSynthesizer()
    private var player: AVAudioPlayer?

    func stop() {
        speech.stopSpeaking(at: .immediate)
        player?.stop()
    }

    func play(_ phase: Interval) {
        stop()
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, options: .mixWithOthers)
            try session.setActive(true)
        } catch { return }
        let name: String? = switch phase {
        case .countdown: "countdown"
        case .squat: "go"
        case .rest: "rest"
        case .swing: "swing"
        case .done: "done"
        case .ready: nil
        }
        if let name, let url = Bundle.main.url(forResource: name, withExtension: "mp3") {
            player = try? AVAudioPlayer(contentsOf: url)
            if player?.play() == true { return }
        }
        let words = ["", "Three, two, one.", "Goblet squat. Go!",
                     "Rest. Next up, swing.", "Swing. Go!", "Workout complete."]
        let cue = AVSpeechUtterance(string: words[phase.rawValue])
        cue.voice = AVSpeechSynthesisVoice(language: "en-US")
        speech.speak(cue)
    }
}
