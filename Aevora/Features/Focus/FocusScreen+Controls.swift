import SwiftUI
import SwiftData

extension FocusScreen {
    @ViewBuilder
    func controls(fullWidth: Bool, includeExtendButton: Bool = false) -> some View {
        let secondaryHeight = fullWidth ? AevoraPlatformMetrics.minControlHeight : AevoraPlatformMetrics.prominentControlHeight
        if fullWidth && isImmersed && !dynamicTypeSize.isAccessibilitySize {
            // Running full screen: one main button, the rest side by side under it.
            VStack(spacing: AevoraSpacing.sm) {
                primaryControlButton(fullWidth: true)
                HStack(spacing: AevoraSpacing.sm) {
                    if includeExtendButton { extendControlButton(minHeight: secondaryHeight) }
                    if presentation.canAbandonOrFinish { finishControlButton(minHeight: secondaryHeight) }
                }
            }
        } else if dynamicTypeSize.isAccessibilitySize || fullWidth {
            VStack(spacing: AevoraSpacing.sm) {
                primaryControlButton(fullWidth: fullWidth)
                if includeExtendButton {
                    if !isImmersed { shortenControlButton(minHeight: secondaryHeight) }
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
                        if !isImmersed { shortenControlButton(minHeight: secondaryHeight) }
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
                                if !isImmersed { shortenControlButton(minHeight: secondaryHeight) }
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
                performPrimaryAction()
            } label: {
                Label(actionTitle, systemImage: presentation.primaryActionSymbolName)
                    .labelStyle(.titleAndIcon)
                    .frame(minHeight: fullWidth ? 40 : nil)
            }
            .buttonStyle(AevoraPrimaryButtonStyle(role: .focus, fullWidth: fullWidth))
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
                .labelStyle(.titleOnly)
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
        return AevoraCardSurface(cornerRadius: AevoraRadius.compact, padding: AevoraPlatformMetrics.cardPadding, secondary: true) {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Session \(current) sur \(total)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.textPrimary)
                    Text(hasPendingCompletion ? "Enregistrement en attente" : isBreak ? "Concentration enregistrée" : isLongPauseNext ? "Une pause longue suivra cette session." : "Une pause courte suivra cette session.")
                        .font(.caption)
                        .foregroundStyle(palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                HStack(spacing: 6) {
                    ForEach(1...total, id: \.self) { step in
                        let isDone = step <= completedSteps
                        let isActive = !isBreak && step == current
                        Capsule()
                            .fill(
                                isDone
                                    ? palette.progressColor(for: .focus)
                                    : isActive
                                        ? palette.progressColor(for: .focus).opacity(0.65)
                                        : palette.progressTrack(for: .focus)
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
            cornerRadius: AevoraRadius.compact,
            padding: compactPadding ? AevoraSpacing.sm : AevoraPlatformMetrics.cardPadding,
            secondary: true
        ) {
            VStack(alignment: .leading, spacing: compactPadding ? AevoraSpacing.xs : AevoraSpacing.sm) {
                Text("\(completed.durationMinutes) min enregistrées")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(palette.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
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
