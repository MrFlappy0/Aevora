#if os(iOS)
import ActivityKit
import AppIntents
import WidgetKit
import SwiftUI

struct AevoraLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: AevoraActivityAttributes.self) { context in
            LockScreenLiveActivityView(
                snapshot: context.state.snapshot,
                isStale: context.isStale
            )
            .activityBackgroundTint(Color(.secondarySystemBackground))
            .activitySystemActionForegroundColor(.primary)
            .widgetURL(URL(string: "aevora://focus"))
        } dynamicIsland: { context in
            let snapshot = context.state.snapshot
            let role = activityRole(snapshot, stale: context.isStale)
            let islandTint = AevoraPalette(colorScheme: .dark).statusText(for: role)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    IslandExpandedLeadingView(snapshot: snapshot, isStale: context.isStale)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    IslandExpandedTrailingView(snapshot: snapshot, isStale: context.isStale)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    IslandExpandedBottomView(snapshot: snapshot, isStale: context.isStale)
                }
            } compactLeading: {
                CompactLeadingView(snapshot: snapshot, isStale: context.isStale)
            } compactTrailing: {
                CompactTrailingView(snapshot: snapshot, isStale: context.isStale)
            } minimal: {
                MinimalActivityView(snapshot: snapshot, isStale: context.isStale)
            }
            .widgetURL(URL(string: "aevora://focus"))
            .keylineTint(islandTint)
        }
    }
}

private struct LockScreenLiveActivityView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale

    let snapshot: TimerSurfaceSnapshot
    let isStale: Bool

    private var palette: AevoraPalette {
        AevoraPalette(colorScheme: colorScheme, contrast: contrast, reduceTransparency: reduceTransparency)
    }

    private var role: AevoraSemanticRole {
        activityRole(snapshot, stale: isStale)
    }

    private var showsSecondarySurface: Bool {
        !snapshot.title.isEmpty && (isPaused(snapshot, stale: isStale) || snapshot.isRunning)
    }

    var body: some View {
        let tint = palette.statusText(for: role)
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                ActivityStateMark(snapshot: snapshot, isStale: isStale, tint: tint, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(headerTitle(for: snapshot, stale: isStale))
                            .font(.headline)
                            .lineLimit(1)
                        Text(verbatim: "· Aevora")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    if let subtitle = headerSubtitle(for: snapshot, stale: isStale, locale: locale) {
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(isStale || snapshot.isExpired ? tint : .secondary)
                            .lineLimit(1)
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
                    .foregroundStyle(tint)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .multilineTextAlignment(.trailing)
                    .frame(width: lockScreenCountdownWidth(for: snapshot), alignment: .trailing)
                    .contentTransition(reduceMotion ? .identity : .numericText(countsDown: true))
            }
            if showsSecondarySurface {
                HStack(spacing: 8) {
                    Image(systemName: "text.alignleft")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(tint)
                    Text(snapshot.title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .privacySensitive()
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(Color.primary.opacity(colorScheme == .dark ? 0.12 : 0.055), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            ActivityRemainingTrack(snapshot: snapshot, isStale: isStale, tint: tint)
            ActivityControls(snapshot: snapshot, isStale: isStale, isExpandedIsland: false, palette: palette)
        }
        .padding(16)
    }
}

private struct IslandExpandedLeadingView: View {
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    let snapshot: TimerSurfaceSnapshot
    let isStale: Bool

    var body: some View {
        let palette = AevoraPalette(colorScheme: .dark, contrast: contrast, reduceTransparency: reduceTransparency)
        let tint = palette.statusText(for: activityRole(snapshot, stale: isStale))
        HStack(spacing: 8) {
            ActivityStateMark(snapshot: snapshot, isStale: isStale, tint: tint, size: 30)
            VStack(alignment: .leading, spacing: 1) {
                Text(expandedHeaderTitle(for: snapshot, stale: isStale))
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                if isPaused(snapshot, stale: isStale) {
                    HStack(spacing: 3) {
                        Text("En pause")
                        Text(verbatim: "· Aevora")
                    }
                    .font(.caption2)
                    .foregroundStyle(tint.opacity(0.9))
                    .lineLimit(1)
                } else {
                    Text(verbatim: "Aevora")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.68))
                        .lineLimit(1)
                }
            }
        }
        .frame(minHeight: 34, alignment: .leading)
    }
}

private struct IslandExpandedTrailingView: View {
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let snapshot: TimerSurfaceSnapshot
    let isStale: Bool

    var body: some View {
        let palette = AevoraPalette(colorScheme: .dark, contrast: contrast, reduceTransparency: reduceTransparency)
        let tint = palette.statusText(for: activityRole(snapshot, stale: isStale))
        SurfaceCountdown(snapshot: snapshot)
            .font(.system(size: 24, weight: .semibold, design: .rounded))
            .foregroundStyle(tint)
            .lineLimit(1)
            .minimumScaleFactor(0.72)
            .multilineTextAlignment(.trailing)
            .frame(width: expandedCountdownWidth(for: snapshot), height: 34, alignment: .trailing)
            .contentTransition(reduceMotion ? .identity : .numericText(countsDown: true))
    }
}

private struct IslandExpandedBottomView: View {
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.locale) private var locale
    let snapshot: TimerSurfaceSnapshot
    let isStale: Bool

    var body: some View {
        let palette = AevoraPalette(colorScheme: .dark, contrast: contrast, reduceTransparency: reduceTransparency)
        let tint = palette.statusText(for: activityRole(snapshot, stale: isStale))
        VStack(alignment: .leading, spacing: 8) {
            if !snapshot.title.isEmpty {
                Text(snapshot.title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.88))
                    .lineLimit(1)
                    .privacySensitive()
            }
            if !isStale, !snapshot.isExpired, snapshot.isRunning, let deadline = snapshot.deadline {
                Text("Fin à \(deadline.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(locale)))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.68))
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            ActivityRemainingTrack(snapshot: snapshot, isStale: isStale, tint: tint)
            ActivityControls(snapshot: snapshot, isStale: isStale, isExpandedIsland: true, palette: palette)
        }
        .padding(.top, 4)
    }
}

private struct MinimalActivityView: View {
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    let snapshot: TimerSurfaceSnapshot
    let isStale: Bool

    var body: some View {
        let palette = AevoraPalette(colorScheme: .dark, contrast: contrast, reduceTransparency: reduceTransparency)
        let tint = palette.statusText(for: activityRole(snapshot, stale: isStale))
        Image(systemName: activitySymbol(snapshot, stale: isStale))
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(tint)
            .symbolRenderingMode(.hierarchical)
            .frame(width: 22, height: 22)
            .accessibilityLabel(headerTitle(for: snapshot, stale: isStale))
    }
}

private struct CompactLeadingView: View {
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    let snapshot: TimerSurfaceSnapshot
    let isStale: Bool

    var body: some View {
        let palette = AevoraPalette(colorScheme: .dark, contrast: contrast, reduceTransparency: reduceTransparency)
        let tint = palette.statusText(for: activityRole(snapshot, stale: isStale))
        Image(systemName: activitySymbol(snapshot, stale: isStale))
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(tint)
            .symbolRenderingMode(.hierarchical)
            .frame(width: 22, height: 22)
            .accessibilityLabel(headerTitle(for: snapshot, stale: isStale))
    }
}

private struct CompactTrailingView: View {
    @Environment(\.isDynamicIslandLimitedInWidth) private var isLimitedInWidth
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let snapshot: TimerSurfaceSnapshot
    let isStale: Bool

    private var targetWidth: CGFloat {
        if isLimitedInWidth { return snapshot.remainingSeconds >= 6000 ? 42 : 36 }
        if snapshot.remainingSeconds >= 6000 { return 52 }
        if snapshot.remainingSeconds >= 600 { return 42 }
        return 36
    }

    var body: some View {
        let palette = AevoraPalette(colorScheme: .dark, contrast: contrast, reduceTransparency: reduceTransparency)
        let tint = palette.statusText(for: activityRole(snapshot, stale: isStale))
        SurfaceCountdown(snapshot: snapshot)
            .font(.system(size: isLimitedInWidth ? 11 : 13, weight: .semibold, design: .rounded))
            .foregroundStyle(tint)
            .lineLimit(1)
            .minimumScaleFactor(0.68)
            .multilineTextAlignment(.trailing)
            .frame(width: targetWidth, alignment: .trailing)
            .contentTransition(reduceMotion ? .identity : .numericText(countsDown: true))
    }
}

private func isPaused(_ snapshot: TimerSurfaceSnapshot, stale: Bool) -> Bool {
    !stale && !snapshot.isExpired && snapshot.isActive && !snapshot.isRunning
}

private func headerTitle(for snapshot: TimerSurfaceSnapshot, stale: Bool) -> String {
    if stale || snapshot.isExpired {
        return String(localized: "Échéance atteinte")
    }
    return snapshot.label
}

private func headerSubtitle(for snapshot: TimerSurfaceSnapshot, stale: Bool, locale: Locale = .current) -> String? {
    if stale || snapshot.isExpired {
        return String(localized: "Ouvrir pour actualiser")
    }
    if !snapshot.isRunning && snapshot.isActive {
        return String(localized: "En pause")
    }
    if snapshot.isRunning, let deadline = snapshot.deadline {
        return String(localized: "Fin à \(deadline.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(locale)))")
    }
    return nil
}

private func expandedHeaderTitle(for snapshot: TimerSurfaceSnapshot, stale: Bool) -> String {
    if stale || snapshot.isExpired {
        return String(localized: "Échéance atteinte")
    }
    return snapshot.isBreak ? String(localized: "Pause") : String(localized: "Concentration")
}

private func expandedCountdownWidth(for snapshot: TimerSurfaceSnapshot) -> CGFloat {
    snapshot.remainingSeconds >= 6000 ? 92 : 74
}

private func lockScreenCountdownWidth(for snapshot: TimerSurfaceSnapshot) -> CGFloat {
    snapshot.remainingSeconds >= 6000 ? 112 : 92
}

private func activityRole(_ snapshot: TimerSurfaceSnapshot, stale: Bool) -> AevoraSemanticRole {
    if stale || snapshot.isExpired || snapshot.isPendingSave || !snapshot.isRunning { return .attention }
    return snapshot.isBreak ? .recovery : .focus
}

private func activitySymbol(_ snapshot: TimerSurfaceSnapshot, stale: Bool) -> String {
    if stale || snapshot.isExpired { return "clock.badge.exclamationmark" }
    if !snapshot.isRunning { return "pause.circle.fill" }
    return snapshot.isBreak ? "leaf.fill" : "timer"
}

private struct ActivityStateMark: View {
    let snapshot: TimerSurfaceSnapshot
    let isStale: Bool
    let tint: Color
    var size: CGFloat = 32

    var body: some View {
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
    let tint: Color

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
            .tint(tint)
            .accessibilityLabel("Temps restant")
        }
    }
}

private struct ActivityControls: View {
    let snapshot: TimerSurfaceSnapshot
    let isStale: Bool
    let isExpandedIsland: Bool
    let palette: AevoraPalette

    private var canPauseOrResumeInPlace: Bool {
        !isStale && !snapshot.isExpired && !snapshot.isPendingSave
            && snapshot.isActive && UUID(uuidString: snapshot.intervalID) != nil
    }

    private var canAddFiveMinutes: Bool {
        canPauseOrResumeInPlace && !snapshot.isBreak && snapshot.remainingSeconds > 0 && snapshot.remainingSeconds <= 175 * 60
    }

    var body: some View {
        let role = activityRole(snapshot, stale: isStale)
        let islandAccent = palette.badgeText(for: role)
        let ctaFill = palette.interactivePrimaryFill(for: role)
        let controlHeight: CGFloat = isExpandedIsland ? 38 : 40
        HStack(spacing: 8) {
            if canPauseOrResumeInPlace {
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
                        .background(isExpandedIsland ? palette.progressColor(for: role).opacity(0.22) : ctaFill, in: Capsule())
                        .foregroundStyle(isExpandedIsland ? islandAccent : palette.interactivePrimaryLabel)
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
