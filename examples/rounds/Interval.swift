public enum Interval: Int, CaseIterable {
    case ready, countdown, squat, rest, swing, done

    public var end: Int { [0, 3, 23, 33, 53, 53][rawValue] }
    public var length: Int { end - (Interval(rawValue: rawValue - 1)?.end ?? 0) }

    public static func at(_ elapsed: Int) -> Interval {
        allCases.first { elapsed < $0.end } ?? .done
    }
}
