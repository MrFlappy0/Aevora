#if !SWIFT_PACKAGE
import Foundation
import Testing
@testable import Aevora

@Suite("Localization resources")
@MainActor
struct LocalizationTests {
    @Test(arguments: ["fr", "en", "vi", "es", "nl", "de", "zh-Hans"])
    func mobileInteractionAndPaginationLabelsAreAvailable(language: String) throws {
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        for key in ["Retour tactile des interactions", "Afficher plus"] {
            let value = bundle.localizedString(forKey: key, value: "MISSING", table: "Localizable")
            #expect(value != "MISSING" && !value.isEmpty)
            if language != "fr" { #expect(value != key) }
        }
    }
    @Test
    func shippedLanguagesAreAvailableInTheAppBundle() {
        for language in ["fr", "en", "vi", "es", "nl", "de", "zh-Hans"] {
            #expect(Bundle.main.localizations.contains(language))
            #expect(Bundle.main.path(forResource: "Localizable", ofType: "strings", inDirectory: nil, forLocalization: language) != nil)
            #expect(Bundle.main.path(forResource: "InfoPlist", ofType: "strings", inDirectory: nil, forLocalization: language) != nil)
            #expect(Bundle.main.path(forResource: "AppShortcuts", ofType: "strings", inDirectory: nil, forLocalization: language) != nil)
        }
    }

    @Test(arguments: ["en", "vi", "es", "nl", "de", "zh-Hans"])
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

    @Test(arguments: ["fr", "en", "vi", "es", "nl", "de", "zh-Hans"])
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

    @Test(arguments: ["en", "vi", "es", "nl", "de", "zh-Hans"])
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

    @Test(arguments: ["en", "vi", "es", "nl", "de", "zh-Hans"])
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
}
#endif
