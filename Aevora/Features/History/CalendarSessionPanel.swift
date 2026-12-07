import SwiftUI
import SwiftData
import EventKit

struct CalendarSessionPanel: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    let session: PomodoroSession
    var compact = false
    var onChanged: () -> Void = {}
    @State private var selectedCalendar = UserDefaults.standard.string(forKey: "selectedCalendarIdentifier") ?? ""
    @State private var busy = false
    @State private var confirmsReinsertion = false
    @State private var confirmsUpdate = false
    private var coordinator: CalendarCoordinator { .shared }

    var body: some View {
        if let service = coordinator.historyCalendar, let id = session.sessionID {
            let presentation = CalendarHistoryService.presentation(status: service.status(id), authorization: coordinator.calendarManager.authorization,
                hasWritableCalendar: !coordinator.calendarManager.calendars.isEmpty || coordinator.calendarManager.defaultCalendarIdentifier != nil)
            Section("Calendrier Apple") {
                if !compact {
                    Label(presentation.title, systemImage: presentation.symbol)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if presentation.canRequestAccess {
                    Button("Autoriser Calendrier") {
                        Task {
                            await coordinator.calendarManager.requestAccessAndLoadCalendars()
                            service.verifyIfNeeded(id, force: true)
                            onChanged()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                } else if coordinator.calendarManager.authorization == .denied {
                    Button("Ouvrir les réglages système") { openSystemSettings() }
                }
                if !compact {
                    Text("Une écriture confirmée ne garantit pas la présence actuelle de l’événement. Les corrections de l’historique ne modifient pas Calendrier.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                if let message = service.messages[id] {
                    Text(message).font(.footnote).foregroundStyle(.secondary)
                }
                if presentation.canAdd || service.status(id) == .missing {
                    Picker("Calendrier cible", selection: $selectedCalendar) {
                        Text("Calendrier par défaut").tag("")
                        ForEach(coordinator.calendarManager.calendars) { calendar in
                            Text("\(calendar.title) · \(calendar.source)").tag(calendar.id)
                        }
                    }
                }
                if presentation.canAdd {
                    Button("Ajouter au calendrier", systemImage: "calendar.badge.plus") {
                        busy = true
                        Task {
                            await service.add(session, calendarIdentifier: selectedCalendar)
                            onChanged()
                            busy = false
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(busy)
                }
                if service.status(id) == .missing && presentation.canVerify {
                    Button("Ajouter après vérification") { confirmsReinsertion = true }
                        .disabled(busy)
                }
                if presentation.canVerify && !compact {
                    Button("Vérifier la présence", systemImage: "arrow.clockwise") {
                        do { try service.check(session); onChanged() }
                        catch { coordinator.appMessage = error.localizedDescription }
                    }
                    .disabled(busy)
                }
                if presentation.canVerify && service.canUpdateEvent(for: session) {
                    Button("Mettre à jour l’événement", systemImage: "calendar.badge.clock") { confirmsUpdate = true }
                        .disabled(busy)
                }
                if busy { ProgressView() }
            }
            .onAppear {
                coordinator.calendarManager.loadIfAuthorized()
                service.verifyIfNeeded(id)
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    coordinator.calendarManager.loadIfAuthorized()
                    service.verifyIfNeeded(id, force: true)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .EKEventStoreChanged)) { _ in
                service.verifyIfNeeded(id, force: true)
            }
            .confirmationDialog("Confirmer la mise à jour Calendrier", isPresented: $confirmsUpdate) {
                Button("Mettre à jour l’événement") {
                    do { try service.updateEvent(for: session); onChanged() }
                    catch { coordinator.appMessage = error.localizedDescription }
                }
            } message: {
                Text("Le titre, la date, la durée et les notes de cette session remplaceront ceux de l’événement lié. L’historique reste inchangé.")
            }
            .confirmationDialog("Créer un nouvel événement ?", isPresented: $confirmsReinsertion) {
                Button("Ajouter au calendrier") {
                    busy = true
                    Task {
                        await service.add(session, calendarIdentifier: selectedCalendar, allowMissing: true)
                        onChanged(); busy = false
                    }
                }
            } message: {
                Text("Un événement déplacé peut ne plus être retrouvé. Vérifiez Calendrier avant de confirmer cet ajout explicite.")
            }
        } else if session.sessionID == nil, coordinator.historyCalendar != nil {
            Section("Calendrier Apple") {
                Text("Vérifiez Calendrier avant tout ajout : les anciennes sessions peuvent déjà avoir un événement.")
                    .font(.footnote).foregroundStyle(.secondary)
                Button("Préparer la vérification Calendrier") { prepareLegacySession() }
            }
        }
    }

    private func openSystemSettings() {
        #if os(iOS)
        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
        #else
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars") { openURL(url) }
        #endif
    }

    private func prepareLegacySession() {
        guard session.sessionID == nil else { return }
        var metadata: SessionOrganization?
        do {
            metadata = try OrganizationStore.metadata(for: session, in: context)
            try context.save()
            onChanged()
        } catch {
            if let metadata { context.delete(metadata) }
            session.sessionID = nil
            coordinator.appMessage = error.localizedDescription
        }
    }
}
