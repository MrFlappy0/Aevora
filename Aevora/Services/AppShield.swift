#if os(iOS)
import FamilyControls
import Foundation
import ManagedSettings
import Observation
import SwiftUI

/// Blocks the chosen apps while a focus session runs. Off unless the build declares
/// `AevoraFiltersEnabled`, which needs the Family Controls capability granted by Apple.
/// Limit: the block lifts when Aevora next runs after the deadline (no DeviceActivity extension yet).
@MainActor @Observable
final class AppShield {
    static let shared = AppShield()
    static var isAvailable: Bool { Bundle.main.object(forInfoDictionaryKey: "AevoraFiltersEnabled") as? Bool == true }
    private static let key = "appShield.selection.v1"

    var selection: FamilyActivitySelection {
        didSet { UserDefaults.standard.set(try? JSONEncoder().encode(selection), forKey: Self.key) }
    }
    private(set) var message: String?
    private let store = ManagedSettingsStore()

    private init() {
        selection = UserDefaults.standard.data(forKey: Self.key)
            .flatMap { try? JSONDecoder().decode(FamilyActivitySelection.self, from: $0) } ?? .init()
    }

    func authorize() async -> Bool {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            message = nil
            return true
        } catch {
            message = String(localized: "Autorisation de blocage refusée. Le minuteur fonctionne sans.")
            return false
        }
    }

    func update(focusing: Bool) {
        guard Self.isAvailable else { return }
        store.shield.applications = focusing && !selection.applicationTokens.isEmpty ? selection.applicationTokens : nil
        store.shield.applicationCategories = focusing && !selection.categoryTokens.isEmpty
            ? .specific(selection.categoryTokens) : nil
    }
}

struct AppShieldSettings: View {
    @State private var showsPicker = false
    @Bindable private var shield = AppShield.shared

    var body: some View {
        Button("Apps bloquées pendant la concentration") {
            Task { showsPicker = await shield.authorize() }
        }
        .familyActivityPicker(isPresented: $showsPicker, selection: $shield.selection)
        if let message = shield.message { Text(message).font(.footnote) }
    }
}
#endif
