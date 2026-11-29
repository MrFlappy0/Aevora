import SwiftUI
import SwiftData

struct CloudSyncScreen: View {
    @Environment(\.modelContext) private var context
    private var sync: CloudSyncService { .shared }

    var body: some View {
        Form {
            Section("Synchronisation facultative") {
                Toggle("Synchroniser avec iCloud", isOn: Binding(get: { sync.isEnabled }, set: { sync.setEnabled($0) }))
                    .disabled(!sync.isAvailable)
                if !sync.isAvailable {
                    Text("iCloud est indisponible. Vérifie le compte iCloud et les capacités de cette installation. Les données restent accessibles hors ligne.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Text("Historique, corbeille, tâches et projets uniquement. Le minuteur actif, les profils, les préférences et les autorisations restent sur cet appareil.")
                    .font(.footnote).foregroundStyle(.secondary)
                Text("Lorsque l’app s’exécute, une vérification est proposée chaque minute. Hors ligne, les modifications restent locales et sont réessayées. Quitter l’app suspend cette vérification.")
                    .font(.footnote).foregroundStyle(.secondary)
                Text(sync.status).textSelection(.enabled)
                Button("Synchroniser maintenant") { Task { await sync.synchronize() } }
                    .disabled(!sync.isEnabled || sync.isSyncing || !sync.conflicts.isEmpty)
                if sync.isSyncing { ProgressView("Synchronisation…") }
            }
            if !sync.conflicts.isEmpty {
                Section("Conflits à résoudre") {
                    ForEach(Array(sync.conflicts.enumerated()), id: \.offset) { _, title in Text(title) }
                    Text("Ces éléments ont changé sur les deux appareils depuis leur dernière version commune. Choisis la version à conserver ; aucun conflit n’est remplacé automatiquement.")
                        .font(.footnote).foregroundStyle(.secondary)
                    Button("Conserver mes versions pour ces conflits") { Task { await sync.synchronize(preferRemote: false) } }
                        .disabled(sync.isSyncing)
                    Button("Conserver les versions iCloud pour ces conflits") { Task { await sync.synchronize(preferRemote: true) } }
                        .disabled(sync.isSyncing)
                }
            }
            Section("Maîtrise des données") {
                Text("Désactiver iCloud conserve les données locales. Déplacer une session dans la corbeille est synchronisé ; elle reste récupérable. L’absence d’un élément dans une archive ne supprime jamais silencieusement sa copie.")
                    .font(.footnote).foregroundStyle(.secondary)
                NavigationLink("Sauvegarder avant synchronisation") { BackupScreen(canRestoreData: {
                    let timer = CalendarCoordinator.shared.timerSession
                    return timer.state == .ready && timer.pendingCompletion == nil
                }) }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("iCloud")
        .task { sync.configure(container: context.container) }
    }
}
