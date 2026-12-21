import SwiftUI
import Charts
import SwiftData
import CoreTransferable
import UniformTypeIdentifiers
#if os(macOS)
import AppKit
#endif

struct HistoryHeatmapListView: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.locale) private var locale

    let days: [HistoryHeatmapDay]
    let calendar: Calendar
    @Binding var selectedDay: HistoryHeatmapDay?
    let minimumRowHeight: CGFloat

    private var monthGroups: [(monthStart: Date, days: [HistoryHeatmapDay])] {
        let activeDays = days.filter { $0.minutes > 0 }
        let grouped = Dictionary(grouping: activeDays) { day -> Date in
            let components = calendar.dateComponents([.year, .month], from: day.date)
            return calendar.date(from: components) ?? day.date
        }
        return grouped
            .map { (monthStart: $0.key, days: $0.value.sorted { $0.date > $1.date }) }
            .sorted { $0.monthStart > $1.monthStart }
    }

    var body: some View {
        let localizedBundle = Bundle.aevoraLocalized(for: locale)
        let groups = monthGroups
        if groups.isEmpty {
            Text("Aucune session enregistrée cette année.")
                .font(.subheadline)
                .foregroundStyle(palette.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, AevoraSpacing.sm)
        } else {
            VStack(alignment: .leading, spacing: AevoraSpacing.md) {
                ForEach(groups, id: \.monthStart) { group in
                    let monthMinutes = group.days.reduce(0) { $0 + $1.minutes }
                    VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
                        HStack(alignment: .firstTextBaseline, spacing: AevoraSpacing.xs) {
                            Text(group.monthStart.formatted(.dateTime.month(.wide).year().locale(locale)))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(palette.textSecondary)
                            Spacer(minLength: AevoraSpacing.xs)
                            Text(verbatim: monthMinutes.formattedDuration(locale: locale))
                                .font(.caption.weight(.medium).monospacedDigit())
                                .foregroundStyle(palette.textTertiary)
                        }
                        ForEach(group.days, id: \.date) { day in
                            let isSelected = selectedDay?.date == day.date
                            Button {
                                selectedDay = isSelected ? nil : day
                            } label: {
                                HStack(spacing: AevoraSpacing.sm) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(day.date.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale)))
                                            .font(.subheadline.weight(isSelected ? .semibold : .medium))
                                            .foregroundStyle(palette.textPrimary)
                                        Text("\(day.count) sessions · \(day.minutes.formattedDuration(locale: locale))")
                                            .font(.caption.monospacedDigit())
                                            .foregroundStyle(palette.textSecondary)
                                    }
                                    Spacer(minLength: AevoraSpacing.xs)
                                    Text("Niveau \(day.level)/4")
                                        .font(.caption2.weight(.medium).monospacedDigit())
                                        .foregroundStyle(isSelected ? palette.statusText(for: .focus) : palette.textTertiary)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(
                                            isSelected ? palette.badgeFill(for: .focus) : palette.surfaceSecondary,
                                            in: Capsule()
                                        )
                                }
                                .padding(.horizontal, AevoraSpacing.sm)
                                .padding(.vertical, 6)
                                .frame(minHeight: minimumRowHeight, alignment: .leading)
                                .background(
                                    isSelected ? palette.selectionFill : palette.surfaceSecondary.opacity(palette.reduceTransparency ? 1.0 : 0.45),
                                    in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous)
                                )
                                .overlay {
                                    if isSelected {
                                        RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous)
                                            .strokeBorder(palette.focusRing, lineWidth: 1.2)
                                    }
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(day.date.formatted(Date.FormatStyle(date: .complete, time: .omitted).locale(locale)))
                            .accessibilityValue(String(localized: "\(day.count) sessions · \(day.minutes.formattedDuration(locale: locale)) · niveau \(day.level)/4", bundle: localizedBundle, locale: locale))
                        }
                    }
                }
            }
        }
    }
}
