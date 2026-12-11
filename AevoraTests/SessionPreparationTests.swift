import Foundation
import Testing
#if SWIFT_PACKAGE
@testable import AevoraCore
#else
@testable import Aevora
#endif

@Suite
@MainActor
struct SessionPreparationTests {
    @Test func shorteningPreservesMeasuredTimeAndRestoresPausedRemainder() throws {
        let suite = "ShortenFocus.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let start = Date(timeIntervalSince1970: 100_000)
        let model = TimerSessionModel(defaults: defaults, now: start)
        let id = model.startOrPause(focusMinutes: 20, breakMinutes: 5, taskTitle: "Keep",
                                   calendarIdentifier: "", now: start)
        model.setCalendarEventIdentifier("event")
        #expect(model.removeFiveMinutes(at: start.addingTimeInterval(120)))
        #expect(model.deadline == start.addingTimeInterval(900))
        #expect(model.pendingCalendarUpdates.last?.endDate == model.deadline)
        #expect(model.interruptionMinutes(at: start.addingTimeInterval(120)) == 2)
        model.startOrPause(focusMinutes: 20, breakMinutes: 5, taskTitle: "", calendarIdentifier: "",
                           now: start.addingTimeInterval(180))
        #expect(model.removeFiveMinutes(at: start.addingTimeInterval(3_600)))
        #expect(model.remainingSeconds == 420)
        #expect(model.accumulatedFocusSeconds == 180)
        #expect(model.sessionID == id)
        #expect(model.sessionTitle == "Keep")
        let restored = TimerSessionModel(defaults: defaults, now: start.addingTimeInterval(3_600))
        #expect(restored.state == .focusPaused)
        #expect(restored.remainingSeconds == 420)
        #expect(restored.removeFiveMinutes(at: start.addingTimeInterval(3_600), updateCalendar: false))
        #expect(restored.remainingSeconds == 120)
        #expect(!restored.removeFiveMinutes(at: start.addingTimeInterval(3_600)))
        #expect(restored.interruptionMinutes(at: start.addingTimeInterval(3_600)) == 3)
    }

    @Test func shorteningRejectsFiveMinuteBoundaryAndDoesNotComplete() throws {
        let suite = "ShortenBoundary.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let start = Date(timeIntervalSince1970: 100_000)
        let model = TimerSessionModel(defaults: defaults, now: start)
        #expect(!model.removeFiveMinutes(at: start))
        model.startOrPause(focusMinutes: 10, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start)
        #expect(!model.removeFiveMinutes(at: start.addingTimeInterval(300)))
        #expect(!model.removeFiveMinutes(at: start.addingTimeInterval(601)))
        #expect(model.pendingCompletion == nil)
        #expect(model.deadline == start.addingTimeInterval(600))
        #expect(model.removeFiveMinutes(at: start.addingTimeInterval(299)))
        #expect(model.remainingSeconds == 1)
        #expect(model.pendingCompletion == nil)
    }

    @Test func recommendedPresetsKeepPreviouslyStoredOrder() {
        #expect(DurationPresets.read(DurationPresets.defaultValue) == [20, 30, 60, 90])
        #expect(DurationPresets.read("25,45,60,90") == [25, 45, 60, 90])
        #expect(DurationPresets.read("17,42") == [17, 42])
    }

    @Test func recommendedProfilesPreserveLegacyIdentitiesAndStoredCustomizations() throws {
        #expect(FocusProfile.defaults.map(\.focusMinutes) == [20, 25, 60, 90])
        #expect(FocusProfile.defaults.map(\.breakMinutes) == [5, 5, 10, 20])
        #expect(Set(FocusProfile.defaults.map(\.id)).isSuperset(of: ["reading", "deep-work", "revision"]))
        let previous = [
            FocusProfile(id: "reading", name: "Lecture", focusMinutes: 25, breakMinutes: 5),
            FocusProfile(id: "deep-work", name: "My research", focusMinutes: 47, breakMinutes: 7),
            FocusProfile(id: "revision", name: "Révision", focusMinutes: 45, breakMinutes: 10)
        ]
        let data = try JSONEncoder().encode(previous)
        #expect(FocusProfile.read(data) == previous)
        #expect(previous[1].localizedName(locale: Locale(identifier: "fr"), storedData: data) == "My research")
        #expect(previous[1].recommendationDescription(locale: Locale(identifier: "fr"), storedData: data) == nil)
        #expect(FocusProfile.read(try JSONEncoder().encode([FocusProfile]())).isEmpty)
    }

    @Test func profilesPreserveIdentityAndRejectInvalidStoredValues() throws {
        var profiles = FocusProfile.defaults
        profiles[0].name = "Lecture du soir"
        profiles[0].focusMinutes = 35
        let data = try JSONEncoder().encode(profiles)
        #expect(FocusProfile.read(data) == profiles)
        #expect(profiles[0].id == FocusProfile.defaults[0].id)
        #expect(FocusProfile.read(Data("invalid".utf8)) == FocusProfile.defaults)
        profiles[0].breakMinutes = 100
        #expect(FocusProfile.read(try JSONEncoder().encode(profiles)) == FocusProfile.defaults)
        #expect(FocusProfile.read(try JSONEncoder().encode([FocusProfile.defaults[0], FocusProfile.defaults[0]])) == FocusProfile.defaults)
        #expect(FocusProfile.read(try JSONEncoder().encode([FocusProfile]())).isEmpty)
    }

    @Test func suggestionsRemoveWhitespaceDuplicatesAndKeepRecentOrder() throws {
        #expect(TaskSuggestions.uniqueTitles(["  Révision ", "révision", "", "Lecture", "REVISION", "Travail"]) == ["Révision", "Lecture", "Travail"])
        #expect(TaskSuggestions.uniqueTitles(["A", "B"], limit: 1) == ["A"])
        #expect(TaskSuggestions.uniqueTitles(["A"], limit: 0).isEmpty)
        let pins = try JSONEncoder().encode([" Tâche ", "tâche", "Lecture"])
        #expect(TaskSuggestions.readPins(pins) == ["Tâche", "Lecture"])
        #expect(TaskSuggestions.readPins(Data("invalid".utf8)).isEmpty)
    }

    @Test func preparingNextFocusRequiresSavedCompletionAndPreservesCycleAfterRestore() throws {
        let name = "SessionPreparationTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let model = TimerSessionModel(defaults: defaults)
        let cycle = TimerCycle(sessionsBeforeLongBreak: 4, longBreakMinutes: 15, autoStart: false)
        model.configureCycle(cycle)
        #expect(!model.prepareFocusAfterBreak(focusMinutes: 45))
        let now = Date.now
        model.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "Lecture", calendarIdentifier: "", now: now)
        #expect(!model.prepareFocusAfterBreak(focusMinutes: 45))
        guard case .focusCompleted(let completed) = model.advance(to: now.addingTimeInterval(60), focusMinutes: 1, breakMinutes: 5) else {
            Issue.record("Expected completion")
            return
        }
        #expect(!model.prepareFocusAfterBreak(focusMinutes: 45))
        #expect(model.pendingCompletion?.id == completed.id)
        model.acknowledgeCompletion(id: completed.id)
        #expect(model.prepareFocusAfterBreak(focusMinutes: 45))
        let restored = TimerSessionModel(defaults: defaults)
        #expect(restored.state == .ready)
        #expect(restored.remainingSeconds == 45 * 60)
        #expect(restored.completedFocusCount == 1)
        #expect(restored.focusMinutesSinceBreak == 1)
        #expect(restored.cycle == cycle)
        #expect(restored.pendingCompletion == nil)
        restored.configureCycle(cycle)
        #expect(restored.completedFocusCount == 1)
    }

    @Test func pinToggleUsesTheSameIdentityAsSuggestions() {
        let pins = ["Révision", "Lecture"]
        #expect(TaskSuggestions.contains(" REVISION ", in: pins))
        #expect(TaskSuggestions.togglingPin("revision", in: pins) == ["Lecture"])
        #expect(TaskSuggestions.togglingPin("  Travail  ", in: pins) == ["Travail", "Révision", "Lecture"])
        #expect(TaskSuggestions.togglingPin(" ", in: pins) == pins)
        let full = (1...20).map { "Tâche \($0)" }
        let updated = TaskSuggestions.togglingPin("Nouvelle tâche", in: full)
        #expect(updated.count == 20)
        #expect(updated.first == "Nouvelle tâche")
        #expect(!updated.contains("Tâche 20"))
    }

    @Test func recommendedBreakStartsAtChosenDurationAndSurvivesRestoration() throws {
        let name = "RecommendedBreakTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let model = TimerSessionModel(defaults: defaults)
        let now = Date.now
        model.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "Lecture", calendarIdentifier: "", now: now)
        #expect(!model.startRecommendedBreak(minutes: 10, now: now))
        _ = model.advance(to: now.addingTimeInterval(60), focusMinutes: 1, breakMinutes: 5)
        #expect(!model.startRecommendedBreak(minutes: 10, now: now.addingTimeInterval(60)))
        let completed = try #require(model.pendingCompletion)
        model.acknowledgeCompletion(id: completed.id)
        #expect(model.startRecommendedBreak(minutes: 10, now: now.addingTimeInterval(60)))
        #expect(model.deadline == now.addingTimeInterval(660))
        #expect(model.remainingSeconds == 600)
        #expect(model.state == .takingBreak)
        let restored = TimerSessionModel(defaults: defaults)
        #expect(restored.deadline == model.deadline)
        #expect(restored.state == .takingBreak)
        #expect(restored.focusMinutesSinceBreak == 1)
        #expect(!restored.startRecommendedBreak(minutes: 15))
        _ = restored.advance(to: now.addingTimeInterval(660), focusMinutes: 25, breakMinutes: 5)
        #expect(restored.state == .ready)
        #expect(restored.pendingCompletion == nil)
        #expect(restored.startRecommendedBreak(minutes: 15, now: now.addingTimeInterval(660)))
        #expect(restored.remainingSeconds == 900)
    }

    @Test(arguments: [false, true])
    func automaticStartMigrationPreservesLegacyChoice(_ legacy: Bool) throws {
        let name = "ExperienceMigration.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        defaults.set(legacy, forKey: "autoStartIntervals")
        TimerPreferences.migrateAutoStart(in: defaults)
        #expect(defaults.bool(forKey: "autoStartBreak") == legacy)
        #expect(defaults.bool(forKey: "autoStartFocus") == legacy)
        defaults.set(!legacy, forKey: "autoStartFocus")
        TimerPreferences.migrateAutoStart(in: defaults)
        #expect(defaults.bool(forKey: "autoStartFocus") == !legacy)
        #expect(defaults.bool(forKey: "autoStartIntervals") == legacy)
    }

    @Test func newInstallationAndLegacyCycleDefaultsAreCompatible() throws {
        let name = "ExperienceDefaults.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        TimerPreferences.migrateAutoStart(in: defaults)
        #expect(!defaults.bool(forKey: "autoStartBreak"))
        #expect(!defaults.bool(forKey: "autoStartFocus"))
        let data = Data(#"{"sessionsBeforeLongBreak":4,"longBreakMinutes":15,"autoStart":true}"#.utf8)
        let cycle = try JSONDecoder().decode(TimerCycle.self, from: data)
        #expect(cycle.autoStartBreak)
        #expect(cycle.autoStartFocus)
    }

    @Test func independentAutomaticStartsWaitForSavingAndSurviveRestoration() throws {
        let name = "ExperienceCycle.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let start = Date(timeIntervalSince1970: 100_000)
        let model = TimerSessionModel(defaults: defaults, now: start)
        let cycle = TimerCycle(sessionsBeforeLongBreak: 4, longBreakMinutes: 15,
                               autoStartBreak: true, autoStartFocus: false)
        model.configureCycle(cycle)
        model.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "Lecture", calendarIdentifier: "", now: start)
        _ = model.advance(to: start.addingTimeInterval(60), focusMinutes: 1, breakMinutes: 5)
        #expect(!model.shouldAutomaticallyStartCurrentInterval)
        #expect(model.lastCompletion == nil)
        model.acknowledgeCompletion(id: try #require(model.pendingCompletion).id)
        #expect(model.shouldAutomaticallyStartCurrentInterval)
        let restored = TimerSessionModel(defaults: defaults, now: start.addingTimeInterval(60))
        #expect(restored.cycle == cycle)
        #expect(restored.lastCompletion?.title == "Lecture")
        restored.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start.addingTimeInterval(60))
        _ = restored.advance(to: start.addingTimeInterval(360), focusMinutes: 1, breakMinutes: 5)
        #expect(!restored.shouldAutomaticallyStartCurrentInterval)
        #expect(restored.state == .ready)
        restored.configureCycle(TimerCycle(sessionsBeforeLongBreak: 4, longBreakMinutes: 15,
                                          autoStartBreak: false, autoStartFocus: true))
        #expect(restored.shouldAutomaticallyStartCurrentInterval)
    }

    @Test func addingTimeKeepsActiveSegmentsAndCalendarDeadline() throws {
        let name = "ExperienceExtraTime.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let start = Date(timeIntervalSince1970: 100_000)
        let model = TimerSessionModel(defaults: defaults, now: start)
        let id = model.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "Lecture", calendarIdentifier: "", now: start)
        model.setCalendarEventIdentifier("event")
        #expect(model.addFiveMinutes(at: start.addingTimeInterval(120)))
        #expect(model.deadline == start.addingTimeInterval(1_800))
        #expect(model.remainingSeconds == 1_680)
        #expect(model.pendingCalendarUpdates.last?.endDate == model.deadline)
        model.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start.addingTimeInterval(180))
        #expect(model.addFiveMinutes(at: start.addingTimeInterval(3_600)))
        #expect(model.remainingSeconds == 1_920)
        #expect(model.accumulatedFocusSeconds == 180)
        let restored = TimerSessionModel(defaults: defaults, now: start.addingTimeInterval(7_200))
        #expect(restored.state == .focusPaused)
        #expect(restored.remainingSeconds == 1_920)
        #expect(restored.sessionID == id)
        let completed = try #require(restored.finishFocusEarly(at: start.addingTimeInterval(7_200), breakMinutes: 5))
        #expect(completed.durationMinutes == 3)
        #expect(completed.id == id)
        #expect(!restored.addFiveMinutes())
    }

    @Test func extraTimeCannotExceedBoundsOrReviveAnExpiredFocus() throws {
        let name = "ExperienceExtraBounds.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let start = Date(timeIntervalSince1970: 100_000)
        let model = TimerSessionModel(defaults: defaults, now: start)
        #expect(!model.addFiveMinutes(at: start))
        model.startOrPause(focusMinutes: 176, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start)
        #expect(!model.addFiveMinutes(at: start))
        #expect(model.addFiveMinutes(at: start.addingTimeInterval(60)))
        #expect(model.remainingSeconds == 180 * 60)
        #expect(!model.addFiveMinutes(at: start.addingTimeInterval(60)))
        #expect(!model.addFiveMinutes(at: start.addingTimeInterval(11_000)))
        _ = model.advance(to: start.addingTimeInterval(11_000), focusMinutes: 25, breakMinutes: 5)
        model.acknowledgeCompletion(id: try #require(model.pendingCompletion).id)
        #expect(!model.addFiveMinutes(at: start.addingTimeInterval(11_000)))
    }

    @Test func deferredRecommendationPreservesProgressAndRestoresItsDeadline() throws {
        let name = "ExperienceSnooze.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        defaults.set(95, forKey: "pomodoro.focusMinutesSinceBreak.v1")
        let now = Date(timeIntervalSince1970: 100_000)
        let model = TimerSessionModel(defaults: defaults, now: now)
        #expect(model.shouldRecommendBreak(at: now))
        model.deferBreakRecommendation(at: now)
        let restored = TimerSessionModel(defaults: defaults, now: now.addingTimeInterval(300))
        #expect(restored.focusMinutesSinceBreak == 95)
        #expect(!restored.shouldRecommendBreak(at: now.addingTimeInterval(899)))
        #expect(restored.shouldRecommendBreak(at: now.addingTimeInterval(900)))
        restored.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: now)
        #expect(!restored.shouldRecommendBreak(at: now.addingTimeInterval(900)))
        restored.resetFocusSinceBreak()
        #expect(restored.recommendationDeferredUntil == nil)
        #expect(restored.focusMinutesSinceBreak == 0)
    }

    @Test func interruptionPreviewUsesTheSavedRoundingWithoutPausedTime() throws {
        let name = "ExperiencePreview.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let start = Date(timeIntervalSince1970: 100_000)
        let model = TimerSessionModel(defaults: defaults, now: start)
        model.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "Lecture", calendarIdentifier: "", now: start)
        #expect(model.interruptionMinutes(at: start) == 1)
        model.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start.addingTimeInterval(61))
        let preview = try #require(model.interruptionMinutes(at: start.addingTimeInterval(3_600)))
        let completed = try #require(model.finishFocusEarly(at: start.addingTimeInterval(3_600), breakMinutes: 5))
        #expect(preview == 2)
        #expect(completed.durationMinutes == preview)
        #expect(model.interruptionMinutes() == nil)
    }

    @Test func profileCopiesAndCustomPresetOrderRemainIndependent() throws {
        let original = FocusProfile(id: "source", name: String(repeating: "a", count: 60), focusMinutes: 45, breakMinutes: 10)
        var copy = original.duplicate()
        #expect(copy.id != original.id)
        #expect(copy.isValid)
        copy.focusMinutes = 90
        let ordered = [copy, original]
        #expect(FocusProfile.read(try JSONEncoder().encode(ordered)) == ordered)
        #expect(original.focusMinutes == 45)
        #expect(DurationPresets.parse("90, 25,45") == [90, 25, 45])
        for value in ["", "0", "181", "25,25", "25,", "abc", "1,2,3,4,5,6,7,8,9"] {
            #expect(DurationPresets.parse(value) == nil)
        }
        #expect(DurationPresets.read("invalid") == [20, 30, 60, 90])
    }

}

struct TaskWorkspaceFilterTests {
    @Test func contentStateDistinguishesAnEmptyQueueFromFiltersWithNoMatches() {
        #expect(TaskWorkspaceContentState.resolve(totalTaskCount: 0, visiblePendingCount: 0, visibleFinishedCount: 0) == .emptyQueue)
        #expect(TaskWorkspaceContentState.resolve(totalTaskCount: 2, visiblePendingCount: 0, visibleFinishedCount: 0) == .filteredEmpty)
        #expect(TaskWorkspaceContentState.resolve(totalTaskCount: 2, visiblePendingCount: 1, visibleFinishedCount: 0) == .results(pending: true, finished: false))
    }

    @Test func deletedProjectSelectionFallsBackToAllProjects() {
        let deletedProjectID = UUID()
        let remainingProjectID = UUID()
        #expect(TaskWorkspaceFilter.validProjectID(nil, availableProjectIDs: [remainingProjectID]) == nil)
        #expect(TaskWorkspaceFilter.validProjectID(deletedProjectID, availableProjectIDs: [remainingProjectID]) == nil)
        #expect(TaskWorkspaceFilter.validProjectID(remainingProjectID, availableProjectIDs: [remainingProjectID]) == remainingProjectID)
    }

    @Test func finishedMatchesKeepTheFinishedSectionVisibleWithoutPendingTasks() {
        let state = TaskWorkspaceContentState.resolve(totalTaskCount: 3, visiblePendingCount: 0, visibleFinishedCount: 3)
        #expect(state == .results(pending: false, finished: true))
        #expect(state.showsPending == false)
        #expect(state.showsFinished)
    }

    @Test func searchMatchesTitleAndProjectWithoutChangingAttribution() {
        let projectID = UUID()
        let filter = TaskWorkspaceFilter(query: "  equipe  ", projectID: projectID, status: 2)
        #expect(filter.matches(title: "Équipe — préparer ✨", projectName: nil, taskProjectID: projectID, completed: false))
        #expect(filter.matches(title: "Recherche", projectName: "Équipe produit", taskProjectID: projectID, completed: true))
        #expect(!filter.matches(title: "Équipe", projectName: nil, taskProjectID: UUID(), completed: false))
    }

    @Test func renamedProjectUsesCurrentNameWithoutChangingTaskIdentity() {
        let projectID = UUID()
        let filter = TaskWorkspaceFilter(query: "nouveau projet", projectID: projectID, status: 2)
        #expect(filter.matches(title: "Préparer le rapport", projectName: "Nouveau projet", taskProjectID: projectID, completed: false))
        #expect(!filter.matches(title: "Préparer le rapport", projectName: "Ancien projet", taskProjectID: projectID, completed: false))
        #expect(!filter.matches(title: "Préparer le rapport", projectName: "Nouveau projet", taskProjectID: UUID(), completed: false))
    }

    @Test func unassignedAndCompletionFiltersAreIndependent() {
        let pending = TaskWorkspaceFilter(onlyUnassigned: true)
        #expect(pending.matches(title: "自由标题", projectName: nil, taskProjectID: nil, completed: false))
        #expect(!pending.matches(title: "Libre", projectName: nil, taskProjectID: UUID(), completed: false))
        #expect(!pending.matches(title: "Libre", projectName: nil, taskProjectID: nil, completed: true))
        #expect(TaskWorkspaceFilter(status: 1).matches(title: "Terminée", projectName: nil, taskProjectID: nil, completed: true))
    }

    @Test func allStatusesFilterIncludesPendingAndFinishedTasks() {
        let filter = TaskWorkspaceFilter(status: 2)
        #expect(filter.matches(title: "À faire", projectName: nil, taskProjectID: nil, completed: false))
        #expect(filter.matches(title: "Terminée", projectName: nil, taskProjectID: nil, completed: true))
    }
}
