//
//  TaskComplexityEngine.swift
//  mylifeos
//
//  Deterministic RMP engine: Task Complexity Knowledge Library -> TaskComplexityPatch.
//

import Foundation

struct TaskComplexityInput: Equatable {
    let goalTitle: String
    let actionTitle: String
    let actionDescription: String?
    let successCriteria: String?
    let expectedEvidence: String?

    init(
        goalTitle: String,
        actionTitle: String,
        actionDescription: String? = nil,
        successCriteria: String? = nil,
        expectedEvidence: String? = nil
    ) {
        self.goalTitle = goalTitle
        self.actionTitle = actionTitle
        self.actionDescription = actionDescription
        self.successCriteria = successCriteria
        self.expectedEvidence = expectedEvidence
    }
}

enum TaskComplexityEngine {
    static func makePatch(input: TaskComplexityInput) -> TaskComplexityPatch {
        let actionTitle = clean(input.actionTitle, fallback: input.goalTitle)
        let complexity = classifyTaskComplexity(goalTitle: actionTitle)
        let draft = ExpeditionSessionDraft(
            id: makeSessionId(actionTitle: actionTitle),
            title: actionTitle,
            duration: complexity.estimatedMinutes,
            currentStage: 1,
            totalStages: complexity.recommendedStages,
            stages: makeStages(
                title: actionTitle,
                complexity: complexity,
                successCriteria: input.successCriteria,
                expectedEvidence: input.expectedEvidence
            )
        )
        return TaskComplexityPatch(taskComplexity: complexity, expeditionSessionDraft: draft)
    }

    private static func makeStages(
        title: String,
        complexity: TaskComplexity,
        successCriteria: String?,
        expectedEvidence: String?
    ) -> [ExpeditionStageDraft] {
        let templates = stageTemplates(for: complexity.band, title: title)
        return (0..<complexity.recommendedStages).map { index in
            let order = index + 1
            let template = templates[min(index, templates.count - 1)]
            let criteria = completionCriteria(
                order: order,
                total: complexity.recommendedStages,
                templateCriteria: template.criteria,
                successCriteria: successCriteria,
                expectedEvidence: expectedEvidence
            )
            return ExpeditionStageDraft(
                id: "stage-\(order)",
                order: order,
                title: template.title,
                status: order == 1 ? .active : .locked,
                completionCriteria: criteria
            )
        }
    }

    private static func stageTemplates(for band: TaskComplexityBand, title: String) -> [(title: String, criteria: [String])] {
        switch band {
        case .low:
            return [
                ("开始行动", ["完成当前动作"]),
                ("确认完成", ["确认动作已经发生"]),
            ]
        case .medium:
            return [
                ("确认推进点", ["明确当前要改变什么"]),
                ("完成核心调整", ["完成一个可见变化"]),
                ("检查完成体验", ["确认结果可被看到或说明"]),
            ]
        case .high:
            return [
                ("确认方向", ["明确本轮最小目标"]),
                ("拆出关键路径", ["选出最重要推进线"]),
                ("完成核心推进", ["交付一个可验证变化"]),
                ("处理阻塞反馈", ["记录风险或下一步"]),
                ("抵达本轮终点", ["确认本轮产出"]),
            ]
        }
    }

    private static func completionCriteria(
        order: Int,
        total: Int,
        templateCriteria: [String],
        successCriteria: String?,
        expectedEvidence: String?
    ) -> [String] {
        var criteria = templateCriteria
        if order == total, let expectedEvidence = cleanOptional(expectedEvidence) {
            criteria.append(expectedEvidence)
        } else if order == 1, let successCriteria = cleanOptional(successCriteria) {
            criteria.append(successCriteria)
        }
        return Array(criteria.prefix(2))
    }

    private static func makeSessionId(actionTitle: String) -> String {
        let normalized = actionTitle
            .lowercased()
            .unicodeScalars
            .map { CharacterSet.alphanumerics.contains($0) ? Character($0) : "-" }
            .reduce(into: "") { $0.append($1) }
            .split(separator: "-")
            .prefix(4)
            .joined(separator: "-")
        return "task-complexity-\(normalized.isEmpty ? "session" : normalized)"
    }

    private static func clean(_ value: String, fallback: String) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        let fallbackTrimmed = fallback.trimmingCharacters(in: .whitespacesAndNewlines)
        return fallbackTrimmed.isEmpty ? "当前行动" : fallbackTrimmed
    }

    private static func cleanOptional(_ value: String?) -> String? {
        guard let value else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
