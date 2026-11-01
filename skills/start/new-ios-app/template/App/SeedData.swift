import Foundation
import SwiftData

/// Sample data for snapshots and UI tests (`-APP_SEED 1`). Fills an empty
/// database only. Grow it with the app: long and short titles, every state,
/// dates in the past and future, and only what a person can make in the app.
enum SeedData {
    static func fillIfEmpty(_ context: ModelContext) {
        let count = (try? context.fetchCount(FetchDescriptor<Item>())) ?? 0
        guard count == 0 else { return }
        let now = Date.now
        let samples: [(String, Bool)] = [
            ("Book the dentist", false),
            ("Call Mom back about the weekend plans and who brings dessert", false),
            ("Water the plants", true),
            ("Renew passport", false),
            ("Pay rent", true),
        ]
        for (offset, sample) in samples.enumerated() {
            context.insert(Item(title: sample.0, isDone: sample.1,
                                createdAt: now.addingTimeInterval(Double(-offset) * 3600)))
        }
        try? context.save()
    }
}
