//
//  ResultClarificationGoalSwitchDetectorV2.swift
//  mylifeos
//
//  基于 GoalSimilarity 的目标切换检测（替代二元 domainChanged 逻辑）。
//

import Foundation

enum GoalSwitchDecision: Equatable {
    case noSwitch
    case continueCurrent
    case updatePending(goal: String, domain: ResultDomain?)
    case requestAbandonWarning(goal: String, domain: ResultDomain?)
    case requestSwitchConfirm(goal: String, domain: ResultDomain?)
    case softConfirm(goal: String)
    case directSwitch(goal: String)
}

enum ResultClarificationGoalSwitchDetectorV2 {

    private static let directSwitchPhrases = [
        "换成这个", "改成这个", "就这个", "不要原来的", "直接切换",
        "放弃并切换", "切换目标", "切换到最新目标",
    ]

    private static let continuePhrases = ["继续当前目标", "继续", "继续当前澄清", "继续澄清"]
    private static let switchPhrases = ["切换目标", "放弃并切换", "放弃", "切换", "切换到最新目标"]
    private static let createPhrases = ["新建目标", "创建新目标", "新建", "新目标"]

    static func evaluate(state: GoalSessionState, input: String) -> GoalSwitchDecision {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return .noSwitch }

        if state.overlay?.isAwaitingFreeInput == true {
            return .noSwitch
        }

        if state.hasSwitchImmunity {
            return .noSwitch
        }

        // 首句 / 尚未锁定领域：直接进入 Intent，禁止 Switch
        if state.currentDomain == nil && state.roundCount == 0 {
            return .noSwitch
        }

        if let overlay = state.overlay {
            switch overlay {
            case .goalSwitchPending(let pending):
                return evaluateWhilePending(text, pending: pending)
            case .abandonWarning(let pending):
                return evaluateWhileAbandonWarning(text, pending: pending)
            case .awaitingFreeInput:
                return .noSwitch
            }
        }

        let anchors = anchorTexts(for: state)
        let similarity = ResultClarificationGoalSimilarity.compute(input: text, anchors: anchors)

        switch similarity.band {
        case .continueCurrent:
            return .continueCurrent
        case .softConfirm:
            return .softConfirm(goal: text)
        case .switchGoal:
            let domain = similarity.inputDomain
            if isClarificationIncomplete(state) {
                return .requestAbandonWarning(goal: text, domain: domain)
            }
            return .requestSwitchConfirm(goal: text, domain: domain)
        }
    }

    static func parseMenuChoice(_ text: String) -> SwitchChoice? {
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        switch normalized {
        case "A":
            return .continueCurrent
        case "B":
            return .discardAndSwitch
        case "C":
            return .saveAndCreate
        default:
            break
        }
        let lower = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if continuePhrases.contains(where: { lower.localizedCaseInsensitiveContains($0) }) {
            return .continueCurrent
        }
        if switchPhrases.contains(where: { lower.localizedCaseInsensitiveContains($0) }) {
            return .discardAndSwitch
        }
        if createPhrases.contains(where: { lower.localizedCaseInsensitiveContains($0) }) {
            return .saveAndCreate
        }
        return nil
    }

    private static func evaluateWhilePending(
        _ text: String,
        pending: PendingGoalSwitch
    ) -> GoalSwitchDecision {
        if let choice = parseMenuChoice(text) {
            switch choice {
            case .continueCurrent: return .continueCurrent
            case .discardAndSwitch: return .directSwitch(goal: pending.pendingNewGoal)
            case .saveAndCreate: return .directSwitch(goal: pending.pendingNewGoal)
            }
        }

        if directSwitchPhrases.contains(where: { text.localizedCaseInsensitiveContains($0) }) {
            return .directSwitch(goal: pending.pendingNewGoal)
        }

        let similarity = ResultClarificationGoalSimilarity.compute(
            input: text,
            anchors: [pending.pendingNewGoal]
        )
        if similarity.band == .continueCurrent, text == pending.pendingNewGoal {
            return .directSwitch(goal: pending.pendingNewGoal)
        }

        if similarity.band == .switchGoal || similarity.band == .softConfirm {
            return .updatePending(goal: text, domain: similarity.inputDomain)
        }

        return .noSwitch
    }

    private static func evaluateWhileAbandonWarning(
        _ text: String,
        pending: PendingGoalSwitch
    ) -> GoalSwitchDecision {
        if let choice = parseMenuChoice(text) {
            switch choice {
            case .continueCurrent: return .continueCurrent
            case .discardAndSwitch, .saveAndCreate:
                return .directSwitch(goal: pending.pendingNewGoal)
            }
        }
        if switchPhrases.contains(where: { text.localizedCaseInsensitiveContains($0) }) {
            return .directSwitch(goal: pending.pendingNewGoal)
        }
        if continuePhrases.contains(where: { text.localizedCaseInsensitiveContains($0) }) {
            return .continueCurrent
        }
        return .noSwitch
    }

    private static func anchorTexts(for state: GoalSessionState) -> [String] {
        var anchors = [state.currentGoalText, state.currentResult ?? ""]
        anchors.append(contentsOf: state.confirmedPath.map(\.text))
        return anchors.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    private static func isClarificationIncomplete(_ state: GoalSessionState) -> Bool {
        if state.stage == .confirmingResult || state.stage == .converged || state.stage == .handoffValidation {
            return false
        }
        if state.currentResult?.isEmpty == false {
            return false
        }
        if state.stage == .choosingResult {
            return false
        }
        return state.roundCount > 0 || state.stage == .exploring
    }
}
