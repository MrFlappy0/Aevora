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
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// Per-conflict decision, keyed by `ConflictDetail.id`; true keeps the iCloud value.
    @State private var choices: [String: Bool] = [:]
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
        case .waitingForAccount, .accountRestricted, .accountChanged, .quotaExceeded, .conflict, .error: "exclamationmark.icloud"
        case .updateRequired: "arrow.down.circle"
        case .offline: "wifi.slash"
        case .pending, .rateLimited: "icloud"
        case .synced: "checkmark.icloud"
        }
    }

    private var stateTint: Color {
        switch sync.syncState {
        case .synced: palette.statusText(for: .recovery)
        case .syncing, .pending: palette.statusText(for: .focus)
        case .conflict, .updateRequired: palette.identityAccent
        case .waitingForAccount, .accountRestricted, .quotaExceeded, .accountChanged, .error: palette.statusText(for: .destructive)
        case .disabled, .unavailable, .pausedForTimer, .offline, .rateLimited: palette.textSecondary
        }
    }

    private var needsSystemSettings: Bool {
        switch sync.syncState {
        case .waitingForAccount, .accountRestricted, .quotaExceeded, .accountChanged: true
        default: false
        }
    }

    private var systemSettingsButtonTitle: String {
        #if os(iOS)
        "Ouvrir les réglages d’Aevora"
        #elseif os(macOS)
        "Ouvrir Réglages système"
        #else
        "Ouvrir les réglages"
        #endif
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
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Image(systemName: stateSymbol)
                        .font(.title)
                        .foregroundStyle(stateTint)
                        .frame(width: 52, height: 52)
                        .background(stateTint.opacity(0.10), in: RoundedRectangle(cornerRadius: 16))
                        .accessibilityHidden(true)
                    Text(sync.syncState.shortStatus(locale: locale))
                        .font(.title2.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)
                    Text(sync.status)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 6)
                if sync.isSyncing { ProgressView("Synchronisation…") }
            }
            Section("État iCloud") {
                LabeledContent("Dernière synchronisation") {
                    if let date = sync.lastSyncedAt {
                        Text(date.formatted(Date.FormatStyle(date: .abbreviated, time: .standard).locale(locale)))
                    } else {
                        Text("Aucune synchronisation réussie")
                    }
                }
                if !sync.conflicts.isEmpty {
                    LabeledContent("Conflits", value: sync.conflicts.count.formatted())
                }
                if sync.canManuallySynchronize {
                    Button(sync.syncState.hasAttention || sync.syncState == .offline ? "Réessayer" : "Synchroniser maintenant") {
                        Task { await sync.synchronize() }
                    }
                    .disabled(sync.isSyncing)
                }
                if needsSystemSettings || !sync.isAvailable {
                    Button(systemSettingsButtonTitle) { openSystemSettings() }
#if os(iOS)
                    Text("Sur iOS, vérifie le compte iCloud et l’accès CloudKit d’Aevora : Réglages → ton nom → iCloud → Tout afficher → Aevora. Puis reviens ici.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
#endif
                }
            }
            if !sync.conflicts.isEmpty {
                Section {
                    if sync.conflictDetails.isEmpty {
                        ForEach(Array(sync.conflicts.enumerated()), id: \.offset) { _, title in
                            Text(title)
                        }
                    } else {
                        ForEach(sync.conflictDetails) { detail in
                            conflictReview(detail)
                        }
                        Button("Appliquer") {
                            let reviewed = choices
                            Task { await sync.synchronize(choices: reviewed) }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(sync.isSyncing || !allConflictsChosen)
                    }
                    Button("Conserver mes versions pour ces conflits") { Task { await sync.synchronize(preferRemote: false) } }
                        .disabled(sync.isSyncing)
                    Button("Conserver les versions iCloud pour ces conflits") { Task { await sync.synchronize(preferRemote: true) } }
                        .disabled(sync.isSyncing)
                } header: {
                    Text("Conflits à résoudre")
                } footer: {
                    Text("Ces éléments ont changé sur les deux appareils depuis leur dernière version commune. Choisis la version à conserver ; aucun conflit n’est remplacé automatiquement.")
                }
            }

            Section("Synchronisation facultative") {
                Toggle("Synchroniser avec iCloud", isOn: Binding(get: { sync.isEnabled }, set: { sync.setEnabledFromUI($0) }))
                    .disabled(!sync.canSetEnabledFromUI)
                if !sync.isAvailable {
                    Text("iCloud est indisponible. Vérifie le compte iCloud et les capacités de cette installation. Les données restent accessibles hors ligne.")
                        .font(.footnote).foregroundStyle(.secondary)
                } else if !sync.canSetEnabledFromUI, let reason = sync.modeChangeRestriction {
                    Text(reason)
                        .font(.footnote).foregroundStyle(.secondary)
                } else if sync.canEnableModeFromUI, sync.syncState == .accountChanged {
                    Text("Touchez pour réactiver iCloud. Aevora vérifie le compte avant de reprendre une session ou une commande conservée.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            ActiveSessionSharingSection()
            SharedFocusV3MigrationSection()
            ArchiveV3MigrationSection()

            Section("Données synchronisées") {
                LabeledContent("Sessions enregistrées", value: activeSessionCount.formatted())
                LabeledContent("Corbeille", value: trashedSessionCount.formatted())
                LabeledContent("Tâches", value: tasks.count.formatted())
                LabeledContent("Projets", value: projects.count.formatted())
                Text("Historique, corbeille, organisation, notes, profils, favoris et préférences portables. Les autorisations, les choix de confidentialité et les réglages propres à l’appareil restent locaux.")
                    .font(.footnote).foregroundStyle(.secondary)
                Text("Démarrer, suspendre, reprendre, ajuster et terminer passent par une confirmation iCloud. Une commande hors ligne reste en attente. Un conflit demande une actualisation ; aucune commande n’est silencieusement appliquée à une autre session.")
                    .font(.footnote).foregroundStyle(.secondary)
                Text("Les modifications sont envoyées automatiquement quand Aevora peut joindre iCloud. Les vérifications régulières s’adaptent à l’activité et aux limites du service ; quitter l’app met le polling en pause. Hors ligne, les données restent locales jusqu’à confirmation.")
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
        // A refreshed review must be decided again.
        .onChange(of: sync.conflictDetails) { choices = [:] }
    }

    private var allConflictsChosen: Bool {
        sync.conflictDetails.allSatisfy { choices[$0.id] != nil }
    }

    private var localVersionTitle: LocalizedStringKey {
        #if os(macOS)
        "Ce Mac"
        #else
        "Cet appareil"
        #endif
    }

    private func conflictReview(_ detail: CloudMerge.ConflictDetail) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 10))
        return VStack(alignment: .leading, spacing: 8) {
            Text(detail.title)
                .font(.headline)
                .fixedSize(horizontal: false, vertical: true)
            layout {
                versionCard(localVersionTitle, summary: detail.localSummary, id: detail.id, keepsRemote: false)
                versionCard("iCloud", summary: detail.remoteSummary, id: detail.id, keepsRemote: true)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 6)
    }

    private func versionCard(_ title: LocalizedStringKey, summary: String, id: String, keepsRemote: Bool) -> some View {
        let selected = choices[id] == keepsRemote
        let shape = RoundedRectangle(cornerRadius: AevoraRadius.card, style: .continuous)
        return Button {
            choices[id] = keepsRemote
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(title).font(.subheadline.weight(.semibold))
                    Spacer(minLength: 4)
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(selected ? palette.identityAccent : palette.textTertiary)
                        .accessibilityHidden(true)
                }
                Text(summary)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(selected ? palette.selectionFill : palette.surfaceSecondary, in: shape)
            .overlay { shape.strokeBorder(selected ? palette.identityAccent : .clear, lineWidth: 2) }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .disabled(sync.isSyncing)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

@MainActor
private struct ArchiveV3MigrationSection: View {
    @State private var sync = CloudSyncService.shared
    @State private var coordinator = CalendarCoordinator.shared
    @State private var reviewedInstallationIDs = ""
    @State private var evidenceReference = ""
    @State private var allInstallationsReviewed = false
    @State private var migrationComplete: Bool?
    @State private var sharedFocusMigrationComplete: Bool?
    @State private var isInspecting = false
    @State private var isMigrating = false
    @State private var message: String?
    @State private var messageIsError = false

    private var localInstallationID: UUID {
        SharedFocusV3TransportAdapter.installationID(defaults: coordinator.defaults)
    }

    private var parsedInstallationIDs: Set<UUID>? {
        let parts = reviewedInstallationIDs
            .split(whereSeparator: { $0 == "," || $0.isNewline })
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        guard !parts.isEmpty else { return nil }
        let values = parts.compactMap(UUID.init(uuidString:))
        guard values.count == parts.count, Set(values).count == values.count else { return nil }
        return Set(values)
    }

    private var canMigrate: Bool {
        guard sync.isEnabled, migrationComplete == false, allInstallationsReviewed,
              let ids = parsedInstallationIDs, ids.contains(localInstallationID),
              !isInspecting, !isMigrating,
              coordinator.sharedFocus?.enabled != true || sharedFocusMigrationComplete == true else {
            return false
        }
        let evidence = evidenceReference.trimmingCharacters(in: .whitespacesAndNewlines)
        return !evidence.isEmpty && evidence.utf8.count <= 512
    }

    var body: some View {
        Section("Migration de l’archive vers iCloud V3") {
            Text("V3 vérifie l’archive, publie une preuve de cutover et conserve l’ancienne archive pour récupération. Après validation, cet appareil ne lit plus V1/V2.")
                .font(.footnote).foregroundStyle(.secondary)

            if !sync.isEnabled {
                Text("Active d’abord la synchronisation iCloud. Cette migration ne change jamais ton consentement.")
                    .font(.footnote).foregroundStyle(.secondary)
            } else if migrationComplete == true {
                Label("L’archive iCloud utilise V3. Les données V1/V2 restent conservées sans être relues.",
                      systemImage: "checkmark.icloud")
                    .font(.subheadline)
            } else {
                LabeledContent("ID de cette installation", value: localInstallationID.uuidString)
                    .textSelection(.enabled)
                TextField("Identifiants des installations vérifiées", text: $reviewedInstallationIDs, axis: .vertical)
                    .lineLimit(2...5)
#if os(iOS)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
#endif
                Text("Colle un UUID par ligne ou sépare-les par des virgules")
                    .font(.caption).foregroundStyle(.secondary)
                TextField("Notes de vérification", text: $evidenceReference, axis: .vertical)
                    .lineLimit(1...3)
                Text("Indique les appareils vérifiés et la date de revue")
                    .font(.caption).foregroundStyle(.secondary)
                Toggle("Tous les appareils concernés sont à jour ; leurs identifiants et écritures locales en attente ont été vérifiés.",
                       isOn: $allInstallationsReviewed)
                Text("Les autres appareils et leurs éventuelles écritures hors ligne ne sont pas détectables ici. Vérifie chaque installation avant de confirmer.")
                    .font(.footnote).foregroundStyle(.secondary)
                if coordinator.sharedFocus?.enabled == true, sharedFocusMigrationComplete != true {
                    Text("Termine d’abord la migration Shared Focus V3 ci-dessus ; son consentement reste inchangé.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                if parsedInstallationIDs == nil {
                    Text("Les UUID doivent être distincts et inclure cette installation.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Button("Migrer l’archive vers V3", systemImage: "arrow.trianglehead.2.clockwise.rotate.90") {
                    Task { await migrate() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canMigrate)
            }

            if isInspecting { ProgressView("Vérification iCloud…") }
            if isMigrating { ProgressView("Migration de l’archive…") }
            if let message {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(messageIsError ? Color.red : Color.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button("Vérifier l’état de la migration") { Task { await inspect() } }
                .disabled(isInspecting || isMigrating || !sync.isEnabled)
        }
        .task {
            if reviewedInstallationIDs.isEmpty {
                reviewedInstallationIDs = localInstallationID.uuidString
            }
            await inspect()
        }
    }

    private func inspect() async {
        guard !isInspecting, !isMigrating else { return }
        guard sync.isEnabled else {
            migrationComplete = nil
            sharedFocusMigrationComplete = nil
            return
        }
        isInspecting = true
        defer { isInspecting = false }
        do {
            migrationComplete = try await sync.inspectArchiveV3Migration()
            if coordinator.sharedFocus?.enabled == true {
                sharedFocusMigrationComplete = try await coordinator.sharedFocusV3MigrationIsComplete()
            } else {
                sharedFocusMigrationComplete = nil
            }
            message = nil
            messageIsError = false
        } catch {
            migrationComplete = nil
            sharedFocusMigrationComplete = false
            message = error.localizedDescription
            messageIsError = true
        }
    }

    private func migrate() async {
        guard canMigrate, let ids = parsedInstallationIDs else { return }
        isMigrating = true
        defer { isMigrating = false }
        do {
            try await sync.migrateArchiveToV3(
                evidenceReference: evidenceReference.trimmingCharacters(in: .whitespacesAndNewlines),
                reviewedInstallationIDs: ids,
                localInstallationID: localInstallationID
            )
            migrationComplete = try await sync.inspectArchiveV3Migration()
            if migrationComplete == true {
                message = String(localized: "La migration V3 est terminée. Les synchronisations d’archive n’utilisent plus V1/V2.")
                messageIsError = false
            } else {
                message = sync.status
                messageIsError = sync.syncState.hasAttention
            }
        } catch {
            migrationComplete = false
            message = error.localizedDescription
            messageIsError = true
        }
    }
}

@MainActor
private struct SharedFocusV3MigrationSection: View {
    @State private var coordinator = CalendarCoordinator.shared
    @State private var reviewedInstallationIDs = ""
    @State private var evidenceReference = ""
    @State private var allInstallationsReviewed = false
    @State private var migrationRequired: Bool?
    @State private var isInspecting = false
    @State private var isMigrating = false
    @State private var message: String?
    @State private var messageIsError = false

    private var localInstallationID: UUID {
        SharedFocusV3TransportAdapter.installationID(defaults: coordinator.defaults)
    }

    private var parsedInstallationIDs: Set<UUID>? {
        let parts = reviewedInstallationIDs
            .split(whereSeparator: { $0 == "," || $0.isNewline })
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        guard !parts.isEmpty else { return nil }
        let values = parts.compactMap(UUID.init(uuidString:))
        guard values.count == parts.count, Set(values).count == values.count else { return nil }
        return Set(values)
    }

    private var controllerReady: Bool {
        guard let controller = coordinator.sharedFocus else { return false }
        return controller.enabled && controller.checkedAt != nil && !controller.busy
            && !controller.pending
    }

    private var canStartMigration: Bool {
        guard migrationRequired == true, allInstallationsReviewed, controllerReady,
              let ids = parsedInstallationIDs,
              ids.contains(localInstallationID) else { return false }
        let evidence = evidenceReference.trimmingCharacters(in: .whitespacesAndNewlines)
        return !evidence.isEmpty && evidence.utf8.count <= 512 && !isInspecting && !isMigrating
    }

    var body: some View {
        Section("Migration vers Shared Focus V3") {
            Text("La migration copie l’état actuel et les éléments historiques vers V3, puis bloque définitivement les écritures V2. Mets d’abord à jour chaque appareil concerné.")
                .font(.footnote).foregroundStyle(.secondary)

            if migrationRequired == false {
                Label("Shared Focus utilise V3 sur ce compte iCloud.", systemImage: "checkmark.icloud")
                    .font(.subheadline)
            } else {
                LabeledContent("ID de cette installation", value: localInstallationID.uuidString)
                    .textSelection(.enabled)
                TextField("Identifiants des installations vérifiées", text: $reviewedInstallationIDs, axis: .vertical)
                    .lineLimit(2...5)
#if os(iOS)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
#endif
                Text("Colle un UUID par ligne ou sépare-les par des virgules")
                    .font(.caption).foregroundStyle(.secondary)
                TextField("Notes de vérification", text: $evidenceReference, axis: .vertical)
                    .lineLimit(1...3)
                Text("Indique les appareils vérifiés et la date de revue")
                    .font(.caption).foregroundStyle(.secondary)
                Toggle("J’ai mis à jour tous les appareils concernés, vérifié leurs identifiants et confirmé qu’aucune commande Focus n’y reste en attente.", isOn: $allInstallationsReviewed)
                Text("La commande de cet appareil est contrôlée automatiquement. Pour les autres, la liste et les commandes hors ligne ne sont pas détectables ici : vérifie-les sur chaque appareil avant de continuer.")
                    .font(.footnote).foregroundStyle(.secondary)
                if coordinator.sharedFocus?.enabled != true {
                    Text("Le partage Focus doit rester activé ; la migration ne change pas votre consentement.")
                        .font(.footnote).foregroundStyle(.secondary)
                } else if coordinator.sharedFocus?.archiveReservationActive == true {
                    Text("Une réservation iCloud est active. Une migration interrompue peut reprendre ; si une opération d’archive est en cours, attends sa fin.")
                        .font(.footnote).foregroundStyle(.secondary)
                } else if !controllerReady {
                    Text("Attends la confirmation iCloud et termine toute commande en attente sur cet appareil.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                if parsedInstallationIDs == nil {
                    Text("Les identifiants doivent être des UUID distincts, inclure cette installation et correspondre aux appareils vérifiés.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Button("Démarrer la migration V3", systemImage: "arrow.trianglehead.2.clockwise.rotate.90") {
                    Task { await migrate() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canStartMigration)
            }

            if isInspecting { ProgressView("Vérification iCloud…") }
            if isMigrating { ProgressView("Migration iCloud en cours…") }
            if let message {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(messageIsError ? Color.red : Color.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button("Vérifier l’état de la migration") {
                Task { await inspectMigration() }
            }
            .disabled(isInspecting || isMigrating)
        }
        .task {
            if reviewedInstallationIDs.isEmpty {
                reviewedInstallationIDs = localInstallationID.uuidString
            }
            await inspectMigration()
        }
    }

    private func inspectMigration() async {
        guard !isInspecting, !isMigrating else { return }
        guard coordinator.sharedFocus?.enabled == true else {
            migrationRequired = nil
            message = String(localized: "Le partage Focus doit rester activé ; la migration ne change pas votre consentement.")
            messageIsError = false
            return
        }
        isInspecting = true
        defer { isInspecting = false }
        do {
            migrationRequired = try await coordinator.sharedFocusV3MigrationIsComplete() ? false : true
            message = nil
            messageIsError = false
        } catch {
            migrationRequired = true
            message = String(localized: "La migration n’a pas pu être confirmée. Tes données restent conservées ; si elle avait commencé, les opérations V2 restent bloquées. Vérifie le compte et le réseau, puis réessaie.")
            messageIsError = true
        }
    }

    private func migrate() async {
        guard canStartMigration, let ids = parsedInstallationIDs else { return }
        isMigrating = true
        defer { isMigrating = false }
        let authorization = SharedFocusV3MigrationAuthorization(
            evidenceReference: evidenceReference.trimmingCharacters(in: .whitespacesAndNewlines),
            reviewedInstallationIDs: ids,
            noUnrepresentedV2Outboxes: true
        )
        do {
            _ = try await coordinator.activateSharedFocusV3Migration(authorization: authorization)
            migrationRequired = false
            message = String(localized: "Migration V3 terminée.")
            messageIsError = false
        } catch {
            migrationRequired = true
            message = String(localized: "La migration n’a pas pu être confirmée. Tes données restent conservées ; si elle avait commencé, les opérations V2 restent bloquées. Vérifie le compte et le réseau, puis réessaie.")
            messageIsError = true
        }
    }
}
