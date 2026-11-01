import Foundation
import SwiftData

/// The main thing people make in the app. Rename it to the brief's main type.
/// A new property needs a default value, so databases from older builds still open.
@Model
final class Item {
    var title: String = ""
    var isDone: Bool = false
    var createdAt: Date = Date.now

    init(title: String, isDone: Bool = false, createdAt: Date = .now) {
        self.title = title
        self.isDone = isDone
        self.createdAt = createdAt
    }
}

/// The tabs. SnapshotTests and `-APP_TAB` use the raw values.
enum AppTab: String, CaseIterable, Identifiable {
    case items
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .items: "Items"
        case .settings: "Settings"
        }
    }

    var symbol: String {
        switch self {
        case .items: "checklist"
        case .settings: "gearshape"
        }
    }
}
