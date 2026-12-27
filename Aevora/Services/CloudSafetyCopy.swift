import Foundation

/// Local copies of the data as it was before an incoming iCloud merge changed it.
nonisolated enum CloudSafetyCopy {
    static let largeChangeCount = 20
    static let minimumInterval: TimeInterval = 86_400
    static let retention: TimeInterval = 30 * 86_400
    private static let prefix = "safety-"
    private static let suffix = ".aevora"

    /// Writes `local` when `merged` changes it: at most once a day for small merges,
    /// always for `largeChangeCount` changes or more. Returns nil when no copy is needed.
    @discardableResult
    static func writeIfNeeded(local: LocalBackup, merged: LocalBackup, directory: URL, now: Date) throws -> URL? {
        let changes = changeCount(local, merged)
        guard changes > 0 else { return nil }
        if changes < largeChangeCount, let newest = copies(in: directory).first, let date = date(of: newest),
           now.timeIntervalSince(date) < minimumInterval {
            return nil
        }
        let data = try CloudSyncV3ArchiveCodec.encodeLocalBaseline(local)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent("\(prefix)\(Int(now.timeIntervalSince1970))\(suffix)")
        try data.write(to: url, options: .atomic)
        for old in copies(in: directory).dropFirst() {
            if let date = date(of: old), now.timeIntervalSince(date) > retention {
                try? FileManager.default.removeItem(at: old)
            }
        }
        return url
    }

    /// Newest first.
    static func copies(in directory: URL) -> [URL] {
        let files = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        return files.compactMap { url in date(of: url).map { (url, $0) } }
            .sorted { $0.1 > $1.1 }
            .map(\.0)
    }

    private static func date(of url: URL) -> Date? {
        let name = url.lastPathComponent
        guard name.hasPrefix(prefix), name.hasSuffix(suffix),
              let seconds = Int(name.dropFirst(prefix.count).dropLast(suffix.count)) else { return nil }
        return Date(timeIntervalSince1970: TimeInterval(seconds))
    }

    private static func changeCount(_ local: LocalBackup, _ merged: LocalBackup) -> Int {
        func count<T: Equatable>(_ before: [T], _ after: [T], _ id: (T) -> UUID) -> Int {
            let old = Dictionary(before.map { (id($0), $0) }, uniquingKeysWith: { first, _ in first })
            let new = Dictionary(after.map { (id($0), $0) }, uniquingKeysWith: { first, _ in first })
            return new.filter { old[$0.key] != $0.value }.count + old.keys.filter { new[$0] == nil }.count
        }
        let preferences = local.workspace?.portablePreferences == merged.workspace?.portablePreferences ? 0 : 1
        return preferences
            + count(local.sessions, merged.sessions) { $0.id }
            + count(local.tasks, merged.tasks) { $0.id }
            + count(local.projects, merged.projects) { $0.id }
            + count(local.organization, merged.organization) { $0.sessionID }
            + count(local.workspace?.categories ?? [], merged.workspace?.categories ?? []) { $0.id }
            + count(local.workspace?.activities ?? [], merged.workspace?.activities ?? []) { $0.id }
            + count(local.workspace?.details ?? [], merged.workspace?.details ?? []) { $0.id }
    }
}
