import Foundation
import Observation
import UserNotifications

@MainActor
protocol NotificationScheduling {
    func requestAuthorization() async throws -> Bool
    func isAuthorized() async -> Bool
    func cancelPending()
    func preview(sound: Bool) async throws
    func schedule(deadline: Date, isBreak: Bool) async throws
}

@MainActor
private final class SystemNotificationScheduler: NSObject, NotificationScheduling, UNUserNotificationCenterDelegate {
    private static let identifier = "pomodoro.interval.end"
    private let center = UNUserNotificationCenter.current()

    override init() {
        super.init()
        center.delegate = self
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    func requestAuthorization() async throws -> Bool {
        try await center.requestAuthorization(options: [.alert, .sound])
    }

    func isAuthorized() async -> Bool {
        let settings = await center.notificationSettings()
        return settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional
    }

    func cancelPending() {
        center.removePendingNotificationRequests(withIdentifiers: [Self.identifier])
    }

    func preview(sound: Bool) async throws {
        let content = UNMutableNotificationContent()
        content.title = String(localized: "Aperçu de l’alerte")
        content.body = String(localized: "Voici l’alerte utilisée à la fin d’un intervalle.")
        if sound { content.sound = try selectedSound() }
        try await center.add(UNNotificationRequest(identifier: "pomodoro.alert.preview", content: content, trigger: nil))
    }

    private func selectedSound() throws -> UNNotificationSound {
        let tone = NotificationTone(rawValue: UserDefaults.standard.string(forKey: "notificationTone.v1") ?? "") ?? .system
        let directory = URL.libraryDirectory.appendingPathComponent("Sounds", isDirectory: true)
        if let file = try tone.prepare(in: directory) { return UNNotificationSound(named: .init(rawValue: file)) }
        return .default
    }

    func schedule(deadline: Date, isBreak: Bool) async throws {
        guard deadline > .now else { return }
        let content = UNMutableNotificationContent()
        content.title = isBreak ? String(localized: "Pause terminée") : String(localized: "Concentration terminée")
        content.body = isBreak ? String(localized: "Tu peux reprendre ta concentration.") : String(localized: "Ta session de concentration est terminée.")
        if UserDefaults.standard.object(forKey: "notificationSoundEnabled") == nil
            || UserDefaults.standard.bool(forKey: "notificationSoundEnabled") {
            content.sound = try selectedSound()
        }
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, deadline.timeIntervalSinceNow), repeats: false)
        try await center.add(UNNotificationRequest(identifier: Self.identifier, content: content, trigger: trigger))
    }
}

@Observable
@MainActor
final class NotificationManager {
    static let shared = NotificationManager()
    private let scheduler: any NotificationScheduling
    private var pendingUpdate: Task<Void, Never>?
    var errorMessage: String?
    private(set) var authorizationRevision = 0
    private var latestRevision = UUID()
    private var desiredPlan: Plan?

    private struct Plan: Equatable {
        let enabled: Bool
        let deadline: Date?
        let isBreak: Bool
        let soundEnabled: Bool
        let tone: String
    }

    init(scheduler: (any NotificationScheduling)? = nil) {
        self.scheduler = scheduler ?? SystemNotificationScheduler()
    }

    func requestAuthorization() async -> Bool {
        defer { authorizationRevision &+= 1 }
        do {
            let granted = try await scheduler.requestAuthorization()
            errorMessage = granted ? nil : String(localized: "Les notifications sont désactivées dans les réglages de l’appareil.")
            return granted
        } catch {
            errorMessage = String(localized: "Impossible d’activer les notifications : \(error.localizedDescription)")
            return false
        }
    }

    func previewAlert(sound: Bool) async {
        guard await scheduler.isAuthorized() else {
            errorMessage = String(localized: "Autorise les notifications dans les réglages système pour essayer l’alerte.")
            return
        }
        do {
            try await scheduler.preview(sound: sound)
            errorMessage = nil
        } catch {
            errorMessage = String(localized: "L’aperçu n’a pas pu être envoyé : \(error.localizedDescription)")
        }
    }

    /// Serialize updates so a delayed scheduling request cannot outlive a later pause or reset.
    func reconcile(enabled: Bool, deadline: Date?, isBreak: Bool, force: Bool = false) {
        let defaults = UserDefaults.standard
        let plan = Plan(enabled: enabled, deadline: deadline, isBreak: isBreak,
                        soundEnabled: defaults.object(forKey: "notificationSoundEnabled") as? Bool ?? true,
                        tone: defaults.string(forKey: "notificationTone.v1") ?? "system")
        guard force || plan != desiredPlan || errorMessage != nil else { return }
        desiredPlan = plan
        let revision = UUID()
        latestRevision = revision
        let previous = pendingUpdate
        pendingUpdate = Task {
            await previous?.value
            guard latestRevision == revision else { return }
            scheduler.cancelPending()
            guard enabled, let deadline, deadline > .now else { return }
            let authorized = await scheduler.isAuthorized()
            guard latestRevision == revision else { return }
            guard authorized else {
                errorMessage = String(localized: "Les notifications sont désactivées dans les réglages de l’appareil.")
                return
            }
            guard latestRevision == revision, deadline > .now else { return }
            do {
                try await scheduler.schedule(deadline: deadline, isBreak: isBreak)
                guard latestRevision == revision else { return }
                errorMessage = nil
            } catch {
                guard latestRevision == revision else { return }
                errorMessage = String(localized: "Impossible de programmer la notification : \(error.localizedDescription)")
            }
        }
    }

    func waitForPendingUpdates() async {
        await pendingUpdate?.value
    }
}
