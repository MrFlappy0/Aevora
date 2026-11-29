import Foundation
import Testing
#if SWIFT_PACKAGE
@testable import AevoraCore
#else
@testable import Aevora
#endif

@MainActor
private final class FakeNotificationScheduler: NotificationScheduling {
    var authorized = true
    var scheduled: (Date, Bool)?
    var shouldFail = false
    var scheduleCalls = 0
    var previewSounds: [Bool] = []
    var delayAuthorization = false
    var authorizationGate: CheckedContinuation<Bool, Never>?
    var onAuthorization: (() -> Void)?
    var delayScheduling = false
    var schedulingGate: CheckedContinuation<Void, Never>?
    var onScheduling: (() -> Void)?

    func requestAuthorization() async throws -> Bool { authorized }
    func isAuthorized() async -> Bool {
        guard delayAuthorization else { return authorized }
        return await withCheckedContinuation { continuation in
            authorizationGate = continuation
            onAuthorization?()
        }
    }
    func preview(sound: Bool) async throws { previewSounds.append(sound) }
    func cancelPending() { scheduled = nil }
    func schedule(deadline: Date, isBreak: Bool) async throws {
        scheduleCalls += 1
        if delayScheduling {
            await withCheckedContinuation { continuation in
                schedulingGate = continuation
                onScheduling?()
            }
        }
        if shouldFail { throw Failure.failed }
        scheduled = (deadline, isBreak)
    }
    enum Failure: Error { case failed }
}

@Suite
@MainActor
struct NotificationManagerTests {
    @Test func pauseResumeAndResetLeaveOnlyLatestRequest() async {
        let scheduler = FakeNotificationScheduler()
        let manager = NotificationManager(scheduler: scheduler)
        let first = Date.now.addingTimeInterval(600)
        let second = Date.now.addingTimeInterval(1200)
        manager.reconcile(enabled: true, deadline: first, isBreak: false)
        manager.reconcile(enabled: true, deadline: nil, isBreak: false)
        manager.reconcile(enabled: true, deadline: second, isBreak: true)
        await manager.waitForPendingUpdates()
        #expect(scheduler.scheduled?.0 == second)
        #expect(scheduler.scheduled?.1 == true)

        manager.reconcile(enabled: false, deadline: second, isBreak: true)
        await manager.waitForPendingUpdates()
        #expect(scheduler.scheduled == nil)
    }

    @Test func denialAndSchedulingFailureAreReported() async {
        let scheduler = FakeNotificationScheduler()
        let manager = NotificationManager(scheduler: scheduler)
        scheduler.authorized = false
        let denied = await manager.requestAuthorization()
        #expect(!denied)
        #expect(manager.errorMessage != nil)

        scheduler.authorized = true
        scheduler.shouldFail = true
        manager.reconcile(enabled: true, deadline: Date.now.addingTimeInterval(600), isBreak: false)
        await manager.waitForPendingUpdates()
        #expect(scheduler.scheduled == nil)
        #expect(manager.errorMessage != nil)
    }

    @Test func identicalPlansAreNotRescheduledAndForegroundCanRefresh() async {
        let scheduler = FakeNotificationScheduler()
        let manager = NotificationManager(scheduler: scheduler)
        let deadline = Date.now.addingTimeInterval(600)
        for _ in 0..<20 {
            manager.reconcile(enabled: true, deadline: deadline, isBreak: false)
        }
        await manager.waitForPendingUpdates()
        #expect(scheduler.scheduleCalls == 1)
        manager.reconcile(enabled: true, deadline: deadline, isBreak: false, force: true)
        await manager.waitForPendingUpdates()
        #expect(scheduler.scheduleCalls == 2)
    }

    @Test func pauseDuringAuthorizationDoesNotScheduleAnObsoleteAlert() async {
        let scheduler = FakeNotificationScheduler()
        scheduler.delayAuthorization = true
        let manager = NotificationManager(scheduler: scheduler)
        await withCheckedContinuation { (started: CheckedContinuation<Void, Never>) in
            scheduler.onAuthorization = { started.resume() }
            manager.reconcile(enabled: true, deadline: .now.addingTimeInterval(600), isBreak: false)
        }
        manager.reconcile(enabled: true, deadline: nil, isBreak: false)
        scheduler.authorizationGate?.resume(returning: true)
        await manager.waitForPendingUpdates()
        #expect(scheduler.scheduleCalls == 0)
        #expect(scheduler.scheduled == nil)
    }

    @Test func resetDuringSlowSchedulingCancelsTheOldRequest() async {
        let scheduler = FakeNotificationScheduler()
        scheduler.delayScheduling = true
        let manager = NotificationManager(scheduler: scheduler)
        await withCheckedContinuation { (started: CheckedContinuation<Void, Never>) in
            scheduler.onScheduling = { started.resume() }
            manager.reconcile(enabled: true, deadline: .now.addingTimeInterval(600), isBreak: false)
        }
        manager.reconcile(enabled: false, deadline: nil, isBreak: false)
        scheduler.schedulingGate?.resume()
        await manager.waitForPendingUpdates()
        #expect(scheduler.scheduleCalls == 1)
        #expect(scheduler.scheduled == nil)
        #expect(manager.errorMessage == nil)
    }

    @Test func obsoleteSchedulingFailureDoesNotReplaceCurrentStatus() async {
        let scheduler = FakeNotificationScheduler()
        scheduler.delayScheduling = true
        scheduler.shouldFail = true
        let manager = NotificationManager(scheduler: scheduler)
        await withCheckedContinuation { (started: CheckedContinuation<Void, Never>) in
            scheduler.onScheduling = { started.resume() }
            manager.reconcile(enabled: true, deadline: .now.addingTimeInterval(600), isBreak: false)
        }
        manager.reconcile(enabled: false, deadline: nil, isBreak: false)
        scheduler.schedulingGate?.resume()
        await manager.waitForPendingUpdates()
        #expect(scheduler.scheduled == nil)
        #expect(manager.errorMessage == nil)
    }

    @Test func revokedPermissionRemovesPreviouslyScheduledAlert() async {
        let scheduler = FakeNotificationScheduler()
        let manager = NotificationManager(scheduler: scheduler)
        let deadline = Date.now.addingTimeInterval(600)
        manager.reconcile(enabled: true, deadline: deadline, isBreak: false)
        await manager.waitForPendingUpdates()
        #expect(scheduler.scheduled != nil)
        scheduler.authorized = false
        manager.reconcile(enabled: true, deadline: deadline, isBreak: false, force: true)
        await manager.waitForPendingUpdates()
        #expect(scheduler.scheduled == nil)
        #expect(manager.errorMessage != nil)
    }

    @Test func expiredDeadlineDoesNotSchedule() async {
        let scheduler = FakeNotificationScheduler()
        let manager = NotificationManager(scheduler: scheduler)
        manager.reconcile(enabled: true, deadline: Date.now.addingTimeInterval(-1), isBreak: false)
        await manager.waitForPendingUpdates()
        #expect(scheduler.scheduled == nil)
    }

    @Test func permissionStatusRefreshesAfterEachAuthorizationAttempt() async {
        let scheduler = FakeNotificationScheduler()
        let manager = NotificationManager(scheduler: scheduler)
        let revision = manager.authorizationRevision
        scheduler.authorized = false
        #expect(await manager.requestAuthorization() == false)
        #expect(manager.authorizationRevision != revision)
        let deniedRevision = manager.authorizationRevision
        scheduler.authorized = true
        #expect(await manager.requestAuthorization())
        #expect(manager.authorizationRevision != deniedRevision)
        #expect(manager.errorMessage == nil)
    }

    @Test func alertPreviewDoesNotReplaceTimerAndRespectsPermission() async {
        let scheduler = FakeNotificationScheduler()
        let manager = NotificationManager(scheduler: scheduler)
        let deadline = Date.now.addingTimeInterval(600)
        manager.reconcile(enabled: true, deadline: deadline, isBreak: false)
        await manager.waitForPendingUpdates()
        await manager.previewAlert(sound: true)
        await manager.previewAlert(sound: false)
        #expect(scheduler.previewSounds == [true, false])
        #expect(scheduler.scheduled?.0 == deadline)
        #expect(scheduler.scheduleCalls == 1)
        scheduler.authorized = false
        await manager.previewAlert(sound: true)
        #expect(scheduler.previewSounds.count == 2)
        #expect(manager.errorMessage != nil)
    }

}
