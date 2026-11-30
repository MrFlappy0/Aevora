#if DEBUG
import SwiftUI

/// Stage 1 Comparative Exploration:
/// Evaluates Direction A (Pure Precision), Direction B (Quiet Intelligence), and Direction C (Refined Atmosphere)
/// across macOS Focus Workspace, iPhone Focus, and Menu Bar Command Center in Light & Dark modes.

// MARK: - 1. macOS Focus Workspace Comparative Prototype (900x700)

struct LabComparativeMacFocusView: View {
    @Environment(\.colorScheme) private var colorScheme
    let direction: LabDirection
    let state: LabSessionState

    private var palette: LabPalette {
        LabPalette(colorScheme: colorScheme, increasedContrast: false, reduceTransparency: false, direction: direction)
    }

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Rectangle().fill(palette.border).frame(width: 1)
            mainWorkspace
        }
        .background(palette.canvas)
    }

    private var sidebar: some View {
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
                sidebarItem("Concentration", symbol: "timer", selected: true)
                sidebarItem("Tâches", symbol: "checklist", selected: false, badge: "4")
                sidebarItem("Historique", symbol: "clock", selected: false)
                sidebarItem("Réglages", symbol: "gearshape", selected: false)
            }
            .padding(.horizontal, 10)

            Spacer()

            if direction != .purePrecision {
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
                .background(palette.surfacePrimary.opacity(direction == .refinedAtmosphere ? 0.85 : 1), in: RoundedRectangle(cornerRadius: 12))
                .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(palette.border, lineWidth: 0.75) }
                .padding(12)
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Rectangle().fill(palette.border).frame(height: 0.5)
                    Text("AUJOURD’HUI · 1H 40M")
                        .font(.system(size: 10, weight: .semibold))
                        .tracking(0.8)
                        .foregroundStyle(palette.textTertiary)
                        .padding(.top, 10)
                    Text("4 sessions enregistrées")
                        .font(.caption)
                        .foregroundStyle(palette.textSecondary)
                }
                .padding(14)
            }
        }
        .frame(width: direction == .purePrecision ? 188 : 204)
        .background(direction == .refinedAtmosphere ? palette.surfaceSecondary.opacity(0.65) : palette.surfaceSecondary.opacity(0.45))
    }

    private func sidebarItem(_ title: String, symbol: String, selected: Bool, badge: String? = nil) -> some View {
        HStack(spacing: 9) {
            Image(systemName: symbol)
                .font(.subheadline.weight(selected ? .semibold : .regular))
                .foregroundStyle(selected ? palette.identityBlue : palette.textSecondary)
                .frame(width: 18)
            Text(title)
                .font(.subheadline.weight(selected ? .semibold : .regular))
                .foregroundStyle(selected ? palette.textPrimary : palette.textSecondary)
            Spacer()
            if let badge {
                Text(badge)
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

    private var mainWorkspace: some View {
        VStack(spacing: 0) {
            macToolbar
            Rectangle().fill(palette.border).frame(height: 0.75)
            HStack(spacing: 0) {
                focusStage
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                Rectangle().fill(palette.border).frame(width: 0.75)
                preparationInspector
                    .frame(width: direction == .purePrecision ? 268 : 292)
            }
        }
    }

    private var macToolbar: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 1) {
                Text(state == .focusing ? "Concentration en cours" : "Concentration")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)
                if direction == .quietIntelligence {
                    Text("Cycle 2 sur 4 · Pause courte 5 min ensuite")
                        .font(.caption)
                        .foregroundStyle(palette.textSecondary)
                }
            }
            Spacer()
            if direction != .purePrecision {
                HStack(spacing: 6) {
                    toolbarPill("Travail profond", symbol: "slider.horizontal.3")
                    toolbarIcon("macwindow.on.rectangle")
                    toolbarIcon("arrow.up.left.and.arrow.down.right")
                }
            } else {
                HStack(spacing: 14) {
                    Image(systemName: "macwindow.on.rectangle")
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                    Image(systemName: "gearshape")
                }
                .font(.subheadline)
                .foregroundStyle(palette.textSecondary)
            }
        }
        .padding(.horizontal, 20)
        .frame(height: 52)
        .background(palette.surfacePrimary.opacity(0.75))
    }

    private func toolbarPill(_ title: String, symbol: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: symbol)
            Text(title)
        }
        .font(.caption.weight(.medium))
        .foregroundStyle(palette.textPrimary)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(palette.surfaceSecondary, in: Capsule())
        .overlay { Capsule().strokeBorder(palette.border, lineWidth: 0.75) }
    }

    private func toolbarIcon(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.subheadline)
            .foregroundStyle(palette.textSecondary)
            .frame(width: 30, height: 30)
            .background(palette.surfaceSecondary, in: Circle())
            .overlay { Circle().strokeBorder(palette.border, lineWidth: 0.75) }
    }

    private var focusStage: some View {
        ZStack {
            if direction == .refinedAtmosphere {
                RadialGradient(
                    colors: [palette.identityBlue.opacity(palette.isDark ? 0.14 : 0.08), .clear],
                    center: .top,
                    startRadius: 20,
                    endRadius: 360
                )
            }

            VStack(spacing: 24) {
                // Linked task context
                VStack(spacing: 6) {
                    HStack(spacing: 6) {
                        Image(systemName: state == .focusing ? "timer" : "link")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(palette.tint(for: state))
                        Text(state == .focusing ? "EN COURS · ARCHITECTURE IOS" : "TÂCHE LIÉE · ARCHITECTURE IOS")
                            .font(.system(size: 11, weight: .semibold))
                            .tracking(0.6)
                            .foregroundStyle(palette.tint(for: state))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(palette.tint(for: state).opacity(0.10), in: Capsule())

                    Text("Finaliser les spécifications d’architecture")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(palette.textPrimary)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .frame(maxWidth: 340)
                }

                LabSignatureDial(
                    direction: direction,
                    palette: palette,
                    state: state,
                    displayedSeconds: state == .focusing ? 1125 : 25 * 60,
                    totalMinutes: 25,
                    activeProgress: state == .focusing ? 0.75 : 1.0,
                    subtitleText: state == .focusing ? "Fin à 15:11" : "Tourner ou saisir la durée",
                    apertureLabel: state == .focusing ? "CYCLE 2/4" : "25 MIN",
                    diameter: 248
                )

                // Primary + Secondary Controls
                HStack(spacing: 12) {
                    Text(state == .focusing ? "Suspendre" : "Démarrer")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 28)
                        .frame(height: 40)
                        .background(palette.actionFill(for: state), in: Capsule())

                    if state == .focusing {
                        Text("+5 min")
                            .font(.subheadline.weight(.medium).monospacedDigit())
                            .foregroundStyle(palette.textPrimary)
                            .padding(.horizontal, 16)
                            .frame(height: 40)
                            .background(palette.surfacePrimary, in: Capsule())
                            .overlay { Capsule().strokeBorder(palette.border, lineWidth: 1) }

                        Text("Terminer")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.textSecondary)
                            .padding(.horizontal, 16)
                            .frame(height: 40)
                            .background(palette.surfacePrimary, in: Capsule())
                            .overlay { Capsule().strokeBorder(palette.border, lineWidth: 1) }
                    }
                }
                .padding(direction == .refinedAtmosphere ? 8 : 0)
                .background(
                    direction == .refinedAtmosphere ? palette.surfacePrimary.opacity(0.85) : .clear,
                    in: Capsule()
                )
                .overlay {
                    if direction == .refinedAtmosphere {
                        Capsule().strokeBorder(palette.border, lineWidth: 0.75)
                    }
                }
            }
            .padding(28)
        }
    }

    private var preparationInspector: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(direction == .purePrecision ? "PRÉPARATION" : "Préparation")
                .font(direction == .purePrecision ? .system(size: 11, weight: .semibold) : .subheadline.weight(.semibold))
                .tracking(direction == .purePrecision ? 0.9 : 0)
                .foregroundStyle(direction == .purePrecision ? palette.textTertiary : palette.textPrimary)

            // Duration Presets
            VStack(alignment: .leading, spacing: 8) {
                Text("Durée (1–180 min)")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.textSecondary)
                HStack(spacing: 6) {
                    ForEach([15, 25, 45, 60, 90], id: \.self) { min in
                        let selected = min == 25
                        Text("\(min)")
                            .font(.subheadline.weight(selected ? .semibold : .medium).monospacedDigit())
                            .foregroundStyle(selected ? .white : palette.textPrimary)
                            .frame(maxWidth: .infinity, minHeight: 32)
                            .background(selected ? palette.actionPrimaryFill : palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: 8))
                    }
                }
            }

            Rectangle().fill(palette.border).frame(height: 0.75)

            // Active Profile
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

            // Task Link & Suggestions
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Tâche & file")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(palette.textSecondary)
                    Spacer()
                    Text("Détacher")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(palette.textSecondary)
                }
                HStack {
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

                VStack(alignment: .leading, spacing: 6) {
                    ForEach(LabFixtures.tasks.prefix(3)) { task in
                        let isSelected = task.id == LabFixtures.tasks[0].id
                        HStack(spacing: 8) {
                            Image(systemName: isSelected ? "record.circle.fill" : "circle")
                                .font(.caption)
                                .foregroundStyle(isSelected ? palette.identityBlue : palette.textTertiary)
                            Text(task.title)
                                .font(.caption.weight(isSelected ? .semibold : .regular))
                                .foregroundStyle(palette.textPrimary)
                                .lineLimit(1)
                            Spacer()
                            Text("\(task.completedSessions)/\(task.estimatedSessions)")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(palette.textTertiary)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(isSelected ? palette.identityBlue.opacity(0.08) : .clear, in: RoundedRectangle(cornerRadius: 7))
                    }
                }
            }

            Spacer()

            // Cycle Footer
            HStack(spacing: 8) {
                Image(systemName: "circle.grid.2x2")
                    .font(.caption)
                    .foregroundStyle(palette.identityBlue)
                Text("Cycle : session 2/4 · pause 5 min")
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
}

// MARK: - 2. iPhone Focus Comparative Prototype (393x852)

struct LabComparativePhoneFocusView: View {
    @Environment(\.colorScheme) private var colorScheme
    let direction: LabDirection
    let state: LabSessionState

    private var palette: LabPalette {
        LabPalette(colorScheme: colorScheme, increasedContrast: false, reduceTransparency: false, direction: direction)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top Nav Strip
            HStack {
                Text("Concentration")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)
                Spacer()
                HStack(spacing: 14) {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                    Image(systemName: "gearshape")
                }
                .font(.body)
                .foregroundStyle(palette.textSecondary)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 8)

            ScrollView {
                VStack(spacing: direction == .purePrecision ? 22 : 20) {
                    // Task Header
                    VStack(spacing: 6) {
                        HStack(spacing: 5) {
                            Image(systemName: state == .focusing ? "timer" : "link")
                                .font(.caption2.weight(.semibold))
                            Text(state == .focusing ? "Concentration · Architecture iOS" : "Tâche liée · Architecture iOS")
                                .font(.caption.weight(.semibold))
                        }
                        .foregroundStyle(palette.tint(for: state))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(palette.tint(for: state).opacity(0.11), in: Capsule())

                        Text("Finaliser les spécifications d’architecture")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(palette.textPrimary)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                    }
                    .padding(.top, 10)

                    // Signature Dial
                    LabSignatureDial(
                        direction: direction,
                        palette: palette,
                        state: state,
                        displayedSeconds: state == .focusing ? 1125 : 25 * 60,
                        totalMinutes: 25,
                        activeProgress: state == .focusing ? 0.75 : 1.0,
                        subtitleText: state == .focusing ? "Fin à 15:11" : "Tourner pour ajuster",
                        apertureLabel: state == .focusing ? "CYCLE 2/4" : "25 MIN",
                        diameter: 244
                    )
                    .padding(.vertical, 4)

                    // Presets strip
                    HStack(spacing: 8) {
                        ForEach([15, 25, 45, 60, 90], id: \.self) { m in
                            let selected = m == 25
                            Text("\(m)m")
                                .font(.subheadline.weight(selected ? .semibold : .medium).monospacedDigit())
                                .foregroundStyle(selected ? .white : palette.textPrimary)
                                .frame(maxWidth: .infinity, minHeight: 36)
                                .background(
                                    selected ? palette.actionPrimaryFill : palette.surfacePrimary,
                                    in: Capsule()
                                )
                                .overlay {
                                    if !selected {
                                        Capsule().strokeBorder(palette.border, lineWidth: 0.75)
                                    }
                                }
                        }
                    }

                    // Context / Preparation Card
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
                            Text("Finaliser les spécifications d’architecture")
                                .font(.subheadline)
                                .foregroundStyle(palette.textPrimary)
                                .lineLimit(1)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption2)
                                .foregroundStyle(palette.textTertiary)
                        }
                        .padding(10)
                        .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: 10))

                        HStack(spacing: 8) {
                            Label("Travail profond · 50/10", systemImage: "slider.horizontal.3")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(palette.textSecondary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(palette.surfaceSecondary, in: Capsule())
                            Label("Épinglées", systemImage: "pin")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(palette.textSecondary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(palette.surfaceSecondary, in: Capsule())
                            Spacer()
                        }
                    }
                    .padding(14)
                    .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: direction == .purePrecision ? 14 : 18))
                    .overlay {
                        RoundedRectangle(cornerRadius: direction == .purePrecision ? 14 : 18)
                            .strokeBorder(palette.border, lineWidth: 0.75)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
            }

            // Bottom Primary CTA & Native Tab Bar Mock
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    HStack(spacing: 8) {
                        Image(systemName: state == .focusing ? "pause.fill" : "play.fill")
                        Text(state == .focusing ? "Suspendre" : "Démarrer")
                    }
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(palette.actionFill(for: state), in: Capsule())
                }
                .padding(.horizontal, 20)

                // Native Tab Bar silhouette
                HStack {
                    tabItem("Concentration", symbol: "timer", active: true)
                    tabItem("Tâches", symbol: "checklist", active: false)
                    tabItem("Historique", symbol: "clock", active: false)
                    tabItem("Réglages", symbol: "gearshape", active: false)
                }
                .padding(.horizontal, 12)
                .padding(.top, 8)
                .padding(.bottom, 10)
                .background(palette.surfacePrimary.opacity(0.92))
                .overlay(alignment: .top) {
                    Rectangle().fill(palette.border).frame(height: 0.5)
                }
            }
        }
        .background(palette.canvas)
    }

    private func tabItem(_ title: String, symbol: String, active: Bool) -> some View {
        VStack(spacing: 3) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: active ? .semibold : .regular))
            Text(title)
                .font(.system(size: 10, weight: active ? .semibold : .regular))
        }
        .foregroundStyle(active ? palette.identityBlue : palette.textSecondary)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - 3. macOS Menu Bar Command Center Comparative Prototype (348x520)

struct LabComparativeMenuBarView: View {
    @Environment(\.colorScheme) private var colorScheme
    let direction: LabDirection
    let state: LabSessionState

    private var palette: LabPalette {
        LabPalette(colorScheme: colorScheme, increasedContrast: false, reduceTransparency: false, direction: direction)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Top Status + Today Goal
            HStack(spacing: 8) {
                Label(state == .focusing ? "Concentration" : "Prêt", systemImage: state == .focusing ? "timer" : "circle.inset.filled")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.tint(for: state))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(palette.tint(for: state).opacity(0.12), in: Capsule())
                Spacer()
                HStack(spacing: 6) {
                    Text("1 h 40 / 2 h")
                        .font(.caption.weight(.medium).monospacedDigit())
                        .foregroundStyle(palette.textSecondary)
                    Circle()
                        .trim(from: 0, to: 0.83)
                        .stroke(palette.identityBlue, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 14, height: 14)
                        .background(Circle().stroke(palette.border, lineWidth: 2.5))
                }
            }

            // Hero Countdown + Task Context
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline) {
                    Text(state == .focusing ? "18:45" : "25:00")
                        .font(.system(size: 40, weight: direction == .purePrecision ? .ultraLight : .light).monospacedDigit())
                        .foregroundStyle(palette.textPrimary)
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(state == .focusing ? "Fin à 15:11" : "Pause 5 min")
                            .font(.caption.weight(.medium).monospacedDigit())
                            .foregroundStyle(palette.textSecondary)
                        Text("Travail profond")
                            .font(.caption2)
                            .foregroundStyle(palette.textTertiary)
                    }
                }
                if state == .focusing {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(palette.textPrimary.opacity(0.08))
                            Capsule().fill(palette.identityBlue).frame(width: geo.size.width * 0.75)
                        }
                    }
                    .frame(height: 4)
                }
                Text("Finaliser les spécifications d’architecture")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.textPrimary)
                    .lineLimit(1)
            }
            .padding(12)
            .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: 12))
            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(palette.border, lineWidth: 0.75) }

            if state == .ready {
                // Quick Durations + Profile + Task Search
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 6) {
                        ForEach([15, 25, 45, 60, 90], id: \.self) { m in
                            let sel = m == 25
                            Text("\(m)m")
                                .font(.caption.weight(sel ? .semibold : .medium).monospacedDigit())
                                .foregroundStyle(sel ? .white : palette.textPrimary)
                                .frame(maxWidth: .infinity, minHeight: 28)
                                .background(sel ? palette.actionPrimaryFill : palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: 7))
                        }
                    }

                    HStack(spacing: 6) {
                        Image(systemName: "magnifyingglass")
                            .font(.caption)
                            .foregroundStyle(palette.textTertiary)
                        Text("Chercher tâche ou saisir un titre…")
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
                                    .foregroundStyle(palette.identityBlue)
                                Text(item)
                                    .font(.caption)
                                    .foregroundStyle(palette.textPrimary)
                                    .lineLimit(1)
                                Spacer()
                            }
                        }
                    }
                }
            }

            // Primary Action + Secondary Row
            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: state == .focusing ? "pause.fill" : "play.fill")
                    Text(state == .focusing ? "Suspendre" : "Démarrer")
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 38)
                .background(palette.actionFill(for: state), in: RoundedRectangle(cornerRadius: 10))

                if state == .focusing {
                    HStack(spacing: 8) {
                        menuSecondaryButton("+5 min")
                        menuSecondaryButton("Conserver")
                        menuSecondaryButton("Abandonner", destructive: true)
                    }
                }
            }

            Rectangle().fill(palette.border).frame(height: 0.75)

            // Footer utility row
            HStack {
                Label("Mini-minuteur", systemImage: "macwindow.on.rectangle")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.textSecondary)
                Spacer()
                Label("Fenêtre principale", systemImage: "arrow.up.forward.app")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.identityBlue)
            }
        }
        .padding(16)
        .frame(maxWidth: 348, maxHeight: .infinity, alignment: .top)
        .background(palette.canvas)
    }

    private func menuSecondaryButton(_ title: String, destructive: Bool = false) -> some View {
        Text(title)
            .font(.caption.weight(.medium))
            .foregroundStyle(destructive ? palette.errorRed : palette.textPrimary)
            .frame(maxWidth: .infinity, minHeight: 30)
            .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: 8))
            .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(palette.border, lineWidth: 0.75) }
    }
}

// MARK: - iPhone Previews for Stage 1 Comparison (Light & Dark)

#Preview("Stage 1 — Dir A Precision (iPhone Light)") {
    LabComparativePhoneFocusView(direction: .purePrecision, state: .ready)
        .preferredColorScheme(.light)
}

#Preview("Stage 1 — Dir B Quiet Intelligence (iPhone Light)") {
    LabComparativePhoneFocusView(direction: .quietIntelligence, state: .ready)
        .preferredColorScheme(.light)
}

#Preview("Stage 1 — Dir C Refined Atmosphere (iPhone Light)") {
    LabComparativePhoneFocusView(direction: .refinedAtmosphere, state: .ready)
        .preferredColorScheme(.light)
}

#Preview("Stage 1 — Dir A Precision (iPhone Dark)") {
    LabComparativePhoneFocusView(direction: .purePrecision, state: .ready)
        .preferredColorScheme(.dark)
}

#Preview("Stage 1 — Dir B Quiet Intelligence (iPhone Dark)") {
    LabComparativePhoneFocusView(direction: .quietIntelligence, state: .ready)
        .preferredColorScheme(.dark)
}

#Preview("Stage 1 — Dir C Refined Atmosphere (iPhone Dark)") {
    LabComparativePhoneFocusView(direction: .refinedAtmosphere, state: .ready)
        .preferredColorScheme(.dark)
}
#endif
