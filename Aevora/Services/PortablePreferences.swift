import Foundation

/// Explicit allowlist. Permissions, integration opt-outs, privacy choices, navigation,
/// window geometry, hardware settings and active/preparation state never enter this archive.
nonisolated enum PortablePreferences {
    static let keys = [
        "focusMinutes", "breakMinutes", "appearanceMode", "dailyFocusGoalMinutes", "weeklyFocusGoalMinutes", "restWeekdays.v1",
        "cyclesEnabled", "sessionsBeforeLongBreak", "longBreakMinutes", "autoStartBreak", "autoStartFocus",
        "immersionAutomatically", "focusProfiles.v1", "preferredFocusProfileID.v1", "pinnedFocusTasks.v1",
        "focusDurationPresets.v1", "showDurationPresets", "historyDefaultPeriod", "historyDisplayLimit",
        PlanSync.blocksKey, PlanSync.budgetsKey
    ]

    static func snapshot(_ defaults: UserDefaults) throws -> [String: Data] {
        var result: [String: Data] = [:]
        for key in keys {
            if let value = defaults.object(forKey: key) {
                result[key] = try encoded(value, key: key)
            }
        }
        try validate(result)
        return result
    }

    static func encoded(_ value: Any, key: String) throws -> Data {
        try PropertyListSerialization.data(fromPropertyList: [key: value], format: .binary, options: 0)
    }

    static func decoded(_ data: Data, key: String) throws -> Any {
        guard data.count <= 1_000_000, keys.contains(key),
              let dictionary = try PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any],
              dictionary.count == 1, let value = dictionary[key] else {
            throw LocalBackup.BackupError.invalid(String(localized: "Préférences invalides."))
        }
        return value
    }

    static func validate(_ values: [String: Data]) throws {
        guard values.count <= keys.count else { throw LocalBackup.BackupError.invalid(String(localized: "Préférences invalides.")) }
        for (key, data) in values {
            let value = try decoded(data, key: key)
            let valid: Bool
            switch key {
            case "focusMinutes": valid = (value as? Int).map { (1...180).contains($0) } ?? false
            case "breakMinutes": valid = (value as? Int).map { (1...30).contains($0) } ?? false
            case "appearanceMode": valid = (value as? Int).map { (0...2).contains($0) } ?? false
            case "dailyFocusGoalMinutes": valid = (value as? Int).map { (0...720).contains($0) } ?? false
            case "weeklyFocusGoalMinutes": valid = (value as? Int).map { (0...10_080).contains($0) } ?? false
            case "sessionsBeforeLongBreak": valid = (value as? Int).map { (1...12).contains($0) } ?? false
            case "longBreakMinutes": valid = (value as? Int).map { (1...60).contains($0) } ?? false
            case "historyDisplayLimit": valid = (value as? Int).map { (0...100_000).contains($0) } ?? false
            case "focusDurationPresets.v1": valid = (value as? String).flatMap(DurationPresets.parse) != nil
            case "preferredFocusProfileID.v1", "historyDefaultPeriod", "restWeekdays.v1": valid = (value as? String).map { $0.utf8.count <= 1024 } ?? false
            case "focusProfiles.v1":
                if let payload = value as? Data {
                    if payload.isEmpty { valid = true }
                    else if let profiles = try? JSONDecoder().decode([FocusProfile].self, from: payload) {
                        valid = profiles.count <= 1000 && profiles.allSatisfy { $0.isValid && !$0.id.isEmpty }
                            && Set(profiles.map(\.id)).count == profiles.count
                    } else { valid = false }
                } else { valid = false }
            case "pinnedFocusTasks.v1":
                if let payload = value as? Data {
                    if payload.isEmpty { valid = true }
                    else if let titles = try? JSONDecoder().decode([String].self, from: payload) {
                        valid = titles.count <= 20 && titles.allSatisfy { TitleValidation.isValidArchiveRequired($0) }
                    } else { valid = false }
                } else { valid = false }
            case PlanSync.blocksKey, PlanSync.budgetsKey:
                valid = (value as? Data).map { PlanSync.isValid($0, key: key) } ?? false
            default: valid = value is Bool
            }
            guard valid else { throw LocalBackup.BackupError.invalid(String(localized: "Préférences invalides.")) }
        }
    }

    static func apply(_ values: [String: Data], to defaults: UserDefaults) throws {
        try validate(values)
        // Missing keys never reset an existing choice.
        for (key, data) in values {
            let value = try decoded(data, key: key)
            // Plan data is merged, so an older copy never removes what was just added here.
            if PlanSync.keys.contains(key), let incoming = value as? Data {
                defaults.set(PlanSync.merge(defaults.data(forKey: key), incoming, key: key), forKey: key)
            } else {
                defaults.set(value, forKey: key)
            }
        }
    }
}
