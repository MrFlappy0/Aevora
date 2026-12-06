import SwiftUI
import SwiftData
#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

struct CloudSyncScreen: View {
    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.locale) private var locale
    @Query private var sessions: [PomodoroSession]
    @Query private var tasks: [FocusTask]
    @Query private var projects: [FocusProject]
    @Query private var organization: [SessionOrganization]
    private let sync: CloudSyncService

    @MainActor
    init(sync: CloudSyncService? = nil) {
        self.sync = sync ?? .shared
    }

    private var activeSessionCount: Int {
        let deleted = Set(organization.filter { $0.deletedAt != nil }.map(\.sessionID))
        return sessions.filter { $0.sessionID.map { !deleted.contains($0) } ?? true }.count
    }

    private var trashedSessionCount: Int {
        let deleted = Set(organization.filter { $0.deletedAt != nil }.map(\.sessionID))
        return sessions.filter { $0.sessionID.map { deleted.contains($0) } ?? false }.count
    }

    private var stateSymbol: String {
        switch sync.syncState {
        case .disabled, .unavailable: "icloud.slash"
        case .syncing: "arrow.triangle.2.circlepath.icloud"
        case .pausedForTimer: "pause.circle"
        case .waitingForAccount, .accountChanged, .quotaExceeded, .conflict, .archiveUpgradeRequired, .error: "exclamationmark.icloud"
        case .offline: "wifi.slash"
        case .pending, .rateLimited: "icloud"
        case .synced: "checkmark.icloud"
        }
    }

    private var stateTint: Color {
        switch sync.syncState {
        case .synced: palette.statusText(for: .recovery)
        case .syncing, .pending: palette.statusText(for: .focus)
        case .waitingForAccount, .quotaExceeded, .conflict, .accountChanged, .archiveUpgradeRequired, .error: palette.statusText(for: .attention)
        case .disabled, .unavailable, .pausedForTimer, .offline, .rateLimited: palette.textSecondary
        }
    }

    private var needsSystemSettings: Bool {
        switch sync.syncState {
        case .waitingForAccount, .quotaExceeded, .accountChanged: true
        default: false
        }
    }

    private func openSystemSettings() {
        #if os(iOS)
        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
        #elseif os(macOS)
        NSWorkspace.shared.open(URL(filePath: "/System/Applications/System Settings.app"))
        #endif
    }

    var body: some View {
        Form {
            Section("État iCloud") {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: stateSymbol)
                        .font(.title3.weight(.regular))
                        .foregroundStyle(stateTint)
                        .frame(width: 28)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(sync.syncState.shortStatus(locale: locale))
                            .font(.headline)
                        Text(sync.status)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 4)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Dernière synchronisation")
                        .font(.subheadline.weight(.medium))
                    if let date = sync.lastSyncedAt {
                        Text(date.formatted(Date.FormatStyle(date: .abbreviated, time: .standard).locale(locale)))
                    } else {
                        Text("Aucune synchronisation réussie")
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                if sync.syncState == .archiveUpgradeRequired {
                    Button("Mettre à niveau l’archive iCloud") {
                        Task { await sync.approveArchiveUpgrade() }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(sync.isSyncing)
                } else if sync.isEnabled && sync.conflicts.isEmpty && sync.syncState != .pausedForTimer {
                    Button(sync.syncState.hasAttention || sync.syncState == .offline ? "Réessayer" : "Synchroniser maintenant") {
                        Task { await sync.synchronize() }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(sync.isSyncing)
                }
                if needsSystemSettings || !sync.isAvailable {
                    Button("Ouvrir les réglages système") { openSystemSettings() }
                }
                if sync.isSyncing { ProgressView("Synchronisation…") }
            }
            if !sync.conflicts.isEmpty {
                Section("Conflits à résoudre") {
                    if sync.conflictDetails.isEmpty {
                        ForEach(Array(sync.conflicts.enumerated()), id: \.offset) { _, title in
                            Text(title)
                        }
                    } else {
                        ForEach(sync.conflictDetails) { detail in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(detail.title)
                                    .font(.subheadline.weight(.semibold))
                                Text("Cet appareil : \(detail.localSummary)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text("iCloud : \(detail.remoteSummary)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 2)
                        }
                    }
                    Text("Ces éléments ont changé sur les deux appareils depuis leur dernière version commune. Choisis la version à conserver ; aucun conflit n’est remplacé automatiquement.")
                        .font(.footnote).foregroundStyle(.secondary)
                    Button("Conserver mes versions pour ces conflits") { Task { await sync.synchronize(preferRemote: false) } }
                        .disabled(sync.isSyncing)
                    Button("Conserver les versions iCloud pour ces conflits") { Task { await sync.synchronize(preferRemote: true) } }
                        .disabled(sync.isSyncing)
                }
            }


            Section("Synchronisation facultative") {
                Toggle("Synchroniser avec iCloud", isOn: Binding(get: { sync.isEnabled }, set: { sync.setEnabled($0) }))
                    .disabled(!sync.isAvailable)
                if !sync.isAvailable {
                    Text("iCloud est indisponible. Vérifie le compte iCloud et les capacités de cette installation. Les données restent accessibles hors ligne.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            ActiveSessionSharingSection()

            Section("Données synchronisées") {
                LabeledContent("Sessions enregistrées", value: activeSessionCount.formatted())
                LabeledContent("Corbeille", value: trashedSessionCount.formatted())
                LabeledContent("Tâches", value: tasks.count.formatted())
                LabeledContent("Projets", value: projects.count.formatted())
                Text("Historique, corbeille, organisation, notes, profils, favoris et préférences portables. Les autorisations, les choix de confidentialité et les réglages propres à l’appareil restent locaux.")
                    .font(.footnote).foregroundStyle(.secondary)
                Text("Démarrer, suspendre, reprendre, ajuster et terminer passent par une confirmation iCloud. Une commande hors ligne reste en attente. Un conflit demande une actualisation ; aucune commande n’est silencieusement appliquée à une autre session.")
                    .font(.footnote).foregroundStyle(.secondary)
                Text("Lorsque l’app s’exécute, les modifications sont envoyées automatiquement et une vérification a lieu chaque minute. Hors ligne, elles restent locales et sont réessayées.")
                    .font(.footnote).foregroundStyle(.secondary)
            }

            Section("Maîtrise des données") {
                Text("Désactiver iCloud conserve les données locales. Déplacer une session dans la corbeille est synchronisé ; elle reste récupérable. L’absence d’un élément dans une archive ne supprime jamais silencieusement sa copie.")
                    .font(.footnote).foregroundStyle(.secondary)
                NavigationLink("Sauvegarder avant synchronisation") {
                    BackupScreen(canRestoreData: {
                        let coordinator = CalendarCoordinator.shared
                        let timer = coordinator.timerSession
                        return coordinator.sharedDataIsIdle && timer.state == .ready && timer.pendingCompletion == nil
                    })
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("iCloud")
        .task { sync.configure(container: context.container) }
    }
}
