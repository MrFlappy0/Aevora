import SwiftData
import SwiftUI

/// ⌘K: type to jump to a screen, start or pause the timer, or prepare an open task.
struct CommandPalette: View {
    struct Command: Identifiable {
        let id: String
        let title: String
        let symbol: String
        let run: () -> Void
    }

    let commands: [Command]
    let onPrepareTask: (FocusTask) -> Void

    @Query(sort: \FocusTask.position) private var tasks: [FocusTask]
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @FocusState private var searching: Bool

    private var results: [Command] {
        let taskCommands = tasks.filter { $0.completedAt == nil }.map { task in
            Command(id: task.id.uuidString, title: task.title, symbol: "scope") { onPrepareTask(task) }
        }
        let all = commands + taskCommands
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? all : all.filter { $0.title.localizedStandardContains(text) }
    }

    var body: some View {
        VStack(spacing: 0) {
            TextField("Rechercher une action ou une tâche", text: $query)
                .textFieldStyle(.plain)
                .font(.title3)
                .padding()
                .focused($searching)
                .onSubmit { if let first = results.first { run(first) } }
            Divider()
            List(results) { command in
                Button { run(command) } label: {
                    Label { Text(verbatim: command.title) } icon: { Image(systemName: command.symbol) }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .listStyle(.plain)
        }
        .frame(minWidth: 320, idealWidth: 460, minHeight: 320, idealHeight: 380)
        .onAppear { searching = true }
        #if os(macOS)
        .onExitCommand { dismiss() }
        #endif
    }

    private func run(_ command: Command) {
        dismiss()
        command.run()
    }
}
