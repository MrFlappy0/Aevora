#if !SWIFT_PACKAGE
import Foundation
import Testing
@testable import Aevora

private actor ProjectionTransport: ActiveSessionTransporting {
    var values: [ActiveSessionProjection] = []
    var uploads: [ActiveSessionProjection] = []
    var user = "account-a"
    var offline = false
    var suspend = false
    var holdUpload = false
    var uploadSuspended = false
    var uploadContinuation: CheckedContinuation<Void, Never>?
    var loseUploadAcknowledgement = false
    var suspended = false
    var continuation: CheckedContinuation<Void, Never>?
    private var uploadWaiter: (phase: ActiveSessionProjection.Phase, continuation: CheckedContinuation<Void, Never>)?
    func account() async throws -> String { user }
    func fetch(account: String) async throws -> [ActiveSessionProjection] {
        if offline { throw ActiveSessionProjection.ProjectionError.unavailable }
        let snapshot = values
        if suspend {
            suspended = true
            await withCheckedContinuation { continuation = $0 }
        }
        return snapshot
    }
    func publish(_ value: ActiveSessionProjection, account: String) async throws {
        if offline { throw ActiveSessionProjection.ProjectionError.unavailable }
        uploads.append(value)
        if let waiter = uploadWaiter, waiter.phase == value.phase {
            uploadWaiter = nil
            waiter.continuation.resume()
        }
        if holdUpload {
            uploadSuspended = true
            await withCheckedContinuation { uploadContinuation = $0 }
        }
        if loseUploadAcknowledgement {
            loseUploadAcknowledgement = false
            throw ActiveSessionProjection.ProjectionError.unavailable
        }
    }
    func holdPublication() { holdUpload = true }
    func releasePublication() { holdUpload = false; uploadContinuation?.resume(); uploadContinuation = nil }
    func loseAcknowledgement() { loseUploadAcknowledgement = true }
    func setValues(_ value: [ActiveSessionProjection]) { values = value }
    func setOffline(_ value: Bool) { offline = value }
    func setUser(_ value: String) { user = value }
    func hold() { suspend = true }
    func release() { suspend = false; continuation?.resume(); continuation = nil }
    func waitUntilUploaded(phase: ActiveSessionProjection.Phase) async {
        if uploads.last?.phase == phase { return }
        await withCheckedContinuation { continuation in
            if uploads.last?.phase == phase {
                continuation.resume()
            } else {
                uploadWaiter = (phase, continuation)
            }
        }
    }
}

@Suite(.serialized) @MainActor struct ActiveSessionSyncTests {
    private func defaults() throws -> UserDefaults {
        let value = try #require(UserDefaults(suiteName: "ActiveProjectionTests." + UUID().uuidString))
        value.set(true, forKey: "activeSessionSharingEnabled.v1")
        return value
    }
    private func remote(now: Date, owner: UUID = UUID(), revision: Int64 = 1) -> ActiveSessionProjection {
        .init(version: 1, ownerID: owner, device: "iPhone", sessionID: UUID(), revision: revision,
              phase: .focus, issuedAt: now, deadline: now.addingTimeInterval(60), remaining: 60)
    }
    private func service(_ defaults: UserDefaults, _ transport: ProjectionTransport) -> ActiveSessionSync {
        ActiveSessionSync(defaults: defaults, identifier: "iCloud.test", transport: transport, automaticallySynchronizes: false)
    }
    private func toggle(_ timer: TimerSessionModel, at now: Date) {
        timer.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "Private title", calendarIdentifier: "private", now: now)
    }

    @Test func transitionOutboxPersistsIdentityAndDoesNotPublishTicks() async throws {
        let defaults = try defaults(), transport = ProjectionTransport(), now = Date.now
        let sync = service(defaults, transport), timer = TimerSessionModel(defaults: defaults, now: now)
        toggle(timer, at: now)
        sync.capture(timer, now: now)
        await sync.synchronize(now: now)
        _ = timer.advance(to: now.addingTimeInterval(10), focusMinutes: 1, breakMinutes: 5)
        sync.capture(timer, now: now.addingTimeInterval(10))
        await sync.synchronize(now: now.addingTimeInterval(10))
        #expect(await transport.uploads.count == 1)
        toggle(timer, at: now.addingTimeInterval(20))
        sync.capture(timer, now: now.addingTimeInterval(20))
        let restarted = service(defaults, transport)
        #expect(restarted.ownerID == sync.ownerID)
        await restarted.synchronize(now: now.addingTimeInterval(20))
        let pause = try #require(await transport.uploads.last)
        #expect(pause.phase == .focusPaused && pause.remaining == 40)
        #expect(pause.sessionID == timer.sessionID && pause.revision == 2)
        toggle(timer, at: now.addingTimeInterval(30))
        sync.capture(timer, now: now.addingTimeInterval(30))
        await sync.synchronize(now: now.addingTimeInterval(30))
        #expect(await transport.uploads.last?.phase == .focus)
        _ = timer.advance(to: now.addingTimeInterval(70), focusMinutes: 1, breakMinutes: 5)
        sync.capture(timer, now: now.addingTimeInterval(70))
        await sync.synchronize(now: now.addingTimeInterval(70))
        #expect(await transport.uploads.last?.phase == .ended)
        #expect(timer.pendingCompletion != nil) // publisher cannot acknowledge/save an owner's finish
    }

    @Test func breaksAndAbandonPublishWithoutHistory() async throws {
        let defaults = try defaults(), transport = ProjectionTransport(), now = Date.now
        let sync = service(defaults, transport), timer = TimerSessionModel(defaults: defaults, now: now)
        #expect(timer.startRecommendedBreak(minutes: 5, now: now))
        sync.capture(timer, now: now)
        await sync.synchronize(now: now)
        let id = await transport.uploads.last?.sessionID
        toggle(timer, at: now.addingTimeInterval(10))
        sync.capture(timer, now: now.addingTimeInterval(10))
        await sync.synchronize(now: now.addingTimeInterval(10))
        #expect(await transport.uploads.last?.phase == .restPaused)
        #expect(await transport.uploads.last?.sessionID == id)
        _ = timer.reset(focusMinutes: 1, breakMinutes: 5)
        sync.capture(timer, now: now.addingTimeInterval(11))
        await sync.synchronize(now: now.addingTimeInterval(11))
        #expect(await transport.uploads.last?.phase == .ended)
        #expect(timer.pendingCompletion == nil)
    }

    @Test func offlineRetryKeepsOutboxAndOldReceiptHonest() async throws {
        let defaults = try defaults(), transport = ProjectionTransport(), now = Date.now
        let sync = service(defaults, transport), timer = TimerSessionModel(defaults: defaults, now: now)
        await transport.setValues([remote(now: now)])
        await sync.synchronize(now: now)
        toggle(timer, at: now)
        sync.capture(timer, now: now)
        await transport.setOffline(true)
        await sync.synchronize(now: now.addingTimeInterval(1))
        #expect(sync.failure != nil && sync.remoteSessions.count == 1)
        #expect(sync.remoteSessions[0].uncertain(at: now.addingTimeInterval(121)))
        await transport.setOffline(false)
        await sync.synchronize(now: now.addingTimeInterval(2))
        #expect(await transport.uploads.isEmpty) // honors backoff
        await sync.synchronize(now: now.addingTimeInterval(32))
        #expect(await transport.uploads.count == 1)
        #expect(sync.failure == nil)
    }

    @Test func readingConcurrentSessionsCannotChangeLocalEngineOrCompleteIt() async throws {
        let defaults = try defaults(), transport = ProjectionTransport(), now = Date.now
        let sync = service(defaults, transport), timer = TimerSessionModel(defaults: defaults, now: now)
        toggle(timer, at: now)
        let id = timer.sessionID, deadline = timer.deadline
        await transport.setValues([remote(now: now), remote(now: now)])
        await sync.synchronize(now: now)
        #expect(sync.remoteSessions.count == 2)
        #expect(timer.sessionID == id && timer.deadline == deadline && timer.state == .focusing)
        await sync.synchronize(now: now.addingTimeInterval(90))
        #expect(sync.remoteSessions.allSatisfy { $0.remaining(at: now.addingTimeInterval(90)) == 0 })
        #expect(timer.pendingCompletion == nil && timer.state == .focusing)
        #expect(await transport.uploads.isEmpty)
    }

    @Test func accountChangeRejectsOldResultsAndRequiresNewConsent() async throws {
        let defaults = try defaults(), transport = ProjectionTransport(), now = Date.now
        let sync = service(defaults, transport)
        await sync.synchronize(now: now)
        await transport.setUser("account-b")
        await transport.setValues([remote(now: now)])
        await sync.synchronize(now: now)
        #expect(!sync.isEnabled && sync.remoteSessions.isEmpty)
        #expect(await transport.uploads.isEmpty)
    }

    @Test func disablingDuringFetchInvalidatesResults() async throws {
        let defaults = try defaults(), transport = ProjectionTransport(), now = Date.now
        let sync = service(defaults, transport)
        await transport.setValues([remote(now: now)])
        await transport.hold()
        let work = Task { await sync.synchronize(now: now) }
        while !(await transport.suspended) { await Task.yield() }
        sync.setEnabled(false)
        await transport.release()
        await work.value
        #expect(sync.remoteSessions.isEmpty && sync.lastCheckedAt == nil)
    }

    @Test func consentDefaultsToOffAndOptOutSendsOnlyTombstone() async throws {
        let defaults = try defaults(), transport = ProjectionTransport(), now = Date.now
        defaults.removeObject(forKey: "activeSessionSharingEnabled.v1")
        let sync = service(defaults, transport), timer = TimerSessionModel(defaults: defaults, now: now)
        toggle(timer, at: now)
        sync.capture(timer, now: now)
        await sync.synchronize(now: now)
        #expect(!sync.isEnabled)
        #expect(await transport.uploads.isEmpty)
        sync.setEnabled(true)
        sync.capture(timer, now: now)
        await sync.synchronize(now: now)
        sync.setEnabled(false)
        await sync.synchronize(now: now)
        #expect(await transport.uploads.last?.phase == .ended)
        #expect(timer.state == .focusing)
    }
    @Test func transitionDuringUploadKeepsNewerDurableRevision() async throws {
        let defaults = try defaults(), transport = ProjectionTransport(), now = Date.now
        let sync = service(defaults, transport), timer = TimerSessionModel(defaults: defaults, now: now)
        toggle(timer, at: now)
        sync.capture(timer, now: now)
        await transport.holdPublication()
        let work = Task { await sync.synchronize(now: now) }
        while !(await transport.uploadSuspended) { await Task.yield() }
        toggle(timer, at: now.addingTimeInterval(10))
        sync.capture(timer, now: now.addingTimeInterval(10))
        await transport.releasePublication()
        await work.value
        await sync.synchronize(now: now.addingTimeInterval(10))
        let uploads = await transport.uploads
        #expect(uploads.map(\.revision) == [1, 2])
        #expect(uploads.last?.phase == .focusPaused)
    }

    @Test func lostUploadAcknowledgementRetriesExactlySamePayload() async throws {
        let defaults = try defaults(), transport = ProjectionTransport(), now = Date.now
        let sync = service(defaults, transport), timer = TimerSessionModel(defaults: defaults, now: now)
        toggle(timer, at: now)
        sync.capture(timer, now: now)
        await transport.loseAcknowledgement()
        await sync.synchronize(now: now)
        await sync.synchronize(now: now.addingTimeInterval(31))
        let uploads = await transport.uploads
        #expect(uploads.count == 2 && uploads[0] == uploads[1])
    }

    @Test func invalidBatchDoesNotPartiallyApplyAndAccountResultIsRechecked() async throws {
        let defaults = try defaults(), transport = ProjectionTransport(), now = Date.now
        let sync = service(defaults, transport)
        let good = remote(now: now)
        let bad = ActiveSessionProjection(version: 2, ownerID: UUID(), device: "Mac", sessionID: UUID(),
                                          revision: 1, phase: .ended, issuedAt: now, deadline: nil, remaining: 0)
        await transport.setValues([good, bad])
        await sync.synchronize(now: now)
        #expect(sync.remoteSessions.isEmpty && sync.failure != nil)
        await transport.setValues([good])
        await transport.hold()
        let work = Task { await sync.synchronize(now: now.addingTimeInterval(31)) }
        while !(await transport.suspended) { await Task.yield() }
        await transport.setUser("account-b")
        await transport.release()
        await work.value
        #expect(!sync.isEnabled && sync.remoteSessions.isEmpty)
    }

    @Test func relaunchAfterDeadlinePublishesEndWithOriginalIdentity() async throws {
        let defaults = try defaults(), transport = ProjectionTransport(), now = Date.now
        let first = service(defaults, transport), timer = TimerSessionModel(defaults: defaults, now: now)
        toggle(timer, at: now)
        first.capture(timer, now: now)
        await first.synchronize(now: now)
        let session = timer.sessionID
        let relaunchedTimer = TimerSessionModel(defaults: defaults, now: now.addingTimeInterval(90))
        // Reconciliation belongs to the owner runtime, never to the cloud service.
        _ = relaunchedTimer.advance(to: now.addingTimeInterval(90), focusMinutes: 1, breakMinutes: 5)
        let relaunched = service(defaults, transport)
        relaunched.capture(relaunchedTimer, now: now.addingTimeInterval(90))
        await relaunched.synchronize(now: now.addingTimeInterval(90))
        #expect(await transport.uploads.last?.phase == .ended)
        #expect(await transport.uploads.last?.sessionID == session)
        #expect(relaunchedTimer.pendingCompletion?.id == session)
    }

    @Test func breakIdentitySurvivesOptOutAndReenable() async throws {
        let defaults = try defaults(), transport = ProjectionTransport(), now = Date.now
        let sync = service(defaults, transport), timer = TimerSessionModel(defaults: defaults, now: now)
        #expect(timer.startRecommendedBreak(minutes: 5, now: now))
        sync.capture(timer, now: now)
        await sync.synchronize(now: now)
        let id = await transport.uploads.last?.sessionID
        sync.setEnabled(false)
        await sync.synchronize(now: now)
        sync.setEnabled(true)
        sync.capture(timer, now: now.addingTimeInterval(5))
        await sync.synchronize(now: now.addingTimeInterval(5))
        #expect(await transport.uploads.last?.sessionID == id)
        #expect(await transport.uploads.last?.phase == .rest)
    }

    @Test func pollingStopsWhenDisabledAndStopsAfterTombstoneFlush() async throws {
        let defaults = try defaults(), transport = ProjectionTransport(), now = Date.now
        defaults.set(false, forKey: "activeSessionSharingEnabled.v1")
        let sync = ActiveSessionSync(
            defaults: defaults,
            identifier: "iCloud.test",
            transport: transport,
            automaticallySynchronizes: true
        )
        let timer = TimerSessionModel(defaults: defaults, now: now)
        sync.configure(timer: timer)
        #expect(!sync.isPollingActive)

        toggle(timer, at: now)
        sync.capture(timer, now: now)
        sync.setEnabled(true)
        #expect(sync.isPollingActive)

        await transport.waitUntilUploaded(phase: .focus)
        #expect(await transport.uploads.last?.phase == .focus)

        sync.setEnabled(false)
        await transport.waitUntilUploaded(phase: .ended)
        for _ in 0..<200 {
            if !sync.isPollingActive { break }
            await Task.yield()
            try await Task.sleep(for: .milliseconds(1))
        }
        #expect(await transport.uploads.last?.phase == .ended)
        #expect(!sync.isPollingActive)
    }

}
#endif
