import AVFoundation
import CryptoKit

/// Plays bundled coach clips and lowers other audio (music) while speaking.
/// Clips that follow each other closely, such as the countdown and the next cue,
/// share one ducking period so the music does not dip and recover between them.
@MainActor
final class CoachVoice: NSObject, AVAudioPlayerDelegate, AVSpeechSynthesizerDelegate {
    private let folder: String
    private let fallbackRate: Float
    private var player: AVAudioPlayer?
    private let speaker = AVSpeechSynthesizer()
    private var pendingRelease: Task<Void, Never>?
    private var sessionActive = false
    /// How long the ducking stays after a clip ends, in case another cue follows.
    private let holdOpen: Duration = .milliseconds(1500)

    init(folder: String, fallbackRate: Float = 0.51) {
        self.folder = folder
        self.fallbackRate = fallbackRate
        super.init()
        speaker.delegate = self
    }

    static func filename(for text: String) -> String {
        SHA256.hash(data: Data(text.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    func hasClip(_ text: String) -> Bool {
        Bundle.main.url(forResource: Self.filename(for: text), withExtension: "mp3", subdirectory: folder) != nil
    }

    /// Plays the bundled clip for `text`. Falls back to system speech when `fallback` is set.
    func play(_ text: String, fallback: Bool = true) {
        pendingRelease?.cancel()
        player?.stop()
        player = nil
        if speaker.isSpeaking { speaker.stopSpeaking(at: .immediate) }
        guard activate() else { return }
        if let url = Bundle.main.url(forResource: Self.filename(for: text), withExtension: "mp3", subdirectory: folder),
           let audio = try? AVAudioPlayer(contentsOf: url) {
            player = audio
            audio.delegate = self
            if audio.play() { return }
        }
        guard fallback else { scheduleRelease(); return }
        let utterance = AVSpeechUtterance(string: text.replacingOccurrences(of: " | ", with: " "))
        utterance.voice = AVSpeechSynthesisVoice(language: "en-GB")
        utterance.rate = fallbackRate
        speaker.speak(utterance)
    }

    func stop() {
        pendingRelease?.cancel()
        player?.stop()
        player = nil
        speaker.stopSpeaking(at: .immediate)
        deactivate()
    }

    private func activate() -> Bool {
        if sessionActive { return true }
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .voicePrompt, options: [.duckOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            sessionActive = true
            return true
        } catch { return false }
    }

    private func scheduleRelease() {
        pendingRelease?.cancel()
        pendingRelease = Task { [weak self, holdOpen] in
            try? await Task.sleep(for: holdOpen)
            guard !Task.isCancelled else { return }
            self?.deactivate()
        }
    }

    private func deactivate() {
        guard sessionActive, !speaker.isSpeaking, player?.isPlaying != true else { return }
        sessionActive = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in self.scheduleRelease() }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in self.scheduleRelease() }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in self.scheduleRelease() }
    }
}
