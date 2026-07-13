//
//  ResultClarificationStructuralFeatureEngine.swift
//  mylifeos
//
//  结构特征识别层：案例库只负责识别领域；下一问必须由结构特征 → Decision Type 决定。
//

import Foundation

enum ResultClarificationStructuralFeatureEngine {

    /// 六类结构特征词（识别层）
    enum FeatureKind: String, Codable, Equatable, CaseIterable {
        case vision = "愿景词"
        case behavior = "行为词"
        case problem = "问题词"
        case identity = "身份词"
        case emotion = "情绪词"
        case result = "结果词"
    }

    struct Profile: Equatable {
        let primary: FeatureKind
        let matchedSignals: [String]
        let normalizedText: String
        let reason: String
    }

    static let structuralPipelinePrompt = ResultClarificationTurnPlanner.pipelineOverviewPrompt

    // MARK: - Public

    static func detect(userInput: String) -> Profile {
        let detection = ResultClarificationStructureDetector.detect(userInput: userInput)
        let kind = mapObstacle(detection.structureObstacle)
        return Profile(
            primary: kind,
            matchedSignals: [detection.structureObstacle.rawValue],
            normalizedText: stripped(userInput),
            reason: detection.reason
        )
    }

    private static func mapObstacle(
        _ obstacle: ResultClarificationStructureDetector.StructureObstacle
    ) -> FeatureKind {
        switch obstacle {
        case .tooAbstract: return .vision
        case .onlyMethod: return .behavior
        case .onlyProblem: return .problem
        case .onlyIdentity: return .identity
        case .onlyEmotion: return .emotion
        case .validOutcome: return .result
        }
    }

    private static func mapStructureType(
        _ type: ResultClarificationStructureDetector.StructureType
    ) -> FeatureKind {
        mapObstacle(ResultClarificationStructureDetector.mapStructureTypeToObstacle(type))
    }

    /// 结构特征 → Decision Type（委托 Decision Mode Engine）
    static func mapToDecisionType(_ profile: Profile) -> ResultClarificationDecisionTypeEngine.DecisionType {
        let structureType: ResultClarificationStructureDetector.StructureType = switch profile.primary {
        case .vision: .vision
        case .behavior: .method
        case .problem: .problem
        case .identity: .identity
        case .emotion: .emotion
        case .result: .outcome
        }
        let mode = ResultClarificationDecisionModeEngine.mapStructureType(structureType)
        return ResultClarificationDecisionModeEngine.toDecisionType(mode, userInput: profile.normalizedText)
    }

    static func decisionTypeLabel(_ type: ResultClarificationDecisionTypeEngine.DecisionType) -> String {
        switch type {
        case .clarify: return "CLARIFY"
        case .purpose: return "PURPOSE"
        case .split: return "SPLIT"
        case .component: return "COMPONENT"
        case .repair: return "REPAIR"
        case .state: return "STATE"
        case .identity: return "IDENTITY"
        case .outcome: return "OUTCOME"
        }
    }

    private static func stripped(_ text: String) -> String {
        var s = text.trimmingCharacters(in: .whitespacesAndNewlines)
        for prefix in ["我要", "我想", "想要", "希望", "目标是", "计划"] {
            if s.hasPrefix(prefix) {
                s = String(s.dropFirst(prefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
                break
            }
        }
        return s
    }
}
