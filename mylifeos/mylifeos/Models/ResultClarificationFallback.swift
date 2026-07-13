//
//  ResultClarificationFallback.swift
//  mylifeos
//
//  失败兜底规则：用户否定 / 不确定时进入自由输入，禁止跳人生方向。
//

import Foundation

enum ResultClarificationFallback {

    static let triggerPhrases: [String] = [
        "以上都不是", "不对", "都不符合", "我不知道", "不知道", "随便", "帮我选",
        "换一个", "重新来", "不是这个", "都不是", "没有合适的", "都不对",
        "没想好", "不清楚", "不确定", "没有方向", "迷茫", "都行",
    ]

    static let uncertaintyPhrases: [String] = [
        "不知道", "不清楚", "随便", "帮我选", "都行",
    ]

    static var menuOptions: [String] { ResultClarificationGlobalRules.fallbackMenuOptions }

    static let freeInputPrompt = "请直接用一句话描述：你真正想要达成的具体结果是什么？"

    static func isNoneOfAboveSelection(_ message: String) -> Bool {
        let normalized = message.trimmingCharacters(in: .whitespacesAndNewlines)
        if normalized.uppercased() == "E" { return true }
        let lower = normalized.lowercased()
        return lower.contains("以上都不是") || lower == "都不是"
    }

    static func isUncertainty(_ message: String) -> Bool {
        let normalized = message.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !normalized.isEmpty else { return false }
        return uncertaintyPhrases.contains { normalized == $0.lowercased() || normalized.contains($0.lowercased()) }
    }

    static func buildUncertaintyOutcome(
        draftGoal: String,
        stage: ResultClarificationRefinement.Stage,
        step: String,
        currentNode: String,
        selectedPath: [String],
        domain: String,
        initialWish: String
    ) -> ResultClarificationRefinement.TurnOutcome {
        buildFreeInputOutcome(
            draftGoal: draftGoal,
            stage: stage,
            step: step.isEmpty ? "fallback.uncertainty" : step,
            currentNode: currentNode,
            selectedPath: selectedPath,
            basis: "不知道兜底：等待用户自由说明，禁止跳人生方向/系统菜单"
        )
    }

    static func isTrigger(_ message: String) -> Bool {
        if isNoneOfAboveSelection(message) { return true }
        let normalized = message.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = normalized.lowercased()
        return triggerPhrases.contains { lower.contains($0.lowercased()) }
    }

    static func isNonSelectionTrigger(_ message: String) -> Bool {
        isTrigger(message) && !isNoneOfAboveSelection(message)
    }

    static func buildMenuReply(currentNode: String = "") -> String {
        ResultClarificationGlobalRules.buildFallbackReply(currentNode: currentNode)
    }

    static func buildMenuOutcome(
        draftGoal: String,
        stage: ResultClarificationRefinement.Stage,
        step: String,
        currentNode: String,
        selectedPath: [String],
        domain: String
    ) -> ResultClarificationRefinement.TurnOutcome {
        buildFreeInputOutcome(
            draftGoal: draftGoal,
            stage: stage,
            step: step.isEmpty ? "fallback.menu" : step,
            currentNode: currentNode,
            selectedPath: selectedPath,
            basis: "失败兜底：等待用户自由说明，禁止跳人生方向/系统菜单"
        )
    }

    /// 处理历史兜底菜单 A/B/C/D：统一转入自由输入，避免继续输出系统操作项。
    static func processChoice(
        letter: String?,
        draftGoal: String,
        initialWish: String,
        selectedPath: [String],
        currentNode: String,
        domain: String,
        pendingOptions: [String]
    ) -> ResultClarificationRefinement.TurnOutcome? {
        guard let letter else { return nil }
        guard ["A", "B", "C", "D"].contains(letter.uppercased()) else { return nil }
        return buildFreeInputOutcome(
            draftGoal: draftGoal,
            stage: .clarify,
            step: "fallback.freeinput",
            currentNode: currentNode,
            selectedPath: selectedPath,
            basis: "历史兜底菜单：等待用户自由说明，禁止系统操作菜单"
        )
    }

    static func isFallbackMenu(_ options: [String]) -> Bool {
        ResultClarificationGlobalRules.isFallbackMenu(options)
    }

    static func buildFreeInputOutcome(
        draftGoal: String,
        stage: ResultClarificationRefinement.Stage,
        step: String,
        currentNode: String,
        selectedPath: [String],
        basis: String = "以上都不是：进入自由输入"
    ) -> ResultClarificationRefinement.TurnOutcome {
        ResultClarificationRefinement.TurnOutcome(
            reply: freeInputPrompt,
            draftGoal: draftGoal,
            currentStage: stage,
            refinementStep: step.isEmpty ? "fallback.freeinput" : step,
            pendingOptions: [],
            canProceed: false,
            resultType: draftGoal.isEmpty ? "愿望" : "结果",
            isAbstract: draftGoal.isEmpty,
            judgmentBasis: [basis],
            currentNode: currentNode,
            selectedPath: selectedPath
        )
    }

    // MARK: - Private

    private static func buildStandardFallbackOutcome(
        draftGoal: String,
        stage: ResultClarificationRefinement.Stage,
        step: String,
        currentNode: String,
        selectedPath: [String],
        domain: String,
        basis: String
    ) -> ResultClarificationRefinement.TurnOutcome {
        let nodeLabel = currentNode.isEmpty
            ? (domain.isEmpty ? "" : "\(domain)总类")
            : currentNode
        return ResultClarificationRefinement.TurnOutcome(
            reply: buildMenuReply(currentNode: nodeLabel),
            draftGoal: draftGoal,
            currentStage: stage,
            refinementStep: step,
            pendingOptions: menuOptions,
            canProceed: false,
            resultType: draftGoal.isEmpty ? "愿望" : "结果",
            isAbstract: draftGoal.isEmpty,
            judgmentBasis: [basis],
            currentNode: currentNode,
            selectedPath: selectedPath
        )
    }
}
