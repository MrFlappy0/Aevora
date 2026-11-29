#if !SWIFT_PACKAGE
import Foundation
import Testing
@testable import Aevora

@Suite("Localization resources")
@MainActor
struct LocalizationTests {
    @Test
    func shippedLanguagesAreAvailableInTheAppBundle() {
        for language in ["fr", "en", "vi", "es"] {
            #expect(Bundle.main.localizations.contains(language))
        }
    }

    @Test(arguments: ["en", "vi", "es"])
    func coreActionsResolveWithoutFrenchFallback(language: String) {
        let locale = Locale(identifier: language)
        let start = String(localized: "Démarrer", locale: locale)
        let settings = String(localized: "Réglages", locale: locale)
        let profiles = String(localized: "Profils et pause", locale: locale)
        #expect(!start.isEmpty && start != "Démarrer")
        #expect(!settings.isEmpty && settings != "Réglages")
        #expect(!profiles.isEmpty && profiles != "Profils et pause")
    }

    @Test(arguments: ["fr", "en", "vi", "es"])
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
