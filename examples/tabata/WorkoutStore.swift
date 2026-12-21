import Foundation
import Combine

/// Local archive of workouts and sessions.
/// Every save keeps the previous file and one backup per day (14 days). An unreadable file is copied
/// to Recovery/ and the newest readable backup is loaded, so saving never stops.
@MainActor
final class WorkoutStore: ObservableObject {
    struct Archive: Codable {
        var workouts: [Workout] = [.kettlebell]
        var sessions: [Session] = []
        var active: ActiveSession?
    }

    @Published var archive = Archive()
    @Published var error: String?
    @Published var notice: String?
    private let url: URL
    private var folder: URL { url.deletingLastPathComponent() }
    private var previous: URL { folder.appending(path: "sessions.prev.json") }
    private var backups: URL { folder.appending(path: "Backups") }
    private let calendar = Calendar(identifier: .gregorian)

    init(url: URL? = nil) {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--test-workout") {
            self.url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString + "/sessions.json")
            return
        }
        #endif
        self.url = url ?? URL.applicationSupportDirectory.appending(path: "Tabata/sessions.json")
        guard FileManager.default.fileExists(atPath: self.url.path) else { return }
        if let loaded = Self.load(self.url) {
            archive = loaded
            return
        }
        // Keep the unreadable bytes, then fall back to the newest readable copy.
        let recovery = folder.appending(path: "Recovery")
        try? FileManager.default.createDirectory(at: recovery, withIntermediateDirectories: true)
        let stamp = ISO8601DateFormatter().string(from: Date()).replacingOccurrences(of: ":", with: "-")
        try? FileManager.default.copyItem(at: self.url, to: recovery.appending(path: "sessions-\(stamp).json"))
        for candidate in [previous] + backupFiles().reversed() {
            if let loaded = Self.load(candidate) {
                archive = loaded
                let date = (try? candidate.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? Date()
                notice = "Your saved data couldn’t be read, so the backup from \(date.formatted(date: .abbreviated, time: .shortened)) was restored. A copy of the unreadable file is kept on this iPhone."
                return
            }
        }
        notice = "Your saved data couldn’t be read and no backup was available. A copy of the unreadable file is kept on this iPhone."
    }

    private static func load(_ url: URL) -> Archive? {
        guard let data = try? Data(contentsOf: url),
              let loaded = try? JSONDecoder().decode(Archive.self, from: data),
              loaded.workouts.allSatisfy(\.isValid),
              loaded.active?.workout.isValid != false else { return nil }
        return loaded
    }

    private func backupFiles() -> [URL] {
        let files = (try? FileManager.default.contentsOfDirectory(at: backups, includingPropertiesForKeys: nil)) ?? []
        return files.filter { $0.pathExtension == "json" }.sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    func save() {
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(archive)
            if FileManager.default.fileExists(atPath: url.path), Self.load(url) != nil {
                try? FileManager.default.removeItem(at: previous)
                try? FileManager.default.copyItem(at: url, to: previous)
            }
            // Readable after first unlock, so checkpoints still save while the phone is locked mid-workout.
            try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            backUpDaily(data)
        } catch {
            self.error = "Your workout couldn’t be saved: \(error.localizedDescription)"
        }
    }

    private func backUpDaily(_ data: Data) {
        let day = calendar.dateComponents([.year, .month, .day], from: Date())
        let name = String(format: "sessions-%04d-%02d-%02d.json", day.year ?? 0, day.month ?? 0, day.day ?? 0)
        try? FileManager.default.createDirectory(at: backups, withIntermediateDirectories: true)
        try? data.write(to: backups.appending(path: name), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        for old in backupFiles().dropLast(14) { try? FileManager.default.removeItem(at: old) }
    }

    var latestBackup: Date? {
        backupFiles().last.flatMap { try? $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate }
    }

    /// Complete archive as JSON, for export.
    func exportData() -> Data? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try? encoder.encode(archive)
    }

    func record(_ session: Session) {
        guard !archive.sessions.contains(where: { $0.id == session.id }) else { return }
        archive.sessions.insert(session, at: 0)
        archive.active = nil
        save()
    }

    func setKettlebell(_ kg: Double?, workout id: UUID) {
        guard let index = archive.workouts.firstIndex(where: { $0.id == id }) else { return }
        archive.workouts[index].kettlebellKg = kg
        save()
    }
}
