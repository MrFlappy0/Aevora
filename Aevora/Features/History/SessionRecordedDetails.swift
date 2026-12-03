import SwiftUI
import SwiftData

/// Query only this row's sidecar; timer ticks never invalidate history calculations.
struct SessionRecordedDetails: View {
    @Query private var details: [SessionDetail]
    init(id: UUID?) {
        if let id { _details = Query(filter: #Predicate<SessionDetail> { $0.id == id }) }
        else { _details = Query(filter: #Predicate<SessionDetail> { _ in false }) }
    }

    var body: some View {
        let detail = details.first.flatMap { try? JSONDecoder().decode(WorkspaceArchive.Detail.self, from: $0.payload) }
        VStack(alignment: .leading, spacing: 3) {
            if let detail {
                let attribution = [detail.categoryName, detail.activityName].filter { !$0.isEmpty }.joined(separator: " · ")
                if !attribution.isEmpty { Text(verbatim: attribution).font(.caption).foregroundStyle(.secondary) }
                if !detail.notes.isEmpty {
                    Label { Text(verbatim: detail.notes).lineLimit(2) } icon: { Image(systemName: "note.text") }
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            let status = detail.flatMap { CalendarHistoryService.Status(rawValue: $0.calendarState) } ?? .uncertain
            Label(status.title, systemImage: status == .confirmed ? "checkmark.circle" : "calendar")
                .font(.caption2).foregroundStyle(.secondary)
        }
    }
}
