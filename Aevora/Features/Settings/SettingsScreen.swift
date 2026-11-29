import SwiftUI
#if os(iOS)
import UIKit
import CoreHaptics
#elseif os(macOS)
import AppKit
#endif
import EventKit
import UserNotifications


struct SettingsScreen: View {
    @State private var searchText = ""
    @AppStorage("immersionAutomatically") private var immersionAutomatically = false
    @Binding var focusMinutes: Int
    @Binding var breakMinutes: Int
    @Binding var appearanceMode: Int
    @Binding var calendarEnabled: Bool
    @Binding var calendarBreaksEnabled: Bool
    @Binding var selectedCalendarIdentifier: String
    let calendarManager: CalendarManager
    @Binding var notificationsEnabled: Bool
    let notificationManager: NotificationManager
    var canRestoreData: () -> Bool = { true }

    @AppStorage("liveActivitiesEnabled") private var liveActivitiesEnabled = true
    @AppStorage("surfaceTaskTitleEnabled") private var surfaceTaskTitleEnabled = false
    @AppStorage("cyclesEnabled") private var cyclesEnabled = false
    @AppStorage("sessionsBeforeLongBreak") private var sessionsBeforeLongBreak = 4
    @AppStorage("longBreakMinutes") private var longBreakMinutes = 15
    @AppStorage("autoStartBreak") private var autoStartBreak = false
    @AppStorage("autoStartFocus") private var autoStartFocus = false
    @AppStorage("focusDurationPresets.v1") private var durationPresets = DurationPresets.defaultValue
    @AppStorage("hapticFeedbackEnabled") private var hapticFeedbackEnabled = false
    @AppStorage("notificationTone.v1") private var notificationTone = "system"
    @State private var hapticPreview = 0
    @State private var presetDraft = ""
    @Environment(\.openURL) private var openURL
    @AppStorage("notificationSoundEnabled") private var notificationSoundEnabled = true
    @AppStorage("dailyFocusGoalMinutes") private var dailyGoalMinutes = 0

    @AppStorage("showFocusTips") private var showFocusTips = true
    @AppStorage("showDurationPresets") private var showDurationPresets = true
    @AppStorage("historyDisplayLimit") private var historyDisplayLimit = 30
    @AppStorage("historyDefaultPeriod") private var historyDefaultPeriod = "Tout"

    private var filteredCategories: [SettingsCategory] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return SettingsCategory.allCases.filter {
            query.isEmpty || ($0.title + " " + $0.keywords).localizedStandardContains(query)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                if searchText.isEmpty {
                    Section {
                        HStack(alignment: .center, spacing: 16) {
                            Image(systemName: "slider.horizontal.3")
                                .font(.title2.weight(.medium))
                                .foregroundStyle(Color.accentColor)
                                .frame(width: 56, height: 56)
                                .background(Color.accentColor.opacity(0.1), in: RoundedRectangle(cornerRadius: 18))
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 5) {
                                Text("À ton rythme.")
                                    .font(.title2.weight(.semibold))
                                    .accessibilityAddTraits(.isHeader)
                                Text("Personnalise tes sessions et ton espace de concentration.")
                                    .font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 12)
                    }
                    Section("Minuteur") {
                        Stepper("Concentration : \(focusMinutes) min", value: $focusMinutes, in: 1...180)
                        Stepper("Pause : \(breakMinutes) min", value: $breakMinutes, in: 1...30)
                    }
                }
                ForEach([String(localized: "Personnalisation"), String(localized: "Intégrations"), String(localized: "Informations")], id: \.self) { group in
                    let categories = filteredCategories.filter { $0.group == group }
                    if !categories.isEmpty {
                        Section(group) {
                            ForEach(categories) { category in
                                NavigationLink {
                                    destination(for: category)
                                } label: {
                                    settingsLabel(category.title, subtitle: subtitle(for: category), symbol: category.symbol, tint: category.tint)
                                }
                            }
                        }
                    }
                }
                if filteredCategories.isEmpty {
                    ContentUnavailableView {
                        Label("Aucun réglage trouvé", systemImage: "magnifyingglass")
                    } description: {
                        Text("Essaie « minuteur », « alerte » ou « données ».")
                    } actions: {
                        Button("Effacer la recherche") { searchText = "" }
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Réglages")
            .searchable(text: $searchText, prompt: "Rechercher un réglage")
        }
    }

    @ViewBuilder private func destination(for category: SettingsCategory) -> some View {
        switch category {
        case .timer: timerSettings
        case .profiles: FocusProfilesSettings()
        case .appearance: appearanceSettings
        case .history: historySettings
        case .notifications: notificationSettings
        case .calendar: calendarSettings
        case .surfaces: surfaceSettings
        case .information: informationSettings
        case .help: helpSettings
        case .data: dataSettings
        }
    }

    private func subtitle(for category: SettingsCategory) -> String {
        switch category {
        case .timer: String(localized: "\(focusMinutes) min de concentration · \(breakMinutes) min de pause")
        case .profiles: String(localized: "Lecture, travail profond et tes propres durées")
        case .appearance: appearanceMode == 1 ? String(localized: "Clair") : appearanceMode == 2 ? String(localized: "Sombre") : String(localized: "Suit l’apparence du système")
        case .history: dailyGoalMinutes > 0 ? String(localized: "Objectif quotidien : \(dailyGoalMinutes) min") : String(localized: "Objectif quotidien désactivé")
        case .notifications: notificationsEnabled ? String(localized: "Alertes activées") : String(localized: "Alertes désactivées")
        case .calendar: calendarEnabled ? String(localized: "Ajout des sessions activé") : String(localized: "Ajout des sessions désactivé")
        case .surfaces: String(localized: "Accède rapidement à ton minuteur")
        case .information: String(localized: "Stockage et version")
        case .help: String(localized: "Démarrer, reprendre et comprendre les autorisations")
        case .data: String(localized: "Consulter et exporter les sessions locales")
        }
    }

    private func settingsLabel(_ title: String, subtitle: String, symbol: String, tint: Color) -> some View {
        HStack(alignment: .center, spacing: 14) {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 40, height: 40)
                .background(tint.opacity(0.1), in: RoundedRectangle(cornerRadius: 13))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.body.weight(.medium))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 8)
        }
    }

    private var timerSettings: some View {
        Form {
Section("Minuteur") {
                    Stepper("Concentration : \(focusMinutes) min", value: $focusMinutes, in: 1...180)
                    Stepper("Pause : \(breakMinutes) min", value: $breakMinutes, in: 1...30)
                    Text("Après 1 h 30 de concentration cumulée, une pause de 10 ou 15 minutes sera suggérée.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Section("Cycles") {
                    Toggle("Cycles personnalisés", isOn: $cyclesEnabled)
                    if cyclesEnabled {
                        Stepper("Pause longue toutes les \(sessionsBeforeLongBreak) sessions", value: $sessionsBeforeLongBreak, in: 1...12)
                        Stepper("Pause longue : \(longBreakMinutes) min", value: $longBreakMinutes, in: 1...60)
                        Toggle("Démarrer la pause automatiquement", isOn: $autoStartBreak)
                        Toggle("Démarrer la concentration suivante automatiquement", isOn: $autoStartFocus)
                    }
                    Text("Les nouveaux réglages prennent effet à la prochaine concentration. La pause courte utilise la durée de pause du minuteur. Abandonner remet le cycle à zéro. Sans cycle personnalisé, la suggestion après 90 minutes reste active.")
                        .font(.caption).foregroundStyle(.secondary)
                    if cyclesEnabled && (autoStartBreak || autoStartFocus) {
                        Text("L’intervalle suivant démarre lorsque l’app traite la fin. Après une suspension, il démarre au retour dans l’app, sans rattraper les intervalles manqués.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            Section("Prochaine séquence") {
                Text("\(focusMinutes) min de concentration → \(breakMinutes) min de pause")
                if cyclesEnabled {
                    Text("Pause longue de \(longBreakMinutes) min toutes les \(sessionsBeforeLongBreak) concentrations enregistrées.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Text("Une fin doit être enregistrée avant tout enchaînement. Les choix automatiques sont indépendants.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section("Durées rapides") {
                TextField("Minutes séparées par des virgules", text: $presetDraft)
                Button("Enregistrer les durées rapides") {
                    if let values = DurationPresets.parse(presetDraft) {
                        durationPresets = values.map(String.init).joined(separator: ",")
                    }
                }
                .disabled(DurationPresets.parse(presetDraft) == nil || presetDraft == durationPresets)
                Text("De 1 à 8 durées distinctes, entre 1 et 180 minutes. Exemple : 25,45,60,90. L’ordre saisi est conservé.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Minuteur et cycles")
        .onAppear { presetDraft = durationPresets }
    }

    private var appearanceSettings: some View {
        Form {
Section("Apparence") {
                    Picker("Thème", selection: $appearanceMode) {
                        Text("Automatique").tag(0)
                        Text("Clair").tag(1)
                        Text("Sombre").tag(2)
                    }
                    .pickerStyle(.segmented)
                    Text("Automatique suit le réglage de ton appareil.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            Section("Écran de concentration") {
                Toggle("Immersion automatique pendant les sessions", isOn: $immersionAutomatically)
                Text("Masque les informations secondaires. Les commandes et le bouton pour quitter l’immersion restent accessibles.").font(.caption).foregroundStyle(.secondary)
                Toggle("Durées rapides", isOn: $showDurationPresets)
                Toggle("Conseils de concentration", isOn: $showFocusTips)
                Text("Masque ces éléments pour garder uniquement le minuteur, ta tâche et les commandes.")
                    .font(.caption).foregroundStyle(.secondary)
            }

        }
        .formStyle(.grouped)
        .navigationTitle("Apparence et affichage")
    }

    private var notificationSettings: some View {
        Form {
Section("Notifications") {
                    NotificationPermissionStatus(refreshID: notificationManager.authorizationRevision)
                    Toggle("Alertes de fin de minuteur", isOn: $notificationsEnabled)
                    Picker("Son de l’alerte", selection: $notificationSoundEnabled) {
                        Text("Son système").tag(true)
                        Text("Silencieux").tag(false)
                    }
                    if notificationSoundEnabled {
                        Picker("Timbre", selection: $notificationTone) {
                            ForEach(NotificationTone.allCases) { Text($0.title).tag($0.rawValue) }
                        }
                    }
                    Button("Essayer l’alerte") {
                        Task { await notificationManager.previewAlert(sound: notificationSoundEnabled) }
                    }
                    .disabled(!notificationsEnabled)
                    .accessibilityAddTraits(.startsMediaSession)
                    Text("Les deux sons Aevora sont disponibles localement. L’essai utilise le timbre choisi dans une alerte distincte, sans changer le minuteur.")
                        .font(.caption).foregroundStyle(.secondary)
                    #if os(iOS)
                    let supportsHaptics = CHHapticEngine.capabilitiesForHardware().supportsHaptics
                    Toggle("Retour tactile après enregistrement", isOn: $hapticFeedbackEnabled)
                        .disabled(!supportsHaptics)
                    Button("Essayer le retour tactile") { hapticPreview += 1 }
                        .disabled(!hapticFeedbackEnabled || !supportsHaptics)
                        .sensoryFeedback(.success, trigger: hapticPreview)
                    Text(supportsHaptics ? "Sur les iPhone compatibles, lorsque l’app est au premier plan." : "Le matériel actuel ne propose pas de retour tactile compatible.")
                        .font(.caption).foregroundStyle(.secondary)
                    #endif
                    systemSettingsButton
                    Text("Les alertes apparaissent aussi au premier plan. Le son suit les réglages du système et le mode silencieux.")
                        .font(.caption).foregroundStyle(.secondary)
                    if let errorMessage = notificationManager.errorMessage {
                        Text(errorMessage).font(.caption).foregroundStyle(.red)
                    }
                }
        }
        .formStyle(.grouped)
        .navigationTitle("Notifications")
    }

    private var calendarSettings: some View {
        Form {
Section("Calendrier") {
                    LabeledContent("Accès système", value: calendarManager.accessDescription)
                    systemSettingsButton
                    Toggle("Ajouter les sessions au calendrier", isOn: $calendarEnabled)
                    Toggle("Proposer l’ajout des pauses", isOn: $calendarBreaksEnabled)
                        .disabled(!calendarEnabled)

                    if calendarManager.hasFullAccess {
                        if calendarManager.calendars.isEmpty {
                            Text("Aucun calendrier modifiable n’a été trouvé.")
                                .foregroundStyle(.secondary)
                        } else {
                            Picker("Calendrier", selection: $selectedCalendarIdentifier) {
                                ForEach(calendarManager.calendars) { calendar in
                                    Text(calendar.source.isEmpty ? calendar.title : "\(calendar.title) · \(calendar.source)")
                                        .tag(calendar.id)
                                }
                            }
                            Button("Actualiser la liste") {
                                calendarManager.refreshCalendars()
                            }
                        }
                    } else {
                        Button {
                            Task {
                                await calendarManager.requestAccessAndLoadCalendars()
                                if selectedCalendarIdentifier.isEmpty,
                                   let defaultCalendar = calendarManager.store.defaultCalendarForNewEvents {
                                    selectedCalendarIdentifier = defaultCalendar.calendarIdentifier
                                }
                            }
                        } label: {
                            Label("Choisir un calendrier", systemImage: "calendar")
                        }
                        Text("Autorise l’accès pour afficher tes calendriers et choisir où enregistrer tes sessions.")
                            .font(.caption).foregroundStyle(.secondary)
                    }

                    if let errorMessage = calendarManager.errorMessage {
                        Text(errorMessage).font(.caption).foregroundStyle(.red)
                    }
                }
        }
        .formStyle(.grouped)
        .navigationTitle("Calendrier")
    }

    private var historySettings: some View {
        Form {
Section("Historique et progression") {
                    Toggle("Objectif quotidien", isOn: Binding(
                        get: { dailyGoalMinutes > 0 },
                        set: { dailyGoalMinutes = $0 ? 90 : 0 }
                    ))
                    if dailyGoalMinutes > 0 {
                        Stepper("Objectif : \(dailyGoalMinutes) min", value: $dailyGoalMinutes, in: 15...720, step: 15)
                    }
                    Text("L’objectif indique ta progression sans modifier les sessions enregistrées. Recherche, filtres et export CSV sont disponibles dans Historique.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            Section("Affichage") {
                Picker("Sessions affichées", selection: $historyDisplayLimit) {
                    ForEach([10, 30, 50, 100], id: \.self) { Text("\($0)").tag($0) }
                }
                Picker("Période à l’ouverture", selection: $historyDefaultPeriod) {
                    ForEach(HistoryPeriod.allCases) { Text($0.title).tag($0.rawValue) }
                }
                Text("Les totaux et l’export incluent toujours tous les résultats de la période choisie.")
                    .font(.caption).foregroundStyle(.secondary)
            }

        }
        .formStyle(.grouped)
        .navigationTitle("Historique et objectifs")
    }

    private var surfaceSettings: some View {
        Form {
Section("Widgets et activités en direct") {
                    #if os(iOS)
                    Toggle("Activité en direct", isOn: $liveActivitiesEnabled)
                    Text("Retrouve ton minuteur sur l’écran verrouillé et dans la Dynamic Island des iPhone compatibles.")
                        .font(.caption).foregroundStyle(.secondary)
                    if let error = TimerSurfaces.shared.errorMessage {
                        Text(error).font(.caption).foregroundStyle(.red)
                    }
                    #endif
                    Toggle("Afficher le titre de la tâche", isOn: $surfaceTaskTitleEnabled)
                    Text("Le titre est masqué par défaut sur les widgets et l’écran verrouillé.")
                        .font(.caption).foregroundStyle(.secondary)
                    Text(TimerSurfaceSnapshot.sharedStorageAvailable
                         ? "Ajoute le widget Concentration depuis la galerie. Modifie-le pour choisir un profil ou une durée et autoriser le titre. Ses commandes ouvrent Aevora."
                         : "Sur cette installation, le widget sert de raccourci pour ouvrir Aevora. Le suivi partagé du minuteur est indisponible.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Section("Siri et Raccourcis") {
                    Label("Démarrer, suspendre et reprendre", systemImage: "square.stack.3d.up")
                    Text("Retrouve ces actions dans Raccourcis, avec le choix d’un profil, d’une tâche ou d’un projet. Elles ouvrent Aevora et contrôlent la même session que l’app.")
                        .font(.caption).foregroundStyle(.secondary)
                }
        }
        .formStyle(.grouped)
        .navigationTitle("Widgets et Raccourcis")
    }

    private var systemSettingsButton: some View {
        Button("Ouvrir les réglages système") {
            #if os(iOS)
            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            #elseif os(macOS)
            NSWorkspace.shared.open(URL(filePath: "/System/Applications/System Settings.app"))
            #endif
        }
        .font(.subheadline)
    }

    private var dataSettings: some View {
        Form {
            Section("Historique local") {
                NavigationLink("Consulter, corriger et exporter") { HistoryScreen() }
                Text("Touche une session pour corriger son titre. Les durées mesurées restent conservées ; les statistiques et le CSV utilisent le titre corrigé.")
                    .font(.footnote).foregroundStyle(.secondary)
                Text("L’export suit les filtres de l’historique et inclut tous leurs résultats, au-delà de la limite d’affichage. Il contient les titres des tâches.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section("iCloud") {
                NavigationLink("Synchronisation facultative") { CloudSyncScreen() }
            }
            Section("Sauvegarde et restauration") {
                NavigationLink("Sauvegarder, restaurer et récupérer") { BackupScreen(canRestoreData: canRestoreData) }
                Text("Le CSV reste un relevé de consultation. La sauvegarde JSON permet une restauration par fusion avec prévisualisation et gestion des conflits.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Données et export")
    }

    private var helpSettings: some View {
        Form {
            Section("1. Préparer") {
                Text("Choisis une durée ou applique un profil, nomme ta tâche puis touche Démarrer. Tu peux aussi préparer une tâche depuis la file, avec un projet et une estimation. Un profil préféré reste un choix explicite.")
            }
            Section("2. Se concentrer") {
                Text("Suspendre fige le temps. Reprendre conserve la même session. +5 min ajoute du temps restant, jusqu’à 180 minutes, sans compter les suspensions.")
            }
            Section("3. Terminer") {
                Text("Terminer et conserver enregistre les minutes réellement concentrées, arrondies à la minute supérieure. Abandonner ne crée aucune entrée et remet le cycle à zéro.")
            }
            Section("Pause et bilan") {
                Text("Après l’enregistrement, commence la pause, prépare la même tâche ou choisis la suivante dans ta file. Termine les tâches manuellement quand leur travail est achevé. Plus tard reporte la recommandation de 15 minutes sans effacer ta progression.")
            }
            Section("Autorisations système") {
                Text("Calendrier et notifications sont facultatifs. En cas de refus, ouvre les réglages système puis reviens dans l’app. Sur Mac : Confidentialité et sécurité → Calendriers, ou Notifications → Aevora.")
                systemSettingsButton
                Text("Sans App Group signé, le widget ouvre l’app mais ne partage pas le minuteur. iCloud reste facultatif et se configure séparément.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Bien démarrer")
    }

    private var informationSettings: some View {
        Form {
Section("À propos") {
                    LabeledContent("Version", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—")
                    Text("Les tâches et l’historique sont enregistrés localement. Les sessions ajoutées à Calendrier suivent les règles de synchronisation du calendrier choisi. L’export CSV contient les titres de tes tâches.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Section("Confort et accessibilité") {
                    Text("L’app suit la taille du texte et les préférences d’accessibilité du système. Sur Mac : ⌘ Retour pour démarrer ou suspendre, ⌘ R pour terminer ou abandonner.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Section("Synchronisation") {
                    Label("iCloud", systemImage: "icloud")
                    NavigationLink("Configurer la synchronisation iCloud") { CloudSyncScreen() }
                Text("Facultatif, après configuration de la signature et du conteneur. Le minuteur actif reste local.")
                    .font(.caption).foregroundStyle(.secondary)
                }
        }
        .formStyle(.grouped)
        .navigationTitle("À propos")
    }
}

#Preview {
    SettingsScreen(focusMinutes: .constant(25), breakMinutes: .constant(5),
                   appearanceMode: .constant(0), calendarEnabled: .constant(false),
                   calendarBreaksEnabled: .constant(true), selectedCalendarIdentifier: .constant(""),
                   calendarManager: CalendarManager(), notificationsEnabled: .constant(false),
                   notificationManager: NotificationManager())
        .frame(width: 600, height: 760)
        .tint(.blue)
}

private struct NotificationPermissionStatus: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var status: LocalizedStringKey = "Vérification…"
    let refreshID: Int

    var body: some View {
        LabeledContent("Autorisation système") {
            Button(status) { Task { await refresh() } }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .accessibilityHint("Actualiser l’état de l’autorisation")
        }
        .task(id: refreshID) { await refresh() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await refresh() } }
        }
    }

    private func refresh() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        switch settings.authorizationStatus {
        case .authorized: status = "Autorisée"
        case .provisional, .ephemeral: status = "Autorisée provisoirement"
        case .denied: status = "Refusée dans les réglages système"
        case .notDetermined: status = "À demander"
        @unknown default: status = "Indisponible"
        }
    }
}

private enum SettingsCategory: String, CaseIterable, Identifiable {
    case timer, profiles, appearance, history, notifications, calendar, surfaces, information, data, help
    var id: Self { self }
    var group: String {
        switch self {
        case .timer, .profiles, .appearance, .history: String(localized: "Personnalisation")
        case .notifications, .calendar, .surfaces: String(localized: "Intégrations")
        case .information, .data, .help: String(localized: "Informations")
        }
    }
    var title: String {
        switch self {
        case .timer: String(localized: "Minuteur et cycles")
        case .profiles: String(localized: "Profils de session")
        case .appearance: String(localized: "Apparence et affichage")
        case .history: String(localized: "Historique et objectifs")
        case .notifications: String(localized: "Notifications")
        case .calendar: String(localized: "Calendrier")
        case .surfaces: String(localized: "Widgets et Raccourcis")
        case .information: String(localized: "À propos et confidentialité")
        case .data: String(localized: "Données et export")
        case .help: String(localized: "Bien démarrer")
        }
    }
    var tint: Color {
        switch self {
        case .timer, .profiles, .surfaces: .blue
        case .appearance, .history: .indigo
        case .notifications, .calendar: .secondary
        case .information, .data, .help: .secondary
        }
    }

    var symbol: String {
        switch self {
        case .timer: "timer"
        case .profiles: "slider.horizontal.3"
        case .appearance: "circle.lefthalf.filled"
        case .history: "chart.bar"
        case .notifications: "bell"
        case .calendar: "calendar"
        case .surfaces: "square.grid.2x2"
        case .information: "info.circle"
        case .data: "externaldrive"
        case .help: "questionmark.circle"
        }
    }
    var keywords: String {
        switch self {
        case .timer: String(localized: "durée concentration pause longue courte automatique enchaîner")
        case .profiles: String(localized: "lecture travail profond révision ajouter modifier supprimer")
        case .appearance: String(localized: "thème clair sombre système immersion conseils durées rapides texte")
        case .history: String(localized: "objectif quotidien sessions affichées période progression export")
        case .notifications: String(localized: "alerte fin son autorisation carillon cloche tactile haptique")
        case .calendar: String(localized: "accès événements calendrier pauses")
        case .surfaces: String(localized: "Siri activité direct Dynamic Island titre tâche confidentialité")
        case .information: String(localized: "version données stockage iCloud synchronisation accessibilité clavier")
        case .data: String(localized: "export CSV JSON données sauvegarde restauration historique fusion corbeille suppression récupération")
        case .help: String(localized: "aide démarrer minuteur pause abandon autorisation diagnostic")
        }
    }
}
