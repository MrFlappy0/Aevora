import SwiftUI
import SwiftData

struct FocusScreen: View {
    @Environment(\.aevoraPalette) private var palette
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
    private var stateAnimation: Animation? { AevoraMotion.stateTransition(reduceMotion: reduceMotion) }
    private var transitionToken: String {
        "\(presentation.phase)-\(isImmersed)"
    }
    private var semanticRole: AevoraSemanticRole { presentation.semanticRole }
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
            Group {
            #if os(macOS)
            macWorkspace
            #else
            GeometryReader { geometry in
                let usesCompactTimer = geometry.size.height < 430
                let isAXLinearDial = dynamicTypeSize >= .accessibility3
                let maxDialWidth: CGFloat = isImmersed ? 310 : (isIntervalStarted ? 280 : 248)
                let dialSize = max(0, min(maxDialWidth, geometry.size.width - 48))
                ScrollViewReader { scrollProxy in
                    ScrollView {
                        VStack(spacing: isImmersed ? AevoraSpacing.xl + 4 : AevoraSpacing.xl) {
                            if isImmersed { Spacer(minLength: AevoraSpacing.xs) }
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
                                .frame(
                                    width: isAXLinearDial ? nil : dialSize,
                                    height: isAXLinearDial ? nil : dialSize
                                )
                                .frame(maxWidth: isAXLinearDial ? .infinity : nil)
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
                            if isImmersed { Spacer(minLength: AevoraSpacing.xs) }
                        }
                        .padding(.horizontal, AevoraPlatformMetrics.contentHorizontalMargin)
                        .padding(.vertical, AevoraSpacing.lg)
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
            #endif
            }
            .background {
                palette.canvas
                    .ignoresSafeArea()
            }
            .safeAreaInset(edge: .bottom) {
                #if os(iOS)
                controls
                    .padding(.horizontal, 24).padding(.vertical, 12)
                    .frame(maxWidth: 460).frame(maxWidth: .infinity)
                    .background(.bar)
                    .buttonBorderShape(.capsule)
                    .animation(stateAnimation, value: transitionToken)
                #else
                Color.clear.frame(height: 0)
                #endif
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
                    #if os(macOS)
                    SettingsLink { Image(systemName: "gearshape") }
                        .accessibilityLabel("Réglages")
                    #else
                    Button(action: onOpenSettings) { Image(systemName: "gearshape") }
                        .accessibilityLabel("Réglages")
                    #endif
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

    #if os(macOS)
    private var macWorkspace: some View {
        GeometryReader { geometry in
            let composition = AevoraMacFocusLayout(width: geometry.size.width, height: geometry.size.height,
                                                  accessibility: dynamicTypeSize.isAccessibilitySize, immersed: isImmersed)
            let hasSidePanel = composition.hasSidePanel && (!isIntervalStarted || cycle != nil || completion != nil)
            let diameter = composition.dialDiameter
            let pinsControls = geometry.size.width < 680 || geometry.size.height < 500 || dynamicTypeSize.isAccessibilitySize
            // AnyLayout preserves the preparation field's identity and focus during resizing.
            let layout = hasSidePanel
                ? AnyLayout(HStackLayout(alignment: .top, spacing: AevoraSpacing.xl))
                : AnyLayout(VStackLayout(spacing: AevoraSpacing.xl))
            ScrollView {
                layout {
                    VStack(spacing: AevoraSpacing.lg) {
                        Spacer(minLength: 0)
                        header
                        DurationDial(
                            minutes: $focusMinutes,
                            displayedSeconds: displayedSeconds,
                            isAdjustable: presentation.isFocusDurationAdjustable,
                            isBreak: isBreak,
                            isIntervalStarted: isIntervalStarted,
                            isPaused: isPaused,
                            hasPendingCompletion: hasPendingCompletion,
                            activeProgress: activeProgress,
                            prominence: 1.6
                        )
                        .frame(width: dynamicTypeSize >= .accessibility3 ? nil : diameter,
                               height: dynamicTypeSize >= .accessibility3 ? nil : diameter)
                        if isIntervalStarted && !hasPendingCompletion { activeMetaRow }
                        if !pinsControls {
                            controls.frame(maxWidth: 360)
                        }
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: hasSidePanel || isImmersed ? max(0, geometry.size.height - 48) : 0)

                    if !isImmersed {
                        VStack(alignment: .leading, spacing: AevoraSpacing.lg) {
                            if !isIntervalStarted { preparation }
                            if isBreak, !hasPendingCompletion, let completion {
                                completionCard(completion)
                            }
                            if let cycle { cycleProgress(cycle) }
                            RemoteSessionView(
                                enabled: ActiveSessionSync.shared.isEnabled,
                                sessions: ActiveSessionSync.shared.remoteSessions,
                                failure: ActiveSessionSync.shared.failure,
                                localActive: presentation.hasActiveLocalWork
                            )
                        }
                        .frame(maxWidth: hasSidePanel ? 280 : 460)
                    }
                }
                .padding(AevoraSpacing.xl)
                .frame(maxWidth: .infinity)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if pinsControls {
                    controls
                        .padding(.horizontal, AevoraSpacing.xl)
                        .padding(.vertical, AevoraSpacing.sm)
                        .frame(maxWidth: .infinity)
                        .background(.bar)
                } else {
                    Color.clear.frame(height: 0)
                }
            }
        }
    }
    #endif

    private var compactTimer: some View {
        VStack(spacing: AevoraSpacing.sm) {
            Text(Duration.seconds(displayedSeconds).formatted(.time(pattern: .minuteSecond)))
                .font(.system(.largeTitle, weight: .light).monospacedDigit())
                .foregroundStyle(palette.textPrimary)
                .accessibilityLabel("Temps restant")
                .accessibilityValue("\(displayedSeconds / 60) minutes et \(displayedSeconds % 60) secondes")
            if presentation.isFocusDurationAdjustable {
                Stepper("Durée : \(focusMinutes) min", value: $focusMinutes, in: AevoraDialScale.minMinutes...AevoraDialScale.maxMinutes)
            }
        }
    }

    @ViewBuilder
    private var activeMetaRow: some View {
        let metaLayout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: AevoraSpacing.xs))
            : AnyLayout(HStackLayout(spacing: AevoraSpacing.sm))
        VStack(spacing: AevoraSpacing.sm) {
            if !isBreak {
                metaLayout {
                    if !isImmersed, let deadline, isRunning {
                        deadlineBadge(deadline)
                    }
                    Button("+5 min", action: onAddTime)
                        .buttonStyle(AevoraSecondaryButtonStyle())
                        .disabled(!presentation.canExtendByFiveMinutes)
                        .accessibilityHint("Ajoute cinq minutes restantes, sans changer le temps déjà concentré. Limite : 180 minutes restantes.")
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
        let label = Label("Fin à \(deadline.formatted(date: .omitted, time: .shortened))", systemImage: "clock")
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
    private var statusPill: some View {
        if isIntervalStarted {
            AevoraStatusPill(
                title: presentation.pillStatusKey,
                systemImage: presentation.stateSymbolName,
                role: semanticRole
            )
        }
    }

    private var header: some View {
        VStack(spacing: AevoraSpacing.sm) {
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
            .foregroundStyle(palette.textPrimary)
            .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
        }
        .contentTransition(reduceMotion ? .identity : .opacity)
    }

    private var preparation: some View {
        VStack(spacing: AevoraSpacing.lg) {
            if showDurationPresets {
                let chipMinWidth: CGFloat = dynamicTypeSize.isAccessibilitySize ? 110 : 72
                LazyVGrid(columns: [GridItem(.adaptive(minimum: chipMinWidth))], spacing: AevoraSpacing.xs) {
                    ForEach(DurationPresets.read(durationPresets), id: \.self) { value in
                        let isSelected = focusMinutes == value
                        let label = Text("\(value) min")
                            .font(.subheadline.weight(.semibold))
                            .fixedSize(horizontal: false, vertical: dynamicTypeSize.isAccessibilitySize)
                            .padding(.horizontal, AevoraSpacing.xs)
                            .padding(.vertical, dynamicTypeSize.isAccessibilitySize ? AevoraSpacing.xs : 0)
                            .frame(maxWidth: .infinity, minHeight: AevoraPlatformMetrics.minControlHeight)
                            .foregroundStyle(isSelected ? palette.selectionForeground : palette.textPrimary)

                        Button { focusMinutes = value } label: {
                            if dynamicTypeSize.isAccessibilitySize {
                                label
                                    .background(
                                        isSelected ? palette.selectionFill : palette.surfacePrimary,
                                        in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous)
                                    )
                                    .overlay {
                                        RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous)
                                            .strokeBorder(
                                                isSelected ? palette.selectionBorder : palette.borderSubtle,
                                                lineWidth: isSelected ? 1.25 : 0.85
                                            )
                                    }
                            } else {
                                label
                                    .background(
                                        isSelected ? palette.selectionFill : palette.surfacePrimary,
                                        in: Capsule()
                                    )
                                    .overlay {
                                        Capsule()
                                            .strokeBorder(
                                                isSelected ? palette.selectionBorder : palette.borderSubtle,
                                                lineWidth: isSelected ? 1.25 : 0.85
                                            )
                                    }
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                    }
                }
                .animation(AevoraMotion.selectionTransition(reduceMotion: reduceMotion), value: focusMinutes)
            }
            AevoraCardSurface(cornerRadius: AevoraRadius.prominentCard, padding: AevoraPlatformMetrics.cardPadding) {
                VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                    HStack {
                        Label("Tâche", systemImage: "pencil.line")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(palette.textPrimary)
                        Spacer(minLength: AevoraSpacing.xs)
                        if showFocusTips {
                            Button {
                                showFocusGuidance = true
                            } label: {
                                Image(systemName: "info.circle")
                                    .foregroundStyle(palette.textSecondary)
                                    .frame(minWidth: AevoraPlatformMetrics.minimumHitTarget, minHeight: AevoraPlatformMetrics.minimumHitTarget)
                            }
                            .accessibilityLabel("Bien démarrer")
                            .popover(isPresented: $showFocusGuidance) {
                                Text("Choisis une durée, nomme ta tâche et accorde-lui toute ton attention.")
                                    .font(.body)
                                    .foregroundStyle(palette.textPrimary)
                                    .padding(AevoraSpacing.xl)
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
                                .foregroundStyle(palette.textSecondary)
                                .frame(minWidth: AevoraPlatformMetrics.minimumHitTarget, minHeight: AevoraPlatformMetrics.minimumHitTarget)
                        }
                        .accessibilityLabel("Toutes les tâches")
                    }
                    TextField("Sur quoi souhaites-tu avancer ?", text: $taskName)
                        .font(.body)
                        .foregroundStyle(palette.textPrimary)
                        .accessibilityLabel("Tâche")
                        .focused($isTaskFocused)
                        .submitLabel(.done)
                        .onSubmit { isTaskFocused = false }
                        .textFieldStyle(.plain)
                        .padding(.bottom, AevoraSpacing.xs)
                        .id("focusTaskField")
                    if let taskTitleValidationError {
                        AevoraErrorBanner(message: taskTitleValidationError)
                    }
                    RecentTasksView(taskName: $taskName)
                    Divider()
                        .overlay(palette.separator)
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
                        HStack(spacing: AevoraSpacing.sm) {
                            Image(systemName: "slider.horizontal.3")
                                .foregroundStyle(palette.textSecondary)
                            Text("Profils et pause")
                                .fontWeight(.medium)
                                .foregroundStyle(palette.textPrimary)
                            Spacer(minLength: AevoraSpacing.xxs)
                            Text("\(breakMinutes) min")
                                .foregroundStyle(palette.textSecondary)
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(palette.textTertiary)
                        }
                        .font(.subheadline)
                        .padding(.vertical, AevoraSpacing.xs)
                        .frame(minHeight: AevoraPlatformMetrics.minimumHitTarget)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var controls: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: AevoraSpacing.sm))
            : AnyLayout(HStackLayout(spacing: AevoraSpacing.sm))
        return layout {
            if presentation.primaryAction != nil {
                Button(action: onStartPause) {
                    Label(actionTitle, systemImage: presentation.primaryActionSymbolName)
                }
                .buttonStyle(AevoraPrimaryButtonStyle(role: semanticRole, fullWidth: true))
                .keyboardShortcut(.return, modifiers: .command)
            } else {
                Text(presentation.detailedStatusKey)
                    .foregroundStyle(palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if presentation.canAbandonOrFinish {
                Button(action: onReset) {
                    Label("Terminer", systemImage: "stop.fill")
                }
                .buttonStyle(AevoraSecondaryButtonStyle())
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

    private func completionCard(_ completed: CompletedFocusInterval) -> some View {
        AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraPlatformMetrics.cardPadding, secondary: true) {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                HStack(spacing: AevoraSpacing.xs) {
                    Image(systemName: "checkmark.circle")
                        .foregroundStyle(palette.symbolColor(for: .recovery))
                        .accessibilityHidden(true)
                    Text("\(completed.durationMinutes) min enregistrées")
                        .foregroundStyle(palette.textPrimary)
                }
                .font(.headline)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)

                Text(completed.title)
                    .font(.subheadline)
                    .foregroundStyle(palette.textSecondary)
                Text(completionMessage)
                    .font(.footnote)
                    .foregroundStyle(palette.textSecondary)
                if !isRunning && !isPaused {
                    Button("Préparer la même tâche", action: onNewFocus)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(palette.interactiveLinkText)
                    Button("Choisir la prochaine tâche", action: onOpenTasks)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(palette.interactiveLinkText)
                }
            }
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
    #if os(macOS)
    .frame(width: 900, height: 700)
    #else
    .frame(width: 400, height: 650)
    #endif
    .aevoraThemed()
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
    .aevoraThemed()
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
    .frame(width: 400, height: 600)
    .aevoraThemed()
}
