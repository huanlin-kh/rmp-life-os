import Foundation

enum PlanningApplicationContractVersion: String, Codable, Equatable, Sendable {
    case v1 = "1.0.0"
}

struct PlanningIntent: Codable, Equatable, Sendable {
    enum Kind: String, Codable, Equatable, Sendable {
        case startPlanning
        case submitGoal
        case resumePlanning
    }

    let version: PlanningApplicationContractVersion
    let requestId: String
    let kind: Kind
    let goalText: String?
    let goalId: String?

    private enum CodingKeys: String, CodingKey {
        case version
        case requestId
        case kind
        case goalText
        case goalId
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        version = try container.decode(PlanningApplicationContractVersion.self, forKey: .version)
        requestId = try container.decodeNonEmptyString(forKey: .requestId)
        kind = try container.decode(Kind.self, forKey: .kind)

        switch kind {
        case .startPlanning:
            guard !container.contains(.goalText), !container.contains(.goalId) else {
                throw DecodingError.dataCorruptedError(forKey: .kind, in: container, debugDescription: "startPlanning has no payload")
            }
            goalText = nil
            goalId = nil
        case .submitGoal:
            guard !container.contains(.goalId) else {
                throw DecodingError.dataCorruptedError(forKey: .kind, in: container, debugDescription: "submitGoal cannot contain goalId")
            }
            goalText = try container.decodeNonEmptyString(forKey: .goalText)
            goalId = nil
        case .resumePlanning:
            guard !container.contains(.goalText) else {
                throw DecodingError.dataCorruptedError(forKey: .kind, in: container, debugDescription: "resumePlanning cannot contain goalText")
            }
            goalText = nil
            goalId = try container.decodeNonEmptyString(forKey: .goalId)
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(version, forKey: .version)
        try container.encode(requestId, forKey: .requestId)
        try container.encode(kind, forKey: .kind)

        switch kind {
        case .startPlanning:
            break
        case .submitGoal:
            try container.encode(goalText, forKey: .goalText)
        case .resumePlanning:
            try container.encode(goalId, forKey: .goalId)
        }
    }
}

struct PlanningQuery: Codable, Equatable, Sendable {
    enum Effect: String, Codable, Equatable, Sendable {
        case read
    }

    enum Kind: String, Codable, Equatable, Sendable {
        case getPlanningState
        case getViewState
    }

    let version: PlanningApplicationContractVersion
    let requestId: String
    let effect: Effect
    let kind: Kind
    let goalId: String?

    private enum CodingKeys: String, CodingKey {
        case version
        case requestId
        case effect
        case kind
        case goalId
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        version = try container.decode(PlanningApplicationContractVersion.self, forKey: .version)
        requestId = try container.decodeNonEmptyString(forKey: .requestId)
        effect = try container.decode(Effect.self, forKey: .effect)
        kind = try container.decode(Kind.self, forKey: .kind)
        goalId = try container.decodeIfPresent(String.self, forKey: .goalId)

        if let goalId, goalId.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw DecodingError.dataCorruptedError(forKey: .goalId, in: container, debugDescription: "goalId must not be empty")
        }
    }
}

enum PlanningViewStatus: String, Codable, Equatable, Sendable {
    case idle
    case collectingGoal
    case planning
    case ready
    case unavailable
    case failed
}

enum PlanningAvailableAction: String, Codable, Equatable, Sendable {
    case startPlanning
    case submitGoal
    case resumePlanning
}

struct PlanningGoalSummary: Codable, Equatable, Sendable {
    let id: String
    let title: String
}

struct PlanningViewState: Codable, Equatable, Sendable {
    let status: PlanningViewStatus
    let title: String
    let message: String?
    let availableActions: [PlanningAvailableAction]
    let goal: PlanningGoalSummary?
}

struct PlanningPublicError: Codable, Equatable, Sendable {
    let code: String
    let message: String
    let retryable: Bool
}

enum PlanningQueryResult: Codable, Equatable, Sendable {
    enum Kind: String, Codable, Equatable, Sendable {
        case success
        case loading
        case empty
        case failure
    }

    case success(PlanningViewState)
    case loading(requestId: String)
    case empty(reason: String)
    case failure(PlanningPublicError)

    private enum CodingKeys: String, CodingKey {
        case version
        case kind
        case value
        case requestId
        case reason
        case error
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        _ = try container.decode(PlanningApplicationContractVersion.self, forKey: .version)
        let kind = try container.decode(Kind.self, forKey: .kind)

        switch kind {
        case .success:
            self = .success(try container.decode(PlanningViewState.self, forKey: .value))
        case .loading:
            self = .loading(requestId: try container.decodeNonEmptyString(forKey: .requestId))
        case .empty:
            self = .empty(reason: try container.decodeNonEmptyString(forKey: .reason))
        case .failure:
            self = .failure(try container.decode(PlanningPublicError.self, forKey: .error))
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(PlanningApplicationContractVersion.v1, forKey: .version)

        switch self {
        case .success(let value):
            try container.encode(Kind.success, forKey: .kind)
            try container.encode(value, forKey: .value)
        case .loading(let requestId):
            try container.encode(Kind.loading, forKey: .kind)
            try container.encode(requestId, forKey: .requestId)
        case .empty(let reason):
            try container.encode(Kind.empty, forKey: .kind)
            try container.encode(reason, forKey: .reason)
        case .failure(let error):
            try container.encode(Kind.failure, forKey: .kind)
            try container.encode(error, forKey: .error)
        }
    }
}

private extension KeyedDecodingContainer {
    func decodeNonEmptyString(forKey key: Key) throws -> String {
        let value = try decode(String.self, forKey: key)
        guard !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw DecodingError.dataCorruptedError(forKey: key, in: self, debugDescription: "Value must not be empty")
        }
        return value
    }
}
