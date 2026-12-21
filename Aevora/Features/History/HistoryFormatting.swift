import SwiftUI
import Charts
import SwiftData
import CoreTransferable
import UniformTypeIdentifiers
#if os(macOS)
import AppKit
#endif

extension HistoryPeriod {
    var titleKey: LocalizedStringKey {
        switch self {
        case .all: "Tout"
        case .today: "Aujourd’hui"
        case .week: "Cette semaine"
        case .month: "Ce mois"
        case .year: "Cette année"
        case .custom: "Personnalisée"
        }
    }

    func localizedTitle(locale: Locale) -> String {
        let bundle = Bundle.aevoraLocalized(for: locale)
        switch self {
        case .all: return String(localized: "Tout", bundle: bundle, locale: locale)
        case .today: return String(localized: "Aujourd’hui", bundle: bundle, locale: locale)
        case .week: return String(localized: "Cette semaine", bundle: bundle, locale: locale)
        case .month: return String(localized: "Ce mois", bundle: bundle, locale: locale)
        case .year: return String(localized: "Cette année", bundle: bundle, locale: locale)
        case .custom: return String(localized: "Personnalisée", bundle: bundle, locale: locale)
        }
    }
}

extension Int {
    var formattedDuration: String {
        formattedDuration(locale: .current)
    }

    func formattedDuration(locale: Locale) -> String {
        let bundle = Bundle.aevoraLocalized(for: locale)
        if self < 60 { return String(localized: "\(self) min", bundle: bundle, locale: locale) }
        return self % 60 == 0
            ? String(localized: "\(self / 60) h", bundle: bundle, locale: locale)
            : String(localized: "\(self / 60) h \(self % 60) min", bundle: bundle, locale: locale)
    }

    var formattedDurationKey: LocalizedStringKey {
        if self < 60 { return "\(self) min" }
        return self % 60 == 0 ? "\(self / 60) h" : "\(self / 60) h \(self % 60) min"
    }
}
