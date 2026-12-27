import WidgetKit
import SwiftUI
import AppIntents

struct WidgetFocusProfile: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Profil de concentration")
    static let defaultQuery = WidgetProfileQuery()
    let id: String
    @Property(title: "Nom") var name: String
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
    init(id: String, name: String) { self.id = id; self.name = name }
}

struct WidgetProfileQuery: EntityStringQuery {
    func entities(for identifiers: [String]) async throws -> [WidgetFocusProfile] {
        let ids = Set(identifiers)
        return TimerSurfaceProfile.read().filter { ids.contains($0.id) }.map { .init(id: $0.id, name: $0.name) }
    }
    func suggestedEntities() async throws -> [WidgetFocusProfile] {
        Array(TimerSurfaceProfile.read().prefix(30)).map { .init(id: $0.id, name: $0.name) }
    }
    func entities(matching string: String) async throws -> [WidgetFocusProfile] {
        TimerSurfaceProfile.read().filter { $0.name.localizedStandardContains(string) }.map { .init(id: $0.id, name: $0.name) }
    }
}

struct TimerWidgetConfiguration: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Configurer la concentration"
    static let description = IntentDescription("Choisis un profil partagé ou une durée. Le démarrage ouvre Aevora.")
    @Parameter(title: "Profil") var profile: WidgetFocusProfile?
    @Parameter(title: "Durée en minutes", default: 25, inclusiveRange: (1, 180)) var minutes: Int
    @Parameter(title: "Afficher le titre autorisé par l’app", default: false) var showTitle: Bool
}

struct TimerEntry: TimelineEntry {
    let date: Date
    let snapshot: TimerSurfaceSnapshot
    var minutes = 25
    var profileID: String?
    var profileName: String?
    var configuredProfileMissing = false
    var showTitle = false

    var startURL: URL? {
        guard !configuredProfileMissing else { return nil }
        var components = URLComponents()
        components.scheme = "aevora"; components.host = "start"
        components.queryItems = [URLQueryItem(name: "minutes", value: String(minutes))]
        if let profileID { components.queryItems?.append(URLQueryItem(name: "profile", value: profileID)) }
        return components.url
    }
}

struct TimerProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> TimerEntry { TimerEntry(date: .now, snapshot: .ready) }
    func snapshot(for configuration: TimerWidgetConfiguration, in context: Context) async -> TimerEntry {
        entry(configuration, preview: context.isPreview)
    }
    func timeline(for configuration: TimerWidgetConfiguration, in context: Context) async -> Timeline<TimerEntry> {
        let current = entry(configuration)
        var entries = [current]
        if let deadline = current.snapshot.deadline, deadline > .now {
            let expired = TimerEntry(
                date: deadline,
                snapshot: current.snapshot,
                minutes: current.minutes,
                profileID: current.profileID,
                profileName: current.profileName,
                configuredProfileMissing: current.configuredProfileMissing,
                showTitle: current.showTitle
            )
            entries.append(expired)
        }
        return Timeline(entries: entries, policy: .after(.now.addingTimeInterval(900)))
    }
    private func entry(_ configuration: TimerWidgetConfiguration, preview: Bool = false) -> TimerEntry {
        let sharedAvailable = TimerSurfaceSnapshot.sharedStorageAvailable
        let snapshot = preview ? .ready : TimerSurfaceSnapshot.read()
        var minutes = min(180, max(1, configuration.minutes))
        let profileID = configuration.profile?.id
        var profileName = configuration.profile?.name
        var configuredProfileMissing = false

        if !preview, sharedAvailable, let profileID {
            if let matching = TimerSurfaceProfile.read().first(where: { $0.id == profileID }) {
                minutes = matching.focusMinutes
                profileName = matching.name
            } else {
                configuredProfileMissing = true
            }
        }

        return TimerEntry(
            date: .now,
            snapshot: snapshot,
            minutes: minutes,
            profileID: profileID,
            profileName: profileName,
            configuredProfileMissing: configuredProfileMissing,
            showTitle: configuration.showTitle
        )
    }
}

struct SurfaceCountdown: View {
    let snapshot: TimerSurfaceSnapshot
    var showsHours = false

    var body: some View {
        if let deadline = snapshot.deadline, snapshot.isRunning, deadline > .now {
            Text(timerInterval: Date.now...deadline, countsDown: true, showsHours: showsHours)
                .monospacedDigit()
        } else {
            Text(Duration.seconds(snapshot.isExpired ? 0 : snapshot.remainingSeconds).formatted(.time(pattern: .minuteSecond)))
                .monospacedDigit()
        }
    }
}

struct AevoraWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.locale) private var locale
    let entry: TimerEntry

    private var palette: AevoraPalette {
        AevoraPalette(colorScheme: colorScheme, contrast: contrast, reduceTransparency: reduceTransparency)
    }

    private var widgetRole: AevoraSemanticRole {
        guard TimerSurfaceSnapshot.sharedStorageAvailable else { return .neutral }
        if entry.snapshot.isPendingSave || entry.snapshot.isExpired { return .attention }
        if entry.snapshot.isActive && !entry.snapshot.isRunning { return .attention }
        if !entry.snapshot.isActive && entry.configuredProfileMissing { return .attention }
        return entry.snapshot.isBreak ? .recovery : .focus
    }

    private var statusSymbol: String {
        guard TimerSurfaceSnapshot.sharedStorageAvailable else { return "timer" }
        if entry.snapshot.isPendingSave { return "exclamationmark.triangle.fill" }
        if entry.snapshot.isExpired { return "clock.badge.exclamationmark" }
        if entry.snapshot.isActive && !entry.snapshot.isRunning { return "pause.circle.fill" }
        if !entry.snapshot.isActive && entry.configuredProfileMissing { return "person.crop.circle.badge.xmark" }
        return entry.snapshot.isBreak ? "leaf.fill" : "timer"
    }

    private var statusLabel: String {
        guard TimerSurfaceSnapshot.sharedStorageAvailable else { return String(localized: "Ouvrir Aevora") }
        if entry.snapshot.isPendingSave { return String(localized: "Enregistrement en attente") }
        if entry.snapshot.isExpired { return String(localized: "Échéance atteinte") }
        if entry.snapshot.isActive && !entry.snapshot.isRunning {
            return entry.snapshot.isBreak ? String(localized: "Pause · En pause") : String(localized: "En pause")
        }
        if !entry.snapshot.isActive && entry.configuredProfileMissing {
            return String(localized: "Profil supprimé")
        }
        return entry.snapshot.label
    }

    private var canPauseOrResumeInPlace: Bool {
        TimerSurfaceSnapshot.sharedStorageAvailable
            && !entry.snapshot.isExpired
            && !entry.snapshot.isPendingSave
            && entry.snapshot.isActive
            && UUID(uuidString: entry.snapshot.intervalID) != nil
    }

    private var canAddFiveMinutes: Bool {
        canPauseOrResumeInPlace
            && !entry.snapshot.isBreak
            && entry.snapshot.remainingSeconds > 0
            && entry.snapshot.remainingSeconds <= 175 * 60
    }

    private var deepLinkURL: URL? {
        if TimerSurfaceSnapshot.sharedStorageAvailable,
           entry.snapshot.state == "ready",
           !entry.snapshot.isPendingSave,
           !entry.configuredProfileMissing {
            return entry.startURL
        }
        return URL(string: "aevora://focus")
    }

    var body: some View {
        let statusTint = palette.statusText(for: widgetRole)
        let ctaFill = palette.interactivePrimaryFill(for: widgetRole)
        VStack(alignment: .leading, spacing: family == .systemMedium ? 10 : 8) {
            headerRow(statusTint: statusTint)
            if !TimerSurfaceSnapshot.sharedStorageAvailable {
                unavailableBody
            } else if !entry.snapshot.isActive && !entry.snapshot.isPendingSave && entry.configuredProfileMissing {
                missingProfileBody
            } else {
                activeOrReadyBody(statusTint: statusTint)
            }
            Spacer(minLength: 0)
            actionRow(ctaFill: ctaFill)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetURL(deepLinkURL)
    }

    @ViewBuilder
    private func headerRow(statusTint: Color) -> some View {
        HStack(spacing: 6) {
            Label(statusLabel, systemImage: statusSymbol)
                .font(.caption.weight(.semibold))
                .foregroundStyle(entry.snapshot.isActive || entry.snapshot.isBreak || entry.snapshot.isPendingSave || entry.snapshot.isExpired || entry.configuredProfileMissing ? statusTint : palette.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .widgetAccentable()
            if family == .systemMedium {
                Spacer(minLength: 4)
                if TimerSurfaceSnapshot.sharedStorageAvailable,
                   entry.snapshot.isRunning,
                   !entry.snapshot.isExpired,
                   let deadline = entry.snapshot.deadline {
                    Text("Fin à \(deadline.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(locale)))")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(palette.textSecondary)
                        .lineLimit(1)
                } else if entry.snapshot.state == "ready",
                          let profileName = entry.profileName,
                          !entry.configuredProfileMissing {
                    Text(verbatim: profileName)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(palette.textSecondary)
                        .lineLimit(1)
                }
            }
        }
    }

    private var unavailableBody: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("Suivi partagé indisponible")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.textPrimary)
            Text("App Group signé requis.")
                .font(.caption)
                .foregroundStyle(palette.textSecondary)
        }
    }

    private var missingProfileBody: some View {
        VStack(alignment: .leading, spacing: 3) {
            if let profileName = entry.profileName, !profileName.isEmpty {
                Text(verbatim: profileName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)
                    .lineLimit(1)
            }
            Text("Modifie le widget ou ouvre Aevora.")
                .font(.caption)
                .foregroundStyle(palette.textSecondary)
                .lineLimit(2)
        }
    }

    @ViewBuilder
    private func activeOrReadyBody(statusTint: Color) -> some View {
        let isReadyConfigured = entry.snapshot.state == "ready" && !entry.snapshot.isPendingSave
        let countdownColor = (entry.snapshot.isActive || entry.snapshot.isPendingSave || entry.snapshot.isExpired)
            ? statusTint
            : palette.textPrimary

        if family == .systemMedium {
            HStack(spacing: 16) {
                widgetDial(tint: statusTint, diameter: 78)
                if entry.showTitle && !entry.snapshot.title.isEmpty {
                    VStack(alignment: .leading, spacing: 5) {
                        countdownView(isReadyConfigured: isReadyConfigured)
                            .font(.system(size: 34, weight: .light))
                            .foregroundStyle(countdownColor)
                            .minimumScaleFactor(0.7)
                            .lineLimit(1)
                            .widgetAccentable()
                        Text(entry.snapshot.title)
                            .font(.caption)
                            .foregroundStyle(palette.textSecondary)
                            .lineLimit(2)
                            .privacySensitive()
                    }
                } else {
                    countdownView(isReadyConfigured: isReadyConfigured)
                        .font(.system(size: 34, weight: .light))
                        .foregroundStyle(countdownColor)
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                        .widgetAccentable()
                }
                Spacer(minLength: 0)
            }
            if entry.snapshot.isPendingSave {
                Text("Ouvre Aevora pour terminer l’enregistrement.")
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
                    .lineLimit(1)
            }
        } else {
            HStack(spacing: 10) {
                widgetDial(tint: statusTint, diameter: 58)
                countdownView(isReadyConfigured: isReadyConfigured)
                    .font(.system(size: 29, weight: .light))
                    .foregroundStyle(countdownColor)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                    .widgetAccentable()
            }
            if entry.showTitle && !entry.snapshot.title.isEmpty {
                Text(entry.snapshot.title)
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
                    .lineLimit(1)
                    .privacySensitive()
            } else if isReadyConfigured, let profileName = entry.profileName {
                Text(verbatim: profileName)
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
                    .lineLimit(1)
            }
        }
    }

    private func widgetDial(tint: Color, diameter: CGFloat) -> some View {
        ZStack {
            Circle()
                .stroke(palette.progressTrack(for: widgetRole), lineWidth: 4)
            if entry.snapshot.isRunning, !entry.snapshot.isExpired,
               let deadline = entry.snapshot.deadline, entry.snapshot.updatedAt < deadline {
                ProgressView(timerInterval: entry.snapshot.updatedAt...deadline, countsDown: true) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
                .progressViewStyle(.circular)
                .frame(width: diameter, height: diameter)
                .tint(tint)
                .rotationEffect(.degrees(-90))
                .widgetAccentable()
            }
            Image(systemName: statusSymbol)
                .font(.system(size: diameter * 0.28, weight: .semibold))
                .foregroundStyle(tint)
                .widgetAccentable()
        }
        .frame(width: diameter, height: diameter)
        .accessibilityLabel(statusLabel)
    }

    @ViewBuilder
    private func countdownView(isReadyConfigured: Bool) -> some View {
        if isReadyConfigured {
            Text(Duration.seconds(entry.minutes * 60).formatted(.time(pattern: .minuteSecond)))
                .monospacedDigit()
        } else {
            SurfaceCountdown(snapshot: entry.snapshot)
        }
    }

    @ViewBuilder
    private func actionRow(ctaFill: Color) -> some View {
        #if os(iOS)
        if canPauseOrResumeInPlace {
            let primaryAction = entry.snapshot.isRunning ? "pause" : "resume"
            HStack(spacing: 8) {
                let button = Button(intent: LiveActivityTimerIntent(
                    action: primaryAction,
                    intervalID: entry.snapshot.intervalID,
                    commandID: entry.snapshot.commandToken(for: primaryAction),
                    expectedState: entry.snapshot.state
                )) {
                    Label(entry.snapshot.isRunning ? "Suspendre" : "Reprendre",
                          systemImage: entry.snapshot.isRunning ? "pause.fill" : "play.fill")
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .foregroundStyle(renderingMode == .fullColor ? palette.interactivePrimaryLabel : palette.textPrimary)
                }
                .controlSize(.small)

                if renderingMode == .fullColor {
                    button
                        .buttonStyle(.borderedProminent)
                        .tint(ctaFill)
                } else {
                    button
                        .buttonStyle(.bordered)
                }

                if family == .systemMedium && canAddFiveMinutes {
                    Button(intent: LiveActivityTimerIntent(
                        action: "addFive",
                        intervalID: entry.snapshot.intervalID,
                        commandID: entry.snapshot.commandToken(for: "addFive"),
                        expectedState: entry.snapshot.state
                    )) {
                        Text("+5 min")
                            .font(.caption.weight(.semibold).monospacedDigit())
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
        } else {
            fallbackLinkRow
        }
        #else
        fallbackLinkRow
        #endif
    }

    @ViewBuilder
    private var fallbackLinkRow: some View {
        if TimerSurfaceSnapshot.sharedStorageAvailable,
           !entry.snapshot.isActive,
           !entry.snapshot.isPendingSave,
           !entry.configuredProfileMissing,
           entry.snapshot.state == "ready",
           let startURL = entry.startURL {
            Link(entry.profileID == nil ? "Démarrer · \(entry.minutes) min" : "Démarrer le profil", destination: startURL)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
        } else if let focusURL = URL(string: "aevora://focus") {
            let linkTitle: LocalizedStringKey = !TimerSurfaceSnapshot.sharedStorageAvailable || entry.snapshot.isPendingSave || entry.configuredProfileMissing
                ? "Ouvrir Aevora"
                : (entry.snapshot.isExpired ? "Ouvrir pour actualiser" : "Ouvrir le minuteur")
            Link(linkTitle, destination: focusURL)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
        }
    }
}

#if os(iOS)
struct FocusControlState: Sendable {
    let isRunning: Bool
    let isPaused: Bool
    let isBreak: Bool
    let isExpired: Bool
    let isPendingSave: Bool
    let available: Bool
    let intervalID: String
    let expectedState: String?
    let commandID: String?

    static var preview: Self {
        Self(
            isRunning: false,
            isPaused: false,
            isBreak: false,
            isExpired: false,
            isPendingSave: false,
            available: true,
            intervalID: "",
            expectedState: nil,
            commandID: nil
        )
    }

    static func current() -> Self {
        guard TimerSurfaceSnapshot.sharedStorageAvailable else {
            return Self(
                isRunning: false,
                isPaused: false,
                isBreak: false,
                isExpired: false,
                isPendingSave: false,
                available: false,
                intervalID: "",
                expectedState: nil,
                commandID: nil
            )
        }
        let snapshot = TimerSurfaceSnapshot.read()
        return Self(
            isRunning: snapshot.isRunning && !snapshot.isExpired,
            isPaused: snapshot.isActive && !snapshot.isRunning && !snapshot.isPendingSave,
            isBreak: snapshot.isBreak,
            isExpired: snapshot.isExpired,
            isPendingSave: snapshot.isPendingSave,
            available: true,
            intervalID: snapshot.intervalID,
            expectedState: snapshot.state,
            commandID: snapshot.commandToken(for: "toggleControl")
        )
    }

    var title: LocalizedStringKey {
        if !available { return "Aevora" }
        if isPendingSave { return "En attente" }
        if isExpired { return "Actualiser" }
        if isRunning { return "Suspendre" }
        if isPaused { return "Reprendre" }
        return isBreak ? "Pause" : "Concentration"
    }

    var symbol: String {
        if !available { return "timer" }
        if isPendingSave { return "exclamationmark.triangle.fill" }
        if isExpired { return "clock.badge.exclamationmark" }
        if isRunning { return "pause.fill" }
        if isPaused { return "play.fill" }
        return isBreak ? "leaf.fill" : "timer"
    }
}

struct FocusControlValueProvider: ControlValueProvider {
    var previewValue: FocusControlState { .preview }

    func currentValue() async throws -> FocusControlState {
        FocusControlState.current()
    }
}

struct AevoraFocusControl: ControlWidget {
    static let kind = "com.theonoel.Aevora.FocusControl"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind, provider: FocusControlValueProvider()) { state in
            ControlWidgetButton(action: FocusControlToggleIntent(
                intervalID: state.intervalID,
                expectedState: state.expectedState,
                commandID: state.commandID
            )) {
                Label(state.title, systemImage: state.symbol)
            }
        }
        .displayName("Minuteur Aevora")
        .description("Démarre, suspend ou reprend la session en cours.")
    }
}
#endif

/// Same flat black or white as the app's timer screen.
private struct AevoraWidgetBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View { colorScheme == .dark ? Color.black : Color.white }
}

struct AevoraWidgets: Widget {
    let kind = "PomodoroTimer"
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: TimerWidgetConfiguration.self, provider: TimerProvider()) { entry in
            AevoraWidgetView(entry: entry).containerBackground(for: .widget) { AevoraWidgetBackground() }
        }
        .configurationDisplayName("Concentration")
        .description("Choisis un profil ou une durée. Ton titre reste masqué par défaut.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

#Preview(as: .systemSmall) { AevoraWidgets() } timeline: { TimerEntry(date: .now, snapshot: .ready) }
