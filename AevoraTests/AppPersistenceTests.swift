import Foundation
import SwiftData
import Testing
#if SWIFT_PACKAGE
@testable import AevoraCore
#else
@testable import Aevora
#endif

@Suite
@MainActor
struct AppPersistenceTests {
    @Test func failedStoreOpeningCanBeRetriedWithoutReplacingTheData() throws {
        #expect(ModelConfiguration().url == ModelConfiguration(cloudKitDatabase: .none).url)
        enum Failure: Error { case unavailable }
        let container = try ModelContainer(for: PomodoroSession.self,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let original = PomodoroSession(title: "À conserver", startedAt: .now, durationMinutes: 25)
        container.mainContext.insert(original)
        try container.mainContext.save()
        var attempts = 0
        let persistence = AppPersistence {
            attempts += 1
            if attempts == 1 { throw Failure.unavailable }
            return container
        }
        #expect(persistence.container == nil)
        #expect(persistence.errorMessage != nil)
        persistence.load()
        #expect(persistence.container === container)
        #expect(persistence.errorMessage == nil)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<PomodoroSession>()) == 1)
        persistence.load()
        #expect(attempts == 2)
    }
}
