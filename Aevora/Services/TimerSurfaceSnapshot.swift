// Shared wire format. Keep identical in the app and WidgetKit extension.
import Foundation
#if os(iOS)
import ActivityKit
#endif

nonisolated struct TimerSurfaceSnapshot: Codable, Hashable, Sendable {
    static let appGroup = "group.com.theonoel.Aevora"
    static let storageKey = "pomodoro.widgetSnapshot.v1"
    // Without the entitlement, a named defaults suite is not a shared container.
    static let sharedStorageAvailable = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup) != nil
    static var sharedDefaults: UserDefaults? {
        guard sharedStorageAvailable else { return nil }
        return UserDefaults(suiteName: appGroup)
    }
    let intervalID: String
    let state: String
    let deadline: Date?
    let remainingSeconds: Int
    let title: String
    let updatedAt: Date

    var isBreak: Bool { state == "breakReady" || state == "takingBreak" || state == "breakPaused" }
    var isRunning: Bool { state == "focusing" || state == "takingBreak" }
    var isActive: Bool { isRunning || state == "focusPaused" || state == "breakPaused" }
    var label: String {
        if let deadline, deadline <= .now, isRunning { return String(localized: "Intervalle terminé") }
        if !isActive { return isBreak ? String(localized: "Prêt pour une pause") : String(localized: "Prêt à se concentrer") }
        return isBreak ? String(localized: "Pause") : String(localized: "Concentration")
    }
    var isExpired: Bool { isRunning && (deadline.map { $0 <= .now } ?? true) }
    static var ready: Self {
        Self(intervalID: "", state: "ready", deadline: nil, remainingSeconds: 1500, title: "", updatedAt: .now)
    }
    static func read() -> Self {
        guard let data = sharedDefaults?.data(forKey: storageKey),
              let value = try? JSONDecoder().decode(Self.self, from: data) else { return .ready }
        return value
    }
}

nonisolated struct TimerSurfaceProfile: Codable, Hashable, Identifiable, Sendable {
    static let storageKey = "pomodoro.widgetProfiles.v1"
    let id: String
    let name: String
    let focusMinutes: Int
    let breakMinutes: Int

    static func read() -> [Self] {
        guard let data = TimerSurfaceSnapshot.sharedDefaults?.data(forKey: storageKey),
              let profiles = try? JSONDecoder().decode([Self].self, from: data) else { return [] }
        return profiles.filter { !$0.id.isEmpty && (1...180).contains($0.focusMinutes) && (1...30).contains($0.breakMinutes) }
    }
}

#if os(iOS)
nonisolated struct AevoraActivityAttributes: ActivityAttributes {
    nonisolated struct ContentState: Codable, Hashable {
        let snapshot: TimerSurfaceSnapshot
    }
    let intervalID: String
}
#endif
