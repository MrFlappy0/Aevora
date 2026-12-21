import SwiftUI
import SwiftData

extension FocusScreen {
    @ViewBuilder
    var onboardingBannerCard: some View {
        if !isIntervalStarted && !onboardingGuideDismissed && showFocusTips {
            AevoraCardSurface(cornerRadius: AevoraRadius.compact, padding: AevoraSpacing.sm, secondary: true) {
                VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
                    HStack(alignment: .center, spacing: AevoraSpacing.xs) {
                        Image(systemName: "sparkles")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(palette.symbolColor(for: .focus))
                            .accessibilityHidden(true)
                        Text("Bien démarrer")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(palette.textPrimary)
                        Spacer(minLength: 4)
                        Button {
                            onboardingGuideDismissed = true
                        } label: {
                            Text("Passer")
                                .font(.caption)
                                .foregroundStyle(palette.textSecondary)
                        }
                        .buttonStyle(.plain)
                    }
                    Text("Démarre en un geste, ou consulte le guide sur la confidentialité, les sauvegardes et les limites système.")
                        .font(.caption2)
                        .foregroundStyle(palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Button("Ouvrir le guide") {
                        showOnboardingGuide = true
                    }
                    #if os(macOS)
                    .buttonStyle(MacSecondaryControlButtonStyle(fullWidth: true, minHeight: 28))
                    #else
                    .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true, minHeight: AevoraPlatformMetrics.minControlHeight))
                    #endif
                }
            }
        }
    }

    @ViewBuilder
    func activeMetaRow(includeExtendButton: Bool) -> some View {
        let metaLayout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: AevoraSpacing.xs))
            : AnyLayout(HStackLayout(spacing: AevoraSpacing.sm))
        VStack(spacing: AevoraSpacing.sm) {
            if !isBreak {
                metaLayout {
                    if includeExtendButton {
                        shortenControlButton(minHeight: AevoraPlatformMetrics.minControlHeight)
                    }
                    if !isImmersed, let deadline, isRunning {
                        deadlineBadge(deadline)
                    }
                    if includeExtendButton {
                        Button("+5 min") {
                            commandHapticTick += 1
                            onAddTime()
                        }
                            .buttonStyle(AevoraSecondaryButtonStyle())
                            .disabled(!presentation.canExtendByFiveMinutes)
                            .accessibilityHint("Ajoute cinq minutes restantes, sans changer le temps déjà concentré. Limite : 180 minutes restantes.")
                    }
                }
            } else if !isImmersed, let deadline, isRunning {
                deadlineBadge(deadline)
            }
            if !isImmersed && isPaused {
                Text("Le temps reprendra avec toi.")
                    .font(.subheadline)
                    .foregroundStyle(palette.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func deadlineBadge(_ deadline: Date) -> some View {
        let label = Label("Fin à \(deadline.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(locale)))", systemImage: "clock")
            .font(.subheadline.monospacedDigit())
            .foregroundStyle(palette.textSecondary)
            .fixedSize(horizontal: false, vertical: dynamicTypeSize.isAccessibilitySize)
            .padding(.horizontal, AevoraSpacing.sm)
            .padding(.vertical, 7)

        return Group {
            if dynamicTypeSize.isAccessibilitySize {
                label.background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous))
            } else {
                label.background(palette.surfaceSecondary, in: Capsule())
            }
        }
    }

    @ViewBuilder
    var statusPill: some View {
        if isIntervalStarted {
            AevoraStatusPill(
                title: presentation.pillStatusKey,
                systemImage: presentation.stateSymbolName,
                role: semanticRole
            )
        }
    }

    var header: some View {
        VStack(spacing: AevoraSpacing.sm) {
            if isIntervalStarted && !isImmersed {
                statusPill
            } else if !isIntervalStarted, let selectedTask {
                if let project = selectedProject {
                    AevoraStatusPill(
                        title: "Tâche liée · \(project.name)",
                        systemImage: "link",
                        role: .focus,
                        uppercase: true
                    )
                } else if !selectedTask.title.isEmpty {
                    AevoraStatusPill(
                        title: "Tâche liée",
                        systemImage: "link",
                        role: .focus,
                        uppercase: true
                    )
                }
            }
            Group {
                if hasPendingCompletion {
                    if !taskName.isEmpty {
                        Text(verbatim: taskName)
                    } else {
                        Text("Concentration")
                    }
                } else if isBreak {
                    Text("Un moment pour souffler")
                } else if isIntervalStarted {
                    if taskName.isEmpty {
                        Text("À ton rythme.")
                    } else {
                        Text(verbatim: taskName)
                    }
                } else if !trimmedDraftTitle.isEmpty {
                    Text(verbatim: trimmedDraftTitle)
                } else {
                    Text("À ton rythme.")
                }
            }
            .font(isIntervalStarted || isBreak || hasPendingCompletion || selectedTask != nil
                  ? .title2.weight(.semibold)
                  : .largeTitle.weight(.semibold))
            .foregroundStyle(palette.textPrimary)
            .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
            if isIntervalStarted, let project = selectedProject, !isBreak {
                Text(verbatim: project.name)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.textSecondary)
            }
        }
        .contentTransition(reduceMotion ? .identity : .opacity)
    }

    var sessionNotesCard: some View {
        VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
            Text("Notes").font(.caption.weight(.semibold)).foregroundStyle(palette.textSecondary)
            if !isIntervalStarted && !hasPendingCompletion {
                FocusPreparationNotesField()
            } else {
#if os(macOS)
                if isIntervalStarted, !hasPendingCompletion, let sessionContextID {
                    SessionContextEditor(sessionID: sessionContextID, titleQuery: taskName, inlineNotesOnly: true)
                } else {
                    Button("Notes et activité", systemImage: "note.text") { showsSessionContext = true }
                        .buttonStyle(.plain)
                }
#else
                Button("Notes et activité", systemImage: "note.text") { showsSessionContext = true }
                    .buttonStyle(.plain)
#endif
            }
        }
        .padding(.vertical, AevoraSpacing.xs)
    }
}
