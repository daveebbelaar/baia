import SwiftUI
import AVFoundation
import UserNotifications
import Combine

@MainActor
final class WorkoutRunner: NSObject, ObservableObject {
    @Published var active: ActiveSession?
    @Published var position = WorkoutPosition(workout: .custom, elapsed: 0)
    @Published var paused = true
    @Published var finished = false
    @Published var voiceEnabled = UserDefaults.standard.object(forKey: "voiceEnabled") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(voiceEnabled, forKey: "voiceEnabled")
            if !voiceEnabled { stopAudio() }
        }
    }
    var onCheckpoint: ((ActiveSession?) -> Void)?
    var onFinish: ((Session) -> Void)?
    private var baseline: TimeInterval = 0
    private var runStarted: TimeInterval?
    private var ticker: AnyCancellable?
    private var interruptionObserver: AnyCancellable?
    enum WorkoutCoach: String, CaseIterable {
        case system = "iPhone"
        case alex = "Alex"
    }

    @Published var coach = WorkoutCoach(rawValue: UserDefaults.standard.string(forKey: "workoutCoach") ?? "") ?? .alex {
        didSet {
            stopAudio()
            UserDefaults.standard.set(coach.rawValue, forKey: "workoutCoach")
        }
    }
    private let system = CoachVoice(folder: "SystemSpeech")
    private let alex = CoachVoice(folder: "CoachAudio/Alex")
    private var voice: CoachVoice { coach == .alex ? alex : system }
    private var backgrounded = false
    private var lastCountdown = -1

    override init() {
        super.init()
        ticker = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect().sink { [weak self] _ in
            self?.refresh()
        }
        interruptionObserver = NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)
            .receive(on: RunLoop.main).sink { [weak self] notification in
                guard let value = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                      value == AVAudioSession.InterruptionType.began.rawValue,
                      self?.paused == false else { return }
                self?.togglePause()
            }
    }

    var elapsed: TimeInterval {
        baseline + (runStarted.map { max(0, ProcessInfo.processInfo.systemUptime - $0) } ?? 0)
    }

    func previewCoach(_ cue: String) {
        guard active == nil else { return }
        speak(cue)
    }

    func start(_ workout: Workout) {
        guard workout.isValid else { return }
        active = ActiveSession(workout: workout)
        baseline = 0
        finished = false
        paused = false
        runStarted = ProcessInfo.processInfo.systemUptime
        position = WorkoutPosition(workout: workout, elapsed: 0)
        lastCountdown = -1
        UIApplication.shared.isIdleTimerDisabled = true
        announce()
        checkpoint()
        scheduleNotifications()
    }

    func restore(_ snapshot: ActiveSession) {
        active = snapshot
        let total = Double(snapshot.workout.duration + snapshot.workout.preparation)
        let savedAt = snapshot.savedAt ?? Date()
        let passed = snapshot.wasRunning == true ? max(0, Date().timeIntervalSince(savedAt)) : 0
        runStarted = nil
        paused = true
        finished = false
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        // Gone far longer than the workout had left: don't assume it was finished.
        // Credit time only up to the last checkpoint.
        if passed > total - snapshot.elapsed + 600 {
            baseline = snapshot.elapsed
            position = WorkoutPosition(workout: snapshot.workout, elapsed: baseline)
            finish(completed: false, recovered: true, endedAt: savedAt)
            return
        }
        baseline = min(snapshot.elapsed + passed, total)
        position = WorkoutPosition(workout: snapshot.workout, elapsed: baseline)
        if position.phase == nil {
            finish(completed: true, endedAt: savedAt.addingTimeInterval(total - snapshot.elapsed))
        } else { checkpoint() }
    }

    func togglePause() {
        guard active != nil, !finished else { return }
        refresh()
        guard !finished else { return }
        if paused {
            runStarted = ProcessInfo.processInfo.systemUptime
            paused = false
            announce()
        } else {
            baseline = elapsed
            runStarted = nil
            paused = true
            stopAudio()
        }
        UIApplication.shared.isIdleTimerDisabled = !paused
        checkpoint()
        scheduleNotifications()
    }

    func setBackgrounded(_ value: Bool) {
        backgrounded = value
        if value {
            stopAudio()
            checkpoint()
        } else {
            refresh()
            UNUserNotificationCenter.current().removeAllDeliveredNotifications()
            scheduleNotifications()
        }
    }

    func refresh() {
        guard let active, !paused, !finished else { return }
        let previous = position.phaseIndex
        position = WorkoutPosition(workout: active.workout, elapsed: elapsed)
        if position.phase == nil {
            finish(completed: true)
        } else if position.phaseIndex != previous {
            lastCountdown = -1
            if !backgrounded {
                UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                announce()
            }
            checkpoint()
        } else if position.remaining <= 3 && position.remaining != lastCountdown && !backgrounded {
            // One recorded "3, 2, 1" clip, so music ducks once instead of three times.
            if position.remaining == 3 && lastCountdown != 3 { speak(Workout.countdownCue) }
            lastCountdown = position.remaining
        }
    }

    func finish(completed: Bool, recovered: Bool = false, endedAt: Date? = nil) {
        guard let active, !finished else { return }
        let total = min(elapsed, Double(active.workout.duration + active.workout.preparation))
        baseline = total
        runStarted = nil
        paused = true
        finished = true
        UIApplication.shared.isIdleTimerDisabled = false
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        stopAudio()
        onFinish?(Session(id: active.id, workout: active.workout, startedAt: active.startedAt,
                          endedAt: endedAt ?? Date(), elapsed: max(0, total - Double(active.workout.preparation)),
                          completedIntervals: position.completedIntervals, completed: completed,
                          recovered: recovered ? true : nil))
        if completed && endedAt == nil && !backgrounded { speak(Workout.completeCue) }
    }

    func close() {
        active = nil
        stopAudio()
        UIApplication.shared.isIdleTimerDisabled = false
    }

    private func checkpoint() {
        guard !finished else { return }
        active?.elapsed = elapsed
        active?.savedAt = Date()
        active?.wasRunning = !paused
        onCheckpoint?(active)
    }

    private func announce() {
        guard let workout = active?.workout, let phase = position.phase else { return }
        speak(workout.announcement(for: phase))
    }

    private func speak(_ text: String) {
        guard voiceEnabled, !backgrounded else { return }
        voice.play(text)
    }

    private func stopAudio() {
        system.stop()
        alex.stop()
    }

    private func scheduleNotifications() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard let active, !paused, !finished else { return }
        let workout = active.workout
        let currentElapsed = elapsed
        var boundary: Double = 0
        var scheduled = 0
        // iOS holds at most 64 pending notifications. Refill when the app returns.
        for (index, phase) in workout.phases.enumerated() {
            let delay = boundary - currentElapsed
            if delay > 0.5 && scheduled < 60 {
                let content = UNMutableNotificationContent()
                content.title = phase.kind.rawValue
                content.body = phase.kind == .work ? ExerciseName(workout.exercises[phase.interval % workout.exercises.count]).accessibleName : "Interval \(phase.interval + 1) of \(workout.intervals)."
                content.sound = .default
                center.add(UNNotificationRequest(identifier: "phase-\(index)", content: content,
                    trigger: UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)))
                scheduled += 1
            }
            boundary += Double(phase.seconds)
        }
        let delay = boundary - currentElapsed
        if delay > 0.5 && scheduled < 60 {
            let content = UNMutableNotificationContent()
            content.title = "Workout Complete"
            content.body = workout.name
            content.sound = .default
            center.add(UNNotificationRequest(identifier: "finished", content: content,
                trigger: UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)))
        }
    }
}
