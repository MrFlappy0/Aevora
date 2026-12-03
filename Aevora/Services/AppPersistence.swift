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
        #if DEBUG
        if let dir = ProcessInfo.processInfo.environment["AEVORA_ISOLATED_VALIDATION_DIR"], !dir.isEmpty {
            let directoryURL = dir.hasPrefix("/")
                ? URL(fileURLWithPath: dir, isDirectory: true)
                : FileManager.default.temporaryDirectory.appendingPathComponent(dir, isDirectory: true)
            try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
            let storeURL = directoryURL.appendingPathComponent("AevoraValidation.sqlite")
            return try ModelContainer(
                for: Schema(versionedSchema: PomodoroSchemaV3.self),
                migrationPlan: PomodoroMigrationPlan.self,
                configurations: ModelConfiguration(url: storeURL, cloudKitDatabase: .none)
            )
        }
        #endif
        return try ModelContainer(
            for: Schema(versionedSchema: PomodoroSchemaV3.self),
            migrationPlan: PomodoroMigrationPlan.self,
            configurations: ModelConfiguration(cloudKitDatabase: .none)
        )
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
