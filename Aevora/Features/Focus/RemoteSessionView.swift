import SwiftUI

/// A display-only surface. It owns no timer and offers no timer commands.
struct RemoteSessionView: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let enabled: Bool
    let sessions: [RemoteSessionReceipt]
    let failure: String?
    let localActive: Bool
    var lastCheckedAt: Date? = nil

    var body: some View {
        if let shared = CalendarCoordinator.shared.sharedFocus, shared.enabled {
            SharedFocusStatusView(controller: shared)
        } else if enabled && (!sessions.isEmpty || failure != nil) {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: AevoraSpacing.xs) {
                        headerTitle
                        Spacer(minLength: AevoraSpacing.xs)
                        readOnlyPill
                    }
                    VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
                        headerTitle
                        readOnlyPill
                    }
                }
                if localActive || sessions.count > 1 {
                    Text("Sessions indépendantes en cours. Chaque appareil conserve son minuteur et son historique.")
                        .font(.callout)
                        .foregroundStyle(palette.statusText(for: .attention))
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let failure {
                    HStack(alignment: .top, spacing: AevoraSpacing.xs) {
                        Image(systemName: "wifi.exclamationmark")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(palette.statusText(for: .attention))
                            .accessibilityHidden(true)
                        Text(failure)
                            .font(.footnote)
                            .foregroundStyle(palette.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                ForEach(sessions) { receipt in
                    RemoteSessionReceiptRow(
                        receipt: receipt,
                        lastCheckedAt: lastCheckedAt
                    )
                }
            }
            .padding(AevoraPlatformMetrics.cardPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: AevoraRadius.card, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: AevoraRadius.card, style: .continuous)
                    .strokeBorder(palette.borderSubtle, lineWidth: 1)
            }
        }
    }

    private var headerTitle: some View {
        Label("Session sur un autre appareil", systemImage: "icloud")
            .font(.headline)
            .foregroundStyle(palette.textPrimary)
    }

    private var readOnlyPill: some View {
        AevoraStatusPill(
            title: "Lecture seule",
            systemImage: "eye",
            role: .neutral
        )
    }
}

struct SharedFocusStatusView: View {
    let controller: SharedFocusController
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(controller.status, systemImage: controller.pending ? "clock.arrow.circlepath" : "icloud")
                .font(.footnote)
                .fixedSize(horizontal: false, vertical: true)
            if controller.message != nil || controller.pending {
                HStack {
                    Button("Réessayer") { Task { await controller.synchronize() } }
                    if controller.canResolveConflict {
                        Button("Actualiser après conflit") { Task { await controller.resolveConflict() } }
                    }
                }
                .disabled(controller.busy)
                .font(.footnote)
            }
        }
        .padding(.vertical, 8)
    }
}

private struct RemoteSessionReceiptRow: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let receipt: RemoteSessionReceipt
    let lastCheckedAt: Date?
    @State private var isVisible = true
    @State private var transitionEpoch = Date.now

    var body: some View {
        let now = Date.now
        let _ = transitionEpoch
        let nextTransition = receipt.nextDisplayTransitionDate(after: now)
        Group {
            if !isVisible {
                projection(now: now)
            } else if receipt.projection.phase.running, nextTransition != nil {
                TimelineView(.periodic(from: .now, by: 1)) { timeline in
                    projection(now: timeline.date)
                }
            } else if let nextTransition {
                TimelineView(.explicit([nextTransition])) { timeline in
                    projection(now: timeline.date)
                }
            } else {
                projection(now: now)
            }
        }
        .onAppear {
            isVisible = true
            transitionEpoch = .now
        }
        .onDisappear { isVisible = false }
        .task(id: RemoteTransitionKey(receipt: receipt)) {
            while !Task.isCancelled {
                guard let fireDate = receipt.nextDisplayTransitionDate(after: .now) else { return }
                let delay = max(0.05, fireDate.timeIntervalSinceNow)
                do {
                    try await Task.sleep(for: .seconds(delay))
                } catch {
                    return
                }
                transitionEpoch = .now
            }
        }
    }

    private func deviceSymbol(for device: String) -> String {
        switch device {
        case "Mac": return "laptopcomputer"
        case "iPad": return "ipad"
        default: return "iphone"
        }
    }

    private func phasePresentation(for phase: ActiveSessionProjection.Phase) -> (title: LocalizedStringKey, role: AevoraSemanticRole, symbol: String) {
        switch phase {
        case .focus:
            return ("Concentration", .focus, "timer")
        case .focusPaused:
            return ("Concentration · En pause", .attention, "pause.circle.fill")
        case .rest:
            return ("Pause", .recovery, "leaf.fill")
        case .restPaused:
            return ("Pause · En pause", .attention, "pause.circle.fill")
        case .ended:
            return ("Intervalle terminé", .neutral, "checkmark.circle")
        }
    }

    private func projection(now: Date) -> some View {
        let value = receipt.projection
        let seconds = receipt.remaining(at: now)
        let uncertain = receipt.uncertain(at: now)
        let phaseInfo = phasePresentation(for: value.phase)
        let countdownText = String(format: "%02d:%02d", seconds / 60, seconds % 60)

        return VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
                    deviceRowHeader(device: value.device, phaseInfo: phaseInfo)
                    Text(verbatim: countdownText)
                        .font(.title2.weight(.semibold).monospacedDigit())
                        .foregroundStyle(uncertain ? palette.statusText(for: .attention) : palette.statusText(for: phaseInfo.role))
                }
            } else {
                HStack(alignment: .center, spacing: AevoraSpacing.sm) {
                    VStack(alignment: .leading, spacing: 4) {
                        deviceRowHeader(device: value.device, phaseInfo: phaseInfo)
                    }
                    Spacer(minLength: AevoraSpacing.xs)
                    Text(verbatim: countdownText)
                        .font(.title2.weight(.semibold).monospacedDigit())
                        .foregroundStyle(uncertain ? palette.statusText(for: .attention) : palette.statusText(for: phaseInfo.role))
                        .contentTransition(reduceMotion ? .identity : .numericText(countsDown: value.phase.running))
                }
            }

            if uncertain {
                HStack(alignment: .top, spacing: AevoraSpacing.xs) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.statusText(for: .attention))
                        .accessibilityHidden(true)
                    Text("Information ancienne ou horloge décalée. Ouvre l’appareil propriétaire pour confirmer.")
                        .font(.footnote)
                        .foregroundStyle(palette.statusText(for: .attention))
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                Text("Estimation en lecture seule — aucune commande distante")
                    .font(.footnote)
                    .foregroundStyle(palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            RemoteSessionDetailsDisclosure(
                value: value,
                receivedAt: receipt.receivedAt,
                lastCheckedAt: lastCheckedAt
            )
        }
        .padding(AevoraSpacing.sm)
        .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous))
        .accessibilityElement(children: .contain)
    }

    private func deviceRowHeader(
        device: String,
        phaseInfo: (title: LocalizedStringKey, role: AevoraSemanticRole, symbol: String)
    ) -> some View {
        HStack(spacing: AevoraSpacing.xs) {
            Label {
                Text(verbatim: device)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)
            } icon: {
                Image(systemName: deviceSymbol(for: device))
                    .foregroundStyle(palette.textSecondary)
            }
            AevoraStatusPill(
                title: phaseInfo.title,
                systemImage: phaseInfo.symbol,
                role: phaseInfo.role
            )
        }
    }
}

private struct RemoteSessionDetailsDisclosure: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.locale) private var locale
    let value: ActiveSessionProjection
    let receivedAt: Date
    let lastCheckedAt: Date?
    @State private var isExpanded = false

    var body: some View {
        DisclosureGroup("Détails de réception", isExpanded: $isExpanded) {
            if isExpanded {
                VStack(alignment: .leading, spacing: 4) {
                    LabeledContent("Appareil propriétaire", value: "\(value.device) · \(String(value.ownerID.uuidString.prefix(6)))")
                    LabeledContent("Session · révision", value: "\(String(value.sessionID.uuidString.prefix(6))) · #\(value.revision)")
                    LabeledContent("Publié par le propriétaire", value: value.issuedAt.formatted(Date.FormatStyle(date: .abbreviated, time: .standard).locale(locale)))
                    LabeledContent("Reçu sur cet appareil", value: receivedAt.formatted(Date.FormatStyle(date: .abbreviated, time: .standard).locale(locale)))
                    if let lastCheckedAt {
                        LabeledContent("Dernière lecture iCloud", value: lastCheckedAt.formatted(Date.FormatStyle(date: .abbreviated, time: .standard).locale(locale)))
                    }
                }
                .font(.caption)
                .foregroundStyle(palette.textSecondary)
                .padding(.top, 4)
            }
        }
        .font(.caption.weight(.medium))
        .foregroundStyle(palette.textSecondary)
    }
}

private struct RemoteTransitionKey: Equatable {
    let id: UUID
    let revision: Int64
    let receivedAt: Date
    init(receipt: RemoteSessionReceipt) {
        self.id = receipt.id
        self.revision = receipt.projection.revision
        self.receivedAt = receipt.receivedAt
    }
}

struct ActiveSessionSharingSection: View {
    @Environment(\.aevoraPalette) private var palette
    private var sync: ActiveSessionSync { .shared }
    var body: some View {
        Section("Session commune iCloud") {
            if let shared = CalendarCoordinator.shared.sharedFocus {
                Toggle("Piloter une session commune", isOn: Binding(
                    get: { shared.enabled }, set: { shared.setEnabled($0) }))
                    .disabled(!shared.available || shared.busy || shared.pending)
                Text("Activez ce choix sur chaque appareil. Le titre, les notes et les informations de la session sont partagés dans votre compte iCloud privé. Les commandes attendent une confirmation réseau ; aucune fin n’est enregistrée hors ligne.")
                    .font(.footnote).foregroundStyle(.secondary)
                Text("La session est vérifiée pendant l’exécution de l’app et à son retour au premier plan. Après un arrêt forcé, ouvrez Aevora pour réconcilier la fin.")
                    .font(.footnote).foregroundStyle(.secondary)
                if shared.enabled { SharedFocusStatusView(controller: shared) }
            }
        }
        Section("Consultation des anciens appareils") {
            Toggle("Partager et consulter l’état actif", isOn: Binding(
                get: { sync.isEnabled }, set: { sync.setEnabled($0) }))
                .disabled(!sync.isAvailable || CalendarCoordinator.shared.sharedFocus?.enabled == true)
            Text("Partage facultatif avec ton compte iCloud : identifiants, type d’appareil, concentration ou pause, suspension et échéance. Aucun titre de tâche. Active ce choix sur chaque appareil.")
                .font(.footnote).foregroundStyle(.secondary)
            Text("Vérification toutes les 30 secondes lorsque l’app s’exécute. Livraison et réveil non garantis ; après fermeture ou arrêt forcé, les informations peuvent rester anciennes. Aucun transfert de propriété.")
                .font(.footnote).foregroundStyle(.secondary)
            if let failure = sync.failure {
                Text(failure)
                    .font(.footnote)
                    .foregroundStyle(palette.statusText(for: .attention))
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let checked = sync.lastCheckedAt {
                LabeledContent("Dernière lecture iCloud", value: checked.formatted(date: .abbreviated, time: .standard))
            }
        }
    }
}

#Preview("Remote projection — simulation") {
    let now = Date.now
    let value = ActiveSessionProjection(version: 1, ownerID: UUID(), device: "Mac", sessionID: UUID(),
                                        revision: 3, phase: .focusPaused, issuedAt: now.addingTimeInterval(-180),
                                        deadline: nil, remaining: 1234)
    ScrollView {
        RemoteSessionView(
            enabled: true,
            sessions: [.init(projection: value, receivedAt: now.addingTimeInterval(-30))],
            failure: nil,
            localActive: true,
            lastCheckedAt: now
        )
        .padding()
    }
    .frame(maxWidth: 380)
}
