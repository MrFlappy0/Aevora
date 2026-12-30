import SwiftUI
import SwiftData

extension FocusScreen {
    #if os(macOS)
    var macWorkspace: some View {
        GeometryReader { geometry in
            let idle = !isIntervalStarted && !hasPendingCompletion
            let width = max(160, min(idle ? 420 : 520, geometry.size.width - 48))
            let height = max(180, min(circularDial ? width : 240, geometry.size.height - (idle ? 318 : 226)))
            ScrollView {
                VStack(spacing: geometry.size.height < 600 ? 12 : 18) {
                    sharedFocusAttention
                    if idle {
                        HStack {
                            Text(isBreak ? "Pause" : "Concentration")
                                .font(.title2.bold())
                                .accessibilityAddTraits(.isHeader)
                            Spacer()
                            if dynamicTypeSize < .accessibility3 { DialStylePicker() }
                        }
                        .frame(maxWidth: 420)
                    } else {
                        header
                    }
                    Spacer(minLength: 0)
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
                    .frame(width: width, height: dynamicTypeSize >= .accessibility3 ? nil : height)
                    if idle && !isBreak {
                        TimelineView(.everyMinute) { _ in macNextHeader }
                            .frame(maxWidth: 360)
                    }
                    if idle && !isBreak && showDurationPresets {
                        DurationSegments(presets: DurationPresets.read(durationPresets), minutes: $focusMinutes)
                    }
                    controls(fullWidth: idle, includeExtendButton: isIntervalStarted && !hasPendingCompletion && !isBreak)
                        .frame(maxWidth: idle ? 336 : nil)
                    if idle {
                        if isBreak, let completion { completionCard(completion).frame(maxWidth: 320) }
                    } else {
                        if let cycle { cycleProgress(cycle).frame(maxWidth: 320) }
                    }
                    Spacer(minLength: 0)
                    if idle && !isBreak && !isDayColumnVisible {
                        TodayAgenda().frame(maxWidth: 420)
                        TodayBudgets().frame(maxWidth: 360)
                    }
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
                    Image(systemName: "checklist").foregroundStyle(palette.identityAccent)
                    if title.isEmpty { Text("Choisir une tâche") } else { Text(verbatim: title) }
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.down").font(.caption.weight(.semibold)).foregroundStyle(palette.textSecondary)
                }
                .font(.headline)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: 14))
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
