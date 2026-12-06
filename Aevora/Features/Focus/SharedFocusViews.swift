import SwiftUI

/// The canonical shared controller owns all cross-device state and commands.
struct SharedSessionStatusView: View {
    var body: some View {
        if let shared = CalendarCoordinator.shared.sharedFocus, shared.enabled {
            SharedFocusStatusView(controller: shared)
        }
    }
}

struct SharedFocusStatusView: View {
    let controller: SharedFocusController
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(controller.status, systemImage: controller.pending ? "clock.arrow.circlepath" : "icloud")
                .font(.footnote)
                .fixedSize(horizontal: false, vertical: true)
            if let checkedAt = controller.checkedAt {
                LabeledContent("Dernière lecture iCloud", value: checkedAt.formatted(date: .omitted, time: .standard))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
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

struct ActiveSessionSharingSection: View {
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
            } else {
                Text("iCloud indisponible")
                    .foregroundStyle(.secondary)
            }
        }
    }
}
