import EventKit
import Observation
import SwiftData

@Observable
@MainActor
final class CalendarCoordinator {
    static let shared = CalendarCoordinator()
    var focusRequest = UUID()
    let calendarManager = CalendarManager()
    let timerSession = TimerSessionModel()
    var appMessage: String?
    private(set) var runtime: TimerRuntime?

    func configureRuntime(container: ModelContainer) {
        guard runtime == nil else { return }
        let context = container.mainContext
        runtime = TimerRuntime(timer: timerSession, save: { completed in
            try SessionHistoryStore.saveIfNeeded(completed, in: context)
        }, startInterval: { [weak self] title in
            guard let self else { return }
            toggleTimer(taskName: title)
            if !timerSession.isBreak, let id = timerSession.sessionID,
               let taskID = UUID(uuidString: UserDefaults.standard.string(forKey: "selectedFocusTaskID") ?? "") {
                do {
                    let tasks = try context.fetch(FetchDescriptor<FocusTask>())
                    if let task = tasks.first(where: { $0.id == taskID && $0.completedAt == nil && $0.title == self.timerSession.sessionTitle }) {
                        try OrganizationStore.capture(sessionID: id, task: task, in: context)
                    }
                } catch { appMessage = String(localized: "L’attribution de la concentration n’a pas pu être enregistrée : ") + error.localizedDescription }
            }
        }, publish: { [weak self] in
            guard let self else { return }
            ActiveSessionSync.shared.capture(timerSession)
            TimerSurfaces.shared.reconcile(timerSession)
            NotificationManager.shared.reconcile(
                enabled: UserDefaults.standard.bool(forKey: "notificationsEnabled"),
                deadline: timerSession.deadline, isBreak: timerSession.isBreak)
        }, reportError: { [weak self] message in
            if let message { self?.appMessage = message }
        }, didComplete: { [weak self] in
            CloudSyncService.shared.scheduleSync()
            Task { await self?.processPendingCalendarFinalizations() }
        })
        TimerSurfaces.shared.publishProfiles()
        ActiveSessionSync.shared.configure(timer: timerSession)
        runtime?.start()
    }
    private var pendingCalendarCreations: [UUID: UUID] = [:]
    private var breakCreationGeneration = UUID()

    private var remainingSeconds: Int { timerSession.remainingSeconds }
    private var deadline: Date? { timerSession.deadline }
    private var activeSessionStartedAt: Date? { timerSession.sessionStartedAt }
    private var activeSessionID: UUID? { timerSession.sessionID }
    private var activeCalendarEventIdentifier: String? { timerSession.calendarEventIdentifier }
    private var activeSessionCalendarIdentifier: String? { timerSession.sessionCalendarIdentifier }
    private var isIntervalStarted: Bool { timerSession.hasStarted }
    private var isBreak: Bool { timerSession.isBreak }

    @MainActor
    @discardableResult
    func updateCalendarEvent(
        identifier: String,
        endDate: Date,
        finalTitle: String? = nil
    ) async -> Bool {
        guard !identifier.isEmpty else { return true }
        if finalTitle == nil {
            guard !timerSession.pendingCalendarDeletionIdentifiers.contains(identifier),
                  !timerSession.pendingCalendarFinalizations.contains(where: { $0.calendarEventIdentifier == identifier }) else { return true }
            timerSession.recordCalendarUpdate(identifier: identifier, endDate: endDate)
        }
        guard calendarManager.refreshAuthorizationStatus() else {
            appMessage = String(localized: "L’accès à Calendrier a été retiré. La mise à jour sera réessayée automatiquement.")
            return false
        }
        guard let event = calendarManager.store.event(withIdentifier: identifier) else {
            if activeCalendarEventIdentifier == identifier {
                timerSession.setCalendarEventIdentifier(nil)
            }
            timerSession.acknowledgeCalendarUpdate(identifier: identifier)
            appMessage = String(localized: "L’événement de cette session a été supprimé ou déplacé dans Calendrier.")
            return true
        }
        do {
            event.endDate = max(endDate, event.startDate.addingTimeInterval(60))
            if let finalTitle {
                event.title = finalTitle
            }
            try calendarManager.store.save(event, span: .thisEvent)
            timerSession.acknowledgeCalendarUpdate(identifier: identifier, endDate: finalTitle == nil ? endDate : nil)
            return true
        } catch {
            appMessage = String(localized: "Impossible de mettre à jour la session dans Calendrier : \(error.localizedDescription). La mise à jour sera réessayée.")
            return false
        }
    }

    @MainActor
    private func removeCalendarEvent(identifier: String) async -> Bool {
        guard calendarManager.refreshAuthorizationStatus() else {
            appMessage = String(localized: "L’accès à Calendrier a été retiré. L’événement existant reste en attente de suppression.")
            return false
        }
        guard let event = calendarManager.store.event(withIdentifier: identifier) else { return true }
        do {
            try calendarManager.store.remove(event, span: .thisEvent)
            return true
        } catch {
            appMessage = String(localized: "Impossible de supprimer la session du calendrier : \(error.localizedDescription)")
            return false
        }
    }

    func processPendingCalendarDeletions() async {
        for identifier in timerSession.pendingCalendarDeletionIdentifiers {
            if await removeCalendarEvent(identifier: identifier) {
                timerSession.acknowledgeCalendarDeletion(identifier: identifier)
            }
        }
    }

    func processPendingCalendarUpdates() async {
        for update in timerSession.pendingCalendarUpdates {
            guard !timerSession.pendingCalendarDeletionIdentifiers.contains(update.identifier) else { continue }
            await updateCalendarEvent(identifier: update.identifier, endDate: update.endDate)
        }
    }

    func processPendingCalendarFinalizations() async {
        for completed in timerSession.pendingCalendarFinalizations {
            guard let identifier = completed.calendarEventIdentifier else {
                timerSession.acknowledgeCalendarFinalization(sessionID: completed.id)
                continue
            }
            if await updateCalendarEvent(
                identifier: identifier,
                endDate: completed.completedAt,
                finalTitle: String(localized: "Concentration · \(completed.title)")
            ) {
                timerSession.acknowledgeCalendarFinalization(sessionID: completed.id)
            }
        }
    }

    func scheduleCalendarEventCreation(sessionID: UUID, selectedCalendarIdentifier: String) {
        guard pendingCalendarCreations[sessionID] == nil else { return }
        let generation = UUID()
        pendingCalendarCreations[sessionID] = generation
        Task {
            await createActiveCalendarEvent(
                sessionID: sessionID,
                selectedCalendarIdentifier: selectedCalendarIdentifier,
                generation: generation
            )
            if pendingCalendarCreations[sessionID] == generation {
                pendingCalendarCreations.removeValue(forKey: sessionID)
            }
        }
    }

    func toggleTimer(taskName: String, focusDuration: Int? = nil) {
        guard timerSession.pendingCompletion == nil else { return }
        let defaults = UserDefaults.standard
        let focusMinutes = focusDuration ?? (defaults.object(forKey: "focusMinutes") == nil ? 25 : defaults.integer(forKey: "focusMinutes"))
        let breakMinutes = defaults.object(forKey: "breakMinutes") == nil ? 5 : defaults.integer(forKey: "breakMinutes")
        let cyclesEnabled = defaults.bool(forKey: "cyclesEnabled")
        let sessionsBeforeLongBreak = defaults.object(forKey: "sessionsBeforeLongBreak") == nil ? 4 : defaults.integer(forKey: "sessionsBeforeLongBreak")
        let longBreakMinutes = defaults.object(forKey: "longBreakMinutes") == nil ? 15 : defaults.integer(forKey: "longBreakMinutes")
        TimerPreferences.migrateAutoStart(in: defaults)
        let autoStartBreak = defaults.bool(forKey: "autoStartBreak")
        let autoStartFocus = defaults.bool(forKey: "autoStartFocus")
        let calendarEnabled = defaults.bool(forKey: "calendarEnabled")
        let selectedCalendarIdentifier = defaults.string(forKey: "selectedCalendarIdentifier") ?? ""
        let now = Date.now
        if timerSession.isRunning, let deadline = timerSession.deadline, deadline <= now {
            _ = timerSession.advance(to: now, focusMinutes: focusMinutes, breakMinutes: breakMinutes)
            return
        }
        let wasRunning = timerSession.isRunning
        if timerSession.state == .ready {
            timerSession.configureCycle(cyclesEnabled ? TimerCycle(
                sessionsBeforeLongBreak: sessionsBeforeLongBreak,
                longBreakMinutes: longBreakMinutes,
                autoStartBreak: autoStartBreak,
                autoStartFocus: autoStartFocus
            ) : nil)
        }
        timerSession.startOrPause(
            focusMinutes: focusMinutes,
            breakMinutes: breakMinutes,
            taskTitle: taskName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? String(localized: "Session de concentration")
                : taskName.trimmingCharacters(in: .whitespacesAndNewlines),
            calendarIdentifier: selectedCalendarIdentifier,
            now: now
        )

        if wasRunning {
            guard !isBreak, calendarEnabled, let identifier = activeCalendarEventIdentifier else { return }
            let endDate = now.addingTimeInterval(Double(remainingSeconds))
            Task {
                await updateCalendarEvent(
                    identifier: identifier,
                    endDate: endDate
                )
            }
            return
        }

        guard !isBreak, calendarEnabled, let sessionID = activeSessionID else { return }
        if let identifier = activeCalendarEventIdentifier {
            let endDate = now.addingTimeInterval(Double(remainingSeconds))
            Task {
                await updateCalendarEvent(
                    identifier: identifier,
                    endDate: endDate
                )
            }
        } else {
            scheduleCalendarEventCreation(sessionID: sessionID, selectedCalendarIdentifier: selectedCalendarIdentifier)
        }
    }


    func cancelPendingCalendarCreations() {
        pendingCalendarCreations.removeAll()
        cancelPendingBreakCreations()
    }

    func cancelPendingBreakCreations() {
        breakCreationGeneration = UUID()
    }

    @MainActor
    private func createActiveCalendarEvent(sessionID: UUID, selectedCalendarIdentifier: String, generation: UUID) async {
        do {
            await calendarManager.requestAccessAndLoadCalendars()
            guard pendingCalendarCreations[sessionID] == generation else { return }
            guard calendarManager.hasFullAccess else {
                appMessage = calendarManager.errorMessage ?? String(localized: "Autorisez l’accès à Calendrier pour y ajouter cette session.")
                return
            }
            guard pendingCalendarCreations[sessionID] == generation,
                  activeSessionID == sessionID,
                  activeCalendarEventIdentifier == nil,
                  isIntervalStarted,
                  !isBreak else { return }

            let startDate = activeSessionStartedAt ?? .now
            let endDate = deadline ?? Date.now.addingTimeInterval(Double(remainingSeconds))
            let event = EKEvent(eventStore: calendarManager.store)
            event.title = String(localized: "Concentration · \(timerSession.sessionTitle.isEmpty ? "Aevora" : timerSession.sessionTitle)")
            event.notes = "Pomodoro session \(sessionID.uuidString)"
            event.startDate = startDate
            event.endDate = max(endDate, startDate.addingTimeInterval(60))

            let sessionCalendarIdentifier = activeSessionCalendarIdentifier ?? selectedCalendarIdentifier
            let selectedCalendar = sessionCalendarIdentifier.isEmpty
                ? calendarManager.store.defaultCalendarForNewEvents
                : calendarManager.calendar(identifier: sessionCalendarIdentifier)
            guard let selectedCalendar, selectedCalendar.allowsContentModifications else {
                appMessage = String(localized: "Le calendrier sélectionné n’est plus disponible. Choisissez-en un autre dans Réglages.")
                return
            }

            let matchingEvents = calendarManager.events(
                forSessionID: sessionID,
                startingAt: startDate
            )
            if let existingEvent = matchingEvents.first {
                existingEvent.startDate = startDate
                existingEvent.endDate = max(endDate, startDate.addingTimeInterval(60))
                existingEvent.title = event.title
                try calendarManager.store.save(existingEvent, span: .thisEvent)
                for duplicate in matchingEvents.dropFirst() {
                    try? calendarManager.store.remove(duplicate, span: .thisEvent)
                }
                if let identifier = existingEvent.eventIdentifier {
                    timerSession.setCalendarEventIdentifier(identifier)
                }
                return
            }

            event.calendar = selectedCalendar
            try calendarManager.store.save(event, span: .thisEvent)
            guard let eventIdentifier = event.eventIdentifier, !eventIdentifier.isEmpty else {
                appMessage = String(localized: "Calendrier n’a pas renvoyé d’identifiant pour cette session. Le minuteur continue normalement.")
                return
            }
            timerSession.setCalendarEventIdentifier(eventIdentifier)
        } catch {
            appMessage = String(localized: "Impossible d’ajouter la session : \(error.localizedDescription)")
        }
    }

    @MainActor
    func addBreakToCalendar(minutes: Int, selectedCalendarIdentifier: String, startingAt startDate: Date = .now) async {
        let generation = breakCreationGeneration
        do {
            await calendarManager.requestAccessAndLoadCalendars()
            guard generation == breakCreationGeneration else { return }
            guard calendarManager.hasFullAccess else {
                appMessage = String(localized: "Autorisez l’accès à Calendrier pour choisir un calendrier et y ajouter cette pause.")
                return
            }
            let event = EKEvent(eventStore: calendarManager.store)
            event.title = String(localized: "Pause recommandée · Aevora")
            event.startDate = startDate
            event.endDate = startDate.addingTimeInterval(Double(minutes * 60))
            let selectedCalendar = selectedCalendarIdentifier.isEmpty
                ? calendarManager.store.defaultCalendarForNewEvents
                : calendarManager.calendar(identifier: selectedCalendarIdentifier)
            guard let selectedCalendar, selectedCalendar.allowsContentModifications else {
                appMessage = String(localized: "Le calendrier sélectionné n’est plus disponible. Choisissez-en un autre dans Réglages.")
                return
            }
            event.calendar = selectedCalendar
            try calendarManager.store.save(event, span: .thisEvent)
            appMessage = String(localized: "Pause de \(minutes) minutes ajoutée à votre calendrier.")
        } catch {
            appMessage = String(localized: "Impossible d’ajouter la pause : \(error.localizedDescription)")
        }
    }
}
