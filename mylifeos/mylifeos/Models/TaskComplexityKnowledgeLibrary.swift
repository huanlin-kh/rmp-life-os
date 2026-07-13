//
//  TaskComplexityKnowledgeLibrary.swift
//  mylifeos
//
//  RMP Task Complexity Knowledge Library: maps real-world action goals to compact expedition stage counts.
//

import Foundation

enum TaskComplexityBand: String, CaseIterable, Equatable {
    case low
    case medium
    case high
}

struct TaskComplexity: Equatable, CustomStringConvertible {
    let complexityScore: Double
    let estimatedMinutes: Int
    let recommendedStages: Int
    let band: TaskComplexityBand
    let reasons: [String]

    var description: String {
        "TaskComplexity(score: \(complexityScore), minutes: \(estimatedMinutes), stages: \(recommendedStages), band: \(band.rawValue))"
    }
}

struct TaskComplexityRule: Equatable {
    let id: String
    let band: TaskComplexityBand
    let scoreRange: ClosedRange<Double>
    let estimatedMinuteRange: ClosedRange<Int>
    let recommendedStages: Int
    let examples: [String]
    let signalCriteria: [String]
}

struct TaskComplexityLibraryValidation: Equatable {
    let ok: Bool
    let errors: [String]
}

let taskComplexityRules: [TaskComplexityRule] = [
    TaskComplexityRule(
        id: "task-complexity-low",
        band: .low,
        scoreRange: 0 ... 3,
        estimatedMinuteRange: 1 ... 5,
        recommendedStages: 2,
        examples: ["喝水", "打开文件", "发送一条确认消息"],
        signalCriteria: ["single action", "within five minutes", "no obvious artifact", "low uncertainty"]
    ),
    TaskComplexityRule(
        id: "task-complexity-medium",
        band: .medium,
        scoreRange: 3.01 ... 6,
        estimatedMinuteRange: 6 ... 30,
        recommendedStages: 3,
        examples: ["修改首页UI", "写3条市场反馈", "优化首页路线设计"],
        signalCriteria: ["two to four actions", "simple artifact", "visible change", "moderate uncertainty"]
    ),
    TaskComplexityRule(
        id: "task-complexity-high",
        band: .high,
        scoreRange: 6.01 ... 10,
        estimatedMinuteRange: 31 ... 120,
        recommendedStages: 5,
        examples: ["开发App", "完成产品上线方案", "设计并上线完整增长系统"],
        signalCriteria: ["multi-step task", "long-cycle work", "high uncertainty", "many dependencies"]
    ),
]

func generateStages(complexityScore score: Double) -> Int {
    if score <= 3 { return 2 }
    if score <= 6 { return 3 }
    return 5
}

func classifyTaskComplexity(goalTitle: String) -> TaskComplexity {
    let normalized = normalizeTaskComplexityText(goalTitle)
    let rule = matchingTaskComplexityRule(for: normalized)
    let score: Double
    let minutes: Int

    switch rule.band {
    case .low:
        score = 2
        minutes = 5
    case .medium:
        score = 5
        minutes = 15
    case .high:
        score = 8
        minutes = 45
    }

    return TaskComplexity(
        complexityScore: score,
        estimatedMinutes: minutes,
        recommendedStages: generateStages(complexityScore: score),
        band: rule.band,
        reasons: rule.signalCriteria
    )
}

func validateTaskComplexityKnowledgeLibrary() -> TaskComplexityLibraryValidation {
    var errors: [String] = []
    var ids: Set<String> = []

    for rule in taskComplexityRules {
        if rule.id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            errors.append("rule id is empty")
        }
        if !ids.insert(rule.id).inserted {
            errors.append("duplicate rule id: \(rule.id)")
        }
        if rule.scoreRange.lowerBound < 0 || rule.scoreRange.upperBound > 10 {
            errors.append("score range out of bounds for \(rule.id)")
        }
        if rule.estimatedMinuteRange.lowerBound <= 0 {
            errors.append("estimated minutes must be positive for \(rule.id)")
        }
        if ![2, 3, 5].contains(rule.recommendedStages) {
            errors.append("invalid recommended stages for \(rule.id)")
        }
        if rule.examples.count < 3 {
            errors.append("rule \(rule.id) must include at least three examples")
        }
        if rule.signalCriteria.isEmpty {
            errors.append("rule \(rule.id) has no signal criteria")
        }
        let stageFromScore = generateStages(complexityScore: rule.scoreRange.upperBound)
        if stageFromScore != rule.recommendedStages {
            errors.append("stage mapping mismatch for \(rule.id)")
        }
    }

    let coveredBands = Set(taskComplexityRules.map(\.band))
    for band in TaskComplexityBand.allCases where !coveredBands.contains(band) {
        errors.append("missing band: \(band.rawValue)")
    }

    return TaskComplexityLibraryValidation(ok: errors.isEmpty, errors: errors)
}

private func matchingTaskComplexityRule(for normalized: String) -> TaskComplexityRule {
    if taskComplexityRules[0].examples.contains(where: { normalizeTaskComplexityText($0) == normalized }) {
        return taskComplexityRules[0]
    }
    if taskComplexityRules[1].examples.contains(where: { normalizeTaskComplexityText($0) == normalized }) {
        return taskComplexityRules[1]
    }
    if taskComplexityRules[2].examples.contains(where: { normalizeTaskComplexityText($0) == normalized }) {
        return taskComplexityRules[2]
    }

    if normalized.contains("开发") || normalized.contains("上线") || normalized.contains("系统") || normalized.contains("app") {
        return taskComplexityRules[2]
    }
    if normalized.contains("修改") || normalized.contains("优化") || normalized.contains("写") || normalized.contains("整理") {
        return taskComplexityRules[1]
    }
    return taskComplexityRules[0]
}

private func normalizeTaskComplexityText(_ value: String) -> String {
    value
        .lowercased()
        .replacingOccurrences(of: " ", with: "")
        .replacingOccurrences(of: "　", with: "")
}
