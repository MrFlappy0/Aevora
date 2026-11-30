#if DEBUG
import SwiftUI

// MARK: - 1. Signature Dial Calibration Showcase

struct LabDialShowcaseBoard: View {
    @Environment(\.colorScheme) private var colorScheme
    var increasedContrast: Bool = false

    private var palette: LabPalette {
        .target(colorScheme: colorScheme, increasedContrast: increasedContrast)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Aevora — Cadran signature (300°)")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(palette.textPrimary)
                    Text("Synthèse Quiet Intelligence × Pure Precision · Zéro halo permanent")
                        .font(.caption)
                        .foregroundStyle(palette.textSecondary)
                }
                Spacer()
                LabStatusPill(text: "Échelle 1–180 min", symbol: "dial.medium", tint: palette.identityBlue, palette: palette)
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)], spacing: 16) {
                dialCell(title: "Prêt · 25 min", state: .ready, sec: 25 * 60, min: 25, prog: 1, sub: "Tourner pour ajuster", ap: "25 MIN")
                dialCell(title: "Prêt · 90 min", state: .ready, sec: 90 * 60, min: 90, prog: 1, sub: "Échelle 60–180 min", ap: "90 MIN")
                dialCell(title: "Prêt · 180 min", state: .ready, sec: 180 * 60, min: 180, prog: 1, sub: "Plafond 3 h", ap: "180 MIN")
                dialCell(title: "Concentration", state: .focusing, sec: 1125, min: 25, prog: 0.75, sub: "Fin à 15:11", ap: "CYCLE 2/4")
                dialCell(title: "Suspendue", state: .focusPaused, sec: 860, min: 25, prog: 0.57, sub: "Temps figé", ap: "SUSPENDU")
                dialCell(title: "Pause prête", state: .breakReady, sec: 300, min: 5, prog: 1.0, sub: "Récupération prête", ap: "5 MIN")
                dialCell(title: "Pause active", state: .takingBreak, sec: 210, min: 5, prog: 0.70, sub: "Fin à 15:17", ap: "PAUSE")
                dialCell(title: "Save en attente", state: .pendingSave, sec: 0, min: 25, prog: 0.0, sub: "Réessai requis", ap: "ATTENTE")
            }
        }
        .padding(24)
        .background(palette.canvas)
    }

    private func dialCell(title: String, state: LabSessionState, sec: Int, min: Int, prog: Double, sub: String, ap: String) -> some View {
        LabCardSurface(palette: palette, cornerRadius: 16, padding: 14) {
            VStack(spacing: 10) {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.textSecondary)
                    .lineLimit(1)
                LabSignatureDial(
                    direction: .quietIntelligence,
                    palette: palette,
                    state: state,
                    displayedSeconds: sec,
                    totalMinutes: min,
                    activeProgress: prog,
                    subtitleText: sub,
                    apertureLabel: ap,
                    diameter: 168
                )
            }
            .frame(maxWidth: .infinity)
        }
    }
}

// MARK: - 2. macOS Focus Workspace (Compact 480x440, Standard 900x700, Extended 1180x760, Immersion)

enum LabMacWorkspaceMode: String {
    case compact, standard, extended, immersion
}

enum LabMacSection: String, CaseIterable {
    case focus = "Concentration"
    case tasks = "Tâches"
    case history = "Historique"
    case settings = "Réglages"

    var symbol: String {
        switch self {
        case .focus: return "timer"
        case .tasks: return "checklist"
        case .history: return "clock"
        case .settings: return "gearshape"
        }
    }
}

struct LabMacSidebar: View {
    let activeSection: LabMacSection
    let palette: LabPalette

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 7)
                    .fill(palette.identityBlue)
                    .frame(width: 22, height: 22)
                    .overlay {
                        Image(systemName: "timer")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                Text("Aevora")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)
                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.top, 18)
            .padding(.bottom, 16)

            VStack(spacing: 3) {
                ForEach(LabMacSection.allCases, id: \.self) { section in
                    let selected = section == activeSection
                    HStack(spacing: 9) {
                        Image(systemName: section.symbol)
                            .font(.subheadline.weight(selected ? .semibold : .regular))
                            .foregroundStyle(selected ? palette.identityBlue : palette.textSecondary)
                            .frame(width: 18)
                        Text(section.rawValue)
                            .font(.subheadline.weight(selected ? .semibold : .regular))
                            .foregroundStyle(selected ? palette.textPrimary : palette.textSecondary)
                        Spacer()
                        if section == .tasks {
                            Text("4")
                                .font(.caption2.weight(.medium).monospacedDigit())
                                .foregroundStyle(palette.textSecondary)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(palette.textPrimary.opacity(0.06), in: Capsule())
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(selected ? palette.identityBlue.opacity(palette.isDark ? 0.16 : 0.10) : .clear, in: RoundedRectangle(cornerRadius: 8))
                }
            }
            .padding(.horizontal, 10)

            Spacer()

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Aujourd’hui")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.textSecondary)
                    Spacer()
                    Text("1 h 40 / 2 h")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(palette.textPrimary)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(palette.textPrimary.opacity(0.08))
                        Capsule().fill(palette.identityBlue).frame(width: geo.size.width * 0.83)
                    }
                }
                .frame(height: 5)
                Text("4 sessions · Architecture iOS")
                    .font(.caption2)
                    .foregroundStyle(palette.textTertiary)
                    .lineLimit(1)
            }
            .padding(12)
            .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: 12))
            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(palette.border, lineWidth: 0.75) }
            .padding(12)
        }
        .frame(width: 204)
        .background(palette.surfaceSecondary.opacity(0.45))
    }
}

struct LabMacFocusWorkspace: View {
    @Environment(\.colorScheme) private var colorScheme
    let mode: LabMacWorkspaceMode
    let state: LabSessionState
    var increasedContrast: Bool = false
    var reduceTransparency: Bool = false
    var titleOverride: String? = nil

    private var palette: LabPalette {
        .target(colorScheme: colorScheme, increasedContrast: increasedContrast, reduceTransparency: reduceTransparency)
    }

    var body: some View {
        Group {
            switch mode {
            case .compact:
                compactLayout
            case .immersion:
                immersionLayout
            case .standard, .extended:
                desktopLayout
            }
        }
        .background(palette.canvas)
    }

    private var desktopLayout: some View {
        HStack(spacing: 0) {
            LabMacSidebar(activeSection: .focus, palette: palette)
            Rectangle().fill(palette.border).frame(width: 0.75)
            VStack(spacing: 0) {
                toolbar
                Rectangle().fill(palette.border).frame(height: 0.75)
                HStack(spacing: 0) {
                    focusStage(dialDiameter: mode == .extended ? 286 : 248)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    if state == .ready || mode == .extended {
                        Rectangle().fill(palette.border).frame(width: 0.75)
                        inspectorColumn
                            .frame(width: mode == .extended ? 316 : 288)
                    }
                }
            }
        }
    }

    private var compactLayout: some View {
        VStack(spacing: 14) {
            HStack {
                LabStatusPill(text: stateLabel, symbol: stateSymbol, tint: palette.tint(for: state), palette: palette)
                Spacer()
                HStack(spacing: 8) {
                    Image(systemName: "slider.horizontal.3")
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                }
                .font(.subheadline)
                .foregroundStyle(palette.textSecondary)
            }

            Text(activeTitle)
                .font(.headline)
                .foregroundStyle(palette.textPrimary)
                .lineLimit(1)

            LabSignatureDial(
                direction: .quietIntelligence,
                palette: palette,
                state: state,
                displayedSeconds: displayedSeconds,
                totalMinutes: totalMinutes,
                activeProgress: activeProgress,
                subtitleText: dialSubtitle,
                apertureLabel: apertureText,
                diameter: 186
            )

            HStack(spacing: 8) {
                LabPrimaryActionPill(title: primaryActionTitle, symbol: primaryActionSymbol, fill: palette.actionFill(for: state), minHeight: 38, fullWidth: true)
                if state == .focusing || state == .focusPaused {
                    LabSecondaryActionPill(title: "+5", palette: palette, minHeight: 38)
                    LabSecondaryActionPill(title: "Fin", palette: palette, minHeight: 38)
                }
            }

            HStack(spacing: 8) {
                Label("25 min · Travail profond", systemImage: "slider.horizontal.3")
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
                Spacer()
                Text("1 h 40 / 2 h")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(palette.textTertiary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: 10))
            .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(palette.border, lineWidth: 0.75) }
        }
        .padding(18)
    }

    private var immersionLayout: some View {
        VStack(spacing: 0) {
            HStack {
                LabStatusPill(text: stateLabel, symbol: stateSymbol, tint: palette.tint(for: state), palette: palette, uppercase: true)
                Spacer()
                HStack(spacing: 6) {
                    Image(systemName: "arrow.down.right.and.arrow.up.left")
                    Text("Quitter l’immersion")
                }
                .font(.caption.weight(.medium))
                .foregroundStyle(palette.textSecondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .labFloatingChrome(palette, in: Capsule())
            }
            .padding(22)

            Spacer()

            VStack(spacing: 24) {
                Text(activeTitle)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)

                LabSignatureDial(
                    direction: .quietIntelligence,
                    palette: palette,
                    state: state,
                    displayedSeconds: displayedSeconds,
                    totalMinutes: totalMinutes,
                    activeProgress: activeProgress,
                    subtitleText: dialSubtitle,
                    apertureLabel: apertureText,
                    diameter: 304
                )

                HStack(spacing: 12) {
                    LabPrimaryActionPill(title: primaryActionTitle, symbol: primaryActionSymbol, fill: palette.actionFill(for: state))
                    LabSecondaryActionPill(title: "+5 min", palette: palette)
                    LabSecondaryActionPill(title: "Terminer", palette: palette)
                }
            }

            Spacer()

            Text("Échap pour quitter l’immersion · Aucune distraction secondaire")
                .font(.caption)
                .foregroundStyle(palette.textTertiary)
                .padding(.bottom, 18)
        }
    }

    private var toolbar: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 1) {
                Text(toolbarTitle)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)
                Text("Cycle 2 sur 4 · Pause courte 5 min ensuite")
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
            }
            Spacer()
            HStack(spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "slider.horizontal.3")
                    Text("Travail profond")
                }
                .font(.caption.weight(.medium))
                .foregroundStyle(palette.textPrimary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(palette.surfaceSecondary, in: Capsule())

                ForEach(["macwindow.on.rectangle", "arrow.up.left.and.arrow.down.right"], id: \.self) { sym in
                    Image(systemName: sym)
                        .font(.subheadline)
                        .foregroundStyle(palette.textSecondary)
                        .frame(width: 30, height: 30)
                        .background(palette.surfaceSecondary, in: Circle())
                }
            }
        }
        .padding(.horizontal, 20)
        .frame(height: 52)
        .background(palette.surfacePrimary.opacity(0.85))
    }

    private func focusStage(dialDiameter: CGFloat) -> some View {
        VStack(spacing: 22) {
            VStack(spacing: 6) {
                LabStatusPill(text: contextBadgeText, symbol: stateSymbol, tint: palette.tint(for: state), palette: palette, uppercase: true)

                Text(activeTitle)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .frame(maxWidth: 380)
            }

            LabSignatureDial(
                direction: .quietIntelligence,
                palette: palette,
                state: state,
                displayedSeconds: displayedSeconds,
                totalMinutes: totalMinutes,
                activeProgress: activeProgress,
                subtitleText: dialSubtitle,
                apertureLabel: apertureText,
                diameter: dialDiameter
            )

            HStack(spacing: 12) {
                LabPrimaryActionPill(title: primaryActionTitle, symbol: primaryActionSymbol, fill: palette.actionFill(for: state))

                if state == .focusing {
                    LabSecondaryActionPill(title: "+5 min", palette: palette)
                    LabSecondaryActionPill(title: "Terminer", palette: palette)
                } else if state == .focusPaused {
                    LabSecondaryActionPill(title: "Ajuster", symbol: "minus.forwardslash.plus", palette: palette)
                    LabSecondaryActionPill(title: "+5 min", palette: palette)
                    LabSecondaryActionPill(title: "Terminer", palette: palette)
                } else if state == .takingBreak {
                    LabSecondaryActionPill(title: "Passer la pause", palette: palette)
                }
            }

            if mode == .extended && state == .ready {
                LabRemoteSessionBanner(
                    deviceName: "iPhone de Théo",
                    phaseLabel: "Concentration active",
                    estimatedRemaining: "~14 min",
                    freshnessText: "Reçu il y a 1 min",
                    isUncertain: false,
                    palette: palette
                )
                .frame(maxWidth: 420)
            }
        }
        .padding(24)
    }

    private var inspectorColumn: some View {
        VStack(alignment: .leading, spacing: 16) {
            LabSectionLabel(title: state == .ready ? "Préparation" : "Contexte de session", palette: palette)

            if state == .ready {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Durée (1–180 min)")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(palette.textSecondary)
                    HStack(spacing: 6) {
                        ForEach(LabFixtures.presets, id: \.self) { m in
                            let sel = m == 25
                            Text("\(m)")
                                .font(.subheadline.weight(sel ? .semibold : .medium).monospacedDigit())
                                .foregroundStyle(sel ? .white : palette.textPrimary)
                                .frame(maxWidth: .infinity, minHeight: 32)
                                .background(sel ? palette.actionPrimaryFill : palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: 8))
                        }
                    }
                }

                Rectangle().fill(palette.border).frame(height: 0.75)

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Profil")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(palette.textSecondary)
                        Spacer()
                        Text("Gérer")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(palette.identityBlue)
                    }
                    HStack(spacing: 8) {
                        Image(systemName: "star.fill")
                            .font(.caption2)
                            .foregroundStyle(palette.attentionAmber)
                        Text("Travail profond")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.textPrimary)
                        Spacer()
                        Text("50 / 10 min")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(palette.textSecondary)
                    }
                    .padding(10)
                    .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: 10))
                }

                Rectangle().fill(palette.border).frame(height: 0.75)

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Tâche liée & file")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(palette.textSecondary)
                        Spacer()
                        Text("Détacher")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(palette.textSecondary)
                    }
                    HStack(spacing: 6) {
                        Image(systemName: "magnifyingglass")
                            .font(.caption)
                            .foregroundStyle(palette.textTertiary)
                        Text("Rechercher ou saisir un titre…")
                            .font(.caption)
                            .foregroundStyle(palette.textTertiary)
                        Spacer()
                    }
                    .padding(9)
                    .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: 8))

                    ForEach(LabFixtures.tasks.prefix(3)) { task in
                        let sel = task.id == LabFixtures.tasks[0].id
                        HStack(spacing: 8) {
                            Image(systemName: sel ? "record.circle.fill" : "circle")
                                .font(.caption)
                                .foregroundStyle(sel ? palette.identityBlue : palette.textTertiary)
                            Text(task.title)
                                .font(.caption.weight(sel ? .semibold : .regular))
                                .foregroundStyle(palette.textPrimary)
                                .lineLimit(1)
                            Spacer()
                            Text("\(task.completedSessions)/\(task.estimatedSessions)")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(palette.textTertiary)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(sel ? palette.identityBlue.opacity(0.09) : .clear, in: RoundedRectangle(cornerRadius: 7))
                    }
                }
            } else {
                LabCardSurface(palette: palette, cornerRadius: 12, padding: 12) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Attribution verrouillée")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(palette.textSecondary)
                        Text(activeTitle)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.textPrimary)
                        Text("Architecture iOS · Session 3 sur 4")
                            .font(.caption)
                            .foregroundStyle(palette.textSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                LabCardSurface(palette: palette, cornerRadius: 12, padding: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Rythme du cycle")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(palette.textSecondary)
                        Text("25 min concentration → 5 min pause")
                            .font(.caption)
                            .foregroundStyle(palette.textPrimary)
                        Text("Calendrier : synchronisation active")
                            .font(.caption2)
                            .foregroundStyle(palette.textTertiary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            Spacer()

            HStack(spacing: 8) {
                Image(systemName: "circle.grid.2x2")
                    .font(.caption)
                    .foregroundStyle(palette.identityBlue)
                Text("Raccourci : ⌘↩ pour \(primaryActionTitle.lowercased())")
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: 10))
        }
        .padding(18)
        .background(palette.surfacePrimary)
    }

    private var activeTitle: String {
        if let titleOverride { return titleOverride }
        if state == .takingBreak || state == .breakReady { return "Pause de récupération" }
        return LabFixtures.tasks[0].title
    }

    private var stateLabel: String {
        switch state {
        case .ready: return "Prêt"
        case .focusing: return "Concentration"
        case .focusPaused: return "Concentration suspendue"
        case .breakReady: return "Pause prête"
        case .takingBreak: return "Pause de récupération"
        case .pendingSave: return "Enregistrement en attente"
        }
    }

    private var toolbarTitle: String {
        state == .ready ? "Concentration" : stateLabel
    }

    private var contextBadgeText: String {
        switch state {
        case .ready: return "Tâche liée · Architecture iOS"
        case .focusing: return "En cours · Architecture iOS"
        case .focusPaused: return "Concentration suspendue · Temps figé"
        case .breakReady: return "Session sauvegardée · 25 min"
        case .takingBreak: return "Pause de récupération · Sans enregistrement"
        case .pendingSave: return "Enregistrement en attente"
        }
    }

    private var stateSymbol: String {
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

    private var totalMinutes: Int {
        (state == .breakReady || state == .takingBreak) ? 5 : 25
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
        case .ready: return "Tourner ou saisir la durée"
        case .focusing: return "Fin à 15:11"
        case .focusPaused: return "Concentration suspendue"
        case .breakReady: return "Pause recommandée prête"
        case .takingBreak: return "Fin de pause à 15:17"
        case .pendingSave: return "Réessai d’enregistrement requis"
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

    private var primaryActionTitle: String {
        switch state {
        case .ready: return "Démarrer"
        case .focusing: return "Suspendre"
        case .focusPaused: return "Reprendre"
        case .breakReady: return "Commencer la pause"
        case .takingBreak: return "Suspendre la pause"
        case .pendingSave: return "Réessayer"
        }
    }

    private var primaryActionSymbol: String {
        switch state {
        case .ready, .focusPaused, .breakReady: return "play.fill"
        case .focusing, .takingBreak: return "pause.fill"
        case .pendingSave: return "arrow.clockwise"
        }
    }
}

// MARK: - 3. macOS Tasks & Projects Workspace (960x680)

struct LabMacTasksView: View {
    @Environment(\.colorScheme) private var colorScheme
    var emptyFiltered: Bool = false
    var useLongTitles: Bool = false

    private var palette: LabPalette { .target(colorScheme: colorScheme) }

    var body: some View {
        HStack(spacing: 0) {
            LabMacSidebar(activeSection: .tasks, palette: palette)
            Rectangle().fill(palette.border).frame(width: 0.75)

            VStack(spacing: 0) {
                // Native macOS Tasks Toolbar
                HStack(spacing: 12) {
                    Text("Tâches & Projets")
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(palette.textPrimary)

                    HStack(spacing: 6) {
                        ForEach(["Toutes", "Actives", "Architecture iOS", "Sans projet", "Terminées"], id: \.self) { f in
                            let sel = f == (emptyFiltered ? "Sans projet" : "Toutes")
                            Text(f)
                                .font(.caption.weight(sel ? .semibold : .medium))
                                .foregroundStyle(sel ? .white : palette.textSecondary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(sel ? palette.identityBlue : palette.surfaceSecondary, in: Capsule())
                        }
                    }

                    Spacer()

                    HStack(spacing: 6) {
                        Image(systemName: "magnifyingglass")
                            .font(.caption)
                            .foregroundStyle(palette.textTertiary)
                        Text(emptyFiltered ? "archive-inexistante" : "Rechercher…")
                            .font(.caption)
                            .foregroundStyle(emptyFiltered ? palette.textPrimary : palette.textTertiary)
                        Spacer()
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .frame(width: 170)
                    .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: 8))

                    Text("+ Nouvelle tâche")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(palette.actionPrimaryFill, in: Capsule())
                }
                .padding(.horizontal, 20)
                .frame(height: 52)
                .background(palette.surfacePrimary.opacity(0.85))

                Rectangle().fill(palette.border).frame(height: 0.75)

                HStack(spacing: 0) {
                    // Task List Column
                    ScrollView {
                        if emptyFiltered {
                            LabEmptyOrErrorPanel(
                                symbol: "line.3.horizontal.decrease.circle",
                                title: "Aucun résultat pour ce filtre",
                                message: "Aucune tâche ne correspond à « archive-inexistante » dans Sans projet.",
                                primaryActionTitle: "Effacer les filtres",
                                secondaryActionTitle: "Créer une tâche",
                                tint: palette.identityBlue,
                                palette: palette
                            )
                            .padding(24)
                        } else {
                            VStack(spacing: 8) {
                                ForEach(Array(LabFixtures.tasks.enumerated()), id: \.element.id) { index, task in
                                    taskRow(task, selected: index == 0)
                                }
                            }
                            .padding(18)
                        }
                    }
                    .frame(maxWidth: .infinity)

                    if !emptyFiltered {
                        Rectangle().fill(palette.border).frame(width: 0.75)
                        taskInspector
                            .frame(width: 296)
                    }
                }
            }
        }
        .background(palette.canvas)
    }

    private func taskRow(_ task: LabFixtures.Task, selected: Bool) -> some View {
        let project = LabFixtures.projects.first(where: { $0.id == task.projectID })
        let titleText = (useLongTitles && selected) ? LabFixtures.longEmojiTitle : task.title
        return HStack(spacing: 12) {
            Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                .font(.body)
                .foregroundStyle(task.isCompleted ? palette.recoveryGreen : (selected ? palette.identityBlue : palette.textTertiary))

            VStack(alignment: .leading, spacing: 3) {
                Text(titleText)
                    .font(.subheadline.weight(selected ? .semibold : .medium))
                    .foregroundStyle(task.isCompleted ? palette.textSecondary : palette.textPrimary)
                    .strikethrough(task.isCompleted)
                HStack(spacing: 8) {
                    Text(project?.name ?? "Sans projet")
                        .font(.caption)
                        .foregroundStyle(project != nil ? palette.identityBlue : palette.textTertiary)
                    Text("·")
                        .foregroundStyle(palette.textTertiary)
                    Text("\(task.completedSessions) / \(task.estimatedSessions) sessions")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(palette.textSecondary)
                }
            }
            Spacer()
            if !task.isCompleted {
                Text("Préparer")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(selected ? .white : palette.identityBlue)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(selected ? palette.actionPrimaryFill : palette.identityBlue.opacity(0.10), in: Capsule())
            }
        }
        .padding(12)
        .background(selected ? palette.identityBlue.opacity(palette.isDark ? 0.14 : 0.07) : palette.surfacePrimary, in: RoundedRectangle(cornerRadius: 12))
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(selected ? palette.identityBlue.opacity(0.45) : palette.border, lineWidth: selected ? 1.25 : 0.75)
        }
    }

    private var taskInspector: some View {
        let task = LabFixtures.tasks[0]
        return VStack(alignment: .leading, spacing: 16) {
            LabSectionLabel(title: "Détails de la tâche", palette: palette)

            Text(useLongTitles ? LabFixtures.longEmojiTitle : task.title)
                .font(.headline)
                .foregroundStyle(palette.textPrimary)

            VStack(alignment: .leading, spacing: 10) {
                detailRow("Projet", value: "Architecture iOS")
                detailRow("Sessions réalisées", value: "\(task.completedSessions) sur \(task.estimatedSessions) estimées")
                detailRow("Statut", value: "En cours · Préparable sans départ")
            }
            .padding(12)
            .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: 12))

            VStack(spacing: 8) {
                LabPrimaryActionPill(title: "Préparer dans Focus", symbol: "timer", fill: palette.actionPrimaryFill, minHeight: 38, fullWidth: true)
                HStack(spacing: 8) {
                    LabSecondaryActionPill(title: "Renommer", palette: palette, minHeight: 34)
                    LabSecondaryActionPill(title: "Terminer", palette: palette, minHeight: 34)
                }
            }

            Rectangle().fill(palette.border).frame(height: 0.75)

            VStack(alignment: .leading, spacing: 8) {
                LabSectionLabel(title: "Projets (3)", palette: palette)
                ForEach(LabFixtures.projects) { proj in
                    HStack {
                        Circle().fill(palette.identityBlue).frame(width: 7, height: 7)
                        Text(proj.name)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(palette.textPrimary)
                        Spacer()
                        Text("Archive locale")
                            .font(.caption2)
                            .foregroundStyle(palette.textTertiary)
                    }
                    .padding(.vertical, 3)
                }
            }

            Spacer()

            Text("Clavier : ↑/↓ sélectionner · ⌘P préparer · ⌫ archiver")
                .font(.caption2)
                .foregroundStyle(palette.textTertiary)
        }
        .padding(18)
        .background(palette.surfacePrimary)
    }

    private func detailRow(_ label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(palette.textTertiary)
            Text(value)
                .font(.caption.weight(.medium))
                .foregroundStyle(palette.textPrimary)
        }
    }
}

// MARK: - 4. macOS History Overview (Bilan) & Sessions (1040x740)

enum LabHistorySubtab: String {
    case overview = "Bilan"
    case sessions = "Sessions"
}

struct LabMacHistoryView: View {
    @Environment(\.colorScheme) private var colorScheme
    let subtab: LabHistorySubtab
    var emptyFiltered: Bool = false

    private var palette: LabPalette { .target(colorScheme: colorScheme) }

    var body: some View {
        HStack(spacing: 0) {
            LabMacSidebar(activeSection: .history, palette: palette)
            Rectangle().fill(palette.border).frame(width: 0.75)

            VStack(spacing: 0) {
                toolbar
                Rectangle().fill(palette.border).frame(height: 0.75)

                if subtab == .overview {
                    overviewContent
                } else {
                    sessionsContent
                }
            }
        }
        .background(palette.canvas)
    }

    private var toolbar: some View {
        HStack(spacing: 12) {
            // Segmented Bilan / Sessions
            HStack(spacing: 2) {
                ForEach([LabHistorySubtab.overview, .sessions], id: \.self) { tab in
                    let sel = tab == subtab
                    Text(tab.rawValue)
                        .font(.caption.weight(sel ? .semibold : .medium))
                        .foregroundStyle(sel ? palette.textPrimary : palette.textSecondary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 5)
                        .background(sel ? palette.surfacePrimary : .clear, in: RoundedRectangle(cornerRadius: 7))
                }
            }
            .padding(3)
            .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: 9))

            Spacer()

            HStack(spacing: 6) {
                ForEach(["7 jours", "30 jours", "2026"], id: \.self) { p in
                    let sel = p == "7 jours"
                    Text(p)
                        .font(.caption.weight(sel ? .semibold : .medium))
                        .foregroundStyle(sel ? .white : palette.textSecondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(sel ? palette.identityBlue : palette.surfaceSecondary, in: Capsule())
                }
            }

            if subtab == .sessions {
                HStack(spacing: 6) {
                    Image(systemName: "square.and.arrow.up")
                    Text("Exporter CSV")
                }
                .font(.caption.weight(.medium))
                .foregroundStyle(palette.textPrimary)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(palette.surfaceSecondary, in: Capsule())
            }
        }
        .padding(.horizontal, 20)
        .frame(height: 52)
        .background(palette.surfacePrimary.opacity(0.85))
    }

    private var overviewContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                // Independent Today Banner + Weekly Goal
                HStack(spacing: 14) {
                    LabCardSurface(palette: palette, cornerRadius: 14, padding: 14) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                LabSectionLabel(title: "Aujourd’hui (indépendant des filtres)", palette: palette)
                                Text("1 h 40")
                                    .font(.title.weight(.semibold).monospacedDigit())
                                    .foregroundStyle(palette.textPrimary)
                                Text("4 sessions enregistrées · Objectif quotidien 2 h")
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
                                    .font(.caption.weight(.semibold).monospacedDigit())
                                    .foregroundStyle(palette.textPrimary)
                            }
                            .frame(width: 52, height: 52)
                        }
                    }

                    LabCardSurface(palette: palette, cornerRadius: 14, padding: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            LabSectionLabel(title: "Période · 7 derniers jours", palette: palette)
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                Text("7 h 45")
                                    .font(.title.weight(.semibold).monospacedDigit())
                                    .foregroundStyle(palette.textPrimary)
                                Text("Moyenne 1 h 06 / jour · +12 % vs semaine précédente")
                                    .font(.caption)
                                    .foregroundStyle(palette.textSecondary)
                            }
                            Text("Rythme dominant : matinée (09 h – 12 h) · Médiane 25 min")
                                .font(.caption)
                                .foregroundStyle(palette.textTertiary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                // Chart + Project Breakdown
                HStack(alignment: .top, spacing: 14) {
                    LabCardSurface(palette: palette, cornerRadius: 14, padding: 16) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("Temps de concentration quotidien (min)")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(palette.textPrimary)
                                Spacer()
                                Text("Unité : minutes")
                                    .font(.caption2)
                                    .foregroundStyle(palette.textTertiary)
                            }
                            HStack(alignment: .bottom, spacing: 12) {
                                ForEach(LabFixtures.last7DaysMinutes, id: \.label) { item in
                                    VStack(spacing: 6) {
                                        Text("\(item.minutes)")
                                            .font(.caption2.monospacedDigit())
                                            .foregroundStyle(palette.textSecondary)
                                        RoundedRectangle(cornerRadius: 5)
                                            .fill(palette.identityBlue)
                                            .frame(height: max(12, CGFloat(item.minutes) * 0.9))
                                        Text(item.label)
                                            .font(.caption2.weight(.medium))
                                            .foregroundStyle(palette.textSecondary)
                                    }
                                    .frame(maxWidth: .infinity)
                                }
                            }
                            .frame(height: 164, alignment: .bottom)
                        }
                    }

                    LabCardSurface(palette: palette, cornerRadius: 14, padding: 16) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Répartition par projet")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(palette.textPrimary)
                            projectBar("Architecture iOS", minutes: "3 h 45", ratio: 0.48)
                            projectBar("Recherche Design", minutes: "2 h 10", ratio: 0.28)
                            projectBar("Écriture", minutes: "1 h 15", ratio: 0.16)
                            projectBar("Sans projet", minutes: "35 min", ratio: 0.08)
                        }
                    }
                    .frame(width: 280)
                }

                // Activity Heatmap + Accessible Day Selection
                LabCardSurface(palette: palette, cornerRadius: 14, padding: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Calendrier d’activité (2026)")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(palette.textPrimary)
                            Spacer()
                            Text("Sélection : Lun 30 nov · 100 min (4 sessions)")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(palette.identityBlue)
                        }

                        // 20 weeks x 7 days calm grid
                        HStack(spacing: 3.5) {
                            ForEach(0..<20, id: \.self) { week in
                                VStack(spacing: 3.5) {
                                    ForEach(0..<7, id: \.self) { day in
                                        let idx = week * 7 + day
                                        let level = LabFixtures.heatmapYear[idx].level
                                        let isToday = idx == 139
                                        RoundedRectangle(cornerRadius: 2.5)
                                            .fill(heatColor(level: level))
                                            .frame(width: 12, height: 12)
                                            .overlay {
                                                if isToday {
                                                    RoundedRectangle(cornerRadius: 2.5)
                                                        .strokeBorder(palette.textPrimary, lineWidth: 1.5)
                                                }
                                            }
                                    }
                                }
                            }
                            Spacer()
                        }

                        HStack(spacing: 6) {
                            Text("Moins")
                                .font(.caption2)
                                .foregroundStyle(palette.textTertiary)
                            ForEach(0..<5, id: \.self) { lv in
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(heatColor(level: lv))
                                    .frame(width: 10, height: 10)
                            }
                            Text("Plus · Vue tabulaire accessible disponible")
                                .font(.caption2)
                                .foregroundStyle(palette.textTertiary)
                        }
                    }
                }
            }
            .padding(20)
        }
    }

    private var sessionsContent: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    HStack(spacing: 6) {
                        Image(systemName: "magnifyingglass")
                            .font(.caption)
                            .foregroundStyle(palette.textTertiary)
                        Text(emptyFiltered ? "projet-inconnu" : "Filtrer par titre ou projet…")
                            .font(.caption)
                            .foregroundStyle(emptyFiltered ? palette.textPrimary : palette.textTertiary)
                        Spacer()
                    }
                    .padding(8)
                    .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: 8))

                    Text("Corbeille (1)")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(palette.textSecondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(palette.surfaceSecondary, in: Capsule())
                }
                .padding(14)

                if emptyFiltered {
                    LabEmptyOrErrorPanel(
                        symbol: "magnifyingglass",
                        title: "Aucune session trouvée",
                        message: "Le filtre actuel ne correspond à aucune session enregistrée.",
                        primaryActionTitle: "Réinitialiser la recherche",
                        tint: palette.identityBlue,
                        palette: palette
                    )
                    .padding(24)
                    Spacer()
                } else {
                    VStack(spacing: 6) {
                        ForEach(Array(LabFixtures.sampleSessions.filter { !$0.isTrashed }.enumerated()), id: \.element.id) { idx, record in
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(record.title)
                                        .font(.subheadline.weight(idx == 0 ? .semibold : .regular))
                                        .foregroundStyle(palette.textPrimary)
                                        .lineLimit(1)
                                    Text(record.projectName ?? "Sans projet")
                                        .font(.caption)
                                        .foregroundStyle(record.projectName != nil ? palette.identityBlue : palette.textTertiary)
                                }
                                Spacer()
                                Text("\(record.durationMinutes) min")
                                    .font(.subheadline.weight(.medium).monospacedDigit())
                                    .foregroundStyle(palette.textPrimary)
                            }
                            .padding(12)
                            .background(idx == 0 ? palette.identityBlue.opacity(palette.isDark ? 0.14 : 0.08) : palette.surfacePrimary, in: RoundedRectangle(cornerRadius: 10))
                            .overlay {
                                RoundedRectangle(cornerRadius: 10)
                                    .strokeBorder(idx == 0 ? palette.identityBlue.opacity(0.4) : palette.border, lineWidth: 0.75)
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                    Spacer()
                }
            }
            .frame(maxWidth: .infinity)

            if !emptyFiltered {
                Rectangle().fill(palette.border).frame(width: 0.75)
                VStack(alignment: .leading, spacing: 14) {
                    LabSectionLabel(title: "Détail de la session", palette: palette)
                    Text(LabFixtures.sampleSessions[0].title)
                        .font(.headline)
                        .foregroundStyle(palette.textPrimary)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Projet : Architecture iOS")
                        Text("Durée enregistrée : 25 min")
                        Text("Horodatage : 30 nov 2026 à 13:52")
                    }
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
                    HStack(spacing: 8) {
                        LabSecondaryActionPill(title: "Corriger", palette: palette, minHeight: 34)
                        LabSecondaryActionPill(title: "Corbeille", palette: palette, destructive: true, minHeight: 34)
                    }
                    Spacer()
                }
                .padding(18)
                .frame(width: 280)
                .background(palette.surfacePrimary)
            }
        }
    }

    private func projectBar(_ name: String, minutes: String, ratio: Double) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(name)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.textPrimary)
                Spacer()
                Text(minutes)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(palette.textSecondary)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(palette.surfaceSecondary)
                    Capsule().fill(palette.identityBlue).frame(width: geo.size.width * ratio)
                }
            }
            .frame(height: 5)
        }
    }

    private func heatColor(level: Int) -> Color {
        switch level {
        case 0: return palette.surfaceSecondary
        case 1: return palette.identityBlue.opacity(0.22)
        case 2: return palette.identityBlue.opacity(0.45)
        case 3: return palette.identityBlue.opacity(0.72)
        default: return palette.identityBlue
        }
    }
}

// MARK: - 5. macOS Native Settings (760x540)

struct LabMacSettingsView: View {
    @Environment(\.colorScheme) private var colorScheme
    private var palette: LabPalette { .target(colorScheme: colorScheme) }

    private let categories = [
        ("Minuteur & cycles", "timer", true),
        ("Profils & préparation", "slider.horizontal.3", false),
        ("Apparence & langue", "paintbrush", false),
        ("Notifications & Calendrier", "calendar", false),
        ("iCloud & projection", "icloud", false),
        ("Sauvegardes & export", "externaldrive", false),
        ("Surfaces & aide", "macwindow", false)
    ]

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Réglages")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)
                    .padding(.horizontal, 10)
                    .padding(.bottom, 8)
                ForEach(categories, id: \.0) { item in
                    HStack(spacing: 8) {
                        Image(systemName: item.1)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(item.2 ? palette.identityBlue : palette.textSecondary)
                            .frame(width: 16)
                        Text(item.0)
                            .font(.caption.weight(item.2 ? .semibold : .regular))
                            .foregroundStyle(item.2 ? palette.textPrimary : palette.textSecondary)
                        Spacer()
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(item.2 ? palette.identityBlue.opacity(0.12) : .clear, in: RoundedRectangle(cornerRadius: 7))
                }
                Spacer()
            }
            .padding(14)
            .frame(width: 224)
            .background(palette.surfaceSecondary.opacity(0.5))

            Rectangle().fill(palette.border).frame(width: 0.75)

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Minuteur, Calendrier & iCloud")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(palette.textPrimary)

                    // Native Form-style Group 1
                    LabCardSurface(palette: palette, cornerRadius: 12, padding: 14) {
                        VStack(spacing: 10) {
                            settingRow("Durée par défaut", value: "25 minutes")
                            Rectangle().fill(palette.border).frame(height: 0.5)
                            settingRow("Pause courte / longue", value: "5 min · 15 min après 4 cycles")
                            Rectangle().fill(palette.border).frame(height: 0.5)
                            settingRow("Démarrage auto des pauses", value: "Désactivé (départ explicite)")
                        }
                    }

                    // Service Status: Permission Denied Calendar + iCloud Archive vs Projection Separation
                    LabCardSurface(palette: palette, cornerRadius: 12, padding: 14) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Label("Calendrier — Accès refusé", systemImage: "exclamationmark.triangle.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(palette.attentionAmber)
                                Spacer()
                                Text("Ouvrir Réglages Système")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(palette.identityBlue)
                            }
                            Text("Le minuteur reste pleinement utilisable sans autorisation Calendrier.")
                                .font(.caption)
                                .foregroundStyle(palette.textSecondary)
                            Rectangle().fill(palette.border).frame(height: 0.5)
                            HStack {
                                Label("Archive iCloud : Indisponible hors ligne", systemImage: "icloud.slash")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(palette.textPrimary)
                                Spacer()
                                Text("Projection active séparée")
                                    .font(.caption2)
                                    .foregroundStyle(palette.textTertiary)
                            }
                        }
                    }

                    // Local Backup
                    LabCardSurface(palette: palette, cornerRadius: 12, padding: 14) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Sauvegarde locale JSON & CSV")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(palette.textPrimary)
                                Text("Restauration bloquée pendant un enregistrement en attente")
                                    .font(.caption)
                                    .foregroundStyle(palette.textSecondary)
                            }
                            Spacer()
                            LabSecondaryActionPill(title: "Exporter", palette: palette, minHeight: 32)
                        }
                    }
                }
                .padding(20)
            }
        }
        .background(palette.canvas)
    }

    private func settingRow(_ label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(palette.textPrimary)
            Spacer()
            Text(value)
                .font(.caption.weight(.medium))
                .foregroundStyle(palette.textSecondary)
        }
    }
}
#endif
