#if DEBUG
import SwiftUI

// MARK: - 1. iPhone Native Touch Screens (393x852)

enum LabPhoneRoute: Hashable {
    case focus, tasks, history, settings
}

struct LabPhoneFocusScreen: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    let state: LabSessionState
    var immersion: Bool = false
    var increasedContrast: Bool = false
    var customTitle: String? = nil
    var showErrorBanner: Bool = false

    private var palette: LabPalette {
        .target(colorScheme: colorScheme, increasedContrast: increasedContrast, reduceTransparency: reduceTransparency)
    }

    var body: some View {
        VStack(spacing: 0) {
            if !immersion {
                HStack {
                    Text("Concentration")
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(palette.textPrimary)
                    Spacer()
                    HStack(spacing: 12) {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                        Image(systemName: "gearshape")
                    }
                    .font(.body)
                    .foregroundStyle(palette.textSecondary)
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 6)
            } else {
                HStack {
                    LabStatusPill(text: statusTitle, symbol: statusSymbol, tint: palette.tint(for: state), palette: palette, uppercase: true)
                    Spacer()
                    Text("Quitter")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.textSecondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .labFloatingChrome(palette, in: Capsule())
                }
                .padding(.horizontal, 20)
                .padding(.top, 14)
            }

            ScrollView {
                VStack(spacing: dynamicTypeSize.isAccessibilitySize ? 16 : 20) {
                    if showErrorBanner {
                        HStack(spacing: 10) {
                            Image(systemName: "calendar.badge.exclamationmark")
                                .font(.subheadline)
                                .foregroundStyle(palette.attentionAmber)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Accès Calendrier refusé")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(palette.textPrimary)
                                Text("Le minuteur reste actif ; réglez l’autorisation dans Réglages.")
                                    .font(.caption2)
                                    .foregroundStyle(palette.textSecondary)
                            }
                            Spacer()
                            Text("Ouvrir")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(palette.identityBlue)
                        }
                        .padding(12)
                        .background(palette.attentionAmber.opacity(0.10), in: RoundedRectangle(cornerRadius: 12))
                        .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(palette.attentionAmber.opacity(0.35), lineWidth: 0.75) }
                    }

                    // Header context
                    VStack(spacing: 6) {
                        if !immersion {
                            LabStatusPill(text: badgeText, symbol: statusSymbol, tint: palette.tint(for: state), palette: palette)
                        }

                        Text(activeTitle)
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(palette.textPrimary)
                            .multilineTextAlignment(.center)
                            .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
                    }
                    .padding(.top, immersion ? 28 : 4)

                    // Signature Dial (automatically switches to linear AX track at AX3..AX5)
                    LabSignatureDial(
                        direction: .quietIntelligence,
                        palette: palette,
                        state: state,
                        displayedSeconds: displayedSeconds,
                        totalMinutes: state == .takingBreak || state == .breakReady ? 5 : 25,
                        activeProgress: activeProgress,
                        subtitleText: dialSubtitle,
                        apertureLabel: apertureText,
                        diameter: immersion ? 268 : 242
                    )

                    if !immersion && state == .ready {
                        // Quick duration presets (minimum 44pt touch target height on iOS)
                        HStack(spacing: 8) {
                            ForEach(LabFixtures.presets, id: \.self) { m in
                                let sel = m == 25
                                Text("\(m)m")
                                    .font(.subheadline.weight(sel ? .semibold : .medium).monospacedDigit())
                                    .foregroundStyle(sel ? .white : palette.textPrimary)
                                    .frame(maxWidth: .infinity, minHeight: 44)
                                    .background(sel ? palette.actionPrimaryFill : palette.surfacePrimary, in: Capsule())
                                    .overlay {
                                        if !sel { Capsule().strokeBorder(palette.border, lineWidth: 0.75) }
                                    }
                            }
                        }

                        // Collapsible Preparation Card
                        LabCardSurface(palette: palette, cornerRadius: 16, padding: 14) {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Label("Préparation", systemImage: "pencil.line")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(palette.textPrimary)
                                    Spacer()
                                    Text("File · Détacher")
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(palette.identityBlue)
                                }

                                HStack {
                                    Text(activeTitle)
                                        .font(.subheadline)
                                        .foregroundStyle(palette.textPrimary)
                                        .lineLimit(1)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption2)
                                        .foregroundStyle(palette.textTertiary)
                                }
                                .padding(10)
                                .frame(minHeight: 44)
                                .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: 10))

                                FlowLikeChipsRow(palette: palette)
                            }
                        }
                    } else if !immersion && (state == .focusing || state == .focusPaused || state == .takingBreak) {
                        HStack(spacing: 10) {
                            if state != .takingBreak {
                                LabSecondaryActionPill(title: "+5 min", palette: palette, minHeight: 44)
                            }
                            LabSecondaryActionPill(title: state == .takingBreak ? "Passer" : "Terminer", palette: palette, minHeight: 44)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
            }

            // Primary Action strictly inside Safe Area
            VStack(spacing: 8) {
                LabPrimaryActionPill(
                    title: primaryTitle,
                    symbol: primarySymbol,
                    fill: palette.actionFill(for: state),
                    minHeight: 50,
                    fullWidth: true
                )
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 12)
        }
        .background(palette.canvas)
    }

    private var activeTitle: String {
        if let customTitle { return customTitle }
        if state == .takingBreak || state == .breakReady { return "Pause de récupération" }
        return LabFixtures.tasks[0].title
    }

    private var statusTitle: String {
        switch state {
        case .ready: return "Prêt"
        case .focusing: return "Concentration"
        case .focusPaused: return "Suspendue"
        case .breakReady: return "Pause prête"
        case .takingBreak: return "Pause"
        case .pendingSave: return "Attente save"
        }
    }

    private var badgeText: String {
        switch state {
        case .ready: return "Tâche liée · Architecture iOS"
        case .focusing: return "Concentration · Architecture iOS"
        case .focusPaused: return "Concentration suspendue"
        case .breakReady: return "Session sauvegardée · 25 min"
        case .takingBreak: return "Pause de récupération"
        case .pendingSave: return "Enregistrement en attente"
        }
    }

    private var statusSymbol: String {
        switch state {
        case .ready: return "link"
        case .focusing: return "timer"
        case .focusPaused: return "pause.circle.fill"
        case .breakReady, .takingBreak: return "leaf.fill"
        case .pendingSave: return "exclamationmark.triangle.fill"
        }
    }

    private var displayedSeconds: Int {
        switch state {
        case .ready: return 25 * 60
        case .focusing: return 1125
        case .focusPaused: return 860
        case .breakReady: return 5 * 60
        case .takingBreak: return 210
        case .pendingSave: return 0
        }
    }

    private var activeProgress: Double {
        switch state {
        case .ready, .breakReady: return 1.0
        case .focusing: return 0.75
        case .focusPaused: return 0.57
        case .takingBreak: return 0.70
        case .pendingSave: return 0.0
        }
    }

    private var dialSubtitle: String {
        switch state {
        case .ready: return "Tourner pour ajuster"
        case .focusing: return "Fin à 15:11"
        case .focusPaused: return "Temps figé"
        case .breakReady: return "Récupération prête"
        case .takingBreak: return "Fin à 15:17"
        case .pendingSave: return "Réessai requis"
        }
    }

    private var apertureText: String {
        switch state {
        case .ready: return "25 MIN"
        case .focusing: return "CYCLE 2/4"
        case .focusPaused: return "SUSPENDU"
        case .breakReady: return "5 MIN"
        case .takingBreak: return "PAUSE"
        case .pendingSave: return "ATTENTE"
        }
    }

    private var primaryTitle: String {
        switch state {
        case .ready: return "Démarrer"
        case .focusing: return "Suspendre"
        case .focusPaused: return "Reprendre"
        case .breakReady: return "Commencer la pause"
        case .takingBreak: return "Suspendre"
        case .pendingSave: return "Réessayer l’enregistrement"
        }
    }

    private var primarySymbol: String {
        switch state {
        case .ready, .focusPaused, .breakReady: return "play.fill"
        case .focusing, .takingBreak: return "pause.fill"
        case .pendingSave: return "arrow.clockwise"
        }
    }
}

private struct FlowLikeChipsRow: View {
    let palette: LabPalette
    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                chip("Travail profond · 50/10", symbol: "slider.horizontal.3")
                chip("Épinglées", symbol: "pin")
                Spacer()
            }
            VStack(alignment: .leading, spacing: 6) {
                chip("Travail profond · 50/10", symbol: "slider.horizontal.3")
                chip("Épinglées", symbol: "pin")
            }
        }
    }

    private func chip(_ text: String, symbol: String) -> some View {
        Label(text, systemImage: symbol)
            .font(.caption.weight(.medium))
            .foregroundStyle(palette.textSecondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(palette.surfaceSecondary, in: Capsule())
    }
}

struct LabPhoneTasksScreen: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    var customTitle: String? = nil

    private var palette: LabPalette { .target(colorScheme: colorScheme) }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Tâches")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(palette.textPrimary)
                Spacer()
                Image(systemName: "plus")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(palette.actionPrimaryFill, in: Circle())
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    // Search bar
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(palette.textTertiary)
                        Text("Rechercher une tâche ou un projet…")
                            .font(.subheadline)
                            .foregroundStyle(palette.textTertiary)
                        Spacer()
                    }
                    .padding(.horizontal, 12)
                    .frame(minHeight: 44)
                    .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: 12))
                    .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(palette.border, lineWidth: 0.75) }

                    // Project filter pills
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(["Toutes", "Architecture iOS", "Recherche Design", "Écriture"], id: \.self) { label in
                                let sel = label == "Toutes"
                                Text(label)
                                    .font(.caption.weight(sel ? .semibold : .medium))
                                    .foregroundStyle(sel ? .white : palette.textPrimary)
                                    .padding(.horizontal, 12)
                                    .frame(minHeight: 34)
                                    .background(sel ? palette.identityBlue : palette.surfacePrimary, in: Capsule())
                                    .overlay { if !sel { Capsule().strokeBorder(palette.border, lineWidth: 0.75) } }
                            }
                        }
                    }

                    // Tasks list with AX5 vertical reflow
                    ForEach(Array(LabFixtures.tasks.enumerated()), id: \.element.id) { idx, task in
                        let title = (idx == 0 && customTitle != nil) ? customTitle! : task.title
                        let project = LabFixtures.projects.first(where: { $0.id == task.projectID })
                        LabCardSurface(palette: palette, cornerRadius: 14, padding: 14) {
                            if dynamicTypeSize.isAccessibilitySize {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(title)
                                        .font(.headline)
                                        .foregroundStyle(palette.textPrimary)
                                    Text("\(project?.name ?? "Sans projet") · \(task.completedSessions)/\(task.estimatedSessions) sessions")
                                        .font(.subheadline)
                                        .foregroundStyle(palette.textSecondary)
                                    LabPrimaryActionPill(title: "Préparer", symbol: "timer", fill: palette.actionPrimaryFill, minHeight: 44, fullWidth: true)
                                }
                            } else {
                                HStack(spacing: 12) {
                                    Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                                        .font(.title3)
                                        .foregroundStyle(task.isCompleted ? palette.recoveryGreen : palette.identityBlue)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(title)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(palette.textPrimary)
                                        Text("\(project?.name ?? "Sans projet") · \(task.completedSessions)/\(task.estimatedSessions) sessions")
                                            .font(.caption)
                                            .foregroundStyle(palette.textSecondary)
                                    }
                                    Spacer()
                                    if !task.isCompleted {
                                        Text("Préparer")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(palette.identityBlue)
                                            .padding(.horizontal, 12)
                                            .frame(minHeight: 34)
                                            .background(palette.identityBlue.opacity(0.11), in: Capsule())
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
        }
        .background(palette.canvas)
    }
}

struct LabPhoneHistoryScreen: View {
    @Environment(\.colorScheme) private var colorScheme
    let subtab: LabHistorySubtab
    private var palette: LabPalette { .target(colorScheme: colorScheme) }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Historique")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(palette.textPrimary)
                Spacer()
                HStack(spacing: 2) {
                    ForEach([LabHistorySubtab.overview, .sessions], id: \.self) { t in
                        let sel = t == subtab
                        Text(t.rawValue)
                            .font(.caption.weight(sel ? .semibold : .medium))
                            .foregroundStyle(sel ? palette.textPrimary : palette.textSecondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(sel ? palette.surfacePrimary : .clear, in: Capsule())
                    }
                }
                .padding(3)
                .background(palette.surfaceSecondary, in: Capsule())
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    // Today always independent of period filters
                    LabCardSurface(palette: palette, cornerRadius: 16, padding: 14) {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                LabSectionLabel(title: "Aujourd’hui", palette: palette)
                                Text("1 h 40")
                                    .font(.title2.weight(.bold).monospacedDigit())
                                    .foregroundStyle(palette.textPrimary)
                                Text("4 sessions · Objectif 2 h")
                                    .font(.caption)
                                    .foregroundStyle(palette.textSecondary)
                            }
                            Spacer()
                            ZStack {
                                Circle().stroke(palette.border, lineWidth: 5)
                                Circle().trim(from: 0, to: 0.83)
                                    .stroke(palette.identityBlue, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                                    .rotationEffect(.degrees(-90))
                                Text("83%")
                                    .font(.caption2.weight(.semibold).monospacedDigit())
                            }
                            .frame(width: 48, height: 48)
                        }
                    }

                    if subtab == .overview {
                        LabCardSurface(palette: palette, cornerRadius: 16, padding: 14) {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text("7 derniers jours")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(palette.textPrimary)
                                    Spacer()
                                    Text("7 h 45 total")
                                        .font(.caption.weight(.medium).monospacedDigit())
                                        .foregroundStyle(palette.identityBlue)
                                }
                                HStack(alignment: .bottom, spacing: 8) {
                                    ForEach(LabFixtures.last7DaysMinutes, id: \.label) { item in
                                        VStack(spacing: 4) {
                                            RoundedRectangle(cornerRadius: 4)
                                                .fill(palette.identityBlue)
                                                .frame(height: max(10, CGFloat(item.minutes) * 0.65))
                                            Text(item.label)
                                                .font(.caption2)
                                                .foregroundStyle(palette.textSecondary)
                                        }
                                        .frame(maxWidth: .infinity)
                                    }
                                }
                                .frame(height: 112, alignment: .bottom)
                            }
                        }

                        LabCardSurface(palette: palette, cornerRadius: 16, padding: 14) {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Projets principaux")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(palette.textPrimary)
                                Text("Architecture iOS · 3 h 45 (48 %)")
                                    .font(.caption)
                                    .foregroundStyle(palette.textSecondary)
                                Text("Recherche Design · 2 h 10 (28 %)")
                                    .font(.caption)
                                    .foregroundStyle(palette.textSecondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    } else {
                        ForEach(LabFixtures.sampleSessions.filter { !$0.isTrashed }) { record in
                            LabCardSurface(palette: palette, cornerRadius: 14, padding: 12) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(record.title)
                                            .font(.subheadline.weight(.medium))
                                            .foregroundStyle(palette.textPrimary)
                                        Text(record.projectName ?? "Sans projet")
                                            .font(.caption)
                                            .foregroundStyle(palette.textSecondary)
                                    }
                                    Spacer()
                                    Text("\(record.durationMinutes) min")
                                        .font(.subheadline.weight(.semibold).monospacedDigit())
                                        .foregroundStyle(palette.identityBlue)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
        }
        .background(palette.canvas)
    }
}

struct LabPhoneSettingsScreen: View {
    @Environment(\.colorScheme) private var colorScheme
    private var palette: LabPalette { .target(colorScheme: colorScheme) }

    var body: some View {
        NavigationStack {
            List {
                Section("Concentration") {
                    LabeledContent("Durée par défaut", value: "25 min")
                    LabeledContent("Profil préféré", value: "Travail profond")
                    LabeledContent("Retours tactiles", value: "Cadran et fin")
                }
                Section("Services & confidentialité") {
                    LabeledContent("Calendrier", value: "Refusé · Réglages")
                    LabeledContent("iCloud archive", value: "Activé")
                    LabeledContent("Projection distante", value: "Lecture seule")
                    LabeledContent("Titre sur Dynamic Island", value: "Masqué par défaut")
                }
                Section("Données") {
                    Text("Sauvegardes locales JSON & CSV")
                    Text("Guide interactif & diagnostics")
                }
            }
            .navigationTitle("Réglages")
        }
    }
}

/// Real native iOS 26 TabView shell demonstrating the Focus bottom accessory (single Liquid Glass layer)
struct LabPhoneTabShell: View {
    @Environment(\.colorScheme) private var colorScheme
    let selectedTab: LabPhoneRoute
    let sessionState: LabSessionState

    private var palette: LabPalette { .target(colorScheme: colorScheme) }

    var body: some View {
        tabContent
            .tint(palette.identityBlue)
    }

    @ViewBuilder
    private var tabContent: some View {
        let baseTabs = TabView(selection: .constant(selectedTab)) {
            Tab("Concentration", systemImage: "timer", value: LabPhoneRoute.focus) {
                LabPhoneFocusScreen(state: sessionState)
            }
            Tab("Tâches", systemImage: "checklist", value: LabPhoneRoute.tasks) {
                LabPhoneTasksScreen()
            }
            Tab("Historique", systemImage: "clock", value: LabPhoneRoute.history) {
                LabPhoneHistoryScreen(subtab: .overview)
            }
            Tab("Réglages", systemImage: "gearshape", value: LabPhoneRoute.settings) {
                LabPhoneSettingsScreen()
            }
        }
        #if os(iOS)
        baseTabs.tabViewBottomAccessory(isEnabled: selectedTab != .focus && sessionState != .ready) {
            // Strictly zero nested .glassEffect inside system accessory!
            HStack(spacing: 10) {
                Image(systemName: sessionState == .focusPaused ? "pause.circle.fill" : "timer")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.tint(for: sessionState))
                VStack(alignment: .leading, spacing: 1) {
                    Text(LabFixtures.tasks[0].title)
                        .font(.footnote.weight(.semibold))
                        .lineLimit(1)
                    Text(sessionState == .focusPaused ? "Concentration suspendue" : "Fin à 15:11")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(sessionState == .focusPaused ? "14:20" : "18:45")
                    .font(.subheadline.weight(.medium).monospacedDigit())
                Image(systemName: sessionState == .focusPaused ? "play.fill" : "pause.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.tint(for: sessionState))
                    .frame(width: 30, height: 30)
                    .background(palette.tint(for: sessionState).opacity(0.14), in: Circle())
            }
            .padding(.horizontal, 12)
        }
        #else
        baseTabs
        #endif
    }
}

struct LabPhoneProfileSheetScreen: View {
    @Environment(\.colorScheme) private var colorScheme
    private var palette: LabPalette { .target(colorScheme: colorScheme) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Capsule()
                .fill(palette.textTertiary.opacity(0.4))
                .frame(width: 36, height: 4)
                .frame(maxWidth: .infinity)
                .padding(.top, 8)

            HStack {
                Text("Profils de concentration")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)
                Spacer()
                Text("Fermer")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.identityBlue)
            }

            ForEach(LabFixtures.profiles) { profile in
                LabCardSurface(palette: palette, cornerRadius: 14, padding: 14) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(profile.name)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(palette.textPrimary)
                                if profile.isPreferred {
                                    Image(systemName: "star.fill")
                                        .font(.caption2)
                                        .foregroundStyle(palette.attentionAmber)
                                }
                            }
                            Text("\(profile.focusMinutes) min concentration · \(profile.breakMinutes) min pause")
                                .font(.caption)
                                .foregroundStyle(palette.textSecondary)
                        }
                        Spacer()
                        Text("Appliquer")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(profile.isPreferred ? .white : palette.identityBlue)
                            .padding(.horizontal, 12)
                            .frame(minHeight: 34)
                            .background(profile.isPreferred ? palette.actionPrimaryFill : palette.identityBlue.opacity(0.11), in: Capsule())
                    }
                }
            }
            Spacer()
        }
        .padding(.horizontal, 20)
        .background(palette.canvas)
    }
}

// MARK: - 2. iPadOS Adaptive Layout (Width-Driven: Narrow, Medium, Expanded)

struct LabPadAdaptiveView: View {
    @Environment(\.colorScheme) private var colorScheme
    let domain: LabMacSection
    let sessionState: LabSessionState

    private var palette: LabPalette { .target(colorScheme: colorScheme) }

    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            if w <= 520 {
                // Narrow multitasking window -> clean iOS-like single column preserving selection & draft
                Group {
                    switch domain {
                    case .focus: LabPhoneFocusScreen(state: sessionState)
                    case .tasks: LabPhoneTasksScreen()
                    case .history: LabPhoneHistoryScreen(subtab: .overview)
                    case .settings: LabPhoneSettingsScreen()
                    }
                }
            } else if w <= 900 {
                // Medium window -> 2-column split (content + contextual preparation/detail)
                HStack(spacing: 0) {
                    switch domain {
                    case .focus:
                        LabPhoneFocusScreen(state: sessionState)
                            .frame(maxWidth: .infinity)
                        Rectangle().fill(palette.border).frame(width: 0.75)
                        padPreparationColumn
                            .frame(width: 280)
                    case .tasks:
                        LabPhoneTasksScreen()
                            .frame(maxWidth: .infinity)
                        Rectangle().fill(palette.border).frame(width: 0.75)
                        padTaskDetailColumn
                            .frame(width: 290)
                    case .history, .settings:
                        LabMacHistoryView(subtab: .overview)
                    }
                }
                .background(palette.canvas)
            } else {
                // Expanded window -> full 3-zone adaptive iPad workspace
                switch domain {
                case .focus:
                    LabMacFocusWorkspace(mode: .extended, state: sessionState)
                case .tasks:
                    LabMacTasksView()
                case .history:
                    LabMacHistoryView(subtab: .overview)
                case .settings:
                    LabMacSettingsView()
                }
            }
        }
    }

    private var padPreparationColumn: some View {
        VStack(alignment: .leading, spacing: 14) {
            LabSectionLabel(title: "Préparation contextuelle", palette: palette)
            ForEach(LabFixtures.profiles.prefix(2)) { prof in
                LabCardSurface(palette: palette, cornerRadius: 12, padding: 12) {
                    HStack {
                        Text(prof.name)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.textPrimary)
                        Spacer()
                        Text("\(prof.focusMinutes)/\(prof.breakMinutes)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(palette.textSecondary)
                    }
                }
            }
            LabSectionLabel(title: "File suggérée", palette: palette)
            ForEach(LabFixtures.tasks.prefix(3)) { task in
                Text(task.title)
                    .font(.caption)
                    .foregroundStyle(palette.textPrimary)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: 10))
            }
            Spacer()
        }
        .padding(16)
        .background(palette.surfaceSecondary.opacity(0.35))
    }

    private var padTaskDetailColumn: some View {
        VStack(alignment: .leading, spacing: 14) {
            LabSectionLabel(title: "Détail", palette: palette)
            Text(LabFixtures.tasks[0].title)
                .font(.headline)
                .foregroundStyle(palette.textPrimary)
            Text("Architecture iOS · 2/4 sessions")
                .font(.caption)
                .foregroundStyle(palette.textSecondary)
            LabPrimaryActionPill(title: "Préparer", symbol: "timer", fill: palette.actionPrimaryFill, minHeight: 44, fullWidth: true)
            Spacer()
        }
        .padding(16)
        .background(palette.surfacePrimary)
    }
}

// MARK: - iPhone & iPad Previews for DS-004 Verification

#Preview("01 · iPhone Focus Prêt (Tab Shell)") {
    LabPhoneTabShell(selectedTab: .focus, sessionState: .ready)
}

#Preview("02 · iPhone Focus Actif (Dark)") {
    LabPhoneTabShell(selectedTab: .focus, sessionState: .focusing)
        .preferredColorScheme(.dark)
}

#Preview("03 · iPhone Focus Suspendu") {
    LabPhoneFocusScreen(state: .focusPaused)
}

#Preview("04 · iPhone Pause Récupération") {
    LabPhoneFocusScreen(state: .takingBreak)
}

#Preview("05 · iPhone Immersion (Dark)") {
    LabPhoneFocusScreen(state: .focusing, immersion: true)
        .preferredColorScheme(.dark)
}

#Preview("06 · iPhone Tâches + Accessoire TabBar") {
    LabPhoneTabShell(selectedTab: .tasks, sessionState: .focusing)
}

#Preview("07 · iPhone Historique Bilan") {
    LabPhoneTabShell(selectedTab: .history, sessionState: .ready)
}

#Preview("08 · iPhone Réglages") {
    LabPhoneTabShell(selectedTab: .settings, sessionState: .ready)
}

#Preview("09 · iPhone Profils Sheet") {
    LabPhoneProfileSheetScreen()
}

#Preview("10 · iPhone Erreur Calendrier") {
    LabPhoneFocusScreen(state: .ready, showErrorBanner: true)
}

#Preview("11 · iPhone AX5 Reflow") {
    LabPhoneFocusScreen(state: .focusing)
        .environment(\.dynamicTypeSize, .accessibility5)
}

#Preview("12 · iPhone Titre Emoji Long + Contraste") {
    LabPhoneFocusScreen(state: .focusing, increasedContrast: true, customTitle: LabFixtures.longEmojiTitle)
}

#Preview("13 · iPhone Allemand (de)") {
    LabPhoneFocusScreen(state: .focusing, customTitle: LabFixtures.germanTitle)
        .environment(\.locale, Locale(identifier: "de"))
}

#Preview("14 · iPhone Chinois Simplifié (zh-Hans)") {
    LabPhoneFocusScreen(state: .focusing, customTitle: LabFixtures.chineseTitle)
        .environment(\.locale, Locale(identifier: "zh-Hans"))
}

#Preview("15 · iPadOS Adaptatif Étendu (Focus)") {
    LabPadAdaptiveView(domain: .focus, sessionState: .ready)
}

#Preview("16 · iPadOS Adaptatif Étroit (Split View 400pt)") {
    LabPadAdaptiveView(domain: .tasks, sessionState: .focusing)
        .frame(width: 400, height: 900)
}
#endif
