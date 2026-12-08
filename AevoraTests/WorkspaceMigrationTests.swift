import Foundation
import SwiftData
import Testing
#if SWIFT_PACKAGE
@testable import AevoraCore
#else
@testable import Aevora
#endif

@Suite @MainActor
struct WorkspaceMigrationTests {
    private func container() throws -> ModelContainer {
        try ModelContainer(for: Schema(versionedSchema: PomodoroSchemaV3.self),
                           migrationPlan: PomodoroMigrationPlan.self,
                           configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    }

    @Test func migratesV2WithoutChangingLegacyRecordsAndReopensV3() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("legacy.store")
        let id = UUID(), taskID = UUID(), projectID = UUID()
        func seed() throws {
            let old = try ModelContainer(for: Schema(versionedSchema: PomodoroSchemaV2.self),
                                         configurations: ModelConfiguration(url: url, cloudKitDatabase: .none))
            old.mainContext.insert(PomodoroSession(title: "Compta", startedAt: .distantPast, durationMinutes: 37, sessionID: id))
            old.mainContext.insert(FocusProject(id: projectID, name: "Projet historique"))
            old.mainContext.insert(FocusTask(id: taskID, title: "Tâche", projectID: projectID, estimatedSessions: 9))
            old.mainContext.insert(SessionOrganization(sessionID: id, taskID: taskID, projectID: projectID,
                                                      projectName: "Projet historique", deletedAt: Date(timeIntervalSince1970: 123)))
            try old.mainContext.save()
        }
        try seed()
        func migrate() throws {
            let store = try ModelContainer(for: Schema(versionedSchema: PomodoroSchemaV3.self),
                                           migrationPlan: PomodoroMigrationPlan.self,
                                           configurations: ModelConfiguration(url: url, cloudKitDatabase: .none))
            #expect(try store.mainContext.fetch(FetchDescriptor<PomodoroSession>()).first?.sessionID == id)
            #expect(try store.mainContext.fetch(FetchDescriptor<FocusTask>()).first?.estimatedSessions == 9)
            #expect(try store.mainContext.fetch(FetchDescriptor<SessionOrganization>()).first?.deletedAt != nil)
            store.mainContext.insert(FocusCategory(name: "Études"))
            try store.mainContext.save()
        }
        try migrate()
        let reopened = try ModelContainer(for: Schema(versionedSchema: PomodoroSchemaV3.self),
                                           migrationPlan: PomodoroMigrationPlan.self,
                                           configurations: ModelConfiguration(url: url, cloudKitDatabase: .none))
        #expect(try reopened.mainContext.fetchCount(FetchDescriptor<FocusCategory>()) == 1)
    }

    @Test func extendedArchiveRoundTripsAndMergesNotesWithoutDroppingLocalData() throws {
        let store = try container()
        let category = FocusCategory(name: "Études")
        let activity = FocusActivity(name: "Comptabilité", categoryID: category.id, aliases: ["Compta"])
        let id = UUID()
        store.mainContext.insert(category); store.mainContext.insert(activity)
        store.mainContext.insert(PomodoroSession(title: "Compta", startedAt: .now, durationMinutes: 25, sessionID: id))
        try WorkspaceStore.stage(.init(id: id, notes: "A\n=SUM(1,2) 🧠", categoryID: category.id,
                                      categoryName: category.name, activityID: activity.id, activityName: activity.name), in: store.mainContext)
        try store.mainContext.save()
        let archive = try BackupStore.snapshot(in: store.mainContext)
        #expect(archive.formatVersion == 2)
        #expect(try LocalBackup.decode(archive.encoded()) == archive)
        let cloudArchive = try archive.encodedCloudArchive()
        let readableArchive = try archive.encoded()
        #expect(cloudArchive.count < readableArchive.count)
        #expect(try LocalBackup.decode(cloudArchive) == archive)
        let destination = try container()
        try BackupStore.apply(archive, container: destination, preferences: false)
        #expect(try WorkspaceStore.detail(id, in: destination.mainContext).notes == "A\n=SUM(1,2) 🧠")
        let sessions = try destination.mainContext.fetch(FetchDescriptor<PomodoroSession>())
        let csv = HistoryExport.csv(sessions: sessions)
        #expect(csv.hasPrefix("identifiant,titre,debut,duree_minutes,projet\r\n"))
        #expect(!csv.contains("SUM(1,2)"))
        let base = CloudMerge.prepare(archive)
        var remote = base
        remote.workspace?.details[0].notes = "Remote"
        let merged = try CloudMerge.merge(local: base, remote: remote, baseline: base)
        #expect(merged.conflicts.isEmpty)
        #expect(merged.archive.workspace?.details.first?.notes == "Remote")
        #expect(WorkspaceStore.suggestions("compta", activities: [activity]).map(\.id) == [activity.id])
    }

    @Test func portablePreferencesMergePerKeyAndNeverCopyPermissionsOrOptOuts() throws {
        let localName = "PortableLocal.\(UUID())", remoteName = "PortableRemote.\(UUID())"
        let local = try #require(UserDefaults(suiteName: localName))
        let remote = try #require(UserDefaults(suiteName: remoteName))
        defer { local.removePersistentDomain(forName: localName); remote.removePersistentDomain(forName: remoteName) }
        local.set(false, forKey: "calendarEnabled"); remote.set(true, forKey: "calendarEnabled")
        local.set(false, forKey: "activeSessionSharingEnabled"); remote.set(true, forKey: "activeSessionSharingEnabled")
        local.set("20,30,60,90", forKey: "focusDurationPresets.v1")
        remote.set("17,42", forKey: "focusDurationPresets.v1")
        remote.set("1,7", forKey: "restWeekdays.v1")
        remote.set(try JSONEncoder().encode([FocusProfile(id: "custom", name: "Study", focusMinutes: 47, breakMinutes: 7)]),
                   forKey: "focusProfiles.v1")
        let values = try PortablePreferences.snapshot(remote)
        #expect(values["calendarEnabled"] == nil && values["activeSessionSharingEnabled"] == nil)
        try PortablePreferences.apply(values, to: local)
        #expect(local.bool(forKey: "calendarEnabled") == false)
        #expect(local.bool(forKey: "activeSessionSharingEnabled") == false)
        #expect(local.string(forKey: "focusDurationPresets.v1") == "17,42")
        #expect(local.string(forKey: "restWeekdays.v1") == "1,7")
        #expect(FocusProfile.read(local.data(forKey: "focusProfiles.v1") ?? Data()).first?.focusMinutes == 47)
        let store = try container()
        var base = try BackupStore.snapshot(in: store.mainContext, defaults: local)
        var ours = base, theirs = base
        local.set("10,50", forKey: "focusDurationPresets.v1")
        remote.set("30,90", forKey: "focusDurationPresets.v1")
        ours.workspace?.portablePreferences = try PortablePreferences.snapshot(local)
        theirs.workspace?.portablePreferences = try PortablePreferences.snapshot(remote)
        #expect(!(try CloudMerge.merge(local: ours, remote: theirs, baseline: base).conflicts.isEmpty))
        base.workspace = nil; base.formatVersion = 1
        #expect(try LocalBackup.decode(base.encoded()).workspace == nil)
    }

    @Test func calendarStatusesRoundTripAndResumeMergeWithoutDuplicates() throws {
        let source = try container()
        let destination = try container()
        let defaultsName = "CalendarArchive.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: defaultsName))
        defer { defaults.removePersistentDomain(forName: defaultsName) }
        let states = ["notAdded", "pending", "confirmed", "uncertain", "failed", "missing", "added", "unverifiable"]
        for state in states {
            let id = UUID()
            source.mainContext.insert(PomodoroSession(title: state, startedAt: .distantPast, durationMinutes: 20, sessionID: id))
            try WorkspaceStore.stage(.init(id: id, notes: "Local note", calendarState: state), in: source.mainContext)
        }
        try source.mainContext.save()
        let original = try BackupStore.snapshot(in: source.mainContext, defaults: defaults)
        let copy = try LocalBackup.decode(original.encoded())
        var remote = copy
        remote.workspace?.details[0].notes = "Remote note"
        var local = copy
        local.sessions[1].title = "Local edit"
        let merged = try CloudMerge.merge(local: local, remote: remote, baseline: copy)
        #expect(merged.conflicts.isEmpty)
        #expect(merged.archive.sessions[1].title == "Local edit")
        #expect(merged.archive.workspace?.details[0].notes == "Remote note")
        for _ in 0..<2 { try BackupStore.apply(merged.archive, container: destination, preferences: false) }
        let restored = try BackupStore.snapshot(in: destination.mainContext, defaults: defaults)
        #expect(restored.sessions.count == states.count)
        #expect(Set(restored.workspace?.details.map(\.calendarState) ?? []) == Set(states))
        #expect(try BackupStore.snapshot(in: source.mainContext, defaults: defaults) == original)
        var invalid = copy
        invalid.workspace?.details[0].calendarState = "unknown"
        #expect(throws: LocalBackup.BackupError.self) { try invalid.validate() }
        invalid = copy
        invalid.workspace?.details[0].activityID = UUID()
        #expect(throws: LocalBackup.BackupError.self) { try invalid.validate() }
    }

    @Test func focusDurationConflictShowsValuesAndResolvesOnlyChosenPreference() throws {
        func value(_ minutes: Int) throws -> Data {
            try PropertyListSerialization.data(fromPropertyList: ["focusMinutes": minutes], format: .binary, options: 0)
        }
        let store = try container()
        let defaultsName = "FocusConflict.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: defaultsName))
        defer { defaults.removePersistentDomain(forName: defaultsName) }
        var base = try BackupStore.snapshot(in: store.mainContext, defaults: defaults)
        base.workspace?.portablePreferences = ["focusMinutes": try value(15)]
        var local = base, remote = base
        local.workspace?.portablePreferences?["focusMinutes"] = try value(20)
        remote.workspace?.portablePreferences?["focusMinutes"] = try value(25)
        let conflict = try CloudMerge.merge(local: local, remote: remote, baseline: base)
        let detail = try #require(conflict.conflictDetails.first)
        #expect(!detail.title.contains("focusMinutes"))
        #expect(detail.localSummary == "20 min")
        #expect(detail.remoteSummary == "25 min")
        for preferRemote in [false, true] {
            let result = try CloudMerge.merge(local: local, remote: remote, baseline: base, preferRemote: preferRemote)
            let data = try #require(result.archive.workspace?.portablePreferences?["focusMinutes"])
            #expect(try PortablePreferences.decoded(data, key: "focusMinutes") as? Int == (preferRemote ? 25 : 20))
        }
    }

    @Test func staleNoteEditorCannotOverwriteAnotherConfirmedEdit() throws {
        let store = try container()
        let id = UUID()
        let session = PomodoroSession(title: "Work", startedAt: .distantPast, durationMinutes: 25, sessionID: id)
        store.mainContext.insert(session)
        let original = WorkspaceArchive.Detail(id: id, notes: "Original")
        try WorkspaceStore.stage(original, in: store.mainContext); try store.mainContext.save()
        var newer = original; newer.notes = "Confirmed elsewhere"
        try WorkspaceStore.stage(newer, in: store.mainContext); try store.mainContext.save()
        #expect(throws: LocalBackup.BackupError.self) {
            try WorkspaceStore.editHistory(session: session, title: "Work", date: .distantPast, minutes: 30,
                                           taskID: nil, projectID: nil, detail: original,
                                           in: store.mainContext, expectedDetail: original)
        }
        #expect(try WorkspaceStore.detail(id, in: store.mainContext).notes == "Confirmed elsewhere")
        #expect(session.durationMinutes == 25)
    }

    @Test func invalidWorkspaceCannotMutateStore() throws {
        let store = try container()
        var archive = try BackupStore.snapshot(in: store.mainContext)
        archive.workspace?.activities = [.init(id: UUID(), name: "Missing category", categoryID: UUID())]
        #expect(throws: LocalBackup.BackupError.self) {
            try BackupStore.apply(archive, container: store, preferences: true)
        }
        #expect(try store.mainContext.fetchCount(FetchDescriptor<FocusActivity>()) == 0)
    }

    @Test func historyEditFailureRollsBackIdentityAndMetadataAndRetryChangesAggregates() throws {
        enum Failure: Error { case disk }
        let store = try container()
        let session = PomodoroSession(title: "Original", startedAt: .distantPast, durationMinutes: 25)
        store.mainContext.insert(session); try store.mainContext.save()
        let detail = WorkspaceArchive.Detail(id: UUID(), notes: "Private")
        #expect(throws: Failure.self) {
            try WorkspaceStore.editHistory(session: session, title: "Edited", date: Date(timeIntervalSince1970: 100),
                                           minutes: 45, taskID: nil, projectID: nil, detail: detail, in: store.mainContext,
                                           save: { _ in throw Failure.disk })
        }
        #expect(session.sessionID == nil)
        #expect(session.title == "Original" && session.durationMinutes == 25)
        try WorkspaceStore.editHistory(session: session, title: "Edited", date: Date(timeIntervalSince1970: 100),
                                       minutes: 45, taskID: nil, projectID: nil, detail: detail, in: store.mainContext)
        let id = try #require(session.sessionID)
        #expect(try WorkspaceStore.detail(id, in: store.mainContext).notes == "Private")
        #expect(session.durationMinutes == 45)
        #expect(try store.mainContext.fetchCount(FetchDescriptor<PomodoroSession>()) == 1)
        #expect(try WorkspaceStore.detail(id, in: store.mainContext).originalMinutes == 25)
    }
}

#if !SWIFT_PACKAGE
@Suite @MainActor
struct ManualSessionTests {
    @Test func acceptsCompletedSessionAndKeepsNotesPrivateFromCSV() throws {
        let store = try ModelContainer(for: Schema(versionedSchema: PomodoroSchemaV3.self), configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let project = FocusProject(name: "Projet choisi")
        store.mainContext.insert(project)
        try store.mainContext.save()

        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let start = now.addingTimeInterval(-90 * 60)
        let id = UUID()
        let defaultsName = "ManualSessionTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: defaultsName))
        defer { defaults.removePersistentDomain(forName: defaultsName) }
        let timer = TimerSessionModel(defaults: defaults, now: now)
        let activeID = try #require(timer.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "Active", calendarIdentifier: "", now: now))
        let activeDeadline = timer.deadline
        let activeGeneration = timer.transitionGeneration
        try ManualSessionStore.save(id: id, title: "Session manuelle", start: start, minutes: 45,
                                   projectID: project.id, notes: "Note privée", container: store, now: now)
        #expect(timer.sessionID == activeID)
        #expect(timer.state == .focusing)
        #expect(timer.deadline == activeDeadline)
        #expect(timer.transitionGeneration == activeGeneration)
        #expect(timer.completedFocusCount == 0)

        let context = ModelContext(store)
        let session = try #require(context.fetch(FetchDescriptor<PomodoroSession>()).first)
        #expect(session.sessionID == id)
        #expect(session.title == "Session manuelle")
        #expect(session.startedAt == start)
        #expect(session.durationMinutes == 45)
        #expect(try context.fetch(FetchDescriptor<SessionOrganization>()).first?.projectName == "Projet choisi")
        #expect(try WorkspaceStore.detail(id, in: context).notes == "Note privée")

        let organization = try context.fetch(FetchDescriptor<SessionOrganization>())
        let csv = HistoryExport.csv(records: HistoryExport.records(sessions: [session], organization: organization))
        #expect(csv.contains("Session manuelle"))
        #expect(csv.contains("Projet choisi"))
        #expect(!csv.contains("Note privée"))
        #expect(HistorySummary(sessions: [session], interval: DateInterval(start: start.addingTimeInterval(-1), end: now)).minutes == 45)
    }

    @Test func rejectsFutureStartAndSessionEndingAfterNow() throws {
        let store = try ModelContainer(for: Schema(versionedSchema: PomodoroSchemaV3.self), configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        #expect(throws: (any Error).self) {
            try ManualSessionStore.save(id: UUID(), title: "Future", start: now.addingTimeInterval(60), minutes: 1,
                                        projectID: nil, notes: "", container: store, now: now)
        }
        #expect(throws: (any Error).self) {
            try ManualSessionStore.save(id: UUID(), title: "Inachevée", start: now.addingTimeInterval(-30), minutes: 1,
                                        projectID: nil, notes: "", container: store, now: now)
        }
        #expect(try ModelContext(store).fetch(FetchDescriptor<PomodoroSession>()).isEmpty)
    }

    @Test func savesAndRetriesWithoutDuplicates() throws {
        let store = try ModelContainer(for: Schema(versionedSchema: PomodoroSchemaV3.self), configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let project = FocusProject(name: "Project")
        store.mainContext.insert(project)
        try store.mainContext.save()
        let id = UUID(), now = Date(), start = now.addingTimeInterval(-3600)
        for _ in 0..<2 {
            try ManualSessionStore.save(id: id, title: "Work", start: start, minutes: 30, projectID: project.id, notes: "Note", container: store, now: now)
        }
        let check = ModelContext(store)
        #expect(try check.fetch(FetchDescriptor<PomodoroSession>()).count == 1)
        #expect(try check.fetch(FetchDescriptor<SessionOrganization>()).first?.projectID == project.id)
        #expect(try WorkspaceStore.detail(id, in: check).notes == "Note")
    }

    @Test func rejectsUnfinishedAndRollsBackFailedSave() throws {
        let store = try ModelContainer(for: Schema(versionedSchema: PomodoroSchemaV3.self), configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let now = Date()
        #expect(throws: (any Error).self) {
            try ManualSessionStore.save(id: UUID(), title: "Work", start: now, minutes: 1, projectID: nil, notes: "", container: store, now: now)
        }
        #expect(throws: (any Error).self) {
            try ManualSessionStore.save(id: UUID(), title: "Work", start: now.addingTimeInterval(-3600), minutes: 0, projectID: nil, notes: "", container: store, now: now)
        }
        let pending = FocusProject(name: "Unsaved")
        store.mainContext.insert(pending)
        enum Failure: Error { case save }
        #expect(throws: (any Error).self) {
            try ManualSessionStore.save(id: UUID(), title: "Work", start: now.addingTimeInterval(-3600), minutes: 20, projectID: nil, notes: "Note", container: store, now: now, save: { _ in throw Failure.save })
        }
        #expect(try ModelContext(store).fetch(FetchDescriptor<PomodoroSession>()).isEmpty)
        #expect(try ModelContext(store).fetch(FetchDescriptor<SessionDetail>()).isEmpty)
        #expect(store.mainContext.hasChanges)
    }
}
#endif
