import SwiftUI
import SwiftData

#if os(macOS)
/// Right column of the wide Mac history: jump to a month, or details of the selected session.
struct HistorySidePanel<Export: View>: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.locale) private var locale

    let session: PomodoroSession?
    let sessions: [PomodoroSession]
    let lookup: HistoryLookup
    let calendar: Calendar
    let showTrash: Bool
    let binCount: Int
    let onSelectMonth: (DateInterval) -> Void
    let onToggleTrash: () -> Void
    let onClose: () -> Void
    let onEdit: (PomodoroSession) -> Void
    let onTrash: (PomodoroSession) -> Void
    let onRestore: (PomodoroSession) -> Void
    @ViewBuilder let export: () -> Export

    private struct Month: Identifiable {
        let interval: DateInterval
        let minutes: Int
        var id: Date { interval.start }
    }

    private struct Year: Identifiable {
        let id: Date
        let minutes: Int
        let months: [Month]
    }

    private var years: [Year] {
        var totals: [Date: Int] = [:]
        for session in sessions {
            guard let start = calendar.dateInterval(of: .month, for: session.startedAt)?.start else { continue }
            totals[start, default: 0] += session.durationMinutes
        }
        let months = totals.compactMap { start, minutes in
            calendar.dateInterval(of: .month, for: start).map { Month(interval: $0, minutes: minutes) }
        }
        let grouped = Dictionary(grouping: months) {
            calendar.dateInterval(of: .year, for: $0.interval.start)?.start ?? $0.interval.start
        }
        return grouped.map { start, months in
            Year(id: start, minutes: months.reduce(0) { $0 + $1.minutes }, months: months.sorted { $0.id > $1.id })
        }
        .sorted { $0.id > $1.id }
    }

    var body: some View {
        VStack(spacing: AevoraSpacing.sm) {
            ScrollView {
                VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                    if let session {
                        details(session)
                    } else {
                        jumpList
                    }
                }
                .padding(AevoraSpacing.md)
            }
            if !showTrash {
                export()
                    .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true))
                    .padding([.horizontal, .bottom], AevoraSpacing.md)
            }
        }
        .background(palette.surfacePrimary)
    }

    @ViewBuilder
    private var jumpList: some View {
        AevoraSectionHeader(title: "Aller à")
        VStack(spacing: 0) {
            ForEach(years) { year in
                line(
                    Text(verbatim: year.id.formatted(Date.FormatStyle.dateTime.year().locale(locale))).fontWeight(.semibold),
                    value: Text(verbatim: year.minutes.formattedDuration(locale: locale))
                )
                Divider()
                ForEach(year.months) { month in
                    Button {
                        onSelectMonth(month.interval)
                    } label: {
                        line(
                            Text(verbatim: month.id.formatted(Date.FormatStyle.dateTime.month(.wide).locale(locale))),
                            value: Text(verbatim: month.minutes.formattedDuration(locale: locale))
                        )
                    }
                    .buttonStyle(.plain)
                    Divider()
                }
            }
            Button(action: onToggleTrash) {
                line(
                    Text(showTrash ? "Voir l’historique" : "Corbeille"),
                    value: Text(verbatim: "\(binCount)")
                )
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, AevoraSpacing.sm)
        .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous))
    }

    private func line(_ title: Text, value: Text) -> some View {
        HStack {
            title.foregroundStyle(palette.textPrimary)
            Spacer(minLength: AevoraSpacing.xs)
            value.monospacedDigit().foregroundStyle(palette.textSecondary)
        }
        .font(.subheadline)
        .padding(.vertical, 8)
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func details(_ session: PomodoroSession) -> some View {
        HStack(alignment: .firstTextBaseline) {
            AevoraSectionHeader(title: showTrash ? "Corbeille" : "Détails de la session")
            Spacer(minLength: AevoraSpacing.xs)
            Button("Fermer", systemImage: "xmark", action: onClose)
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
        }
        Text(session.title)
            .font(.title3.weight(.semibold))
            .foregroundStyle(palette.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
        Text(verbatim: session.startedAt.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened).locale(locale)))
            .font(.subheadline)
            .foregroundStyle(palette.textSecondary)

        VStack(spacing: 0) {
            line(
                Text("Projet"),
                value: lookup.projectName(session).flatMap { $0.isEmpty ? nil : Text(verbatim: $0) } ?? Text("Sans projet")
            )
            Divider()
            line(Text("Durée"), value: Text(session.durationMinutes.formattedDurationKey))
        }
        .padding(.horizontal, AevoraSpacing.sm)
        .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous))

        SessionRecordedDetails(id: session.sessionID)

        Button { onEdit(session) } label: { Label("Modifier", systemImage: "pencil") }
            .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true))
        if showTrash {
            Button { onRestore(session) } label: { Label("Restaurer", systemImage: "arrow.uturn.backward") }
                .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true))
        } else {
            Button(role: .destructive) { onTrash(session) } label: { Label("Corbeille", systemImage: "trash") }
                .buttonStyle(AevoraSecondaryButtonStyle(role: .destructive, fullWidth: true))
            CalendarSessionPanel(session: session, compact: true)
                .font(.caption)
                .buttonStyle(.bordered)
                .id(session.persistentModelID)
        }
    }
}
#endif
