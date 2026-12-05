import Foundation
import SwiftData
import Testing
#if SWIFT_PACKAGE
@testable import AevoraCore
#else
@testable import Aevora
#endif

@Suite
@MainActor
struct Phase11ResilienceAndEnduranceTests {
    private func makeDefaults(suffix: String = UUID().uuidString) throws -> (defaults: UserDefaults, name: String) {
        let name = "Phase11Tests.\(suffix)"
        let defaults = try #require(UserDefaults(suiteName: name))
        return (defaults, name)
    }

    private func makeInMemoryContainer() throws -> ModelContainer {
        try ModelContainer(
            for: PomodoroSession.self, FocusTask.self, FocusProject.self, SessionOrganization.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
    }

    @Test func prolongedMultiDaySleepAndBackwardClockDriftRemainConsistent() throws {
        let (defaults, name) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: name) }

        let start = Date(timeIntervalSince1970: 1_760_100_000)
        let model = TimerSessionModel(defaults: defaults, now: start)
        model.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "Sommeil prolongé", calendarIdentifier: "", now: start)

        // Simulate backward system clock jump (-4h) followed by app relaunch:
        // serialized snapshot stays valid (remainingSeconds <= 10_800) while deadline stays authoritative.
        let rolledBackNow = start.addingTimeInterval(-14_400)
        if case .tick = model.advance(to: rolledBackNow, focusMinutes: 25, breakMinutes: 5) {
            // Expected tick while before deadline
        } else {
            Issue.record("Un tick était attendu avant l’échéance")
        }
        let relaunchedDuringRollback = TimerSessionModel(defaults: defaults, now: rolledBackNow)
        let restoredAgain = TimerSessionModel(defaults: defaults, now: rolledBackNow)
        #expect(relaunchedDuringRollback.recoveryMessage == nil)
        #expect(restoredAgain.state == .focusing)

        // Simulate waking up 72 hours later: accumulated duration uses authoritative deadline, not wake wall time.
        let wake72HoursLater = start.addingTimeInterval(72 * 3_600)
        let result = restoredAgain.advance(to: wake72HoursLater, focusMinutes: 25, breakMinutes: 5)
        if case .focusCompleted(let completed) = result {
            #expect(completed.durationMinutes == 25)
            #expect(completed.completedAt == start.addingTimeInterval(25 * 60))
        } else {
            Issue.record("La fin de concentration était attendue après 72 h de veille")
        }
    }

    @Test func timezoneShiftAndDSTTransitionsPreserveLocalCalendarDayTotals() throws {
        let paris = try #require(TimeZone(identifier: "Europe/Paris"))
        let losAngeles = try #require(TimeZone(identifier: "America/Los_Angeles"))

        var parisCal = Calendar(identifier: .gregorian)
        parisCal.timeZone = paris
        var laCal = Calendar(identifier: .gregorian)
        laCal.timeZone = losAngeles

        // Paris spring-forward day: 2026-03-29 (clocks jump 02:00 -> 03:00 CET->CEST, 23h day).
        let springMorning = parisCal.date(from: DateComponents(year: 2026, month: 3, day: 29, hour: 0, minute: 30))!
        let springEvening = parisCal.date(from: DateComponents(year: 2026, month: 3, day: 29, hour: 23, minute: 50))!

        // Paris fall-back day: 2026-10-25 (25h day).
        let fallEvening = parisCal.date(from: DateComponents(year: 2026, month: 10, day: 25, hour: 23, minute: 45))!

        let sessions = [
            PomodoroSession(title: "Avant bascule été", startedAt: springMorning, durationMinutes: 25, sessionID: UUID()),
            PomodoroSession(title: "Soir bascule été", startedAt: springEvening, durationMinutes: 30, sessionID: UUID()),
            PomodoroSession(title: "Soir bascule hiver", startedAt: fallEvening, durationMinutes: 40, sessionID: UUID())
        ]

        let springSummary = HistorySummary(sessions: sessions, date: springMorning, calendar: parisCal)
        #expect(springSummary.count == 2)
        #expect(springSummary.minutes == 55)

        let fallSummary = HistorySummary(sessions: sessions, date: fallEvening, calendar: parisCal)
        #expect(fallSummary.count == 1)
        #expect(fallSummary.minutes == 40)

        // Switching the same timestamps to Los Angeles shifts 00:30 Paris to previous day in LA.
        let laSummary = HistorySummary(sessions: sessions, date: springEvening, calendar: laCal)
        #expect(laSummary.count == 1)
        #expect(laSummary.minutes == 30)
    }

    @Test func recommendationDeferredUntilSurvivesRelaunchAndAutoStartFocusFollowsBreak() throws {
        let (defaults, name) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let baseNow = Date(timeIntervalSince1970: 1_760_150_000)

        let model = TimerSessionModel(defaults: defaults, now: baseNow)
        for index in 0..<4 {
            let t = baseNow.addingTimeInterval(Double(index) * 3_600)
            model.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "Bloc \(index)", calendarIdentifier: "", now: t)
            let result = model.advance(to: t.addingTimeInterval(25 * 60), focusMinutes: 25, breakMinutes: 5)
            if case .focusCompleted(let completed) = result {
                model.acknowledgeCompletion(id: completed.id)
            }
            _ = model.prepareFocusAfterBreak(focusMinutes: 25)
        }
        #expect(model.focusMinutesSinceBreak == 100)
        #expect(model.shouldRecommendBreak(at: baseNow.addingTimeInterval(15_000)))

        let deferAt = baseNow.addingTimeInterval(15_000)
        model.deferBreakRecommendation(at: deferAt)
        #expect(!model.shouldRecommendBreak(at: deferAt.addingTimeInterval(14 * 60)))

        // Relaunch restores the deferred timestamp cleanly.
        let relaunched = TimerSessionModel(defaults: defaults, now: deferAt.addingTimeInterval(10 * 60))
        #expect(!relaunched.shouldRecommendBreak(at: deferAt.addingTimeInterval(10 * 60)))
        #expect(relaunched.shouldRecommendBreak(at: deferAt.addingTimeInterval(15 * 60)))

        // Auto-start focus after break only triggers via runtime when break finishes cleanly.
        let (autoDefaults, autoName) = try makeDefaults(suffix: "autoFocus.\(UUID().uuidString)")
        defer { autoDefaults.removePersistentDomain(forName: autoName) }
        autoDefaults.set(1, forKey: "focusMinutes")
        autoDefaults.set(1, forKey: "breakMinutes")
        let autoStart = baseNow
        let autoTimer = TimerSessionModel(defaults: autoDefaults, now: autoStart)
        autoTimer.configureCycle(TimerCycle(sessionsBeforeLongBreak: 4, longBreakMinutes: 15, autoStartBreak: true, autoStartFocus: true))

        var starts: [String] = []
        let runtime = TimerRuntime(
            timer: autoTimer,
            defaults: autoDefaults,
            save: { _ in },
            startInterval: { title in
                starts.append(title)
                let startNow = starts.count == 1 ? autoStart.addingTimeInterval(60) : autoStart.addingTimeInterval(120)
                autoTimer.startOrPause(
                    focusMinutes: 1,
                    breakMinutes: 1,
                    taskTitle: title,
                    calendarIdentifier: "",
                    now: startNow
                )
            }
        )
        runtime.start()
        defer { runtime.stop() }
        autoTimer.startOrPause(focusMinutes: 1, breakMinutes: 1, taskTitle: "Cycle continu", calendarIdentifier: "", now: autoStart)
        runtime.process(now: autoStart.addingTimeInterval(60))
        runtime.process(now: autoStart.addingTimeInterval(120))
        #expect(starts.count == 2)
        #expect(autoTimer.state == .focusing)
    }

    @Test func focusCommandLedgerBoundsAt64AndSurvivesReload() throws {
        let (defaults, name) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let ledger = FocusCommandLedger(defaults: defaults)

        for i in 1...80 {
            ledger.record("cmd-\(i)")
        }

        let reloaded = FocusCommandLedger(defaults: defaults)
        #expect(reloaded.entries.count == 64)
        #expect(!reloaded.contains("cmd-1"))
        #expect(!reloaded.contains("cmd-16"))
        #expect(reloaded.contains("cmd-17"))
        #expect(reloaded.contains("cmd-80"))
    }

    @Test func onDiskSQLiteMigrationFromV1ToV2AndOpenFailurePreservesStoreBytes() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("AevoraV1Migration.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let storeURL = tempDir.appendingPathComponent("LegacyStore.sqlite")
        let explicitID = UUID()

        // Step 1: Write legacy V1 store containing both nil sessionID (V1 launch era) and UUID sessionID.
        var fixture: ModelContainer? = try ModelContainer(
            for: Schema(versionedSchema: PomodoroSchemaV1.self),
            configurations: ModelConfiguration(url: storeURL, cloudKitDatabase: .none)
        )
        do {
            let v1Container = try #require(fixture)
            let legacy1 = PomodoroSession(title: "Session V1 sans ID", startedAt: Date(timeIntervalSince1970: 1_700_000_000), durationMinutes: 25, sessionID: nil)
            let legacy2 = PomodoroSession(title: "Session V1 avec ID", startedAt: Date(timeIntervalSince1970: 1_700_003_600), durationMinutes: 45, sessionID: explicitID)
            v1Container.mainContext.insert(legacy1)
            v1Container.mainContext.insert(legacy2)
            try v1Container.mainContext.save()
        }

        // Step 2: Simulate transient opening failure and confirm zero store byte loss across retry.
        let bytesBeforeFailure = try Data(contentsOf: storeURL)
        enum SimulatedDiskError: Error { case locked }
        var attempts = 0
        let persistence = AppPersistence {
            attempts += 1
            if attempts == 1 {
                throw SimulatedDiskError.locked
            }
            return try ModelContainer(
                for: Schema(versionedSchema: PomodoroSchemaV2.self),
                migrationPlan: PomodoroMigrationPlan.self,
                configurations: ModelConfiguration(url: storeURL, cloudKitDatabase: .none)
            )
        }
        #expect(persistence.container == nil)
        #expect(persistence.errorMessage != nil)
        #expect(try Data(contentsOf: storeURL) == bytesBeforeFailure)

        // Keep SQLite open through the byte check so closing it cannot checkpoint the WAL between reads.
        withExtendedLifetime(fixture) {}
        fixture = nil
        persistence.load()
        let v2Container = try #require(persistence.container)
        #expect(persistence.errorMessage == nil)

        let migratedSessions = try v2Container.mainContext.fetch(FetchDescriptor<PomodoroSession>(sortBy: [SortDescriptor(\.startedAt)]))
        #expect(migratedSessions.count == 2)
        #expect(migratedSessions[0].title == "Session V1 sans ID")
        #expect(migratedSessions[0].sessionID == nil)
        #expect(migratedSessions[1].sessionID == explicitID)
        #expect(migratedSessions[1].durationMinutes == 45)

        // Snapshot assigns deterministic missing UUID cleanly on V2 without losing existing ones.
        let snapshot = try BackupStore.snapshot(in: v2Container.mainContext)
        #expect(snapshot.sessions.count == 2)
        #expect(migratedSessions[0].sessionID != nil)
    }

    @Test func localBackupRejectsOver20MBLimitInvalidReferencesAndFullCSVExportIsUnboundedAndSanitized() throws {
        // Reject payload strictly exceeding 20_000_000 bytes.
        let oversized = Data(repeating: UInt8(ascii: " "), count: 20_000_001)
        #expect(throws: LocalBackup.BackupError.self) {
            _ = try LocalBackup.decode(oversized)
        }

        // Reject orphan organization taskID and unsupported formatVersion.
        let baseBackup = LocalBackup(
            sessions: [.init(id: UUID(), title: "Valide", startedAt: Date(timeIntervalSince1970: 10_000), minutes: 25)],
            tasks: [],
            projects: [],
            organization: [.init(sessionID: UUID(), taskID: UUID(), projectID: nil, projectName: "", deletedAt: nil)],
            preferences: .init(focusMinutes: 25, breakMinutes: 5, appearanceMode: 0, dailyGoalMinutes: 0, autoStartBreak: false, autoStartFocus: false, immersionAutomatically: false)
        )
        #expect(throws: LocalBackup.BackupError.self) {
            try baseBackup.validate()
        }

        var wrongVersion = baseBackup
        wrongVersion.organization = []
        wrongVersion.formatVersion = 99
        #expect(throws: LocalBackup.BackupError.self) {
            try wrongVersion.validate()
        }

        // Verify CSV exports > 250 sessions cleanly, excludes trashed entries, and neutralizes formula injection.
        let activeFormulaPrefixes = ["=SUM(1,1)", "+CMD", "-CALC", "@HOST", "\tTAB", "\rCR"]
        var sessions: [PomodoroSession] = []
        var organizations: [SessionOrganization] = []
        for index in 0..<260 {
            let id = UUID()
            let title = index < activeFormulaPrefixes.count ? activeFormulaPrefixes[index] : "Session \(index)"
            let session = PomodoroSession(title: title, startedAt: Date(timeIntervalSince1970: 100_000 + Double(index * 60)), durationMinutes: 25, sessionID: id)
            sessions.append(session)
            let deletedAt: Date? = index >= 250 ? Date(timeIntervalSince1970: 200_000) : nil
            organizations.append(SessionOrganization(sessionID: id, projectName: "Projet A", deletedAt: deletedAt))
        }

        let records = HistoryExport.records(sessions: sessions, organization: organizations)
        #expect(records.count == 250)
        let csv = HistoryExport.csv(records: records)
        for prefix in activeFormulaPrefixes {
            #expect(csv.contains("\"\( "'" )\(prefix)\""))
        }
        #expect(!csv.contains("Session 255"))

        // Concurrent modification detection: snapshot after modification no longer matches pre-merge baseline.
        let container = try makeInMemoryContainer()
        let (defaults, name) = try makeDefaults(suffix: "backupSnapshot.\(UUID().uuidString)")
        defer { defaults.removePersistentDomain(forName: name) }
        let before = try BackupStore.snapshot(in: container.mainContext, defaults: defaults)
        container.mainContext.insert(PomodoroSession(title: "Édition autre fenêtre", startedAt: .now, durationMinutes: 20, sessionID: UUID()))
        try container.mainContext.save()
        let current = try BackupStore.snapshot(in: container.mainContext, defaults: defaults)
        #expect(before != current)
    }

    @Test func notificationToneValidatesWavAndFailsGracefullyOnReadOnlyTarget() throws {
        let chime = NotificationTone.chime.waveData()
        let bell = NotificationTone.bell.waveData()
        #expect(String(decoding: chime.prefix(4), as: UTF8.self) == "RIFF")
        #expect(String(decoding: chime.dropFirst(8).prefix(4), as: UTF8.self) == "WAVE")
        #expect(String(decoding: bell.prefix(4), as: UTF8.self) == "RIFF")
        #expect(NotificationTone.system.fileName == nil)

        let tempFile = FileManager.default.temporaryDirectory.appendingPathComponent("AevoraToneBlock.\(UUID().uuidString)")
        try Data("block".utf8).write(to: tempFile)
        defer { try? FileManager.default.removeItem(at: tempFile) }

        #expect(try NotificationTone.system.prepare(in: tempFile) == nil)
        #expect(throws: Error.self) {
            _ = try NotificationTone.chime.prepare(in: tempFile)
        }
    }

    @Test func deterministic200CycleEnduranceWithSaveRetriesZeroLossAndZeroRetainCycles() throws {
        let (defaults, name) = try makeDefaults(suffix: "endurance.\(UUID().uuidString)")
        defer { defaults.removePersistentDomain(forName: name) }
        let container = try makeInMemoryContainer()
        let baseStart = Date(timeIntervalSince1970: 1_760_200_000)

        weak var weakModel: TimerSessionModel?
        weak var weakRuntime: TimerRuntime?

        try autoreleasepool {
            let model = TimerSessionModel(defaults: defaults, now: baseStart)
            weakModel = model
            var shouldFailNextSave = false
            var saveCount = 0

            let runtime = TimerRuntime(
                timer: model,
                defaults: defaults,
                save: { completion in
                    if shouldFailNextSave {
                        throw CocoaError(.fileWriteOutOfSpace)
                    }
                    try SessionHistoryStore.saveIfNeeded(completion, in: container.mainContext) { ctx in
                        try ctx.save()
                    }
                    saveCount += 1
                },
                startInterval: { _ in }
            )
            weakRuntime = runtime
            runtime.start()
            defer { runtime.stop() }

            for cycle in 0..<200 {
                let t0 = baseStart.addingTimeInterval(Double(cycle) * 3_600)
                model.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "Cycle \(cycle)", calendarIdentifier: "", now: t0)
                if cycle % 5 == 0 {
                    // Pause + resume + +5 min extension segment testing under repetition
                    model.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "Cycle \(cycle)", calendarIdentifier: "", now: t0.addingTimeInterval(300))
                    model.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "Cycle \(cycle)", calendarIdentifier: "", now: t0.addingTimeInterval(600))
                    _ = model.addFiveMinutes(at: t0.addingTimeInterval(650), updateCalendar: false)
                }

                // Inject disk error on every 7th cycle, assert recovery on retry without duplicate
                shouldFailNextSave = (cycle % 7 == 0)
                let endAt = t0.addingTimeInterval(2_200)
                runtime.process(now: endAt)

                if shouldFailNextSave {
                    #expect(model.pendingCompletion != nil)
                    shouldFailNextSave = false
                    runtime.finishPending()
                }
                #expect(model.pendingCompletion == nil)

                if cycle % 3 == 0 {
                    // Complete break to ready
                    model.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "Cycle \(cycle)", calendarIdentifier: "", now: endAt)
                    runtime.process(now: endAt.addingTimeInterval(350))
                } else {
                    _ = model.prepareFocusAfterBreak(focusMinutes: 25)
                }
            }

            // 50 repeated backup snapshot + merge evaluations inside the same run
            for _ in 0..<50 {
                let snap = try BackupStore.snapshot(in: container.mainContext, defaults: defaults)
                let merged = try BackupStore.merged(imported: snap, local: snap, policy: .keepLocal, includePreferences: true)
                #expect(merged.sessions.count == 200)
            }

            #expect(saveCount == 200)
            let fetchedCount = try container.mainContext.fetchCount(FetchDescriptor<PomodoroSession>())
            #expect(fetchedCount == 200)
        }

        #expect(weakModel == nil)
        #expect(weakRuntime == nil)
    }

    #if !SWIFT_PACKAGE
    @Test func coordinatorAndSceneCoordinatorDeallocateCleanlyWithoutRetainCycles() throws {
        let (defaults, name) = try makeDefaults(suffix: "coordinatorLeak.\(UUID().uuidString)")
        defer { defaults.removePersistentDomain(forName: name) }
        let container = try makeInMemoryContainer()

        weak var weakCoordinator: CalendarCoordinator?
        weak var weakSceneCoordinator: AppSceneCoordinator?

        autoreleasepool {
            let timer = TimerSessionModel(defaults: defaults)
            let coordinator = CalendarCoordinator(timerSession: timer, defaults: defaults, publishesSurfaces: false)
            coordinator.configureRuntime(container: container)
            let sceneCoordinator = AppSceneCoordinator(
                notificationManager: NotificationManager(),
                calendarCoordinator: coordinator,
                defaults: defaults
            )
            weakCoordinator = coordinator
            weakSceneCoordinator = sceneCoordinator

            _ = try? coordinator.execute(.startFocus(attribution: .none, fallbackTitle: "Cycle fuite"))
            coordinator.runtime?.stop()
        }

        #expect(weakCoordinator == nil)
        #expect(weakSceneCoordinator == nil)
    }
    #endif
}
