import SwiftUI
import SwiftData

private struct TaskQueuePreview: View {
    @State private var container: ModelContainer?

    init() {
        let value = try? ModelContainer(for: Schema(versionedSchema: PomodoroSchemaV2.self),
                                       configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        if let value {
            let project = FocusProject(name: "Préparer la prochaine semaine")
            value.mainContext.insert(project)
            value.mainContext.insert(FocusTask(title: "Relire le chapitre et préparer les questions pour demain",
                                               projectID: project.id, estimatedSessions: 3))
        }
        _container = State(initialValue: value)
    }

    var body: some View {
        if let container {
            TaskQueueScreen(canPrepare: true, onSelect: { _ in }).modelContainer(container)
        } else {
            Text("Aperçu indisponible")
        }
    }
}

#Preview("File — petite fenêtre") {
    TaskQueuePreview().frame(width: 480, height: 480)
}

#Preview("File — grands textes") {
    TaskQueuePreview().environment(\.dynamicTypeSize, .accessibility5).frame(width: 480, height: 600)
}
