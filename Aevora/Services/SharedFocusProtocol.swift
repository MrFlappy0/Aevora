import Foundation

/// Private shared protocol, separate from the public, read-only v1 projection.
/// A reducer never uses an appliance's wall clock: its caller supplies a sampled CloudKit server time.
nonisolated struct SharedFocusState: Codable, Equatable, Sendable {
    enum Phase: String, Codable, Sendable { case focusing, paused, prepared, completed, abandoned }
    var version = 2
    let id: UUID
    let originID: UUID
    let originDevice: String
    let title: String
    var startedAt: Date
    var revision: Int64 = 1
    var phase: Phase = .focusing
    var remainingSeconds: Int
    var deadline: Date?
    var segmentStartedAt: Date?
    var accumulatedSeconds: Double = 0
    var completedAt: Date?
    var acceptedCommandIDs: [UUID] = []
    var plan: SharedFocusPlan?
    var nextID: UUID?
    var organization: SessionOrganizationSnapshot?
    var detail: WorkspaceArchive.Detail?
    var recommendationMinutes: Int?
    var recommendationDeferredUntil: Date?
    var recommendedBreakMinutes: Int?

    var isBreak: Bool { plan?.isBreak == true }
    var terminal: Bool { phase == .completed || phase == .abandoned }

    func recommendsBreak(at serverNow: Date) -> Bool {
        plan?.cyclesEnabled != true && (recommendationMinutes ?? 0) >= 90
            && (terminal || (isBreak && phase == .prepared))
            && (recommendationDeferredUntil.map { $0 <= serverNow } ?? true)
    }

    func validate() throws {
        guard version == 2, revision > 0, revision < Int64.max,
              ["iPhone", "iPad", "Mac"].contains(originDevice),
              TitleValidation.isValidArchiveRequired(title),
              (0...4_102_444_800).contains(startedAt.timeIntervalSince1970), (0...10_800).contains(remainingSeconds),
              accumulatedSeconds.isFinite, (0...6_000_000).contains(accumulatedSeconds),
              (0...90).contains(recommendationMinutes ?? 0),
              recommendationDeferredUntil.map({ (0...4_102_444_800).contains($0.timeIntervalSince1970) }) ?? true,
              recommendedBreakMinutes.map({ isBreak && [10, 15].contains($0) }) ?? true,
              acceptedCommandIDs.count <= 128, Set(acceptedCommandIDs).count == acceptedCommandIDs.count,
              detail.map({ $0.id == id && $0.notes.utf8.count <= 32_768
                  && TitleValidation.isValidArchiveOptional($0.categoryName)
                  && TitleValidation.isValidArchiveOptional($0.activityName) }) ?? true else { throw SharedFocusError.invalid }
        try plan?.validate()
        guard organization.map({ $0.sessionID == id && TitleValidation.isValidArchiveOptional($0.projectName) }) ?? true else { throw SharedFocusError.invalid }
        if phase == .focusing {
            guard let deadline, let segmentStartedAt, deadline >= segmentStartedAt,
                  (0...4_102_444_800).contains(deadline.timeIntervalSince1970),
                  (0...4_102_444_800).contains(segmentStartedAt.timeIntervalSince1970), segmentStartedAt >= startedAt,
                  deadline.timeIntervalSince(segmentStartedAt) <= 6_010_800,
                  completedAt == nil else { throw SharedFocusError.invalid }
        } else {
            guard deadline == nil && segmentStartedAt == nil else { throw SharedFocusError.invalid }
            if terminal {
                guard let completedAt, completedAt.timeIntervalSince1970.isFinite,
                      completedAt >= startedAt, (0...4_102_444_800).contains(completedAt.timeIntervalSince1970), remainingSeconds == 0 else { throw SharedFocusError.invalid }
            } else if remainingSeconds <= 0 || completedAt != nil { throw SharedFocusError.invalid }
        }
    }

    static func start(id: UUID = UUID(), originID: UUID, device: String, title: String,
                      minutes: Int, commandID: UUID, serverNow: Date,
                      detail: WorkspaceArchive.Detail? = nil, organization: SessionOrganizationSnapshot? = nil,
                      plan: SharedFocusPlan? = nil, prepared: Bool = false, previous: Self? = nil) throws -> Self {
        guard (1...180).contains(minutes) else { throw SharedFocusError.invalid }
        let title = try TitleValidation.validateRequired(title).get()
        var state = Self(id: id, originID: originID, originDevice: device, title: title,
                         startedAt: serverNow, remainingSeconds: minutes * 60,
                         deadline: serverNow.addingTimeInterval(Double(minutes * 60)),
                         segmentStartedAt: serverNow, acceptedCommandIDs: [commandID], detail: detail)
        state.detail?.id = id
        state.organization = organization
        state.plan = plan; state.nextID = UUID()
        state.recommendationMinutes = previous?.recommendationMinutes
        state.recommendationDeferredUntil = previous?.recommendationDeferredUntil
        if prepared { state.phase = .prepared; state.deadline = nil; state.segmentStartedAt = nil }
        try state.validate()
        return state
    }

    func remaining(at serverNow: Date) -> Int {
        guard phase == .focusing, let deadline else { return remainingSeconds }
        return max(0, min(10_800, Int(ceil(deadline.timeIntervalSince(serverNow)))))
    }

    func focusedSeconds(at serverNow: Date) -> Double {
        accumulatedSeconds + (segmentStartedAt.map {
            max(0, min(serverNow, deadline ?? serverNow).timeIntervalSince($0))
        } ?? 0)
    }

    var completionMinutes: Int? {
        guard phase == .completed, !isBreak else { return nil }
        return max(1, Int(ceil(accumulatedSeconds / 60)))
    }

    static func decode(_ data: Data) throws -> Self {
        guard data.count <= 131_072 else { throw SharedFocusError.invalid }
        let value = try JSONDecoder().decode(Self.self, from: data)
        try value.validate()
        return value
    }

    /// The CAS caller must write the result and its completion receipt atomically.
    func applying(_ command: SharedFocusCommand, serverNow: Date) throws -> Self {
        try validate()
        guard command.sessionID == id else { throw SharedFocusError.staleSession }
        if acceptedCommandIDs.contains(command.id) { return self }
        guard command.expectedRevision == revision else { throw SharedFocusError.conflict }
        guard (0...4_102_444_800).contains(serverNow.timeIntervalSince1970), serverNow >= startedAt,
              segmentStartedAt.map({ serverNow >= $0 }) ?? true else { throw SharedFocusError.staleCommand }
        if command.action.isRecommendation {
            return try applyingRecommendation(command, serverNow: serverNow)
        }
        guard !terminal else { throw SharedFocusError.staleCommand }
        var result = self
        let liveRemaining = remaining(at: serverNow)
        // A late pause/adjustment cannot resurrect a finished interval.
        if phase == .focusing && liveRemaining == 0 {
            result.accumulatedSeconds = focusedSeconds(at: serverNow)
            result.phase = .completed; result.completedAt = deadline
            result.remainingSeconds = 0; result.deadline = nil; result.segmentStartedAt = nil
        } else {
            switch command.action {
            case .pause:
                guard phase == .focusing else { throw SharedFocusError.notApplicable }
                result.accumulatedSeconds = focusedSeconds(at: serverNow)
                result.remainingSeconds = liveRemaining
                result.phase = .paused; result.deadline = nil; result.segmentStartedAt = nil
            case .resume:
                guard phase == .paused || phase == .prepared else { throw SharedFocusError.notApplicable }
                if phase == .prepared { result.startedAt = serverNow }
                result.phase = .focusing
                result.deadline = serverNow.addingTimeInterval(Double(remainingSeconds))
                result.segmentStartedAt = serverNow
            case .addFive, .removeFive:
                let delta = command.action == .addFive ? 300 : -300
                guard delta > 0 ? liveRemaining > 0 && liveRemaining <= 10_500 : liveRemaining > 300 else {
                    throw SharedFocusError.notApplicable
                }
                result.remainingSeconds = liveRemaining + delta
                if let deadline { result.deadline = deadline.addingTimeInterval(Double(delta)) }
            case .setPausedFocusDuration:
                guard phase == .paused, !isBreak, let minutes = command.minutes,
                      (1...180).contains(minutes) else { throw SharedFocusError.notApplicable }
                result.remainingSeconds = minutes * 60
            case .updateDetail:
                guard !isBreak, let detail = command.detail, detail.id == id else { throw SharedFocusError.invalid }
                var updated = result.detail ?? .init(id: id)
                updated.notes = detail.notes
                updated.activityID = detail.activityID; updated.activityName = detail.activityName
                updated.categoryID = detail.categoryID; updated.categoryName = detail.categoryName
                result.detail = updated
            case .prepareFocus:
                guard isBreak, phase == .prepared else { throw SharedFocusError.notApplicable }
                result.plan?.autoStartFocus = false
                result.phase = .completed; result.completedAt = serverNow
                result.remainingSeconds = 0; result.deadline = nil; result.segmentStartedAt = nil
            case .finish:
                result.accumulatedSeconds = focusedSeconds(at: serverNow)
                result.phase = .completed; result.completedAt = serverNow
                result.remainingSeconds = 0; result.deadline = nil; result.segmentStartedAt = nil
            case .abandon:
                result.accumulatedSeconds = focusedSeconds(at: serverNow)
                result.phase = .abandoned; result.completedAt = serverNow
                result.remainingSeconds = 0; result.deadline = nil; result.segmentStartedAt = nil
            case .reconcile, .deferRecommendation, .recommendedBreak10, .recommendedBreak15:
                throw SharedFocusError.notApplicable
            }
        }
        result.revision += 1
        if let minutes = result.completionMinutes {
            result.recommendationMinutes = min(90, (recommendationMinutes ?? 0) + minutes)
        }
        result.acceptedCommandIDs = Array((acceptedCommandIDs + [command.id]).suffix(128))
        try result.validate()
        return result
    }

    private func applyingRecommendation(_ command: SharedFocusCommand, serverNow: Date) throws -> Self {
        guard recommendsBreak(at: serverNow) else { throw SharedFocusError.notApplicable }
        var result = self
        if command.action == .deferRecommendation {
            result.recommendationDeferredUntil = serverNow.addingTimeInterval(15 * 60)
        } else {
            let minutes = command.action == .recommendedBreak10 ? 10 : 15
            if terminal {
                var breakPlan = plan
                breakPlan?.isBreak = true
                guard let breakPlan else { throw SharedFocusError.notApplicable }
                let attribution = organization.map {
                    SessionOrganizationSnapshot(sessionID: command.id, taskID: $0.taskID, projectID: $0.projectID, projectName: $0.projectName)
                }
                result = try Self.start(id: command.id, originID: originID, device: originDevice, title: title,
                                        minutes: minutes, commandID: command.id, serverNow: serverNow,
                                        detail: detail, organization: attribution, plan: breakPlan, previous: self)
            } else {
                result.phase = .focusing
                result.startedAt = serverNow
                result.segmentStartedAt = serverNow
                result.remainingSeconds = minutes * 60
                result.deadline = serverNow.addingTimeInterval(Double(minutes * 60))
            }
            result.recommendedBreakMinutes = minutes
            result.recommendationMinutes = 0
            result.recommendationDeferredUntil = nil
        }
        if result.id == id {
            result.revision += 1
            result.acceptedCommandIDs = Array((acceptedCommandIDs + [command.id]).suffix(128))
        }
        try result.validate()
        return result
    }
}

nonisolated struct SharedFocusCommand: Codable, Equatable, Sendable {
    enum Action: String, Codable, Sendable {
        case pause, resume, addFive, removeFive, finish, abandon, reconcile, prepareFocus, updateDetail
        case deferRecommendation, recommendedBreak10, recommendedBreak15
        case setPausedFocusDuration

        var isRecommendation: Bool {
            self == .deferRecommendation || self == .recommendedBreak10 || self == .recommendedBreak15
        }
    }
    let id: UUID
    let sessionID: UUID
    let expectedRevision: Int64
    let action: Action
    var detail: WorkspaceArchive.Detail?
    var minutes: Int?
}

nonisolated enum SharedFocusError: Error, Equatable, Sendable {
    case invalid, staleSession, staleCommand, conflict, notApplicable, unavailable, accountChanged, uncertainClock
}

/// Captured on explicit start. Successors use this plan, never another device's current preferences.
nonisolated struct SharedFocusPlan: Codable, Equatable, Sendable {
    var focusMinutes: Int
    var breakMinutes: Int
    var longBreakMinutes: Int
    var sessionsBeforeLongBreak: Int
    var cyclesEnabled: Bool
    var autoStartBreak: Bool
    var autoStartFocus: Bool
    var progress = 0
    var isBreak = false
    var calendarOwnerID: UUID?
    var calendarIdentifier: String?

    func validate() throws {
        guard (1...180).contains(focusMinutes), (1...30).contains(breakMinutes),
              (1...60).contains(longBreakMinutes), (1...12).contains(sessionsBeforeLongBreak),
              (0..<sessionsBeforeLongBreak).contains(progress) else { throw SharedFocusError.invalid }
    }

    var duration: Int {
        isBreak ? (cyclesEnabled && progress == 0 ? longBreakMinutes : breakMinutes) : focusMinutes
    }

    func successor() -> Self? {
        var next = self
        if isBreak {
            guard autoStartFocus else { return nil }
            next.isBreak = false
        } else {
            next.isBreak = true
            next.progress = cyclesEnabled ? (progress + 1) % sessionsBeforeLongBreak : 0
        }
        return next
    }
}

// Keep recoverable network/authority failures understandable in every command surface.
extension SharedFocusError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .unavailable: String(localized: "Impossible de démarrer la session commune avant confirmation de son état iCloud. Réessayez après la vérification ; aucune attribution locale n’a été créée.")
        case .conflict, .staleSession, .staleCommand, .notApplicable:
            String(localized: "La session a changé. Actualisez son état avant de renouveler la commande.")
        case .accountChanged: String(localized: "Compte iCloud modifié. Réactivez iCloud pour ce compte.")
        case .uncertainClock: String(localized: "L’heure iCloud doit être vérifiée avant cette commande.")
        case .invalid: String(localized: "Les informations de la session ne sont pas valides.")
        }
    }
}
