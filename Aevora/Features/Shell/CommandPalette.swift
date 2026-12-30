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
    let canPrepare: Bool
    let onPrepareTask: (FocusTask) -> Void

    @Query(sort: \FocusTask.position) private var tasks: [FocusTask]
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @FocusState private var searching: Bool

    private var results: [Command] {
        let taskCommands = tasks.filter { canPrepare && $0.completedAt == nil }.map { task in
            Command(id: task.id.uuidString, title: task.title, symbol: "scope") { onPrepareTask(task) }
        }
        let all = commands + taskCommands
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? all : all.filter { $0.title.localizedStandardContains(text) }
    }

    var body: some View {
        let matches = results
        VStack(spacing: 0) {
            HStack {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("Rechercher une action ou une tâche", text: $query)
                .textFieldStyle(.plain)
                .font(.title3)
                .focused($searching)
                .onSubmit { if let first = matches.first { run(first) } }
                Button("Fermer", systemImage: "xmark.circle.fill") { dismiss() }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 36, minHeight: 36)
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            Divider()
            List(matches) { command in
                Button { run(command) } label: {
                    Label { Text(verbatim: command.title) } icon: { Image(systemName: command.symbol) }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .listStyle(.plain)
            .overlay {
                if matches.isEmpty { ContentUnavailableView.search(text: query) }
            }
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
