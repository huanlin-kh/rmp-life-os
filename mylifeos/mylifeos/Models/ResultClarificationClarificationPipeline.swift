//
//  ResultClarificationTurnPlanner.swift
//  mylifeos
//
//  结果澄清流水线编排：
//  ① 不确定性诊断 → ② 问题生成 → ③ 状态机 → ④ 收敛器 → ⑤ 输出审查器
//  多轮：用户选择 → 合成 currentNode → 二次诊断（GapProgressionEngine）→ 继续问
//  完整编排见 NativeResultClarificationOrchestrator · ResultClarificationRemoteTurnPipeline
//

import Foundation

enum ResultClarificationTurnPlanner {

    struct TurnPlan: Equatable {
        let diagnosis: ResultClarificationUncertaintyDiagnosisEngine.Diagnosis
        let structure: ResultClarificationStructureDetector.Detection
        let navigation: ResultClarificationDecisionModeEngine.NavigationDecision
        let decision: ResultClarificationDecisionModeEngine.Decision
        let question: ResultClarificationQuestionEngine.Output
        let localDecision: ResultClarificationLocalDecisionEngine.Decision
    }

    /// 不确定性诊断 → Goal Navigation → 本地 DecisionEngine
    static func plan(
        userInput: String,
        context: ResultClarificationNextStepMap.FollowUpContext? = nil
    ) -> TurnPlan {
        let trimmed = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let ctx = context ?? ResultClarificationNextStepMap.FollowUpContext(initialWish: trimmed)

        let diagnosis = ResultClarificationUncertaintyDiagnosisEngine.diagnose(userInput: trimmed)
        let structure = diagnosis.structureDetection()
        let navigation = ResultClarificationDecisionModeEngine.navigate(
            userInput: trimmed,
            structure: structure,
            context: ctx
        )
        let modeDecision = ResultClarificationDecisionModeEngine.decide(from: structure)
        let question = ResultClarificationQuestionEngine.Output(
            question: navigation.question,
            options: stripOptionLabels(navigation.options),
            forbiddenReasonCheck: navigation.forbiddenCheck
        )
        let local = ResultClarificationLocalDecisionEngine.decideLocalOnly(userInput: trimmed, context: ctx)

        return TurnPlan(
            diagnosis: diagnosis,
            structure: structure,
            navigation: navigation,
            decision: modeDecision,
            question: question,
            localDecision: local
        )
    }

    private static func stripOptionLabels(_ options: [String]) -> [String] {
        options.map { option in
            let trimmed = option.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.count >= 2, ["A", "B", "C", "D", "E", "F"].contains(String(trimmed.prefix(1))),
               trimmed.dropFirst().first == " " || trimmed.dropFirst().first == "." {
                return String(trimmed.dropFirst(2)).trimmingCharacters(in: .whitespacesAndNewlines)
            }
            return trimmed
        }
    }

    /// 注入 AI 多阶段流水线的组合提示
    static let pipelineOverviewPrompt = """
    # RMP 结果澄清流水线（地基优先）

    执行顺序（严禁跳步）：
    1. Uncertainty Diagnosis Engine V2 → 当前最大的一个信息缺口
    2. Goal Navigation Engine → 导航到下一跳 + question + options
    3. Question Engine（本地格式化兜底）
    4. State Machine（本地硬门禁 · 记忆与路径锁定）
    5. Converger / StopGate（本地硬门禁 · 终点检测）
    6. Output Review Engine（本地硬门禁 · 10 项质检）

    案例库只提供领域锚点，不决定下一问。

    \(ResultClarificationStateMachine.stateMachinePrompt)

    \(ResultClarificationConvergence.convergerPrompt)

    \(ResultClarificationUncertaintyDiagnosisEngine.uncertaintyDiagnosisPrompt)

    \(ResultClarificationDecisionModeEngine.goalNavigationEnginePrompt)

    \(ResultClarificationQuestionEngine.questionEnginePrompt)

    \(ResultClarificationOutputReviewEngine.outputReviewPrompt)
    """
}
