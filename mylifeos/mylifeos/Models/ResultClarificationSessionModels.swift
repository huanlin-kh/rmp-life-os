//
//  ResultClarificationSessionModels.swift
//  mylifeos
//
//  结果澄清 V2 状态机 · 单一 GoalSessionState 真源（overlay + invariant）。
//

import Foundation

// MARK: - Domain

/// 与 `ResultClarificationPrimaryDomainLibrary.Domain.id` 对齐。
enum ResultDomain: String, Codable, CaseIterable, Hashable {
    case wealthIncome = "wealth_income"
    case startupCareer = "startup_career"
    case examCertification = "exam_certification"
    case learningGrowth = "learning_growth"
    case jobHunting = "job_hunting"
    case healthManagement = "health_management"
    case appearance = "appearance"
    case dating = "dating"
    case marriageFamily = "marriage_family"
    case social = "social"
    case emotionPsychology = "emotion_psychology"
    case discipline = "discipline"
    case timeManagement = "time_management"
    case contentCreation = "content_creation"
    case selfMedia = "self_media"
    case hobby = "hobby"
    case lifeDirection = "life_direction"
    case wealthFreedom = "wealth_freedom"
    case spirituality = "spirituality"
    case livingEnvironment = "living_environment"
    case dreamAchievement = "dream_achievement"
}

// MARK: - Stage

enum GoalSessionStage: String, Codable, Equatable {
    case idle
    case classifyingDomain
    case domainConfirmation
    case exploring
    case choosingResult
    case confirmingResult
    case goalSwitchPending
    case handoffValidation
    case converged
}

// MARK: - Candidates

enum ResultCompletionKind: String, Codable, Equatable {
    case count
    case amount
    case status
    case relationship
    case qualification
    case milestone
}

struct ResultCandidateID: Hashable, Codable, Equatable {
    let rawValue: String
}

struct ResultCandidate: Equatable, Codable, Identifiable {
    let id: ResultCandidateID
    let domain: ResultDomain
    let text: String
    let completionKind: ResultCompletionKind
}

struct ResultChoice: Equatable, Codable {
    let candidateID: ResultCandidateID?
    let text: String
}

// MARK: - Goal switch overlay payload

struct PendingGoalSwitch: Equatable, Codable {
    let preservedStage: GoalSessionStage
    let preservedCandidates: [ResultCandidate]
    let preservedPath: [ResultChoice]
    var pendingNewGoal: String
    var suggestedDomain: ResultDomain?
    var updateCount: Int

    static func make(
        pendingNewGoal: String,
        preservedStage: GoalSessionStage,
        preservedCandidates: [ResultCandidate] = [],
        preservedPath: [ResultChoice] = [],
        suggestedDomain: ResultDomain? = nil
    ) -> PendingGoalSwitch {
        PendingGoalSwitch(
            preservedStage: preservedStage,
            preservedCandidates: preservedCandidates,
            preservedPath: preservedPath,
            pendingNewGoal: pendingNewGoal.trimmingCharacters(in: .whitespacesAndNewlines),
            suggestedDomain: suggestedDomain,
            updateCount: 1
        )
    }
}

enum SessionOverlay: Equatable, Codable {
    case goalSwitchPending(PendingGoalSwitch)
    case awaitingFreeInput(prompt: String)
    case abandonWarning(PendingGoalSwitch)

    var isGoalSwitchPending: Bool {
        if case .goalSwitchPending = self { return true }
        return false
    }

    var isAwaitingFreeInput: Bool {
        if case .awaitingFreeInput = self { return true }
        return false
    }

    var isAbandonWarning: Bool {
        if case .abandonWarning = self { return true }
        return false
    }
}

// MARK: - Session state

struct GoalSessionState: Equatable, Codable {
    let goalId: UUID
    var originalInput: String
    var currentGoalText: String
    var currentDomain: ResultDomain?
    var currentResult: String?
    var confirmedPath: [ResultChoice]
    var stage: GoalSessionStage
    var overlay: SessionOverlay?
    var candidates: [ResultCandidate]
    var roundCount: Int
    var revision: Int
    var switchImmunityRevision: Int?

    static func fresh(input: String) -> GoalSessionState {
        let normalized = input.trimmingCharacters(in: .whitespacesAndNewlines)
        return GoalSessionState(
            goalId: UUID(),
            originalInput: normalized,
            currentGoalText: normalized,
            currentDomain: nil,
            currentResult: nil,
            confirmedPath: [],
            stage: normalized.isEmpty ? .idle : .classifyingDomain,
            overlay: nil,
            candidates: [],
            roundCount: 0,
            revision: 0,
            switchImmunityRevision: nil
        )
    }

    var hasSwitchImmunity: Bool {
        guard let immunity = switchImmunityRevision else { return false }
        return revision <= immunity
    }

    func validateInvariants() -> [GoalSessionInvariantError] {
        var errors: [GoalSessionInvariantError] = []

        if stage == .converged {
            let result = currentResult?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if result.isEmpty {
                errors.append(.convergedWithoutResult)
            }
        }

        switch overlay {
        case .goalSwitchPending:
            if stage != .goalSwitchPending {
                errors.append(.overlayGoalSwitchWithoutPendingStage)
            }
        case .abandonWarning:
            if stage == .goalSwitchPending || stage == .converged {
                errors.append(.abandonWarningAtInvalidStage)
            }
        case .awaitingFreeInput:
            if stage == .converged || stage == .handoffValidation {
                errors.append(.freeInputAtTerminalStage)
            }
        case nil:
            if stage == .goalSwitchPending {
                errors.append(.pendingStageWithoutOverlay)
            }
        }

        if let domain = currentDomain {
            if candidates.contains(where: { $0.domain != domain }) {
                errors.append(.candidateDomainMismatch)
            }
        }

        if let immunity = switchImmunityRevision, immunity < 0 || immunity > revision + 1 {
            errors.append(.switchImmunityRevisionOutOfRange)
        }

        return errors
    }
}

enum GoalSessionInvariantError: String, Equatable, Codable {
    case convergedWithoutResult
    case pendingStageWithoutOverlay
    case overlayGoalSwitchWithoutPendingStage
    case candidateDomainMismatch
    case abandonWarningAtInvalidStage
    case freeInputAtTerminalStage
    case switchImmunityRevisionOutOfRange
}

typealias Stage = GoalSessionStage

// MARK: - Reducer events / effects / output

enum SwitchChoice: String, Codable, Equatable {
    case continueCurrent
    case discardAndSwitch
    case saveAndCreate
}

enum EffectKind: String, Codable, Equatable {
    case classifyDomainWithAI
    case savePendingDraft
    case proceedToValidation
    case recordDiagnostic
}

enum GoalSessionEvent: Equatable {
    case userSubmitted(String)
    case domainClassified(DomainAIClassificationResponse)
    case domainSelected(ResultDomain)
    case candidateSelected(ResultCandidateID)
    case convergenceApproved(String)
    case convergenceRejected(ClarificationGap)
    case switchChoice(SwitchChoice)
    case draftSaved(UUID)
    case sideEffectFailed(EffectKind, message: String)
}

enum GoalSessionEffect: Equatable {
    case classifyDomainWithAI(DomainAIClassificationRequest)
    case savePendingDraft(PendingGoalDraft)
    case proceedToValidation(String)
    case recordDiagnostic(String)
}

enum OutputIntent: Equatable {
    case askDomainConfirmation(question: String, domains: [ResultDomain])
    case offerResultCandidates(question: String, candidates: [ResultCandidate])
    case askForSpecificResult(question: String, candidates: [ResultCandidate])
    case confirmGoalSwitch(currentGoal: String, pendingGoal: String, updated: Bool)
    case confirmAbandonWarning(currentGoal: String, pendingGoal: String)
    case softGoalConfirm(currentGoal: String, newInput: String)
    case awaitingFreeInput(prompt: String)
    case confirmResult(String)
    case proceedToValidation(String)
    case recoverableError(String)
}

struct ClarificationGap: Equatable, Codable {
    let weakText: String
    let question: String
    let candidates: [ResultCandidate]
}

struct PendingGoalDraft: Equatable, Codable, Identifiable {
    let id: UUID
    let sourceGoalId: UUID
    let originalInput: String
    let currentGoalText: String
    let currentDomain: ResultDomain?
    let confirmedPath: [ResultChoice]
    let stage: GoalSessionStage
    let savedAt: Date
}

struct GoalSessionTransition: Equatable {
    let state: GoalSessionState
    let effects: [GoalSessionEffect]
    let output: OutputIntent?
}
