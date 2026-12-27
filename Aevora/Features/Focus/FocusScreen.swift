import SwiftUI
import SwiftData

import SwiftUI
import SwiftData

struct FocusScreen: View {
    @Environment(\.modelContext) var modelContext
    @Environment(\.aevoraPalette) var palette
    @Environment(\.dynamicTypeSize) var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @Environment(\.locale) var locale
    @Environment(\.openWindow) private var openWindow
    #if os(macOS)
    @Environment(\.openSettings) private var openSettings
    @State var showsMacPreparation = false
    #endif
    #if os(iOS)
    @Environment(\.supportsMultipleWindows) private var supportsMultipleWindows
    #endif
    @AppStorage("showFocusTips") var showFocusTips = true
    @AppStorage("onboardingGuideDismissed.v1") var onboardingGuideDismissed = false
    @AppStorage("showDurationPresets") var showDurationPresets = true
    @AppStorage("immersionAutomatically") private var immersionAutomatically = true
    @AppStorage("focusProfiles.v1") var storedProfiles = Data()
    @AppStorage("breakMinutes") var breakMinutes = 5
    @AppStorage("preferredFocusProfileID.v1") var preferredProfileID = ""
    @AppStorage("focusDurationPresets.v1") var durationPresets = DurationPresets.defaultValue
    @AppStorage("selectedFocusTaskID") var selectedTaskID = ""
    @AppStorage("interactionHapticsEnabled.v1") private var interactionHapticsEnabled = true
    @Query(sort: \FocusTask.position) private var tasks: [FocusTask]
    @Query(sort: \FocusProject.name) var projects: [FocusProject]
    @State var showProfiles = false
    @State var showsSessionContext = false
    @State var showFocusGuidance = false
    @State var showOnboardingGuide = false
    @State var showsMobilePreparation = false
    @State var immersionOverride: Bool?
    @State var commandHapticTick = 0
    #if !os(macOS)
    @State var keepsInlinePreparation = false
    @State var padContentHeight: CGFloat = 0
    @State var mobileSingleControlHeight: CGFloat = 0
    @State var mobileStackedControlsHeight: CGFloat = 0
    @State var mobileContentHeight: CGFloat = 0
    @State var landscapeTrailingViewportHeight: CGFloat = 0
    @State var landscapeTrailingContentHeight: CGFloat = 0
    #endif
    @FocusState var isTaskFocused: Bool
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

    var displayedSeconds: Int { presentation.displayedSeconds }
    var isIntervalStarted: Bool { presentation.isActiveInterval }
    var isRunning: Bool { presentation.isRunning }
    var isBreak: Bool { presentation.isBreak }
    var isPaused: Bool { presentation.isPaused }
    var sessionContextID: UUID? { isBreak ? liveTimer?.lastCompletion?.id : liveTimer?.sessionID }
    var hasPendingCompletion: Bool { presentation.isPendingCompletionSave }
    var sharedStartBlocked: Bool {
        guard !isIntervalStarted,
              let shared = CalendarCoordinator.shared.sharedFocus,
              shared.enabled else { return false }
        return !shared.canStartFocus
    }
    var activeProgress: Double { presentation.progress }
    var isImmersed: Bool {
        isIntervalStarted && !hasPendingCompletion && (immersionOverride ?? immersionAutomatically)
    }
    var stateAnimation: Animation? { AevoraMotion.stateTransition(reduceMotion: reduceMotion) }
    var transitionToken: String {
        "\(presentation.phase)-\(isImmersed)"
    }
    var semanticRole: AevoraSemanticRole { presentation.semanticRole }
    var taskTitleValidationError: String? {
        guard case .failure(let issue) = TitleValidation.validateOptional(taskName) else {
            return nil
        }
        return issue.localizedDescription
    }
    var actionTitle: LocalizedStringKey {
        presentation.primaryAction?.titleKey ?? (isBreak ? "Pause" : "Suspendre")
    }
    var trimmedDraftTitle: String { TitleValidation.normalize(taskName) }
    private var openTasks: [FocusTask] { tasks.filter { $0.completedAt == nil } }
    var selectedTask: FocusTask? {
        guard let id = UUID(uuidString: selectedTaskID) else { return nil }
        return openTasks.first(where: { $0.id == id })
    }
    var selectedProject: FocusProject? {
        guard let projectID = selectedTask?.projectID else { return nil }
        return projects.first(where: { $0.id == projectID })
    }
    var profiles: [FocusProfile] { FocusProfile.read(storedProfiles) }
    @ViewBuilder
    var sharedFocusAttention: some View {
        if let shared = CalendarCoordinator.shared.sharedFocus,
           shared.enabled,
           shared.blockingMessage != nil || shared.message != nil || shared.pending
            || !shared.available || shared.checkedAt == nil {
            SharedFocusStatusView(controller: shared)
        }
    }
    var activeMatchingProfile: FocusProfile? {
        profiles.first(where: { $0.focusMinutes == focusMinutes && $0.breakMinutes == breakMinutes })
    }
    var filteredDesktopTasks: [FocusTask] {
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

    func selectTask(_ task: FocusTask) {
        if let onSelectTask {
            onSelectTask(task)
        } else {
            selectedTaskID = task.id.uuidString
            taskName = task.title
        }
    }

    /// Starting with no title takes the next planned block, as the screen announces it.
    func performPrimaryAction() {
        if !isIntervalStarted, !isBreak, trimmedDraftTitle.isEmpty,
           let next = PlanStore.shared.blocks(on: .now, calendar: .current).first(where: { $0.end > .now }) {
            if let task = openTasks.first(where: { $0.title == next.title }) {
                selectTask(task)
            } else {
                taskName = next.title
            }
        }
        onStartPause()
    }

    func clearDraftAndSelection() {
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
                (palette.isDark ? Color.black : Color.white)
                    .ignoresSafeArea()
            }
            .safeAreaInset(edge: .bottom) {
                if !hasPendingCompletion {
                    SessionReviewBar(runningID: isIntervalStarted && !isBreak ? liveTimer?.sessionID : nil,
                                     completion: liveTimer?.lastCompletion)
                }
            }
            #if os(iOS)
            .sensoryFeedback(.impact(flexibility: .soft), trigger: commandHapticTick) { _, _ in
                interactionHapticsEnabled
            }
            #endif
            .navigationTitle(isImmersed ? Text(verbatim: "") : isBreak ? Text("Pause") : isIntervalStarted ? Text("Concentration") : Text(verbatim: ""))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(isImmersed ? .hidden : .automatic, for: .tabBar)
            .toolbarColorScheme(isImmersed ? .dark : nil, for: .navigationBar)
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
                ToolbarItem(placement: .automatic) {
                    Menu {
                        Button("Notes et activité", systemImage: "note.text") { showsSessionContext = true }
                        if !isImmersed {
                            Button("Guide d’accueil", systemImage: "questionmark.circle") {
                                showOnboardingGuide = true
                            }
                        }
                    } label: {
                        Label("Plus d’options", systemImage: "ellipsis")
                            .labelStyle(.iconOnly)
                    }
                    .help("Plus d’options")
                    .accessibilityLabel("Plus d’options")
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
            .preference(key: FocusImmersionKey.self, value: isImmersed)
            .onChange(of: isIntervalStarted) { _, started in
                if !started { immersionOverride = nil }
            }
        }
    }
}
