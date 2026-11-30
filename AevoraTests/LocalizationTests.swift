#if !SWIFT_PACKAGE
import Foundation
import Testing
@testable import Aevora

@Suite("Localization resources")
@MainActor
struct LocalizationTests {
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
