#if os(macOS)
import SwiftUI
import SwiftData

/// Calm macOS secondary button style avoiding capsule border proliferation in compact surfaces.
struct MacSecondaryControlButtonStyle: ButtonStyle {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var isEnabled

    var role: AevoraSemanticRole = .neutral
    var fullWidth: Bool = false
    var minHeight: CGFloat = 30

    func makeBody(configuration: Configuration) -> some View {
        let isAX = dynamicTypeSize.isAccessibilitySize
        let fill = isEnabled ? palette.interactiveSecondaryFill : palette.disabledFill
        let foreground = isEnabled ? palette.interactiveSecondaryText(for: role) : palette.disabledText
        let border = isEnabled ? palette.interactiveSecondaryBorder(for: role) : palette.disabledBorder
        let strokeWidth: CGFloat = palette.increasedContrast ? 1.15 : 0.75

        configuration.label
            .font(.caption.weight(.medium))
            .foregroundStyle(foreground)
            .lineLimit(isAX ? nil : 1)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: isAX)
            .padding(.horizontal, AevoraSpacing.sm)
            .padding(.vertical, isAX ? AevoraSpacing.xs : 5)
            .frame(maxWidth: fullWidth || isAX ? .infinity : nil, minHeight: minHeight)
            .background(fill, in: RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                    .strokeBorder(border, lineWidth: strokeWidth)
            }
            .opacity(configuration.isPressed && isEnabled ? 0.82 : 1.0)
            .scaleEffect(!reduceMotion && configuration.isPressed && isEnabled ? 0.988 : 1.0)
            .contentShape(Rectangle())
            .animation(AevoraMotion.selectionTransition(reduceMotion: reduceMotion), value: configuration.isPressed)
    }
}

/// All production Mac surfaces issue explicit commands to the existing coordinator.
/// Confirmation is presentation-only; the captured generation rejects a stale choice.
struct MacFocusControls: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.locale) private var locale
    let coordinator: CalendarCoordinator
    let presentation: FocusPresentation
    let draft: FocusPreparationDraft
    var compact = false
    var primaryMinHeight: CGFloat = AevoraPlatformMetrics.prominentControlHeight
    @AppStorage("focusProfiles.v1") private var storedProfiles = Data()
    @AppStorage("focusMinutes") private var focusMinutes = 25
    @AppStorage("breakMinutes") private var breakMinutes = 5
    @State private var confirmation: FocusSurfaceConfirmation?
    @State private var error: String?
    @State private var recommendationDate = Date()
    private var timer: TimerSessionModel { coordinator.timerSession }

    init(coordinator: CalendarCoordinator, presentation: FocusPresentation,
         draft: FocusPreparationDraft, compact: Bool = false,
         primaryMinHeight: CGFloat = AevoraPlatformMetrics.prominentControlHeight,
         confirmation: FocusSurfaceConfirmation? = nil) {
        self.coordinator = coordinator
        self.presentation = presentation
        self.draft = draft
        self.compact = compact
        self.primaryMinHeight = primaryMinHeight
        _confirmation = State(initialValue: confirmation)
    }

    var body: some View {
        let expected = FocusSurfaceConfirmation(timer: timer)
        VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
            if let error { AevoraErrorBanner(message: error) }
            if let shared = coordinator.sharedFocus, shared.enabled, shared.pending || shared.message != nil {
                SharedFocusStatusView(controller: shared)
            }
            if presentation.isPendingCompletionSave {
                AevoraErrorBanner(
                    message: coordinator.appMessage ?? String(
                        localized: "La session est terminée, mais son enregistrement a échoué. Réessaie pour la conserver. ",
                        bundle: Bundle.aevoraLocalized(for: locale),
                        locale: locale
                    ),
                    role: .attention
                )
                Text("Enregistre cette session avant d’en démarrer une autre.")
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let confirmation, presentation.canAbandonOrFinish, !presentation.isAwaitingFinalization {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Terminer cette session ?")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Conserver enregistre le temps concentré. Abandonner ne l’enregistre pas et remet le cycle à zéro.")
                        .font(.caption2)
                        .foregroundStyle(palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    if !presentation.isBreak {
                        Button("Conserver la session") {
                            execute(.finishEarlyAndKeep(), expected: confirmation)
                            self.confirmation = nil
                        }
                        .buttonStyle(AevoraPrimaryButtonStyle(role: .focus, fullWidth: true, minHeight: 32))
                    }
                    let actionsLayout = dynamicTypeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(spacing: 8))
                        : AnyLayout(HStackLayout(spacing: 8))
                    actionsLayout {
                        Button("Abandonner", role: .destructive) {
                            execute(.abandonAndReset(), expected: confirmation)
                            self.confirmation = nil
                        }
                        .buttonStyle(MacSecondaryControlButtonStyle(role: .destructive, fullWidth: true))
                        Button("Annuler") { self.confirmation = nil }
                            .buttonStyle(MacSecondaryControlButtonStyle(fullWidth: true))
                            .keyboardShortcut(.cancelAction)
                    }
                }
                .padding(10)
                .background(palette.badgeFill(for: .attention), in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous)
                        .strokeBorder(palette.badgeBorder(for: .attention), lineWidth: palette.increasedContrast ? 1.1 : 0.75)
                }
            } else {
                if let action = presentation.primaryAction {
                    Button {
                        switch action {
                        case .startFocus:
                            do {
                                execute(try draft.startCommand(profiles: FocusProfile.read(storedProfiles),
                                                               breakMinutes: breakMinutes), expected: expected)
                            } catch { self.error = error.localizedDescription }
                        case .pause: execute(.pause, expected: expected)
                        case .resume, .startBreak: execute(.resume, expected: expected)
                        case .retrySave: execute(.retryPendingSave, expected: expected)
                        }
                    } label: {
                        Label(action.titleKey, systemImage: presentation.primaryActionSymbolName)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .buttonStyle(AevoraPrimaryButtonStyle(role: presentation.semanticRole, fullWidth: true, minHeight: primaryMinHeight))
                    .keyboardShortcut(.return, modifiers: [.command])
                }
                if !compact && (presentation.canExtendByFiveMinutes || (presentation.canAbandonOrFinish && !presentation.isAwaitingFinalization)) {
                    let secondaryLayout = dynamicTypeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(spacing: 8))
                        : AnyLayout(HStackLayout(spacing: 8))
                    secondaryLayout {
                        if presentation.canShortenByFiveMinutes {
                            Button("−5 min") { execute(.shortenByFiveMinutes(), expected: expected) }
                                .buttonStyle(MacSecondaryControlButtonStyle(fullWidth: dynamicTypeSize.isAccessibilitySize))
                        }
                        if presentation.canExtendByFiveMinutes {
                            Button("+5 min") { execute(.extendByFiveMinutes(), expected: expected) }
                                .buttonStyle(MacSecondaryControlButtonStyle(fullWidth: !presentation.canAbandonOrFinish || dynamicTypeSize.isAccessibilitySize))
                        }
                        if presentation.canAbandonOrFinish && !presentation.isAwaitingFinalization {
                            Button("Terminer", systemImage: "stop") { confirmation = expected }
                                .buttonStyle(MacSecondaryControlButtonStyle(fullWidth: true))
                        }
                    }
                }
                if !compact && presentation.phase == .breakReady {
                    Button("Préparer une concentration", systemImage: "arrow.right") {
                        execute(.prepareFocusAfterBreak(focusMinutes: draft.minutes), expected: expected)
                    }
                    .buttonStyle(MacSecondaryControlButtonStyle(fullWidth: true))
                }
                if !compact, timer.shouldRecommendBreak(at: recommendationDate), !presentation.isPendingCompletionSave,
                   coordinator.sharedFocus?.pending != true {
                    let breakChoicesLayout = dynamicTypeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
                        : AnyLayout(HStackLayout(spacing: 6))
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Une pause te ferait du bien", systemImage: "leaf")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(palette.statusText(for: .recovery))
                        breakChoicesLayout {
                            Button("10 min") { execute(.startRecommendedBreak(minutes: 10), expected: expected) }
                                .buttonStyle(MacSecondaryControlButtonStyle(role: .recovery, fullWidth: dynamicTypeSize.isAccessibilitySize))
                            Button("15 min") { execute(.startRecommendedBreak(minutes: 15), expected: expected) }
                                .buttonStyle(MacSecondaryControlButtonStyle(role: .recovery, fullWidth: dynamicTypeSize.isAccessibilitySize))
                            if !dynamicTypeSize.isAccessibilitySize {
                                Spacer()
                            }
                            Button("Plus tard") { execute(.deferBreakRecommendation, expected: expected) }
                                .font(.caption)
                                .foregroundStyle(palette.textSecondary)
                                .buttonStyle(.plain)
                        }
                    }
                    .padding(10)
                    .background(palette.badgeFill(for: .recovery), in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous)
                            .strokeBorder(palette.badgeBorder(for: .recovery), lineWidth: 0.75)
                    }
                }
            }
        }
        .onChange(of: timer.transitionGeneration) { _, _ in
            confirmation = nil
            recommendationDate = .now
        }
        .onChange(of: presentation.isPendingCompletionSave) { _, pending in
            if pending { confirmation = nil }
        }
        .onChange(of: draft) { _, _ in error = nil }
        .onAppear { recommendationDate = .now }
        .task(id: timer.displayedRecommendationDeferredUntil) {
            guard let due = timer.displayedRecommendationDeferredUntil else { return }
            do { try await Task.sleep(for: .seconds(max(0, due.timeIntervalSinceNow))) }
            catch { return }
            recommendationDate = .now
        }
    }

    private func execute(_ command: FocusCommand, expected: FocusSurfaceConfirmation) {
        do {
            let outcome = try coordinator.execute(command, context: expected.context(), in: modelContext)
            switch outcome {
            case .executed, .queued: error = nil
            case .failed(let message): error = message
            case .rejected:
                error = String(
                    localized: "La session a changé. Vérifie son état avant de réessayer.",
                    bundle: Bundle.aevoraLocalized(for: locale),
                    locale: locale
                )
            }
        } catch { self.error = error.localizedDescription }
    }
}

/// Small rendering boundary: only a visible, running clock needs a timeline.
struct MacFocusReadout: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.locale) private var locale
    let timer: TimerSessionModel
    let focusMinutes: Int
    let breakMinutes: Int
    var compact = false
    var profileSummary: String? = nil
    @State private var visible = true

    var body: some View {
        Group {
            if visible && timer.isRunning {
                TimelineView(.periodic(from: .now, by: 1)) { context in readout(now: context.date) }
            } else { readout(now: .now) }
        }
        .onAppear { visible = true }
        .onDisappear { visible = false }
    }

    private func readout(now: Date) -> some View {
        let presentation = FocusPresentation.live(session: timer, focusMinutes: focusMinutes,
                                                  breakMinutes: breakMinutes, now: now)
        let seconds = presentation.isPendingCompletionSave ? 0 : presentation.displayedSeconds

        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(Duration.seconds(seconds).formatted(.time(pattern: .minuteSecond)))
                    .font(.system(size: compact ? 30 : 40, weight: .light).monospacedDigit())
                    .foregroundStyle(palette.textPrimary)
                    .accessibilityLabel("Temps restant")
                    .accessibilityValue(
                        FocusPresentation.accessibleRemainingDescription(
                            seconds: seconds,
                            isRunning: presentation.isRunning,
                            locale: locale
                        )
                    )
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 2) {
                    if presentation.isPendingCompletionSave {
                        Text("Réessai requis")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(palette.statusText(for: .attention))
                    } else if presentation.isPaused {
                        Text("Temps figé")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(palette.statusText(for: .attention))
                    } else if let deadline = timer.deadline, presentation.isRunning {
                        Text("Fin à \(deadline.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(locale)))")
                            .font(.caption.weight(.medium).monospacedDigit())
                            .foregroundStyle(palette.textSecondary)
                    } else if presentation.phase == .breakReady {
                        Text("Pause prête")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(palette.statusText(for: .recovery))
                    } else {
                        Text("\(breakMinutes) min")
                            .font(.caption.weight(.medium).monospacedDigit())
                            .foregroundStyle(palette.textSecondary)
                    }
                    if let profileSummary, !compact, presentation.phase == .ready {
                        Text(verbatim: profileSummary)
                            .font(.caption2)
                            .foregroundStyle(palette.textTertiary)
                            .lineLimit(1)
                    }
                }
            }
            if presentation.hasActiveLocalWork && !presentation.isPendingCompletionSave {
                AevoraProgressTrack(progress: presentation.progress, role: presentation.semanticRole, height: 4)
            }
        }
    }
}
#endif
