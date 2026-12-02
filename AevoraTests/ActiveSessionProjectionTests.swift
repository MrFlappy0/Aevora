import Foundation
import Testing
#if SWIFT_PACKAGE
@testable import AevoraCore
#else
@testable import Aevora
#endif

@Suite struct ActiveSessionProjectionTests {
    private let date = Date(timeIntervalSince1970: 1_800_000_000)
    private func value(owner: UUID = UUID(), session: UUID = UUID(), revision: Int64 = 1,
                       phase: ActiveSessionProjection.Phase = .focus,
                       remaining: Int = 60, version: Int = 1) -> ActiveSessionProjection {
        .init(version: version, ownerID: owner, device: "Mac", sessionID: session, revision: revision,
              phase: phase, issuedAt: date, deadline: phase.running ? date.addingTimeInterval(Double(remaining)) : nil,
              remaining: remaining)
    }

    @Test func roundTripIsMinimalAndVersioned() throws {
        let original = value()
        let data = try JSONEncoder().encode(original)
        #expect(try ActiveSessionProjection.decode(data) == original)
        let keys = Set(try #require(JSONSerialization.jsonObject(with: data) as? [String: Any]).keys)
        #expect(keys == ["version", "ownerID", "device", "sessionID", "revision", "phase", "issuedAt", "deadline", "remaining"])
    }

    @Test func deadlineAndSuspendedTimeAreDisplayOnly() {
        let running = RemoteSessionReceipt(projection: value(), receivedAt: date)
        #expect(running.remaining(at: date.addingTimeInterval(20)) == 40)
        #expect(running.remaining(at: date.addingTimeInterval(80)) == 0)
        #expect(running.uncertain(at: date.addingTimeInterval(80)))
        let paused = RemoteSessionReceipt(projection: value(phase: .focusPaused, remaining: 42), receivedAt: date)
        #expect(paused.remaining(at: date.addingTimeInterval(500)) == 42)
        #expect(paused.uncertain(at: date.addingTimeInterval(500)))
    }

    @Test func suspensionResumeReorderingDuplicatesAndEnd() throws {
        let owner = UUID(), session = UUID()
        var inbox = RemoteSessionInbox()
        let start = value(owner: owner, session: session)
        let pause = value(owner: owner, session: session, revision: 2, phase: .focusPaused, remaining: 30)
        let resume = value(owner: owner, session: session, revision: 3, remaining: 30)
        try inbox.receive(start, at: date)
        try inbox.receive(pause, at: date.addingTimeInterval(1))
        try inbox.receive(start, at: date.addingTimeInterval(2))
        #expect(inbox.receipts[owner]?.projection == pause)
        try inbox.receive(resume, at: date.addingTimeInterval(3))
        try inbox.receive(resume, at: date.addingTimeInterval(40))
        #expect(inbox.receipts[owner]?.receivedAt == date.addingTimeInterval(3))
        let end = value(owner: owner, session: session, revision: 4, phase: .ended, remaining: 0)
        try inbox.receive(end, at: date.addingTimeInterval(41))
        try inbox.receive(resume, at: date.addingTimeInterval(42))
        #expect(inbox.visible(excluding: UUID()).isEmpty)
    }

    @Test func independentOwnersNeverReplaceEachOther() throws {
        let a = value(), b = value(phase: .restPaused)
        var inbox = RemoteSessionInbox()
        try inbox.receive(a, at: date)
        try inbox.receive(b, at: date)
        #expect(inbox.visible(excluding: UUID()).count == 2)
        #expect(inbox.visible(excluding: a.ownerID).map(\.projection) == [b])
    }

    @Test func rejectsInvalidDataBeforeMutatingInbox() throws {
        for bad in [value(remaining: -1), value(remaining: 10801), value(version: 2), value(revision: 0),
                    value(phase: .ended, remaining: 1), value(revision: Int64.max)] {
            #expect(!bad.valid)
            #expect(throws: (any Error).self) { try ActiveSessionProjection.decode(JSONEncoder().encode(bad)) }
        }
        #expect(throws: (any Error).self) { try ActiveSessionProjection.decode(Data(repeating: 0, count: 4097)) }
        #expect(throws: (any Error).self) { try ActiveSessionProjection.decode(Data("{}".utf8)) }
        var inbox = RemoteSessionInbox()
        #expect(throws: (any Error).self) { try inbox.receive(value(version: 9), at: date) }
        #expect(inbox.receipts.isEmpty)
    }

    @Test func clockSkewAndStaleDataNeverConfirmLiveness() {
        let receipt = RemoteSessionReceipt(projection: value(remaining: 600), receivedAt: date)
        #expect(receipt.uncertain(at: date.addingTimeInterval(-300)))
        #expect(receipt.remaining(at: date.addingTimeInterval(-300)) == 600)
        #expect(receipt.uncertain(at: date.addingTimeInterval(121)))
        #expect(!receipt.uncertain(at: date.addingTimeInterval(20)))
    }

    @Test func uuidByteOrderingMatchesUUIDStringLexicographicalOrder() throws {
        let boundary = [
            "00000000-0000-0000-0000-000000000000",
            "00000000-0000-0000-0000-000000000009",
            "00000000-0000-0000-0000-00000000000A",
            "09FFFFFF-FFFF-FFFF-FFFF-FFFFFFFFFFFF",
            "0A000000-0000-0000-0000-000000000000",
            "9FFFFFFF-FFFF-FFFF-FFFF-FFFFFFFFFFFF",
            "A0000000-0000-0000-0000-000000000000",
            "FFFFFFFF-FFFF-FFFF-FFFF-FFFFFFFFFFFF"
        ].compactMap(UUID.init(uuidString:))
        #expect(boundary.count == 8)

        for lhs in boundary {
            #expect(!UUID.isOrderedBefore(lhs, lhs))
            for rhs in boundary {
                #expect(UUID.isOrderedBefore(lhs, rhs) == (lhs.uuidString < rhs.uuidString))
            }
        }

        let randomUUIDs = (0..<64).map { _ in UUID() }
        let byteSorted = randomUUIDs.sorted(by: UUID.isOrderedBefore)
        let stringSorted = randomUUIDs.sorted { $0.uuidString < $1.uuidString }
        #expect(byteSorted == stringSorted)
    }
}
