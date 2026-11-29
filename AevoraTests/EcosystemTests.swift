import Foundation
import Testing
#if SWIFT_PACKAGE
@testable import AevoraCore
#else
@testable import Aevora
#endif

@Suite @MainActor
struct EcosystemTests {
    private func archive() -> LocalBackup {
        LocalBackup(sessions: [.init(id: UUID(), title: "Lecture", startedAt: Date(timeIntervalSince1970: 100_000), minutes: 25)],
                    tasks: [], projects: [], organization: [],
                    preferences: .init(focusMinutes: 40, breakMinutes: 10, appearanceMode: 1,
                                       dailyGoalMinutes: 120, autoStartBreak: true,
                                       autoStartFocus: true, immersionAutomatically: true))
    }

    @Test func windowlessCompletionRetriesWithoutDuplicating() throws {
        let name = "EcosystemTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let start = Date.now
        let timer = TimerSessionModel(defaults: defaults, now: start)
        timer.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "Lecture", calendarIdentifier: "", now: start)
        var shouldFail = true
        var saved: [UUID] = []
        var errors = 0
        let runtime = TimerRuntime(timer: timer, defaults: defaults, save: { completion in
            if shouldFail { throw CocoaError(.fileWriteOutOfSpace) }
            saved.append(completion.id)
        }, startInterval: { _ in Issue.record("Démarrage automatique inattendu") },
        reportError: { if $0 != nil { errors += 1 } })
        runtime.start()
        defer { runtime.stop() }
        runtime.process(now: start.addingTimeInterval(60))
        let id = try #require(timer.pendingCompletion?.id)
        #expect(saved.isEmpty)
        #expect(errors > 0)
        shouldFail = false
        runtime.finishPending()
        runtime.finishPending()
        runtime.process(now: start.addingTimeInterval(120))
        #expect(saved == [id])
        #expect(timer.pendingCompletion == nil)
        #expect(timer.lastCompletion?.id == id)
    }

    @Test func windowlessAutomaticBreakStartsOnlyAfterSuccessfulSave() throws {
        let name = "EcosystemAutoTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let start = Date.now
        let timer = TimerSessionModel(defaults: defaults, now: start)
        timer.configureCycle(TimerCycle(sessionsBeforeLongBreak: 4, longBreakMinutes: 15,
                                       autoStartBreak: true, autoStartFocus: false))
        timer.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "Lecture", calendarIdentifier: "", now: start)
        var fail = true
        var starts = 0
        let runtime = TimerRuntime(timer: timer, defaults: defaults, save: { _ in
            if fail { throw CocoaError(.fileWriteOutOfSpace) }
        }, startInterval: { title in
            starts += 1
            timer.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: title,
                               calendarIdentifier: "", now: start.addingTimeInterval(60))
        })
        runtime.start()
        defer { runtime.stop() }
        runtime.process(now: start.addingTimeInterval(60))
        #expect(starts == 0)
        fail = false
        runtime.finishPending()
        runtime.finishPending()
        #expect(starts == 1)
        #expect(timer.state == .takingBreak)
        #expect(timer.completedFocusCount == 1)
    }

    @Test func offlineEditsMergeAndConflictsRequireExplicitChoice() throws {
        let base = archive()
        var local = base
        var remote = base
        local.sessions[0].title = "Correction locale"
        remote.projects = [.init(id: UUID(), name: "Travail")]
        let independent = try CloudMerge.merge(local: local, remote: remote, baseline: base)
        #expect(independent.conflicts.isEmpty)
        #expect(independent.archive.sessions[0].title == "Correction locale")
        #expect(independent.archive.projects == remote.projects)
        remote.sessions[0].title = "Correction distante"
        let conflict = try CloudMerge.merge(local: local, remote: remote, baseline: base)
        #expect(conflict.conflicts.count == 1)
        #expect(conflict.conflictDetails.count == 1)
        #expect(conflict.conflictDetails[0].localSummary.contains("Correction locale"))
        #expect(conflict.conflictDetails[0].remoteSummary.contains("Correction distante"))
        #expect(conflict.archive.sessions[0].title == "Correction locale")
        let resolved = try CloudMerge.merge(local: local, remote: remote, baseline: base, preferRemote: true)
        #expect(resolved.archive.sessions[0].title == "Correction distante")
        #expect(resolved.archive.sessions.count == 1)
    }

    @Test func cloudPreservesTrashAndExcludesActiveStateAndPreferences() throws {
        var base = archive()
        let id = base.sessions[0].id
        base.organization = [.init(sessionID: id, projectName: "", deletedAt: nil)]
        var local = base
        local.organization[0].deletedAt = Date(timeIntervalSince1970: 200_000)
        local.organization.append(.init(sessionID: UUID(), projectName: "Session active", deletedAt: nil))
        let merged = try CloudMerge.merge(local: local, remote: base, baseline: base).archive
        #expect(merged.organization.count == 1)
        #expect(merged.organization[0].deletedAt != nil)
        #expect(merged.preferences.focusMinutes == 25)
        #expect(!merged.preferences.autoStartFocus)
        var empty = base
        empty.sessions = []; empty.organization = []
        #expect(try CloudMerge.merge(local: merged, remote: empty, baseline: base).archive.sessions.count == 1)
        var restored = merged
        restored.organization[0].deletedAt = nil
        #expect(try CloudMerge.merge(local: merged, remote: restored, baseline: merged).archive.organization[0].deletedAt == nil)
    }

    @Test func widgetLinksValidateDurationAndRetainStableProfileIdentity() throws {
        let valid = try #require(URL(string: "pomodoro://start?minutes=40&profile=lecture"))
        let request = try #require(FocusLaunchRequest(url: valid))
        let renamedURL = try #require(URL(string: "aevora://start?minutes=40&profile=lecture"))
        let renamed = try #require(FocusLaunchRequest(url: renamedURL))
        #expect(renamed == request)
        #expect(request.minutes == 40)
        #expect(request.profileID == "lecture")
        for value in ["pomodoro://start?minutes=0", "pomodoro://start?minutes=181",
                      "pomodoro://start?minutes=abc", "https://start?minutes=25"] {
            #expect(FocusLaunchRequest(url: try #require(URL(string: value))) == nil)
        }
    }

    @Test func focusFilterStatePersistsAndClearsCleanly() throws {
        let name = "FocusFilterTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }

        #expect(FocusFilterState.load(from: defaults) == FocusFilterState())
        let projectID = UUID()
        let saved = FocusFilterState(profileID: "  deep-work  ", projectID: projectID)
        #expect(saved.profileID == "deep-work")
        #expect(saved.isActive)
        FocusFilterState.store(saved, in: defaults)
        #expect(FocusFilterState.load(from: defaults) == saved)

        FocusFilterState.store(FocusFilterState(profileID: "   ", projectID: nil), in: defaults)
        let cleared = FocusFilterState.load(from: defaults)
        #expect(!cleared.isActive)
        #expect(cleared.profileID == nil)
        #expect(cleared.projectID == nil)
    }

    @Test func handoffPayloadValidatesFreshnessAndBoundsWithoutPrivateText() throws {
        let now = Date(timeIntervalSince1970: 1_750_000_000)
        let taskID = UUID()
        let projectID = UUID()
        let payload = FocusHandoffPayload(
            tab: 3,
            focusMinutes: 45,
            profileID: "lecture",
            taskID: taskID,
            projectID: projectID,
            updatedAt: now
        )
        let userInfo = payload.userInfo()
        let restored = try #require(FocusHandoffPayload(userInfo: userInfo, now: now.addingTimeInterval(120)))
        #expect(restored == payload)

        // Stale handoff (> 1 hour) must be rejected.
        #expect(FocusHandoffPayload(userInfo: userInfo, now: now.addingTimeInterval(3601)) == nil)

        // Out-of-bounds focus duration or bad UUID must be rejected.
        var badMinutes = userInfo
        badMinutes["focusMinutes"] = 240
        #expect(FocusHandoffPayload(userInfo: badMinutes, now: now) == nil)

        var badTask = userInfo
        badTask["taskID"] = "not-a-uuid"
        #expect(FocusHandoffPayload(userInfo: badTask, now: now) == nil)

        // Unknown tab values normalize safely to Focus tab (0).
        let normalized = FocusHandoffPayload(tab: 99, focusMinutes: 0, updatedAt: now)
        #expect(normalized.tab == 0)
        #expect(normalized.focusMinutes == nil)
    }
}
