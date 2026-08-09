import Foundation

enum PlanningEntryRejectionReason: String, Codable, Equatable, Sendable {
    case invalidContract = "invalid_contract"
    case duplicateRequest = "duplicate_request"
}

enum PlanningEntryAuthorizationResult: Codable, Equatable, Sendable {
    private enum Status: String, Codable {
        case authorized
        case rejected
        case unavailable
    }

    private enum Reason: String, Codable {
        case startPlanningEntryAuthorized = "start_planning_entry_authorized"
        case planningUnavailable = "planning_unavailable"
    }

    private enum CodingKeys: String, CodingKey {
        case boundaryVersion
        case status
        case requestId
        case intentKind
        case reason
    }

    case authorized(requestId: String)
    case rejected(requestId: String, reason: PlanningEntryRejectionReason)
    case unavailable(requestId: String, intentKind: PlanningIntent.Kind)

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        guard try container.decode(String.self, forKey: .boundaryVersion) == "1.0.0" else {
            throw DecodingError.dataCorruptedError(
                forKey: .boundaryVersion,
                in: container,
                debugDescription: "Unsupported planning entry boundary version"
            )
        }

        let requestId = try container.decode(String.self, forKey: .requestId)
        guard !requestId.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw DecodingError.dataCorruptedError(
                forKey: .requestId,
                in: container,
                debugDescription: "requestId must not be empty"
            )
        }

        switch try container.decode(Status.self, forKey: .status) {
        case .authorized:
            guard
                try container.decode(PlanningIntent.Kind.self, forKey: .intentKind) == .startPlanning,
                try container.decode(Reason.self, forKey: .reason) == .startPlanningEntryAuthorized
            else {
                throw DecodingError.dataCorruptedError(
                    forKey: .status,
                    in: container,
                    debugDescription: "Invalid authorized entry result"
                )
            }
            self = .authorized(requestId: requestId)
        case .rejected:
            self = .rejected(
                requestId: requestId,
                reason: try container.decode(PlanningEntryRejectionReason.self, forKey: .reason)
            )
        case .unavailable:
            let intentKind = try container.decode(PlanningIntent.Kind.self, forKey: .intentKind)
            guard
                intentKind == .submitGoal || intentKind == .resumePlanning,
                try container.decode(Reason.self, forKey: .reason) == .planningUnavailable
            else {
                throw DecodingError.dataCorruptedError(
                    forKey: .status,
                    in: container,
                    debugDescription: "Invalid unavailable entry result"
                )
            }
            self = .unavailable(requestId: requestId, intentKind: intentKind)
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode("1.0.0", forKey: .boundaryVersion)

        switch self {
        case .authorized(let requestId):
            try container.encode(Status.authorized, forKey: .status)
            try container.encode(requestId, forKey: .requestId)
            try container.encode(PlanningIntent.Kind.startPlanning, forKey: .intentKind)
            try container.encode(Reason.startPlanningEntryAuthorized, forKey: .reason)
        case .rejected(let requestId, let reason):
            try container.encode(Status.rejected, forKey: .status)
            try container.encode(requestId, forKey: .requestId)
            try container.encode(reason, forKey: .reason)
        case .unavailable(let requestId, let intentKind):
            try container.encode(Status.unavailable, forKey: .status)
            try container.encode(requestId, forKey: .requestId)
            try container.encode(intentKind, forKey: .intentKind)
            try container.encode(Reason.planningUnavailable, forKey: .reason)
        }
    }
}
