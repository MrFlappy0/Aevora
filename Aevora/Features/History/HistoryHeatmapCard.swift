import SwiftUI
import Charts
import SwiftData
import CoreTransferable
import UniformTypeIdentifiers
#if os(macOS)
import AppKit
#endif

#if os(macOS)
struct HistoryHeatmapCard: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    @State private var selectedDay: HistoryHeatmapDay?
    @State private var showsList = false

    let days: [HistoryHeatmapDay]
    let calendar: Calendar
    let referenceDate: Date
    @Binding var yearOffset: Int

    private func cellColor(for level: Int) -> Color {
        let base = palette.progressColor(for: .focus)
        switch level {
        case 1: return base.opacity(palette.increasedContrast ? 0.36 : 0.24)
        case 2: return base.opacity(palette.increasedContrast ? 0.58 : 0.48)
        case 3: return base.opacity(palette.increasedContrast ? 0.82 : 0.74)
        case 4: return base
        default: return palette.surfaceSecondary
        }
    }

    var body: some View {
        let columns = HistoryHeatmap.weekColumns(from: days, calendar: calendar)
        let intensityLabels = ["0", "1–29", "30–59", "60–119", "120+"]
        let activeDays = days.filter { $0.minutes > 0 }.count
        let totalMinutes = days.reduce(0) { $0 + $1.minutes }
        let yearLabel = referenceDate.formatted(Date.FormatStyle().year().locale(locale))
        let quarterTargets: [(label: LocalizedStringKey, column: Int)] = [1, 4, 7, 10].compactMap { month in
            guard let index = columns.firstIndex(where: { col in
                col.compactMap { $0 }.contains { calendar.component(.month, from: $0.date) == month }
            }) else { return nil }
            let key: LocalizedStringKey = switch month {
            case 1: "T1"
            case 4: "T2"
            case 7: "T3"
            default: "T4"
            }
            return (key, index)
        }

        AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraSpacing.md) {
            ScrollViewReader { scrollProxy in
                VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                    HStack(alignment: .center, spacing: AevoraSpacing.xs) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Activité annuelle · \(yearLabel)")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(palette.textPrimary)
                            Text("\(activeDays) jours actifs · \(totalMinutes.formattedDuration(locale: locale))")
                                .font(.caption.weight(.medium).monospacedDigit())
                                .foregroundStyle(palette.textSecondary)
                        }

                        Spacer(minLength: AevoraSpacing.xs)

                        if !showsList {
                            HStack(spacing: 4) {
                                ForEach(quarterTargets.indices, id: \.self) { idx in
                                    let target = quarterTargets[idx]
                                    Button {
                                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) {
                                            scrollProxy.scrollTo(target.column, anchor: .leading)
                                        }
                                    } label: {
                                        Text(target.label)
                                            .font(.caption2.weight(.semibold).monospacedDigit())
                                            .foregroundStyle(palette.textSecondary)
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 3)
                                            .background(palette.surfaceSecondary, in: Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        Button {
                            showsList.toggle()
                        } label: {
                            Label(
                                showsList ? "Calendrier" : "Par mois",
                                systemImage: showsList ? "square.grid.3x3" : "list.bullet"
                            )
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(palette.textPrimary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(palette.surfaceSecondary, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(showsList ? "Afficher le calendrier annuel" : "Afficher l’activité par mois")

                        HStack(spacing: 4) {
                            Button {
                                yearOffset -= 1
                                selectedDay = nil
                            } label: {
                                Image(systemName: "chevron.left")
                                    .font(.caption.weight(.semibold))
                                    .frame(width: 26, height: 26)
                                    .background(palette.surfaceSecondary, in: Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Précédent")

                            Button {
                                yearOffset += 1
                                selectedDay = nil
                            } label: {
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .frame(width: 26, height: 26)
                                    .background(palette.surfaceSecondary, in: Circle())
                            }
                            .buttonStyle(.plain)
                            .disabled(yearOffset >= 0)
                            .opacity(yearOffset >= 0 ? 0.4 : 1)
                            .accessibilityLabel("Suivant")
                        }
                    }

                    if showsList {
                        HistoryHeatmapListView(
                            days: days,
                            calendar: calendar,
                            selectedDay: $selectedDay,
                            minimumRowHeight: 36
                        )
                    } else {
                        ScrollView(.horizontal, showsIndicators: true) {
                            HStack(alignment: .top, spacing: 4) {
                                VStack(spacing: 4) {
                                    Color.clear.frame(width: 20, height: 16)
                                    ForEach(0..<7, id: \.self) { offset in
                                        let weekday = (calendar.firstWeekday - 1 + offset) % 7
                                        Text(calendar.veryShortStandaloneWeekdaySymbols[weekday])
                                            .font(.caption2)
                                            .foregroundStyle(palette.textTertiary)
                                            .frame(width: 20, height: 20)
                                    }
                                }
                                .accessibilityHidden(true)

                                ForEach(columns.indices, id: \.self) { columnIndex in
                                    VStack(spacing: 4) {
                                        let monthStart = columns[columnIndex].compactMap { $0 }.first {
                                            calendar.component(.day, from: $0.date) == 1
                                        }
                                        Text(monthStart?.date.formatted(.dateTime.month(.abbreviated).locale(locale)) ?? "")
                                            .font(.caption2)
                                            .foregroundStyle(palette.textTertiary)
                                            .fixedSize()
                                            .frame(width: 20, height: 16, alignment: .leading)
                                            .accessibilityHidden(true)

                                        ForEach(0..<columns[columnIndex].count, id: \.self) { rowIndex in
                                            if let day = columns[columnIndex][rowIndex] {
                                                let isSelected = selectedDay?.date == day.date
                                                Button {
                                                    selectedDay = isSelected ? nil : day
                                                } label: {
                                                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                                                        .fill(cellColor(for: day.level))
                                                        .overlay {
                                                            if isSelected {
                                                                RoundedRectangle(cornerRadius: 3, style: .continuous)
                                                                    .strokeBorder(palette.textPrimary, lineWidth: 1.5)
                                                            } else if palette.increasedContrast && day.level == 0 {
                                                                RoundedRectangle(cornerRadius: 3, style: .continuous)
                                                                    .strokeBorder(palette.borderSubtle, lineWidth: 0.6)
                                                            }
                                                        }
                                                        .frame(width: 20, height: 20)
                                                }
                                                .buttonStyle(.plain)
                                                .accessibilityLabel(day.date.formatted(Date.FormatStyle(date: .complete, time: .omitted).locale(locale)))
                                                .accessibilityValue(String(localized: "\(day.count) sessions · \(day.minutes.formattedDuration(locale: locale)) · niveau \(day.level)/4", bundle: Bundle.aevoraLocalized(for: locale), locale: locale))
                                            } else {
                                                Color.clear.frame(width: 20, height: 20)
                                                    .accessibilityHidden(true)
                                            }
                                        }
                                    }
                                    .id(columnIndex)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }

                    if let picked = selectedDay {
                        HStack(spacing: AevoraSpacing.xs) {
                            Image(systemName: "calendar")
                                .foregroundStyle(palette.statusText(for: .focus))
                                .accessibilityHidden(true)
                            Text(picked.date.formatted(Date.FormatStyle(date: .complete, time: .omitted).locale(locale)))
                                .font(.caption.weight(.medium))
                                .foregroundStyle(palette.textPrimary)
                            Spacer(minLength: AevoraSpacing.xs)
                            Text("\(picked.count) sessions · \(picked.minutes.formattedDuration(locale: locale))")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(palette.textSecondary)
                            Button("Effacer") { selectedDay = nil }
                                .font(.caption.weight(.medium))
                                .buttonStyle(.plain)
                                .foregroundStyle(palette.interactiveLinkText)
                        }
                        .padding(.horizontal, AevoraSpacing.sm)
                        .padding(.vertical, 7)
                        .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous))
                    }

                    HStack(spacing: 8) {
                        ForEach(intensityLabels.indices, id: \.self) { level in
                            HStack(spacing: 4) {
                                RoundedRectangle(cornerRadius: 3, style: .continuous)
                                    .fill(cellColor(for: level))
                                    .frame(width: 12, height: 12)
                                    .accessibilityHidden(true)
                                Text(intensityLabels[level])
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(palette.textSecondary)
                            }
                            .accessibilityElement(children: .combine)
                        }
                        Text("min")
                            .font(.caption2)
                            .foregroundStyle(palette.textTertiary)
                    }

                    Text("Niveaux : 0, 1–29, 30–59, 60–119 et 120+ min par jour, selon les filtres tâche et projet. Aucune série obligatoire.")
                        .font(.caption2)
                        .foregroundStyle(palette.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .onChange(of: yearOffset) { _, _ in selectedDay = nil }
        .onChange(of: days) { _, newDays in
            selectedDay = selectedDay.flatMap { picked in
                newDays.first { $0.date == picked.date }
            }
        }
    }
}
#endif
