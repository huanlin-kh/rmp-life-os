//
//  RMPStateModels.swift
//  mylifeos
//
//  RMP Core 契约 — 与 rmp-core/shared-types/rmp-state.ts 对齐
//

import Foundation

/// 与 TypeScript `RMPDomain` 对齐
enum RMPDomainId: String, Codable, CaseIterable, Equatable {
    case wealthIncome = "wealth_income"
    case jobHunting = "job_hunting"
    case startupCareer = "startup_career"
    case healthManagement = "health_management"
    case appearance = "appearance"
    case relationship = "relationship"
    case socialConnection = "social_connection"
    case discipline = "discipline"
    case lifeDirection = "life_direction"
}

/// 与 TypeScript `RMPStage` 对齐
enum RMPStageId: String, Codable, Equatable {
    case goalIdentity = "goal_identity"
    case resultClarification = "result_clarification"
    case verificationGoal = "verification_goal"
    case position = "position"
    case blueprint = "blueprint"
    case action = "action"
    case complete = "complete"
}

struct RMPPositionSnapshot: Codable, Equatable {
    var stageIndex: Int
    var label: String
    var reason: String?
}

/// 与 Swift `BlueprintPresentationDTO` / TS `BlueprintSnapshot` 对齐
struct RMPBlueprintSnapshot: Codable, Equatable {
    var goalResult: String
    var verificationGoal: String
    var currentPosition: String
    var positionReason: String
    var currentGap: String
    var evidenceStages: [String]
    var currentEvidenceGate: String
    var keySteps: [String]
    var firstFlag: String
    var causalReason: String
    var newEvidenceAfterDone: String
    var riskPrediction: String
    var routeAdjustment: String
    var gateStateChange: String
}

struct RMPActionSnapshot: Codable, Equatable {
    var title: String
    var completionStandard: String
    var estimatedMinutes: Int
    var causalReason: String
    var evidenceGained: String
}

/// RMP Core 验证目标三档快照（与 RMPCoreVerificationGoal.TierSet 对齐）
struct RMPVerificationTierSnapshot: Codable, Equatable {
    var conservative: String
    var standard: String
    var aggressive: String
    var goalType: String
    var whyReasons: [String]
}

/// 统一状态 — 模块只读 state、只返回 patch
struct RMPState: Codable, Equatable {
    var goalId: String?
    var domain: RMPDomainId?
    var rawInput: String?
    var normalizedGoal: String?
    var result: String?
    var resultId: String?
    var verificationGoal: String?
    var currentStage: RMPStageId
    var currentPosition: RMPPositionSnapshot?
    var blueprint: RMPBlueprintSnapshot?
    var action: RMPActionSnapshot?

    static var empty: RMPState {
        RMPState(
            goalId: nil,
            domain: nil,
            rawInput: nil,
            normalizedGoal: nil,
            result: nil,
            resultId: nil,
            verificationGoal: nil,
            currentStage: .goalIdentity,
            currentPosition: nil,
            blueprint: nil,
            action: nil
        )
    }

    func applying(patch: RMPStatePatch) -> RMPState {
        var next = self
        if let goalId = patch.goalId { next.goalId = goalId }
        if let domain = patch.domain { next.domain = domain }
        if let rawInput = patch.rawInput { next.rawInput = rawInput }
        if let normalizedGoal = patch.normalizedGoal { next.normalizedGoal = normalizedGoal }
        if let result = patch.result { next.result = result }
        if let resultId = patch.resultId { next.resultId = resultId }
        if let verificationGoal = patch.verificationGoal { next.verificationGoal = verificationGoal }
        if let currentStage = patch.currentStage { next.currentStage = currentStage }
        if let currentPosition = patch.currentPosition { next.currentPosition = currentPosition }
        if let blueprint = patch.blueprint { next.blueprint = blueprint }
        if let action = patch.action { next.action = action }
        return next
    }
}

/// 模块返回的 partial update
struct RMPStatePatch: Equatable {
    var goalId: String?
    var domain: RMPDomainId?
    var rawInput: String?
    var normalizedGoal: String?
    var result: String?
    var resultId: String?
    var verificationGoal: String?
    var currentStage: RMPStageId?
    var currentPosition: RMPPositionSnapshot?
    var blueprint: RMPBlueprintSnapshot?
    var action: RMPActionSnapshot?
}

extension ResultClarificationResultLibraryV1.IntentDomain {
    var rmpDomainId: RMPDomainId {
        switch self {
        case .wealthIncome: return .wealthIncome
        case .jobHunting: return .jobHunting
        case .startupCareer: return .startupCareer
        case .healthManagement: return .healthManagement
        case .appearance: return .appearance
        case .relationship: return .relationship
        case .socialConnection: return .socialConnection
        case .discipline: return .discipline
        case .lifeDirection: return .lifeDirection
        }
    }
}
