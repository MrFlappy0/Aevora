import SwiftUI

/// The canonical shared controller owns all cross-device state and commands.
struct SharedSessionStatusView: View {
    var body: some View {
        if let shared = CalendarCoordinator.shared.sharedFocus, shared.enabled {
            if shared.blockingMessage != nil || shared.message != nil || shared.historyFailureMessage != nil || shared.hasPendingCommand
                || shared.archiveReservationActive || !shared.available || shared.checkedAt == nil {
                SharedFocusStatusView(controller: shared)
            } else {
                HStack(spacing: AevoraSpacing.xxs) {
                    Image(systemName: "icloud")
                        .accessibilityHidden(true)
                    Text("Continuité iCloud")
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)
                .accessibilityElement(children: .combine)
            }
        }
    }
}

struct SharedFocusStatusView: View {
    let controller: SharedFocusController
    @Environment(\.aevoraPalette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: AevoraSpacing.xxs) {
            if let historyMessage = controller.historyFailureMessage,
               historyMessage != controller.blockingMessage {
                HStack(alignment: .top, spacing: AevoraSpacing.xs) {
                    Image(systemName: "clock.badge.exclamationmark")
                        .foregroundStyle(palette.statusText(for: .attention))
                        .accessibilityHidden(true)
                    Text(historyMessage)
                        .font(.footnote)
                        .foregroundStyle(palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    if controller.canManuallyRetryHistory {
                        Button("Réessayer l’historique") { Task { await controller.retryHistory() } }
                            .font(.footnote.weight(.medium))
                            .disabled(controller.busy)
                    }
                }
            }
            if controller.archiveReservationActive {
                Label(controller.archiveReservationStatus, systemImage: "lock.icloud")
                    .font(.footnote)
                    .foregroundStyle(palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.vertical, AevoraSpacing.xxs)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            Group {
                if let message = controller.blockingMessage {
                    HStack(alignment: .top, spacing: AevoraSpacing.xs) {
                        Image(systemName: controller.canResolveConflict ? "arrow.triangle.2.circlepath" : "exclamationmark.triangle")
                            .foregroundStyle(palette.statusText(for: .attention))
                            .accessibilityHidden(true)
                        Text(message)
                            .font(.footnote)
                            .foregroundStyle(palette.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                        if controller.canResolveConflict {
                            Button("Actualiser après conflit") { Task { await controller.resolveConflict() } }
                                .font(.footnote.weight(.medium))
                        } else if controller.requiresOriginalAccountReactivation {
                            if controller.canVerifyOriginalAccountReactivation {
                                Button("Vérifier le compte d’origine et reprendre") {
                                    Task { await controller.resumeOnOriginalAccount() }
                                }
                                .font(.footnote.weight(.medium))
                                .disabled(controller.busy)
                            } else {
                                Text("Restaurez le conteneur iCloud d’origine pour reprendre cette session. Sa commande est conservée sur cet appareil.")
                                    .font(.footnote)
                                    .foregroundStyle(palette.textSecondary)
                            }
                        } else if controller.canManuallyRetryHistory,
                                  controller.historyFailureMessage == controller.blockingMessage {
                            Button("Réessayer l’historique") { Task { await controller.retryHistory() } }
                                .font(.footnote.weight(.medium))
                                .disabled(controller.busy)
                        } else if controller.canManuallyRetrySync {
                            Button("Réessayer") { Task { await controller.synchronize() } }
                            .font(.footnote.weight(.medium))
                            .disabled(controller.busy)
                        }
                    }
                    .padding(.vertical, AevoraSpacing.xxs)
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else if controller.hasPendingCommand {
                    Label("Commande en attente de confirmation iCloud", systemImage: "clock")
                        .font(.footnote)
                        .foregroundStyle(palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.vertical, AevoraSpacing.xxs)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else if let message = controller.message {
                    VStack(alignment: .leading, spacing: AevoraSpacing.xxs) {
                        Label("Projection iCloud indisponible. Dernières informations potentiellement périmées.", systemImage: "exclamationmark.icloud")
                            .font(.footnote)
                            .foregroundStyle(palette.statusText(for: .attention))
                        Text(message)
                            .font(.caption)
                            .foregroundStyle(palette.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                        if let checkedAt = controller.checkedAt {
                            HStack(spacing: AevoraSpacing.xxs) {
                                Text("Dernière lecture iCloud")
                                    .font(.caption.weight(.medium))
                                Text(checkedAt.formatted(date: .omitted, time: .shortened))
                                    .font(.caption)
                            }
                            .foregroundStyle(palette.textSecondary)
                        }
                    }
                    .padding(.vertical, AevoraSpacing.xxs)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityElement(children: .combine)
                } else if !controller.available {
                    Label(controller.status, systemImage: "icloud.slash")
                        .font(.footnote)
                        .foregroundStyle(palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.vertical, AevoraSpacing.xxs)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else if controller.enabled && controller.checkedAt == nil {
                    Label(controller.status, systemImage: "icloud")
                        .font(.footnote)
                        .foregroundStyle(palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.vertical, AevoraSpacing.xxs)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
}

struct ActiveSessionSharingSection: View {
    var body: some View {
        Section("Continuité iCloud") {
            if let shared = CalendarCoordinator.shared.sharedFocus {
                if shared.enabled {
                    Text("La session suit automatiquement la synchronisation iCloud sur vos appareils. Les commandes sont confirmées par iCloud.")
                        .font(.footnote).foregroundStyle(.secondary)
                    SharedFocusStatusView(controller: shared)
                } else {
                    Text("Synchronisation désactivée ; données locales conservées")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            } else {
                Text("iCloud indisponible")
                    .foregroundStyle(.secondary)
            }
        }
    }
}
