import Foundation
import Observation
import WidgetKit
#if os(iOS)
import ActivityKit
import UIKit
#endif

@Observable
@MainActor
final class TimerSurfaces {
    static let shared = TimerSurfaces()
    private var pendingUpdate: Task<Void, Never>?
    private(set) var errorMessage: String?
    private var lastSnapshot: TimerSurfaceSnapshot?
    private var lastEnabled: Bool?
    private var latestRevision = UUID()

    static func snapshot(
        for model: TimerSessionModel,
        defaults: UserDefaults = .standard,
        now: Date = .now
    ) -> TimerSurfaceSnapshot {
        let title = defaults.bool(forKey: "surfaceTaskTitleEnabled")
            ? String(model.sessionTitle.prefix(120))
            : ""
        if let pending = model.pendingCompletion {
            TimerSurfaceSnapshot.clearBreakIntervalID(in: defaults)
            return TimerSurfaceSnapshot(
                intervalID: pending.id.uuidString,
                state: "pendingSave",
                deadline: nil,
                remainingSeconds: model.remainingSeconds,
                title: title,
                updatedAt: now
            )
        }
        let isActiveBreak = model.state == .takingBreak || model.state == .breakPaused
        let intervalID = isActiveBreak
            ? TimerSurfaceSnapshot.resolvedBreakIntervalID(isActiveBreak: true, hasPendingCompletion: false, in: defaults)
            : {
                TimerSurfaceSnapshot.clearBreakIntervalID(in: defaults)
                return model.sessionID?.uuidString ?? "break"
            }()
        return TimerSurfaceSnapshot(
            intervalID: intervalID,
            state: model.state.rawValue,
            deadline: model.deadline,
            remainingSeconds: model.remainingSeconds,
            title: title,
            updatedAt: now
        )
    }

    func publishProfiles() {
        guard let defaults = TimerSurfaceSnapshot.sharedDefaults else { return }
        let profiles = FocusProfile.read(UserDefaults.standard.data(forKey: "focusProfiles.v1") ?? Data())
            .map { TimerSurfaceProfile(id: $0.id, name: $0.name, focusMinutes: $0.focusMinutes, breakMinutes: $0.breakMinutes) }
        guard let data = try? JSONEncoder().encode(profiles),
              data != defaults.data(forKey: TimerSurfaceProfile.storageKey) else { return }
        defaults.set(data, forKey: TimerSurfaceProfile.storageKey)
        WidgetCenter.shared.reloadTimelines(ofKind: "PomodoroTimer")
    }

    func reconcile(_ model: TimerSessionModel, force: Bool = false) {
        let defaults = UserDefaults.standard
        let snapshot = Self.snapshot(for: model, defaults: defaults)
        let enabled = defaults.object(forKey: "liveActivitiesEnabled") == nil || defaults.bool(forKey: "liveActivitiesEnabled")
        var comparable = snapshot
        if let previous = lastSnapshot {
            comparable = TimerSurfaceSnapshot(
                intervalID: snapshot.intervalID, state: snapshot.state, deadline: snapshot.deadline,
                remainingSeconds: snapshot.isRunning ? previous.remainingSeconds : snapshot.remainingSeconds,
                title: snapshot.title, updatedAt: previous.updatedAt
            )
        }
        guard force || errorMessage != nil || comparable != lastSnapshot || enabled != lastEnabled else { return }
        lastSnapshot = comparable
        lastEnabled = enabled
        #if os(iOS)
        WatchBridge.shared.publish(snapshot)
        #endif
        // Metadata persistence must not repeatedly reload widgets or update activities.
        if let sharedDefaults = TimerSurfaceSnapshot.sharedDefaults,
           let data = try? JSONEncoder().encode(snapshot) {
            sharedDefaults.set(data, forKey: TimerSurfaceSnapshot.storageKey)
            WidgetCenter.shared.reloadTimelines(ofKind: "PomodoroTimer")
            #if os(iOS)
            ControlCenter.shared.reloadControls(ofKind: "com.theonoel.Aevora.FocusControl")
            #endif
        }
        #if os(iOS)
        let previous = pendingUpdate
        let revision = UUID()
        latestRevision = revision
        pendingUpdate = Task { [weak self] in
            await previous?.value
            guard let self, latestRevision == revision else { return }
            await reconcileActivity(snapshot, enabled: enabled, revision: revision)
        }
        #endif
    }

    func waitForPendingUpdate() async {
        await pendingUpdate?.value
    }

    #if os(iOS)
    private func reconcileActivity(_ snapshot: TimerSurfaceSnapshot, enabled: Bool, revision: UUID) async {
        guard latestRevision == revision else { return }
        let activities = Activity<AevoraActivityAttributes>.activities
        let shouldDisplay = enabled && snapshot.isActive && !snapshot.isExpired && !snapshot.isPendingSave
        var matching: Activity<AevoraActivityAttributes>?
        for activity in activities {
            guard latestRevision == revision else { return }
            if shouldDisplay, activity.attributes.intervalID == snapshot.intervalID,
               matching == nil, activity.activityState == .active || activity.activityState == .stale {
                matching = activity
            } else {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
        guard latestRevision == revision else { return }
        guard shouldDisplay, !snapshot.isExpired, ActivityAuthorizationInfo().areActivitiesEnabled else {
            errorMessage = nil
            return
        }
        let content = ActivityContent(
            state: AevoraActivityAttributes.ContentState(snapshot: snapshot),
            staleDate: snapshot.deadline
        )
        if let matching {
            await matching.update(content)
            guard latestRevision == revision else { return }
            errorMessage = nil
        } else if UIApplication.shared.applicationState == .active {
            do {
                _ = try Activity.request(
                    attributes: AevoraActivityAttributes(intervalID: snapshot.intervalID),
                    content: content,
                    pushType: nil
                )
                errorMessage = nil
            } catch {
                errorMessage = String(localized: "L’activité en direct n’a pas pu démarrer : \(error.localizedDescription)")
            }
        }
    }
    #endif
}
