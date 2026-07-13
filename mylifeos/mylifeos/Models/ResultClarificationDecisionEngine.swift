//
//  ResultClarificationLocalDecisionEngine.swift
//  mylifeos
//
//  决策引擎：Decision Type Engine → 生成下一问。
//  输入类型只是上下文；真正驱动推进的是 Decision Type（DT1–DT8）。
//

import Foundation

enum ResultClarificationLocalDecisionEngine {

    /// 节点性质（兼容旧接口，映射自 Decision Type）
    enum NodeNature: String, Codable, Equatable {
        case exclusive = "互斥节点"
        case composition = "组成节点"
        case purpose = "目的节点"
        case result = "结果节点"
        case execution = "执行节点"
    }

    enum NextAction: String, Codable, Equatable {
        case branchSplit = "方向分流"
        case confirmComposition = "组成确认"
        case askPurpose = "追问目的"
        case supplementStandard = "补充标准"
        case stop = "停止收敛"
        case rejectExecution = "禁止执行"
    }

    struct Decision: Equatable {
        let decisionType: ResultClarificationDecisionTypeEngine.DecisionType
        let nature: NodeNature
        let action: NextAction
        let plan: ResultClarificationProgressRuleEngine.StepPlan?
        let options: [String]
        let questionLead: String
        let reason: String
        let allowsConvergence: Bool
    }

    private static let executionMarkers = ResultClarificationProgressRuleEngine.executionForbiddenInProgress + [
        "服务定位", "学习计划", "复盘", "打卡", "话术", "执行路径",
    ]

    // MARK: - Public

    static func decide(
        userInput: String,
        context: ResultClarificationNextStepMap.FollowUpContext? = nil
    ) -> Decision {
        let trimmed = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let ctx = context ?? ResultClarificationNextStepMap.FollowUpContext(initialWish: trimmed)

        let pipeline = ResultClarificationTurnPlanner.plan(userInput: trimmed, context: ctx)
        let base = pipeline.localDecision

        if !pipeline.question.options.isEmpty {
            return Decision(
                decisionType: base.decisionType,
                nature: base.nature,
                action: base.action,
                plan: base.plan,
                options: pipeline.question.options,
                questionLead: pipeline.question.question,
                reason: "三引擎：\(pipeline.structure.structureObstacle.rawValue)→\(pipeline.decision.decisionType.rawValue) · \(pipeline.decision.reason)",
                allowsConvergence: base.allowsConvergence
            )
        }

        return Decision(
            decisionType: base.decisionType,
            nature: base.nature,
            action: base.action,
            plan: base.plan,
            options: base.options,
            questionLead: base.questionLead,
            reason: "三引擎：\(pipeline.structure.structureObstacle.rawValue)→\(pipeline.decision.decisionType.rawValue) · \(base.reason)",
            allowsConvergence: base.allowsConvergence
        )
    }

    /// 本地决策（不经三引擎问题生成，供测试/兜底）
    static func decideLocalOnly(
        userInput: String,
        context: ResultClarificationNextStepMap.FollowUpContext? = nil
    ) -> Decision {
        decideLegacy(userInput: userInput, context: context)
    }

    private static func decideLegacy(
        userInput: String,
        context: ResultClarificationNextStepMap.FollowUpContext? = nil
    ) -> Decision {
        let trimmed = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let corpus = trimmed.lowercased()
        let ctx = context ?? ResultClarificationNextStepMap.FollowUpContext(initialWish: trimmed)

        let resolution = ResultClarificationDecisionTypeEngine.resolve(currentNode: trimmed, context: ctx)

        if resolution.type == .outcome,
           GoalClarificationStopGate.passesResultSentenceGate(currentNode: trimmed) {
            return Decision(
                decisionType: .outcome,
                nature: .result,
                action: .stop,
                plan: nil,
                options: [],
                questionLead: ResultClarificationDecisionTypeEngine.questionTemplate(
                    for: .outcome,
                    label: trimmed
                ),
                reason: resolution.reason,
                allowsConvergence: true
            )
        }

        if isExecutionOnly(corpus) {
            return Decision(
                decisionType: resolution.type,
                nature: .execution,
                action: .rejectExecution,
                plan: nil,
                options: [],
                questionLead: "这类表达属于执行细节，结果澄清阶段不处理。请改说你想验收的结果。",
                reason: "执行节点禁止进入澄清",
                allowsConvergence: false
            )
        }

        if let plan = ResultClarificationProgressRuleEngine.planForDecisionType(
            resolution.type,
            anchorKey: resolution.anchorKey,
            context: ctx
        ) {
            return decision(
                from: plan,
                decisionType: resolution.type,
                reason: "DecisionType：\(resolution.type.rawValue) — \(resolution.reason)"
            )
        }

        let label = ResultClarificationRuleEngine.strippedLabel(from: trimmed)
        let template = ResultClarificationDecisionTypeEngine.questionTemplate(for: resolution.type, label: label)
        let generic = ResultClarificationProgressRuleEngine.genericOptions(for: resolution.type)

        return Decision(
            decisionType: resolution.type,
            nature: natureFromDecisionType(resolution.type),
            action: actionForDecisionType(resolution.type),
            plan: nil,
            options: generic,
            questionLead: template,
            reason: "结构决策兜底：\(resolution.reason)",
            allowsConvergence: false
        )
    }

    static func nature(from outputMode: ResultClarificationProgressRuleEngine.OutputMode) -> NodeNature {
        switch outputMode {
        case .visionInterpretation, .directionBranch, .targetDirection, .identityConvergence:
            return .exclusive
        case .componentConfirm:
            return .composition
        case .methodToResult, .emotionToState, .problemToRepair:
            return .purpose
        case .resultStandard:
            return .result
        }
    }

    static func action(for nature: NodeNature) -> NextAction {
        switch nature {
        case .exclusive: return .branchSplit
        case .composition: return .confirmComposition
        case .purpose: return .askPurpose
        case .result: return .supplementStandard
        case .execution: return .rejectExecution
        }
    }

    // MARK: - Private

    private static func decision(
        from plan: ResultClarificationProgressRuleEngine.StepPlan,
        decisionType: ResultClarificationDecisionTypeEngine.DecisionType,
        reason: String
    ) -> Decision {
        let nature = nature(from: plan.outputMode)
        let allowsStop = !GoalClarificationStopGate.mustBlockStop(currentNode: plan.nodeKey)
        return Decision(
            decisionType: decisionType,
            nature: nature,
            action: action(for: nature),
            plan: plan,
            options: plan.options,
            questionLead: plan.questionLead,
            reason: reason,
            allowsConvergence: plan.allowsConvergence && allowsStop
        )
    }

    private static func isExecutionOnly(_ corpus: String) -> Bool {
        executionMarkers.contains { corpus.contains($0.lowercased()) }
            && !corpus.contains("月入") && !corpus.contains("万") && !corpus.contains("客户")
    }

    private static func natureFromDecisionType(
        _ type: ResultClarificationDecisionTypeEngine.DecisionType
    ) -> NodeNature {
        switch type {
        case .clarify, .split, .identity: return .exclusive
        case .component: return .composition
        case .purpose, .repair, .state: return .purpose
        case .outcome: return .result
        }
    }

    private static func actionForDecisionType(
        _ type: ResultClarificationDecisionTypeEngine.DecisionType
    ) -> NextAction {
        switch type {
        case .outcome: return .stop
        case .component: return .confirmComposition
        case .clarify, .split, .identity: return .branchSplit
        case .purpose, .repair, .state: return .askPurpose
        }
    }
}
