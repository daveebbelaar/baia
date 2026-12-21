import Foundation

struct Workout: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var exercises: [String]
    var work: Int
    var rest: Int
    var rounds: Int
    var preparation = 5
    var finalRest = true
    var source: String?
    /// Kettlebell weight used, remembered per workout. Added in build 10; nil in older data.
    var kettlebellKg: Double?

    var intervals: Int { exercises.count * rounds }
    var duration: Int { intervals * (work + rest) - (finalRest ? 0 : rest) }
    var isValid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !exercises.isEmpty && exercises.count <= 30 &&
        exercises.allSatisfy { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } &&
        (1...600).contains(work) && (0...600).contains(rest) &&
        (1...100).contains(rounds) && intervals <= 200 && (0...30).contains(preparation)
    }

    static let kettlebell = Workout(
        name: "Single kettlebell", exercises: [
            "Swing", "Goblet squat", "Single-leg RDL (Right)", "Single-leg RDL (Left)",
            "Strict press (Right)", "Strict press (Left)", "Ballistic row", "Goblet curl",
            "Overhead tricep extension", "Crush push-ups"
        ], work: 40, rest: 20, rounds: 2, finalRest: false,
        source: "https://www.youtube.com/watch?v=ptdB52ggDvo"
    )
    static let custom = Workout(name: "Custom timer", exercises: ["Work"], work: 40, rest: 20, rounds: 10)
    static let emom = Workout(name: "Every minute", exercises: ["Complete your reps"], work: 60, rest: 0, rounds: 10)

    var phases: [Phase] {
        guard isValid else { return [] }
        var result: [Phase] = []
        if preparation > 0 { result.append(Phase(kind: .prepare, seconds: preparation, interval: 0)) }
        for index in 0..<intervals {
            result.append(Phase(kind: .work, seconds: work, interval: index))
            if rest > 0 && (finalRest || index < intervals - 1) {
                result.append(Phase(kind: .rest, seconds: rest, interval: index))
            }
        }
        return result
    }

    static let countdownCue = "3, 2, 1"
    static let completeCue = "Workout complete. Great work."

    func announcement(for phase: Phase) -> String {
        switch phase.kind {
        case .prepare: return "Get ready. First up, \(spoken(0))."
        case .work: return "\(spoken(phase.interval)). Go!"
        case .rest:
            let next = phase.interval + 1
            return next < intervals ? "Rest. Next up, \(spoken(next))." : "Final rest."
        }
    }

    /// Saved presets may use an older side format; both speak the same way and share a clip.
    private func spoken(_ index: Int) -> String {
        ExerciseName(exercises[index % exercises.count]).accessibleName
    }
}

struct Phase: Equatable {
    enum Kind: String { case prepare = "Get Ready", work = "Work", rest = "Rest" }
    var kind: Kind
    var seconds: Int
    var interval: Int
}

/// All timing derives from elapsed time, never from the number of timer callbacks.
struct WorkoutPosition: Equatable {
    var phase: Phase?
    var phaseIndex: Int
    var remaining: Int
    var progress: Double
    var completedIntervals: Int

    init(workout: Workout, elapsed: TimeInterval) {
        var offset = max(0, elapsed)
        let phases = workout.phases
        var completed = 0
        for (index, phase) in phases.enumerated() {
            if offset < Double(phase.seconds) {
                self.phase = phase
                phaseIndex = index
                remaining = Int(ceil(Double(phase.seconds) - offset))
                progress = offset / Double(phase.seconds)
                completedIntervals = completed
                return
            }
            offset -= Double(phase.seconds)
            if phase.kind == .work { completed += 1 }
        }
        phase = nil
        phaseIndex = phases.count
        remaining = 0
        progress = 1
        completedIntervals = completed
    }
}

struct Session: Codable, Identifiable {
    var id: UUID
    var workout: Workout
    var startedAt: Date
    var endedAt: Date
    var elapsed: TimeInterval
    var completedIntervals: Int
    var completed: Bool
    /// Restored after the app stopped while running; time is credited only up to the last checkpoint.
    var recovered: Bool?
}

struct ActiveSession: Codable {
    var id = UUID()
    var workout: Workout
    var startedAt = Date()
    var elapsed: TimeInterval = 0
    var savedAt: Date?
    var wasRunning: Bool?
}

func clockText(_ seconds: Int) -> String {
    String(format: "%02d:%02d", max(0, seconds) / 60, max(0, seconds) % 60)
}

// Older saved presets used a middle dot before the side. Interpret that format
// at display time, preserving saved workouts, sessions and matching audio cues.
struct ExerciseName {
    let title: String
    let side: String?

    init(_ value: String) {
        for side in ["Right", "Left"] {
            for suffix in [" (\(side))", " \u{00B7} \(side.lowercased())"] {
                if value.hasSuffix(suffix) {
                    self.title = String(value.dropLast(suffix.count))
                    self.side = side
                    return
                }
            }
        }
        title = value
        side = nil
    }

    var accessibleName: String { side.map { "\(title), \($0)" } ?? title }
}

func kgText(_ value: Double) -> String {
    value.rounded() == value ? "\(Int(value)) kg" : String(format: "%.1f kg", value)
}
