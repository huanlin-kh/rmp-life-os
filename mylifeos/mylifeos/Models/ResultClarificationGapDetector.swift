//
//  ResultClarificationGapDetector.swift
//  mylifeos
//
//  Information Gap Detector：判断当前 Goal Schema 还缺什么 slot。
//  一次只补一个缺口（primaryGap = gaps.first）。
//

import Foundation

enum ResultClarificationGapDetector {

    typealias Goal = ResultClarificationGoalSchema.Goal
    typealias InformationGap = ResultClarificationGoalSchema.InformationGap
    typealias GapDetection = ResultClarificationGoalSchema.GapDetection

    // MARK: - Public

    static func detect(goal: Goal, isRecoveryInput: Bool = false) -> GapDetection {
        if isRecoveryInput {
            return GapDetection(
                goal: goal,
                primaryGap: .recovery,
                allGaps: [.recovery],
                canConverge: false,
                reason: "Recovery：留在当前节点重新生成候选"
            )
        }

        guard let ontology = goal.ontology else {
            return GapDetection(
                goal: goal,
                primaryGap: .definition,
                allGaps: [.definition],
                canConverge: false,
                reason: "Ontology 未设定"
            )
        }

        let gaps = orderedGaps(for: ontology, goal: goal)
        let canConverge = gaps.isEmpty && isSchemaComplete(goal: goal, ontology: ontology)
        return GapDetection(
            goal: goal,
            primaryGap: gaps.first,
            allGaps: gaps,
            canConverge: canConverge,
            reason: gaps.isEmpty ? "schema 齐备" : "缺失 \(gaps.first!.rawValue)"
        )
    }

    static func isRecoveryInput(_ text: String) -> Bool {
        let corpus = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return ["不知道", "不清楚", "不确定", "都不是", "以上都不是", "帮我选", "不对", "不是这个"]
            .contains { corpus.contains($0) }
    }

    /// 从用户输入一步完成：Ontology 已由外部判定时填充 schema 并检测缺口
    static func detectFromInput(
        userInput: String,
        ontology: ResultClarificationGoalOntology.Kind
    ) -> GapDetection {
        var goal = ResultClarificationGoalSchema.Goal.bootstrap(from: userInput, ontology: ontology)
        goal.ontology = ontology
        return detect(goal: goal, isRecoveryInput: isRecoveryInput(userInput))
    }

    // MARK: - Gap ordering per ontology

    private static func orderedGaps(
        for ontology: ResultClarificationGoalOntology.Kind,
        goal: Goal
    ) -> [InformationGap] {
        let chain: [InformationGap]
        switch ontology {
        case .vision:
            chain = [.definition, .direction, .result, .verification]
        case .identity:
            chain = [.components, .result, .verification]
        case .state:
            chain = [.definition, .result, .verification]
        case .method:
            chain = methodGapChain(for: goal)
        case .problem:
            chain = [.repairGoal, .result, .verification]
        case .result:
            chain = [.verification]
        case .relationship:
            chain = [.result, .verification]
        case .value:
            chain = [.definition, .result, .verification]
        }

        return chain.filter { isGapOpen($0, goal: goal, ontology: ontology) }
    }

    /// 考公/考研等已有明确路径标签时，优先补 direction 而非 purpose
    private static func methodGapChain(for goal: Goal) -> [InformationGap] {
        let target = (goal.target ?? goal.rawInput).lowercased()
        let examTargets = ["考公", "考研", "考编", "国考", "省考", "事业编", "选调"]
        if examTargets.contains(where: { target.contains($0) }) {
            return [.direction, .purpose, .result, .verification]
        }
        return [.purpose, .result, .verification]
    }

    private static func isGapOpen(
        _ gap: InformationGap,
        goal: Goal,
        ontology: ResultClarificationGoalOntology.Kind
    ) -> Bool {
        switch gap {
        case .definition:
            return goal.definition == nil
        case .purpose:
            return goal.purpose == nil
        case .direction:
            return goal.direction == nil && needsDirection(goal: goal, ontology: ontology)
        case .components:
            return !goal.componentsConfirmed
                && (ResultClarificationGoalSchema.isComponentTarget(goal.target ?? goal.rawInput)
                    || ontology == .identity)
        case .repairGoal:
            return goal.repairGoal == nil
        case .result:
            return goal.result == nil && needsResult(goal: goal, ontology: ontology)
        case .verification:
            return !verificationComplete(goal: goal)
        case .recovery:
            return true
        }
    }

    private static func needsDirection(goal: Goal, ontology: ResultClarificationGoalOntology.Kind) -> Bool {
        switch ontology {
        case .vision, .method:
            return goal.definition != nil || ontology == .method
        default:
            return false
        }
    }

    private static func needsResult(goal: Goal, ontology: ResultClarificationGoalOntology.Kind) -> Bool {
        switch ontology {
        case .result:
            return false
        case .identity:
            return goal.componentsConfirmed
        case .vision, .state, .value, .method, .problem, .relationship:
            return priorSemanticSlotsFilled(goal: goal, ontology: ontology)
        }
    }

    private static func priorSemanticSlotsFilled(
        goal: Goal,
        ontology: ResultClarificationGoalOntology.Kind
    ) -> Bool {
        switch ontology {
        case .vision, .state, .value:
            return goal.definition != nil
        case .method:
            return goal.purpose != nil || goal.direction != nil
        case .problem:
            return goal.repairGoal != nil
        case .relationship:
            return true
        default:
            return false
        }
    }

    private static func verificationComplete(goal: Goal) -> Bool {
        if goal.verification.isComplete { return true }
        let probe = goal.result ?? goal.rawInput
        return isVerifiable(probe)
    }

    /// 轻量可验证性检测（不依赖 Refinement）
    private static func isVerifiable(_ text: String) -> Bool {
        let lower = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !lower.isEmpty else { return false }

        let hasNumber = lower.range(of: #"\d+"#, options: .regularExpression) != nil
        let hasMetric = [
            "万", "元", "kg", "公斤", "斤", "分", "用户", "客户", "粉丝", "付费", "存款",
        ].contains { lower.contains($0) }
        let hasTimeRange = lower.range(of: #"\d+\s*(天|日|周|月|年)"#, options: .regularExpression) != nil
            || lower.contains("个月内") || lower.contains("年内") || lower.contains("季度")

        return hasNumber && hasMetric && hasTimeRange
    }

    private static func isSchemaComplete(
        goal: Goal,
        ontology: ResultClarificationGoalOntology.Kind
    ) -> Bool {
        switch ontology {
        case .result:
            return verificationComplete(goal: goal)
        case .identity:
            return goal.componentsConfirmed && goal.result != nil && verificationComplete(goal: goal)
        case .vision:
            return goal.definition != nil && goal.result != nil && verificationComplete(goal: goal)
        case .state, .value:
            return goal.definition != nil && goal.result != nil && verificationComplete(goal: goal)
        case .method:
            return (goal.purpose != nil || goal.direction != nil)
                && goal.result != nil && verificationComplete(goal: goal)
        case .problem:
            return goal.repairGoal != nil && goal.result != nil && verificationComplete(goal: goal)
        case .relationship:
            return goal.result != nil && verificationComplete(goal: goal)
        }
    }
}
