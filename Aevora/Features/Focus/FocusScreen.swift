import SwiftUI
import SwiftData

struct FocusScreen: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    @Environment(\.openWindow) private var openWindow
    #if os(macOS)
    @Environment(\.openSettings) private var openSettings
    #endif
    #if os(iOS)
    @Environment(\.supportsMultipleWindows) private var supportsMultipleWindows
    #endif
    @AppStorage("showFocusTips") private var showFocusTips = true
    @AppStorage("onboardingGuideDismissed.v1") private var onboardingGuideDismissed = false
    @AppStorage("showDurationPresets") private var showDurationPresets = true
    @AppStorage("immersionAutomatically") private var immersionAutomatically = false
    @AppStorage("focusProfiles.v1") private var storedProfiles = Data()
    @AppStorage("breakMinutes") private var breakMinutes = 5
    @AppStorage("preferredFocusProfileID.v1") private var preferredProfileID = ""
    @AppStorage("focusDurationPresets.v1") private var durationPresets = DurationPresets.defaultValue
    @AppStorage("selectedFocusTaskID") private var selectedTaskID = ""
    @AppStorage("interactionHapticsEnabled.v1") private var interactionHapticsEnabled = true
    @Query(sort: \FocusTask.position) private var tasks: [FocusTask]
    @Query(sort: \FocusProject.name) private var projects: [FocusProject]
    @State private var showProfiles = false
    @State private var showsSessionContext = false
    @State private var showFocusGuidance = false
    @State private var showOnboardingGuide = false
    @State private var showsMobilePreparation = false
    @State private var immersionOverride: Bool?
    @State private var commandHapticTick = 0
    #if !os(macOS)
    @State private var keepsInlinePreparation = false
    @State private var padContentHeight: CGFloat = 0
    @State private var mobileSingleControlHeight: CGFloat = 0
    @State private var mobileStackedControlsHeight: CGFloat = 0
    @State private var mobileContentHeight: CGFloat = 0
    @State private var landscapeTrailingViewportHeight: CGFloat = 0
    @State private var landscapeTrailingContentHeight: CGFloat = 0
    #endif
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
    var onRemoveTime: () -> Void = {}
    var onOpenTasks: () -> Void = {}
    var onSelectTask: ((FocusTask) -> Void)? = nil
    var liveTimer: TimerSessionModel? = nil

    private var displayedSeconds: Int { presentation.displayedSeconds }
    private var isIntervalStarted: Bool { presentation.isActiveInterval }
    private var isRunning: Bool { presentation.isRunning }
    private var isBreak: Bool { presentation.isBreak }
    private var isPaused: Bool { presentation.isPaused }
    private var sessionContextID: UUID? { isBreak ? liveTimer?.lastCompletion?.id : liveTimer?.sessionID }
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
    private var trimmedDraftTitle: String { TitleValidation.normalize(taskName) }
    private var openTasks: [FocusTask] { tasks.filter { $0.completedAt == nil } }
    private var selectedTask: FocusTask? {
        guard let id = UUID(uuidString: selectedTaskID) else { return nil }
        return openTasks.first(where: { $0.id == id })
    }
    private var selectedProject: FocusProject? {
        guard let projectID = selectedTask?.projectID else { return nil }
        return projects.first(where: { $0.id == projectID })
    }
    private var profiles: [FocusProfile] { FocusProfile.read(storedProfiles) }
    private var activeMatchingProfile: FocusProfile? {
        profiles.first(where: { $0.focusMinutes == focusMinutes && $0.breakMinutes == breakMinutes })
    }
    private var filteredDesktopTasks: [FocusTask] {
        let query = trimmedDraftTitle
        if query.isEmpty || (selectedTask != nil && query == selectedTask?.title) {
            return Array(openTasks.prefix(4))
        }
        return Array(openTasks.filter { task in
            let projectName = projects.first(where: { $0.id == task.projectID })?.name
            return task.title.localizedStandardContains(query)
                || projectName?.localizedStandardContains(query) == true
        }.prefix(4))
    }

    private func selectTask(_ task: FocusTask) {
        if let onSelectTask {
            onSelectTask(task)
        } else {
            selectedTaskID = task.id.uuidString
            taskName = task.title
        }
    }

    private func clearDraftAndSelection() {
        selectedTaskID = ""
        taskName = ""
    }

    var body: some View {
        NavigationStack {
            Group {
            #if os(macOS)
            macWorkspace
            #else
            mobileWorkspace
            #endif
            }
            .background {
                palette.canvas
                    .ignoresSafeArea()
            }
            #if os(iOS)
            .sensoryFeedback(.impact(flexibility: .soft), trigger: commandHapticTick) { _, _ in
                interactionHapticsEnabled
            }
            #endif
            .navigationTitle(Text(isBreak ? "Pause" : "Concentration"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #else
            .onExitCommand {
                if isImmersed { immersionOverride = false }
            }
            #endif
            .toolbar {
                #if os(iOS)
                ToolbarItemGroup(placement: .keyboard) {
                    if !keepsInlinePreparation {
                        Spacer()
                        Button("Terminé") { isTaskFocused = false }
                    }
                }
                if keepsInlinePreparation {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Terminé") { isTaskFocused = false }
                            .keyboardShortcut(.escape, modifiers: [])
                    }
                }
                #endif
                #if os(iOS)
                if supportsMultipleWindows {
                    ToolbarItem(placement: .secondaryAction) {
                        Button("Nouvelle fenêtre", systemImage: "plus.rectangle.on.rectangle") {
                            openWindow(id: "main")
                        }
                        .keyboardShortcut("n", modifiers: [.command, .option])
                        .help("Nouvelle fenêtre")
                    }
                }
                #endif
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
                if !isImmersed {
                    ToolbarItem(placement: .automatic) {
                        Button {
                            showOnboardingGuide = true
                        } label: {
                            Image(systemName: "questionmark.circle")
                        }
                        .help("Guide d’accueil")
                        .accessibilityLabel("Guide d’accueil")
                    }
                }
                ToolbarItem(placement: .automatic) {
                    Button("Notes et activité", systemImage: "note.text") { showsSessionContext = true }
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
            .sheet(isPresented: $showsSessionContext) {
                SessionContextEditor(sessionID: sessionContextID,
                                     titleQuery: taskName, onChooseTitle: { taskName = $0; selectedTaskID = "" })
            }
            .sheet(isPresented: $showOnboardingGuide) {
                OnboardingGuideView(
                    isDismissedOnHome: onboardingGuideDismissed,
                    onDismissFromHome: { onboardingGuideDismissed = true },
                    onOpenSettings: {
                        #if os(macOS)
                        openSettings()
                        #else
                        onOpenSettings()
                        #endif
                    }
                )
            }
            #if os(macOS)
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
            #endif
            #if os(iOS)
            .sheet(isPresented: $showsMobilePreparation) {
                NavigationStack {
                    GeometryReader { geometry in
                        ScrollViewReader { proxy in
                            ScrollView {
                                preparationView(isDesktopPanel: false, includesDurationPresets: false)
                                    .padding(dynamicTypeSize.isAccessibilitySize ? AevoraSpacing.sm : AevoraSpacing.lg)
                                sessionNotesCard
                                    .padding(.horizontal, AevoraSpacing.lg)
                                if isTaskFocused {
                                    Color.clear
                                        .frame(height: geometry.size.height * 0.5)
                                        .accessibilityHidden(true)
                                }
                            }
                            .scrollDismissesKeyboard(.interactively)
                            .onChange(of: isTaskFocused) { _, focused in
                                if focused { proxy.scrollTo("focusTaskField", anchor: .center) }
                            }
                            .onChange(of: geometry.size.height) { _, _ in
                                if isTaskFocused { proxy.scrollTo("focusTaskField", anchor: .center) }
                            }
                            .onChange(of: taskName) { _, _ in
                                if isTaskFocused { proxy.scrollTo("focusTaskField", anchor: .bottom) }
                            }
                        }
                    }
                    .navigationTitle("Préparation")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Terminé") {
                                isTaskFocused = false
                                showsMobilePreparation = false
                            }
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
                    }
                }
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
            }
            #endif
            #if os(iOS)
            .sheet(isPresented: Binding(
                get: { showProfiles && !showsMobilePreparation },
                set: { if !showsMobilePreparation { showProfiles = $0 } }
            )) {
                NavigationStack {
                    FocusProfilesSettings()
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Terminé") { showProfiles = false }
                            }
                        }
                }
            }
            .onChange(of: isTaskFocused) { _, focused in
                keepsInlinePreparation = focused && !showsMobilePreparation
            }
            .onKeyPress(.escape) {
                guard isImmersed && !isTaskFocused else { return .ignored }
                immersionOverride = false
                return .handled
            }
            #endif
            .onChange(of: isIntervalStarted) { _, started in
                if !started { immersionOverride = nil }
            }
        }
    }

    #if !os(macOS)
    private var showsMobileActiveMetaRow: Bool {
        guard isIntervalStarted && !hasPendingCompletion else { return false }
        if !isBreak { return true }
        return !isImmersed && ((deadline != nil && isRunning) || isPaused)
    }

    private var mobileWorkspace: some View {
        GeometryReader { geometry in
            let isAXLinearDial = dynamicTypeSize >= .accessibility3
            let usesCompactTimer = geometry.size.height > 10 && geometry.size.height < 430
            let isLandscapeNow = usesCompactTimer && geometry.size.width > geometry.size.height && !dynamicTypeSize.isAccessibilitySize
            let hasStackedBottomControls = presentation.primaryAction != nil && presentation.canAbandonOrFinish
            let measuredControlsHeight = hasStackedBottomControls ? mobileStackedControlsHeight : mobileSingleControlHeight
            let fallbackControlsHeight: CGFloat = isTaskFocused ? 0 : (hasStackedBottomControls ? 130 : 74)
            let effectiveControlsHeight: CGFloat = isTaskFocused
                ? 0
                : (measuredControlsHeight > 0 ? measuredControlsHeight : fallbackControlsHeight)
            let availableViewportHeight = max(0, geometry.size.height - effectiveControlsHeight)
            let hasCompletionBanner = !isImmersed && isBreak && !hasPendingCompletion && completion != nil
            let hasCycleSection = !isImmersed && cycle != nil
            let isSmallHeight = availableViewportHeight > 10 && availableViewportHeight < 520
            let isTightLayout = availableViewportHeight > 10 && (
                availableViewportHeight < 540
                || (hasCompletionBanner && availableViewportHeight < 620)
                || (hasCycleSection && availableViewportHeight < 600)
            )
            let stackSpacing: CGFloat = isImmersed
                ? (isSmallHeight ? AevoraSpacing.lg : AevoraSpacing.xl + 4)
                : (isTightLayout ? AevoraSpacing.sm : AevoraSpacing.md)
            let verticalPadding: CGFloat = isTightLayout ? AevoraSpacing.xs : (isSmallHeight ? AevoraSpacing.sm : AevoraSpacing.md)
            let availableWidth = max(200, geometry.size.width - 48)
            let referenceHeight = availableViewportHeight > 10 ? availableViewportHeight : geometry.size.height
            let rawDialTarget: CGFloat = {
                if isImmersed {
                    return min(308, max(204, referenceHeight * 0.56))
                }
                if isIntervalStarted {
                    if hasPendingCompletion {
                        return min(244, max(180, referenceHeight - 280))
                    }
                    if hasCompletionBanner && hasCycleSection {
                        return min(220, max(172, referenceHeight * 0.34))
                    }
                    if hasCompletionBanner {
                        let cardReserve: CGFloat = (!isRunning && !isPaused) ? 325 : 270
                        return min(248, max(180, referenceHeight - cardReserve))
                    }
                    if hasCycleSection {
                        return min(244, max(180, referenceHeight * 0.42))
                    }
                    return min(274, max(192, referenceHeight * 0.48))
                }
                let readyReserve: CGFloat = (showDurationPresets ? 210 : 160) + (hasCycleSection ? 96 : 0)
                return min(260, max(184, referenceHeight - readyReserve))
            }()
            let dialSize = max(172, min(rawDialTarget, availableWidth))
            let requiresVerticalScroll: Bool = {
                guard geometry.size.height > 10 else { return false }
                if isAXLinearDial {
                    return mobileContentHeight == 0 || mobileContentHeight > availableViewportHeight + 1
                }
                return mobileContentHeight > availableViewportHeight + 1
            }()

            let usesPadWorkspace = keepsInlinePreparation
                || (geometry.size.width >= 760 && geometry.size.height >= 500 && !dynamicTypeSize.isAccessibilitySize)

            Group {
                if usesPadWorkspace {
                    padWorkspace(size: geometry.size)
                } else if isLandscapeNow {
                    mobileLandscapeBody(geometry: geometry)
                } else {
                    ScrollViewReader { scrollProxy in
                        ScrollView {
                            VStack(spacing: stackSpacing) {
                                SharedSessionStatusView(reservedHeight: dynamicTypeSize.isAccessibilitySize ? 144 : 88)
                                if !usesCompactTimer { header }
                                if hasPendingCompletion {
                                    AevoraErrorBanner(
                                        message: String(localized: "La session est terminée, mais son enregistrement a échoué. Réessaie pour la conserver. Enregistre cette session avant d’en démarrer une autre.", bundle: Bundle.aevoraLocalized(for: locale), locale: locale),
                                        role: .attention
                                    )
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
                                    prominence: 1.15,
                                    compact: usesCompactTimer,
                                    liveTimer: liveTimer,
                                    breakMinutes: breakMinutes
                                )
                                .frame(
                                    width: isAXLinearDial || usesCompactTimer ? nil : dialSize,
                                    height: isAXLinearDial || usesCompactTimer ? nil : dialSize
                                )
                                .frame(maxWidth: isAXLinearDial ? .infinity : nil)

                                if showsMobileActiveMetaRow {
                                    activeMetaRow(includeExtendButton: true)
                                }
                                if !isImmersed, isBreak, !hasPendingCompletion, let completion {
                                    completionCard(completion, compactPadding: isTightLayout)
                                }
                                if !isIntervalStarted {
                                    if showDurationPresets {
                                        mobilePresetsGrid(availableWidth: geometry.size.width - (AevoraPlatformMetrics.contentHorizontalMargin * 2))
                                    }
                                    mobilePreparationSummaryCard
                                    if !onboardingGuideDismissed && showFocusTips && !usesCompactTimer && !dynamicTypeSize.isAccessibilitySize && !isTightLayout && !hasCycleSection && availableViewportHeight >= 565 {
                                        mobileOnboardingStrip
                                    }
                                }
                                if !isImmersed, let cycle {
                                    cycleProgress(cycle)
                                }
                            }
                            .padding(.horizontal, AevoraPlatformMetrics.contentHorizontalMargin)
                            .padding(.vertical, verticalPadding)
                            .frame(maxWidth: 460)
                            .onGeometryChange(for: CGFloat.self) { proxy in
                                proxy.size.height
                            } action: { newHeight in
                                if abs(mobileContentHeight - newHeight) > 0.5 {
                                    mobileContentHeight = newHeight
                                }
                            }
                            .frame(minHeight: requiresVerticalScroll ? 0 : availableViewportHeight, alignment: .center)
                            .frame(maxWidth: .infinity)
                            .id("focusTopAnchor")
                            .animation(stateAnimation, value: transitionToken)
                        }
                        .scrollDisabled(!requiresVerticalScroll)
                        .scrollBounceBehavior(.basedOnSize)
                        .scrollIndicators(requiresVerticalScroll ? .automatic : .hidden)
                        .clipped()
                        .scrollDismissesKeyboard(.interactively)
                        .safeAreaInset(edge: .bottom, spacing: 0) {
                            if !isTaskFocused {
                                controls(fullWidth: true)
                                    .padding(.horizontal, 24)
                                    .padding(.vertical, 12)
                                    .frame(maxWidth: 460)
                                    .frame(maxWidth: .infinity)
                                    .onGeometryChange(for: CGFloat.self) { proxy in
                                        proxy.size.height
                                    } action: { newHeight in
                                        guard newHeight > 0 else { return }
                                        if hasStackedBottomControls {
                                            if abs(mobileStackedControlsHeight - newHeight) > 0.5 {
                                                mobileStackedControlsHeight = newHeight
                                            }
                                        } else if abs(mobileSingleControlHeight - newHeight) > 0.5 {
                                            mobileSingleControlHeight = newHeight
                                        }
                                    }
                                    .background {
                                        if palette.reduceTransparency || palette.increasedContrast {
                                            palette.surfacePrimary
                                        } else {
                                            Rectangle().fill(.bar)
                                        }
                                    }
                                    .overlay(alignment: .top) {
                                        if palette.reduceTransparency || palette.increasedContrast {
                                            Rectangle()
                                                .fill(palette.borderSubtle)
                                                .frame(height: 0.75)
                                                .allowsHitTesting(false)
                                        }
                                    }
                                    .buttonBorderShape(.capsule)
                                    .animation(stateAnimation, value: transitionToken)
                            }
                        }
                        .onChange(of: requiresVerticalScroll) { _, needed in
                            if !needed {
                                scrollProxy.scrollTo("focusTopAnchor", anchor: .top)
                            }
                        }
                        .onChange(of: geometry.size.height) { _, _ in
                            if isTaskFocused { scrollProxy.scrollTo("focusTaskField", anchor: .bottom) }
                        }
                        .onChange(of: isTaskFocused) { _, focused in
                            if focused { scrollProxy.scrollTo("focusTaskField", anchor: .center) }
                        }
                    }
                }
            }
        }
    }

    /// One structural editor survives width and keyboard changes while its layout reflows.
    private func padWorkspace(size: CGSize) -> some View {
        let hasRemoteContext = CalendarCoordinator.shared.sharedFocus?.enabled == true
        let hasContext = (!isIntervalStarted && !showsMobilePreparation) || hasPendingCompletion || cycle != nil
            || (isBreak && completion != nil) || hasRemoteContext
        let isWide = size.width >= 760 && !dynamicTypeSize.isAccessibilitySize
        let isExpandedPad = size.width >= 960 && size.height >= 760 && !dynamicTypeSize.isAccessibilitySize
        let showsImmersedStage = isImmersed && !keepsInlinePreparation
        let showsContextPanel = hasContext && !showsImmersedStage
        let panelWidth: CGFloat = if isWide && showsContextPanel {
            isExpandedPad
                ? min(420, max(350, size.width * 0.37))
                : min(380, max(310, size.width * 0.38))
        } else {
            0
        }
        let horizontalOverhead: CGFloat = (isWide && showsContextPanel) ? 96 : 80
        let standardDialCap: CGFloat = isExpandedPad
            ? (showsContextPanel ? 420 : 450)
            : (isWide ? 390 : 360)
        let immersedDialCap: CGFloat = isExpandedPad ? 460 : 420
        let diameter: CGFloat = showsImmersedStage
            ? min(immersedDialCap, max(200, min(size.width - 120, size.height - 290)))
            : min(standardDialCap, max(172, min(size.width - panelWidth - horizontalOverhead, size.height - 230)))
        let dialProminence: Double = showsImmersedStage
            ? (isExpandedPad ? 1.7 : 1.55)
            : (isExpandedPad ? 1.5 : (isWide ? 1.4 : 1.3))
        let primaryColumnMaxWidth: CGFloat = showsImmersedStage ? (isExpandedPad ? 680 : 640) : (isExpandedPad ? 560 : 480)
        let layout = isWide && showsContextPanel
            ? AnyLayout(HStackLayout(alignment: .top, spacing: AevoraSpacing.xl))
            : AnyLayout(VStackLayout(spacing: AevoraSpacing.lg))
        let needsScroll = padContentHeight > size.height + 1
        return ScrollViewReader { proxy in
            ScrollView {
                layout {
                    VStack(spacing: showsImmersedStage ? 18 : AevoraSpacing.lg) {
                        if showsImmersedStage {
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
                                        .aevoraFloatingChrome(in: Capsule())
                                }
                                .buttonStyle(.plain)
                                #if os(iOS)
                                .hoverEffect(.highlight)
                                #endif
                            }
                            Spacer(minLength: 0)
                        }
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
                            prominence: dialProminence,
                            liveTimer: liveTimer,
                            breakMinutes: breakMinutes
                        )
                        .frame(width: dynamicTypeSize >= .accessibility3 ? nil : diameter,
                               height: dynamicTypeSize >= .accessibility3 ? nil : diameter)
                        if isIntervalStarted && !hasPendingCompletion {
                            activeMetaRow(includeExtendButton: false)
                        }
                        controls(fullWidth: !isWide, includeExtendButton: isIntervalStarted && !hasPendingCompletion && !isBreak)
                        if !showsContextPanel, let shared = CalendarCoordinator.shared.sharedFocus,
                           shared.enabled, shared.pending || shared.message != nil {
                            SharedFocusStatusView(controller: shared)
                        }
                        if showsImmersedStage {
                            Spacer(minLength: 0)
                            Text("Échap pour quitter l’immersion")
                                .font(.caption)
                                .foregroundStyle(palette.textTertiary)
                        } else {
                            padKeyboardHints
                        }
                    }
                    .frame(maxWidth: primaryColumnMaxWidth)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: showsImmersedStage ? max(0, size.height - 32) : nil)
                    .padding(.vertical, AevoraSpacing.sm)

                    if showsContextPanel {
                        VStack(alignment: .leading, spacing: AevoraSpacing.lg) {
                            SharedSessionStatusView()
                            if hasPendingCompletion {
                                AevoraErrorBanner(
                                    message: String(localized: "La session est terminée, mais son enregistrement a échoué. Réessaie pour la conserver. Enregistre cette session avant d’en démarrer une autre.", bundle: Bundle.aevoraLocalized(for: locale), locale: locale),
                                    role: .attention
                                )
                            } else if !isIntervalStarted {
                                AevoraSectionHeader(title: "Préparation")
                                preparationView(isDesktopPanel: false)
                                onboardingBannerCard
                            } else if isBreak, let completion {
                                completionCard(completion)
                            }
                            if let cycle { cycleProgress(cycle) }
                            sessionNotesCard
                        }
                        .padding(AevoraSpacing.lg)
                        .frame(width: isWide ? panelWidth : nil)
                        .frame(maxWidth: isWide ? nil : .infinity)
                        .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: AevoraRadius.compact))
                    }
                }
                .padding(.horizontal, AevoraSpacing.xl)
                .padding(.vertical, AevoraSpacing.md)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { padContentHeight = $0 }
                .frame(minHeight: isTaskFocused ? nil : max(0, size.height))
                .id("padFocusTop")
            }
            .scrollDisabled(!needsScroll && !isTaskFocused)
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: size) { _, _ in
                if isTaskFocused { proxy.scrollTo("focusTaskField", anchor: .center) }
            }
            .onChange(of: isTaskFocused) { _, focused in
                if focused { proxy.scrollTo("focusTaskField", anchor: .center) }
            }
            .onChange(of: needsScroll) { _, needed in
                if !needed && !isTaskFocused { proxy.scrollTo("padFocusTop", anchor: .top) }
            }
        }
    }

    @ViewBuilder
    private var padKeyboardHints: some View {
        if !hasPendingCompletion {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: AevoraSpacing.md) {
                    Label { Text(actionTitle) } icon: { Text(verbatim: "⌘↩") }
                    if presentation.canAbandonOrFinish {
                        Label { Text("Terminer") } icon: { Text(verbatim: "⌘R") }
                    } else if presentation.isFocusDurationAdjustable {
                        Label { Text("Durée") } icon: { Text(verbatim: "↑/↓") }
                    }
                }
                Label { Text(actionTitle) } icon: { Text(verbatim: "⌘↩") }
            }
            .font(.caption)
            .foregroundStyle(palette.textTertiary)
            .accessibilityElement(children: .combine)
        }
    }

    private func mobileLandscapeBody(geometry: GeometryProxy) -> some View {
        let trailingWidth = min(360, max(260, geometry.size.width * 0.43))
        let requiresLandscapeScroll = landscapeTrailingViewportHeight > 10
            && landscapeTrailingContentHeight > landscapeTrailingViewportHeight + 1
        return HStack(spacing: 0) {
            VStack(spacing: AevoraSpacing.sm) {
                Spacer(minLength: 4)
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
                    prominence: 1.0,
                    compact: true,
                    liveTimer: liveTimer,
                    breakMinutes: breakMinutes
                )
                if isIntervalStarted && !hasPendingCompletion {
                    LiveFocusProgressTrack(
                        liveTimer: liveTimer,
                        isRunning: isRunning,
                        breakMinutes: breakMinutes,
                        fallbackProgress: activeProgress,
                        role: semanticRole,
                        height: 6
                    )
                    .frame(maxWidth: 220)
                    if showsMobileActiveMetaRow {
                        activeMetaRow(includeExtendButton: false)
                    }
                }
                Spacer(minLength: 4)
            }
            .padding(.horizontal, AevoraSpacing.lg)
            .padding(.vertical, AevoraSpacing.sm)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Rectangle()
                .fill(palette.borderSubtle)
                .frame(width: 0.75)
                .allowsHitTesting(false)

            VStack(spacing: 0) {
                ScrollViewReader { landscapeScrollProxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                            SharedSessionStatusView(reservedHeight: dynamicTypeSize.isAccessibilitySize ? 160 : 96)
                            if hasPendingCompletion {
                                AevoraErrorBanner(
                                    message: String(localized: "La session est terminée, mais son enregistrement a échoué. Réessaie pour la conserver. Enregistre cette session avant d’en démarrer une autre.", bundle: Bundle.aevoraLocalized(for: locale), locale: locale),
                                    role: .attention
                                )
                            }
                            if !isIntervalStarted {
                                if showDurationPresets {
                                    mobilePresetsGrid(availableWidth: trailingWidth - (AevoraSpacing.md * 2))
                                }
                                mobilePreparationSummaryCard
                            } else if !isImmersed, isBreak, !hasPendingCompletion, let completion {
                                completionCard(completion, compactPadding: true)
                            }
                            if !isImmersed, let cycle {
                                cycleProgress(cycle)
                            }
                        }
                        .padding(.horizontal, AevoraSpacing.md)
                        .padding(.vertical, AevoraSpacing.sm)
                        .onGeometryChange(for: CGFloat.self) { proxy in
                            proxy.size.height
                        } action: { newHeight in
                            if abs(landscapeTrailingContentHeight - newHeight) > 0.5 {
                                landscapeTrailingContentHeight = newHeight
                            }
                        }
                        .id("focusLandscapeTopAnchor")
                    }
                    .onGeometryChange(for: CGFloat.self) { proxy in
                        max(0, proxy.size.height - proxy.safeAreaInsets.top - proxy.safeAreaInsets.bottom)
                    } action: { newHeight in
                        if abs(landscapeTrailingViewportHeight - newHeight) > 0.5 {
                            landscapeTrailingViewportHeight = newHeight
                        }
                    }
                    .scrollDisabled(!requiresLandscapeScroll)
                    .scrollBounceBehavior(.basedOnSize)
                    .scrollIndicators(requiresLandscapeScroll ? .automatic : .hidden)
                    .scrollDismissesKeyboard(.interactively)
                    .onChange(of: requiresLandscapeScroll) { _, needed in
                        if !needed {
                            landscapeScrollProxy.scrollTo("focusLandscapeTopAnchor", anchor: .top)
                        }
                    }
                }

                Rectangle()
                    .fill(palette.borderSubtle)
                    .frame(height: 0.75)
                    .allowsHitTesting(false)

                controls(fullWidth: true, includeExtendButton: isIntervalStarted && !hasPendingCompletion && !isBreak)
                    .padding(.horizontal, AevoraSpacing.md)
                    .padding(.vertical, AevoraSpacing.sm)
                    .background((palette.reduceTransparency || palette.increasedContrast) ? palette.surfacePrimary : palette.surfacePrimary.opacity(0.65))
            }
            .frame(width: trailingWidth)
            .background((palette.reduceTransparency || palette.increasedContrast) ? palette.surfaceSecondary : palette.surfaceSecondary.opacity(0.35))
        }
        .animation(stateAnimation, value: transitionToken)
    }

    @ViewBuilder
    private func mobilePresetsGrid(availableWidth: CGFloat) -> some View {
        let presets = DurationPresets.read(durationPresets)
        let usesSingleRow = !dynamicTypeSize.isAccessibilitySize && presets.count <= 4 && availableWidth >= 276
        let gridColumns = dynamicTypeSize.isAccessibilitySize
            ? [GridItem(.adaptive(minimum: 120), spacing: 8)]
            : [GridItem(.adaptive(minimum: 74), spacing: 8)]

        Group {
            if usesSingleRow {
                HStack(spacing: availableWidth >= 300 ? 8 : 6) {
                    ForEach(presets, id: \.self) { value in
                        mobilePresetPill(value)
                    }
                }
            } else {
                LazyVGrid(columns: gridColumns, spacing: 8) {
                    ForEach(presets, id: \.self) { value in
                        mobilePresetPill(value)
                    }
                }
            }
        }
        .animation(AevoraMotion.selectionTransition(reduceMotion: reduceMotion), value: focusMinutes)
    }

    private func mobilePresetPill(_ value: Int) -> some View {
        let isSelected = focusMinutes == value
        let isAX = dynamicTypeSize.isAccessibilitySize
        let label = Text("\(value) min")
            .font(.subheadline.weight(isSelected ? .semibold : .medium).monospacedDigit())
            .lineLimit(isAX ? nil : 1)
            .minimumScaleFactor(isAX ? 1.0 : 0.78)
            .fixedSize(horizontal: false, vertical: isAX)
            .foregroundStyle(isSelected ? palette.interactivePrimaryLabel : palette.textPrimary)
            .padding(.horizontal, isAX ? AevoraSpacing.sm : 6)
            .padding(.vertical, isAX ? AevoraSpacing.xs : 0)
            .frame(maxWidth: .infinity, minHeight: AevoraPlatformMetrics.minControlHeight)

        return Button {
            focusMinutes = value
            commandHapticTick += 1
        } label: {
            if isAX {
                label
                    .background(
                        isSelected ? palette.interactivePrimaryFill(for: .focus) : palette.surfacePrimary,
                        in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous)
                    )
                    .overlay {
                        if !isSelected {
                            RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous)
                                .strokeBorder(palette.border, lineWidth: 0.85)
                        }
                    }
            } else {
                label
                    .background(
                        isSelected ? palette.interactivePrimaryFill(for: .focus) : palette.surfacePrimary,
                        in: Capsule()
                    )
                    .overlay {
                        if !isSelected {
                            Capsule()
                                .strokeBorder(palette.border, lineWidth: 0.85)
                        }
                    }
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        #if os(iOS)
        .hoverEffect(.highlight)
        #endif
    }

    private var mobilePreparationSummaryCard: some View {
        let hasAttribution = selectedTask != nil || !trimmedDraftTitle.isEmpty
        let isAX = dynamicTypeSize.isAccessibilitySize
        let iconName = selectedTask != nil
            ? "checklist"
            : (!trimmedDraftTitle.isEmpty ? "text.cursor" : "slider.horizontal.3")

        return AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: isAX ? AevoraSpacing.sm : AevoraSpacing.sm) {
            HStack(spacing: AevoraSpacing.xs) {
                Button {
                    commandHapticTick += 1
                    showsMobilePreparation = true
                } label: {
                    HStack(spacing: AevoraSpacing.sm) {
                        if !isAX {
                            Image(systemName: iconName)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(palette.symbolColor(for: .focus))
                                .frame(width: 34, height: 34)
                                .background(palette.badgeFill(for: .focus), in: Circle())
                                .accessibilityHidden(true)
                        }

                        VStack(alignment: .leading, spacing: 3) {
                            Group {
                                if let selectedTask {
                                    Text(verbatim: selectedTask.title)
                                } else if !trimmedDraftTitle.isEmpty {
                                    Text(verbatim: trimmedDraftTitle)
                                } else {
                                    Text("Préparation")
                                }
                            }
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(palette.textPrimary)
                            .lineLimit(isAX ? nil : 2)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)

                            VStack(alignment: .leading, spacing: 2) {
                                if selectedTask != nil {
                                    let subtitleContent = Group {
                                        if let project = selectedProject {
                                            Text(verbatim: project.name)
                                                .foregroundStyle(palette.statusText(for: .focus))
                                        } else {
                                            Text("Tâche liée")
                                                .foregroundStyle(palette.statusText(for: .focus))
                                        }
                                    }
                                    if isAX {
                                        VStack(alignment: .leading, spacing: 2) {
                                            subtitleContent
                                            if let profile = activeMatchingProfile {
                                                Text(verbatim: profile.localizedName(locale: locale, storedData: storedProfiles))
                                            }
                                            Text("\(focusMinutes)/\(breakMinutes) min")
                                        }
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(palette.textSecondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                    } else {
                                        HStack(spacing: 4) {
                                            subtitleContent.lineLimit(1)
                                            Text(verbatim: "·")
                                            if let profile = activeMatchingProfile {
                                                Text(verbatim: profile.localizedName(locale: locale, storedData: storedProfiles)).lineLimit(1)
                                                Text(verbatim: "·")
                                            }
                                            Text("\(focusMinutes)/\(breakMinutes) min")
                                        }
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(palette.textSecondary)
                                        .lineLimit(1)
                                    }
                                } else if !trimmedDraftTitle.isEmpty {
                                    if isAX {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("Titre libre")
                                                .foregroundStyle(palette.statusText(for: .focus))
                                            if let profile = activeMatchingProfile {
                                                Text(verbatim: profile.localizedName(locale: locale, storedData: storedProfiles))
                                            }
                                            Text("\(focusMinutes)/\(breakMinutes) min")
                                        }
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(palette.textSecondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                    } else {
                                        HStack(spacing: 4) {
                                            Text("Titre libre")
                                                .foregroundStyle(palette.statusText(for: .focus))
                                            Text(verbatim: "·")
                                            if let profile = activeMatchingProfile {
                                                Text(verbatim: profile.localizedName(locale: locale, storedData: storedProfiles)).lineLimit(1)
                                                Text(verbatim: "·")
                                            }
                                            Text("\(focusMinutes)/\(breakMinutes) min")
                                        }
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(palette.textSecondary)
                                        .lineLimit(1)
                                    }
                                } else if let profile = activeMatchingProfile {
                                    if isAX {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("Profil actif")
                                                .foregroundStyle(palette.statusText(for: .focus))
                                            Text(verbatim: profile.localizedName(locale: locale, storedData: storedProfiles))
                                            Text("\(focusMinutes)/\(breakMinutes) min")
                                        }
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(palette.textSecondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                    } else {
                                        HStack(spacing: 4) {
                                            Text("Profil actif")
                                                .foregroundStyle(palette.statusText(for: .focus))
                                            Text(verbatim: "·")
                                            Text(verbatim: profile.localizedName(locale: locale, storedData: storedProfiles)).lineLimit(1)
                                            Text(verbatim: "·")
                                            Text("\(focusMinutes)/\(breakMinutes) min")
                                        }
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(palette.textSecondary)
                                        .lineLimit(1)
                                    }
                                } else {
                                    Text("\(focusMinutes) min de concentration · \(breakMinutes) min de pause")
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(palette.textSecondary)
                                        .lineLimit(isAX ? nil : 1)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        if !hasAttribution {
                            Image(systemName: "chevron.right")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(palette.textTertiary)
                                .accessibilityHidden(true)
                        }
                    }
                    .frame(minHeight: AevoraPlatformMetrics.minControlHeight)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint("Préparation")

                if hasAttribution {
                    Button {
                        commandHapticTick += 1
                        clearDraftAndSelection()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.body)
                            .foregroundStyle(palette.textTertiary)
                            .frame(minWidth: AevoraPlatformMetrics.minimumHitTarget, minHeight: AevoraPlatformMetrics.minimumHitTarget)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Effacer le brouillon")
                }
            }
        }
    }

    private var mobileOnboardingStrip: some View {
        HStack(spacing: AevoraSpacing.xs) {
            Button {
                commandHapticTick += 1
                showOnboardingGuide = true
            } label: {
                HStack(spacing: AevoraSpacing.xs) {
                    Image(systemName: "sparkles")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.symbolColor(for: .focus))
                        .accessibilityHidden(true)
                    Text("Bien démarrer · Guide rapide")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(palette.textPrimary)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Text("Ouvrir")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.statusText(for: .focus))
                }
                .padding(.leading, AevoraSpacing.sm)
                .frame(maxWidth: .infinity, minHeight: AevoraPlatformMetrics.minControlHeight)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                commandHapticTick += 1
                onboardingGuideDismissed = true
            } label: {
                Image(systemName: "xmark")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.textTertiary)
                    .frame(width: AevoraPlatformMetrics.minimumHitTarget, height: AevoraPlatformMetrics.minimumHitTarget)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Ignorer le guide")
        }
        .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous)
                .strokeBorder(palette.borderSubtle, lineWidth: 0.75)
        }
    }
    #endif

    @ViewBuilder
    private var onboardingBannerCard: some View {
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

    #if os(macOS)
    private var macWorkspace: some View {
        GeometryReader { geometry in
            let composition = AevoraMacFocusLayout(
                width: geometry.size.width,
                height: geometry.size.height,
                accessibility: dynamicTypeSize.isAccessibilitySize,
                immersed: isImmersed
            )
            let hasSidePanel = composition.hasSidePanel && (
                !isIntervalStarted
                || geometry.size.width >= 880
                || cycle != nil
                || (isBreak && !hasPendingCompletion && completion != nil)
                || (CalendarCoordinator.shared.sharedFocus?.enabled == true)
            )
            let diameter: CGFloat = isImmersed
                ? min(composition.dialDiameter, max(220, geometry.size.height - 320))
                : (isIntervalStarted ? min(composition.dialDiameter, max(220, geometry.size.height - 245)) : composition.dialDiameter)
            let sidePanelWidth: CGFloat = geometry.size.width >= 1040 ? 324 : (geometry.size.width >= 820 ? 304 : 284)
            let pinsControls = geometry.size.width < 680 || geometry.size.height < 500 || dynamicTypeSize.isAccessibilitySize
            let showsInlineExtend = !pinsControls && isIntervalStarted && !hasPendingCompletion && !isBreak
            let showsActiveMetaRow = (isIntervalStarted && !hasPendingCompletion)
                && (pinsControls && !isBreak || (!isImmersed && ((deadline != nil && isRunning) || isPaused)))
            let hasContextContent = hasSidePanel
                || !isIntervalStarted
                || (isBreak && !hasPendingCompletion && completion != nil)
                || cycle != nil
                || (CalendarCoordinator.shared.sharedFocus?.enabled == true)
                || (isIntervalStarted && !hasPendingCompletion)
            // AnyLayout preserves the preparation field's structural identity and focus during resizing.
            let layout = hasSidePanel
                ? AnyLayout(HStackLayout(alignment: .top, spacing: 0))
                : AnyLayout(VStackLayout(spacing: AevoraSpacing.lg))

            ScrollViewReader { proxy in
            ScrollView {
                layout {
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
                                        .aevoraFloatingChrome(in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        Spacer(minLength: 0)
                        header
                        if isIntervalStarted, !hasPendingCompletion {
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
                            prominence: isImmersed ? 1.75 : 1.6,
                            liveTimer: liveTimer,
                            breakMinutes: breakMinutes
                        )
                        .frame(
                            width: dynamicTypeSize >= .accessibility3 ? nil : diameter,
                            height: dynamicTypeSize >= .accessibility3 ? nil : diameter
                        )
                        .frame(maxWidth: dynamicTypeSize >= .accessibility3 ? (hasSidePanel ? .infinity : 520) : nil)
                        if showsActiveMetaRow { activeMetaRow(includeExtendButton: pinsControls) }
                        if !pinsControls {
                            controls(fullWidth: false, includeExtendButton: showsInlineExtend)
                        }
                        if (isImmersed || !hasContextContent), let shared = CalendarCoordinator.shared.sharedFocus,
                           shared.enabled, shared.pending || shared.message != nil {
                            SharedFocusStatusView(controller: shared)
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
                    .frame(minHeight: (hasSidePanel || isImmersed) ? max(0, geometry.size.height) : 0)

                    if !isImmersed && hasContextContent {
                        VStack(alignment: .leading, spacing: AevoraSpacing.md) {
                            if !isIntervalStarted {
                                preparationView(isDesktopPanel: hasSidePanel)
                                if hasSidePanel {
                                    onboardingBannerCard
                                }
                            } else {
                                if hasSidePanel {
                                    activeContextHeader
                                    lockedAttributionCard
                                    cycleRhythmCard
                                }
                                if isBreak, !hasPendingCompletion, let completion {
                                    completionCard(completion)
                                }
                                if let cycle { cycleProgress(cycle) }
                            }
                            SharedSessionStatusView()
                            if hasSidePanel {
                                Spacer(minLength: AevoraSpacing.xs)
                                keyboardShortcutHint
                            }
                        }
                        .padding(hasSidePanel ? 18 : 0)
                        .padding(.horizontal, hasSidePanel ? 0 : AevoraSpacing.lg)
                        .padding(.bottom, hasSidePanel ? 0 : AevoraSpacing.lg)
                        .frame(maxWidth: hasSidePanel ? sidePanelWidth : (dynamicTypeSize.isAccessibilitySize ? 520 : 460), alignment: .topLeading)
                        .frame(
                            minHeight: hasSidePanel ? max(0, geometry.size.height) : 0,
                            alignment: .topLeading
                        )
                        .background(hasSidePanel ? palette.surfacePrimary : Color.clear)
                        .overlay(alignment: .leading) {
                            if hasSidePanel {
                                Rectangle()
                                    .fill(palette.border)
                                    .frame(width: 0.75)
                                    .allowsHitTesting(false)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .animation(stateAnimation, value: transitionToken)
            }
            .onChange(of: isIntervalStarted) { _, started in
                if started { proxy.scrollTo("macActiveNotes", anchor: .top) }
            }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if pinsControls {
                    controls(fullWidth: true)
                        .padding(.horizontal, AevoraSpacing.xl)
                        .padding(.vertical, AevoraSpacing.sm)
                        .frame(maxWidth: .infinity)
                        .background {
                            if palette.reduceTransparency || palette.increasedContrast {
                                palette.surfacePrimary
                            } else {
                                Rectangle().fill(.bar)
                            }
                        }
                        .overlay(alignment: .top) {
                            if palette.reduceTransparency || palette.increasedContrast {
                                Rectangle()
                                    .fill(palette.borderSubtle)
                                    .frame(height: 0.75)
                                    .allowsHitTesting(false)
                            }
                        }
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
                .accessibilityValue(
                    FocusPresentation.accessibleRemainingDescription(
                        seconds: displayedSeconds,
                        isRunning: isRunning,
                        locale: locale
                    )
                )
            if presentation.isFocusDurationAdjustable {
                Stepper("Durée : \(focusMinutes) min", value: $focusMinutes, in: AevoraDialScale.minMinutes...AevoraDialScale.maxMinutes)
            }
        }
    }

    @ViewBuilder
    private func activeMetaRow(includeExtendButton: Bool) -> some View {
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
            .font(.title2.weight(.semibold))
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

    private var sessionNotesCard: some View {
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

    private var preparation: some View {
        preparationView(isDesktopPanel: false)
    }

    private func preparationView(isDesktopPanel: Bool, includesDurationPresets: Bool = true) -> some View {
        let presets = DurationPresets.read(durationPresets)
        return VStack(alignment: .leading, spacing: isDesktopPanel ? 14 : AevoraSpacing.lg) {
            if WorkspaceStore.supported(in: modelContext) {
                ActivitySuggestionsView(title: $taskName, onChoose: { selectedTaskID = "" })
            }

            if isDesktopPanel {
                HStack {
                    AevoraSectionHeader(title: "Préparation")
                    Spacer(minLength: AevoraSpacing.xs)
                    Text("\(focusMinutes) min")
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(palette.statusText(for: .focus))
                }
            }

            if showDurationPresets && includesDurationPresets {
                if isDesktopPanel && !dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Durée (1–180 min)")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(palette.textSecondary)
                            Spacer(minLength: AevoraSpacing.xs)
                            Text("Pivot 60 min")
                                .font(.caption2)
                                .foregroundStyle(palette.textTertiary)
                        }
                        if presets.count <= 5 {
                            HStack(spacing: 5) {
                                ForEach(presets, id: \.self) { value in
                                    desktopPresetTile(value)
                                }
                            }
                        } else {
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 5), spacing: 5) {
                                ForEach(presets, id: \.self) { value in
                                    desktopPresetTile(value)
                                }
                            }
                        }
                    }
                    .animation(AevoraMotion.selectionTransition(reduceMotion: reduceMotion), value: focusMinutes)
                } else {
                    let chipMinWidth: CGFloat = dynamicTypeSize.isAccessibilitySize ? 110 : 72
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: chipMinWidth))], spacing: AevoraSpacing.xs) {
                        ForEach(presets, id: \.self) { value in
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
            }

            if isDesktopPanel {
                Rectangle()
                    .fill(palette.border)
                    .frame(height: 0.75)
            }

            if isDesktopPanel && !dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Profil actif")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(palette.textSecondary)
                        Spacer(minLength: AevoraSpacing.xs)
                        Text("\(breakMinutes) min")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(palette.textTertiary)
                        Button("Gérer") { showProfiles = true }
                            .buttonStyle(.plain)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(palette.statusText(for: .focus))
                    }

                    VStack(spacing: 5) {
                        ForEach(profiles.prefix(4)) { profile in
                            let isSelected = activeMatchingProfile?.id == profile.id
                            let isPreferred = profile.id == preferredProfileID
                            Button {
                                onSelectProfile(profile)
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: isPreferred ? "star.fill" : "slider.horizontal.3")
                                        .font(.caption2)
                                        .foregroundStyle(isPreferred ? palette.symbolColor(for: .attention) : (isSelected ? palette.statusText(for: .focus) : palette.textTertiary))
                                        .frame(width: 14)
                                    Text(profile.name)
                                        .font(.caption.weight(isSelected ? .semibold : .regular))
                                        .foregroundStyle(palette.textPrimary)
                                        .lineLimit(1)
                                    Spacer(minLength: 4)
                                    Text("\(profile.focusMinutes)/\(profile.breakMinutes) min")
                                        .font(.caption2.monospacedDigit())
                                        .foregroundStyle(isSelected ? palette.statusText(for: .focus) : palette.textSecondary)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(
                                    isSelected ? palette.selectionFill : palette.surfaceSecondary,
                                    in: RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                                )
                                .overlay {
                                    if isSelected {
                                        RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                                            .strokeBorder(palette.selectionBorder, lineWidth: 0.9)
                                    }
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(isSelected ? .isSelected : [])
                        }
                    }

                    if profiles.count > 4 {
                        Menu {
                            ForEach(profiles) { profile in
                                Button("\(profile.id == preferredProfileID ? "★ " : "")\(profile.name) · \(profile.focusMinutes)/\(profile.breakMinutes) min") {
                                    onSelectProfile(profile)
                                }
                            }
                            Divider()
                            Button("Gérer les profils") { showProfiles = true }
                        } label: {
                            Label("Profils et pause", systemImage: "ellipsis.circle")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(palette.statusText(for: .focus))
                        }
                        .buttonStyle(.plain)
                    }
                }

                Rectangle()
                    .fill(palette.border)
                    .frame(height: 0.75)
            }

            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                let isAXMobileSheet = !isDesktopPanel && dynamicTypeSize.isAccessibilitySize
                let headerTools = HStack(spacing: AevoraSpacing.xs) {
                    if isDesktopPanel && !selectedTaskID.isEmpty {
                        Button("Détacher") { selectedTaskID = "" }
                            .buttonStyle(.plain)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(palette.textSecondary)
                    }
                    if showFocusTips {
                        Button {
                            showFocusGuidance = true
                        } label: {
                            Image(systemName: "info.circle")
                                .foregroundStyle(palette.textSecondary)
                                .frame(minWidth: isDesktopPanel ? 26 : AevoraPlatformMetrics.minimumHitTarget,
                                       minHeight: isDesktopPanel ? 26 : AevoraPlatformMetrics.minimumHitTarget)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Bien démarrer")
                        .popover(isPresented: $showFocusGuidance) {
                            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                                Text("Choisis une durée, nomme ta tâche et accorde-lui toute ton attention.")
                                    .font(.body)
                                    .foregroundStyle(palette.textPrimary)
                                    .fixedSize(horizontal: false, vertical: true)
                                Button("Ouvrir le guide complet") {
                                    showFocusGuidance = false
                                    showOnboardingGuide = true
                                }
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(palette.statusText(for: .focus))
                                .buttonStyle(.plain)
                            }
                            .padding(AevoraSpacing.xl)
                            .frame(idealWidth: 280, maxWidth: 320)
                            .presentationCompactAdaptation(.popover)
                        }
                    }
                    Menu {
                        Button("Choisir dans ma file", systemImage: "checklist") {
                            showsMobilePreparation = false
                            onOpenTasks()
                        }
                        if !selectedTaskID.isEmpty {
                            Button("Détacher de la file") { selectedTaskID = "" }
                        }
                        if !taskName.isEmpty || !selectedTaskID.isEmpty {
                            Button("Effacer le brouillon", role: .destructive) { clearDraftAndSelection() }
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .foregroundStyle(palette.textSecondary)
                            .frame(minWidth: isDesktopPanel ? 26 : AevoraPlatformMetrics.minimumHitTarget,
                                   minHeight: isDesktopPanel ? 26 : AevoraPlatformMetrics.minimumHitTarget)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Toutes les tâches")
                }

                if isAXMobileSheet {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Tâche")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(palette.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                        headerTools
                    }
                } else {
                    HStack(spacing: AevoraSpacing.xs) {
                        if isDesktopPanel {
                            Text("Tâche liée & file")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(palette.textSecondary)
                        } else {
                            Label("Tâche", systemImage: "pencil.line")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(palette.textPrimary)
                        }
                        Spacer(minLength: AevoraSpacing.xs)
                        headerTools
                    }
                }

                HStack(spacing: 6) {
                    if isDesktopPanel {
                        Image(systemName: "magnifyingglass")
                            .font(.caption)
                            .foregroundStyle(palette.textTertiary)
                            .accessibilityHidden(true)
                    }
                    TextField("Sur quoi souhaites-tu avancer ?", text: $taskName, axis: .vertical)
                        .font(isDesktopPanel ? .subheadline : .body)
                        .foregroundStyle(palette.textPrimary)
                        .accessibilityLabel("Tâche")
                        .focused($isTaskFocused)
                        .submitLabel(.done)
                        .onSubmit { isTaskFocused = false }
                        .textFieldStyle(.plain)
                        .id("focusTaskField")
                    if !taskName.isEmpty {
                        Button {
                            clearDraftAndSelection()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.caption)
                                .foregroundStyle(palette.textTertiary)
                        }
                        .buttonStyle(.plain)
                        .frame(
                            minWidth: isDesktopPanel ? nil : AevoraPlatformMetrics.minimumHitTarget,
                            minHeight: isDesktopPanel ? nil : AevoraPlatformMetrics.minimumHitTarget
                        )
                        .contentShape(Rectangle())
                        .accessibilityLabel("Effacer le brouillon")
                    }
                }
                .padding(isDesktopPanel ? 9 : 0)
                .padding(.bottom, isDesktopPanel ? 0 : AevoraSpacing.xs)
                .background(
                    isDesktopPanel ? palette.surfaceSecondary : Color.clear,
                    in: RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                )
                .overlay {
                    if isDesktopPanel {
                        RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                            .strokeBorder(isTaskFocused ? palette.focusRing : palette.borderSubtle, lineWidth: isTaskFocused ? 1.1 : 0.6)
                    }
                }

                if let taskTitleValidationError {
                    AevoraErrorBanner(message: taskTitleValidationError)
                }

                if isDesktopPanel && !dynamicTypeSize.isAccessibilitySize {
                    if !filteredDesktopTasks.isEmpty {
                        VStack(spacing: 4) {
                            ForEach(filteredDesktopTasks) { task in
                                let isSelected = selectedTask?.id == task.id
                                let project = projects.first(where: { $0.id == task.projectID })
                                Button {
                                    selectTask(task)
                                } label: {
                                    HStack(spacing: 8) {
                                        Image(systemName: isSelected ? "record.circle.fill" : "circle")
                                            .font(.caption)
                                            .foregroundStyle(isSelected ? palette.symbolColor(for: .focus) : palette.textTertiary)
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(task.title)
                                                .font(.caption.weight(isSelected ? .semibold : .regular))
                                                .foregroundStyle(palette.textPrimary)
                                                .lineLimit(1)
                                            Group {
                                                if let project {
                                                    Text(verbatim: project.name)
                                                } else {
                                                    Text("Sans projet")
                                                }
                                            }
                                            .font(.caption2)
                                            .foregroundStyle(isSelected ? palette.statusText(for: .focus) : palette.textTertiary)
                                            .lineLimit(1)
                                        }
                                        Spacer(minLength: 4)
                                        if task.estimatedSessions > 0 {
                                            Text(verbatim: "\(task.estimatedSessions)")
                                                .font(.caption2.monospacedDigit())
                                                .foregroundStyle(palette.textSecondary)
                                        }
                                    }
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 7)
                                    .background(
                                        isSelected ? palette.selectionFill : Color.clear,
                                        in: RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                                    )
                                    .overlay {
                                        if isSelected {
                                            RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                                                .strokeBorder(palette.selectionBorder, lineWidth: 0.9)
                                        }
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityAddTraits(isSelected ? .isSelected : [])
                            }
                        }
                    } else if !trimmedDraftTitle.isEmpty && selectedTask == nil {
                        Label("Titre libre", systemImage: "text.cursor")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(palette.textSecondary)
                    }
                }

                RecentTasksView(taskName: $taskName)

                if !isDesktopPanel || dynamicTypeSize.isAccessibilitySize {
                    Divider()
                        .overlay(palette.separator)
                    Menu {
                        if let preferred = profiles.first(where: { $0.id == preferredProfileID }) {
                            Button("Appliquer \(preferred.localizedName(locale: locale, storedData: storedProfiles))") { onSelectProfile(preferred) }
                        }
                        ForEach(profiles) { profile in
                            Button("\(profile.id == preferredProfileID ? "★ " : "")\(profile.localizedName(locale: locale, storedData: storedProfiles)) · \(profile.focusMinutes)/\(profile.breakMinutes) min") {
                                onSelectProfile(profile)
                            }
                        }
                        Divider()
                        Button("Gérer les profils") { showProfiles = true }
                    } label: {
                        Group {
                            if dynamicTypeSize.isAccessibilitySize {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Profils et pause")
                                        .fontWeight(.medium)
                                        .foregroundStyle(palette.textPrimary)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Text("\(breakMinutes) min")
                                        .foregroundStyle(palette.textSecondary)
                                }
                            } else {
                                HStack(spacing: AevoraSpacing.sm) {
                                    Image(systemName: "slider.horizontal.3")
                                        .foregroundStyle(palette.textSecondary)
                                    Text("Profils et pause")
                                        .fontWeight(.medium)
                                        .foregroundStyle(palette.textPrimary)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.82)
                                    Spacer(minLength: AevoraSpacing.xxs)
                                    Text("\(breakMinutes) min")
                                        .foregroundStyle(palette.textSecondary)
                                        .lineLimit(1)
                                    Image(systemName: "chevron.up.chevron.down")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(palette.textTertiary)
                                }
                            }
                        }
                        .font(.subheadline)
                        .padding(.vertical, AevoraSpacing.xs)
                        .frame(maxWidth: .infinity, minHeight: AevoraPlatformMetrics.minimumHitTarget, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(isDesktopPanel ? 0 : (dynamicTypeSize.isAccessibilitySize ? AevoraSpacing.sm : AevoraPlatformMetrics.cardPadding))
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                isDesktopPanel ? Color.clear : palette.surfacePrimary,
                in: RoundedRectangle(cornerRadius: AevoraRadius.prominentCard, style: .continuous)
            )
            .overlay {
                if !isDesktopPanel {
                    RoundedRectangle(cornerRadius: AevoraRadius.prominentCard, style: .continuous)
                        .strokeBorder(
                            palette.increasedContrast ? palette.border : palette.borderSubtle,
                            lineWidth: palette.increasedContrast ? 1.25 : 0.85
                        )
                        .allowsHitTesting(false)
                }
            }
        }
    }

    private func desktopPresetTile(_ value: Int) -> some View {
        let isSelected = focusMinutes == value
        return Button {
            focusMinutes = value
        } label: {
            Text("\(value) min")
                .font(.caption2.weight(isSelected ? .semibold : .medium).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .foregroundStyle(isSelected ? palette.interactivePrimaryLabel : palette.textPrimary)
                .padding(.horizontal, 3)
                .frame(maxWidth: .infinity, minHeight: 32)
                .background(
                    isSelected ? palette.interactivePrimaryFill(for: .focus) : palette.surfaceSecondary,
                    in: RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                )
                .overlay {
                    if !isSelected {
                        RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                            .strokeBorder(palette.borderSubtle, lineWidth: 0.6)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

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

    @ViewBuilder
    private func controls(fullWidth: Bool, includeExtendButton: Bool = false) -> some View {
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
            #if os(iOS)
            .hoverEffect(.highlight)
            #endif
        } else {
            Text(presentation.detailedStatusKey)
                .foregroundStyle(palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func shortenControlButton(minHeight: CGFloat) -> some View {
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

    private func completionCard(_ completed: CompletedFocusInterval, compactPadding: Bool = false) -> some View {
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
        compactStatusDescription(locale: .current)
    }

    func compactStatusDescription(locale: Locale = .current) -> String {
        let bundle = Bundle.aevoraLocalized(for: locale)
        switch phase {
        case .pendingCompletionSave: return String(localized: "Enregistrement à réessayer", bundle: bundle, locale: locale)
        case .focusing, .takingBreak, .awaitingFinalization: return String(localized: "En cours", bundle: bundle, locale: locale)
        case .breakReady: return String(localized: "Pause prête", bundle: bundle, locale: locale)
        case .ready: return String(localized: "Prêt à démarrer", bundle: bundle, locale: locale)
        case .focusPaused, .breakPaused: return String(localized: "En pause", bundle: bundle, locale: locale)
        }
    }
}

private struct LiveFocusProgressTrack: View {
    let liveTimer: TimerSessionModel?
    let isRunning: Bool
    let breakMinutes: Int
    let fallbackProgress: Double
    let role: AevoraSemanticRole
    var height: CGFloat = 6
    @State private var isVisible = true

    var body: some View {
        Group {
            if let liveTimer, isRunning, isVisible {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    AevoraProgressTrack(
                        progress: liveTimer.intervalProgress(breakMinutes: breakMinutes, now: context.date),
                        role: role,
                        height: height
                    )
                }
            } else {
                AevoraProgressTrack(
                    progress: fallbackProgress,
                    role: role,
                    height: height
                )
            }
        }
        .onAppear { isVisible = true }
        .onDisappear { isVisible = false }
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

private struct FocusPreparationNotesField: View {
    @AppStorage("focusPreparationNote.v1") private var note = ""
    var body: some View {
        TextField("Note de la session", text: $note, axis: .vertical)
            .lineLimit(3...5)
            .textFieldStyle(.roundedBorder)
            .accessibilityIdentifier("focus.notes")
    }
}
