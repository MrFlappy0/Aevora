import SwiftUI
import SwiftData

extension FocusScreen {
    #if os(macOS)
    var macWorkspace: some View {
        GeometryReader { geometry in
            let idle = !isIntervalStarted && !hasPendingCompletion
            let reserved: CGFloat = idle ? 330 : 290
            let diameter = max(160, min(idle ? 250 : 440, geometry.size.width - 48, geometry.size.height - reserved))
            ScrollView {
                VStack(spacing: AevoraSpacing.lg) {
                    sharedFocusAttention
                    if idle {
                        macNextHeader
                    } else {
                        Spacer(minLength: 0)
                        header
                    }
                    DurationDial(
                        minutes: $focusMinutes,
                        displayedSeconds: displayedSeconds,
                        isAdjustable: presentation.isFocusDurationAdjustable,
                        isBreak: isBreak,
                        isIntervalStarted: isIntervalStarted,
                        isPaused: isPaused,
                        hasPendingCompletion: hasPendingCompletion,
                        activeProgress: activeProgress,
                        prominence: idle ? 1.2 : 1.65,
                        liveTimer: liveTimer,
                        breakMinutes: breakMinutes,
                        deadline: deadline
                    )
                    .frame(width: diameter, height: diameter)
                    if idle && !isBreak && showDurationPresets {
                        DurationSegments(presets: DurationPresets.read(durationPresets), minutes: $focusMinutes)
                    }
                    controls(fullWidth: idle, includeExtendButton: isIntervalStarted && !hasPendingCompletion && !isBreak)
                        .frame(maxWidth: idle ? 300 : nil)
                    if idle {
                        Text(verbatim: "⌘↩").font(.caption).foregroundStyle(palette.textTertiary)
                            .accessibilityHidden(true)
                        if isBreak, let completion { completionCard(completion).frame(maxWidth: 320) }
                    } else {
                        if let cycle { cycleProgress(cycle).frame(maxWidth: 320) }
                    }
                    Spacer(minLength: 0)
                    if idle { TodayBudgets().frame(maxWidth: 300) }
                }
                .padding(AevoraSpacing.lg)
                .frame(maxWidth: .infinity, minHeight: geometry.size.height)
                .animation(stateAnimation, value: transitionToken)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    /// What is next, and the one button to choose the task, profile or length.
    private var macNextHeader: some View {
        let next = PlanStore.shared.blocks(on: .now, calendar: .current).first { $0.end > .now }
        let title = !taskName.isEmpty ? taskName : next?.title ?? ""
        return VStack(spacing: 4) {
            if taskName.isEmpty, let next {
                Text("Ensuite, \(next.start.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(locale)))")
                    .font(.subheadline)
                    .foregroundStyle(palette.textSecondary)
            }
            Button {
                showsMacPreparation = true
            } label: {
                HStack(spacing: 6) {
                    if title.isEmpty { Text("Choisir une tâche") } else { Text(verbatim: title) }
                    Image(systemName: "chevron.down").font(.caption.weight(.semibold)).foregroundStyle(palette.textSecondary)
                }
                .font(.title2.weight(.semibold))
                .lineLimit(2)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showsMacPreparation, arrowEdge: .bottom) {
                ScrollView {
                    preparationView(isDesktopPanel: true)
                        .padding(AevoraSpacing.lg)
                }
                .frame(width: 340, height: 480)
            }
            if let project = selectedProject {
                Text(verbatim: project.name).font(.subheadline).foregroundStyle(palette.textSecondary)
            }
        }
        .multilineTextAlignment(.center)
    }
    #endif
}
