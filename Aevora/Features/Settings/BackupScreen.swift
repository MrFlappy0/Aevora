import SwiftUI
import SwiftData
import UniformTypeIdentifiers

private struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        self.data = data
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct BackupScreen: View {
    var canRestoreData: () -> Bool = { true }
    @Environment(\.modelContext) private var context
    @AppStorage("spotlightIndexingEnabled") private var spotlightIndexingEnabled = false
    @AppStorage("focusProfiles.v1") private var storedProfiles = Data()
    @State private var exportDocument: BackupDocument?
    @State private var exporting = false
    @State private var exportFilename = "Aevora-sauvegarde"
    @State private var exportingRecovery = false
    @State private var recoverySnapshots = [TimerSnapshotRecovery]()
    @State private var importing = false
    @State private var incoming: LocalBackup?
    @State private var baseline: LocalBackup?
    @State private var preview: BackupStore.Preview?
    @State private var policy = BackupStore.ConflictPolicy.keepLocal
    @State private var includePreferences = false
    @State private var undoBefore: LocalBackup?
    @State private var undoAfter: LocalBackup?
    @State private var message: String?
    @State private var confirming = false
    @State private var processing = false
    @State private var activeTask: Task<Void, Never>?
    @State private var refreshID = UUID()

    var body: some View {
        Form {
            Section("Sauvegarde locale") {
                Text("Historique, corbeille, tâches, projets, catégories, activités et notes. Les profils, favoris et préférences portables sont inclus ; le minuteur actif et les autorisations restent locaux.")
                    .font(.footnote).foregroundStyle(.secondary)
                Text("À la différence de l’export CSV (relevé filtré en lecture seule depuis l’Historique, sans réimport), le fichier JSON inclut la corbeille et permet la restauration par fusion.")
                    .font(.footnote).foregroundStyle(.secondary)
                Button("Enregistrer une sauvegarde JSON", systemImage: "square.and.arrow.up") { export() }
                    .disabled(processing)
                Button("Ouvrir une sauvegarde", systemImage: "square.and.arrow.down") { importing = true }
                    .disabled(processing)
                if processing {
                    ProgressView()
                }
                Text("Préférences incluses : durées concentration/pause, apparence, objectif quotidien, démarrages automatiques et immersion.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            if !recoverySnapshots.isEmpty {
                Section("Récupération du minuteur") {
                    Text("Aevora a préservé les données brutes d’un état du minuteur qu’elle ne peut pas lire. Enregistre une copie JSON pour la conserver ou la transmettre à une version compatible. Cette copie n’est pas réimportée dans Aevora.")
                        .font(.footnote).foregroundStyle(.secondary)
                    ForEach(Array(recoverySnapshots.enumerated()), id: \.element.id) { index, snapshot in
                        LabeledContent("Taille", value: snapshot.data.count.formatted(.byteCount(style: .file)))
                        Button("Enregistrer une copie", systemImage: "square.and.arrow.up") {
                            exportDocument = BackupDocument(data: snapshot.data)
                            exportFilename = "Aevora-minuteur-recuperation-\(index + 1)"
                            exportingRecovery = true
                            exporting = true
                        }
                    }
                }
            }
            if !canRestoreData() {
                Section { Text("Termine la session ou la pause et prépare une concentration avant de fusionner ou d’annuler une fusion. La prévisualisation et l’export restent disponibles.").foregroundStyle(.secondary) }
            }
            if let incoming, let preview {
                Section("Prévisualisation — aucune fusion effectuée") {
                    LabeledContent("Sessions", value: incoming.sessions.count.formatted())
                    LabeledContent("Tâches / projets", value: "\(incoming.tasks.count) / \(incoming.projects.count)")
                    LabeledContent("Éléments nouveaux", value: preview.additions.formatted())
                    LabeledContent("Identiques", value: preview.duplicates.formatted())
                    LabeledContent("Conflits", value: preview.conflicts.count.formatted())
                    if !preview.conflicts.isEmpty {
                        Picker("Pour tous les conflits", selection: $policy) {
                            ForEach(BackupStore.ConflictPolicy.allCases) { Text($0.title).tag($0) }
                        }
                        ForEach(preview.conflicts) { conflict in Text(conflict.title).font(.caption) }
                    }
                    Toggle("Importer aussi les préférences indiquées", isOn: $includePreferences)
                    Text("La fusion conserve les éléments locaux absents du fichier. Une identité identique est fusionnée selon le choix ci-dessus ; des identités distinctes restent distinctes.")
                        .font(.footnote).foregroundStyle(.secondary)
                    Button("Fusionner cette sauvegarde") { confirming = true }
                        .disabled(!canRestoreData() || processing)
                    Button("Annuler l’import", role: .cancel) { clearPreview() }
                        .disabled(processing)
                }
            }
            if undoBefore != nil {
                Section("Dernière fusion") {
                    Button("Annuler la dernière fusion") { undo() }
                        .disabled(!canRestoreData() || processing)
                    Text("Disponible pendant cette ouverture de l’écran, tant qu’aucune donnée ni préférence sauvegardée n’a changé depuis la fusion.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            if let message {
                Section("Résultat") { Text(message).textSelection(.enabled) }
            }
            Section("Gestion de l’historique") {
                NavigationLink("Historique et corbeille") { HistoryScreen().id(refreshID) }
                Text("La suppression retire une session des statistiques et du CSV. Elle reste récupérable dans la corbeille, sans expiration automatique.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Sauvegarde")
        .onAppear { recoverySnapshots = TimerSessionModel.recoverySnapshots() }
        .onDisappear {
            activeTask?.cancel()
            activeTask = nil
            processing = false
        }
        .fileExporter(isPresented: $exporting, document: exportDocument, contentType: .json,
                      defaultFilename: exportFilename) { result in
            switch result {
            case .success:
                message = String(localized: exportingRecovery ? "Copie du snapshot enregistrée." : "Sauvegarde enregistrée.")
                exportingRecovery = false
            case .failure(let error): message = error.localizedDescription
            }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            importBackup(result)
        }
        .confirmationDialog("Fusionner les données prévisualisées ?", isPresented: $confirming, titleVisibility: .visible) {
            Button("Fusionner") { merge() }
            Button("Annuler", role: .cancel) { }
        } message: {
            Text("Les conflits suivront ton choix. Les éléments locaux absents du fichier seront conservés.")
        }
    }

    private func clearPreview() { incoming = nil; baseline = nil; preview = nil }

    private func runOperation(_ work: @escaping @MainActor () async -> Void) {
        guard !processing else { return }
        processing = true
        activeTask = Task { @MainActor in
            defer {
                processing = false
                activeTask = nil
            }
            await work()
        }
    }

    private func importBackup(_ result: Result<URL, any Error>) {
        runOperation {
            do {
                let url = try result.get()
                let backup = try await Task.detached(priority: .userInitiated) {
                    try Task.checkCancellation()
                    let access = url.startAccessingSecurityScopedResource()
                    defer { if access { url.stopAccessingSecurityScopedResource() } }
                    let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
                    guard size <= 20_000_000 else {
                        throw LocalBackup.BackupError.invalid(String(localized: "fichier supérieur à 20 Mo."))
                    }
                    try Task.checkCancellation()
                    let data = try Data(contentsOf: url)
                    try Task.checkCancellation()
                    return try LocalBackup.decode(data)
                }.value
                guard !Task.isCancelled else { return }
                let local = try BackupStore.snapshot(in: ModelContext(context.container))
                let computedPreview = try await Task.detached(priority: .userInitiated) {
                    try Task.checkCancellation()
                    return BackupStore.preview(imported: backup, local: local)
                }.value
                guard !Task.isCancelled else { return }
                incoming = backup; baseline = local
                preview = computedPreview
                message = nil; includePreferences = false; policy = .keepLocal
            } catch is CancellationError {
                return
            } catch {
                message = error.localizedDescription
                clearPreview()
            }
        }
    }

    private func export() {
        runOperation {
            do {
                let backup = try BackupStore.snapshot(in: ModelContext(context.container))
                let data = try await Task.detached(priority: .userInitiated) {
                    try Task.checkCancellation()
                    return try backup.encoded()
                }.value
                guard !Task.isCancelled else { return }
                exportDocument = BackupDocument(data: data)
                exportFilename = "Aevora-sauvegarde"
                exportingRecovery = false
                exporting = true
            } catch is CancellationError {
                return
            } catch {
                message = error.localizedDescription
            }
        }
    }

    private func merge() {
        guard canRestoreData(), let incoming, let baseline else { return }
        let selectedPolicy = policy
        let shouldIncludePreferences = includePreferences
        runOperation {
            do {
                let current = try BackupStore.snapshot(in: ModelContext(context.container))
                guard current == baseline else {
                    let refreshed = try await Task.detached(priority: .userInitiated) {
                        try Task.checkCancellation()
                        return BackupStore.preview(imported: incoming, local: current)
                    }.value
                    guard !Task.isCancelled else { return }
                    self.baseline = current
                    preview = refreshed
                    message = String(localized: "Les données locales ont changé. Vérifie la prévisualisation actualisée puis confirme à nouveau.")
                    return
                }
                let merged = try await Task.detached(priority: .userInitiated) {
                    try Task.checkCancellation()
                    return try BackupStore.merged(imported: incoming, local: current, policy: selectedPolicy, includePreferences: shouldIncludePreferences)
                }.value
                guard !Task.isCancelled, canRestoreData() else { return }
                // Re-read local data after off-main-actor merge so concurrent edits are never overwritten.
                guard try BackupStore.snapshot(in: ModelContext(context.container)) == current else {
                    let latest = try BackupStore.snapshot(in: ModelContext(context.container))
                    let refreshed = await Task.detached(priority: .userInitiated) {
                        BackupStore.preview(imported: incoming, local: latest)
                    }.value
                    guard !Task.isCancelled else { return }
                    self.baseline = latest
                    preview = refreshed
                    message = String(localized: "Les données locales ont changé. Vérifie la prévisualisation actualisée puis confirme à nouveau.")
                    return
                }
                var appliedSnapshot: LocalBackup?
                try await CalendarCoordinator.shared.withArchiveReservation {
                    guard try BackupStore.snapshot(in: ModelContext(context.container)) == current else {
                        throw SharedFocusError.conflict
                    }
                    appliedSnapshot = try BackupStore.applyAndSnapshot(
                        merged, container: context.container, preferences: shouldIncludePreferences
                    )
                }
                guard let appliedSnapshot else { throw SharedFocusError.conflict }
                await SpotlightIndexer.sync(
                    enabled: spotlightIndexingEnabled,
                    profilesData: storedProfiles,
                    modelContext: ModelContext(context.container),
                    skipIfAlreadyDisabled: true
                )
                undoBefore = current
                // A fresh context avoids stale registered models after the isolated transaction.
                undoAfter = appliedSnapshot
                refreshID = UUID()
                clearPreview()
                CloudSyncService.shared.scheduleSync()
                message = String(localized: "Fusion terminée. Tu peux annuler cette fusion tant qu’aucune donnée n’a changé.")
            } catch is CancellationError {
                return
            } catch {
                message = String(localized: "Fusion impossible : \(error.localizedDescription)")
            }
        }
    }

    private func undo() {
        guard canRestoreData(), let before = undoBefore, let after = undoAfter else { return }
        runOperation {
            do {
                let current = try BackupStore.snapshot(in: ModelContext(context.container))
                guard current == after else {
                    message = String(localized: "L’annulation est refusée : des données ont changé depuis la fusion. Tes changements sont conservés.")
                    return
                }
                try await CalendarCoordinator.shared.withArchiveReservation {
                    guard try BackupStore.snapshot(in: ModelContext(context.container)) == after else {
                        throw SharedFocusError.conflict
                    }
                    try BackupStore.apply(before, container: context.container, preferences: true, removeAbsent: true,
                                          protectedSessionIDs: CalendarCoordinator.shared.activeCloudProtectedIDs)
                }
                await SpotlightIndexer.sync(
                    enabled: spotlightIndexingEnabled,
                    profilesData: storedProfiles,
                    modelContext: ModelContext(context.container),
                    skipIfAlreadyDisabled: true
                )
                undoBefore = nil; undoAfter = nil; refreshID = UUID()
                CloudSyncService.shared.scheduleSync()
                message = String(localized: "La fusion a été annulée.")
            } catch {
                message = String(localized: "Annulation impossible : \(error.localizedDescription)")
            }
        }
    }
}
