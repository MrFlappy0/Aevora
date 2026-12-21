import SwiftUI
import SwiftData

extension FocusScreen {
    @ViewBuilder
    func controls(fullWidth: Bool, includeExtendButton: Bool = false) -> some View {
        let secondaryHeight = fullWidth ? AevoraPlatformMetrics.minControlHeight : AevoraPlatformMetrics.prominentControlHeight
        if dynamicTypeSize.isAccessibilitySize || fullWidth {
            VStack(spacing: AevoraSpacing.sm) {
                primaryControlButton(fullWidth: fullWidth)
                if includeExtendButton {
                    shortenControlButton(minHeight: secondaryHeight)
                    extendControlButton(minHeight: secondaryHeight)
                }
                if presentation.canAbandonOrFinish {
                    finishControlButton(minHeight: secondaryHeight)
                }
            }
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: AevoraSpacing.sm) {
                    primaryControlButton(fullWidth: false)
                    if includeExtendButton {
                        shortenControlButton(minHeight: secondaryHeight)
                        extendControlButton(minHeight: secondaryHeight)
                    }
                    if presentation.canAbandonOrFinish {
                        finishControlButton(minHeight: secondaryHeight)
                    }
                }
                VStack(spacing: AevoraSpacing.sm) {
                    primaryControlButton(fullWidth: false)
                    if includeExtendButton || presentation.canAbandonOrFinish {
                        HStack(spacing: AevoraSpacing.sm) {
                            if includeExtendButton {
                                shortenControlButton(minHeight: secondaryHeight)
                                extendControlButton(minHeight: secondaryHeight)
                            }
                            if presentation.canAbandonOrFinish {
                                finishControlButton(minHeight: secondaryHeight)
                            }
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func primaryControlButton(fullWidth: Bool) -> some View {
        if presentation.primaryAction != nil {
            Button {
                commandHapticTick += 1
                onStartPause()
            } label: {
                Label(actionTitle, systemImage: presentation.primaryActionSymbolName)
            }
            .buttonStyle(AevoraPrimaryButtonStyle(role: semanticRole, fullWidth: fullWidth))
            .keyboardShortcut(.return, modifiers: .command)
            .disabled(sharedStartBlocked)
            .accessibilityHint(sharedStartBlocked
                ? String(localized: "Attendez la confirmation iCloud avant de démarrer la session.")
                : "")
            #if os(iOS)
            .hoverEffect(.highlight)
            #endif
        } else {
            Text(presentation.detailedStatusKey)
                .foregroundStyle(palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    func shortenControlButton(minHeight: CGFloat) -> some View {
        Button("−5 min") {
            commandHapticTick += 1
            onRemoveTime()
        }
        .buttonStyle(AevoraSecondaryButtonStyle(minHeight: minHeight))
        .disabled(!presentation.canShortenByFiveMinutes)
        .accessibilityLabel("Retirer 5 minutes")
    }

    private func extendControlButton(minHeight: CGFloat) -> some View {
        Button("+5 min") {
            commandHapticTick += 1
            onAddTime()
        }
        .buttonStyle(AevoraSecondaryButtonStyle(minHeight: minHeight))
        .disabled(!presentation.canExtendByFiveMinutes)
        .accessibilityHint("Ajoute cinq minutes restantes, sans changer le temps déjà concentré. Limite : 180 minutes restantes.")
        #if os(iOS)
        .hoverEffect(.highlight)
        #endif
    }

    private func finishControlButton(minHeight: CGFloat) -> some View {
        Button {
            commandHapticTick += 1
            onReset()
        } label: {
            Label("Terminer", systemImage: "stop.fill")
        }
        .buttonStyle(AevoraSecondaryButtonStyle(minHeight: minHeight))
        .disabled(!presentation.canAbandonOrFinish)
        .accessibilityLabel("Terminer ou abandonner")
        .keyboardShortcut("r", modifiers: .command)
        #if os(iOS)
        .hoverEffect(.highlight)
        #endif
    }

    func cycleProgress(_ cycle: TimerCycle) -> some View {
        let total = cycle.sessionsBeforeLongBreak
        let current = isBreak && !hasPendingCompletion
            ? (completedFocusCount == 0 ? total : completedFocusCount)
            : completedFocusCount + 1
        let completedSteps = isBreak && !hasPendingCompletion
            ? (completedFocusCount == 0 ? total : completedFocusCount)
            : completedFocusCount
        let isLongPauseNext = current == total
        return AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraPlatformMetrics.cardPadding) {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                HStack(spacing: AevoraSpacing.sm) {
                    Image(systemName: isBreak ? "leaf.fill" : "circle.grid.2x2")
                        .font(.subheadline)
                        .foregroundStyle(palette.symbolColor(for: semanticRole))
                        .frame(width: 36, height: 36)
                        .background(
                            palette.badgeFill(for: semanticRole),
                            in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous)
                        )
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Session \(current) sur \(total)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(palette.textPrimary)
                        Text(hasPendingCompletion ? "Enregistrement en attente" : isBreak ? "Concentration enregistrée" : isLongPauseNext ? "Une pause longue suivra cette session." : "Une pause courte suivra cette session.")
                            .font(.caption)
                            .foregroundStyle(palette.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                HStack(spacing: 6) {
                    ForEach(1...total, id: \.self) { step in
                        let isDone = step <= completedSteps
                        let isActive = !isBreak && step == current
                        Capsule()
                            .fill(
                                isDone
                                    ? palette.progressColor(for: semanticRole)
                                    : isActive
                                        ? palette.progressColor(for: semanticRole).opacity(0.65)
                                        : palette.progressTrack(for: semanticRole)
                            )
                            .frame(width: isActive ? 20 : 8, height: 8)
                    }
                    Spacer(minLength: 0)
                }
                .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var completionMessage: LocalizedStringKey {
        if cycle != nil {
            return completedFocusCount == 0 ? "La pause longue est prête." : "La pause courte est prête."
        }
        return "Une pause est prête. Reprends quand tu le souhaites."
    }

    func completionCard(_ completed: CompletedFocusInterval, compactPadding: Bool = false) -> some View {
        AevoraCardSurface(
            cornerRadius: AevoraRadius.card,
            padding: compactPadding ? AevoraSpacing.sm : AevoraPlatformMetrics.cardPadding,
            secondary: false
        ) {
            VStack(alignment: .leading, spacing: compactPadding ? AevoraSpacing.xs : AevoraSpacing.sm) {
                HStack(spacing: AevoraSpacing.xs) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(palette.symbolColor(for: .recovery))
                        .accessibilityHidden(true)
                    Text("\(completed.durationMinutes) min enregistrées")
                        .foregroundStyle(palette.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .font(.headline)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)

                if !completed.title.isEmpty {
                    Text(completed.title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(palette.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text(completionMessage)
                    .font(.footnote)
                    .foregroundStyle(palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                if !isRunning && !isPaused {
                    #if os(macOS)
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: AevoraSpacing.xs) {
                            Button("Préparer la même tâche", action: onNewFocus)
                                .buttonStyle(MacSecondaryControlButtonStyle(fullWidth: true, minHeight: 30))
                            Button("Choisir la prochaine tâche", action: onOpenTasks)
                                .buttonStyle(MacSecondaryControlButtonStyle(fullWidth: true, minHeight: 30))
                        }
                        VStack(spacing: AevoraSpacing.xs) {
                            Button("Préparer la même tâche", action: onNewFocus)
                                .buttonStyle(MacSecondaryControlButtonStyle(fullWidth: true, minHeight: 30))
                            Button("Choisir la prochaine tâche", action: onOpenTasks)
                                .buttonStyle(MacSecondaryControlButtonStyle(fullWidth: true, minHeight: 30))
                        }
                    }
                    .padding(.top, 2)
                    #else
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: AevoraSpacing.xs) {
                            Button("Préparer la même tâche") {
                                commandHapticTick += 1
                                onNewFocus()
                            }
                            .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true, minHeight: AevoraPlatformMetrics.minControlHeight))
                            Button("Choisir la prochaine tâche") {
                                commandHapticTick += 1
                                onOpenTasks()
                            }
                            .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true, minHeight: AevoraPlatformMetrics.minControlHeight))
                        }
                        VStack(spacing: AevoraSpacing.xs) {
                            Button("Préparer la même tâche") {
                                commandHapticTick += 1
                                onNewFocus()
                            }
                            .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true, minHeight: AevoraPlatformMetrics.minControlHeight))
                            Button("Choisir la prochaine tâche") {
                                commandHapticTick += 1
                                onOpenTasks()
                            }
                            .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true, minHeight: AevoraPlatformMetrics.minControlHeight))
                        }
                    }
                    .padding(.top, 2)
                    #endif
                }
            }
        }
    }
}
