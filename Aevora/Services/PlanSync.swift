import Foundation

/// One intention placed on a day. A removed block stays as a tombstone so that
/// another device never brings it back.
nonisolated struct PlanBlock: Codable, Identifiable, Equatable, Sendable {
    var id = UUID()
    var start: Date
    var minutes: Int
    var title: String
    var taskID: UUID?
    var projectID: UUID?
    var updatedAt: Date?
    var deletedAt: Date?

    var end: Date { start.addingTimeInterval(Double(minutes) * 60) }
}

/// A project's monthly budget; zero hours means it was cleared.
nonisolated struct PlanBudget: Codable, Equatable, Sendable {
    var hours: Int
    var updatedAt: Date
}

/// Plan blocks and budgets travel with the portable preferences. They merge item by
/// item, the latest edit winning, so they never raise a conflict.
nonisolated enum PlanSync {
    static let blocksKey = "plan.blocks.v1"
    static let budgetsKey = "plan.budgets.v2"
    static let keys: Set<String> = [blocksKey, budgetsKey]
    static let maximumBlocks = 5000

    static func blocks(_ data: Data?) -> [PlanBlock] {
        data.flatMap { try? JSONDecoder().decode([PlanBlock].self, from: $0) } ?? []
    }

    static func budgets(_ data: Data?) -> [String: PlanBudget] {
        data.flatMap { try? JSONDecoder().decode([String: PlanBudget].self, from: $0) } ?? [:]
    }

    static func encode<T: Encodable>(_ value: T) -> Data? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return try? encoder.encode(value)
    }

    static func merge(_ ours: [PlanBlock], _ theirs: [PlanBlock]) -> [PlanBlock] {
        var byID: [UUID: PlanBlock] = [:]
        for block in ours + theirs {
            guard let current = byID[block.id] else { byID[block.id] = block; continue }
            byID[block.id] = newer(current, block)
        }
        // Old blocks are dropped relative to the data itself, so every device agrees.
        let latest = byID.values.map(\.start).max() ?? .distantPast
        let limit = latest.addingTimeInterval(-180 * 86_400)
        return byID.values.filter { $0.start >= limit }
            .sorted { ($0.start, $0.id.uuidString) < ($1.start, $1.id.uuidString) }
            .suffix(maximumBlocks).map { $0 }
    }

    private static func newer(_ a: PlanBlock, _ b: PlanBlock) -> PlanBlock {
        let first = a.updatedAt ?? .distantPast, second = b.updatedAt ?? .distantPast
        if first != second { return first > second ? a : b }
        if (a.deletedAt == nil) != (b.deletedAt == nil) { return a.deletedAt != nil ? a : b }
        let left = encode(a) ?? Data(), right = encode(b) ?? Data()
        return left.lexicographicallyPrecedes(right) ? b : a
    }

    static func merge(_ ours: [String: PlanBudget], _ theirs: [String: PlanBudget]) -> [String: PlanBudget] {
        ours.merging(theirs) { a, b in
            a.updatedAt != b.updatedAt ? (a.updatedAt > b.updatedAt ? a : b) : (a.hours >= b.hours ? a : b)
        }
    }

    /// Merges two stored values of one of `keys`.
    static func merge(_ ours: Data?, _ theirs: Data?, key: String) -> Data? {
        if key == blocksKey { return encode(merge(blocks(ours), blocks(theirs))) }
        return encode(merge(budgets(ours), budgets(theirs)))
    }

    static func isValid(_ data: Data, key: String) -> Bool {
        if key == blocksKey {
            guard let items = try? JSONDecoder().decode([PlanBlock].self, from: data), items.count <= maximumBlocks else { return false }
            return items.allSatisfy { (1...1440).contains($0.minutes) && $0.title.utf8.count <= 2000 }
        }
        guard let items = try? JSONDecoder().decode([String: PlanBudget].self, from: data), items.count <= 5000 else { return false }
        return items.values.allSatisfy { (0...744).contains($0.hours) }
    }
}
