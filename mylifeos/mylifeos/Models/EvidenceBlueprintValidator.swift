//
//  EvidenceBlueprintValidator.swift
//  mylifeos
//
//  RMP 证据驱动蓝图引擎 V3 · 审查器
//

import Foundation

enum EvidenceBlueprintValidator {
    /// 无法直接产生证据的动词 —— 出现在关卡/动作名称中直接 FAIL
    static let forbiddenFakeEffortTokens: [String] = [
        "学习", "准备", "整理", "研究", "记录", "规划",
        "优化", "提升", "提高", "完善", "分析",
        "继续努力", "继续坚持", "继续做", "加强",
        "思考", "读书", "看资料", "市场分析",
    ]

    /// 禁止的时间顺序阶段名
    static let forbiddenTimePhaseNames: [String] = [
        "准备阶段", "学习阶段", "推进阶段", "收获阶段",
        "调研准备", "基础补漏", "习惯稳定", "能力建设",
        "现状澄清", "路径验证", "成果达成", "产品打造",
        "产品打磨", "模考冲刺", "能力补强",
        "收尾阶段", "冲刺阶段",
    ]

    private static let evidenceMeasurementAllowlist: [String] = [
        "记录体重", "体重记录", "称重", "记录本周体重", "记录今日体重",
        "记录睡眠", "睡眠记录", "记录血压", "记录血糖",
    ]

    static func score(_ blueprint: EvidenceBlueprint) -> EvidenceBlueprintAuditScore {
        var breakdown: [String: Int] = [:]
        var failures: [String] = []
        let baseFailures = validate(blueprint)

        let evidenceDrivenFailures = baseFailures.filter {
            $0.contains("证据阶段") || $0.contains("未说明获得什么证据") || $0.contains("时间顺序")
        }
        if evidenceDrivenFailures.isEmpty,
           !blueprint.stages.isEmpty,
           blueprint.stages.allSatisfy({ !$0.evidenceGained.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
            breakdown["evidenceDriven"] = 2
        } else {
            breakdown["evidenceDriven"] = 0
            failures.append("阶段不是完整证据类型")
            failures.append(contentsOf: evidenceDrivenFailures)
        }

        let allOutputText = serializedText(blueprint)
        if !containsForbiddenFakeEffort(allOutputText) {
            breakdown["noTaskPollution"] = 2
        } else {
            breakdown["noTaskPollution"] = 0
            failures.append("出现任务词污染")
        }

        let gates = blueprint.stages.flatMap(\.gates)
        if !gates.isEmpty,
           gates.allSatisfy({ !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && looksLikeStateChange($0.stateChange) && !containsForbiddenFakeEffort($0.name) && !containsForbiddenFakeEffort($0.stateChange) }) {
            breakdown["stateChangingGates"] = 2
        } else {
            breakdown["stateChangingGates"] = 0
            failures.append("存在不产生状态变化的关卡")
        }

        let actions = gates.flatMap(\.actions)
        if !actions.isEmpty,
           actions.allSatisfy({ $0.estimatedMinutes <= 15 && !$0.completionStandard.isEmpty && !$0.evidenceGained.isEmpty && !containsForbiddenFakeEffort($0.title) && !containsForbiddenFakeEffort($0.completionStandard) }) {
            breakdown["executableSteps"] = 2
        } else {
            breakdown["executableSteps"] = 0
            failures.append("存在不是 15 分钟内可开始且可验证的步骤")
        }

        let chainFailures = baseFailures.filter {
            $0.contains("最后阶段关卡") || $0.contains("语义不一致") || $0.contains("ID 重复")
        }
        if chainFailures.isEmpty,
           stagesServeSingleGoal(blueprint) {
            breakdown["chainConsistency"] = 2
        } else {
            breakdown["chainConsistency"] = 0
            failures.append("证据链与验证目标不一致")
            failures.append(contentsOf: chainFailures)
        }

        failures.append(contentsOf: baseFailures)
        let score = breakdown.values.reduce(0, +)
        let uniqueFailures = Array(Set(failures)).sorted()
        return EvidenceBlueprintAuditScore(
            score: score,
            passed: score >= 8 && uniqueFailures.isEmpty,
            decision: score >= 8 && uniqueFailures.isEmpty ? "PASS" : "REGENERATE",
            breakdown: breakdown,
            failures: uniqueFailures
        )
    }

    static func scorePlanPayload(_ plan: BlueprintPlanPayload) -> EvidenceBlueprintAuditScore {
        var breakdown: [String: Int] = [:]
        var failures: [String] = []
        let baseFailures = validatePlanPayload(plan)

        if !plan.stages.isEmpty,
           plan.stages.allSatisfy({ $0.goal.contains("证据") && !$0.goal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }),
           !baseFailures.contains(where: { $0.contains("阶段") && ($0.contains("证据") || $0.contains("时间顺序")) }) {
            breakdown["evidenceDriven"] = 2
        } else {
            breakdown["evidenceDriven"] = 0
            failures.append("阶段不是完整证据类型")
        }

        if !containsForbiddenFakeEffort(generatedPathText(plan)) {
            breakdown["noTaskPollution"] = 2
        } else {
            breakdown["noTaskPollution"] = 0
            failures.append("出现任务词污染")
        }

        let levels = plan.stages.flatMap(\.levels)
        if !levels.isEmpty,
           levels.allSatisfy({ $0.goal.contains("状态") && looksLikeStateChange($0.goal) && !containsForbiddenFakeEffort($0.name) && !containsForbiddenFakeEffort($0.goal) }) {
            breakdown["stateChangingGates"] = 2
        } else {
            breakdown["stateChangingGates"] = 0
            failures.append("存在不产生状态变化的关卡")
        }

        let actions = levels.flatMap(\.keyActions)
        if !actions.isEmpty,
           actions.allSatisfy({ $0.estimatedMinutes <= 15 && $0.doneStandard.contains("证据") && !containsForbiddenFakeEffort($0.title) && !containsForbiddenFakeEffort($0.doneStandard) }) {
            breakdown["executableSteps"] = 2
        } else {
            breakdown["executableSteps"] = 0
            failures.append("存在不是 15 分钟内可开始且可验证的步骤")
        }

        if let path = plan.verificationPath,
           !path.successPath.isEmpty,
           !path.criticalGapName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           !path.currentPriorityLevel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           !plan.territory.finalGoal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            breakdown["chainConsistency"] = 2
        } else {
            breakdown["chainConsistency"] = 0
            failures.append("证据链与验证目标不一致")
        }

        failures.append(contentsOf: baseFailures)
        let score = breakdown.values.reduce(0, +)
        let uniqueFailures = Array(Set(failures)).sorted()
        return EvidenceBlueprintAuditScore(
            score: score,
            passed: score >= 8 && uniqueFailures.isEmpty,
            decision: score >= 8 && uniqueFailures.isEmpty ? "PASS" : "REGENERATE",
            breakdown: breakdown,
            failures: uniqueFailures
        )
    }

    static func validate(_ blueprint: EvidenceBlueprint) -> [String] {
        var failures: [String] = []

        let goal = blueprint.verificationGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        if goal.isEmpty {
            failures.append("verificationGoal 为空")
        }

        if blueprint.stages.isEmpty {
            failures.append("至少需要一个证据阶段")
            return failures
        }

        if blueprint.stages.count > 6 {
            failures.append("证据阶段过多（最多 6 个）")
        }

        let stageIDs = blueprint.stages.map(\.id)
        if Set(stageIDs).count != stageIDs.count {
            failures.append("证据阶段 ID 重复")
        }

        for stage in blueprint.stages {
            failures.append(contentsOf: validateStage(stage))
        }

        if let last = blueprint.stages.max(by: { $0.order < $1.order }) {
            let lastGateNames = last.gates.map(\.name).joined(separator: " ")
            let goalLower = goal.lowercased()
            let gateLower = lastGateNames.lowercased()
            if !sharesGoalSemantics(goal: goalLower, text: gateLower) {
                failures.append("最后阶段关卡与验证目标语义不一致")
            }
        }

        return failures
    }

    static func validateStage(_ stage: EvidenceStage) -> [String] {
        var failures: [String] = []

        if stage.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            failures.append("阶段 \(stage.order) 名称为空")
        }

        if stage.evidenceGained.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            failures.append("阶段 \(stage.order) 未说明获得什么证据")
        }

        for forbidden in forbiddenTimePhaseNames where stage.name.contains(forbidden) {
            failures.append("阶段 \(stage.order) 使用了禁止的时间顺序名称：\(forbidden)")
        }

        if containsForbiddenFakeEffort(stage.name) {
            failures.append("阶段 \(stage.order)「\(stage.name)」含有假努力动词")
        }

        if stage.gates.isEmpty {
            failures.append("阶段 \(stage.order) 缺少证据关卡")
        }

        for gate in stage.gates {
            failures.append(contentsOf: validateGate(gate, stageOrder: stage.order))
        }

        return failures
    }

    static func validateGate(_ gate: EvidenceGate, stageOrder: Int) -> [String] {
        var failures: [String] = []

        let name = gate.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty {
            failures.append("阶段 \(stageOrder) 存在空名称关卡")
        }

        if gate.stateChange.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            failures.append("关卡「\(name)」未说明状态变化")
        }

        if !looksLikeStateChange(gate.stateChange) {
            failures.append("关卡「\(name)」状态变化不可验证：\(gate.stateChange)")
        }

        if containsForbiddenFakeEffort(name) {
            failures.append("关卡「\(name)」含有假努力动词，且无法直接产生证据")
        }

        if gate.actions.isEmpty {
            failures.append("关卡「\(name)」缺少最小验证动作")
        }

        for action in gate.actions {
            failures.append(contentsOf: validateAction(action, gateName: name))
        }

        return failures
    }

    static func validateAction(_ action: MinimalVerificationAction, gateName: String) -> [String] {
        var failures: [String] = []

        let title = action.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if title.isEmpty {
            failures.append("关卡「\(gateName)」存在空动作")
        }

        if action.completionStandard.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            failures.append("动作「\(title)」缺少完成标准")
        }

        if action.evidenceGained.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            failures.append("动作「\(title)」未说明完成后获得什么新证据")
        }

        if containsForbiddenFakeEffort(title) {
            failures.append("动作「\(title)」含有假努力动词，且无法直接产生证据")
        }

        if action.estimatedMinutes > 15 {
            failures.append("动作「\(title)」超过 15 分钟可开始上限（\(action.estimatedMinutes) 分钟）")
        }

        return failures
    }

    /// 检测 BlueprintPlanPayload 是否含有假努力内容
    static func validatePlanPayload(_ plan: BlueprintPlanPayload) -> [String] {
        var failures: [String] = []

        if let path = plan.verificationPath {
            if path.successPath.isEmpty {
                failures.append("缺少成功路径 successPath")
            }
            if path.criticalGapName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                failures.append("缺少当前最大缺口 criticalGapName")
            }
            let risk = path.currentStageRisk.trimmingCharacters(in: .whitespacesAndNewlines)
            for template in templateRiskFragments where risk.localizedCaseInsensitiveContains(template) {
                failures.append("阶段风险使用了模板套话：\(template)")
            }
        }

        let flag = plan.todayFirstFlag
        if flag.why.trimmingCharacters(in: .whitespacesAndNewlines).count < 8 {
            failures.append("今日第一旗缺少「为什么做」因果解释")
        }
        let after = flag.afterCompletion.trimmingCharacters(in: .whitespacesAndNewlines)
        if after.isEmpty && !flag.doneStandard.contains("获得证据") {
            failures.append("今日第一旗缺少「做完获得什么」")
        }

        for stage in plan.stages {
            if containsForbiddenFakeEffort(stage.name) {
                failures.append("阶段 \(stage.name) 含有假努力动词")
            }
            if containsForbiddenFakeEffort(stage.goal) || containsForbiddenFakeEffort(stage.passStandard) {
                failures.append("阶段 \(stage.name) 的证据表述含有假努力动词")
            }
            if stage.goal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                failures.append("阶段 \(stage.name) 未说明获得什么证据")
            } else if !stage.goal.contains("证据") {
                failures.append("阶段 \(stage.name) 的 goal 未以证据表述")
            }

            for forbidden in forbiddenTimePhaseNames where stage.name.contains(forbidden) {
                failures.append("阶段 \(stage.name) 使用了禁止的时间顺序名称")
            }

            for level in stage.levels {
                if level.goal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    failures.append("关卡 \(level.name) 未说明状态变化")
                } else if !level.goal.contains("状态") {
                    failures.append("关卡 \(level.name) 的 goal 未以状态变化表述")
                }

                if containsForbiddenFakeEffort(level.name) {
                    failures.append("关卡 \(level.name) 含有假努力动词")
                }
                if containsForbiddenFakeEffort(level.goal) || containsForbiddenFakeEffort(level.passStandard) {
                    failures.append("关卡 \(level.name) 的状态变化含有假努力动词")
                }

                for action in level.keyActions {
                    if containsForbiddenFakeEffort(action.title) {
                        failures.append("动作 \(action.title) 含有假努力动词")
                    }
                    if containsForbiddenFakeEffort(action.doneStandard) {
                        failures.append("动作 \(action.title) 的完成标准含有假努力动词")
                    }
                    if !action.doneStandard.contains("证据") {
                        failures.append("动作 \(action.title) 的完成标准未说明获得什么证据")
                    }
                }
            }
        }

        return failures
    }

    private static let templateRiskFragments = [
        "每日推进不稳定",
        "拖延",
        "懒惰",
        "连续 3 天无推进",
    ]

    static func containsForbiddenFakeEffort(_ text: String) -> Bool {
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if normalized.contains("记录"),
           evidenceMeasurementAllowlist.contains(where: { normalized.contains($0) }) {
            let withoutAllowed = evidenceMeasurementAllowlist.reduce(normalized) { partial, allowed in
                partial.replacingOccurrences(of: allowed, with: "")
            }
            return forbiddenFakeEffortTokens.contains { token in
                token != "记录" && withoutAllowed.contains(token)
            }
        }
        return forbiddenFakeEffortTokens.contains { normalized.contains($0) }
    }

    private static func serializedText(_ blueprint: EvidenceBlueprint) -> String {
        var parts = [blueprint.verificationGoal]
        for stage in blueprint.stages {
            parts.append(contentsOf: [stage.name, stage.evidenceGained, stage.stageRisk, stage.nextStageCondition])
            for gate in stage.gates {
                parts.append(contentsOf: [gate.name, gate.stateChange])
                for action in gate.actions {
                    parts.append(contentsOf: [action.title, action.completionStandard, action.evidenceGained])
                }
            }
        }
        return parts.joined(separator: " ")
    }

    private static func generatedPathText(_ plan: BlueprintPlanPayload) -> String {
        var parts: [String] = []
        if let path = plan.verificationPath {
            parts.append(contentsOf: [
                path.successPath.joined(separator: " "),
                path.criticalGapName,
                path.criticalGapReason,
                path.nextVerificationAction,
                path.nextVerificationWhy,
                path.currentPriorityLevel,
                path.currentStageRisk,
                path.nextStageCondition,
            ])
        }
        parts.append(contentsOf: [
            plan.territory.summary,
            plan.territory.currentStageName,
            plan.territory.nextStep,
            plan.todayFirstFlag.title,
            plan.todayFirstFlag.why,
            plan.todayFirstFlag.afterCompletion,
            plan.todayFirstFlag.doneStandard,
        ])
        for stage in plan.stages {
            parts.append(contentsOf: [stage.name, stage.goal, stage.whyImportant, stage.passStandard])
            for level in stage.levels {
                parts.append(contentsOf: [level.name, level.goal, level.whyImportant, level.passStandard])
                for action in level.keyActions {
                    parts.append(contentsOf: [action.title, action.why, action.doneStandard])
                    parts.append(contentsOf: action.steps)
                }
            }
        }
        return parts.joined(separator: " ")
    }

    private static func stagesServeSingleGoal(_ blueprint: EvidenceBlueprint) -> Bool {
        guard let last = blueprint.stages.max(by: { $0.order < $1.order }) else { return false }
        let lastGateNames = last.gates.map(\.name).joined(separator: " ").lowercased()
        return sharesGoalSemantics(goal: blueprint.verificationGoal.lowercased(), text: lastGateNames)
    }

    private static func looksLikeStateChange(_ text: String) -> Bool {
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if normalized.isEmpty { return false }
        let markers = [
            "从", "变成", "达到", "获得", "收到", "产生", "完成", "通过",
            "0", "1", "第一", "首位", "首次", "→", "->",
        ]
        return markers.contains { normalized.contains($0) }
    }

    private static func sharesGoalSemantics(goal: String, text: String) -> Bool {
        if text.isEmpty { return false }
        if text.contains(goal) || goal.contains(text) { return true }

        let goalTokens = tokenize(goal)
        let textTokens = tokenize(text)
        if !goalTokens.intersection(textTokens).isEmpty { return true }

        // 中文目标：提取数字 + 核心名词片段做语义匹配
        let goalNumbers = Set(goal.filter(\.isNumber))
        let textNumbers = Set(text.filter(\.isNumber))
        if !goalNumbers.isEmpty, goalNumbers == textNumbers { return true }

        let keywords = ["订单", "用户", "收入", "offer", "面试", "公斤", "斤", "分", "付费"]
        return keywords.contains { goal.contains($0) && text.contains($0) }
    }

    private static func tokenize(_ text: String) -> Set<String> {
        Set(
            text
                .lowercased()
                .components(separatedBy: CharacterSet.alphanumerics.inverted)
                .filter { $0.count >= 2 }
        )
    }
}
