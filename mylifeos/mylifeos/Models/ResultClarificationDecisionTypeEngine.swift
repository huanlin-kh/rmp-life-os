//
//  ResultClarificationDecisionTypeEngine.swift
//  mylifeos
//
//  RMP Decision Type Engine V1 — 核心决策层。
//  结构特征识别 → Decision Type → 问题生成。案例库不参与决策。
//

import Foundation

enum ResultClarificationDecisionTypeEngine {

    enum DecisionType: String, Codable, Equatable {
        case clarify = "DT1_Clarify"
        case purpose = "DT2_Purpose"
        case split = "DT3_Split"
        case component = "DT4_Component"
        case repair = "DT5_Repair"
        case state = "DT6_State"
        case identity = "DT7_Identity"
        case outcome = "DT8_Outcome"
    }

    struct Resolution: Equatable {
        let type: DecisionType
        let anchorKey: String?
        let reason: String
        let structuralProfile: ResultClarificationStructuralFeatureEngine.Profile?
    }

    private static let executionMarkers = ResultClarificationProgressRuleEngine.executionForbiddenInProgress + [
        "服务定位", "学习计划", "复盘", "打卡", "话术", "执行路径",
    ]

    // MARK: - Public

    /// 结构特征 → Decision Type（主入口）
    static func resolve(
        currentNode: String,
        context: ResultClarificationNextStepMap.FollowUpContext? = nil
    ) -> Resolution {
        let text = currentNode.trimmingCharacters(in: .whitespacesAndNewlines)
        let corpus = text.lowercased()
        let ctx = context ?? ResultClarificationNextStepMap.FollowUpContext(initialWish: text)

        let profile = ResultClarificationStructuralFeatureEngine.detect(userInput: text)
        var structuralType = ResultClarificationStructuralFeatureEngine.mapToDecisionType(profile)

        if structuralType == .outcome,
           !GoalClarificationStopGate.passesResultSentenceGate(currentNode: text) {
            structuralType = .clarify
        }

        if structuralType == .outcome,
           GoalClarificationStopGate.passesResultSentenceGate(currentNode: text) {
            return Resolution(
                type: .outcome,
                anchorKey: text,
                reason: "结构：\(profile.primary.rawValue) → OUTCOME",
                structuralProfile: profile
            )
        }

        if isExecutionOnly(corpus) {
            structuralType = .purpose
        }

        // 路径上下文：沿已选节点继续
        let pathKey = ResultClarificationProgressRuleEngine.lookupKey(from: ctx)
        if !pathKey.isEmpty && pathKey != text,
           let pathPlan = ResultClarificationProgressRuleEngine.planStep(context: ctx) {
            let pathType = inferTypeFromPlan(pathPlan.outputMode)
            return Resolution(
                type: pathType,
                anchorKey: pathKey,
                reason: "路径推进：\(pathPlan.outputMode.rawValue)",
                structuralProfile: profile
            )
        }

        let anchorKey = resolveAnchorKey(for: structuralType, text: text, profile: profile)

        if structuralType == .component,
           let key = ResultClarificationProgressRuleEngine.componentAnchorKey(from: text) {
            return Resolution(
                type: .component,
                anchorKey: key,
                reason: "结构：身份词 → COMPONENT（\(profile.reason)）",
                structuralProfile: profile
            )
        }

        if structuralType == .split,
           let key = ResultClarificationProgressRuleEngine.splitAnchorKey(from: text) {
            return Resolution(
                type: .split,
                anchorKey: key,
                reason: "结构：方向 → SPLIT（\(profile.reason)）",
                structuralProfile: profile
            )
        }

        return Resolution(
            type: structuralType,
            anchorKey: anchorKey ?? text,
            reason: "结构：\(profile.primary.rawValue) → \(ResultClarificationStructuralFeatureEngine.decisionTypeLabel(structuralType))（\(profile.reason)）",
            structuralProfile: profile
        )
    }

    static func questionTemplate(for type: DecisionType, label: String) -> String {
        let subject = label.isEmpty ? "这个" : "「\(label)」"
        switch type {
        case .clarify:
            return "当你说\(subject)时，你更接近："
        case .purpose:
            return "你想通过\(subject)获得什么结果？"
        case .split:
            return "从\(subject)继续，你更接近哪一种路线？"
        case .component:
            return "请确认\(subject)的目标组成是否完整。"
        case .repair:
            return "你现在更缺的是："
        case .state:
            return "当你说\(subject)时，你更接近哪一种期望状态？"
        case .identity:
            return "成为\(subject)之后，你更想先达成哪一种结果？"
        case .outcome:
            return "结果澄清完成。我理解你的目标是：\(label)"
        }
    }

    static func mapToOutputMode(_ type: DecisionType) -> ResultClarificationProgressRuleEngine.OutputMode {
        switch type {
        case .clarify: return .visionInterpretation
        case .purpose: return .methodToResult
        case .split: return .directionBranch
        case .component: return .componentConfirm
        case .repair: return .problemToRepair
        case .state: return .emotionToState
        case .identity: return .identityConvergence
        case .outcome: return .resultStandard
        }
    }

    // MARK: - Private

    private static func resolveAnchorKey(
        for type: DecisionType,
        text: String,
        profile: ResultClarificationStructuralFeatureEngine.Profile
    ) -> String? {
        switch type {
        case .clarify:
            return ResultClarificationProgressRuleEngine.visionAnchorKey(from: text) ?? profile.normalizedText
        case .purpose:
            return ResultClarificationProgressRuleEngine.methodAnchorKey(from: text) ?? profile.normalizedText
        case .repair:
            return ResultClarificationProgressRuleEngine.problemAnchorKey(from: text) ?? profile.normalizedText
        case .state:
            return ResultClarificationProgressRuleEngine.emotionAnchorKey(from: text) ?? profile.normalizedText
        case .identity:
            return ResultClarificationProgressRuleEngine.identityAnchorKey(from: text) ?? profile.normalizedText
        case .split, .component, .outcome:
            return profile.normalizedText
        }
    }

    private static func inferTypeFromPlan(
        _ mode: ResultClarificationProgressRuleEngine.OutputMode
    ) -> DecisionType {
        switch mode {
        case .visionInterpretation: return .clarify
        case .methodToResult: return .purpose
        case .directionBranch, .targetDirection: return .split
        case .componentConfirm: return .component
        case .problemToRepair: return .repair
        case .emotionToState: return .state
        case .identityConvergence: return .identity
        case .resultStandard: return .outcome
        }
    }

    private static func isExecutionOnly(_ corpus: String) -> Bool {
        executionMarkers.contains { corpus.contains($0.lowercased()) }
            && !corpus.contains("月入") && !corpus.contains("万") && !corpus.contains("客户")
            && !corpus.contains("付费")
    }
}
