#if os(iOS)
import ActivityKit
import WidgetKit
import SwiftUI

struct AevoraLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: AevoraActivityAttributes.self) { context in
            let snapshot = context.state.snapshot
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    ActivityStateMark(snapshot: snapshot, isStale: context.isStale)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(context.isStale ? String(localized: "Intervalle terminé") : snapshot.label)
                            .font(.headline)
                        if snapshot.isActive && !snapshot.isRunning && !context.isStale {
                            Text("En pause").font(.caption).foregroundStyle(.secondary)
                        }
                        if !snapshot.title.isEmpty {
                            Text(snapshot.title)
                                .font(.subheadline).foregroundStyle(.secondary)
                                .lineLimit(1).privacySensitive()
                        }
                    }
                    Spacer(minLength: 8)
                    SurfaceCountdown(snapshot: snapshot)
                        .font(.system(.title, design: .rounded, weight: .semibold))
                        .foregroundStyle(activityTint(snapshot, stale: context.isStale))
                        .monospacedDigit()
                        .lineLimit(1).minimumScaleFactor(0.65)
                        .frame(maxWidth: 130)
                }
                ActivityRemainingTrack(snapshot: snapshot, isStale: context.isStale)
                ActivityControls(snapshot: snapshot, isStale: context.isStale)
            }
            .padding(20)
            .activityBackgroundTint(Color(.secondarySystemBackground))
            .activitySystemActionForegroundColor(.primary)
            .widgetURL(URL(string: "aevora://focus"))
        } dynamicIsland: { context in
            let snapshot = context.state.snapshot
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 8) {
                        ActivityStateMark(snapshot: snapshot, isStale: context.isStale)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(context.isStale ? String(localized: "Intervalle terminé") : snapshot.label)
                                .font(.caption.weight(.semibold))
                                .lineLimit(2)
                            if snapshot.isActive && !snapshot.isRunning && !context.isStale {
                                Text("En pause").font(.caption2).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    SurfaceCountdown(snapshot: snapshot)
                        .font(.system(.title2, design: .rounded, weight: .semibold))
                        .foregroundStyle(activityTint(snapshot, stale: context.isStale))
                        .lineLimit(1).minimumScaleFactor(0.65)
                        .frame(maxWidth: 120)
                        .contentTransition(.numericText(countsDown: true))
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 14) {
                        if !snapshot.title.isEmpty {
                            Text(snapshot.title)
                                .font(.subheadline.weight(.medium))
                                .lineLimit(1).privacySensitive()
                        }
                        ActivityRemainingTrack(snapshot: snapshot, isStale: context.isStale)
                        ActivityControls(snapshot: snapshot, isStale: context.isStale)
                    }
                    .padding(.top, 8)
                }
            } compactLeading: {
                Image(systemName: activitySymbol(snapshot, stale: context.isStale))
                    .foregroundStyle(activityTint(snapshot, stale: context.isStale))
                    .symbolRenderingMode(.hierarchical)
            } compactTrailing: {
                SurfaceCountdown(snapshot: snapshot)
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(activityTint(snapshot, stale: context.isStale))
                    .frame(width: 62)
                    .minimumScaleFactor(0.65)
            } minimal: {
                Image(systemName: activitySymbol(snapshot, stale: context.isStale))
                    .foregroundStyle(activityTint(snapshot, stale: context.isStale))
                    .symbolRenderingMode(.hierarchical)
            }
            .widgetURL(URL(string: "aevora://focus"))
            .keylineTint(activityTint(snapshot, stale: context.isStale))
        }
    }
}

private func activityTint(_ snapshot: TimerSurfaceSnapshot, stale: Bool) -> Color {
    if stale || snapshot.isExpired { return .secondary }
    return snapshot.isRunning ? .blue : .orange
}

private func activitySymbol(_ snapshot: TimerSurfaceSnapshot, stale: Bool) -> String {
    if stale || snapshot.isExpired { return "checkmark.circle.fill" }
    if !snapshot.isRunning { return "pause.circle.fill" }
    return snapshot.isBreak ? "leaf.fill" : "timer"
}

private struct ActivityStateMark: View {
    let snapshot: TimerSurfaceSnapshot
    let isStale: Bool

    var body: some View {
        Image(systemName: activitySymbol(snapshot, stale: isStale))
            .font(.title3.weight(.semibold))
            .foregroundStyle(activityTint(snapshot, stale: isStale))
            .frame(width: 40, height: 40)
            .background(activityTint(snapshot, stale: isStale).opacity(0.15), in: RoundedRectangle(cornerRadius: 14))
            .accessibilityHidden(true)
    }
}

private struct ActivityRemainingTrack: View {
    let snapshot: TimerSurfaceSnapshot
    let isStale: Bool

    var body: some View {
        if !isStale, !snapshot.isExpired, snapshot.isRunning,
           let deadline = snapshot.deadline, snapshot.updatedAt < deadline {
            // This is the remaining window of the published state, not an invented
            // full-session percentage. The system drives the display without ticks.
            ProgressView(timerInterval: snapshot.updatedAt...deadline, countsDown: true) {
                EmptyView()
            } currentValueLabel: {
                EmptyView()
            }
            .tint(.blue)
            .accessibilityLabel("Temps restant")
        }
    }
}

private struct ActivityControls: View {
    let snapshot: TimerSurfaceSnapshot
    let isStale: Bool

    // Commands are links into the owning app, never a second timer in the widget.
    // Focus has a durable UUID; break snapshots use "break" and only offer opening.
    private var commandURL: URL? {
        guard !isStale, !snapshot.isExpired, !snapshot.isBreak,
              snapshot.isActive, UUID(uuidString: snapshot.intervalID) != nil else { return nil }
        var components = URLComponents()
        components.scheme = "aevora"
        components.host = "focus"
        components.queryItems = [
            URLQueryItem(name: "action", value: snapshot.isRunning ? "pause" : "resume"),
            URLQueryItem(name: "interval", value: snapshot.intervalID),
            URLQueryItem(name: "remaining", value: String(snapshot.remainingSeconds))
        ]
        if let deadline = snapshot.deadline {
            components.queryItems?.append(URLQueryItem(name: "deadline", value: String(deadline.timeIntervalSince1970)))
        }
        return components.url
    }

    var body: some View {
        HStack(spacing: 12) {
            if let commandURL {
                Link(destination: commandURL) {
                    Label(snapshot.isRunning ? "Suspendre" : "Reprendre",
                          systemImage: snapshot.isRunning ? "pause.fill" : "play.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(Color.blue, in: Capsule())
                        .foregroundStyle(.white)
                }
                .accessibilityHint("Ouvrir Aevora")
            }
            if let url = URL(string: "aevora://focus") {
                Link(destination: url) {
                    Label(isStale || snapshot.isExpired ? "Ouvrir pour actualiser" : "Ouvrir Aevora",
                          systemImage: "arrow.up.forward")
                        .font(.caption.weight(.medium))
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(Color.primary.opacity(0.08), in: Capsule())
                }
            }
        }
    }
}
#endif
