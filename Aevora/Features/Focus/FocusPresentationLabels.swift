import SwiftUI
import SwiftData

extension FocusPrimaryAction {
    var titleKey: LocalizedStringKey {
        switch self {
        case .retrySave: return "Réessayer l’enregistrement"
        case .startFocus: return "Démarrer"
        case .pause: return "Suspendre"
        case .resume: return "Reprendre"
        case .startBreak: return "Commencer la pause"
        }
    }
}

extension FocusPresentation {
    var pillStatusKey: LocalizedStringKey {
        if isPendingCompletionSave { return "Enregistrement à réessayer" }
        if isPaused { return "En pause" }
        return isBreak ? "Pause" : "Concentration"
    }

    var detailedStatusKey: LocalizedStringKey {
        switch phase {
        case .pendingCompletionSave: return "Enregistrement à réessayer"
        case .awaitingFinalization: return "Intervalle terminé. Finalisation en cours."
        case .focusing, .takingBreak: return "En cours"
        case .ready: return "Prêt à démarrer"
        case .breakReady: return "Pause prête"
        case .focusPaused, .breakPaused: return "En pause"
        }
    }

    var compactStatusKey: LocalizedStringKey {
        switch phase {
        case .pendingCompletionSave: return "Enregistrement à réessayer"
        case .focusing, .takingBreak, .awaitingFinalization: return "En cours"
        case .breakReady: return "Pause prête"
        case .ready: return "Prêt à démarrer"
        case .focusPaused, .breakPaused: return "En pause"
        }
    }

    var compactStatusDescription: String {
        compactStatusDescription(locale: .current)
    }

    nonisolated func compactStatusDescription(locale: Locale = .current) -> String {
        let bundle = Bundle.aevoraLocalized(for: locale)
        switch phase {
        case .pendingCompletionSave: return String(localized: "Enregistrement à réessayer", bundle: bundle, locale: locale)
        case .focusing, .takingBreak, .awaitingFinalization: return String(localized: "En cours", bundle: bundle, locale: locale)
        case .breakReady: return String(localized: "Pause prête", bundle: bundle, locale: locale)
        case .ready: return String(localized: "Prêt à démarrer", bundle: bundle, locale: locale)
        case .focusPaused, .breakPaused: return String(localized: "En pause", bundle: bundle, locale: locale)
        }
    }
}
