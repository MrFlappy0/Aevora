import SwiftUI
import SwiftData

struct FocusScreen: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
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
    let remainingSeconds: Int
    let isIntervalStarted: Bool
    let isRunning: Bool
    let isBreak: Bool
    let isPaused: Bool
    let hasPendingCompletion: Bool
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

    private var displayedSeconds: Int { isIntervalStarted ? remainingSeconds : focusMinutes * 60 }
    private var isImmersed: Bool { isIntervalStarted && !hasPendingCompletion && (immersionOverride ?? immersionAutomatically) }
    private var actionTitle: LocalizedStringKey {
        if hasPendingCompletion { return "Réessayer l’enregistrement" }
        if isRunning { return "Suspendre" }
        if isPaused { return "Reprendre" }
        return isBreak ? "Commencer la pause" : "Démarrer"
    }

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                let usesCompactTimer = dynamicTypeSize >= .xxxLarge || geometry.size.height < 430
                let dialSize = max(0, min(isIntervalStarted ? 280 : 240, geometry.size.width - 48))
                ScrollViewReader { scrollProxy in
                    ScrollView {
                        VStack(spacing: 24) {
                            header
                            if usesCompactTimer { compactTimer }
                            if !isImmersed, isBreak, !hasPendingCompletion, let completion {
                                completionCard(completion)
                            }
                            if !usesCompactTimer {
                                DurationDial(minutes: $focusMinutes, displayedSeconds: displayedSeconds,
                                             isAdjustable: !isRunning && !isBreak && !hasPendingCompletion, isBreak: isBreak)
                                    .frame(width: dialSize, height: dialSize)
                                    .padding(16)
                                    .background(Color.accentColor.opacity(0.035), in: Circle())
                            }
                            if isIntervalStarted && !isBreak && !hasPendingCompletion {
                                Button("+5 min", action: onAddTime)
                                    .buttonStyle(.bordered)
                                    .buttonBorderShape(.capsule)
                                    .disabled(displayedSeconds <= 0 || displayedSeconds > 175 * 60)
                                    .accessibilityHint("Ajoute cinq minutes restantes, sans changer le temps déjà concentré. Limite : 180 minutes restantes.")
                            }
                            if !isImmersed {
                                if let deadline, isRunning {
                                    Label("Fin à \(deadline.formatted(date: .omitted, time: .shortened))", systemImage: "clock")
                                        .font(.subheadline).foregroundStyle(.secondary)
                                } else if isPaused {
                                    Text("Le temps reprendra avec toi.").font(.subheadline).foregroundStyle(.secondary)
                                }
                            }
                            if !isIntervalStarted {
                                preparation
                            }
                            if !isImmersed, let cycle {
                                cycleProgress(cycle)
                            }
                        }
                        .padding(.horizontal, 20).padding(.vertical, 20)
                        .frame(maxWidth: 460).frame(maxWidth: .infinity)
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
            .background(Color.primary.opacity(0.025))
            .safeAreaInset(edge: .bottom) {
                controls
                    .padding(.horizontal, 24).padding(.vertical, 12)
                    .frame(maxWidth: 460).frame(maxWidth: .infinity)
                    .background(.bar)
                    .buttonBorderShape(.capsule)
            }
            .navigationTitle(isBreak ? String(localized: "Pause") : String(localized: "Concentration"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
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
            if !isRunning && !isBreak && !hasPendingCompletion {
                Stepper("Durée : \(focusMinutes) min", value: $focusMinutes, in: 1...180)
            }
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            if hasPendingCompletion {
                Label("Enregistrement à réessayer", systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.orange)
            } else if isPaused {
                Text("En pause")
            } else if isBreak {
                Text("Un moment pour souffler")
            } else if isIntervalStarted {
                if taskName.isEmpty {
                    Text("Concentration")
                } else {
                    Text(verbatim: taskName)
                }
            } else if !taskName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(verbatim: taskName)
            } else {
                Text("À ton rythme.")
            }
            if isPaused && !taskName.isEmpty {
                Text(verbatim: taskName)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
        .font(.title2.weight(.semibold))
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityAddTraits(.isHeader)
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
                Label(actionTitle, systemImage: hasPendingCompletion ? "arrow.clockwise" : isRunning ? "pause.fill" : "play.fill")
                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent).controlSize(.large)
            .keyboardShortcut(.return, modifiers: .command)
            if isIntervalStarted {
                Button(action: onReset) {
                    Label("Terminer", systemImage: "stop.fill")
                        .font(.subheadline.weight(.medium))
                        .padding(.vertical, 8)
                        .frame(minHeight: 28)
                }
                .buttonStyle(.bordered).controlSize(.large).tint(.primary)
                .disabled(hasPendingCompletion)
                .accessibilityLabel("Terminer ou abandonner")
                .keyboardShortcut("r", modifiers: .command)
            }
        }
    }

    private func cycleProgress(_ cycle: TimerCycle) -> some View {
        let current = isBreak && !hasPendingCompletion ? (completedFocusCount == 0 ? cycle.sessionsBeforeLongBreak : completedFocusCount) : completedFocusCount + 1
        let isLongPauseNext = current == cycle.sessionsBeforeLongBreak
        return HStack(spacing: 12) {
            Image(systemName: isBreak ? "leaf" : "circle.grid.2x2")
                .font(.subheadline)
                .foregroundStyle(Color.accentColor)
                .frame(width: 36, height: 36)
                .background(Color.accentColor.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 4) {
                Text("Session \(current) sur \(cycle.sessionsBeforeLongBreak)")
                    .font(.caption.weight(.semibold))
                Text(hasPendingCompletion ? "Enregistrement en attente" : isBreak ? "Concentration enregistrée" : isLongPauseNext ? "Une pause longue suivra cette session." : "Une pause courte suivra cette session.")
                    .font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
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

#Preview {
    FocusScreen(focusMinutes: .constant(25), deadline: nil, remainingSeconds: 1500,
                isIntervalStarted: false, isRunning: false, isBreak: false, isPaused: false,
                hasPendingCompletion: false, cycle: nil, completedFocusCount: 0, completion: nil,
                taskName: .constant(""), onStartPause: {}, onReset: {}, onNewFocus: {},
                onSelectProfile: { _ in }, onOpenSettings: {})
        .modelContainer(for: PomodoroSchemaV2.models, inMemory: true)
        .frame(width: 400, height: 650).tint(.blue)
}

#Preview("Petite fenêtre — grands textes") {
    FocusScreen(focusMinutes: .constant(25), deadline: nil, remainingSeconds: 1500,
                isIntervalStarted: false, isRunning: false, isBreak: false, isPaused: false,
                hasPendingCompletion: false, cycle: nil, completedFocusCount: 0, completion: nil,
                taskName: .constant("Préparer les questions pour demain"), onStartPause: {}, onReset: {}, onNewFocus: {},
                onSelectProfile: { _ in }, onOpenSettings: {})
        .modelContainer(for: PomodoroSchemaV2.models, inMemory: true)
        .environment(\.dynamicTypeSize, .accessibility5)
        .frame(width: 360, height: 480)
}

#Preview("Session en cours") {
    FocusScreen(focusMinutes: .constant(25), deadline: Date.now.addingTimeInterval(1125),
                remainingSeconds: 1125, isIntervalStarted: true, isRunning: true,
                isBreak: false, isPaused: false, hasPendingCompletion: false,
                cycle: TimerCycle(sessionsBeforeLongBreak: 4, longBreakMinutes: 15, autoStart: false),
                completedFocusCount: 1, completion: nil, taskName: .constant("Préparer la présentation"),
                onStartPause: {}, onReset: {}, onNewFocus: {}, onSelectProfile: { _ in }, onOpenSettings: {})
        .modelContainer(for: PomodoroSchemaV2.models, inMemory: true)
        .frame(width: 400, height: 600).tint(.blue)
}
