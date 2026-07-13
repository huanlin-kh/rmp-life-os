//
//  TerritoryPlanningBlueprintPreview.swift
//  mylifeos
//
//  新建领地 · AI 蓝图规划结果预览（统计与路线节点）
//

import Foundation

enum TerritoryPlanningBlueprintListKind: String, Equatable {
    case stages
    case levels
    case keyActions

    var titlePrefix: String {
        switch self {
        case .stages: return "阶段"
        case .levels: return "关卡"
        case .keyActions: return "关键动作"
        }
    }

    var routeNodeKind: TerritoryPlanningBlueprintPreview.RouteNode.Kind {
        switch self {
        case .stages: return .stage
        case .levels: return .level
        case .keyActions: return .keyAction
        }
    }

    var routeNodeID: String {
        switch self {
        case .stages: return "stage-1"
        case .levels: return "level-1"
        case .keyActions: return "action-1"
        }
    }
}

private extension String {
    func ifEmpty(_ fallback: String) -> String {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? fallback : trimmed
    }
}

/// 蓝图总览（对齐 AI 蓝图规划师输出）
struct TerritoryPlanningBlueprintOverview: Equatable {
    var territory: String = ""
    var northStarResult: String = ""
    var mainLine: String = ""
    var verificationGoal: String = ""
    var currentPosition: String = ""
    var successPath: [String] = []
    var criticalGapName: String = ""
    var criticalGapReason: String = ""
    var nextStageCondition: String = ""
}

struct TerritoryPlanningStageLevelBlueprint: Equatable, Identifiable {
    let id: String
    var name: String
    var steps: [String]
}

struct TerritoryPlanningStageBlueprint: Equatable, Identifiable {
    let id: String
    var name: String
    var purpose: String
    var completionMark: String
    var levels: [TerritoryPlanningStageLevelBlueprint]
}

struct TerritoryPlanningPriorityFocus: Equatable {
    var stageLevelLabel: String = ""
    var reason: String = ""
    var criticalGapName: String = ""
}

struct TerritoryPlanningFirstFlagDetail: Equatable {
    var task: String = ""
    var why: String = ""
    var afterCompletion: String = ""
    var estimatedMinutes: Int = 15
    var doneStandard: String = ""
    var evidenceHint: String = "文字记录或截图"
}

struct TerritoryPlanningBlueprintPreview: Equatable {
    static let defaultAdjustmentRules: [String] = [
        "当前位置是否判断错误",
        "障碍是否识别错误",
        "时间资源是否过高估计",
        "验证目标是否过大",
    ]

    struct RouteNode: Identifiable, Equatable {
        enum Kind: String, Equatable {
            case ultimateGoal
            case stage
            case level
            case keyAction
        }

        let id: String
        let kind: Kind
        var title: String
        var subtitle: String
        var badge: String
    }

    struct DetailItem: Identifiable, Equatable {
        let id: String
        var title: String
        var subtitle: String
    }

    let territoryCount: Int
    var routeNodes: [RouteNode]
    var allStages: [DetailItem]
    var allLevels: [DetailItem]
    var allKeyActions: [DetailItem]
    var overview: TerritoryPlanningBlueprintOverview = .init()
    var stageBlueprints: [TerritoryPlanningStageBlueprint] = []
    var priorityFocus: TerritoryPlanningPriorityFocus = .init()
    var firstFlagDetail: TerritoryPlanningFirstFlagDetail = .init()
    var riskReminders: [String] = []

    var stageCount: Int { allStages.count }
    var levelCount: Int { allLevels.count }
    var keyActionCount: Int { allKeyActions.count }

    mutating func deleteItems(for kind: TerritoryPlanningBlueprintListKind, at offsets: IndexSet) {
        switch kind {
        case .stages:
            allStages = deleteItems(from: allStages, at: offsets)
        case .levels:
            allLevels = deleteItems(from: allLevels, at: offsets)
        case .keyActions:
            allKeyActions = deleteItems(from: allKeyActions, at: offsets)
        }
        renumberItems(for: kind)
        syncRoutePreview(for: kind)
    }

    private func deleteItems(from items: [DetailItem], at offsets: IndexSet) -> [DetailItem] {
        var next = items
        for index in offsets.sorted(by: >) {
            guard next.indices.contains(index) else { continue }
            next.remove(at: index)
        }
        return next
    }

    mutating func updateItem(
        for kind: TerritoryPlanningBlueprintListKind,
        id: String,
        title: String,
        subtitle: String
    ) {
        switch kind {
        case .stages:
            guard let index = allStages.firstIndex(where: { $0.id == id }) else { return }
            allStages[index].title = title
            allStages[index].subtitle = subtitle
        case .levels:
            guard let index = allLevels.firstIndex(where: { $0.id == id }) else { return }
            allLevels[index].title = title
            allLevels[index].subtitle = subtitle
        case .keyActions:
            guard let index = allKeyActions.firstIndex(where: { $0.id == id }) else { return }
            allKeyActions[index].title = title
            allKeyActions[index].subtitle = subtitle
        }
        syncRoutePreview(for: kind)
    }

    @discardableResult
    mutating func addItem(
        for kind: TerritoryPlanningBlueprintListKind,
        title: String,
        subtitle: String
    ) -> String {
        let id = "\(kind.rawValue)-\(UUID().uuidString.prefix(8))"
        let item = DetailItem(id: id, title: title, subtitle: subtitle)
        switch kind {
        case .stages:
            allStages.append(item)
        case .levels:
            allLevels.append(item)
        case .keyActions:
            allKeyActions.append(item)
        }
        renumberItems(for: kind)
        syncRoutePreview(for: kind)
        return id
    }

    func defaultNewItemTitle(for kind: TerritoryPlanningBlueprintListKind) -> String {
        let order: Int
        let body: String
        switch kind {
        case .stages:
            order = allStages.count + 1
            body = "新阶段"
        case .levels:
            order = allLevels.count + 1
            body = "新关卡"
        case .keyActions:
            order = allKeyActions.count + 1
            body = "新关键动作"
        }
        return "\(kind.titlePrefix) \(order) \(body)"
    }

    func defaultNewItemSubtitle(for kind: TerritoryPlanningBlueprintListKind) -> String {
        switch kind {
        case .stages:
            return "目标：补充本阶段要达成的里程碑"
        case .levels:
            let stageIndex = max(1, (allLevels.count / 5) + 1)
            return "所属阶段 \(stageIndex) · 完成标准：待补充"
        case .keyActions:
            let levelIndex = max(1, allKeyActions.count / 3 + 1)
            return "所属关卡 \(levelIndex) · 待补充具体动作"
        }
    }

    private mutating func renumberItems(for kind: TerritoryPlanningBlueprintListKind) {
        switch kind {
        case .stages:
            allStages = renumbered(allStages, prefix: kind.titlePrefix)
        case .levels:
            allLevels = renumbered(allLevels, prefix: kind.titlePrefix)
        case .keyActions:
            allKeyActions = renumbered(allKeyActions, prefix: kind.titlePrefix)
        }
    }

    private func renumbered(_ items: [DetailItem], prefix: String) -> [DetailItem] {
        items.enumerated().map { index, item in
            let body = stripOrderPrefix(from: item.title, prefix: prefix)
            return DetailItem(
                id: item.id,
                title: "\(prefix) \(index + 1) \(body)".trimmingCharacters(in: .whitespaces),
                subtitle: item.subtitle
            )
        }
    }

    private func stripOrderPrefix(from title: String, prefix: String) -> String {
        let pattern = "^\(NSRegularExpression.escapedPattern(for: prefix))\\s+\\d+\\s+"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return title }
        let range = NSRange(title.startIndex ..< title.endIndex, in: title)
        let stripped = regex.stringByReplacingMatches(in: title, range: range, withTemplate: "")
        let trimmed = stripped.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? title : trimmed
    }

    private mutating func syncRoutePreview(for kind: TerritoryPlanningBlueprintListKind) {
        let firstItem: DetailItem?
        switch kind {
        case .stages: firstItem = allStages.first
        case .levels: firstItem = allLevels.first
        case .keyActions: firstItem = allKeyActions.first
        }

        if let index = routeNodes.firstIndex(where: { $0.id == kind.routeNodeID }) {
            guard let firstItem else {
                routeNodes.remove(at: index)
                return
            }
            routeNodes[index].title = firstItem.title
            routeNodes[index].subtitle = firstItem.subtitle
            routeNodes[index].badge = "\(kind.titlePrefix) 1"
            return
        }

        guard let firstItem else { return }
        let node = RouteNode(
            id: kind.routeNodeID,
            kind: kind.routeNodeKind,
            title: firstItem.title,
            subtitle: firstItem.subtitle,
            badge: "\(kind.titlePrefix) 1"
        )
        routeNodes.insert(node, at: routeInsertIndex(for: kind))
    }

    private func routeInsertIndex(for kind: TerritoryPlanningBlueprintListKind) -> Int {
        switch kind {
        case .stages:
            if let ultimate = routeNodes.firstIndex(where: { $0.kind == .ultimateGoal }) {
                return ultimate + 1
            }
            return routeNodes.count
        case .levels:
            if let stage = routeNodes.firstIndex(where: { $0.kind == .stage }) {
                return stage + 1
            }
            if let ultimate = routeNodes.firstIndex(where: { $0.kind == .ultimateGoal }) {
                return ultimate + 1
            }
            return routeNodes.count
        case .keyActions:
            if let level = routeNodes.firstIndex(where: { $0.kind == .level }) {
                return level + 1
            }
            if let stage = routeNodes.firstIndex(where: { $0.kind == .stage }) {
                return stage + 1
            }
            if let ultimate = routeNodes.firstIndex(where: { $0.kind == .ultimateGoal }) {
                return ultimate + 1
            }
            return routeNodes.count
        }
    }

    static func from(draft: TerritoryPlanningDraft) -> TerritoryPlanningBlueprintPreview {
        let input = TerritoryPlanningBlueprintInputBuilder.makeInput(draft: draft)
        let plan = BlueprintPlanLocalBuilder.enrichStandards(
            in: BlueprintPlanLocalBuilder.build(input: input),
            input: input
        )
        return from(plan: plan, draft: draft)
    }

    static func from(plan: BlueprintPlanPayload, draft: TerritoryPlanningDraft? = nil) -> TerritoryPlanningBlueprintPreview {
        let territoryName = plan.territory.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalGoal = plan.territory.finalGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        let territoryLabel = territoryName.isEmpty ? "专属领地" : "\(territoryName) 领地"
        let endpointLabel = finalGoal.isEmpty ? "达成你的终极目标" : finalGoal

        let allStages = plan.stages.enumerated().map { index, stage in
            DetailItem(
                id: stage.id.ifEmpty("stage-\(index + 1)"),
                title: "阶段 \(index + 1) \(stage.name.ifEmpty("阶段目标"))",
                subtitle: "目标：\(stage.goal.ifEmpty(stage.passStandard)) · 通关标准：\(stage.passStandard.ifEmpty("完成本阶段验收"))"
            )
        }

        var allLevels: [DetailItem] = []
        var allKeyActions: [DetailItem] = []
        var levelOrder = 0
        var actionOrder = 0

        for (stageIndex, stage) in plan.stages.enumerated() {
            for level in stage.levels {
                levelOrder += 1
                allLevels.append(
                    DetailItem(
                        id: level.id.ifEmpty("level-\(levelOrder)"),
                        title: "关卡 \(levelOrder) \(level.name.ifEmpty("可验证关卡"))",
                        subtitle: "所属阶段 \(stageIndex + 1) · 完成标准：\(level.passStandard.ifEmpty(level.goal))"
                    )
                )

                for action in level.keyActions {
                    actionOrder += 1
                    allKeyActions.append(
                        DetailItem(
                            id: action.id.ifEmpty("action-\(actionOrder)"),
                            title: "关键动作 \(actionOrder) \(action.title.ifEmpty("推进动作"))",
                            subtitle: "所属关卡 \(levelOrder) · 完成标准：\(action.doneStandard.ifEmpty(action.steps.joined(separator: "；")))"
                        )
                    )
                }
            }
        }

        let routeStage = allStages.first ?? DetailItem(
            id: "stage-1",
            title: "阶段 1 \(plan.territory.currentStageName.ifEmpty("当前阶段"))",
            subtitle: "目标：\(plan.territory.nextStep.ifEmpty(plan.todayFirstFlag.title))"
        )
        let routeLevel = allLevels.first ?? DetailItem(
            id: "level-1",
            title: "关卡 1 \(plan.todayFirstFlag.sourceLevelId.ifEmpty("今日起步关"))",
            subtitle: "完成标准：\(plan.todayFirstFlag.doneStandard)"
        )
        let routeAction = allKeyActions.first ?? DetailItem(
            id: "action-1",
            title: "关键动作 1 \(plan.todayFirstFlag.title)",
            subtitle: "所属关卡 1 · 完成标准：\(plan.todayFirstFlag.doneStandard)"
        )

        let preview = buildPreview(
            territoryLabel: territoryLabel,
            endpointLabel: endpointLabel,
            stageName: routeStage.title,
            stageGoal: routeStage.subtitle,
            levelTitle: routeLevel.title,
            levelGoal: routeLevel.subtitle,
            keyActionTitle: routeAction.title,
            keyActionGoal: routeAction.subtitle,
            allStages: allStages,
            allLevels: allLevels,
            allKeyActions: allKeyActions
        )
        return applyPlannerDisplay(to: preview, plan: plan, draft: draft)
    }

    func enriched(with draft: TerritoryPlanningDraft) -> TerritoryPlanningBlueprintPreview {
        let input = TerritoryPlanningBlueprintInputBuilder.makeInput(draft: draft)
        let plan = BlueprintPlanLocalBuilder.enrichStandards(
            in: BlueprintPlanLocalBuilder.build(input: input),
            input: input
        )
        return Self.applyPlannerDisplay(to: self, plan: plan, draft: draft)
    }

    private static func applyPlannerDisplay(
        to preview: TerritoryPlanningBlueprintPreview,
        plan: BlueprintPlanPayload,
        draft: TerritoryPlanningDraft?
    ) -> TerritoryPlanningBlueprintPreview {
        var next = preview
        next.overview = makeOverview(plan: plan, draft: draft)
        next.stageBlueprints = makeStageBlueprints(from: plan)
        next.priorityFocus = makePriorityFocus(plan: plan)
        next.firstFlagDetail = makeFirstFlagDetail(from: plan)
        next.riskReminders = makeRiskReminders(plan: plan, draft: draft)
        return next
    }

    private static func makeOverview(
        plan: BlueprintPlanPayload,
        draft: TerritoryPlanningDraft?
    ) -> TerritoryPlanningBlueprintOverview {
        let territory = firstNonEmpty([
            draft?.territoryName ?? "",
            plan.territory.name
        ])
        let northStar = firstNonEmpty([
            draft?.vagueWish ?? "",
            draft?.endpoint ?? "",
            plan.territory.finalGoal
        ])
        let mainLine = firstNonEmpty([
            draft?.planningPath ?? "",
            draft?.aiPrimaryPathRecommendation ?? "",
            draft?.specificGoal ?? "",
            plan.territory.summary
        ])
        let verificationGoal = firstNonEmpty([
            draft?.specificGoal ?? "",
            draft?.aiPrimaryGoalRecommendation ?? "",
            plan.territory.finalGoal
        ])
        let positionParts = [
            draft?.evidencePhaseLabel ?? "",
            draft?.positionEvidenceSummary ?? "",
            draft?.planningStageTitle ?? "",
            plan.territory.currentPosition
        ]
        .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        .filter { !$0.isEmpty }
        let currentPosition = positionParts.isEmpty
            ? plan.territory.currentPosition
            : positionParts.joined(separator: " · ")

        return TerritoryPlanningBlueprintOverview(
            territory: territory.ifEmpty("未命名领地"),
            northStarResult: northStar.ifEmpty("未设定"),
            mainLine: mainLine.ifEmpty("未设定"),
            verificationGoal: verificationGoal.ifEmpty("未设定"),
            currentPosition: currentPosition.ifEmpty("未判断"),
            successPath: plan.verificationPath?.successPath ?? [],
            criticalGapName: plan.verificationPath?.criticalGapName ?? "",
            criticalGapReason: plan.verificationPath?.criticalGapReason ?? "",
            nextStageCondition: plan.verificationPath?.nextStageCondition ?? ""
        )
    }

    private static func makeStageBlueprints(from plan: BlueprintPlanPayload) -> [TerritoryPlanningStageBlueprint] {
        plan.stages.enumerated().map { stageIndex, stage in
            let stageOrder = stageIndex + 1
            let stageName = stage.name.trimmingCharacters(in: .whitespacesAndNewlines)
            let levels = stage.levels.enumerated().map { levelIndex, level in
                let levelOrder = levelIndex + 1
                let steps = level.keyActions.flatMap { action -> [String] in
                    let trimmedSteps = action.steps
                        .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                        .filter { !$0.isEmpty }
                    if trimmedSteps.isEmpty {
                        let title = action.title.trimmingCharacters(in: .whitespacesAndNewlines)
                        return title.isEmpty ? [] : [title]
                    }
                    return trimmedSteps
                }
                let cappedSteps = Array(steps.prefix(5))
                return TerritoryPlanningStageLevelBlueprint(
                    id: level.id.ifEmpty("level-\(stageOrder)-\(levelOrder)"),
                    name: level.name.ifEmpty("关卡 \(levelOrder)"),
                    steps: cappedSteps.isEmpty ? ["完成本关关键动作并留下记录"] : cappedSteps
                )
            }
            return TerritoryPlanningStageBlueprint(
                id: stage.id.ifEmpty("stage-\(stageOrder)"),
                name: stageName.isEmpty ? "阶段 \(stageOrder)" : "阶段\(stageOrder)：\(stageName)",
                purpose: stage.goal.ifEmpty(stage.whyImportant),
                completionMark: stage.passStandard.ifEmpty("完成本阶段验收标准"),
                levels: levels
            )
        }
    }

    private static func makePriorityFocus(plan: BlueprintPlanPayload) -> TerritoryPlanningPriorityFocus {
        if let path = plan.verificationPath,
           !path.criticalGapName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return TerritoryPlanningPriorityFocus(
                stageLevelLabel: path.currentPriorityLevel.ifEmpty(path.criticalGapName),
                reason: path.criticalGapReason,
                criticalGapName: path.criticalGapName
            )
        }

        let stageIndex = plan.stages.firstIndex(where: { $0.status == "active" })
            ?? plan.stages.firstIndex(where: { $0.status != "completed" })
            ?? 0
        guard plan.stages.indices.contains(stageIndex) else {
            return TerritoryPlanningPriorityFocus(
                stageLevelLabel: plan.territory.currentStageName,
                reason: plan.territory.nextStep
            )
        }
        let stage = plan.stages[stageIndex]
        let levelIndex = stage.levels.firstIndex(where: { $0.status == "active" })
            ?? stage.levels.firstIndex(where: { $0.status != "completed" })
            ?? 0
        let level = stage.levels.indices.contains(levelIndex) ? stage.levels[levelIndex] : nil
        let stageLabel = "阶段\(stageIndex + 1)"
        let levelLabel: String
        if let level {
            levelLabel = "\(stageLabel) - 关卡\(levelIndex + 1) \(level.name)"
        } else {
            levelLabel = stageLabel
        }
        let reason = firstNonEmpty([
            plan.todayFirstFlag.why,
            plan.territory.nextStep,
            plan.territory.summary,
            level?.goal ?? stage.goal
        ])
        return TerritoryPlanningPriorityFocus(
            stageLevelLabel: levelLabel,
            reason: reason.ifEmpty("从当前位置推进到验证目标的最短路径节点"),
            criticalGapName: plan.territory.currentStageName
        )
    }

    private static func makeFirstFlagDetail(from plan: BlueprintPlanPayload) -> TerritoryPlanningFirstFlagDetail {
        let flag = plan.todayFirstFlag
        let minutes = flag.estimatedMinutes > 0 ? flag.estimatedMinutes : 15
        let task = flag.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let why = flag.why.trimmingCharacters(in: .whitespacesAndNewlines)
        let after = flag.afterCompletion.trimmingCharacters(in: .whitespacesAndNewlines)
        let done = flag.doneStandard.trimmingCharacters(in: .whitespacesAndNewlines)
        let evidence: String
        if done.localizedCaseInsensitiveContains("截图") || done.localizedCaseInsensitiveContains("照片") {
            evidence = "截图或文字记录"
        } else if done.localizedCaseInsensitiveContains("记录") {
            evidence = "文字记录或截图"
        } else {
            evidence = "完成凭证：文字记录或截图"
        }
        return TerritoryPlanningFirstFlagDetail(
            task: task.ifEmpty("完成今日第一旗"),
            why: why.ifEmpty(plan.verificationPath?.nextVerificationWhy ?? "推进当前最关键缺口"),
            afterCompletion: after.ifEmpty("获得可核对的新证据"),
            estimatedMinutes: min(minutes, 15),
            doneStandard: done.ifEmpty("做完后留一条可核对记录"),
            evidenceHint: evidence
        )
    }

    private static func makeRiskReminders(
        plan: BlueprintPlanPayload,
        draft: TerritoryPlanningDraft?
    ) -> [String] {
        if let stageRisk = plan.verificationPath?.currentStageRisk.trimmingCharacters(in: .whitespacesAndNewlines),
           !stageRisk.isEmpty {
            return [stageRisk]
        }

        var risks: [String] = []
        let obstacle = plan.territory.mainObstacle.trimmingCharacters(in: .whitespacesAndNewlines)
        if !obstacle.isEmpty {
            risks.append("障碍「\(obstacle)」可能导致推进反复停顿")
        }
        let pastFailure = draft?.pastFailure.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !pastFailure.isEmpty {
            risks.append("过往放弃模式：\(pastFailure)")
        }
        let daily = plan.territory.dailyTime.trimmingCharacters(in: .whitespacesAndNewlines)
        if daily.isEmpty {
            risks.append("时间资源未明确，容易高估每日可投入量")
        }
        if risks.isEmpty {
            risks.append("若本阶段证据迟迟拿不到，优先检查位置判断是否准确")
        }
        return Array(risks.prefix(1))
    }

    private static func firstNonEmpty(_ values: [String]) -> String {
        values
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty } ?? ""
    }

    /// 从远征领地快照还原文字版蓝图（有已生成关卡时优先用真实数据）。
    static func from(snapshot: ExpeditionTerritorySnapshot, territoryName: String) -> TerritoryPlanningBlueprintPreview {
        if let raw = snapshot.rawBlueprintPlanJSON?.data(using: .utf8),
           let plan = try? JSONDecoder().decode(BlueprintPlanPayload.self, from: raw) {
            let draft = TerritoryPlanningDraft.from(snapshot: snapshot, territoryName: territoryName)
            return from(plan: plan, draft: draft)
        }

        let draft = TerritoryPlanningDraft.from(snapshot: snapshot, territoryName: territoryName)
        let levels = snapshot.generatedLevels
        guard !levels.isEmpty else {
            return from(draft: draft)
        }

        let territory = territoryName.trimmingCharacters(in: .whitespacesAndNewlines)
        let endpoint = snapshot.ultimateGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        let territoryLabel = territory.isEmpty ? "专属领地" : "\(territory) 领地"
        let endpointLabel = endpoint.isEmpty ? "达成你的终极目标" : endpoint

        let milestoneLines = snapshot.pathMilestones
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let allStages: [DetailItem]
        if milestoneLines.isEmpty {
            allStages = levels.enumerated().map { index, level in
                DetailItem(
                    id: "stage-\(index + 1)",
                    title: "阶段 \(index + 1) \(level.title)",
                    subtitle: level.detail.isEmpty ? "目标：推进本阶段里程碑" : level.detail
                )
            }
        } else {
            allStages = milestoneLines.enumerated().map { index, title in
                DetailItem(
                    id: "stage-\(index + 1)",
                    title: title.hasPrefix("阶段") ? title : "阶段 \(index + 1) \(title)",
                    subtitle: index == 0 && !endpoint.isEmpty
                        ? "目标：围绕「\(endpoint)」拆解可执行的第一阶段"
                        : "目标：推进「\(endpoint.isEmpty ? title : endpoint)」的第 \(index + 1) 阶段里程碑"
                )
            }
        }

        let allLevels = levels.map { level in
            DetailItem(
                id: "level-\(level.order)",
                title: level.title.hasPrefix("关卡") ? level.title : "关卡 \(level.order) \(level.title)",
                subtitle: level.detail.isEmpty ? "完成标准：待补充" : level.detail
            )
        }

        var allKeyActions: [DetailItem] = []
        var actionOrder = 0
        for level in levels {
            let steps = level.milestoneSteps ?? []
            for step in steps {
                let trimmed = step.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { continue }
                actionOrder += 1
                allKeyActions.append(
                    DetailItem(
                        id: "action-\(actionOrder)",
                        title: trimmed.hasPrefix("关键动作") ? trimmed : "关键动作 \(actionOrder) \(trimmed)",
                        subtitle: "所属关卡 \(level.order) · \(trimmed)"
                    )
                )
            }
        }
        if allKeyActions.isEmpty {
            allKeyActions = levels.enumerated().map { index, level in
                DetailItem(
                    id: "action-\(index + 1)",
                    title: "关键动作 \(index + 1) 推进「\(level.title)」",
                    subtitle: "所属关卡 \(level.order) · 完成本关关键步骤"
                )
            }
        }

        let firstStage = allStages.first
        let firstLevel = allLevels.first
        let firstAction = allKeyActions.first

        let preview = buildPreview(
            territoryLabel: territoryLabel,
            endpointLabel: endpointLabel,
            stageName: firstStage?.title ?? "阶段 1",
            stageGoal: firstStage?.subtitle ?? "目标：推进本阶段里程碑",
            levelTitle: firstLevel?.title ?? "关卡 1",
            levelGoal: firstLevel?.subtitle ?? "目标：完成第一个可验证关卡",
            keyActionTitle: firstAction?.title ?? "关键动作 1",
            keyActionGoal: firstAction?.subtitle ?? "待补充具体动作",
            allStages: allStages,
            allLevels: allLevels,
            allKeyActions: allKeyActions
        )
        let input = TerritoryPlanningBlueprintInputBuilder.makeInput(draft: draft)
        let plan = BlueprintPlanLocalBuilder.enrichStandards(
            in: BlueprintPlanLocalBuilder.build(input: input),
            input: input
        )
        return applyPlannerDisplay(to: preview, plan: plan, draft: draft)
    }

    private static func buildPreview(
        territoryLabel: String,
        endpointLabel: String,
        stageName: String,
        stageGoal: String,
        levelTitle: String,
        levelGoal: String,
        keyActionTitle: String,
        keyActionGoal: String,
        allStages: [DetailItem],
        allLevels: [DetailItem],
        allKeyActions: [DetailItem]
    ) -> TerritoryPlanningBlueprintPreview {
        TerritoryPlanningBlueprintPreview(
            territoryCount: 1,
            routeNodes: [
                .init(
                    id: "ultimate",
                    kind: .ultimateGoal,
                    title: territoryLabel,
                    subtitle: endpointLabel,
                    badge: "终极目标"
                ),
                .init(
                    id: "stage-1",
                    kind: .stage,
                    title: stageName,
                    subtitle: stageGoal,
                    badge: "阶段 1"
                ),
                .init(
                    id: "level-1",
                    kind: .level,
                    title: levelTitle,
                    subtitle: levelGoal,
                    badge: "关卡 1"
                ),
                .init(
                    id: "action-1",
                    kind: .keyAction,
                    title: keyActionTitle,
                    subtitle: keyActionGoal,
                    badge: "关键动作 1"
                ),
            ],
            allStages: allStages,
            allLevels: allLevels,
            allKeyActions: allKeyActions
        )
    }
}

// MARK: - 焦点选择（阶段 / 关卡 / 关键动作）

struct TerritoryPlanningBlueprintFocus: Equatable {
    var stageIndex: Int = 0
    /// `allLevels` 中的下标
    var levelIndex: Int = 0
    /// 当前关卡下关键动作列表中的下标（非 `allKeyActions` 全局下标）
    var keyActionIndex: Int = 0
}

extension TerritoryPlanningBlueprintPreview {
    func initialFocus(levelOrder: Int? = nil, keyActionIndex: Int = 0) -> TerritoryPlanningBlueprintFocus {
        var focus = TerritoryPlanningBlueprintFocus()
        if let order = levelOrder, let idx = globalLevelIndex(forOrder: order) {
            focus.levelIndex = idx
            if let stageIdx = stageIndex(forLevelGlobalIndex: idx) {
                focus.stageIndex = stageIdx
            }
            focus.keyActionIndex = keyActionIndex
        }
        return clampedFocus(focus)
    }

    func globalLevelIndex(forOrder order: Int) -> Int? {
        if let idx = allLevels.firstIndex(where: { parsedLevelOrder(from: $0) == order }) {
            return idx
        }
        guard order >= 1, order <= allLevels.count else { return nil }
        return order - 1
    }

    func stageIndex(forLevelGlobalIndex levelIdx: Int) -> Int? {
        guard allLevels.indices.contains(levelIdx) else { return nil }
        let level = allLevels[levelIdx]
        if let stageOrder = parsedStageOrder(from: level) {
            if let idx = allStages.firstIndex(where: { parsedStageOrder(from: $0) == stageOrder || parsedOrder(prefix: "阶段", in: $0.title) == stageOrder }) {
                return idx
            }
            return stageOrder - 1
        }
        return min(levelIdx / 5, max(0, allStages.count - 1))
    }

    func levelIndicesInStage(_ stageIndex: Int) -> [Int] {
        guard !allLevels.isEmpty else { return [] }
        let stageOrder = stageIndex + 1
        let matched = allLevels.enumerated().compactMap { idx, level -> Int? in
            if let parsed = parsedStageOrder(from: level) {
                return parsed == stageOrder ? idx : nil
            }
            return nil
        }
        if !matched.isEmpty { return matched }
        if allStages.isEmpty { return Array(allLevels.indices) }
        let perStage = max(1, (allLevels.count + allStages.count - 1) / allStages.count)
        let start = stageIndex * perStage
        let end = min(start + perStage, allLevels.count)
        guard start < end else { return Array(allLevels.indices) }
        return Array(start ..< end)
    }

    func keyActionGlobalIndices(forLevelGlobalIndex levelIdx: Int) -> [Int] {
        guard allLevels.indices.contains(levelIdx) else { return [] }
        let order = parsedLevelOrder(from: allLevels[levelIdx]) ?? (levelIdx + 1)
        let matched = allKeyActions.enumerated().compactMap { idx, action -> Int? in
            parsedKeyActionLevelOrder(from: action) == order ? idx : nil
        }
        if !matched.isEmpty { return matched }
        let start = levelIdx * 3
        guard start < allKeyActions.count else { return [] }
        let end = min(start + 3, allKeyActions.count)
        return Array(start ..< end)
    }

    func clampedFocus(_ focus: TerritoryPlanningBlueprintFocus) -> TerritoryPlanningBlueprintFocus {
        var f = focus
        if allStages.isEmpty {
            f.stageIndex = 0
        } else {
            f.stageIndex = min(max(0, f.stageIndex), allStages.count - 1)
        }
        let levelIndices = levelIndicesInStage(f.stageIndex)
        if let first = levelIndices.first {
            if !levelIndices.contains(f.levelIndex) {
                f.levelIndex = first
            }
        } else if !allLevels.isEmpty {
            f.levelIndex = min(max(0, f.levelIndex), allLevels.count - 1)
        }
        let kaGlobals = keyActionGlobalIndices(forLevelGlobalIndex: f.levelIndex)
        if kaGlobals.isEmpty {
            f.keyActionIndex = 0
        } else {
            f.keyActionIndex = min(max(0, f.keyActionIndex), kaGlobals.count - 1)
        }
        return f
    }

    func routeNodes(for focus: TerritoryPlanningBlueprintFocus) -> [RouteNode] {
        let f = clampedFocus(focus)
        let ultimate = routeNodes.first(where: { $0.kind == .ultimateGoal })
            ?? RouteNode(
                id: "ultimate",
                kind: .ultimateGoal,
                title: "专属领地",
                subtitle: "达成你的终极目标",
                badge: "终极目标"
            )

        guard allStages.indices.contains(f.stageIndex) else { return [ultimate] }
        let stage = allStages[f.stageIndex]
        let stageNode = RouteNode(
            id: stage.id,
            kind: .stage,
            title: stage.title,
            subtitle: stage.subtitle,
            badge: badgeLabel(prefix: "阶段", title: stage.title, fallbackOrder: f.stageIndex + 1)
        )

        guard allLevels.indices.contains(f.levelIndex) else { return [ultimate, stageNode] }
        let level = allLevels[f.levelIndex]
        let levelNode = RouteNode(
            id: level.id,
            kind: .level,
            title: level.title,
            subtitle: level.subtitle,
            badge: badgeLabel(
                prefix: "关卡",
                title: level.title,
                fallbackOrder: parsedLevelOrder(from: level) ?? f.levelIndex + 1
            )
        )

        let kaGlobals = keyActionGlobalIndices(forLevelGlobalIndex: f.levelIndex)
        guard kaGlobals.indices.contains(f.keyActionIndex) else {
            return [ultimate, stageNode, levelNode]
        }
        let action = allKeyActions[kaGlobals[f.keyActionIndex]]
        let actionNode = RouteNode(
            id: action.id,
            kind: .keyAction,
            title: action.title,
            subtitle: action.subtitle,
            badge: badgeLabel(
                prefix: "关键动作",
                title: action.title,
                fallbackOrder: f.keyActionIndex + 1
            )
        )
        return [ultimate, stageNode, levelNode, actionNode]
    }

    func focusPickerLabel(for kind: TerritoryPlanningBlueprintListKind, focus: TerritoryPlanningBlueprintFocus) -> String {
        let f = clampedFocus(focus)
        switch kind {
        case .stages:
            guard allStages.indices.contains(f.stageIndex) else { return "阶段" }
            return compactPickerTitle(from: allStages[f.stageIndex].title, prefix: "阶段")
        case .levels:
            guard allLevels.indices.contains(f.levelIndex) else { return "关卡" }
            return compactPickerTitle(from: allLevels[f.levelIndex].title, prefix: "关卡")
        case .keyActions:
            let globals = keyActionGlobalIndices(forLevelGlobalIndex: f.levelIndex)
            guard globals.indices.contains(f.keyActionIndex) else { return "关键动作" }
            return compactPickerTitle(from: allKeyActions[globals[f.keyActionIndex]].title, prefix: "关键动作")
        }
    }

    private func compactPickerTitle(from title: String, prefix: String) -> String {
        let body = stripOrderPrefix(from: title, prefix: prefix)
        let trimmed = body.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return prefix }
        return trimmed.count > 10 ? String(trimmed.prefix(10)) + "…" : trimmed
    }

    private func badgeLabel(prefix: String, title: String, fallbackOrder: Int) -> String {
        if let order = parsedOrder(prefix: prefix, in: title) {
            return "\(prefix) \(order)"
        }
        return "\(prefix) \(fallbackOrder)"
    }

    private func parsedStageOrder(from item: DetailItem) -> Int? {
        if let parsed = parseInt(prefix: "所属阶段", in: item.subtitle) { return parsed }
        if let parsed = parsedOrder(prefix: "阶段", in: item.title) { return parsed }
        return nil
    }

    private func parsedLevelOrder(from level: DetailItem) -> Int? {
        if let parsed = parsedOrder(prefix: "关卡", in: level.title) { return parsed }
        return nil
    }

    private func parsedKeyActionLevelOrder(from action: DetailItem) -> Int? {
        if let parsed = parseInt(prefix: "所属关卡", in: action.subtitle) { return parsed }
        if let parsed = parsedOrder(prefix: "关键动作", in: action.title) {
            return (parsed - 1) / 3 + 1
        }
        return nil
    }

    private func parseInt(prefix: String, in text: String) -> Int? {
        let pattern = "\(NSRegularExpression.escapedPattern(for: prefix))\\s*(\\d+)"
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex ..< text.endIndex, in: text)),
              match.numberOfRanges > 1,
              let range = Range(match.range(at: 1), in: text),
              let value = Int(text[range]) else { return nil }
        return value
    }

    private func parsedOrder(prefix: String, in text: String) -> Int? {
        let pattern = "^\(NSRegularExpression.escapedPattern(for: prefix))\\s+(\\d+)\\b"
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex ..< text.endIndex, in: text)),
              match.numberOfRanges > 1,
              let range = Range(match.range(at: 1), in: text),
              let value = Int(text[range]) else { return nil }
        return value
    }
}
