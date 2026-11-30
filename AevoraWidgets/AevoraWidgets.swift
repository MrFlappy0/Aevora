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
    var showTitle = false
    var startURL: URL? {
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
            let expired = TimerEntry(date: deadline, snapshot: current.snapshot, minutes: current.minutes,
                                 profileID: current.profileID, showTitle: current.showTitle)
            entries.append(expired)
        }
        return Timeline(entries: entries, policy: .after(.now.addingTimeInterval(900)))
    }
    private func entry(_ configuration: TimerWidgetConfiguration, preview: Bool = false) -> TimerEntry {
        TimerEntry(date: .now, snapshot: preview ? .ready : .read(),
                   minutes: min(180, max(1, configuration.minutes)), profileID: configuration.profile?.id,
                   showTitle: configuration.showTitle)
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
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    let entry: TimerEntry

    private var palette: AevoraPalette {
        AevoraPalette(colorScheme: colorScheme, contrast: contrast, reduceTransparency: reduceTransparency)
    }

    private var widgetRole: AevoraSemanticRole {
        guard TimerSurfaceSnapshot.sharedStorageAvailable else { return .neutral }
        if entry.snapshot.isExpired { return .neutral }
        if entry.snapshot.isActive && !entry.snapshot.isRunning { return .attention }
        return entry.snapshot.isBreak ? .recovery : .focus
    }

    private var canControlFocusInPlace: Bool {
        TimerSurfaceSnapshot.sharedStorageAvailable
            && !entry.snapshot.isExpired
            && !entry.snapshot.isBreak
            && entry.snapshot.isActive
            && UUID(uuidString: entry.snapshot.intervalID) != nil
    }

    private var canAddFiveMinutes: Bool {
        canControlFocusInPlace
            && entry.snapshot.remainingSeconds > 0
            && entry.snapshot.remainingSeconds <= 175 * 60
    }

    var body: some View {
        let statusTint = palette.statusText(for: widgetRole)
        let ctaFill = palette.interactivePrimaryFill(for: widgetRole)
        VStack(alignment: .leading, spacing: 10) {
            Label(TimerSurfaceSnapshot.sharedStorageAvailable ? entry.snapshot.label : "Ouvrir Aevora", systemImage: entry.snapshot.isBreak ? "leaf.fill" : "timer")
                .font(.caption.weight(.semibold))
                .foregroundStyle(entry.snapshot.isActive || entry.snapshot.isBreak ? statusTint : palette.textSecondary)
            if TimerSurfaceSnapshot.sharedStorageAvailable {
                SurfaceCountdown(snapshot: entry.snapshot)
                    .font(.system(.largeTitle, weight: .light))
                    .foregroundStyle(entry.snapshot.isActive ? statusTint : palette.textPrimary)
                    .minimumScaleFactor(0.7)
            } else {
                Text("Suivi partagé indisponible").font(.subheadline)
                Text("App Group signé requis.").font(.caption).foregroundStyle(.secondary)
            }
            if entry.showTitle && !entry.snapshot.title.isEmpty {
                Text(entry.snapshot.title).font(.caption).lineLimit(2).privacySensitive()
            }
            #if os(iOS)
            if canControlFocusInPlace {
                let primaryAction = entry.snapshot.isRunning ? "pause" : "resume"
                HStack(spacing: 8) {
                    Button(intent: LiveActivityTimerIntent(
                        action: primaryAction,
                        intervalID: entry.snapshot.intervalID,
                        commandID: entry.snapshot.commandToken(for: primaryAction),
                        expectedState: entry.snapshot.state
                    )) {
                        Label(entry.snapshot.isRunning ? "Suspendre" : "Reprendre",
                              systemImage: entry.snapshot.isRunning ? "pause.fill" : "play.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(palette.interactivePrimaryLabel)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                    .tint(ctaFill)
                    if family == .systemMedium && canAddFiveMinutes {
                        Button(intent: LiveActivityTimerIntent(
                            action: "addFive",
                            intervalID: entry.snapshot.intervalID,
                            commandID: entry.snapshot.commandToken(for: "addFive"),
                            expectedState: entry.snapshot.state
                        )) {
                            Text("+5 min")
                                .font(.caption.weight(.semibold).monospacedDigit())
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
            } else if !entry.snapshot.isActive && entry.snapshot.state == "ready", let startURL = entry.startURL {
                Link(entry.profileID == nil ? "Démarrer · \(entry.minutes) min" : "Démarrer le profil", destination: startURL)
                    .font(.caption.weight(.semibold))
            } else if let focusURL = URL(string: "aevora://focus") {
                Link(entry.snapshot.isExpired ? "Ouvrir pour actualiser" : "Ouvrir le minuteur", destination: focusURL)
                    .font(.caption.weight(.semibold))
            }
            #else
            if !entry.snapshot.isActive && entry.snapshot.state == "ready", let startURL = entry.startURL {
                Link(entry.profileID == nil ? "Démarrer · \(entry.minutes) min" : "Démarrer le profil", destination: startURL)
                    .font(.caption.weight(.semibold))
            } else if let focusURL = URL(string: "aevora://focus") {
                Link(entry.snapshot.isExpired ? "Ouvrir pour actualiser" : "Ouvrir le minuteur", destination: focusURL)
                    .font(.caption.weight(.semibold))
            }
            #endif
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetURL(entry.snapshot.state == "ready" ? entry.startURL : URL(string: "aevora://focus"))
    }
}

#if os(iOS)
struct FocusControlState: Sendable {
    let isRunning: Bool
    let isPaused: Bool
    let isBreak: Bool
    let isExpired: Bool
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
                available: false,
                intervalID: "",
                expectedState: nil,
                commandID: nil
            )
        }
        let snapshot = TimerSurfaceSnapshot.read()
        return Self(
            isRunning: snapshot.isRunning && !snapshot.isExpired,
            isPaused: snapshot.isActive && !snapshot.isRunning,
            isBreak: snapshot.isBreak,
            isExpired: snapshot.isExpired,
            available: true,
            intervalID: snapshot.intervalID,
            expectedState: snapshot.state,
            commandID: snapshot.commandToken(for: "toggleControl")
        )
    }

    var title: LocalizedStringKey {
        if !available || isExpired { return "Aevora" }
        if isRunning { return "Suspendre" }
        if isPaused { return "Reprendre" }
        return isBreak ? "Pause" : "Concentration"
    }

    var symbol: String {
        if !available || isExpired { return "timer" }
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

struct AevoraWidgets: Widget {
    let kind = "PomodoroTimer"
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: TimerWidgetConfiguration.self, provider: TimerProvider()) { entry in
            AevoraWidgetView(entry: entry).containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Concentration")
        .description("Choisis un profil ou une durée. Ton titre reste masqué par défaut.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

#Preview(as: .systemSmall) { AevoraWidgets() } timeline: { TimerEntry(date: .now, snapshot: .ready) }
