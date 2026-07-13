//
//  ResultClarificationSessionReducer.swift
//  mylifeos
//
//  结果澄清 V2 · 唯一业务状态写入器（overlay 门禁 + Session 生命周期）。
//

import Foundation

struct ResultClarificationSessionReducer {

    let domainClassifier: ResultClarificationDomainClassifierV2.Type
    let switchDetector: ResultClarificationGoalSwitchDetectorV2.Type
    let outputGuard: ResultClarificationOutputGuardV2

    init(
        domainClassifier: ResultClarificationDomainClassifierV2.Type = ResultClarificationDomainClassifierV2.self,
        switchDetector: ResultClarificationGoalSwitchDetectorV2.Type = ResultClarificationGoalSwitchDetectorV2.self,
        outputGuard: ResultClarificationOutputGuardV2 = ResultClarificationOutputGuardV2()
    ) {
        self.domainClassifier = domainClassifier
        self.switchDetector = switchDetector
        self.outputGuard = outputGuard
    }

    func reduce(_ state: GoalSessionState, _ event: GoalSessionEvent) -> GoalSessionTransition {
        switch event {
        case .userSubmitted(let text):
            return handleUserSubmitted(state, text: text)
        case .switchChoice(let choice):
            return handleSwitchChoice(state, choice: choice)
        case .domainSelected(let domain):
            return attachDomainCandidates(state, domain: domain)
        case .candidateSelected(let id):
            return handleCandidateSelected(state, id: id)
        case .convergenceApproved(let text):
            return handleConvergenceApproved(state, text: text)
        case .convergenceRejected(let gap):
            return handleConvergenceRejected(state, gap: gap)
        case .sideEffectFailed(_, let message):
            return transition(state, output: .recoverableError(message))
        default:
            return transition(state)
        }
    }

  // MARK: - User input

    private func handleUserSubmitted(_ state: GoalSessionState, text: String) -> GoalSessionTransition {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return transition(state, output: .recoverableError("请输入内容"))
        }

        if state.overlay?.isAwaitingFreeInput == true {
            return handleFreeInputSubmission(state, text: trimmed)
        }

        if state.overlay?.isGoalSwitchPending == true || state.overlay?.isAbandonWarning == true {
            let decision = switchDetector.evaluate(state: state, input: trimmed)
            return applySwitchDecision(state, decision: decision, rawInput: trimmed)
        }

        let decision = switchDetector.evaluate(state: state, input: trimmed)
        switch decision {
        case .noSwitch, .continueCurrent:
            return classifyAndAdvance(state, text: trimmed)
        case .softConfirm(let goal):
            return GoalSessionTransition(
                state: bumpRevision(state),
                effects: [],
                output: .softGoalConfirm(currentGoal: state.currentGoalText, newInput: goal)
            )
        case .updatePending(let goal, let domain):
            return applyPendingUpdate(state, goal: goal, domain: domain)
        case .requestAbandonWarning(let goal, let domain):
            return enterAbandonWarning(state, goal: goal, domain: domain)
        case .requestSwitchConfirm(let goal, let domain):
            return enterSwitchPending(state, goal: goal, domain: domain)
        case .directSwitch(let goal):
            return executeSwitch(state, newGoal: goal)
        }
    }

    private func handleFreeInputSubmission(_ state: GoalSessionState, text: String) -> GoalSessionTransition {
        var next = state
        next.revision += 1
        next.overlay = nil
        next.currentGoalText = text
        next.originalInput = text

        let similarity = ResultClarificationGoalSimilarity.compute(
            input: text,
            anchors: [state.currentGoalText, state.currentResult ?? ""]
        )
        if similarity.band == .switchGoal {
            return transition(
                state,
                output: .recoverableError("自由输入与当前目标不一致，请重新描述")
            )
        }

        let classification = domainClassifier.classifyLocally(text)
        if let domain = classification.primary, classification.confidence == .high {
            next.currentDomain = domain
            next.stage = .choosingResult
            next.switchImmunityRevision = next.revision
            let candidates = domainCandidates(for: domain)
            next.candidates = candidates
            guard next.validateInvariants().isEmpty else {
                return invariantFailure(state)
            }
            let intent = OutputIntent.askForSpecificResult(
                question: "好的，围绕「\(text)」继续澄清。你更希望获得哪种具体结果？",
                candidates: candidates
            )
            return guardedTransition(state: next, intent: intent)
        }

        next.stage = .classifyingDomain
        next.switchImmunityRevision = next.revision
        guard next.validateInvariants().isEmpty else { return invariantFailure(state) }
        return GoalSessionTransition(
            state: next,
            effects: [
                .classifyDomainWithAI(
                    DomainAIClassificationRequest(
                        text: classification.normalizedText,
                        revision: next.revision,
                        allowedDomains: ResultDomain.allCases
                    )
                ),
            ],
            output: nil
        )
    }

    private func classifyAndAdvance(_ state: GoalSessionState, text: String) -> GoalSessionTransition {
        var next = state
        next.revision += 1
        let classification = domainClassifier.classifyLocally(text)

        if next.stage == .classifyingDomain || next.currentDomain == nil {
            if let domain = classification.primary, classification.confidence == .high {
                next.currentDomain = domain
                next.stage = .choosingResult
                next.currentGoalText = text
                let candidates = domainCandidates(for: domain)
                next.candidates = candidates
                guard next.validateInvariants().isEmpty else { return invariantFailure(state) }
                let intent = OutputIntent.askForSpecificResult(
                    question: "当你说「\(classification.normalizedText)」时，更接近哪一种结果？",
                    candidates: candidates
                )
                return guardedTransition(state: next, intent: intent)
            }
            if classification.confidence == .low || classification.confidence == .medium {
                next.stage = .domainConfirmation
                guard next.validateInvariants().isEmpty else { return invariantFailure(state) }
                return GoalSessionTransition(
                    state: next,
                    effects: [
                        .classifyDomainWithAI(
                            DomainAIClassificationRequest(
                                text: classification.normalizedText,
                                revision: next.revision,
                                allowedDomains: classification.alternatives
                            )
                        ),
                    ],
                    output: .askDomainConfirmation(
                        question: "我先确认一下领域方向，你更接近哪一种？",
                        domains: classification.alternatives
                    )
                )
            }
        }

        guard next.validateInvariants().isEmpty else { return invariantFailure(state) }
        return GoalSessionTransition(state: next, effects: [], output: nil)
    }

  // MARK: - Switch overlay

    private func applySwitchDecision(
        _ state: GoalSessionState,
        decision: GoalSwitchDecision,
        rawInput: String
    ) -> GoalSessionTransition {
        switch decision {
        case .continueCurrent:
            return restoreFromOverlay(state)
        case .directSwitch(let goal):
            return executeSwitch(state, newGoal: goal)
        case .updatePending(let goal, let domain):
            return applyPendingUpdate(state, goal: goal, domain: domain)
        case .noSwitch:
            return repromptOverlay(state)
        case .softConfirm, .requestAbandonWarning, .requestSwitchConfirm:
            return repromptOverlay(state)
        }
    }

    private func handleSwitchChoice(_ state: GoalSessionState, choice: SwitchChoice) -> GoalSessionTransition {
        guard let overlay = state.overlay else {
            return transition(state, output: .recoverableError("当前没有待处理的目标切换"))
        }

        switch choice {
        case .continueCurrent:
            return restoreFromOverlay(state)
        case .discardAndSwitch:
            let goal: String
            switch overlay {
            case .goalSwitchPending(let p), .abandonWarning(let p):
                goal = p.pendingNewGoal
            case .awaitingFreeInput:
                return transition(state, output: .recoverableError("自由输入态不支持切换"))
            }
            return executeSwitch(state, newGoal: goal)
        case .saveAndCreate:
            return transition(state, output: .recoverableError("保存草稿尚未实现"))
        }
    }

    private func enterAbandonWarning(
        _ state: GoalSessionState,
        goal: String,
        domain: ResultDomain?
    ) -> GoalSessionTransition {
        var next = state
        next.revision += 1
        let pending = PendingGoalSwitch.make(
            pendingNewGoal: goal,
            preservedStage: state.stage,
            preservedCandidates: state.candidates,
            preservedPath: state.confirmedPath,
            suggestedDomain: domain
        )
        next.overlay = .abandonWarning(pending)
        guard next.validateInvariants().isEmpty else { return invariantFailure(state) }
        return GoalSessionTransition(
            state: next,
            effects: [],
            output: .confirmAbandonWarning(
                currentGoal: state.currentGoalText,
                pendingGoal: goal
            )
        )
    }

    private func enterSwitchPending(
        _ state: GoalSessionState,
        goal: String,
        domain: ResultDomain?
    ) -> GoalSessionTransition {
        var next = state
        next.revision += 1
        next.stage = .goalSwitchPending
        let pending = PendingGoalSwitch.make(
            pendingNewGoal: goal,
            preservedStage: state.stage,
            preservedCandidates: state.candidates,
            preservedPath: state.confirmedPath,
            suggestedDomain: domain
        )
        next.overlay = .goalSwitchPending(pending)
        guard next.validateInvariants().isEmpty else { return invariantFailure(state) }
        return GoalSessionTransition(
            state: next,
            effects: [],
            output: .confirmGoalSwitch(
                currentGoal: state.currentGoalText,
                pendingGoal: goal,
                updated: false
            )
        )
    }

    private func applyPendingUpdate(
        _ state: GoalSessionState,
        goal: String,
        domain: ResultDomain?
    ) -> GoalSessionTransition {
        guard case .goalSwitchPending(var pending) = state.overlay else {
            return transition(state)
        }
        var next = state
        next.revision += 1
        if pending.pendingNewGoal != goal {
            pending.updateCount += 1
        }
        pending.pendingNewGoal = goal
        if let domain { pending.suggestedDomain = domain }
        next.overlay = .goalSwitchPending(pending)
        guard next.validateInvariants().isEmpty else { return invariantFailure(state) }
        return GoalSessionTransition(
            state: next,
            effects: [],
            output: .confirmGoalSwitch(
                currentGoal: state.currentGoalText,
                pendingGoal: goal,
                updated: pending.updateCount > 1
            )
        )
    }

    private func restoreFromOverlay(_ state: GoalSessionState) -> GoalSessionTransition {
        guard let overlay = state.overlay else { return transition(state) }
        var next = state
        next.revision += 1
        switch overlay {
        case .goalSwitchPending(let pending), .abandonWarning(let pending):
            next.stage = pending.preservedStage
            next.candidates = pending.preservedCandidates
            next.confirmedPath = pending.preservedPath
        case .awaitingFreeInput:
            break
        }
        next.overlay = nil
        guard next.validateInvariants().isEmpty else { return invariantFailure(state) }
        return GoalSessionTransition(state: next, effects: [], output: nil)
    }

    private func executeSwitch(_ state: GoalSessionState, newGoal: String) -> GoalSessionTransition {
        let trimmed = newGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        var next = GoalSessionState.fresh(input: trimmed)
        next.revision = state.revision + 1
        next.switchImmunityRevision = next.revision

        let classification = domainClassifier.classifyLocally(trimmed)
        if let domain = classification.primary, classification.confidence == .high {
            next.currentDomain = domain
            next.stage = .choosingResult
            let candidates = domainCandidates(for: domain)
            next.candidates = candidates
            guard next.validateInvariants().isEmpty else { return invariantFailure(state) }
            let intent = OutputIntent.askForSpecificResult(
                question: "好的，我们转为围绕「\(trimmed)」继续澄清。",
                candidates: candidates
            )
            return guardedTransition(state: next, intent: intent)
        }

        guard next.validateInvariants().isEmpty else { return invariantFailure(state) }
        return GoalSessionTransition(
            state: next,
            effects: [],
            output: .askForSpecificResult(
                question: "好的，我们转为围绕「\(trimmed)」继续澄清。",
                candidates: []
            )
        )
    }

    private func attachDomainCandidates(
        _ state: GoalSessionState,
        domain: ResultDomain
    ) -> GoalSessionTransition {
        var next = state
        next.revision += 1
        next.currentDomain = domain
        next.stage = .choosingResult
        let candidates = domainCandidates(for: domain)
        next.candidates = candidates
        guard next.validateInvariants().isEmpty else { return invariantFailure(state) }
        let intent = OutputIntent.offerResultCandidates(
            question: "围绕「\(next.currentGoalText)」，你更希望获得哪种结果？",
            candidates: candidates
        )
        return guardedTransition(state: next, intent: intent)
    }

    private func handleCandidateSelected(
        _ state: GoalSessionState,
        id: ResultCandidateID
    ) -> GoalSessionTransition {
        guard let domain = state.currentDomain else {
            return transition(state, output: .recoverableError("领域尚未锁定"))
        }
        let picked = state.candidates.first(where: { $0.id == id })
            ?? ResultClarificationStrongResultLibrary.candidate(id: id, in: domain)
        guard let picked else {
            return transition(state, output: .recoverableError("无效选项，请重新选择"))
        }

        var next = state
        next.revision += 1
        next.currentResult = picked.text
        next.stage = .confirmingResult
        next.roundCount += 1
        next.confirmedPath.append(ResultChoice(candidateID: picked.id, text: picked.text))
        guard next.validateInvariants().isEmpty else { return invariantFailure(state) }

        let intent = OutputIntent.confirmResult(picked.text)
        return guardedTransition(state: next, intent: intent)
    }

    private func handleConvergenceApproved(
        _ state: GoalSessionState,
        text: String
    ) -> GoalSessionTransition {
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let domain = state.currentDomain,
              ResultClarificationStrongResultLibrary.isStrongResult(normalized, domain: domain) else {
            return transition(state, output: .recoverableError("结果句未通过强结果校验"))
        }

        var next = state
        next.revision += 1
        next.currentResult = normalized
        next.stage = .converged
        guard next.validateInvariants().isEmpty else { return invariantFailure(state) }

        let intent = OutputIntent.proceedToValidation(normalized)
        let report = outputGuard.review(state: next, intent: intent)
        guard report.isAllowed else {
            return transition(state, output: .recoverableError("结果确认未通过输出校验"))
        }
        return GoalSessionTransition(
            state: next,
            effects: [.proceedToValidation(normalized)],
            output: intent
        )
    }

    private func handleConvergenceRejected(
        _ state: GoalSessionState,
        gap: ClarificationGap
    ) -> GoalSessionTransition {
        var next = state
        next.revision += 1
        next.stage = .choosingResult
        next.candidates = Array(gap.candidates.prefix(4))
        guard next.validateInvariants().isEmpty else { return invariantFailure(state) }
        let intent = OutputIntent.offerResultCandidates(question: gap.question, candidates: next.candidates)
        return guardedTransition(state: next, intent: intent)
    }

    private func domainCandidates(for domain: ResultDomain) -> [ResultCandidate] {
        Array(ResultClarificationStrongResultLibrary.candidates(for: domain).prefix(4))
    }

    private func guardedTransition(
        state: GoalSessionState,
        intent: OutputIntent
    ) -> GoalSessionTransition {
        let report = outputGuard.review(state: state, intent: intent)
        guard report.isAllowed else {
            return GoalSessionTransition(
                state: state,
                effects: [.recordDiagnostic(report.failures.map(\.rawValue).joined(separator: ","))],
                output: .recoverableError("输出未通过校验，请重试")
            )
        }
        return GoalSessionTransition(state: state, effects: [], output: intent)
    }

    private func repromptOverlay(_ state: GoalSessionState) -> GoalSessionTransition {
        guard let overlay = state.overlay else { return transition(state) }
        switch overlay {
        case .goalSwitchPending(let pending):
            return transition(
                state,
                output: .confirmGoalSwitch(
                    currentGoal: state.currentGoalText,
                    pendingGoal: pending.pendingNewGoal,
                    updated: pending.updateCount > 1
                )
            )
        case .abandonWarning(let pending):
            return transition(
                state,
                output: .confirmAbandonWarning(
                    currentGoal: state.currentGoalText,
                    pendingGoal: pending.pendingNewGoal
                )
            )
        case .awaitingFreeInput(let prompt):
            return transition(state, output: .awaitingFreeInput(prompt: prompt))
        }
    }

  // MARK: - Helpers

    private func bumpRevision(_ state: GoalSessionState) -> GoalSessionState {
        var next = state
        next.revision += 1
        return next
    }

    private func bump(
        _ state: GoalSessionState,
        mutate: (inout GoalSessionState) -> Void
    ) -> GoalSessionTransition {
        var next = state
        next.revision += 1
        mutate(&next)
        guard next.validateInvariants().isEmpty else { return invariantFailure(state) }
        return GoalSessionTransition(state: next, effects: [], output: nil)
    }

    private func transition(
        _ state: GoalSessionState,
        effects: [GoalSessionEffect] = [],
        output: OutputIntent? = nil
    ) -> GoalSessionTransition {
        GoalSessionTransition(state: state, effects: effects, output: output)
    }

    private func invariantFailure(_ state: GoalSessionState) -> GoalSessionTransition {
        GoalSessionTransition(
            state: state,
            effects: [.recordDiagnostic("Invariant violation")],
            output: .recoverableError("会话状态异常，请重试")
        )
    }
}
