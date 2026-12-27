import SwiftUI

#if !os(macOS)
/// Touch version of the annual activity calendar (44 pt targets).
struct HistoryHeatmapSection: View {
    let days: [HistoryHeatmapDay]
    let calendar: Calendar
    let referenceDate: Date
    @Binding var yearOffset: Int
    let onQuarterSelected: () -> Void

    @Environment(\.aevoraPalette) private var palette
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showsHeatmapList = false
    @State private var selectedHeatmapDay: HistoryHeatmapDay?

    var body: some View {
        heatmapSection(days: days, calendar: calendar, referenceDate: referenceDate, onQuarterSelected: onQuarterSelected)
    }

    private func heatmapColor(for level: Int) -> Color {
        let base = palette.progressColor(for: .focus)
        switch level {
        case 1: return base.opacity(palette.increasedContrast ? 0.38 : 0.25)
        case 2: return base.opacity(palette.increasedContrast ? 0.60 : 0.48)
        case 3: return base.opacity(palette.increasedContrast ? 0.82 : 0.74)
        case 4: return base
        default: return palette.surfaceSecondary
        }
    }

    @ViewBuilder
    private func heatmapSection(
        days: [HistoryHeatmapDay],
        calendar: Calendar,
        referenceDate: Date,
        onQuarterSelected: @escaping () -> Void
    ) -> some View {
        let localizedBundle = Bundle.aevoraLocalized(for: locale)
        let intensityLabels = ["0", "1–29", "30–59", "60–119", "120+"]
        let columns = HistoryHeatmap.weekColumns(from: days, calendar: calendar)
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

        let headerLayout = AnyLayout(VStackLayout(alignment: .leading, spacing: AevoraSpacing.sm))
        // Keep the year controls compact; at accessibility sizes this keeps
        // the quarter shortcuts reachable in the first iPhone viewport.
        let navigationLayout = AnyLayout(HStackLayout(spacing: 6))
        let legendLayout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AevoraSpacing.xs))
            : AnyLayout(HStackLayout(spacing: AevoraSpacing.xs))

        AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraSpacing.md) {
            ScrollViewReader { scrollProxy in
                VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                    headerLayout {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Activité annuelle · \(yearLabel)")
                                .font(.headline)
                                .foregroundStyle(palette.textPrimary)
                            Text("\(activeDays) jours actifs · \(totalMinutes.formattedDuration(locale: locale))")
                                .font(.caption.weight(.medium).monospacedDigit())
                                .foregroundStyle(palette.textSecondary)
                        }

                        navigationLayout {
                            Button {
                                showsHeatmapList.toggle()
                            } label: {
                                Label(
                                    showsHeatmapList ? "Calendrier" : "Par mois",
                                    systemImage: showsHeatmapList ? "square.grid.3x3" : "list.bullet"
                                )
                                .font(.caption.weight(.medium))
                                .fixedSize(horizontal: true, vertical: false)
                                .foregroundStyle(palette.textPrimary)
                                .padding(.horizontal, 12)
                                .frame(minHeight: AevoraPlatformMetrics.minControlHeight)
                                .background(palette.surfaceSecondary, in: Capsule())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(showsHeatmapList ? "Afficher le calendrier annuel" : "Afficher l’activité par mois")

                            Button {
                                yearOffset -= 1
                                selectedHeatmapDay = nil
                            } label: {
                                Image(systemName: "chevron.left")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(palette.textPrimary)
                                    .frame(width: 44, height: 44)
                                    .background(palette.surfaceSecondary, in: Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Précédent")

                            Button {
                                yearOffset += 1
                                selectedHeatmapDay = nil
                            } label: {
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(palette.textPrimary)
                                    .frame(width: 44, height: 44)
                                    .background(palette.surfaceSecondary, in: Circle())
                            }
                            .buttonStyle(.plain)
                            .disabled(yearOffset >= 0)
                            .opacity(yearOffset >= 0 ? 0.35 : 1)
                            .accessibilityLabel("Suivant")
                        }
                    }

                    if activeDays == 0 {
                        Text("Aucune session sur cette année. Les jours actifs apparaîtront ici.")
                            .font(.caption)
                            .foregroundStyle(palette.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    if !showsHeatmapList && !quarterTargets.isEmpty {
                        if dynamicTypeSize.isAccessibilitySize {
                            LazyVGrid(
                                columns: [
                                    GridItem(.flexible(), alignment: .leading),
                                    GridItem(.flexible(), alignment: .leading)
                                ],
                                alignment: .leading,
                                spacing: AevoraSpacing.xs
                            ) {
                                ForEach(0..<quarterTargets.count, id: \.self) { idx in
                                    let target = quarterTargets[idx]
                                    Button {
                                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) {
                                            scrollProxy.scrollTo(target.column, anchor: .leading)
                                        }
                                        onQuarterSelected()
                                    } label: {
                                        Text(target.label)
                                            .font(.caption.weight(.semibold).monospacedDigit())
                                            .foregroundStyle(palette.textSecondary)
                                            .padding(.horizontal, 12)
                                            .frame(
                                                maxWidth: .infinity,
                                                minHeight: AevoraPlatformMetrics.minControlHeight,
                                                alignment: .leading
                                            )
                                            .background(palette.surfaceSecondary, in: Capsule())
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityIdentifier("history.annual.quarter.\(idx + 1)")
                                }
                            }
                        } else {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(0..<quarterTargets.count, id: \.self) { idx in
                                        let target = quarterTargets[idx]
                                        Button {
                                            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) {
                                                scrollProxy.scrollTo(target.column, anchor: .leading)
                                            }
                                            onQuarterSelected()
                                        } label: {
                                            Text(target.label)
                                                .font(.caption.weight(.semibold).monospacedDigit())
                                                .foregroundStyle(palette.textSecondary)
                                                .padding(.horizontal, 12)
                                                .frame(minHeight: AevoraPlatformMetrics.minControlHeight)
                                                .background(palette.surfaceSecondary, in: Capsule())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }

                    if showsHeatmapList {
                        HistoryHeatmapListView(
                            days: days,
                            calendar: calendar,
                            selectedDay: $selectedHeatmapDay,
                            minimumRowHeight: AevoraPlatformMetrics.minControlHeight
                        )
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(alignment: .top, spacing: 0) {
                                VStack(spacing: 0) {
                                    Color.clear.frame(width: 30, height: 22)
                                    ForEach(0..<7, id: \.self) { offset in
                                        let weekday = (calendar.firstWeekday - 1 + offset) % 7
                                        Text(calendar.veryShortStandaloneWeekdaySymbols[weekday])
                                            .font(.caption2.weight(.medium))
                                            .foregroundStyle(palette.textTertiary)
                                            .frame(width: 30, height: 44)
                                    }
                                }
                                .accessibilityHidden(true)

                                ForEach(columns.indices, id: \.self) { columnIndex in
                                    VStack(spacing: 0) {
                                        let monthStart = columns[columnIndex].compactMap { $0 }.first {
                                            calendar.component(.day, from: $0.date) == 1
                                        }
                                        Text(monthStart?.date.formatted(.dateTime.month(.abbreviated).locale(locale)) ?? "")
                                            .font(.caption2.weight(.medium))
                                            .foregroundStyle(palette.textTertiary)
                                            .fixedSize()
                                            .frame(width: 44, height: 22, alignment: .leading)
                                            .accessibilityHidden(true)

                                        ForEach(0..<columns[columnIndex].count, id: \.self) { rowIndex in
                                            if let day = columns[columnIndex][rowIndex] {
                                                let isSelected = selectedHeatmapDay?.date == day.date
                                                Button {
                                                    selectedHeatmapDay = isSelected ? nil : day
                                                } label: {
                                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                                        .fill(heatmapColor(for: day.level))
                                                        .overlay {
                                                            if isSelected {
                                                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                                                    .strokeBorder(palette.textPrimary, lineWidth: 2)
                                                            } else if palette.increasedContrast && day.level == 0 {
                                                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                                                    .strokeBorder(palette.borderSubtle, lineWidth: 0.7)
                                                            }
                                                        }
                                                        .frame(width: 34, height: 34)
                                                        .frame(width: 44, height: 44)
                                                        .contentShape(Rectangle())
                                                }
                                                .buttonStyle(.plain)
                                                .accessibilityLabel(day.date.formatted(Date.FormatStyle(date: .complete, time: .omitted).locale(locale)))
                                                .accessibilityValue(String(localized: "\(day.count) sessions · \(day.minutes.formattedDuration(locale: locale)) · niveau \(day.level)/4", bundle: localizedBundle, locale: locale))
                                            } else {
                                                Color.clear.frame(width: 44, height: 44)
                                                    .accessibilityHidden(true)
                                            }
                                        }
                                    }
                                    .id(columnIndex)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .task(id: yearLabel) {
                            await Task.yield()
                            guard !Task.isCancelled else { return }
                            if let column = HistoryHeatmap.initialColumn(in: columns, calendar: calendar) {
                                scrollProxy.scrollTo(column, anchor: .leading)
                            }
                        }
                        .id("history.annual.calendar")
                    }

                    if let picked = selectedHeatmapDay {
                        HStack(spacing: AevoraSpacing.xs) {
                            Image(systemName: "calendar")
                                .foregroundStyle(palette.statusText(for: .focus))
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(picked.date.formatted(Date.FormatStyle(date: .complete, time: .omitted).locale(locale)))
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(palette.textPrimary)
                                Text("\(picked.count) sessions · \(picked.minutes.formattedDuration(locale: locale))")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(palette.textSecondary)
                            }
                            Spacer(minLength: AevoraSpacing.xs)
                            Button("Effacer") { selectedHeatmapDay = nil }
                                .font(.caption.weight(.medium))
                                .foregroundStyle(palette.interactiveLinkText)
                        }
                        .padding(.horizontal, AevoraSpacing.sm)
                        .padding(.vertical, 9)
                        .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous))
                    }

                    legendLayout {
                        ForEach(intensityLabels.indices, id: \.self) { level in
                            HStack(spacing: 4) {
                                RoundedRectangle(cornerRadius: 3, style: .continuous)
                                    .fill(heatmapColor(for: level))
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
        // Une sélection périmée (filtre ou période changé) reprend les comptes à jour, ou disparaît.
        .onChange(of: days) { _, newDays in
            selectedHeatmapDay = selectedHeatmapDay.flatMap { picked in
                newDays.first { $0.date == picked.date }
            }
        }
    }
}
#endif
