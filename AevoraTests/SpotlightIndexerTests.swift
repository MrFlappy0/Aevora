#if !SWIFT_PACKAGE
import CoreSpotlight
import Foundation
import SwiftData
import Testing
@testable import Aevora

@MainActor private final class IndexGate {
    private var continuation: CheckedContinuation<Void, Never>?
    private var observer: CheckedContinuation<Void, Never>?
    private var started = false

    func suspend() async {
        await withCheckedContinuation {
            continuation = $0
            started = true
            observer?.resume()
            observer = nil
        }
    }

    func waitUntilStarted() async {
        if started { return }
        await withCheckedContinuation { observer = $0 }
    }

    func resume() { continuation?.resume(); continuation = nil }
}

@Suite(.serialized) @MainActor
struct SpotlightIndexerTests {
    private func makeContainer() throws -> ModelContainer {
        let schema = Schema(PomodoroSchemaV2.models)
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: true,
            cloudKitDatabase: .none
        )
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    @Test func disablingDuringIndexingRemovesTheInFlightItems() async {
        SpotlightIndexer.diagnostics.reset()
        let gate = IndexGate()
        var indexed = false
        let initial = Task {
            await SpotlightIndexer.replaceIndex(enabled: true, delete: { indexed = false }, index: {
                await gate.suspend()
                indexed = true
            })
        }
        await gate.waitUntilStarted()
        let disabled = Task {
            await SpotlightIndexer.replaceIndex(enabled: false, delete: { indexed = false }, index: {
                Issue.record("Disabled indexing must never publish titles")
            })
        }
        await Task.yield()
        gate.resume()
        await initial.value
        await disabled.value
        #expect(!indexed)
        #expect(SpotlightIndexer.diagnostics.status == .disabled)
    }

    @Test func disablingDuringDeletionInvalidatesTheOldPublication() async {
        SpotlightIndexer.diagnostics.reset()
        let gate = IndexGate()
        var publications = 0
        var deletions = 0
        let initial = Task {
            await SpotlightIndexer.replaceIndex(enabled: true, delete: {
                await gate.suspend()
                deletions += 1
            }, index: { publications += 1 })
        }
        await gate.waitUntilStarted()
        let disabled = Task {
            await SpotlightIndexer.replaceIndex(enabled: false, delete: { deletions += 1 }, index: {
                publications += 1
            })
        }
        await Task.yield()
        gate.resume()
        await initial.value
        await disabled.value
        #expect(publications == 0)
        #expect(deletions == 2)
        #expect(SpotlightIndexer.diagnostics.status == .disabled)
    }

    @Test func syncIndexesProfilesAndOpenTasksOnlyAndUpdatesDiagnostics() async throws {
        SpotlightIndexer.diagnostics.reset()
        let container = try makeContainer()
        let context = container.mainContext

        let project = FocusProject(name: "Architecture")
        let openTask = FocusTask(title: "Préparer les notes", projectID: project.id)
        let completedTask = FocusTask(title: "Tâche archivée", completedAt: .now)
        let historySession = PomodoroSession(title: "Session privée historique", startedAt: .now, durationMinutes: 25)
        context.insert(project)
        context.insert(openTask)
        context.insert(completedTask)
        context.insert(historySession)
        try context.save()

        let profilesData = try JSONEncoder().encode([
            FocusProfile(id: "deep", name: "Travail profond", focusMinutes: 50, breakMinutes: 10)
        ])
        let fixedNow = Date(timeIntervalSince1970: 1_750_000_000)

        await SpotlightIndexer.sync(
            enabled: true,
            profilesData: profilesData,
            modelContext: context,
            isAvailable: false,
            now: { fixedNow },
            delete: { Issue.record("Unavailable index should not delete") },
            indexItems: { _ in Issue.record("Unavailable index should not upload") }
        )
        #expect(SpotlightIndexer.diagnostics.status == .unavailable)

        var uploadedIDs: [String] = []
        var deleteCount = 0
        await SpotlightIndexer.sync(
            enabled: true,
            profilesData: profilesData,
            modelContext: context,
            isAvailable: true,
            now: { fixedNow },
            delete: { deleteCount += 1 },
            indexItems: { items in
                uploadedIDs = items.map(\.uniqueIdentifier)
            }
        )
        #expect(deleteCount == 1)
        #expect(uploadedIDs.count == 2)
        #expect(uploadedIDs.contains(SpotlightTarget.profilePrefix + "deep"))
        #expect(uploadedIDs.contains(SpotlightTarget.taskPrefix + openTask.id.uuidString))
        #expect(!uploadedIDs.contains(SpotlightTarget.taskPrefix + completedTask.id.uuidString))
        #expect(SpotlightIndexer.diagnostics.status == .indexed(itemCount: 2, updatedAt: fixedNow))

        await SpotlightIndexer.sync(
            enabled: false,
            profilesData: profilesData,
            modelContext: context,
            isAvailable: true,
            now: { fixedNow },
            delete: { deleteCount += 1 },
            indexItems: { _ in Issue.record("Opt-out must not upload") }
        )
        #expect(deleteCount == 2)
        #expect(SpotlightIndexer.diagnostics.status == .disabled)
    }

    @Test func failureDiagnosticsNeverLeakTitlesAndSupportRetryAndOptOutCleanup() async throws {
        SpotlightIndexer.diagnostics.reset()
        let container = try makeContainer()
        let context = container.mainContext
        let secretTitle = "Confidentiel Projet Secret Alpha"
        context.insert(FocusTask(title: secretTitle))
        try context.save()

        let profilesData = try JSONEncoder().encode([
            FocusProfile(id: "secret-profile", name: "Profil Confidentiel", focusMinutes: 30, breakMinutes: 5)
        ])
        let fixedNow = Date(timeIntervalSince1970: 1_750_000_123)
        let injectedError = NSError(
            domain: "AevoraSpotlightTest",
            code: 42,
            userInfo: [NSLocalizedDescriptionKey: "Should never surface raw: \(secretTitle)"]
        )

        await SpotlightIndexer.sync(
            enabled: true,
            profilesData: profilesData,
            modelContext: context,
            isAvailable: true,
            now: { fixedNow },
            delete: {},
            indexItems: { _ in throw injectedError }
        )

        if case .failed(let kind, let detail, let failedAt) = SpotlightIndexer.diagnostics.status {
            #expect(kind == .indexing)
            #expect(failedAt == fixedNow)
            #expect(detail.contains("AevoraSpotlightTest"))
            #expect(detail.contains("42"))
            #expect(!detail.contains(secretTitle))
            #expect(!detail.contains("Profil Confidentiel"))
        } else {
            Issue.record("Expected indexing failure diagnostic")
        }

        // Retry succeeds cleanly.
        await SpotlightIndexer.sync(
            enabled: true,
            profilesData: profilesData,
            modelContext: context,
            isAvailable: true,
            now: { fixedNow },
            delete: {},
            indexItems: { _ in }
        )
        #expect(SpotlightIndexer.diagnostics.status == .indexed(itemCount: 2, updatedAt: fixedNow))

        // Cleanup failure surfaces `.cleanup` and allows retry to `.disabled`.
        await SpotlightIndexer.sync(
            enabled: false,
            profilesData: profilesData,
            modelContext: context,
            isAvailable: true,
            now: { fixedNow },
            delete: { throw injectedError },
            indexItems: { _ in }
        )
        if case .failed(let kind, _, _) = SpotlightIndexer.diagnostics.status {
            #expect(kind == .cleanup)
        } else {
            Issue.record("Expected cleanup failure diagnostic")
        }

        await SpotlightIndexer.sync(
            enabled: false,
            profilesData: profilesData,
            modelContext: context,
            isAvailable: true,
            now: { fixedNow },
            delete: {},
            indexItems: { _ in }
        )
        #expect(SpotlightIndexer.diagnostics.status == .disabled)
    }

    @Test func spotlightFailureIsolationAndOptOutAndZeroHistoryOrTitleLeak() async throws {
        SpotlightIndexer.diagnostics.reset()
        defer { SpotlightIndexer.diagnostics.reset() }

        let container = try makeContainer()
        let secretTaskTitle = "Confidentiel Client Alpha"
        let secretProfileName = "Profil Secret Beta"
        let finishedTask = FocusTask(title: "Tâche déjà terminée", position: 0, completedAt: .now)
        let openTask = FocusTask(title: secretTaskTitle, position: 1)
        let historySession = PomodoroSession(title: "Historique Privé", startedAt: .now, durationMinutes: 25)
        container.mainContext.insert(finishedTask)
        container.mainContext.insert(openTask)
        container.mainContext.insert(historySession)
        try container.mainContext.save()

        let profilesData = try JSONEncoder().encode([
            FocusProfile(id: "p1", name: secretProfileName, focusMinutes: 30, breakMinutes: 5)
        ])

        var indexedItems: [CSSearchableItem] = []
        await SpotlightIndexer.sync(
            enabled: true,
            profilesData: profilesData,
            modelContext: container.mainContext,
            isAvailable: true,
            delete: {},
            indexItems: { items in
                indexedItems = items
                throw NSError(domain: NSCocoaErrorDomain, code: NSFileWriteUnknownError, userInfo: [
                    NSLocalizedDescriptionKey: "Impossible d’indexer \(secretTaskTitle)"
                ])
            }
        )

        #expect(indexedItems.count == 2)
        #expect(!indexedItems.contains { $0.uniqueIdentifier.contains("Historique") })
        #expect(!indexedItems.contains { $0.attributeSet.title == "Tâche déjà terminée" })
        if case .failed(let kind, let detail, _) = SpotlightIndexer.diagnostics.status {
            #expect(kind == .indexing)
            #expect(!detail.contains(secretTaskTitle))
            #expect(!detail.contains(secretProfileName))
        } else {
            Issue.record("Statut d’échec Spotlight attendu")
        }

        await SpotlightIndexer.sync(
            enabled: false,
            profilesData: profilesData,
            modelContext: container.mainContext,
            isAvailable: true,
            delete: {},
            indexItems: { _ in Issue.record("Ne doit pas réindexer après désactivation") }
        )
        #expect(SpotlightIndexer.diagnostics.status == .disabled)
    }

    @Test func supersededFailureDoesNotOverwriteDisabledStatus() async {
        SpotlightIndexer.diagnostics.reset()
        let gate = IndexGate()
        let initial = Task {
            await SpotlightIndexer.replaceIndex(
                enabled: true,
                delete: {
                    await gate.suspend()
                    throw NSError(domain: "Test", code: 1)
                },
                index: {}
            )
        }
        await gate.waitUntilStarted()
        let optOut = Task {
            await SpotlightIndexer.replaceIndex(
                enabled: false,
                delete: {},
                index: {}
            )
        }
        await Task.yield()
        gate.resume()
        await initial.value
        await optOut.value
        #expect(SpotlightIndexer.diagnostics.status == .disabled)
    }
}
#endif
