import SwiftUI
import SwiftData
#if os(iOS)
import ActivityKit
import UIKit
import CoreHaptics
#elseif os(macOS)
import AppKit
import ServiceManagement
#endif
import EventKit
import UserNotifications

struct SettingsScreen: View {
    @State private var searchText = ""
    @State private var selectedCategory: SettingsCategory? = .timer
    #if os(macOS)
    @AppStorage("menuBarTimerEnabled.v1") private var menuBarTimerEnabled = true
    @AppStorage("miniTimerFloating.v1") private var miniTimerFloating = false
    #endif
    @AppStorage("immersionAutomatically") private var immersionAutomatically = false
    @Binding var focusMinutes: Int
    @Binding var breakMinutes: Int
    @Binding var appearanceMode: Int
    @Binding var calendarEnabled: Bool
    @Binding var calendarBreaksEnabled: Bool
    @Binding var calendarIncludeSessionNotes: Bool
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
    @AppStorage("interactionHapticsEnabled.v1") private var interactionHapticsEnabled = true
    @AppStorage("notificationTone.v1") private var notificationTone = "system"
    @State private var hapticPreview = 0
    @State private var presetDraft = ""
    #if os(iOS)
    @State private var usesPadSplit = false
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.locale) private var locale
    @Environment(\.openURL) private var openURL
    @Environment(\.modelContext) private var modelContext
    @AppStorage("notificationSoundEnabled") private var notificationSoundEnabled = true
    @AppStorage("dailyFocusGoalMinutes") private var dailyGoalMinutes = 0
    @AppStorage("weeklyFocusGoalMinutes") private var weeklyGoalMinutes = 0
    @AppStorage("restWeekdays.v1") private var restWeekdaysRaw = ""
    @AppStorage("spotlightIndexingEnabled") private var spotlightIndexingEnabled = false
    @AppStorage("focusProfiles.v1") private var storedProfiles = Data()

    @AppStorage("showFocusTips") private var showFocusTips = true
    @AppStorage("onboardingGuideDismissed.v1") private var onboardingGuideDismissed = false
    @State private var showOnboardingGuide = false
    @State private var showsWelcome = false
    @AppStorage("showDurationPresets") private var showDurationPresets = true
    @AppStorage("historyDisplayLimit") private var historyDisplayLimit = 30
    @AppStorage("historyDefaultPeriod") private var historyDefaultPeriod = "Tout"

    private var cloudSync: CloudSyncService { .shared }
    private var spotlightDiagnostics: SpotlightIndexDiagnostics { SpotlightIndexer.diagnostics }
    private var localizedBundle: Bundle { .aevoraLocalized(for: locale) }

    private func localized(_ key: String.LocalizationValue) -> String {
        String(localized: key, bundle: localizedBundle, locale: locale)
    }

    private var filteredCategories: [SettingsCategory] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return SettingsCategory.allCases.filter {
            #if os(macOS)
            let isAvailableOnPlatform = true
            #else
            let isAvailableOnPlatform = $0 != .general
            #endif
            return isAvailableOnPlatform && (query.isEmpty || ($0.localizedTitle(bundle: localizedBundle, locale: locale) + " " + $0.localizedKeywords(bundle: localizedBundle, locale: locale)).localizedStandardContains(query))
        }
    }

    private var currentLanguageName: String {
        if let code = locale.language.languageCode?.identifier,
           let localized = locale.localizedString(forLanguageCode: code) {
            return localized.localizedCapitalized
        }
        return locale.identifier
    }

    var body: some View {
        Group {
            #if os(macOS)
            NavigationSplitView {
                List(selection: $selectedCategory) {
                    ForEach(SettingsGroup.allCases) { group in
                        let categories = filteredCategories.filter { $0.group == group }
                        if !categories.isEmpty {
                            Section(group.titleKey) {
                                ForEach(categories) { category in
                                    settingsLabel(category.titleKey, subtitle: subtitle(for: category),
                                        symbol: category.symbol, tint: tint(for: category),
                                        highlightSubtitle: category == .icloud && cloudSync.syncState.hasAttention,
                                        isSelected: selectedCategory == category)
                                        .tag(category)
                                        .accessibilityIdentifier("settings.category.\(category.rawValue)")
                                }
                            }
                        }
                    }
                }
                .listStyle(.sidebar)
                .navigationTitle("Réglages")
                .searchable(text: $searchText, prompt: "Rechercher un réglage")
                .navigationSplitViewColumnWidth(min: 240, ideal: 280, max: 360)
            } detail: {
                if let activeCategory = selectedCategory ?? filteredCategories.first {
                    destination(for: activeCategory)
                        .navigationTitle(activeCategory.titleKey)
                        .formStyle(.grouped)
                        .background(palette.macWindowCanvas)
                } else {
                    ContentUnavailableView("Aucun réglage trouvé", systemImage: "magnifyingglass",
                        description: Text("Essayez un autre terme de recherche."))
                }
            }
            .onChange(of: filteredCategories.map(\.id)) { _, ids in
                if let selectedCategory, !ids.contains(selectedCategory) { self.selectedCategory = ids.first }
                else if selectedCategory == nil { selectedCategory = ids.first }
            }
            .frame(minWidth: 680, minHeight: 480)
            #else
            Group {
                if usesPadSplit && horizontalSizeClass == .regular && !dynamicTypeSize.isAccessibilitySize {
                    padSettings
                } else {
                    mobileSettings
                }
            }
            .onGeometryChange(for: Bool.self) { $0.size.width >= 760 } action: { usesPadSplit = $0 }
            #endif
        }
        .onChange(of: spotlightIndexingEnabled) { _, enabled in
            syncSpotlight(enabled: enabled)
        }
        .sheet(isPresented: $showsWelcome) { WelcomeExperience() }
        .sheet(isPresented: $showOnboardingGuide) {
            OnboardingGuideView(
                isDismissedOnHome: onboardingGuideDismissed,
                onDismissFromHome: { onboardingGuideDismissed = true }
            )
        }
    }

    private func syncSpotlight(enabled: Bool? = nil) {
        let targetEnabled = enabled ?? spotlightIndexingEnabled
        let context = modelContext
        let profiles = storedProfiles
        Task {
            await SpotlightIndexer.sync(
                enabled: targetEnabled,
                profilesData: profiles,
                modelContext: context
            )
        }
    }

    private var spotlightStatusColor: Color {
        switch spotlightDiagnostics.status {
        case .indexed(let count, _):
            return count > 0 ? palette.statusText(for: .recovery) : palette.textSecondary
        case .failed:
            return palette.statusText(for: .attention)
        case .idle, .disabled, .unavailable, .syncing:
            return palette.textSecondary
        }
    }

    #if os(iOS)
    private var padSettings: some View {
        NavigationSplitView {
            List(selection: $selectedCategory) {
                ForEach(SettingsGroup.allCases) { group in
                    let categories = filteredCategories.filter { $0.group == group }
                    if !categories.isEmpty {
                        Section(group.titleKey) {
                            ForEach(categories) { category in
                                settingsLabel(
                                    category.titleKey,
                                    subtitle: subtitle(for: category),
                                    symbol: category.symbol,
                                    tint: tint(for: category),
                                    highlightSubtitle: category == .icloud && cloudSync.syncState.hasAttention
                                )
                                .tag(category)
                            }
                        }
                    }
                }
                if filteredCategories.isEmpty {
                    ContentUnavailableView {
                        Label("Aucun réglage trouvé", systemImage: "magnifyingglass")
                    } description: {
                        Text("Essaie « minuteur », « iCloud » ou « alerte ».")
                    } actions: {
                        Button("Effacer la recherche") { searchText = "" }
                    }
                }
            }
            .listStyle(.sidebar)
            .navigationTitle("Réglages")
            .searchable(text: $searchText, prompt: "Rechercher un réglage")
            .navigationSplitViewColumnWidth(min: 280, ideal: 320, max: 370)
        } detail: {
            if let activeCategory = selectedCategory ?? filteredCategories.first {
                destination(for: activeCategory)
                    .navigationTitle(activeCategory.titleKey)
                    .navigationBarTitleDisplayMode(.inline)
                    .formStyle(.grouped)
            } else {
                ContentUnavailableView("Aucun réglage trouvé", systemImage: "magnifyingglass",
                    description: Text("Essayez un autre terme de recherche."))
            }
        }
        .navigationSplitViewStyle(.balanced)
        .onChange(of: filteredCategories.map(\.id)) { _, ids in
            if let selectedCategory, !ids.contains(selectedCategory) {
                self.selectedCategory = ids.first
            } else if selectedCategory == nil, let first = ids.first {
                self.selectedCategory = first
            }
        }
    }
    #endif

    private var mobileSettings: some View {
        NavigationStack {
            Form {
                if searchText.isEmpty {
                    Section {
                        let heroLayout = dynamicTypeSize.isAccessibilitySize
                            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
                            : AnyLayout(HStackLayout(alignment: .center, spacing: 16))
                        heroLayout {
                            Image(systemName: "slider.horizontal.3")
                                .font(.title2.weight(.medium))
                                .foregroundStyle(palette.identityAccent)
                                .frame(width: dynamicTypeSize.isAccessibilitySize ? 44 : 56,
                                       height: dynamicTypeSize.isAccessibilitySize ? 44 : 56)
                                .background(palette.badgeFill(for: .focus), in: RoundedRectangle(cornerRadius: dynamicTypeSize.isAccessibilitySize ? 14 : 18))
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 5) {
                                Text("À ton rythme.")
                                    .font(.title2.weight(.semibold))
                                    .fixedSize(horizontal: false, vertical: true)
                                    .accessibilityAddTraits(.isHeader)
                                Text("Personnalise tes sessions et ton espace de concentration.")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .padding(.vertical, 10)
                    }
                    Section("Minuteur") {
                        Stepper("Concentration : \(focusMinutes) min", value: $focusMinutes, in: 1...180)
                        Stepper("Pause : \(breakMinutes) min", value: $breakMinutes, in: 1...30)
                    }
                }
                ForEach(SettingsGroup.allCases) { group in
                    let categories = filteredCategories.filter { $0.group == group }
                    if !categories.isEmpty {
                        Section(group.titleKey) {
                            ForEach(categories) { category in
                                NavigationLink {
                                    destination(for: category)
                                } label: {
                                    settingsLabel(
                                        category.titleKey,
                                        subtitle: subtitle(for: category),
                                        symbol: category.symbol,
                                        tint: tint(for: category),
                                        highlightSubtitle: category == .icloud && cloudSync.syncState.hasAttention
                                    )
                                }
                            }
                        }
                    }
                }
                if filteredCategories.isEmpty {
                    ContentUnavailableView {
                        Label("Aucun réglage trouvé", systemImage: "magnifyingglass")
                    } description: {
                        Text("Essaie « minuteur », « iCloud » ou « alerte ».")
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
        case .general: generalSettings
        case .timer: timerSettings
        case .profiles: FocusProfilesSettings()
        case .appearance: appearanceSettings
        case .history: historySettings
        case .notifications: notificationSettings
        case .calendar: calendarSettings
        case .surfaces: surfaceSettings
        case .icloud: CloudSyncScreen()
        case .information: informationSettings
        case .help: helpSettings
        case .data: dataSettings
        }
    }

    private func tint(for category: SettingsCategory) -> Color {
        if category == .icloud {
            if cloudSync.syncState.hasAttention { return palette.statusText(for: .attention) }
            return cloudSync.isEnabled ? palette.identityAccent : palette.textSecondary
        }
        return category.semanticTint(palette: palette)
    }

    private func subtitle(for category: SettingsCategory) -> String {
        switch category {
        case .general: localized("Ouvrir à la connexion")
        case .timer: localized("\(focusMinutes) min de concentration · \(breakMinutes) min de pause")
        case .profiles: localized("Lecture, travail profond et tes propres durées")
        case .appearance: appearanceMode == 1 ? localized("Clair") : appearanceMode == 2 ? localized("Sombre") : localized("Suit l’apparence du système")
        case .history:
            if dailyGoalMinutes > 0 && weeklyGoalMinutes > 0 {
                localized("\(dailyGoalMinutes) min/jour · \(weeklyGoalMinutes) min/sem.")
            } else if dailyGoalMinutes > 0 {
                localized("Objectif quotidien : \(dailyGoalMinutes) min")
            } else if weeklyGoalMinutes > 0 {
                localized("Objectif hebdomadaire : \(weeklyGoalMinutes) min")
            } else {
                localized("Objectif quotidien désactivé")
            }
        case .notifications: notificationsEnabled ? localized("Alertes activées") : localized("Alertes désactivées")
        case .calendar: calendarEnabled ? localized("Ajout des sessions activé") : localized("Ajout des sessions désactivé")
        case .surfaces:
            #if os(macOS)
            localized("Widgets et Raccourcis")
            #else
            localized("Dynamic Island, widgets et Raccourcis")
            #endif
        case .icloud: cloudSync.syncState.shortStatus(locale: locale)
        case .information: localized("Stockage et version")
        case .help: localized("Démarrer, reprendre et comprendre les autorisations")
        case .data: localized("Consulter et exporter les sessions locales")
        }
    }

    private func settingsLabel(
        _ title: LocalizedStringKey,
        subtitle: String,
        symbol: String,
        tint: Color,
        highlightSubtitle: Bool = false,
        isSelected: Bool = false
    ) -> some View {
        #if os(macOS)
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: symbol)
                .font(.body.weight(.regular))
                .foregroundStyle(tint)
                .frame(width: 20, height: 20)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.body.weight(.medium))
                    .foregroundStyle(isSelected ? Color(nsColor: .selectedMenuItemTextColor) : palette.textPrimary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(isSelected ? Color(nsColor: .selectedMenuItemTextColor).opacity(0.78) : (highlightSubtitle ? palette.statusText(for: .attention) : palette.textSecondary))
            }
            .lineLimit(nil)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .layoutPriority(1)
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
        #else
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 14))
        return layout {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: dynamicTypeSize.isAccessibilitySize ? 32 : 40,
                       height: dynamicTypeSize.isAccessibilitySize ? 32 : 40)
                .background(tint.opacity(0.1), in: RoundedRectangle(cornerRadius: dynamicTypeSize.isAccessibilitySize ? 10 : 13))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.body.weight(.medium))
                    .fixedSize(horizontal: false, vertical: true)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(highlightSubtitle ? palette.statusText(for: .attention) : palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, dynamicTypeSize.isAccessibilitySize ? 2 : 8)
        }
        .padding(.vertical, dynamicTypeSize.isAccessibilitySize ? 6 : 0)
        #endif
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
                    #if os(iOS)
                    .keyboardType(.numbersAndPunctuation)
                    #endif
                Button("Enregistrer les durées rapides") {
                    if let values = DurationPresets.parse(presetDraft) {
                        let normalized = values.map(String.init).joined(separator: ",")
                        durationPresets = normalized
                        presetDraft = normalized
                    }
                }
                .disabled(DurationPresets.parse(presetDraft) == nil || presetDraft == durationPresets)

                if !presetDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    && DurationPresets.parse(presetDraft) == nil {
                    Text("Format invalide : saisis de 1 à 8 durées uniques entre 1 et 180 min, séparées par des virgules.")
                        .font(.caption)
                        .foregroundStyle(palette.statusText(for: .destructive))
                }

                if durationPresets != DurationPresets.defaultValue || presetDraft != durationPresets {
                    Button("Réinitialiser les durées par défaut") {
                        durationPresets = DurationPresets.defaultValue
                        presetDraft = DurationPresets.defaultValue
                    }
                    .font(.subheadline)
                }

                Text("De 1 à 8 durées distinctes, entre 1 et 180 minutes. Exemple : 20,30,60,90. L’ordre saisi est conservé.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Minuteur et cycles")
        .onAppear { presetDraft = durationPresets }
    }

    private var generalSettings: some View {
        #if os(macOS)
        Form {
            Section("Général") {
                LoginItemSettingsControl()
            }
        }
        #else
        EmptyView()
        #endif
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
                Text("Masque les informations secondaires. Les commandes et le bouton pour quitter l’immersion restent accessibles.")
                    .font(.caption).foregroundStyle(.secondary)
                Toggle("Durées rapides", isOn: $showDurationPresets)
                Toggle("Conseils de concentration", isOn: $showFocusTips)
                Text("Masque ces éléments pour garder uniquement le minuteur, ta tâche et les commandes.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            #if os(macOS)
            Section("Mini-minuteur") {
                Toggle("Afficher dans la barre des menus", isOn: $menuBarTimerEnabled)
                Toggle("Toujours au premier plan", isOn: $miniTimerFloating)
            }
            #endif
            Section("Langue") {
                LabeledContent("Langue active", value: currentLanguageName)
                systemSettingsButton
                Text("Choisis la langue préférée d’Aevora dans les réglages système.")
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
                .disabled(!notificationsEnabled)
                if notificationSoundEnabled {
                    Picker("Timbre", selection: $notificationTone) {
                        ForEach(NotificationTone.allCases) { Text($0.title).tag($0.rawValue) }
                    }
                    .disabled(!notificationsEnabled)
                }
                Button("Essayer l’alerte") {
                    Task { await notificationManager.previewAlert(sound: notificationSoundEnabled) }
                }
                .disabled(!notificationsEnabled)
                .accessibilityAddTraits(.startsMediaSession)
                Text("Les deux sons Aevora sont disponibles localement. L’essai utilise le timbre choisi dans une alerte distincte, sans changer le minuteur.")
                    .font(.caption).foregroundStyle(.secondary)
                systemSettingsButton
                Text("Les alertes apparaissent aussi au premier plan. Le son suit les réglages du système et le mode silencieux.")
                    .font(.caption).foregroundStyle(.secondary)
                if let errorMessage = notificationManager.errorMessage {
                    Text(errorMessage).font(.caption).foregroundStyle(palette.statusText(for: .destructive))
                }
            }
            #if os(iOS)
            Section("Retour tactile") {
                let supportsHaptics = CHHapticEngine.capabilitiesForHardware().supportsHaptics
                Toggle("Retour tactile des interactions", isOn: $interactionHapticsEnabled)
                    .disabled(!supportsHaptics)
                Toggle("Retour tactile après enregistrement", isOn: $hapticFeedbackEnabled)
                    .disabled(!supportsHaptics)
                Button("Essayer le retour tactile") { hapticPreview += 1 }
                    .disabled(!hapticFeedbackEnabled || !supportsHaptics)
                    .sensoryFeedback(.success, trigger: hapticPreview)
                Text(supportsHaptics
                     ? "Fonctionne au premier plan lorsque l’app enregistre une session, même sans notifications."
                     : "Le matériel actuel ne propose pas de retour tactile compatible.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            #endif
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
                Toggle("Inclure les notes personnelles", isOn: $calendarIncludeSessionNotes)
                    .disabled(!calendarEnabled)
                Text("Les notes ajoutées à un événement peuvent être visibles par les personnes ayant accès à ce calendrier partagé.")
                    .font(.caption).foregroundStyle(.secondary)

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
                               let defaultCalendarID = calendarManager.defaultCalendarIdentifier {
                                selectedCalendarIdentifier = defaultCalendarID
                            }
                        }
                    } label: {
                        Label("Choisir un calendrier", systemImage: "calendar")
                    }
                    Text("Autorise l’accès pour afficher tes calendriers et choisir où enregistrer tes sessions.")
                        .font(.caption).foregroundStyle(.secondary)
                }

                if let errorMessage = calendarManager.errorMessage {
                    Text(errorMessage).font(.caption).foregroundStyle(palette.statusText(for: .destructive))
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Calendrier")
    }

    private var orderedWeekdays: [(weekday: Int, title: String)] {
        var calendar = Calendar.current
        calendar.locale = locale
        let first = min(max(calendar.firstWeekday, 1), 7)
        let symbols = calendar.standaloneWeekdaySymbols
        return (0..<7).map { offset in
            let weekday = ((first - 1 + offset) % 7) + 1
            let title = symbols.indices.contains(weekday - 1) ? symbols[weekday - 1].localizedCapitalized : "\(weekday)"
            return (weekday, title)
        }
    }

    private func restWeekdayBinding(_ weekday: Int) -> Binding<Bool> {
        Binding(
            get: { RestWeekdays.parse(restWeekdaysRaw).contains(weekday) },
            set: { isRest in
                var current = RestWeekdays.parse(restWeekdaysRaw)
                if isRest { current.insert(weekday) } else { current.remove(weekday) }
                restWeekdaysRaw = RestWeekdays.encode(current)
            }
        )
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
                Toggle("Objectif hebdomadaire", isOn: Binding(
                    get: { weeklyGoalMinutes > 0 },
                    set: { weeklyGoalMinutes = $0 ? 300 : 0 }
                ))
                if weeklyGoalMinutes > 0 {
                    Stepper("Objectif hebdomadaire : \(weeklyGoalMinutes) min", value: $weeklyGoalMinutes, in: 30...3600, step: 30)
                }
                Text("L’objectif indique ta progression sans modifier les sessions enregistrées. Recherche, filtres, bilan et export CSV sont disponibles dans Historique.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("Jours de repos") {
                ForEach(orderedWeekdays, id: \.weekday) { day in
                    Toggle(day.title, isOn: restWeekdayBinding(day.weekday))
                }
                Text("Les jours de repos s’affichent dans l’historique sans série obligatoire ni pénalité.")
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
                LiveActivityPermissionStatus()
                Toggle("Activité en direct", isOn: $liveActivitiesEnabled)
                Text("Contrôle ta session en cours (suspendre, reprendre, +5 min) directement depuis la Dynamic Island et l’écran verrouillé, sans ouvrir Aevora.")
                    .font(.caption).foregroundStyle(.secondary)
                if !ActivityAuthorizationInfo().areActivitiesEnabled {
                    systemSettingsButton
                }
                if let error = TimerSurfaces.shared.errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(palette.statusText(for: .destructive))
                        .fixedSize(horizontal: false, vertical: true)
                }
                #endif
                Toggle("Afficher le titre de la tâche", isOn: $surfaceTaskTitleEnabled)
                Text("Le titre est masqué par défaut sur les widgets et l’écran verrouillé.")
                    .font(.caption).foregroundStyle(.secondary)
                Text("Si l’app est quittée de force, les activités en direct et widgets cessent de se mettre à jour jusqu’à la réouverture d’Aevora.")
                    .font(.caption).foregroundStyle(.secondary)
                #if os(iOS)
                Text(TimerSurfaceSnapshot.sharedStorageAvailable
                     ? "Ajoute le widget Concentration depuis la galerie ou le bouton dans le Centre de contrôle. Modifie le widget pour choisir un profil, une durée et autoriser le titre. Contrôle la session en cours depuis le widget ou l’écran verrouillé ; démarrer un nouvel intervalle ouvre Aevora."
                     : "Sur cette installation, le widget sert de raccourci pour ouvrir Aevora. Le suivi partagé du minuteur est indisponible.")
                    .font(.caption).foregroundStyle(.secondary)
                #else
                Text(TimerSurfaceSnapshot.sharedStorageAvailable
                     ? "Ajoute le widget Concentration depuis la galerie des widgets. Modifie-le pour choisir un profil ou une durée et autoriser le titre. Cliquer sur le widget ouvre Aevora."
                     : "Sur cette installation, le widget sert de raccourci pour ouvrir Aevora. Le suivi partagé du minuteur est indisponible.")
                    .font(.caption).foregroundStyle(.secondary)
                #endif
            }
            Section("Siri et Raccourcis") {
                Label("Démarrer, suspendre et reprendre", systemImage: "square.stack.3d.up")
                Text("Retrouve ces actions dans Raccourcis, avec le choix d’un profil, d’une tâche ou d’un projet. Elles ouvrent Aevora et contrôlent la même session que l’app.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("Spotlight") {
                Toggle("Indexer les profils et tâches dans Spotlight", isOn: $spotlightIndexingEnabled)
                LabeledContent("État") {
                    Text(spotlightDiagnostics.status.localizedShortStatus(bundle: localizedBundle, locale: locale))
                        .foregroundStyle(spotlightStatusColor)
                }
                if case .failed(_, let detail, _) = spotlightDiagnostics.status {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(palette.statusText(for: .destructive))
                        .fixedSize(horizontal: false, vertical: true)
                    Button("Réessayer") {
                        syncSpotlight()
                    }
                } else if spotlightIndexingEnabled && spotlightDiagnostics.status != .unavailable {
                    Button("Actualiser l’index") {
                        syncSpotlight()
                    }
                    .disabled(spotlightDiagnostics.status == .syncing)
                }
                Text("Facultatif. Seuls les profils et les tâches ouvertes sont indexés ; l’historique ne l’est jamais. Ouvrir un résultat prépare la session sans démarrer le minuteur.")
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
                NavigationLink("Consulter, corriger et exporter") { HistoryScreen(embedsInNavigationStack: false) }
                Text("Touche une session pour corriger son titre. Les durées mesurées restent conservées ; les statistiques et le CSV utilisent le titre corrigé.")
                    .font(.footnote).foregroundStyle(.secondary)
                Text("L’export suit les filtres de l’historique et inclut tous leurs résultats, au-delà de la limite d’affichage. Il contient les titres des tâches.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section("Sauvegarde et restauration") {
                NavigationLink("Sauvegarder, restaurer et récupérer") { BackupScreen(canRestoreData: canRestoreData) }
                Text("L’export CSV reste un relevé de consultation en lecture seule, sans corbeille ni préférences et sans réimport. La sauvegarde JSON enregistre l’archive complète et permet une restauration par fusion avec prévisualisation, gestion des conflits et annulation.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Données et export")
    }

    private var diagnosticSyncColor: Color {
        if cloudSync.syncState.hasAttention { return palette.statusText(for: .attention) }
        if case .synced = cloudSync.syncState { return palette.statusText(for: .recovery) }
        return palette.textSecondary
    }

    private var helpSettings: some View {
        Form {
            Section("Accueil guidé") {
                Button("Personnaliser mon accueil", systemImage: "person.crop.circle") {
                    UserDefaults.standard.set(0, forKey: "welcome31.step")
                    showsWelcome = true
                }
                Button("Ouvrir le guide d’accueil", systemImage: "sparkles") {
                    showOnboardingGuide = true
                }
                Text("Facultatif et rejouable à tout moment. Aucune autorisation n’est demandée au lancement.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section("Diagnostic local et capacités") {
                LabeledContent("Stockage local") {
                    Text(AppPersistence.shared.container != nil ? "Disponible hors ligne" : "Erreur de stockage")
                        .foregroundStyle(AppPersistence.shared.container != nil ? palette.statusText(for: .recovery) : palette.statusText(for: .attention))
                }
                LabeledContent("iCloud") {
                    Text(cloudSync.syncState.shortStatus(locale: locale))
                        .foregroundStyle(diagnosticSyncColor)
                }
                NotificationPermissionStatus(title: "Notifications", refreshID: notificationManager.authorizationRevision)
                LabeledContent("Calendrier", value: calendarManager.accessDescription)
                LabeledContent("Partage widgets") {
                    Text(TimerSurfaceSnapshot.sharedStorageAvailable ? "Disponible" : "App Group requis")
                        .foregroundStyle(TimerSurfaceSnapshot.sharedStorageAvailable ? palette.statusText(for: .recovery) : palette.textSecondary)
                }
                LabeledContent("Spotlight") {
                    Text(spotlightDiagnostics.status.localizedShortStatus(bundle: localizedBundle, locale: locale))
                        .foregroundStyle(spotlightStatusColor)
                }
                #if os(iOS)
                LiveActivityPermissionStatus(title: "Activités en direct")
                #endif
                Text("Tes sessions, tâches et projets restent enregistrés localement et accessibles hors ligne, même si iCloud est désactivé ou indisponible.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section("Autorisations système") {
                systemSettingsButton
                Text("Le guide explique les limites système, les sauvegardes et les commandes partagées. Aucune démonstration ne modifie votre session.")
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
        }
        .formStyle(.grouped)
        .navigationTitle("À propos")
    }
}

#Preview {
    SettingsScreen(focusMinutes: .constant(25), breakMinutes: .constant(5),
                   appearanceMode: .constant(0), calendarEnabled: .constant(false),
                   calendarBreaksEnabled: .constant(true), calendarIncludeSessionNotes: .constant(false),
                   selectedCalendarIdentifier: .constant(""),
                   calendarManager: CalendarManager(), notificationsEnabled: .constant(false),
                   notificationManager: NotificationManager())
        #if os(macOS)
        .frame(width: 820, height: 620)
        #else
        .frame(width: 600, height: 760)
        #endif
        .aevoraThemed()
}

private struct NotificationPermissionStatus: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.aevoraPalette) private var palette
    @State private var status: LocalizedStringKey = "Vérification…"
    @State private var authorizationStatus: UNAuthorizationStatus = .notDetermined
    var title: LocalizedStringKey = "Autorisation système"
    let refreshID: Int

    private var statusColor: Color {
        switch authorizationStatus {
        case .authorized, .provisional, .ephemeral: palette.statusText(for: .recovery)
        case .denied: palette.statusText(for: .attention)
        case .notDetermined: palette.textSecondary
        @unknown default: palette.textSecondary
        }
    }

    var body: some View {
        LabeledContent(title) {
            Button(status) { Task { await refresh() } }
                .buttonStyle(.plain)
                .foregroundStyle(statusColor)
                .accessibilityHint("Actualiser l’état de l’autorisation")
        }
        .task(id: refreshID) { await refresh() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await refresh() } }
        }
    }

    private func refresh() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        authorizationStatus = settings.authorizationStatus
        switch settings.authorizationStatus {
        case .authorized: status = "Autorisée"
        case .provisional, .ephemeral: status = "Autorisée provisoirement"
        case .denied: status = "Refusée dans les réglages système"
        case .notDetermined: status = "À demander"
        @unknown default: status = "Indisponible"
        }
    }
}

#if os(iOS)
private struct LiveActivityPermissionStatus: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.aevoraPalette) private var palette
    @State private var allowed = ActivityAuthorizationInfo().areActivitiesEnabled
    var title: LocalizedStringKey = "Autorisation système"

    var body: some View {
        LabeledContent(title) {
            Text(allowed ? "Autorisée" : "Désactivée dans les réglages système")
                .foregroundStyle(allowed ? palette.statusText(for: .recovery) : palette.statusText(for: .attention))
        }
        .onAppear { allowed = ActivityAuthorizationInfo().areActivitiesEnabled }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                allowed = ActivityAuthorizationInfo().areActivitiesEnabled
            }
        }
    }
}
#endif

#if os(macOS)
/// The preferences window shares storage and services with the workspace, never its timer lifecycle.
struct MacSettingsRoot: View {
    @AppStorage("focusMinutes") private var focusMinutes = 25
    @AppStorage("breakMinutes") private var breakMinutes = 5
    @AppStorage("appearanceMode") private var appearanceMode = 0
    @AppStorage("calendarEnabled") private var calendarEnabled = false
    @AppStorage("calendarBreaksEnabled") private var calendarBreaksEnabled = true
    @AppStorage("calendarIncludeSessionNotes.v1") private var calendarIncludeSessionNotes = false
    @AppStorage("selectedCalendarIdentifier") private var calendarIdentifier = ""
    @AppStorage("notificationsEnabled") private var notificationsEnabled = false

    var body: some View {
        SettingsScreen(
            focusMinutes: $focusMinutes, breakMinutes: $breakMinutes,
            appearanceMode: $appearanceMode, calendarEnabled: $calendarEnabled,
            calendarBreaksEnabled: $calendarBreaksEnabled,
            calendarIncludeSessionNotes: $calendarIncludeSessionNotes,
            selectedCalendarIdentifier: $calendarIdentifier,
            calendarManager: CalendarCoordinator.shared.calendarManager,
            notificationsEnabled: $notificationsEnabled,
            notificationManager: NotificationManager.shared,
            canRestoreData: {
                FocusPresentation(session: CalendarCoordinator.shared.timerSession,
                                  focusMinutes: focusMinutes, breakMinutes: breakMinutes).canRestoreBackup
                    && CalendarCoordinator.shared.sharedDataIsIdle
            }
        )
    }
}
#endif

private enum SettingsGroup: String, CaseIterable, Identifiable {
    case customization, integrations, information
    var id: Self { self }
    var titleKey: LocalizedStringKey {
        switch self {
        case .customization: "Personnalisation"
        case .integrations: "Intégrations"
        case .information: "Informations"
        }
    }
}

private enum SettingsCategory: String, CaseIterable, Identifiable {
    case general, timer, profiles, history, appearance, icloud, calendar, notifications, surfaces, data, information, help
    var id: Self { self }
    var group: SettingsGroup {
        switch self {
        case .general, .timer, .profiles, .appearance, .history: .customization
        case .notifications, .calendar, .surfaces, .icloud: .integrations
        case .information, .data, .help: .information
        }
    }
    var titleKey: LocalizedStringKey {
        switch self {
        case .general: "Général"
        case .timer: "Minuteur et cycles"
        case .profiles: "Profils de session"
        case .appearance: "Apparence et affichage"
        case .history: "Historique et objectifs"
        case .notifications: "Notifications"
        case .calendar: "Calendrier"
        case .surfaces: "Widgets et Raccourcis"
        case .icloud: "iCloud"
        case .information: "À propos et confidentialité"
        case .data: "Données et export"
        case .help: "Bien démarrer"
        }
    }
    func localizedTitle(bundle: Bundle, locale: Locale) -> String {
        switch self {
        case .general: String(localized: "Général", bundle: bundle, locale: locale)
        case .timer: String(localized: "Minuteur et cycles", bundle: bundle, locale: locale)
        case .profiles: String(localized: "Profils de session", bundle: bundle, locale: locale)
        case .appearance: String(localized: "Apparence et affichage", bundle: bundle, locale: locale)
        case .history: String(localized: "Historique et objectifs", bundle: bundle, locale: locale)
        case .notifications: String(localized: "Notifications", bundle: bundle, locale: locale)
        case .calendar: String(localized: "Calendrier", bundle: bundle, locale: locale)
        case .surfaces: String(localized: "Widgets et Raccourcis", bundle: bundle, locale: locale)
        case .icloud: String(localized: "iCloud", bundle: bundle, locale: locale)
        case .information: String(localized: "À propos et confidentialité", bundle: bundle, locale: locale)
        case .data: String(localized: "Données et export", bundle: bundle, locale: locale)
        case .help: String(localized: "Bien démarrer", bundle: bundle, locale: locale)
        }
    }
    func semanticTint(palette: AevoraPalette) -> Color {
        switch self {
        case .general, .timer, .profiles, .surfaces, .icloud, .appearance, .history:
            return palette.identityAccent
        case .notifications, .calendar, .information, .data, .help:
            return palette.textSecondary
        }
    }

    var symbol: String {
        switch self {
        case .general: "slider.horizontal.3"
        case .timer: "timer"
        case .profiles: "slider.horizontal.3"
        case .appearance: "circle.lefthalf.filled"
        case .history: "clock"
        case .notifications: "bell"
        case .calendar: "calendar"
        case .surfaces: "square.grid.2x2"
        case .icloud: "icloud"
        case .information: "info.circle"
        case .data: "externaldrive"
        case .help: "questionmark.circle"
        }
    }
    func localizedKeywords(bundle: Bundle, locale: Locale) -> String {
        switch self {
        case .general: String(localized: "réglages généraux démarrage ouverture connexion lancement mac", bundle: bundle, locale: locale)
        case .timer: String(localized: "durée concentration pause longue courte automatique enchaîner préréglages", bundle: bundle, locale: locale)
        case .profiles: String(localized: "lecture travail profond révision ajouter modifier supprimer", bundle: bundle, locale: locale)
        case .appearance: String(localized: "thème clair sombre système immersion conseils durées rapides texte langue", bundle: bundle, locale: locale)
        case .history: String(localized: "objectif quotidien hebdomadaire repos sessions affichées période progression bilan export", bundle: bundle, locale: locale)
        case .notifications: String(localized: "alerte fin son autorisation carillon cloche tactile haptique", bundle: bundle, locale: locale)
        case .calendar: String(localized: "accès événements calendrier pauses", bundle: bundle, locale: locale)
        case .surfaces: String(localized: "Siri activité direct Dynamic Island widget titre tâche confidentialité +5 min Spotlight", bundle: bundle, locale: locale)
        case .icloud: String(localized: "iCloud synchronisation multi appareils conflit nuage", bundle: bundle, locale: locale)
        case .information: String(localized: "version données stockage accessibilité clavier", bundle: bundle, locale: locale)
        case .data: String(localized: "export CSV JSON données sauvegarde restauration historique fusion corbeille suppression récupération", bundle: bundle, locale: locale)
        case .help: String(localized: "aide démarrer minuteur pause abandon autorisation diagnostic", bundle: bundle, locale: locale)
        }
    }
}

#if os(macOS)
private struct LoginItemSettingsControl: View {
    @State private var status: SMAppService.Status?
    @State private var errorMessage: String?

    private var isEnabled: Bool {
        status == .enabled || status == .requiresApproval
    }

    var body: some View {
        VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
            Toggle("Ouvrir Aevora à la connexion", isOn: Binding(
                get: { isEnabled },
                set: setEnabled
            ))
            .disabled(status == nil || status == .notFound)
            .accessibilityIdentifier("settings.openAtLogin")

            Text("Aevora s’ouvrira quand tu te connecteras à ce Mac.")
                .font(.caption).foregroundStyle(.secondary)

            if status == .requiresApproval {
                Text("Confirme l’autorisation dans Réglages Système pour terminer l’activation.")
                    .font(.caption).foregroundStyle(.secondary)
                Button("Ouvrir les réglages système") {
                    SMAppService.openSystemSettingsLoginItems()
                }
            }
            if status == .notFound {
                Text("Cette app ne peut pas être enregistrée depuis son emplacement actuel.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            if let errorMessage {
                Text(errorMessage).font(.caption).foregroundStyle(.red)
            }
        }
        .onAppear(perform: refresh)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            refresh()
        }
    }

    private func refresh() {
        status = SMAppService.mainApp.status
    }

    private func setEnabled(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else if status != .notRegistered {
                try SMAppService.mainApp.unregister()
            }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        refresh()
    }
}
#endif
