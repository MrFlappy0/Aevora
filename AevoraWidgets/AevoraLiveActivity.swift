#if os(iOS)
import ActivityKit
import AppIntents
import WidgetKit
import SwiftUI

struct AevoraLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: AevoraActivityAttributes.self) { context in
            let snapshot = context.state.snapshot
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    ActivityStateMark(snapshot: snapshot, isStale: context.isStale, size: 40)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(headerTitle(for: snapshot, stale: context.isStale))
                            .font(.headline)
                            .lineLimit(1)
                        if snapshot.isActive && !snapshot.isRunning && !context.isStale {
                            Text("En pause")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else if !snapshot.title.isEmpty {
                            Text(snapshot.title)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .privacySensitive()
                        }
                    }
                    Spacer(minLength: 8)
                    SurfaceCountdown(snapshot: snapshot)
                        .font(.system(.title, design: .rounded, weight: .semibold))
                        .foregroundStyle(activityTint(snapshot, stale: context.isStale))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .multilineTextAlignment(.trailing)
                        .frame(width: lockScreenCountdownWidth(for: snapshot), alignment: .trailing)
                        .contentTransition(.numericText(countsDown: true))
                }
                if snapshot.isActive && !snapshot.isRunning && !context.isStale && !snapshot.title.isEmpty {
                    Text(snapshot.title)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .privacySensitive()
                }
                ActivityRemainingTrack(snapshot: snapshot, isStale: context.isStale)
                ActivityControls(snapshot: snapshot, isStale: context.isStale, isExpandedIsland: false)
            }
            .padding(16)
            .activityBackgroundTint(Color(.secondarySystemBackground))
            .activitySystemActionForegroundColor(.primary)
            .widgetURL(URL(string: "aevora://focus"))
        } dynamicIsland: { context in
            let snapshot = context.state.snapshot
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 8) {
                        ActivityStateMark(snapshot: snapshot, isStale: context.isStale, size: 30)
                        Text(expandedHeaderTitle(for: snapshot, stale: context.isStale))
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(height: 32, alignment: .leading)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    SurfaceCountdown(snapshot: snapshot)
                        .font(.system(size: 24, weight: .semibold, design: .rounded))
                        .foregroundStyle(activityTint(snapshot, stale: context.isStale))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .multilineTextAlignment(.trailing)
                        .frame(width: expandedCountdownWidth(for: snapshot), height: 32, alignment: .trailing)
                        .contentTransition(.numericText(countsDown: true))
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 10) {
                        if !snapshot.title.isEmpty {
                            Text(snapshot.title)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.white.opacity(0.85))
                                .lineLimit(1)
                                .privacySensitive()
                        }
                        ActivityRemainingTrack(snapshot: snapshot, isStale: context.isStale)
                        ActivityControls(snapshot: snapshot, isStale: context.isStale, isExpandedIsland: true)
                    }
                    .padding(.top, 4)
                }
            } compactLeading: {
                CompactLeadingView(snapshot: snapshot, isStale: context.isStale)
            } compactTrailing: {
                CompactTrailingView(snapshot: snapshot, isStale: context.isStale)
            } minimal: {
                Image(systemName: activitySymbol(snapshot, stale: context.isStale))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(activityTint(snapshot, stale: context.isStale))
                    .symbolRenderingMode(.hierarchical)
                    .frame(width: 22, height: 22)
            }
            .widgetURL(URL(string: "aevora://focus"))
            .keylineTint(activityTint(snapshot, stale: context.isStale))
        }
    }
}

private struct CompactLeadingView: View {
    let snapshot: TimerSurfaceSnapshot
    let isStale: Bool

    var body: some View {
        Image(systemName: activitySymbol(snapshot, stale: isStale))
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(activityTint(snapshot, stale: isStale))
            .symbolRenderingMode(.hierarchical)
            .frame(width: 22, height: 22)
    }
}

private struct CompactTrailingView: View {
    @Environment(\.isDynamicIslandLimitedInWidth) private var isLimitedInWidth
    let snapshot: TimerSurfaceSnapshot
    let isStale: Bool

    private var targetWidth: CGFloat {
        if isLimitedInWidth { return 36 }
        if snapshot.remainingSeconds >= 6000 { return 48 }
        if snapshot.remainingSeconds >= 600 { return 41 }
        return 35
    }

    var body: some View {
        SurfaceCountdown(snapshot: snapshot)
            .font(.system(size: isLimitedInWidth ? 11 : 13, weight: .semibold, design: .rounded))
            .foregroundStyle(activityTint(snapshot, stale: isStale))
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .multilineTextAlignment(.trailing)
            .frame(width: targetWidth, alignment: .trailing)
            .contentTransition(.numericText(countsDown: true))
    }
}

private func headerTitle(for snapshot: TimerSurfaceSnapshot, stale: Bool) -> String {
    stale ? String(localized: "Intervalle terminé") : snapshot.label
}

private func expandedHeaderTitle(for snapshot: TimerSurfaceSnapshot, stale: Bool) -> String {
    if stale || snapshot.isExpired {
        return String(localized: "Intervalle terminé")
    }
    if snapshot.isActive && !snapshot.isRunning {
        return String(localized: "En pause")
    }
    return snapshot.label
}

private func expandedCountdownWidth(for snapshot: TimerSurfaceSnapshot) -> CGFloat {
    snapshot.remainingSeconds >= 6000 ? 88 : 72
}

private func lockScreenCountdownWidth(for snapshot: TimerSurfaceSnapshot) -> CGFloat {
    snapshot.remainingSeconds >= 6000 ? 110 : 90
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
    var size: CGFloat = 32

    var body: some View {
        let tint = activityTint(snapshot, stale: isStale)
        Image(systemName: activitySymbol(snapshot, stale: isStale))
            .font(.system(size: size * 0.48, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: size, height: size)
            .background(tint.opacity(0.18), in: Circle())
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
            .tint(activityTint(snapshot, stale: isStale))
            .accessibilityLabel("Temps restant")
        }
    }
}

private struct ActivityControls: View {
    let snapshot: TimerSurfaceSnapshot
    let isStale: Bool
    let isExpandedIsland: Bool

    private var canControlFocusInPlace: Bool {
        !isStale && !snapshot.isExpired && !snapshot.isBreak
            && snapshot.isActive && UUID(uuidString: snapshot.intervalID) != nil
    }

    private var canAddFiveMinutes: Bool {
        canControlFocusInPlace && snapshot.remainingSeconds > 0 && snapshot.remainingSeconds <= 175 * 60
    }

    var body: some View {
        let tint = activityTint(snapshot, stale: isStale)
        let controlHeight: CGFloat = isExpandedIsland ? 38 : 40
        HStack(spacing: 8) {
            if canControlFocusInPlace {
                let primaryAction = snapshot.isRunning ? "pause" : "resume"
                Button(intent: LiveActivityTimerIntent(
                    action: primaryAction,
                    intervalID: snapshot.intervalID,
                    commandID: snapshot.commandToken(for: primaryAction),
                    expectedState: snapshot.state
                )) {
                    Label(snapshot.isRunning ? "Suspendre" : "Reprendre",
                          systemImage: snapshot.isRunning ? "pause.fill" : "play.fill")
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .frame(maxWidth: .infinity, minHeight: controlHeight)
                        .background(isExpandedIsland ? tint.opacity(0.24) : tint, in: Capsule())
                        .foregroundStyle(isExpandedIsland ? tint : .white)
                }
                .buttonStyle(.plain)
                .accessibilityHint("Contrôle la session en cours sans ouvrir Aevora")

                if canAddFiveMinutes {
                    Button(intent: LiveActivityTimerIntent(
                        action: "addFive",
                        intervalID: snapshot.intervalID,
                        commandID: snapshot.commandToken(for: "addFive"),
                        expectedState: snapshot.state
                    )) {
                        Text("+5 min")
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                            .lineLimit(1)
                            .padding(.horizontal, 16)
                            .frame(minWidth: 82, minHeight: controlHeight)
                            .background(
                                isExpandedIsland ? Color.white.opacity(0.14) : Color.primary.opacity(0.1),
                                in: Capsule()
                            )
                            .foregroundStyle(isExpandedIsland ? .white : .primary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Ajouter 5 minutes")
                }
            } else if let url = URL(string: "aevora://focus") {
                Link(destination: url) {
                    Label(isStale || snapshot.isExpired ? "Ouvrir pour actualiser" : "Ouvrir Aevora",
                          systemImage: "arrow.up.forward")
                        .font(.subheadline.weight(.medium))
                        .frame(maxWidth: .infinity, minHeight: controlHeight)
                        .background(
                            isExpandedIsland ? Color.white.opacity(0.12) : Color.primary.opacity(0.08),
                            in: Capsule()
                        )
                        .foregroundStyle(isExpandedIsland ? .white : .primary)
                }
            }
        }
    }
}
#endif
