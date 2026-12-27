#if !SWIFT_PACKAGE
import Foundation
import Testing
@testable import Aevora

struct CloudSafetyCopyTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent("CloudSafetyCopyTests-\(UUID().uuidString)", isDirectory: true)

    private func archive(_ names: [UUID: String]) -> LocalBackup {
        LocalBackup(sessions: [], tasks: [], projects: names.map { .init(id: $0.key, name: $0.value) },
                    organization: [],
                    preferences: .init(focusMinutes: 25, breakMinutes: 5, appearanceMode: 0,
                                       dailyGoalMinutes: 0, autoStartBreak: false,
                                       autoStartFocus: false, immersionAutomatically: false))
    }

    private func write(_ local: LocalBackup, _ merged: LocalBackup, after seconds: TimeInterval = 0) throws -> URL? {
        try CloudSafetyCopy.writeIfNeeded(local: local, merged: merged, directory: directory,
                                          now: now.addingTimeInterval(seconds))
    }

    @Test func smallMergeWritesOneCopyPerDay() throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let id = UUID()
        #expect(try write(archive([id: "a"]), archive([id: "b"])) != nil)
        #expect(try write(archive([id: "b"]), archive([id: "c"]), after: 3_600) == nil)
        #expect(try write(archive([id: "c"]), archive([id: "d"]), after: 86_401) != nil)
    }

    @Test func largeMergeAlwaysWrites() throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let ids = (0..<20).map { _ in UUID() }
        let before = archive(Dictionary(uniqueKeysWithValues: ids.map { ($0, "a") }))
        let after = archive(Dictionary(uniqueKeysWithValues: ids.map { ($0, "b") }))
        _ = try write(before, after)
        #expect(try write(before, after, after: 3_600) != nil)
    }

    @Test func unchangedMergeWritesNothing() throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let same = archive([UUID(): "a"])
        #expect(try write(same, same) == nil)
        #expect(CloudSafetyCopy.copies(in: directory).isEmpty)
    }

    @Test func copiesOlderThanThirtyDaysArePruned() throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let id = UUID()
        let old = try #require(try write(archive([id: "a"]), archive([id: "b"])))
        let recent = try #require(try write(archive([id: "b"]), archive([id: "c"]), after: 31 * 86_400))
        #expect(!FileManager.default.fileExists(atPath: old.path))
        #expect(CloudSafetyCopy.copies(in: directory).map(\.lastPathComponent) == [recent.lastPathComponent])
    }

    @Test func copyDecodesToTheLocalState() throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let id = UUID()
        let local = archive([id: "avant"])
        let url = try #require(try write(local, archive([id: "après"])))
        let restored = try CloudSyncV3ArchiveCodec.decodeLocalBaseline(Data(contentsOf: url))
        #expect(restored.projects.map(\.name) == ["avant"])
    }
}
#endif
