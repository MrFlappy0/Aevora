import SwiftUI
import SwiftData
import EventKit

/// Query only this row's sidecar; timer ticks never invalidate history calculations.
struct SessionRecordedDetails: View {
    @Environment(\.scenePhase) private var scenePhase
    private let sessionID: UUID?
    @Query private var details: [SessionDetail]
    init(id: UUID?) {
        sessionID = id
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
            let status = detail.map { CalendarHistoryService.Status(storedValue: $0.calendarState) } ?? .uncertain
            let presentation = CalendarHistoryService.presentation(status: status, authorization: CalendarCoordinator.shared.calendarManager.authorization)
            Label(sessionID == nil ? String(localized: "Aucun lien Calendrier enregistré") : presentation.title,
                  systemImage: sessionID == nil ? "calendar" : presentation.symbol)
                .font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .task(id: sessionID) { verify() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { verify(force: true) }
        }
        .onReceive(NotificationCenter.default.publisher(for: .EKEventStoreChanged)) { _ in verify(force: true) }
    }

    private func verify(force: Bool = false) {
        let coordinator = CalendarCoordinator.shared
        _ = coordinator.calendarManager.refreshAuthorizationStatus()
        if let sessionID { coordinator.historyCalendar?.verifyIfNeeded(sessionID, force: force) }
    }
}
