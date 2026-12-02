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
    @State private var refreshID = UUID()

    var body: some View {
        Form {
            Section("Sauvegarde locale") {
                Text("Historique complet, corbeille, tâches, projets et certaines préférences. Les titres sont inclus. Le minuteur actif, les permissions, Calendrier, les profils et les épingles sont exclus.")
                    .font(.footnote).foregroundStyle(.secondary)
                Button("Enregistrer une sauvegarde JSON", systemImage: "square.and.arrow.up") { export() }
                Button("Ouvrir une sauvegarde", systemImage: "square.and.arrow.down") { importing = true }
                Text("Préférences incluses : durées concentration/pause, apparence, objectif quotidien, démarrages automatiques et immersion.")
                    .font(.footnote).foregroundStyle(.secondary)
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
                    Button("Fusionner cette sauvegarde") { confirming = true }.disabled(!canRestoreData())
                    Button("Annuler l’import", role: .cancel) { clearPreview() }
                }
            }
            if undoBefore != nil {
                Section("Dernière fusion") {
                    Button("Annuler la dernière fusion") { undo() }.disabled(!canRestoreData())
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
        .fileExporter(isPresented: $exporting, document: exportDocument, contentType: .json,
                      defaultFilename: "Aevora-sauvegarde") { result in
            switch result {
            case .success: message = String(localized: "Sauvegarde enregistrée.")
            case .failure(let error): message = error.localizedDescription
            }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
                guard size <= 20_000_000 else { throw LocalBackup.BackupError.invalid(String(localized: "fichier supérieur à 20 Mo.")) }
                let data = try Data(contentsOf: url)
                let backup = try LocalBackup.decode(data)
                let local = try BackupStore.snapshot(in: ModelContext(context.container))
                incoming = backup; baseline = local
                preview = BackupStore.preview(imported: backup, local: local)
                message = nil; includePreferences = false; policy = .keepLocal
            } catch { message = error.localizedDescription; clearPreview() }
        }
        .confirmationDialog("Fusionner les données prévisualisées ?", isPresented: $confirming, titleVisibility: .visible) {
            Button("Fusionner") { merge() }
            Button("Annuler", role: .cancel) { }
        } message: {
            Text("Les conflits suivront ton choix. Les éléments locaux absents du fichier seront conservés.")
        }
    }

    private func clearPreview() { incoming = nil; baseline = nil; preview = nil }

    private func export() {
        do {
            let backup = try BackupStore.snapshot(in: ModelContext(context.container))
            exportDocument = BackupDocument(data: try backup.encoded())
            exporting = true
        } catch { message = error.localizedDescription }
    }

    private func merge() {
        guard canRestoreData(), let incoming, let baseline else { return }
        do {
            let current = try BackupStore.snapshot(in: ModelContext(context.container))
            guard current == baseline else {
                self.baseline = current
                preview = BackupStore.preview(imported: incoming, local: current)
                message = String(localized: "Les données locales ont changé. Vérifie la prévisualisation actualisée puis confirme à nouveau.")
                return
            }
            let merged = try BackupStore.merged(imported: incoming, local: current, policy: policy, includePreferences: includePreferences)
            try BackupStore.apply(merged, container: context.container, preferences: includePreferences)
            undoBefore = current
            // A fresh context avoids stale registered models after the isolated transaction.
            undoAfter = merged
            refreshID = UUID()
            clearPreview()
            CloudSyncService.shared.scheduleSync()
            message = String(localized: "Fusion terminée. Tu peux annuler cette fusion tant qu’aucune donnée n’a changé.")
        } catch { message = String(localized: "Fusion impossible : ") + error.localizedDescription }
    }

    private func undo() {
        guard canRestoreData(), let before = undoBefore, let after = undoAfter else { return }
        do {
            let current = try BackupStore.snapshot(in: ModelContext(context.container))
            guard current == after else {
                message = String(localized: "L’annulation est refusée : des données ont changé depuis la fusion. Tes changements sont conservés.")
                return
            }
            try BackupStore.apply(before, container: context.container, preferences: true, removeAbsent: true)
            undoBefore = nil; undoAfter = nil; refreshID = UUID()
            CloudSyncService.shared.scheduleSync()
            message = String(localized: "La fusion a été annulée.")
        } catch { message = String(localized: "Annulation impossible : ") + error.localizedDescription }
    }
}
