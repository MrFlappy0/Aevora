import Foundation
import SwiftData
import Testing
#if SWIFT_PACKAGE
@testable import AevoraCore
#else
@testable import Aevora
#endif

@Suite @MainActor
struct OrganizationDataTests {
    private func container() throws -> ModelContainer {
        try ModelContainer(for: Schema(versionedSchema: PomodoroSchemaV2.self),
                           migrationPlan: PomodoroMigrationPlan.self,
                           configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    }

    @Test func migratesUnversionedLegacyStoreWithoutLosingIdentityOrMinutes() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("history.store")
        let id = UUID()
        func createLegacy() throws {
            let legacy = try ModelContainer(for: PomodoroSession.self,
                                            configurations: ModelConfiguration(url: url, cloudKitDatabase: .none))
            legacy.mainContext.insert(PomodoroSession(title: "Ancienne session", startedAt: Date(timeIntervalSince1970: 100), durationMinutes: 37, sessionID: id))
            legacy.mainContext.insert(PomodoroSession(title: "Sans identité", startedAt: Date(timeIntervalSince1970: 200), durationMinutes: 12))
            try legacy.mainContext.save()
        }
        try createLegacy()
        let migrated = try ModelContainer(for: Schema(versionedSchema: PomodoroSchemaV2.self),
                                          migrationPlan: PomodoroMigrationPlan.self,
                                          configurations: ModelConfiguration(url: url, cloudKitDatabase: .none))
        let sessions = try migrated.mainContext.fetch(FetchDescriptor<PomodoroSession>())
        #expect(sessions.count == 2)
        #expect(sessions.first { $0.sessionID == id }?.durationMinutes == 37)
        #expect(sessions.first { $0.title == "Sans identité" }?.sessionID == nil)
        migrated.mainContext.insert(FocusProject(name: "Nouveau projet"))
        try migrated.mainContext.save()
        #expect(try migrated.mainContext.fetchCount(FetchDescriptor<FocusProject>()) == 1)
    }

    @Test func titleCorrectionFailureRestoresOnlyTitleAndRetryPersists() throws {
        enum Failure: Error { case disk }
        let container = try container()
        let context = container.mainContext
        let id = UUID()
        let original = PomodoroSession(title: "Original", startedAt: .now, durationMinutes: 25, sessionID: id)
        context.insert(original)
        try context.save()
        #expect(throws: Failure.self) {
            try OrganizationStore.correctTitle("Nouveau", session: original, in: context, save: { _ in throw Failure.disk })
        }
        #expect(original.title == "Original")
        try OrganizationStore.correctTitle("  Nouveau  ", session: original, in: context)
        let fetched = try ModelContext(container).fetch(FetchDescriptor<PomodoroSession>())
        #expect(fetched.first?.title == "Nouveau")
        #expect(fetched.first?.sessionID == id)
        #expect(fetched.first?.durationMinutes == 25)
        #expect(HistoryExport.csv(sessions: fetched).contains("Nouveau"))
        #expect(!HistoryExport.csv(sessions: fetched).contains("Original"))
    }

    @Test func taskAndProjectRenamePreserveSessionAndDeletionIsRecoverable() throws {
        let container = try container()
        let context = container.mainContext
        let project = FocusProject(name: "Projet initial")
        let task = FocusTask(title: "Tâche initiale", projectID: project.id, estimatedSessions: 3)
        let session = PomodoroSession(title: task.title, startedAt: .now, durationMinutes: 25, sessionID: UUID())
        context.insert(project); context.insert(task); context.insert(session)
        try context.save()
        try OrganizationStore.capture(sessionID: #require(session.sessionID), task: task, in: context)
        task.title = "Renommée"; project.name = "Projet renommé"
        try context.save()
        let entries = try context.fetch(FetchDescriptor<SessionOrganization>())
        #expect(entries.first?.projectName == "Projet initial")
        #expect(session.title == "Tâche initiale")
        #expect(HistoryProjectSummary.summaries(sessions: [session], organization: entries).first?.minutes == 25)
        try OrganizationStore.setDeleted(true, session: session, in: context)
        #expect(HistoryProjectSummary.summaries(sessions: [session], organization: entries).isEmpty)
        try OrganizationStore.setDeleted(false, session: session, in: context)
        #expect(HistoryProjectSummary.summaries(sessions: [session], organization: entries).first?.count == 1)
        #expect(task.estimatedSessions == 3)
        #expect(session.durationMinutes == 25)
    }

    @Test func deletionFailureAndProjectCorrectionPreserveMeasuredFields() throws {
        enum Failure: Error { case disk }
        let container = try container()
        let context = container.mainContext
        let session = PomodoroSession(title: "Original", startedAt: Date(timeIntervalSince1970: 100), durationMinutes: 37)
        let project = FocusProject(name: "Projet corrigé")
        context.insert(session); context.insert(project)
        try context.save()
        #expect(throws: Failure.self) {
            try OrganizationStore.setDeleted(true, session: session, in: context, save: { _ in throw Failure.disk })
        }
        #expect(session.sessionID == nil)
        #expect(try context.fetch(FetchDescriptor<SessionOrganization>()).isEmpty)
        #expect(throws: Failure.self) {
            try OrganizationStore.correctHistory("Nouveau", projectChoice: project.id.uuidString,
                                                  session: session, in: context, save: { _ in throw Failure.disk })
        }
        #expect(session.title == "Original")
        #expect(session.sessionID == nil)
        try OrganizationStore.correctHistory("Nouveau", projectChoice: project.id.uuidString, session: session, in: context)
        let entries = try context.fetch(FetchDescriptor<SessionOrganization>())
        #expect(entries.first?.projectID == project.id)
        #expect(session.startedAt == Date(timeIntervalSince1970: 100))
        #expect(session.durationMinutes == 37)
        let export = HistoryExport.csv(records: HistoryExport.records(sessions: [session], organization: entries))
        #expect(export.contains("Projet corrigé"))
        try OrganizationStore.setDeleted(true, session: session, in: context)
        #expect(HistoryExport.records(sessions: [session], organization: entries).isEmpty)
        let snapshot = try BackupStore.snapshot(in: context, defaults: #require(UserDefaults(suiteName: UUID().uuidString)))
        #expect(snapshot.sessions.count == 1)
        #expect(snapshot.organization.first?.deletedAt != nil)
    }

    @Test func monthChartIncludesCalendarDaysAndExcludesUpperBoundary() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Paris"))
        let now = try #require(ISO8601DateFormatter().date(from: "2026-03-29T12:00:00Z"))
        let interval = try #require(HistoryPeriod.month.dateInterval(now: now, calendar: calendar))
        let sessions = [
            PomodoroSession(title: "Mars", startedAt: interval.start, durationMinutes: 25),
            PomodoroSession(title: "Avril", startedAt: interval.end, durationMinutes: 100)
        ]
        let days = HistoryDaySummary.days(sessions: sessions, interval: interval, calendar: calendar)
        #expect(days.count == 31)
        #expect(days.reduce(0) { $0 + $1.minutes } == 25)
        #expect(Set(days.map(\.id)).count == 31)
    }

    @Test func backupRoundTripMergeConflictAndUndoOnPopulatedStore() throws {
        let source = try container()
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        let context = source.mainContext
        context.insert(PomodoroSession(title: "Ancienne", startedAt: .now, durationMinutes: 25))
        context.insert(FocusProject(name: "Projet"))
        try context.save()
        let before = try BackupStore.snapshot(in: context, defaults: defaults)
        let decoded = try LocalBackup.decode(before.encoded())
        #expect(decoded == before)
        #expect(try BackupStore.snapshot(in: context, defaults: defaults) == before)
        let destination = try container()
        try BackupStore.apply(decoded, container: destination, defaults: defaults, preferences: true)
        #expect(try BackupStore.snapshot(in: ModelContext(destination), defaults: defaults) == before)
        var incoming = before
        incoming.sessions[0].title = "Correction importée"
        incoming.sessions.append(.init(id: UUID(), title: "Nouvelle", startedAt: .now, minutes: 15))
        let preview = BackupStore.preview(imported: incoming, local: before)
        #expect(preview.conflicts.count == 1)
        #expect(preview.additions == 1)
        let keep = try BackupStore.merged(imported: incoming, local: before, policy: .keepLocal, includePreferences: false)
        #expect(keep.sessions.first { $0.id == before.sessions[0].id }?.title == "Ancienne")
        let merged = try BackupStore.merged(imported: incoming, local: before, policy: .useImported, includePreferences: false)
        try BackupStore.apply(merged, container: destination, defaults: defaults, preferences: false)
        try BackupStore.apply(merged, container: destination, defaults: defaults, preferences: false)
        #expect(try ModelContext(destination).fetchCount(FetchDescriptor<PomodoroSession>()) == 2)
        try BackupStore.apply(before, container: destination, defaults: defaults, preferences: true, removeAbsent: true)
        #expect(try BackupStore.snapshot(in: ModelContext(destination), defaults: defaults) == before)
    }

    @Test func generatedTonesAreShortMonoPCMAndPrepareWithoutOverwriting() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        for tone in [NotificationTone.chime, .bell] {
            let name = try #require(try tone.prepare(in: directory))
            let url = directory.appendingPathComponent(name)
            let data = try Data(contentsOf: url)
            #expect(String(data: data.prefix(4), encoding: .utf8) == "RIFF")
            #expect(String(data: data[8..<12], encoding: .utf8) == "WAVE")
            #expect(data.count > 44 && data.count < 22_050 * 2 * 30)
            #expect(data[22] == 1 && data[34] == 16)
            #expect(try tone.prepare(in: directory) == name)
            #expect(try Data(contentsOf: url) == data)
        }
        #expect(try NotificationTone.system.prepare(in: directory) == nil)
    }

    @Test func metadataCaptureSurvivesCompletionAndRepeatedSave() throws {
        let container = try container()
        let context = container.mainContext
        let project = FocusProject(name: "Projet")
        let task = FocusTask(title: "Tâche", projectID: project.id, estimatedSessions: 2)
        context.insert(project); context.insert(task)
        try context.save()
        let timer = TimerSessionModel(defaults: try #require(UserDefaults(suiteName: UUID().uuidString)))
        let now = Date.now
        timer.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: task.title, calendarIdentifier: "", now: now)
        let id = try #require(timer.sessionID)
        try OrganizationStore.capture(sessionID: id, task: task, in: context)
        let completed = try #require(timer.finishFocusEarly(at: now.addingTimeInterval(61), breakMinutes: 5))
        try SessionHistoryStore.saveIfNeeded(completed, in: context)
        try SessionHistoryStore.saveIfNeeded(completed, in: context)
        let saved = try ModelContext(container).fetch(FetchDescriptor<PomodoroSession>())
        let metadata = try ModelContext(container).fetch(FetchDescriptor<SessionOrganization>())
        #expect(saved.count == 1)
        #expect(metadata.first?.sessionID == saved.first?.sessionID)
        #expect(metadata.first?.taskID == task.id)
        #expect(HistoryProjectSummary.summaries(sessions: saved, organization: metadata).first?.name == "Projet")
    }

    @Test func mergeRefreshesAlreadyRegisteredMainContextModels() async throws {
        let container = try container()
        let context = container.mainContext
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        let session = PomodoroSession(title: "Avant", startedAt: .now, durationMinutes: 25, sessionID: UUID())
        let unchanged = PomodoroSession(title: "Inchangée", startedAt: .now.addingTimeInterval(-60), durationMinutes: 15, sessionID: UUID())
        context.insert(session)
        context.insert(unchanged)
        try context.save()
        var imported = try BackupStore.snapshot(in: context, defaults: defaults)
        if let index = imported.sessions.firstIndex(where: { $0.id == session.sessionID }) {
            imported.sessions[index].title = "Après"
        }
        try BackupStore.apply(imported, container: container, defaults: defaults, preferences: false)

        var refreshedTitle: String?
        for _ in 0..<200 {
            let fetched = try context.fetch(FetchDescriptor<PomodoroSession>())
            if let title = fetched.first(where: { $0.sessionID == session.sessionID })?.title, title == "Après" {
                refreshedTitle = title
                break
            }
            try await Task.sleep(for: .milliseconds(5))
        }
        #expect(refreshedTitle == "Après")

        var orgConflict = imported
        let targetID = try #require(session.sessionID)
        orgConflict.organization = [.init(sessionID: targetID, taskID: nil, projectID: nil, projectName: "", deletedAt: .now)]
        let preview = BackupStore.preview(imported: orgConflict, local: imported)
        #expect(preview.additions == 1)
        #expect(preview.duplicates == 2)
        #expect(preview.conflicts.isEmpty)
    }

    @Test func refusesInvalidAndPartiallyCompatibleFilesBeforeWriting() throws {
        let container = try container()
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        var value = try BackupStore.snapshot(in: container.mainContext, defaults: defaults)
        value.formatVersion = 99
        #expect(throws: (any Error).self) { try LocalBackup.decode(value.encoded()) }
        value.formatVersion = 1
        value.tasks = [.init(id: UUID(), title: "Orpheline", projectID: UUID(), estimatedSessions: 1, position: 0)]
        #expect(throws: (any Error).self) { try BackupStore.apply(value, container: container, preferences: false) }
        #expect(try container.mainContext.fetchCount(FetchDescriptor<FocusTask>()) == 0)
        value.tasks = []
        let id = UUID()
        value.sessions = [.init(id: id, title: "A", startedAt: .now, minutes: 1),
                          .init(id: id, title: "B", startedAt: .now, minutes: 1)]
        #expect(throws: (any Error).self) { try value.validate() }
        #expect(throws: (any Error).self) { try LocalBackup.decode(Data("{".utf8)) }
    }

    @Test func taskEstimateSummariesPreserveHistoryExcludeTrashAndKeepUnitsSeparate() throws {
        let container = try container()
        let context = container.mainContext
        let project = FocusProject(name: "Architecture")
        let estimatedTask = FocusTask(title: "Plan initial", projectID: project.id, estimatedSessions: 4)
        let unestimatedTask = FocusTask(title: "Relecture", projectID: nil, estimatedSessions: 0)
        let s1 = PomodoroSession(title: estimatedTask.title, startedAt: .now, durationMinutes: 25, sessionID: UUID())
        let s2 = PomodoroSession(title: estimatedTask.title, startedAt: .now.addingTimeInterval(60), durationMinutes: 30, sessionID: UUID())
        let s3 = PomodoroSession(title: unestimatedTask.title, startedAt: .now.addingTimeInterval(120), durationMinutes: 15, sessionID: UUID())
        context.insert(project); context.insert(estimatedTask); context.insert(unestimatedTask)
        context.insert(s1); context.insert(s2); context.insert(s3)
        try context.save()
        try OrganizationStore.capture(sessionID: #require(s1.sessionID), task: estimatedTask, in: context)
        try OrganizationStore.capture(sessionID: #require(s2.sessionID), task: estimatedTask, in: context)
        try OrganizationStore.capture(sessionID: #require(s3.sessionID), task: unestimatedTask, in: context)

        // Renaming task and project must never rewrite historical titles or captured project names.
        estimatedTask.title = "Plan renommé"
        project.name = "Architecture v2"
        try context.save()

        let entries = try context.fetch(FetchDescriptor<SessionOrganization>())
        let summaries = HistoryTaskEstimateSummary.summaries(
            sessions: [s1, s2, s3],
            organization: entries,
            tasks: [estimatedTask, unestimatedTask]
        )
        #expect(summaries.count == 2)
        let first = try #require(summaries.first { $0.id == estimatedTask.id })
        #expect(first.title == "Plan initial")
        #expect(first.projectName == "Architecture")
        #expect(first.completedSessions == 2)
        #expect(first.recordedMinutes == 55)
        #expect(first.estimatedSessions == 4)

        let second = try #require(summaries.first { $0.id == unestimatedTask.id })
        #expect(second.completedSessions == 1)
        #expect(second.recordedMinutes == 15)
        #expect(second.estimatedSessions == nil)

        // Trashed sessions are excluded from task estimate totals.
        try OrganizationStore.setDeleted(true, session: s2, in: context)
        let updatedEntries = try context.fetch(FetchDescriptor<SessionOrganization>())
        let afterTrash = HistoryTaskEstimateSummary.summaries(
            sessions: [s1, s2, s3],
            organization: updatedEntries,
            tasks: [estimatedTask, unestimatedTask]
        )
        let updatedFirst = try #require(afterTrash.first { $0.id == estimatedTask.id })
        #expect(updatedFirst.completedSessions == 1)
        #expect(updatedFirst.recordedMinutes == 25)
    }

    @Test func prepareAndCaptureFocusStartRejectsMissingOrCompletedTaskAndRollsBackOnSaveFailure() throws {
        enum SaveFailure: Error { case diskFull }
        let container = try container()
        let context = container.mainContext
        let project = FocusProject(name: "Aevora")
        let openTask = FocusTask(title: "Tâche ouverte", projectID: project.id)
        let doneTask = FocusTask(title: "Tâche terminée", projectID: project.id, completedAt: .now)
        context.insert(project); context.insert(openTask); context.insert(doneTask)
        try context.save()

        #expect(throws: FocusStartPreparationError.taskMissing) {
            try OrganizationStore.prepareAndCaptureFocusStart(
                target: .task(UUID()),
                fallbackTitle: "",
                in: context
            )
        }
        #expect(throws: FocusStartPreparationError.taskMissing) {
            try OrganizationStore.prepareAndCaptureFocusStart(
                target: .task(doneTask.id),
                fallbackTitle: "",
                in: context
            )
        }
        #expect(throws: FocusStartPreparationError.projectMissing) {
            try OrganizationStore.prepareAndCaptureFocusStart(
                target: .project(UUID()),
                fallbackTitle: "",
                in: context
            )
        }
        #expect(throws: SaveFailure.self) {
            try OrganizationStore.prepareAndCaptureFocusStart(
                target: .task(openTask.id),
                fallbackTitle: "",
                in: context,
                save: { _ in throw SaveFailure.diskFull }
            )
        }
        #expect(try context.fetch(FetchDescriptor<SessionOrganization>()).isEmpty)
    }

    @Test func taskAttributionTracksLiveTitleAndSanitizesDeletedProjectWithoutRewritingHistory() throws {
        let container = try container()
        let context = container.mainContext
        let project = FocusProject(name: "Projet initial")
        let task = FocusTask(title: "Titre initial", projectID: project.id)
        let pastSession = PomodoroSession(title: "Titre initial", startedAt: Date(timeIntervalSince1970: 100), durationMinutes: 25, sessionID: UUID())
        context.insert(project); context.insert(task); context.insert(pastSession)
        try context.save()
        try OrganizationStore.capture(sessionID: #require(pastSession.sessionID), task: task, in: context)

        // Concurrent rename before starting a new session
        task.title = "Titre mis à jour"
        try context.save()

        let prepared = try OrganizationStore.prepareAndCaptureFocusStart(
            target: .task(task.id),
            fallbackTitle: "Titre initial",
            in: context
        )
        #expect(prepared.taskTitle == "Titre mis à jour")
        #expect(prepared.organization?.projectID == project.id)
        #expect(prepared.organization?.projectName == "Projet initial")
        #expect(pastSession.title == "Titre initial")

        // Validate backup while project exists and concurrent rename occurred.
        let firstSession = PomodoroSession(title: prepared.taskTitle, startedAt: Date(timeIntervalSince1970: 150), durationMinutes: 25, sessionID: prepared.sessionID)
        context.insert(firstSession)
        try context.save()

        let defaults = try #require(UserDefaults(suiteName: "CORE002Backup.\(UUID().uuidString)"))
        let snapshot = try BackupStore.snapshot(in: context, defaults: defaults)
        try snapshot.validate()

        // Task whose project was deleted concurrently must not write an orphan projectID into SessionOrganization
        context.delete(project)
        try context.save()

        let nextPrepared = try OrganizationStore.prepareAndCaptureFocusStart(
            target: .task(task.id),
            fallbackTitle: "",
            in: context
        )
        #expect(nextPrepared.organization?.projectID == nil)
        #expect(nextPrepared.organization?.projectName == "")
    }

    @Test func pruneUnactivatedPreparationsRemovesOnlyCrashOrphans() throws {
        let container = try container()
        let context = container.mainContext
        let defaults = try #require(UserDefaults(suiteName: "CORE002Prune.\(UUID().uuidString)"))
        defer { defaults.removePersistentDomain(forName: "CORE002Prune.\(UUID().uuidString)") }

        let task = FocusTask(title: "Tâche")
        context.insert(task)
        try context.save()

        let crashOrphan = try OrganizationStore.prepareAndCaptureFocusStart(target: .task(task.id), fallbackTitle: "", in: context)
        let activeID = UUID()
        _ = try OrganizationStore.prepareAndCaptureFocusStart(target: .task(task.id), fallbackTitle: "", sessionID: activeID, in: context)
        let savedSession = PomodoroSession(title: "Terminée", startedAt: .now, durationMinutes: 25, sessionID: UUID())
        context.insert(savedSession)
        try context.save()
        try OrganizationStore.capture(sessionID: #require(savedSession.sessionID), task: task, in: context)

        let timer = TimerSessionModel(defaults: defaults)
        timer.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: task.title, calendarIdentifier: "", sessionID: activeID, attributionTarget: .task(task.id))
        #expect(timer.protectedAttributionSessionIDs == [activeID])

        try OrganizationStore.pruneUnactivatedPreparations(protectedSessionIDs: timer.protectedAttributionSessionIDs, in: context)

        let remainingIDs = Set(try context.fetch(FetchDescriptor<SessionOrganization>()).map(\.sessionID))
        #expect(!remainingIDs.contains(crashOrphan.sessionID))
        #expect(remainingIDs.contains(activeID))
        #expect(remainingIDs.contains(try #require(savedSession.sessionID)))
    }

    @Test func timerAttributionTargetPersistsAcrossRestartAndBreakAndClearsOnReset() throws {
        let suite = "CORE002Attribution.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let taskID = UUID()
        let sessionID = UUID()
        let start = Date(timeIntervalSince1970: 100_000)
        let timer = TimerSessionModel(defaults: defaults, now: start)
        timer.configureCycle(TimerCycle(sessionsBeforeLongBreak: 4, longBreakMinutes: 15, autoStartBreak: true, autoStartFocus: true))
        timer.startOrPause(
            focusMinutes: 1,
            breakMinutes: 5,
            taskTitle: "Focus",
            calendarIdentifier: "",
            sessionID: sessionID,
            attributionTarget: .task(taskID),
            now: start
        )

        let restored = TimerSessionModel(defaults: defaults, now: start.addingTimeInterval(30))
        #expect(restored.activeAttributionTarget == .task(taskID))
        #expect(restored.protectedAttributionSessionIDs == [sessionID])

        _ = restored.advance(to: start.addingTimeInterval(60), focusMinutes: 1, breakMinutes: 5)
        #expect(restored.protectedAttributionSessionIDs == [sessionID])
        #expect(restored.activeAttributionTarget == .task(taskID))
        restored.acknowledgeCompletion(id: sessionID)
        #expect(restored.activeAttributionTarget == .task(taskID))

        restored.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start.addingTimeInterval(60))
        #expect(restored.activeAttributionTarget == .task(taskID))
        _ = restored.advance(to: start.addingTimeInterval(360), focusMinutes: 1, breakMinutes: 5)
        #expect(restored.state == .ready)
        #expect(restored.activeAttributionTarget == .task(taskID))

        restored.reset(focusMinutes: 25, breakMinutes: 5)
        #expect(restored.activeAttributionTarget == nil)
    }
}

#if !SWIFT_PACKAGE
@Suite @MainActor
struct FocusStartAttributionIntegrationTests {
    private func container() throws -> ModelContainer {
        try ModelContainer(
            for: Schema(versionedSchema: PomodoroSchemaV2.self),
            migrationPlan: PomodoroMigrationPlan.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
    }

    @Test func coordinatorStartFocusPersistsBeforeTimerActivationAndBlocksOnFailure() throws {
        enum DiskError: Error { case unavailable }
        let suite = "CORE002Coordinator.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let container = try container()
        let context = container.mainContext
        let project = FocusProject(name: "Produit")
        let task = FocusTask(title: "Spécification", projectID: project.id)
        context.insert(project); context.insert(task)
        try context.save()

        let timer = TimerSessionModel(defaults: defaults)
        let coordinator = CalendarCoordinator(timerSession: timer, defaults: defaults, publishesSurfaces: false)
        coordinator.configureRuntime(container: container)
        defer { coordinator.runtime?.stop() }

        #expect(throws: DiskError.self) {
            try coordinator.startFocus(
                attribution: .task(task.id),
                fallbackTitle: "",
                in: context,
                save: { _ in throw DiskError.unavailable }
            )
        }
        #expect(timer.state == .ready)
        #expect(timer.sessionID == nil)
        #expect(try context.fetch(FetchDescriptor<SessionOrganization>()).isEmpty)

        task.title = "Spécification finale"
        try context.save()

        let sessionID = try #require(try coordinator.startFocus(attribution: .task(task.id), fallbackTitle: "Spécification", in: context))
        #expect(timer.state == .focusing)
        #expect(timer.sessionID == sessionID)
        #expect(timer.sessionTitle == "Spécification finale")
        let entries = try context.fetch(FetchDescriptor<SessionOrganization>())
        #expect(entries.count == 1)
        #expect(entries.first?.sessionID == sessionID)
        #expect(entries.first?.taskID == task.id)
        #expect(entries.first?.projectID == project.id)
        #expect(entries.first?.projectName == "Produit")
    }

    @Test func focusSelectionCommandsFailAtomicallyWithoutMutatingTimerOrDefaults() throws {
        enum DiskError: Error { case saveFailed }
        let suite = "CORE002Intents.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let profile = FocusProfile(id: "deep", name: "Profond", focusMinutes: 50, breakMinutes: 10)
        defaults.set(try JSONEncoder().encode([profile]), forKey: "focusProfiles.v1")
        defaults.set(25, forKey: "focusMinutes")
        defaults.set(5, forKey: "breakMinutes")

        let container = try container()
        let context = container.mainContext
        let project = FocusProject(name: "Architecture")
        let task = FocusTask(title: "Audit", projectID: project.id)
        let completedTask = FocusTask(title: "Fait", projectID: project.id, completedAt: .now)
        context.insert(project); context.insert(task); context.insert(completedTask)
        try context.save()

        let coordinator = CalendarCoordinator(timerSession: TimerSessionModel(defaults: defaults), defaults: defaults, publishesSurfaces: false)
        defer { coordinator.runtime?.stop() }

        #expect(throws: DiskError.self) {
            try FocusSelectionCommands.start(
                profileID: profile.id,
                taskID: task.id,
                container: container,
                coordinator: coordinator,
                defaults: defaults,
                save: { _ in throw DiskError.saveFailed }
            )
        }
        #expect(coordinator.timerSession.state == .ready)
        #expect(defaults.integer(forKey: "focusMinutes") == 25)
        #expect(defaults.integer(forKey: "breakMinutes") == 5)
        #expect(defaults.string(forKey: "selectedFocusTaskID") == nil)
        #expect(try context.fetch(FetchDescriptor<SessionOrganization>()).isEmpty)

        #expect(throws: FocusIntentError.taskMissing) {
            try FocusSelectionCommands.start(
                profileID: profile.id,
                taskID: completedTask.id,
                container: container,
                coordinator: coordinator,
                defaults: defaults
            )
        }
        #expect(defaults.integer(forKey: "focusMinutes") == 25)

        try FocusSelectionCommands.start(
            profileID: profile.id,
            taskID: nil,
            projectID: project.id,
            container: container,
            coordinator: coordinator,
            defaults: defaults
        )
        #expect(coordinator.timerSession.state == .focusing)
        #expect(coordinator.timerSession.sessionTitle == "Architecture")
        #expect(defaults.integer(forKey: "focusMinutes") == 50)
        #expect(defaults.integer(forKey: "breakMinutes") == 10)
        #expect(defaults.string(forKey: "selectedFocusTaskID") == nil)
        let entries = try context.fetch(FetchDescriptor<SessionOrganization>())
        #expect(entries.count == 1)
        #expect(entries.first?.projectID == project.id)
        #expect(entries.first?.taskID == nil)
    }

    @Test func aevoraCommandsStartClearsTaskAttributionAndStartsCleanly() throws {
        let suite = "CORE002AevoraCmd.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let container = try container()
        let coordinator = CalendarCoordinator(timerSession: TimerSessionModel(defaults: defaults), defaults: defaults, publishesSurfaces: false)
        defer { coordinator.runtime?.stop() }

        try AevoraCommands.execute(.start, minutes: 35, title: "Libre", container: container, coordinator: coordinator)
        #expect(coordinator.timerSession.state == .focusing)
        #expect(coordinator.timerSession.sessionTitle == "Libre")
        #expect(coordinator.timerSession.activeAttributionTarget == FocusAttributionTarget.none)
        #expect(try container.mainContext.fetch(FetchDescriptor<SessionOrganization>()).isEmpty)
    }

    @Test func autoStartFocusUsesLiveTaskRenameAndBlocksIfTaskDeletedOrSaveFails() throws {
        enum DiskError: Error { case autoStartSaveFailed }
        let suite = "CORE002AutoFocus.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(1, forKey: "focusMinutes")
        defaults.set(1, forKey: "breakMinutes")
        defaults.set(true, forKey: "cyclesEnabled")
        defaults.set(true, forKey: "autoStartBreak")
        defaults.set(true, forKey: "autoStartFocus")

        let container = try container()
        let context = container.mainContext
        let project = FocusProject(name: "Aevora")
        let task = FocusTask(title: "Cycle 1", projectID: project.id)
        context.insert(project); context.insert(task)
        try context.save()

        let start = Date.now
        let timer = TimerSessionModel(defaults: defaults, now: start)
        var failSave = false
        let coordinator = CalendarCoordinator(
            timerSession: timer,
            defaults: defaults,
            publishesSurfaces: false,
            saveContext: { ctx in
                if failSave { throw DiskError.autoStartSaveFailed }
                try ctx.save()
            }
        )
        coordinator.configureRuntime(container: container)
        defer { coordinator.runtime?.stop() }

        let firstID = try #require(try coordinator.startFocus(attribution: .task(task.id), fallbackTitle: "", in: context, now: start))
        coordinator.runtime?.process(now: start.addingTimeInterval(60))
        #expect(timer.state == .takingBreak)

        // Rename task during break; next auto-started focus captures live title without rewriting first session.
        task.title = "Cycle 2 renommé"
        try context.save()
        coordinator.runtime?.process(now: Date.now.addingTimeInterval(120))
        #expect(timer.state == .focusing)
        let secondID = try #require(timer.sessionID)
        #expect(secondID != firstID)
        #expect(timer.sessionTitle == "Cycle 2 renommé")

        let savedSessions = try context.fetch(FetchDescriptor<PomodoroSession>())
        #expect(savedSessions.count == 1)
        #expect(savedSessions.first?.title == "Cycle 1")

        let savedOrg = try context.fetch(FetchDescriptor<SessionOrganization>())
        #expect(savedOrg.count == 2)
        #expect(savedOrg.first { $0.sessionID == secondID }?.taskID == task.id)

        // Complete second focus + break with save failure blocking auto-start
        coordinator.runtime?.process(now: Date.now.addingTimeInterval(180))
        #expect(timer.state == .takingBreak)
        failSave = true
        coordinator.runtime?.process(now: Date.now.addingTimeInterval(240))
        #expect(timer.state == .ready)
        #expect(coordinator.appMessage != nil)
        #expect(try context.fetch(FetchDescriptor<SessionOrganization>()).count == 2)

        // Complete another cycle after marking task completed -> auto-start blocked with missing-task error
        failSave = false
        let thirdStart = Date.now
        _ = try coordinator.startFocus(attribution: .task(task.id), fallbackTitle: "", in: context, now: thirdStart)
        coordinator.runtime?.process(now: thirdStart.addingTimeInterval(60))
        #expect(timer.state == .takingBreak)
        task.completedAt = .now
        try context.save()
        coordinator.appMessage = nil
        coordinator.runtime?.process(now: Date.now.addingTimeInterval(120))
        #expect(timer.state == .ready)
        #expect(timer.activeAttributionTarget == nil)
        #expect(coordinator.appMessage == FocusStartPreparationError.taskMissing.localizedDescription)
    }
}
#endif
