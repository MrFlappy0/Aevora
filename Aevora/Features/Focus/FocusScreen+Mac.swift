import SwiftUI
import SwiftData

extension FocusScreen {
    #if os(macOS)
    var macWorkspace: some View {
        GeometryReader { geometry in
            let composition = AevoraMacFocusLayout(
                width: geometry.size.width,
                height: geometry.size.height,
                accessibility: dynamicTypeSize.isAccessibilitySize,
                immersed: isImmersed
            )
            let diameter: CGFloat = isImmersed
                ? min(composition.dialDiameter, max(220, geometry.size.height - 320))
                : (isIntervalStarted ? min(composition.dialDiameter, max(220, geometry.size.height - 245)) : composition.dialDiameter)
            let pinsControls = geometry.size.width < 680 || geometry.size.height < 500 || dynamicTypeSize.isAccessibilitySize
            let showsInlineExtend = !pinsControls && isIntervalStarted && !hasPendingCompletion && !isBreak
            let showsActiveMetaRow = (isIntervalStarted && !hasPendingCompletion)
                && (pinsControls && !isBreak || (!isImmersed && isPaused))

            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: isImmersed ? 18 : AevoraSpacing.lg) {
                        if isImmersed {
                            HStack {
                                statusPill
                                Spacer(minLength: AevoraSpacing.sm)
                                Button {
                                    immersionOverride = false
                                } label: {
                                    Label("Quitter l’immersion", systemImage: "arrow.down.right.and.arrow.up.left")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(palette.textPrimary)
                                        .padding(.horizontal, 13)
                                        .padding(.vertical, 7)
                                        .background(palette.surfaceSecondary, in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        } else {
                            sharedFocusAttention
                            if !isIntervalStarted && !hasPendingCompletion {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Aujourd’hui")
                                        .font(.largeTitle.weight(.bold))
                                        .foregroundStyle(palette.textPrimary)
                                        .accessibilityAddTraits(.isHeader)
                                    Text(verbatim: Date.now.formatted(Date.FormatStyle().weekday(.wide).day().month(.wide).locale(locale)))
                                        .font(.title3)
                                        .foregroundStyle(palette.textSecondary)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        Spacer(minLength: 0)
                        header
                        if isIntervalStarted, !hasPendingCompletion, (!showsMacFocusInspector || isImmersed) {
                            sessionNotesCard.id("macActiveNotes")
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
                            prominence: isImmersed ? 1.65 : 1.45,
                            liveTimer: liveTimer,
                            breakMinutes: breakMinutes,
                            deadline: deadline
                        )
                        .frame(
                            width: dynamicTypeSize >= .accessibility3 ? nil : diameter,
                            height: dynamicTypeSize >= .accessibility3 ? nil : diameter
                        )
                        .frame(maxWidth: dynamicTypeSize >= .accessibility3 ? 520 : nil)
                        if showsActiveMetaRow { activeMetaRow(includeExtendButton: pinsControls) }
                        if !pinsControls {
                            controls(fullWidth: false, includeExtendButton: showsInlineExtend)
                        }
                        if !isImmersed, !hasPendingCompletion {
                            if isBreak, !isIntervalStarted, let completion {
                                completionCard(completion)
                                    .frame(maxWidth: 460)
                            }
                            if !isIntervalStarted {
                                FocusTodaySummary(style: .sessions)
                                    .frame(maxWidth: 460)
                            }
                        }
                        Spacer(minLength: 0)
                        if isImmersed && !pinsControls {
                            Text("Échap pour quitter l’immersion")
                                .font(.caption)
                                .foregroundStyle(palette.textTertiary)
                        }
                    }
                    .padding(.horizontal, isImmersed ? AevoraSpacing.xl : AevoraSpacing.lg)
                    .padding(.vertical, isImmersed ? AevoraSpacing.md : AevoraSpacing.lg)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: max(0, geometry.size.height - (pinsControls ? macPinnedControlsHeight : 0)))
                    .animation(stateAnimation, value: transitionToken)
                }
                if pinsControls {
                    controls(fullWidth: true)
                        .padding(.horizontal, AevoraSpacing.xl)
                        .padding(.vertical, AevoraSpacing.sm)
                        .frame(maxWidth: .infinity)
                        .background(palette.isDark ? Color.black : Color.white)
                        .onGeometryChange(for: CGFloat.self) { proxy in
                            proxy.size.height
                        } action: { newHeight in
                            guard abs(macPinnedControlsHeight - newHeight) > 0.5 else { return }
                            macPinnedControlsHeight = newHeight
                        }
                }
            }
        }
    }

    var macFocusInspector: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AevoraSpacing.lg) {
                if !isIntervalStarted {
                    preparationView(isDesktopPanel: true)
                    onboardingBannerCard
                } else {
                    activeContextHeader
                    lockedAttributionCard
                    cycleRhythmCard
                    if !hasPendingCompletion {
                        sessionNotesCard.id("macActiveNotes")
                    }
                    if isBreak, !hasPendingCompletion, let completion {
                        completionCard(completion)
                    }
                    if let cycle { cycleProgress(cycle) }
                }
                FocusTodaySummary(style: .totals)
                keyboardShortcutHint
            }
            .padding(.horizontal, AevoraSpacing.lg)
            .padding(.vertical, AevoraSpacing.xl)
        }
        .scrollIndicators(.automatic)
        .background(palette.surfaceSecondary.opacity(0.4))
        .inspectorColumnWidth(min: 284, ideal: 336, max: 440)
    }
    #endif

    #if os(macOS)
    private var activeContextHeader: some View {
        AevoraSectionHeader(title: "Contexte de session")
    }

    private var lockedAttributionCard: some View {
        AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: 12, secondary: true) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Attribution verrouillée")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.textSecondary)
                Group {
                    if !taskName.isEmpty {
                        Text(verbatim: taskName)
                    } else if isBreak {
                        Text("Pause")
                    } else {
                        Text("Concentration")
                    }
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                if let project = selectedProject {
                    Text(verbatim: project.name)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(palette.statusText(for: .focus))
                }
            }
        }
    }

    private var cycleRhythmCard: some View {
        AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: 12, secondary: true) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Rythme du cycle")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.textSecondary)
                Text("\(focusMinutes) min de concentration · \(breakMinutes) min de pause")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var keyboardShortcutHint: some View {
        HStack(spacing: 6) {
            Image(systemName: "command")
                .font(.caption)
                .foregroundStyle(palette.symbolColor(for: .focus))
                .accessibilityHidden(true)
            HStack(spacing: 4) {
                Text(verbatim: "⌘↩")
                Text(actionTitle)
                Text(verbatim: "·")
                if presentation.canAbandonOrFinish {
                    Text(verbatim: "⌘R")
                    Text("Terminer")
                } else {
                    Text(verbatim: "↑/↓")
                    Text("Durée")
                }
            }
            .font(.caption.monospacedDigit())
            .foregroundStyle(palette.textSecondary)
            .lineLimit(1)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous))
    }
    #endif
}
