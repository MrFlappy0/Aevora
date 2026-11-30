#if DEBUG
import SwiftUI
import Charts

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
                    Text("Pure Precision · Pivot 60 min en préparation · Progression linéaire active · Zéro halo permanent")
                        .font(.caption)
                        .foregroundStyle(palette.textSecondary)
                }
                Spacer()
                LabStatusPill(text: "Échelle 1–180 min", symbol: "dial.medium", role: .focus, palette: palette)
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: 4), spacing: 16) {
                dialCell(title: "Prêt · 25 min", state: .ready, sec: 25 * 60, min: 25, prog: 1, sub: "Tourner pour ajuster", ap: "25 MIN")
                dialCell(title: "Prêt · Pivot 60 min", state: .ready, sec: 60 * 60, min: 60, prog: 1, sub: "Pivot 1 h atteint", ap: "60 MIN")
                dialCell(title: "Prêt · 90 min (zone 60–180)", state: .ready, sec: 90 * 60, min: 90, prog: 1, sub: "Échelle étendue", ap: "90 MIN")
                dialCell(title: "Concentration (linéaire)", state: .focusing, sec: 1125, min: 25, prog: 0.75, sub: "Fin à 15:11", ap: "CYCLE 2/4")
                dialCell(title: "Suspendue", state: .focusPaused, sec: 860, min: 25, prog: 0.57, sub: "Temps figé", ap: "SUSPENDU")
                dialCell(title: "Pause prête", state: .breakReady, sec: 300, min: 5, prog: 1.0, sub: "Récupération prête", ap: "5 MIN")
                dialCell(title: "Pause active", state: .takingBreak, sec: 210, min: 5, prog: 0.70, sub: "Fin à 15:17", ap: "PAUSE")
                dialCell(title: "Enregistrement en attente", state: .pendingSave, sec: 0, min: 25, prog: 0.0, sub: "Réessai requis", ap: "ATTENTE")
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
                    diameter: 176
                )
            }
            .frame(maxWidth: .infinity)
        }
    }
}

// MARK: - 2. macOS Focus Workspace (480x440, 900x700, 1180x760, 1380x860, Immersion)

enum LabMacWorkspaceMode: String {
    case compact      // 480 x 440
    case standard     // 900 x 700
    case extended     // 1180 x 760
    case wideExtended // 1380 x 860
    case immersion    // 960 x 680+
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
    var width: CGFloat = 208

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 9) {
                RoundedRectangle(cornerRadius: 7)
                    .fill(palette.buttonFillPrimary)
                    .frame(width: 24, height: 24)
                    .overlay {
                        Image(systemName: "timer")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                Text("Aevora")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 18)
            .padding(.bottom, 16)

            VStack(spacing: 3) {
                ForEach(LabMacSection.allCases, id: \.self) { section in
                    let selected = section == activeSection
                    HStack(spacing: 10) {
                        Image(systemName: section.symbol)
                            .font(.subheadline.weight(selected ? .semibold : .regular))
                            .foregroundStyle(selected ? palette.statusText(for: .focus) : palette.textSecondary)
                            .frame(width: 18)
                        Text(section.rawValue)
                            .font(.subheadline.weight(selected ? .semibold : .regular))
                            .foregroundStyle(palette.textPrimary.opacity(selected ? 1.0 : 0.78))
                        Spacer()
                        if section == .tasks {
                            Text("4")
                                .font(.caption2.weight(.semibold).monospacedDigit())
                                .foregroundStyle(selected ? palette.statusText(for: .focus) : palette.textSecondary)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(selected ? palette.badgeFill(for: .focus) : palette.surfaceSecondary, in: Capsule())
                        }
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 8)
                    .background(selected ? palette.selectedSurfaceFill : .clear, in: RoundedRectangle(cornerRadius: 9))
                    .overlay {
                        if selected && palette.increasedContrast {
                            RoundedRectangle(cornerRadius: 9)
                                .strokeBorder(palette.selectedSurfaceBorder, lineWidth: 1)
                        }
                    }
                }
            }
            .padding(.horizontal, 10)

            Spacer()

            // Today independent telemetry card
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Aujourd’hui")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.textSecondary)
                    Spacer()
                    Text("1 h 40 / 2 h")
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(palette.textPrimary)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(palette.surfaceSecondary)
                        Capsule().fill(palette.ringFocus).frame(width: geo.size.width * 0.83)
                    }
                }
                .frame(height: 5)
                Text("4 sessions · 83 % objectif")
                    .font(.caption2)
                    .foregroundStyle(palette.textTertiary)
                    .lineLimit(1)
            }
            .padding(12)
            .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: 12))
            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(palette.border, lineWidth: 0.75) }
            .padding(12)
        }
        .frame(width: width)
        .background(palette.surfaceSecondary.opacity(0.42))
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

    private var sidebarWidth: CGFloat {
        switch mode {
        case .wideExtended: return 224
        case .extended: return 212
        default: return 204
        }
    }

    private var inspectorWidth: CGFloat {
        switch mode {
        case .wideExtended: return 344
        case .extended: return 318
        default: return 292
        }
    }

    private var stageDialDiameter: CGFloat {
        switch mode {
        case .compact: return 192
        case .standard: return state == .ready ? 276 : 304
        case .extended: return 316
        case .wideExtended: return 344
        case .immersion: return 344
        }
    }

    var body: some View {
        Group {
            switch mode {
            case .compact:
                compactLayout
            case .immersion:
                immersionLayout
            case .standard, .extended, .wideExtended:
                desktopLayout
            }
        }
        .background(palette.canvas)
    }

    private var desktopLayout: some View {
        HStack(spacing: 0) {
            LabMacSidebar(activeSection: .focus, palette: palette, width: sidebarWidth)
            Rectangle().fill(palette.border).frame(width: 0.75)
            VStack(spacing: 0) {
                toolbar
                Rectangle().fill(palette.border).frame(height: 0.75)
                HStack(spacing: 0) {
                    focusStage(dialDiameter: stageDialDiameter)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    if state == .ready || mode == .extended || mode == .wideExtended {
                        Rectangle().fill(palette.border).frame(width: 0.75)
                        inspectorColumn
                            .frame(width: inspectorWidth)
                    }
                }
            }
        }
    }

    private var compactLayout: some View {
        VStack(spacing: 12) {
            HStack {
                LabStatusPill(text: stateLabel, symbol: stateSymbol, state: state, palette: palette)
                Spacer()
                HStack(spacing: 8) {
                    toolbarIconButton("slider.horizontal.3")
                    toolbarIconButton("arrow.up.left.and.arrow.down.right")
                }
            }

            Text(activeTitle)
                .font(.headline.weight(.semibold))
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
                diameter: stageDialDiameter
            )

            HStack(spacing: 8) {
                LabPrimaryActionPill(
                    title: primaryActionTitle,
                    symbol: primaryActionSymbol,
                    fill: palette.buttonFill(for: state),
                    minHeight: 38,
                    fullWidth: true,
                    increasedContrast: increasedContrast
                )
                if state == .focusing || state == .focusPaused {
                    LabSecondaryActionPill(title: "+5", palette: palette, minHeight: 38)
                    LabSecondaryActionPill(title: "Fin", palette: palette, minHeight: 38)
                }
            }

            HStack(spacing: 8) {
                Label("25 min · Travail profond", systemImage: "slider.horizontal.3")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.textSecondary)
                Spacer()
                Text("1 h 40 / 2 h")
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(palette.textPrimary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: 10))
            .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(palette.border, lineWidth: 0.75) }
        }
        .padding(16)
    }

    private var immersionLayout: some View {
        VStack(spacing: 0) {
            HStack {
                LabStatusPill(text: stateLabel, symbol: stateSymbol, state: state, palette: palette, uppercase: true)
                Spacer()
                HStack(spacing: 6) {
                    Image(systemName: "arrow.down.right.and.arrow.up.left")
                    Text("Quitter l’immersion")
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.textPrimary)
                .padding(.horizontal, 13)
                .padding(.vertical, 7)
                .labFloatingChrome(palette, in: Capsule())
            }
            .padding(24)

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
                    diameter: stageDialDiameter
                )

                HStack(spacing: 12) {
                    LabPrimaryActionPill(
                        title: primaryActionTitle,
                        symbol: primaryActionSymbol,
                        fill: palette.buttonFill(for: state),
                        minHeight: 44,
                        increasedContrast: increasedContrast
                    )
                    LabSecondaryActionPill(title: "+5 min", palette: palette, minHeight: 44)
                    LabSecondaryActionPill(title: "Terminer", palette: palette, minHeight: 44)
                }
            }

            Spacer()

            Text("Échap pour quitter l’immersion · Aucune distraction secondaire")
                .font(.caption)
                .foregroundStyle(palette.textTertiary)
                .padding(.bottom, 20)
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
                        .foregroundStyle(palette.statusText(for: .focus))
                    Text("Travail profond · 50/10")
                        .foregroundStyle(palette.textPrimary)
                }
                .font(.caption.weight(.medium))
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(palette.surfaceSecondary, in: Capsule())
                .overlay { Capsule().strokeBorder(palette.borderSubtle, lineWidth: 0.5) }

                toolbarIconButton("macwindow.on.rectangle")
                toolbarIconButton("arrow.up.left.and.arrow.down.right")
            }
        }
        .padding(.horizontal, 20)
        .frame(height: 54)
        .background(palette.surfacePrimary.opacity(0.92))
    }

    private func toolbarIconButton(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.subheadline)
            .foregroundStyle(palette.textSecondary)
            .frame(width: 30, height: 30)
            .background(palette.surfaceSecondary, in: Circle())
            .overlay { Circle().strokeBorder(palette.borderSubtle, lineWidth: 0.5) }
    }

    private func focusStage(dialDiameter: CGFloat) -> some View {
        VStack(spacing: mode == .wideExtended ? 24 : 20) {
            VStack(spacing: 8) {
                LabStatusPill(text: contextBadgeText, symbol: stateSymbol, state: state, palette: palette, uppercase: true)

                Text(activeTitle)
                    .font(mode == .wideExtended ? .title2.weight(.semibold) : .title3.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .frame(maxWidth: mode == .wideExtended ? 480 : 400)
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
                LabPrimaryActionPill(
                    title: primaryActionTitle,
                    symbol: primaryActionSymbol,
                    fill: palette.buttonFill(for: state),
                    minHeight: 44,
                    increasedContrast: increasedContrast
                )

                if state == .focusing {
                    LabSecondaryActionPill(title: "+5 min", palette: palette, minHeight: 44)
                    LabSecondaryActionPill(title: "Terminer", palette: palette, minHeight: 44)
                } else if state == .focusPaused {
                    LabSecondaryActionPill(title: "Ajuster", symbol: "minus.forwardslash.plus", palette: palette, minHeight: 44)
                    LabSecondaryActionPill(title: "+5 min", palette: palette, minHeight: 44)
                    LabSecondaryActionPill(title: "Terminer", palette: palette, minHeight: 44)
                } else if state == .takingBreak {
                    LabSecondaryActionPill(title: "Passer la pause", palette: palette, minHeight: 44)
                }
            }

            if mode == .standard && state != .ready {
                HStack(spacing: 10) {
                    Label("Architecture iOS", systemImage: "folder")
                    Text("·")
                    Label("Cycle 2/4", systemImage: "repeat")
                    Text("·")
                    Label("Calendrier synchronisé", systemImage: "calendar.badge.checkmark")
                }
                .font(.caption)
                .foregroundStyle(palette.textSecondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(palette.surfacePrimary, in: Capsule())
                .overlay { Capsule().strokeBorder(palette.border, lineWidth: 0.75) }
            }

            if (mode == .extended || mode == .wideExtended) && state == .ready {
                LabRemoteSessionBanner(
                    deviceName: "iPhone de Théo",
                    phaseLabel: "Concentration active",
                    estimatedRemaining: "~14 min",
                    freshnessText: "Reçu il y a 1 min",
                    isUncertain: false,
                    palette: palette
                )
                .frame(maxWidth: mode == .wideExtended ? 480 : 430)
            }
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 20)
    }

    private var inspectorColumn: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                LabSectionLabel(title: state == .ready ? "Préparation" : "Contexte de session", palette: palette)
                Spacer()
                if state == .ready {
                    Text("25 min")
                        .font(.caption2.weight(.semibold).monospacedDigit())
                        .foregroundStyle(palette.statusText(for: .focus))
                }
            }

            if state == .ready {
                // 1. Duration presets + custom selector
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Durée (1–180 min)")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(palette.textSecondary)
                        Spacer()
                        Text("Pivot 60 min")
                            .font(.caption2)
                            .foregroundStyle(palette.textTertiary)
                    }
                    HStack(spacing: 6) {
                        ForEach(LabFixtures.presets, id: \.self) { m in
                            let sel = m == 25
                            Text("\(m)")
                                .font(.subheadline.weight(sel ? .semibold : .medium).monospacedDigit())
                                .foregroundStyle(sel ? palette.buttonLabelOnFilled : palette.textPrimary)
                                .frame(maxWidth: .infinity, minHeight: 32)
                                .background(sel ? palette.buttonFillPrimary : palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: 8))
                                .overlay {
                                    if !sel {
                                        RoundedRectangle(cornerRadius: 8).strokeBorder(palette.borderSubtle, lineWidth: 0.5)
                                    }
                                }
                        }
                    }
                }

                Rectangle().fill(palette.border).frame(height: 0.75)

                // 2. Profile Presentation (clear preferred profile + quick switcher)
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Profil actif")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(palette.textSecondary)
                        Spacer()
                        Text("Gérer")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(palette.statusText(for: .focus))
                    }

                    VStack(spacing: 5) {
                        ForEach(LabFixtures.profiles.prefix(3)) { profile in
                            let sel = profile.isPreferred
                            HStack(spacing: 8) {
                                Image(systemName: sel ? "star.fill" : "slider.horizontal.3")
                                    .font(.caption2)
                                    .foregroundStyle(sel ? palette.symbolColor(for: .attention) : palette.textTertiary)
                                    .frame(width: 14)
                                Text(profile.name)
                                    .font(.caption.weight(sel ? .semibold : .regular))
                                    .foregroundStyle(palette.textPrimary)
                                Spacer()
                                Text("\(profile.focusMinutes)/\(profile.breakMinutes) min")
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(sel ? palette.statusText(for: .focus) : palette.textSecondary)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(sel ? palette.selectedSurfaceFill : palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: 8))
                            .overlay {
                                if sel {
                                    RoundedRectangle(cornerRadius: 8)
                                        .strokeBorder(palette.selectedSurfaceBorder, lineWidth: 0.9)
                                }
                            }
                        }
                    }
                }

                Rectangle().fill(palette.border).frame(height: 0.75)

                // 3. Task linking + Search field + Scannable Queue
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
                        Text("⌘K")
                            .font(.system(size: 10, weight: .medium).monospaced())
                            .foregroundStyle(palette.textTertiary)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: 4))
                    }
                    .padding(9)
                    .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: 8))
                    .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(palette.borderSubtle, lineWidth: 0.6) }

                    VStack(spacing: 4) {
                        ForEach(LabFixtures.tasks.prefix(mode == .wideExtended ? 4 : 3)) { task in
                            let sel = task.id == LabFixtures.tasks[0].id
                            let project = LabFixtures.projects.first(where: { $0.id == task.projectID })
                            HStack(spacing: 8) {
                                Image(systemName: sel ? "record.circle.fill" : "circle")
                                    .font(.caption)
                                    .foregroundStyle(sel ? palette.symbolColor(for: .focus) : palette.textTertiary)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(task.title)
                                        .font(.caption.weight(sel ? .semibold : .regular))
                                        .foregroundStyle(palette.textPrimary)
                                        .lineLimit(1)
                                    Text(project?.name ?? "Sans projet")
                                        .font(.caption2)
                                        .foregroundStyle(sel ? palette.statusText(for: .focus) : palette.textTertiary)
                                }
                                Spacer()
                                Text("\(task.completedSessions)/\(task.estimatedSessions)")
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(palette.textSecondary)
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 7)
                            .background(sel ? palette.selectedSurfaceFill : .clear, in: RoundedRectangle(cornerRadius: 8))
                            .overlay {
                                if sel {
                                    RoundedRectangle(cornerRadius: 8)
                                        .strokeBorder(palette.selectedSurfaceBorder, lineWidth: 0.9)
                                }
                            }
                        }
                    }
                }
            } else {
                LabCardSurface(palette: palette, cornerRadius: 12, padding: 12, elevated: true) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Attribution verrouillée")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(palette.textSecondary)
                        Text(activeTitle)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.textPrimary)
                        Text("Architecture iOS · Session 3 sur 4")
                            .font(.caption)
                            .foregroundStyle(palette.statusText(for: .focus))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                LabCardSurface(palette: palette, cornerRadius: 12, padding: 12, elevated: true) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Rythme du cycle")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(palette.textSecondary)
                        Text("25 min concentration → 5 min pause")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(palette.textPrimary)
                        Text("Calendrier : synchronisation active")
                            .font(.caption2)
                            .foregroundStyle(palette.textTertiary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                if mode == .wideExtended {
                    LabCardSurface(palette: palette, cornerRadius: 12, padding: 12, elevated: true) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Objectif du jour")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(palette.textSecondary)
                            Text("1 h 40 enregistrées · 20 min restantes")
                                .font(.caption)
                                .foregroundStyle(palette.textPrimary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }

            Spacer()

            HStack(spacing: 8) {
                Image(systemName: "command")
                    .font(.caption)
                    .foregroundStyle(palette.symbolColor(for: .focus))
                Text("⌘↩ \(primaryActionTitle) · ↑/↓ Cadran")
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

// MARK: - 3. macOS Tasks & Projects Workspace (Clean Desktop Density, Zero Repetitive Pills)

struct LabMacTasksView: View {
    @Environment(\.colorScheme) private var colorScheme
    var emptyFiltered: Bool = false
    var useLongTitles: Bool = false

    private var palette: LabPalette { .target(colorScheme: colorScheme) }
    private var activeTasks: [LabFixtures.Task] { LabFixtures.tasks.filter { !$0.isCompleted } }
    private var completedTasks: [LabFixtures.Task] { LabFixtures.tasks.filter(\.isCompleted) }

    var body: some View {
        HStack(spacing: 0) {
            LabMacSidebar(activeSection: .tasks, palette: palette)
            Rectangle().fill(palette.border).frame(width: 0.75)

            VStack(spacing: 0) {
                // Pure macOS Top Toolbar (Title + Search + Primary CTA)
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Tâches & Projets")
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(palette.textPrimary)
                        Text("4 actives · 1 terminée · 3 projets")
                            .font(.caption)
                            .foregroundStyle(palette.textSecondary)
                    }

                    Spacer()

                    HStack(spacing: 6) {
                        Image(systemName: "magnifyingglass")
                            .font(.caption)
                            .foregroundStyle(palette.textTertiary)
                        Text(emptyFiltered ? "archive-inexistante" : "Rechercher une tâche ou un projet…")
                            .font(.caption)
                            .foregroundStyle(emptyFiltered ? palette.textPrimary : palette.textTertiary)
                        Spacer()
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .frame(width: 240)
                    .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: 8))
                    .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(palette.borderSubtle, lineWidth: 0.6) }

                    HStack(spacing: 5) {
                        Image(systemName: "plus")
                            .font(.caption.weight(.bold))
                        Text("Nouvelle tâche")
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.buttonLabelOnFilled)
                    .padding(.horizontal, 13)
                    .padding(.vertical, 7)
                    .background(palette.buttonFillPrimary, in: Capsule())
                }
                .padding(.horizontal, 20)
                .frame(height: 54)
                .background(palette.surfacePrimary.opacity(0.92))

                Rectangle().fill(palette.border).frame(height: 0.75)

                // Dedicated Project & Status Filter Strip (never wraps or cramps!)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(["Toutes (5)", "Actives (4)", "Architecture iOS", "Recherche Design", "Écriture", "Sans projet"], id: \.self) { f in
                            let sel = f == (emptyFiltered ? "Sans projet" : "Toutes (5)")
                            Text(f)
                                .font(.caption.weight(sel ? .semibold : .medium))
                                .foregroundStyle(sel ? palette.buttonLabelOnFilled : palette.textSecondary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 5)
                                .background(sel ? palette.buttonFillPrimary : palette.surfaceSecondary, in: Capsule())
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 9)
                }
                .background(palette.surfacePrimary.opacity(0.65))

                Rectangle().fill(palette.border).frame(height: 0.75)

                HStack(spacing: 0) {
                    ScrollView {
                        if emptyFiltered {
                            LabEmptyOrErrorPanel(
                                symbol: "line.3.horizontal.decrease.circle",
                                title: "Aucun résultat pour ce filtre",
                                message: "Aucune tâche ne correspond à « archive-inexistante » dans Sans projet.",
                                primaryActionTitle: "Effacer les filtres",
                                secondaryActionTitle: "Créer une tâche",
                                role: .focus,
                                palette: palette
                            )
                            .padding(24)
                        } else {
                            VStack(alignment: .leading, spacing: 18) {
                                // Active tasks table-list (desktop density)
                                VStack(alignment: .leading, spacing: 8) {
                                    LabSectionLabel(title: "À faire (4)", palette: palette)
                                        .padding(.horizontal, 2)

                                    VStack(spacing: 6) {
                                        ForEach(Array(activeTasks.enumerated()), id: \.element.id) { index, task in
                                            taskRow(task, selected: index == 0)
                                        }
                                    }
                                }

                                // Completed collapsible section
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack(spacing: 6) {
                                        Image(systemName: "chevron.down")
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(palette.textTertiary)
                                        LabSectionLabel(title: "Terminées (1)", palette: palette)
                                    }
                                    .padding(.horizontal, 2)

                                    ForEach(completedTasks) { task in
                                        taskRow(task, selected: false)
                                    }
                                }
                            }
                            .padding(18)
                        }
                    }
                    .frame(maxWidth: .infinity)

                    if !emptyFiltered {
                        Rectangle().fill(palette.border).frame(width: 0.75)
                        taskInspector
                            .frame(width: 308)
                    }
                }
            }
        }
        .background(palette.canvas)
    }

    private func taskRow(_ task: LabFixtures.Task, selected: Bool) -> some View {
        let project = LabFixtures.projects.first(where: { $0.id == task.projectID })
        let titleText = (useLongTitles && selected) ? LabFixtures.longEmojiTitle : task.title
        let progress = task.estimatedSessions > 0
            ? min(1.0, Double(task.completedSessions) / Double(task.estimatedSessions))
            : 0.0

        return HStack(spacing: 12) {
            Image(systemName: task.isCompleted ? "checkmark.circle.fill" : (selected ? "record.circle.fill" : "circle"))
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(task.isCompleted ? palette.symbolColor(for: .recovery) : (selected ? palette.symbolColor(for: .focus) : palette.textTertiary))

            VStack(alignment: .leading, spacing: 4) {
                Text(titleText)
                    .font(.subheadline.weight(selected ? .semibold : .medium))
                    .foregroundStyle(task.isCompleted ? palette.textSecondary : palette.textPrimary)
                    .strikethrough(task.isCompleted)
                    .lineLimit(2)

                HStack(spacing: 8) {
                    if let project {
                        HStack(spacing: 5) {
                            Circle()
                                .fill(palette.ringFocus)
                                .frame(width: 6, height: 6)
                            Text(project.name)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(palette.statusText(for: .focus))
                        }
                    } else {
                        Text("Sans projet")
                            .font(.caption)
                            .foregroundStyle(palette.textTertiary)
                    }

                    Text("·")
                        .foregroundStyle(palette.textTertiary)

                    Text("\(task.recordedMinutes) min")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(palette.textSecondary)
                }
            }

            Spacer(minLength: 10)

            // Compact desktop progress cluster (replaces repetitive "Préparer" capsules!)
            HStack(spacing: 10) {
                VStack(alignment: .trailing, spacing: 3) {
                    Text("\(task.completedSessions)/\(task.estimatedSessions)")
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(palette.textPrimary)
                    ZStack(alignment: .leading) {
                        Capsule().fill(palette.surfaceSecondary)
                        Capsule()
                            .fill(task.isCompleted ? palette.ringRecovery : palette.ringFocus)
                            .frame(width: max(4, 52 * progress))
                    }
                    .frame(width: 52, height: 4)
                }

                if selected {
                    Image(systemName: "play.circle.fill")
                        .font(.title3)
                        .foregroundStyle(palette.statusText(for: .focus))
                } else {
                    Image(systemName: "ellipsis")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.textTertiary)
                        .frame(width: 24, height: 24)
                }
            }
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 10)
        .background(selected ? palette.selectedSurfaceFill : palette.surfacePrimary, in: RoundedRectangle(cornerRadius: 11))
        .overlay {
            RoundedRectangle(cornerRadius: 11)
                .strokeBorder(selected ? palette.selectedSurfaceBorder : palette.border, lineWidth: selected ? 1.2 : 0.75)
        }
    }

    private var taskInspector: some View {
        let task = LabFixtures.tasks[0]
        return VStack(alignment: .leading, spacing: 15) {
            HStack {
                LabSectionLabel(title: "Détails de la tâche", palette: palette)
                Spacer()
                LabStatusPill(text: "Active", symbol: "circle.inset.filled", role: .focus, palette: palette)
            }

            Text(useLongTitles ? LabFixtures.longEmojiTitle : task.title)
                .font(.headline)
                .foregroundStyle(palette.textPrimary)

            VStack(alignment: .leading, spacing: 10) {
                detailRow("Projet attribué", value: "Architecture iOS")
                detailRow("Sessions & temps mesuré", value: "\(task.completedSessions) / \(task.estimatedSessions) sessions · \(task.recordedMinutes) min")
                detailRow("Préparation Focus", value: "Prête à préparer sans départ automatique")
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: 12))

            VStack(spacing: 8) {
                LabPrimaryActionPill(
                    title: "Préparer dans Focus",
                    symbol: "timer",
                    fill: palette.buttonFillPrimary,
                    minHeight: 40,
                    fullWidth: true
                )
                HStack(spacing: 8) {
                    LabSecondaryActionPill(title: "Modifier", symbol: "pencil", palette: palette, minHeight: 34)
                    LabSecondaryActionPill(title: "Terminer", symbol: "checkmark", palette: palette, minHeight: 34)
                }
                HStack(spacing: 8) {
                    LabSecondaryActionPill(title: "Monter", symbol: "arrow.up", palette: palette, minHeight: 32)
                    LabSecondaryActionPill(title: "Descendre", symbol: "arrow.down", palette: palette, minHeight: 32)
                }
            }

            Rectangle().fill(palette.border).frame(height: 0.75)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    LabSectionLabel(title: "Projets (3)", palette: palette)
                    Spacer()
                    Text("+ Projet")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(palette.statusText(for: .focus))
                }
                ForEach(LabFixtures.projects) { proj in
                    HStack {
                        Circle().fill(palette.ringFocus).frame(width: 7, height: 7)
                        Text(proj.name)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(palette.textPrimary)
                        Spacer()
                        Text("\(proj.taskCount) tâches")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(palette.textTertiary)
                    }
                    .padding(.vertical, 3)
                }
            }

            Spacer()

            Text("Clavier : ↑/↓ sélectionner · ⌘P préparer · ␣ terminer · ⌘N nouvelle")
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

// MARK: - 4. macOS History Overview (Bilan) & Sessions + Trash (Full Production Fidelity)

enum LabHistorySubtab: String {
    case overview = "Bilan"
    case sessions = "Sessions"
}

struct LabMacHistoryView: View {
    @Environment(\.colorScheme) private var colorScheme
    let subtab: LabHistorySubtab
    var emptyFiltered: Bool = false
    var showTrash: Bool = false

    private var palette: LabPalette { .target(colorScheme: colorScheme) }
    private var selectedDate: Date { LabFixtures.last7DaysSeries.last?.date ?? LabFixtures.referenceNow }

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
        HStack(spacing: 10) {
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

            // Period Picker Pills
            HStack(spacing: 5) {
                ForEach(["Tout", "Aujourd’hui", "7 jours", "Ce mois", "2026", "Personnalisée"], id: \.self) { p in
                    let sel = p == "7 jours"
                    Text(p)
                        .font(.caption.weight(sel ? .semibold : .medium))
                        .foregroundStyle(sel ? palette.buttonLabelOnFilled : palette.textSecondary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(sel ? palette.buttonFillPrimary : palette.surfaceSecondary, in: Capsule())
                }
            }

            Spacer()

            // Project filter + Export actions
            HStack(spacing: 8) {
                Label("Tous les projets", systemImage: "folder")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.textPrimary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(palette.surfaceSecondary, in: Capsule())

                Label("Bilan", systemImage: "doc.text")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.textPrimary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(palette.surfaceSecondary, in: Capsule())

                Label("CSV", systemImage: "square.and.arrow.up")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.statusText(for: .focus))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(palette.badgeFill(for: .focus), in: Capsule())
            }
        }
        .padding(.horizontal, 18)
        .frame(height: 54)
        .background(palette.surfacePrimary.opacity(0.92))
    }

    private var overviewContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Row 1: Today + Goals (Daily & Weekly) AND Comparison + Transparent Averages
                HStack(alignment: .top, spacing: 14) {
                    LabCardSurface(palette: palette, cornerRadius: 14, padding: 14) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    LabSectionLabel(title: "Aujourd’hui · Indépendant des filtres", palette: palette)
                                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                                        Text("1 h 40")
                                            .font(.title.weight(.semibold).monospacedDigit())
                                            .foregroundStyle(palette.textPrimary)
                                        Text("4 sessions · Objectif 2 h")
                                            .font(.caption)
                                            .foregroundStyle(palette.textSecondary)
                                    }
                                }
                                Spacer()
                                ZStack {
                                    Circle().stroke(palette.surfaceSecondary, lineWidth: 5)
                                    Circle().trim(from: 0, to: 0.83)
                                        .stroke(palette.ringFocus, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                                        .rotationEffect(.degrees(-90))
                                    Text("83%")
                                        .font(.caption2.weight(.semibold).monospacedDigit())
                                        .foregroundStyle(palette.textPrimary)
                                }
                                .frame(width: 48, height: 48)
                            }

                            Rectangle().fill(palette.border).frame(height: 0.6)

                            // Weekly Goal + Active Days
                            VStack(alignment: .leading, spacing: 5) {
                                HStack {
                                    Text("Objectif hebdomadaire")
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(palette.textSecondary)
                                    Spacer()
                                    Text("7 h 45 / 10 h · \(LabFixtures.weeklyActiveDays) j actifs")
                                        .font(.caption.weight(.semibold).monospacedDigit())
                                        .foregroundStyle(palette.textPrimary)
                                }
                                GeometryReader { g in
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(palette.surfaceSecondary)
                                        Capsule().fill(palette.ringFocus).frame(width: g.size.width * 0.775)
                                    }
                                }
                                .frame(height: 5)
                            }
                        }
                    }

                    LabCardSurface(palette: palette, cornerRadius: 14, padding: 14) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                LabSectionLabel(title: "Comparaison · 7 jours", palette: palette)
                                Spacer()
                                LabStatusPill(text: "+45 min (+11 %)", symbol: "arrow.up.right", role: .recovery, palette: palette)
                            }

                            HStack(spacing: 16) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Période actuelle")
                                        .font(.caption2)
                                        .foregroundStyle(palette.textTertiary)
                                    Text("7 h 45 · 14 sessions")
                                        .font(.subheadline.weight(.semibold).monospacedDigit())
                                        .foregroundStyle(palette.textPrimary)
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Référence (\(LabFixtures.comparisonReferenceRange))")
                                        .font(.caption2)
                                        .foregroundStyle(palette.textTertiary)
                                    Text("7 h 00 · 13 sessions")
                                        .font(.subheadline.weight(.medium).monospacedDigit())
                                        .foregroundStyle(palette.textSecondary)
                                }
                            }

                            Rectangle().fill(palette.border).frame(height: 0.6)

                            HStack(spacing: 14) {
                                metricChip("Moy. session", "33 min")
                                metricChip("Jours actifs", "5 / 7")
                                metricChip("Moy. / j actif", "1 h 33")
                                metricChip("Moy. / période", "1 h 06")
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                // Row 2: Swift Charts Period Chart + Project Breakdown
                HStack(alignment: .top, spacing: 14) {
                    LabCardSurface(palette: palette, cornerRadius: 14, padding: 16) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Temps de concentration par jour")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(palette.textPrimary)
                                    Text("24 – 30 nov. 2026 · Fuseau Europe/Paris")
                                        .font(.caption2)
                                        .foregroundStyle(palette.textTertiary)
                                }
                                Spacer()
                                Text("Sélection : Lun 30 nov · 100 min")
                                    .font(.caption.weight(.medium).monospacedDigit())
                                    .foregroundStyle(palette.statusText(for: .focus))
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 3)
                                    .background(palette.badgeFill(for: .focus), in: Capsule())
                            }

                            Chart(LabFixtures.last7DaysSeries) { item in
                                let isSelected = Calendar.current.isDate(item.date, inSameDayAs: selectedDate)
                                BarMark(
                                    x: .value("Jour", item.label),
                                    y: .value("Minutes", item.minutes)
                                )
                                .foregroundStyle(isSelected ? palette.ringFocus : palette.ringFocus.opacity(0.32))
                                .cornerRadius(4)
                                .annotation(position: .top, spacing: 4) {
                                    if item.minutes > 0 {
                                        Text("\(item.minutes)")
                                            .font(.system(size: 10, weight: isSelected ? .semibold : .regular).monospacedDigit())
                                            .foregroundStyle(isSelected ? palette.statusText(for: .focus) : palette.textSecondary)
                                    }
                                }
                            }
                            .frame(height: 152)
                            .chartYScale(domain: 0...140)
                            .chartYAxis {
                                AxisMarks(position: .leading, values: [0, 60, 120]) { value in
                                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.6, dash: [3, 3]))
                                        .foregroundStyle(palette.border)
                                    AxisValueLabel {
                                        if let v = value.as(Int.self) {
                                            Text("\(v)m")
                                                .font(.caption2.monospacedDigit())
                                                .foregroundStyle(palette.textTertiary)
                                        }
                                    }
                                }
                            }
                            .chartXAxis {
                                AxisMarks { _ in
                                    AxisValueLabel()
                                        .font(.caption2.weight(.medium))
                                        .foregroundStyle(palette.textSecondary)
                                }
                            }
                        }
                    }

                    LabCardSurface(palette: palette, cornerRadius: 14, padding: 16) {
                        VStack(alignment: .leading, spacing: 11) {
                            HStack {
                                Text("Répartition par projet")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(palette.textPrimary)
                                Spacer()
                                Text("14 sessions")
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(palette.textTertiary)
                            }
                            ForEach(LabFixtures.projectBreakdowns) { item in
                                projectBar(item)
                            }
                        }
                    }
                    .frame(width: 288)
                }

                // Row 3: Concentration Rhythms (Weekday + Start Hour Swift Charts)
                LabCardSurface(palette: palette, cornerRadius: 14, padding: 16) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Rythmes de concentration")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(palette.textPrimary)
                                Text("Répartition hebdomadaire et par heure locale de départ (sans découpage historique)")
                                    .font(.caption2)
                                    .foregroundStyle(palette.textTertiary)
                            }
                            Spacer()
                            Text("Tableaux détaillés ▾")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(palette.statusText(for: .focus))
                        }

                        HStack(alignment: .top, spacing: 18) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Par jour de la semaine")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(palette.textSecondary)
                                Chart(LabFixtures.weekdayBreakdown) { item in
                                    BarMark(
                                        x: .value("Jour", item.label),
                                        y: .value("Minutes", item.minutes)
                                    )
                                    .foregroundStyle(palette.ringFocus)
                                    .cornerRadius(3)
                                }
                                .frame(height: 100)
                                .chartYScale(domain: 0...130)
                                .chartYAxis {
                                    AxisMarks(position: .leading, values: [0, 60, 120]) { v in
                                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2, 2])).foregroundStyle(palette.border)
                                        AxisValueLabel {
                                            if let m = v.as(Int.self) {
                                                Text("\(m)").font(.system(size: 9)).foregroundStyle(palette.textTertiary)
                                            }
                                        }
                                    }
                                }
                                .chartXAxis {
                                    AxisMarks { _ in
                                        AxisValueLabel().font(.caption2).foregroundStyle(palette.textSecondary)
                                    }
                                }
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text("Par heure de départ (0 h – 23 h)")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(palette.textSecondary)
                                Chart(LabFixtures.hourlyBreakdown) { item in
                                    BarMark(
                                        x: .value("Heure", item.hour),
                                        y: .value("Minutes", item.minutes)
                                    )
                                    .foregroundStyle(palette.ringFocus)
                                    .cornerRadius(2)
                                }
                                .frame(height: 100)
                                .chartXScale(domain: 0...23)
                                .chartYScale(domain: 0...120)
                                .chartXAxis {
                                    AxisMarks(values: [0, 6, 12, 18, 23]) { val in
                                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5)).foregroundStyle(palette.borderSubtle)
                                        AxisValueLabel {
                                            if let h = val.as(Int.self) {
                                                Text("\(h)h").font(.system(size: 9.5)).foregroundStyle(palette.textSecondary)
                                            }
                                        }
                                    }
                                }
                                .chartYAxis {
                                    AxisMarks(position: .leading, values: [0, 60, 120]) { v in
                                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2, 2])).foregroundStyle(palette.border)
                                        AxisValueLabel {
                                            if let m = v.as(Int.self) {
                                                Text("\(m)").font(.system(size: 9)).foregroundStyle(palette.textTertiary)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Row 4: Annual Activity Heatmap + Task Estimates vs Actual
                HStack(alignment: .top, spacing: 14) {
                    LabCardSurface(palette: palette, cornerRadius: 14, padding: 16) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Activité annuelle · 2026")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(palette.textPrimary)
                                    Text("96 jours actifs · 42 h 15 · Aucune série obligatoire")
                                        .font(.caption2)
                                        .foregroundStyle(palette.textTertiary)
                                }
                                Spacer()
                            }

                            HStack(spacing: 3.5) {
                                ForEach(0..<20, id: \.self) { week in
                                    VStack(spacing: 3.5) {
                                        ForEach(0..<7, id: \.self) { day in
                                            let idx = week * 7 + day
                                            let level = LabFixtures.heatmapYear[idx].level
                                            let isToday = idx == 139
                                            RoundedRectangle(cornerRadius: 2.5)
                                                .fill(heatColor(level: level))
                                                .frame(width: 11.5, height: 11.5)
                                                .overlay {
                                                    if isToday {
                                                        RoundedRectangle(cornerRadius: 2.5)
                                                            .strokeBorder(palette.textPrimary, lineWidth: 1.4)
                                                    }
                                                }
                                        }
                                    }
                                }
                                Spacer()
                            }

                            HStack(spacing: 6) {
                                Text("Lun 30 nov · 4 sessions · 1 h 40")
                                    .font(.caption2.weight(.medium))
                                    .foregroundStyle(palette.statusText(for: .focus))
                                Spacer()
                                Text("Moins")
                                    .font(.caption2)
                                    .foregroundStyle(palette.textTertiary)
                                ForEach(0..<5, id: \.self) { lv in
                                    RoundedRectangle(cornerRadius: 2)
                                        .fill(heatColor(level: lv))
                                        .frame(width: 9, height: 9)
                                }
                                Text("Plus")
                                    .font(.caption2)
                                    .foregroundStyle(palette.textTertiary)
                            }
                        }
                    }

                    LabCardSurface(palette: palette, cornerRadius: 14, padding: 16) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Estimations et réalisé")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(palette.textPrimary)

                            ForEach(LabFixtures.tasks.prefix(3)) { task in
                                let prog = min(1.0, Double(task.completedSessions) / Double(max(1, task.estimatedSessions)))
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(task.title)
                                            .font(.caption.weight(.medium))
                                            .foregroundStyle(palette.textPrimary)
                                            .lineLimit(1)
                                        Spacer()
                                        Text("\(task.completedSessions)/\(task.estimatedSessions) · \(task.recordedMinutes)m")
                                            .font(.caption2.monospacedDigit())
                                            .foregroundStyle(palette.textSecondary)
                                    }
                                    GeometryReader { g in
                                        ZStack(alignment: .leading) {
                                            Capsule().fill(palette.surfaceSecondary)
                                            Capsule().fill(palette.ringFocus).frame(width: g.size.width * prog)
                                        }
                                    }
                                    .frame(height: 4)
                                }
                            }

                            Text("Estimations en sessions, sans conversion en temps mesuré.")
                                .font(.caption2)
                                .foregroundStyle(palette.textTertiary)
                        }
                    }
                    .frame(width: 318)
                }
            }
            .padding(18)
        }
    }

    private var sessionsContent: some View {
        let records = LabFixtures.sampleSessions.filter { showTrash ? $0.isTrashed : !$0.isTrashed }
        return HStack(spacing: 0) {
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

                    HStack(spacing: 5) {
                        Image(systemName: "trash")
                            .font(.caption2)
                        Text("Corbeille (1)")
                            .font(.caption.weight(showTrash ? .semibold : .medium))
                    }
                    .foregroundStyle(showTrash ? palette.buttonLabelOnFilled : palette.textSecondary)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(showTrash ? palette.buttonFillAttention : palette.surfaceSecondary, in: Capsule())
                }
                .padding(14)

                if emptyFiltered {
                    LabEmptyOrErrorPanel(
                        symbol: "magnifyingglass",
                        title: "Aucune session trouvée",
                        message: "Le filtre actuel ne correspond à aucune session enregistrée.",
                        primaryActionTitle: "Réinitialiser la recherche",
                        role: .focus,
                        palette: palette
                    )
                    .padding(24)
                    Spacer()
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 10) {
                            LabSectionLabel(title: showTrash ? "Sessions supprimées · Récupérables" : "Lundi 30 novembre 2026", palette: palette)
                                .padding(.horizontal, 4)

                            VStack(spacing: 6) {
                                ForEach(Array(records.enumerated()), id: \.element.id) { idx, record in
                                    let sel = idx == 0
                                    HStack(spacing: 12) {
                                        Image(systemName: showTrash ? "trash" : "checkmark")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(showTrash ? palette.symbolColor(for: .attention) : (sel ? palette.symbolColor(for: .focus) : palette.textSecondary))
                                            .frame(width: 28, height: 28)
                                            .background(showTrash ? palette.badgeFill(for: .attention) : palette.surfaceSecondary, in: Circle())

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(record.title)
                                                .font(.subheadline.weight(sel ? .semibold : .medium))
                                                .foregroundStyle(palette.textPrimary)
                                                .lineLimit(1)
                                            HStack(spacing: 6) {
                                                Text(record.projectName ?? "Sans projet")
                                                    .font(.caption)
                                                    .foregroundStyle(record.projectName != nil ? palette.statusText(for: .focus) : palette.textTertiary)
                                                Text("· 13:52")
                                                    .font(.caption.monospacedDigit())
                                                    .foregroundStyle(palette.textTertiary)
                                            }
                                        }
                                        Spacer()
                                        Text("\(record.durationMinutes) min")
                                            .font(.subheadline.weight(.semibold).monospacedDigit())
                                            .foregroundStyle(palette.textPrimary)
                                    }
                                    .padding(11)
                                    .background(sel ? palette.selectedSurfaceFill : palette.surfacePrimary, in: RoundedRectangle(cornerRadius: 10))
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 10)
                                            .strokeBorder(sel ? palette.selectedSurfaceBorder : palette.border, lineWidth: sel ? 1.15 : 0.75)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.bottom, 16)
                    }
                }
            }
            .frame(maxWidth: .infinity)

            if !emptyFiltered, let first = records.first {
                Rectangle().fill(palette.border).frame(width: 0.75)
                VStack(alignment: .leading, spacing: 14) {
                    LabSectionLabel(title: showTrash ? "Session en corbeille" : "Détail de la session", palette: palette)
                    Text(first.title)
                        .font(.headline)
                        .foregroundStyle(palette.textPrimary)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Projet : \(first.projectName ?? "Sans projet")")
                        Text("Durée conservée : \(first.durationMinutes) min")
                        Text("Horodatage : 30 nov 2026 à 13:52")
                    }
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: 10))

                    if showTrash {
                        LabPrimaryActionPill(title: "Restaurer la session", symbol: "arrow.uturn.backward", fill: palette.buttonFillRecovery, minHeight: 36, fullWidth: true)
                    } else {
                        HStack(spacing: 8) {
                            LabSecondaryActionPill(title: "Corriger", symbol: "pencil", palette: palette, minHeight: 34)
                            LabSecondaryActionPill(title: "Corbeille", symbol: "trash", palette: palette, destructive: true, minHeight: 34)
                        }
                    }

                    Rectangle().fill(palette.border).frame(height: 0.75)

                    VStack(alignment: .leading, spacing: 6) {
                        LabSectionLabel(title: "Export & Bilan", palette: palette)
                        Text("Totaux filtrés : 6 sessions · 3 h 45")
                            .font(.caption)
                            .foregroundStyle(palette.textSecondary)
                        HStack(spacing: 8) {
                            LabSecondaryActionPill(title: "Voir le bilan", symbol: "doc.text", palette: palette, minHeight: 32)
                            LabSecondaryActionPill(title: "CSV", symbol: "square.and.arrow.up", palette: palette, minHeight: 32)
                        }
                    }
                    Spacer()
                }
                .padding(18)
                .frame(width: 292)
                .background(palette.surfacePrimary)
            }
        }
    }

    private func metricChip(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(palette.textTertiary)
            Text(value)
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(palette.textPrimary)
        }
    }

    private func projectBar(_ item: LabFixtures.ProjectBreakdown) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(item.name)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.textPrimary)
                Spacer()
                Text("\(item.sessions) s. · \(item.minutes) min")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(palette.textSecondary)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(palette.surfaceSecondary)
                    Capsule().fill(palette.ringFocus).frame(width: geo.size.width * item.ratio)
                }
            }
            .frame(height: 5)
        }
    }

    private func heatColor(level: Int) -> Color {
        switch level {
        case 0: return palette.surfaceSecondary
        case 1: return palette.ringFocus.opacity(0.24)
        case 2: return palette.ringFocus.opacity(0.46)
        case 3: return palette.ringFocus.opacity(0.72)
        default: return palette.ringFocus
        }
    }
}

// MARK: - 5. macOS Native Settings (780x540)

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
                            .foregroundStyle(item.2 ? palette.statusText(for: .focus) : palette.textSecondary)
                            .frame(width: 16)
                        Text(item.0)
                            .font(.caption.weight(item.2 ? .semibold : .regular))
                            .foregroundStyle(item.2 ? palette.textPrimary : palette.textSecondary)
                        Spacer()
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(item.2 ? palette.selectedSurfaceFill : .clear, in: RoundedRectangle(cornerRadius: 7))
                }
                Spacer()
            }
            .padding(14)
            .frame(width: 224)
            .background(palette.surfaceSecondary.opacity(0.45))

            Rectangle().fill(palette.border).frame(width: 0.75)

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Minuteur, Calendrier & iCloud")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(palette.textPrimary)

                    LabCardSurface(palette: palette, cornerRadius: 12, padding: 14) {
                        VStack(spacing: 10) {
                            settingRow("Durée par défaut", value: "25 minutes")
                            Rectangle().fill(palette.border).frame(height: 0.5)
                            settingRow("Pause courte / longue", value: "5 min · 15 min après 4 cycles")
                            Rectangle().fill(palette.border).frame(height: 0.5)
                            settingRow("Démarrage auto des pauses", value: "Désactivé (départ explicite)")
                        }
                    }

                    LabCardSurface(palette: palette, cornerRadius: 12, padding: 14) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Label("Calendrier — Accès refusé", systemImage: "exclamationmark.triangle.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(palette.statusText(for: .attention))
                                Spacer()
                                Text("Ouvrir Réglages Système")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(palette.statusText(for: .focus))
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
