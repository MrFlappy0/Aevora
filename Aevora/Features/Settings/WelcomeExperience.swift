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
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dismiss) private var dismiss
    @AppStorage("welcome31.step") private var step = 0
    @AppStorage("welcome31.status") private var status = "pending"
    @AppStorage("welcome31.usage") private var usage = ""
    @AppStorage("calendarEnabled") private var calendarEnabled = false
    @State private var demoMinutes = 25
    @State private var dialRevealed = false
    private var coordinator: CalendarCoordinator { .shared }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AevoraSpacing.lg) {
                    Text("AEVORA").font(.caption.weight(.semibold)).tracking(3).foregroundStyle(.secondary)
                    if step == 0 {
                        DurationDial(minutes: $demoMinutes, displayedSeconds: demoMinutes * 60,
                                     isAdjustable: true, isBreak: false)
                            .scaleEffect(reduceMotion || dialRevealed ? 1 : 0.88)
                            .opacity(reduceMotion || dialRevealed ? 1 : 0.35)
                            .animation(AevoraMotion.stateTransition(reduceMotion: reduceMotion), value: dialRevealed)
                            .onAppear { dialRevealed = true }
                            .frame(height: dynamicTypeSize.isAccessibilitySize ? 180 : 290)
                            .frame(maxWidth: 310).frame(maxWidth: .infinity)
                        Text("Votre temps.\nÀ votre rythme.").font(.largeTitle.weight(.semibold))
                        Text("Moins de distractions. Plus de place pour l’essentiel.")
                            .font(.title3).foregroundStyle(.secondary)
                        Text("Essayez le cadran. Cette démonstration ne démarre aucune session.")
                            .font(.footnote).foregroundStyle(.secondary)
                    } else if step == 1 {
                        Text("Un espace qui vous ressemble.").font(.largeTitle.weight(.semibold))
                        Text("Sur quoi souhaitez-vous avancer ? Plusieurs réponses possibles.").foregroundStyle(.secondary)
                        usageChoice("Études", symbol: "graduationcap", key: "study")
                        usageChoice("Travail", symbol: "briefcase", key: "work")
                        usageChoice("Projets personnels", symbol: "sparkles", key: "personal")
                        Text("Aperçu facultatif").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                        if usage.contains("study") { Text("Études · Anglais · Révisions").font(.callout) }
                        if usage.contains("work") { Text("Travail · Rédaction · Projet").font(.callout) }
                        if usage.contains("personal") { Text("Projets personnels · Lecture · Création").font(.callout) }
                        Text("Aucune activité ni aucun objectif ne sont créés automatiquement.").font(.footnote).foregroundStyle(.secondary)
                        Button("Ne pas répondre") { usage = ""; step = 2 }
                    } else {
                        HStack(spacing: 24) {
                            Image(systemName: "laptopcomputer")
                            Image(systemName: "iphone")
                            Image(systemName: "ipad")
                        }
                        .font(.largeTitle).foregroundStyle(palette.identityAccent)
                        .frame(maxWidth: .infinity).padding(.vertical, 24).accessibilityHidden(true)
                        Text("Un seul rythme.\nTous vos appareils.").font(.largeTitle.weight(.semibold))
                        Text("Des choix indépendants, modifiables à tout moment. Aevora reste utilisable localement.")
                            .foregroundStyle(.secondary)
                        if status == "pending" {
                            Text("Nous recommandons iCloud pour retrouver vos données et Calendrier pour garder une trace de vos sessions.")
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                        Toggle(isOn: Binding(get: { CloudSyncService.shared.isEnabled }, set: { CloudSyncService.shared.setEnabledFromUI($0) })) {
                            Label("Historique et préférences iCloud", systemImage: "icloud")
                        }.disabled(!CloudSyncService.shared.canSetEnabledFromUI)
                        if let reason = CloudSyncService.shared.modeChangeRestriction,
                           !CloudSyncService.shared.canSetEnabledFromUI {
                            Text(reason).font(.footnote).foregroundStyle(.secondary)
                        }
                        if let shared = coordinator.sharedFocus {
                            Text("Une session commune sur vos appareils")
                                .font(.footnote).foregroundStyle(.secondary)
                            if shared.enabled { SharedFocusStatusView(controller: shared) }
                        }
                        Toggle(isOn: $calendarEnabled) { Label("Inscrire les sessions dans Calendrier", systemImage: "calendar") }
                        if calendarEnabled {
                            Button("Autoriser Calendrier") { Task { await coordinator.calendarManager.requestAccessAndLoadCalendars() } }
                            Text(coordinator.calendarManager.accessDescription).font(.footnote).foregroundStyle(.secondary)
                        }
                        Button("Configurer les notifications de fin", systemImage: "bell") {
                            Task {
                                let granted = await NotificationManager.shared.requestAuthorization()
                                UserDefaults.standard.set(granted, forKey: "notificationsEnabled")
                            }
                        }
                        Text("Chaque autorisation système reste facultative. Vous pouvez aussi tout configurer plus tard dans Réglages.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                .padding(24).frame(maxWidth: 580).frame(maxWidth: .infinity)
            }
            .background(palette.canvas)
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 12) {
                    Button(step == 0 ? "Découvrir Aevora" : step == 1 ? "Continuer" : "Entrer dans Aevora") {
                        if step < 2 { step += 1 } else { finish("completed") }
                    }
                    .buttonStyle(AevoraPrimaryButtonStyle(fullWidth: true))
                    HStack(spacing: 7) {
                        ForEach(0..<3) { index in Capsule().fill(index == step ? palette.identityAccent : palette.border).frame(width: 24, height: 4) }
                    }.accessibilityLabel("Étape \(step + 1) sur 3")
                }
                .padding(20).frame(maxWidth: 580).frame(maxWidth: .infinity).background(palette.canvas)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if step > 0 {
                        Button("Précédent", systemImage: "chevron.backward") { step -= 1 }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Passer") { finish("skipped") }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 500, minHeight: 620)
        #endif
    }

    private func usageChoice(_ title: LocalizedStringKey, symbol: String, key: String) -> some View {
        let selected = Set(usage.split(separator: ",").map(String.init))
        return Button {
            var next = selected
            if !next.insert(key).inserted { next.remove(key) }
            usage = next.sorted().joined(separator: ",")
        } label: {
            HStack(spacing: 14) {
                Image(systemName: symbol).frame(width: 28).foregroundStyle(palette.identityAccent)
                Text(title).font(.headline)
                Spacer()
                Image(systemName: selected.contains(key) ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(selected.contains(key) ? palette.identityAccent : palette.textTertiary)
            }
            .padding(20).background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: 18))
            .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(selected.contains(key) ? palette.identityAccent : palette.borderSubtle, lineWidth: 1) }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected.contains(key) ? .isSelected : [])
    }

    private func finish(_ value: String) {
        status = value
        dismiss()
    }
}
