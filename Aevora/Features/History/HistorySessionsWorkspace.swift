import SwiftUI
import Charts
import SwiftData
import CoreTransferable
import UniformTypeIdentifiers
#if os(macOS)
import AppKit
#endif

#if os(macOS)
struct HistorySessionsWorkspace: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.locale) private var locale
    @State private var selectedSessionID: PersistentIdentifier?

    private struct SelectionSyncKey: Equatable {
        let count: Int
        let firstID: PersistentIdentifier?
        let lastID: PersistentIdentifier?
        let keepsSelection: Bool
    }

    let filtered: [PomodoroSession]
    let projectChoices: [HistoryProjectSummary]
    let metadata: [UUID: SessionOrganization]
    let limit: Int
    let showTrash: Bool
    let hasAnySessions: Bool
    let searchText: String
    @Binding var period: HistoryPeriod
    @Binding var projectFilter: String
    @Binding var selectedDay: Date?
    @Binding var chartSelection: Date?
    @Binding var customStart: Date
    @Binding var customEnd: Date
    @Binding var sortOrder: [KeyPathComparator<PomodoroSession>]
    @Binding var additionalVisibleSessions: Int
    let onEdit: (PomodoroSession) -> Void
    let onTrash: (PomodoroSession) -> Void
    let onRestore: (PomodoroSession) -> Void
    let onOpenReport: () -> Void
    let onClearFilters: () -> Void
    let onStartFocus: (() -> Void)?

    var body: some View {
        let isDefaultSort = sortOrder == [KeyPathComparator(\PomodoroSession.startedAt, order: .reverse)]
        let sorted = isDefaultSort ? filtered : filtered.sorted(using: sortOrder)
        let visibleLimit = limit + additionalVisibleSessions
        let visibleRows = Array(sorted.prefix(visibleLimit))
        let totalMinutes = filtered.reduce(0) { $0 + $1.durationMinutes }
        let selectedSession = selectedSessionID.flatMap { id in
            visibleRows.first(where: { $0.persistentModelID == id }) ?? filtered.first(where: { $0.persistentModelID == id })
        }
        let selectionSyncKey = SelectionSyncKey(
            count: filtered.count,
            firstID: filtered.first?.persistentModelID,
            lastID: filtered.last?.persistentModelID,
            keepsSelection: selectedSession != nil
        )

        GeometryReader { proxy in
            let showInspector = proxy.size.width >= 760 && !filtered.isEmpty

            HStack(spacing: 0) {
                VStack(spacing: 0) {
                    sessionsFilterBar(totalMinutes: totalMinutes)
                    Divider().overlay(palette.borderSubtle)

                    if showTrash {
                        HStack(spacing: AevoraSpacing.xs) {
                            Image(systemName: "info.circle")
                                .font(.caption)
                                .foregroundStyle(palette.statusText(for: .attention))
                                .accessibilityHidden(true)
                            Text("Les sessions de la corbeille ne comptent pas dans les objectifs, statistiques et exports. Elles restent récupérables sans limite de temps.")
                                .font(.caption)
                                .foregroundStyle(palette.textSecondary)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, AevoraPlatformMetrics.contentHorizontalMargin)
                        .padding(.vertical, AevoraSpacing.xs)
                        .background(palette.badgeFill(for: .attention))
                        Divider().overlay(palette.borderSubtle)
                    }

                    if filtered.isEmpty {
                        VStack {
                            Spacer(minLength: AevoraSpacing.lg)
                            let isCompletelyEmpty = !hasAnySessions && !showTrash
                            AevoraEmptyState(
                                symbol: showTrash ? "trash" : "clock",
                                title: showTrash ? "Aucune session supprimée" : (isCompletelyEmpty ? "Pas encore de session" : "Aucun résultat"),
                                message: showTrash
                                    ? "Les sessions supprimées restent récupérables ici. Vérifie les filtres si tu en attends une."
                                    : (isCompletelyEmpty ? "Tes concentrations enregistrées apparaîtront ici." : "Essaie une autre tâche ou période."),
                                role: .focus,
                                actionTitle: isCompletelyEmpty ? (onStartFocus != nil ? "Préparer une concentration" : nil) : "Effacer les filtres",
                                action: isCompletelyEmpty ? onStartFocus : onClearFilters
                            )
                            .frame(maxWidth: 460)
                            .padding(AevoraSpacing.xl)
                            Spacer(minLength: AevoraSpacing.lg)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(palette.canvas)
                    } else {
                        Table(visibleRows, selection: $selectedSessionID, sortOrder: $sortOrder) {
                            TableColumn("Date", value: \.startedAt) { session in
                                Text(session.startedAt.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened).locale(locale)))
                                    .font(.subheadline.monospacedDigit())
                                    .foregroundStyle(palette.textSecondary)
                            }
                            .width(min: 140, ideal: 175)

                            TableColumn("Titre", value: \.title) { session in
                                Text(session.title)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(palette.textPrimary)
                                    .lineLimit(1)
                                    .help(session.title)
                            }
                            .width(min: 160, ideal: 290)

                            TableColumn("Projet") { session in
                                if let projectName = session.sessionID.flatMap({ metadata[$0]?.projectName }), !projectName.isEmpty {
                                    HStack(spacing: 6) {
                                        Circle()
                                            .fill(palette.identityAccent)
                                            .frame(width: 6, height: 6)
                                        Text(verbatim: projectName)
                                            .font(.subheadline)
                                            .foregroundStyle(palette.textSecondary)
                                            .lineLimit(1)
                                    }
                                } else {
                                    Text("Sans projet")
                                        .font(.caption)
                                        .foregroundStyle(palette.textTertiary)
                                }
                            }
                            .width(min: 110, ideal: 150)

                            TableColumn("Durée", value: \.durationMinutes) { session in
                                Text(session.durationMinutes.formattedDurationKey)
                                    .font(.subheadline.weight(.semibold).monospacedDigit())
                                    .foregroundStyle(palette.textPrimary)
                            }
                            .width(86)
                        }
                        .alternatingRowBackgrounds(.disabled)
                        .contextMenu(forSelectionType: PersistentIdentifier.self) { ids in
                            if let id = ids.first,
                               let session = visibleRows.first(where: { $0.persistentModelID == id }) ?? filtered.first(where: { $0.persistentModelID == id }) {
                                Button("Modifier") { onEdit(session) }
                                if showTrash {
                                    Button("Restaurer") { onRestore(session) }
                                } else {
                                    Button("Déplacer dans la corbeille", role: .destructive) { onTrash(session) }
                                }
                            }
                        } primaryAction: { ids in
                            if let id = ids.first,
                               let session = visibleRows.first(where: { $0.persistentModelID == id }) ?? filtered.first(where: { $0.persistentModelID == id }) {
                                onEdit(session)
                            }
                        }

                        Divider().overlay(palette.borderSubtle)

                        HStack(spacing: AevoraSpacing.sm) {
                            Text("\(filtered.count) sessions · \(totalMinutes.formattedDuration(locale: locale))")
                                .font(.caption.weight(.medium).monospacedDigit())
                                .foregroundStyle(palette.textSecondary)
                            if filtered.count > visibleRows.count {
                                Text("· \(visibleRows.count) affichées")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(palette.textTertiary)
                            }
                            Spacer(minLength: AevoraSpacing.xs)
                            if filtered.count > visibleLimit {
                                Button("Plus") {
                                    additionalVisibleSessions += max(100, limit)
                                }
                                .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: false, minHeight: 28))
                            }
                            if !showTrash && !showInspector {
                                ShareLink(
                                    item: HistoryCSV { HistoryExport.records(sessions: filtered, metadata: metadata) },
                                    preview: SharePreview("Historique Aevora")
                                ) {
                                    Label("Exporter en CSV", systemImage: "square.and.arrow.up")
                                }
                                .buttonStyle(AevoraSecondaryButtonStyle(role: .focus, fullWidth: false, minHeight: 28))
                            }
                        }
                        .padding(.horizontal, AevoraPlatformMetrics.contentHorizontalMargin)
                        .padding(.vertical, AevoraSpacing.sm)
                        .background(palette.surfacePrimary)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                if showInspector {
                    Divider().overlay(palette.borderSubtle)
                    sessionInspector(
                        session: selectedSession ?? visibleRows.first,
                        totalMinutes: totalMinutes
                    )
                    .frame(width: 292)
                }
            }
        }
        .onChange(of: selectionSyncKey, initial: true) { _, key in
            guard let firstID = key.firstID else {
                selectedSessionID = nil
                return
            }
            if key.keepsSelection {
                return
            }
            selectedSessionID = firstID
        }
        .onChange(of: searchText) { _, _ in additionalVisibleSessions = 0 }
        .onChange(of: period) { _, _ in additionalVisibleSessions = 0 }
        .onChange(of: projectFilter) { _, _ in additionalVisibleSessions = 0 }
        .onChange(of: showTrash) { _, _ in additionalVisibleSessions = 0 }
        .onChange(of: limit) { _, _ in additionalVisibleSessions = 0 }
        .onChange(of: customStart) { _, _ in selectedDay = nil; chartSelection = nil; additionalVisibleSessions = 0 }
        .onChange(of: customEnd) { _, _ in selectedDay = nil; chartSelection = nil; additionalVisibleSessions = 0 }
    }

    @ViewBuilder
    private func sessionsFilterBar(totalMinutes: Int) -> some View {
        VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
            HStack(spacing: AevoraSpacing.sm) {
                Picker("Période", selection: Binding(get: { period }, set: { period = $0; selectedDay = nil; chartSelection = nil })) {
                    ForEach(HistoryPeriod.allCases) { Text($0.titleKey).tag($0) }
                }
                .frame(maxWidth: 220)

                Picker("Projet", selection: $projectFilter) {
                    Text("Tous les projets").tag("")
                    ForEach(projectChoices) { project in
                        Group {
                            if project.id == "none" {
                                Text("Sans projet")
                            } else {
                                Text(verbatim: project.name)
                            }
                        }
                        .tag(project.id)
                    }
                }
                .frame(maxWidth: 220)

                Spacer(minLength: AevoraSpacing.xs)

                if let selectedDay {
                    Button {
                        self.selectedDay = nil
                        chartSelection = nil
                    } label: {
                        Label(selectedDay.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale)), systemImage: "xmark.circle.fill")
                            .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(palette.statusText(for: .focus))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(palette.badgeFill(for: .focus), in: Capsule())
                    .accessibilityIdentifier("history.selectedDay")
                }

                HStack(spacing: 4) {
                    Text("\(filtered.count) sessions")
                    Text(verbatim: "·")
                    Text(totalMinutes.formattedDurationKey)
                }
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(palette.textSecondary)
            }

            if period == .custom {
                HStack(spacing: AevoraSpacing.md) {
                    DatePicker("Du", selection: $customStart, in: ...customEnd, displayedComponents: .date)
                    DatePicker("Au (inclus)", selection: $customEnd, in: customStart..., displayedComponents: .date)
                    Spacer(minLength: 0)
                }
                .font(.caption)
            }
        }
        .padding(.horizontal, AevoraPlatformMetrics.contentHorizontalMargin)
        .padding(.vertical, AevoraSpacing.sm)
        .background(palette.surfacePrimary.opacity(0.92))
    }

    @ViewBuilder
    private func sessionInspector(session: PomodoroSession?, totalMinutes: Int) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AevoraSpacing.md) {
                if let session {
                    let projectName = session.sessionID.flatMap { metadata[$0]?.projectName }
                    AevoraSectionHeader(title: showTrash ? "Corbeille" : "Détails de la session")

                    SessionRecordedDetails(id: session.sessionID)
                    Text(session.title)
                        .font(.headline)
                        .foregroundStyle(palette.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    AevoraCardSurface(cornerRadius: AevoraRadius.compact, padding: AevoraSpacing.sm, secondary: true) {
                        VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
                            inspectorDetailRow(label: "Projet") {
                                if let projectName, !projectName.isEmpty {
                                    Text(verbatim: projectName)
                                } else {
                                    Text("Sans projet")
                                }
                            }
                            inspectorDetailRow(label: "Durée") {
                                Text(session.durationMinutes.formattedDurationKey)
                            }
                            inspectorDetailRow(label: "Date") {
                                Text(verbatim: session.startedAt.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened).locale(locale)))
                            }
                        }
                    }

                    VStack(spacing: AevoraSpacing.xs) {
                        if showTrash {
                            Button {
                                onRestore(session)
                            } label: {
                                Label("Restaurer", systemImage: "arrow.uturn.backward")
                            }
                            .buttonStyle(AevoraPrimaryButtonStyle(role: .recovery, fullWidth: true, minHeight: 36))
                        } else {
                            HStack(spacing: AevoraSpacing.xs) {
                                Button {
                                    onEdit(session)
                                } label: {
                                    Label("Modifier", systemImage: "pencil")
                                }
                                .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true, minHeight: 34))

                                Button(role: .destructive) {
                                    onTrash(session)
                                } label: {
                                    Label("Corbeille", systemImage: "trash")
                                }
                                .buttonStyle(AevoraSecondaryButtonStyle(role: .destructive, fullWidth: true, minHeight: 34))
                            }
                        }
                    }
                }

                if let session, !showTrash {
                    CalendarSessionPanel(session: session, compact: true)
                        .font(.caption)
                        .buttonStyle(.bordered)
                }

                Divider().overlay(palette.borderSubtle)

                VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
                    AevoraSectionHeader(title: "Bilan")
                    HStack(spacing: 4) {
                        Text("\(filtered.count) sessions")
                        Text(verbatim: "·")
                        Text(totalMinutes.formattedDurationKey)
                    }
                    .font(.caption.weight(.medium).monospacedDigit())
                    .foregroundStyle(palette.textSecondary)

                    if !showTrash {
                        VStack(spacing: AevoraSpacing.xs) {
                            Button {
                                onOpenReport()
                            } label: {
                                Label("Consulter le bilan", systemImage: "doc.text")
                            }
                            .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true, minHeight: 32))

                            ShareLink(
                                item: HistoryCSV { HistoryExport.records(sessions: filtered, metadata: metadata) },
                                preview: SharePreview("Historique Aevora")
                            ) {
                                Label("Exporter en CSV", systemImage: "square.and.arrow.up")
                            }
                            .buttonStyle(AevoraSecondaryButtonStyle(role: .focus, fullWidth: true, minHeight: 32))
                        }
                    }
                }
            }
            .padding(AevoraSpacing.md)
        }
        .background(palette.surfacePrimary)
    }

    private func inspectorDetailRow<Value: View>(label: LocalizedStringKey, @ViewBuilder value: () -> Value) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(palette.textTertiary)
            value()
                .font(.caption.weight(.medium).monospacedDigit())
                .foregroundStyle(palette.textPrimary)
        }
    }
}
#endif
