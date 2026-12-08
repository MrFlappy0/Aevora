#if !SWIFT_PACKAGE
import Foundation
import SwiftData
import Testing
@testable import Aevora

@MainActor
private final class FakeCalendarStoreProvider: CalendarStoreProviding {
    struct StoredError: Error, LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }

    var authorizationStatus: CalendarAuthorizationState = .notDetermined
    var nextGrantResult = true
    var grantError: Error?
    var requestAccessHandler: (() async -> Void)?

    var calendarsByID: [String: CalendarDescriptor] = [:]
    var defaultCalendarID: String?
    var eventsByID: [String: CalendarEventRecord] = [:]
    var createdCounter = 0

    var createError: Error?
    var createShouldReturnNilIdentifier = false
    var updateError: Error?
    var removeError: Error?

    private(set) var requestCount = 0
    private(set) var createdPayloads: [(title: String, notes: String?, startDate: Date, endDate: Date, calendarID: String)] = []
    private(set) var updatedPayloads: [(identifier: String, title: String?, startDate: Date?, endDate: Date)] = []
    private(set) var removedIdentifiers: [String] = []

    func requestFullAccessToEvents() async throws -> Bool {
        requestCount += 1
        if let requestAccessHandler {
            await requestAccessHandler()
        }
        if let grantError {
            throw grantError
        }
        if nextGrantResult {
            authorizationStatus = .fullAccess
        } else {
            authorizationStatus = .denied
        }
        return nextGrantResult
    }

    func writableCalendars() -> [CalendarDescriptor] {
        calendarsByID.values.filter(\.allowsContentModifications)
    }

    func defaultCalendarForNewEvents() -> CalendarDescriptor? {
        defaultCalendarID.flatMap { calendarsByID[$0] }
    }

    func calendar(withIdentifier identifier: String) -> CalendarDescriptor? {
        calendarsByID[identifier]
    }

    func event(withIdentifier identifier: String) -> CalendarEventRecord? {
        eventsByID[identifier]
    }

    func events(matchingStart startDate: Date, end endDate: Date) -> [CalendarEventRecord] {
        eventsByID.values.filter { event in
            event.endDate >= startDate && event.startDate <= endDate
        }
    }

    func createEvent(
        title: String,
        notes: String?,
        startDate: Date,
        endDate: Date,
        calendarIdentifier: String
    ) throws -> String? {
        if let createError {
            throw createError
        }
        guard let cal = calendarsByID[calendarIdentifier], cal.allowsContentModifications else {
            throw StoredError(message: "Calendrier indisponible")
        }
        createdPayloads.append((title, notes, startDate, endDate, calendarIdentifier))
        if createShouldReturnNilIdentifier {
            return nil
        }
        createdCounter += 1
        let identifier = "fake-event-\(createdCounter)"
        eventsByID[identifier] = CalendarEventRecord(
            identifier: identifier,
            title: title,
            notes: notes,
            startDate: startDate,
            endDate: endDate,
            calendarIdentifier: calendarIdentifier
        )
        return identifier
    }

    func updateEvent(
        identifier: String,
        title: String?,
        startDate: Date?,
        endDate: Date
    ) throws {
        if let updateError {
            throw updateError
        }
        guard var existing = eventsByID[identifier] else { return }
        if let startDate {
            existing.startDate = startDate
        }
        existing.endDate = max(endDate, existing.startDate.addingTimeInterval(60))
        if let title {
            existing.title = title
        }
        eventsByID[identifier] = existing
        updatedPayloads.append((identifier, title, existing.startDate, existing.endDate))
    }

    func removeEvent(identifier: String) throws {
        if let removeError {
            throw removeError
        }
        eventsByID.removeValue(forKey: identifier)
        removedIdentifiers.append(identifier)
    }

    func updateEventWithNotes(identifier: String, title: String, startDate: Date, endDate: Date, notes: String) throws {
        if let updateError { throw updateError }
        guard var event = eventsByID[identifier] else { throw StoredError(message: "Événement indisponible") }
        event.title = title
        event.startDate = startDate
        event.endDate = max(endDate, startDate.addingTimeInterval(60))
        event.notes = notes
        eventsByID[identifier] = event
        updatedPayloads.append((identifier, title, event.startDate, event.endDate))
    }
}

@Suite
@MainActor
struct CalendarResilienceTests {
    @Test func sessionMarkerRequiresACompleteFirstLine() {
        let id = UUID()
        let marker = CalendarSessionNotes.marker(id)
        #expect(CalendarSessionNotes.matches(marker, id: id))
        #expect(CalendarSessionNotes.matches(CalendarSessionNotes.contents(id: id, note: "Première ligne\nDeuxième ligne"), id: id))
        #expect(!CalendarSessionNotes.matches("Avant " + marker, id: id))
        #expect(!CalendarSessionNotes.matches(marker + "-suffixe", id: id))
        #expect(!CalendarSessionNotes.matches("Autre\n" + marker, id: id))
        #expect(!CalendarSessionNotes.matches("Référence client : \(id.uuidString)\nÉvénement sans marqueur", id: id))
        #expect(!CalendarSessionNotes.matches("Préfixe Pomodoro session \(id.uuidString)", id: id))
    }

    @Test func calendarNotePreferenceDefaultsPrivateAndPreservesLegacyCalendarOptIn() throws {
        let fresh = try makeDefaults()
        defer { fresh.defaults.removePersistentDomain(forName: fresh.name) }
        #expect(!CalendarSessionNotes.migrateIncludeUserNotesPreference(defaults: fresh.defaults))
        #expect(fresh.defaults.bool(forKey: CalendarSessionNotes.includeUserNotesPreferenceKey) == false)

        let legacy = try makeDefaults()
        defer { legacy.defaults.removePersistentDomain(forName: legacy.name) }
        legacy.defaults.set(true, forKey: "calendarEnabled")
        #expect(CalendarSessionNotes.migrateIncludeUserNotesPreference(defaults: legacy.defaults))
        #expect(CalendarSessionNotes.migrateIncludeUserNotesPreference(defaults: legacy.defaults))
    }

    @Test func newCalendarEventsOmitPrivateNotesAndLaterEditsDoNotRewriteThem() async throws {
        let storage = try ModelContainer(for: Schema(PomodoroSchemaV3.models),
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let provider = FakeCalendarStoreProvider()
        provider.authorizationStatus = .fullAccess
        provider.calendarsByID["target"] = CalendarDescriptor(id: "target", title: "Target", source: "Local", allowsContentModifications: true)
        let defaultsFixture = try makeDefaults()
        let defaults = defaultsFixture.defaults
        defer { defaults.removePersistentDomain(forName: defaultsFixture.name) }
        let id = UUID(), start = Date.now.addingTimeInterval(-3600)
        let session = PomodoroSession(title: "Private", startedAt: start, durationMinutes: 25, sessionID: id)
        storage.mainContext.insert(session)
        var detail = WorkspaceArchive.Detail(id: id)
        detail.notes = "Personal note"
        try WorkspaceStore.stage(detail, in: storage.mainContext)
        try storage.mainContext.save()
        let service = CalendarHistoryService(manager: CalendarManager(storeProvider: provider), context: storage.mainContext,
            defaults: defaults, allowsCloud: false)

        await service.add(session, calendarIdentifier: "target")
        let eventID = try #require(provider.eventsByID.keys.first)
        #expect(provider.eventsByID[eventID]?.notes == CalendarSessionNotes.marker(id))

        var event = try #require(provider.eventsByID[eventID])
        event.notes = CalendarSessionNotes.contents(id: id, note: "Previously exported")
        provider.eventsByID[eventID] = event
        try service.updateEvent(for: session)
        #expect(provider.eventsByID[eventID]?.notes == CalendarSessionNotes.contents(id: id, note: "Previously exported"))

        service.updateLinkedEventNotes(for: id, note: "Personal note changed")
        #expect(provider.eventsByID[eventID]?.notes == CalendarSessionNotes.contents(id: id, note: "Previously exported"))
    }
    private func makeDefaults() throws -> (defaults: UserDefaults, name: String) {
        let name = "CalendarResilienceTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        return (defaults, name)
    }

    private func makeInMemoryContainer() throws -> ModelContainer {
        try ModelContainer(
            for: PomodoroSession.self, FocusTask.self, FocusProject.self, SessionOrganization.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
    }

    private func seedWritableCalendar(
        in provider: FakeCalendarStoreProvider,
        id: String = "cal-work",
        title: String = "Travail",
        makeDefault: Bool = true
    ) {
        provider.calendarsByID[id] = CalendarDescriptor(
            id: id,
            title: title,
            source: "iCloud",
            allowsContentModifications: true
        )
        if makeDefault {
            provider.defaultCalendarID = id
        }
    }

    private func waitForPendingCreations(on coordinator: CalendarCoordinator) async {
        for _ in 0..<200 where coordinator.hasPendingCalendarCreations {
            await Task.yield()
        }
    }

    @Test func loadIfAuthorizedClearsStaleErrorAfterSettingsGrant() async {
        let provider = FakeCalendarStoreProvider()
        provider.authorizationStatus = .notDetermined
        provider.nextGrantResult = false
        let manager = CalendarManager(storeProvider: provider)

        await manager.requestAccessAndLoadCalendars()
        #expect(!manager.hasFullAccess)
        #expect(manager.errorMessage != nil)

        seedWritableCalendar(in: provider)
        provider.authorizationStatus = .fullAccess
        manager.loadIfAuthorized()

        #expect(manager.hasFullAccess)
        #expect(manager.errorMessage == nil)
        #expect(manager.calendars.count == 1)
    }

    @Test func denialRestrictionAndWriteOnlyNeverBlockTimerOrSaving() async throws {
        let (defaults, suiteName) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let container = try makeInMemoryContainer()
        let start = Date(timeIntervalSince1970: 1_760_000_000)

        for blockedStatus in [CalendarAuthorizationState.denied, .restricted, .writeOnly] {
            let provider = FakeCalendarStoreProvider()
            provider.authorizationStatus = blockedStatus
            provider.nextGrantResult = false
            let manager = CalendarManager(storeProvider: provider)
            defaults.set(true, forKey: "calendarEnabled")
            let coordinator = CalendarCoordinator(
                timerSession: TimerSessionModel(defaults: defaults, now: start),
                calendarManager: manager,
                defaults: defaults,
                publishesSurfaces: false
            )
            coordinator.configureRuntime(container: container)
            defer { coordinator.runtime?.stop() }

            coordinator.toggleTimer(taskName: "Session malgré refus", focusDuration: 5, breakDuration: 5, now: start)
            await waitForPendingCreations(on: coordinator)

            #expect(coordinator.timerSession.state == .focusing)
            #expect(!manager.hasFullAccess)
            #expect(provider.createdPayloads.isEmpty)

            _ = try coordinator.execute(
                .finishEarlyAndKeep(breakDuration: 5),
                context: FocusCommandContext(now: start.addingTimeInterval(120)),
                in: container.mainContext
            )
            #expect(coordinator.timerSession.pendingCompletion == nil)
            _ = try coordinator.execute(.abandonAndReset(), in: container.mainContext)
        }

        let savedCount = try container.mainContext.fetchCount(FetchDescriptor<PomodoroSession>())
        #expect(savedCount == 3)
    }

    @Test func creationDeduplicatesSessionAndNeverDeletesThirdPartyEventsInSameWindow() async throws {
        let (defaults, suiteName) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let provider = FakeCalendarStoreProvider()
        provider.authorizationStatus = .fullAccess
        seedWritableCalendar(in: provider)

        let sessionID = UUID()
        let start = Date(timeIntervalSince1970: 1_760_010_000)
        let marker = "Pomodoro session \(sessionID.uuidString)"

        provider.eventsByID["existing-primary"] = CalendarEventRecord(
            identifier: "existing-primary",
            title: "Concentration · Ancien",
            notes: marker,
            startDate: start,
            endDate: start.addingTimeInterval(600),
            calendarIdentifier: "cal-work"
        )
        provider.eventsByID["existing-dup"] = CalendarEventRecord(
            identifier: "existing-dup",
            title: "Concentration · Doublon",
            notes: marker,
            startDate: start.addingTimeInterval(30),
            endDate: start.addingTimeInterval(630),
            calendarIdentifier: "cal-work"
        )
        provider.eventsByID["third-party"] = CalendarEventRecord(
            identifier: "third-party",
            title: "Réunion produit",
            notes: "Ordre du jour équipe",
            startDate: start.addingTimeInterval(120),
            endDate: start.addingTimeInterval(1800),
            calendarIdentifier: "cal-work"
        )

        let manager = CalendarManager(storeProvider: provider)
        let coordinator = CalendarCoordinator(
            timerSession: TimerSessionModel(defaults: defaults, now: start),
            calendarManager: manager,
            defaults: defaults,
            publishesSurfaces: false
        )
        defaults.set(true, forKey: "calendarEnabled")
        defaults.set("cal-work", forKey: "selectedCalendarIdentifier")

        _ = try coordinator.startFocus(
            attribution: .none,
            fallbackTitle: "Revue architecture",
            focusDuration: 25,
            breakDuration: 5,
            now: start
        )
        let startedSessionID = try #require(coordinator.timerSession.sessionID)

        // Swap stored markers to match the newly generated sessionID, simulating pre-existing interrupted writes.
        let activeMarker = "Pomodoro session \(startedSessionID.uuidString)"
        provider.eventsByID["existing-primary"]?.notes = activeMarker
        provider.eventsByID["existing-dup"]?.notes = activeMarker

        await waitForPendingCreations(on: coordinator)

        #expect(provider.createdPayloads.isEmpty)
        #expect(coordinator.timerSession.calendarEventIdentifier == "existing-primary")
        #expect(provider.removedIdentifiers == ["existing-dup"])
        #expect(provider.eventsByID["third-party"] != nil)
        #expect(provider.eventsByID["existing-primary"]?.title.contains("Revue architecture") == true)
    }

    @Test func missingOrReadOnlySelectedCalendarReportsClearlyWithoutBlockingTimer() async throws {
        let (defaults, suiteName) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let provider = FakeCalendarStoreProvider()
        provider.authorizationStatus = .fullAccess
        provider.calendarsByID["cal-readonly"] = CalendarDescriptor(
            id: "cal-readonly",
            title: "Jours fériés",
            source: "Abonnement",
            allowsContentModifications: false
        )
        let manager = CalendarManager(storeProvider: provider)
        let start = Date(timeIntervalSince1970: 1_760_020_000)
        defaults.set(true, forKey: "calendarEnabled")
        defaults.set("cal-readonly", forKey: "selectedCalendarIdentifier")

        let coordinator = CalendarCoordinator(
            timerSession: TimerSessionModel(defaults: defaults, now: start),
            calendarManager: manager,
            defaults: defaults,
            publishesSurfaces: false
        )
        coordinator.toggleTimer(taskName: "Test lecture seule", focusDuration: 15, breakDuration: 5, now: start)
        await waitForPendingCreations(on: coordinator)

        #expect(coordinator.timerSession.state == .focusing)
        #expect(coordinator.timerSession.calendarEventIdentifier == nil)
        #expect(coordinator.appMessage == String(localized: "Le calendrier sélectionné n’est plus disponible. Choisissez-en un autre dans Réglages."))
    }

    @Test func revocationQueuesUpdatesDeletionsFinalizationsAndDrainsUponRestore() async throws {
        let (defaults, suiteName) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let provider = FakeCalendarStoreProvider()
        provider.authorizationStatus = .fullAccess
        seedWritableCalendar(in: provider)
        let manager = CalendarManager(storeProvider: provider)
        let start = Date(timeIntervalSince1970: 1_760_030_000)

        defaults.set(true, forKey: "calendarEnabled")
        defaults.set("cal-work", forKey: "selectedCalendarIdentifier")

        let timer = TimerSessionModel(defaults: defaults, now: start)
        let coordinator = CalendarCoordinator(
            timerSession: timer,
            calendarManager: manager,
            defaults: defaults,
            publishesSurfaces: false
        )

        coordinator.toggleTimer(taskName: "Focus durable", focusDuration: 10, breakDuration: 5, now: start)
        await waitForPendingCreations(on: coordinator)
        let createdID = try #require(timer.calendarEventIdentifier)
        #expect(provider.eventsByID[createdID] != nil)

        // Revoke access mid-session before extending & finishing.
        provider.authorizationStatus = .denied
        provider.nextGrantResult = false

        _ = try coordinator.execute(
            .extendByFiveMinutes(updateCalendar: true),
            context: FocusCommandContext(now: start.addingTimeInterval(60))
        )
        // Wait for async update task to observe denied status.
        for _ in 0..<20 { await Task.yield() }
        #expect(!timer.pendingCalendarUpdates.isEmpty)

        // Simulate natural completion with queue preserved during revocation.
        _ = timer.advance(to: start.addingTimeInterval(900), focusMinutes: 10, breakMinutes: 5)
        timer.acknowledgeCompletion(id: try #require(timer.pendingCompletion?.id))
        await coordinator.processPendingCalendarFinalizations()
        #expect(timer.pendingCalendarFinalizations.count == 1)

        // Start & reset a separate orphaned calendar identifier while revoked to queue pending deletion.
        let (delDefaults, delSuiteName) = try makeDefaults()
        defer { delDefaults.removePersistentDomain(forName: delSuiteName) }
        let orphanTimer = TimerSessionModel(defaults: delDefaults, now: start)
        let orphanCoordinator = CalendarCoordinator(
            timerSession: orphanTimer,
            calendarManager: manager,
            defaults: delDefaults,
            publishesSurfaces: false
        )
        orphanTimer.startOrPause(focusMinutes: 10, breakMinutes: 5, taskTitle: "Orphelin", calendarIdentifier: "cal-work", now: start)
        orphanTimer.setCalendarEventIdentifier("orphan-event-id")
        provider.eventsByID["orphan-event-id"] = CalendarEventRecord(
            identifier: "orphan-event-id",
            title: "Orphan",
            notes: nil,
            startDate: start,
            endDate: start.addingTimeInterval(300),
            calendarIdentifier: "cal-work"
        )
        _ = orphanTimer.reset(focusMinutes: 10, breakMinutes: 5)
        await orphanCoordinator.processPendingCalendarDeletions()
        #expect(orphanTimer.pendingCalendarDeletionIdentifiers == ["orphan-event-id"])
        #expect(provider.eventsByID["orphan-event-id"] != nil)

        // Restore access and process all pending queues idempotently.
        provider.authorizationStatus = .fullAccess
        await coordinator.processPendingCalendarFinalizations()
        await coordinator.processPendingCalendarUpdates()
        await orphanCoordinator.processPendingCalendarDeletions()

        #expect(timer.pendingCalendarFinalizations.isEmpty)
        #expect(orphanTimer.pendingCalendarDeletionIdentifiers.isEmpty)
        #expect(provider.eventsByID["orphan-event-id"] == nil)
    }

    @Test func externallyDeletedEventClearsIdentifierWhileEditedNotesStillUpdate() async {
        let (defaults, suiteName) = try! makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let provider = FakeCalendarStoreProvider()
        provider.authorizationStatus = .fullAccess
        seedWritableCalendar(in: provider)
        let manager = CalendarManager(storeProvider: provider)
        let start = Date(timeIntervalSince1970: 1_760_040_000)

        let timer = TimerSessionModel(defaults: defaults, now: start)
        let coordinator = CalendarCoordinator(
            timerSession: timer,
            calendarManager: manager,
            defaults: defaults,
            publishesSurfaces: false
        )
        defaults.set(true, forKey: "calendarEnabled")
        coordinator.toggleTimer(taskName: "Note modifiée", focusDuration: 15, breakDuration: 5, now: start)
        await waitForPendingCreations(on: coordinator)
        let id = timer.calendarEventIdentifier!

        // External user edit to event notes on Calendar app still preserves identifier-based update.
        provider.eventsByID[id]?.notes = "Edited externally by owner"
        let updated = await coordinator.updateCalendarEvent(identifier: id, endDate: start.addingTimeInterval(1200))
        #expect(updated)
        #expect(timer.calendarEventIdentifier == id)

        // External deletion removes the event from store; update must clear stale identifier gracefully.
        provider.eventsByID.removeValue(forKey: id)
        let handledDeletion = await coordinator.updateCalendarEvent(identifier: id, endDate: start.addingTimeInterval(1500))
        #expect(handledDeletion)
        #expect(timer.calendarEventIdentifier == nil)
        #expect(coordinator.appMessage == String(localized: "L’événement de cette session a été supprimé ou déplacé dans Calendrier."))
    }

    @Test func breakCreationCancellationBeforeAuthorizationPreventsOrphanBreakEvent() async throws {
        let (defaults, suiteName) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let provider = FakeCalendarStoreProvider()
        provider.authorizationStatus = .notDetermined
        seedWritableCalendar(in: provider)
        let manager = CalendarManager(storeProvider: provider)
        let start = Date(timeIntervalSince1970: 1_760_050_000)

        let coordinator = CalendarCoordinator(
            timerSession: TimerSessionModel(defaults: defaults, now: start),
            calendarManager: manager,
            defaults: defaults,
            publishesSurfaces: false
        )
        provider.requestAccessHandler = {
            // Cancel break creation while waiting for prompt response.
            coordinator.cancelPendingBreakCreations()
        }

        await coordinator.addBreakToCalendar(minutes: 10, selectedCalendarIdentifier: "cal-work", startingAt: start)
        #expect(provider.createdPayloads.isEmpty)

        // Without cancellation, break event is created normally.
        provider.requestAccessHandler = nil
        await coordinator.addBreakToCalendar(minutes: 10, selectedCalendarIdentifier: "cal-work", startingAt: start)
        #expect(provider.createdPayloads.count == 1)
        #expect(provider.createdPayloads[0].title == String(localized: "Pause recommandée · Aevora"))
    }

    @Test func creationNilIdentifierAndThrownErrorsNeverBlockTimer() async throws {
        let (defaults, suiteName) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let provider = FakeCalendarStoreProvider()
        provider.authorizationStatus = .fullAccess
        provider.createShouldReturnNilIdentifier = true
        seedWritableCalendar(in: provider)
        let manager = CalendarManager(storeProvider: provider)
        let start = Date.now.addingTimeInterval(-30)

        defaults.set(true, forKey: "calendarEnabled")
        let coordinator = CalendarCoordinator(
            timerSession: TimerSessionModel(defaults: defaults, now: start),
            calendarManager: manager,
            defaults: defaults,
            publishesSurfaces: false
        )
        coordinator.toggleTimer(taskName: "Sans ID EventKit", focusDuration: 10, breakDuration: 5, now: start)
        await waitForPendingCreations(on: coordinator)

        #expect(coordinator.timerSession.state == .focusing)
        #expect(coordinator.timerSession.calendarEventIdentifier == nil)
        #expect(coordinator.appMessage == String(localized: "Calendrier n’a pas renvoyé d’identifiant pour cette session. Le minuteur continue normalement."))

        provider.createShouldReturnNilIdentifier = false
        provider.createError = FakeCalendarStoreProvider.StoredError(message: "Erreur disque calendrier")
        _ = try coordinator.execute(.abandonAndReset(), context: FocusCommandContext(now: start.addingTimeInterval(5)))
        coordinator.toggleTimer(taskName: "Erreur écriture", focusDuration: 10, breakDuration: 5, now: start.addingTimeInterval(10))
        await waitForPendingCreations(on: coordinator)
        #expect(coordinator.timerSession.state == .focusing)
        #expect(coordinator.appMessage?.contains("Erreur disque calendrier") == true)
    }

    @Test func appIntentsAndSelectionCommandsEnforceValidationBusyAndMissingEntities() throws {
        let (defaults, suiteName) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let container = try makeInMemoryContainer()
        let coordinator = CalendarCoordinator(defaults: defaults, publishesSurfaces: false)
        coordinator.configureRuntime(container: container)
        defer { coordinator.runtime?.stop() }

        let oversizedTitle = String(repeating: "a", count: TitleValidation.maxUTF8Bytes + 1)
        #expect(throws: FocusIntentError.self) {
            try AevoraCommands.execute(.start, minutes: 25, title: oversizedTitle, container: container, coordinator: coordinator)
        }

        #expect(throws: FocusIntentError.taskMissing) {
            try FocusSelectionCommands.start(
                profileID: nil,
                taskID: UUID(),
                container: container,
                coordinator: coordinator,
                defaults: defaults
            )
        }

        #expect(throws: FocusIntentError.projectMissing) {
            try FocusSelectionCommands.start(
                profileID: nil,
                taskID: nil,
                projectID: UUID(),
                container: container,
                coordinator: coordinator,
                defaults: defaults
            )
        }

        #expect(throws: FocusIntentError.profileMissing) {
            try FocusSelectionCommands.start(
                profileID: "inexistant",
                taskID: nil,
                container: container,
                coordinator: coordinator,
                defaults: defaults
            )
        }

        let startOutcome = try AevoraCommands.execute(
            .start,
            minutes: 25,
            title: "Intent valide",
            commandID: "intent-start-1",
            container: container,
            coordinator: coordinator
        )
        #expect(startOutcome.didExecute)

        // Repeating a different command while focusing must not replace the active interval.
        let secondStart = try AevoraCommands.execute(
            .start,
            minutes: 45,
            title: "Remplacement interdit",
            commandID: "intent-start-2",
            container: container,
            coordinator: coordinator
        )
        if case .rejected(.notApplicable) = secondStart {
            // Expected
        } else {
            Issue.record("Une seconde commande start ne doit pas remplacer l’intervalle actif")
        }

        _ = try AevoraCommands.execute(.pause, container: container, coordinator: coordinator)
        #expect(coordinator.timerSession.state == .focusPaused)
        _ = try AevoraCommands.execute(.resume, container: container, coordinator: coordinator)
        #expect(coordinator.timerSession.state == .focusing)
    }

    @Test func sceneCoordinatorDefaultsCalendarAndCancelsPendingWorkOnDisable() async throws {
        let (defaults, suiteName) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let container = try makeInMemoryContainer()
        let provider = FakeCalendarStoreProvider()
        provider.authorizationStatus = .fullAccess
        seedWritableCalendar(in: provider, id: "cal-default", makeDefault: true)
        let manager = CalendarManager(storeProvider: provider)

        let timer = TimerSessionModel(defaults: defaults)
        let coordinator = CalendarCoordinator(
            timerSession: timer,
            calendarManager: manager,
            defaults: defaults,
            publishesSurfaces: false
        )
        let sceneCoordinator = AppSceneCoordinator(
            notificationManager: NotificationManager(),
            calendarCoordinator: coordinator,
            defaults: defaults,
            effects: AppSceneEffects(
                configureRuntime: { coord, cont in coord.configureRuntime(container: cont) },
                processRuntime: { $0.runtime?.process() },
                reconcileSurfaces: { _, _ in },
                publishProfiles: {},
                syncSpotlight: { _, _, _ in },
                currentFocusFilter: { nil },
                synchronizeCloud: {},
                synchronizeRemoteSession: {},
                loadCalendarIfAuthorized: { $0.loadIfAuthorized() },
                processPendingCalendarWork: { _ in }
            )
        )

        await sceneCoordinator.handleInitialAppearance(modelContext: container.mainContext)
        defer { coordinator.runtime?.stop() }

        #expect(defaults.string(forKey: "selectedCalendarIdentifier") == "cal-default")

        sceneCoordinator.handleCalendarPreferenceChanged(isEnabled: false)
        #expect(!coordinator.hasPendingCalendarCreations)
    }
}

@MainActor struct CalendarHistoryTests {
    @Test func deniedPermissionRefreshesTheDisplayedAuthorization() async throws {
        let provider = FakeCalendarStoreProvider()
        provider.nextGrantResult = false
        let manager = CalendarManager(storeProvider: provider)
        await manager.requestAccessAndLoadCalendars()
        #expect(manager.authorization == .denied)
        #expect(!CalendarHistoryService.presentation(status: .notAdded, authorization: manager.authorization).canRequestAccess)
        provider.authorizationStatus = .unavailable
        #expect(!manager.refreshAuthorizationStatus())
        #expect(manager.authorization == .unavailable)
    }

    @Test func presentationSeparatesAuthorizationFromEventState() {
        for authorization in [CalendarAuthorizationState.denied, .restricted, .unavailable] {
            let result = CalendarHistoryService.presentation(status: .confirmed, authorization: authorization)
            #expect(!result.canAdd && !result.canVerify && !result.canRequestAccess)
            #expect(result.title != CalendarHistoryService.Status.confirmed.title)
        }
        for authorization in [CalendarAuthorizationState.notDetermined, .writeOnly] {
            #expect(CalendarHistoryService.presentation(status: .notAdded, authorization: authorization).canRequestAccess)
        }
        #expect(CalendarHistoryService.presentation(status: .notAdded, authorization: .fullAccess).canAdd)
        #expect(!CalendarHistoryService.presentation(status: .notAdded, authorization: .fullAccess, hasWritableCalendar: false).canAdd)
        #expect(CalendarHistoryService.presentation(status: .uncertain, authorization: .fullAccess).canVerify)
        #expect(CalendarHistoryService.Status(storedValue: "added") == .confirmed)
        #expect(CalendarHistoryService.Status(storedValue: "unverifiable") == .uncertain)
    }

    @Test func automaticVerificationFindsTheEventAndNeverReinsertsItOrRequestsAccess() throws {
        let (storage, provider, defaults, suite) = try fixtures()
        defer { defaults.removePersistentDomain(forName: suite) }
        let id = UUID(), start = Date.now.addingTimeInterval(-3600)
        let session = PomodoroSession(title: "History", startedAt: start, durationMinutes: 25, sessionID: id)
        storage.mainContext.insert(session)
        try storage.mainContext.save()
        provider.eventsByID["existing"] = .init(identifier: "existing", title: "Event",
            notes: "Pomodoro session \(id.uuidString)", startDate: start,
            endDate: start.addingTimeInterval(1500), calendarIdentifier: "target")
        let service = CalendarHistoryService(manager: CalendarManager(storeProvider: provider), context: storage.mainContext,
            defaults: defaults, allowsCloud: false)
        service.verifyIfNeeded(id)
        #expect(service.status(id) == .confirmed)
        provider.eventsByID.removeAll()
        storage.mainContext.insert(FocusTask(title: "Unsaved user draft"))
        service.verifyIfNeeded(id, force: true)
        #expect(service.status(id) == .confirmed)
        #expect(storage.mainContext.hasChanges)
        #expect(try ModelContext(storage).fetchCount(FetchDescriptor<FocusTask>()) == 0)
        storage.mainContext.rollback()
        service.verifyIfNeeded(id, force: true)
        #expect(service.status(id) == .missing)
        provider.authorizationStatus = .denied
        service.verifyIfNeeded(id, force: true)
        #expect(service.status(id) == .missing)
        #expect(provider.requestCount == 0)
        #expect(provider.createdPayloads.isEmpty && provider.updatedPayloads.isEmpty && provider.removedIdentifiers.isEmpty)
        #expect(session.sessionID == id && session.startedAt == start && session.durationMinutes == 25)
    }

    @Test func eventUpdateIsExplicitAndRejectsDeniedOrReadOnlyCalendars() async throws {
        let (storage, provider, defaults, suite) = try fixtures()
        defer { defaults.removePersistentDomain(forName: suite) }
        let id = UUID(), start = Date.now.addingTimeInterval(-3600)
        let session = PomodoroSession(title: "History", startedAt: start, durationMinutes: 25, sessionID: id)
        storage.mainContext.insert(session)
        try WorkspaceStore.stage(.init(id: id), in: storage.mainContext)
        try storage.mainContext.save()
        let service = CalendarHistoryService(manager: CalendarManager(storeProvider: provider), context: storage.mainContext,
            defaults: defaults, allowsCloud: false)
        await service.add(session, calendarIdentifier: "target")
        #expect(service.canUpdateEvent(for: session))
        #expect(provider.updatedPayloads.isEmpty)
        var detail = try WorkspaceStore.detail(id, in: storage.mainContext)
        detail.notes = "Updated note"
        try WorkspaceStore.stage(detail, in: storage.mainContext)
        try storage.mainContext.save()
        let eventID = try #require(provider.eventsByID.keys.first)
        let before = try #require(provider.eventsByID[eventID])
        provider.updateError = FakeCalendarStoreProvider.StoredError(message: "Save failed")
        #expect(throws: (any Error).self) { try service.updateEvent(for: session) }
        #expect(provider.eventsByID[eventID] == before)
        provider.updateError = nil
        try service.updateEvent(for: session)
        #expect(provider.eventsByID[eventID]?.notes == CalendarSessionNotes.contents(id: id, note: "Updated note"))
        #expect(provider.eventsByID[eventID]?.title == String(localized: "Concentration · \(session.title)"))
        #expect(provider.eventsByID[eventID]?.startDate == start)
        #expect(provider.eventsByID[eventID]?.endDate == start.addingTimeInterval(1500))
        #expect(provider.updatedPayloads.count == 1 && provider.createdPayloads.count == 1)
        #expect(provider.updatedPayloads.first?.startDate == start)
        #expect(provider.updatedPayloads.first?.endDate == start.addingTimeInterval(1500))
        provider.authorizationStatus = .denied
        #expect(!service.canUpdateEvent(for: session))
        #expect(throws: SharedFocusError.self) { try service.updateEvent(for: session) }
        provider.authorizationStatus = .fullAccess
        provider.calendarsByID["target"] = .init(id: "target", title: "Read only", source: "Local", allowsContentModifications: false)
        #expect(!service.canUpdateEvent(for: session))
        #expect(throws: SharedFocusError.self) { try service.updateEvent(for: session) }
        #expect(provider.updatedPayloads.count == 1)
        #expect(session.sessionID == id && session.startedAt == start && session.durationMinutes == 25)
    }

    @Test func savedNotesUpdateExistingCalendarEventWithoutPromptOrEventCreation() async throws {
        let (storage, provider, defaults, suite) = try fixtures()
        defer { defaults.removePersistentDomain(forName: suite) }
        let id = UUID(), start = Date.now.addingTimeInterval(-3600)
        let session = PomodoroSession(title: "Focus", startedAt: start, durationMinutes: 25, sessionID: id)
        storage.mainContext.insert(session)
        try WorkspaceStore.stage(.init(id: id), in: storage.mainContext)
        try storage.mainContext.save()
        let service = CalendarHistoryService(manager: CalendarManager(storeProvider: provider), context: storage.mainContext,
            defaults: defaults, allowsCloud: false)
        await service.add(session, calendarIdentifier: "target")
        let eventID = try #require(provider.eventsByID.keys.first)
        let before = try #require(provider.eventsByID[eventID])
        var detail = try WorkspaceStore.detail(id, in: storage.mainContext)
        detail.notes = "Added after the session"
        try WorkspaceStore.stage(detail, in: storage.mainContext)
        try storage.mainContext.save()

        service.updateLinkedEventNotes(for: id, note: detail.notes)
        let updated = try #require(provider.eventsByID[eventID])
        #expect(updated.notes == CalendarSessionNotes.contents(id: id, note: "Added after the session"))
        #expect(updated.title == before.title && updated.startDate == before.startDate && updated.endDate == before.endDate)
        #expect(provider.createdPayloads.count == 1 && provider.updatedPayloads.count == 1)
        #expect(provider.requestCount == 0)

        service.updateLinkedEventNotes(for: id, note: detail.notes)
        #expect(provider.updatedPayloads.count == 1)
        provider.authorizationStatus = .denied
        detail.notes = "Still saved locally"
        try WorkspaceStore.stage(detail, in: storage.mainContext)
        try storage.mainContext.save()
        service.updateLinkedEventNotes(for: id, note: detail.notes)
        #expect(provider.eventsByID[eventID]?.notes == updated.notes)
        #expect(provider.createdPayloads.count == 1 && provider.updatedPayloads.count == 1)
        #expect(provider.requestCount == 0)
        #expect(try WorkspaceStore.detail(id, in: storage.mainContext).notes == "Still saved locally")
    }

    @Test func confirmedSharedNoteUpdatesLinkedCalendarEvent() async throws {
        let (storage, provider, defaults, suite) = try fixtures()
        defer { defaults.removePersistentDomain(forName: suite) }
        let id = UUID(), start = Date.now.addingTimeInterval(-3600)
        let session = PomodoroSession(title: "Shared", startedAt: start, durationMinutes: 25, sessionID: id)
        storage.mainContext.insert(session)
        try WorkspaceStore.stage(.init(id: id), in: storage.mainContext)
        try storage.mainContext.save()
        let service = CalendarHistoryService(manager: CalendarManager(storeProvider: provider), context: storage.mainContext,
            defaults: defaults, allowsCloud: false)
        await service.add(session, calendarIdentifier: "target")
        let eventID = try #require(provider.eventsByID.keys.first)
        var detail = try WorkspaceStore.detail(id, in: storage.mainContext)
        detail.notes = "Confirmed shared note"
        let ownerID = try #require(defaults.string(forKey: "activeSessionDeviceID.v1").flatMap(UUID.init(uuidString:)))
        let plan = SharedFocusPlan(focusMinutes: 25, breakMinutes: 5, longBreakMinutes: 15,
            sessionsBeforeLongBreak: 4, cyclesEnabled: false, autoStartBreak: false, autoStartFocus: false,
            calendarOwnerID: ownerID, calendarIdentifier: "target")
        var state = try SharedFocusState.start(id: id, originID: ownerID, device: "Mac", title: session.title,
            minutes: 25, commandID: UUID(), serverNow: start, detail: detail, plan: plan)
        state.revision = 2
        await service.reconcile(state)

        #expect(provider.eventsByID[eventID]?.notes == CalendarSessionNotes.contents(id: id, note: "Confirmed shared note"))
        #expect(provider.updatedPayloads.count == 1 && provider.createdPayloads.count == 1)
        #expect(provider.requestCount == 0)
    }

    private func fixtures() throws -> (ModelContainer, FakeCalendarStoreProvider, UserDefaults, String) {
        let storage = try ModelContainer(for: Schema(PomodoroSchemaV3.models),
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let provider = FakeCalendarStoreProvider()
        provider.authorizationStatus = .fullAccess
        provider.calendarsByID["target"] = CalendarDescriptor(id: "target", title: "Target", source: "Local", allowsContentModifications: true)
        provider.defaultCalendarID = "target"
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.set(true, forKey: "calendarEnabled") // Legacy opt-in fixture: preserve prior export behavior.
        return (storage, provider, defaults, suite)
    }

    @Test func legacySessionRequiresPresenceCheckBeforeExplicitAddition() async throws {
        let (storage, provider, defaults, suite) = try fixtures()
        defer { defaults.removePersistentDomain(forName: suite) }
        let session = PomodoroSession(title: "Legacy", startedAt: .now, durationMinutes: 10)
        storage.mainContext.insert(session)
        _ = try OrganizationStore.metadata(for: session, in: storage.mainContext)
        try storage.mainContext.save()
        let id = try #require(session.sessionID)
        let service = CalendarHistoryService(manager: CalendarManager(storeProvider: provider), context: storage.mainContext,
                                             defaults: defaults, allowsCloud: false)
        #expect(service.status(id) == .uncertain)
        await service.add(session, calendarIdentifier: "target")
        #expect(provider.createdPayloads.isEmpty)
        try service.check(session)
        #expect(service.status(id) == .missing)
        await service.add(session, calendarIdentifier: "target", allowMissing: true)
        await service.add(session, calendarIdentifier: "target", allowMissing: true)
        #expect(provider.createdPayloads.count == 1)
        #expect(session.sessionID == id)
    }

    @Test func repeatedRetroactiveAddAndPresenceCheckDoNotReinsertMissingEvent() async throws {
        let (storage, provider, defaults, suite) = try fixtures()
        defer { defaults.removePersistentDomain(forName: suite) }
        let session = PomodoroSession(title: "History", startedAt: .now.addingTimeInterval(-3600), durationMinutes: 25, sessionID: UUID())
        storage.mainContext.insert(session)
        try WorkspaceStore.stage(.init(id: try #require(session.sessionID)), in: storage.mainContext)
        try storage.mainContext.save()
        let service = CalendarHistoryService(manager: CalendarManager(storeProvider: provider), context: storage.mainContext,
                                             defaults: defaults, allowsCloud: false)
        await service.add(session, calendarIdentifier: "target")
        await service.add(session, calendarIdentifier: "target")
        let id = try #require(session.sessionID)
        #expect(provider.createdPayloads.count == 1)
        #expect(service.status(id) == .confirmed)
        provider.eventsByID.removeAll()
        try service.check(session)
        #expect(service.status(id) == .missing)
        await service.add(session, calendarIdentifier: "target")
        #expect(provider.createdPayloads.count == 1)
    }

    @Test func unknownEventKitOutcomeStaysUncertainAcrossRetries() async throws {
        let (storage, provider, defaults, suite) = try fixtures()
        defer { defaults.removePersistentDomain(forName: suite) }
        provider.createShouldReturnNilIdentifier = true
        let session = PomodoroSession(title: "History", startedAt: .now, durationMinutes: 10, sessionID: UUID())
        storage.mainContext.insert(session)
        try WorkspaceStore.stage(.init(id: try #require(session.sessionID)), in: storage.mainContext)
        try storage.mainContext.save()
        let service = CalendarHistoryService(manager: CalendarManager(storeProvider: provider), context: storage.mainContext,
                                             defaults: defaults, allowsCloud: false)
        await service.add(session, calendarIdentifier: "target")
        await service.add(session, calendarIdentifier: "target")
        #expect(service.status(try #require(session.sessionID)) == .uncertain)
        #expect(provider.createdPayloads.count == 1)
    }

    @Test func sessionChangedDuringPermissionRequestDoesNotCreateEvent() async throws {
        let (storage, provider, defaults, suite) = try fixtures()
        defer { defaults.removePersistentDomain(forName: suite) }
        provider.authorizationStatus = .notDetermined
        let session = PomodoroSession(title: "History", startedAt: .now, durationMinutes: 10, sessionID: UUID())
        storage.mainContext.insert(session)
        try WorkspaceStore.stage(.init(id: try #require(session.sessionID)), in: storage.mainContext)
        try storage.mainContext.save()
        provider.requestAccessHandler = { session.durationMinutes = 20 }
        let service = CalendarHistoryService(manager: CalendarManager(storeProvider: provider), context: storage.mainContext,
                                             defaults: defaults, allowsCloud: false)
        await service.add(session, calendarIdentifier: "target")
        #expect(provider.createdPayloads.isEmpty)
    }
}
#endif
