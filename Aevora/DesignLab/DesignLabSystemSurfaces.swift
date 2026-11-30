#if DEBUG
import SwiftUI

// MARK: - 1. Dynamic Island & Lock Screen Live Activities Board

enum LabSystemSurfaceState: String {
    case focusingMasked = "Concentration · Titre masqué"
    case focusingAuthorized = "Concentration · Titre autorisé"
    case paused = "Concentration suspendue"
    case recoveryBreak = "Pause de récupération"
    case expiredReconcile = "Fin attendue · Réconciliation"
}

struct LabLiveActivityBoard: View {
    @Environment(\.colorScheme) private var colorScheme
    private var palette: LabPalette { .target(colorScheme: .dark) } // Island is always dark; Lock Screen shown on dark/light card

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Dynamic Island & Live Activities")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.white)
                    Text("Contraintes ActivityKit · Confidentialité par défaut (titre masqué) · Transitions sans état inventé")
                        .font(.caption)
                        .foregroundStyle(Color.white.opacity(0.68))
                }

                // Row 1: Minimal & Compact Island Pills
                VStack(alignment: .leading, spacing: 10) {
                    Text("MINIMAL & COMPACT")
                        .font(.system(size: 10.5, weight: .semibold))
                        .tracking(0.8)
                        .foregroundStyle(Color.white.opacity(0.6))

                    HStack(spacing: 14) {
                        minimalIsland(symbol: "timer", tint: palette.identityBlue, progress: 0.75)
                        minimalIsland(symbol: "pause.fill", tint: palette.attentionAmber, progress: 0.57)
                        minimalIsland(symbol: "leaf.fill", tint: palette.recoveryGreen, progress: 0.70)

                        compactIsland(symbol: "timer", time: "18:45", tint: palette.identityBlue, progress: 0.75)
                        compactIsland(symbol: "pause.fill", time: "14:20", tint: palette.attentionAmber, progress: 0.57)
                        compactIsland(symbol: "leaf.fill", time: "03:30", tint: palette.recoveryGreen, progress: 0.70)
                    }
                }

                // Row 2: Expanded Dynamic Island States
                VStack(alignment: .leading, spacing: 10) {
                    Text("DYNAMIC ISLAND DÉVELOPPÉE")
                        .font(.system(size: 10.5, weight: .semibold))
                        .tracking(0.8)
                        .foregroundStyle(Color.white.opacity(0.6))

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                        expandedIsland(state: .focusingMasked)
                        expandedIsland(state: .focusingAuthorized)
                        expandedIsland(state: .paused)
                        expandedIsland(state: .recoveryBreak)
                        expandedIsland(state: .expiredReconcile)
                    }
                }

                // Row 3: Lock Screen Live Activities
                VStack(alignment: .leading, spacing: 10) {
                    Text("LIVE ACTIVITY · ÉCRAN VERROUILLÉ")
                        .font(.system(size: 10.5, weight: .semibold))
                        .tracking(0.8)
                        .foregroundStyle(Color.white.opacity(0.6))

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                        lockScreenBanner(state: .focusingMasked)
                        lockScreenBanner(state: .focusingAuthorized)
                        lockScreenBanner(state: .paused)
                        lockScreenBanner(state: .expiredReconcile)
                    }
                }
            }
            .padding(20)
        }
        .background(Color(red: 0.05, green: 0.06, blue: 0.08))
    }

    private func minimalIsland(symbol: String, tint: Color, progress: Double) -> some View {
        ZStack {
            Circle().stroke(tint.opacity(0.25), lineWidth: 2.5)
            Circle().trim(from: 0, to: progress)
                .stroke(tint, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(tint)
        }
        .frame(width: 34, height: 34)
        .padding(4)
        .background(Color.black, in: Circle())
        .overlay { Circle().strokeBorder(Color.white.opacity(0.14), lineWidth: 0.75) }
    }

    private func compactIsland(symbol: String, time: String, tint: Color, progress: Double) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().stroke(tint.opacity(0.25), lineWidth: 2)
                Circle().trim(from: 0, to: progress)
                    .stroke(tint, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Image(systemName: symbol)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(tint)
            }
            .frame(width: 20, height: 20)

            Spacer(minLength: 18) // camera cutout space

            Text(time)
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(tint)
        }
        .padding(.horizontal, 10)
        .frame(height: 34)
        .background(Color.black, in: Capsule())
        .overlay { Capsule().strokeBorder(Color.white.opacity(0.14), lineWidth: 0.75) }
    }

    private func expandedIsland(state: LabSystemSurfaceState) -> some View {
        let tint = stateTint(state)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: stateSymbol(state))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(tint)
                    Text(stateBadge(state))
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(tint)
                }
                Spacer()
                Text(stateTime(state))
                    .font(.title2.weight(.light).monospacedDigit())
                    .foregroundStyle(state == .expiredReconcile ? palette.attentionAmber : .white)
            }

            Text(stateDisplayTitle(state))
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.white)
                .lineLimit(1)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.15))
                    Capsule().fill(tint).frame(width: geo.size.width * stateProgress(state))
                }
            }
            .frame(height: 4)

            HStack(spacing: 8) {
                if state == .expiredReconcile {
                    islandButton("Ouvrir Aevora pour confirmer", tint: palette.attentionAmber)
                } else {
                    islandButton(state == .paused ? "Reprendre" : "Suspendre", tint: tint)
                    if state != .recoveryBreak {
                        islandButton("+5 min", tint: Color.white.opacity(0.22))
                    }
                }
            }
        }
        .padding(14)
        .background(Color.black, in: RoundedRectangle(cornerRadius: 24))
        .overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(Color.white.opacity(0.16), lineWidth: 0.75) }
    }

    private func lockScreenBanner(state: LabSystemSurfaceState) -> some View {
        let tint = stateTint(state)
        return HStack(spacing: 12) {
            ZStack {
                Circle().stroke(tint.opacity(0.25), lineWidth: 3)
                Circle().trim(from: 0, to: stateProgress(state))
                    .stroke(tint, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Image(systemName: stateSymbol(state))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(tint)
            }
            .frame(width: 38, height: 38)

            VStack(alignment: .leading, spacing: 2) {
                Text(stateBadge(state))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(tint)
                Text(stateDisplayTitle(state))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(state == .expiredReconcile ? "Échéance atteinte · Ouvrir l’app" : "Fin prévue à 15:11")
                    .font(.caption2)
                    .foregroundStyle(Color.white.opacity(0.68))
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(stateTime(state))
                    .font(.title3.weight(.medium).monospacedDigit())
                    .foregroundStyle(.white)
                Text(state == .expiredReconcile ? "Confirmer" : (state == .paused ? "Reprendre" : "Suspendre"))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(tint)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(tint.opacity(0.18), in: Capsule())
            }
        }
        .padding(14)
        .background(Color(red: 0.12, green: 0.14, blue: 0.18), in: RoundedRectangle(cornerRadius: 20))
        .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(Color.white.opacity(0.15), lineWidth: 0.75) }
    }

    private func islandButton(_ title: String, tint: Color) -> some View {
        Text(title)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 30)
            .background(tint, in: Capsule())
    }

    private func stateTint(_ state: LabSystemSurfaceState) -> Color {
        switch state {
        case .focusingMasked, .focusingAuthorized: return palette.identityBlue
        case .paused, .expiredReconcile: return palette.attentionAmber
        case .recoveryBreak: return palette.recoveryGreen
        }
    }

    private func stateSymbol(_ state: LabSystemSurfaceState) -> String {
        switch state {
        case .focusingMasked, .focusingAuthorized: return "timer"
        case .paused: return "pause.circle.fill"
        case .recoveryBreak: return "leaf.fill"
        case .expiredReconcile: return "clock.badge.exclamationmark"
        }
    }

    private func stateBadge(_ state: LabSystemSurfaceState) -> String {
        switch state {
        case .focusingMasked, .focusingAuthorized: return "Concentration"
        case .paused: return "Suspendue"
        case .recoveryBreak: return "Récupération"
        case .expiredReconcile: return "Fin attendue"
        }
    }

    private func stateTime(_ state: LabSystemSurfaceState) -> String {
        switch state {
        case .focusingMasked, .focusingAuthorized: return "18:45"
        case .paused: return "14:20"
        case .recoveryBreak: return "03:30"
        case .expiredReconcile: return "00:00"
        }
    }

    private func stateProgress(_ state: LabSystemSurfaceState) -> Double {
        switch state {
        case .focusingMasked, .focusingAuthorized: return 0.75
        case .paused: return 0.57
        case .recoveryBreak: return 0.70
        case .expiredReconcile: return 0.02
        }
    }

    private func stateDisplayTitle(_ state: LabSystemSurfaceState) -> String {
        switch state {
        case .focusingMasked: return "Session en cours (titre masqué)"
        case .focusingAuthorized: return LabFixtures.tasks[0].title
        case .paused: return "Concentration suspendue"
        case .recoveryBreak: return "Pause courte · Cycle 2/4"
        case .expiredReconcile: return "Synchronisation requise dans Aevora"
        }
    }
}

// MARK: - 2. Widgets (Small / Medium / Edge States) & Control Center

struct LabWidgetsBoard: View {
    @Environment(\.colorScheme) private var colorScheme
    private var palette: LabPalette { .target(colorScheme: colorScheme) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Widgets & Centre de contrôle")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(palette.textPrimary)
                    Text("Identité partagée · Confidentialité titre · États App Group / profil supprimé / snapshot périmé")
                        .font(.caption)
                        .foregroundStyle(palette.textSecondary)
                }

                // Small Widgets (158x158pt equivalent grid)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: 4), spacing: 14) {
                    smallWidget(title: "Prêt · 25 min", time: "25:00", sub: "Démarrer", tint: palette.identityBlue, symbol: "play.fill", prog: 0.6)
                    smallWidget(title: "Profil · Profond", time: "50:00", sub: "Travail profond", tint: palette.identityBlue, symbol: "slider.horizontal.3", prog: 0.85)
                    smallWidget(title: "Actif", time: "18:45", sub: "Suspendre", tint: palette.identityBlue, symbol: "pause.fill", prog: 0.75)
                    smallWidget(title: "Suspendu", time: "14:20", sub: "Reprendre", tint: palette.attentionAmber, symbol: "pause.circle.fill", prog: 0.57)
                }

                // Medium Widgets (330x158pt)
                HStack(spacing: 14) {
                    mediumWidget(
                        badge: "Concentration · Titre autorisé",
                        title: LabFixtures.tasks[0].title,
                        time: "18:45",
                        meta: "Fin à 15:11 · Cycle 2/4",
                        cta: "Suspendre",
                        tint: palette.identityBlue,
                        prog: 0.75
                    )
                    mediumWidget(
                        badge: "Pause de récupération",
                        title: "Session de 25 min enregistrée",
                        time: "03:30",
                        meta: "Pause courte · Sans impact historique",
                        cta: "Suspendre",
                        tint: palette.recoveryGreen,
                        prog: 0.70
                    )
                }

                // Edge / Error Widgets (3-column equal grid)
                HStack(spacing: 14) {
                    edgeWidget(
                        symbol: "clock.badge.exclamationmark",
                        title: "Snapshot périmé",
                        message: "Échéance dépassée. Ouvrir Aevora pour synchroniser.",
                        tint: palette.attentionAmber
                    )
                    edgeWidget(
                        symbol: "person.crop.circle.badge.xmark",
                        title: "Profil supprimé",
                        message: "Le profil configuré n’existe plus. Choisir un profil.",
                        tint: palette.attentionAmber
                    )
                    edgeWidget(
                        symbol: "externaldrive.badge.exclamationmark",
                        title: "App Group absent",
                        message: "Données partagées inaccessibles. Ouvrir l’application.",
                        tint: palette.errorRed
                    )
                }

                // Control Center Dedicated Row (1x1 + 2x1 iOS Controls)
                controlCenterModule
            }
            .padding(24)
        }
        .background(palette.canvas)
    }

    private func smallWidget(title: String, time: String, sub: String, tint: Color, symbol: String, prog: Double) -> some View {
        LabCardSurface(palette: palette, cornerRadius: 22, padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: symbol)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(tint)
                        .frame(width: 24, height: 24)
                        .background(tint.opacity(0.14), in: Circle())
                    Spacer()
                    Text(title)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(palette.textSecondary)
                        .lineLimit(1)
                }
                Spacer()
                Text(time)
                    .font(.system(size: 30, weight: .light).monospacedDigit())
                    .foregroundStyle(palette.textPrimary)
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(palette.surfaceSecondary)
                        Capsule().fill(tint).frame(width: g.size.width * prog)
                    }
                }
                .frame(height: 4)
                Text(sub)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(tint)
            }
            .frame(maxWidth: .infinity, minHeight: 130, maxHeight: 130, alignment: .leading)
        }
    }

    private func mediumWidget(badge: String, title: String, time: String, meta: String, cta: String, tint: Color, prog: Double) -> some View {
        LabCardSurface(palette: palette, cornerRadius: 22, padding: 16) {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    LabStatusPill(text: badge, symbol: "timer", tint: tint, palette: palette)
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.textPrimary)
                        .lineLimit(2)
                    Text(meta)
                        .font(.caption2)
                        .foregroundStyle(palette.textSecondary)
                    Spacer()
                    Text(cta)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(tint, in: Capsule())
                }
                Spacer()
                LabSignatureDial(
                    direction: .quietIntelligence,
                    palette: palette,
                    state: tint == palette.recoveryGreen ? .takingBreak : .focusing,
                    displayedSeconds: tint == palette.recoveryGreen ? 210 : 1125,
                    totalMinutes: tint == palette.recoveryGreen ? 5 : 25,
                    activeProgress: prog,
                    subtitleText: "",
                    apertureLabel: "",
                    diameter: 106,
                    compact: true
                )
            }
            .frame(maxWidth: .infinity, minHeight: 126, maxHeight: 126)
        }
    }

    private func edgeWidget(symbol: String, title: String, message: String, tint: Color) -> some View {
        LabCardSurface(palette: palette, cornerRadius: 20, padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: symbol)
                    .font(.title3)
                    .foregroundStyle(tint)
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)
                Text(message)
                    .font(.caption2)
                    .foregroundStyle(palette.textSecondary)
                Spacer()
                Text("Ouvrir Aevora")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(palette.identityBlue)
            }
            .frame(maxWidth: .infinity, minHeight: 112, maxHeight: 112, alignment: .leading)
        }
    }

    private var controlCenterModule: some View {
        LabCardSurface(palette: palette, cornerRadius: 20, padding: 14) {
            HStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    LabSectionLabel(title: "Control Center (iOS · Action Button)", palette: palette)
                    Text("Contrôle bref idempotent · Statut + commande supportée")
                        .font(.caption)
                        .foregroundStyle(palette.textSecondary)
                }
                Spacer()
                HStack(spacing: 14) {
                    VStack(spacing: 4) {
                        Image(systemName: "timer")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .background(palette.actionPrimaryFill, in: Circle())
                        Text("Focus 25m")
                            .font(.caption2)
                            .foregroundStyle(palette.textSecondary)
                    }
                    HStack(spacing: 10) {
                        Image(systemName: "pause.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(width: 36, height: 36)
                            .background(palette.actionPrimaryFill, in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text("18:45 restant")
                                .font(.caption.weight(.semibold).monospacedDigit())
                                .foregroundStyle(palette.textPrimary)
                            Text("Toucher : Suspendre")
                                .font(.caption2)
                                .foregroundStyle(palette.textSecondary)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(palette.surfaceSecondary, in: Capsule())
                }
            }
            .frame(maxWidth: .infinity)
        }
    }
}

// MARK: - Previews for System Surfaces

#Preview("Live Activities & Dynamic Island") {
    LabLiveActivityBoard()
}

#Preview("Widgets & Control Center (Light)") {
    LabWidgetsBoard()
        .preferredColorScheme(.light)
}

#Preview("Widgets & Control Center (Dark)") {
    LabWidgetsBoard()
        .preferredColorScheme(.dark)
}
#endif
