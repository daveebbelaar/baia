import Testing
import RoundsKit

@Test func workoutBoundaries() {
    #expect((0...3).map(Interval.at) == [.countdown, .countdown, .countdown, .squat])
    #expect(Interval.at(22) == .squat)
    #expect(Interval.at(23) == .rest)
    #expect(Interval.at(32) == .rest)
    #expect(Interval.at(33) == .swing)
    #expect(Interval.at(52) == .swing)
    #expect(Interval.at(53) == .done)
    #expect(Interval.at(600) == .done)
}
