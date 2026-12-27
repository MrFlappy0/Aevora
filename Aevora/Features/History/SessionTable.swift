#if os(macOS)
import SwiftData
import SwiftUI

private nonisolated struct SessionTableRow: Identifiable, Sendable {
    let id: PersistentIdentifier
    let startedAt: Date
    let title: String
    let project: String
    let minutes: Int
}

/// The Mac's dense view of the sessions: every filtered row, sortable by column.
struct SessionTable<Actions: View>: View {
    let sessions: [PomodoroSession]
    let lookup: HistoryLookup
    @Binding var selection: PersistentIdentifier?
    let onEdit: (PomodoroSession) -> Void
    @ViewBuilder let actions: (PomodoroSession) -> Actions

    @Environment(\.locale) private var locale
    @State private var order = [KeyPathComparator(\SessionTableRow.startedAt, order: .reverse)]

    private var rows: [SessionTableRow] {
        sessions.map {
            SessionTableRow(id: $0.persistentModelID, startedAt: $0.startedAt, title: $0.title,
                project: lookup.projectName($0) ?? "", minutes: $0.durationMinutes)
        }.sorted(using: order)
    }

    private func session(in ids: Set<PersistentIdentifier>) -> PomodoroSession? {
        sessions.first { ids.contains($0.persistentModelID) }
    }

    var body: some View {
        let rows = rows
        Table(rows, selection: $selection, sortOrder: $order) {
            TableColumn("Date", value: \.startedAt) { row in
                Text(row.startedAt.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened).locale(locale)))
                    .monospacedDigit()
            }
            TableColumn("Titre", value: \.title) { Text(verbatim: $0.title) }
            TableColumn("Projet", value: \.project) { Text(verbatim: $0.project) }
            TableColumn("Durée", value: \.minutes) { row in
                Text(verbatim: row.minutes.formattedDuration(locale: locale)).monospacedDigit()
            }
            .width(min: 60, ideal: 80, max: 120)
        }
        .contextMenu(forSelectionType: PersistentIdentifier.self) { ids in
            if let session = session(in: ids) { actions(session) }
        } primaryAction: { ids in
            if let session = session(in: ids) { onEdit(session) }
        }
    }
}
#endif
