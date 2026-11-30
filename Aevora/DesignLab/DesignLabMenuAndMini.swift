#if DEBUG
import SwiftUI

// MARK: - 1. macOS Menu Bar Command Center (348pt wide autonomous popover)

struct LabMenuBarCommandCenter: View {
    @Environment(\.colorScheme) private var colorScheme
    let state: LabSessionState
    var showAbandonConfirm: Bool = false
    var increasedContrast: Bool = false
    var reduceTransparency: Bool = false

    private var palette: LabPalette {
        .target(colorScheme: colorScheme, increasedContrast: increasedContrast, reduceTransparency: reduceTransparency)
    }

    private var role: LabSemanticRole { palette.role(for: state) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Top Header: Status + Daily Goal Progress (independent of exploration filters)
            HStack(spacing: 8) {
                LabStatusPill(text: statusTitle, symbol: statusSymbol, role: role, palette: palette)
                Spacer()
                HStack(spacing: 6) {
                    Text("1 h 40 / 2 h")
                        .font(.caption.weight(.medium).monospacedDigit())
                        .foregroundStyle(palette.textSecondary)
                    ZStack {
                        Circle().stroke(palette.surfaceSecondary, lineWidth: 2.5)
                        Circle().trim(from: 0, to: 0.83)
                            .stroke(palette.ringFocus, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                    }
                    .frame(width: 14, height: 14)
                }
            }

            // Hero Time & Context Surface
            LabCardSurface(palette: palette, cornerRadius: 12, padding: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(timeText)
                            .font(.system(size: 38, weight: .light).monospacedDigit())
                            .foregroundStyle(palette.textPrimary)
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(metaTopText)
                                .font(.caption.weight(.medium).monospacedDigit())
                                .foregroundStyle((state == .focusPaused || state == .pendingSave) ? palette.statusText(for: .attention) : palette.textSecondary)
                            Text("Travail profond · 50/10")
                                .font(.caption2)
                                .foregroundStyle(palette.textTertiary)
                        }
                    }

                    if state == .focusing || state == .focusPaused || state == .takingBreak {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(palette.surfaceSecondary)
                                Capsule()
                                    .fill(palette.ringColor(for: state))
                                    .frame(width: geo.size.width * progressFraction)
                            }
                        }
                        .frame(height: 4)
                    }

                    HStack(spacing: 6) {
                        if state == .breakReady {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.caption)
                                .foregroundStyle(palette.symbolColor(for: .recovery))
                        }
                        Text(contextTitle)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.textPrimary)
                            .lineLimit(1)
                    }
                }
            }

            // State-specific Interactive Section (Progressive Disclosure)
            if state == .ready {
                readyPreparationSection
            } else if state == .breakReady {
                breakRecommendationSection
            } else if state == .pendingSave {
                pendingSaveSection
            }

            // Inline 2-step Abandon Confirmation (never silent, never concurrent with competing primary/secondary controls)
            let isAbandonConfirmVisible = showAbandonConfirm && (state == .focusing || state == .focusPaused)
            if isAbandonConfirmVisible {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Terminer cette session ?")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("10 min peuvent être enregistrées. Abandonner remet le cycle à zéro sans entrée.")
                        .font(.caption2)
                        .foregroundStyle(palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 6) {
                        menuPill("Conserver 10 min", fill: palette.buttonFillPrimary, text: palette.buttonLabelOnFilled)
                        menuPill("Abandonner", fill: palette.buttonFillDestructive, text: palette.buttonLabelOnFilled)
                        menuPill("Continuer", fill: palette.surfaceSecondary, text: palette.textPrimary)
                    }
                }
                .padding(10)
                .background(palette.badgeFill(for: .attention), in: RoundedRectangle(cornerRadius: 10))
                .overlay {
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(palette.badgeBorder(for: .attention), lineWidth: 0.75)
                }
            } else {
                // Primary + Contextual Secondary Controls (strictly suppressed when finish/abandon confirmation is open)
                VStack(spacing: 8) {
                    LabPrimaryActionPill(
                        title: primaryTitle,
                        symbol: primarySymbol,
                        fill: palette.buttonFill(for: state),
                        minHeight: 38,
                        fullWidth: true,
                        increasedContrast: increasedContrast
                    )

                    if state == .focusing || state == .focusPaused {
                        HStack(spacing: 8) {
                            secondaryButton("+5 min")
                            secondaryButton("Conserver")
                            secondaryButton("Abandonner", destructive: true)
                        }
                    } else if state == .takingBreak {
                        HStack(spacing: 8) {
                            secondaryButton("Passer la pause")
                            secondaryButton("Prochaine tâche")
                        }
                    }
                }
            }

            Rectangle().fill(palette.border).frame(height: 0.75)

            // Footer Utility Bar (always keeps Mini Player & Main Workspace 1 click away)
            HStack {
                Label("Mini-minuteur", systemImage: "macwindow.on.rectangle")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.textSecondary)
                Spacer()
                Label("Fenêtre principale", systemImage: "arrow.up.forward.app")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.statusText(for: .focus))
            }
        }
        .padding(16)
        .frame(maxWidth: 348, maxHeight: .infinity, alignment: .top)
        .background(palette.canvas)
    }

    private var readyPreparationSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                ForEach(LabFixtures.presets, id: \.self) { m in
                    let sel = m == 25
                    Text("\(m)m")
                        .font(.caption.weight(sel ? .semibold : .medium).monospacedDigit())
                        .foregroundStyle(sel ? palette.buttonLabelOnFilled : palette.textPrimary)
                        .frame(maxWidth: .infinity, minHeight: 28)
                        .background(sel ? palette.buttonFillPrimary : palette.surfacePrimary, in: RoundedRectangle(cornerRadius: 7))
                        .overlay {
                            if !sel {
                                RoundedRectangle(cornerRadius: 7).strokeBorder(palette.border, lineWidth: 0.75)
                            }
                        }
                }
                Text("1–180")
                    .font(.caption2.weight(.medium).monospacedDigit())
                    .foregroundStyle(palette.textSecondary)
                    .padding(.horizontal, 8)
                    .frame(minHeight: 28)
                    .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: 7))
            }

            HStack(spacing: 6) {
                Image(systemName: "slider.horizontal.3")
                    .font(.caption)
                    .foregroundStyle(palette.symbolColor(for: .focus))
                Text("Profil : Travail profond (50/10)")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.textPrimary)
                Spacer()
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption2)
                    .foregroundStyle(palette.textTertiary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: 8))
            .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(palette.border, lineWidth: 0.75) }

            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .font(.caption)
                    .foregroundStyle(palette.textTertiary)
                Text("Rechercher tâche ou saisir un titre libre…")
                    .font(.caption)
                    .foregroundStyle(palette.textTertiary)
                Spacer()
            }
            .padding(8)
            .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 5) {
                ForEach(LabFixtures.pinnedTitles, id: \.self) { item in
                    HStack(spacing: 6) {
                        Image(systemName: "pin.fill")
                            .font(.system(size: 9))
                            .foregroundStyle(palette.symbolColor(for: .focus))
                        Text(item)
                            .font(.caption)
                            .foregroundStyle(palette.textPrimary)
                            .lineLimit(1)
                        Spacer()
                    }
                }
                HStack(spacing: 6) {
                    Image(systemName: "clock")
                        .font(.system(size: 9))
                        .foregroundStyle(palette.textTertiary)
                    Text(LabFixtures.recentTitles[0])
                        .font(.caption)
                        .foregroundStyle(palette.textSecondary)
                        .lineLimit(1)
                    Spacer()
                }
            }
        }
    }

    private var breakRecommendationSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Pause recommandée après 25 min")
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.textSecondary)
            HStack(spacing: 6) {
                ForEach([5, 10, 15], id: \.self) { m in
                    let sel = m == 5
                    Text("\(m) min")
                        .font(.caption.weight(sel ? .semibold : .medium).monospacedDigit())
                        .foregroundStyle(sel ? palette.buttonLabelOnFilled : palette.textPrimary)
                        .frame(maxWidth: .infinity, minHeight: 30)
                        .background(sel ? palette.buttonFillRecovery : palette.surfacePrimary, in: RoundedRectangle(cornerRadius: 8))
                        .overlay {
                            if !sel {
                                RoundedRectangle(cornerRadius: 8).strokeBorder(palette.border, lineWidth: 0.75)
                            }
                        }
                }
            }
            HStack {
                Text("Plus tard")
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
                Spacer()
                Text("Prochaine tâche →")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.statusText(for: .focus))
            }
            .padding(.top, 2)
        }
    }

    private var pendingSaveSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 6) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(palette.symbolColor(for: .attention))
                    .padding(.top, 2)
                Text("25 min conservées en mémoire · Nouvelle session verrouillée")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text("L’écriture disque a échoué. Réessayez sans perdre l’attribution.")
                .font(.caption2)
                .foregroundStyle(palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(10)
        .background(palette.badgeFill(for: .attention), in: RoundedRectangle(cornerRadius: 10))
        .overlay {
            RoundedRectangle(cornerRadius: 10).strokeBorder(palette.badgeBorder(for: .attention), lineWidth: 0.75)
        }
    }

    private func secondaryButton(_ title: String, destructive: Bool = false) -> some View {
        Text(title)
            .font(.caption.weight(.medium))
            .foregroundStyle(destructive ? palette.statusText(for: .destructive) : palette.textPrimary)
            .frame(maxWidth: .infinity, minHeight: 30)
            .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: 8))
            .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(palette.border, lineWidth: 0.75) }
    }

    private func menuPill(_ title: String, fill: Color, text: Color) -> some View {
        Text(title)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(text)
            .padding(.horizontal, 8)
            .frame(minHeight: 26)
            .background(fill, in: Capsule())
    }

    private var statusTitle: String {
        switch state {
        case .ready: return "Prêt"
        case .focusing: return "Concentration"
        case .focusPaused: return "Suspendue"
        case .breakReady: return "Session sauvegardée"
        case .takingBreak: return "Pause de récupération"
        case .pendingSave: return "Enregistrement en attente"
        }
    }

    private var statusSymbol: String {
        switch state {
        case .ready: return "circle.inset.filled"
        case .focusing: return "timer"
        case .focusPaused: return "pause.circle.fill"
        case .breakReady: return "checkmark.circle.fill"
        case .takingBreak: return "leaf.fill"
        case .pendingSave: return "exclamationmark.triangle.fill"
        }
    }

    private var timeText: String {
        switch state {
        case .ready: return "25:00"
        case .focusing: return "18:45"
        case .focusPaused: return "14:20"
        case .breakReady: return "05:00"
        case .takingBreak: return "03:30"
        case .pendingSave: return "00:00"
        }
    }

    private var metaTopText: String {
        switch state {
        case .ready: return "Pause 5 min"
        case .focusing: return "Fin à 15:11"
        case .focusPaused: return "Temps figé"
        case .breakReady: return "25 min acquises"
        case .takingBreak: return "Fin à 15:17"
        case .pendingSave: return "Réessai requis"
        }
    }

    private var progressFraction: Double {
        switch state {
        case .focusing: return 0.75
        case .focusPaused: return 0.57
        case .takingBreak: return 0.70
        default: return 1.0
        }
    }

    private var contextTitle: String {
        switch state {
        case .breakReady: return "25 min enregistrées · Architecture iOS"
        case .takingBreak: return "Pause courte · Sans impact historique"
        default: return LabFixtures.tasks[0].title
        }
    }

    private var primaryTitle: String {
        switch state {
        case .ready: return "Démarrer"
        case .focusing: return "Suspendre"
        case .focusPaused: return "Reprendre"
        case .breakReady: return "Commencer la pause"
        case .takingBreak: return "Suspendre la pause"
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

// MARK: - 2. macOS Floating Mini Player (Compact & Expanded)

struct LabMiniPlayerView: View {
    @Environment(\.colorScheme) private var colorScheme
    let expanded: Bool
    let state: LabSessionState
    var reduceTransparency: Bool = false

    private var palette: LabPalette {
        .target(colorScheme: colorScheme, reduceTransparency: reduceTransparency)
    }

    private var role: LabSemanticRole { palette.role(for: state) }

    var body: some View {
        ZStack {
            palette.canvas
            Group {
                if expanded {
                    expandedBody
                } else {
                    compactBody
                }
            }
            .padding(expanded ? 14 : 10)
            .labFloatingChrome(palette, in: RoundedRectangle(cornerRadius: expanded ? 18 : 16))
            .padding(10)
        }
    }

    private var compactBody: some View {
        HStack(spacing: 10) {
            Image(systemName: stateSymbol)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.symbolColor(for: role))
                .frame(width: 28, height: 28)
                .background(palette.badgeFill(for: role), in: Circle())

            VStack(alignment: .leading, spacing: 1) {
                Text(timeText)
                    .font(.title3.weight(.medium).monospacedDigit())
                    .foregroundStyle(palette.textPrimary)
                Text(compactState)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(state == .pendingSave ? palette.statusText(for: .attention) : palette.textSecondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            Image(systemName: primarySymbol)
                .font(.caption.weight(.bold))
                .foregroundStyle(palette.buttonLabelOnFilled)
                .frame(width: 30, height: 30)
                .background(palette.buttonFill(for: state), in: Circle())

            Image(systemName: "arrow.up.left.and.arrow.down.right")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(palette.textSecondary)
                .frame(width: 24, height: 24)
        }
    }

    private var expandedBody: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                LabStatusPill(text: shortState, symbol: stateSymbol, role: role, palette: palette)
                Spacer()
                if state != .pendingSave {
                    Text(expandedMetaText)
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(palette.textSecondary)
                }
                Image(systemName: "xmark")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(palette.textTertiary)
                    .frame(width: 22, height: 22)
            }

            HStack(alignment: .firstTextBaseline) {
                Text(timeText)
                    .font(.system(size: 30, weight: .light).monospacedDigit())
                    .foregroundStyle(palette.textPrimary)
                Spacer()
                Text(LabFixtures.tasks[0].title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.textSecondary)
                    .lineLimit(1)
            }

            if state != .pendingSave {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(palette.surfaceSecondary)
                        Capsule().fill(palette.ringColor(for: state)).frame(width: geo.size.width * 0.72)
                    }
                }
                .frame(height: 3.5)
            } else {
                Text("Réessai d’enregistrement requis")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(palette.statusText(for: .attention))
            }

            HStack(spacing: 8) {
                HStack(spacing: 5) {
                    Image(systemName: primarySymbol)
                    Text(primaryTitle)
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.buttonLabelOnFilled)
                .frame(maxWidth: .infinity, minHeight: 30)
                .background(palette.buttonFill(for: state), in: Capsule())

                if canExtendByFiveMinutes {
                    Text("+5")
                        .font(.caption.weight(.medium).monospacedDigit())
                        .foregroundStyle(palette.textPrimary)
                        .padding(.horizontal, 10)
                        .frame(minHeight: 30)
                        .background(palette.surfaceSecondary, in: Capsule())
                }

                Text("Ouvrir")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.statusText(for: .focus))
                    .padding(.horizontal, 10)
                    .frame(minHeight: 30)
                    .background(palette.surfaceSecondary, in: Capsule())
            }
        }
    }

    private var canExtendByFiveMinutes: Bool {
        state == .focusing || state == .focusPaused
    }

    private var primaryTitle: String {
        switch state {
        case .ready: return "Démarrer"
        case .focusing, .takingBreak: return "Suspendre"
        case .focusPaused: return "Reprendre"
        case .breakReady: return "Pause"
        case .pendingSave: return "Réessayer"
        }
    }

    private var primarySymbol: String {
        switch state {
        case .focusing, .takingBreak: return "pause.fill"
        case .pendingSave: return "arrow.clockwise"
        case .ready, .focusPaused, .breakReady: return "play.fill"
        }
    }

    private var expandedMetaText: String {
        switch state {
        case .ready: return "25 min"
        case .focusing: return "Fin 15:11"
        case .focusPaused: return "Temps figé"
        case .breakReady: return "Pause prête"
        case .takingBreak: return "Fin 15:17"
        case .pendingSave: return "Réessai requis"
        }
    }

    private var stateSymbol: String {
        switch state {
        case .ready, .focusing: return "timer"
        case .focusPaused: return "pause.circle.fill"
        case .breakReady, .takingBreak: return "leaf.fill"
        case .pendingSave: return "exclamationmark.triangle.fill"
        }
    }

    private var timeText: String {
        switch state {
        case .focusing: return "18:45"
        case .focusPaused: return "14:20"
        case .takingBreak: return "03:30"
        case .pendingSave: return "00:00"
        default: return "25:00"
        }
    }

    private var compactState: String {
        switch state {
        case .pendingSave: return "À enregistrer"
        default: return shortState
        }
    }

    private var shortState: String {
        switch state {
        case .ready: return "Prêt"
        case .focusing: return "Concentration"
        case .focusPaused: return "Suspendu"
        case .breakReady, .takingBreak: return "Récupération"
        case .pendingSave: return "Enregistrement en attente"
        }
    }
}
#endif
