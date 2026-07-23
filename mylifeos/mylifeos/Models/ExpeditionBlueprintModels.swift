//
//  ExpeditionBlueprintModels.swift
//  mylifeos
//
//  蓝图「远征」领地：自定义名称、AI 整理的终极目标/路径、以及生成的关卡素材（绑定 UserDefaults）。
//

import Foundation
import Combine

extension TaskItemSource {
    var blueprintDefaultDisplayName: String {
        switch self {
        case .expedition: return "财富自由"
        case .cognitionBreakdown: return "健康管理"
        case .taskBreakdown: return "身材管理"
        case .reframe: return "学业成绩"
        case .expeditionP2: return "财富自由（第二阶段）"
        case .cognitionBreakdownP2: return "健康管理（第二阶段）"
        case .taskBreakdownP2: return "身材管理（第二阶段）"
        case .reframeP2: return "学业成绩（第二阶段）"
        }
    }
}

struct ExpeditionChatMessage: Codable, Identifiable, Equatable {
    var id: String
    let role: String
    let content: String
    let createdAt: TimeInterval

    init(id: String = UUID().uuidString, role: String, content: String, createdAt: TimeInterval = Date().timeIntervalSince1970) {
        self.id = id
        self.role = role
        self.content = content
        self.createdAt = createdAt
    }
}

struct ExpeditionGeneratedLevel: Codable, Identifiable, Equatable {
    let order: Int
    /// 地图上单击改名后写回快照。
    var title: String
    /// 关卡说明与分解口径；可在领地页「修改分解步骤」中编辑并持久化。
    var detail: String
    /// 生成时的预计分钟；「阶段操作」保存计划时长后会同步，供展示与其它逻辑兜底。
    var estimatedMinutes: Int
    /// 双击「阶段操作」保存的里程碑行；与行动页 `attachedCardSteps` 同步，供旗帜页读取。
    var milestoneSteps: [String]?

    var id: String { "\(order)-\(title)" }
}

// MARK: - 关卡步骤（领地建筑 ⇄ 旗帜页 共用）

/// 与行动页任务一一对应：按领地来源 + 关卡序号固定 id，避免改名后串关。
func expeditionLevelTaskId(source: TaskItemSource, order: Int) -> String {
    "\(source.rawValue)-expedition-lv-\(order)"
}

func expeditionLevelTaskIndex(
    level: ExpeditionGeneratedLevel,
    allTasks: [TaskItem],
    source: TaskItemSource
) -> Int? {
    let stableId = expeditionLevelTaskId(source: source, order: level.order)
    if let idx = allTasks.firstIndex(where: { $0.id == stableId }) { return idx }
    let title = level.title.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !title.isEmpty else { return nil }
    return allTasks.firstIndex(where: { $0.source == source && $0.name == title })
}

/// 优先持久化的 `milestoneSteps`，其次任务 `attachedCardSteps`，最后从关卡说明拆分。
func expeditionLevelStepTitles(
    level: ExpeditionGeneratedLevel,
    allTasks: [TaskItem],
    source: TaskItemSource
) -> [String] {
    if let steps = level.milestoneSteps?.map({ $0.trimmingCharacters(in: .whitespacesAndNewlines) }).filter({ !$0.isEmpty }),
       !steps.isEmpty
    {
        return steps
    }
    if let idx = expeditionLevelTaskIndex(level: level, allTasks: allTasks, source: source),
       let steps = allTasks[idx].attachedCardSteps?.map({ $0.trimmingCharacters(in: .whitespacesAndNewlines) }).filter({ !$0.isEmpty }),
       !steps.isEmpty
    {
        return steps
    }
    return expeditionDeriveStepTitles(from: level)
}

/// 与领地「阶段操作」列表一致：1、标题
func expeditionLevelStepDisplayLabel(stepIndex: Int, title: String) -> String {
    let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !t.isEmpty else { return "\(stepIndex + 1)、（待填写）" }
    return "\(stepIndex + 1)、\(t)"
}

func expeditionChinesePhaseOrdinal(_ n: Int) -> String {
    switch n {
    case 1: return "一"
    case 2: return "二"
    case 3: return "三"
    case 4: return "四"
    case 5: return "五"
    case 6: return "六"
    default: return "\(n)"
    }
}

func expeditionStageLabel(forStepIndex index: Int) -> String {
    "阶段\(expeditionChinesePhaseOrdinal(index + 1))"
}

/// 行动页「选择关键步骤」列表用：动作一、动作二…
func expeditionActionLabel(forStepIndex index: Int) -> String {
    "动作\(expeditionChinesePhaseOrdinal(index + 1))"
}

private func expeditionBlueprintKeyStepIsCompleted(
    source: TaskItemSource,
    order: Int,
    stepIndex: Int,
    stepCount: Int,
    levelEstimatedMinutes: Int
) -> Bool {
    let n = max(1, stepCount)
    let tgt = ExpeditionStepFocusBridge.stepTargetSecondsEffective(
        source: source,
        order: order,
        stepIndex: stepIndex,
        stepCount: n,
        levelEstimatedMinutes: levelEstimatedMinutes
    )
    let acc = ExpeditionStepFocusBridge.accumulatedSeconds(
        source: source,
        order: order,
        stepIndex: stepIndex
    )
    return acc >= tgt
}

/// 从行动页关卡任务稳定 id 解析关卡序号（`远征-expedition-lv-2` → 2）。
func expeditionLevelOrderParsed(fromTaskId id: String) -> Int? {
    guard let range = id.range(of: "-expedition-lv-") else { return nil }
    return Int(id[range.upperBound...])
}

// MARK: - 蓝图路线页 / 行动主页线详情（统一信息源）

/// 与 `BlueprintLevelRoutePage` 底部「关键动作」Tab 中单条动作一致。
struct ExpeditionBlueprintKeyStepOption: Identifiable, Equatable {
    let index: Int
    /// 摘要「当前阶段」等仍用阶段一、阶段二…
    let stageLabel: String
    /// 「选择关键步骤」列表用动作一、动作二…
    let actionLabel: String
    let title: String
    let estimatedMinutes: Int
    /// 本步专注达标后自动为 true（读 `ExpeditionStepFocusBridge` 累计时长）。
    let isCompleted: Bool
    var id: Int { index }
}

/// 蓝图领地内可选关卡（与路线页底部「关卡 01 | 标题」一致）。
struct ExpeditionBlueprintLevelOption: Identifiable, Equatable {
    let order: Int
    let displayLine: String
    let keyStepOptions: [ExpeditionBlueprintKeyStepOption]
    let defaultStepIndex: Int
    var id: Int { order }
}

/// 行动主页线详情：蓝图底部栏同源（可选关卡 / 阶段 / 关键步骤）。
struct ExpeditionBlueprintMainLineContext: Equatable {
    let territory: String
    let taskId: String
    let source: TaskItemSource
    let levelOptions: [ExpeditionBlueprintLevelOption]
    let defaultLevelOrder: Int

    func levelOption(for order: Int) -> ExpeditionBlueprintLevelOption? {
        levelOptions.first { $0.order == order }
    }

    func defaultStepIndex(for levelOrder: Int) -> Int {
        guard let lvl = levelOption(for: levelOrder) else { return 0 }
        return min(max(0, lvl.defaultStepIndex), max(0, lvl.keyStepOptions.count - 1))
    }

    func detail(levelOrder: Int, stepIndex: Int, estimatedMinutes: Int) -> ExpeditionBlueprintMainLineDetail {
        guard let lvl = levelOption(for: levelOrder) else {
            return ExpeditionBlueprintMainLineDetail(
                territory: territory,
                currentStage: expeditionStageLabel(forStepIndex: 0),
                currentLevel: "当前关卡",
                currentKeyStep: "请先在领地中生成关卡",
                estimatedMinutes: max(15, estimatedMinutes),
                selectedLevelOrder: defaultLevelOrder,
                selectedStepIndex: 0
            )
        }
        let idx: Int = {
            guard !lvl.keyStepOptions.isEmpty else { return 0 }
            return min(max(0, stepIndex), lvl.keyStepOptions.count - 1)
        }()
        guard idx < lvl.keyStepOptions.count else {
            return ExpeditionBlueprintMainLineDetail(
                territory: territory,
                currentStage: expeditionStageLabel(forStepIndex: 0),
                currentLevel: lvl.displayLine,
                currentKeyStep: "请先在领地中为本关生成阶段",
                estimatedMinutes: max(15, estimatedMinutes),
                selectedLevelOrder: levelOrder,
                selectedStepIndex: 0
            )
        }
        let opt = lvl.keyStepOptions[idx]
        return ExpeditionBlueprintMainLineDetail(
            territory: territory,
            currentStage: opt.stageLabel,
            currentLevel: lvl.displayLine,
            currentKeyStep: opt.title,
            estimatedMinutes: max(15, estimatedMinutes),
            selectedLevelOrder: levelOrder,
            selectedStepIndex: idx
        )
    }
}

/// 与 `BlueprintLevelRoutePage` 底部栏一致的进度摘要（领地、阶段、关卡、关键步骤、预估时长）。
struct ExpeditionBlueprintMainLineDetail: Equatable {
    let territory: String
    let currentStage: String
    let currentLevel: String
    let currentKeyStep: String
    let estimatedMinutes: Int
    let selectedLevelOrder: Int
    let selectedStepIndex: Int
}

/// 用户在行动页主线详情里自选的关卡、阶段与预估时长。
struct MainLineTaskFocusPrefs: Codable, Equatable {
    var levelOrder: Int?
    var stepIndex: Int?
    var estimatedMinutes: Int?
}

enum MainLineTaskFocusPrefsStore {
    private static let storageKey = "action_main_line_focus_prefs_v2"
    private static let legacyStepKey = "action_main_line_selected_step_v1"

    private static func prefsKey(taskId: String, source: TaskItemSource) -> String {
        "\(taskId)|\(source.rawValue)"
    }

    static func load(taskId: String, source: TaskItemSource) -> MainLineTaskFocusPrefs? {
        var map: [String: MainLineTaskFocusPrefs] = [:]
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode([String: MainLineTaskFocusPrefs].self, from: data)
        {
            map = decoded
        }
        let key = prefsKey(taskId: taskId, source: source)
        if let hit = map[key] { return hit }

        if let legacyData = UserDefaults.standard.data(forKey: legacyStepKey),
           let legacy = try? JSONDecoder().decode([String: Int].self, from: legacyData)
        {
            for (k, stepIdx) in legacy where k.hasPrefix("\(taskId)|\(source.rawValue)|") {
                let parts = k.split(separator: "|")
                if parts.count == 3, let order = Int(parts[2]) {
                    return MainLineTaskFocusPrefs(levelOrder: order, stepIndex: stepIdx, estimatedMinutes: nil)
                }
            }
        }
        return nil
    }

    static func save(taskId: String, source: TaskItemSource, prefs: MainLineTaskFocusPrefs) {
        var map: [String: MainLineTaskFocusPrefs] = [:]
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode([String: MainLineTaskFocusPrefs].self, from: data)
        {
            map = decoded
        }
        map[prefsKey(taskId: taskId, source: source)] = prefs
        if let data = try? JSONEncoder().encode(map) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
}

/// 行动页主/支线任务默认专注时长（分钟）。
let actionDefaultFocusMinutes = 15

/// 关键步骤文案去掉内嵌时长（如重复的 `5min`）；「预估时间」行单独展示分钟数。
func expeditionKeyStepDisplayText(_ raw: String) -> String {
    var t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !t.isEmpty else { return t }
    let patterns = [
        #"(?i)\s*5\s*min\b"#,
        #"(?i)\s*5min\b"#,
        #"\s*5\s*分钟\b"#,
        #"(?i)\s*\d+\s*min\b"#,
        #"(?i)\s*\d+min\b"#,
        #"\s*\d+\s*分钟\b"#,
    ]
    var changed = true
    while changed {
        changed = false
        for pattern in patterns {
            if let r = t.range(of: pattern, options: .regularExpression) {
                t.removeSubrange(r)
                changed = true
            }
        }
    }
    while t.contains("  ") {
        t = t.replacingOccurrences(of: "  ", with: " ")
    }
    return t.trimmingCharacters(in: .whitespacesAndNewlines)
}

private func expeditionRouteRequiredFocusMinutes(
    order: Int,
    level: ExpeditionGeneratedLevel,
    source: TaskItemSource
) -> Int {
    let sec = ExpeditionLevelFocusTargetStore.requiredSeconds(
        source: source,
        order: order,
        fallbackMinutes: max(1, level.estimatedMinutes)
    )
    return max(1, sec / 60)
}

private func expeditionLevelMilestoneFraction(
    level: ExpeditionGeneratedLevel,
    allTasks: [TaskItem],
    source: TaskItemSource
) -> Double {
    let titles = expeditionLevelStepTitles(level: level, allTasks: allTasks, source: source)
    let planM = expeditionRouteRequiredFocusMinutes(order: level.order, level: level, source: source)
    let n = max(1, titles.count)
    var accWeighted = 0
    var reqTotal = 0
    for idx in 0..<n {
        let tgt = ExpeditionStepFocusBridge.stepTargetSecondsEffective(
            source: source,
            order: level.order,
            stepIndex: idx,
            stepCount: n,
            levelEstimatedMinutes: planM
        )
        let acc = ExpeditionStepFocusBridge.accumulatedSeconds(source: source, order: level.order, stepIndex: idx)
        reqTotal += tgt
        accWeighted += min(acc, tgt)
    }
    return reqTotal > 0 ? min(1, max(0, Double(accWeighted) / Double(reqTotal))) : 0
}

private func expeditionFirstIncompleteStepIndex(
    order: Int,
    level: ExpeditionGeneratedLevel,
    stepTitles: [String],
    source: TaskItemSource
) -> Int {
    let planM = expeditionRouteRequiredFocusMinutes(order: order, level: level, source: source)
    let n = max(1, stepTitles.count)
    for idx in 0..<n {
        let tgt = ExpeditionStepFocusBridge.stepTargetSecondsEffective(
            source: source,
            order: order,
            stepIndex: idx,
            stepCount: n,
            levelEstimatedMinutes: planM
        )
        let acc = ExpeditionStepFocusBridge.accumulatedSeconds(source: source, order: order, stepIndex: idx)
        if acc < tgt { return idx }
    }
    return max(0, n - 1)
}

/// 与蓝图底部「预计耗时」一致：`max(15, 本关计划专注分钟)`。
func expeditionRouteEstimatedMinutes(
    order: Int,
    level: ExpeditionGeneratedLevel,
    source: TaskItemSource,
    defaultMinutes: Int = 15
) -> Int {
    max(defaultMinutes, expeditionRouteRequiredFocusMinutes(order: order, level: level, source: source))
}

private func expeditionBlueprintKeyStepOptions(
    order: Int,
    level: ExpeditionGeneratedLevel,
    stepTitles: [String],
    source: TaskItemSource
) -> [ExpeditionBlueprintKeyStepOption] {
    let planM = expeditionRouteRequiredFocusMinutes(order: order, level: level, source: source)
    let n = max(1, stepTitles.count)
    return (0..<n).map { idx in
        let raw = idx < stepTitles.count
            ? stepTitles[idx].trimmingCharacters(in: .whitespacesAndNewlines)
            : ""
        let title = expeditionKeyStepDisplayText(
            raw.isEmpty ? expeditionStageLabel(forStepIndex: idx) : raw
        )
        let completed = expeditionBlueprintKeyStepIsCompleted(
            source: source,
            order: order,
            stepIndex: idx,
            stepCount: n,
            levelEstimatedMinutes: planM
        )
        return ExpeditionBlueprintKeyStepOption(
            index: idx,
            stageLabel: expeditionStageLabel(forStepIndex: idx),
            actionLabel: expeditionActionLabel(forStepIndex: idx),
            title: title.isEmpty ? "（待填写）" : title,
            estimatedMinutes: actionDefaultFocusMinutes,
            isCompleted: completed
        )
    }
}

/// 从蓝图快照解析行动主页线上下文（含全部关键步骤选项）；无生成关卡时返回 `nil`。
func resolveExpeditionBlueprintMainLineContext(
    task: TaskItem,
    allTasks: [TaskItem],
    blueprintStore: ExpeditionBlueprintStore
) -> ExpeditionBlueprintMainLineContext? {
    let source = task.source
    let levels = expeditionLevelsWithSyncedSteps(
        liveLevels: [],
        storedLevels: blueprintStore.snapshot(for: source).generatedLevels,
        allTasks: allTasks,
        source: source
    )
    guard !levels.isEmpty else { return nil }

    let territory = blueprintStore.displayName(for: source)

    let matchedOrder: Int? = {
        if let order = expeditionLevelOrderParsed(fromTaskId: task.id) { return order }
        for lv in levels.sorted(by: { $0.order < $1.order }) {
            if let idx = expeditionLevelTaskIndex(level: lv, allTasks: allTasks, source: source),
               allTasks[idx].id == task.id
            {
                return lv.order
            }
        }
        return nil
    }()

    let frontierOrder: Int = {
        let sorted = levels.sorted { $0.order < $1.order }
        for lv in sorted where expeditionLevelMilestoneFraction(level: lv, allTasks: allTasks, source: source) < 0.999 {
            return lv.order
        }
        return sorted.last?.order ?? levels[0].order
    }()

    let defaultLevel = matchedOrder ?? frontierOrder

    let levelOptions: [ExpeditionBlueprintLevelOption] = levels.sorted { $0.order < $1.order }.map { lv in
        var steps = expeditionLevelStepTitles(level: lv, allTasks: allTasks, source: source)
        if steps.isEmpty { steps = expeditionDeriveStepTitles(from: lv) }
        let nodeTitle = lv.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let displayLine = nodeTitle.isEmpty
            ? "关卡 \(String(format: "%02d", lv.order))"
            : "关卡 \(String(format: "%02d", lv.order)) | \(nodeTitle)"
        let defaultIdx = expeditionFirstIncompleteStepIndex(
            order: lv.order,
            level: lv,
            stepTitles: steps,
            source: source
        )
        let stepOpts = expeditionBlueprintKeyStepOptions(
            order: lv.order,
            level: lv,
            stepTitles: steps,
            source: source
        )
        return ExpeditionBlueprintLevelOption(
            order: lv.order,
            displayLine: displayLine,
            keyStepOptions: stepOpts,
            defaultStepIndex: defaultIdx
        )
    }

    return ExpeditionBlueprintMainLineContext(
        territory: territory,
        taskId: task.id,
        source: source,
        levelOptions: levelOptions,
        defaultLevelOrder: defaultLevel
    )
}

/// 从蓝图快照解析行动主页线任务详情；无生成关卡时返回 `nil`。
func resolveExpeditionBlueprintMainLineDetail(
    task: TaskItem,
    allTasks: [TaskItem],
    blueprintStore: ExpeditionBlueprintStore,
    selectedStepIndex: Int? = nil
) -> ExpeditionBlueprintMainLineDetail? {
    guard let ctx = resolveExpeditionBlueprintMainLineContext(
        task: task,
        allTasks: allTasks,
        blueprintStore: blueprintStore
    ) else { return nil }

    let prefs = MainLineTaskFocusPrefsStore.load(taskId: task.id, source: ctx.source)
    let levelOrder = prefs?.levelOrder ?? ctx.defaultLevelOrder
    let stepIdx = selectedStepIndex ?? prefs?.stepIndex ?? ctx.defaultStepIndex(for: levelOrder)
    let minutes = prefs?.estimatedMinutes ?? actionDefaultFocusMinutes
    return ctx.detail(levelOrder: levelOrder, stepIndex: stepIdx, estimatedMinutes: minutes)
}

/// 合并内存关卡与蓝图快照，并把任务里的步骤写回 `milestoneSteps` 供两页共用。
func expeditionLevelsWithSyncedSteps(
    liveLevels: [ExpeditionGeneratedLevel],
    storedLevels: [ExpeditionGeneratedLevel],
    allTasks: [TaskItem],
    source: TaskItemSource
) -> [ExpeditionGeneratedLevel] {
    let base = liveLevels.isEmpty ? storedLevels : liveLevels
    return base.map { lv in
        var copy = lv
        let steps = expeditionLevelStepTitles(level: copy, allTasks: allTasks, source: source)
        if !steps.isEmpty {
            copy.milestoneSteps = steps
        }
        return copy
    }
}

func expeditionDeriveStepTitles(from level: ExpeditionGeneratedLevel) -> [String] {
    var parts = level.detail
        .components(separatedBy: CharacterSet(charactersIn: "。\n；;"))
        .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        .filter { !$0.isEmpty }
    parts = parts.map {
        $0.replacingOccurrences(of: "^完成标准[：:]*\\s*", with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }.filter { !$0.isEmpty }
    if !parts.isEmpty { return parts }
    return ["拆解为可执行清单", "完成最小可交付物", "自检与记录证据", "复盘并调整下一步"]
}

struct ExpeditionAdaptiveFeedback: Codable, Identifiable, Equatable {
    var id: String
    let signal: String
    let createdAt: TimeInterval

    init(id: String = UUID().uuidString, signal: String, createdAt: TimeInterval = Date().timeIntervalSince1970) {
        self.id = id
        self.signal = signal
        self.createdAt = createdAt
    }
}

struct ExpeditionRouteGenerationAuditLog: Codable, Identifiable, Equatable {
    var id: String
    let createdAt: TimeInterval
    let firstRoundFailureReason: String
    let secondRoundSuccess: Bool
    let finalFallbackRatio: Double

    init(
        id: String = UUID().uuidString,
        createdAt: TimeInterval = Date().timeIntervalSince1970,
        firstRoundFailureReason: String,
        secondRoundSuccess: Bool,
        finalFallbackRatio: Double
    ) {
        self.id = id
        self.createdAt = createdAt
        self.firstRoundFailureReason = firstRoundFailureReason
        self.secondRoundSuccess = secondRoundSuccess
        self.finalFallbackRatio = finalFallbackRatio
    }
}

struct ExpeditionTerritorySnapshot: Codable, Equatable {
    var customDisplayName: String?
    var ultimateGoal: String
    var pathMilestones: [String]
    /// 新建领地 / 我有目标想做：每天投入时间
    var dailyTimeInvestment: String?
    /// 最大障碍
    var biggestObstacle: String?
    /// 为什么想完成
    var whyWantToComplete: String?
    /// Pro · AI 目标聚焦原始 JSON（含访谈与聚焦结果）。
    var quickDirectionJSON: String?
    /// Pro · 深度定向分析原始 JSON（不直接展示在聊天气泡中）。
    var strategicDiagnosisJSON: String?
    /// OpenAI Responses API 返回的完整专属蓝图规划 JSON。
    var rawBlueprintPlanJSON: String?
    /// Goal Path Architect 生成的权威路径骨架，是新手引导后续定位与关卡生成的唯一上游数据。
    var goalPathArchitecture: GoalPathArchitecture?
    /// 与权威路径一同通过质量门的目标事实档案。
    var goalReadinessProfile: GoalReadinessProfile?
    /// 目标、期限和方向的请求指纹，防止旧请求结果覆盖新输入。
    var goalFingerprint: String?
    /// 新手引导 Goal Decomposer 的完整结构化结果，供 Position AI 与路线生成复用。
    var goalDecomposition: GoalDecomposition?
    /// Growth Path Compressor 生成的认知成长阶段，仅供用户首屏摘要展示。
    var summaryGrowthPath: SummaryGrowthPath?
    /// 新手引导 Starting Point AI 定位出的真实起点，供第三个 AI 生成第一关前复用。
    var startingPointPosition: StartingPointCurrentPosition?
    var chatMessages: [ExpeditionChatMessage]
    var generatedLevels: [ExpeditionGeneratedLevel]
    var levelsGeneratedAt: TimeInterval?
    /// 用户对关卡的显式反馈（太难/不准/已完成/没兴趣/想换方向），用于后续自适应生成。
    var adaptiveFeedbacks: [ExpeditionAdaptiveFeedback]?
    /// 路线生成校验埋点（首轮失败原因、二轮是否成功、最终回退比例）。
    var routeGenerationAuditLogs: [ExpeditionRouteGenerationAuditLog]?

    static func empty() -> ExpeditionTerritorySnapshot {
        ExpeditionTerritorySnapshot(
            customDisplayName: nil,
            ultimateGoal: "",
            pathMilestones: [],
            dailyTimeInvestment: nil,
            biggestObstacle: nil,
            whyWantToComplete: nil,
            quickDirectionJSON: nil,
            strategicDiagnosisJSON: nil,
            rawBlueprintPlanJSON: nil,
            goalPathArchitecture: nil,
            goalReadinessProfile: nil,
            goalFingerprint: nil,
            goalDecomposition: nil,
            summaryGrowthPath: nil,
            startingPointPosition: nil,
            chatMessages: [],
            generatedLevels: [],
            levelsGeneratedAt: nil,
            adaptiveFeedbacks: [],
            routeGenerationAuditLogs: []
        )
    }
}

struct ExpeditionBlueprintRoot: Codable, Equatable {
    var territories: [String: ExpeditionTerritorySnapshot]
}

@MainActor
protocol ExpeditionBlueprintAuthoritativeProjectionPublishing {
    func publish(_ snapshot: ExpeditionTerritorySnapshot)
}

@MainActor
private struct PlanningCoordinatorExpeditionProjectionAdapter: ExpeditionBlueprintAuthoritativeProjectionPublishing {
    func publish(_ snapshot: ExpeditionTerritorySnapshot) {
        ExpeditionBlueprintStore.applyAuthoritativeProjection(snapshot, ExpeditionBlueprintStore.shared)
    }
}

#if PLANNING_SWIFTDATA_STORE_GUARD_TESTING
@MainActor
private struct PlanningCoordinatorExpeditionProjectionTestingAdapter: ExpeditionBlueprintAuthoritativeProjectionPublishing {
    private let store: ExpeditionBlueprintStore

    init(store: ExpeditionBlueprintStore) {
        self.store = store
    }

    func publish(_ snapshot: ExpeditionTerritorySnapshot) {
        ExpeditionBlueprintStore.applyAuthoritativeProjection(snapshot, store)
    }
}
#endif

@MainActor
enum PlanningCoordinatorExpeditionProjectionCapability {
    static let publisher: any ExpeditionBlueprintAuthoritativeProjectionPublishing =
        PlanningCoordinatorExpeditionProjectionAdapter()

#if PLANNING_SWIFTDATA_STORE_GUARD_TESTING
    static let makeForTesting: @MainActor (ExpeditionBlueprintStore) ->
        any ExpeditionBlueprintAuthoritativeProjectionPublishing = { store in
            PlanningCoordinatorExpeditionProjectionTestingAdapter(store: store)
        }
#endif
}

@MainActor
final class ExpeditionBlueprintStore: ObservableObject {
    static let shared = ExpeditionBlueprintStore()

    struct LegacyWriteRejection: Equatable {
        let operation: String
        let source: TaskItemSource
    }

    fileprivate static let applyAuthoritativeProjection: @MainActor (
        ExpeditionTerritorySnapshot,
        ExpeditionBlueprintStore
    ) -> Void = {
            snapshot, store in
            store.root.territories[TaskItemSource.expedition.rawValue] = snapshot
    }

    private let userDefaults: UserDefaults
    private let storageKey = "expedition_blueprint_v1"
    private let legacyExpeditionSnapshotForPersistence: ExpeditionTerritorySnapshot?

    @Published private(set) var root: ExpeditionBlueprintRoot
    @Published private(set) var lastLegacyWriteRejection: LegacyWriteRejection?

    private convenience init() {
        self.init(userDefaults: .standard)
    }

    private init(userDefaults: UserDefaults) {
        self.userDefaults = userDefaults
        lastLegacyWriteRejection = nil
        if let data = userDefaults.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode(ExpeditionBlueprintRoot.self, from: data) {
            root = decoded
            legacyExpeditionSnapshotForPersistence = decoded.territories[TaskItemSource.expedition.rawValue]
        } else {
            root = ExpeditionBlueprintRoot(territories: [:])
            legacyExpeditionSnapshotForPersistence = nil
        }
    }

#if PLANNING_SWIFTDATA_STORE_GUARD_TESTING
    convenience init(planningSwiftDataStoreGuardTesting userDefaults: UserDefaults) {
        self.init(userDefaults: userDefaults)
    }
#endif

    func snapshot(for source: TaskItemSource) -> ExpeditionTerritorySnapshot {
        root.territories[source.rawValue] ?? .empty()
    }

    func displayName(for source: TaskItemSource) -> String {
        let snap = snapshot(for: source)
        let trimmed = snap.customDisplayName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !trimmed.isEmpty { return trimmed }
        return source.blueprintDefaultDisplayName
    }

    func updateDisplayName(_ name: String?, for source: TaskItemSource) {
        guard source != .expedition else {
            lastLegacyWriteRejection = LegacyWriteRejection(operation: "updateDisplayName", source: source)
            return
        }
        var snap = snapshot(for: source)
        let t = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        snap.customDisplayName = t.isEmpty ? nil : t
        root.territories[source.rawValue] = snap
        persist()
    }

    func updatePlan(ultimateGoal: String, pathMilestones: [String], for source: TaskItemSource) {
        guard source != .expedition else {
            lastLegacyWriteRejection = LegacyWriteRejection(operation: "updatePlan", source: source)
            return
        }
        var snap = snapshot(for: source)
        snap.ultimateGoal = ultimateGoal
        snap.pathMilestones = pathMilestones
        root.territories[source.rawValue] = snap
        persist()
    }

    func updateGoalDecomposition(
        _ decomposition: GoalDecomposition,
        ultimateGoal: String,
        for source: TaskItemSource
    ) {
        guard source != .expedition else {
            lastLegacyWriteRejection = LegacyWriteRejection(operation: "updateGoalDecomposition", source: source)
            return
        }
        var snapshot = snapshot(for: source)
        snapshot.goalDecomposition = decomposition
        snapshot.ultimateGoal = ultimateGoal
        snapshot.pathMilestones = decomposition.milestones.map(\.title)
        root.territories[source.rawValue] = snapshot
        persist()
    }

    func updateGoalPathArchitecture(
        _ architecture: GoalPathArchitecture,
        ultimateGoal: String,
        for source: TaskItemSource
    ) {
        guard source != .expedition else {
            lastLegacyWriteRejection = LegacyWriteRejection(operation: "updateGoalPathArchitecture", source: source)
            return
        }
        var snap = snapshot(for: source)
        let decomposition = LegacyGoalDecompositionAdapter.make(from: architecture)
        snap.goalPathArchitecture = architecture
        snap.goalDecomposition = decomposition
        snap.summaryGrowthPath = LegacyGoalDecompositionAdapter.makeSummary(from: architecture)
        snap.ultimateGoal = ultimateGoal
        snap.pathMilestones = architecture.stages.map(\.title)
        root.territories[source.rawValue] = snap
        persist()
    }

    /// 只允许质量门验收后的调用方使用；权威架构及其前台投影在一次持久化中原子更新。
    func updateAcceptedGoalPathArchitecture(
        _ architecture: GoalPathArchitecture,
        profile: GoalReadinessProfile,
        goalFingerprint: String,
        for source: TaskItemSource
    ) {
        guard source != .expedition else {
            lastLegacyWriteRejection = LegacyWriteRejection(operation: "updateAcceptedGoalPathArchitecture", source: source)
            return
        }
        var snap = snapshot(for: source)
        let decomposition = LegacyGoalDecompositionAdapter.make(from: architecture)
        snap.goalPathArchitecture = architecture
        snap.goalReadinessProfile = profile
        snap.goalFingerprint = goalFingerprint
        snap.goalDecomposition = decomposition
        snap.summaryGrowthPath = LegacyGoalDecompositionAdapter.makeSummary(from: architecture)
        snap.ultimateGoal = profile.originalGoal
        snap.pathMilestones = architecture.stages.map(\.title)
        snap.startingPointPosition = nil
        snap.generatedLevels = []
        snap.levelsGeneratedAt = nil
        root.territories[source.rawValue] = snap
        persist()
    }

    func updateSummaryGrowthPath(
        _ path: SummaryGrowthPath,
        for source: TaskItemSource
    ) {
        guard source != .expedition else {
            lastLegacyWriteRejection = LegacyWriteRejection(operation: "updateSummaryGrowthPath", source: source)
            return
        }
        var snap = snapshot(for: source)
        snap.summaryGrowthPath = path
        root.territories[source.rawValue] = snap
        persist()
    }

    func updateStartingPointPosition(_ position: StartingPointCurrentPosition?, for source: TaskItemSource) {
        guard source != .expedition else {
            lastLegacyWriteRejection = LegacyWriteRejection(operation: "updateStartingPointPosition", source: source)
            return
        }
        var snap = snapshot(for: source)
        snap.startingPointPosition = position
        root.territories[source.rawValue] = snap
        persist()
    }

    func updateGoalResearchContext(
        dailyTimeInvestment: String?,
        biggestObstacle: String?,
        whyWantToComplete: String?,
        ultimateGoal: String,
        for source: TaskItemSource
    ) {
        guard source != .expedition else {
            lastLegacyWriteRejection = LegacyWriteRejection(operation: "updateGoalResearchContext", source: source)
            return
        }
        var snap = snapshot(for: source)
        let trim: (String?) -> String? = { raw in
            let t = raw?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return t.isEmpty ? nil : t
        }
        snap.dailyTimeInvestment = trim(dailyTimeInvestment)
        snap.biggestObstacle = trim(biggestObstacle)
        snap.whyWantToComplete = trim(whyWantToComplete)
        let goal = ultimateGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        if !goal.isEmpty {
            snap.ultimateGoal = goal
        }
        root.territories[source.rawValue] = snap
        persist()
    }

    func updateQuickDirectionJSON(_ json: String?, for source: TaskItemSource) {
        guard source != .expedition else {
            lastLegacyWriteRejection = LegacyWriteRejection(operation: "updateQuickDirectionJSON", source: source)
            return
        }
        var snap = snapshot(for: source)
        let trimmed = json?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        snap.quickDirectionJSON = trimmed.isEmpty ? nil : trimmed
        root.territories[source.rawValue] = snap
        persist()
    }

    func updateStrategicDiagnosisJSON(_ json: String?, for source: TaskItemSource) {
        guard source != .expedition else {
            lastLegacyWriteRejection = LegacyWriteRejection(operation: "updateStrategicDiagnosisJSON", source: source)
            return
        }
        var snap = snapshot(for: source)
        let trimmed = json?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        snap.strategicDiagnosisJSON = trimmed.isEmpty ? nil : trimmed
        root.territories[source.rawValue] = snap
        persist()
    }

    func updateRawBlueprintPlanJSON(_ json: String?, for source: TaskItemSource) {
        guard source != .expedition else {
            lastLegacyWriteRejection = LegacyWriteRejection(operation: "updateRawBlueprintPlanJSON", source: source)
            return
        }
        var snap = snapshot(for: source)
        let trimmed = json?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        snap.rawBlueprintPlanJSON = trimmed.isEmpty ? nil : trimmed
        root.territories[source.rawValue] = snap
        persist()
    }

    func replaceChat(_ messages: [ExpeditionChatMessage], for source: TaskItemSource) {
        guard source != .expedition else {
            lastLegacyWriteRejection = LegacyWriteRejection(operation: "replaceChat", source: source)
            return
        }
        var snap = snapshot(for: source)
        snap.chatMessages = messages
        root.territories[source.rawValue] = snap
        persist()
    }

    func appendChat(_ message: ExpeditionChatMessage, for source: TaskItemSource) {
        guard source != .expedition else {
            lastLegacyWriteRejection = LegacyWriteRejection(operation: "appendChat", source: source)
            return
        }
        var snap = snapshot(for: source)
        snap.chatMessages.append(message)
        root.territories[source.rawValue] = snap
        persist()
    }

    func replaceChatMessageContent(id: String, content: String, for source: TaskItemSource) {
        guard source != .expedition else {
            lastLegacyWriteRejection = LegacyWriteRejection(operation: "replaceChatMessageContent", source: source)
            return
        }
        var snap = snapshot(for: source)
        guard let idx = snap.chatMessages.firstIndex(where: { $0.id == id }) else { return }
        let existing = snap.chatMessages[idx]
        snap.chatMessages[idx] = ExpeditionChatMessage(
            id: existing.id,
            role: existing.role,
            content: content,
            createdAt: existing.createdAt
        )
        root.territories[source.rawValue] = snap
        persist()
    }

    func setGeneratedLevels(_ levels: [ExpeditionGeneratedLevel], for source: TaskItemSource) {
        guard source != .expedition else {
            lastLegacyWriteRejection = LegacyWriteRejection(operation: "setGeneratedLevels", source: source)
            return
        }
        var snap = snapshot(for: source)
        snap.generatedLevels = levels.sorted { $0.order < $1.order }
        snap.levelsGeneratedAt = Date().timeIntervalSince1970
        root.territories[source.rawValue] = snap
        persist()
    }

    func appendAdaptiveFeedback(_ signal: String, for source: TaskItemSource) {
        guard source != .expedition else {
            lastLegacyWriteRejection = LegacyWriteRejection(operation: "appendAdaptiveFeedback", source: source)
            return
        }
        let trimmed = signal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var snap = snapshot(for: source)
        var list = snap.adaptiveFeedbacks ?? []
        list.append(ExpeditionAdaptiveFeedback(signal: trimmed))
        // 仅保留最近 30 条，避免持久化无限膨胀
        if list.count > 30 {
            list = Array(list.suffix(30))
        }
        snap.adaptiveFeedbacks = list
        root.territories[source.rawValue] = snap
        persist()
    }

    func recentAdaptiveFeedbackSignals(for source: TaskItemSource, maxCount: Int = 8) -> [String] {
        let list = snapshot(for: source).adaptiveFeedbacks ?? []
        return list.suffix(maxCount).map(\.signal)
    }

    func appendRouteGenerationAuditLog(_ log: ExpeditionRouteGenerationAuditLog, for source: TaskItemSource) {
        guard source != .expedition else {
            lastLegacyWriteRejection = LegacyWriteRejection(operation: "appendRouteGenerationAuditLog", source: source)
            return
        }
        var snap = snapshot(for: source)
        var list = snap.routeGenerationAuditLogs ?? []
        list.append(log)
        if list.count > 60 {
            list = Array(list.suffix(60))
        }
        snap.routeGenerationAuditLogs = list
        root.territories[source.rawValue] = snap
        persist()
    }

    func removeTerritory(for source: TaskItemSource) {
        guard source != .expedition else {
            lastLegacyWriteRejection = LegacyWriteRejection(operation: "removeTerritory", source: source)
            return
        }
        root.territories.removeValue(forKey: source.rawValue)
        persist()
    }

    private func persist() {
        var persistedRoot = root
        if let legacyExpeditionSnapshotForPersistence {
            persistedRoot.territories[TaskItemSource.expedition.rawValue] =
                legacyExpeditionSnapshotForPersistence
        } else {
            persistedRoot.territories.removeValue(forKey: TaskItemSource.expedition.rawValue)
        }
        guard let data = try? JSONEncoder().encode(persistedRoot) else { return }
        userDefaults.set(data, forKey: storageKey)
    }
}
