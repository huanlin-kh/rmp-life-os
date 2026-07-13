//
//  ResultClarificationPageSession.swift
//  mylifeos
//
//  页面入口：同步 reducer + output guard + 渲染。
//

import Foundation

struct ResultClarificationPageTurn: Equatable {
    let reply: String
    let candidates: [ResultCandidate]
    let canProceedToValidation: Bool
    let result: String?
    let state: GoalSessionState
}

final class ResultClarificationPageSession {

    private(set) var state: GoalSessionState
    private let reducer: ResultClarificationSessionReducer
    private let outputGuard: ResultClarificationOutputGuardV2

    init(
        initialInput: String,
        state: GoalSessionState? = nil,
        reducer: ResultClarificationSessionReducer = ResultClarificationSessionReducer(),
        outputGuard: ResultClarificationOutputGuardV2 = ResultClarificationOutputGuardV2()
    ) {
        if let state {
            self.state = state
        } else {
            self.state = GoalSessionState.fresh(input: initialInput)
        }
        self.reducer = reducer
        self.outputGuard = outputGuard
    }

    @discardableResult
    func submit(_ text: String) -> ResultClarificationPageTurn {
        apply(.userSubmitted(text))
    }

    @discardableResult
    func selectCandidate(_ id: ResultCandidateID) -> ResultClarificationPageTurn {
        apply(.candidateSelected(id))
    }

    @discardableResult
    func chooseSwitch(_ choice: SwitchChoice) -> ResultClarificationPageTurn {
        apply(.switchChoice(choice))
    }

    @discardableResult
    func confirmResult() -> ResultClarificationPageTurn {
        let result = state.currentResult ?? ""
        return apply(.convergenceApproved(result))
    }

    @discardableResult
    func enterFreeInput(prompt: String = ResultClarificationSessionRenderer.defaultFreeInputPrompt) -> ResultClarificationPageTurn {
        state.overlay = .awaitingFreeInput(prompt: prompt)
        return render(
            state: state,
            intent: .awaitingFreeInput(prompt: prompt)
        )
    }

    private func apply(_ event: GoalSessionEvent) -> ResultClarificationPageTurn {
        let transition = reducer.reduce(state, event)
        state = transition.state
        if let intent = transition.output {
            let report = outputGuard.review(state: state, intent: intent)
            if report.isAllowed {
                return render(state: state, intent: intent)
            }
            return ResultClarificationPageTurn(
                reply: "输出未通过校验：\(report.failures.map(\.rawValue).joined(separator: ","))",
                candidates: [],
                canProceedToValidation: false,
                result: nil,
                state: state
            )
        }
        return ResultClarificationPageTurn(
            reply: "",
            candidates: state.candidates,
            canProceedToValidation: state.stage == .converged,
            result: state.currentResult,
            state: state
        )
    }

    private func render(state: GoalSessionState, intent: OutputIntent) -> ResultClarificationPageTurn {
        let rendered = ResultClarificationSessionRenderer.render(intent: intent, state: state)
        return ResultClarificationPageTurn(
            reply: rendered.reply,
            candidates: rendered.candidates,
            canProceedToValidation: state.stage == .converged,
            result: state.currentResult,
            state: state
        )
    }
}

enum ResultClarificationSessionRenderer {

    static let defaultFreeInputPrompt = "请直接用一句话描述：你真正想达成的具体结果是…"

    static func render(
        intent: OutputIntent,
        state: GoalSessionState
    ) -> (reply: String, candidates: [ResultCandidate]) {
        switch intent {
        case .askDomainConfirmation(let question, let domains):
            let labels = domains.map(\.rawValue)
            return (question + "\n" + formatLetters(labels), [])

        case .offerResultCandidates(let question, let candidates),
             .askForSpecificResult(let question, let candidates):
            return (question + "\n" + formatCandidates(candidates), candidates)

        case .confirmGoalSwitch(let current, let pending, let updated):
            var body = "当前目标：\(current)\n新输入：\(pending)"
            if updated { body += "\n你已更新新目标，建议切换到最新目标。" }
            body += "\nA 继续当前目标\nB 切换目标\nC 新建目标"
            return (body, [])

        case .confirmAbandonWarning(let current, let pending):
            let body = """
            你正在进行结果澄清，确定要放弃当前进度吗？
            当前目标：\(current)
            新输入：\(pending)
            A 继续当前澄清
            B 放弃并切换
            C 保存草稿并新建
            """
            return (body, [])

        case .softGoalConfirm(let current, let newInput):
            return (
                "你是想继续「\(current)」，还是表达新目标「\(newInput)」？\nA 继续当前\nB 这是新目标",
                []
            )

        case .awaitingFreeInput(let prompt):
            return (prompt, [])

        case .confirmResult(let text):
            return ("结果澄清完成：\(text)\n请确认是否进入验证目标。", [])

        case .proceedToValidation(let text):
            return ("结果澄清完成：\(text)", [])

        case .recoverableError(let message):
            return (message, [])
        }
    }

    private static func formatCandidates(_ candidates: [ResultCandidate]) -> String {
        let letters = ["A", "B", "C", "D", "E"]
        return candidates.enumerated()
            .map { "\(letters[$0.offset]) \($0.element.text)" }
            .joined(separator: "\n")
    }

    private static func formatLetters(_ labels: [String]) -> String {
        let letters = ["A", "B", "C", "D"]
        return labels.enumerated()
            .map { "\(letters[$0.offset]) \($0.element)" }
            .joined(separator: "\n")
    }
}
