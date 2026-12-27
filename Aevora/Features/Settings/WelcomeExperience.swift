import SwiftUI
import SwiftData

/// Fresh-install detection occurs before opening the store. Existing preferences always win.
@MainActor enum WelcomePolicy {
    static func prepare(in defaults: UserDefaults, storeURL: URL) {
        guard defaults.string(forKey: "welcome31.status") == nil else { return }
        let existingKeys = ["focusMinutes", "calendarEnabled", "cloudSyncEnabled.v1", "onboardingGuideDismissed.v1",
                            "pomodoro.activeTimer.v1", "focusProfiles.v1"]
        let existing = FileManager.default.fileExists(atPath: storeURL.path)
            || existingKeys.contains { defaults.object(forKey: $0) != nil }
        defaults.set(existing ? "existing" : "pending", forKey: "welcome31.status")
    }
}

struct WelcomeExperience: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.dismiss) private var dismiss
    @AppStorage("welcome31.status") private var status = "pending"
    @AppStorage("calendarEnabled") private var calendarEnabled = false
    /// Written only when the user taps a segment; any other stored value leaves the picker unselected.
    @AppStorage("dailyFocusGoalMinutes") private var dailyGoal = 0
    @State private var demoMinutes = 25
    @State private var notificationsGranted = false
    private var coordinator: CalendarCoordinator { .shared }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AevoraSpacing.md) {
                    WelcomeHero(minutes: $demoMinutes)
                        .frame(maxWidth: 210)
                        .padding(.vertical, AevoraSpacing.md)
                    heading.welcomeReveal(delay: 0.55)
                    choices.welcomeReveal(delay: 0.75)
                    Button("Commencer ma première session") { finish("completed") }
                        .buttonStyle(AevoraPrimaryButtonStyle(fullWidth: true))
                        .keyboardShortcut(.defaultAction)
                        .frame(maxWidth: dynamicTypeSize.isAccessibilitySize ? .infinity : 320)
                        .welcomeReveal(delay: 0.95)
                    footer.welcomeReveal(delay: 1.1)
                }
                .padding(AevoraSpacing.xl)
                .frame(maxWidth: 528)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            .background(palette.surfacePrimary)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Passer") { finish("skipped") }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 560, minHeight: 620, idealHeight: 720)
        #endif
    }

    private var heading: some View {
        VStack(spacing: AevoraSpacing.xs) {
            Text("Planifiez la journée, puis faites une seule chose")
                .font(.title.weight(.bold))
                .accessibilityAddTraits(.isHeader)
            Text("Trois choix et vous êtes prêt. Modifiables à tout moment.")
                .font(.callout).foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var choices: some View {
        AevoraCardSurface(padding: 0, secondary: true) {
            VStack(alignment: .leading, spacing: 0) {
                goalRow.padding(.vertical, AevoraSpacing.sm)
                Divider()
                Toggle(isOn: Binding(get: { calendarEnabled }, set: { enabled in
                    calendarEnabled = enabled
                    if enabled { Task { await coordinator.calendarManager.requestAccessAndLoadCalendars() } }
                })) {
                    rowLabel("Afficher les réunions du Calendrier", symbol: "calendar", on: calendarEnabled)
                }
                .padding(.vertical, AevoraSpacing.sm)
                if calendarEnabled {
                    note(Text(coordinator.calendarManager.accessDescription))
                }
                Divider()
                Toggle(isOn: Binding(get: { CloudSyncService.shared.isEnabled },
                                     set: { CloudSyncService.shared.setEnabledFromUI($0) })) {
                    rowLabel("Synchroniser mes appareils avec iCloud", symbol: "icloud",
                             on: CloudSyncService.shared.isEnabled)
                }
                .disabled(!CloudSyncService.shared.canSetEnabledFromUI)
                .padding(.vertical, AevoraSpacing.sm)
                if let reason = CloudSyncService.shared.modeChangeRestriction,
                   !CloudSyncService.shared.canSetEnabledFromUI {
                    note(Text(reason))
                }
                if let shared = coordinator.sharedFocus, shared.enabled {
                    SharedFocusStatusView(controller: shared).padding(.bottom, AevoraSpacing.sm)
                }
            }
            .toggleStyle(.switch)
            .padding(.horizontal, AevoraSpacing.md)
        }
        .sensoryFeedback(.selection, trigger: calendarEnabled)
        .sensoryFeedback(.selection, trigger: dailyGoal)
    }

    private var goalRow: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AevoraSpacing.xs))
            : AnyLayout(HStackLayout(spacing: AevoraSpacing.sm))
        return layout {
            rowLabel("Objectif de concentration quotidien", symbol: "target", on: dailyGoal > 0)
                .frame(maxWidth: .infinity, alignment: .leading)
            Picker("Objectif de concentration quotidien", selection: $dailyGoal) {
                Text("1 h").tag(60)
                Text("2 h").tag(120)
                Text("4 h").tag(240)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(maxWidth: dynamicTypeSize.isAccessibilitySize ? .infinity : 160)
        }
    }

    private func rowLabel(_ title: LocalizedStringKey, symbol: String, on: Bool) -> some View {
        Label {
            Text(title).fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: symbol)
                .foregroundStyle(on ? palette.identityAccent : palette.textTertiary)
                .symbolEffect(.bounce, value: on)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func note(_ text: Text) -> some View {
        text.font(.footnote).foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.bottom, AevoraSpacing.sm)
    }

    private var footer: some View {
        VStack(spacing: AevoraSpacing.sm) {
            Text("Calendrier et iCloud sont facultatifs.")
                .font(.footnote).foregroundStyle(.secondary)
            Button {
                Task {
                    let granted = await NotificationManager.shared.requestAuthorization()
                    UserDefaults.standard.set(granted, forKey: "notificationsEnabled")
                    notificationsGranted = granted
                }
            } label: {
                Label("Configurer les notifications de fin",
                      systemImage: notificationsGranted ? "bell.badge.fill" : "bell")
                    .contentTransition(.symbolEffect(.replace))
                    .frame(minHeight: AevoraPlatformMetrics.minimumHitTarget)
            }
            .buttonStyle(.borderless)
            .font(.footnote)
        }
        .multilineTextAlignment(.center)
    }

    private func finish(_ value: String) {
        status = value
        dismiss()
    }
}

/// Opening moment: the ticks ignite one by one while the minutes roll up, then a shockwave.
private struct WelcomeHero: View {
    @Binding var minutes: Int
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var litCount = 0
    @State private var appeared = false
    @State private var ignited = false
    @State private var shockwave = false

    private var shown: Int { ignited || reduceMotion ? minutes : litCount }

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            ZStack {
                if !reduceMotion {
                    ForEach(0..<2, id: \.self) { wave in
                        Circle()
                            .stroke(palette.identityAccent, lineWidth: wave == 0 ? 2 : 1)
                            .scaleEffect(shockwave ? (wave == 0 ? 1.35 : 1.7) : 0.92)
                            .opacity(shockwave ? 0 : ignited ? 0.6 : 0)
                            .animation(.easeOut(duration: 1).delay(Double(wave) * 0.12), value: shockwave)
                            .allowsHitTesting(false)
                    }
                }
                ForEach(0..<60, id: \.self) { index in
                    let active = index < shown
                    let major = index.isMultiple(of: 5)
                    Capsule()
                        .fill(active ? palette.identityAccent : palette.textTertiary.opacity(0.3))
                        .frame(width: 2.5, height: side * (major ? 0.072 : 0.042))
                        .scaleEffect(y: !ignited && !reduceMotion && index == litCount - 1 ? 1.7 : 1)
                        .offset(y: -side * 0.45)
                        .rotationEffect(.degrees(Double(index) * 6))
                        .scaleEffect(appeared || reduceMotion ? 1 : 0.7)
                        .opacity(appeared || reduceMotion ? 1 : 0)
                        .animation(reduceMotion ? nil : .spring(duration: 0.45, bounce: 0.4).delay(ignited ? 0 : Double(index) * 0.004),
                                   value: appeared)
                        .animation(reduceMotion ? nil : .snappy(duration: 0.25), value: litCount)
                }
                VStack(spacing: 0) {
                    Text(verbatim: "\(shown)")
                        .font(.system(size: side * 0.27, weight: .light))
                        .monospacedDigit()
                        .contentTransition(.numericText(value: Double(shown)))
                        .animation(reduceMotion ? nil : .snappy(duration: 0.2), value: shown)
                    Text("minutes")
                        .font(.system(size: side * 0.065))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: side, height: side)
            // Only the tick band is draggable, so the page still scrolls from the centre.
            .contentShape(Circle().inset(by: side * 0.07).stroke(lineWidth: side * 0.2))
            .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                var degrees = atan2(value.location.x - side / 2, side / 2 - value.location.y) * 180 / .pi
                if degrees < 0 { degrees += 360 }
                ignited = true
                minutes = max(5, Int((degrees / 30).rounded()) * 5)
            })
            .frame(maxWidth: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
        .sensoryFeedback(.selection, trigger: shown)
        .sensoryFeedback(.success, trigger: shockwave)
        .task { await ignite() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Durée")
        .accessibilityValue("\(minutes) min")
        .accessibilityAdjustableAction { direction in
            ignited = true
            switch direction {
            case .increment: minutes = min(60, minutes + 5)
            case .decrement: minutes = max(5, minutes - 5)
            @unknown default: break
            }
        }
    }

    private func ignite() async {
        appeared = true
        guard !reduceMotion, !ignited else { return }
        do {
            try await Task.sleep(for: .milliseconds(300))
            while !ignited, litCount < minutes {
                litCount += 1
                try await Task.sleep(for: .milliseconds(36))
            }
            guard !ignited else { return }
            ignited = true
            // Let the ring be drawn at rest once before it expands.
            try await Task.sleep(for: .milliseconds(30))
            shockwave = true
        } catch {}
    }
}

private struct WelcomeReveal: ViewModifier {
    let delay: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .opacity(shown || reduceMotion ? 1 : 0)
            .blur(radius: shown || reduceMotion ? 0 : 10)
            .offset(y: shown || reduceMotion ? 0 : 24)
            .onAppear {
                withAnimation(.smooth(duration: 0.7).delay(delay)) { shown = true }
            }
    }
}

private extension View {
    func welcomeReveal(delay: Double) -> some View { modifier(WelcomeReveal(delay: delay)) }
}
