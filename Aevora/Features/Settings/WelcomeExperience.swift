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
    /// Written only when the user taps a segment; any other stored value leaves the picker unselected.
    @AppStorage("dailyFocusGoalMinutes") private var dailyGoal = 0
    @State private var demoMinutes = 25
    @State private var notificationsGranted = false
    private var coordinator: CalendarCoordinator { .shared }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AevoraSpacing.md) {
                    DurationDial(minutes: $demoMinutes, displayedSeconds: demoMinutes * 60, isAdjustable: true, isBreak: false)
                        .frame(maxWidth: 260)
                        .frame(height: dynamicTypeSize >= .accessibility3 ? nil : 210)
                        .padding(.vertical, AevoraSpacing.md)
                    DialStylePicker()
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
            .background { FocusBackdrop().ignoresSafeArea() }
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
                PlanCalendarToggle()
                    .padding(.vertical, AevoraSpacing.sm)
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
