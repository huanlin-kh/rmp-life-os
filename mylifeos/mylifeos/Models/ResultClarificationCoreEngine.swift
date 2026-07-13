//
//  ResultClarificationCoreEngine.swift
//  mylifeos
//
//  八层编排器：输入解析 → 案例库 → 规则引擎 → 输出模式 → 状态机 → 追问树 → 收敛器 → 验证目标。
//

import Foundation

enum ResultClarificationCoreEngine {

    struct TurnResult: Equatable {
        let reply: String
        let session: ResultClarificationStateMachine.SessionState
        let localState: ResultClarificationLocalEngine.State
        let canProceedToValidation: Bool
        let resetOldPath: Bool
        let finalResult: ResultClarificationConvergence.FinalResult?
        let outputText: String
    }

    /// 95 分版流水线（本地确定性入口）
    static func turn(
        userMessage: String,
        initialWish: String = "",
        priorSession: ResultClarificationStateMachine.SessionState? = nil,
        priorLocal: ResultClarificationLocalEngine.State? = nil
        ) -> TurnResult {
        let prior = priorLocal ?? sessionToLocalState(priorSession ?? .init())
        let wish = initialWish.trimmingCharacters(in: .whitespacesAndNewlines)

        let localTurn = ResultClarificationLocalEngine.turn(
            userMessage: userMessage,
            initialWish: wish.isEmpty ? prior.subtitle : wish,
            prior: prior
        )

        var session = ResultClarificationStateMachine.fromLocalEngine(localTurn.state)
        enrichSession(&session, userInput: userMessage, localState: localTurn.state)

        let reply = ResultClarificationRuleEngine.sanitizeReply(localTurn.reply)

        return TurnResult(
            reply: reply,
            session: session,
            localState: localTurn.state,
            canProceedToValidation: localTurn.canProceedToValidation,
            resetOldPath: localTurn.resetOldPath,
            finalResult: localTurn.finalResult,
            outputText: ResultClarificationLocalEngine.composeOutputText(
                category: localTurn.state.currentCategory,
                candidates: localTurn.state.pendingOptions,
                draftGoal: localTurn.state.draftGoal,
                reply: reply
            )
        )
    }

    /// 首轮分类：案例库识别领域 + 规则库判断目标类型
    static func classifyFreshInput(_ userInput: String) -> (
        domain: String,
        engineCategory: String,
        ruleOutcome: ResultClarificationRuleEngine.Outcome,
        treeId: String
    ) {
        let classification = ResultClarificationClassifier.classify(userInput: userInput)
        let engineCategory = classification.primaryCategory
        let productDomain = ResultClarificationConvergence.productDomain(for: engineCategory)
        let ruleOutcome = ResultClarificationRuleEngine.classify(
            userInput: userInput,
            domain: engineCategory
        )
        let treeId = ResultClarificationDomainTree.resolveTreeId(
            engineCategory: engineCategory,
            userInput: userInput
        )
        return (productDomain, engineCategory, ruleOutcome, treeId)
    }

    // MARK: - Private

    private static func enterLifeDirectionTree(userMessage: String, initialWish: String) -> TurnResult {
        let treeId = "life_direction"
        let options = ResultClarificationDomainTree.layer1Options(for: treeId)
        let reply = ResultClarificationDomainTree.buildLayer1Reply(treeId: treeId, goal: "还不确定方向")
        var local = ResultClarificationLocalEngine.State()
        local.subtitle = initialWish.isEmpty ? userMessage : initialWish
        local.currentCategory = "人生方向"
        local.currentTree = treeId
        local.currentStage = "navigation"
        local.pendingOptions = options
        local.currentNode = "人生方向总类"
        local.selectedPath = ["人生方向"]
        local.goalType = ResultClarificationRuleEngine.GoalType.directionGoal.rawValue
        local.isAbstract = true
        local.judgmentBasis = ["用户不确定 → 进入人生方向探索树"]

        let session = ResultClarificationStateMachine.SessionState(
            domain: "人生方向",
            goalType: local.goalType,
            currentTree: treeId,
            currentNode: local.currentNode,
            path: ["人生方向"],
            round: 0
        )

        return TurnResult(
            reply: reply,
            session: session,
            localState: local,
            canProceedToValidation: false,
            resetOldPath: false,
            finalResult: nil,
            outputText: ResultClarificationLocalEngine.composeOutputText(
                category: "人生方向",
                candidates: options,
                draftGoal: "",
                reply: reply
            )
        )
    }

    private static func enrichSession(
        _ session: inout ResultClarificationStateMachine.SessionState,
        userInput: String,
        localState: ResultClarificationLocalEngine.State
    ) {
        if session.domain.isEmpty, !localState.currentCategory.isEmpty {
            session.domain = ResultClarificationConvergence.productDomain(for: localState.currentCategory)
        }
        if session.goalType.isEmpty {
            let rule = ResultClarificationRuleEngine.classify(
                userInput: userInput,
                domain: localState.currentCategory
            )
            session.goalType = rule.interactionNode?.rawValue ?? rule.goalType.rawValue
        }
        if session.currentTree.isEmpty {
            session.currentTree = ResultClarificationDomainTree.resolveTreeId(
                engineCategory: localState.currentCategory,
                userInput: localState.subtitle.isEmpty ? userInput : localState.subtitle
            )
        }
    }

    private static func sessionToLocalState(
        _ session: ResultClarificationStateMachine.SessionState
    ) -> ResultClarificationLocalEngine.State {
        var state = ResultClarificationLocalEngine.State()
        ResultClarificationStateMachine.apply(session, to: &state)
        state.currentCategory = reverseEngineCategory(from: session.domain)
        state.selectedPath = session.path
        state.roundCount = session.round
        return state
    }

    private static func reverseEngineCategory(from productDomain: String) -> String {
        switch productDomain {
        case "财富事业": return "财富"
        case "职业发展": return "职业"
        case "考试证书": return "考试"
        case "学习成长": return "学习"
        case "健康运动": return "健康"
        case "恋爱婚姻": return "恋爱"
        case "家庭关系": return "家庭"
        case "社交人际": return "社交"
        case "情绪心理": return "情绪"
        case "创作表达": return "内容创作"
        case "人生方向": return "人生方向"
        default: return productDomain
        }
    }
}
