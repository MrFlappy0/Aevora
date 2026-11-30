import SwiftUI
import SwiftData

struct FocusScreen: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    #if os(macOS)
    @Environment(\.openWindow) private var openWindow
    #endif
    @AppStorage("showFocusTips") private var showFocusTips = true
    @AppStorage("showDurationPresets") private var showDurationPresets = true
    @AppStorage("immersionAutomatically") private var immersionAutomatically = false
    @AppStorage("focusProfiles.v1") private var storedProfiles = Data()
    @AppStorage("breakMinutes") private var breakMinutes = 5
    @AppStorage("preferredFocusProfileID.v1") private var preferredProfileID = ""
    @AppStorage("focusDurationPresets.v1") private var durationPresets = DurationPresets.defaultValue
    @AppStorage("selectedFocusTaskID") private var selectedTaskID = ""
    @State private var showProfiles = false
    @State private var showFocusGuidance = false
        @State private var immersionOverride: Bool?
    @FocusState private var isTaskFocused: Bool
    @Binding var focusMinutes: Int
    let deadline: Date?
    let presentation: FocusPresentation
    let cycle: TimerCycle?
    let completedFocusCount: Int
    let completion: CompletedFocusInterval?
    @Binding var taskName: String
    let onStartPause: () -> Void
    let onReset: () -> Void
    let onNewFocus: () -> Void
    let onSelectProfile: (FocusProfile) -> Void
    let onOpenSettings: () -> Void
    var onAddTime: () -> Void = {}
    var onOpenTasks: () -> Void = {}

    private var displayedSeconds: Int { presentation.displayedSeconds }
    private var isIntervalStarted: Bool { presentation.isActiveInterval }
    private var isRunning: Bool { presentation.isRunning }
    private var isBreak: Bool { presentation.isBreak }
    private var isPaused: Bool { presentation.isPaused }
    private var hasPendingCompletion: Bool { presentation.isPendingCompletionSave }
    private var activeProgress: Double { presentation.progress }
    private var isImmersed: Bool {
        isIntervalStarted && !hasPendingCompletion && (immersionOverride ?? immersionAutomatically)
    }
    private var stateAnimation: Animation? { reduceMotion ? nil : .snappy(duration: 0.24) }
    private var transitionToken: String {
        "\(presentation.phase)-\(isImmersed)"
    }
    private var stateTint: Color { presentation.semanticTone.color }
    private var taskTitleValidationError: String? {
        guard case .failure(let issue) = TitleValidation.validateOptional(taskName) else {
            return nil
        }
        return issue.localizedDescription
    }
    private var actionTitle: LocalizedStringKey {
        presentation.primaryAction?.titleKey ?? (isBreak ? "Pause" : "Suspendre")
    }

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                let usesCompactTimer = dynamicTypeSize >= .xxxLarge || geometry.size.height < 430
                let maxDialWidth: CGFloat = isImmersed ? 310 : (isIntervalStarted ? 280 : 240)
                let dialSize = max(0, min(maxDialWidth, geometry.size.width - 48))
                ScrollViewReader { scrollProxy in
                    ScrollView {
                        VStack(spacing: isImmersed ? 28 : 24) {
                            if isImmersed { Spacer(minLength: 8) }
                            RemoteSessionView(enabled: ActiveSessionSync.shared.isEnabled,
                                              sessions: ActiveSessionSync.shared.remoteSessions,
                                              failure: ActiveSessionSync.shared.failure,
                                              localActive: presentation.hasActiveLocalWork)
                            header
                            if usesCompactTimer { compactTimer }
                            if !isImmersed, isBreak, !hasPendingCompletion, let completion {
                                completionCard(completion)
                            }
                            if !usesCompactTimer {
                                ZStack {
                                    Circle()
                                        .fill(
                                            RadialGradient(
                                                colors: [
                                                    stateTint.opacity(isRunning ? 0.13 : isPaused ? 0.09 : 0.06),
                                                    stateTint.opacity(0.02),
                                                    .clear
                                                ],
                                                center: .center,
                                                startRadius: dialSize * 0.12,
                                                endRadius: dialSize * 0.68
                                            )
                                        )
                                        .frame(width: dialSize + 56, height: dialSize + 56)
                                        .allowsHitTesting(false)
                                        .accessibilityHidden(true)
                                    DurationDial(
                                        minutes: $focusMinutes,
                                        displayedSeconds: displayedSeconds,
                                        isAdjustable: presentation.isFocusDurationAdjustable,
                                        isBreak: isBreak,
                                        isIntervalStarted: isIntervalStarted,
                                        isPaused: isPaused,
                                        hasPendingCompletion: hasPendingCompletion,
                                        activeProgress: activeProgress
                                    )
                                    .frame(width: dialSize, height: dialSize)
                                    .padding(14)
                                    .background(stateTint.opacity(0.035), in: Circle())
                                }
                                .frame(height: dialSize + 28)
                            }
                            if isIntervalStarted && !hasPendingCompletion {
                                activeMetaRow
                            }
                            if !isIntervalStarted {
                                preparation
                            }
                            if !isImmersed, let cycle {
                                cycleProgress(cycle)
                            }
                            if isImmersed { Spacer(minLength: 8) }
                        }
                        .padding(.horizontal, 20).padding(.vertical, 20)
                        .frame(maxWidth: 460)
                        .frame(minHeight: isImmersed ? max(0, geometry.size.height - 40) : 0)
                        .frame(maxWidth: .infinity)
                        .animation(stateAnimation, value: transitionToken)
                    }
                    .clipped()
                    .scrollDismissesKeyboard(.interactively)
                    .onChange(of: geometry.size.height) { _, _ in
                        if isTaskFocused { scrollProxy.scrollTo("focusTaskField", anchor: .bottom) }
                    }
                    .onChange(of: isTaskFocused) { _, focused in
                        if focused { scrollProxy.scrollTo("focusTaskField", anchor: .bottom) }
                    }
                }
            }
            .background {
                ZStack {
                    Color.primary.opacity(0.025)
                    RadialGradient(
                        colors: [stateTint.opacity(isIntervalStarted ? 0.07 : 0.03), .clear],
                        center: .top,
                        startRadius: 20,
                        endRadius: 420
                    )
                    .animation(stateAnimation, value: transitionToken)
                }
                .ignoresSafeArea()
            }
            .safeAreaInset(edge: .bottom) {
                controls
                    .padding(.horizontal, 24).padding(.vertical, 12)
                    .frame(maxWidth: 460).frame(maxWidth: .infinity)
                    .background(.bar)
                    .buttonBorderShape(.capsule)
                    .animation(stateAnimation, value: transitionToken)
            }
            .navigationTitle(isBreak ? String(localized: "Pause") : String(localized: "Concentration"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                #if os(macOS)
                ToolbarItem(placement: .automatic) {
                    Button {
                        openWindow(id: "mini-timer")
                    } label: {
                        Image(systemName: "macwindow.on.rectangle")
                    }
                    .help("Mini-minuteur")
                    .accessibilityLabel("Mini-minuteur")
                }
                #endif
                if isIntervalStarted {
                    ToolbarItem(placement: .automatic) {
                        Button {
                            immersionOverride = !isImmersed
                        } label: {
                            Image(systemName: isImmersed ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                        }
                        .accessibilityLabel(isImmersed ? "Quitter le mode immersion" : "Mode immersion")
                    }
                }
                ToolbarItem(placement: .automatic) {
                    Button(action: onOpenSettings) { Image(systemName: "gearshape") }
                        .accessibilityLabel("Réglages")
                }
            }
            .sheet(isPresented: $showProfiles) {
                NavigationStack {
                    FocusProfilesSettings()
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Terminé") { showProfiles = false }
                            }
                        }
                }
                .frame(minWidth: 280, minHeight: 400)
            }
            .onChange(of: isIntervalStarted) { _, started in
                if !started { immersionOverride = nil }
            }
        }
    }

    private var compactTimer: some View {
        VStack(spacing: 12) {
            Text(Duration.seconds(displayedSeconds).formatted(.time(pattern: .minuteSecond)))
                .font(.system(.largeTitle, weight: .light).monospacedDigit())
                .accessibilityLabel("Temps restant")
                .accessibilityValue("\(displayedSeconds / 60) minutes et \(displayedSeconds % 60) secondes")
            if presentation.isFocusDurationAdjustable {
                Stepper("Durée : \(focusMinutes) min", value: $focusMinutes, in: 1...180)
            }
        }
    }

    @ViewBuilder
    private var activeMetaRow: some View {
        VStack(spacing: 10) {
            if !isBreak {
                HStack(spacing: 10) {
                    if !isImmersed, let deadline, isRunning {
                        Label("Fin à \(deadline.formatted(date: .omitted, time: .shortened))", systemImage: "clock")
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(.quaternary.opacity(0.6), in: Capsule())
                    }
                    Button("+5 min", action: onAddTime)
                        .buttonStyle(.bordered)
                        .buttonBorderShape(.capsule)
                        .disabled(!presentation.canExtendByFiveMinutes)
                        .accessibilityHint("Ajoute cinq minutes restantes, sans changer le temps déjà concentré. Limite : 180 minutes restantes.")
                }
            } else if !isImmersed, let deadline, isRunning {
                Label("Fin à \(deadline.formatted(date: .omitted, time: .shortened))", systemImage: "clock")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(.quaternary.opacity(0.6), in: Capsule())
            }
            if !isImmersed && isPaused {
                Text("Le temps reprendra avec toi.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private var statusPill: some View {
        if isIntervalStarted {
            Label(presentation.pillStatusKey, systemImage: presentation.stateSymbolName)
                .font(.caption.weight(.semibold))
                .foregroundStyle(stateTint)
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(stateTint.opacity(hasPendingCompletion ? 0.14 : 0.12), in: Capsule())
        }
    }

    private var header: some View {
        VStack(spacing: 10) {
            statusPill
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
                } else if !taskName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text(verbatim: taskName)
                } else {
                    Text("À ton rythme.")
                }
            }
            .font(.title2.weight(.semibold))
            .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
        }
        .contentTransition(reduceMotion ? .identity : .opacity)
    }

    private var preparation: some View {
        VStack(spacing: 20) {
            if showDurationPresets {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 72))], spacing: 8) {
                    ForEach(DurationPresets.read(durationPresets), id: \.self) { value in
                        Button { focusMinutes = value } label: {
                            Text("\(value) min")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .background(focusMinutes == value ? Color.accentColor : Color.primary.opacity(0.045),
                                            in: Capsule())
                                .foregroundStyle(focusMinutes == value ? Color.white : Color.primary)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(focusMinutes == value ? .isSelected : [])
                    }
                }
                .animation(reduceMotion ? nil : .snappy(duration: 0.18), value: focusMinutes)
            }
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("Tâche", systemImage: "pencil.line")
                        .font(.subheadline.weight(.semibold))
                    Spacer(minLength: 8)
                    if showFocusTips {
                        Button {
                            showFocusGuidance = true
                        } label: {
                            Image(systemName: "info.circle")
                                .frame(minWidth: 44, minHeight: 44)
                        }
                        .accessibilityLabel("Bien démarrer")
                        .popover(isPresented: $showFocusGuidance) {
                            Text("Choisis une durée, nomme ta tâche et accorde-lui toute ton attention.")
                                .font(.body)
                                .padding(24)
                                .frame(idealWidth: 280, maxWidth: 320)
                                .presentationCompactAdaptation(.popover)
                        }
                    }
                    Menu {
                        Button("Choisir dans ma file", systemImage: "checklist", action: onOpenTasks)
                        if !selectedTaskID.isEmpty {
                            Button("Détacher de la file") { selectedTaskID = "" }
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel("Toutes les tâches")
                }
                TextField("Sur quoi souhaites-tu avancer ?", text: $taskName)
                    .font(.body)
                    .accessibilityLabel("Tâche")
                    .focused($isTaskFocused)
                    .submitLabel(.done)
                    .onSubmit { isTaskFocused = false }
                    .textFieldStyle(.plain)
                    .padding(.bottom, 8)
                    .id("focusTaskField")
                if let taskTitleValidationError {
                    Text(taskTitleValidationError)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .fixedSize(horizontal: false, vertical: true)
                }
                RecentTasksView(taskName: $taskName)
                Divider()
                Menu {
                    if let preferred = FocusProfile.read(storedProfiles).first(where: { $0.id == preferredProfileID }) {
                        Button("Appliquer \(preferred.name)") { onSelectProfile(preferred) }
                    }
                    ForEach(FocusProfile.read(storedProfiles)) { profile in
                        Button("\(profile.id == preferredProfileID ? "★ " : "")\(profile.name) · \(profile.focusMinutes)/\(profile.breakMinutes) min") {
                            onSelectProfile(profile)
                        }
                    }
                    Divider()
                    Button("Gérer les profils") { showProfiles = true }
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "slider.horizontal.3")
                        Text("Profils et pause").fontWeight(.medium)
                        Spacer(minLength: 4)
                        Text("\(breakMinutes) min").foregroundStyle(.secondary)
                        Image(systemName: "chevron.up.chevron.down").font(.caption2.weight(.semibold))
                    }
                    .font(.subheadline)
                    .padding(.vertical, 10)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(.background, in: RoundedRectangle(cornerRadius: 24))
            .overlay {
                RoundedRectangle(cornerRadius: 24)
                    .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
                    .allowsHitTesting(false)
            }
        }
    }

    private var controls: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 12))
            : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            Button(action: onStartPause) {
                Label(actionTitle, systemImage: presentation.primaryActionSymbolName)
                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .tint(stateTint)
            .controlSize(.large)
            .keyboardShortcut(.return, modifiers: .command)
            if isIntervalStarted {
                Button(action: onReset) {
                    Label("Terminer", systemImage: "stop.fill")
                        .font(.subheadline.weight(.medium))
                        .padding(.vertical, 8)
                        .frame(minHeight: 28)
                }
                .buttonStyle(.bordered).controlSize(.large).tint(.primary)
                .disabled(!presentation.canAbandonOrFinish)
                .accessibilityLabel("Terminer ou abandonner")
                .keyboardShortcut("r", modifiers: .command)
            }
        }
    }

    private func cycleProgress(_ cycle: TimerCycle) -> some View {
        let total = cycle.sessionsBeforeLongBreak
        let current = isBreak && !hasPendingCompletion
            ? (completedFocusCount == 0 ? total : completedFocusCount)
            : completedFocusCount + 1
        let completedSteps = isBreak && !hasPendingCompletion
            ? (completedFocusCount == 0 ? total : completedFocusCount)
            : completedFocusCount
        let isLongPauseNext = current == total
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: isBreak ? "leaf.fill" : "circle.grid.2x2")
                    .font(.subheadline)
                    .foregroundStyle(stateTint)
                    .frame(width: 36, height: 36)
                    .background(stateTint.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Session \(current) sur \(total)")
                        .font(.caption.weight(.semibold))
                    Text(hasPendingCompletion ? "Enregistrement en attente" : isBreak ? "Concentration enregistrée" : isLongPauseNext ? "Une pause longue suivra cette session." : "Une pause courte suivra cette session.")
                        .font(.caption).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: 6) {
                ForEach(1...total, id: \.self) { step in
                    let isDone = step <= completedSteps
                    let isActive = !isBreak && step == current
                    Capsule()
                        .fill(isDone || isActive ? stateTint.opacity(isDone ? 1 : 0.65) : Color.primary.opacity(0.14))
                        .frame(width: isActive ? 20 : 8, height: 8)
                }
                Spacer(minLength: 0)
            }
            .accessibilityHidden(true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.background, in: RoundedRectangle(cornerRadius: 18))
        .overlay {
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .combine)
    }

    private var completionMessage: LocalizedStringKey {
        if cycle != nil {
            return completedFocusCount == 0 ? "La pause longue est prête." : "La pause courte est prête."
        }
        return "Une pause est prête. Reprends quand tu le souhaites."
    }

    private func completionCard(_ completed: CompletedFocusInterval) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("\(completed.durationMinutes) min enregistrées", systemImage: "checkmark.circle")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Text(completed.title).font(.subheadline).foregroundStyle(.secondary)
            Text(completionMessage)
                .font(.footnote).foregroundStyle(.secondary)
            if !isRunning && !isPaused {
                Button("Préparer la même tâche", action: onNewFocus)
                    .font(.subheadline)
                Button("Choisir la prochaine tâche", action: onOpenTasks)
                    .font(.subheadline)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(16)
        .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 16))
    }
}

extension FocusSemanticTone {
    var color: Color {
        switch self {
        case .focus: return .accentColor
        case .recovery: return .green
        case .attention: return .orange
        }
    }
}

extension FocusPrimaryAction {
    var titleKey: LocalizedStringKey {
        switch self {
        case .retrySave: return "Réessayer l’enregistrement"
        case .startFocus: return "Démarrer"
        case .pause: return "Suspendre"
        case .resume: return "Reprendre"
        case .startBreak: return "Commencer la pause"
        }
    }
}

extension FocusPresentation {
    var badgeTitleKey: LocalizedStringKey {
        isBreak ? "Pause" : "Concentration"
    }

    var pillStatusKey: LocalizedStringKey {
        if isPendingCompletionSave { return "Enregistrement à réessayer" }
        if isPaused { return "En pause" }
        return isBreak ? "Pause" : "Concentration"
    }

    var detailedStatusKey: LocalizedStringKey {
        switch phase {
        case .pendingCompletionSave: return "Enregistrement à réessayer"
        case .awaitingFinalization: return "Intervalle terminé. Finalisation en cours."
        case .focusing, .takingBreak: return "En cours"
        case .ready: return "Prêt à démarrer"
        case .breakReady: return "Pause prête"
        case .focusPaused, .breakPaused: return "En pause"
        }
    }

    var compactStatusKey: LocalizedStringKey {
        switch phase {
        case .pendingCompletionSave: return "Enregistrement à réessayer"
        case .focusing, .takingBreak, .awaitingFinalization: return "En cours"
        case .breakReady: return "Pause prête"
        case .ready: return "Prêt à démarrer"
        case .focusPaused, .breakPaused: return "En pause"
        }
    }

    var compactStatusDescription: String {
        switch phase {
        case .pendingCompletionSave: return String(localized: "Enregistrement à réessayer")
        case .focusing, .takingBreak, .awaitingFinalization: return String(localized: "En cours")
        case .breakReady: return String(localized: "Pause prête")
        case .ready: return String(localized: "Prêt à démarrer")
        case .focusPaused, .breakPaused: return String(localized: "En pause")
        }
    }
}

#Preview {
    FocusScreen(
        focusMinutes: .constant(25),
        deadline: nil,
        presentation: FocusPresentation(
            state: .ready,
            hasPendingCompletion: false,
            remainingSeconds: 1500,
            deadline: nil,
            focusMinutes: 25,
            breakMinutes: 5,
            progress: 1
        ),
        cycle: nil,
        completedFocusCount: 0,
        completion: nil,
        taskName: .constant(""),
        onStartPause: {},
        onReset: {},
        onNewFocus: {},
        onSelectProfile: { _ in },
        onOpenSettings: {}
    )
    .modelContainer(for: PomodoroSchemaV2.models, inMemory: true)
    .frame(width: 400, height: 650).tint(.blue)
}

#Preview("Petite fenêtre — grands textes") {
    FocusScreen(
        focusMinutes: .constant(25),
        deadline: nil,
        presentation: FocusPresentation(
            state: .ready,
            hasPendingCompletion: false,
            remainingSeconds: 1500,
            deadline: nil,
            focusMinutes: 25,
            breakMinutes: 5,
            progress: 1
        ),
        cycle: nil,
        completedFocusCount: 0,
        completion: nil,
        taskName: .constant("Préparer les questions pour demain"),
        onStartPause: {},
        onReset: {},
        onNewFocus: {},
        onSelectProfile: { _ in },
        onOpenSettings: {}
    )
    .modelContainer(for: PomodoroSchemaV2.models, inMemory: true)
    .environment(\.dynamicTypeSize, .accessibility5)
    .frame(width: 360, height: 480)
}

#Preview("Session en cours") {
    let deadline = Date.now.addingTimeInterval(1125)
    FocusScreen(
        focusMinutes: .constant(25),
        deadline: deadline,
        presentation: FocusPresentation(
            state: .focusing,
            hasPendingCompletion: false,
            remainingSeconds: 1125,
            deadline: deadline,
            focusMinutes: 25,
            breakMinutes: 5,
            progress: 0.25,
            sessionTitle: "Préparer la présentation"
        ),
        cycle: TimerCycle(sessionsBeforeLongBreak: 4, longBreakMinutes: 15, autoStart: false),
        completedFocusCount: 1,
        completion: nil,
        taskName: .constant("Préparer la présentation"),
        onStartPause: {},
        onReset: {},
        onNewFocus: {},
        onSelectProfile: { _ in },
        onOpenSettings: {}
    )
    .modelContainer(for: PomodoroSchemaV2.models, inMemory: true)
    .frame(width: 400, height: 600).tint(.blue)
}
