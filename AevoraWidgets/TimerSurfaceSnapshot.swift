// Shared wire format. Keep identical in the app and WidgetKit extension.
import Foundation
#if os(iOS)
import ActivityKit
#endif
#if os(iOS) && canImport(AppIntents)
import AppIntents
#endif

nonisolated struct TimerSurfaceSnapshot: Codable, Hashable, Sendable {
    static let appGroup = "group.com.theonoel.Aevora"
    static let storageKey = "pomodoro.widgetSnapshot.v1"
    static let breakIntervalIDKey = "pomodoro.surfaceBreakID.v1"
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
    var isPendingSave: Bool { state == "pendingSave" }
    var label: String {
        if isPendingSave { return String(localized: "Enregistrement en attente") }
        if let deadline, deadline <= .now, isRunning { return String(localized: "Intervalle terminé") }
        if !isActive { return isBreak ? String(localized: "Prêt pour une pause") : String(localized: "Prêt à se concentrer") }
        return isBreak ? String(localized: "Pause") : String(localized: "Concentration")
    }
    var isExpired: Bool { isRunning && (deadline.map { $0 <= .now } ?? true) }
    func commandToken(for action: String) -> String {
        let marker = deadline.map { String(Int64(($0.timeIntervalSince1970 * 1000).rounded())) } ?? String(remainingSeconds)
        let stamp = Int64((updatedAt.timeIntervalSince1970 * 1_000_000).rounded())
        return "\(action):\(intervalID):\(state):\(marker):\(stamp)"
    }
    static var ready: Self {
        Self(intervalID: "", state: "ready", deadline: nil, remainingSeconds: 1500, title: "", updatedAt: .now)
    }
    static func read() -> Self {
        read(from: sharedDefaults) ?? .ready
    }

    static func read(from defaults: UserDefaults?) -> Self? {
        guard let data = defaults?.data(forKey: storageKey) else { return nil }
        return try? JSONDecoder().decode(Self.self, from: data)
    }

    static func currentBreakIntervalID(in defaults: UserDefaults = .standard) -> UUID? {
        defaults.string(forKey: breakIntervalIDKey).flatMap(UUID.init(uuidString:))
    }

    static func clearBreakIntervalID(in defaults: UserDefaults = .standard) {
        defaults.removeObject(forKey: breakIntervalIDKey)
    }

    static func resolvedBreakIntervalID(
        isActiveBreak: Bool,
        hasPendingCompletion: Bool,
        in defaults: UserDefaults = .standard
    ) -> String {
        guard !hasPendingCompletion, isActiveBreak else {
            clearBreakIntervalID(in: defaults)
            return "break"
        }
        if let existing = defaults.string(forKey: breakIntervalIDKey), UUID(uuidString: existing) != nil {
            return existing
        }
        let created = UUID().uuidString
        defaults.set(created, forKey: breakIntervalIDKey)
        return created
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

#if os(iOS) && canImport(AppIntents)
@MainActor
enum TimerSurfaceLiveActivityBridge {
    static var performHandler: (@MainActor @Sendable (_ action: String, _ intervalID: String, _ commandID: String?, _ expectedState: String?) async throws -> Void)?

    static func perform(
        _ action: String,
        _ intervalID: String,
        _ commandID: String?,
        _ expectedState: String?
    ) async throws {
        guard let performHandler else { throw CocoaError(.featureUnsupported) }
        try await performHandler(action, intervalID, commandID, expectedState)
    }
}

struct LiveActivityTimerIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Contrôler le minuteur"
    static var isDiscoverable: Bool { false }
    static var supportedModes: IntentModes { .background }
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @Parameter(title: "Action")
    var action: String

    @Parameter(title: "Identifiant")
    var intervalID: String

    @Parameter(title: "Commande")
    var commandID: String?

    @Parameter(title: "État")
    var expectedState: String?


    init() {
        action = ""
        intervalID = ""
        commandID = nil
        expectedState = nil
    }

    init(
        action: String,
        intervalID: String,
        commandID: String? = nil,
        expectedState: String? = nil
    ) {
        self.action = action
        self.intervalID = intervalID
        self.commandID = commandID
        self.expectedState = expectedState
    }

    func perform() async throws -> some IntentResult {
        try await TimerSurfaceLiveActivityBridge.perform(action, intervalID, commandID, expectedState)
        return .result()
    }
}

struct FocusControlToggleIntent: AppIntent {
    static let title: LocalizedStringResource = "Démarrer ou suspendre la concentration"
    static var isDiscoverable: Bool { false }
    static var supportedModes: IntentModes { .background }
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @Parameter(title: "Identifiant")
    var intervalID: String?

    @Parameter(title: "État")
    var expectedState: String?

    @Parameter(title: "Commande")
    var commandID: String?


    init() {
        intervalID = nil
        expectedState = nil
        commandID = nil
    }

    init(
        intervalID: String?,
        expectedState: String?,
        commandID: String?
    ) {
        self.intervalID = intervalID
        self.expectedState = expectedState
        self.commandID = commandID
    }

    func perform() async throws -> some IntentResult {
        try await TimerSurfaceLiveActivityBridge.perform("toggleControl", intervalID ?? "", commandID, expectedState)
        return .result()
    }
}
#endif
