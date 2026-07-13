//
//  TaskComplexityContract.swift
//  mylifeos
//
//  Contract boundary for future Task Complexity Engine patches.
//

import Foundation

enum ExpeditionStageStatus: String, Equatable {
    case completed
    case active
    case locked
}

struct ExpeditionStageDraft: Equatable {
    let id: String
    let order: Int
    let title: String
    let status: ExpeditionStageStatus
    let completionCriteria: [String]
}

struct ExpeditionSessionDraft: Equatable {
    let id: String
    let title: String
    let duration: Int
    let currentStage: Int
    let totalStages: Int
    let stages: [ExpeditionStageDraft]
}

struct TaskComplexityPatch: Equatable {
    let taskComplexity: TaskComplexity
    let expeditionSessionDraft: ExpeditionSessionDraft
}

struct TaskComplexityPatchValidation: Equatable {
    let ok: Bool
    let errors: [String]
}

let taskComplexityAllowedPatchFields = ["taskComplexity", "expeditionSessionDraft"]

func validateTaskComplexityPatch(_ patch: TaskComplexityPatch) -> TaskComplexityPatchValidation {
    var errors: [String] = []
    let complexity = patch.taskComplexity
    let draft = patch.expeditionSessionDraft

    if complexity.complexityScore < 0 || complexity.complexityScore > 10 || !complexity.complexityScore.isFinite {
        errors.append("complexityScore must be finite and within 0...10")
    }
    if complexity.estimatedMinutes <= 0 {
        errors.append("estimatedMinutes must be positive")
    }
    if ![2, 3, 5].contains(complexity.recommendedStages) {
        errors.append("recommendedStages must be 2, 3, or 5")
    }
    if generateStages(complexityScore: complexity.complexityScore) != complexity.recommendedStages {
        errors.append("recommendedStages must match complexityScore mapping")
    }
    if draft.id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
        errors.append("expeditionSessionDraft.id is empty")
    }
    if draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
        errors.append("expeditionSessionDraft.title is empty")
    }
    if draft.duration <= 0 {
        errors.append("expeditionSessionDraft.duration must be positive")
    }
    if draft.totalStages != complexity.recommendedStages {
        errors.append("totalStages must equal recommendedStages")
    }
    if draft.stages.count != draft.totalStages {
        errors.append("stages.count must equal totalStages")
    }
    if draft.currentStage < 1 || draft.currentStage > max(1, draft.totalStages) {
        errors.append("currentStage is out of range")
    }

    let activeStages = draft.stages.filter { $0.status == .active }
    if activeStages.count != 1 {
        errors.append("exactly one stage must be active")
    }
    if activeStages.first?.order != draft.currentStage {
        errors.append("active stage order must equal currentStage")
    }

    let expectedOrders = Array(1 ... max(1, draft.stages.count))
    let actualOrders = draft.stages.map(\.order)
    if actualOrders != expectedOrders {
        errors.append("stage orders must start at 1 and be continuous")
    }

    var stageIds: Set<String> = []
    for stage in draft.stages {
        if stage.id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            errors.append("stage id is empty")
        }
        if !stageIds.insert(stage.id).inserted {
            errors.append("duplicate stage id: \(stage.id)")
        }
        if stage.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            errors.append("stage \(stage.order) title is empty")
        }
        if stage.completionCriteria.map({ $0.trimmingCharacters(in: .whitespacesAndNewlines) }).filter({ !$0.isEmpty }).isEmpty {
            errors.append("stage \(stage.order) completionCriteria is empty")
        }
        if stage.order > draft.currentStage && stage.status != .locked {
            errors.append("future stage \(stage.order) must be locked")
        }
        if stage.order < draft.currentStage && stage.status != .completed {
            errors.append("past stage \(stage.order) must be completed")
        }
    }

    return TaskComplexityPatchValidation(ok: errors.isEmpty, errors: errors)
}
