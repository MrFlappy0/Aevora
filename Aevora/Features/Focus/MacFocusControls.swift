#if os(macOS)
import SwiftUI
import SwiftData

/// All production Mac surfaces issue explicit commands to the existing coordinator.
/// Confirmation is presentation-only; the captured generation rejects a stale choice.
struct MacFocusControls: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.aevoraPalette) private var palette
    let coordinator: CalendarCoordinator
    let presentation: FocusPresentation
    let draft: FocusPreparationDraft
    var compact = false
    @AppStorage("focusProfiles.v1") private var storedProfiles = Data()
    @AppStorage("focusMinutes") private var focusMinutes = 25
    @AppStorage("breakMinutes") private var breakMinutes = 5
    @State private var confirmation: FocusSurfaceConfirmation?
    @State private var error: String?
    @State private var recommendationDate = Date()
    private var timer: TimerSessionModel { coordinator.timerSession }

    init(coordinator: CalendarCoordinator, presentation: FocusPresentation,
         draft: FocusPreparationDraft, compact: Bool = false,
         confirmation: FocusSurfaceConfirmation? = nil) {
        self.coordinator = coordinator
        self.presentation = presentation
        self.draft = draft
        self.compact = compact
        _confirmation = State(initialValue: confirmation)
    }

    var body: some View {
        let expected = FocusSurfaceConfirmation(timer: timer)
        VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
            if let error { AevoraErrorBanner(message: error) }
            if presentation.isPendingCompletionSave {
                AevoraErrorBanner(message: coordinator.appMessage ?? String(localized:
                    "La session est terminée, mais son enregistrement a échoué. Réessaie pour la conserver. "))
                Text("Enregistre cette session avant d’en démarrer une autre.")
                    .font(.caption).foregroundStyle(palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let confirmation {
                Text("Terminer cette session ?").font(.headline)
                Text("Conserver enregistre le temps concentré. Abandonner ne l’enregistre pas et remet le cycle à zéro.")
                    .font(.caption).foregroundStyle(palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                if !presentation.isBreak {
                    Button("Conserver la session") {
                        execute(.finishEarlyAndKeep(), expected: confirmation)
                        self.confirmation = nil
                    }
                    .buttonStyle(AevoraPrimaryButtonStyle(fullWidth: true))
                }
                HStack {
                    Button("Abandonner", role: .destructive) {
                        execute(.abandonAndReset(), expected: confirmation)
                        self.confirmation = nil
                    }
                    .buttonStyle(AevoraSecondaryButtonStyle())
                    Button("Annuler") { self.confirmation = nil }
                        .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true))
                        .keyboardShortcut(.cancelAction)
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
                    .buttonStyle(AevoraPrimaryButtonStyle(role: presentation.semanticRole, fullWidth: true))
                    .keyboardShortcut(.return, modifiers: [.command])
                }
                HStack {
                    if !compact && presentation.canExtendByFiveMinutes {
                        Button("+5 min") { execute(.extendByFiveMinutes(), expected: expected) }
                            .buttonStyle(AevoraSecondaryButtonStyle())
                    }
                    if !compact && presentation.canAbandonOrFinish && !presentation.isAwaitingFinalization {
                        Button("Terminer", systemImage: "stop") { confirmation = expected }
                            .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true))
                    }
                }
                if !compact && presentation.phase == .breakReady {
                    Button("Préparer une concentration", systemImage: "arrow.right") {
                        execute(.prepareFocusAfterBreak(focusMinutes: draft.minutes), expected: expected)
                    }
                    .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true))
                }
                if !compact, timer.shouldRecommendBreak(at: recommendationDate), !presentation.isPendingCompletionSave {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Une pause te ferait du bien", systemImage: "leaf")
                            .foregroundStyle(palette.statusText(for: .recovery))
                        HStack {
                            Button("10 min") { execute(.startRecommendedBreak(minutes: 10), expected: expected) }
                            Button("15 min") { execute(.startRecommendedBreak(minutes: 15), expected: expected) }
                            Spacer()
                            Button("Plus tard") { timer.deferBreakRecommendation() }
                        }
                    }
                    .font(.caption)
                }
            }
        }
        .onChange(of: timer.transitionGeneration) { _, _ in confirmation = nil }
        .onChange(of: draft) { _, _ in error = nil }
        .onAppear { recommendationDate = .now }
        .task(id: timer.recommendationDeferredUntil) {
            guard let due = timer.recommendationDeferredUntil else { return }
            do { try await Task.sleep(for: .seconds(max(0, due.timeIntervalSinceNow))) }
            catch { return }
            recommendationDate = .now
        }
    }

    private func execute(_ command: FocusCommand, expected: FocusSurfaceConfirmation) {
        do {
            let outcome = try coordinator.execute(command, context: expected.context(), in: modelContext)
            switch outcome {
            case .executed: error = nil
            case .failed(let message): error = message
            case .rejected:
                error = String(localized: "La session a changé. Vérifie son état avant de réessayer.")
            }
        } catch { self.error = error.localizedDescription }
    }
}

/// Small rendering boundary: only a visible, running clock needs a timeline.
struct MacFocusReadout: View {
    @Environment(\.aevoraPalette) private var palette
    let timer: TimerSessionModel
    let focusMinutes: Int
    let breakMinutes: Int
    var compact = false
    @State private var visible = false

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
        let presentation = FocusPresentation(session: timer, focusMinutes: focusMinutes,
                                             breakMinutes: breakMinutes, now: now)
        return VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
            HStack(alignment: .firstTextBaseline) {
                Text(Duration.seconds(presentation.isPendingCompletionSave ? 0 : presentation.displayedSeconds).formatted(.time(pattern: .minuteSecond)))
                    .font(.system(size: compact ? 32 : 46, weight: .light).monospacedDigit())
                    .foregroundStyle(palette.textPrimary)
                    .accessibilityLabel("Temps restant")
                    .accessibilityValue("\(presentation.displayedSeconds / 60) minutes et \(presentation.displayedSeconds % 60) secondes")
                Spacer(minLength: 4)
                if !compact, let deadline = timer.deadline, presentation.isRunning {
                    Text("Fin à \(deadline.formatted(date: .omitted, time: .shortened))")
                        .font(.caption).foregroundStyle(palette.textSecondary)
                }
            }
            if presentation.hasActiveLocalWork && !presentation.isPendingCompletionSave {
                AevoraProgressTrack(progress: presentation.progress, role: presentation.semanticRole, height: 4)
            }
        }
    }
}
#endif
