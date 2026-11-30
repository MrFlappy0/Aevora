#if DEBUG
import Foundation
import SwiftUI

/// Pure, deterministic synthetic fixtures for DS-004 high-fidelity prototyping.
/// Never reads production SwiftData, UserDefaults, CloudKit, EventKit, or TimerRuntime.
enum LabFixtures {
    struct Project: Identifiable, Hashable {
        let id: UUID
        let name: String
        let tintHex: String
        let taskCount: Int
    }

    struct Task: Identifiable, Hashable {
        let id: UUID
        let title: String
        let projectID: UUID?
        let completedSessions: Int
        let estimatedSessions: Int
        let recordedMinutes: Int
        let isCompleted: Bool
    }

    struct Profile: Identifiable, Hashable {
        let id: String
        let name: String
        let focusMinutes: Int
        let breakMinutes: Int
        let isPreferred: Bool
    }

    struct SessionRecord: Identifiable, Hashable {
        let id: UUID
        let title: String
        let projectName: String?
        let startedAt: Date
        let durationMinutes: Int
        let isTrashed: Bool
    }

    struct DailyPoint: Identifiable, Hashable {
        let id: Int
        let label: String
        let fullLabel: String
        let date: Date
        let minutes: Int
        let sessions: Int
    }

    struct HourPoint: Identifiable, Hashable {
        let id: Int
        let hour: Int
        let minutes: Int
        let sessions: Int
    }

    struct ProjectBreakdown: Identifiable, Hashable {
        let id: String
        let name: String
        let sessions: Int
        let minutes: Int
        let ratio: Double
    }

    struct HeatmapPoint: Identifiable, Hashable {
        let id: Int
        let date: Date
        let minutes: Int
        let sessions: Int
        var level: Int {
            switch minutes {
            case 0: return 0
            case 1...29: return 1
            case 30...59: return 2
            case 60...119: return 3
            default: return 4
            }
        }
    }

    static let projects: [Project] = [
        Project(id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!, name: "Architecture iOS", tintHex: "#0060D6", taskCount: 2),
        Project(id: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!, name: "Recherche Design", tintHex: "#157A42", taskCount: 1),
        Project(id: UUID(uuidString: "33333333-3333-3333-3333-333333333333")!, name: "Écriture", tintHex: "#A14D00", taskCount: 1)
    ]

    static let tasks: [Task] = [
        Task(
            id: UUID(uuidString: "AAAA1111-1111-1111-1111-111111111111")!,
            title: "Finaliser les spécifications d’architecture",
            projectID: projects[0].id,
            completedSessions: 3,
            estimatedSessions: 4,
            recordedMinutes: 125,
            isCompleted: false
        ),
        Task(
            id: UUID(uuidString: "AAAA2222-2222-2222-2222-222222222222")!,
            title: "Revoir la hiérarchie typographique macOS",
            projectID: projects[1].id,
            completedSessions: 2,
            estimatedSessions: 3,
            recordedMinutes: 95,
            isCompleted: false
        ),
        Task(
            id: UUID(uuidString: "AAAA3333-3333-3333-3333-333333333333")!,
            title: "Rédiger les notes de version 3.0",
            projectID: projects[2].id,
            completedSessions: 1,
            estimatedSessions: 2,
            recordedMinutes: 45,
            isCompleted: false
        ),
        Task(
            id: UUID(uuidString: "AAAA4444-4444-4444-4444-444444444444")!,
            title: "Trier les retours accessibilité VoiceOver & AX5",
            projectID: nil,
            completedSessions: 1,
            estimatedSessions: 2,
            recordedMinutes: 35,
            isCompleted: false
        ),
        Task(
            id: UUID(uuidString: "AAAA5555-5555-5555-5555-555555555555")!,
            title: "Préparer la revue produit hebdomadaire",
            projectID: projects[0].id,
            completedSessions: 3,
            estimatedSessions: 3,
            recordedMinutes: 100,
            isCompleted: true
        )
    ]

    static let profiles: [Profile] = [
        Profile(id: "deep", name: "Travail profond", focusMinutes: 50, breakMinutes: 10, isPreferred: true),
        Profile(id: "classic", name: "Classique", focusMinutes: 25, breakMinutes: 5, isPreferred: false),
        Profile(id: "reading", name: "Lecture calme", focusMinutes: 35, breakMinutes: 7, isPreferred: false),
        Profile(id: "sprint", name: "Élan court", focusMinutes: 15, breakMinutes: 3, isPreferred: false)
    ]

    static let presets: [Int] = [15, 25, 45, 60, 90]
    static let pinnedTitles: [String] = [
        "Finaliser les spécifications d’architecture",
        "Lecture critique & synthèse"
    ]
    static let recentTitles: [String] = [
        "Revoir la hiérarchie typographique macOS",
        "Préparer le plan de test simulateur",
        "Rédiger les notes de version 3.0"
    ]

    static let referenceNow: Date = {
        var comps = DateComponents()
        comps.year = 2026
        comps.month = 11
        comps.day = 30
        comps.hour = 14
        comps.minute = 52
        return Calendar.current.date(from: comps) ?? .now
    }()

    // Goals & Comparison metrics (matching production HistorySummary / HistoryGoal / HistoryComparison)
    static let todayFocusMinutes = 100
    static let todaySessionCount = 4
    static let dailyGoalMinutes = 120

    static let weeklyFocusMinutes = 465
    static let weeklyGoalMinutes = 600
    static let weeklyActiveDays = 5
    static let isTodayRestDay = false

    static let comparisonCurrentMinutes = 465
    static let comparisonCurrentSessions = 14
    static let comparisonPreviousMinutes = 420
    static let comparisonPreviousSessions = 13
    static let comparisonDayCount = 7
    static let comparisonReferenceRange = "17 – 23 nov. 2026"

    static let averageSessionMinutes = 33
    static let activeDaysInPeriod = 5
    static let totalDaysInPeriod = 7
    static let averagePerActiveDayMinutes = 93
    static let averagePerPeriodDayMinutes = 66

    static let sampleSessions: [SessionRecord] = [
        SessionRecord(id: UUID(), title: "Finaliser les spécifications d’architecture", projectName: "Architecture iOS", startedAt: referenceNow.addingTimeInterval(-3600 * 1), durationMinutes: 25, isTrashed: false),
        SessionRecord(id: UUID(), title: "Finaliser les spécifications d’architecture", projectName: "Architecture iOS", startedAt: referenceNow.addingTimeInterval(-3600 * 3), durationMinutes: 25, isTrashed: false),
        SessionRecord(id: UUID(), title: "Revoir la hiérarchie typographique macOS", projectName: "Recherche Design", startedAt: referenceNow.addingTimeInterval(-3600 * 5), durationMinutes: 50, isTrashed: false),
        SessionRecord(id: UUID(), title: "Lecture critique & synthèse", projectName: "Écriture", startedAt: referenceNow.addingTimeInterval(-86400 * 1), durationMinutes: 45, isTrashed: false),
        SessionRecord(id: UUID(), title: "Trier les retours accessibilité VoiceOver & AX5", projectName: nil, startedAt: referenceNow.addingTimeInterval(-86400 * 2), durationMinutes: 35, isTrashed: false),
        SessionRecord(id: UUID(), title: "Préparer la revue produit hebdomadaire", projectName: "Architecture iOS", startedAt: referenceNow.addingTimeInterval(-86400 * 3), durationMinutes: 50, isTrashed: false),
        SessionRecord(id: UUID(), title: "Session interrompue de test", projectName: nil, startedAt: referenceNow.addingTimeInterval(-86400 * 3), durationMinutes: 12, isTrashed: true)
    ]

    static let last7DaysSeries: [DailyPoint] = {
        let cal = Calendar.current
        let labels = [("Mar", "Mardi", 75, 2), ("Mer", "Mercredi", 50, 2), ("Jeu", "Jeudi", 115, 3), ("Ven", "Vendredi", 80, 2), ("Sam", "Samedi", 0, 0), ("Dim", "Dimanche", 45, 1), ("Lun", "Lundi 30 nov.", 100, 4)]
        let todayStart = cal.startOfDay(for: referenceNow)
        return labels.enumerated().map { idx, item in
            let date = cal.date(byAdding: .day, value: idx - 6, to: todayStart) ?? todayStart
            return DailyPoint(id: idx, label: item.0, fullLabel: item.1, date: date, minutes: item.2, sessions: item.3)
        }
    }()

    static let weekdayBreakdown: [DailyPoint] = {
        let cal = Calendar.current
        let data = [("Lun", "Lundi", 100, 4), ("Mar", "Mardi", 75, 2), ("Mer", "Mercredi", 50, 2), ("Jeu", "Jeudi", 115, 3), ("Ven", "Vendredi", 80, 2), ("Sam", "Samedi", 0, 0), ("Dim", "Dimanche", 45, 1)]
        let base = cal.startOfDay(for: referenceNow)
        return data.enumerated().map { idx, item in
            DailyPoint(id: idx, label: item.0, fullLabel: item.1, date: cal.date(byAdding: .day, value: idx, to: base) ?? base, minutes: item.2, sessions: item.3)
        }
    }()

    static let hourlyBreakdown: [HourPoint] = [
        (6, 0, 0), (7, 25, 1), (8, 50, 1), (9, 100, 3), (10, 95, 3), (11, 45, 1),
        (12, 0, 0), (13, 25, 1), (14, 75, 2), (15, 30, 1), (16, 20, 1), (17, 0, 0),
        (18, 0, 0), (19, 0, 0), (20, 0, 0), (21, 0, 0), (22, 0, 0), (23, 0, 0)
    ].map { HourPoint(id: $0.0, hour: $0.0, minutes: $0.1, sessions: $0.2) }

    static let projectBreakdowns: [ProjectBreakdown] = [
        ProjectBreakdown(id: "arch", name: "Architecture iOS", sessions: 6, minutes: 225, ratio: 0.48),
        ProjectBreakdown(id: "design", name: "Recherche Design", sessions: 4, minutes: 130, ratio: 0.28),
        ProjectBreakdown(id: "writing", name: "Écriture", sessions: 2, minutes: 75, ratio: 0.16),
        ProjectBreakdown(id: "none", name: "Sans projet", sessions: 2, minutes: 35, ratio: 0.08)
    ]

    static let heatmapYear: [HeatmapPoint] = {
        let cal = Calendar.current
        let start = cal.date(byAdding: .day, value: -139, to: cal.startOfDay(for: referenceNow)) ?? referenceNow
        let pattern = [0, 25, 50, 75, 110, 130, 0, 45, 90, 60, 0, 25, 125, 50]
        return (0..<140).map { offset in
            let date = cal.date(byAdding: .day, value: offset, to: start) ?? start
            let mins = offset == 139 ? 100 : pattern[(offset * 5 + offset / 7) % pattern.count]
            let count = mins == 0 ? 0 : max(1, mins / 30)
            return HeatmapPoint(id: offset, date: date, minutes: mins, sessions: count)
        }
    }()

    // Stress-test localization & long strings
    static let germanTitle = "Architekturspezifikationen für die nächste Version überprüfen"
    static let chineseTitle = "完成下一版本的界面排版与无障碍细节审查"
    static let longEmojiTitle = "🧭 Finaliser les spécifications transversales macOS, iOS et iPadOS sans coupure ni troncature destructive"
}

enum LabDirection: String, CaseIterable, Identifiable {
    case purePrecision = "Direction A — Pure Precision"
    case quietIntelligence = "Direction B — Quiet Intelligence"
    case refinedAtmosphere = "Direction C — Refined Atmosphere"

    var id: String { rawValue }

    var shortCode: String {
        switch self {
        case .purePrecision: return "DirA_Precision"
        case .quietIntelligence: return "DirB_Intelligence"
        case .refinedAtmosphere: return "DirC_Atmosphere"
        }
    }
}

enum LabSessionState: String, CaseIterable, Identifiable {
    case ready = "Prêt"
    case focusing = "Concentration"
    case focusPaused = "Concentration suspendue"
    case breakReady = "Pause prête"
    case takingBreak = "Pause de récupération"
    case pendingSave = "Enregistrement en attente"

    var id: String { rawValue }
}
#endif
