import Foundation
import Observation
import OSLog
import SwiftData

@Observable
@MainActor
final class CalendarCoordinator {
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "Aevora",
        category: "CalendarCoordinator"
    )
    static let shared: CalendarCoordinator = {
        #if DEBUG
        if let suite = ProcessInfo.processInfo.environment["AEVORA_ISOLATED_DEFAULTS_SUITE"],
           !suite.isEmpty,
           let defaults = UserDefaults(suiteName: suite) {
            let failSaveFlag = ProcessInfo.processInfo.environment["AEVORA_FAIL_SAVE_FLAG"].map { flag in
                flag.hasPrefix("/") || flag.isEmpty
                    ? flag
                    : FileManager.default.temporaryDirectory.appendingPathComponent(flag).path
            }
            let coordinator = CalendarCoordinator(
                defaults: defaults,
                publishesSurfaces: false,
                saveContext: { context in
                    if let failSaveFlag, !failSaveFlag.isEmpty,
                       FileManager.default.fileExists(atPath: failSaveFlag) {
                        throw CocoaError(.fileWriteNoPermission)
                    }
                    try context.save()
                }
            )
            if let rawAttempts = ProcessInfo.processInfo.environment["AEVORA_FAIL_SAVE_ATTEMPTS"],
               let attempts = Int(rawAttempts), attempts > 0 {
                coordinator.remainingSimulatedHistorySaveFailures = attempts
            }
            return coordinator
        }
        #endif
        return CalendarCoordinator()
    }()
    #if DEBUG
    private var remainingSimulatedHistorySaveFailures = 0
    #endif
    var focusRequest = UUID()
    var requestedRoute: AppRoute?
    let calendarManager: CalendarManager
    let timerSession: TimerSessionModel
    var appMessage: String?
    private(set) var preparationCleanupDiagnostic: String?
    private(set) var runtime: TimerRuntime?
    private(set) var sharedFocus: SharedFocusController?
    private(set) var sharedFocusV3Transport: SharedFocusV3TransportAdapter?
    private(set) var historyCalendar: CalendarHistoryService?
    let defaults: UserDefaults
    private let publishesSurfaces: Bool
    private let surfaceSnapshotDefaults: UserDefaults?
    private var modelContext: ModelContext?
    private var saveContext: (ModelContext) throws -> Void
    private var commandLedger: FocusCommandLedger

    /// Archive mutation must wait until shared authority has confirmed an idle state.
    var sharedDataIsIdle: Bool {
        guard timerSession.hasSharedAuthority else { return true }
        guard let sharedFocus, sharedFocus.enabled, sharedFocus.checkedAt != nil,
              !sharedFocus.pending, !sharedFocus.busy, sharedFocus.message == nil else { return false }
        return sharedFocus.state?.terminal != false
    }

    func enableUnifiedCloudIfIdle() {
        guard publishesSurfaces, defaults.bool(forKey: "cloudSyncEnabled.v1"),
              !defaults.bool(forKey: "unifiedCloudReactivationRequired.v1"),
              let identifier = CloudSyncService.configuredIdentifier,
              defaults.string(forKey: "cloudSyncOwner.v1")?.hasPrefix(identifier + ":") == true,
              let sharedFocus else { return }
        sharedFocus.activateUnifiedIfIdle()
    }

    /// Additive cloud merges never replace the runtime or its captured attribution.
    var canSynchronizeArchive: Bool {
        modelContext?.hasChanges != true && timerSession.pendingCompletion == nil
    }

    var activeCloudProtectedIDs: Set<UUID> {
        var ids = timerSession.protectedAttributionSessionIDs
        if let sharedFocus { ids.formUnion(sharedFocus.protectedSessionIDs) }
        return ids
    }

    func withArchiveReservation(_ operation: () throws -> Void) async throws {
        guard (timerSession.state == .ready || timerSession.state == .breakReady),
              timerSession.pendingCompletion == nil else {
            throw SharedFocusError.notApplicable
        }
        if timerSession.hasSharedAuthority {
            guard let sharedFocus else { throw SharedFocusError.unavailable }
            try await sharedFocus.withArchiveReservation {
                guard !timerSession.hasStarted, timerSession.pendingCompletion == nil else {
                    throw SharedFocusError.notApplicable
                }
                try operation()
            }
        } else {
            try operation()
        }
    }

    init(
        timerSession: TimerSessionModel? = nil,
        calendarManager: CalendarManager? = nil,
        defaults: UserDefaults = .standard,
        surfaceSnapshotDefaults: UserDefaults? = TimerSurfaceSnapshot.sharedDefaults,
        publishesSurfaces: Bool = true,
        saveContext: @escaping (ModelContext) throws -> Void = { try $0.save() },
        sharedFocusController: SharedFocusController? = nil
    ) {
        if publishesSurfaces { SharedFocusController.restoreAuthority(in: defaults) }
        self.timerSession = timerSession ?? TimerSessionModel(defaults: defaults)
        self.calendarManager = calendarManager ?? CalendarManager()
        self.defaults = defaults
        self.surfaceSnapshotDefaults = surfaceSnapshotDefaults
        CalendarSessionNotes.migrateIncludeUserNotesPreference(defaults: defaults)
        self.publishesSurfaces = publishesSurfaces
        self.saveContext = saveContext
        self.commandLedger = FocusCommandLedger(defaults: defaults)
        self.sharedFocus = sharedFocusController
    }

    func configureRuntime(container: ModelContainer) {
        let context = container.mainContext
        self.modelContext = context
        let installationID = SharedFocusV3TransportAdapter.installationID(defaults: defaults)
        let sharedAdapter: SharedFocusV3TransportAdapter? = publishesSurfaces
            ? CloudSyncService.configuredIdentifier.map {
                SharedFocusV3TransportAdapter(identifier: $0, ownerID: installationID)
            }
            : nil
        sharedFocusV3Transport = sharedAdapter
        let sharedTransport: (any SharedFocusTransporting)? = sharedAdapter
        let claimTransport: (any SharedFocusCalendarClaiming)? = sharedAdapter
        if publishesSurfaces, sharedFocus == nil {
            sharedFocus = SharedFocusController(
                timer: timerSession, context: context, defaults: defaults, transport: sharedTransport,
                accountChanged: { Task { await CloudSyncService.shared.handleAccountChange() } },
                confirmed: { [weak self] state in
                    guard let self, let service = self.historyCalendar else { return }
                    Task { await service.reconcile(state) }
                }
            )
        }
        if historyCalendar == nil {
            historyCalendar = CalendarHistoryService(manager: calendarManager, context: context, defaults: defaults,
                allowsCloud: publishesSurfaces, claimTransport: claimTransport)
        }
        enableUnifiedCloudIfIdle()
        do {
            try OrganizationStore.pruneUnactivatedPreparations(
                protectedSessionIDs: timerSession.protectedAttributionSessionIDs.union(sharedFocus?.protectedSessionIDs ?? []),
                in: context,
                save: saveContext
            )
            preparationCleanupDiagnostic = nil
        } catch {
            let detail = String(reflecting: error)
            preparationCleanupDiagnostic = detail
            Self.logger.error("Could not prune unactivated preparations; retained entries can be retried. \(detail, privacy: .public)")
        }
        guard runtime == nil else { return }
        runtime = TimerRuntime(timer: timerSession, defaults: defaults, save: { [weak self] completed in
            let baseSave = self?.saveContext ?? { try $0.save() }
            try SessionHistoryStore.saveIfNeeded(completed, in: context, save: { ctx in
                #if DEBUG
                if let self, self.remainingSimulatedHistorySaveFailures > 0 {
                    self.remainingSimulatedHistorySaveFailures -= 1
                    throw CocoaError(.fileWriteNoPermission)
                }
                #endif
                try baseSave(ctx)
            })
        }, startInterval: { [weak self] title in
            guard let self else { return }
            if timerSession.state == .ready {
                let target = timerSession.activeAttributionTarget ?? .none
                do {
                    _ = try execute(
                        .startFocus(attribution: target, fallbackTitle: title),
                        in: context
                    )
                } catch let error as FocusStartPreparationError {
                    timerSession.clearActiveAttributionTarget()
                    if case .task(let taskID) = target,
                       defaults.string(forKey: "selectedFocusTaskID") == taskID.uuidString {
                        defaults.removeObject(forKey: "selectedFocusTaskID")
                    }
                    appMessage = error.localizedDescription
                } catch let error as SharedFocusError {
                    appMessage = error.localizedDescription
                } catch {
                    appMessage = String(localized: "L’attribution de la concentration n’a pas pu être enregistrée : \(error.localizedDescription)")
                }
                return
            }
            _ = try? execute(.resume, in: context)
        }, publish: { [weak self] in
            guard let self, publishesSurfaces else { return }
            TimerSurfaces.shared.reconcile(timerSession)
            NotificationManager.shared.reconcile(
                enabled: defaults.bool(forKey: "notificationsEnabled"),
                deadline: timerSession.deadline, isBreak: timerSession.isBreak)
        }, reportError: { [weak self] message in
            if let message { self?.appMessage = message }
        }, didComplete: { [weak self, weak container] completed in
            guard let self else { return }
            if publishesSurfaces {
                CloudSyncService.shared.scheduleSync()
            }
            Task { [weak self, weak container] in
                guard let self, let container else { return }
                await self.processPendingCalendarFinalizations()
                if let session = try? SessionHistoryStore.session(id: completed.id, in: container.mainContext) {
                    try? self.historyCalendar?.check(session)
                }
            }
        })
        if publishesSurfaces {
            TimerSurfaces.shared.publishProfiles()
        }
        runtime?.start()
    }

    /// Performs the explicit V2 to V3 transition after every installation and
    /// pending outbox has been reviewed by the operator.
    func sharedFocusV3MigrationIsComplete() async throws -> Bool {
        guard let sharedFocusV3Transport else { throw SharedFocusError.unavailable }
        return try await sharedFocusV3Transport.migrationIsComplete()
    }

    func activateSharedFocusV3Migration(
        authorization: SharedFocusV3MigrationAuthorization
    ) async throws -> SharedFocusV3RemoteSnapshot {
        guard let sharedFocus, let sharedFocusV3Transport,
              sharedFocus.beginV3Migration() else {
            throw SharedFocusError.unavailable
        }
        do {
            let result = try await sharedFocusV3Transport.activateMigration(authorization: authorization)
            sharedFocus.endV3Migration()
            return result
        } catch {
            sharedFocus.endV3Migration(message: error.localizedDescription)
            throw error
        }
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
        guard calendarManager.storeProvider.event(withIdentifier: identifier) != nil else {
            if activeCalendarEventIdentifier == identifier {
                timerSession.setCalendarEventIdentifier(nil)
            }
            timerSession.acknowledgeCalendarUpdate(identifier: identifier)
            appMessage = String(localized: "L’événement de cette session a été supprimé ou déplacé dans Calendrier.")
            return true
        }
        do {
            try calendarManager.storeProvider.updateEvent(
                identifier: identifier,
                title: finalTitle,
                startDate: nil,
                endDate: endDate
            )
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
        guard calendarManager.storeProvider.event(withIdentifier: identifier) != nil else { return true }
        do {
            try calendarManager.storeProvider.removeEvent(identifier: identifier)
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

    private func currentFocusMinutes() -> Int {
        guard defaults.object(forKey: "focusMinutes") != nil else { return 25 }
        return min(max(defaults.integer(forKey: "focusMinutes"), 1), 180)
    }

    private func currentBreakMinutes() -> Int {
        guard defaults.object(forKey: "breakMinutes") != nil else { return 5 }
        return min(max(defaults.integer(forKey: "breakMinutes"), 1), 30)
    }

    private func recordCommandIfPresent(_ commandID: String?) {
        guard let commandID else { return }
        commandLedger.record(commandID)
    }

    @discardableResult
    func execute(
        _ command: FocusCommand,
        context: FocusCommandContext = .init(),
        in contextOverride: ModelContext? = nil,
        save: ((ModelContext) throws -> Void)? = nil
    ) throws -> FocusCommandOutcome {
        if timerSession.isRunning, let deadline = timerSession.deadline, deadline <= context.now {
            if let runtime {
                runtime.process(now: context.now)
            } else {
                _ = timerSession.advance(
                    to: context.now,
                    focusMinutes: currentFocusMinutes(),
                    breakMinutes: currentBreakMinutes()
                )
            }
        }

        if let commandID = context.commandID, commandLedger.contains(commandID) {
            return .rejected(.duplicateCommand)
        }
        if let expectedGeneration = context.expectedGeneration,
           timerSession.transitionGeneration != expectedGeneration {
            return .rejected(.staleGeneration(expected: expectedGeneration, actual: timerSession.transitionGeneration))
        }
        if let expectedSessionID = context.expectedSessionID,
           timerSession.sessionID != expectedSessionID {
            return .rejected(.staleSession(expected: expectedSessionID, actual: timerSession.sessionID))
        }
        if let expectedState = context.expectedState,
           timerSession.state != expectedState {
            return .rejected(.staleState(expected: expectedState, actual: timerSession.state))
        }
        if context.requiresExpectedDeadline, context.expectedDeadline == nil {
            return .rejected(.staleSnapshot)
        }
        if let expectedDeadline = context.expectedDeadline {
            guard let actualDeadline = timerSession.deadline,
                  abs(expectedDeadline.timeIntervalSince(actualDeadline)) < 0.001 else {
                return .rejected(.staleSnapshot)
            }
        }
        if context.requiresExpectedRemainingSeconds, context.expectedRemainingSeconds == nil {
            return .rejected(.staleSnapshot)
        }
        if let expectedRemainingSeconds = context.expectedRemainingSeconds,
           timerSession.remainingSeconds != expectedRemainingSeconds {
            return .rejected(.staleSnapshot)
        }
        if context.requireActiveFocus {
            guard timerSession.hasStarted, !timerSession.isBreak else {
                return .rejected(.notApplicable)
            }
        }

        if case .retryPendingSave = command {
            // Only retryPendingSave can proceed while a completion is waiting to be saved.
        } else if timerSession.pendingCompletion != nil {
            return .rejected(.pendingCompletion)
        }

        if let sharedFocus, sharedFocus.enabled {
            let action: SharedFocusCommand.Action?
            var sharedDuration: Int?
            switch command {
            case .pause: action = .pause
            case .resume: action = .resume
            case .extendByFiveMinutes: action = .addFive
            case .shortenByFiveMinutes: action = .removeFive
            case .finishEarlyAndKeep: action = .finish
            case .abandonAndReset: action = .abandon
            case .prepareFocusAfterBreak:
                action = .prepareFocus
            case .startRecommendedBreak(let minutes, _, _) where minutes == 10 || minutes == 15:
                action = minutes == 10 ? .recommendedBreak10 : .recommendedBreak15
            case .deferBreakRecommendation:
                action = .deferRecommendation
            case .toggle where timerSession.hasStarted:
                action = timerSession.isRunning ? .pause : .resume
            case .retryPendingSave:
                Task { await sharedFocus.synchronize() }
                return .rejected(.pendingCompletion)
            case .startFocus, .toggle:
                action = nil
            case .setFocusDuration(let minutes, _) where timerSession.state == .focusPaused:
                action = .setPausedFocusDuration
                sharedDuration = min(max(minutes, 1), 180)
            case .setFocusDuration:
                guard !timerSession.hasStarted else { return .rejected(.notApplicable) }
                action = nil
            default:
                return .rejected(.notApplicable)
            }
            if let action {
                try sharedFocus.enqueue(action, id: context.commandID.flatMap(UUID.init(uuidString:)) ?? UUID(),
                                        minutes: sharedDuration)
                recordCommandIfPresent(context.commandID)
                // The command is queued, not yet executed. UI state follows the confirmed receipt.
                return .queued
            }
        }

        switch command {
        case .prepareFocusAfterBreak(let focusDuration):
            let resolvedFocus = focusDuration ?? currentFocusMinutes()
            guard timerSession.prepareFocusAfterBreak(focusMinutes: resolvedFocus) else {
                return .rejected(.notApplicable)
            }
            TimerSurfaceSnapshot.clearBreakIntervalID(in: defaults)
            recordCommandIfPresent(context.commandID)
            return .executed(sessionID: timerSession.sessionID, generation: timerSession.transitionGeneration)

        case .setFocusDuration(let minutes, let updateCalendar):
            guard !timerSession.isRunning, !timerSession.isBreak else {
                return .rejected(.notApplicable)
            }
            let previousRemaining = timerSession.remainingSeconds
            let clamped = min(max(minutes, 1), 180)
            timerSession.setFocusDuration(clamped)
            let shouldUpdateCalendar = updateCalendar ?? defaults.bool(forKey: "calendarEnabled")
            if timerSession.remainingSeconds != previousRemaining,
               timerSession.hasStarted,
               shouldUpdateCalendar,
               let identifier = timerSession.calendarEventIdentifier {
                let endDate = context.now.addingTimeInterval(Double(timerSession.remainingSeconds))
                Task {
                    await self.updateCalendarEvent(identifier: identifier, endDate: endDate)
                }
            }
            recordCommandIfPresent(context.commandID)
            return .executed(sessionID: timerSession.sessionID, generation: timerSession.transitionGeneration)

        case .startFocus(let attribution, let fallbackTitle, let focusDuration, let breakDuration):
            guard let sessionID = try startFocus(
                attribution: attribution,
                fallbackTitle: fallbackTitle,
                focusDuration: focusDuration,
                breakDuration: breakDuration,
                in: contextOverride,
                save: save,
                now: context.now,
                commandID: context.commandID.flatMap(UUID.init(uuidString:))
            ) else {
                return .rejected(.notApplicable)
            }
            TimerSurfaceSnapshot.clearBreakIntervalID(in: defaults)
            recordCommandIfPresent(context.commandID)
            if sharedFocus?.enabled == true { return .queued }
            return .executed(sessionID: sessionID, generation: timerSession.transitionGeneration)

        case .pause:
            guard timerSession.isRunning else {
                return .rejected(.notApplicable)
            }
            toggleTimer(taskName: timerSession.sessionTitle, now: context.now)
            recordCommandIfPresent(context.commandID)
            return .executed(sessionID: timerSession.sessionID, generation: timerSession.transitionGeneration)

        case .resume:
            guard timerSession.state == .focusPaused || timerSession.state == .breakPaused || timerSession.state == .breakReady else {
                return .rejected(.notApplicable)
            }
            toggleTimer(taskName: timerSession.sessionTitle, now: context.now)
            recordCommandIfPresent(context.commandID)
            return .executed(sessionID: timerSession.sessionID, generation: timerSession.transitionGeneration)

        case .toggle(let fallbackTitle, let focusDuration, let breakDuration):
            if timerSession.state == .ready {
                guard let sessionID = try startFocus(
                    attribution: .none,
                    fallbackTitle: fallbackTitle,
                    focusDuration: focusDuration,
                    breakDuration: breakDuration,
                    in: contextOverride,
                    save: save,
                    now: context.now,
                    commandID: context.commandID.flatMap(UUID.init(uuidString:))
                ) else {
                    return .rejected(.notApplicable)
                }
                recordCommandIfPresent(context.commandID)
                if sharedFocus?.enabled == true { return .queued }
                return .executed(sessionID: sessionID, generation: timerSession.transitionGeneration)
            }
            toggleTimer(
                taskName: timerSession.sessionTitle,
                focusDuration: focusDuration,
                breakDuration: breakDuration,
                now: context.now
            )
            recordCommandIfPresent(context.commandID)
            return .executed(sessionID: timerSession.sessionID, generation: timerSession.transitionGeneration)

        case .extendByFiveMinutes(let updateCalendar):
            let shouldUpdateCalendar = updateCalendar ?? defaults.bool(forKey: "calendarEnabled")
            guard timerSession.addFiveMinutes(at: context.now, updateCalendar: shouldUpdateCalendar) else {
                return .rejected(.notApplicable)
            }
            if shouldUpdateCalendar, !timerSession.pendingCalendarUpdates.isEmpty {
                Task { await self.processPendingCalendarUpdates() }
            }
            recordCommandIfPresent(context.commandID)
            return .executed(sessionID: timerSession.sessionID, generation: timerSession.transitionGeneration)

        case .shortenByFiveMinutes(let updateCalendar):
            let shouldUpdateCalendar = updateCalendar ?? defaults.bool(forKey: "calendarEnabled")
            guard timerSession.removeFiveMinutes(at: context.now, updateCalendar: shouldUpdateCalendar) else {
                return .rejected(.notApplicable)
            }
            if shouldUpdateCalendar, !timerSession.pendingCalendarUpdates.isEmpty {
                Task { await self.processPendingCalendarUpdates() }
            }
            recordCommandIfPresent(context.commandID)
            return .executed(sessionID: timerSession.sessionID, generation: timerSession.transitionGeneration)

        case .finishEarlyAndKeep(let breakDuration):
            let resolvedBreak = breakDuration ?? currentBreakMinutes()
            guard let completed = timerSession.finishFocusEarly(at: context.now, breakMinutes: resolvedBreak) else {
                return .rejected(.notApplicable)
            }
            recordCommandIfPresent(context.commandID)
            if let runtime {
                runtime.finishPending()
            } else if let resolvedContext = contextOverride ?? modelContext {
                configureRuntime(container: resolvedContext.container)
            }
            return .executed(sessionID: completed.id, generation: timerSession.transitionGeneration)

        case .abandonAndReset(let focusDuration, let breakDuration):
            guard timerSession.hasStarted || timerSession.completedFocusCount > 0 || timerSession.lastCompletion != nil else {
                return .rejected(.notApplicable)
            }
            cancelPendingCalendarCreations()
            _ = timerSession.reset(
                focusMinutes: focusDuration ?? currentFocusMinutes(),
                breakMinutes: breakDuration ?? currentBreakMinutes()
            )
            TimerSurfaceSnapshot.clearBreakIntervalID(in: defaults)
            if !timerSession.pendingCalendarDeletionIdentifiers.isEmpty {
                Task { await self.processPendingCalendarDeletions() }
            }
            recordCommandIfPresent(context.commandID)
            return .executed(sessionID: nil, generation: timerSession.transitionGeneration)

        case .deferBreakRecommendation:
            timerSession.deferBreakRecommendation(at: context.now)
            return .executed(sessionID: timerSession.sessionID, generation: timerSession.transitionGeneration)

        case .startRecommendedBreak(let minutes, let addToCalendar, let calendarIdentifier):
            guard timerSession.startRecommendedBreak(minutes: minutes, now: context.now) else {
                return .rejected(.notApplicable)
            }
            TimerSurfaceSnapshot.clearBreakIntervalID(in: defaults)
            timerSession.resetFocusSinceBreak()
            let shouldAddCalendar = addToCalendar ?? (defaults.bool(forKey: "calendarEnabled") && defaults.bool(forKey: "calendarBreaksEnabled"))
            if shouldAddCalendar {
                let calID = calendarIdentifier ?? (defaults.string(forKey: "selectedCalendarIdentifier") ?? "")
                Task {
                    await self.addBreakToCalendar(
                        minutes: minutes,
                        selectedCalendarIdentifier: calID,
                        startingAt: context.now
                    )
                }
            }
            recordCommandIfPresent(context.commandID)
            return .executed(sessionID: nil, generation: timerSession.transitionGeneration)

        case .retryPendingSave:
            guard let pending = timerSession.pendingCompletion else {
                return .rejected(.notApplicable)
            }
            if let runtime {
                runtime.finishPending()
            } else if let resolvedContext = contextOverride ?? modelContext {
                configureRuntime(container: resolvedContext.container)
            }
            guard runtime != nil else {
                return .failed(appMessage)
            }
            if timerSession.pendingCompletion == nil {
                recordCommandIfPresent(context.commandID)
                return .executed(sessionID: pending.id, generation: timerSession.transitionGeneration)
            }
            return .failed(appMessage)
        }
    }

    @discardableResult
    func executeSurfaceAction(
        action: String,
        intervalID: String,
        commandID: String? = nil,
        expectedStateRaw: String? = nil,
        now: Date = .now
    ) -> FocusCommandOutcome {
        if expectedStateRaw == "pendingSave" {
            if timerSession.pendingCompletion != nil {
                return .rejected(.pendingCompletion)
            }
            return .rejected(.staleSnapshot)
        }

        let currentSurfaceSnapshot = TimerSurfaceSnapshot.read(from: surfaceSnapshotDefaults)
        let commandWasRecorded = commandID.map(commandLedger.contains) ?? false
        let expectedState: TimerState?
        if let expectedStateRaw {
            guard let parsed = TimerState(rawValue: expectedStateRaw) else {
                return .rejected(.staleSnapshot)
            }
            expectedState = parsed
        } else {
            expectedState = currentSurfaceSnapshot.flatMap { TimerState(rawValue: $0.state) }
        }

        func hasCurrentSurfaceToken(for action: String) -> Bool {
            if commandWasRecorded { return true }
            guard let currentSurfaceSnapshot,
                  currentSurfaceSnapshot.intervalID == intervalID else { return false }
            return commandID == currentSurfaceSnapshot.commandToken(for: action)
        }

        if action == "toggleControl" {
            guard let expectedState else { return .rejected(.staleSnapshot) }
            guard hasCurrentSurfaceToken(for: action) else {
                return .rejected(.staleSnapshot)
            }
            let expectedSessionID: UUID?
            switch expectedState {
            case .focusing, .focusPaused:
                guard let parsedID = UUID(uuidString: intervalID) else {
                    return .rejected(.staleSnapshot)
                }
                expectedSessionID = parsedID
            case .takingBreak, .breakPaused:
                guard let parsedID = UUID(uuidString: intervalID) else {
                    return .rejected(.staleSnapshot)
                }
                if let activeBreakID = TimerSurfaceSnapshot.currentBreakIntervalID(in: defaults),
                   activeBreakID != parsedID {
                    return .rejected(.staleSnapshot)
                }
                expectedSessionID = nil
            case .ready, .breakReady:
                expectedSessionID = nil
            }
            do {
                return try execute(
                    .toggle(
                        fallbackTitle: "",
                        focusDuration: currentFocusMinutes(),
                        breakDuration: currentBreakMinutes()
                    ),
                    context: FocusCommandContext(
                        commandID: commandID,
                        expectedState: expectedState,
                        expectedSessionID: expectedSessionID,
                        expectedDeadline: expectedState.isRunning ? currentSurfaceSnapshot?.deadline : nil,
                        expectedRemainingSeconds: expectedState.isRunning ? nil : currentSurfaceSnapshot?.remainingSeconds,
                        requiresExpectedDeadline: expectedState.isRunning,
                        requiresExpectedRemainingSeconds: expectedState == .focusPaused || expectedState == .breakPaused,
                        now: now
                    )
                )
            } catch let error as SharedFocusError {
                appMessage = error.localizedDescription
                return .failed(appMessage)
            } catch {
                appMessage = String(localized: "L’attribution de la concentration n’a pas pu être enregistrée : \(error.localizedDescription)")
                return .failed(appMessage)
            }
        }

        guard let parsedIntervalID = UUID(uuidString: intervalID) else {
            return .rejected(.staleSnapshot)
        }
        let command: FocusCommand
        let isBreakTarget: Bool
        let requiresExpectedDeadline: Bool
        let requiresExpectedRemainingSeconds: Bool
        switch action {
        case "pause":
            command = .pause
            isBreakTarget = expectedState == .takingBreak
            requiresExpectedDeadline = true
            requiresExpectedRemainingSeconds = false
        case "resume":
            command = .resume
            isBreakTarget = expectedState == .breakPaused
            requiresExpectedDeadline = false
            requiresExpectedRemainingSeconds = true
        case "addFive":
            if expectedState == .takingBreak || expectedState == .breakPaused {
                return .rejected(.notApplicable)
            }
            command = .extendByFiveMinutes(updateCalendar: nil)
            isBreakTarget = false
            requiresExpectedDeadline = true
            requiresExpectedRemainingSeconds = false
        default:
            return .rejected(.notApplicable)
        }

        guard hasCurrentSurfaceToken(for: action) else {
            return .rejected(.staleSnapshot)
        }

        if isBreakTarget {
            if let activeBreakID = TimerSurfaceSnapshot.currentBreakIntervalID(in: defaults),
               activeBreakID != parsedIntervalID {
                return .rejected(.staleSession(expected: parsedIntervalID, actual: activeBreakID))
            }
            return (try? execute(
                command,
                context: FocusCommandContext(
                    commandID: commandID,
                    expectedState: expectedState,
                    expectedSessionID: nil,
                    expectedDeadline: currentSurfaceSnapshot?.deadline,
                    expectedRemainingSeconds: action == "resume" ? currentSurfaceSnapshot?.remainingSeconds : nil,
                    requiresExpectedDeadline: requiresExpectedDeadline,
                    requiresExpectedRemainingSeconds: requiresExpectedRemainingSeconds,
                    requireActiveFocus: false,
                    now: now
                )
            )) ?? .rejected(.notApplicable)
        }

        return (try? execute(
            command,
            context: FocusCommandContext(
                commandID: commandID,
                expectedState: expectedState,
                expectedSessionID: parsedIntervalID,
                expectedDeadline: action == "pause" || action == "addFive" ? currentSurfaceSnapshot?.deadline : nil,
                expectedRemainingSeconds: action == "resume" ? currentSurfaceSnapshot?.remainingSeconds : nil,
                requiresExpectedDeadline: requiresExpectedDeadline,
                requiresExpectedRemainingSeconds: requiresExpectedRemainingSeconds,
                requireActiveFocus: true,
                now: now
            )
        )) ?? .rejected(.notApplicable)
    }

    @discardableResult
    func handleSurfaceCommand(_ command: FocusSurfaceCommand, now: Date = .now) -> FocusCommandOutcome {
        let expectedState: TimerState
        let mappedCommand: FocusCommand
        switch command.action {
        case .pause:
            guard command.deadline != nil else { return .rejected(.staleSnapshot) }
            expectedState = .focusing
            mappedCommand = .pause
        case .resume:
            guard command.remainingSeconds != nil else { return .rejected(.staleSnapshot) }
            expectedState = .focusPaused
            mappedCommand = .resume
        }
        return (try? execute(
            mappedCommand,
            context: FocusCommandContext(
                commandID: command.commandID,
                expectedState: expectedState,
                expectedSessionID: command.sessionID,
                expectedDeadline: command.action == .pause ? command.deadline : nil,
                expectedRemainingSeconds: command.action == .resume ? command.remainingSeconds : nil,
                requireActiveFocus: true,
                now: now
            )
        )) ?? .rejected(.notApplicable)
    }

    @discardableResult
    func startFocus(
        attribution: FocusAttributionTarget = .none,
        fallbackTitle: String = "",
        focusDuration: Int? = nil,
        breakDuration: Int? = nil,
        in context: ModelContext? = nil,
        save: ((ModelContext) throws -> Void)? = nil,
        now: Date = .now,
        commandID: UUID? = nil
    ) throws -> UUID? {
        guard timerSession.pendingCompletion == nil else { return nil }
        let resolvedContext = context ?? modelContext
        if attribution != .none && resolvedContext == nil {
            throw FocusIntentError.storageUnavailable
        }

        let focusMinutes = focusDuration ?? (defaults.object(forKey: "focusMinutes") == nil ? 25 : defaults.integer(forKey: "focusMinutes"))
        let breakMinutes = breakDuration ?? (defaults.object(forKey: "breakMinutes") == nil ? 5 : defaults.integer(forKey: "breakMinutes"))

        if timerSession.isRunning, let deadline = timerSession.deadline, deadline <= now {
            _ = timerSession.advance(to: now, focusMinutes: focusMinutes, breakMinutes: breakMinutes)
        }

        guard timerSession.state == .ready else {
            return nil
        }
        if let sharedFocus, sharedFocus.enabled, !sharedFocus.canStartFocus {
            // Confirm shared authority before saving task/project preparation locally.
            // An unready remote state must not leave an orphan attribution for a start
            // command that cannot safely be submitted.
            throw SharedFocusError.unavailable
        }

        let prepared: PreparedFocusStart
        if let resolvedContext {
            prepared = try OrganizationStore.prepareAndCaptureFocusStart(
                target: attribution,
                fallbackTitle: fallbackTitle,
                in: resolvedContext,
                save: save ?? saveContext
            )
        } else {
            switch TitleValidation.validateOptional(fallbackTitle) {
            case .success(let normalized):
                prepared = PreparedFocusStart(
                    sessionID: UUID(),
                    taskTitle: normalized ?? String(localized: "Session de concentration"),
                    attribution: .none,
                    organization: nil
                )
            case .failure(.tooLongUTF8(let actualBytes, let maxBytes)):
                throw FocusStartPreparationError.titleTooLong(actualBytes: actualBytes, maxBytes: maxBytes)
            case .failure(let issue):
                throw issue
            }
        }

        if let resolvedContext {
            try WorkspaceStore.capturePreparation(id: prepared.sessionID, title: prepared.taskTitle,
                                                  in: resolvedContext, defaults: defaults, now: now)
        }
        if let sharedFocus, sharedFocus.enabled {
            let detail = try resolvedContext.map { try WorkspaceStore.detail(prepared.sessionID, in: $0) }
            TimerPreferences.migrateAutoStart(in: defaults)
            var plan = SharedFocusPlan(focusMinutes: min(max(focusMinutes, 1), 180),
                breakMinutes: min(max(breakMinutes, 1), 30),
                longBreakMinutes: min(max(defaults.object(forKey: "longBreakMinutes") as? Int ?? 15, 1), 60),
                sessionsBeforeLongBreak: min(max(defaults.object(forKey: "sessionsBeforeLongBreak") as? Int ?? 4, 1), 12),
                cyclesEnabled: defaults.bool(forKey: "cyclesEnabled"),
                autoStartBreak: defaults.bool(forKey: "autoStartBreak"), autoStartFocus: defaults.bool(forKey: "autoStartFocus"))
            if defaults.bool(forKey: "calendarEnabled") {
                plan.calendarOwnerID = defaults.string(forKey: "activeSessionDeviceID.v1").flatMap(UUID.init(uuidString:))
                plan.calendarIdentifier = defaults.string(forKey: "selectedCalendarIdentifier") ?? ""
            }
            if let previous = sharedFocus.state, previous.phase == .completed, previous.isBreak,
               let previousPlan = previous.plan, previousPlan.sessionsBeforeLongBreak == plan.sessionsBeforeLongBreak {
                plan.progress = previousPlan.progress
            }
            try sharedFocus.start(id: prepared.sessionID, title: prepared.taskTitle,
                                  minutes: focusMinutes, detail: detail, organization: prepared.organization, plan: plan, commandID: commandID ?? UUID())
        } else {
            activatePreparedFocus(prepared, focusDuration: focusMinutes, breakDuration: breakMinutes, now: now)
        }
        if sharedFocus?.enabled != true {
            defaults.removeObject(forKey: "focusPreparationNote.v1")
            defaults.removeObject(forKey: "selectedFocusActivityID.v1")
        }
        return prepared.sessionID
    }

    func toggleTimer(
        taskName: String,
        focusDuration: Int? = nil,
        breakDuration: Int? = nil,
        now: Date = .now
    ) {
        if let sharedFocus, sharedFocus.enabled {
            do {
                if timerSession.hasStarted {
                    try sharedFocus.enqueue(timerSession.isRunning ? .pause : .resume)
                } else {
                    _ = try startFocus(fallbackTitle: taskName, focusDuration: focusDuration, breakDuration: breakDuration)
                }
            } catch { appMessage = error.localizedDescription }
            return
        }
        guard timerSession.pendingCompletion == nil else { return }
        let focusMinutes = focusDuration ?? (defaults.object(forKey: "focusMinutes") == nil ? 25 : defaults.integer(forKey: "focusMinutes"))
        let breakMinutes = breakDuration ?? (defaults.object(forKey: "breakMinutes") == nil ? 5 : defaults.integer(forKey: "breakMinutes"))
        let cyclesEnabled = defaults.bool(forKey: "cyclesEnabled")
        let sessionsBeforeLongBreak = defaults.object(forKey: "sessionsBeforeLongBreak") == nil ? 4 : defaults.integer(forKey: "sessionsBeforeLongBreak")
        let longBreakMinutes = defaults.object(forKey: "longBreakMinutes") == nil ? 15 : defaults.integer(forKey: "longBreakMinutes")
        TimerPreferences.migrateAutoStart(in: defaults)
        let autoStartBreak = defaults.bool(forKey: "autoStartBreak")
        let autoStartFocus = defaults.bool(forKey: "autoStartFocus")
        let calendarEnabled = defaults.bool(forKey: "calendarEnabled")
        let selectedCalendarIdentifier = defaults.string(forKey: "selectedCalendarIdentifier") ?? ""
        if timerSession.isRunning, let deadline = timerSession.deadline, deadline <= now {
            _ = timerSession.advance(to: now, focusMinutes: focusMinutes, breakMinutes: breakMinutes)
            return
        }
        let resolvedTitle: String
        if timerSession.state == .ready {
            switch TitleValidation.validateOptional(taskName) {
            case .success(let normalized):
                resolvedTitle = normalized ?? String(localized: "Session de concentration")
            case .failure(let issue):
                appMessage = issue.localizedDescription
                return
            }
        } else {
            let trimmed = TitleValidation.normalize(taskName)
            resolvedTitle = trimmed.isEmpty ? String(localized: "Session de concentration") : trimmed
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
            taskTitle: resolvedTitle,
            calendarIdentifier: selectedCalendarIdentifier,
            now: now
        )

        syncCalendarAfterTransition(
            wasRunning: wasRunning,
            calendarEnabled: calendarEnabled,
            selectedCalendarIdentifier: selectedCalendarIdentifier,
            now: now
        )
    }

    private func activatePreparedFocus(
        _ prepared: PreparedFocusStart,
        focusDuration: Int,
        breakDuration: Int,
        now: Date
    ) {
        let cyclesEnabled = defaults.bool(forKey: "cyclesEnabled")
        let sessionsBeforeLongBreak = defaults.object(forKey: "sessionsBeforeLongBreak") == nil ? 4 : defaults.integer(forKey: "sessionsBeforeLongBreak")
        let longBreakMinutes = defaults.object(forKey: "longBreakMinutes") == nil ? 15 : defaults.integer(forKey: "longBreakMinutes")
        TimerPreferences.migrateAutoStart(in: defaults)
        let autoStartBreak = defaults.bool(forKey: "autoStartBreak")
        let autoStartFocus = defaults.bool(forKey: "autoStartFocus")
        let calendarEnabled = defaults.bool(forKey: "calendarEnabled")
        let selectedCalendarIdentifier = defaults.string(forKey: "selectedCalendarIdentifier") ?? ""

        timerSession.configureCycle(cyclesEnabled ? TimerCycle(
            sessionsBeforeLongBreak: sessionsBeforeLongBreak,
            longBreakMinutes: longBreakMinutes,
            autoStartBreak: autoStartBreak,
            autoStartFocus: autoStartFocus
        ) : nil)

        timerSession.startOrPause(
            focusMinutes: focusDuration,
            breakMinutes: breakDuration,
            taskTitle: prepared.taskTitle,
            calendarIdentifier: selectedCalendarIdentifier,
            sessionID: prepared.sessionID,
            attributionTarget: prepared.attribution,
            now: now
        )

        syncCalendarAfterTransition(
            wasRunning: false,
            calendarEnabled: calendarEnabled,
            selectedCalendarIdentifier: selectedCalendarIdentifier,
            now: now
        )
    }

    private func syncCalendarAfterTransition(
        wasRunning: Bool,
        calendarEnabled: Bool,
        selectedCalendarIdentifier: String,
        now: Date
    ) {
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


    var hasPendingCalendarCreations: Bool {
        !pendingCalendarCreations.isEmpty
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
            let eventTitle = String(localized: "Concentration · \(timerSession.sessionTitle.isEmpty ? "Aevora" : timerSession.sessionTitle)")
            let detail = try modelContext.map { try WorkspaceStore.detail(sessionID, in: $0) }
            let notes = CalendarSessionNotes.contents(id: sessionID, note: detail?.notes ?? "",
                includeUserNote: CalendarSessionNotes.migrateIncludeUserNotesPreference(defaults: defaults))
            let normalizedEndDate = max(endDate, startDate.addingTimeInterval(60))

            let sessionCalendarIdentifier = activeSessionCalendarIdentifier ?? selectedCalendarIdentifier
            let selectedCalendar = sessionCalendarIdentifier.isEmpty
                ? calendarManager.storeProvider.defaultCalendarForNewEvents()
                : calendarManager.calendar(identifier: sessionCalendarIdentifier)
            guard let selectedCalendar, selectedCalendar.allowsContentModifications else {
                appMessage = String(localized: "Le calendrier sélectionné n’est plus disponible. Choisissez-en un autre dans Réglages.")
                return
            }

            let matchingEvents = calendarManager.events(
                forSessionID: sessionID,
                startingAt: startDate
            )
            if let existingEvent = matchingEvents.first, let existingIdentifier = existingEvent.identifier {
                try calendarManager.storeProvider.updateEvent(
                    identifier: existingIdentifier,
                    title: eventTitle,
                    startDate: startDate,
                    endDate: normalizedEndDate
                )
                for duplicate in matchingEvents.dropFirst() {
                    if let duplicateIdentifier = duplicate.identifier {
                        try? calendarManager.storeProvider.removeEvent(identifier: duplicateIdentifier)
                    }
                }
                if !existingIdentifier.isEmpty {
                    timerSession.setCalendarEventIdentifier(existingIdentifier)
                }
                return
            }

            let createdIdentifier = try calendarManager.storeProvider.createEvent(
                title: eventTitle,
                notes: notes,
                startDate: startDate,
                endDate: normalizedEndDate,
                calendarIdentifier: selectedCalendar.id
            )
            guard let eventIdentifier = createdIdentifier, !eventIdentifier.isEmpty else {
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
            let selectedCalendar = selectedCalendarIdentifier.isEmpty
                ? calendarManager.storeProvider.defaultCalendarForNewEvents()
                : calendarManager.calendar(identifier: selectedCalendarIdentifier)
            guard let selectedCalendar, selectedCalendar.allowsContentModifications else {
                appMessage = String(localized: "Le calendrier sélectionné n’est plus disponible. Choisissez-en un autre dans Réglages.")
                return
            }
            _ = try calendarManager.storeProvider.createEvent(
                title: String(localized: "Pause recommandée · Aevora"),
                notes: nil,
                startDate: startDate,
                endDate: startDate.addingTimeInterval(Double(minutes * 60)),
                calendarIdentifier: selectedCalendar.id
            )
            appMessage = String(localized: "Pause de \(minutes) minutes ajoutée à votre calendrier.")
        } catch {
            appMessage = String(localized: "Impossible d’ajouter la pause : \(error.localizedDescription)")
        }
    }
}
