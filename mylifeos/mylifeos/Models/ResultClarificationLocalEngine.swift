//
//  ResultClarificationLocalEngine.swift
//  mylifeos
//
//  Foundation-only deterministic entry point for local result clarification.
//

import Foundation

enum ResultClarificationLocalEngine {

    struct State: Equatable, Codable {
        var resultType = ""
        var title = ""
        var subtitle = ""
        var currentCategory = ""
        var currentStage = ""
        var draftGoal = ""
        var refinementStep = ""
        var pendingOptions: [String] = []
        var currentNode = ""
        var selectedPath: [String] = []
        var judgmentBasis: [String] = []
        var isAbstract = true
    }

    struct Turn: Equatable {
        let reply: String
        let state: State
        let canProceedToValidation: Bool
        let resetOldPath: Bool

        // Compatibility for the existing command-line regression driver.
        var outputText: String { reply }
    }

    static func turn(
        userMessage: String,
        initialWish: String,
        prior: State
    ) -> Turn {
        let message = userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        let wish = initialWish.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty else {
            return Turn(
                reply: "请告诉我：你最希望看到什么现实变化？",
                state: prior,
                canProceedToValidation: false,
                resetOldPath: false
            )
        }

        let activeFlow = ResultClarificationRefinement.hasActiveFlow(
            stage: prior.currentStage,
            pendingOptions: prior.pendingOptions,
            selectedPath: prior.selectedPath
        )

        if isAnswerToken(message) {
            if message == "继续" || message == "返回" {
                return Turn(
                    reply: message == "返回"
                        ? "已保留当前澄清状态。请从当前选项继续，或直接输入一个新目标。"
                        : "请从当前选项继续选择，或补充一句更具体的可验证结果。",
                    state: prior,
                    canProceedToValidation: false,
                    resetOldPath: false
                )
            }
            if activeFlow,
               let outcome = processRefinement(
                   message: message,
                   initialWish: wish.isEmpty ? prior.subtitle : wish,
                   prior: prior
               ) {
                return map(outcome: outcome, prior: prior, initialWish: wish)
            }
        }

        if activeFlow, isNewGoalExpression(message) {
            return classifyFreshGoal(message, resetOldPath: true)
        }

        if activeFlow,
           let outcome = processRefinement(
               message: message,
               initialWish: wish.isEmpty ? prior.subtitle : wish,
               prior: prior
           ) {
            return map(outcome: outcome, prior: prior, initialWish: wish)
        }

        return classifyFreshGoal(message, resetOldPath: false)
    }

    // Compatibility for existing deterministic regression scripts.
    static func turn(userMessage: String, prior: State) -> Turn {
        turn(userMessage: userMessage, initialWish: userMessage, prior: prior)
    }

    private static func processRefinement(
        message: String,
        initialWish: String,
        prior: State
    ) -> ResultClarificationRefinement.TurnOutcome? {
        ResultClarificationRefinement.processTurn(
            userMessage: message,
            priorDraftGoal: prior.draftGoal.isEmpty ? prior.title : prior.draftGoal,
            priorStage: prior.currentStage.isEmpty ? "navigation" : prior.currentStage,
            priorRefinementStep: prior.refinementStep,
            priorPendingOptions: prior.pendingOptions,
            priorCurrentNode: prior.currentNode,
            priorSelectedPath: prior.selectedPath,
            initialWish: initialWish
        )
    }

    private static func map(
        outcome: ResultClarificationRefinement.TurnOutcome,
        prior: State,
        initialWish: String
    ) -> Turn {
        var state = prior
        state.resultType = outcome.resultType
        state.currentStage = outcome.currentStage.rawValue
        state.draftGoal = outcome.draftGoal
        state.refinementStep = outcome.refinementStep
        state.pendingOptions = outcome.pendingOptions
        state.currentNode = outcome.currentNode
        state.selectedPath = outcome.selectedPath
        state.judgmentBasis = outcome.judgmentBasis
        state.isAbstract = outcome.isAbstract

        if outcome.currentStage == .confirm || outcome.canProceed {
            state.title = outcome.draftGoal
            state.subtitle = initialWish.isEmpty ? prior.subtitle : initialWish
            state.resultType = "结果"
            state.isAbstract = false
        }

        return Turn(
            reply: outcome.reply,
            state: state,
            canProceedToValidation: outcome.canProceed,
            resetOldPath: false
        )
    }

    private static func classifyFreshGoal(
        _ message: String,
        resetOldPath: Bool
    ) -> Turn {
        if let ambiguity = ResultClarificationClassifier.ambiguityClarification(for: message) {
            let state = State(
                resultType: "愿望",
                subtitle: message,
                currentCategory: ambiguity.primaryCategory,
                currentStage: "navigation",
                refinementStep: "amb:\(ambiguity.primaryCategory)",
                pendingOptions: ambiguity.options,
                currentNode: "\(ambiguity.primaryCategory)总类",
                selectedPath: [ambiguity.primaryCategory],
                judgmentBasis: [
                    resetOldPath
                        ? "新目标检测：已清空旧路径，重新识别为\(ambiguity.primaryCategory)"
                        : "本地歧义澄清：\(ambiguity.question)",
                ],
                isAbstract: true
            )
            return Turn(
                reply: ambiguity.reply,
                state: state,
                canProceedToValidation: false,
                resetOldPath: resetOldPath
            )
        }

        let classification = ResultClarificationClassifier.classify(userInput: message)
        let target = classification.recommendedResult.trimmingCharacters(in: .whitespacesAndNewlines)
        let ready = classification.canProceed && !target.isEmpty
        let options = Array(classification.candidateResults.prefix(4))
        let category = classification.primaryCategory

        let state = State(
            resultType: ready ? "结果" : "愿望",
            title: ready ? target : "",
            subtitle: message,
            currentCategory: category,
            currentStage: ready ? "confirm" : "navigation",
            draftGoal: target,
            refinementStep: category.isEmpty ? "" : "classification:\(category)",
            pendingOptions: ready ? [] : options,
            currentNode: category.isEmpty ? "" : "\(category)总类",
            selectedPath: category.isEmpty ? [] : [category],
            judgmentBasis: [
                resetOldPath ? "新目标检测：已终止旧歧义树并清空路径" : "本地快速澄清",
                classification.matchedCaseReason,
                classification.recommendationReason,
            ].filter { !$0.isEmpty },
            isAbstract: !ready
        )

        let reasoning = ResultClarificationClassifier.buildReasoningReply(
            classification: classification
        ).trimmingCharacters(in: .whitespacesAndNewlines)
        let reply: String
        if ready {
            reply = reasoning.isEmpty
                ? "目标已明确：\(target)。可以进入验证目标。"
                : reasoning
        } else {
            reply = reasoning.isEmpty
                ? "我先快速收一下：请把愿望补充成一个可判断的结果。"
                : reasoning
        }

        return Turn(
            reply: reply,
            state: state,
            canProceedToValidation: ready,
            resetOldPath: resetOldPath
        )
    }

    private static func isAnswerToken(_ text: String) -> Bool {
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return ["A", "B", "C", "D", "E", "确认", "调整", "继续", "返回"].contains(normalized)
    }

    private static func isNewGoalExpression(_ text: String) -> Bool {
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard normalized.count > 3, !isAnswerToken(normalized) else { return false }

        if ResultClarificationSpecificGoalEngine.detect(userInput: normalized) != nil {
            return true
        }
        if ResultClarificationClassifier.ambiguityClarification(for: normalized) != nil {
            return true
        }

        let goalMarkers = [
            "我要", "我想", "想要", "希望", "目标是", "计划", "打算", "准备",
            "我要做", "我要考", "我要拿", "我要有", "我要成为",
        ]
        let categorySignals = [
            "考试", "考公", "考研", "国奖", "奖学金", "用户", "产品", "收入", "存款",
            "赚钱", "减肥", "体重", "工作", "offer", "恋爱", "对象", "创业", "客户",
        ]
        let hasGoalMarker = goalMarkers.contains { normalized.localizedCaseInsensitiveContains($0) }
        let hasCategorySignal = categorySignals.contains { normalized.localizedCaseInsensitiveContains($0) }
        guard hasGoalMarker || hasCategorySignal else { return false }

        return !ResultClarificationClassifier.classify(userInput: normalized)
            .primaryCategory
            .isEmpty
    }
}
