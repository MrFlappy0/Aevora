import Foundation
import SwiftData
import Observation

/// Keeps the existing local store intact when opening fails, with an explicit retry.
@Observable
@MainActor
final class AppPersistence {
    static let shared = AppPersistence()
    private(set) var container: ModelContainer?
    private(set) var errorMessage: String?
    @ObservationIgnored private let makeContainer: @MainActor () throws -> ModelContainer

    init(makeContainer: @escaping @MainActor () throws -> ModelContainer = {
        try ModelContainer(for: Schema(versionedSchema: PomodoroSchemaV2.self),
                           migrationPlan: PomodoroMigrationPlan.self,
                           configurations: ModelConfiguration(cloudKitDatabase: .none))
    }) {
        self.makeContainer = makeContainer
        load()
    }

    func load() {
        guard container == nil else { return }
        do {
            container = try makeContainer()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
