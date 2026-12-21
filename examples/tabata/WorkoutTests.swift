import Testing
@testable import TabataKit

@Test func kettlebell() {
    let w = Workout.kettlebell
    #expect(w.isValid && w.intervals == 20 && w.duration == 1180)
    #expect(w.phases.filter { $0.kind == .rest }.count == 19)
    #expect(w.phases.last?.kind == .work)
    #expect(Workout.countdownCue == "3, 2, 1")
}

@Test func boundaries() {
    let w = Workout.kettlebell
    func at(_ seconds: Double) -> WorkoutPosition { WorkoutPosition(workout: w, elapsed: seconds) }
    #expect(at(0).phase?.kind == .prepare)
    #expect(at(5).phase?.kind == .work)
    #expect(at(44.9).remaining == 1)
    #expect(at(45).phase?.kind == .rest)
    #expect(at(65.2).phase?.interval == 1)
    #expect(at(1185).phase == nil)
    #expect(at(1185).completedIntervals == 20)
}

@Test func voiceMatchesWorkout() {
    let w = Workout.kettlebell
    #expect(w.announcement(for: w.phases[1]) == "Swing. Go!")
    #expect(w.announcement(for: w.phases[2]) == "Rest. Next up, Goblet squat.")
    #expect(w.announcement(for: w.phases[3]) == "Goblet squat. Go!")
}
