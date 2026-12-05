import Foundation

/// Owns ticking and completion for the process, independently of windows.
@MainActor
final class TimerRuntime {
    let timer: TimerSessionModel
    private let defaults: UserDefaults
    private let save: (CompletedFocusInterval) throws -> Void
    private let startInterval: (String) -> Void
    private let publish: () -> Void
    private let reportError: (String?) -> Void
    private let didComplete: (CompletedFocusInterval) -> Void
    private var ticking: Task<Void, Never>?
    private var transition: Task<Void, Never>?
    private var started = false
    private var attemptedPendingCompletionID: UUID?

    init(timer: TimerSessionModel, defaults: UserDefaults = .standard,
         save: @escaping (CompletedFocusInterval) throws -> Void,
         startInterval: @escaping (String) -> Void, publish: @escaping () -> Void = {},
         reportError: @escaping (String?) -> Void = { _ in },
         didComplete: @escaping (CompletedFocusInterval) -> Void = { _ in }) {
        self.timer = timer
        self.defaults = defaults
        self.save = save
        self.startInterval = startInterval
        self.publish = publish
        self.reportError = reportError
        self.didComplete = didComplete
    }

    func start() {
        guard !started else { return }
        started = true
        timer.onTransition = { [weak self] in self?.changed() }
        process()
        changed()
    }

    func stop() {
        started = false
        ticking?.cancel()
        ticking = nil
        transition?.cancel()
        transition = nil
        timer.onTransition = nil
    }

    func process(now: Date = .now) {
        guard !timer.hasSharedAuthority else { return }
        let focus = defaults.object(forKey: "focusMinutes") as? Int ?? 25
        let pause = defaults.object(forKey: "breakMinutes") as? Int ?? 5
        let result = timer.advance(to: now, focusMinutes: focus, breakMinutes: pause)
        if case .breakCompleted = result, timer.shouldAutomaticallyStartCurrentInterval {
            startInterval(timer.lastCompletion?.title ?? "")
        }
        finishPending()
    }

    func finishPending() {
        guard !timer.hasSharedAuthority else { return }
        guard let completed = timer.pendingCompletion else {
            attemptedPendingCompletionID = nil
            return
        }
        attemptedPendingCompletionID = completed.id
        do { try save(completed) } catch {
            reportError(String(localized: "La session est terminée, mais son enregistrement a échoué. Réessaie pour la conserver. \(error.localizedDescription)"))
            return
        }
        attemptedPendingCompletionID = nil
        _ = timer.acknowledgeCompletion(id: completed.id)
        reportError(nil)
        if timer.shouldAutomaticallyStartCurrentInterval { startInterval(completed.title) }
        didComplete(completed)
    }

    private func finishPendingIfNeeded() {
        guard let completed = timer.pendingCompletion,
              completed.id != attemptedPendingCompletionID else { return }
        finishPending()
    }

    private func changed() {
        guard started else { return }
        publish()
        if transition == nil {
            transition = Task { [weak self] in
                guard let self, !Task.isCancelled else { return }
                self.transition = nil
                self.finishPendingIfNeeded()
            }
        }
        if timer.isRunning, ticking == nil {
            ticking = Task { [weak self] in
                while !Task.isCancelled {
                    do { try await Task.sleep(for: .seconds(1)) } catch { return }
                    guard let self else { return }
                    self.process()
                    if !self.timer.isRunning { self.ticking = nil; return }
                }
            }
        }
    }
}
