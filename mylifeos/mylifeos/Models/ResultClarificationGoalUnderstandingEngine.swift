//
//  ResultClarificationGoalUnderstandingEngine.swift
//  mylifeos
//
//  Goal Understanding Engine 统一入口：
//  Ontology → Schema → Gap → QuestionPlan 提示。
//

import Foundation

enum ResultClarificationGoalUnderstandingEngine {

    typealias Goal = ResultClarificationGoalSchema.Goal
    typealias InformationGap = ResultClarificationGoalSchema.InformationGap

    struct Evaluation: Equatable {
        let ontology: ResultClarificationGoalOntology.Detection
        let goal: Goal
        let gap: ResultClarificationGoalSchema.GapDetection
        let engineName: String
        let primaryGap: InformationGap?
        let canConverge: Bool
        let reason: String
    }

    struct QuestionHint: Equatable {
        let gap: InformationGap
        let engineName: String
        let ontology: ResultClarificationGoalOntology.Kind
        let forbiddenBehaviors: [String]
    }

    // MARK: - Public

    /// 收到用户输入后的第一步：判 Ontology → 初始化 Schema → 检测缺口。禁止提问。
    static func evaluate(userInput: String) -> Evaluation {
        let trimmed = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let ontologyDetection = ResultClarificationGoalOntology.detect(userInput: trimmed)
        let gapDetection = ResultClarificationGapDetector.detectFromInput(
            userInput: trimmed,
            ontology: ontologyDetection.ontology
        )

        return Evaluation(
            ontology: ontologyDetection,
            goal: gapDetection.goal,
            gap: gapDetection,
            engineName: ResultClarificationGoalOntology.engineName(for: ontologyDetection.ontology),
            primaryGap: gapDetection.primaryGap,
            canConverge: gapDetection.canConverge,
            reason: "\(ontologyDetection.reason) → \(gapDetection.reason)"
        )
    }

    /// 根据 Evaluation 生成 Question Generator 路由提示（候选仍来自 ProgressRuleEngine / NextStepMap）
    static func questionHint(for evaluation: Evaluation) -> QuestionHint? {
        guard let gap = evaluation.primaryGap, gap != .recovery else { return nil }
        return QuestionHint(
            gap: gap,
            engineName: evaluation.engineName,
            ontology: evaluation.ontology.ontology,
            forbiddenBehaviors: forbiddenBehaviors(gap: gap, ontology: evaluation.ontology.ontology)
        )
    }

    /// 输出前自检（Fail 则不应生成用户可见追问）
    static func preflightCheck(evaluation: Evaluation) -> (passed: Bool, failures: [String]) {
        var failures: [String] = []

        if evaluation.ontology.confidence < 40 {
            failures.append("Ontology 置信度过低")
        }
        if evaluation.canConverge && evaluation.primaryGap != nil {
            failures.append("可收敛但仍存在 primaryGap")
        }
        if let gap = evaluation.primaryGap {
            let forbidden = forbiddenBehaviors(gap: gap, ontology: evaluation.ontology.ontology)
            if gap == .definition && evaluation.ontology.ontology == .vision {
                if evaluation.goal.verification.quantity != nil {
                    failures.append("Vision 禁止直接补 verification")
                }
            }
            if gap == .purpose && forbidden.contains("执行方案") {
                // placeholder for future option scan
            }
        }

        if evaluation.ontology.ontology == .vision,
           evaluation.goal.result != nil,
           evaluation.goal.definition == nil {
            failures.append("Vision 跳层：未解释定义直接进入 result")
        }
        if evaluation.ontology.ontology == .method,
           evaluation.primaryGap == .purpose,
           evaluation.goal.direction != nil,
           evaluation.goal.purpose == nil {
            // direction before purpose is OK for exam targets
        }

        return (failures.isEmpty, failures)
    }

    // MARK: - Private

    private static func forbiddenBehaviors(
        gap: InformationGap,
        ontology: ResultClarificationGoalOntology.Kind
    ) -> [String] {
        switch gap {
        case .definition:
            return ["时间", "数量", "验证目标", "执行方案"]
        case .purpose:
            return ["执行方案", "内容定位", "学习计划"]
        case .direction:
            return ["直接收敛", "人生方向模板"]
        case .components:
            return ["四选一互斥", "只选其中一个"]
        case .repairGoal:
            return ["人生方向模板", "直接生成验证目标"]
        case .result:
            return ["执行细节", "跳层"]
        case .verification:
            return ["跳层", "执行方案"]
        case .recovery:
            return ["重新开始", "回到人生方向"]
        }
    }
}
