//
//  ResultClarificationOutputGuardV2.swift
//  mylifeos
//
//  输出前 typed 校验：状态 × OutputIntent 必须一致才可渲染。
//

import Foundation

struct OutputGuardReport: Equatable {
    let isAllowed: Bool
    let failures: [OutputGuardFailure]

    static let pass = OutputGuardReport(isAllowed: true, failures: [])
}

enum OutputGuardFailure: String, Equatable {
    case stageMismatch
    case missingDomain
    case crossDomainCandidate
    case staleGoal
    case weakResult
    case forbiddenResultType
    case emptyResult
    case invalidSentence
    case pendingSwitchMismatch
    case validationBeforeConvergence
    case overlayActive
}

struct ResultClarificationOutputGuardV2 {

    func review(state: GoalSessionState, intent: OutputIntent) -> OutputGuardReport {
        var failures: [OutputGuardFailure] = []

        if state.overlay?.isGoalSwitchPending == true || state.overlay?.isAbandonWarning == true {
            switch intent {
            case .confirmGoalSwitch, .confirmAbandonWarning, .recoverableError:
                break
            default:
                failures.append(.overlayActive)
            }
        }

        switch intent {
        case .offerResultCandidates(_, let candidates),
             .askForSpecificResult(_, let candidates):
            failures.append(contentsOf: validateCandidates(state: state, candidates: candidates))

        case .confirmResult(let text):
            if let domain = state.currentDomain {
                if !ResultClarificationStrongResultLibrary.isStrongResult(text, domain: domain) {
                    failures.append(.weakResult)
                }
            } else {
                failures.append(.missingDomain)
            }

        case .proceedToValidation(let text):
            if state.stage != .converged && state.stage != .handoffValidation {
                failures.append(.validationBeforeConvergence)
            }
            if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                failures.append(.emptyResult)
            }

        case .askDomainConfirmation(_, let domains):
            if domains.isEmpty {
                failures.append(.missingDomain)
            }

        case .confirmGoalSwitch, .confirmAbandonWarning, .softGoalConfirm,
             .awaitingFreeInput, .recoverableError:
            break
        }

        if !state.validateInvariants().isEmpty {
            failures.append(.invalidSentence)
        }

        return failures.isEmpty ? .pass : OutputGuardReport(isAllowed: false, failures: failures)
    }

    private func validateCandidates(
        state: GoalSessionState,
        candidates: [ResultCandidate]
    ) -> [OutputGuardFailure] {
        var failures: [OutputGuardFailure] = []
        guard let domain = state.currentDomain else {
            failures.append(.missingDomain)
            return failures
        }
        if candidates.isEmpty {
            failures.append(.crossDomainCandidate)
            return failures
        }
        for candidate in candidates where candidate.domain != domain {
            failures.append(.crossDomainCandidate)
            break
        }
        for candidate in candidates where !ResultClarificationStrongResultLibrary.isStrongResult(
            candidate.text,
            domain: domain
        ) {
            failures.append(.weakResult)
            break
        }
        return failures
    }
}
