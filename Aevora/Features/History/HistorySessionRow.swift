import SwiftUI
import Charts
import SwiftData
import CoreTransferable
import UniformTypeIdentifiers
#if os(macOS)
import AppKit
#endif

struct SessionRow: View {
    let session: PomodoroSession
    let projectName: String?
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.aevoraPalette) private var palette

    var body: some View {
        let isAX = dynamicTypeSize.isAccessibilitySize
        VStack(alignment: .leading, spacing: AevoraSpacing.xxs) {
            if isAX {
                VStack(alignment: .leading, spacing: AevoraSpacing.xxs) {
                    Text(session.title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(palette.textPrimary)
                    if let projectName, !projectName.isEmpty {
                        Text(verbatim: projectName)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(palette.statusText(for: .focus))
                    }
                    Text(session.startedAt, format: Date.FormatStyle.dateTime.day().month().year().hour().minute().locale(locale))
                        .font(.caption)
                        .foregroundStyle(palette.textSecondary)
                    Text(session.durationMinutes.formattedDurationKey)
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(palette.textPrimary)
                }
            } else {
                HStack(alignment: .center, spacing: AevoraSpacing.sm) {
                    Image(systemName: "checkmark")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(palette.statusText(for: .focus))
                        .frame(width: 34, height: 34)
                        .background(palette.badgeFill(for: .focus), in: Circle())
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(session.title)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.textPrimary)
                            .lineLimit(2)
                        if let projectName, !projectName.isEmpty {
                            Text(verbatim: projectName)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(palette.statusText(for: .focus))
                                .lineLimit(1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(alignment: .trailing, spacing: 2) {
                        Text(session.durationMinutes.formattedDurationKey)
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                            .foregroundStyle(palette.textPrimary)
                            .fixedSize(horizontal: true, vertical: false)
                        Text(session.startedAt, format: Date.FormatStyle(date: .omitted, time: .shortened).locale(locale))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(palette.textSecondary)
                    }
                }
            }
            SessionRecordedDetails(id: session.sessionID)
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
    }
}
