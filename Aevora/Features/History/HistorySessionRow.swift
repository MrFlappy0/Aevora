import SwiftUI
import SwiftData

/// One session: time, project color bar, title, project and duration.
struct SessionRow: View {
    let session: PomodoroSession
    let projectName: String?
    var projectID: UUID? = nil
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.aevoraPalette) private var palette
    @AppStorage("calendarEnabled") private var calendarEnabled = false
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif

    private var isStacked: Bool {
        #if os(iOS)
        horizontalSizeClass == .compact || dynamicTypeSize.isAccessibilitySize
        #else
        dynamicTypeSize.isAccessibilitySize
        #endif
    }

    private var time: Text {
        Text(session.startedAt, format: Date.FormatStyle(date: .omitted, time: .shortened).locale(locale))
    }

    private var project: Text {
        if let projectName, !projectName.isEmpty {
            Text(verbatim: projectName)
        } else {
            Text("Sans projet")
        }
    }

    private var duration: some View {
        Text(session.durationMinutes.formattedDurationKey)
            .font(.subheadline.weight(.semibold).monospacedDigit())
            .foregroundStyle(palette.identityAccent)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(palette.selectionFill, in: Capsule())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: AevoraSpacing.xxs) {
            HStack(spacing: AevoraSpacing.sm) {
                if !isStacked {
                    time
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(palette.textSecondary)
                        .frame(minWidth: 52, alignment: .leading)
                }

                Capsule()
                    .fill(Color.aevoraProject(projectID))
                    .frame(width: 4)
                    .frame(maxHeight: isStacked ? 36 : 22)
                    .accessibilityHidden(true)

                if isStacked {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(session.title.isEmpty ? String(localized: "Concentration") : session.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(palette.textPrimary)
                        HStack(spacing: 4) {
                            time
                            Text(verbatim: "·")
                            project
                        }
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(palette.textSecondary)
                        if dynamicTypeSize.isAccessibilitySize { duration }
                    }
                    Spacer(minLength: AevoraSpacing.xs)
                    if !dynamicTypeSize.isAccessibilitySize { duration }
                } else {
                    Text(session.title.isEmpty ? String(localized: "Concentration") : session.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.textPrimary)
                        .lineLimit(1)
                        .help(session.title)
                    Spacer(minLength: AevoraSpacing.xs)
                    project
                        .font(.subheadline)
                        .foregroundStyle(palette.textSecondary)
                        .lineLimit(1)
                        .frame(width: 130, alignment: .leading)
                    duration
                        .frame(width: 72, alignment: .trailing)
                }
            }
            if calendarEnabled { SessionRecordedDetails(id: session.sessionID) }
        }
        .padding(.vertical, 8)
        #if os(iOS)
        .accessibilityElement(children: .combine)
        #else
        .accessibilityElement(children: .contain)
        #endif
    }
}
