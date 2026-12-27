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
    private var coordinator: CalendarCoordinator { .shared }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AevoraSpacing.lg) {
                    if step == 0 {
                        WelcomeHero(minutes: $demoMinutes)
                            .frame(maxWidth: dynamicTypeSize.isAccessibilitySize ? 220 : 320)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, AevoraSpacing.md)
                        heading("Votre temps.\nÀ votre rythme.", subtitle: "Moins de distractions. Plus de place pour l’essentiel.")
                            .welcomeReveal(delay: 0.9)
                        Text("Essayez le cadran. Cette démonstration ne démarre aucune session.")
                            .font(.footnote).foregroundStyle(.secondary)
                            .multilineTextAlignment(.center).frame(maxWidth: .infinity)
                            .welcomeReveal(delay: 1.2)
                    } else if step == 1 {
                        heading("Un espace qui vous ressemble.", subtitle: "Sur quoi souhaitez-vous avancer ? Plusieurs réponses possibles.")
                            .welcomeReveal(delay: 0.05)
                        grouped {
                            usageChoice("Études", symbol: "graduationcap", key: "study")
                            Divider()
                            usageChoice("Travail", symbol: "briefcase", key: "work")
                            Divider()
                            usageChoice("Projets personnels", symbol: "sparkles", key: "personal")
                        }
                        .welcomeReveal(delay: 0.25)
                        Text("Aperçu facultatif").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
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
                        .welcomeReveal(delay: 0.05)
                        heading("Un seul rythme.\nTous vos appareils.", subtitle: "Des choix indépendants, modifiables à tout moment. Aevora reste utilisable localement.")
                        if status == "pending" {
                            Text("Nous recommandons iCloud pour retrouver vos données et Calendrier pour garder une trace de vos sessions.")
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                        grouped {
                            Toggle(isOn: Binding(get: { CloudSyncService.shared.isEnabled }, set: { CloudSyncService.shared.setEnabledFromUI($0) })) {
                                Label("Historique et préférences iCloud", systemImage: "icloud")
                            }
                            .disabled(!CloudSyncService.shared.canSetEnabledFromUI)
                            .padding(.vertical, 12)
                            Divider()
                            Toggle(isOn: $calendarEnabled) { Label("Inscrire les sessions dans Calendrier", systemImage: "calendar") }
                                .padding(.vertical, 12)
                        }
                        .toggleStyle(.switch)
                        .welcomeReveal(delay: 0.3)
                        if let reason = CloudSyncService.shared.modeChangeRestriction,
                           !CloudSyncService.shared.canSetEnabledFromUI {
                            Text(reason).font(.footnote).foregroundStyle(.secondary)
                        }
                        if let shared = coordinator.sharedFocus {
                            Text("Une session commune sur vos appareils")
                                .font(.footnote).foregroundStyle(.secondary)
                            if shared.enabled { SharedFocusStatusView(controller: shared) }
                        }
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
            .background(Color.black)
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 12) {
                    Button(step == 0 ? "Découvrir Aevora" : step == 1 ? "Continuer" : "Entrer dans Aevora") {
                        if step < 2 { step += 1 } else { finish("completed") }
                    }
                    .buttonStyle(AevoraPrimaryButtonStyle(fullWidth: true))
                    HStack(spacing: 7) {
                        ForEach(0..<3) { index in Capsule().fill(index == step ? palette.identityAccent : Color.white.opacity(0.25)).frame(width: 24, height: 4) }
                    }.accessibilityLabel("Étape \(step + 1) sur 3")
                }
                .padding(20).frame(maxWidth: 580).frame(maxWidth: .infinity).background(Color.black)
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
        .environment(\.colorScheme, .dark)
        .environment(\.aevoraPalette, AevoraPalette(colorScheme: .dark))
        .preferredColorScheme(.dark)
        .tint(AevoraPalette(colorScheme: .dark).identityAccent)
        #if os(macOS)
        .frame(minWidth: 500, minHeight: 620)
        #endif
    }

    private func heading(_ title: LocalizedStringKey, subtitle: LocalizedStringKey) -> some View {
        VStack(spacing: 10) {
            Text(title).font(.largeTitle.weight(.bold)).accessibilityAddTraits(.isHeader)
            Text(subtitle).foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
    }

    private func grouped<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        let rows = content()
        return AevoraCardSurface(padding: 0, secondary: true) {
            VStack(spacing: 0) { rows }.padding(.horizontal, 16)
        }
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
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected.contains(key) ? .isSelected : [])
    }

    private func finish(_ value: String) {
        status = value
        dismiss()
    }
}

/// Opening moment: the sixty ticks ignite one after the other while the time rolls up.
private struct WelcomeHero: View {
    @Binding var minutes: Int
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false
    @State private var ignited = false

    private var lit: Bool { appeared || reduceMotion }

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            ZStack {
                if !reduceMotion {
                    // A single shockwave once the dial is complete.
                    Circle()
                        .stroke(palette.identityAccent, lineWidth: 2)
                        .scaleEffect(ignited ? 1.45 : 0.9)
                        .opacity(ignited ? 0 : appeared ? 0.7 : 0)
                        .animation(.easeOut(duration: 1.1).delay(1.1), value: ignited)
                }
                ForEach(0..<60, id: \.self) { index in
                    let active = index < minutes
                    Capsule()
                        .fill(active ? palette.identityAccent : Color.white.opacity(0.16))
                        .frame(width: 3, height: index.isMultiple(of: 5) ? side * 0.075 : side * 0.045)
                        .offset(y: -side * 0.45)
                        .rotationEffect(.degrees(Double(index) * 6))
                        .scaleEffect(lit ? 1 : 0.6)
                        .opacity(lit ? 1 : 0)
                        .animation(
                            reduceMotion ? nil : .spring(duration: 0.5, bounce: 0.45).delay(Double(index) * 0.018),
                            value: appeared
                        )
                }
                Text(verbatim: String(format: "%02d:00", lit ? minutes : 0))
                    .font(.system(size: side * 0.22, weight: .thin))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .contentTransition(.numericText(value: Double(lit ? minutes : 0)))
                    .animation(reduceMotion ? nil : .snappy(duration: appeared && ignited ? 0.2 : 1.1), value: lit ? minutes : 0)
            }
            .frame(width: side, height: side)
            .frame(maxWidth: .infinity)
            .contentShape(Circle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                let dx = value.location.x - proxy.size.width / 2
                let dy = value.location.y - side / 2
                var degrees = atan2(dx, -dy) * 180 / .pi
                if degrees < 0 { degrees += 360 }
                minutes = max(5, Int((degrees / 30).rounded()) * 5)
            })
        }
        .aspectRatio(1, contentMode: .fit)
        .sensoryFeedback(.selection, trigger: minutes)
        .onAppear {
            appeared = true
            ignited = true
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Durée")
        .accessibilityValue("\(minutes) min")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: minutes = min(60, minutes + 5)
            case .decrement: minutes = max(5, minutes - 5)
            @unknown default: break
            }
        }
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
