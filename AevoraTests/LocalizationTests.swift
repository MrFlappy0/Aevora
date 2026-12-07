#if !SWIFT_PACKAGE
import Foundation
import Testing
@testable import Aevora

@Suite("Localization resources")
@MainActor
struct LocalizationTests {
    @Test(arguments: ["fr", "en", "vi", "es", "nl", "de", "zh-Hans", "pt-BR", "ja", "ko"])
    func mobileInteractionAndPaginationLabelsAreAvailable(language: String) throws {
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        for key in ["Retour tactile des interactions", "Afficher plus", "Nouvelle fenêtre", "État confirmé par iCloud", "État iCloud", "Aucune synchronisation réussie", "Autorisation Calendrier requise", "Accès Calendrier refusé", "Calendrier indisponible sur cet appareil", "Peut être ajoutée à Calendrier", "Aucun calendrier modifiable", "Aucun lien Calendrier enregistré", "Mettre à jour l’événement", "Confirmer la mise à jour Calendrier"] {
            let value = bundle.localizedString(forKey: key, value: "MISSING", table: "Localizable")
            #expect(value != "MISSING" && !value.isEmpty)
            if language != "fr" { #expect(value != key) }
        }
    }
    @Test
    func shippedLanguagesAreAvailableInTheAppBundle() {
        for language in ["fr", "en", "vi", "es", "nl", "de", "zh-Hans", "pt-BR", "ja", "ko"] {
            #expect(Bundle.main.localizations.contains(language))
            #expect(Bundle.main.path(forResource: "Localizable", ofType: "strings", inDirectory: nil, forLocalization: language) != nil)
            #expect(Bundle.main.path(forResource: "InfoPlist", ofType: "strings", inDirectory: nil, forLocalization: language) != nil)
            #expect(Bundle.main.path(forResource: "AppShortcuts", ofType: "strings", inDirectory: nil, forLocalization: language) != nil)
        }
    }

    @Test(arguments: ["en", "vi", "es", "nl", "de", "zh-Hans", "pt-BR", "ja", "ko"])
    func coreActionsResolveWithoutFrenchFallback(language: String) {
        let locale = Locale(identifier: language)
        let start = String(localized: "Démarrer", locale: locale)
        let settings = String(localized: "Réglages", locale: locale)
        let profiles = String(localized: "Profils et pause", locale: locale)
        let rangeHint = String(localized: "Entre 1 et 180 minutes.", locale: locale)
        #expect(!start.isEmpty && start != "Démarrer")
        #expect(!settings.isEmpty && settings != "Réglages")
        #expect(!profiles.isEmpty && profiles != "Profils et pause")
        #expect(!rangeHint.isEmpty && rangeHint != "Entre 1 et 180 minutes.")
    }

    @Test(arguments: ["fr", "en", "vi", "es", "nl", "de", "zh-Hans", "pt-BR", "ja", "ko"])
    func preparationSubtitlePreservesBothDurations(language: String) {
        let focusMinutes = 45
        let breakMinutes = 10
        let result = String(localized: "\(focusMinutes) min de concentration · \(breakMinutes) min de pause",
                            locale: Locale(identifier: language))
        #expect(result.contains("45"))
        #expect(result.contains("10"))
        #expect(!result.contains("%"))
        if language != "fr" {
            #expect(!result.contains("concentration ·"))
        }
    }

    @Test(arguments: ["en", "vi", "es", "nl", "de", "zh-Hans", "pt-BR", "ja", "ko"])
    func macCommandCenterMessagesAreLocalized(language: String) throws {
        let locale = Locale(identifier: language)
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        let languageBundle = try #require(Bundle(path: path))
        for key in ["Conserver la session", "Terminer cette session ?",
                    "Enregistre cette session avant d’en démarrer une autre.",
                    "Toujours au premier plan", "Sans tâche",
                    "Objectif atteint", "Titre libre", "Réinitialiser la préparation",
                    "Aucune tâche correspondante", "Temps figé", "Réessai requis"] {
            let translated = languageBundle.localizedString(forKey: key, value: nil, table: "Localizable")
            #expect(!translated.isEmpty && translated != key)
        }
        let retry = String(localized: "La session a changé. Vérifie son état avant de réessayer.", locale: locale)
        #expect(!retry.isEmpty && retry != "La session a changé. Vérifie son état avant de réessayer.")
        let keep = String(localized: "Conserver la session", locale: locale)
        #expect(!keep.isEmpty && keep != "Conserver la session")
    }

    @Test(arguments: ["en", "vi", "es", "nl", "de", "zh-Hans", "pt-BR", "ja", "ko"])
    func phase05DesktopWorkspaceKeysAreLocalized(language: String) throws {
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        let languageBundle = try #require(Bundle(path: path))
        for key in [
            "Quitter l’immersion",
            "Contexte de session",
            "Attribution verrouillée",
            "Rythme du cycle",
            "Effacer le brouillon",
            "Détails de la tâche",
            "Détails de la session",
            "Rythmes de concentration",
            "Tableaux détaillés",
            "Rechercher une session",
            "Rechercher une tâche ou un projet",
            "Choisir une journée",
            "Choisir un mois",
            "%lld sessions · Sans estimation",
            "Sans projet",
            "Échap pour quitter l’immersion",
            "Minuteur et cycles",
            "Profils de session",
            "Apparence et affichage",
            "Historique et objectifs",
            "Calendrier",
            "Widgets et Raccourcis",
            "À propos et confidentialité",
            "Données et export",
            "Bien démarrer"
        ] {
            let translated = languageBundle.localizedString(forKey: key, value: nil, table: "Localizable")
            #expect(!translated.isEmpty && translated != key)
        }
    }

    @Test
    func spotlightTargetParsesProfileAndTaskIdentifiers() {
        let taskID = UUID()
        #expect(SpotlightTarget(uniqueIdentifier: "aevora.profile.deep-work") == .profile("deep-work"))
        #expect(SpotlightTarget(uniqueIdentifier: "aevora.task.\(taskID.uuidString)") == .task(taskID))
        #expect(SpotlightTarget(uniqueIdentifier: "aevora.profile.") == nil)
        #expect(SpotlightTarget(uniqueIdentifier: "aevora.task.invalid") == nil)
        #expect(SpotlightTarget(uniqueIdentifier: "other.item") == nil)
    }

    @Test
    func storedHistoryPeriodValuesStayCompatible() {
        #expect(HistoryPeriod.allCases.map(\.rawValue) == [
            "Tout", "Aujourd’hui", "Cette semaine", "Ce mois", "Cette année", "Personnalisée"
        ])
        #expect(BackupStore.ConflictPolicy.keepLocal.rawValue == "Conserver la version locale")
        #expect(BackupStore.ConflictPolicy.useImported.rawValue == "Utiliser la version importée")
    }

    @Test(arguments: ["fr", "en", "vi", "es", "nl", "de", "zh-Hans", "pt-BR", "ja", "ko"])
    func bundleLocalizationHonorsRequestedLocaleAcrossAllLanguages(language: String) throws {
        let locale = Locale(identifier: language)
        let bundle = Bundle.aevoraLocalized(for: locale)
        for key in [
            "Choisir une journée",
            "Choisir un mois",
            "Tableaux détaillés",
            "Sans projet",
            "Tous les projets",
            "Personnalisation",
            "Intégrations",
            "Informations",
            "Retour tactile des interactions",
            "Retour tactile après enregistrement",
            "Enregistrement à réessayer"
        ] {
            let localized = String(localized: String.LocalizationValue(key), bundle: bundle, locale: locale)
            #expect(!localized.isEmpty)
            if language != "fr" {
                #expect(localized != key)
            }
        }

        for period in HistoryPeriod.allCases {
            let title = period.localizedTitle(locale: locale)
            #expect(!title.isEmpty)
            if language != "fr" {
                #expect(title != period.rawValue)
            }
        }

        let report = HistoryExport.reportText(
            periodTitle: HistoryPeriod.week.localizedTitle(locale: locale),
            interval: DateInterval(start: .now.addingTimeInterval(-86_400), duration: 86_400),
            calendar: .current,
            locale: locale,
            averages: HistoryAverageSummary(
                sessions: [PomodoroSession(title: "Focus", startedAt: .now, durationMinutes: 25)],
                interval: DateInterval(start: .now.addingTimeInterval(-86_400), duration: 86_400),
                calendar: .current
            )
        )
        #expect(!report.isEmpty)
        if language == "fr" {
            #expect(report.contains("Bilan Aevora"))
        } else {
            #expect(!report.contains("Bilan Aevora"))
        }

        let reading = try #require(FocusProfile.defaults.first(where: { $0.id == "reading" }))
        let readingLocalized = reading.localizedName(locale: locale, storedData: Data())
        #expect(!readingLocalized.isEmpty)
        if language == "fr" {
            #expect(readingLocalized == "Pomodoro classique")
        } else {
            #expect(readingLocalized != "Pomodoro classique")
        }

        let custom = FocusProfile(id: "custom", name: "Mon rythme", focusMinutes: 35, breakMinutes: 7)
        #expect(custom.localizedName(locale: locale, storedData: Data()) == "Mon rythme")
    }

    @Test(arguments: ["fr", "en", "vi", "es", "nl", "de", "zh-Hans", "pt-BR", "ja", "ko"])
    func phase08SystemIntegrationKeysAreLocalizedInAppAndWidgets(language: String) throws {
        let appPath = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        let appBundle = try #require(Bundle(path: appPath))
        for key in [
            "Lecture seule",
            "Concentration · En pause",
            "Pause · En pause",
            "Détails de réception",
            "Appareil propriétaire",
            "Session · révision",
            "Publié par le propriétaire",
            "Reçu sur cet appareil",
            "Dernière lecture iCloud",
            "Enregistrement en attente",
            "Enregistre la session terminée avant d’en démarrer une autre.",
            "Un intervalle est déjà en cours. Le minuteur actif est conservé."
        ] {
            let value = appBundle.localizedString(forKey: key, value: "MISSING", table: "Localizable")
            #expect(value != "MISSING" && !value.isEmpty)
            if language != "fr" {
                #expect(value != key)
            }
        }

        if let widgetPluginURL = Bundle.main.builtInPlugInsURL?.appendingPathComponent("AevoraWidgets.appex"),
           FileManager.default.fileExists(atPath: widgetPluginURL.path),
           let widgetBundle = Bundle(url: widgetPluginURL) {
            let widgetLangPath = try #require(widgetBundle.path(forResource: language, ofType: "lproj"))
            let widgetLangBundle = try #require(Bundle(path: widgetLangPath))
            for key in [
                "Échéance atteinte",
                "Enregistrement en attente",
                "Pause · En pause",
                "Profil supprimé",
                "Modifie le widget ou ouvre Aevora.",
                "Ouvre Aevora pour terminer l’enregistrement.",
                "Fin à %@",
                "En attente",
                "Actualiser"
            ] {
                let value = widgetLangBundle.localizedString(forKey: key, value: "MISSING", table: "Localizable")
                #expect(value != "MISSING" && !value.isEmpty)
                if language != "fr" {
                    #expect(value != key)
                }
            }
        }
    }

    @Test(arguments: ["fr", "en", "vi", "es", "nl", "de", "zh-Hans", "pt-BR", "ja", "ko"])
    func sys004SpotlightAndContinuityKeysAreLocalized(language: String) throws {
        let appPath = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        let appBundle = try #require(Bundle(path: appPath))
        for key in [
            "%lld éléments indexés",
            "1 élément indexé",
            "Actualiser l’index",
            "Aucun élément à indexer",
            "Échec de l’indexation",
            "Échec du nettoyage",
            "Enregistre la session terminée avant de préparer un autre élément.",
            "Impossible de lire les tâches locales.",
            "Impossible de mettre à jour l’index Spotlight.",
            "Impossible de supprimer l’index Spotlight.",
            "Indisponible sur cet appareil",
            "Mise à jour…"
        ] {
            let value = appBundle.localizedString(forKey: key, value: "MISSING", table: "Localizable")
            #expect(value != "MISSING" && !value.isEmpty)
            if language != "fr" {
                #expect(value != key)
            }
        }
    }

    @Test(arguments: ["fr", "en", "vi", "es", "nl", "de", "zh-Hans", "pt-BR", "ja", "ko"])
    func phase10AccessibilityAndPluralizationKeysResolveAcrossAllLanguages(language: String) throws {
        let locale = Locale(identifier: language)
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        let appBundle = try #require(Bundle(path: path))

        for key in [
            "Moins d’une minute",
            "La session est terminée, mais son enregistrement a échoué. Réessaie pour la conserver. Enregistre cette session avant d’en démarrer une autre.",
            "Par mois",
            "Afficher le calendrier annuel",
            "Afficher l’activité par mois",
            "Aucune session enregistrée cette année."
        ] {
            let value = appBundle.localizedString(forKey: key, value: "MISSING", table: "Localizable")
            #expect(value != "MISSING" && !value.isEmpty)
            if language != "fr" {
                #expect(value != key)
            }
        }

        let singleConflict = String(localized: "\(1) conflits à résoudre", bundle: appBundle, locale: locale)
        let pluralConflicts = String(localized: "\(3) conflits à résoudre", bundle: appBundle, locale: locale)
        #expect(singleConflict.contains("1") && !singleConflict.contains("(s)"))
        #expect(pluralConflicts.contains("3") && !pluralConflicts.contains("(s)"))

        let singleEstimate = String(localized: "Estimation : \(1) sessions", bundle: appBundle, locale: locale)
        let pluralEstimate = String(localized: "Estimation : \(4) sessions", bundle: appBundle, locale: locale)
        #expect(singleEstimate.contains("1") && !singleEstimate.contains("(s)"))
        #expect(pluralEstimate.contains("4") && !pluralEstimate.contains("(s)"))

        let twoCounts = String(localized: "\(1) réalisées · \(3) prévues", bundle: appBundle, locale: locale)
        #expect(twoCounts.contains("1") && twoCounts.contains("3") && !twoCounts.contains("(s)"))

        let heatmapValue = String(localized: "\(2) sessions · \("45 min") · niveau \(3)/4", bundle: appBundle, locale: locale)
        #expect(heatmapValue.contains("2") && heatmapValue.contains("45 min") && heatmapValue.contains("3/4"))

        let mergeError = String(localized: "Fusion impossible : \("Timeout")", bundle: appBundle, locale: locale)
        #expect(mergeError.contains("Timeout"))

        let runningMinute = FocusPresentation.accessibleRemainingDescription(seconds: 1499, isRunning: true, locale: locale, bundle: appBundle)
        let runningSameMinute = FocusPresentation.accessibleRemainingDescription(seconds: 1441, isRunning: true, locale: locale, bundle: appBundle)
        #expect(runningMinute == runningSameMinute)
        #expect(runningMinute.contains("25"))

        let runningSubMinuteA = FocusPresentation.accessibleRemainingDescription(seconds: 45, isRunning: true, locale: locale, bundle: appBundle)
        let runningSubMinuteB = FocusPresentation.accessibleRemainingDescription(seconds: 1, isRunning: true, locale: locale, bundle: appBundle)
        #expect(runningSubMinuteA == runningSubMinuteB)
        #expect(!runningSubMinuteA.isEmpty)
        if language != "fr" {
            #expect(runningSubMinuteA != "Moins d’une minute")
        }

        let pausedExact = FocusPresentation.accessibleRemainingDescription(seconds: 83, isRunning: false, locale: locale, bundle: appBundle)
        #expect(pausedExact.contains("1") && pausedExact.contains("23"))
    }

    @Test
    func customTitlesPreserveMultilingualInputsWithoutTranslation() {
        let germanLong = "Quartalsplanung und Barrierefreiheitsprüfung für die Produktfreigabe"
        let vietnamese = "Ôn tập kiến trúc hệ thống — buổi chiều"
        let chinese = "深度工作与界面无障碍检查"
        for sample in [germanLong, vietnamese, chinese] {
            if case .failure = TitleValidation.validateRequired(sample) {
                Issue.record("Unexpected validation failure for valid custom title: \(sample)")
            }
        }
    }

    @Test(arguments: ["fr", "en", "vi", "es", "nl", "de", "zh-Hans", "pt-BR", "ja", "ko"])
    func b09WidgetExplanationCopyIsLocalizedWithoutObsoletePhrase(language: String) throws {
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        let appBundle = try #require(Bundle(path: path))

        let iosWidgetKey = "Ajoute le widget Concentration depuis la galerie ou le bouton dans le Centre de contrôle. Modifie le widget pour choisir un profil, une durée et autoriser le titre. Contrôle la session en cours depuis le widget ou l’écran verrouillé ; démarrer un nouvel intervalle ouvre Aevora."
        let macWidgetKey = "Ajoute le widget Concentration depuis la galerie des widgets. Modifie-le pour choisir un profil ou une durée et autoriser le titre. Cliquer sur le widget ouvre Aevora."

        for key in [iosWidgetKey, macWidgetKey] {
            let value = appBundle.localizedString(forKey: key, value: "MISSING", table: "Localizable")
            #expect(value != "MISSING" && !value.isEmpty)
            #expect(!value.contains("Ses commandes ouvrent Aevora."))
            #expect(!value.contains("Its controls open Aevora."))
            if language != "fr" {
                #expect(value != key)
            }
        }
    }

    @Test(arguments: ["fr", "en", "vi", "es", "nl", "de", "zh-Hans", "pt-BR", "ja", "ko"])
    func phase12OnboardingAndExplanationsResolveAcrossAllLanguages(language: String) throws {
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        let appBundle = try #require(Bundle(path: path))
        for key in [
            "Accueil facultatif",
            "Accueil guidé",
            "Démarre sans attendre",
            "Guide d’accueil",
            "Ouvrir le guide",
            "Ouvrir le guide d’accueil",
            "Passer",
            "Commencer",
            "Export CSV vs sauvegarde JSON",
            "Archive iCloud vs projection distante",
            "Titres masqués par défaut",
            "Limites en cas d’arrêt forcé",
            "Autorisations toujours facultatives",
            "Bien démarrer · Guide rapide",
            "Ignorer le guide",
            "Confidentialité et limites en cas d’arrêt forcé"
        ] {
            let value = appBundle.localizedString(forKey: key, value: "MISSING", table: "Localizable")
            #expect(value != "MISSING" && !value.isEmpty)
            if language != "fr" {
                #expect(value != key)
            }
        }
    }

    @Test(arguments: ["fr", "en", "vi", "es", "nl", "de", "zh-Hans", "pt-BR", "ja", "ko"])
    func errorAndConcurrencyMessagesHonorRequestedBundleAcrossAllLanguages(language: String) {
        let locale = Locale(identifier: language)
        let bundle = Bundle.aevoraLocalized(for: locale)

        for key in [
            "La session est terminée, mais son enregistrement a échoué. Réessaie pour la conserver. ",
            "La session a changé. Vérifie son état avant de réessayer.",
            "Impossible d’épingler la tâche.",
            "Le profil n’a pas pu être enregistré."
        ] {
            let localized = String(localized: String.LocalizationValue(key), bundle: bundle, locale: locale)
            #expect(!localized.isEmpty)
            if language == "fr" {
                #expect(localized == key)
            } else {
                #expect(localized != key)
            }
        }

        let detail = "NSCocoaErrorDomain 513"
        let saveFailure = String(
            localized: "La session est terminée, mais son enregistrement a échoué. Réessaie pour la conserver. \(detail)",
            bundle: bundle,
            locale: locale
        )
        #expect(saveFailure.contains(detail))
        if language == "fr" {
            #expect(saveFailure.hasPrefix("La session est terminée, mais son enregistrement a échoué."))
        } else {
            #expect(!saveFailure.contains("La session est terminée"))
        }
    }
}
#endif
