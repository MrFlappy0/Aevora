#if !SWIFT_PACKAGE
import Foundation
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
    @Test func disablingDuringIndexingRemovesTheInFlightItems() async {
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
    }

    @Test func disablingDuringDeletionInvalidatesTheOldPublication() async {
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
    }
}
#endif
