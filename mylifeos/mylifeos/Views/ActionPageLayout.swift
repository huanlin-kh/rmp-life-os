//
//  ActionPageLayout.swift
//  mylifeos
//
//  行动 tab：像素参考稿布局（底图 bce6bbf1），页面内不再绘制假底栏，仅使用全局 BottomNavigationView。
//

import SwiftUI
import UIKit
import Combine
import AudioToolbox

/// 一次性把远征主页主线文案写入本地任务池（旧版 `action_tasks_v2` 无 `completionStandard` 等字段时补齐）。
private let kExpeditionHomeTemplateMigrationKey = "action_expedition_home_template_migration_v6"

/// 从已持久化的 `completionStandard` 去掉旧版冗余句「而且这些不能是死数据死信息」。
private let kCompletionStandardDeadDataPhraseStrippedKey =
    "action_completion_standard_strip_dead_data_phrase_v1"

private enum ActionPic {
    static let rank = "9f5fa561"         // 白银徽章
    static let rankDetailBadge = "01ff4"
    static let expeditionLeft = "d128ae7"
    static let expeditionRight = "ed4a5215"
    static let taskFinanceMain = "6b4a2"
    static let taskFinanceSide = "1840b"
    static let taskSkill = "80bcb"
    /// 远征「查看全部任务」列表页：第三条任务卡右侧切图。
    static let expeditionTaskStripArt = "83d9"
    static let todayResult = "e070ff57"
    /// 用户指定素材：a4deea1
    static let battleDragon = "a4deea1"
    static let battleBlueGuard = "a4deea1"
}

private enum AP {
    static func s(_ width: CGFloat) -> CGFloat { GamePageTypography.scale(for: width) }

    static let textMain = Color(red: 0.12, green: 0.22, blue: 0.2)
    static let blue = Color(red: 0.22, green: 0.55, blue: 0.94)
    static let green = Color(red: 0.10, green: 0.45, blue: 0.28)
}

/// 拆解子步骤「预计分钟」可编辑区间（按分钟计；上界仅为防异常输入）。
private let assistSOPStepMinuteRange = 1 ... 525_600

private func apImage(_ name: String, height: CGFloat) -> some View {
    Image(name)
        .renderingMode(.original)
        .resizable()
        .scaledToFit()
        .frame(height: height)
}

/// 任务卡右侧素材：历史上曾写入不存在的资源名（如 `task-cognition`），统一解析为已打包的 Assets 图，避免右侧空白露出滑删底色。
private func resolvedActionTaskIllustrationAsset(for task: ActionTaskItem) -> String {
    let raw = task.illustration.trimmingCharacters(in: .whitespacesAndNewlines)
    if !raw.isEmpty, UIImage(named: raw) != nil {
        return raw
    }
    switch task.source {
    case .cognitionBreakdown:
        return ActionPic.taskSkill
    case .cognitionBreakdownP2:
        return ActionPic.taskSkill
    case .expedition, .taskBreakdown, .reframe, .expeditionP2, .taskBreakdownP2, .reframeP2:
        break
    }
    switch task.type {
    case .mainLine:
        return ActionPic.taskFinanceMain
    case .sideLine:
        return ActionPic.taskSkill
    }
}

private typealias ActionTaskItem = TaskItem
private typealias ActionTaskStatus = TaskItemStatus
private typealias ActionTaskSource = TaskItemSource

private struct ActionTodayResultData {
    var totalMinutes: Int
    var lootMultiplier: Double
    var lootMultiplierFootnote: String
}

fileprivate struct ActionTaskLivePopupSummary: Equatable {
    var progressingTitle: String
    var currentGoal: String
    var expectedBenefitLines: [String]
    var completedTitle: String
    var realResult: String
    var completionBenefitLines: [String]
}

fileprivate struct CognitionTaskProgressSnapshot {
    var doneCount: Int
    var totalCount: Int
    var nextStep: SOPAssistAtomStep?
    var moduleTag: String
}

private struct MilestoneCertificate: Codable, Identifiable {
    let id: String
    let milestone: String
    let proofToken: String
    let rankTitle: String
    let dateISO: String
}

private func decodeActionTasksStore(_ raw: String) -> [ActionTaskItem]? {
    guard !raw.isEmpty,
          let data = raw.data(using: .utf8),
          let decoded = try? JSONDecoder().decode([ActionTaskItem].self, from: data),
          !decoded.isEmpty
    else { return nil }
    return decoded
}

/// 冷启动首帧即从本地池恢复，避免行动 Tab 先闪「暂无主线」灰态再 `onAppear` 灌数据。
private func bootstrapActionTasksFromStore() -> [ActionTaskItem] {
    let raw = UserDefaults.standard.string(forKey: TaskViewModel.storageKey) ?? ""
    var preferred = UserDefaults.standard.string(forKey: "action_preferred_main_task_id_v1") ?? ""
    var loaded: [ActionTaskItem]
    if var decoded = decodeActionTasksStore(raw) {
        for i in decoded.indices where decoded[i].source == .cognitionBreakdown && decoded[i].type == .sideLine {
            decoded[i].type = .mainLine
        }
        loaded = decoded
    } else {
        loaded = makeDefaultActionTasks()
        preferred = ""
    }
    let normalized = normalizeExpeditionHomeTaskPool(loaded, preferredMainTaskId: &preferred)
    UserDefaults.standard.set(preferred, forKey: "action_preferred_main_task_id_v1")
    if let data = try? JSONEncoder().encode(normalized),
       let encoded = String(data: data, encoding: .utf8),
       encoded != raw
    {
        UserDefaults.standard.set(encoded, forKey: TaskViewModel.storageKey)
    }
    return normalized
}

/// 任务池只允许一条未完成「主线」；优先保留用户手动晋升的那条。
private func enforceSingleMainLineInvariant(
    tasks: inout [ActionTaskItem],
    preferredMainTaskId: inout String
) {
    let pending = tasks.filter { $0.status != .completed }
    let mains = pending.filter { $0.type == .mainLine }
    guard mains.count > 1 else {
        if mains.count == 1, preferredMainTaskId.isEmpty {
            preferredMainTaskId = mains[0].id
        }
        return
    }
    let pref = preferredMainTaskId.trimmingCharacters(in: .whitespacesAndNewlines)
    let keepId: String = {
        if !pref.isEmpty, mains.contains(where: { $0.id == pref }) { return pref }
        return mains[0].id
    }()
    for i in tasks.indices where tasks[i].status != .completed && tasks[i].type == .mainLine && tasks[i].id != keepId {
        tasks[i].type = .sideLine
    }
    preferredMainTaskId = keepId
}

/// 远征主页必须有可开战主线；任务池空或全完成时补默认包，仅有支线时晋升一条为主线。
@discardableResult
private func normalizeExpeditionHomeTaskPool(
    _ input: [ActionTaskItem],
    preferredMainTaskId: inout String
) -> [ActionTaskItem] {
    var tasks = input
    var pendingIndices = tasks.indices.filter { tasks[$0].status != .completed }

    if pendingIndices.isEmpty {
        tasks = makeDefaultActionTasks()
        preferredMainTaskId = ""
        pendingIndices = tasks.indices.filter { tasks[$0].status != .completed }
    } else if !pendingIndices.contains(where: { tasks[$0].type == .mainLine }) {
        let idx = pendingIndices[0]
        tasks[idx].type = .mainLine
        preferredMainTaskId = tasks[idx].id
    }

    let pref = preferredMainTaskId.trimmingCharacters(in: .whitespacesAndNewlines)
    if !pref.isEmpty,
       !tasks.contains(where: { $0.id == pref && $0.type == .mainLine && $0.status != .completed })
    {
        if let idx = tasks.indices.first(where: { tasks[$0].type == .mainLine && tasks[$0].status != .completed }) {
            preferredMainTaskId = tasks[idx].id
        } else if let idx = tasks.indices.first(where: { tasks[$0].status != .completed }) {
            tasks[idx].type = .mainLine
            preferredMainTaskId = tasks[idx].id
        } else {
            preferredMainTaskId = ""
        }
    }

    enforceSingleMainLineInvariant(tasks: &tasks, preferredMainTaskId: &preferredMainTaskId)
    return tasks
}

private func makeDefaultActionTasks() -> [ActionTaskItem] {
    /// 远征默认任务格式：主线含「来自」双层追溯、`sourceInsight` 作今日建议、`completionStandard` 作完成口径；备选为独立短句 + 分钟。
    return [
        ActionTaskItem(
            id: UUID().uuidString,
            type: .mainLine,
            source: .expedition,
            sourceTitle: "职场沟通",
            sourceInsight: "先做 15 分钟，不求完整",
            mainLineGoalTitle: "财富自由",
            completionStandard: "写出 3 条粗糙证据即可。",
            name: "写出 3 条提薪证据",
            estimatedMinutes: actionDefaultFocusMinutes,
            actualSeconds: nil,
            illustration: ActionPic.taskFinanceMain,
            status: .pending,
            difficulty: 2
        ),
        ActionTaskItem(
            id: UUID().uuidString,
            type: .sideLine,
            source: .expedition,
            name: "清理一个阻塞项",
            estimatedMinutes: actionDefaultFocusMinutes,
            actualSeconds: nil,
            illustration: ActionPic.taskFinanceSide,
            status: .pending,
            difficulty: 1
        ),
        ActionTaskItem(
            id: UUID().uuidString,
            type: .sideLine,
            source: .expedition,
            name: "拆解社交发言卡点",
            estimatedMinutes: actionDefaultFocusMinutes,
            actualSeconds: nil,
            illustration: ActionPic.taskSkill,
            status: .pending,
            difficulty: 2
        ),
    ]
}

private func actionTrimmed(_ text: String?) -> String? {
    let cleaned = text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    return cleaned.isEmpty ? nil : cleaned
}

private func actionPercentText(_ value: Double) -> String {
    let rounded = (value * 10).rounded() / 10
    if abs(rounded - rounded.rounded()) < 0.01 {
        return "\(Int(rounded.rounded()))%"
    }
    return String(format: "%.1f%%", rounded)
}

private func actionTaskDomainTitle(_ task: ActionTaskItem) -> String {
    actionTrimmed(task.mainLineGoalTitle)
        ?? actionTrimmed(task.attachedModuleTag)
        ?? actionTrimmed(task.sourceTitle)
        ?? task.source.rawValue
}

private func actionTaskAbilityLabel(_ task: ActionTaskItem) -> String {
    if let sourceTitle = actionTrimmed(task.sourceTitle) {
        return "\(sourceTitle)能力"
    }
    if let module = actionTrimmed(task.attachedModuleTag) {
        return "\(module)能力"
    }
    return task.type == .mainLine ? "主线推进能力" : "支线执行能力"
}

private func actionTaskStepProgress(_ task: ActionTaskItem) -> (title: String, index: Int, total: Int, doneBefore: Int)? {
    guard let payload = ActionSOPAssistPersistence.load(taskId: task.id), !payload.steps.isEmpty else {
        return nil
    }
    let steps = payload.steps
    let focusIndex =
        steps.firstIndex(where: { $0.status == .active })
        ?? steps.firstIndex(where: { $0.status != .done })
        ?? steps.indices.last
    guard let index = focusIndex else { return nil }
    let title = actionTrimmed(steps[index].title) ?? task.name
    let doneBefore = steps.prefix(index).filter { $0.status == .done }.count
    return (title: title, index: index + 1, total: steps.count, doneBefore: doneBefore)
}

private func actionTaskGoalText(_ task: ActionTaskItem) -> String {
    if let step = actionTaskStepProgress(task) {
        return "完成「\(step.title)」1 个小节"
    }
    if let standard = actionTrimmed(task.completionStandard) {
        return standard
    }
    return actionTrimmed(task.name) ?? "完成当前任务"
}

private func makeActionTaskLivePopupSummary(
    task: ActionTaskItem,
    plannedMinutes: Int,
    elapsedSeconds: Int? = nil,
    settlementResult: CompetitiveTaskSettlementResult? = nil,
    blueprintHonorLines: [String]? = nil,
    /// 认知 SOP /  Insight 链路下刚完成专注的那条原子文案（与现实动作对齐）。
    focusCompletedMicroTitle: String? = nil
) -> ActionTaskLivePopupSummary {
    let safeMinutes = max(1, elapsedSeconds.map { Int((Double(max(0, $0)) / 60.0).rounded()) } ?? plannedMinutes)
    let safeDifficulty = min(3, max(1, task.difficulty))
    let taskPoints = calculateTaskScore(baseScore: taskCompetitiveBasePoints(taskType: task.type), difficulty: safeDifficulty)
    let focusPoints = elapsedSeconds.map(pointsFromFocusElapsedSeconds) ?? pointsFromFocus(minutes: safeMinutes)
    let identityPoints = settlementResult?.pointsAwarded ?? (taskPoints + focusPoints)
    let abilityGrowth = Double(safeDifficulty) * 0.45 + min(2.4, Double(safeMinutes) / 25.0 * 0.75)
    let domainGrowth = Double(safeDifficulty + (task.type == .mainLine ? 1 : 0)) * 0.8
    let domainTitle = actionTaskDomainTitle(task)
    let abilityLabel = actionTaskAbilityLabel(task)
    let step = actionTaskStepProgress(task)
    let taskTitle = actionTrimmed(task.name) ?? "当前任务"
    let completedTitle: String = {
        if let step {
            return "\(domainTitle) · 第 \(step.index) 步"
        }
        return "\(domainTitle) · \(taskTitle)"
    }()
    let realResult: String = {
        if let micro = focusCompletedMicroTitle.flatMap(actionTrimmed), !micro.isEmpty {
            return "完成「\(micro)」"
        }
        if let step {
            let doneAfter = min(step.total, max(step.doneBefore + 1, step.index))
            return "完成「\(step.title)」\(doneAfter)/\(step.total)"
        }
        if let nm = actionTrimmed(task.name), nm != "当前任务" {
            return "完成「\(nm)」"
        }
        if let standard = actionTrimmed(task.completionStandard) {
            return "完成「\(standard)」"
        }
        return "完成「\(taskTitle)」"
    }()
    var completionLines = [
        "\(abilityLabel) +\(actionPercentText(abilityGrowth))",
        "\(domainTitle)领域 +\(actionPercentText(domainGrowth))",
    ]
    if identityPoints > 0 {
        completionLines.append("身份分 +\(identityPoints)")
    }
    if let honor = blueprintHonorLines, !honor.isEmpty {
        completionLines = honor + completionLines
    }
    if let overflow = settlementResult?.overflowWealthAssetFromDailyCap, overflow > 0 {
        completionLines.append("奖励资产 +\(overflow)")
    }
    var expectedBenefitLines = [
        "\(abilityLabel) +\(actionPercentText(abilityGrowth))",
        "\(domainTitle)领域 +\(actionPercentText(domainGrowth))",
    ]
    if identityPoints > 0 {
        expectedBenefitLines.append("身份分 +\(identityPoints)")
    }
    return ActionTaskLivePopupSummary(
        progressingTitle: domainTitle,
        currentGoal: actionTaskGoalText(task),
        expectedBenefitLines: expectedBenefitLines,
        completedTitle: completedTitle,
        realResult: realResult,
        completionBenefitLines: completionLines
    )
}

/// 占位 `sourceTitle`：不映射到实物碎片名称，改由任务正文推断。
private func victoryLootIsGenericSourceTitle(_ raw: String?) -> Bool {
    guard let t = raw?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(), !t.isEmpty else { return true }
    let placeholders: Set<String> = ["认知sop", "认知拆解", "任务拆解", "转念", "通用"]
    return placeholders.contains(t)
}

/// 与认知库类目思路一致：用任务名 / 卡牌名 / 本步文案推断「领域碎片」前缀。
private func victoryLootInferDomain(for task: ActionTaskItem, focusStepTitle: String?) -> String {
    if let st = actionTrimmed(task.sourceTitle), !victoryLootIsGenericSourceTitle(task.sourceTitle) {
        return st
    }
    let blob = "\(task.name) \(task.attachedCardName ?? "") \(task.completionStandard ?? "") \(focusStepTitle ?? "")"
        .trimmingCharacters(in: .whitespacesAndNewlines)
    if blob.contains("编程") || blob.contains("代码") || blob.contains("学业") || blob.contains("学习") {
        return "学业"
    }
    if blob.contains("社交") || blob.contains("人际") || blob.contains("发言") || (blob.contains("沟通") && !blob.contains("职场")) {
        return "人际关系"
    }
    if blob.contains("情绪") || blob.contains("焦虑") || blob.contains("内耗") || blob.contains("压力") {
        return "情绪"
    }
    if blob.contains("薪") || blob.contains("加薪") || blob.contains("谈判") || blob.contains("跳槽") || blob.contains("面试") || blob.contains("简历") || blob.contains("晋升") || blob.contains("述职") || blob.contains("okr") || blob.contains("职场") || blob.contains("提薪") {
        return "职场沟通"
    }
    if blob.contains("工作") || blob.contains("周报") || blob.contains("汇报") {
        return "事业"
    }
    if let mt = actionTrimmed(task.attachedModuleTag), !mt.isEmpty, mt != "未分组" {
        return String(mt.prefix(14))
    }
    return "通用"
}

/// 「提薪谈判认知碎片」类：去「卡点」尾缀并控制长度。
private func victoryLootTroubleTheme(for task: ActionTaskItem, focusStepTitle: String?) -> String {
    let blob = "\(task.name) \(focusStepTitle ?? "") \(task.attachedCardName ?? "") \(task.completionStandard ?? "")"
    if blob.contains("提薪") || blob.contains("加薪") || blob.contains("谈判") || blob.contains("薪资") {
        return "提薪谈判"
    }
    if blob.contains("社交") && (blob.contains("发言") || blob.contains("表达")) {
        return "社交发言"
    }
    if let cn = actionTrimmed(task.attachedCardName), !cn.isEmpty {
        return victoryLootStripTroubleSuffix(cn)
    }
    let n = task.name.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !n.isEmpty else { return "专项" }
    let stripped = victoryLootStripTroubleSuffix(n)
    if stripped.count <= 14 { return stripped }
    return String(stripped.prefix(14))
}

private func victoryLootStripTroubleSuffix(_ raw: String) -> String {
    var t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    while t.hasSuffix("卡点") { t = String(t.dropLast(2)).trimmingCharacters(in: .whitespacesAndNewlines) }
    return t.isEmpty ? "专项" : t
}

/// 三选一奖励卡脚注，与当前任务 · 绑定烦恼 · 本步文案强绑定（展示在卡下与「你获得了」）。
private func makeVictoryLootCardLabels(for task: ActionTaskItem, focusStepTitle: String? = nil) -> [String] {
    let domain = victoryLootInferDomain(for: task, focusStepTitle: focusStepTitle)
    let first = "\(domain)碎片 +1"
    let second = "认知碎片 +1"
    let theme = victoryLootTroubleTheme(for: task, focusStepTitle: focusStepTitle)
    let third = "\(theme)认知碎片 +1"
    return [first, second, third]
}

private struct CompletedTaskDetailNavItem: Identifiable, Equatable, Hashable {
    var id: String { taskId }
    let taskId: String
    let taskName: String
    let estimatedMinutes: Int
    let completedAt: Date?
}

private struct TerritoryDetailContext: Identifiable {
    var id: String { source.rawValue }
    let source: ActionTaskSource
    let sourceLabel: String
    let totalCount: Int
    let pendingCount: Int
    let inProgressCount: Int
    let completedCount: Int
    let totalEstimatedMinutes: Int
    let averageDifficulty: Double
    let nextActionTitle: String
    let latestTaskTitle: String
}

private struct ActionLevelCelebrationContext: Identifiable {
    let id = UUID()
    let fromLevel: Int
    let toLevel: Int
    let xpRequiredPreviousTier: Int
    let xpGain: Int
}

/// Deep Focus 全屏开局快照：锁定任务标题、时长与晶石契约，避免 cover 读到默认 15 分钟。
private struct DeepFocusFlowLaunch: Identifiable {
    let id = UUID()
    let taskTitle: String
    let durationMinutes: Int
    let crystalMode: FocusCrystalMode
    let crystalStake: Int?
}

private struct ActionRankPromotionCelebrationContext: Identifiable {
    let id = UUID()
    let fromRankIndex: Int
    let toRankIndex: Int
    let scoreBefore: Int
    let scoreGain: Int
    let scoreTarget: Int
    let coinReward: Int
    let chestRewardCount: Int
    let chestRewardTitle: String
    let assetReward: Int
}

struct ActionPageContent: View {
    private struct InsightFocusCompletionContext {
        var monsterId: String
        var moduleName: String
        var stepTitle: String
        var plannedMinutes: Int
        var sopRowId: String?
    }

    @EnvironmentObject private var gameState: GameState
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var cognition = CognitionViewModel()
    let onOpenRankDetail: (() -> Void)?
    let onOpenDailyReview: (() -> Void)?
    let onSelectTab: ((MainTab) -> Void)?
    let onOpenWorldOverview: (() -> Void)?
    private enum Flow {
        case main
        case focusStepEntry
        case focusDifficultyChat
        case covenant
        case battle
        case sopHelp
        case proofUpload
        case executionFeedback
        case tacticsAdjust
        case victory
        case levelMilestoneReward
        case promotionChallenge
        case promotionCelebrate
    }

    /// 远征「查看全部任务」页的筛选（全部 / 主支线 / 蓝图领地）。
    private enum ExpeditionListCategoryFilter: Hashable {
        case all
        case mainLineOnly
        case sideLineOnly
        case territory(TaskItemSource)
    }

    @ObservedObject private var expeditionBlueprint = ExpeditionBlueprintStore.shared
    @AppStorage("blueprint_created_sources_v1") private var blueprintCreatedSourcesStore: String = ""

    @AppStorage("action_tasks_v2") private var tasksStore: String = ""
    /// 用户手动「升为主线」后锁定展示与「开始战斗」所用任务 id（避免仍命中旧远征模板主线）。
    @AppStorage("action_preferred_main_task_id_v1") private var preferredMainTaskId: String = ""
    /// 「今日第一步」弹窗当前选中的任务（可与主线 preferred 不同，含支线）。
    @AppStorage("action_first_step_task_id_v1") private var firstStepSelectedTaskId: String = ""
    @State private var suppressTasksStoreExternalReload = false
    @AppStorage("game_total_xp_v1") private var totalXP: Int = 0
    @AppStorage("game_total_coins_v1") private var totalCoins: Int = 0
    @AppStorage("game_milestone_certificates_v2") private var milestoneCertificatesStore: String = ""
    @AppStorage("game_inventory_v1") private var inventoryStore: String = ""
    @AppStorage("game_chest_opened_v1") private var chestOpenedToday = false
    @AppStorage("user_total_focus_seconds_v1") private var totalFocusSeconds: Int = 0
    @AppStorage("user_calendar_focus_seconds_today_v1") private var calendarFocusSecondsToday: Int = 0
    @AppStorage("user_calendar_focus_day_anchor_v1") private var calendarFocusDayAnchor: Double = 0
    @AppStorage("user_monsters_tamed_v1") private var userMonstersTamed: Int = 0
    @AppStorage("user_gates_attacked_v1") private var userGatesAttacked: Int = 0
    @AppStorage("user_level_reward_milestone_v1") private var levelRewardMilestone: Int = 0
    @AppStorage("user_level_milestone_claimed_v2") private var levelMilestoneClaimedStore: String = ""
    /// 上次确认的专注计时方向（倒计时 / 正计时）。
    @AppStorage("action_focus_pref_countdown_v1") private var focusPrefStoresCountdown = true
    /// 今日累计专注达标线（分钟）：达到即视为今日节奏达标。
    @AppStorage("action_focus_daily_target_minutes_v1") private var focusDailyTargetMinutes = 15
    /// 今日达标线绑定的任务 id（空表示不绑定具体任务）。
    @AppStorage("action_focus_daily_target_task_id_v1") private var focusDailyTargetTaskId: String = ""
    @State private var dailyTargetLineSheetMode: DailyTargetLineSheetMode?
    @AppStorage("action_focus_covenant_planned_start_v1") private var focusCovenantPlannedStartTimestamp: Double = 0
    /// 深渊设置页确认后的契约时长（分钟）；沙滩专注页唯一权威来源，避免 @State 被重置回 15。
    @AppStorage("action_abyss_focus_plan_minutes_v1") private var abyssFocusPlanMinutesStored: Int = 0
    @AppStorage("action_focus_phone_lock_enabled_v1") private var focusPhoneLockEnabled = false
    @State private var flow: Flow = .main
    /// 沙滩步进专注页专用任务快照，避免 `activeTaskID` 首帧未就绪时全屏页空白。
    @State private var focusEntryTask: ActionTaskItem?
    /// 用 `fullScreenCover` 承载沙滩步进页，避免与 Tab 容器 chrome / 底图切换竞态导致主页残影。
    @State private var showFocusStepEntryCover = false
    /// 远征主页「开始这一局」进入 Apple Screen Time 深渊模式独立闭环。
    /// 用 item 快照锁定开局时长，避免 cover 打开时仍读到默认 15 分钟。
    @State private var deepFocusFlowLaunch: DeepFocusFlowLaunch?
    @State private var deepFocusTaskTitle = "修复1条AI测试案例"
    @State private var deepFocusDuration: DeepFocusDuration = .fifteen
    @State private var deepFocusMinutes: Int = 15
    @State private var deepFocusCrystalMode: FocusCrystalMode = .normal
    /// 远征主页「深渊模式」：先选任务与时长，押注由晶石规则自动确定。
    @State private var showAbyssModeSetupSheet = false
    /// 「今日第一步」弹窗：选择今日任务 / 专注时长。
    @State private var showFirstStepTaskPickerSheet = false
    @State private var showFirstStepDurationPickerSheet = false
    /// 选完任务后立刻回写弹窗草稿。
    @State private var pendingFirstStepTaskApply: ((String, String, Int) -> Void)?
    /// 选完时长后立刻回写弹窗草稿。
    @State private var pendingFirstStepDurationApply: ((Int, Int) -> Void)?
    /// 深渊弹窗确认后挂起的任务 id，供屏蔽启动成功后转入沙滩专注页使用。
    @State private var abyssPendingFocusTaskId: String?
    /// 当前会话绑定的承诺行动记录（正式开始前退出则标记为「开始前取消」）。
    @State private var pendingCommittedActionRecordId: String?
    @State private var activeCommittedActionTaskId: String?
    /// 本局是否已计入「累计局数」（每局正式开始只 +1）。
    @State private var focusRoundStartRecordedForSession = false
    /// 强制远征主页重绑「我的成长」快照（UserDefaults 写入本身不触发 SwiftUI body）。
    @State private var focusGrowthStatsRevision = 0
    @State private var deepFocusHandedOffToBeachFocus = false
    /// 专注页 cover 内直接承载胜利结算，避免先 dismiss cover 时结算页被底层 presentation 生命周期吞掉。
    @State private var showVictorySettlementInFocusCover = false
    @State private var pendingBeginnerExpeditionRewardCelebration = false
    /// SOP「查看步骤」全屏页：与沙滩页同样走 `fullScreenCover`，避免冷启动时 Tab 底图叠层。
    @State private var showSOPAssistCover = false
    /// 仅首次进入行动 Tab 时执行 `resetActionTabToDefaultStarHome`；切子流程（如 main→专注）不应再触发 onAppear 重置。
    @State private var actionTabSurfaceInitialized = false
    @State private var focusStepUIRefreshToken = 0
    /// 步进页步骤完成等持久化变更后递增，触发 context 重算但不重置整页 `@State`（避免插旗动画被 `.id` 刷新打断）。
    @State private var focusStepStatusesRevision = 0
    @State private var focusDifficultyStepIndex = 0
    @State private var focusDifficultyCoachMessages: [DifficultCoachChatMessage] = []
    @State private var focusDifficultyComposer = ""
    @State private var focusDifficultyIsSolving = false
    @State private var focusDifficultyIsConverting = false
    @State private var focusDifficultyConvertError: String?
    @State private var tasks: [ActionTaskItem] = []
    /// 批量迁移/灌任务池时抑制 `onChange(of: tasks)`，避免同一帧多次 `persistTasks` 触发嵌套 body 重绘导致栈溢出。
    @State private var suppressTasksPersistOnChange = false
    @State private var activeTaskID: String?
    @State private var remainingSeconds: Int = 0
    @State private var isPaused = false
    @State private var elapsedSeconds: Int = 0
    @State private var needsProofForSettlement = false
    @State private var proofUploaded = false
    @State private var editingTaskID: String?
    @State private var editingMinutes: Int = 10
    @State private var showingEditTimeSheet = false
    @State private var showingAddTaskAlert = false
    @State private var newTaskName = ""
    @State private var newTaskType: GameTaskType = .sideLine
    @State private var newTaskMinutes: Int = 10
    @State private var newTaskDifficulty: Int = 2
    @State private var chestPulse = false
    /// 仅展示「认知拆解」同步的主线任务（烦恼列表转换出的整段 SOP 步骤）。
    @State private var cognitionMainlineFocus = false
    /// 仅看某个烦恼来源的任务。
    @State private var selectedCognitionSourceTitle: String?
    @State private var pickedCardIndex: Int?
    @State private var selectedMilestone = ""
    @State private var promotionProofUploaded = false
    @State private var promotionProofToken = ""
    @State private var promotedRankTitle = ""
    @State private var promotedFromRankTitle = ""
    @State private var promotedFromRankIndex: Int = 0
    @State private var promotedToRankIndex: Int = 0
    @State private var promotedFromRankAsset = ""
    @State private var promotedToRankAsset = ""
    @State private var promotionScoreBefore: Int = 0
    @State private var promotionScoreGain: Int = 0
    @State private var promotionScoreTarget: Int = 0
    @State private var promotionCoinReward: Int = 0
    @State private var promotionChestRewardCount: Int = 0
    @State private var promotionChestRewardTitle: String = ""
    @State private var promotionAssetReward: Int = 0
    @State private var levelCelebrateTo: Int = 1
    /// 用单一升级事件承载弹窗，避免布尔值先触发而等级 / XP 仍停留在默认值。
    @State private var levelCelebrationContext: ActionLevelCelebrationContext?
    @State private var showLevelSystemPage = false
    @State private var openLevelSystemWhenCelebrateEnds = false
    /// 晋级庆祝里点了「查看等级」，关闭等级说明后再接里程碑领奖。
    @State private var deferLevelRewardAfterLevelSystem = false
    @State private var pendingLevelMilestone: Int?
    @State private var pendingLevelMilestoneReward: Int = 0
    @State private var showLevelUpToast = false
    @State private var levelUpToastText = ""
    @State private var showActionRankDetailSheet = false
    /// 测试晋升使用单一事件快照，避免 Bool 弹层复用第一次的青铜段位参数。
    @State private var rankPromotionCelebrationContext: ActionRankPromotionCelebrationContext?
    /// 远征主页「主线任务」入口对应的全屏进度页。
    @State private var showMainlineTaskPage = false
    /// 段位详情全屏关闭后再切入「晋级挑战」，避免与 `resetActionTabToDefaultStarHome` / `ScrollView` 布局同一帧竞态。
    @State private var pendingPromotionChallengeAfterRankDetailDismiss = false
    @State private var showPromotionSubmitFailedAlert = false
    @State private var promotionSubmitFailedReason = ""
    @State private var showingResetRankAlert = false
    @State private var showingResetAllAlert = false
    /// 行动页：一键清零 / 晋升检验等调试条与卡片默认收起，右上角虫形按钮展开。
    @State private var showActionDebugTools = false
    /// 远征主页：点主线任务卡正文 → 进度详情
    @State private var showMainLineTaskDetailSheet = false
    /// 远征主页：编辑任务名称 + 时长
    @State private var showExpeditionTaskEditSheet = false
    @State private var expeditionEditTaskId: String?
    @State private var expeditionEditTaskName = ""
    @State private var expeditionEditTaskMinutes = 10
    @State private var expeditionEditTaskLineKind: GameTaskType = .mainLine
    /// 备选任务：居中弹窗选择升级 / 编辑
    @State private var expeditionAltPick: ExpeditionAltTaskPick?

    /// true：展示设计稿「今日远征」多卡列表；false：岛屿风「今日行动」主页。
    @State private var showExpeditionTaskListPage = false
    @State private var expeditionRouteAdvanceToken = 0
    @State private var expeditionRouteAdvanceStartRounds: Int?
    @AppStorage("expedition_route_progress_step_v1") private var expeditionRouteProgressStep = 0
    @AppStorage("expedition_route_failed_indices_v1") private var expeditionFailedRouteIndicesJSON = "[]"
    @State private var pendingExpeditionRouteAdvanceStartRounds: Int?
    @State private var expeditionListCategoryFilter: ExpeditionListCategoryFilter = .all
    @State private var selectedExpeditionListTaskID: String?
    @State private var showExpeditionCreateTaskSheet = false
    @State private var newExpeditionManualTaskName = ""
    @State private var newExpeditionManualTaskLine: GameTaskType = .sideLine
    @State private var newExpeditionManualTaskTerritory: TaskItemSource = .expedition
    @State private var newExpeditionManualTaskMinutes = actionDefaultFocusMinutes
    @State private var expeditionEditTaskTerritory: TaskItemSource = .expedition
    @State private var showingCompletedTasksSheet = false
    @State private var completedTaskDetailItem: CompletedTaskDetailNavItem?
    /// 从「已完成任务」列表点进详情时，须先关掉 sheet 再 present fullScreenCover，否则全屏详情常被挡住直到退出。
    @State private var pendingCompletedTaskDetailItem: CompletedTaskDetailNavItem?
    @State private var territoryDetailContext: TerritoryDetailContext?
    @State private var competitiveSettlementResult = CompetitiveTaskSettlementResult.empty
    /// 胜利页快照（`finalizeTaskSettlement` 在清零 `elapsedSeconds` 前写入）。
    @State private var victoryFocusElapsedSeconds = 0
    /// 专注成功页「经验值增加」展示用：与战时计时器一致，**1 秒 = 1 点**（仅专注时长段，不含任务基础奖）。
    @State private var victorySessionXpBurst = 0
    /// 本条任务完整经验脉冲（任务基础奖×连击×段位 + 专注秒数），供翻牌经验奖励公式与 `totalXP` 入账参照。
    @State private var victoryLootSettlementXpBurst = 0
    @State private var victoryComboMultiplier: Double = 1.0
    @State private var victorySessionCoinsEarned = 0
    @State private var victoryTaskPopupSummary: ActionTaskLivePopupSummary?
    /// 胜利页三卡脚注（与结算任务同步写入）。
    @State private var victoryLootCardLabels: [String] = []
    @State private var completedButtonAccumulatedOffset = CGSize.zero
    @GestureState private var completedButtonDragOffset = CGSize.zero
    /// 专注页倒计时语义：整块任务交付 vs 仅完成一条拆解子步骤（后者不可提前收尾、倒计时长用子步骤分钟）。
    private enum FocusTimerSessionMode: Equatable {
        case wholeTask
        case sopAssistSubSegment(taskId: String)
    }
    @State private var focusTimerSessionMode: FocusTimerSessionMode = .wholeTask
    @State private var showSOPAssistEarlyFinishBlocked = false
    /// 进入专注页后先选「时长 + 正/倒计时」，再开始计时（SOP 子步骤直入专注会跳过）。
    @State private var focusSessionAwaitingSetup = false
    @State private var pendingFocusMinutesChoice = 15
    /// 用户在设置表单里勾选：结束前可改偏好并写入该状态。
    @State private var pendingFocusUsesCountDown = true
    /// 会话已开始的计时语义（与偏好可能不同只在确认瞬间同步）。
    @State private var focusTimerUsesCountDown = true
    /// 用户在设置里确认的整场计划分钟（用于 80% 提前完成凭证规则等）。
    @State private var committedFocusPlanMinutes = 15
    /// 倒计时模式下的起始总秒数（用于圆弧进度）。
    @State private var focusedSessionTotalSecondsBaseline: Int = 1_500
    @State private var showFocusNeedHelpConfirm = false
    @State private var showFocusShareSheet = false
    @State private var focusShareActivityText = ""
    /// 用户关闭自动弹出的「段位详情 / 晋升说明」或从晋级挑战页返回后为 true，在仍满足条件时不再自动弹出段位详情；条件不再满足或晋升庆祝结束会清零。
    @State private var userDismissedAutoPromotionRankDetailWhileEligible = false
    /// 每次进入行动页并重置到星主主页后，当帧不再自动弹出段位详情（避免刚进来又盖一层模态）。
    @State private var suppressAutoPromotionRankDetailAfterTabAppear = false
    /// 专注进行中切至后台的时刻；回到前台超过 30 秒则暂停并展示中性中断页。
    @State private var battleEnteredBackgroundAt: Date?
    @State private var showFocusBackgroundInterruptOverlay = false
    /// 本场任务结算时是否不计入竞技分（离开应用超过 30 秒触发，无惩罚文案）。
    @State private var focusSessionSuppressCompetitiveForBackgroundAway = false
    /// 新手引导第一次专注要求留在专注页；切屏立即暂停并警告。
    @State private var focusSessionIsBeginnerExpedition = false
    /// 当前计时会话是否以「深渊模式」监控（由开始专注时的开关决定）。
    @State private var focusAbyssEngagedForSession = false
    @State private var showAbyssDepthInterruptOverlay = false
    /// 本场曾因深渊切屏失败（第 4 次 / 单次超 30s / 关 App），结算时用于竞技分文案与晶石未完成。
    @State private var focusAbyssCumulativeFailActivated = false
    @State private var showAbyssGazeWarning = false
    /// 深渊第 1～3 次切屏警告文案。
    @State private var abyssSwitchWarningMessage = ""
    /// 杀进程 / 退出沙滩页后回到远征主页时，补弹本局失败说明。
    @State private var showFocusRoundFailureHomeAlert = false
    @State private var covenantPendingMinutes: Int = 15
    @State private var covenantSourceFromSOPHelp: Bool = false
    /// 离开 SOP 拆解页时回到的流程（主页「查看步骤」→ `.main`；专注中求助 → `.battle`）。
    @State private var sopHelpReturnFlow: Flow = .main
    /// 胜利页（小胜利 → 战利品 → 三选一）关闭后回到的流程。
    @State private var victoryResumeFlow: Flow = .main
    /// 本局清单全部插旗完成：进入胜利页时展示「推进详情」步骤（各弹窗仍由用户手动点按推进）。
    @State private var victoryAllChecklistStepsComplete = false
    @State private var covenantStake: Int = 1
    @State private var insightFocusCompletionContext: InsightFocusCompletionContext?
    @State private var executionFeedbackStepTitleOverride: String = ""
    /// 由关卡页发起专注时写入；结算或胜利页关闭后用于回蓝图并重新打开该领地关卡。
    @State private var territorySourceReturnAfterExpeditionFocusRaw: String?

    private let battleTicker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    /// 时长统一口径：支持 1 分钟到自定义（上限给到 24 小时，防止异常输入）。
    private let taskMinuteRange = 1...1_440

    private var focusSessionWarnsOnScreenSwitch: Bool {
        focusSessionIsBeginnerExpedition || !focusAbyssEngagedForSession
    }

    private var focusBackgroundInterruptMessage: String {
        if focusSessionIsBeginnerExpedition {
            return "请保持在专注页面。切屏会暂停新手引导专注，本轮需要重新开始。"
        }
        return "请保持在专注页面。切屏会暂停本次专注，本轮需要重新开始。"
    }

    private var activeTask: ActionTaskItem? {
        guard let activeTaskID else { return nil }
        return tasks.first(where: { $0.id == activeTaskID })
    }

    private var sopAssistSubSegmentFocusActive: Bool {
        if case .sopAssistSubSegment = focusTimerSessionMode { return true }
        return false
    }

    private func normalizedTaskMinutes(_ value: Int) -> Int {
        min(taskMinuteRange.upperBound, max(taskMinuteRange.lowerBound, value))
    }

    private func defaultFocusMinutes(for task: ActionTaskItem) -> Int {
        switch task.type {
        case .mainLine, .sideLine:
            return actionDefaultFocusMinutes
        }
    }

    private func effectiveFocusMinutes(for task: ActionTaskItem) -> Int {
        if let prefs = MainLineTaskFocusPrefsStore.load(taskId: task.id, source: task.source),
           let m = prefs.estimatedMinutes, m > 0
        {
            return normalizedTaskMinutes(m)
        }
        let stored = task.estimatedMinutes
        if stored > 0 {
            return normalizedTaskMinutes(stored)
        }
        return actionDefaultFocusMinutes
    }

    /// 与参考稿「今日成果」中的成长行对齐的轻量展示（分钟越多略增，上限约 9.9%）。
    private var todayProgressGrowthLine: String {
        let m = todayResult.totalMinutes
        let p = min(9.9, max(0.4, 0.5 + Double(m) * 0.047))
        return String(format: "今日成长：+%.1f%%", p)
    }

    private var todayResult: ActionTodayResultData {
        let completed = tasks.filter { $0.status == .completed }
        let taskRoundedMinutes = completed.reduce(0) { sum, task in
            sum + Int(round(Double(task.actualSeconds ?? (task.estimatedMinutes * 60)) / 60.0))
        }
        let timerTodayMinutes = Int((Double(calendarFocusSecondsToday) / 60.0).rounded())
        let totalMinutes = max(taskRoundedMinutes, timerTodayMinutes)
        let rawLoot = min(2.0, 1.0 + Double(totalMinutes) / 30.0)
        /// 认知带宽归零后，「成长向」战利品倍率不再加成（倍率锁在 x1.0）；身价与经验仍走结算逻辑。
        let loot = gameState.currentEnergy > 0 ? rawLoot : 1.0
        let foot = actionLootMultiplierFootnote(rawLoot: rawLoot)
        return ActionTodayResultData(totalMinutes: totalMinutes, lootMultiplier: loot, lootMultiplierFootnote: foot)
    }

    private func reconcileCalendarFocusAnchorIfNeeded() {
        guard let dayStart = Calendar.current.dateInterval(of: .day, for: Date())?.start else { return }
        let stamp = dayStart.timeIntervalSince1970
        if calendarFocusDayAnchor != stamp {
            calendarFocusDayAnchor = stamp
            calendarFocusSecondsToday = 0
        }
    }

    private func recordOneFocusTimerSecond() {
        reconcileCalendarFocusAnchorIfNeeded()
        totalFocusSeconds += 1
        calendarFocusSecondsToday += 1
    }

    private func actionLootMultiplierFootnote(rawLoot: Double) -> String {
        if gameState.currentEnergy <= 0 {
            return "认知带宽已耗尽，成长向倍率锁定 x1.0"
        }
        if rawLoot >= 1.995 {
            return "已达今日倍率上限 x2.0"
        }
        let need = max(1, Int(ceil((2.0 - rawLoot) * 30.0)))
        return "再专注约 \(need) 分钟可升至 x2.0"
    }

    private var rankInfo: RankDisplay { rankDisplay(forRankIndex: gameState.rankIndex) }
    private var xpToNextLevel: Int { xpRequiredForNextLevel(level: gameState.level) }
    private var xpProgress: Double { min(1, Double(gameState.xp) / Double(max(1, xpToNextLevel))) }
    private let milestoneOptions = ["完成一个梦想墙里程碑", "提交一次作品并复盘", "完成一次关键沟通"]

    /// 积分与里程碑已亮「待晋级」，但累计活跃专注日未满下一段门槛。
    private var rankPromotionPracticeShortfallHint: String? {
        guard gameState.promotionPending else { return nil }
        guard !gameState.promotionEligibleForChallenge else { return nil }
        guard let req = promotionAccumulatedDaysRequirement(rankConfigs: GameState.rankConfigs, forRankIndex: gameState.rankIndex) else {
            return nil
        }
        let need = max(0, req - gameState.accumulatedActiveDays)
        guard need > 0 else { return nil }
        return "修行时间尚短，距离晋升还需活跃 \(need) 天"
    }

    /// 三色条件（分 / 里程碑 / 活跃日）齐备，可完成晋级凭证。
    private var rankPromotionShowsReadyBadge: Bool {
        gameState.promotionPending && gameState.promotionEligibleForChallenge
    }
    private var rankPromotionScoreReady: Bool {
        guard let req = promotionPointsRequirement(forRankIndex: gameState.rankIndex) else { return true }
        return gameState.competitiveScore >= req
    }
    private var rankPromotionMilestoneReady: Bool {
        guard let req = promotionMilestoneRequirement(forRankIndex: gameState.rankIndex) else { return true }
        return gameState.milestoneCount >= req
    }
    private var rankPromotionActiveDaysReady: Bool {
        guard let req = promotionAccumulatedDaysRequirement(rankConfigs: GameState.rankConfigs, forRankIndex: gameState.rankIndex) else {
            return true
        }
        return gameState.accumulatedActiveDays >= req
    }

    /// 满足「下一大段」竞技分 + 活跃日 + 里程碑时自动打开「段位详情」（内含晋升条件说明）；用户从该页进入「晋级挑战」完成凭证与突破。
    private func tryPresentAutoPromotionRankDetailIfEligible() {
        guard flow == .main else { return }
        guard !showFocusStepEntryCover, !showSOPAssistCover else { return }
        guard focusEntryTask == nil else { return }
        guard gameState.promotionEligibleForChallenge else { return }
        guard !userDismissedAutoPromotionRankDetailWhileEligible else { return }
        /// `HomeView` 的全局晋升说明 `alert` 与行动页 `fullScreenCover` 不能同时抢模态，否则会卡死交互。
        guard !gameState.promotionGuidancePresented else { return }
        /// 避免与其它 fullScreenCover 竞争导致状态卡住。
        guard levelCelebrationContext == nil, !showLevelSystemPage else { return }
        guard !showActionRankDetailSheet else { return }
        pendingPromotionChallengeAfterRankDetailDismiss = false
        showActionRankDetailSheet = true
    }

    /// 复用全局容器的底栏开关通道：远征岛屿主页与子流程页隐藏底栏；任务列表等仍保留底栏。
    private func syncBottomBarVisibilityForActionFlow() {
        let hideBarOnExpeditionHome = flow == .main && !showExpeditionTaskListPage
        let hideBar = hideBarOnExpeditionHome || flow != .main || showFocusStepEntryCover || showSOPAssistCover
        postActionOverlayChrome(hideBar: hideBar)
        let lockScroll = flow == .promotionChallenge || flow == .promotionCelebrate
        NotificationCenter.default.post(name: .actionMainVerticalScrollLockChanged, object: lockScroll)
    }

    /// 远征主页：同步底栏 / 宠物可见性（纠正沉浸页遗留的 AppStorage / 通知竞态）。
    private func restoreActionMainPageChrome() {
        guard flow == .main, !showFocusStepEntryCover else { return }
        syncBottomBarVisibilityForActionFlow()
    }

    private var isFocusStepImmersiveFlow: Bool {
        showFocusStepEntryCover || flow == .focusStepEntry || flow == .focusDifficultyChat
    }

    /// 自带全屏草原/庆祝底图的流程：勿隐藏 Tab 容器底图，否则首帧未铺满时底栏区会露出窗口黑底。
    private var shouldSuppressTabContainerBackground: Bool {
        switch flow {
        case .victory, .levelMilestoneReward:
            return false
        default:
            break
        }
        let focusImmersive = isFocusStepImmersiveFlow
        let hideBar = flow != .main || showFocusStepEntryCover || showSOPAssistCover
        return hideBar || focusImmersive
    }

    private func postActionOverlayChrome(hideBar: Bool) {
        let focusImmersive = isFocusStepImmersiveFlow
        let suppressChrome = hideBar || focusImmersive
        let hideCompanionOrb = focusImmersive || flow != .main || showFocusStepEntryCover || showSOPAssistCover
        let suppressTabBackground = shouldSuppressTabContainerBackground
        let victorySettlement = flow == .victory || flow == .levelMilestoneReward
        UserDefaults.standard.set(suppressChrome, forKey: GamePageLayout.actionTabSuppressGlobalChromeKey)
        UserDefaults.standard.set(suppressTabBackground, forKey: GamePageLayout.actionTabSuppressTabBackgroundKey)
        UserDefaults.standard.set(victorySettlement, forKey: GamePageLayout.actionTabVictorySettlementKey)
        UserDefaults.standard.set(focusImmersive, forKey: GamePageLayout.actionTabFocusStepImmersiveKey)
        NotificationCenter.default.post(name: .insightOverlayModeChanged, object: suppressChrome)
        NotificationCenter.default.post(name: .gameContainerHideCompanionOrb, object: hideCompanionOrb)
        NotificationCenter.default.post(name: .actionFocusStepImmersive, object: focusImmersive)
        /// 子流程（SOP 拆解等）须隐藏 Tab 容器底图，否则与页内自绘底图叠两层会在底栏上方「割裂」。
        NotificationCenter.default.post(name: .insightSuppressTabBackground, object: suppressTabBackground)
    }

    private func clearActionTabOverlayChromePersistence() {
        UserDefaults.standard.set(false, forKey: GamePageLayout.actionTabSuppressGlobalChromeKey)
        UserDefaults.standard.set(false, forKey: GamePageLayout.actionTabSuppressTabBackgroundKey)
        UserDefaults.standard.set(false, forKey: GamePageLayout.actionTabVictorySettlementKey)
        UserDefaults.standard.set(false, forKey: GamePageLayout.actionTabFocusStepImmersiveKey)
        NotificationCenter.default.post(name: .insightOverlayModeChanged, object: false)
        NotificationCenter.default.post(name: .gameContainerHideCompanionOrb, object: false)
        NotificationCenter.default.post(name: .actionFocusStepImmersive, object: false)
        NotificationCenter.default.post(name: .insightSuppressTabBackground, object: false)
        NotificationCenter.default.post(name: .actionMainVerticalScrollLockChanged, object: false)
    }

    /// 结算页首帧须同帧恢复 Tab 底图；`@AppStorage` 对 imperative `UserDefaults.set` 可能晚一帧才刷新。
    private func prepareVictorySettlementChromeForPresentation() {
        UserDefaults.standard.set(true, forKey: GamePageLayout.actionTabVictorySettlementKey)
        UserDefaults.standard.set(false, forKey: GamePageLayout.actionTabSuppressTabBackgroundKey)
        UserDefaults.standard.set(false, forKey: GamePageLayout.actionTabFocusStepImmersiveKey)
        /// 冷启动时 `GamePageContainer.onReceive` 可能尚未就绪；通知 + AppStorage 双通道恢复 Tab 底图。
        NotificationCenter.default.post(name: .insightSuppressTabBackground, object: false)
        NotificationCenter.default.post(name: .actionFocusStepImmersive, object: false)
    }

    /// 沙滩步进 cover 关闭延后一帧，让 Tab 底图与胜利页先完成首帧布局，避免 dismiss 过渡露出窗口黑底。
    private func dismissFocusStepEntryCoverAfterVictoryChromeReady() {
        DispatchQueue.main.async {
            dismissFocusStepEntryCoverForVictoryTransition()
        }
    }

    /// 子流程切入后补发 chrome（下一帧再发一次），避免首启时 `GamePageContainer` 尚未订阅通知导致与切 Tab 后表现不一致。
    private func reassertActionOverlayChromeAfterPresentation() {
        syncBottomBarVisibilityForActionFlow()
        /// 子流程 / 结算链需要延迟补发；若在主页延迟同步会把刚打开的「查看步骤」打回双层底图态。
        let needsDeferredSync =
            flow != .main
            || showFocusStepEntryCover
            || showSOPAssistCover
            || flow == .victory
            || flow == .levelMilestoneReward
        guard needsDeferredSync else { return }
        DispatchQueue.main.async {
            let stillNeedsSync =
                flow != .main
                || showFocusStepEntryCover
                || showSOPAssistCover
                || flow == .victory
                || flow == .levelMilestoneReward
            if stillNeedsSync {
                syncBottomBarVisibilityForActionFlow()
            }
        }
    }

    /// 沙滩步进 `fullScreenCover` → 结算页：无动画关 cover，避免系统模态黑底在 dismiss 过渡中露出。
    private func dismissFocusStepEntryCoverForVictoryTransition() {
        var instant = Transaction()
        instant.disablesAnimations = true
        withTransaction(instant) {
            showFocusStepEntryCover = false
        }
    }

    /// 打开远征主页 / SOP 前统一跑任务池迁移，避免首启 `onAppear` 尚未跑完迁移时 SOP 与二次进入数据不一致。
    private func prepareExpeditionTaskPoolForPresentation() {
        loadTasksIfNeeded()
        migrateCognitionSideLineTasksToMainLineIfNeeded()
        migrateExpeditionHomeCardTemplateIfNeeded()
        ensureDisplayableMainLineTask()
        sanitizeCompletionStandardDeadDataPhraseIfNeeded()
    }

    /// 每次进入行动页时回到星主主页：结束子流程、收起晋升相关全屏，并避免立刻再弹段位详情。
    private func resetActionTabToDefaultStarHome() {
        showExpeditionTaskListPage = false
        expeditionListCategoryFilter = .all
        selectedExpeditionListTaskID = nil
        var tasksMutated = false
        let immersiveFlows: Set<Flow> = [
            .focusStepEntry, .focusDifficultyChat, .battle, .covenant, .sopHelp, .proofUpload,
            .executionFeedback, .tacticsAdjust, .victory, .levelMilestoneReward
        ]
        if !immersiveFlows.contains(flow) {
            for i in tasks.indices where tasks[i].status == .inProgress {
                tasks[i].status = .pending
                tasksMutated = true
            }
        }
        // 调整 SOP 链路中禁止在返回页时清空任务快照，防止结算前丢失握手。
        remainingSeconds = 0
        elapsedSeconds = 0
        victoryTaskPopupSummary = nil
        victoryLootCardLabels = []
        isPaused = false
        battleEnteredBackgroundAt = nil
        showFocusBackgroundInterruptOverlay = false
        showAbyssDepthInterruptOverlay = false
        focusSessionSuppressCompetitiveForBackgroundAway = false
        focusSessionIsBeginnerExpedition = false
        focusAbyssEngagedForSession = false
        focusAbyssCumulativeFailActivated = false
        if FocusEngine.isFailPending(for: abyssMonitoredTaskId) {
            recoverPendingFocusRoundFailureIfNeeded()
        } else {
            FocusEngine.endAbyssSession()
        }
        needsProofForSettlement = false
        focusTimerSessionMode = .wholeTask
        /// 关闭段位详情等全屏时父视图常会再 `onAppear`；若此处无条件 `flow = .main`，会把刚切入的沉浸子流程冲掉。
        showSOPAssistCover = false
        if flow != .promotionChallenge && flow != .promotionCelebrate && !immersiveFlows.contains(flow) {
            flow = .main
            focusEntryTask = nil
            showFocusStepEntryCover = false
        }

        showActionRankDetailSheet = false

        suppressAutoPromotionRankDetailAfterTabAppear = true

        if flow == .main {
            restoreActionMainPageChrome()
        }

        if tasksMutated {
            persistTasks()
        }
    }

    init(
        onOpenRankDetail: (() -> Void)? = nil,
        onOpenDailyReview: (() -> Void)? = nil,
        onSelectTab: ((MainTab) -> Void)? = nil,
        onOpenWorldOverview: (() -> Void)? = nil
    ) {
        self.onOpenRankDetail = onOpenRankDetail
        self.onOpenDailyReview = onOpenDailyReview
        self.onSelectTab = onSelectTab
        self.onOpenWorldOverview = onOpenWorldOverview
        _tasks = State(initialValue: bootstrapActionTasksFromStore())
    }

    var body: some View {
        actionPagePresentations(scale: AP.s(UIScreen.main.bounds.width))
    }

    private func actionPagePresentations(scale: CGFloat) -> AnyView {
        let completedTaskCount = tasks.filter { $0.status == .completed }.count
        return actionPagePresentationsLayer(scale: scale, completedTaskCount: completedTaskCount)
    }

    private func actionPageLifecycle(scale: CGFloat) -> AnyView {
        let base = AnyView(flowPage(scale: scale))
        let lifecycleBound = AnyView(
            base
                .onAppear {
                    withBatchTaskMutation {
                        reconcileCalendarFocusAnchorIfNeeded()
                        loadTasksIfNeeded()
                        migrateCognitionSideLineTasksToMainLineIfNeeded()
                        migrateExpeditionHomeCardTemplateIfNeeded()
                        ensureDisplayableMainLineTask()
                        sanitizeCompletionStandardDeadDataPhraseIfNeeded()
                        if focusDailyTargetMinutes < 1 || focusDailyTargetMinutes > 240 {
                            focusDailyTargetMinutes = 15
                        }
                    }
                    if !actionTabSurfaceInitialized {
                        actionTabSurfaceInitialized = true
                        /// 首启勿同步 `resetActionTabToDefaultStarHome()`：会与用户立刻点「开始专注」竞态，
                        /// 出现 `flow = .focusStepEntry` 但 overlay 未挂上、主页按钮全部失效。
                        showExpeditionTaskListPage = false
                        expeditionListCategoryFilter = .all
                        selectedExpeditionListTaskID = nil
                        suppressAutoPromotionRankDetailAfterTabAppear = true
                    }
                    /// 纠正上次会话残留的沉浸 chrome 标记，避免冷启动行动 Tab 误藏全局宠物/底栏。
                    if flow == .main, !showFocusStepEntryCover, !showSOPAssistCover {
                        clearActionTabOverlayChromePersistence()
                    }
                    syncBottomBarVisibilityForActionFlow()
                    recoverPendingFocusRoundFailureIfNeeded()
                    DispatchQueue.main.async {
                        if flow == .main, !showFocusStepEntryCover, !showSOPAssistCover {
                            syncBottomBarVisibilityForActionFlow()
                        } else if flow == .victory || flow == .levelMilestoneReward {
                            reassertActionOverlayChromeAfterPresentation()
                        }
                        if suppressAutoPromotionRankDetailAfterTabAppear {
                            suppressAutoPromotionRankDetailAfterTabAppear = false
                        } else if flow == .main, !showFocusStepEntryCover, !showSOPAssistCover {
                            tryPresentAutoPromotionRankDetailIfEligible()
                        }
                    }
                }
                .onDisappear {
                    clearActionTabOverlayChromePersistence()
                }
        )
        let promotionBound = AnyView(
            lifecycleBound
                .onChange(of: gameState.promotionEligibleForChallenge) { _, eligible in
                    if !eligible {
                        userDismissedAutoPromotionRankDetailWhileEligible = false
                    } else {
                        tryPresentAutoPromotionRankDetailIfEligible()
                    }
                }
                .onChange(of: gameState.competitiveScore) { _, _ in
                    tryPresentAutoPromotionRankDetailIfEligible()
                }
                .onChange(of: gameState.milestoneCount) { _, _ in
                    tryPresentAutoPromotionRankDetailIfEligible()
                }
                .onChange(of: gameState.accumulatedActiveDays) { _, _ in
                    tryPresentAutoPromotionRankDetailIfEligible()
                }
                .onChange(of: gameState.rankIndex) { _, _ in
                    tryPresentAutoPromotionRankDetailIfEligible()
                }
                .onChange(of: showActionRankDetailSheet) { _, presented in
                    guard !presented, pendingPromotionChallengeAfterRankDetailDismiss else { return }
                    pendingPromotionChallengeAfterRankDetailDismiss = false
                    flow = .promotionChallenge
                }
                .onChange(of: gameState.promotionGuidancePresented) { _, presented in
                    if presented {
                        showActionRankDetailSheet = false
                        showLevelSystemPage = false
                    } else {
                        DispatchQueue.main.async {
                            tryPresentAutoPromotionRankDetailIfEligible()
                        }
                    }
                }
        )
        let flowBound = AnyView(
            promotionBound
                .onChange(of: flow) { old, new in
                    reassertActionOverlayChromeAfterPresentation()
                    if new == .main, old == .focusStepEntry || old == .focusDifficultyChat {
                        focusEntryTask = nil
                    }
                    guard new == .main, old != .main else { return }
                    bumpFocusGrowthStatsRevision()
                    if old == .victory {
                        userDismissedAutoPromotionRankDetailWhileEligible = false
                        postResumeBlueprintTerritoryIfNeededAfterExpeditionSession()
                    }
                    DispatchQueue.main.async {
                        tryPresentAutoPromotionRankDetailIfEligible()
                    }
                }
                .onChange(of: showFocusStepEntryCover) { _, _ in
                    reassertActionOverlayChromeAfterPresentation()
                }
                .onChange(of: showExpeditionTaskListPage) { _, _ in
                    syncBottomBarVisibilityForActionFlow()
                }
                .onChange(of: scenePhase) { _, phase in
                    handleFocusBattleScenePhaseChange(phase)
                }
                .onReceive(battleTicker) { _ in
                    tickBattleSecond()
                }
        )
        let eventBound = AnyView(
            flowBound
                .onReceive(NotificationCenter.default.publisher(for: .insightRequestAutoStartActionFocus)) { note in
                    let payload = (note.object as? [String: Any]) ?? [:]
                    captureTerritoryReturnIntentIfNeeded(from: payload)
                    let forceAbyss = payload["forceAbyss"] as? Bool ?? false
                    let preferredTaskId = (payload["taskId"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
                    let stepTitle = (payload["stepTitle"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
                    let stepMinutes = payload["stepMinutes"] as? Int
                    let monsterId = (payload["monsterId"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
                    let moduleName = (payload["moduleName"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
                    let sopRowId = (payload["sopRowId"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
                    let autoStartSource = (payload["source"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
                    autoEnterFocusBattleFromInsight(
                        forceAbyss: forceAbyss,
                        preferredTaskId: preferredTaskId,
                        preferredStepTitle: stepTitle,
                        preferredMinutes: stepMinutes,
                        monsterId: monsterId,
                        moduleName: moduleName,
                        sopRowId: sopRowId,
                        autoStartSource: autoStartSource
                    )
                }
                .onReceive(NotificationCenter.default.publisher(for: .insightShowActionCovenant)) { _ in
                    loadTasksIfNeeded()
                    covenantPendingMinutes = normalizedTaskMinutes(activeTask?.estimatedMinutes ?? pendingFocusMinutesChoice)
                    covenantSourceFromSOPHelp = false
                    flow = .covenant
                }
                .onReceive(NotificationCenter.default.publisher(for: .actionTasksStoreDidMutateExternally)) { _ in
                    if suppressTasksStoreExternalReload {
                        suppressTasksStoreExternalReload = false
                        return
                    }
                    reloadTasksFromSharedStore()
                }
                .onReceive(NotificationCenter.default.publisher(for: .companionRequestOpenTerritoryExecutionFeedback)) { note in
                    let payload = (note.object as? [String: Any]) ?? [:]
                    openCompanionTerritoryExecutionFeedback(payload: payload)
                }
        )
        return AnyView(
            eventBound
                .onChange(of: activeTaskID) { _, newId in
                    if gameState.currentActiveTask?.stepID != nil { return }
                    guard let id = newId,
                          let task = tasks.first(where: { $0.id == id }) else { return }
                    gameState.startFocusTask(
                        snapshot: ActiveFocusTaskSnapshot(
                            id: task.id,
                            title: task.name,
                            estimatedMinutes: normalizedTaskMinutes(task.estimatedMinutes),
                            stepID: nil,
                            stageIndex: nil
                        )
                    )
                }
        )
    }

    /// 沙滩步进页用 `isPaused=true` 抑制 battle ticker，不能当作深渊切屏监控暂停。
    private var abyssScreenSwitchMonitoringPaused: Bool {
        if focusSessionAwaitingSetup || showAbyssDepthInterruptOverlay {
            return true
        }
        if flow == .focusStepEntry || showFocusStepEntryCover {
            return false
        }
        return isPaused
    }

    /// 沙滩 fullScreenCover 承载专注 UI 时，由 cover 自己闭环 scenePhase，避免父级收不到前后台事件。
    private var abyssSceneLifecycleOwnedByFocusStepCover: Bool {
        FocusEngine.isAbyssSessionActive && (showFocusStepEntryCover || flow == .focusStepEntry)
    }

    /// 沙滩步进 / 战斗页是否应计入切屏（与晶石契约模式解耦，普通专注同样三次警告 + 失败）。
    private var focusScreenSwitchMonitoringActive: Bool {
        FocusEngine.isAbyssSessionActive
    }

    /// 对齐 FocusEngine 与 UI 任务 id：activeTaskID / focusEntryTask / 持久化快照。
    private var abyssMonitoredTaskId: String? {
        if let id = activeTaskID?.trimmingCharacters(in: .whitespacesAndNewlines), !id.isEmpty {
            return id
        }
        if let id = focusEntryTask?.id.trimmingCharacters(in: .whitespacesAndNewlines), !id.isEmpty {
            return id
        }
        return FocusEngine.storedAbyssTaskId
    }

    /// 切屏监控：进后台 / 失活计数；回前台闭合离屏时长并驱动警告或失败层。
    private func reconcileAbyssFocusForScenePhase(_ phase: ScenePhase) {
        guard focusScreenSwitchMonitoringActive else { return }
        let surfaceActive = !focusSessionAwaitingSetup
            && (flow == .battle || flow == .focusStepEntry || showFocusStepEntryCover)

        if phase == .inactive || phase == .background {
            _ = FocusEngine.sceneDidEnterBackground(isPaused: abyssScreenSwitchMonitoringPaused)
            return
        }

        guard phase == .active else { return }
        let outcome = FocusEngine.sceneDidBecomeActive()
        guard surfaceActive else { return }
        applyAbyssDepthInterruptedStateIfNeeded()
        if !showAbyssDepthInterruptOverlay {
            presentAbyssSwitchWarningIfNeeded(outcome: outcome)
        }
    }

    /// App 重启或已离开沙滩页时，把持久化的失败标记落成路径 ❌ 与主页提示。
    private func recoverPendingFocusRoundFailureIfNeeded() {
        guard !showFocusStepEntryCover, flow != .focusStepEntry else { return }
        guard FocusEngine.isFailPending(for: abyssMonitoredTaskId) else { return }
        guard FocusEngine.consumeFailPendingIfMatches(taskId: abyssMonitoredTaskId) else { return }

        focusAbyssCumulativeFailActivated = true
        focusSessionSuppressCompetitiveForBackgroundAway = true
        markExpeditionRouteNodeFailed()
        recordFocusRoundSettlementOutcome(succeeded: false)

        if let taskId = abyssMonitoredTaskId {
            markTaskCommitmentFailed(taskId: taskId, reason: .abyssCovenantFailed)
        }
        if focusAbyssEngagedForSession || gameState.abyssModeEnabled {
            let settlement = FocusCrystalRewardRules.settle(
                mode: .abyss,
                minutes: max(1, committedFocusPlanMinutes),
                completed: false,
                abyssStakeOverride: covenantStake
            )
            applyDeepFocusCrystalDelta(settlement.crystalDelta)
        }

        gameState.recordAbyssDepthRuptureEvent()
        FocusEngine.endAbyssSession()
        focusAbyssEngagedForSession = false
        showFocusRoundFailureHomeAlert = true
    }

    /// 前后台：深渊走切屏计数 + 单次 >30s / 关 App 失败；非深渊沿用切屏即中断。
    private func handleFocusBattleScenePhaseChange(_ phase: ScenePhase) {
        if !abyssSceneLifecycleOwnedByFocusStepCover {
            reconcileAbyssFocusForScenePhase(phase)
        }

        if phase == .active {
            if flow != .battle || focusSessionAwaitingSetup {
                battleEnteredBackgroundAt = nil
            }
        }

        guard flow == .battle, !focusSessionAwaitingSetup else { return }

        if focusSessionWarnsOnScreenSwitch {
            if phase == .inactive || phase == .background {
                guard !showFocusBackgroundInterruptOverlay else { return }
                isPaused = true
                battleEnteredBackgroundAt = nil
                showAbyssDepthInterruptOverlay = false
                showFocusBackgroundInterruptOverlay = true
                focusSessionSuppressCompetitiveForBackgroundAway = true
                let signalReason = focusSessionIsBeginnerExpedition
                    ? "新手引导专注切屏，中断了第一次行动闭环。"
                    : "主页专注切屏，中断了本次行动闭环。"
                gameState.recordVersionUpdateSignal(
                    troubleName: focusSessionIsBeginnerExpedition ? "新手引导专注" : "主页专注",
                    trigger: focusSessionIsBeginnerExpedition ? "beginner_focus_screen_switch" : "home_focus_screen_switch",
                    reason: signalReason
                )
            }
            return
        }

        if phase == .background {
            return
        }

        if phase == .active {
            if focusAbyssEngagedForSession { return }
            battleEnteredBackgroundAt = nil
        }
    }

    /// 离开战斗顶层的专注界面（返回星主主页、前往 SOP、凭证页等）时，在深渊模式下视为一次「切出」以累计时长。
    private func abyssNotifyLeftDedicatedFocusSurface() {
        guard focusAbyssEngagedForSession, FocusEngine.isAbyssSessionActive else { return }
        FocusEngine.sceneDidEnterBackground(isPaused: abyssScreenSwitchMonitoringPaused)
    }

    /// 从 SOP / 凭证等子流程回到战斗顶层时，闭合一段页内「切出」时长。
    private func abyssNotifyReturnedToBattleFromAuxiliaryFlow() {
        guard focusAbyssEngagedForSession, FocusEngine.isAbyssSessionActive else { return }
        FocusEngine.sceneDidBecomeActive()
    }

    private func applyAbyssDepthInterruptedStateIfNeeded() {
        guard focusScreenSwitchMonitoringActive,
              FocusEngine.consumeFailPendingIfMatches(taskId: abyssMonitoredTaskId) else { return }
        isPaused = true
        showAbyssDepthInterruptOverlay = true
        focusSessionSuppressCompetitiveForBackgroundAway = true
        focusAbyssCumulativeFailActivated = true
        markExpeditionRouteNodeFailed()
        recordFocusRoundSettlementOutcome(succeeded: false)
        gameState.recordAbyssDepthRuptureEvent()
        let name = tasks.first(where: { $0.id == activeTaskID })?.sourceTitle
            ?? tasks.first(where: { $0.id == activeTaskID })?.name
            ?? "当前烦恼"
        gameState.recordVersionUpdateSignal(
            troubleName: name,
            trigger: "abyss_rupture",
            reason: abyssFailSignalReason()
        )
        AudioServicesPlaySystemSound(1107)
    }

    private func abyssFailSignalReason() -> String {
        switch FocusEngine.lastFailReason {
        case .fourthSwitch:
            return "深渊专注第 4 次切屏，本局失败。"
        case .singleLeaveExceeded30s:
            return "深渊专注单次切屏超过 30 秒，本局失败。"
        case .appClosed:
            return "深渊专注过程中关闭 App，本局失败。"
        case .none:
            return "深渊专注切屏失败，本局按未完成结算。"
        }
    }

    /// 深渊模式：第 1～3 次切屏返回后弹出警告。
    private func presentAbyssSwitchWarningIfNeeded(outcome: FocusAbyssLeaveOutcome) {
        guard focusScreenSwitchMonitoringActive,
              !FocusEngine.isFailPending(for: abyssMonitoredTaskId) else { return }
        guard case let .warned(count, remaining) = outcome else { return }
        abyssSwitchWarningMessage =
            "第 \(count)/\(FocusEngine.softWarnLimit) 次切屏警告。再切屏 \(remaining) 次、单次离开超过 \(FocusEngine.singleLeaveFailSeconds) 秒或关闭 App，本局将失败。"
        showAbyssGazeWarning = true
    }

    private func restartAbyssFocusAfterInterrupt() {
        showFocusBackgroundInterruptOverlay = false
        showAbyssDepthInterruptOverlay = false
        focusAbyssCumulativeFailActivated = false
        FocusEngine.prepareAbyssSessionResumeAfterRestart()
        if showFocusStepEntryCover || flow == .focusStepEntry {
            isPaused = false
            focusStepUIRefreshToken += 1
            return
        }
        applyConfirmedFocusSetup(minutes: committedFocusPlanMinutes, countdown: focusTimerUsesCountDown)
        if flow == .focusStepEntry || showFocusStepEntryCover {
            isPaused = false
        }
    }

    /// 深渊失败后离开本局：结算未完成契约并回到远征主页。
    private func abandonAbyssFocusAfterInterrupt() {
        showFocusBackgroundInterruptOverlay = false
        showAbyssDepthInterruptOverlay = false
        if showFocusStepEntryCover || flow == .focusStepEntry {
            exitFocusStepEntry(returningToMain: true)
            return
        }
        if focusAbyssCumulativeFailActivated,
           focusAbyssEngagedForSession || gameState.abyssModeEnabled
        {
            let settlement = FocusCrystalRewardRules.settle(
                mode: .abyss,
                minutes: max(1, committedFocusPlanMinutes),
                completed: false,
                abyssStakeOverride: covenantStake
            )
            applyDeepFocusCrystalDelta(settlement.crystalDelta)
        }
        focusTimerSessionMode = .wholeTask
        battleEnteredBackgroundAt = nil
        focusSessionSuppressCompetitiveForBackgroundAway = false
        focusSessionIsBeginnerExpedition = false
        focusAbyssEngagedForSession = false
        focusAbyssCumulativeFailActivated = false
        FocusEngine.endAbyssSession()
        stopDeepFocusRestrictionIfActive()
        clearAbyssFocusPlanMinutesStore()
        if let taskId = activeTaskID,
           let idx = tasks.firstIndex(where: { $0.id == taskId && $0.status == .inProgress })
        {
            tasks[idx].status = .pending
            persistTasks()
        }
        activeTaskID = nil
        focusEntryTask = nil
        remainingSeconds = 0
        elapsedSeconds = 0
        isPaused = false
        flow = .main
        syncBottomBarVisibilityForActionFlow()
    }

    private func tickBattleSecond() {
        guard flow == .battle, !isPaused, !focusSessionAwaitingSetup else { return }
        let sopForcesCountdown: Bool = {
            if case .sopAssistSubSegment = focusTimerSessionMode { return true }
            return false
        }()
        let isCountdown = sopForcesCountdown || focusTimerUsesCountDown

        guard isCountdown else {
            elapsedSeconds += 1
            let oldLevel = gameState.level
            let oldXP = gameState.xp
            var leveling = LevelingState(level: oldLevel, xp: gameState.xp)
            applyFocusXP(state: &leveling, gainedXP: 1)
            gameState.level = leveling.level
            gameState.xp = leveling.xp
            gameState.noteExperienceGainedWhileCompetitiveSoftCapped(1)
            if leveling.level > oldLevel {
                let required = xpRequiredForNextLevel(level: oldLevel)
                let gainedForDisplay = max(1, required - oldXP)
                handleLevelUp(from: oldLevel, to: leveling.level, xpGainForDisplay: gainedForDisplay)
            }
            recordOneFocusTimerSecond()
            return
        }

        guard remainingSeconds > 0 else { return }
        remainingSeconds -= 1
        elapsedSeconds += 1
        let oldLevel = gameState.level
        let oldXP = gameState.xp
        var leveling = LevelingState(level: oldLevel, xp: gameState.xp)
        applyFocusXP(state: &leveling, gainedXP: 1)
        gameState.level = leveling.level
        gameState.xp = leveling.xp
        gameState.noteExperienceGainedWhileCompetitiveSoftCapped(1)
        if leveling.level > oldLevel {
            let required = xpRequiredForNextLevel(level: oldLevel)
            let gainedForDisplay = max(1, required - oldXP)
            handleLevelUp(from: oldLevel, to: leveling.level, xpGainForDisplay: gainedForDisplay)
        }

        recordOneFocusTimerSecond()
        /// 竞技分专注部分仅在任务结算时按秒入账，避免时钟内重复计分。
        if remainingSeconds == 0 {
            if case .sopAssistSubSegment(let tid) = focusTimerSessionMode {
                ActionSOPAssistPersistence.markActiveAtomDoneAfterFocusTimer(taskId: tid)
                gameState.finalizeSOPStepCompletion()
                handleSOPAssistSubSegmentFocusTimerEnded(taskId: tid)
            } else if focusSessionIsBeginnerExpedition {
                // 新手远征：满 1 分钟后点亮「完成本步」，由用户手动确认，不自动结算。
                return
            } else {
                requestFinishTask(early: false)
            }
        }
    }

    /// Deep Focus 全屏：单独抽出，减轻 `actionPagePresentationsLayer` 修饰链类型检查压力。
    @ViewBuilder
    private func deepFocusFlowCoverContent(_ launch: DeepFocusFlowLaunch) -> some View {
        DeepFocusFlowView(
            taskTitle: launch.taskTitle,
            durationMinutes: launch.durationMinutes,
            crystalMode: launch.crystalMode,
            crystalStake: launch.crystalStake,
            onCrystalDelta: applyDeepFocusCrystalDelta,
            onSessionSettled: handleDeepFocusSessionSettled,
            onFocusStarted: { handOffDeepFocusToBeachFocusPage(minutes: launch.durationMinutes) },
            onClose: dismissDeepFocusFlow
        )
        .presentationBackground(.clear)
    }

    private func presentDeepFocusFlow(
        taskTitle: String,
        minutes: Int,
        crystalMode: FocusCrystalMode,
        crystalStake: Int?
    ) {
        let resolvedMinutes = max(1, min(1_440, minutes))
        deepFocusTaskTitle = taskTitle
        deepFocusMinutes = resolvedMinutes
        deepFocusCrystalMode = crystalMode
        if let preset = DeepFocusDuration(rawValue: resolvedMinutes) {
            deepFocusDuration = preset
        }
        deepFocusFlowLaunch = DeepFocusFlowLaunch(
            taskTitle: taskTitle,
            durationMinutes: resolvedMinutes,
            crystalMode: crystalMode,
            crystalStake: crystalStake
        )
        patchFocusRoundTaskTitleIfNeeded()
    }

    private func applyDeepFocusCrystalDelta(_ delta: Int) {
        totalCoins = max(0, totalCoins + delta)
    }

    private func dismissDeepFocusFlow() {
        if !deepFocusHandedOffToBeachFocus {
            markActiveCommitmentCanceledBeforeStartIfNeeded()
        }
        deepFocusFlowLaunch = nil
    }

    /// 深渊屏蔽启动成功后：关掉引导页，打开沙滩专注页（用户心智中的专注界面）。
    private func handOffDeepFocusToBeachFocusPage(minutes: Int) {
        let engageAbyss = deepFocusCrystalMode == .abyss || gameState.abyssModeEnabled
        let resolvedMinutes = max(1, minutes)
        persistAbyssFocusPlanMinutes(resolvedMinutes)
        let pendingTaskId = abyssPendingFocusTaskId
        abyssPendingFocusTaskId = nil
        deepFocusMinutes = resolvedMinutes
        deepFocusFlowLaunch = nil
        deepFocusHandedOffToBeachFocus = true
        markActiveCommitmentFormallyStarted()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            self.loadTasksIfNeeded()
            self.ensureDisplayableMainLineTask()
            let selected = pendingTaskId.flatMap { id in
                self.tasks.first(where: { $0.id == id && $0.status != .completed })
            }
            guard let task = selected
                ?? self.expeditionReplicaMainTask
                ?? self.tasks.first(where: { $0.type == .mainLine && $0.status != .completed })
            else { return }
            self.syncTaskEstimatedMinutesForFocusEntry(taskId: task.id, minutes: resolvedMinutes)
            self.presentFocusStepEntrySurface(
                for: task,
                engageAbyss: engageAbyss,
                focusMinutes: resolvedMinutes
            )
        }
    }

    private var abyssSetupTaskOptions: [AbyssModeSetupTaskOption] {
        let list = displayedActiveTasks.isEmpty ? activeTasks : displayedActiveTasks
        return list.map { task in
            AbyssModeSetupTaskOption(
                id: task.id,
                title: {
                    let name = task.name.trimmingCharacters(in: .whitespacesAndNewlines)
                    return name.isEmpty ? "未命名任务" : name
                }(),
                lineLabel: task.type == .mainLine ? "主线" : "支线"
            )
        }
    }

    private func actionPagePresentationsLayer(scale: CGFloat, completedTaskCount: Int) -> AnyView {
        actionPageLatePresentations(
            base: actionPageMidPresentations(
                base: actionPageEarlyPresentations(scale: scale),
                scale: scale
            ),
            scale: scale,
            completedTaskCount: completedTaskCount
        )
    }

    /// 任务编辑类 sheet / 重置 alert（分段类型检查，避免整链超时）。
    private func actionPageEarlyPresentations(scale: CGFloat) -> AnyView {
        AnyView(
        actionPageLifecycle(scale: scale)
        .sheet(isPresented: $showingAddTaskAlert) {
            ActionAddTaskSheet(
                taskName: $newTaskName,
                taskType: $newTaskType,
                estimatedMinutes: $newTaskMinutes,
                minuteRange: taskMinuteRange,
                difficulty: $newTaskDifficulty,
                onCancel: { showingAddTaskAlert = false },
                onSubmit: {
                    addTask()
                    showingAddTaskAlert = false
                }
            )
            .presentationDetents([.height(440)])
        }
        .sheet(isPresented: $showingEditTimeSheet) {
            ActionEditTimeSheet(
                minutes: $editingMinutes,
                minuteRange: taskMinuteRange,
                onCancel: {
                    editingTaskID = nil
                    showingEditTimeSheet = false
                },
                onSubmit: {
                    if let taskID = editingTaskID {
                        updateTaskMinutes(taskID: taskID, minutes: editingMinutes)
                    }
                    editingTaskID = nil
                    showingEditTimeSheet = false
                }
            )
            .presentationDetents([.height(250)])
        }
        .sheet(isPresented: $showExpeditionTaskEditSheet) {
            ActionExpeditionTaskEditSheet(
                taskName: $expeditionEditTaskName,
                minutes: $expeditionEditTaskMinutes,
                taskLineKind: $expeditionEditTaskLineKind,
                territorySource: $expeditionEditTaskTerritory,
                territoryChoices: expeditionTerritoryChoicesForPickersEnsuring(expeditionEditTaskTerritory),
                minuteRange: taskMinuteRange,
                onCancel: {
                    showExpeditionTaskEditSheet = false
                    expeditionEditTaskId = nil
                },
                onSubmit: {
                    if let id = expeditionEditTaskId {
                        applyExpeditionTaskListEdits(
                            taskID: id,
                            name: expeditionEditTaskName,
                            minutes: expeditionEditTaskMinutes,
                            lineKind: expeditionEditTaskLineKind,
                            territory: expeditionEditTaskTerritory
                        )
                    }
                    showExpeditionTaskEditSheet = false
                    expeditionEditTaskId = nil
                }
            )
            .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showExpeditionCreateTaskSheet) {
            ActionExpeditionManualCreateTaskSheet(
                taskName: $newExpeditionManualTaskName,
                taskLineKind: $newExpeditionManualTaskLine,
                territory: $newExpeditionManualTaskTerritory,
                minutes: $newExpeditionManualTaskMinutes,
                territoryChoices: expeditionTerritoryChoicesForPickers(),
                minuteRange: taskMinuteRange,
                onCancel: { showExpeditionCreateTaskSheet = false },
                onSubmit: {
                    addManualExpeditionListTask(
                        name: newExpeditionManualTaskName,
                        lineKind: newExpeditionManualTaskLine,
                        territory: newExpeditionManualTaskTerritory,
                        minutes: newExpeditionManualTaskMinutes
                    )
                    showExpeditionCreateTaskSheet = false
                }
            )
            .presentationDetents([.medium, .large])
        }
        .sheet(item: $expeditionAltPick) { pick in
            ExpeditionAltTaskCenterSheet(
                pick: pick,
                onPromote: {
                    promoteTaskToMainLine(taskID: pick.taskID)
                    expeditionAltPick = nil
                },
                onEdit: {
                    guard let row = tasks.first(where: { $0.id == pick.taskID }) else {
                        expeditionAltPick = nil
                        return
                    }
                    expeditionAltPick = nil
                    expeditionEditTaskId = row.id
                    expeditionEditTaskName = row.name
                    expeditionEditTaskMinutes = row.estimatedMinutes
                    expeditionEditTaskLineKind = row.type
                    expeditionEditTaskTerritory = row.source
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        showExpeditionTaskEditSheet = true
                    }
                },
                onCancel: {
                    expeditionAltPick = nil
                }
            )
            .presentationDetents([.height(320)])
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(22)
        }
        .alert("重置段位？", isPresented: $showingResetRankAlert) {
            Button("取消", role: .cancel) {}
            Button("确认重置", role: .destructive) {
                resetRankProgress()
            }
        } message: {
            Text("将段位重置为青铜 V，并清除晋升待突破状态。")
        }
        .alert("一键清零所有核心进度？", isPresented: $showingResetAllAlert) {
            Button("取消", role: .cancel) {}
            Button("确认清零", role: .destructive) {
                resetAllCoreProgress()
            }
        } message: {
            Text("会将身价、竞技分、等级、段位恢复到最初状态。")
        }
        .onAppear {
            gameState.refreshCurrentEnergyIfNewCalendarDay()
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
                chestPulse = true
            }
        }
        )
    }

    /// 已完成任务 / 领地 / 升级与段位庆祝（第二段）。
    private func actionPageMidPresentations(base: AnyView, scale: CGFloat) -> AnyView {
        AnyView(
        base
        .sheet(isPresented: $showingCompletedTasksSheet, onDismiss: {
            if let pending = pendingCompletedTaskDetailItem {
                pendingCompletedTaskDetailItem = nil
                completedTaskDetailItem = pending
            }
        }) {
            completedTasksSheetView
                .presentationDetents([.medium, .large])
        }
        .fullScreenCover(item: $completedTaskDetailItem) { item in
            ActionCompletedTaskDetailPage(
                nav: item,
                onClose: { completedTaskDetailItem = nil },
                onContinueFocus: { taskId, globalStepIndex, segmentMinutes in
                    reopenCompletedTaskAndStartSOPSubFocus(
                        taskId: taskId,
                        navItem: item,
                        globalStepIndex: globalStepIndex,
                        segmentMinutes: segmentMinutes
                    )
                }
            )
        }
        .fullScreenCover(item: $territoryDetailContext) { context in
            ActionTerritoryDetailPage(
                scale: AP.s(UIScreen.main.bounds.width),
                context: context,
                onClose: { territoryDetailContext = nil }
            )
        }
        .fullScreenCover(item: $levelCelebrationContext, onDismiss: {
            if openLevelSystemWhenCelebrateEnds {
                openLevelSystemWhenCelebrateEnds = false
                DispatchQueue.main.async {
                    showLevelSystemPage = true
                }
            } else if pendingLevelMilestone != nil {
                flow = .levelMilestoneReward
            } else if flow != .battle && flow != .promotionChallenge && flow != .promotionCelebrate {
                flow = .main
            }
        }) { celebration in
            ActionLevelCelebratePage(
                scale: scale,
                fromLevel: celebration.fromLevel,
                toLevel: celebration.toLevel,
                xpRequiredPreviousTier: celebration.xpRequiredPreviousTier,
                xpGain: celebration.xpGain,
                xpInCurrentLevel: gameState.xp,
                lifetimeTotalXP: max(totalXP, careerXpThroughLevelProgress(level: celebration.toLevel, xpTowardNextLevel: gameState.xp)),
                xpNeededForCurrentLevel: xpRequiredForNextLevel(level: celebration.toLevel),
                shareMessage: "我在 Life OS 升到 Lv.\(celebration.toLevel) 了！",
                onBack: {
                    deferLevelRewardAfterLevelSystem = false
                    levelCelebrationContext = nil
                },
                onOpenLevelSystem: {
                    deferLevelRewardAfterLevelSystem = pendingLevelMilestone != nil
                    openLevelSystemWhenCelebrateEnds = true
                    levelCelebrationContext = nil
                }
            )
            .environmentObject(gameState)
        }
        .fullScreenCover(isPresented: $showLevelSystemPage, onDismiss: {
            if deferLevelRewardAfterLevelSystem {
                deferLevelRewardAfterLevelSystem = false
                if pendingLevelMilestone != nil {
                    flow = .levelMilestoneReward
                }
            }
        }) {
            ActionLevelSystemPage(scale: scale, onBack: { showLevelSystemPage = false })
                .environmentObject(gameState)
        }
        .fullScreenCover(isPresented: $showActionRankDetailSheet) {
            ActionRankDetailPage(
                scale: scale,
                onBack: {
                    pendingPromotionChallengeAfterRankDetailDismiss = false
                    if gameState.promotionEligibleForChallenge {
                        userDismissedAutoPromotionRankDetailWhileEligible = true
                    }
                    showActionRankDetailSheet = false
                },
                onEnterPromotionChallenge: {
                    pendingPromotionChallengeAfterRankDetailDismiss = true
                    showActionRankDetailSheet = false
                }
            )
            .environmentObject(gameState)
        }
        .fullScreenCover(item: $rankPromotionCelebrationContext, onDismiss: {
            flow = .main
        }) { promotion in
            ActionPromotionCelebratePage(
                scale: scale,
                promotedToRankIndex: promotion.toRankIndex,
                fromRankIndex: promotion.fromRankIndex,
                fromRankTitle: rankDisplay(forRankIndex: promotion.fromRankIndex).title,
                newRankTitle: rankDisplay(forRankIndex: promotion.toRankIndex).title,
                fromRankAsset: rankBadgeAsset(forRankIndex: promotion.fromRankIndex),
                toRankAsset: rankBadgeAsset(forRankIndex: promotion.toRankIndex),
                scoreBefore: promotion.scoreBefore,
                scoreGain: promotion.scoreGain,
                scoreTarget: promotion.scoreTarget,
                coinReward: promotion.coinReward,
                chestRewardCount: promotion.chestRewardCount,
                chestRewardTitle: promotion.chestRewardTitle,
                assetReward: promotion.assetReward,
                onClose: {
                    rankPromotionCelebrationContext = nil
                    flow = .main
                }
            )
            .environmentObject(gameState)
        }
        .fullScreenCover(isPresented: $showMainlineTaskPage) {
            ActionMainlineTaskPage(
                model: mainlineTaskPageModel(),
                onBack: { showMainlineTaskPage = false },
                onOpenIslandMap: { showMainlineTaskPage = false },
                onStartCurrentAction: startCurrentMainlineActionFromPage
            )
        }
        .alert("无法提交晋升", isPresented: $showPromotionSubmitFailedAlert) {
            Button("好的", role: .cancel) {}
        } message: {
            Text(promotionSubmitFailedReason)
        }
        .alert("本子步骤需专注完成", isPresented: $showSOPAssistEarlyFinishBlocked) {
            Button("好的", role: .cancel) {}
        } message: {
            Text("请先专注至本节倒计时归零，系统会自动勾选完成对应原子子步骤；无法在此处提前收尾。")
        }
        .alert("深渊正在凝视你", isPresented: $showAbyssGazeWarning) {
            Button("我已回到", role: .cancel) {}
        } message: {
            Text(
                abyssSwitchWarningMessage.isEmpty
                    ? "切屏会被计数。第 4 次切屏、单次离开超过 30 秒或关闭 App，本局将失败。"
                    : abyssSwitchWarningMessage
            )
        }
        .alert("本局专注失败", isPresented: $showFocusRoundFailureHomeAlert) {
            Button("我知道了", role: .cancel) {}
        } message: {
            Text("切屏超过 3 次、单次离开超过 30 秒或关闭 App，本局未通过。远征路径已标记 ❌，路边晶石不会收入囊中。")
        }
        )
    }

    /// 主线详情 / 专注设置 / Deep Focus / 悬浮按钮（第三段）。
    private func actionPageLatePresentations(base: AnyView, scale: CGFloat, completedTaskCount: Int) -> AnyView {
        AnyView(
        base
        .sheet(isPresented: $showMainLineTaskDetailSheet) {
            if let task = expeditionReplicaMainTask,
               let ctx = mainLineBlueprintContext(for: task)
            {
                let resolved = mainLineResolvedFocusPrefs(for: task, context: ctx)
                MainLineTaskDetailSheet(
                    scale: scale,
                    taskName: task.name.trimmingCharacters(in: .whitespacesAndNewlines),
                    context: ctx,
                    reloadContext: { mainLineBlueprintContext(for: task) ?? ctx },
                    minuteRange: taskMinuteRange,
                    initialLevelOrder: resolved.levelOrder,
                    initialStepIndex: resolved.stepIndex,
                    initialMinutes: resolved.minutes,
                    onApply: { levelOrder, stepIndex, minutes in
                        let fresh = mainLineBlueprintContext(for: task) ?? ctx
                        mainLineApplyFocusPrefs(
                            task: task,
                            context: fresh,
                            levelOrder: levelOrder,
                            stepIndex: stepIndex,
                            minutes: minutes
                        )
                    },
                    onDismiss: { showMainLineTaskDetailSheet = false }
                )
                .presentationDetents([.large])
                .presentationBackground(Color.white)
                .presentationDragIndicator(.hidden)
            } else {
                Color.clear
                    .presentationDetents([.medium])
                    .onAppear {
                        showMainLineTaskDetailSheet = false
                        guard let task = expeditionReplicaMainTask else { return }
                        expeditionEditTaskId = task.id
                        expeditionEditTaskName = task.name
                        expeditionEditTaskMinutes = task.estimatedMinutes
                        expeditionEditTaskLineKind = task.type
                        expeditionEditTaskTerritory = task.source
                        DispatchQueue.main.async {
                            showExpeditionTaskEditSheet = true
                        }
                    }
            }
        }
        .sheet(item: $dailyTargetLineSheetMode) { mode in
            DailyTargetLineSetupSheet(
                scale: scale,
                focus: mode == .minutes ? .minutes : .task,
                tasks: dailyTargetLinePickerTasks,
                minuteRange: taskMinuteRange,
                clampMinutes: { normalizedTaskMinutes($0) },
                targetMinutes: $focusDailyTargetMinutes,
                linkedTaskId: $focusDailyTargetTaskId,
                onCancel: { dailyTargetLineSheetMode = nil },
                onSave: { dailyTargetLineSheetMode = nil },
                onEditLinkedTask: {
                    dailyTargetLineSheetMode = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        openDailyTargetLinkedTaskEditor()
                    }
                }
            )
            .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $focusSessionAwaitingSetup) {
            FocusSessionSetupSheet(
                scale: scale,
                clampMinutes: { normalizedTaskMinutes($0) },
                minutes: $pendingFocusMinutesChoice,
                dailyTargetMinutes: $focusDailyTargetMinutes,
                covenantStake: $covenantStake,
                covenantPlannedStart: focusCovenantPlannedStartBinding,
                phoneLockEnabled: $focusPhoneLockEnabled,
                onCancel: { cancelFocusSetupAndReturnHome() },
                onStart: {
                    gameState.abyssModeEnabled = focusPhoneLockEnabled
                    focusSessionIsBeginnerExpedition = false
                    applyConfirmedFocusSetup(
                        minutes: pendingFocusMinutesChoice,
                        countdown: true
                    )
                }
            )
            .environmentObject(gameState)
            .presentationDetents([.medium, .large])
            .interactiveDismissDisabled(true)
        }
        .alert("是否遇到困难了？需要帮助拆解任务？", isPresented: $showFocusNeedHelpConfirm) {
            Button("取消", role: .cancel) {}
            Button("召唤专家进行版本更新") {
                let name = tasks.first(where: { $0.id == activeTaskID })?.sourceTitle
                    ?? tasks.first(where: { $0.id == activeTaskID })?.name
                    ?? "当前烦恼"
                gameState.recordVersionUpdateSignal(
                    troubleName: name,
                    trigger: "sop_need_help",
                    reason: "用户在执行页主动上报困难，v1.0 脚手架需要升级。"
                )
                abyssNotifyLeftDedicatedFocusSurface()
                if let task = activeTask {
                    presentSOPAssistPage(for: task, returnFlow: .battle)
                }
            }
        } message: {
            Text("")
        }
        .sheet(isPresented: $showFocusShareSheet) {
            FocusActivityShareBridge(activityItems: [focusShareActivityText])
        }
        .fullScreenCover(isPresented: $showFocusStepEntryCover, onDismiss: {
            handleFocusStepEntryCoverDismissed()
        }) {
            focusStepEntryCoverContent(scale: scale)
                .environmentObject(gameState)
                .presentationBackground(.clear)
        }
        .sheet(isPresented: $showAbyssModeSetupSheet) {
            AbyssModeSetupSheet(
                scale: scale,
                initialMinutes: deepFocusMinutes,
                tasks: abyssSetupTaskOptions,
                initialTaskId: firstStepFocusTask?.id ?? expeditionReplicaMainTask?.id,
                onCancel: { showAbyssModeSetupSheet = false },
                onConfirm: { minutes, taskId in
                    confirmAbyssModeSetup(minutes: minutes, taskId: taskId)
                }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showFirstStepTaskPickerSheet, onDismiss: {
            pendingFirstStepTaskApply = nil
        }) {
            FirstStepTaskPickerSheet(
                scale: scale,
                tasks: firstStepTaskPickerOptions,
                initialTaskId: firstStepFocusTask?.id ?? expeditionReplicaMainTask?.id,
                onCancel: { showFirstStepTaskPickerSheet = false },
                onSelect: { taskId in
                    selectFirstStepTask(taskId: taskId)
                }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showFirstStepDurationPickerSheet, onDismiss: {
            pendingFirstStepDurationApply = nil
        }) {
            FirstStepDurationPickerSheet(
                scale: scale,
                initialMinutes: deepFocusMinutes,
                minuteRange: taskMinuteRange,
                onCancel: { showFirstStepDurationPickerSheet = false },
                onConfirm: { minutes in
                    applyFirstStepFocusMinutes(minutes)
                    showFirstStepDurationPickerSheet = false
                }
            )
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
        .fullScreenCover(item: $deepFocusFlowLaunch) { launch in
            deepFocusFlowCoverContent(launch)
        }
        .fullScreenCover(isPresented: $showSOPAssistCover, onDismiss: {
            handleSOPAssistCoverDismissed()
        }) {
            sopAssistPage(scale: scale)
                .environmentObject(gameState)
        }
        .overlay(alignment: .bottomLeading) {
            completedTasksFloatingButtonOverlay(scale: scale, completedTaskCount: completedTaskCount)
        }
        )
    }

    @ViewBuilder
    private func completedTasksFloatingButtonOverlay(scale: CGFloat, completedTaskCount: Int) -> some View {
        if flow == .main, !showFocusStepEntryCover, !showSOPAssistCover {
            Button {
                showingCompletedTasksSheet = true
            } label: {
                HStack(spacing: 6 * scale) {
                    Image(ActionExpeditionHomeAssets.completionMark)
                        .resizable()
                        .interpolation(.high)
                        .scaledToFit()
                        .frame(width: 22 * scale, height: 22 * scale)
                    Text("\(completedTaskCount)")
                        .gameFont(.chip, scale: scale)
                }
                .padding(.horizontal, 12 * scale)
                .padding(.vertical, 9 * scale)
                .background(Color.white.opacity(0.92), in: Capsule())
            }
            .buttonStyle(.plain)
            .padding(.leading, 6 * scale)
            .padding(.bottom, 54 * scale)
            .offset(
                x: completedButtonAccumulatedOffset.width + completedButtonDragOffset.width,
                y: completedButtonAccumulatedOffset.height + completedButtonDragOffset.height
            )
            .simultaneousGesture(
                DragGesture(minimumDistance: 4)
                    .updating($completedButtonDragOffset) { value, state, _ in
                        state = value.translation
                    }
                    .onEnded { value in
                        completedButtonAccumulatedOffset.width += value.translation.width
                        completedButtonAccumulatedOffset.height += value.translation.height
                    }
            )
        }
    }


    /// 从认知烦恼列表同步来的「拆解主线」步骤筛选入口。
    private func cognitionMainlineToolbar(scale: CGFloat) -> some View {
        let count = cognitionMainlineActiveTasks.count
        let selectedSource = selectedCognitionSourceTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let sourceHint = selectedSource.isEmpty ? "" : " · 已筛选：\(selectedSource)"
        return Button {
            guard count > 0 else { return }
            cognitionMainlineFocus.toggle()
            if !cognitionMainlineFocus { selectedCognitionSourceTitle = nil }
        } label: {
            HStack(spacing: 10 * scale) {
                Image(systemName: "scope")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(AP.blue)
                VStack(alignment: .leading, spacing: 2 * scale) {
                    Text("认知拆解 · 主线")
                        .gameFont(.rowTitle, scale: scale)
                        .foregroundStyle(AP.textMain)
                    Text(
                        count > 0
                            ? "共 \(count) 步待办 · \(cognitionMainlineFocus ? "当前仅显示认知拆解主线" : "点右侧筛选同批次拆解步骤")\(sourceHint)"
                            : "暂无认知拆解主线：在认知页点击「生成解决方案」，并在对话里回复「同意」加入行动"
                    )
                        .gameFont(.caption, scale: scale)
                        .foregroundStyle(AP.textMain.opacity(0.62))
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                if count > 0 {
                    Text(cognitionMainlineFocus ? "显示全部" : "只看主线")
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10 * scale)
                        .padding(.vertical, 6 * scale)
                        .background(cognitionMainlineFocus ? AP.green : AP.blue, in: Capsule())
                }
            }
            .padding(.horizontal, 14 * scale)
            .padding(.vertical, 12 * scale)
            .background(
                RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                    .fill(Color.white.opacity(0.96))
                    .shadow(color: .black.opacity(0.06), radius: 5 * scale, y: 2 * scale)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                    .strokeBorder(AP.blue.opacity(count > 0 ? 0.35 : 0.15), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(count == 0)
        .opacity(count == 0 ? 0.7 : 1)
    }

    @ViewBuilder
    private func cognitionSourceFilterBar(scale: CGFloat) -> some View {
        let titles = cognitionSourceTitles
        if cognitionMainlineFocus, !titles.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8 * scale) {
                    Button {
                        selectedCognitionSourceTitle = nil
                    } label: {
                        Text(selectedCognitionSourceTitle == nil ? "全部烦恼" : "显示全部")
                            .gameFont(.chip, scale: scale)
                            .foregroundStyle(selectedCognitionSourceTitle == nil ? .white : AP.blue)
                            .padding(.horizontal, 12 * scale)
                            .padding(.vertical, 7 * scale)
                            .background((selectedCognitionSourceTitle == nil ? AP.blue : Color.white), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    ForEach(titles, id: \.self) { title in
                        let selected = selectedCognitionSourceTitle == title
                        Button {
                            selectedCognitionSourceTitle = selected ? nil : title
                        } label: {
                            Text("\(title)烦恼")
                                .gameFont(.chip, scale: scale)
                                .foregroundStyle(selected ? .white : AP.textMain)
                                .padding(.horizontal, 12 * scale)
                                .padding(.vertical, 7 * scale)
                                .background((selected ? AP.green : Color.white.opacity(0.96)), in: Capsule())
                                .overlay(Capsule().strokeBorder((selected ? AP.green : AP.blue.opacity(0.24)), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 2 * scale)
            }
        }
    }

    /// 远征「查看全部」顶部分类：全部 / 主支线 / 用户蓝图领地。
    private func expeditionListCategoryFiltersRow(scale: CGFloat) -> some View {
        let territories = expeditionTerritoryChoicesForPickers()
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8 * scale) {
                expeditionListCategoryChip(scale: scale, title: "全部", selected: expeditionListCategoryFilter == .all) {
                    expeditionListCategoryFilter = .all
                    pruneInvalidExpeditionListSelection()
                }
                expeditionListCategoryChip(scale: scale, title: "主线", selected: expeditionListCategoryFilter == .mainLineOnly) {
                    expeditionListCategoryFilter = .mainLineOnly
                    pruneInvalidExpeditionListSelection()
                }
                expeditionListCategoryChip(scale: scale, title: "支线", selected: expeditionListCategoryFilter == .sideLineOnly) {
                    expeditionListCategoryFilter = .sideLineOnly
                    pruneInvalidExpeditionListSelection()
                }
                ForEach(territories, id: \.0.rawValue) { pair in
                    expeditionListCategoryChip(scale: scale, title: pair.1, selected: expeditionListCategoryFilter == .territory(pair.0)) {
                        expeditionListCategoryFilter = .territory(pair.0)
                        pruneInvalidExpeditionListSelection()
                    }
                }
            }
            .padding(.vertical, 6 * scale)
        }
    }

    private func expeditionListCategoryChip(scale: CGFloat, title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(selected ? .white : AP.textMain)
                .padding(.horizontal, 12 * scale)
                .padding(.vertical, 7 * scale)
                .background((selected ? AP.green : InsightPanelChrome.mainFill), in: Capsule())
                .overlay(Capsule().strokeBorder((selected ? AP.green : AP.blue.opacity(0.24)), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private var expeditionListPageChosenTask: ActionTaskItem? {
        guard let id = selectedExpeditionListTaskID else { return nil }
        return tasks.first(where: { $0.id == id })
    }

    /// 「查看全部远征任务」列表顶栏：与行动主页一致避让刘海 / 灵动岛（勿再叠外层 `padding.top`）。
    private func expeditionTaskListTopInset(scale: CGFloat) -> CGFloat {
        AppSafeAreaInset.keyWindowTop() + 10 * scale
    }

    /// 设计稿风：段位条 + 「今日远征」说明 + `TaskCardView` 列表 + `今日成果`。
    private func expeditionFullTaskListSection(scale: CGFloat) -> some View {
        let goalHint = expeditionReplicaMainTask?.mainLineGoalTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let aiSubtitle: String = {
            if !goalHint.isEmpty { return "(AI根据你的主线「\(goalHint)」推荐)" }
            let fallback = expeditionReplicaMainTask?.name.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !fallback.isEmpty { return "(AI根据你的主线「\(fallback)」推荐)" }
            return "(AI 根据你当前任务池推荐)"
        }()

        let rows = expeditionFilteredListTasks()
        let chosen = expeditionListPageChosenTask

        let headerInsets = EdgeInsets(top: 0, leading: 12 * scale, bottom: 0, trailing: 12 * scale)
        let standardRowInsets = EdgeInsets(top: 4 * scale, leading: 12 * scale, bottom: 4 * scale, trailing: 12 * scale)

        return ZStack {
            List {
            Section {
                HStack {
                    Button {
                        showExpeditionTaskListPage = false
                    } label: {
                        Image(systemName: "chevron.left")
                            .gameFont(.section, scale: scale)
                            .foregroundStyle(AP.textMain)
                            .frame(width: 40 * scale, height: 40 * scale)
                            .background(Circle().fill(InsightPanelChrome.mainFill))
                    }
                    .buttonStyle(.plain)
                    Spacer(minLength: 0)
                    Button {
                        newExpeditionManualTaskName = ""
                        newExpeditionManualTaskLine = .sideLine
                        newExpeditionManualTaskTerritory = expeditionTerritoryChoicesForPickers().first?.0 ?? .expedition
                        newExpeditionManualTaskMinutes = actionDefaultFocusMinutes
                        showExpeditionCreateTaskSheet = true
                    } label: {
                        Text("➕")
                            .gameFont(.statValue, scale: scale)
                            .foregroundStyle(AP.textMain)
                            .frame(width: 40 * scale, height: 40 * scale)
                            .background(Circle().fill(InsightPanelChrome.mainFill))
                    }
                    .buttonStyle(.plain)
                }
                .listRowInsets(headerInsets)
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            }

            Section {
                HStack {
                    Spacer(minLength: 0)
                    Button {
                        pendingPromotionChallengeAfterRankDetailDismiss = false
                        showActionRankDetailSheet = true
                    } label: {
                        HStack(alignment: .center, spacing: 10 * scale) {
                            Image(rankBadgeAsset(forRankIndex: gameState.rankIndex))
                                .renderingMode(.original)
                                .resizable()
                                .scaledToFit()
                                .frame(height: 34 * scale)
                            Text(rankInfo.title)
                                .gameFont(.statValue, scale: scale)
                                .foregroundStyle(Color(red: 0.08, green: 0.14, blue: 0.34))
                        }
                        .padding(.horizontal, 18 * scale)
                        .padding(.vertical, 8 * scale)
                        .background(
                            Capsule(style: .continuous)
                                .fill(AP.blue.opacity(0.44))
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("打开段位详情")
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 2 * scale)
                .listRowInsets(headerInsets)
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            }

            Section {
                ActionExpeditionHeader(scale: scale, subtitle: aiSubtitle, compact: true)
                    .listRowInsets(EdgeInsets(top: 0, leading: 12 * scale, bottom: 0, trailing: 12 * scale))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            }

            Section {
                expeditionListCategoryFiltersRow(scale: scale)
                    .listRowInsets(EdgeInsets(top: 0, leading: 4 * scale, bottom: 0, trailing: 4 * scale))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            }

            Section {
                if rows.isEmpty {
                    Text("暂无可展示的远征任务")
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(AP.textMain.opacity(0.55))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 20 * scale)
                        .listRowInsets(standardRowInsets)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                } else {
                    ForEach(Array(rows.enumerated()), id: \.element.id) { idx, task in
                        TaskCardView(
                            task: expeditionPresentation(for: task, index: idx),
                            layoutScale: scale,
                            showsStartBattleButton: false,
                            isSelected: selectedExpeditionListTaskID == task.id,
                            onTapCard: {
                                selectedExpeditionListTaskID = task.id
                            },
                            onLongPressCard: {
                                let name = task.name.trimmingCharacters(in: .whitespacesAndNewlines)
                                expeditionAltPick = ExpeditionAltTaskPick(
                                    taskID: task.id,
                                    title: name.isEmpty ? "任务" : name,
                                    canPromote: task.type == .sideLine && task.status != .completed
                                )
                            },
                            onStartBattle: {},
                            useCompactListLayout: true
                        )
                        .listRowInsets(standardRowInsets)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                deleteTask(task.id)
                            } label: {
                                Label("删除", systemImage: "trash.fill")
                            }
                        }
                        .swipeActions(edge: .leading, allowsFullSwipe: false) {
                            Button {
                                expeditionEditTaskId = task.id
                                expeditionEditTaskName = task.name
                                expeditionEditTaskMinutes = task.estimatedMinutes
                                expeditionEditTaskLineKind = task.type
                                expeditionEditTaskTerritory = task.source
                                showExpeditionTaskEditSheet = true
                            } label: {
                                Label("编辑", systemImage: "square.and.pencil")
                            }
                            .tint(.blue)
                        }
                    }
                }
            }

            Section {
                let battleTitle: String = {
                    switch chosen?.status {
                    case .inProgress: return "继续作战"
                    case .completed: return "已完成"
                    default: return "开始作战"
                    }
                }()
                Button {
                    guard let id = selectedExpeditionListTaskID else { return }
                    guard let st = expeditionListPageChosenTask?.status, st != .completed else { return }
                    startTask(id)
                } label: {
                    HStack(spacing: 8 * scale) {
                        Image(systemName: chosen?.status == .inProgress ? "play.circle.fill" : "play.fill")
                            .gameFont(.rowTitle, scale: scale)
                        Text(battleTitle)
                            .gameFont(.section, scale: scale)
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14 * scale)
                    .background(
                        Capsule(style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [AppTheme.actionBlue, AppTheme.actionBlue.opacity(0.88)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    )
                    .shadow(color: AppTheme.actionBlue.opacity(0.35), radius: 10 * scale, y: 3 * scale)
                }
                .buttonStyle(.plain)
                .disabled(chosen == nil || chosen?.status == .completed)
                .opacity((chosen == nil || chosen?.status == .completed) ? 0.45 : 1)
                .padding(.vertical, 6 * scale)
                .listRowInsets(standardRowInsets)
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            }

            /// 全屏布局后 List 须自行垫高，避免最后一项被悬浮 Tab 挡住。
            Section {
                Color.clear
                    .frame(height: max(GamePageLayout.actionTabFloatingBottomInset(), 72 * scale))
                    .listRowInsets(EdgeInsets())
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            }

        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Color.clear)
        // 勿设 `maxHeight: .infinity`：`List` 会撑满剩余高度并在空白区露出 UITableView 系统黑底。
        .frame(maxWidth: .infinity)
        .ignoresSafeArea(edges: .top)
        .contentMargins(.top, expeditionTaskListTopInset(scale: scale), for: .scrollContent)
        .environment(\.defaultMinListRowHeight, 8)
        .listSectionSpacing(8 * scale)
        .onAppear { pruneInvalidExpeditionListSelection() }
        .onChange(of: expeditionListCategoryFilter) { _, _ in
            pruneInvalidExpeditionListSelection()
        }
        }
    }

    /// 将行动任务映射为 `TaskCardView` 所需结构（与默认远征示例卡一致的三段式信息）。
    private func expeditionPresentation(for item: ActionTaskItem, index: Int) -> ExpeditionTask {
        let lineType: TaskLineType = item.type == .mainLine ? .mainLine : .sideLine
        let expeditionArtCycle = [ActionPic.taskFinanceMain, ActionPic.taskSkill, ActionPic.expeditionTaskStripArt]
        let artName = expeditionArtCycle[index % expeditionArtCycle.count]
        let ill: TaskIllustration = .asset(artName)
        let growthLabels = ["+2% 成长", "+1.5% 成长", "+1% 成长"]
        let growth = growthLabels[index % growthLabels.count]
        let cost = min(30, max(5, item.difficulty * 5 + max(1, item.estimatedMinutes) / 3))

        let title: String
        let subtitle: String
        if item.type == .mainLine {
            let goal = item.mainLineGoalTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !goal.isEmpty {
                title = goal
                subtitle = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
            } else {
                title = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
                let st = item.sourceTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                subtitle = st.isEmpty ? item.source.rawValue : "\(st) · \(item.source.rawValue)"
            }
        } else {
            title = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
            let st = item.sourceTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            subtitle = st.isEmpty ? "远征备选" : st
        }

        return ExpeditionTask(
            id: item.id,
            type: lineType,
            title: title,
            subtitle: subtitle,
            durationMinutes: "\(max(1, item.estimatedMinutes))min",
            cost: cost,
            growthLabel: growth,
            illustration: ill
        )
    }

    /// 行动远征主页调试条（与「今日达标线」同列，避免嵌套 `ScrollView`+`List` 时拆散）。
    @ViewBuilder
    private func expeditionMainPageDebugAttachments(scale: CGFloat) -> some View {
        VStack(spacing: 0) {
        cognitionMainlineToolbar(scale: scale)
            .padding(.horizontal, 12 * scale)
            .padding(.top, 14 * scale)
        cognitionSourceFilterBar(scale: scale)
            .padding(.horizontal, 12 * scale)
            .padding(.top, 8 * scale)

        HStack(spacing: 10 * scale) {
            Spacer()
            Button {
                showingResetAllAlert = true
            } label: {
                HStack(spacing: 6 * scale) {
                    Image(systemName: "trash.circle.fill")
                    Text("一键清零")
                }
                .gameFont(.bodyBold, scale: scale)
                .foregroundStyle(.white)
                .padding(.horizontal, 12 * scale)
                .padding(.vertical, 7 * scale)
                .background(Color.black.opacity(0.78), in: Capsule())
            }
            .buttonStyle(.plain)
            Button {
                showingResetRankAlert = true
            } label: {
                HStack(spacing: 6 * scale) {
                    Image(systemName: "arrow.uturn.backward.circle.fill")
                    Text("重置段位")
                }
                .gameFont(.bodyBold, scale: scale)
                .foregroundStyle(.white)
                .padding(.horizontal, 12 * scale)
                .padding(.vertical, 7 * scale)
                .background(Color.red.opacity(0.9), in: Capsule())
            }
            .buttonStyle(.plain)
            Button {
                oneTapPromoteMajorRankForPreview()
            } label: {
                HStack(spacing: 6 * scale) {
                    Image(systemName: "sparkles")
                    Text("一键晋升大段位")
                }
                .gameFont(.bodyBold, scale: scale)
                .foregroundStyle(.white)
                .padding(.horizontal, 12 * scale)
                .padding(.vertical, 7 * scale)
                .background(Color.orange, in: Capsule())
            }
            .buttonStyle(.plain)
            Button {
                oneTapPromoteSubTierForPreview()
            } label: {
                HStack(spacing: 6 * scale) {
                    Image(systemName: "chevron.up.circle.fill")
                    Text("测试晋升下一段位")
                }
                .gameFont(.bodyBold, scale: scale)
                .foregroundStyle(.white)
                .padding(.horizontal, 12 * scale)
                .padding(.vertical, 7 * scale)
                .background(Color(red: 0.39, green: 0.40, blue: 0.93), in: Capsule())
            }
            .buttonStyle(.plain)
            Button {
                oneTapLevelUpForPreview()
            } label: {
                HStack(spacing: 6 * scale) {
                    Image(systemName: "arrow.up.circle.fill")
                    Text("一键升级1级")
                }
                .gameFont(.bodyBold, scale: scale)
                .foregroundStyle(.white)
                .padding(.horizontal, 12 * scale)
                .padding(.vertical, 7 * scale)
                .background(Color(red: 0.20, green: 0.72, blue: 0.36), in: Capsule())
            }
            .buttonStyle(.plain)
            Button {
                oneTapJumpToLevelForPreview(50)
            } label: {
                HStack(spacing: 6 * scale) {
                    Image(systemName: "bolt.circle.fill")
                    Text("一键 Lv.50")
                }
                .gameFont(.bodyBold, scale: scale)
                .foregroundStyle(.white)
                .padding(.horizontal, 12 * scale)
                .padding(.vertical, 7 * scale)
                .background(Color(red: 0.12, green: 0.55, blue: 0.82), in: Capsule())
            }
            .buttonStyle(.plain)
            Button {
                oneTapJumpToLevelForPreview(100)
            } label: {
                HStack(spacing: 6 * scale) {
                    Image(systemName: "bolt.fill")
                    Text("一键 Lv.100")
                }
                .gameFont(.bodyBold, scale: scale)
                .foregroundStyle(.white)
                .padding(.horizontal, 12 * scale)
                .padding(.vertical, 7 * scale)
                .background(Color(red: 0.45, green: 0.22, blue: 0.78), in: Capsule())
            }
            .buttonStyle(.plain)
            Button {
                newTaskName = ""
                newTaskType = .sideLine
                newTaskMinutes = 10
                showingAddTaskAlert = true
            } label: {
                HStack(spacing: 6 * scale) {
                    Image(systemName: "plus.circle.fill")
                    Text("添加")
                }
                .gameFont(.bodyBold, scale: scale)
                .foregroundStyle(.white)
                .padding(.horizontal, 12 * scale)
                .padding(.vertical, 7 * scale)
                .background(AP.blue, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12 * scale)
        .padding(.top, 8 * scale)

        VStack(alignment: .leading, spacing: 10 * scale) {
            Text("晋升条件检验（调试）")
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(AP.textMain)
            Text("活跃日门槛：银7·金30·铂90·钻180·星270·王365（由段位表驱动）")
                .gameFont(.hint, scale: scale)
                .foregroundStyle(AP.textMain.opacity(0.72))
                .fixedSize(horizontal: false, vertical: true)
            Button {
                fillMaxCompetitiveScoreAndMilestoneCertificatesForTest()
            } label: {
                Text("加满竞技分 + 里程碑凭证（测）")
                    .gameFont(.rowTitle, scale: scale)
                    .foregroundStyle(Color.white)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12 * scale)
                    .background(
                        RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                            .fill(Color(red: 0.12, green: 0.45, blue: 0.78))
                    )
            }
            .buttonStyle(.plain)
            Button {
                gameState.debugSetFocusDaysForPromotionCheck(366)
            } label: {
                Text("活跃专注日设为 366（测·验王者 365 天门槛）")
                    .gameFont(.rowTitle, scale: scale)
                    .foregroundStyle(Color.white)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12 * scale)
                    .background(
                        RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                            .fill(Color(red: 0.55, green: 0.28, blue: 0.62))
                    )
            }
            .buttonStyle(.plain)
            Button {
                guard let dayStart = Calendar.current.dateInterval(of: .day, for: Date())?.start else { return }
                let stamp = dayStart.timeIntervalSince1970
                calendarFocusDayAnchor = stamp
                calendarFocusSecondsToday = max(calendarFocusSecondsToday, 60 * 60)
            } label: {
                Text("今日专注满 60 分钟（测）")
                    .gameFont(.rowTitle, scale: scale)
                    .foregroundStyle(Color.white)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12 * scale)
                    .background(
                        RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                            .fill(Color(red: 0.18, green: 0.62, blue: 0.39))
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(14 * scale)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                .fill(Color.white.opacity(0.96))
                .shadow(color: .black.opacity(0.08), radius: 6 * scale, y: 2 * scale)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                .strokeBorder(Color.black.opacity(0.06), lineWidth: 1)
        )
        .padding(.horizontal, 12 * scale)
        .padding(.top, 10 * scale)
        }
    }

    @ViewBuilder
    private func mainPage(scale: CGFloat) -> some View {
        /// 不用全屏 `GeometryReader` 包 ScrollView：它会占满命中区域，导致主页按钮偶发无法点击。
        let screenW = UIScreen.main.bounds.width
        let screenH = UIScreen.main.bounds.height
        let tabBarInset = showExpeditionTaskListPage
            ? GamePageLayout.actionTabFloatingBottomInset()
            : GamePageLayout.actionExpeditionHomeBottomInset()
        let taskRows = tasks
        let home = expeditionHomeSnapshot(taskRows: taskRows)
        let routeModel = expeditionRouteHomeModel(taskRows: taskRows, home: home)
        let stableRouteProgressStep = expeditionCompletedRoundCount(taskRows: taskRows)
        let displayRouteProgressStep = max(stableRouteProgressStep, expeditionRouteProgressStep)

        ZStack(alignment: .top) {
            Group {
                if showExpeditionTaskListPage {
                    VStack(spacing: 0) {
                        expeditionFullTaskListSection(scale: scale)
                        if showActionDebugTools {
                            expeditionMainPageDebugAttachments(scale: scale)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .top)
                    .background(Color.clear)
                } else {
                    VStack(spacing: 0) {
                        expeditionHomeReplicaMount(
                            screenWidth: screenW,
                            screenHeight: screenH,
                            tabBarInset: tabBarInset,
                            routeModel: routeModel,
                            stableRouteProgressStep: displayRouteProgressStep
                        )
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                        .ignoresSafeArea(edges: .bottom)
                        if showActionDebugTools {
                            expeditionMainPageDebugAttachments(scale: scale)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    .background(Color.clear)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .onAppear {
                if home.mainTask == nil {
                    ensureDisplayableMainLineTask()
                }
                if flow == .main {
                    restoreActionMainPageChrome()
                }
            }

            if showLevelUpToast {
                Text(levelUpToastText)
                    .gameFont(.captionHeavy, scale: scale)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12 * scale)
                    .padding(.vertical, 7 * scale)
                    .background(Color.black.opacity(0.72), in: Capsule())
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .padding(.top, AppSafeAreaInset.keyWindowTop() + 52 * scale)
                    .allowsHitTesting(false)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func expeditionHomeReplicaMount(
        screenWidth: CGFloat,
        screenHeight: CGFloat,
        tabBarInset: CGFloat,
        routeModel: ActionExpeditionHomeReplica.Model,
        stableRouteProgressStep: Int
    ) -> AnyView {
        AnyView(
            ActionExpeditionHomeReplica(
                screenWidth: screenWidth,
                screenHeight: screenHeight,
                safeAreaTop: 54,
                tabBarClearance: tabBarInset,
                model: routeModel,
                routeAdvanceToken: 0,
                routeAdvanceStartRounds: nil,
                routeProgressStep: stableRouteProgressStep,
                failedRouteNodeIndices: expeditionFailedRouteNodeIndices,
                onRouteAdvanceAnimationHandled: {
                    // Route advance bridge is intentionally disabled on the home mount.
                },
                onFirstStepDialogOverlayActiveChanged: { active in
                    NotificationCenter.default.post(name: .gameContainerHideCompanionOrb, object: active)
                },
                onSelectFirstStepTask: { apply in
                    loadTasksIfNeeded()
                    pendingFirstStepTaskApply = apply
                    showFirstStepTaskPickerSheet = true
                },
                onSelectFirstStepDuration: { currentMinutes, apply in
                    deepFocusMinutes = max(1, currentMinutes)
                    pendingFirstStepDurationApply = apply
                    showFirstStepDurationPickerSheet = true
                },
                onStartFocus: { engageAbyss, focusMinutes in
                    startFirstStepFocusFromDialog(engageAbyss: engageAbyss, focusMinutes: focusMinutes)
                },
                onOpenRankDetail: {
                    showLevelSystemPage = false
                    pendingPromotionChallengeAfterRankDetailDismiss = false
                    showActionRankDetailSheet = true
                },
                onLevelUpForDebug: {
                    oneTapLevelUpForPreview()
                },
                onPromoteMajorRankForDebug: {
                    oneTapPromoteMajorRankForPreview()
                },
                onOpenActionCard: {
                    showLevelSystemPage = false
                    pendingPromotionChallengeAfterRankDetailDismiss = false
                    showActionRankDetailSheet = false
                    if flow != .main { flow = .main }
                    showExpeditionTaskListPage = false
                    loadTasksIfNeeded()
                    ensureDisplayableMainLineTask()
                    showMainlineTaskPage = true
                },
                onOpenAbyssMode: {
                    showLevelSystemPage = false
                    pendingPromotionChallengeAfterRankDetailDismiss = false
                    showActionRankDetailSheet = false
                    showAbyssModeSetupSheet = true
                },
                onOpenDailyReview: {
                    onOpenDailyReview?()
                },
                onEditMainGoal: {
                    openExpeditionMainLineFromHomeTap()
                },
                onOpenGrowth: {
                    showLevelSystemPage = true
                },
                onOpenWorld: {
                    if onOpenWorldOverview != nil {
                        onOpenWorldOverview?()
                    } else {
                        NotificationCenter.default.post(name: .actionRequestOpenMyWorldOverview, object: nil)
                    }
                }
            )
            .id(
                "expedition-home-growth-\(focusGrowthStatsRevision)-\(routeModel.totalRounds)-\(routeModel.consecutiveRounds)-\(routeModel.growthValue)"
            )
        )
    }

    /// 解析沙滩步进页任务上下文：优先用 `startTask` 写入的快照，避免首帧 `activeTask` 为空。
    private func resolveFocusEntryTaskContext() -> (task: ActionTaskItem, taskId: String)? {
        if let snap = focusEntryTask {
            return (snap, snap.id)
        }
        if let id = activeTaskID, let task = tasks.first(where: { $0.id == id }) {
            return (task, id)
        }
        if let task = expeditionReplicaMainTask {
            return (task, task.id)
        }
        return nil
    }

    /// 沙滩步进专注 cover：清单完成后在同一 presentation 内切到结算页。
    @ViewBuilder
    private func focusStepEntryCoverContent(scale: CGFloat) -> some View {
        ZStack {
            focusStepEntryPage(scale: scale)
            FocusStepCoverScenePhaseBridge { phase in
                reconcileAbyssFocusForScenePhase(phase)
            }
            if showAbyssDepthInterruptOverlay {
                abyssDepthInterruptLayer(
                    scale: scale,
                    isAbyssContract: focusAbyssEngagedForSession || gameState.abyssModeEnabled,
                    onRestart: restartAbyssFocusAfterInterrupt,
                    onReturnHome: abandonAbyssFocusAfterInterrupt
                )
            }
        }
            .fullScreenCover(isPresented: $showVictorySettlementInFocusCover, onDismiss: {
                handleFocusCoverVictorySettlementDismissed()
            }) {
                victorySettlementPage(scale: scale, hostedInFocusCover: true)
                    .environmentObject(gameState)
                    .presentationBackground(.clear)
            }
            .onChange(of: showVictorySettlementInFocusCover) { _, showing in
                if showing {
                    print("[ActionPageLayout] focus cover presenting nested victory settlement")
                }
            }
            .onAppear {
                applyAbyssDepthInterruptedStateIfNeeded()
                if !showAbyssDepthInterruptOverlay {
                    presentAbyssSwitchWarningIfNeeded(outcome: FocusEngine.lastLeaveOutcome)
                }
            }
            .onChange(of: scenePhase) { _, phase in
                guard abyssSceneLifecycleOwnedByFocusStepCover else { return }
                reconcileAbyssFocusForScenePhase(phase)
            }
            .alert("深渊正在凝视你", isPresented: $showAbyssGazeWarning) {
                Button("我已回到", role: .cancel) {}
            } message: {
                Text(
                    abyssSwitchWarningMessage.isEmpty
                        ? "切屏会被计数。第 4 次切屏、单次离开超过 30 秒或关闭 App，本局将失败。"
                        : abyssSwitchWarningMessage
                )
            }
    }

    private func handleFocusCoverVictorySettlementDismissed() {
        guard flow == .victory else { return }
        dismissHostedVictorySettlementCover()
    }

    private func dismissHostedVictorySettlementCover() {
        dismissVictoryPage()
        showVictorySettlementInFocusCover = false
        showFocusStepEntryCover = false
        focusEntryTask = nil
        activeTaskID = nil
        focusStepUIRefreshToken += 1
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            flushPendingBeginnerExpeditionRewardCelebrationIfNeeded()
            flushPendingExpeditionRouteAdvanceIfNeeded()
        }
    }

    /// 胜利结算页；可挂在行动容器内，也可挂在沙滩步进 fullScreenCover 内。
    @ViewBuilder
    private func victorySettlementPage(scale: CGFloat, hostedInFocusCover: Bool = false) -> some View {
        ActionVictoryPage(
            scale: scale,
            focusElapsedSeconds: victoryFocusElapsedSeconds,
            comboMultiplier: victoryComboMultiplier,
            sessionXpBurst: victorySessionXpBurst,
            completionSummary: victoryTaskPopupSummary,
            lootCardLabels: victoryLootCardLabels,
            allChecklistStepsComplete: victoryAllChecklistStepsComplete,
            pickedCardIndex: $pickedCardIndex,
            onPick: { pickRewardCard($0) },
            onFlipNow: {
                guard pickedCardIndex == nil else { return }
                pickRewardCard(Int.random(in: 0...2))
            },
            onDefer: {
                if hostedInFocusCover {
                    dismissHostedVictorySettlementCover()
                } else {
                    dismissVictoryPage()
                }
            },
            onClose: {
                if hostedInFocusCover {
                    dismissHostedVictorySettlementCover()
                } else {
                    dismissVictoryPage()
                }
            }
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
    }

    /// 沙滩步进专注页（步骤卡片 + 土坑）。
    @ViewBuilder
    private func focusStepEntryPage(scale: CGFloat) -> some View {
        if let resolved = resolveFocusEntryTaskContext() {
            let task = resolved.task
            let taskId = resolved.taskId
            let _ = focusStepStatusesRevision
            let planMinutes = focusStepEntryPlanMinutes()
            let wallClock = focusStepTimerWallClockDates(
                forAbyss: focusAbyssEngagedForSession,
                planMinutes: planMinutes
            )
            ActionFocusStepPage(
                scale: scale,
                context: focusStepDisplayContext(taskId: taskId, task: task),
                mapContext: focusStepMapDisplayContext(taskId: taskId, task: task),
                creditedStepIndices: loadFocusStepCreditedIndices(taskId: taskId),
                taskEstimatedMinutes: planMinutes,
                plannedSessionStartDate: wallClock.start,
                plannedSessionEndDate: wallClock.end,
                abyssSessionActive: focusAbyssEngagedForSession,
                onFocusScenePhaseChange: { phase in
                    reconcileAbyssFocusForScenePhase(phase)
                },
                onCompleteStep: { stepIndex, sessionElapsedSeconds in
                    completeFocusEntryStep(
                        taskId: taskId,
                        stepIndex: stepIndex,
                        sessionElapsedSeconds: sessionElapsedSeconds
                    )
                },
                onNeedHelp: { stepIndex in
                    openFocusDifficultyChat(taskId: taskId, stepIndex: stepIndex, task: task)
                },
                onEnterSettlement: { sessionElapsedSeconds in
                    enterFocusStepSettlementManually(taskId: taskId, sessionElapsedSeconds: sessionElapsedSeconds, fallbackTask: task)
                }
            )
            .id("\(taskId)-\(focusStepUIRefreshToken)-\(planMinutes)")
            .environmentObject(gameState)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onAppear {
                reconcileFocusStepCoinCredits(taskId: taskId)
                syncFocusStepCompletionState(taskId: taskId, task: task)
                reassertActionOverlayChromeAfterPresentation()
            }
        } else {
            ZStack {
                Color(red: 0.45, green: 0.78, blue: 0.98)
                ProgressView("正在进入专注…")
                    .tint(.white)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .task {
                if focusEntryTask == nil, let task = expeditionReplicaMainTask {
                    focusEntryTask = task
                    activeTaskID = task.id
                }
            }
        }
    }

    /// SOP「查看步骤」全屏页（与切 Tab 后再进同一套 `fullScreenCover` 呈现，不嵌在 Tab 容器里叠底图）。
    @ViewBuilder
    private func sopAssistPage(scale: CGFloat) -> some View {
        ActionSOPAssistPage(
            scale: scale,
            rankTitle: rankInfo.title,
            taskTitle: (activeTask?.name ?? "").trimmingCharacters(in: .whitespacesAndNewlines),
            taskId: activeTask?.id ?? "",
            taskEstimatedMinutes: activeTask?.estimatedMinutes ?? 0,
            minuteRange: taskMinuteRange,
            normalizeMinutes: { normalizedTaskMinutes($0) },
            onCommitEstimatedMinutes: { mins in
                if let id = activeTaskID {
                    updateTaskMinutes(taskID: id, minutes: mins)
                }
            },
            onBack: {
                dismissSOPAssistCover(returningTo: sopHelpReturnFlow)
            },
            onBeginFocusSegment: { mins in
                beginFocusStepEntryFromSOPAssist(minutes: mins)
            }
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .id("sop-\(activeTaskID ?? "")")
    }

    /// 用户手势关闭 SOP 全屏页时，同步清理 flow / chrome。
    private func handleSOPAssistCoverDismissed() {
        guard flow != .covenant else { return }
        dismissSOPAssistCover(returningTo: sopHelpReturnFlow)
    }

    private func dismissSOPAssistCover(returningTo returnFlow: Flow) {
        let wasShowing = showSOPAssistCover
        showSOPAssistCover = false
        guard wasShowing else { return }
        abyssNotifyReturnedToBattleFromAuxiliaryFlow()
        if returnFlow == .focusStepEntry, let taskId = activeTask?.id {
            refreshFocusStepEntryPresentation(taskId: taskId)
            flow = .focusStepEntry
            showFocusStepEntryCover = true
        } else {
            flow = returnFlow
            if flow != .focusStepEntry {
                showFocusStepEntryCover = false
            }
        }
        syncBottomBarVisibilityForActionFlow()
    }

    /// 用户手势关闭全屏专注入口时，同步清理 flow / chrome。
    private func handleFocusStepEntryCoverDismissed() {
        if showVictorySettlementInFocusCover {
            showVictorySettlementInFocusCover = false
            if flow == .victory {
                dismissVictoryPage()
            }
            return
        }
        /// 清单全部完成时会先切到 `.victory` 再关 cover；若此处仍按「退出步进页」处理会把结算链冲掉。
        if flow == .victory || victoryAllChecklistStepsComplete {
            if flow != .victory, victoryAllChecklistStepsComplete {
                flow = .victory
            }
            reassertActionOverlayChromeAfterPresentation()
            return
        }
        guard flow == .focusStepEntry else {
            syncBottomBarVisibilityForActionFlow()
            return
        }
        exitFocusStepEntry(returningToMain: true)
    }

    /// 退出沙滩步进页，回到远征主页。
    private func exitFocusStepEntry(returningToMain: Bool) {
        let hadStartedSession = activeTaskID != nil || focusEntryTask != nil
        let resolvedTaskId = activeTaskID ?? focusEntryTask?.id
        if returningToMain, hadStartedSession, !activeCommitmentIsFormallyStarted() {
            markActiveCommitmentCanceledBeforeStartIfNeeded()
        }

        // 清单已全部完成却未点「进入结算」就回主页：按成功结算，避免今日计划 1/1 却把连续行动/成长值冲掉。
        if returningToMain,
           hadStartedSession,
           let resolvedTaskId,
           focusSessionReadyForSuccessSettlement(taskId: resolvedTaskId)
        {
            let task = tasks.first(where: { $0.id == resolvedTaskId })
                ?? focusEntryTask
            let ctx = task.map { focusStepDisplayContext(taskId: resolvedTaskId, task: $0) }
            let completedMinutes = ctx?.stepMinutes
                ?? committedFocusPlanMinutes
            activeTaskID = resolvedTaskId
            finalizeFocusStepEntrySessionComplete(
                taskId: resolvedTaskId,
                segmentElapsedSeconds: max(1, elapsedSeconds),
                completedStepMinutes: max(1, completedMinutes)
            )
            return
        }

        let settleAbyssFail = returningToMain && hadStartedSession && focusAbyssCumulativeFailActivated
        let shouldMarkRouteFailed = returningToMain && hadStartedSession && focusAbyssCumulativeFailActivated
        if settleAbyssFail {
            if let resolvedTaskId {
                markTaskCommitmentFailed(taskId: resolvedTaskId, reason: .abyssCovenantFailed)
            }
            if focusAbyssEngagedForSession || gameState.abyssModeEnabled {
                let settlement = FocusCrystalRewardRules.settle(
                    mode: .abyss,
                    minutes: max(1, committedFocusPlanMinutes),
                    completed: false,
                    abyssStakeOverride: covenantStake
                )
                applyDeepFocusCrystalDelta(settlement.crystalDelta)
            }
            recordFocusRoundSettlementOutcome(succeeded: false)
        } else if returningToMain, hadStartedSession, activeCommitmentIsFormallyStarted() {
            if let resolvedTaskId {
                markTaskCommitmentFailed(taskId: resolvedTaskId, reason: .abandonedAfterStart)
            }
            recordFocusRoundSettlementOutcome(succeeded: false)
        } else if returningToMain, hadStartedSession {
            recordFocusRoundSettlementOutcome(succeeded: false)
        } else if returningToMain {
            resetFocusRoundSessionTracking()
        }
        abyssNotifyLeftDedicatedFocusSurface()
        focusTimerSessionMode = .wholeTask
        battleEnteredBackgroundAt = nil
        showFocusBackgroundInterruptOverlay = false
        showAbyssDepthInterruptOverlay = false
        focusSessionSuppressCompetitiveForBackgroundAway = false
        focusSessionIsBeginnerExpedition = false
        focusAbyssEngagedForSession = false
        focusAbyssCumulativeFailActivated = false
        FocusEngine.endAbyssSession()
        stopDeepFocusRestrictionIfActive()
        clearAbyssFocusPlanMinutesStore()
        if let taskId = activeTaskID,
           let idx = tasks.firstIndex(where: { $0.id == taskId && $0.status == .inProgress })
        {
            tasks[idx].status = .pending
            persistTasks()
        }
        activeTaskID = nil
        focusEntryTask = nil
        showFocusStepEntryCover = false
        if returningToMain, flow != .main {
            flow = .main
        }
        if returningToMain, shouldMarkRouteFailed {
            markExpeditionRouteNodeFailed()
        }
        syncBottomBarVisibilityForActionFlow()
    }

    private func stopDeepFocusRestrictionIfActive() {
        DeepFocusRestrictionManager().stop()
    }

    @ViewBuilder
    private func flowPage(scale: CGFloat) -> some View {
        if flow == .focusStepEntry {
            /// 沙滩页由 `fullScreenCover` 承载；底层保持远征主页，避免 Tab 底图被隐藏后露出空白残影。
            mainPage(scale: scale)
        } else if flow == .focusDifficultyChat {
            if let task = activeTask, let taskId = activeTaskID {
                ActionSOPDifficultCoachFullScreen(
                    scale: scale,
                    screenTitle: "遇到困难",
                    messages: $focusDifficultyCoachMessages,
                    composerText: $focusDifficultyComposer,
                    isSolving: focusDifficultyIsSolving,
                    isConvertingToTasks: focusDifficultyIsConverting,
                    showCoachFollowUpActions: focusDifficultyCoachMessages.count >= 2
                        && focusDifficultyCoachMessages.last?.role == .assistant,
                    onSendCoachTurn: {
                        submitFocusDifficultyFromComposer(task: task, taskId: taskId)
                    },
                    onConvertToTaskList: {
                        convertFocusCoachTranscriptIntoSteps(taskId: taskId, task: task)
                    },
                    onBeginFocus: {
                        flow = .focusStepEntry
                        showFocusStepEntryCover = true
                        syncBottomBarVisibilityForActionFlow()
                    },
                    onDismiss: {
                        persistFocusCoachMessages(taskId: taskId)
                        flow = .focusStepEntry
                        showFocusStepEntryCover = true
                        syncBottomBarVisibilityForActionFlow()
                    }
                )
                .frame(maxWidth: .infinity, minHeight: UIScreen.main.bounds.height)
                .onAppear {
                    postActionOverlayChrome(hideBar: true)
                }
                .onDisappear {
                    persistFocusCoachMessages(taskId: taskId)
                    if flow != .focusStepEntry {
                        postActionOverlayChrome(hideBar: flow != .main)
                    }
                }
                .alert("未能生成清单", isPresented: Binding(
                    get: { focusDifficultyConvertError != nil },
                    set: { if !$0 { focusDifficultyConvertError = nil } }
                )) {
                    Button("好的", role: .cancel) { focusDifficultyConvertError = nil }
                } message: {
                    Text(focusDifficultyConvertError ?? "")
                }
            } else {
                Color.clear.onAppear { flow = .main }
            }
        } else if flow == .battle {
            if let task = activeTask {
                if focusSessionIsBeginnerExpedition {
                    BeginnerExpeditionFocusPage(
                        scale: scale,
                        taskTitle: actionTrimmed(task.name) ?? "清理一个阻塞项",
                        remainingSeconds: remainingSeconds,
                        elapsedSeconds: elapsedSeconds,
                        coinBalance: totalCoins,
                        isPaused: isPaused,
                        onTogglePause: { isPaused.toggle() },
                        onFinishStep: { requestFinishTask(early: false) },
                        showBackgroundInterruptOverlay: showFocusBackgroundInterruptOverlay,
                        backgroundInterruptMessage: focusBackgroundInterruptMessage,
                        onRestartAfterBackgroundInterrupt: {
                            restartAbyssFocusAfterInterrupt()
                        }
                    )
                } else {
                    ActionBattlePage(
                        scale: scale,
                        task: task,
                        plannedSessionMinutes: committedFocusPlanMinutes,
                        countdownBaselineSeconds: focusedSessionTotalSecondsBaseline,
                        usesCountDown: focusTimerUsesCountDown,
                        remainingSeconds: remainingSeconds,
                        elapsedSeconds: elapsedSeconds,
                        isPaused: isPaused,
                        onExit: {
                            abyssNotifyLeftDedicatedFocusSurface()
                            focusTimerSessionMode = .wholeTask
                            battleEnteredBackgroundAt = nil
                            showFocusBackgroundInterruptOverlay = false
                            showAbyssDepthInterruptOverlay = false
                            focusSessionSuppressCompetitiveForBackgroundAway = false
                            focusSessionIsBeginnerExpedition = false
                            focusAbyssEngagedForSession = false
                            focusAbyssCumulativeFailActivated = false
                            FocusEngine.endAbyssSession()
                            flow = .main
                        },
                        onTogglePause: { isPaused.toggle() },
                        onFinishNow: { requestFinishTask(early: true) },
                        onTapArcNeedHelp: { showFocusNeedHelpConfirm = true },
                        onShare: {
                            focusShareActivityText =
                                "我在 My Life OS 专注中：\(task.name.trimmingCharacters(in: .whitespacesAndNewlines))"
                            showFocusShareSheet = true
                        },
                        allowsEarlySettlement: !sopAssistSubSegmentFocusActive,
                        showBackgroundInterruptOverlay: showFocusBackgroundInterruptOverlay,
                        backgroundInterruptMessage: focusBackgroundInterruptMessage,
                        onRestartAfterBackgroundInterrupt: {
                            restartAbyssFocusAfterInterrupt()
                        },
                        abyssSessionActive: focusAbyssEngagedForSession,
                        showAbyssDepthInterruptOverlay: showAbyssDepthInterruptOverlay,
                        onBattleAppear: {
                            applyAbyssDepthInterruptedStateIfNeeded()
                            if focusAbyssEngagedForSession, !showAbyssDepthInterruptOverlay {
                                presentAbyssSwitchWarningIfNeeded(outcome: FocusEngine.lastLeaveOutcome)
                            }
                        },
                        onReturnHomeAfterAbyssFail: {
                            abandonAbyssFocusAfterInterrupt()
                        }
                    )
                }
            } else {
                Color.clear.onAppear { flow = .main }
            }
        } else if flow == .covenant {
            ActionFocusCovenantDecisionPage(
                scale: scale,
                stake: $covenantStake,
                onBack: {
                    if covenantSourceFromSOPHelp {
                        flow = sopHelpReturnFlow
                        showSOPAssistCover = true
                    } else {
                        flow = .main
                    }
                },
                onSign: {
                    beginFocusFromCovenant(signContract: true)
                },
                onSkip: {
                    beginFocusFromCovenant(signContract: false)
                }
            )
        } else if flow == .proofUpload {
            ActionProofUploadPage(
                scale: scale,
                proofUploaded: $proofUploaded,
                onBack: {
                    abyssNotifyReturnedToBattleFromAuxiliaryFlow()
                    flow = .battle
                },
                onSubmit: {
                    if shouldShowExecutionFeedbackBeforeSettlement {
                        flow = .executionFeedback
                    } else {
                        finalizeTaskSettlement()
                    }
                }
            )
        } else if flow == .executionFeedback {
            InsightExecutionFeedbackPage(
                scale: scale,
                stepTitle: insightFocusCompletionContext?.stepTitle
                    ?? executionFeedbackStepTitleOverride,
                onBack: { result in
                    finalizeTaskSettlement(executionFeedback: result)
                },
                onSave: { result in
                    finalizeTaskSettlement(executionFeedback: result)
                },
                onNextStep: { result in
                    finalizeTaskSettlement(executionFeedback: result)
                },
                onReviewAdjust: { openExecutionFeedbackTacticsAdjust() }
            )
            .frame(maxWidth: .infinity, minHeight: UIScreen.main.bounds.height)
        } else if flow == .tacticsAdjust {
            if let mid = executionFeedbackMonsterId {
                InsightSOPTacticsAdjustView(
                    scale: scale,
                    cognition: cognition,
                    monsterId: mid,
                    onBack: { flow = .executionFeedback },
                    onAdoptNewTactics: { finalizeTaskSettlement() },
                    onReadjust: {
                        cognition.openMonsterChatThread(monsterId: mid)
                        flow = .executionFeedback
                    }
                )
                .frame(maxWidth: .infinity, minHeight: UIScreen.main.bounds.height)
            } else {
                Color.clear.onAppear { flow = .executionFeedback }
            }
        } else if flow == .victory {
            victorySettlementPage(scale: scale)
        } else if flow == .levelMilestoneReward {
            ActionLevelMilestoneRewardPage(
                scale: scale,
                level: pendingLevelMilestone ?? levelCelebrateTo,
                rewardValue: pendingLevelMilestoneReward,
                onClose: {
                    pendingLevelMilestone = nil
                    pendingLevelMilestoneReward = 0
                    flow = .main
                }
            )
        } else if flow == .promotionChallenge {
            /// `GamePageContainer` 把内容放在纵向 `ScrollView` 里；根节点为 `GeometryReader` 时高度易塌成 0，必须给足最小高度才能看到「晋升校验」等整块 UI。
            ActionPromotionChallengePage(
                scale: scale,
                milestones: milestoneOptions,
                selectedMilestone: $selectedMilestone,
                proofUploaded: $promotionProofUploaded,
                promotionProofToken: $promotionProofToken,
                competitiveScore: gameState.competitiveScore,
                breakthroughFullyUnlocked: gameState.promotionEligibleForChallenge,
                scoreConditionReady: rankPromotionScoreReady,
                milestoneConditionReady: rankPromotionMilestoneReady,
                activeDaysConditionReady: rankPromotionActiveDaysReady,
                dailyPracticeHint: rankPromotionPracticeShortfallHint,
                rankTitle: rankDisplay(forRankIndex: gameState.rankIndex).title,
                onBack: {
                    userDismissedAutoPromotionRankDetailWhileEligible = true
                    flow = .main
                },
                onConfirm: {
                    if confirmPromotionBreakthrough() {
                        userDismissedAutoPromotionRankDetailWhileEligible = true
                        flow = .promotionCelebrate
                    } else {
                        promotionSubmitFailedReason = promotionSubmitFailureReason()
                        showPromotionSubmitFailedAlert = true
                    }
                }
            )
            .environmentObject(gameState)
            .frame(maxWidth: .infinity, minHeight: UIScreen.main.bounds.height)
        } else if flow == .promotionCelebrate {
            ActionPromotionCelebratePage(
                scale: scale,
                promotedToRankIndex: promotedToRankIndex,
                fromRankIndex: promotedFromRankIndex,
                fromRankTitle: promotedFromRankTitle,
                newRankTitle: promotedRankTitle,
                fromRankAsset: promotedFromRankAsset,
                toRankAsset: promotedToRankAsset,
                scoreBefore: promotionScoreBefore,
                scoreGain: promotionScoreGain,
                scoreTarget: promotionScoreTarget,
                coinReward: promotionCoinReward,
                chestRewardCount: promotionChestRewardCount,
                chestRewardTitle: promotionChestRewardTitle,
                assetReward: promotionAssetReward,
                onClose: {
                    userDismissedAutoPromotionRankDetailWhileEligible = false
                    flow = .main
                }
            )
            .environmentObject(gameState)
            .frame(maxWidth: .infinity, minHeight: UIScreen.main.bounds.height)
        } else {
            mainPage(scale: scale)
        }
    }

    /// 远征主页必须有可开战主线；任务池空或全完成时补默认包，仅有支线时晋升一条为主线。
    private func ensureDisplayableMainLineTask() {
        let priorSnapshot = tasks
        var pref = preferredMainTaskId
        let normalized = normalizeExpeditionHomeTaskPool(tasks, preferredMainTaskId: &pref)
        preferredMainTaskId = pref
        guard normalized != priorSnapshot else { return }
        tasks = normalized
        persistTasksIfAllowed()
    }

    private func loadTasksIfNeeded() {
        var working = tasks
        if working.isEmpty {
            if let decodedRaw = decodeActionTasksStore(tasksStore) {
                working = decodedRaw
            } else {
                working = makeDefaultActionTasks()
            }
        }
        guard !working.isEmpty else { return }

        var migrated = false
        for i in working.indices where working[i].source == .cognitionBreakdown && working[i].type == .sideLine {
            working[i].type = .mainLine
            migrated = true
        }
        for i in working.indices {
            let fixed = resolvedActionTaskIllustrationAsset(for: working[i])
            if fixed != working[i].illustration {
                working[i].illustration = fixed
                migrated = true
            }
        }
        var pref = preferredMainTaskId
        enforceSingleMainLineInvariant(tasks: &working, preferredMainTaskId: &pref)
        preferredMainTaskId = pref
        let normalized = normalizeExpeditionHomeTaskPool(working, preferredMainTaskId: &pref)
        preferredMainTaskId = pref
        guard migrated || normalized != tasks else { return }
        tasks = normalized
        persistTasksIfAllowed()
    }

    /// 将 `makeDefaultActionTasks()` 中的远征主线格式写入用户任务池（只跑一次；专治「主页仍显示旧主线/无完成标准」）。
    private func migrateExpeditionHomeCardTemplateIfNeeded() {
        guard !UserDefaults.standard.bool(forKey: kExpeditionHomeTemplateMigrationKey) else { return }
        guard !tasks.contains(where: isBeginnerExpeditionTask) else { return }
        let pack = makeDefaultActionTasks()
        guard let tmpl = pack.first(where: { $0.type == .mainLine }) else {
            UserDefaults.standard.set(true, forKey: kExpeditionHomeTemplateMigrationKey)
            return
        }

        var changed = false

        func applyExpeditionMainTemplate(at index: Int) {
            tasks[index].type = .mainLine
            tasks[index].source = .expedition
            tasks[index].name = tmpl.name
            tasks[index].estimatedMinutes = tmpl.estimatedMinutes
            tasks[index].sourceTitle = tmpl.sourceTitle
            tasks[index].sourceInsight = tmpl.sourceInsight
            tasks[index].mainLineGoalTitle = tmpl.mainLineGoalTitle
            tasks[index].completionStandard = tmpl.completionStandard
            tasks[index].illustration = resolvedActionTaskIllustrationAsset(for: tmpl)
        }

        if let idx = tasks.firstIndex(where: {
            $0.type == .mainLine && ($0.source == .expedition || $0.source == .expeditionP2) && $0.status != .completed
        }) {
            applyExpeditionMainTemplate(at: idx)
            changed = true
        } else {
            let hasExpedition = tasks.contains { $0.source == .expedition || $0.source == .expeditionP2 }
            if !hasExpedition {
                tasks.insert(contentsOf: pack, at: 0)
                changed = true
            } else if let idx = tasks.firstIndex(where: {
                ($0.source == .expedition || $0.source == .expeditionP2) && $0.status != .completed
            }) {
                applyExpeditionMainTemplate(at: idx)
                changed = true
            }
        }

        if changed { persistTasksIfAllowed() }
        UserDefaults.standard.set(true, forKey: kExpeditionHomeTemplateMigrationKey)
    }

    /// 已加载到内存的任务里，将旧版「认知拆解 + 支线」升级为主线，与 Home 同步逻辑一致。
    private func migrateCognitionSideLineTasksToMainLineIfNeeded() {
        var changed = false
        for i in tasks.indices where tasks[i].source == .cognitionBreakdown && tasks[i].type == .sideLine {
            tasks[i].type = .mainLine
            changed = true
        }
        if changed {
            enforceSingleMainLineInvariant(tasks: &tasks, preferredMainTaskId: &preferredMainTaskId)
            persistTasksIfAllowed()
        }
    }

    private var sortedTasks: [ActionTaskItem] {
        tasks.sorted { lhs, rhs in
            if lhs.status == .completed && rhs.status != .completed { return false }
            if lhs.status != .completed && rhs.status == .completed { return true }
            return lhs.id < rhs.id
        }
    }

    private struct ExpeditionHomeSnapshot {
        var mainTask: ActionTaskItem?
        var altTasks: [ActionTaskItem]
        var keyArea: String
        var totalMinutes: Int
        var dailyTargetTaskBracketLabel: String
        var advice: String
    }

    /// 远征主页展示数据：单次扫 `taskRows`，避免 body 里链式 computed property 嵌套触发 SwiftUI 重绘栈溢出。
    private func expeditionHomeSnapshot(taskRows: [ActionTaskItem]) -> ExpeditionHomeSnapshot {
        let active = taskRows.filter { $0.status != .completed }
        var displayed = cognitionMainlineFocus
            ? active.filter { $0.source == .cognitionBreakdown && $0.type == .mainLine }
            : active
        if let selected = selectedCognitionSourceTitle?.trimmingCharacters(in: .whitespacesAndNewlines),
           !selected.isEmpty
        {
            displayed = displayed.filter {
                ($0.sourceTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "") == selected
            }
        }
        let list = displayed.isEmpty ? active : displayed

        let pref = preferredMainTaskId.trimmingCharacters(in: .whitespacesAndNewlines)
        let main: ActionTaskItem? = {
            if !pref.isEmpty,
               let hit = list.first(where: { $0.id == pref && $0.type == .mainLine && $0.status != .completed })
            {
                return hit
            }
            return list.first(where: { $0.type == .mainLine && $0.status != .completed })
        }()

        let alt: [ActionTaskItem] = {
            guard let main else {
                return Array(list.filter { $0.type == .sideLine }.prefix(2))
            }
            return Array(list.filter { $0.id != main.id && $0.type == .sideLine }.prefix(2))
        }()

        let keyArea: String = {
            guard let task = main else { return "待同步" }
            let goal = task.mainLineGoalTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !goal.isEmpty { return goal }
            let st = task.sourceTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !st.isEmpty { return st }
            switch task.source {
            case .cognitionBreakdown, .cognitionBreakdownP2: return "认知拆解主线"
            case .expedition, .expeditionP2: return "远征据点"
            case .taskBreakdown, .taskBreakdownP2: return "任务拆解"
            case .reframe, .reframeP2: return "转念实践"
            }
        }()

        let totalMinutes: Int = {
            guard !list.isEmpty else { return 0 }
            return list.reduce(0) { $0 + max(1, $1.estimatedMinutes) }
        }()

        let bracketLabel: String = {
            if let task = focusDailyTargetLinkedTask(from: taskRows) {
                let raw = task.name.trimmingCharacters(in: .whitespacesAndNewlines)
                let label = raw.isEmpty ? "当前任务" : raw
                return label.count > 8 ? String(label.prefix(8)) + "…" : label
            }
            return "一"
        }()

        let advice: String = {
            guard let task = main else { return "先写下今天最重要的一步" }
            let selected = mainLineTaskDetailSnapshot(for: task).currentKeyStep
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !selected.isEmpty, selected != "请先在领地中为本关生成阶段" {
                return selected.count > 22 ? String(selected.prefix(22)) + "…" : selected
            }
            if let snap = cognitionTaskProgress(for: task), let next = snap.nextStep {
                let title = next.title.trimmingCharacters(in: .whitespacesAndNewlines)
                if !title.isEmpty {
                    return title.count > 22 ? String(title.prefix(22)) + "…" : title
                }
            }
            if let insight = task.sourceInsight?.trimmingCharacters(in: .whitespacesAndNewlines), !insight.isEmpty {
                return insight.count > 72 ? String(insight.prefix(72)) + "…" : insight
            }
            return "先完成第一版"
        }()

        return ExpeditionHomeSnapshot(
            mainTask: main,
            altTasks: alt,
            keyArea: keyArea,
            totalMinutes: totalMinutes,
            dailyTargetTaskBracketLabel: bracketLabel,
            advice: advice
        )
    }

    private func expeditionRouteHomeModel(taskRows: [ActionTaskItem], home: ExpeditionHomeSnapshot) -> ActionExpeditionHomeReplica.Model {
        let routePlanItems = home.mainTask.map { expeditionRoutePlanItems(for: $0) } ?? []
        let growthRates = GrowthWinRateSummary.snapshot()
        let allTimeRates = GrowthWinRateSummary.allTimeSnapshot()
        let totalTasks = max(1, taskRows.count)
        let doneTasks = taskRows.filter { $0.status == .completed }.count
        let progressPct = min(100, Int((Double(doneTasks) / Double(totalTasks) * 100).rounded()))
        let mainTitleRaw = home.mainTask?.name.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let mainTitle = mainTitleRaw.isEmpty ? home.keyArea : mainTitleRaw
        let goalDeadline: String = {
            guard let goal = home.mainTask?.mainLineGoalTitle?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !goal.isEmpty
            else { return "预计：2026.12.31" }
            return "来自：\(goal)"
        }()

        let focusMinutesForHome: Int = {
            if deepFocusMinutes > 0 {
                return max(1, deepFocusMinutes)
            }
            if let task = firstStepFocusTask ?? home.mainTask {
                return max(1, mainLineSelectedFocusMinutes(for: task))
            }
            return max(1, actionDefaultFocusMinutes)
        }()
        let firstStepCopy = firstStepDialogPresentation(for: firstStepFocusTask ?? home.mainTask)

        return ActionExpeditionHomeReplica.Model(
            greetingName: "远征者",
            level: gameState.level,
            rankIndex: gameState.rankIndex,
            rankProgress: gameState.currentRank.progress,
            xpCurrent: gameState.xp,
            xpRequired: xpToNextLevel,
            milestoneCount: gameState.milestoneCount,
            accumulatedActiveDays: gameState.accumulatedActiveDays,
            hasCompletedAction: taskRows.contains { $0.status == .completed },
            actionCrystals: totalCoins,
            energy: gameState.currentEnergy,
            mainGoalTitle: mainTitle.isEmpty ? "RMP Life OS 上架" : mainTitle,
            mainGoalDeadline: goalDeadline,
            mainGoalProgressPercent: progressPct,
            crystalsRemaining: max(0, 100 - progressPct),
            todayPlanItems: routePlanItems,
            todayPlanCompletedCount: routePlanItems.filter(\.isCompleted).count,
            todayCrystalsEarned: max(0, calendarFocusSecondsToday / 300),
            crystalRecords: [],
            totalCrystals: max(0, totalCoins),
            totalRounds: FocusRoundStatsStore.totalStartedCount(),
            consecutiveRounds: FocusRoundStatsStore.consecutiveSuccessfulCount(),
            highestConsecutiveRounds: FocusRoundStatsStore.highestConsecutiveSuccessfulCount(),
            consecutiveStreakRanks: FocusRoundStatsStore.rankedConsecutiveStreaks(),
            roundHistory: FocusRoundStatsStore.roundHistory(),
            daysWithRounds: FocusRoundStatsStore.daysWithRounds(),
            growthValue: {
                reconcileGrowthValueFromFocusRoundEvents()
                return GrowthValueStore.total()
            }(),
            effectiveActionMinutes: GrowthValueRules.effectiveMinutes(fromGrowthValue: GrowthValueStore.total()),
            actionWinRatePercent: growthRates.actionWinRatePercent,
            actionWinRateTotal: growthRates.actionTotal,
            focusWinRatePercent: growthRates.focusWinRatePercent,
            focusWinRateTotal: growthRates.focusTotal,
            contractWinRatePercent: growthRates.contractWinRatePercent,
            contractWinRateTotal: growthRates.contractTotal,
            allTimeActionWinRatePercent: allTimeRates.actionWinRatePercent,
            allTimeActionWinRateTotal: allTimeRates.actionTotal,
            allTimeFocusWinRatePercent: allTimeRates.focusWinRatePercent,
            allTimeFocusWinRateTotal: allTimeRates.focusTotal,
            allTimeContractWinRatePercent: allTimeRates.contractWinRatePercent,
            allTimeContractWinRateTotal: allTimeRates.contractTotal,
            winRateWindowDays: growthRates.windowDays,
            focusMinutes: focusMinutesForHome,
            firstStepTaskTitle: firstStepCopy.title,
            firstStepTaskSubtitle: firstStepCopy.subtitle,
            firstStepCrystalReward: FocusCrystalRewardRules.normalSuccessReward(minutes: focusMinutesForHome)
        )
    }

    private func firstStepDialogPresentation(for task: ActionTaskItem?) -> (title: String, subtitle: String) {
        guard let task else {
            return ("修复 1 条 AI 测试案例", "专注解决一个小问题，向前一格")
        }
        // 与「选择今日任务」列表保持同一任务名；关键步骤留给主线详情，避免支线误挂前线关键步骤后标题不刷新。
        let taskName = task.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let title = taskName.isEmpty ? "修复 1 条 AI 测试案例" : taskName
        let subtitle = "专注解决一个小问题，向前一格"
        return (title, subtitle)
    }

    private var firstStepTaskPickerOptions: [AbyssModeSetupTaskOption] {
        let list = displayedActiveTasks.isEmpty ? activeTasks : displayedActiveTasks
        return list.map { task in
            AbyssModeSetupTaskOption(
                id: task.id,
                title: {
                    let name = task.name.trimmingCharacters(in: .whitespacesAndNewlines)
                    return name.isEmpty ? "未命名任务" : name
                }(),
                lineLabel: task.type == .mainLine ? "主线" : "支线"
            )
        }
    }

    private func applyFirstStepFocusMinutes(_ minutes: Int) {
        let resolved = normalizedTaskMinutes(minutes)
        deepFocusMinutes = resolved
        let crystalReward = FocusCrystalRewardRules.normalSuccessReward(minutes: resolved)
        pendingFirstStepDurationApply?(resolved, crystalReward)
        pendingFirstStepDurationApply = nil
        guard let task = firstStepFocusTask ?? expeditionReplicaMainTask else { return }
        if let ctx = mainLineBlueprintContext(for: task) {
            let prefs = mainLineResolvedFocusPrefs(for: task, context: ctx)
            mainLineApplyFocusPrefs(
                task: task,
                context: ctx,
                levelOrder: prefs.levelOrder,
                stepIndex: prefs.stepIndex,
                minutes: resolved
            )
            return
        }
        MainLineTaskFocusPrefsStore.save(
            taskId: task.id,
            source: task.source,
            prefs: MainLineTaskFocusPrefs(levelOrder: nil, stepIndex: nil, estimatedMinutes: resolved)
        )
        if let idx = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[idx].estimatedMinutes = resolved
            persistTasks()
        }
    }

    private func selectFirstStepTask(taskId: String) {
        let resolvedId = taskId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !resolvedId.isEmpty,
              let selected = tasks.first(where: { $0.id == resolvedId && $0.status != .completed })
        else { return }
        firstStepSelectedTaskId = resolvedId
        let minutes = mainLineSelectedFocusMinutes(for: selected)
        deepFocusMinutes = minutes
        let presentation = firstStepDialogPresentation(for: selected)
        pendingFirstStepTaskApply?(presentation.title, presentation.subtitle, minutes)
        pendingFirstStepTaskApply = nil
        if selected.type == .mainLine {
            preferredMainTaskId = resolvedId
            for i in tasks.indices where tasks[i].status == .inProgress && tasks[i].id != resolvedId {
                tasks[i].status = .pending
            }
            if let idx = tasks.firstIndex(where: { $0.id == resolvedId }) {
                tasks[idx].status = .inProgress
                persistTasks()
            }
        }
        showFirstStepTaskPickerSheet = false
    }

    // MARK: - 行动胜率 · 承诺行动生命周期

    private func registerJoinedTodayActionCommitment(for task: ActionTaskItem) {
        let recordId = CommittedActionStore.registerJoinedTodayAction(
            taskId: task.id,
            completionStandard: task.completionStandard
        )
        pendingCommittedActionRecordId = recordId
        activeCommittedActionTaskId = task.id
    }

    private func registerConfirmedTodayActionCommitment(for task: ActionTaskItem) {
        let recordId = CommittedActionStore.registerConfirmedForToday(
            taskId: task.id,
            completionStandard: task.completionStandard
        )
        pendingCommittedActionRecordId = recordId
        activeCommittedActionTaskId = task.id
    }

    private func markActiveCommitmentFormallyStarted() {
        if let recordId = pendingCommittedActionRecordId {
            CommittedActionStore.markFormallyStarted(recordId: recordId)
            recordFocusRoundSessionStartedIfNeeded()
            patchFocusRoundTaskTitleIfNeeded()
            return
        }
        guard let taskId = activeCommittedActionTaskId ?? activeTaskID ?? focusEntryTask?.id else { return }
        let dayKey = CommittedActionStore.dayKey()
        let records = CommittedActionStore.load()
        if let record = records.first(where: {
            $0.taskId == taskId && $0.dayKey == dayKey && !$0.formallyStarted && $0.outcome == .pending
        }) {
            CommittedActionStore.markFormallyStarted(recordId: record.id)
            pendingCommittedActionRecordId = record.id
            recordFocusRoundSessionStartedIfNeeded()
            patchFocusRoundTaskTitleIfNeeded()
        }
    }

    private func markActiveCommitmentCanceledBeforeStartIfNeeded() {
        let taskId = activeCommittedActionTaskId ?? activeTaskID ?? focusEntryTask?.id
        if let recordId = pendingCommittedActionRecordId {
            CommittedActionStore.markCanceledBeforeStart(recordId: recordId)
        } else if let taskId {
            CommittedActionStore.markCanceledBeforeStart(taskId: taskId)
        }
        pendingCommittedActionRecordId = nil
        activeCommittedActionTaskId = nil
    }

    private func markTaskCommitmentCompleted(taskId: String) {
        CommittedActionStore.markSucceeded(taskId: taskId, method: .focusTimerCompleted)
        pendingCommittedActionRecordId = nil
        activeCommittedActionTaskId = nil
    }

    private func markTaskCommitmentFailed(taskId: String, reason: CommittedActionFailureReason) {
        CommittedActionStore.markFailed(taskId: taskId, reason: reason)
        pendingCommittedActionRecordId = nil
        activeCommittedActionTaskId = nil
    }

    /// 任务结算时写入承诺行动成功 / 失败（与任务 UI 结算解耦，只服务行动胜率）。
    private func applyCommitmentOutcomeForSettlement(
        taskId: String,
        executionFeedback: ExecutionFeedbackResult? = nil
    ) {
        if let executionFeedback {
            CommittedActionStore.applyExecutionFeedback(taskId: taskId, result: executionFeedback)
        } else if focusAbyssCumulativeFailActivated {
            markTaskCommitmentFailed(taskId: taskId, reason: .abyssCovenantFailed)
        } else if needsProofForSettlement && proofUploaded {
            CommittedActionStore.markSucceeded(taskId: taskId, method: .aiEvidenceConfirmed)
        } else if insightFocusCompletionContext != nil {
            CommittedActionStore.markSucceeded(taskId: taskId, method: .readingCheckIn)
        } else {
            markTaskCommitmentCompleted(taskId: taskId)
        }
    }

    private func recordFocusRoundSessionStartedIfNeeded() {
        guard !focusRoundStartRecordedForSession else { return }
        focusRoundStartRecordedForSession = true
        let isAbyss = focusAbyssEngagedForSession || gameState.abyssModeEnabled
        FocusRoundStatsStore.recordSessionStarted(
            taskTitle: activeFocusRoundTaskTitle(),
            plannedMinutes: committedFocusPlanMinutes,
            isAbyssContract: isAbyss
        )
        bumpFocusGrowthStatsRevision()
    }

    private func activeFocusRoundTaskTitle() -> String {
        let candidates: [String] = [
            deepFocusTaskTitle,
            focusEntryTask?.name ?? "",
            firstStepFocusTask?.name ?? "",
            activeTask?.name ?? "",
            expeditionReplicaMainTask?.name ?? "",
            firstStepDialogPresentation(for: firstStepFocusTask ?? activeTask ?? focusEntryTask ?? expeditionReplicaMainTask).title,
        ]
        for raw in candidates {
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if !FocusRoundStatsRules.isMissingTaskTitle(trimmed) {
                return trimmed
            }
        }
        return ""
    }

    private func recordFocusRoundSettlementOutcome(succeeded: Bool) {
        // 结算只能关闭由正式开始入口创建的局；不得为 DEBUG 跳过或未开始会话补造开局事件。
        guard focusRoundStartRecordedForSession,
              FocusRoundStatsStore.hasOpenSession() else {
            focusRoundStartRecordedForSession = false
            return
        }
        let title = activeFocusRoundTaskTitle()
        let applied = FocusRoundStatsStore.recordSessionSettlement(
            succeeded: succeeded,
            taskTitle: title.isEmpty ? nil : title,
            plannedMinutes: committedFocusPlanMinutes
        )
        // 以成功结算局的计划分钟全量重算成长值：2 局各 15 分钟 → 成长值 2。
        if applied {
            reconcileGrowthValueFromFocusRoundEvents()
        }
        focusRoundStartRecordedForSession = false
        if applied {
            bumpFocusGrowthStatsRevision()
        }
    }

    /// 用全部已结算成功局的计划分钟重算成长值，避免 2 局只记成 1。
    private func reconcileGrowthValueFromFocusRoundEvents() {
        let minutes = FocusRoundStatsStore.loadEvents()
            .filter { $0.settled && $0.succeeded }
            .map(\.plannedMinutes)
        GrowthValueStore.replaceTotal(fromSuccessfulMinutes: minutes)
    }

    private func bumpFocusGrowthStatsRevision() {
        focusGrowthStatsRevision &+= 1
    }

    private func patchFocusRoundTaskTitleIfNeeded() {
        let title = activeFocusRoundTaskTitle()
        guard !title.isEmpty else { return }
        FocusRoundStatsStore.patchLatestSessionTaskTitle(
            title,
            plannedMinutes: committedFocusPlanMinutes
        )
    }

    private func resetFocusRoundSessionTracking() {
        focusRoundStartRecordedForSession = false
    }

    private func activeCommitmentIsFormallyStarted() -> Bool {
        if let recordId = pendingCommittedActionRecordId {
            return CommittedActionStore.load().contains(where: { $0.id == recordId && $0.formallyStarted })
        }
        guard let taskId = activeCommittedActionTaskId ?? activeTaskID ?? focusEntryTask?.id else { return false }
        let dayKey = CommittedActionStore.dayKey()
        return CommittedActionStore.load().contains(where: {
            $0.taskId == taskId && $0.dayKey == dayKey && $0.formallyStarted
        })
    }

    private func expeditionRoutePlanItems(for task: ActionTaskItem) -> [ActionExpeditionHomeReplica.PlanItem] {
        let context = focusStepDisplayContext(taskId: task.id, task: task)
        let safeTotalSteps = min(max(context.totalSteps, 0), 9)
        guard safeTotalSteps > 0 else { return [] }

        return (0..<safeTotalSteps).map { index in
            let rawTitle = index < context.stepTitles.count
                ? context.stepTitles[index]
                : task.name
            let title = rawTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? "步骤 \(index + 1)"
                : rawTitle
            let isDone = index < context.stepStatuses.count && context.stepStatuses[index] == .done
            return ActionExpeditionHomeReplica.PlanItem(
                id: "\(task.id)-route-step-\(index)",
                title: title,
                isCompleted: isDone
            )
        }
    }

    private func expeditionCompletedRoundCount(taskRows: [ActionTaskItem]? = nil) -> Int {
        (taskRows ?? tasks).filter { $0.status == .completed }.count
    }

    /// 山径失败节点下标（JSON 数组持久化）。
    private var expeditionFailedRouteNodeIndices: Set<Int> {
        guard let data = expeditionFailedRouteIndicesJSON.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([Int].self, from: data)
        else { return [] }
        return Set(decoded)
    }

    private func persistExpeditionFailedRouteNodeIndices(_ indices: Set<Int>) {
        let sorted = indices.sorted()
        if let data = try? JSONEncoder().encode(sorted),
           let json = String(data: data, encoding: .utf8)
        {
            expeditionFailedRouteIndicesJSON = json
        } else {
            expeditionFailedRouteIndicesJSON = "[]"
        }
    }

    /// 当前目标晶石下标（小人前方下一枚；失败不推进 progress）。
    private func expeditionCurrentTargetCrystalIndex(pathNodeCount: Int = 9) -> Int {
        let count = max(1, pathNodeCount)
        return expeditionRouteProgressStep % count
    }

    /// 强制退出未完成：在当前目标晶石打 ❌，小人不前进。
    private func markExpeditionRouteNodeFailed() {
        var failed = expeditionFailedRouteNodeIndices
        let target = expeditionCurrentTargetCrystalIndex()
        failed.insert(target)
        persistExpeditionFailedRouteNodeIndices(failed)
        print("[ActionPageLayout] mark route node failed index=\(target)")
    }

    /// 成功走格后清除该节点上的失败标记（若曾失败后又完成）。
    private func clearExpeditionRouteNodeFailed(at index: Int) {
        var failed = expeditionFailedRouteNodeIndices
        guard failed.contains(index) else { return }
        failed.remove(index)
        persistExpeditionFailedRouteNodeIndices(failed)
    }

    private func triggerExpeditionRouteAdvance(fromRounds startRounds: Int) {
        showExpeditionTaskListPage = false
        selectedExpeditionListTaskID = nil
        let visibleStartRounds = expeditionRouteProgressStep
        ActionCrystalRewardSFX.play()
        if flow == .victory || showFocusStepEntryCover || showVictorySettlementInFocusCover {
            pendingExpeditionRouteAdvanceStartRounds = visibleStartRounds
            return
        }
        if flow != .main {
            flow = .main
        }
        performExpeditionRouteAdvance(fromRounds: visibleStartRounds)
    }

    private func performExpeditionRouteAdvance(fromRounds startRounds: Int) {
        expeditionRouteAdvanceStartRounds = startRounds
        expeditionRouteProgressStep = max(expeditionRouteProgressStep, startRounds) + 1
        clearExpeditionRouteNodeFailed(at: collectedExpeditionCrystalIndex(for: expeditionRouteProgressStep))
        expeditionRouteAdvanceToken += 1
        totalCoins += 1
        let token = expeditionRouteAdvanceToken
        let endRounds = expeditionRouteProgressStep
        print("[ActionPageLayout] route advance animation scheduled startRounds=\(startRounds) token=\(token)")
        print("[ActionPageLayout] collected route crystal totalCoins=\(totalCoins)")
        postExpeditionRouteAdvanceNotification(token: token, startRounds: startRounds, endRounds: endRounds)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
            postExpeditionRouteAdvanceNotification(token: token, startRounds: startRounds, endRounds: endRounds)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
            postExpeditionRouteAdvanceNotification(token: token, startRounds: startRounds, endRounds: endRounds)
        }
    }

    private func collectedExpeditionCrystalIndex(for rounds: Int, pathNodeCount: Int = 9) -> Int {
        let count = max(1, pathNodeCount)
        guard rounds > 0 else { return 0 }
        return ((rounds - 1) % count)
    }

    /// 深渊/主页专注结算：成功则走格收晶石；未完成则在目标晶石打 ❌。
    private func handleDeepFocusSessionSettled(completed: Bool) {
        if completed {
            let startRounds = expeditionRouteProgressStep
            triggerExpeditionRouteAdvance(fromRounds: startRounds)
        } else {
            markExpeditionRouteNodeFailed()
            let taskId = activeTaskID
                ?? focusEntryTask?.id
                ?? expeditionReplicaMainTask?.id
            if let taskId {
                markTaskCommitmentFailed(taskId: taskId, reason: .abyssCovenantFailed)
            }
        }
    }

    private func postExpeditionRouteAdvanceNotification(token: Int, startRounds: Int, endRounds: Int) {
        NotificationCenter.default.post(
            name: .actionExpeditionRouteAdvanceRequested,
            object: nil,
            userInfo: [
                "token": token,
                "startRounds": startRounds,
                "endRounds": endRounds,
            ]
        )
    }

    private func flushPendingExpeditionRouteAdvanceIfNeeded() {
        guard let startRounds = pendingExpeditionRouteAdvanceStartRounds else { return }
        guard flow == .main,
              !showFocusStepEntryCover,
              !showVictorySettlementInFocusCover,
              !showSOPAssistCover
        else { return }
        pendingExpeditionRouteAdvanceStartRounds = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            performExpeditionRouteAdvance(fromRounds: startRounds)
        }
    }

    private func consumeExpeditionRouteAdvance() {
        guard expeditionRouteAdvanceStartRounds != nil else { return }
        expeditionRouteAdvanceStartRounds = nil
    }

    private func focusDailyTargetLinkedTask(from taskRows: [ActionTaskItem]) -> ActionTaskItem? {
        let id = focusDailyTargetTaskId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !id.isEmpty else { return nil }
        return taskRows.first(where: { $0.id == id && $0.status != .completed })
    }

    private var activeTasks: [ActionTaskItem] {
        tasks.filter { $0.status != .completed }
    }

    /// 认知拆解来源且为主线类型的待办（来自烦恼列表一键加入的行动同步）。
    private var cognitionMainlineActiveTasks: [ActionTaskItem] {
        activeTasks.filter { $0.source == .cognitionBreakdown && $0.type == .mainLine }
    }

    private var expeditionHeaderSubtitle: String {
        let cognitionCount = cognitionMainlineActiveTasks.count
        if cognitionCount > 0 {
            let sourceHint = cognitionSourceTitles.first.map { "，当前来源「\($0)」" } ?? ""
            return "已接入实时任务池：\(cognitionCount) 条认知主线\(sourceHint)"
        }
        let activeCount = activeTasks.count
        if activeCount > 0 {
            return "实时任务池：\(activeCount) 条待行动任务"
        }
        return "暂无同步任务，去认知页生成解决方案后会自动刷新这里"
    }

    private var cognitionSourceTitles: [String] {
        var seen: Set<String> = []
        return cognitionMainlineActiveTasks.compactMap { task in
            let raw = task.sourceTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !raw.isEmpty else { return nil }
            if seen.contains(raw) { return nil }
            seen.insert(raw)
            return raw
        }
    }

    private func territoryContext(for source: ActionTaskSource) -> TerritoryDetailContext {
        let scoped = tasks.filter { $0.source == source }
        let total = scoped.count
        let pending = scoped.filter { $0.status == .pending }.count
        let inProgress = scoped.filter { $0.status == .inProgress }.count
        let completed = scoped.filter { $0.status == .completed }.count
        let totalMinutes = scoped.reduce(0) { $0 + max(1, $1.estimatedMinutes) }
        let averageDifficulty = scoped.isEmpty
            ? 0
            : Double(scoped.reduce(0) { $0 + $1.difficulty }) / Double(scoped.count)
        let nextAction = scoped.first(where: { $0.status != .completed })?.name ?? "暂无待执行动作"
        let latest = scoped.last?.name ?? "暂无历史记录"

        return TerritoryDetailContext(
            source: source,
            sourceLabel: source.rawValue,
            totalCount: total,
            pendingCount: pending,
            inProgressCount: inProgress,
            completedCount: completed,
            totalEstimatedMinutes: totalMinutes,
            averageDifficulty: averageDifficulty,
            nextActionTitle: nextAction,
            latestTaskTitle: latest
        )
    }

    private var displayedActiveTasks: [ActionTaskItem] {
        var subset = cognitionMainlineFocus ? cognitionMainlineActiveTasks : activeTasks
        if let selected = selectedCognitionSourceTitle?.trimmingCharacters(in: .whitespacesAndNewlines),
           !selected.isEmpty
        {
            subset = subset.filter {
                ($0.sourceTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "") == selected
            }
        }
        return subset.isEmpty ? activeTasks : subset
    }

    /// 远征风主页主线：认 `type == .mainLine`，并优先 `preferredMainTaskId`（用户「升级为主线」），避免仍展示/开战旧远征模板。
    private var expeditionReplicaMainTask: ActionTaskItem? {
        let list = displayedActiveTasks
        let pref = preferredMainTaskId.trimmingCharacters(in: .whitespacesAndNewlines)
        if !pref.isEmpty,
           let hit = list.first(where: { $0.id == pref && $0.type == .mainLine && $0.status != .completed })
        {
            return hit
        }
        return list.first(where: { $0.type == .mainLine && $0.status != .completed })
    }

    /// 「今日第一步」弹窗展示与开局的任务：优先用户在弹窗里选中的今日任务。
    private var firstStepFocusTask: ActionTaskItem? {
        let selectedId = firstStepSelectedTaskId.trimmingCharacters(in: .whitespacesAndNewlines)
        if !selectedId.isEmpty,
           let hit = activeTasks.first(where: { $0.id == selectedId })
        {
            return hit
        }
        return expeditionReplicaMainTask
    }

    private var expeditionReplicaAltTasks: [ActionTaskItem] {
        let list = displayedActiveTasks
        guard let main = expeditionReplicaMainTask else {
            return Array(list.filter { $0.type == .sideLine }.prefix(2))
        }
        return Array(list.filter { $0.id != main.id && $0.type == .sideLine }.prefix(2))
    }

    private var expeditionReplicaKeyArea: String {
        guard let task = expeditionReplicaMainTask else { return "待同步" }
        let goal = task.mainLineGoalTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !goal.isEmpty { return goal }
        let st = task.sourceTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !st.isEmpty { return st }
        switch task.source {
        case .cognitionBreakdown, .cognitionBreakdownP2:
            return "认知拆解主线"
        case .expedition, .expeditionP2:
            return "远征据点"
        case .taskBreakdown, .taskBreakdownP2:
            return "任务拆解"
        case .reframe, .reframeP2:
            return "转念实践"
        }
    }

    private func mainlineTaskPageModel() -> ActionMainlineTaskPage.Model {
        guard let task = expeditionReplicaMainTask else {
            return ActionMainlineTaskPage.Model(
                targetTitle: "暂无主线任务",
                targetSubtitle: "尚未设置主线目标",
                deadlineText: "目标期限：未设置",
                overallProgress: 0,
                currentStageNumber: 1,
                stageCount: 1,
                currentStageTitle: "尚未生成阶段",
                currentStageSubtitle: "先在主线任务中补充计划",
                milestones: [],
                actions: [],
                currentActionNumber: 0,
                rewardCoins: 0,
                rewardXP: 0,
                rewardChestProgress: 0
            )
        }

        let payload = ActionSOPAssistPersistence.load(taskId: task.id)
        let persistedSteps = payload?.steps ?? []
        let persistedStages = payload?.stages.filter {
            !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        } ?? []
        let inferredStages = persistedSteps.compactMap(\.belongsToStageName).reduce(into: [String]()) { result, name in
            let normalized = name.trimmingCharacters(in: .whitespacesAndNewlines)
            if !normalized.isEmpty, !result.contains(normalized) { result.append(normalized) }
        }
        let stages = persistedStages.isEmpty ? inferredStages : persistedStages
        let stageIDs = payload?.stageIDs ?? []

        func stageIndex(for step: SOPAssistAtomStep) -> Int? {
            if let id = step.belongsToStageID,
               let index = stageIDs.firstIndex(of: id), index < stages.count
            { return index }
            if let name = step.belongsToStageName?.trimmingCharacters(in: .whitespacesAndNewlines),
               let index = stages.firstIndex(of: name)
            { return index }
            return nil
        }

        let activeStepIndex = persistedSteps.firstIndex(where: { $0.status == .active })
            ?? persistedSteps.firstIndex(where: { $0.status != .done })
        let selectedStageIndex = min(max(payload?.selectedStageFilterIndex ?? 0, 0), max(0, stages.count - 1))
        let currentStageIndex = activeStepIndex.flatMap { stageIndex(for: persistedSteps[$0]) } ?? selectedStageIndex

        let milestones = stages.enumerated().map { index, title in
            let members = persistedSteps.filter { stageIndex(for: $0) == index }
            let state: ActionMainlineTaskPage.RowState
            if !members.isEmpty, members.allSatisfy({ $0.status == .done }) {
                state = .completed
            } else if index == currentStageIndex {
                state = .active
            } else if index < currentStageIndex {
                state = .completed
            } else if index == currentStageIndex + 1 {
                state = .pending
            } else {
                state = .locked
            }
            return ActionMainlineTaskPage.Milestone(id: "\(task.id)-stage-\(index)", number: index + 1, title: title, state: state)
        }

        let completionStandard = task.completionStandard?.trimmingCharacters(in: .whitespacesAndNewlines)
        let actions: [ActionMainlineTaskPage.ActionStep]
        if persistedSteps.isEmpty {
            actions = [ActionMainlineTaskPage.ActionStep(
                id: task.id,
                number: 1,
                title: task.name,
                minutes: max(1, task.estimatedMinutes),
                completionStandard: completionStandard,
                state: task.status == .completed ? .completed : .active
            )]
        } else {
            let resolvedActiveIndex = activeStepIndex ?? 0
            actions = persistedSteps.enumerated().map { index, step in
                let state: ActionMainlineTaskPage.RowState
                switch step.status {
                case .done: state = .completed
                case .active: state = .active
                case .todo: state = index == resolvedActiveIndex ? .active : (index > resolvedActiveIndex + 1 ? .locked : .pending)
                }
                return ActionMainlineTaskPage.ActionStep(
                    id: step.id,
                    number: index + 1,
                    title: step.title,
                    minutes: max(1, step.durationMinutes),
                    completionStandard: index == resolvedActiveIndex ? completionStandard : nil,
                    state: state
                )
            }
        }

        let completedCount = persistedSteps.isEmpty
            ? (task.status == .completed ? 1 : 0)
            : persistedSteps.filter { $0.status == .done }.count
        let totalCount = max(1, persistedSteps.isEmpty ? 1 : persistedSteps.count)
        let goal = task.mainLineGoalTitle?.trimmingCharacters(in: .whitespacesAndNewlines)
        let targetTitle = (goal?.isEmpty == false ? goal : nil) ?? task.name
        let subtitle = task.sourceInsight?.trimmingCharacters(in: .whitespacesAndNewlines)
        let currentStageTitle = stages.indices.contains(currentStageIndex) ? stages[currentStageIndex] : "当前主线行动"

        return ActionMainlineTaskPage.Model(
            targetTitle: targetTitle,
            targetSubtitle: completionStandard ?? task.sourceTitle ?? task.name,
            deadlineText: "目标期限：未设置",
            overallProgress: Double(completedCount) / Double(totalCount),
            currentStageNumber: min(currentStageIndex + 1, max(1, stages.count)),
            stageCount: max(1, stages.count),
            currentStageTitle: currentStageTitle,
            currentStageSubtitle: (subtitle?.isEmpty == false ? subtitle : nil) ?? completionStandard ?? "推进当前主线目标",
            milestones: milestones,
            actions: actions,
            currentActionNumber: min((activeStepIndex ?? 0) + 1, actions.count),
            rewardCoins: max(1, task.difficulty * 20),
            rewardXP: max(1, task.estimatedMinutes),
            rewardChestProgress: 1
        )
    }

    private func startCurrentMainlineActionFromPage() {
        guard let task = expeditionReplicaMainTask else { return }
        registerJoinedTodayActionCommitment(for: task)
        showMainlineTaskPage = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            presentFocusStepEntrySurface(for: task)
        }
    }

    private var expeditionReplicaTotalMinutes: Int {
        let list = displayedActiveTasks
        guard !list.isEmpty else { return 0 }
        return list.reduce(0) { $0 + max(1, $1.estimatedMinutes) }
    }

    private var expeditionReplicaRhythmMinutes: Int {
        focusDailyTargetMinutes
    }

    private var focusDailyTargetLinkedTask: ActionTaskItem? {
        let id = focusDailyTargetTaskId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !id.isEmpty else { return nil }
        return tasks.first(where: { $0.id == id && $0.status != .completed })
    }

    private var expeditionReplicaDailyTargetTaskBracketLabel: String {
        if let task = focusDailyTargetLinkedTask {
            let raw = task.name.trimmingCharacters(in: .whitespacesAndNewlines)
            let label = raw.isEmpty ? "当前任务" : raw
            return label.count > 8 ? String(label.prefix(8)) + "…" : label
        }
        return "一"
    }

    private var dailyTargetLinePickerTasks: [ActionTaskItem] {
        let active = tasks.filter { $0.status != .completed }
        return active.isEmpty ? tasks : active
    }

    private var focusCovenantPlannedStartBinding: Binding<Date> {
        Binding(
            get: {
                if focusCovenantPlannedStartTimestamp > 0 {
                    return Date(timeIntervalSince1970: focusCovenantPlannedStartTimestamp)
                }
                return Calendar.current.date(bySettingHour: 21, minute: 0, second: 0, of: Date()) ?? Date()
            },
            set: { focusCovenantPlannedStartTimestamp = $0.timeIntervalSince1970 }
        )
    }

    private var expeditionReplicaAdvice: String {
        guard let task = expeditionReplicaMainTask else {
            return "先写下今天最重要的一步"
        }
        let selected = mainLineTaskDetailSnapshot(for: task).currentKeyStep
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !selected.isEmpty, selected != "请先在领地中为本关生成阶段" {
            return selected.count > 22 ? String(selected.prefix(22)) + "…" : selected
        }
        if let snap = cognitionTaskProgress(for: task), let next = snap.nextStep {
            let title = next.title.trimmingCharacters(in: .whitespacesAndNewlines)
            if !title.isEmpty {
                return title.count > 22 ? String(title.prefix(22)) + "…" : title
            }
        }
        if let insight = task.sourceInsight?.trimmingCharacters(in: .whitespacesAndNewlines), !insight.isEmpty {
            return insight.count > 72 ? String(insight.prefix(72)) + "…" : insight
        }
        return "先完成第一版"
    }

    private func createdBlueprintTerritorySources() -> [TaskItemSource] {
        let ids = blueprintCreatedSourcesStore
            .split(separator: ",")
            .map { String($0) }
        return ids.compactMap { raw in
            BlueprintStrategyAdvisor.strategicSources.first { $0.rawValue == raw }
        }
    }

    /// 创建 / Picker：用户蓝图已创建领地名称；无时默认远征。
    private func expeditionTerritoryChoicesForPickers() -> [(TaskItemSource, String)] {
        let unlocked = createdBlueprintTerritorySources()
        let bases = unlocked.isEmpty ? [TaskItemSource.expedition] : unlocked
        var seen = Set<String>()
        return bases.compactMap { src in
            guard !seen.contains(src.rawValue) else { return nil }
            seen.insert(src.rawValue)
            return (src, expeditionBlueprint.displayName(for: src))
        }
    }

    /// 编辑任务时：若当前 `source` 不在已解锁领地列表中，仍加入一项以免 Picker 绑定失效。
    private func expeditionTerritoryChoicesForPickersEnsuring(_ fallback: TaskItemSource?) -> [(TaskItemSource, String)] {
        var pairs = expeditionTerritoryChoicesForPickers()
        if let f = fallback, !pairs.contains(where: { $0.0 == f }) {
            pairs.append((f, expeditionBlueprint.displayName(for: f)))
        }
        return pairs
    }

    /// 远征全列表：`List` / 筛选独立于认知拆解工具条。
    private func expeditionFilteredListTasks() -> [ActionTaskItem] {
        let base = sortedTasks.filter { $0.status != .completed }
        switch expeditionListCategoryFilter {
        case .all:
            return base
        case .mainLineOnly:
            return base.filter { $0.type == .mainLine }
        case .sideLineOnly:
            return base.filter { $0.type == .sideLine }
        case .territory(let s):
            return base.filter { $0.source == s }
        }
    }

    private func pruneInvalidExpeditionListSelection() {
        let ids = Set(expeditionFilteredListTasks().map(\.id))
        if let sel = selectedExpeditionListTaskID, !ids.contains(sel) {
            selectedExpeditionListTaskID = nil
        }
    }

    /// 日历日内已完成的任务数量。
    private var expeditionTasksCompletedTodayCount: Int {
        guard let dayStart = Calendar.current.dateInterval(of: .day, for: Date())?.start else { return 0 }
        let stamp = dayStart.timeIntervalSince1970
        return tasks.filter { row in
            guard row.status == .completed else { return false }
            guard let ts = row.completedAtTimeInterval else { return false }
            return ts >= stamp
        }.count
    }

    private func addManualExpeditionListTask(name: String, lineKind: GameTaskType, territory: TaskItemSource, minutes: Int) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let territoryLabel = expeditionBlueprint.displayName(for: territory).trimmingCharacters(in: .whitespacesAndNewlines)
        let id = UUID().uuidString
        var row = ActionTaskItem(
            id: id,
            type: lineKind == .mainLine ? .mainLine : .sideLine,
            source: territory,
            sourceTitle: territoryLabel.isEmpty ? nil : territoryLabel,
            sourceInsight: nil,
            mainLineGoalTitle: nil,
            completionStandard: nil,
            name: trimmed,
            estimatedMinutes: normalizedTaskMinutes(minutes > 0 ? minutes : actionDefaultFocusMinutes),
            actualSeconds: nil,
            illustration: ActionPic.taskSkill,
            status: .pending,
            difficulty: 2
        )
        row.illustration = resolvedActionTaskIllustrationAsset(for: row)
        tasks.append(row)
        if lineKind == .mainLine {
            promoteTaskToMainLine(taskID: id)
        }
        selectedExpeditionListTaskID = id
    }

    private var completedTasks: [ActionTaskItem] {
        sortedTasks.filter { $0.status == .completed }
    }

    /// 远征主页：点主线标题区 → 打开任务编辑（名称 / 线路 / 领地 / 时长）。
    private func openExpeditionMainLineFromHomeTap() {
        guard let task = expeditionReplicaMainTask else { return }
        openExpeditionTaskEditor(for: task)
    }

    private func openExpeditionTaskEditor(for task: ActionTaskItem) {
        expeditionEditTaskId = task.id
        expeditionEditTaskName = task.name
        expeditionEditTaskMinutes = task.estimatedMinutes
        expeditionEditTaskLineKind = task.type
        expeditionEditTaskTerritory = task.source
        showExpeditionTaskEditSheet = true
    }

    /// 今日达标线「」内任务名：已绑定则直接改任务；未绑定则先选要绑定的任务。
    private func openDailyTargetLinkedTaskEditor() {
        if let task = focusDailyTargetLinkedTask {
            openExpeditionTaskEditor(for: task)
            return
        }
        dailyTargetLineSheetMode = .task
    }

    private func mainLineBlueprintContext(for task: ActionTaskItem) -> ExpeditionBlueprintMainLineContext? {
        if let ctx = resolveExpeditionBlueprintMainLineContext(
            task: task,
            allTasks: tasks,
            blueprintStore: expeditionBlueprint
        ) {
            return ctx
        }
        let attached = (task.attachedCardSteps ?? [])
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let steps: [String] = {
            if !attached.isEmpty { return attached }
            let name = task.name.trimmingCharacters(in: .whitespacesAndNewlines)
            if !name.isEmpty { return [name] }
            let insight = task.sourceInsight?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !insight.isEmpty { return [insight] }
            return []
        }()
        guard !steps.isEmpty else { return nil }
        let territory = expeditionBlueprint.displayName(for: task.source)
        let levelLine = task.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let options = steps.enumerated().map { idx, raw in
            ExpeditionBlueprintKeyStepOption(
                index: idx,
                stageLabel: expeditionStageLabel(forStepIndex: idx),
                actionLabel: expeditionActionLabel(forStepIndex: idx),
                title: expeditionKeyStepDisplayText(raw),
                estimatedMinutes: actionDefaultFocusMinutes,
                isCompleted: false
            )
        }
        return ExpeditionBlueprintMainLineContext(
            territory: territory,
            taskId: task.id,
            source: task.source,
            levelOptions: [
                ExpeditionBlueprintLevelOption(
                    order: 1,
                    displayLine: levelLine.isEmpty ? "当前关卡" : levelLine,
                    keyStepOptions: options,
                    defaultStepIndex: 0
                ),
            ],
            defaultLevelOrder: 1
        )
    }

    private struct MainLineResolvedFocusPrefs {
        var levelOrder: Int
        var stepIndex: Int
        var minutes: Int
    }

    private func mainLineResolvedFocusPrefs(
        for task: ActionTaskItem,
        context: ExpeditionBlueprintMainLineContext
    ) -> MainLineResolvedFocusPrefs {
        let prefs = MainLineTaskFocusPrefsStore.load(taskId: task.id, source: context.source)
        let levelOrder: Int = {
            if let o = prefs?.levelOrder, context.levelOption(for: o) != nil { return o }
            return context.defaultLevelOrder
        }()
        let stepIndex: Int = {
            if let s = prefs?.stepIndex, let lvl = context.levelOption(for: levelOrder),
               s >= 0, s < lvl.keyStepOptions.count
            {
                return s
            }
            return context.defaultStepIndex(for: levelOrder)
        }()
        let minutes = prefs?.estimatedMinutes
            ?? (task.estimatedMinutes > 0 ? task.estimatedMinutes : nil)
            ?? actionDefaultFocusMinutes
        return MainLineResolvedFocusPrefs(
            levelOrder: levelOrder,
            stepIndex: stepIndex,
            minutes: normalizedTaskMinutes(minutes)
        )
    }

    private func mainLineApplyFocusPrefs(
        task: ActionTaskItem,
        context: ExpeditionBlueprintMainLineContext,
        levelOrder: Int,
        stepIndex: Int,
        minutes: Int
    ) {
        let lvlOrder = context.levelOption(for: levelOrder) != nil
            ? levelOrder
            : context.defaultLevelOrder
        let lvl = context.levelOption(for: lvlOrder)
        let stepIdx: Int = {
            guard let lvl else { return 0 }
            return min(max(0, stepIndex), max(0, lvl.keyStepOptions.count - 1))
        }()
        let m = normalizedTaskMinutes(minutes)
        MainLineTaskFocusPrefsStore.save(
            taskId: task.id,
            source: context.source,
            prefs: MainLineTaskFocusPrefs(
                levelOrder: lvlOrder,
                stepIndex: stepIdx,
                estimatedMinutes: m
            )
        )
        if let tIdx = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[tIdx].estimatedMinutes = m
            if let lvl, stepIdx < lvl.keyStepOptions.count {
                tasks[tIdx].attachedModuleTag = lvl.keyStepOptions[stepIdx].stageLabel
            }
            persistTasks()
        }
    }

    private func mainLineTaskDetailSnapshot(for task: ActionTaskItem) -> MainLineTaskDetailSnapshot {
        if let ctx = mainLineBlueprintContext(for: task) {
            let resolved = mainLineResolvedFocusPrefs(for: task, context: ctx)
            let detail = ctx.detail(
                levelOrder: resolved.levelOrder,
                stepIndex: resolved.stepIndex,
                estimatedMinutes: resolved.minutes
            )
            return MainLineTaskDetailSnapshot(
                territory: detail.territory,
                currentStage: detail.currentStage,
                currentLevel: detail.currentLevel,
                currentKeyStep: detail.currentKeyStep,
                estimatedMinutes: detail.estimatedMinutes
            )
        }

        if let detail = resolveExpeditionBlueprintMainLineDetail(
            task: task,
            allTasks: tasks,
            blueprintStore: expeditionBlueprint
        ) {
            return MainLineTaskDetailSnapshot(
                territory: detail.territory,
                currentStage: detail.currentStage,
                currentLevel: detail.currentLevel,
                currentKeyStep: detail.currentKeyStep,
                estimatedMinutes: detail.estimatedMinutes
            )
        }

        let territory = expeditionBlueprint.displayName(for: task.source)
        let minutes = expeditionRouteEstimatedMinutes(
            order: 1,
            level: ExpeditionGeneratedLevel(
                order: 1,
                title: task.name,
                detail: task.sourceInsight ?? "",
                estimatedMinutes: max(15, task.estimatedMinutes)
            ),
            source: task.source
        )
        return MainLineTaskDetailSnapshot(
            territory: territory,
            currentStage: expeditionStageLabel(forStepIndex: 0),
            currentLevel: task.name.trimmingCharacters(in: .whitespacesAndNewlines),
            currentKeyStep: expeditionKeyStepDisplayText({
                let raw = task.attachedCardSteps?.first ?? task.sourceInsight ?? task.name
                return raw.trimmingCharacters(in: .whitespacesAndNewlines)
            }()),
            estimatedMinutes: minutes
        )
    }

    private func mainLineSelectedFocusMinutes(for task: ActionTaskItem) -> Int {
        effectiveFocusMinutes(for: task)
    }

    /// 沙滩专注顶栏倒计时：优先对齐进行中的 Deep Focus 契约（含授权/选 App 已耗时长）。
    private func persistAbyssFocusPlanMinutes(_ minutes: Int) {
        abyssFocusPlanMinutesStored = max(1, min(1_440, minutes))
    }

    private func clearAbyssFocusPlanMinutesStore() {
        abyssFocusPlanMinutesStored = 0
    }

    private func resolvedAbyssFocusPlanMinutes(fallback: Int) -> Int {
        if abyssFocusPlanMinutesStored > 0 {
            return abyssFocusPlanMinutesStored
        }
        return max(1, fallback)
    }

    /// 沙滩专注页顶栏/完成按钮倒计时用的计划分钟。
    private func focusStepEntryPlanMinutes() -> Int {
        if focusAbyssEngagedForSession || gameState.abyssModeEnabled {
            return resolvedAbyssFocusPlanMinutes(fallback: committedFocusPlanMinutes)
        }
        return focusStepTimerPlanMinutes(fallback: committedFocusPlanMinutes)
    }

    private func activeIncompleteDeepFocusSession() -> DeepFocusSession? {
        DeepFocusSessionStore()
            .loadSessions()
            .filter { !$0.completed }
            .max(by: { $0.startTime < $1.startTime })
    }

    private func focusStepTimerPlanMinutes(fallback: Int) -> Int {
        let resolvedFallback = max(1, fallback)
        guard let session = activeIncompleteDeepFocusSession() else {
            return resolvedFallback
        }
        // 旧会话若仍是默认 15 分钟，不得覆盖深渊设置里刚选定的时长。
        if session.duration != resolvedFallback {
            return resolvedFallback
        }
        return max(1, session.duration)
    }

    private func focusStepTimerWallClockDates(forAbyss abyss: Bool, planMinutes: Int) -> (start: Date?, end: Date?) {
        guard abyss, let session = activeIncompleteDeepFocusSession() else {
            return (nil, nil)
        }
        let plan = max(1, planMinutes)
        let start = session.startTime
        // 以契约时长为准推导结束时刻，避免旧 15 分钟会话的 endTime 覆盖用户刚选的 45 分钟。
        let plannedEnd = start.addingTimeInterval(TimeInterval(plan * 60))
        if session.duration == plan {
            return (start, max(plannedEnd, session.endTime))
        }
        return (start, plannedEnd)
    }

    private func cognitionTaskProgress(for task: ActionTaskItem) -> CognitionTaskProgressSnapshot? {
        guard task.source == .cognitionBreakdown else { return nil }
        guard let payload = ActionSOPAssistPersistence.load(taskId: task.id), !payload.steps.isEmpty else {
            return CognitionTaskProgressSnapshot(doneCount: 0, totalCount: 0, nextStep: nil, moduleTag: task.attachedModuleTag ?? "未分组")
        }
        let done = payload.steps.filter { $0.status == .done }.count
        let next = payload.steps.first(where: { $0.status != .done })
        let tag = next?.belongsToStageName?.trimmingCharacters(in: .whitespacesAndNewlines)
        return CognitionTaskProgressSnapshot(
            doneCount: done,
            totalCount: payload.steps.count,
            nextStep: next,
            moduleTag: (tag?.isEmpty == false ? tag! : (task.attachedModuleTag ?? "未分组"))
        )
    }

    private func persistTasks() {
        guard let data = try? JSONEncoder().encode(tasks),
              let encoded = String(data: data, encoding: .utf8) else { return }
        tasksStore = encoded
    }

    private func persistTasksIfAllowed() {
        guard !suppressTasksPersistOnChange else { return }
        persistTasks()
    }

    /// 冷启动/onAppear 内多次改 `tasks` 时合并为一次持久化，避免 `onChange` 链式触发嵌套 body。
    private func withBatchTaskMutation(_ block: () -> Void) {
        suppressTasksPersistOnChange = true
        block()
        suppressTasksPersistOnChange = false
        persistTasks()
    }

    /// 认知库「装配」等路径直接写入 `action_tasks_v2` 时，与本页内存数组同步。
    private func reloadTasksFromSharedStore() {
        let raw = UserDefaults.standard.string(forKey: TaskViewModel.storageKey)
            ?? tasksStore
        guard !raw.isEmpty,
              let data = raw.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([ActionTaskItem].self, from: data),
              !decoded.isEmpty else { return }
        withBatchTaskMutation {
            tasksStore = raw
            tasks = decoded
            enforceSingleMainLineInvariant(tasks: &tasks, preferredMainTaskId: &preferredMainTaskId)
            migrateExpeditionHomeCardTemplateIfNeeded()
            ensureDisplayableMainLineTask()
            sanitizeCompletionStandardDeadDataPhraseIfNeeded()
        }
    }

    /// 去掉完成标准里已不再展示的旧话术（与用户当前稿一致）。
    private func sanitizeCompletionStandardDeadDataPhraseIfNeeded() {
        guard !UserDefaults.standard.bool(forKey: kCompletionStandardDeadDataPhraseStrippedKey) else { return }
        let removals = ["。而且这些不能是死数据死信息", "而且这些不能是死数据死信息"]
        var changed = false
        for i in tasks.indices {
            guard var cs = tasks[i].completionStandard, !cs.isEmpty else { continue }
            let prior = cs
            for phrase in removals {
                cs = cs.replacingOccurrences(of: phrase, with: "")
            }
            cs = cs.trimmingCharacters(in: .whitespacesAndNewlines)
            while cs.contains("。。") {
                cs = cs.replacingOccurrences(of: "。。", with: "。")
            }
            guard cs != prior else { continue }
            tasks[i].completionStandard = cs.isEmpty ? nil : cs
            changed = true
        }
        if changed { persistTasksIfAllowed() }
        UserDefaults.standard.set(true, forKey: kCompletionStandardDeadDataPhraseStrippedKey)
    }

    /// 从「已完成任务详情」恢复草稿并直接进入子步骤专注倒计时。
    private func reopenCompletedTaskAndStartSOPSubFocus(
        taskId: String,
        navItem: CompletedTaskDetailNavItem,
        globalStepIndex: Int,
        segmentMinutes: Int
    ) {
        let resolved = ActionCompletedTaskSOPSnapshot.load(taskId: taskId)
            ?? ActionSOPAssistPersistence.load(taskId: taskId)
            ?? ActionSOPAssistPersistedPayload(
                stages: ["整任务交付"],
                stageIDs: ["stage-whole"],
                steps: [
                    SOPAssistAtomStep(
                        title: navItem.taskName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "任务" : navItem.taskName,
                        durationMinutes: max(1, navItem.estimatedMinutes),
                        status: .done,
                        belongsToStageName: "整任务交付",
                        belongsToStageID: "stage-whole"
                    )
                ],
                selectedStageFilterIndex: 0,
                detailedSOPWorkspaceUnlocked: true,
                editablePlanMinutes: max(1, navItem.estimatedMinutes),
                coachMessages: [],
                remainingStageRenameAdjustments: 3
            )
        var p = resolved
        guard globalStepIndex >= 0, globalStepIndex < p.steps.count else { return }
        for idx in p.steps.indices where p.steps[idx].status == .active {
            p.steps[idx].status = .todo
        }
        p.steps[globalStepIndex].status = .active
        let routing = CompletedTaskFlowModel(payload: p, stageBrowseOverride: nil)
        p.selectedStageFilterIndex = routing.stageIndexContaining(globalStep: globalStepIndex)
        ActionSOPAssistPersistence.save(taskId: taskId, p)

        guard let tidx = tasks.firstIndex(where: { $0.id == taskId && $0.status == .completed }) else { return }
        for i in tasks.indices where tasks[i].status == .inProgress {
            tasks[i].status = .pending
        }
        tasks[tidx].status = .inProgress
        tasks[tidx].completedAtTimeInterval = nil
        persistTasks()

        activeTaskID = taskId
        focusTimerSessionMode = .sopAssistSubSegment(taskId: taskId)
        let m = normalizedTaskMinutes(segmentMinutes)
        committedFocusPlanMinutes = m
        pendingFocusMinutesChoice = m
        focusedSessionTotalSecondsBaseline = max(60, m * 60)
        focusTimerUsesCountDown = true
        pendingFocusUsesCountDown = true
        focusPrefStoresCountdown = true
        remainingSeconds = focusedSessionTotalSecondsBaseline
        elapsedSeconds = 0
        isPaused = false
        focusSessionAwaitingSetup = false
        battleEnteredBackgroundAt = nil
        showFocusBackgroundInterruptOverlay = false
        showAbyssDepthInterruptOverlay = false
        focusSessionSuppressCompetitiveForBackgroundAway = false
        focusSessionIsBeginnerExpedition = false
        focusAbyssEngagedForSession = gameState.abyssModeEnabled
        focusAbyssCumulativeFailActivated = false
        if focusAbyssEngagedForSession {
            FocusEngine.beginAbyssSession(taskId: taskId)
        } else {
            FocusEngine.endAbyssSession()
        }
        flow = .battle
        completedTaskDetailItem = nil
    }

    /// 进入沙滩步进专注页（步骤卡片 + 土坑）。
    private func presentFocusStepEntrySurface(
        for task: ActionTaskItem,
        engageAbyss: Bool = false,
        focusMinutes: Int? = nil
    ) {
        suppressAutoPromotionRankDetailAfterTabAppear = true
        showActionRankDetailSheet = false
        showMainLineTaskDetailSheet = false
        expeditionAltPick = nil

        let resolvedId: String = {
            if tasks.contains(where: { $0.id == task.id }) { return task.id }
            if let main = expeditionReplicaMainTask?.id, tasks.contains(where: { $0.id == main }) {
                return main
            }
            return task.id
        }()

        if let idx = tasks.firstIndex(where: { $0.id == resolvedId }) {
            for i in tasks.indices where tasks[i].status == .inProgress {
                tasks[i].status = .pending
            }
            tasks[idx].status = .inProgress
            focusEntryTask = tasks[idx]
        } else {
            focusEntryTask = task
        }
        activeTaskID = resolvedId

        focusTimerSessionMode = .wholeTask
        battleEnteredBackgroundAt = nil
        showFocusBackgroundInterruptOverlay = false
        showAbyssDepthInterruptOverlay = false
        focusSessionSuppressCompetitiveForBackgroundAway = false
        focusSessionIsBeginnerExpedition = false
        focusAbyssCumulativeFailActivated = false
        focusAbyssEngagedForSession = engageAbyss
        if engageAbyss {
            FocusEngine.beginAbyssSession(taskId: resolvedId)
            gameState.abyssModeEnabled = true
        } else {
            FocusEngine.endAbyssSession()
        }

        let workingTask = focusEntryTask ?? task
        registerConfirmedTodayActionCommitment(for: workingTask)
        // 进入沙滩专注即正式开局，避免只结算未开局导致「我的成长」四格不写盘。
        markActiveCommitmentFormallyStarted()
        let seed: Int = {
            if let focusMinutes {
                return max(1, min(1_440, focusMinutes))
            }
            if workingTask.id == expeditionReplicaMainTask?.id {
                return mainLineSelectedFocusMinutes(for: workingTask)
            }
            return normalizedTaskMinutes(workingTask.estimatedMinutes)
        }()
        let resolvedPlanMinutes: Int = {
            if let focusMinutes {
                return max(1, min(1_440, focusMinutes))
            }
            return focusStepTimerPlanMinutes(fallback: seed)
        }()
        pendingFocusMinutesChoice = resolvedPlanMinutes
        committedFocusPlanMinutes = resolvedPlanMinutes
        if engageAbyss {
            persistAbyssFocusPlanMinutes(resolvedPlanMinutes)
        }
        focusedSessionTotalSecondsBaseline = max(60, resolvedPlanMinutes * 60)
        pendingFocusUsesCountDown = focusPrefStoresCountdown
        focusSessionAwaitingSetup = false
        remainingSeconds = 0
        elapsedSeconds = 0
        isPaused = true
        focusStepUIRefreshToken += 1
        refreshFocusStepEntryPresentation(taskId: resolvedId)
        flow = .focusStepEntry
        showFocusStepEntryCover = true
        reassertActionOverlayChromeAfterPresentation()
    }

    private func startTask(_ id: String) {
        loadTasksIfNeeded()
        let resolvedId: String = {
            if tasks.contains(where: { $0.id == id }) { return id }
            if let main = expeditionReplicaMainTask?.id, tasks.contains(where: { $0.id == main }) {
                return main
            }
            return id
        }()
        let task = tasks.first(where: { $0.id == resolvedId })
            ?? focusEntryTask
            ?? expeditionReplicaMainTask
        guard let task else { return }
        presentFocusStepEntrySurface(for: task, engageAbyss: gameState.abyssModeEnabled)
    }

    /// 远征主页「开始专注」→ 沙滩步进页（步骤卡片 + 土坑）。
    private func startExpeditionFocusFromHome() {
        loadTasksIfNeeded()
        ensureDisplayableMainLineTask()
        guard let task = expeditionReplicaMainTask
            ?? tasks.first(where: { $0.type == .mainLine && $0.status != .completed })
        else { return }
        presentFocusStepEntrySurface(for: task, engageAbyss: gameState.abyssModeEnabled)
    }

    /// 「今日第一步」弹窗点「开始这一局」：默认普通模式；勾选深渊后才走倒计时 + Screen Time 闭环。
    /// `focusMinutes` 必须来自弹窗当前展示时长（如「只需 30 分钟」），禁止只用任务默认 15。
    private func startFirstStepFocusFromDialog(engageAbyss: Bool, focusMinutes: Int) {
        showLevelSystemPage = false
        pendingPromotionChallengeAfterRankDetailDismiss = false
        showActionRankDetailSheet = false
        if flow != .main { flow = .main }
        showExpeditionTaskListPage = false
        loadTasksIfNeeded()
        ensureDisplayableMainLineTask()

        let focusTask = firstStepFocusTask ?? expeditionReplicaMainTask
        guard let task = focusTask else { return }
        registerConfirmedTodayActionCommitment(for: task)

        let fallback = max(1, mainLineSelectedFocusMinutes(for: task))
        let minutes = max(1, min(1_440, focusMinutes > 0 ? focusMinutes : fallback))
        deepFocusMinutes = minutes
        syncTaskEstimatedMinutesForFocusEntry(taskId: task.id, minutes: minutes)
        let title = {
            let raw = task.name.trimmingCharacters(in: .whitespacesAndNewlines)
            return raw.isEmpty ? "修复1条AI测试案例" : raw
        }()

        deepFocusHandedOffToBeachFocus = false

        if engageAbyss {
            let stake = FocusCrystalRewardRules.abyssStake(minutes: minutes)
            covenantStake = stake
            pendingFocusMinutesChoice = minutes
            committedFocusPlanMinutes = minutes
            deepFocusMinutes = minutes
            persistAbyssFocusPlanMinutes(minutes)
            gameState.abyssModeEnabled = true
            abyssPendingFocusTaskId = task.id
            presentDeepFocusFlow(
                taskTitle: title,
                minutes: minutes,
                crystalMode: .abyss,
                crystalStake: stake
            )
        } else {
            gameState.abyssModeEnabled = false
            presentFocusStepEntrySurface(for: task, engageAbyss: false, focusMinutes: minutes)
        }
    }

    /// 把「今日第一步」所选时长写回任务 / 偏好 / SOP 草稿，保证专注页步骤与倒计时同源。
    private func syncTaskEstimatedMinutesForFocusEntry(taskId: String, minutes: Int) {
        let m = max(1, min(1_440, minutes))
        guard let idx = tasks.firstIndex(where: { $0.id == taskId }) else { return }
        let task = tasks[idx]
        if let ctx = mainLineBlueprintContext(for: task) {
            let prefs = mainLineResolvedFocusPrefs(for: task, context: ctx)
            mainLineApplyFocusPrefs(
                task: task,
                context: ctx,
                levelOrder: prefs.levelOrder,
                stepIndex: prefs.stepIndex,
                minutes: m
            )
        } else {
            MainLineTaskFocusPrefsStore.save(
                taskId: task.id,
                source: task.source,
                prefs: MainLineTaskFocusPrefs(levelOrder: nil, stepIndex: nil, estimatedMinutes: m)
            )
            tasks[idx].estimatedMinutes = m
            persistTasks()
        }
        if var payload = ActionSOPAssistPersistence.load(taskId: taskId), !payload.steps.isEmpty {
            payload.editablePlanMinutes = m
            if payload.steps.count == 1 {
                payload.steps[0].durationMinutes = m
            } else {
                let oldTotal = payload.steps.reduce(0) { $0 + max(1, $1.durationMinutes) }
                if oldTotal > 0, oldTotal != m {
                    var allocated = 0
                    for i in payload.steps.indices {
                        if i == payload.steps.count - 1 {
                            payload.steps[i].durationMinutes = max(1, m - allocated)
                        } else {
                            let share = max(1, Int((Double(max(1, payload.steps[i].durationMinutes)) / Double(oldTotal) * Double(m)).rounded()))
                            payload.steps[i].durationMinutes = share
                            allocated += share
                        }
                    }
                }
            }
            // 步骤标题仍为空时，回落到当前任务名，避免展示陈旧死文案。
            let taskName = tasks[idx].name.trimmingCharacters(in: .whitespacesAndNewlines)
            if !taskName.isEmpty {
                for i in payload.steps.indices {
                    let title = payload.steps[i].title.trimmingCharacters(in: .whitespacesAndNewlines)
                    if title.isEmpty {
                        payload.steps[i].title = taskName
                    }
                }
            }
            ActionSOPAssistPersistence.save(taskId: taskId, payload)
        }
        if let tIdx = tasks.firstIndex(where: { $0.id == taskId }) {
            focusEntryTask = tasks[tIdx]
        }
    }

    /// 远征主页「深渊模式」弹窗确认：绑定所选任务，按时长写入晶石契约押注，进入深渊闭环。
    private func confirmAbyssModeSetup(minutes: Int, taskId: String) {
        let resolvedMinutes = max(1, min(1_440, minutes))
        let stake = FocusCrystalRewardRules.abyssStake(minutes: resolvedMinutes)
        covenantStake = stake
        pendingFocusMinutesChoice = resolvedMinutes
        committedFocusPlanMinutes = resolvedMinutes
        deepFocusMinutes = resolvedMinutes
        persistAbyssFocusPlanMinutes(resolvedMinutes)
        gameState.abyssModeEnabled = true
        showAbyssModeSetupSheet = false

        if flow != .main { flow = .main }
        showExpeditionTaskListPage = false
        loadTasksIfNeeded()
        ensureDisplayableMainLineTask()
        let resolvedId = taskId.trimmingCharacters(in: .whitespacesAndNewlines)
        let selectedTask = activeTasks.first(where: { $0.id == resolvedId })
            ?? expeditionReplicaMainTask
            ?? activeTasks.first
        abyssPendingFocusTaskId = selectedTask?.id
        if let selectedTask {
            registerConfirmedTodayActionCommitment(for: selectedTask)
            deepFocusHandedOffToBeachFocus = false
        }
        let rawTitle = selectedTask?.name.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let fallbackTitle = expeditionReplicaMainTask?.name.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let title = !rawTitle.isEmpty
            ? rawTitle
            : (!fallbackTitle.isEmpty ? fallbackTitle : "修复1条AI测试案例")
        // 先关掉设置 sheet，再 present 深渊全屏，避免同帧双模态冲突。
        // 时长/押注写入 launch 快照，倒计时页「预计时间」与设置页选定时长一致。
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            self.presentDeepFocusFlow(
                taskTitle: title,
                minutes: resolvedMinutes,
                crystalMode: .abyss,
                crystalStake: stake
            )
        }
    }

    private func focusStepIslandLabel(for task: ActionTaskItem) -> String {
        let raw = actionTaskDomainTitle(task)
        if raw.hasSuffix("岛") { return raw }
        return "\(raw)岛"
    }

    private func focusStepTaskScopeLabel(for task: ActionTaskItem) -> String {
        let name = task.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty { return "当前任务" }
        return name.count > 12 ? String(name.prefix(12)) + "…" : name
    }

    private func focusStepCoinReward(forMinutes minutes: Int) -> Int {
        max(10, minutes * 4)
    }

    private func focusStepCreditedCoinsKey(taskId: String) -> String {
        "focus_step_coins_credited_v1_\(taskId)"
    }

    private func loadFocusStepCreditedIndices(taskId: String) -> Set<Int> {
        let stored = UserDefaults.standard.array(forKey: focusStepCreditedCoinsKey(taskId: taskId)) as? [Int] ?? []
        return Set(stored)
    }

    private func markFocusStepCoinCredited(taskId: String, stepIndex: Int) {
        var credited = loadFocusStepCreditedIndices(taskId: taskId)
        credited.insert(stepIndex)
        UserDefaults.standard.set(Array(credited).sorted(), forKey: focusStepCreditedCoinsKey(taskId: taskId))
    }

    /// 已完成步骤补发金币（每步仅一次），避免动画中断或页面刷新导致漏记。
    private func reconcileFocusStepCoinCredits(taskId: String) {
        guard let payload = ActionSOPAssistPersistence.load(taskId: taskId) else { return }
        var credited = loadFocusStepCreditedIndices(taskId: taskId)
        var didCredit = false
        for (idx, step) in payload.steps.enumerated() where step.status == .done {
            guard credited.insert(idx).inserted else { continue }
            totalCoins += focusStepCoinReward(forMinutes: step.durationMinutes)
            markFocusStepCoinCredited(taskId: taskId, stepIndex: idx)
            didCredit = true
        }
        if didCredit {
            focusStepStatusesRevision += 1
        }
    }

    private func creditFocusStepCompletion(taskId: String, stepIndex: Int, durationMinutes: Int) {
        var credited = loadFocusStepCreditedIndices(taskId: taskId)
        guard credited.insert(stepIndex).inserted else { return }
        totalCoins += focusStepCoinReward(forMinutes: durationMinutes)
        markFocusStepCoinCredited(taskId: taskId, stepIndex: stepIndex)
    }

    private func focusStepAttachedCardStepTitles(for task: ActionTaskItem) -> [String] {
        (task.attachedCardSteps ?? [])
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    /// 从最新 SOP 草稿刷新沙滩步进页快照，避免「查看步骤」改完后专注页仍显示旧清单。
    private func refreshFocusStepEntryPresentation(taskId: String) {
        ensureActiveSOPAssistStepForFocus(taskId: taskId)
        if let idx = tasks.firstIndex(where: { $0.id == taskId }) {
            focusEntryTask = tasks[idx]
        }
        focusStepStatusesRevision += 1
        focusStepUIRefreshToken += 1
    }

    private func focusStepDisplayContext(taskId: String, task: ActionTaskItem) -> ActionFocusStepDisplayContext {
        if let payload = ActionSOPAssistPersistence.load(taskId: taskId),
           !payload.steps.isEmpty {
            let steps = payload.steps
            let activeIdx = steps.firstIndex(where: { $0.status == .active })
                ?? steps.firstIndex(where: { $0.status != .done })
                ?? 0
            let mins = min(
                assistSOPStepMinuteRange.upperBound,
                max(assistSOPStepMinuteRange.lowerBound, steps[activeIdx].durationMinutes)
            )
            return ActionFocusStepDisplayContext(
                stepTitle: steps[activeIdx].title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    ? task.name
                    : steps[activeIdx].title,
                stepIndex: activeIdx + 1,
                totalSteps: steps.count,
                stepMinutes: mins,
                stepStatuses: steps.map(\.status),
                stepTitles: steps.map(\.title),
                hasDetailedSteps: payload.detailedSOPWorkspaceUnlocked,
                islandLabel: focusStepIslandLabel(for: task),
                taskScopeLabel: focusStepTaskScopeLabel(for: task),
                stepCoinRewards: steps.map { focusStepCoinReward(forMinutes: $0.durationMinutes) },
                routeStages: ActionFocusStepDisplayContext.buildRouteStages(
                    stages: payload.stages,
                    stageIDs: payload.stageIDs,
                    steps: steps,
                    fallbackMinutes: mins
                )
            )
        }

        let fallbackMinutes = normalizedTaskMinutes(task.estimatedMinutes)
        let attachedTitles = focusStepAttachedCardStepTitles(for: task)
        if !attachedTitles.isEmpty {
            let credited = loadFocusStepCreditedIndices(taskId: taskId)
            let activeIdx = attachedTitles.indices.first(where: { !credited.contains($0) })
                ?? max(0, attachedTitles.count - 1)
            let atomSteps = attachedTitles.enumerated().map { idx, title in
                SOPAssistAtomStep(
                    title: title,
                    durationMinutes: fallbackMinutes,
                    status: credited.contains(idx) ? .done : (idx == activeIdx ? .active : .todo)
                )
            }
            let mins = min(
                assistSOPStepMinuteRange.upperBound,
                max(assistSOPStepMinuteRange.lowerBound, fallbackMinutes)
            )
            return ActionFocusStepDisplayContext(
                stepTitle: attachedTitles[activeIdx],
                stepIndex: activeIdx + 1,
                totalSteps: attachedTitles.count,
                stepMinutes: mins,
                stepStatuses: atomSteps.map(\.status),
                stepTitles: attachedTitles,
                hasDetailedSteps: true,
                islandLabel: focusStepIslandLabel(for: task),
                taskScopeLabel: focusStepTaskScopeLabel(for: task),
                stepCoinRewards: atomSteps.map { focusStepCoinReward(forMinutes: $0.durationMinutes) },
                routeStages: ActionFocusStepDisplayContext.buildRouteStages(
                    stages: [],
                    stageIDs: [],
                    steps: atomSteps,
                    fallbackMinutes: mins
                )
            )
        }

        let fallbackTitle = task.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "当前任务" : task.name
        let credited = loadFocusStepCreditedIndices(taskId: taskId)
        let fallbackStep = SOPAssistAtomStep(
            title: fallbackTitle,
            durationMinutes: fallbackMinutes,
            status: credited.contains(0) ? .done : .active
        )
        return ActionFocusStepDisplayContext(
            stepTitle: fallbackTitle,
            stepIndex: 1,
            totalSteps: 1,
            stepMinutes: fallbackMinutes,
            stepStatuses: [fallbackStep.status],
            stepTitles: [fallbackTitle],
            hasDetailedSteps: false,
            islandLabel: focusStepIslandLabel(for: task),
            taskScopeLabel: focusStepTaskScopeLabel(for: task),
            stepCoinRewards: [focusStepCoinReward(forMinutes: fallbackMinutes)],
            routeStages: ActionFocusStepDisplayContext.buildRouteStages(
                stages: [],
                stageIDs: [],
                steps: [fallbackStep],
                fallbackMinutes: fallbackMinutes
            )
        )
    }

    private func focusStepMapDisplayContext(taskId: String, task: ActionTaskItem) -> ActionFocusStepMapDisplayContext {
        let snap = expeditionBlueprint.snapshot(for: task.source)
        let levels = snap.generatedLevels.sorted { $0.order < $1.order }
        let chapterTotal = max(8, levels.count)

        var completedLevels = 0
        for level in levels {
            let levelTaskId = expeditionLevelTaskId(source: task.source, order: level.order)
            if tasks.first(where: { $0.id == levelTaskId })?.status == .completed {
                completedLevels += 1
            }
        }

        let activeLevelOrder = levels.first { level in
            let levelTaskId = expeditionLevelTaskId(source: task.source, order: level.order)
            return tasks.first(where: { $0.id == levelTaskId })?.status != .completed
        }?.order ?? ((levels.last?.order ?? 0) + 1)

        let displayLevels: [ExpeditionGeneratedLevel] = {
            if levels.isEmpty {
                return (1 ... 4).map {
                    ExpeditionGeneratedLevel(
                        order: $0,
                        title: "第\($0)关",
                        detail: "",
                        estimatedMinutes: 15,
                        milestoneSteps: nil
                    )
                }
            }
            return Array(levels.prefix(4))
        }()

        var nodes: [ActionFocusMapLevelNode] = displayLevels.map { level in
            let levelTaskId = expeditionLevelTaskId(source: task.source, order: level.order)
            let status = tasks.first(where: { $0.id == levelTaskId })?.status
            let state: ActionFocusMapLevelState
            if status == .completed {
                state = .completed
            } else if level.order == activeLevelOrder {
                state = .active
            } else {
                state = .upcoming
            }
            return ActionFocusMapLevelNode(order: level.order, state: state)
        }
        nodes.append(ActionFocusMapLevelNode(order: 99, state: .lockedSideQuest))

        let subtitleRaw = snap.ultimateGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        let chapterSubtitle = subtitleRaw.isEmpty ? "打造你的第一款产品" : subtitleRaw

        let calendar = Calendar.current
        let endOfDay = calendar.startOfDay(for: Date()).addingTimeInterval(86400)
        let remaining = max(0, Int(endOfDay.timeIntervalSinceNow))

        return ActionFocusStepMapDisplayContext(
            chapterSubtitle: chapterSubtitle.count > 24 ? String(chapterSubtitle.prefix(24)) + "…" : chapterSubtitle,
            chapterCompleted: min(completedLevels, chapterTotal),
            chapterTotal: chapterTotal,
            levelNodes: nodes,
            expeditionRemainingSeconds: remaining
        )
    }

    /// 插旗动画约 1.05s 落定后再刷新 UI，使 `stepStatuses` 变为 `.done` 并与插旗状态无缝衔接。
    private func scheduleFocusStepUIRefreshAfterFlagAnimation() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.05) {
            focusStepUIRefreshToken += 1
            focusStepStatusesRevision += 1
        }
    }

    /// 各步均已插旗领币或持久化已全部 `.done` 时，对齐持久化并刷新步进页 context。
    private func syncFocusStepCompletionState(taskId: String, task: ActionTaskItem) {
        if let payload = ActionSOPAssistPersistence.load(taskId: taskId), !payload.steps.isEmpty {
            let credited = loadFocusStepCreditedIndices(taskId: taskId)
            let allCredited = payload.steps.indices.allSatisfy { credited.contains($0) }
            let allDone = payload.steps.allSatisfy { $0.status == .done }
            guard allDone || allCredited else { return }
        } else {
            guard loadFocusStepCreditedIndices(taskId: taskId).contains(0) else { return }
        }
        reconcileFocusStepPersistenceAllDoneIfNeeded(taskId: taskId, task: task)
        forceFocusStepsPersistedDoneFromCredits(taskId: taskId)
    }

    /// 沙滩专注页：标记某步已完成并插旗；停留在步进页，由用户点「进入结算」进入结算链。
    private func completeFocusEntryStep(taskId: String, stepIndex: Int, sessionElapsedSeconds: Int) {
        guard stepIndex >= 0 else { return }
        markActiveCommitmentFormallyStarted()

        guard var payload = ActionSOPAssistPersistence.load(taskId: taskId),
              stepIndex < payload.steps.count
        else {
            guard stepIndex == 0,
                  let task = tasks.first(where: { $0.id == taskId })
                    ?? focusEntryTask
                    ?? (activeTaskID == taskId ? activeTask : nil)
            else { return }
            let mins = max(1, normalizedTaskMinutes(task.estimatedMinutes))
            creditFocusStepCompletion(taskId: taskId, stepIndex: 0, durationMinutes: mins)
            syncFocusStepCompletionState(taskId: taskId, task: task)
            scheduleFocusStepUIRefreshAfterFlagAnimation()
            return
        }

        for i in payload.steps.indices where payload.steps[i].status == .active {
            payload.steps[i].status = .todo
        }
        let completedStep = payload.steps[stepIndex]
        payload.steps[stepIndex].status = .done

        if let nextIdx = payload.steps.indices.first(where: { payload.steps[$0].status != .done }) {
            payload.steps[nextIdx].status = .active
        }
        ActionSOPAssistPersistence.save(taskId: taskId, payload)
        creditFocusStepCompletion(
            taskId: taskId,
            stepIndex: stepIndex,
            durationMinutes: completedStep.durationMinutes
        )
        focusStepStatusesRevision += 1

        let taskForSync = tasks.first(where: { $0.id == taskId })
            ?? focusEntryTask
            ?? (activeTaskID == taskId ? activeTask : nil)
        if let taskForSync {
            syncFocusStepCompletionState(taskId: taskId, task: taskForSync)
        }
        scheduleFocusStepUIRefreshAfterFlagAnimation()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.45) {
            let resolvedTaskId = activeTaskID ?? focusEntryTask?.id
            guard resolvedTaskId == taskId,
                  tasks.contains(where: { $0.id == taskId })
            else { return }
            guard let idx = tasks.firstIndex(where: { $0.id == taskId }) else { return }
            let planMinutes = max(1, normalizedTaskMinutes(completedStep.durationMinutes))
            let planSecs = planMinutes * 60
            let secs = max(max(0, sessionElapsedSeconds), min(planSecs, planSecs / 4))
            tasks[idx].actualSeconds = (tasks[idx].actualSeconds ?? 0) + secs
            if tasks[idx].status == .pending, secs > 0 {
                tasks[idx].status = .inProgress
            }
            persistTasks()
        }
    }

    /// 步进页 UI 判定全部完成（插旗 / 领币 / 持久化 `.done` 任一满足即可）。
    private func focusStepUIReportsAllComplete(taskId: String, task: ActionTaskItem) -> Bool {
        let ctx = focusStepDisplayContext(taskId: taskId, task: task)
        guard ctx.totalSteps > 0 else { return false }
        let credited = loadFocusStepCreditedIndices(taskId: taskId)
        let allCredited = (0 ..< ctx.totalSteps).allSatisfy { credited.contains($0) }
        let allDoneStatuses = ctx.stepStatuses.count >= ctx.totalSteps
            && ctx.stepStatuses.prefix(ctx.totalSteps).allSatisfy { $0 == .done }
        return allDoneStatuses || allCredited
    }

    /// 是否应把「离开步进页」视为成功结算（今日计划已全部完成）。
    private func focusSessionReadyForSuccessSettlement(taskId: String) -> Bool {
        if let task = tasks.first(where: { $0.id == taskId })
            ?? focusEntryTask
            ?? (activeTaskID == taskId ? activeTask : nil)
        {
            if focusStepUIReportsAllComplete(taskId: taskId, task: task) {
                return true
            }
        }
        if let payload = ActionSOPAssistPersistence.load(taskId: taskId),
           !payload.steps.isEmpty,
           payload.steps.allSatisfy({ $0.status == .done })
        {
            return true
        }
        return victoryAllChecklistStepsComplete
    }

    /// 步进页已全部点亮时，将持久化清单步骤统一写为 `.done`（避免点击进入结算无响应）。
    private func forceAllFocusStepsDoneInPersistence(taskId: String) {
        guard var payload = ActionSOPAssistPersistence.load(taskId: taskId),
              !payload.steps.isEmpty
        else { return }
        guard !payload.steps.allSatisfy({ $0.status == .done }) else { return }
        for i in payload.steps.indices {
            payload.steps[i].status = .done
        }
        ActionSOPAssistPersistence.save(taskId: taskId, payload)
        focusStepStatusesRevision += 1
        focusStepUIRefreshToken += 1
    }

    private func makeRecoveredFocusStepSettlementTask(taskId: String) -> ActionTaskItem? {
        guard let payload = ActionSOPAssistPersistence.load(taskId: taskId),
              !payload.steps.isEmpty
        else { return nil }

        let stepTitles = payload.steps
            .map { $0.title.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let taskName = stepTitles.first ?? "完成当前清单"
        let totalMinutes = payload.steps.reduce(0) { partial, step in
            partial + max(1, normalizedTaskMinutes(step.durationMinutes))
        }

        return ActionTaskItem(
            id: taskId,
            type: .mainLine,
            source: .taskBreakdown,
            sourceTitle: "专注清单",
            sourceInsight: "已完成全部步骤",
            mainLineGoalTitle: "今日第一步",
            completionStandard: "完成全部 \(payload.steps.count) 项清单",
            name: taskName,
            estimatedMinutes: max(1, totalMinutes),
            actualSeconds: nil,
            illustration: ActionPic.taskSkill,
            status: .inProgress,
            difficulty: 2,
            attachedCardName: nil,
            attachedCardSteps: stepTitles,
            attachedMonsterId: nil,
            attachedModuleTag: "专注清单"
        )
    }

    private func ensureFocusStepSettlementTaskInPool(taskId: String, fallbackTask: ActionTaskItem? = nil) -> Int? {
        if let idx = tasks.firstIndex(where: { $0.id == taskId }) {
            return idx
        }

        let recovered = [fallbackTask, focusEntryTask, expeditionReplicaMainTask]
            .compactMap { $0 }
            .first(where: { $0.id == taskId })
            ?? makeRecoveredFocusStepSettlementTask(taskId: taskId)
        guard var snapshot = recovered else {
            print("[ActionPageLayout] enterFocusStepSettlementManually missing task taskId=\(taskId)")
            return nil
        }

        snapshot.status = .inProgress
        tasks.append(snapshot)
        focusEntryTask = snapshot
        activeTaskID = snapshot.id
        print("[ActionPageLayout] enterFocusStepSettlementManually recovered snapshot taskId=\(taskId)")
        if snapshot.attachedModuleTag == "专注清单" {
            print("[ActionPageLayout] enterFocusStepSettlementManually recovered persisted SOP task taskId=\(taskId)")
        }
        return tasks.indices.last
    }

    /// 全部步骤插旗完成后，由用户手动点击进入结算链。
    private func enterFocusStepSettlementManually(taskId: String, sessionElapsedSeconds: Int, fallbackTask: ActionTaskItem? = nil) {
        guard let idx = ensureFocusStepSettlementTaskInPool(taskId: taskId, fallbackTask: fallbackTask) else { return }
        let task = tasks[idx]
        activeTaskID = taskId
        elapsedSeconds = max(elapsedSeconds, sessionElapsedSeconds)
        markActiveCommitmentFormallyStarted()

        if tasks[idx].status == .completed {
            victoryAllChecklistStepsComplete = true
            presentVictoryForAlreadyCompletedFocusStep(taskIndex: idx, focusMicroTitle: "全部清单")
            return
        }

        reconcileFocusStepPersistenceAllDoneIfNeeded(taskId: taskId, task: task)
        forceFocusStepsPersistedDoneFromCredits(taskId: taskId)

        let ctx = focusStepDisplayContext(taskId: taskId, task: task)

        forceAllFocusStepsDoneInPersistence(taskId: taskId)
        reconcileFocusStepPersistenceAllDoneIfNeeded(taskId: taskId, task: task)
        forceFocusStepsPersistedDoneFromCredits(taskId: taskId)

        if !ctx.hasDetailedSteps,
           loadFocusStepCreditedIndices(taskId: taskId).contains(0)
           || focusStepUIReportsAllComplete(taskId: taskId, task: task)
        {
            finalizeFocusStepEntrySessionComplete(
                taskId: taskId,
                segmentElapsedSeconds: max(1, sessionElapsedSeconds),
                completedStepMinutes: ctx.stepMinutes
            )
            return
        }

        if let payload = ActionSOPAssistPersistence.load(taskId: taskId),
           !payload.steps.isEmpty,
           payload.steps.allSatisfy({ $0.status == .done })
        {
            let lastDone = payload.steps.last(where: { $0.status == .done })
            finalizeFocusStepEntrySessionComplete(
                taskId: taskId,
                segmentElapsedSeconds: max(1, sessionElapsedSeconds),
                completedStepMinutes: lastDone?.durationMinutes ?? committedFocusPlanMinutes
            )
            return
        }

        finalizeFocusStepEntrySessionComplete(
            taskId: taskId,
            segmentElapsedSeconds: max(1, sessionElapsedSeconds),
            completedStepMinutes: ctx.stepMinutes
        )
    }

    /// 沙滩步进 UI 已全部点亮但持久化未同步为 `.done` 时，对齐后再允许进入结算。
    private func reconcileFocusStepPersistenceAllDoneIfNeeded(taskId: String, task: ActionTaskItem) {
        guard var payload = ActionSOPAssistPersistence.load(taskId: taskId),
              !payload.steps.isEmpty,
              !payload.steps.allSatisfy({ $0.status == .done })
        else { return }

        let ctx = focusStepDisplayContext(taskId: taskId, task: task)
        let uiAllDone = ctx.totalSteps > 0
            && ctx.stepStatuses.count >= ctx.totalSteps
            && ctx.stepStatuses.prefix(ctx.totalSteps).allSatisfy { $0 == .done }
        let credited = loadFocusStepCreditedIndices(taskId: taskId)
        let allCredited = payload.steps.indices.allSatisfy { credited.contains($0) }
        guard uiAllDone || allCredited else { return }

        for i in payload.steps.indices {
            payload.steps[i].status = .done
        }
        ActionSOPAssistPersistence.save(taskId: taskId, payload)
        focusStepStatusesRevision += 1
        focusStepUIRefreshToken += 1
    }

    /// 清单步进页：各步已插旗领币但持久化仍有个别未 `.done` 时，对齐后再允许进入结算。
    private func forceFocusStepsPersistedDoneFromCredits(taskId: String) {
        guard var payload = ActionSOPAssistPersistence.load(taskId: taskId),
              !payload.steps.isEmpty,
              !payload.steps.allSatisfy({ $0.status == .done })
        else { return }

        let credited = loadFocusStepCreditedIndices(taskId: taskId)
        guard payload.steps.indices.allSatisfy({ credited.contains($0) }) else { return }

        for i in payload.steps.indices {
            payload.steps[i].status = .done
        }
        ActionSOPAssistPersistence.save(taskId: taskId, payload)
        focusStepStatusesRevision += 1
    }

    private func openFocusDifficultyChat(taskId: String, stepIndex: Int, task: ActionTaskItem) {
        focusDifficultyStepIndex = max(0, stepIndex)
        activeTaskID = taskId
        sopHelpReturnFlow = .focusStepEntry
        if let payload = ActionSOPAssistPersistence.load(taskId: taskId) {
            focusDifficultyCoachMessages = payload.coachMessages
        } else {
            focusDifficultyCoachMessages = []
        }
        focusDifficultyComposer = ""
        focusDifficultyIsSolving = false
        focusDifficultyIsConverting = false
        focusDifficultyConvertError = nil
        /// 步进页已在 `fullScreenCover` 中，不能再嵌套一层；切到 `.focusDifficultyChat` 全屏对话。
        showFocusStepEntryCover = false
        flow = .focusDifficultyChat
        syncBottomBarVisibilityForActionFlow()
    }

    /// 步进页内子步骤专注倒计时结束：回到步进页，不逐步进入结算。
    private func resumeFocusStepEntryAfterTimedStepFocus(taskId: String) {
        focusTimerSessionMode = .wholeTask
        activeTaskID = taskId
        remainingSeconds = 0
        isPaused = false
        battleEnteredBackgroundAt = nil
        showFocusBackgroundInterruptOverlay = false
        showAbyssDepthInterruptOverlay = false
        focusSessionSuppressCompetitiveForBackgroundAway = false
        focusSessionIsBeginnerExpedition = false
        focusAbyssEngagedForSession = false
        focusAbyssCumulativeFailActivated = false
        FocusEngine.endAbyssSession()
        abyssNotifyLeftDedicatedFocusSurface()
        focusStepStatusesRevision += 1
        flow = .focusStepEntry
        showFocusStepEntryCover = true
        focusStepUIRefreshToken += 1
        syncBottomBarVisibilityForActionFlow()
    }

    private func persistFocusCoachMessages(taskId: String) {
        guard var payload = ActionSOPAssistPersistence.load(taskId: taskId) else { return }
        payload.coachMessages = focusDifficultyCoachMessages
        ActionSOPAssistPersistence.save(taskId: taskId, payload)
    }

    private func focusCoachStepContext(taskId: String, stepIndex: Int, task: ActionTaskItem) -> (oneBased: Int, total: Int, title: String) {
        if let payload = ActionSOPAssistPersistence.load(taskId: taskId), !payload.steps.isEmpty {
            let idx = min(max(0, stepIndex), payload.steps.count - 1)
            return (idx + 1, payload.steps.count, payload.steps[idx].title)
        }
        let ctx = focusStepDisplayContext(taskId: taskId, task: task)
        let title = stepIndex < ctx.stepTitles.count ? ctx.stepTitles[stepIndex] : ctx.stepTitle
        return (stepIndex + 1, max(1, ctx.totalSteps), title)
    }

    private func submitFocusDifficultyFromComposer(task: ActionTaskItem, taskId: String) {
        let trimmed = focusDifficultyComposer.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !focusDifficultyIsSolving, !focusDifficultyIsConverting else { return }
        focusDifficultyComposer = ""
        focusDifficultyCoachMessages.append(DifficultCoachChatMessage(role: .user, content: trimmed))
        persistFocusCoachMessages(taskId: taskId)
        Task { await runFocusCoachStreamingTurn(task: task, taskId: taskId) }
    }

    private func runFocusCoachStreamingTurn(task: ActionTaskItem, taskId: String) async {
        guard let lastUser = focusDifficultyCoachMessages.last, lastUser.role == .user else { return }
        let prior = Array(focusDifficultyCoachMessages.dropLast())
        let payload = ActionSOPAssistPersistence.load(taskId: taskId)
        let stages = payload?.stages ?? []
        let stepTitles = payload?.steps.map(\.title) ?? focusStepDisplayContext(taskId: taskId, task: task).stepTitles
        let ctx = focusCoachStepContext(taskId: taskId, stepIndex: focusDifficultyStepIndex, task: task)
        let taskName = task.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "当前任务" : task.name

        await MainActor.run { focusDifficultyIsSolving = true }

        var accumulated = ""
        do {
            try await SOPGenerator.solveProblemStreaming(
                userMessage: lastUser.content,
                taskName: taskName,
                stages: stages,
                stepTitles: stepTitles,
                currentStepOneBased: ctx.oneBased,
                totalSteps: ctx.total,
                currentStepTitle: ctx.title,
                priorVisibleMessages: prior,
                onChunk: { piece in
                    accumulated += piece
                }
            )
            let reply = accumulated.trimmingCharacters(in: .whitespacesAndNewlines)
            await MainActor.run {
                focusDifficultyCoachMessages.append(
                    DifficultCoachChatMessage(
                        role: .assistant,
                        content: reply.isEmpty ? "（暂无回复，请稍后再试或重述困难。）" : reply
                    )
                )
                persistFocusCoachMessages(taskId: taskId)
            }
        } catch {
            await MainActor.run {
                focusDifficultyCoachMessages.append(
                    DifficultCoachChatMessage(role: .assistant, content: "（请求失败）\(error.localizedDescription)")
                )
                persistFocusCoachMessages(taskId: taskId)
            }
        }
        await MainActor.run { focusDifficultyIsSolving = false }
    }

    private func convertFocusCoachTranscriptIntoSteps(taskId: String, task: ActionTaskItem) {
        guard !focusDifficultyCoachMessages.isEmpty else { return }
        focusDifficultyIsConverting = true
        focusDifficultyConvertError = nil
        let taskLabel = task.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "当前任务" : task.name
        let payload = ActionSOPAssistPersistence.load(taskId: taskId)
        let workflowStages: [SOPAssistStageDescriptor] = (payload?.stages ?? []).enumerated().map { idx, name in
            let sid: String = {
                if let payload, idx < payload.stageIDs.count {
                    let raw = payload.stageIDs[idx].trimmingCharacters(in: .whitespacesAndNewlines)
                    if !raw.isEmpty { return raw }
                }
                return "stage-\(idx + 1)"
            }()
            return SOPAssistStageDescriptor(id: sid, name: name)
        }

        Task {
            do {
                let extraction = try await SOPGenerator.coachDialogToAssistSteps(
                    messages: focusDifficultyCoachMessages,
                    taskName: taskLabel,
                    workflowStages: workflowStages
                )
                await MainActor.run {
                    mergeFocusCoachDerivedAssistSteps(
                        taskId: taskId,
                        atoms: extraction.steps,
                        replacementStages: extraction.replacementStages
                    )
                    focusDifficultyIsConverting = false
                    flow = .focusStepEntry
                    showFocusStepEntryCover = true
                    focusStepUIRefreshToken += 1
                    syncBottomBarVisibilityForActionFlow()
                }
            } catch {
                await MainActor.run {
                    focusDifficultyConvertError = error.localizedDescription
                    focusDifficultyIsConverting = false
                }
            }
        }
    }

    private func mergeFocusCoachDerivedAssistSteps(
        taskId: String,
        atoms: [SOPAssistAtomStep],
        replacementStages: [SOPAssistStageDescriptor]?
    ) {
        guard !atoms.isEmpty else { return }
        guard var payload = ActionSOPAssistPersistence.load(taskId: taskId) else { return }

        if let rep = replacementStages, !rep.isEmpty, payload.stages.isEmpty {
            payload.stages = rep.map(\.name)
            payload.stageIDs = rep.map(\.id)
            payload.selectedStageFilterIndex = min(payload.selectedStageFilterIndex, max(0, payload.stages.count - 1))
        }
        if payload.stages.isEmpty {
            payload.stages = SOPGenerator.defaultProfessionalStagesForAssist
            payload.stageIDs = payload.stages.enumerated().map { "fallback-\($0.offset + 1)" }
        }

        var existingTitles = Set(payload.steps.map { $0.title.trimmingCharacters(in: .whitespacesAndNewlines) })
        var toInsert: [SOPAssistAtomStep] = []
        for raw in atoms {
            let t = raw.title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !t.isEmpty, !existingTitles.contains(t) else { continue }
            existingTitles.insert(t)
            let mins = min(
                assistSOPStepMinuteRange.upperBound,
                max(assistSOPStepMinuteRange.lowerBound, raw.durationMinutes)
            )
            let sid = raw.belongsToStageID?.trimmingCharacters(in: .whitespacesAndNewlines)
            let validStageID = (sid?.isEmpty == false && payload.stageIDs.contains(sid!)) ? sid! : (payload.stageIDs.first ?? "")
            let stageIndex = max(0, payload.stageIDs.firstIndex(of: validStageID) ?? 0)
            let snap = payload.stages[min(stageIndex, max(0, payload.stages.count - 1))]
            toInsert.append(
                SOPAssistAtomStep(
                    id: UUID().uuidString,
                    title: t,
                    durationMinutes: mins,
                    status: .todo,
                    isFromDialogue: true,
                    belongsToStageName: snap,
                    belongsToStageID: validStageID
                )
            )
        }
        guard !toInsert.isEmpty else { return }

        for row in toInsert {
            let si: Int = {
                let sid = row.belongsToStageID?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                if let hit = payload.stageIDs.firstIndex(of: sid) { return hit }
                return min(max(0, payload.selectedStageFilterIndex), max(0, payload.stages.count - 1))
            }()
            if let anchor = payload.steps.lastIndex(where: {
                let stepSid = $0.belongsToStageID?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                if !stepSid.isEmpty, let hit = payload.stageIDs.firstIndex(of: stepSid) { return hit == si }
                let stepName = $0.belongsToStageName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                return stepName == payload.stages[si]
            }) {
                payload.steps.insert(row, at: anchor + 1)
            } else {
                payload.steps.append(row)
            }
        }

        if !payload.steps.contains(where: { $0.status == .active }) {
            if let j = payload.steps.firstIndex(where: { $0.status != .done }) {
                for i in payload.steps.indices where payload.steps[i].status != .done {
                    payload.steps[i].status = (i == j) ? .active : .todo
                }
            }
        }

        payload.detailedSOPWorkspaceUnlocked = true
        payload.coachMessages = focusDifficultyCoachMessages
        ActionSOPAssistPersistence.save(taskId: taskId, payload)
    }

    /// 进入专注入口前：若无进行中子步，则激活第一条未完成子步。
    private func ensureActiveSOPAssistStepForFocus(taskId: String) {
        guard var payload = ActionSOPAssistPersistence.load(taskId: taskId),
              payload.detailedSOPWorkspaceUnlocked,
              !payload.steps.isEmpty else { return }
        if payload.steps.contains(where: { $0.status == .active }) { return }
        guard let next = payload.steps.firstIndex(where: { $0.status != .done }) else { return }
        for i in payload.steps.indices where payload.steps[i].status != .done {
            payload.steps[i].status = (i == next) ? .active : .todo
        }
        ActionSOPAssistPersistence.save(taskId: taskId, payload)
    }

    private func beginFocusFromStepEntryPage() {
        guard let taskId = activeTaskID, let task = activeTask else {
            flow = .main
            return
        }
        let ctx = focusStepDisplayContext(taskId: taskId, task: task)
        showFocusStepEntryCover = false
        syncBottomBarVisibilityForActionFlow()
        if ctx.hasDetailedSteps {
            covenantPendingMinutes = ctx.stepMinutes
            covenantSourceFromSOPHelp = true
            sopHelpReturnFlow = .focusStepEntry
            flow = .covenant
            return
        }

        focusTimerSessionMode = .wholeTask
        covenantSourceFromSOPHelp = false
        pendingFocusMinutesChoice = ctx.stepMinutes
        committedFocusPlanMinutes = ctx.stepMinutes
        focusSessionAwaitingSetup = true
        flow = .battle
    }

    private func postInsightFocusStepCompletedIfNeeded() {
        guard let ctx = insightFocusCompletionContext else { return }
        let actualMinutes = max(1, Int((Double(max(0, elapsedSeconds)) / 60.0).rounded()))
        if !ctx.moduleName.isEmpty, !ctx.stepTitle.isEmpty {
            var dict = CognitionViewModel.loadModuleCompletionsDict()
            let key = CognitionViewModel.moduleCompletionKey(moduleName: ctx.moduleName, stepText: ctx.stepTitle)
            var steps = Set(dict[ctx.monsterId] ?? [])
            steps.insert(key)
            dict[ctx.monsterId] = Array(steps)
            CognitionViewModel.saveModuleCompletionsDict(dict)
        }
        NotificationCenter.default.post(name: .insightSOPModuleStepCompleted, object: ctx.monsterId)
        NotificationCenter.default.post(
            name: .insightActionFocusStepCompleted,
            object: [
                "monsterId": ctx.monsterId,
                "moduleName": ctx.moduleName,
                "stepTitle": ctx.stepTitle,
                "plannedMinutes": ctx.plannedMinutes,
                "actualMinutes": actualMinutes,
                "sopRowId": ctx.sopRowId ?? "",
            ] as [String: Any]
        )
    }

    private func focusMicroTitleForVictory(taskId: String, preferredStepIndex: Int? = nil) -> String? {
        guard let payload = ActionSOPAssistPersistence.load(taskId: taskId) else { return nil }
        if let idx = preferredStepIndex, payload.steps.indices.contains(idx) {
            let t = payload.steps[idx].title.trimmingCharacters(in: .whitespacesAndNewlines)
            if !t.isEmpty { return t }
        }
        if let done = payload.steps.last(where: { $0.status == .done }) {
            let t = done.title.trimmingCharacters(in: .whitespacesAndNewlines)
            if !t.isEmpty { return t }
        }
        return nil
    }

    private func applyVictoryEconomyForTask(at idx: Int, grantTaskBaseXP: Bool = true) {
        let taskType = tasks[idx].type
        let comboMultiplier = 1.0 + Double(elapsedSeconds / 600) * 0.1
        let secs = max(0, elapsedSeconds)
        let baseXP = xpReward(taskType: taskType)
        let privilege = privileges(forRankIndex: gameState.rankIndex, accumulatedActiveDays: gameState.accumulatedActiveDays)
        victoryFocusElapsedSeconds = secs
        victoryComboMultiplier = comboMultiplier
        let crystalSettlement = FocusCrystalRewardRules.settle(
            mode: focusAbyssEngagedForSession ? .abyss : .normal,
            minutes: committedFocusPlanMinutes,
            completed: !focusAbyssCumulativeFailActivated,
            abyssStakeOverride: focusAbyssEngagedForSession ? covenantStake : nil
        )
        victorySessionCoinsEarned = crystalSettlement.crystalDelta
        let taskBurstXp = grantTaskBaseXP
            ? Int(Double(baseXP) * comboMultiplier * privilege.xpMultiplier)
            : 0
        let xpBurstTotal = taskBurstXp + secs
        victorySessionXpBurst = secs
        victoryLootSettlementXpBurst = xpBurstTotal
        totalXP += xpBurstTotal
        totalCoins = max(0, totalCoins + crystalSettlement.crystalDelta)
        competitiveSettlementResult = gameState.settleCompetitiveScoreFromTaskCompletion(
            taskType: taskType,
            elapsedSeconds: elapsedSeconds,
            taskDifficulty: tasks[idx].difficulty,
            suppressCompetitivePointsForBackgroundAway: focusSessionSuppressCompetitiveForBackgroundAway,
            abyssCumulativeDepthForfeit: focusAbyssCumulativeFailActivated
        )
        gameState.recordEngagementForHighRankDecayWatch()
    }

    private func presentVictoryForFocusSession(
        taskIndex idx: Int,
        focusMicroTitle: String?,
        resumeFlow: Flow,
        blueprintHonorLines: [String]? = nil,
        grantTaskBaseXP: Bool = false
    ) {
        guard tasks.indices.contains(idx) else {
            flow = .main
            return
        }
        let settledTask = tasks[idx]
        applyVictoryEconomyForTask(at: idx, grantTaskBaseXP: grantTaskBaseXP)
        victoryTaskPopupSummary = makeActionTaskLivePopupSummary(
            task: settledTask,
            plannedMinutes: committedFocusPlanMinutes,
            elapsedSeconds: elapsedSeconds,
            settlementResult: competitiveSettlementResult,
            blueprintHonorLines: blueprintHonorLines,
            focusCompletedMicroTitle: focusMicroTitle
        )
        victoryLootCardLabels = makeVictoryLootCardLabels(for: settledTask, focusStepTitle: focusMicroTitle)
        victoryResumeFlow = resumeFlow
        victoryAllChecklistStepsComplete = false
        pickedCardIndex = nil
        abyssNotifyLeftDedicatedFocusSurface()
        prepareVictorySettlementChromeForPresentation()
        flow = .victory
        reassertActionOverlayChromeAfterPresentation()
        if showFocusStepEntryCover {
            dismissFocusStepEntryCoverAfterVictoryChromeReady()
        }
    }

    private func presentVictoryForAlreadyCompletedFocusStep(taskIndex idx: Int, focusMicroTitle: String?) {
        guard tasks.indices.contains(idx) else {
            flow = .main
            return
        }
        let settledTask = tasks[idx]
        let secs = max(1, elapsedSeconds, settledTask.actualSeconds ?? 0)
        victoryFocusElapsedSeconds = secs
        victoryComboMultiplier = 1.0
        victorySessionCoinsEarned = 0
        victorySessionXpBurst = 0
        victoryLootSettlementXpBurst = 0
        competitiveSettlementResult = .empty
        victoryTaskPopupSummary = makeActionTaskLivePopupSummary(
            task: settledTask,
            plannedMinutes: max(1, normalizedTaskMinutes(settledTask.estimatedMinutes)),
            elapsedSeconds: secs,
            settlementResult: nil,
            blueprintHonorLines: nil,
            focusCompletedMicroTitle: focusMicroTitle
        )
        victoryLootCardLabels = makeVictoryLootCardLabels(for: settledTask, focusStepTitle: focusMicroTitle)
        victoryResumeFlow = .main
        pickedCardIndex = nil
        abyssNotifyLeftDedicatedFocusSurface()
        prepareVictorySettlementChromeForPresentation()
        let routeAdvanceStartRounds = expeditionRouteProgressStep
        triggerExpeditionRouteAdvance(fromRounds: routeAdvanceStartRounds)
        flow = .victory
        reassertActionOverlayChromeAfterPresentation()
        if showFocusStepEntryCover {
            showVictorySettlementInFocusCover = true
            print("[ActionPageLayout] presentVictoryForAlreadyCompletedFocusStep show victory in focus cover activeTaskID=\(settledTask.id)")
        }
    }

    private func dismissVictoryPage() {
        let resume = victoryResumeFlow
        victoryResumeFlow = .main
        victoryAllChecklistStepsComplete = false
        pickedCardIndex = nil
        remainingSeconds = 0
        elapsedSeconds = 0
        isPaused = false
        battleEnteredBackgroundAt = nil
        showFocusBackgroundInterruptOverlay = false
        showAbyssDepthInterruptOverlay = false
        focusSessionSuppressCompetitiveForBackgroundAway = false
        focusSessionIsBeginnerExpedition = false
        focusAbyssEngagedForSession = false
        focusAbyssCumulativeFailActivated = false
        FocusEngine.endAbyssSession()
        stopDeepFocusRestrictionIfActive()

        if resume == .focusStepEntry, activeTaskID != nil {
            ensureActiveSOPAssistStepForFocus(taskId: activeTaskID!)
            focusStepStatusesRevision += 1
            flow = .focusStepEntry
            showFocusStepEntryCover = true
            focusStepUIRefreshToken += 1
        } else if resume == .battle, activeTaskID != nil {
            flow = .battle
            if covenantSourceFromSOPHelp {
                showSOPAssistCover = true
            }
        } else if covenantSourceFromSOPHelp, resume == sopHelpReturnFlow {
            flow = sopHelpReturnFlow
            showSOPAssistCover = true
        } else if resume != .main {
            flow = resume
        } else {
            flow = .main
        }
        syncBottomBarVisibilityForActionFlow()
        flushPendingBeginnerExpeditionRewardCelebrationIfNeeded()
        flushPendingExpeditionRouteAdvanceIfNeeded()
    }

    /// SOP 子步骤倒计时结束：走胜利页（小胜利 → 战利品 → 三选一）；全部完成则整任务结算。
    private func handleSOPAssistSubSegmentFocusTimerEnded(taskId: String) {
        postInsightFocusStepCompletedIfNeeded()
        focusTimerSessionMode = .wholeTask
        activeTaskID = taskId

        if let payload = ActionSOPAssistPersistence.load(taskId: taskId),
           payload.steps.allSatisfy({ $0.status == .done })
        {
            victoryAllChecklistStepsComplete = true
            victoryResumeFlow = .main
            let total = max(1, payload.steps.count)
            prepareVictorySettlementChromeForPresentation()
            finalizeTaskSettlement(focusStepVictoryTitle: "全部 \(total) 项清单")
            if flow != .victory {
                flow = .victory
            }
            reassertActionOverlayChromeAfterPresentation()
            dismissFocusStepEntryCoverForVictoryTransition()
            return
        }

        guard let idx = tasks.firstIndex(where: { $0.id == taskId }) else {
            flow = .main
            return
        }
        let micro = focusMicroTitleForVictory(taskId: taskId)
        presentVictoryForFocusSession(
            taskIndex: idx,
            focusMicroTitle: micro,
            resumeFlow: .focusStepEntry
        )
    }

    /// 沙滩步进页插旗完成且全部步骤已点亮：由用户点「进入结算」后进入结算页（后续奖励 / 详情 / 三选一仍由用户手动点按）。
    private func finalizeFocusStepEntrySessionComplete(
        taskId: String,
        segmentElapsedSeconds: Int,
        completedStepMinutes: Int
    ) {
        let totalSteps = max(
            1,
            ActionSOPAssistPersistence.load(taskId: taskId)?.steps.count ?? 0
        )
        victoryAllChecklistStepsComplete = true
        victoryResumeFlow = .main
        activeTaskID = taskId
        elapsedSeconds = max(segmentElapsedSeconds, elapsedSeconds)
        committedFocusPlanMinutes = max(1, normalizedTaskMinutes(completedStepMinutes))
        abyssNotifyLeftDedicatedFocusSurface()
        /// 清单全完成走标准胜利结算；勿消费远征「分步累计时长」pending，否则会误判时长不足而回主页。
        ExpeditionStepFocusBridge.clearPending()
        prepareVictorySettlementChromeForPresentation()
        finalizeTaskSettlement(focusStepVictoryTitle: "全部 \(totalSteps) 项清单")
        showVictorySettlementInFocusCover = true
        if flow != .victory {
            flow = .victory
        }
        reassertActionOverlayChromeAfterPresentation()
    }

    private func startNextCognitionSOPStep(taskId: String, snapshot: CognitionTaskProgressSnapshot?) {
        guard let idx = tasks.firstIndex(where: { $0.id == taskId }) else { return }
        guard let snap = snapshot, let next = snap.nextStep else { return }
        for i in tasks.indices where tasks[i].status == .inProgress {
            tasks[i].status = .pending
        }
        tasks[idx].status = .inProgress
        tasks[idx].attachedModuleTag = snap.moduleTag
        activeTaskID = taskId
        covenantPendingMinutes = max(1, normalizedTaskMinutes(next.durationMinutes))
        covenantSourceFromSOPHelp = true

        if let mid = tasks[idx].attachedMonsterId?.trimmingCharacters(in: .whitespacesAndNewlines), !mid.isEmpty {
            insightFocusCompletionContext = InsightFocusCompletionContext(
                monsterId: mid,
                moduleName: snap.moduleTag,
                stepTitle: next.title,
                plannedMinutes: covenantPendingMinutes,
                sopRowId: next.id
            )
        } else {
            insightFocusCompletionContext = nil
        }

        if var payload = ActionSOPAssistPersistence.load(taskId: taskId) {
            for i in payload.steps.indices where payload.steps[i].status == .active {
                payload.steps[i].status = .todo
            }
            if let activeIdx = payload.steps.firstIndex(where: { $0.id == next.id }) {
                payload.steps[activeIdx].status = .active
                payload.selectedStageFilterIndex = max(0, payload.stageIDs.firstIndex(of: payload.steps[activeIdx].belongsToStageID ?? "") ?? 0)
            }
            ActionSOPAssistPersistence.save(taskId: taskId, payload)
        }
        flow = .covenant
    }

    /// 查看步骤页「开始执行」→ 沙滩步进页（步骤卡片 + 土坑），跳过契约决策中间页。
    private func beginFocusStepEntryFromSOPAssist(minutes: Int) {
        loadTasksIfNeeded()
        guard let taskId = activeTaskID else { return }
        let task = tasks.first(where: { $0.id == taskId })
            ?? focusEntryTask
            ?? expeditionReplicaMainTask
        guard let task else { return }

        let m = min(assistSOPStepMinuteRange.upperBound, max(assistSOPStepMinuteRange.lowerBound, minutes))
        /// 须在关闭 SOP cover 前设定，避免 `onDismiss` 按 `.main` 误关专注页。
        sopHelpReturnFlow = .focusStepEntry

        if let idx = tasks.firstIndex(where: { $0.id == taskId }) {
            for i in tasks.indices where tasks[i].status == .inProgress {
                tasks[i].status = .pending
            }
            tasks[idx].status = .inProgress
            focusEntryTask = tasks[idx]
        } else {
            focusEntryTask = task
        }
        activeTaskID = taskId

        refreshFocusStepEntryPresentation(taskId: taskId)
        showSOPAssistCover = false

        focusTimerSessionMode = .wholeTask
        battleEnteredBackgroundAt = nil
        showFocusBackgroundInterruptOverlay = false
        showAbyssDepthInterruptOverlay = false
        focusSessionSuppressCompetitiveForBackgroundAway = false
        focusAbyssEngagedForSession = false
        focusAbyssCumulativeFailActivated = false
        FocusEngine.endAbyssSession()

        pendingFocusMinutesChoice = m
        committedFocusPlanMinutes = m
        pendingFocusUsesCountDown = focusPrefStoresCountdown
        focusSessionAwaitingSetup = false
        covenantSourceFromSOPHelp = false
        remainingSeconds = 0
        elapsedSeconds = 0
        isPaused = true

        flow = .focusStepEntry
        showFocusStepEntryCover = true
        reassertActionOverlayChromeAfterPresentation()
    }

    private func openSOPAssistFromExpeditionMain() {
        prepareExpeditionTaskPoolForPresentation()
        guard let task = expeditionReplicaMainTask else { return }
        presentSOPAssistPage(for: task, returnFlow: .main)
    }

    /// 从远征主页 / 任务卡进入 SOP 拆解（`fullScreenCover` 全屏呈现，与切 Tab 后再进一致）。
    private func presentSOPAssistPage(for task: ActionTaskItem, returnFlow: Flow) {
        sopHelpReturnFlow = returnFlow
        activeTaskID = task.id
        showSOPAssistCover = true
        syncBottomBarVisibilityForActionFlow()
    }

    private func openFullSOPFromTaskCard(_ task: ActionTaskItem) {
        let mid = task.attachedMonsterId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !mid.isEmpty {
            NotificationCenter.default.post(
                name: .actionRequestOpenInsightAdjustSOP,
                object: ["monsterId": mid]
            )
            return
        }
        // 兼容历史任务：即便未绑定 monsterId，也先打开行动页内完整 SOP 草稿。
        prepareExpeditionTaskPoolForPresentation()
        presentSOPAssistPage(for: task, returnFlow: flow == .battle ? .battle : .main)
    }

    /// 认知页「签订深渊契约 / 直接开始」触发：自动切入行动页并直达计时战斗。
    private func captureTerritoryReturnIntentIfNeeded(from payload: [String: Any]) {
        if payload["returnToTerritoryAfterFocus"] as? Bool == true,
           let raw = (payload["territorySourceRaw"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
           !raw.isEmpty
        {
            territorySourceReturnAfterExpeditionFocusRaw = raw
        } else {
            territorySourceReturnAfterExpeditionFocusRaw = nil
        }
    }

    private func postResumeBlueprintTerritoryIfNeededAfterExpeditionSession() {
        guard let raw = territorySourceReturnAfterExpeditionFocusRaw?.trimmingCharacters(in: .whitespacesAndNewlines),
              !raw.isEmpty
        else { return }
        territorySourceReturnAfterExpeditionFocusRaw = nil
        NotificationCenter.default.post(
            name: .blueprintResumeTerritoryDetailAfterActionFocus,
            object: ["sourceRaw": raw]
        )
    }

    private func autoEnterFocusBattleFromInsight(
        forceAbyss: Bool,
        preferredTaskId: String? = nil,
        preferredStepTitle: String? = nil,
        preferredMinutes: Int? = nil,
        monsterId: String? = nil,
        moduleName: String? = nil,
        sopRowId: String? = nil,
        autoStartSource: String? = nil
    ) {
        suppressAutoPromotionRankDetailAfterTabAppear = true
        showActionRankDetailSheet = false
        loadTasksIfNeeded()
        if tasks.isEmpty { return }
        // 签订契约 => 深渊模式；不签约直开 => 沉浸模式（关闭深渊）。
        let isBeginnerExpedition = autoStartSource == "beginner_expedition"
        gameState.abyssModeEnabled = forceAbyss || isBeginnerExpedition

        let candidateId: String? = {
            let tid = preferredTaskId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !tid.isEmpty, tasks.contains(where: { $0.id == tid }) {
                return tid
            }
            let title = preferredStepTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !title.isEmpty {
                return upsertInsightFocusTask(title: title, minutes: preferredMinutes)
            }
            if let aid = activeTaskID, tasks.contains(where: { $0.id == aid }) { return aid }
            if let running = tasks.first(where: { $0.status == .inProgress })?.id { return running }
            if let pending = tasks.first(where: { $0.status == .pending })?.id { return pending }
            return tasks.first?.id
        }()
        guard let id = candidateId else { return }
        if isBeginnerExpedition {
            repairBeginnerExpeditionTaskIfNeeded(taskId: id)
        }

        startTask(id)
        selectedExpeditionListTaskID = id
        if isBeginnerExpedition, let task = tasks.first(where: { $0.id == id }) {
            persistBeginnerExpeditionFocusPayload(taskId: id, title: task.name)
        }
        let seedMinutes = isBeginnerExpedition
            ? 1
            : normalizedTaskMinutes(preferredMinutes ?? tasks.first(where: { $0.id == id })?.estimatedMinutes ?? pendingFocusMinutesChoice)
        let cleanTitle = preferredStepTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if let mid = monsterId?.trimmingCharacters(in: .whitespacesAndNewlines), !mid.isEmpty, !cleanTitle.isEmpty {
            insightFocusCompletionContext = InsightFocusCompletionContext(
                monsterId: mid,
                moduleName: (moduleName ?? "").trimmingCharacters(in: .whitespacesAndNewlines),
                stepTitle: cleanTitle,
                plannedMinutes: seedMinutes,
                sopRowId: sopRowId?.trimmingCharacters(in: .whitespacesAndNewlines)
            )
        } else {
            insightFocusCompletionContext = nil
        }
        if let task = tasks.first(where: { $0.id == id }), gameState.currentActiveTask == nil {
            let resolvedStepID: UUID? = {
                let raw = (sopRowId ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                return UUID(uuidString: raw)
            }()
            let resolvedStageIndex: Int? = resolvedStepID == nil
                ? nil
                : max(0, gameState.currentTaskSOP?.currentStageIndex ?? 0)
            if let mid = monsterId?.trimmingCharacters(in: .whitespacesAndNewlines),
               !mid.isEmpty,
               let sid = resolvedStepID {
                gameState.activeStepPointer = (monsterID: mid, stepID: sid)
            }
            gameState.startFocusTask(
                snapshot: ActiveFocusTaskSnapshot(
                    id: task.id,
                    title: task.name,
                    estimatedMinutes: seedMinutes,
                    stepID: resolvedStepID,
                    stageIndex: resolvedStageIndex
                )
            )
        }
        applyConfirmedFocusSetup(minutes: seedMinutes, countdown: isBeginnerExpedition ? true : focusPrefStoresCountdown)
        focusSessionIsBeginnerExpedition = isBeginnerExpedition
        showFocusStepEntryCover = false
        flow = .battle
        if isBeginnerExpedition {
            NotificationCenter.default.post(name: .starterGuideBeginnerExpeditionFocusPresented, object: nil)
        }
    }

    private func repairBeginnerExpeditionTaskIfNeeded(taskId: String) {
        guard let index = tasks.firstIndex(where: { $0.id == taskId }) else { return }
        tasks[index].type = .mainLine
        tasks[index].source = .expedition
        tasks[index].name = "喝一杯水"
        tasks[index].estimatedMinutes = 1
        tasks[index].sourceTitle = "新手远征"
        tasks[index].mainLineGoalTitle = "新手远征"
        tasks[index].completionStandard = "完成1分钟专注并领取奖励"
        tasks[index].attachedModuleTag = "新手远征"
        persistTasksIfAllowed()
    }

    private func persistBeginnerExpeditionFocusPayload(taskId: String, title: String) {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let stepTitle = cleanTitle.isEmpty ? "喝一杯水" : cleanTitle
        let payload = ActionSOPAssistPersistedPayload(
            stages: ["新手远征"],
            stageIDs: ["beginner-expedition"],
            steps: [
                SOPAssistAtomStep(
                    title: stepTitle,
                    durationMinutes: 1,
                    status: .active,
                    isFromDialogue: false,
                    belongsToStageName: "新手远征",
                    belongsToStageID: "beginner-expedition"
                )
            ],
            selectedStageFilterIndex: 0,
            detailedSOPWorkspaceUnlocked: false,
            editablePlanMinutes: 1,
            coachMessages: [],
            remainingStageRenameAdjustments: 3
        )
        ActionSOPAssistPersistence.save(taskId: taskId, payload)
    }

    private func upsertInsightFocusTask(title: String, minutes: Int?) -> String {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let m = normalizedTaskMinutes(minutes ?? 10)
        if let idx = tasks.firstIndex(where: {
            $0.source == .cognitionBreakdown &&
                $0.name.trimmingCharacters(in: .whitespacesAndNewlines) == cleanTitle &&
                $0.status != .completed
        }) {
            tasks[idx].estimatedMinutes = m
            tasks[idx].status = .pending
            persistTasks()
            return tasks[idx].id
        }
        let new = ActionTaskItem(
            type: .mainLine,
            source: .cognitionBreakdown,
            sourceTitle: "认知SOP",
            sourceInsight: "来自调整SOP去执行下一步",
            name: cleanTitle.isEmpty ? "当前任务" : cleanTitle,
            estimatedMinutes: m,
            actualSeconds: nil,
            illustration: ActionPic.taskSkill,
            status: .pending,
            difficulty: 2
        )
        tasks.insert(new, at: 0)
        persistTasks()
        return new.id
    }

    private func beginFocusFromCovenant(signContract: Bool) {
        loadTasksIfNeeded()
        if activeTask == nil {
            let candidateId: String? = {
                if let running = tasks.first(where: { $0.status == .inProgress })?.id { return running }
                if let pending = tasks.first(where: { $0.status == .pending })?.id { return pending }
                return tasks.first?.id
            }()
            if let id = candidateId {
                startTask(id)
            }
        }
        gameState.abyssModeEnabled = signContract
        let m = max(1, covenantPendingMinutes)
        battleEnteredBackgroundAt = nil
        showFocusBackgroundInterruptOverlay = false
        showAbyssDepthInterruptOverlay = false
        focusSessionSuppressCompetitiveForBackgroundAway = false
        focusSessionIsBeginnerExpedition = false
        focusAbyssEngagedForSession = gameState.abyssModeEnabled
        if let tid = activeTask?.id, !tid.isEmpty, focusAbyssEngagedForSession {
            FocusEngine.beginAbyssSession(taskId: tid)
        } else {
            FocusEngine.endAbyssSession()
        }
        if let tid = activeTask?.id, !tid.isEmpty, covenantSourceFromSOPHelp {
            focusTimerSessionMode = .sopAssistSubSegment(taskId: tid)
        } else {
            focusTimerSessionMode = .wholeTask
        }
        let secs = max(60, m * 60)
        focusedSessionTotalSecondsBaseline = secs
        committedFocusPlanMinutes = m
        focusTimerUsesCountDown = true
        focusSessionAwaitingSetup = false
        remainingSeconds = secs
        elapsedSeconds = 0
        isPaused = false
        flow = .battle
    }

    private func cancelFocusSetupAndReturnHome() {
        markActiveCommitmentCanceledBeforeStartIfNeeded()
        focusSessionAwaitingSetup = false
        isPaused = true
        flow = .main
    }

    private func applyConfirmedFocusSetup(minutes: Int, countdown: Bool) {
        markActiveCommitmentFormallyStarted()
        let m = normalizedTaskMinutes(minutes)
        committedFocusPlanMinutes = m
        pendingFocusMinutesChoice = m
        focusPrefStoresCountdown = countdown
        focusTimerUsesCountDown = countdown
        focusedSessionTotalSecondsBaseline = max(60, m * 60)
        elapsedSeconds = 0
        if countdown {
            remainingSeconds = focusedSessionTotalSecondsBaseline
        } else {
            remainingSeconds = 0
        }
        focusSessionAwaitingSetup = false
        isPaused = false
        battleEnteredBackgroundAt = nil
        showFocusBackgroundInterruptOverlay = false
        showAbyssDepthInterruptOverlay = false
        focusAbyssEngagedForSession = gameState.abyssModeEnabled
        patchFocusRoundTaskTitleIfNeeded()
        if let tid = activeTaskID, focusAbyssEngagedForSession {
            FocusEngine.beginAbyssSession(taskId: tid)
        } else {
            FocusEngine.endAbyssSession()
        }
    }

    private func requestFinishTask(early: Bool) {
        if early {
            if case .sopAssistSubSegment = focusTimerSessionMode {
                showSOPAssistEarlyFinishBlocked = true
                return
            }
        }
        guard let activeTaskID,
              let task = tasks.first(where: { $0.id == activeTaskID }) else {
            focusTimerSessionMode = .wholeTask
            flow = .main
            return
        }
        let threshold = Int(Double(committedFocusPlanMinutes * 60) * 0.8)
        needsProofForSettlement = early && !focusSessionIsBeginnerExpedition && elapsedSeconds < threshold
        if needsProofForSettlement {
            proofUploaded = false
            abyssNotifyLeftDedicatedFocusSurface()
            flow = .proofUpload
        } else if shouldShowExecutionFeedbackBeforeSettlement {
            abyssNotifyLeftDedicatedFocusSurface()
            flow = .executionFeedback
        } else {
            finalizeTaskSettlement()
        }
    }

    private var shouldShowExecutionFeedbackBeforeSettlement: Bool {
        insightFocusCompletionContext != nil
    }

    private var executionFeedbackMonsterId: String? {
        guard let raw = insightFocusCompletionContext?.monsterId else { return nil }
        let mid = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return mid.isEmpty ? nil : mid
    }

    private func openExecutionFeedbackTacticsAdjust() {
        guard executionFeedbackMonsterId != nil else {
            finalizeTaskSettlement()
            return
        }
        flow = .tacticsAdjust
    }

    private func openCompanionTerritoryExecutionFeedback(payload: [String: Any]) {
        loadTasksIfNeeded()
        let stepTitle = (payload["stepTitle"] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? "当前步骤"
        let taskId = (payload["taskId"] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if let taskId, !taskId.isEmpty, tasks.contains(where: { $0.id == taskId }) {
            activeTaskID = taskId
            selectedExpeditionListTaskID = taskId
        }
        executionFeedbackStepTitleOverride = stepTitle
        insightFocusCompletionContext = nil
        flow = .executionFeedback
        syncBottomBarVisibilityForActionFlow()
    }

    private func positiveSettlementElapsedSeconds(for task: ActionTaskItem) -> Int {
        max(1, elapsedSeconds, task.actualSeconds ?? 0)
    }

    private func finalizeExpeditionTerritoryStepModeSettlement(
        activeIdx: Int,
        ctx: ExpeditionStepFocusBridge.Context,
        executionFeedback: ExecutionFeedbackResult? = nil
    ) {
        let idx = activeIdx
        let src = TaskItemSource(rawValue: ctx.sourceRaw) ?? tasks[idx].source
        let sessionElapsed = max(0, elapsedSeconds)
        ExpeditionStepFocusBridge.addAccumulatedSeconds(source: src, order: ctx.levelOrder, stepIndex: ctx.stepIndex, delta: sessionElapsed)
        let stepCount = max(1, tasks[idx].attachedCardSteps?.count ?? 1)
        let totalFocused = ExpeditionStepFocusBridge.totalAccumulatedForLevel(source: src, order: ctx.levelOrder, stepCount: stepCount)
        tasks[idx].actualSeconds = totalFocused

        let honorLines: [String]? = {
            guard BlueprintHonorSettlement.domainBucket(for: tasks[idx].source) != nil else { return nil }
            return BlueprintHonorSettlement.linesAfterCompletingTask(
                completedTask: tasks[idx],
                allTasksBeforeMarkingComplete: tasks,
                territoryDisplayName: { expeditionBlueprint.displayName(for: $0) }
            )
        }()

        let reqSec = ExpeditionLevelFocusTargetStore.requiredSeconds(
            source: src,
            order: ctx.levelOrder,
            fallbackMinutes: max(1, tasks[idx].estimatedMinutes)
        )
        let planM = max(1, reqSec / 60)
        let fullyDone = ExpeditionStepFocusBridge.allStepsMeetTargets(
            source: src,
            order: ctx.levelOrder,
            stepCount: stepCount,
            levelEstimatedMinutes: planM
        )

        if !fullyDone {
            if BlueprintHonorSettlement.domainBucket(for: tasks[idx].source) == .expedition,
               tasks[idx].status == .pending,
               sessionElapsed > 0
            {
                tasks[idx].status = .inProgress
            }
            persistTasks()
            NotificationCenter.default.post(name: .actionTasksStoreDidMutateExternally, object: nil)
            postResumeBlueprintTerritoryIfNeededAfterExpeditionSession()
            focusTimerSessionMode = .wholeTask
            self.activeTaskID = nil
            remainingSeconds = 0
            elapsedSeconds = 0
            isPaused = false
            battleEnteredBackgroundAt = nil
            showFocusBackgroundInterruptOverlay = false
            showAbyssDepthInterruptOverlay = false
            insightFocusCompletionContext = nil
            focusSessionSuppressCompetitiveForBackgroundAway = false
            focusSessionIsBeginnerExpedition = false
            focusAbyssEngagedForSession = false
            focusAbyssCumulativeFailActivated = false
            FocusEngine.endAbyssSession()
            pickedCardIndex = nil
            flow = .main
            return
        }

        if BlueprintHonorSettlement.domainBucket(for: tasks[idx].source) != nil {
            BlueprintAdvancedUnlock.recordExpeditionGateCompletion()
        }
        let routeAdvanceStartRounds = expeditionCompletedRoundCount()
        let taskType = tasks[idx].type
        let settledTask = tasks[idx]
        let settlementElapsedSeconds = positiveSettlementElapsedSeconds(for: tasks[idx])
        let settlementFocusedSeconds = max(totalFocused, settlementElapsedSeconds)
        tasks[idx].status = .completed
        tasks[idx].actualSeconds = settlementFocusedSeconds
        tasks[idx].completedAtTimeInterval = Date().timeIntervalSince1970
        applyCommitmentOutcomeForSettlement(taskId: settledTask.id, executionFeedback: executionFeedback)
        recordFocusRoundSettlementOutcome(succeeded: !focusAbyssCumulativeFailActivated)
        if focusAbyssCumulativeFailActivated {
            markExpeditionRouteNodeFailed()
        } else {
            triggerExpeditionRouteAdvance(fromRounds: routeAdvanceStartRounds)
        }
        if preferredMainTaskId == tasks[idx].id {
            preferredMainTaskId = ""
        }
        if taskType == .mainLine {
            promoteNextSideLineToMainLineAfterMainCompletionIfNeeded()
        }
        persistCompletedTaskSOPSnapshot(taskId: tasks[idx].id, taskIndex: idx)
        let baseXP = xpReward(taskType: settledTask.type)
        let privilege = privileges(forRankIndex: gameState.rankIndex, accumulatedActiveDays: gameState.accumulatedActiveDays)
        let comboMultiplier = 1.0 + Double(settlementElapsedSeconds) / 600.0 * 0.1
        let secs = max(0, settlementFocusedSeconds)
        victoryFocusElapsedSeconds = secs
        victoryComboMultiplier = comboMultiplier
        let crystalSettlement = FocusCrystalRewardRules.settle(
            mode: focusAbyssEngagedForSession || gameState.abyssModeEnabled ? .abyss : .normal,
            minutes: committedFocusPlanMinutes,
            completed: !focusAbyssCumulativeFailActivated,
            abyssStakeOverride: (focusAbyssEngagedForSession || gameState.abyssModeEnabled) ? covenantStake : nil
        )
        victorySessionCoinsEarned = crystalSettlement.crystalDelta
        let taskBurstXp = Int(Double(baseXP) * comboMultiplier * privilege.xpMultiplier)
        let xpBurstTotal = taskBurstXp + secs
        victorySessionXpBurst = secs
        victoryLootSettlementXpBurst = xpBurstTotal
        totalXP += xpBurstTotal
        totalCoins = max(0, totalCoins + crystalSettlement.crystalDelta)
        let settlementResult = gameState.settleCompetitiveScoreFromTaskCompletion(
            taskType: taskType,
            elapsedSeconds: settlementElapsedSeconds,
            taskDifficulty: settledTask.difficulty,
            suppressCompetitivePointsForBackgroundAway: focusSessionSuppressCompetitiveForBackgroundAway,
            abyssCumulativeDepthForfeit: focusAbyssCumulativeFailActivated
        )
        competitiveSettlementResult = settlementResult
        victoryTaskPopupSummary = makeActionTaskLivePopupSummary(
            task: settledTask,
            plannedMinutes: committedFocusPlanMinutes,
            elapsedSeconds: secs,
            settlementResult: settlementResult,
            blueprintHonorLines: honorLines,
            focusCompletedMicroTitle: nil
        )
        victoryLootCardLabels = makeVictoryLootCardLabels(for: settledTask, focusStepTitle: nil)
        gameState.recordEngagementForHighRankDecayWatch()

        let focusMinuteDeltaForCelebrate = Int((Double(max(0, settlementElapsedSeconds)) / 60.0).rounded())
        let defs = UserDefaults.standard
        defs.set(focusMinuteDeltaForCelebrate, forKey: "promotion_celebrate_last_focus_delta_v1")
        if taskType == .mainLine {
            defs.set(0, forKey: "promotion_celebrate_last_monster_delta_v1")
            defs.set(1, forKey: "promotion_celebrate_last_gate_delta_v1")
            userGatesAttacked += 1
        } else {
            defs.set(1, forKey: "promotion_celebrate_last_monster_delta_v1")
            defs.set(0, forKey: "promotion_celebrate_last_gate_delta_v1")
            userMonstersTamed += 1
        }

        persistTasks()
        NotificationCenter.default.post(name: .actionTasksStoreDidMutateExternally, object: nil)
        focusTimerSessionMode = .wholeTask
        self.activeTaskID = nil
        remainingSeconds = 0
        elapsedSeconds = 0
        isPaused = false
        battleEnteredBackgroundAt = nil
        showFocusBackgroundInterruptOverlay = false
        showAbyssDepthInterruptOverlay = false
        insightFocusCompletionContext = nil
        focusSessionSuppressCompetitiveForBackgroundAway = false
        focusSessionIsBeginnerExpedition = false
        focusAbyssEngagedForSession = false
        focusAbyssCumulativeFailActivated = false
        FocusEngine.endAbyssSession()
        stopDeepFocusRestrictionIfActive()
        pickedCardIndex = nil
        flow = .victory
    }

    private func isBeginnerExpeditionTask(_ task: ActionTaskItem) -> Bool {
        task.source == .expedition &&
            (task.sourceTitle?.trimmingCharacters(in: .whitespacesAndNewlines) == "新手远征" ||
                task.attachedModuleTag?.trimmingCharacters(in: .whitespacesAndNewlines) == "新手远征" ||
                task.mainLineGoalTitle?.trimmingCharacters(in: .whitespacesAndNewlines) == "新手远征")
    }

    private func flushPendingBeginnerExpeditionRewardCelebrationIfNeeded() {
        guard pendingBeginnerExpeditionRewardCelebration else { return }
        pendingBeginnerExpeditionRewardCelebration = false
        totalCoins += 1
        NotificationCenter.default.post(
            name: .starterGuideBeginnerExpeditionRewardRequested,
            object: ["crystals": 1]
        )
    }

    private func finalizeTaskSettlement(
        focusStepVictoryTitle: String? = nil,
        executionFeedback: ExecutionFeedbackResult? = nil
    ) {
        focusTimerSessionMode = .wholeTask
        guard let activeTaskID,
              let idx = tasks.firstIndex(where: { $0.id == activeTaskID }) else {
            executionFeedbackStepTitleOverride = ""
            flow = .main
            victoryAllChecklistStepsComplete = false
            syncBottomBarVisibilityForActionFlow()
            return
        }
        if BlueprintHonorSettlement.domainBucket(for: tasks[idx].source) == .expedition,
           !victoryAllChecklistStepsComplete,
           let ctx = ExpeditionStepFocusBridge.peekPending(),
           ctx.taskId == activeTaskID
        {
            _ = ExpeditionStepFocusBridge.takePendingIfTaskMatches(taskId: activeTaskID)
            finalizeExpeditionTerritoryStepModeSettlement(activeIdx: idx, ctx: ctx, executionFeedback: executionFeedback)
            return
        }
        let blueprintHonorLines: [String]? = {
            guard BlueprintHonorSettlement.domainBucket(for: tasks[idx].source) != nil else { return nil }
            return BlueprintHonorSettlement.linesAfterCompletingTask(
                completedTask: tasks[idx],
                allTasksBeforeMarkingComplete: tasks,
                territoryDisplayName: { expeditionBlueprint.displayName(for: $0) }
            )
        }()
        if BlueprintHonorSettlement.domainBucket(for: tasks[idx].source) != nil {
            BlueprintAdvancedUnlock.recordExpeditionGateCompletion()
        }
        let routeAdvanceStartRounds = expeditionCompletedRoundCount()
        let taskType = tasks[idx].type
        let settledTask = tasks[idx]
        let settlementElapsedSeconds = positiveSettlementElapsedSeconds(for: tasks[idx])
        tasks[idx].status = .completed
        tasks[idx].actualSeconds = settlementElapsedSeconds
        tasks[idx].completedAtTimeInterval = Date().timeIntervalSince1970
        applyCommitmentOutcomeForSettlement(taskId: settledTask.id, executionFeedback: executionFeedback)
        recordFocusRoundSettlementOutcome(succeeded: !focusAbyssCumulativeFailActivated)
        if isBeginnerExpeditionTask(settledTask) {
            pendingBeginnerExpeditionRewardCelebration = true
        } else if focusAbyssCumulativeFailActivated {
            markExpeditionRouteNodeFailed()
        } else {
            triggerExpeditionRouteAdvance(fromRounds: routeAdvanceStartRounds)
        }
        if preferredMainTaskId == activeTaskID {
            preferredMainTaskId = ""
        }
        if taskType == .mainLine {
            promoteNextSideLineToMainLineAfterMainCompletionIfNeeded()
        }
        persistCompletedTaskSOPSnapshot(taskId: activeTaskID, taskIndex: idx)
        let baseXP = xpReward(taskType: tasks[idx].type)
        let privilege = privileges(forRankIndex: gameState.rankIndex, accumulatedActiveDays: gameState.accumulatedActiveDays)
        let comboMultiplier = 1.0 + Double(settlementElapsedSeconds) / 600.0 * 0.1
        let secs = max(0, settlementElapsedSeconds)
        victoryFocusElapsedSeconds = secs
        victoryComboMultiplier = comboMultiplier
        let crystalSettlement = FocusCrystalRewardRules.settle(
            mode: focusAbyssEngagedForSession || gameState.abyssModeEnabled ? .abyss : .normal,
            minutes: committedFocusPlanMinutes,
            completed: !focusAbyssCumulativeFailActivated,
            abyssStakeOverride: (focusAbyssEngagedForSession || gameState.abyssModeEnabled) ? covenantStake : nil
        )
        victorySessionCoinsEarned = crystalSettlement.crystalDelta
        // 战时已由 `battleTicker` 按 1 秒 +1 写入 `gameState.xp`。生涯 `totalXP` 再累加：(1) 任务基础经验×连击×段位；(2) 专注秒数按 1:1——**不再对秒段乘段位倍数**，以免与面板「每秒 1 点」与用户体感不一致。
        let taskBurstXp = Int(Double(baseXP) * comboMultiplier * privilege.xpMultiplier)
        let xpBurstTotal = taskBurstXp + secs
        victorySessionXpBurst = secs
        victoryLootSettlementXpBurst = xpBurstTotal
        totalXP += xpBurstTotal
        totalCoins = max(0, totalCoins + crystalSettlement.crystalDelta)
        let settlementResult = gameState.settleCompetitiveScoreFromTaskCompletion(
            taskType: taskType,
            elapsedSeconds: settlementElapsedSeconds,
            taskDifficulty: tasks[idx].difficulty,
            suppressCompetitivePointsForBackgroundAway: focusSessionSuppressCompetitiveForBackgroundAway,
            abyssCumulativeDepthForfeit: focusAbyssCumulativeFailActivated
        )
        competitiveSettlementResult = settlementResult
        let completedMicroFocus: String? = {
            if let title = focusStepVictoryTitle.flatMap(actionTrimmed), !title.isEmpty {
                return title
            }
            guard let ctx = insightFocusCompletionContext else { return nil }
            let t = ctx.stepTitle.trimmingCharacters(in: .whitespacesAndNewlines)
            return t.isEmpty ? nil : t
        }()
        victoryTaskPopupSummary = makeActionTaskLivePopupSummary(
            task: settledTask,
            plannedMinutes: committedFocusPlanMinutes,
            elapsedSeconds: settlementElapsedSeconds,
            settlementResult: settlementResult,
            blueprintHonorLines: blueprintHonorLines,
            focusCompletedMicroTitle: completedMicroFocus
        )
        victoryLootCardLabels = makeVictoryLootCardLabels(for: settledTask, focusStepTitle: completedMicroFocus)
        if settledTask.source == .cognitionBreakdown,
           let ctx = insightFocusCompletionContext
        {
            let actualMinutes = max(1, Int((Double(max(0, settlementElapsedSeconds)) / 60.0).rounded()))
            // 模块步骤专注完成：直接写 UserDefaults，不依赖 SwiftUI onReceive。
            // CognitionViewModel.init() 里的 addObserver 收到信号后重载缓存并更新 UI。
            if !ctx.moduleName.isEmpty, !ctx.stepTitle.isEmpty {
                var dict = CognitionViewModel.loadModuleCompletionsDict()
                let key = CognitionViewModel.moduleCompletionKey(moduleName: ctx.moduleName, stepText: ctx.stepTitle)
                var steps = Set(dict[ctx.monsterId] ?? [])
                steps.insert(key)
                dict[ctx.monsterId] = Array(steps)
                CognitionViewModel.saveModuleCompletionsDict(dict)
            }
            // 信号通知 CognitionViewModel 重载（通过 init() 里注册的 addObserver）
            NotificationCenter.default.post(name: .insightSOPModuleStepCompleted, object: ctx.monsterId)
            // 保留旧通知以向后兼容
            NotificationCenter.default.post(
                name: .insightActionFocusStepCompleted,
                object: [
                    "monsterId": ctx.monsterId,
                    "moduleName": ctx.moduleName,
                    "stepTitle": ctx.stepTitle,
                    "plannedMinutes": ctx.plannedMinutes,
                    "actualMinutes": actualMinutes,
                    "sopRowId": ctx.sopRowId ?? "",
                ] as [String: Any]
            )
        }
        gameState.recordEngagementForHighRankDecayWatch()

        let focusMinuteDeltaForCelebrate = Int((Double(max(0, settlementElapsedSeconds)) / 60.0).rounded())
        let defs = UserDefaults.standard
        defs.set(focusMinuteDeltaForCelebrate, forKey: "promotion_celebrate_last_focus_delta_v1")
        if taskType == .mainLine {
            defs.set(0, forKey: "promotion_celebrate_last_monster_delta_v1")
            defs.set(1, forKey: "promotion_celebrate_last_gate_delta_v1")
            userGatesAttacked += 1
        } else {
            defs.set(1, forKey: "promotion_celebrate_last_monster_delta_v1")
            defs.set(0, forKey: "promotion_celebrate_last_gate_delta_v1")
            userMonstersTamed += 1
        }

        self.activeTaskID = nil
        remainingSeconds = 0
        elapsedSeconds = 0
        isPaused = false
        battleEnteredBackgroundAt = nil
        showFocusBackgroundInterruptOverlay = false
        showAbyssDepthInterruptOverlay = false
        insightFocusCompletionContext = nil
        executionFeedbackStepTitleOverride = ""
        focusSessionSuppressCompetitiveForBackgroundAway = false
        focusSessionIsBeginnerExpedition = false
        focusAbyssEngagedForSession = false
        focusAbyssCumulativeFailActivated = false
        FocusEngine.endAbyssSession()
        pickedCardIndex = nil
        prepareVictorySettlementChromeForPresentation()
        if showFocusStepEntryCover {
            showVictorySettlementInFocusCover = true
            print("[ActionPageLayout] finalizeTaskSettlement show victory in focus cover activeTaskID=\(settledTask.id)")
        }
        flow = .victory
        reassertActionOverlayChromeAfterPresentation()
    }

    /// 行动页：精力耗尽 / 今日段位进度已满 的提示条。
    @ViewBuilder
    private func competitiveRulesHintStrip(scale: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 10 * scale) {
            if gameState.currentEnergy <= 0 {
                hintStripBox(
                    scale: scale,
                    icon: "exclamationmark.triangle.fill",
                    iconTint: Color.red.opacity(0.85),
                    text: "认知过载，当前仅能积累汗水经验。",
                    fillOpacity: 0.07,
                    strokeOpacity: 0.22
                )
            }
            if gameState.isDailyRankProgressCreditFullyConsumed {
                hintStripBox(
                    scale: scale,
                    icon: "chart.bar.fill",
                    iconTint: Color.orange.opacity(0.9),
                    text: "今日段位进度已达上限，超额收益已计入身价。",
                    fillOpacity: 0.08,
                    strokeOpacity: 0.22
                )
            }
        }
    }

    private func hintStripBox(scale: CGFloat, icon: String, iconTint: Color, text: String, fillOpacity: Double, strokeOpacity: Double) -> some View {
        HStack(alignment: .top, spacing: 8 * scale) {
            Image(systemName: icon)
                .foregroundStyle(iconTint)
                .gameFont(.chip, scale: scale)
                .padding(.top, 2 * scale)
            Text(text)
                .gameFont(.body, scale: scale)
                .foregroundStyle(Color(red: 0.72, green: 0.12, blue: 0.16))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12 * scale)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                .fill(Color.red.opacity(fillOpacity))
                .overlay(
                    RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                        .strokeBorder(Color.red.opacity(strokeOpacity), lineWidth: 1)
                )
        )
    }

    private func addTask() {
        let trimmed = newTaskName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let newTask = ActionTaskItem(
            id: UUID().uuidString,
            type: newTaskType,
            name: trimmed,
            estimatedMinutes: normalizedTaskMinutes(newTaskMinutes),
            actualSeconds: nil,
            illustration: ActionPic.taskSkill,
            status: .pending,
            difficulty: newTaskDifficulty
        )
        tasks.append(newTask)
    }

    private func updateTaskMinutes(taskID: String, minutes: Int) {
        guard let idx = tasks.firstIndex(where: { $0.id == taskID }) else { return }
        tasks[idx].estimatedMinutes = normalizedTaskMinutes(minutes)
    }

    private func updateTaskTitleAndMinutes(taskID: String, name: String, minutes: Int) {
        guard let idx = tasks.firstIndex(where: { $0.id == taskID }) else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            tasks[idx].name = trimmed
        }
        tasks[idx].estimatedMinutes = normalizedTaskMinutes(minutes)
    }

    /// 远征「查看全部任务」列表：编辑名称、时长、领地、主/支线（升主线时与其余待办主线互斥）。
    private func applyExpeditionTaskListEdits(
        taskID: String,
        name: String,
        minutes: Int,
        lineKind: GameTaskType,
        territory: TaskItemSource
    ) {
        guard let idx = tasks.firstIndex(where: { $0.id == taskID }), tasks[idx].status != .completed else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            tasks[idx].name = trimmed
        }
        tasks[idx].estimatedMinutes = normalizedTaskMinutes(minutes)
        tasks[idx].source = territory
        let label = expeditionBlueprint.displayName(for: territory).trimmingCharacters(in: .whitespacesAndNewlines)
        tasks[idx].sourceTitle = label.isEmpty ? nil : label
        switch lineKind {
        case .mainLine:
            promoteTaskToMainLine(taskID: taskID)
        case .sideLine:
            if let j = tasks.firstIndex(where: { $0.id == taskID }) {
                tasks[j].type = .sideLine
                if preferredMainTaskId == taskID {
                    preferredMainTaskId = ""
                }
            }
        }
        persistTasks()
    }

    /// 将一条待办升为主线：其余未完成任务中的「主线」降级为备选，避免多条主线抢展示。
    private func promoteTaskToMainLine(taskID: String) {
        guard let idx = tasks.firstIndex(where: { $0.id == taskID }),
              tasks[idx].status != .completed else { return }
        for i in tasks.indices where tasks[i].status != .completed && tasks[i].type == .mainLine {
            tasks[i].type = .sideLine
        }
        tasks[idx].type = .mainLine
        preferredMainTaskId = taskID
        suppressTasksStoreExternalReload = true
        persistTasks()
        NotificationCenter.default.post(name: .actionTasksStoreDidMutateExternally, object: nil)
    }

    /// 当前主线专注结算后：若池中已无未完成主线，将下一条备选升为主线，避免主页回退展示旧模板侧线任务。
    private func promoteNextSideLineToMainLineAfterMainCompletionIfNeeded() {
        let pending = activeTasks
        guard !pending.contains(where: { $0.type == .mainLine }) else { return }
        guard let next = pending.first(where: { $0.type == .sideLine }) else { return }
        promoteTaskToMainLine(taskID: next.id)
    }

    private func persistCompletedTaskSOPSnapshot(taskId: String, taskIndex: Int) {
        let name = tasks[taskIndex].name.trimmingCharacters(in: .whitespacesAndNewlines)
        if let p = ActionSOPAssistPersistence.load(taskId: taskId), !p.steps.isEmpty {
            ActionCompletedTaskSOPSnapshot.save(taskId: taskId, p)
            return
        }
        if let sop = gameState.currentTaskSOP,
           sop.taskName.trimmingCharacters(in: .whitespacesAndNewlines) == name {
            ActionCompletedTaskSOPSnapshot.save(taskId: taskId, convertTaskSOPToAssistPersistedPayload(sop))
            return
        }
        let fallback = ActionSOPAssistPersistedPayload(
            stages: ["整任务交付"],
            stageIDs: ["stage-whole"],
            steps: [
                SOPAssistAtomStep(
                    title: name.isEmpty ? "任务" : name,
                    durationMinutes: max(1, tasks[taskIndex].estimatedMinutes),
                    status: .done,
                    belongsToStageName: "整任务交付",
                    belongsToStageID: "stage-whole"
                )
            ],
            selectedStageFilterIndex: 0,
            detailedSOPWorkspaceUnlocked: true,
            editablePlanMinutes: max(1, tasks[taskIndex].estimatedMinutes),
            coachMessages: [],
            remainingStageRenameAdjustments: 3
        )
        ActionCompletedTaskSOPSnapshot.save(taskId: taskId, fallback)
    }

    private func convertTaskSOPToAssistPersistedPayload(_ sop: TaskSOP) -> ActionSOPAssistPersistedPayload {
        let stages = sop.stages.map(\.name)
        let stageIDs = sop.stages.map(\.id)
        var atoms: [SOPAssistAtomStep] = []
        for st in sop.stages {
            for stp in st.steps {
                let stStatus: SOPAssistAtomStatus = {
                    switch stp.status {
                    case .done: return .done
                    case .active: return .active
                    case .todo: return .todo
                    }
                }()
                atoms.append(
                    SOPAssistAtomStep(
                        id: stp.id.uuidString,
                        title: stp.content,
                        durationMinutes: max(1, stp.estimatedMinutes),
                        status: stStatus,
                        isFromDialogue: stp.isFromDialogue,
                        belongsToStageName: st.name,
                        belongsToStageID: st.id
                    )
                )
            }
        }
        let sel = min(max(0, sop.currentStageIndex), max(0, stages.count - 1))
        return ActionSOPAssistPersistedPayload(
            stages: stages.isEmpty ? ["整任务交付"] : stages,
            stageIDs: stageIDs.isEmpty && !stages.isEmpty ? stages.map { "stage-\($0)" } : stageIDs,
            steps: atoms.isEmpty
                ? [
                    SOPAssistAtomStep(
                        title: sop.taskName,
                        durationMinutes: 15,
                        status: .done,
                        belongsToStageName: stages.first ?? "整任务交付",
                        belongsToStageID: stageIDs.first ?? "stage-1"
                    )
                ]
                : atoms,
            selectedStageFilterIndex: sel,
            detailedSOPWorkspaceUnlocked: true,
            editablePlanMinutes: max(1, sop.totalEstimatedMinutes),
            coachMessages: [],
            remainingStageRenameAdjustments: 3
        )
    }

    private func deleteTask(_ taskID: String) {
        ActionCompletedTaskSOPSnapshot.remove(taskId: taskID)
        tasks.removeAll { $0.id == taskID }
        if selectedExpeditionListTaskID == taskID {
            selectedExpeditionListTaskID = nil
        }
        if activeTaskID == taskID {
            activeTaskID = nil
            remainingSeconds = 0
            elapsedSeconds = 0
            isPaused = false
            focusTimerSessionMode = .wholeTask
            flow = .main
        }
    }

    private func pickRewardCard(_ idx: Int) {
        guard pickedCardIndex == nil else { return }
        let secs = max(0, victoryFocusElapsedSeconds)
        let combo = max(1.0, victoryComboMultiplier)
        let burst = max(0, victoryLootSettlementXpBurst)
        let minutesEquivalent = max(Double(secs) / 60.0, secs > 0 ? 0.05 : 0)
        let rewardRoll = Int.random(in: 0...2)
        switch rewardRoll {
        case 0:
            let bonus = max(5, Int(minutesEquivalent * 12.0 * combo))
            totalCoins += bonus
        case 1:
            let asset = max(15, Int(minutesEquivalent * 40.0 * combo))
            gameState.assetReward += asset
        default:
            let xp = max(6, burst / 8 + secs / 40)
            totalXP += xp
        }
        pickedCardIndex = idx
    }

    private func openChestIfReady() {
        guard todayResult.totalMinutes >= 60, !chestOpenedToday else { return }
        chestOpenedToday = true
        var items = (try? JSONDecoder().decode([String].self, from: Data(inventoryStore.utf8))) ?? []
        let loot = ["龙鳞护符", "专注药水", "守护徽记", "金币礼包"].randomElement() ?? "神秘战利品"
        items.append(loot)
        if let data = try? JSONEncoder().encode(items),
           let encoded = String(data: data, encoding: .utf8) {
            inventoryStore = encoded
        }
    }

    private func promotionSubmitFailureReason() -> String {
        if !gameState.promotionEligibleForChallenge {
            return "当前未满足晋升条件（竞技分、累计活跃天数、里程碑数需同时达标）。"
        }
        if selectedMilestone.isEmpty {
            return "请先在防伪凭证区域确认已选里程碑凭证。"
        }
        if !promotionProofUploaded {
            return "请先完成「拍照上传」防伪凭证后再提交。"
        }
        return "暂时无法完成晋升，请稍后再试。"
    }

    @discardableResult
    private func confirmPromotionBreakthrough() -> Bool {
        /// 与 `promotionEligibleForChallenge`、挑战页「确认提交」一致，不再额外要求「大段卡点」索引，避免 UI 可提交但逻辑直接 return 无跳转。
        guard gameState.promotionEligibleForChallenge,
              !selectedMilestone.isEmpty,
              promotionProofUploaded else { return false }
        let oldRank = rankInfo.title
        let oldIndex = gameState.rankIndex
        let oldScore = gameState.competitiveScore
        promotedFromRankIndex = oldIndex
        let nextRankIndex = min(oldIndex + 1, totalRankLevels() - 1)
        promotedToRankIndex = nextRankIndex
        gameState.rankIndex = nextRankIndex
        let reward = promotionReward(forTargetRankIndex: nextRankIndex)
        promotedRankTitle = rankDisplay(forRankIndex: nextRankIndex).title
        promotedFromRankTitle = oldRank
        promotedFromRankAsset = rankBadgeAsset(forRankIndex: oldIndex)
        promotedToRankAsset = rankBadgeAsset(forRankIndex: nextRankIndex)
        promotionScoreBefore = oldScore
        promotionScoreTarget = max(oldScore, promotionPointsRequirement(forRankIndex: oldIndex) ?? oldScore)
        promotionScoreGain = max(0, promotionScoreTarget - promotionScoreBefore)
        promotionCoinReward = reward.goldCoins
        promotionChestRewardCount = reward.chestCount
        promotionChestRewardTitle = reward.chestTitle
        promotionAssetReward = reward.assetValue
        gameState.assetReward += reward.assetValue
        appendCertificate(
            milestone: selectedMilestone,
            proofToken: promotionProofToken.isEmpty ? "proof-\(UUID().uuidString)" : promotionProofToken,
            rankTitle: "\(oldRank) -> \(promotedRankTitle)"
        )
        gameState.refreshMilestoneCountIfPossible()
        gameState.refreshPromotionEligibleFlag()
        promotionScoreGain += gameState.flushCompetitiveCompensationFromSoftCapOverflowXP()
        return true
    }

    private func oneTapPromoteMajorRankForPreview() {
        let fromIndex = gameState.rankIndex
        let subTierCount = rankSubTierCount()
        let fromMajor = max(0, fromIndex / subTierCount)
        let toMajor = min(fromMajor + 1, max(0, GameState.rankConfigs.count - 1))
        guard toMajor != fromMajor else { return }

        let targetRankIndex = min(toMajor * subTierCount, totalRankLevels() - 1)
        let beforeScore = gameState.competitiveScore
        let targetScore = max(beforeScore, GameState.rankConfigs[toMajor].threshold)
        let reward = promotionReward(forTargetRankIndex: targetRankIndex)

        promotedFromRankIndex = fromIndex
        promotedToRankIndex = targetRankIndex
        promotedFromRankTitle = rankDisplay(forRankIndex: fromIndex).title
        promotedRankTitle = rankDisplay(forRankIndex: targetRankIndex).title
        promotedFromRankAsset = rankBadgeAsset(forRankIndex: fromIndex)
        promotedToRankAsset = rankBadgeAsset(forRankIndex: targetRankIndex)
        promotionScoreBefore = beforeScore
        promotionScoreTarget = targetScore
        promotionCoinReward = reward.goldCoins
        promotionChestRewardCount = reward.chestCount
        promotionChestRewardTitle = reward.chestTitle
        promotionAssetReward = reward.assetValue

        /// Debug 大段晋升是直接结算事务：在任何补分写入前封住正式条件引导，
        /// 否则 `competitiveScore.didSet` 会抢先弹出「晋升还需要」清单。
        userDismissedAutoPromotionRankDetailWhileEligible = true
        showActionRankDetailSheet = false
        showLevelSystemPage = false
        gameState.dismissPromotionRequirementsGuidanceAlert()
        var compensation = 0
        gameState.runMutedPromotionGuidanceEmittingForBatchWrites {
            gameState.competitiveScore = targetScore
            gameState.assetReward += reward.assetValue
            gameState.refreshPromotionEligibleFlag()
            compensation = gameState.flushCompetitiveCompensationFromSoftCapOverflowXP()
            gameState.rankIndex = targetRankIndex
        }
        promotionScoreGain = max(0, targetScore - beforeScore) + compensation
        rankPromotionCelebrationContext = ActionRankPromotionCelebrationContext(
            fromRankIndex: fromIndex,
            toRankIndex: targetRankIndex,
            scoreBefore: beforeScore,
            scoreGain: promotionScoreGain,
            scoreTarget: targetScore,
            coinReward: reward.goldCoins,
            chestRewardCount: reward.chestCount,
            chestRewardTitle: reward.chestTitle,
            assetReward: reward.assetValue
        )
    }

    private func oneTapPromoteSubTierForPreview() {
        let current = gameState.rankIndex
        guard current < totalRankLevels() - 1 else { return }
        let next = min(current + 1, totalRankLevels() - 1)
        let beforeScore = gameState.competitiveScore
        let targetScore = max(beforeScore, promotionPointsRequirement(forRankIndex: current) ?? beforeScore)
        let reward = promotionReward(forTargetRankIndex: next)

        promotedFromRankIndex = current
        promotedToRankIndex = next
        promotedFromRankTitle = rankDisplay(forRankIndex: current).title
        promotedRankTitle = rankDisplay(forRankIndex: next).title
        promotedFromRankAsset = rankBadgeAsset(forRankIndex: current)
        promotedToRankAsset = rankBadgeAsset(forRankIndex: next)
        promotionScoreBefore = beforeScore
        promotionScoreTarget = targetScore
        promotionScoreGain = max(0, targetScore - beforeScore)
        promotionCoinReward = reward.goldCoins
        promotionChestRewardCount = reward.chestCount
        promotionChestRewardTitle = reward.chestTitle
        promotionAssetReward = reward.assetValue

        /// Debug 晋升必须作为单一呈现事务：先封住自动段位详情，再完成段位状态落地，
        /// 最后切庆祝页，确保奖励页和主页徽章第一帧都使用新段位。
        userDismissedAutoPromotionRankDetailWhileEligible = true
        showActionRankDetailSheet = false
        showLevelSystemPage = false
        gameState.rankIndex = next
        gameState.assetReward += reward.assetValue
        gameState.refreshPromotionEligibleFlag()
        rankPromotionCelebrationContext = ActionRankPromotionCelebrationContext(
            fromRankIndex: current,
            toRankIndex: next,
            scoreBefore: beforeScore,
            scoreGain: promotionScoreGain,
            scoreTarget: targetScore,
            coinReward: reward.goldCoins,
            chestRewardCount: reward.chestCount,
            chestRewardTitle: reward.chestTitle,
            assetReward: reward.assetValue
        )
    }

    private func oneTapLevelUpForPreview() {
        let oldLevel = gameState.level
        let oldXP = gameState.xp
        let newLevel = oldLevel + 1
        gameState.level = newLevel
        gameState.xp = 0
        let required = xpRequiredForNextLevel(level: oldLevel)
        let gainedForDisplay = max(1, required - oldXP)
        handleLevelUp(from: oldLevel, to: newLevel, xpGainForDisplay: gainedForDisplay)
    }

    /// 调试：跳到指定等级，`xp` 清零；静默结算跨段奖励（每 5 级 +500、里程碑 10/20/50/80），不弹出晋升页。
    private func oneTapJumpToLevelForPreview(_ targetLevel: Int) {
        let newLevel = max(1, targetLevel)
        let oldLevel = gameState.level
        guard newLevel != oldLevel || gameState.xp != 0 else {
            gameState.level = newLevel
            gameState.xp = 0
            return
        }

        applyLevelJumpRewards(from: oldLevel, to: newLevel)

        gameState.level = newLevel
        gameState.xp = 0

        levelUpToastText = "已达 Lv.\(newLevel)"
        withAnimation(.spring(response: 0.35, dampingFraction: 0.88)) {
            showLevelUpToast = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            withAnimation(.easeOut(duration: 0.2)) {
                showLevelUpToast = false
            }
        }
    }

    /// 与 `handleLevelUp` 一致的奖励入账（`/5` 档与 Lv10/20/50/80 里程碑），不打开庆祝表单。
    private func applyLevelJumpRewards(from oldLevel: Int, to newLevel: Int) {
        guard oldLevel != newLevel else { return }

        guard newLevel > oldLevel else {
            levelRewardMilestone = newLevel / 5
            return
        }

        let oldMilestone = max(levelRewardMilestone, oldLevel / 5)
        let newMilestoneFloor = newLevel / 5
        if newMilestoneFloor > oldMilestone {
            gameState.assetReward += (newMilestoneFloor - oldMilestone) * 500
        }
        levelRewardMilestone = newMilestoneFloor

        for milestone in levelMilestoneTargets()
        where milestone > oldLevel && milestone <= newLevel && !claimedLevelMilestones().contains(milestone) {
            gameState.assetReward += rewardForLevelMilestone(milestone)
            markLevelMilestoneClaimed(milestone)
        }
    }

    private func resetRankProgress() {
        gameState.clearCompetitiveSoftCapOverflowXPBankOnly()
        gameState.rankIndex = 0
        gameState.refreshPromotionEligibleFlag()
    }

    private func resetAllCoreProgress() {
        gameState.resetAllProgress()
        tasks = makeDefaultActionTasks()
        activeTaskID = nil
        remainingSeconds = 0
        elapsedSeconds = 0
        isPaused = false
        flow = .main
        levelCelebrationContext = nil
        selectedMilestone = ""
        promotionProofUploaded = false
        promotionProofToken = ""
        pendingLevelMilestone = nil
        pendingLevelMilestoneReward = 0
    }

    private func appendCertificate(milestone: String, proofToken: String, rankTitle: String) {
        var certs = (try? JSONDecoder().decode([MilestoneCertificate].self, from: Data(milestoneCertificatesStore.utf8))) ?? []
        certs.append(
            MilestoneCertificate(
                id: UUID().uuidString,
                milestone: milestone,
                proofToken: proofToken,
                rankTitle: rankTitle,
                dateISO: ISO8601DateFormatter().string(from: Date())
            )
        )
        if let data = try? JSONEncoder().encode(certs),
           let encoded = String(data: data, encoding: .utf8) {
            milestoneCertificatesStore = encoded
        }
    }

    /// 加满竞技分与里程碑 JSON（与段位晋段所需封顶对齐），便于本地验证「积分 / 里程碑 / 活跃日」分立条件。
    private func fillMaxCompetitiveScoreAndMilestoneCertificatesForTest() {
        gameState.runMutedPromotionGuidanceEmittingForBatchWrites {
            let peakThreshold = GameState.rankConfigs.map(\.threshold).max() ?? 32_000
            gameState.competitiveScore = max(gameState.competitiveScore, peakThreshold + 5_000)
            let maxMilestones = max(
                GameState.rankConfigs.map(\.requiredMilestones).max() ?? 0,
                5
            )
            var certs = (try? JSONDecoder().decode([MilestoneCertificate].self, from: Data(milestoneCertificatesStore.utf8))) ?? []
            if certs.count < maxMilestones {
                let start = certs.count
                for i in start..<maxMilestones {
                    certs.append(
                        MilestoneCertificate(
                            id: UUID().uuidString,
                            milestone: "调试里程碑 \(i + 1)",
                            proofToken: "debug-proof-\(UUID().uuidString)",
                            rankTitle: "调试填满",
                            dateISO: ISO8601DateFormatter().string(from: Date())
                        )
                    )
                }
                if let data = try? JSONEncoder().encode(certs),
                   let encoded = String(data: data, encoding: .utf8) {
                    milestoneCertificatesStore = encoded
                }
            }
            gameState.refreshMilestoneCountIfPossible()
        }
        gameState.presentPromotionGuidanceAfterDebugToolbarTap()
    }

    private func handleLevelUp(from oldLevel: Int, to newLevel: Int, xpGainForDisplay: Int) {
        guard newLevel > oldLevel else { return }
        PlayerLevelUpSFX.play()

        /// 等级庆祝与段位详情 / 等级系统同为 `fullScreenCover`，不能叠两层。
        showActionRankDetailSheet = false
        showLevelSystemPage = false

        levelUpToastText = "Level Up! Lv.\(newLevel)"
        withAnimation(.spring(response: 0.35, dampingFraction: 0.88)) {
            showLevelUpToast = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            withAnimation(.easeOut(duration: 0.2)) {
                showLevelUpToast = false
            }
        }

        let oldMilestone = max(levelRewardMilestone, oldLevel / 5)
        let newMilestone = newLevel / 5
        if newMilestone > oldMilestone {
            let newlyReachedCount = newMilestone - oldMilestone
            gameState.assetReward += newlyReachedCount * 500
        }
        levelRewardMilestone = newMilestone

        levelCelebrateTo = newLevel
        let milestone = nextUnclaimedLevelMilestone(in: oldLevel...newLevel)
        pendingLevelMilestone = milestone
        if let milestone {
            let reward = rewardForLevelMilestone(milestone)
            pendingLevelMilestoneReward = reward
            gameState.assetReward += reward
            markLevelMilestoneClaimed(milestone)
        } else {
            pendingLevelMilestoneReward = 0
        }
        levelCelebrationContext = ActionLevelCelebrationContext(
            fromLevel: oldLevel,
            toLevel: newLevel,
            xpRequiredPreviousTier: xpRequiredForNextLevel(level: oldLevel),
            xpGain: xpGainForDisplay
        )
    }

    private func levelMilestoneTargets() -> [Int] {
        [10, 20, 50, 80]
    }

    private func rewardForLevelMilestone(_ level: Int) -> Int {
        switch level {
        case 10: return 1_000
        case 20: return 2_000
        case 50: return 5_000
        case 80: return 10_000
        default: return 0
        }
    }

    private func claimedLevelMilestones() -> Set<Int> {
        guard let data = levelMilestoneClaimedStore.data(using: .utf8),
              let arr = try? JSONDecoder().decode([Int].self, from: data) else {
            return []
        }
        return Set(arr)
    }

    private func markLevelMilestoneClaimed(_ level: Int) {
        var set = claimedLevelMilestones()
        set.insert(level)
        let arr = Array(set).sorted()
        if let data = try? JSONEncoder().encode(arr),
           let encoded = String(data: data, encoding: .utf8) {
            levelMilestoneClaimedStore = encoded
        }
    }

    private func nextUnclaimedLevelMilestone(in range: ClosedRange<Int>) -> Int? {
        let claimed = claimedLevelMilestones()
        return levelMilestoneTargets().first { range.contains($0) && !claimed.contains($0) }
    }

    private var completedTasksSheetView: some View {
        NavigationStack {
            List {
                if completedTasks.isEmpty {
                    Text("暂无已完成任务")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(completedTasks) { task in
                        Button {
                            pendingCompletedTaskDetailItem = CompletedTaskDetailNavItem(
                                taskId: task.id,
                                taskName: task.name,
                                estimatedMinutes: task.estimatedMinutes,
                                completedAt: task.completedAtTimeInterval.map { Date(timeIntervalSince1970: $0) }
                            )
                            showingCompletedTasksSheet = false
                        } label: {
                            HStack(alignment: .center, spacing: 10) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(task.name).font(.headline).foregroundStyle(.primary)
                                    Text("\(task.type.rawValue) · \(task.estimatedMinutes) 分钟")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(.tertiary)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    .onDelete { offsets in
                        for index in offsets {
                            deleteTask(completedTasks[index].id)
                        }
                    }
                }
            }
            .navigationTitle("已完成任务")
        }
    }
}

private struct ActionRankBanner: View {
    let scale: CGFloat
    let rankIndex: Int
    let rankTitle: String
    let levelValue: Int
    let xpValue: Int
    let maxXP: Int
    let progress: Double
    /// 是否与「进阶」相关的视觉高亮（待突破积分/里程碑条件或只差活跃天数）。
    let promotionHighlightActive: Bool
    /// 分、里程碑与累计活跃日均满足。
    let promotionShowsReadyBadge: Bool
    /// 分与里程碑已满，天数不足时的说明（含剩余天数）。
    let promotionPracticeShortfallHint: String?
    let onTap: () -> Void
    let onLevelTap: () -> Void
    private var badgeAsset: String { rankBadgeAsset(forRankIndex: rankIndex) }
    private var bannerBadgeSize: CGFloat {
        badgeAsset == "5005" ? (172 * scale) : (148 * scale)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6 * scale) {
            // Rank section – taps to rank detail（徽章图常有透明边，须 contentShape 才能整块可点；ScrollView 内用 borderless 更稳）
            Button(action: onTap) {
                HStack(spacing: 10 * scale) {
                    Image(badgeAsset)
                        .renderingMode(.original)
                        .resizable()
                        .scaledToFit()
                        .frame(width: bannerBadgeSize, height: bannerBadgeSize)
                        .contentShape(Rectangle())
                    VStack(alignment: .leading, spacing: 2 * scale) {
                        Text(rankTitle)
                            .gameFont(.heroLarge, scale: scale)
                            .foregroundStyle(.white)
                            .shadow(color: .black.opacity(0.24), radius: 2, x: 0, y: 1)
                        Text("XP \(xpValue)/\(maxXP)")
                            .gameFont(.chip, scale: scale)
                            .foregroundStyle(.white.opacity(0.95))
                    }
                    Spacer()
                    Group {
                        if let hint = promotionPracticeShortfallHint {
                            Text(hint)
                                .gameFont(.caption, scale: scale)
                                .foregroundStyle(Color.white.opacity(0.94))
                                .multilineTextAlignment(.trailing)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: 190 * scale, alignment: .trailing)
                                .shadow(color: .black.opacity(0.35), radius: 2, x: 0, y: 1)
                        } else if promotionShowsReadyBadge {
                            Text("待突破")
                                .gameFont(.chip, scale: scale)
                                .foregroundStyle(.white)
                                .padding(.horizontal, 8 * scale)
                                .padding(.vertical, 4 * scale)
                                .background(Color.orange, in: Capsule())
                                .opacity(0.82)
                        }
                    }
                }
                .padding(.vertical, 6 * scale)
                .padding(.horizontal, 8 * scale)
                .frame(maxWidth: .infinity, alignment: .center)
                .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)

            // Level XP bar – taps to level system page
            Button(action: onLevelTap) {
                HStack(spacing: 8 * scale) {
                    Text("Lv.\(levelValue)")
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(.white.opacity(0.95))
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.3))
                            Capsule().fill(promotionHighlightActive ? Color.orange : Color.green)
                                .frame(width: geo.size.width * progress)
                        }
                    }
                    .frame(height: 8 * scale)
                    Image(systemName: "chevron.right")
                        .gameFont(.microBold, scale: scale)
                        .foregroundStyle(.white.opacity(0.70))
                }
                .padding(.horizontal, 8 * scale)
                .padding(.bottom, 6 * scale)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
        }
    }
}

private struct ActionRankDetailPage: View {
    @EnvironmentObject private var gameState: GameState
    let scale: CGFloat
    let onBack: () -> Void
    /// 三色条件齐备时展示「进入晋级挑战」；由行动页注入以进入 `ActionPromotionChallengePage`。
    var onEnterPromotionChallenge: (() -> Void)? = nil

    private var currentRank: CurrentRankState { gameState.currentRank }
    private var currentRankDisplay: RankDisplay { rankDisplay(forRankIndex: gameState.rankIndex) }
    private var badgeAsset: String { rankBadgeAsset(forRankIndex: gameState.rankIndex) }
    private var heroBadgeSize: CGFloat { badgeAsset == "5005" ? (200 * scale) : (180 * scale) }
    private var inlineBadgeSize: CGFloat { badgeAsset == "5005" ? (62 * scale) : (56 * scale) }
    private var nextRankName: String { gameState.nextRankConfig?.name ?? "已达最高段位" }
    private var pointsToNextRank: Int {
        guard let nextThreshold = currentRank.nextThreshold else { return 0 }
        return max(0, nextThreshold - gameState.competitiveScore)
    }
    private var progressText: String { "\(Int((currentRank.progress * 100).rounded()))% 进度条" }
    private var expectedFocusHours: Int {
        guard pointsToNextRank > 0 else { return 0 }
        return Int(ceil(Double(pointsToNextRank) / Double(RankPointConstants.focusPointsPerHour)))
    }
    /// 晋升必备条件展示用：未满级为「下一大段」门槛；已满级（王者）为当前大段 `RankConfig`（15000 / 365 / 12）。
    private var promotionTierGateConfig: RankConfig {
        gameState.nextRankConfig ?? gameState.currentRankConfig
    }
    private var nextMilestoneRequirement: Int { promotionTierGateConfig.requiredMilestones }
    private var nextActiveDayRequirement: Int { promotionTierGateConfig.requiredDays }
    private var nextScoreRequirement: Int { promotionTierGateConfig.threshold }
    private var wealthScoreText: String { gameState.userStats.wealth.formatted() }
    private var scoreProgressToNext: Double {
        let next = promotionTierGateConfig
        let cur = currentRank.currentThreshold
        let span = max(1, next.threshold - cur)
        return min(1, max(0, Double(gameState.competitiveScore - cur) / Double(span)))
    }
    private var rankShareText: String {
        "我在 Life OS 当前段位 \(currentRankDisplay.title)，竞技分 \(gameState.competitiveScore)，距离\(nextRankName)还差 \(pointsToNextRank) 分。"
    }

    var body: some View {
        GeometryReader { geo in
            let s = geo.size.width / 486
            ZStack(alignment: .top) {
                Image("0bfde")
                    .interpolation(.high)
                    .antialiased(true)
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    Spacer().frame(height: geo.safeAreaInsets.top + 12 * s)
                    rankDetailTopBar(s: s)
                        .padding(.horizontal, 22 * s)

                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(spacing: 10 * s) {
                            rankDetailHeroCard(s: s)
                            promotionRequirementsCard(s: s)
                            promotionChallengeEntryRow(s: s)
                            rankPointRulesCard(s: s)
                            rankLadderCard(s: s)
                        }
                        .padding(.horizontal, 24 * s)
                        .padding(.top, 14 * s)
                        .padding(.bottom, 24 * s)
                    }
                    .background(.clear)
                    .scrollContentBackground(.hidden)
                }
                .background(.clear)
            }
            .ignoresSafeArea()
        }
    }

    private func rankDetailTopBar(s: CGFloat) -> some View {
        HStack {
            iconBtn("chevron.left", onTap: onBack)
            Spacer()
            HStack(spacing: 8 * s) {
                Image(systemName: "laurel.leading")
                Text("段位详情")
                    .gameFont(.heroLarge, scale: s)
                Image(systemName: "laurel.trailing")
            }
            .foregroundStyle(.white)
            .shadow(color: Color(red: 0.05, green: 0.34, blue: 0.72).opacity(0.55), radius: 2 * s, y: 1 * s)
            Spacer()
            ShareLink(item: rankShareText) {
                Image(systemName: "square.and.arrow.up")
                    .gameFont(.subtitle, scale: scale)
                    .foregroundStyle(Color(red: 0.20, green: 0.28, blue: 0.30))
                    .frame(width: 42 * scale, height: 42 * scale)
                    .background(RoundedRectangle(cornerRadius: 14 * scale, style: .continuous).fill(Color.white.opacity(0.96)))
            }
            .buttonStyle(.plain)
        }
    }

    private func rankDetailHeroCard(s: CGFloat) -> some View {
        HStack(alignment: .center, spacing: 10 * s) {
            VStack(spacing: 4 * s) {
                Image(badgeAsset)
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 145 * s, height: 145 * s)
                Text(currentRankDisplay.title)
                    .gameFont(.hero, scale: s)
                    .foregroundStyle(Color(red: 0.08, green: 0.16, blue: 0.30))
                starRow(count: rankSubTierLitStarCount(forRankIndex: gameState.rankIndex), s: s)
            }
            .frame(width: 164 * s)

            VStack(alignment: .leading, spacing: 9 * s) {
                requirementLine(icon: "trophy.fill", color: .orange, text: "距离\(nextRankName)还需：\(pointsToNextRank) 竞技分", s: s)
                requirementLine(icon: "clock.badge.checkmark.fill", color: Color(red: 0.08, green: 0.55, blue: 0.85), text: "累计活跃天数：\(gameState.accumulatedActiveDays) 天", s: s)
                requirementLine(icon: "rosette", color: Color(red: 0.95, green: 0.68, blue: 0.10), text: "里程碑还需：\(max(0, nextMilestoneRequirement - gameState.milestoneCount)) 个", s: s)

                HStack {
                    Text("竞技分进度")
                    Text("\(gameState.competitiveScore) / \(nextScoreRequirement)")
                    Spacer()
                    Text("\(Int((scoreProgressToNext * 100).rounded()))%")
                }
                .gameFont(.captionHeavy, scale: s)
                .foregroundStyle(Color(red: 0.04, green: 0.22, blue: 0.48))
                progressBar(value: scoreProgressToNext, s: s)

                HStack(spacing: 8 * s) {
                    Text("下一段位:")
                        .gameFont(.chip, scale: s)
                    if let nextIndex = min(gameState.rankIndex + rankSubTierCount(), totalRankLevels() - 1) as Int? {
                        Image(rankBadgeAsset(forRankIndex: nextIndex))
                            .renderingMode(.original)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 54 * s, height: 44 * s)
                    }
                    Text(nextRankName)
                        .gameFont(.rowTitle, scale: s)
                        .foregroundStyle(Color(red: 0.74, green: 0.44, blue: 0.04))
                }

                Text("身价分：\(wealthScoreText)")
                    .gameFont(.bodyBold, scale: s)
                    .foregroundStyle(Color(red: 0.20, green: 0.30, blue: 0.45))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 16 * s)
        .padding(.vertical, 13 * s)
        .rankDetailCard(s: s)
    }

    private func promotionRequirementsCard(s: CGFloat) -> some View {
        VStack(spacing: 10 * s) {
            HStack {
                Label("晋升必备条件", systemImage: "list.clipboard.fill")
                    .gameFont(.section, scale: s)
                    .foregroundStyle(Color(red: 0.06, green: 0.36, blue: 0.78))
                Spacer()
                Text("共 3 项条件，全部满足后方可晋升")
                    .gameFont(.microBold, scale: s)
                    .foregroundStyle(Color(red: 0.10, green: 0.34, blue: 0.64))
            }
            VStack(spacing: 0) {
                requirementGridRow(title: "竞技分", required: "\(nextScoreRequirement)", current: "\(gameState.competitiveScore)", met: gameState.competitiveScore >= nextScoreRequirement, s: s)
                requirementGridRow(title: "累积活跃天数", required: "\(nextActiveDayRequirement) 天", current: "\(gameState.accumulatedActiveDays) 天", met: gameState.accumulatedActiveDays >= nextActiveDayRequirement, s: s)
                requirementGridRow(title: "里程碑数量", required: "\(nextMilestoneRequirement) 个", current: "\(gameState.milestoneCount) 个", met: gameState.milestoneCount >= nextMilestoneRequirement, s: s)
            }
            .padding(.vertical, 8 * s)
            .background(RoundedRectangle(cornerRadius: 10 * s).fill(Color.white.opacity(0.70)))
            Text("三个条件缺一不可，全部满足后方可晋升")
                .gameFont(.chip, scale: s)
                .foregroundStyle(Color(red: 0.16, green: 0.44, blue: 0.72))
        }
        .padding(14 * s)
        .rankDetailCard(s: s)
    }

    @ViewBuilder
    private func promotionChallengeEntryRow(s: CGFloat) -> some View {
        if gameState.promotionEligibleForChallenge, let enter = onEnterPromotionChallenge {
            Button(action: enter) {
                HStack(spacing: 10 * s) {
                    Image(systemName: "flag.checkered.2.crossed")
                        .gameFont(.statValue, scale: s)
                    VStack(alignment: .leading, spacing: 4 * s) {
                        Text("条件已齐，进入晋级挑战")
                            .gameFont(.section, scale: s)
                        Text("上传晋级凭证并确认突破，完成大段晋升")
                            .gameFont(.hint, scale: s)
                            .foregroundStyle(.white.opacity(0.88))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right.circle.fill")
                        .gameFont(.statValue, scale: s)
                }
                .foregroundStyle(.white)
                .padding(16 * s)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.12, green: 0.48, blue: 0.92),
                                    Color(red: 0.05, green: 0.32, blue: 0.78)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.35), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
        }
    }

    private func rankPointRulesCard(s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 8 * s) {
            Label("竞技分获取规则（心流密度档位）", systemImage: "chart.bar.fill")
                .gameFont(.section, scale: s)
                .foregroundStyle(Color(red: 0.06, green: 0.36, blue: 0.78))
            ruleLine(icon: "clock", title: "专注 0–120 分钟", value: "\(RankPointConstants.focusPointsPerHourFirstBand) 分/小时", s: s)
            ruleLine(icon: "clock.badge", title: "专注 121–300 分钟", value: "\(RankPointConstants.focusPointsPerHourSecondBand) 分/小时", s: s)
            ruleLine(icon: "bolt.fill", title: "专注 301 分钟以上", value: "\(RankPointConstants.focusPointsPerHourThirdBand) 分/小时", s: s)
            ruleLine(icon: "target", title: "主线任务", value: "+\(RankPointConstants.mainLineTaskCompetitivePoints) 分", s: s)
            ruleLine(icon: "flag.fill", title: "支线任务", value: "+\(RankPointConstants.sideLineTaskCompetitivePoints) 分", s: s)
            ruleLine(icon: "star.fill", title: "每日段位进度上限", value: "\(RankPointConstants.dailyCompetitiveProgressCap) 分", s: s)
        }
        .padding(14 * s)
        .rankDetailCard(s: s)
    }

    private func rankLadderCard(s: CGFloat) -> some View {
        VStack(spacing: 8 * s) {
            HStack {
                Label("段位梯度", systemImage: "crown.fill")
                    .gameFont(.section, scale: s)
                    .foregroundStyle(Color(red: 0.06, green: 0.36, blue: 0.78))
                Spacer()
            }
            VStack(spacing: 0) {
                ladderHeader(s: s)
                ForEach(Array(GameState.rankConfigs.dropFirst().enumerated()), id: \.element.id) { idx, cfg in
                    ladderRow(cfg: cfg, rankIndex: min((idx + 1) * rankSubTierCount(), totalRankLevels() - 1), s: s)
                }
            }
            .background(RoundedRectangle(cornerRadius: 9 * s).fill(Color.white.opacity(0.72)))
        }
        .padding(14 * s)
        .rankDetailCard(s: s)
    }

    private var topBar: some View {
        HStack {
            iconBtn("chevron.left", onTap: onBack)
            Spacer()
            HStack(spacing: 8 * scale) {
                iconBtn("arrow.clockwise", onTap: {})
                iconBtn("arrowshape.turn.up.right", onTap: {})
            }
        }
    }

    private var titleRow: some View {
        HStack(spacing: 8 * scale) {
            Text("🛡️")
            Text("段位查看")
                .gameFont(.heroLarge, scale: scale)
                .foregroundStyle(AP.textMain)
            Text("🛡️")
            Spacer()
        }
        .padding(.horizontal, 20 * scale)
    }

    private var heroCard: some View {
        HStack(spacing: 10 * scale) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.92))
                    .frame(width: 104 * scale, height: 104 * scale)
                Image(badgeAsset)
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFit()
                    .frame(width: heroBadgeSize, height: heroBadgeSize)
            }
            VStack(alignment: .leading, spacing: 6 * scale) {
                HStack(spacing: 6 * scale) {
                    Image(badgeAsset)
                        .renderingMode(.original)
                        .resizable()
                        .scaledToFit()
                        .frame(width: inlineBadgeSize, height: inlineBadgeSize)
                    Text(currentRankDisplay.title)
                        .gameFont(.statValue, scale: scale)
                        .foregroundStyle(AP.textMain)
                }
                Text("段位专属质感图标").gameFont(.chip, scale: scale).foregroundStyle(AP.textMain.opacity(0.8))
                Text(pointsToNextRank == 0 ? "当前段位条件已满足" : "距离\(nextRankName)还需 \(pointsToNextRank) 分").gameFont(.rowTitle, scale: scale).foregroundStyle(AP.textMain)
                HStack(spacing: 8 * scale) {
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 4 * scale).fill(Color.gray.opacity(0.2))
                            RoundedRectangle(cornerRadius: 4 * scale).fill(Color(red: 0.20, green: 0.25, blue: 0.36)).frame(width: g.size.width * currentRank.progress)
                        }
                    }
                    .frame(height: 12 * scale)
                    Text(progressText).gameFont(.chip, scale: scale).foregroundStyle(AP.textMain.opacity(0.75))
                }
                Text("下一段位： 🏆 \(nextRankName)").gameFont(.subtitle, scale: scale).foregroundStyle(AP.textMain)
                Group {
                    Text("预计达标路径：")
                    Text("✦  ⏱ 还需专注 \(expectedFocusHours) 小时")
                    Text("✦  🛡️ 驯服怪兽可加速晋升")
                    Text("✦  ⚔️ 攻占关卡可加速晋升")
                }
                .gameFont(.chip, scale: scale)
                .foregroundStyle(AP.textMain.opacity(0.78))
            }
            Spacer()
        }
        .padding(14 * scale)
        .actionCard(scale: scale)
    }

    private var summaryCard: some View {
        let module = gameState.scoreWealthModule
        return HStack {
            Text("🏆  身价 \(module.wealth)")
            Spacer()
            Text("⚔️  竞技分 \(module.competitiveScore)")
            Spacer()
            Text("📊  Lv.\(gameState.level)")
        }
        .gameFont(.section, scale: scale)
        .foregroundStyle(AP.textMain)
        .padding(.horizontal, 18 * scale)
        .padding(.vertical, 12 * scale)
        .actionCard(scale: scale)
    }

    private func promotionHardRows(scale _: CGFloat) -> [String] {
        let cfgs = GameState.rankConfigs
        var lines: [String] = []
        for i in 0..<(cfgs.count - 1) {
            let from = cfgs[i]
            let to = cfgs[i + 1]
            lines.append(
                "\(from.name) → \(to.name)： 竞技分 ≥ \(to.threshold) · 累计活跃天数 ≥ \(to.requiredDays) · 里程碑 ≥ \(to.requiredMilestones)"
            )
        }
        return lines
    }

    private var ruleCard1: some View {
        infoCard(title: "📋 晋升硬性条件（竞技分 + 累计活跃天数 + 里程碑）", rows: promotionHardRows(scale: scale))
    }

    private var ruleCard2: some View { infoCard(title: "📊 段位积分获取规则", rows: [
        "💰 身价 \(gameState.scoreWealthModule.wealthFormula)",
        "⏱ 专注 0–120 分钟：\(RankPointConstants.focusPointsPerHourFirstBand) 分/小时；121–300 分钟：\(RankPointConstants.focusPointsPerHourSecondBand) 分/小时；301 分钟以上：\(RankPointConstants.focusPointsPerHourThirdBand) 分/小时。",
        "🎯 主线任务 +\(RankPointConstants.mainLineTaskCompetitivePoints) 分；支线任务 +\(RankPointConstants.sideLineTaskCompetitivePoints) 分。",
        "🧢 每日段位进度上限：\(RankPointConstants.dailyCompetitiveProgressCap) 分。",
        "📌 晋升三条件缺一不可：竞技分、累计活跃天数、里程碑数。"
    ]) }

    private var privilegeCard: some View { infoCard(title: "🏅 段位专属特权", rows: [
        "⏱ 青铜： 解锁基础全部核心功能",
        "🥈 白银： 自动解锁「联盟」Tab 入口",
        "🦅 黄金： 每日专注收益 +5%经验加成",
        "❄️ 钻石： 解锁全局专属段位皮肤",
        "🛡️ 王者： 「会呼吸的段位」在 **王者** 且累计活跃专注日 ≥ \(RankPointConstants.kingBreathingMinAccumulatedActiveDays) 时激活"
    ]) }

    private func infoCard(title: String, rows: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8 * scale) {
            Text(title).gameFont(.section, scale: scale).foregroundStyle(AP.textMain)
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                Text(row).gameFont(.chip, scale: scale).foregroundStyle(AP.textMain).fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14 * scale)
        .actionCard(scale: scale)
    }

    private func requirementLine(icon: String, color: Color, text: String, s: CGFloat) -> some View {
        HStack(spacing: 8 * s) {
            Image(systemName: icon)
                .gameFont(.rowTitle, scale: s)
                .foregroundStyle(color)
                .frame(width: 20 * s)
            Text(text)
                .gameFont(.chip, scale: s)
                .foregroundStyle(Color(red: 0.07, green: 0.20, blue: 0.44))
        }
    }

    private func progressBar(value: Double, s: CGFloat) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color(red: 0.86, green: 0.88, blue: 0.90))
                Capsule()
                    .fill(LinearGradient(colors: [Color(red: 0.04, green: 0.47, blue: 0.95), Color(red: 0.16, green: 0.63, blue: 1.0)], startPoint: .leading, endPoint: .trailing))
                    .frame(width: geo.size.width * CGFloat(min(1, max(0, value))))
            }
        }
        .frame(height: 11 * s)
    }

    private func starRow(count: Int, s: CGFloat) -> some View {
        HStack(spacing: 3 * s) {
            ForEach(0..<3, id: \.self) { idx in
                Image(systemName: "star.fill")
                    .gameFont(.section, scale: s)
                    .foregroundStyle(idx < count ? Color(red: 1.0, green: 0.70, blue: 0.05) : Color.gray.opacity(0.32))
            }
        }
    }

    private func requirementGridRow(title: String, required: String, current: String, met: Bool, s: CGFloat) -> some View {
        HStack(spacing: 12 * s) {
            Image(systemName: met ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(.system(size: 19 * s, weight: .black))
                .foregroundStyle(met ? Color.green : Color.orange)
            Text(title)
                .gameFont(.chip, scale: s)
                .foregroundStyle(Color(red: 0.08, green: 0.18, blue: 0.32))
                .frame(width: 96 * s, alignment: .leading)
                .fixedSize(horizontal: true, vertical: false)
            Text(required)
                .gameFont(.chip, scale: s)
                .foregroundStyle(Color(red: 0.05, green: 0.34, blue: 0.72))
                .frame(width: 74 * s, alignment: .leading)
            Rectangle()
                .fill(Color.gray.opacity(0.35))
                .frame(width: 1, height: 20 * s)
            Text("当前已达")
                .gameFont(.body, scale: s)
                .foregroundStyle(Color(red: 0.36, green: 0.38, blue: 0.43))
            Text(current)
                .gameFont(.chip, scale: s)
                .foregroundStyle(Color(red: 0.05, green: 0.34, blue: 0.72))
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10 * s)
        .frame(height: 31 * s)
    }

    private func ruleLine(icon: String, title: String, value: String, s: CGFloat) -> some View {
        HStack(spacing: 9 * s) {
            Image(systemName: icon)
                .gameFont(.rowTitle, scale: s)
                .foregroundStyle(Color(red: 0.08, green: 0.45, blue: 0.85))
                .frame(width: 20 * s)
            Text(title)
                .gameFont(.chip, scale: s)
                .foregroundStyle(Color(red: 0.16, green: 0.22, blue: 0.32))
            Spacer()
            Text(value)
                .gameFont(.chip, scale: s)
                .foregroundStyle(Color(red: 0.05, green: 0.20, blue: 0.42))
        }
        .padding(.vertical, 2 * s)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color.gray.opacity(0.10)).frame(height: 1)
        }
    }

    private func ladderHeader(s: CGFloat) -> some View {
        HStack {
            Text("段位").frame(maxWidth: .infinity)
            Text("竞技分需求").frame(maxWidth: .infinity)
            Text("累计活跃天数").frame(maxWidth: .infinity)
            Text("里程碑数量").frame(maxWidth: .infinity)
        }
        .gameFont(.caption, scale: s)
        .foregroundStyle(Color(red: 0.25, green: 0.30, blue: 0.42))
        .frame(height: 26 * s)
        .background(Color(red: 0.93, green: 0.95, blue: 0.98))
    }

    private func ladderRow(cfg: RankConfig, rankIndex: Int, s: CGFloat) -> some View {
        HStack {
            HStack(spacing: 4 * s) {
                Image(rankBadgeAsset(forRankIndex: rankIndex))
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 24 * s, height: 24 * s)
                Text(cfg.name)
            }
            .frame(maxWidth: .infinity)
            Text("\(cfg.threshold) 分").frame(maxWidth: .infinity)
            Text("\(cfg.requiredDays) 天").frame(maxWidth: .infinity)
            Text("\(cfg.requiredMilestones) 个").frame(maxWidth: .infinity)
        }
        .gameFont(.hint, scale: s)
        .foregroundStyle(Color(red: 0.10, green: 0.16, blue: 0.28))
        .frame(height: 29 * s)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color.gray.opacity(0.12)).frame(height: 1)
        }
    }

    private var closeButton: some View {
        Button(action: onBack) {
            Text("关闭")
                .gameFont(.section, scale: scale)
                .foregroundStyle(AP.textMain)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14 * scale)
                .background(RoundedRectangle(cornerRadius: 14 * scale, style: .continuous).fill(Color.white.opacity(0.96)))
        }
        .buttonStyle(.plain)
    }

    private func iconBtn(_ system: String, onTap: @escaping () -> Void) -> some View {
        Button(action: onTap) {
            Image(systemName: system)
                .gameFont(.subtitle, scale: scale)
                .foregroundStyle(Color(red: 0.20, green: 0.28, blue: 0.30))
                .frame(width: 42 * scale, height: 42 * scale)
                .background(RoundedRectangle(cornerRadius: 14 * scale, style: .continuous).fill(Color.white.opacity(0.96)))
        }
        .buttonStyle(.plain)
    }
}

private extension View {
    func actionCard(scale: CGFloat) -> some View {
        background {
            RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                .fill(Color.white.opacity(0.96))
                .shadow(color: .black.opacity(0.08), radius: 8 * scale, y: 2 * scale)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                .strokeBorder(Color.white.opacity(0.85), lineWidth: 1)
        }
    }

    func rankDetailCard(s: CGFloat) -> some View {
        background {
            RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                .fill(Color.white.opacity(0.95))
                .shadow(color: .black.opacity(0.08), radius: 8 * s, y: 3 * s)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                .strokeBorder(Color(red: 0.58, green: 0.86, blue: 0.92).opacity(0.65), lineWidth: 1.2 * s)
        }
    }
}

private struct ActionExpeditionHeader: View {
    let scale: CGFloat
    let subtitle: String?
    var compact: Bool = false

    var body: some View {
        let c = compact
        HStack(spacing: (c ? 6 : 8) * scale) {
            apImage(ActionPic.expeditionLeft, height: (c ? 36 : 48) * scale)
            VStack(alignment: .leading, spacing: (c ? 2 : 3) * scale) {
                Text("今日远征")
                    .font(.system(size: (c ? 17 : 21) * scale, weight: .heavy))
                    .foregroundStyle(Color(red: 0.13, green: 0.47, blue: 0.42))
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: (c ? 10 : 11) * scale, weight: .semibold))
                        .foregroundStyle(Color(red: 0.33, green: 0.42, blue: 0.44))
                        .lineLimit(c ? 1 : 2)
                }
            }
            Spacer(minLength: 0)
            apImage(ActionPic.expeditionRight, height: (c ? 38 : 50) * scale)
        }
        .padding(.horizontal, (c ? 10 : 12) * scale)
        .padding(.vertical, (c ? 6 : 10) * scale)
        .background {
            if c {
                InsightPanelChrome.mainCardBackground(cornerRadius: 14 * scale, scale: scale)
            } else {
                RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                    .fill(Color.white.opacity(0.9))
                    .overlay {
                        RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.75), lineWidth: 1)
                    }
            }
        }
    }
}

private struct ActionFocusCovenantDecisionPage: View {
    let scale: CGFloat
    @Binding var stake: Int
    let onBack: () -> Void
    let onSign: () -> Void
    let onSkip: () -> Void

    @State private var customStakeText: String = ""
    @State private var showCustomStakeSheet: Bool = false

    var body: some View {
        VStack(spacing: 14 * scale) {
            Spacer().frame(height: AppSafeAreaInset.keyWindowTop() + 10 * scale)
            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .gameFont(.section, scale: scale)
                        .foregroundStyle(Color(red: 0.25, green: 0.52, blue: 0.95))
                        .frame(width: 38 * scale, height: 38 * scale)
                        .background(Circle().fill(Color.white.opacity(0.95)))
                }
                .buttonStyle(.plain)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14 * scale)

            Text("深渊契约")
                .gameFont(.heroLarge, scale: scale)
                .foregroundStyle(AP.textMain)

            VStack(alignment: .leading, spacing: 10 * scale) {
                Text("押注金额")
                    .gameFont(.subtitle, scale: scale)
                HStack(spacing: 18 * scale) {
                    option(30)
                    option(50)
                    option(100)
                    Button("自定义") {
                        customStakeText = "\(stake)"
                        showCustomStakeSheet = true
                    }
                    .gameFont(.chip, scale: scale)
                    .buttonStyle(.plain)
                }
                Text("签约后进入深渊模式；不签约将以沉浸模式直接进入专注。")
                    .gameFont(.body, scale: scale)
                    .foregroundStyle(AP.textMain.opacity(0.75))
            }
            .padding(14 * scale)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16 * scale).fill(Color.white.opacity(0.92)))
            .padding(.horizontal, 14 * scale)

            Button(action: onSign) {
                Text("签订契约并开始专注（\(stake)）")
                    .gameFont(.subtitle, scale: scale)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14 * scale)
                    .background(RoundedRectangle(cornerRadius: 14 * scale).fill(Color(red: 0.25, green: 0.35, blue: 0.90)))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 14 * scale)

            Button(action: onSkip) {
                Text("不签订契约，直接开始")
                    .gameFont(.subtitle, scale: scale)
                    .foregroundStyle(AP.textMain)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13 * scale)
                    .background(RoundedRectangle(cornerRadius: 14 * scale).fill(Color.white.opacity(0.92)))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 14 * scale)

            Spacer(minLength: 0)
        }
        .sheet(isPresented: $showCustomStakeSheet) {
            VStack(spacing: 12 * scale) {
                Text("输入押注金额")
                    .gameFont(.subtitle, scale: scale)
                TextField("例如 66", text: $customStakeText)
                    .keyboardType(.numberPad)
                    .textFieldStyle(.roundedBorder)
                Button("确认") {
                    let raw = Int(customStakeText.trimmingCharacters(in: .whitespacesAndNewlines)) ?? stake
                    stake = max(1, raw)
                    showCustomStakeSheet = false
                }
            }
            .padding(16 * scale)
            .presentationDetents([.height(190 * scale)])
        }
    }

    private func option(_ value: Int) -> some View {
        Button(action: { stake = value }) {
            HStack(spacing: 6 * scale) {
                Circle()
                    .stroke(Color(red: 0.35, green: 0.40, blue: 0.45), lineWidth: 2)
                    .background(Circle().fill(stake == value ? Color(red: 0.23, green: 0.55, blue: 0.94) : .clear).frame(width: 10 * scale, height: 10 * scale))
                    .frame(width: 16 * scale, height: 16 * scale)
                Text("\(value)")
                    .gameFont(.chip, scale: scale)
            }
            .foregroundStyle(AP.textMain)
        }
        .buttonStyle(.plain)
    }
}

private struct ActionTaskCard: View {
    @EnvironmentObject private var gameState: GameState
    let scale: CGFloat
    let task: ActionTaskItem
    let rankLocked: Bool
    let cognitionSnapshot: CognitionTaskProgressSnapshot?
    let onOpenTerritory: () -> Void
    let onStart: () -> Void
    let onOpenFullSOP: () -> Void

    @State private var showRemainingEnergyTip = false

    private var cognitiveOverloaded: Bool { gameState.currentEnergy <= 0 }
    private var isCognitionSummaryCard: Bool { task.source == .cognitionBreakdown }
    /// 卡片仅展示「任务本身」精力：主线 30、支线 10（专注时长另在结算时扣带宽，不计入此数）。
    private var taskEnergyDisplay: Int {
        task.type == .mainLine
            ? EnergySystemConstants.mainLineSettlementCost
            : EnergySystemConstants.sideLineSettlementCost
    }

    /// 右侧素材图：无底色斑块，PNG 透明区域直接透出卡片底色。
    private var taskIllustrationSlot: some View {
        let asset = resolvedActionTaskIllustrationAsset(for: task)
        return Image(asset)
            .renderingMode(.original)
            .resizable()
            .scaledToFit()
            .frame(width: 132 * scale, height: 108 * scale)
    }

    var body: some View {
        HStack(spacing: 10 * scale) {
            VStack(alignment: .leading, spacing: 7 * scale) {
                VStack(alignment: .leading, spacing: 5 * scale) {
                    Text(task.name)
                        .gameFont(.rowTitle, scale: scale)
                        .foregroundStyle(AP.textMain)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 8 * scale) {
                        Text(task.type.rawValue)
                            .gameFont(.captionHeavy, scale: scale)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10 * scale)
                            .padding(.vertical, 3 * scale)
                            .background(task.type == .mainLine ? AP.blue : AP.green, in: Capsule())
                        Button(action: onOpenTerritory) {
                            Text(task.source.rawValue)
                                .gameFont(.captionBold, scale: scale)
                                .foregroundStyle(Color(red: 0.28, green: 0.36, blue: 0.46))
                                .padding(.horizontal, 8 * scale)
                                .padding(.vertical, 3 * scale)
                                .background(Color(red: 0.90, green: 0.94, blue: 1.0), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }

                if isCognitionSummaryCard {
                    let done = cognitionSnapshot?.doneCount ?? 0
                    let total = cognitionSnapshot?.totalCount ?? 0
                    HStack(spacing: 8 * scale) {
                        Text("\(done)/\(total)步")
                            .gameFont(.captionHeavy, scale: scale)
                            .foregroundStyle(Color(red: 0.17, green: 0.45, blue: 0.79))
                            .padding(.horizontal, 10 * scale)
                            .padding(.vertical, 4 * scale)
                            .background(Color(red: 0.88, green: 0.94, blue: 1.0), in: Capsule())
                        Text((cognitionSnapshot?.moduleTag.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false) ? (cognitionSnapshot?.moduleTag ?? "未分组") : "未分组")
                            .gameFont(.chip, scale: scale)
                            .foregroundStyle(Color(red: 0.22, green: 0.55, blue: 0.24))
                            .padding(.horizontal, 9 * scale)
                            .padding(.vertical, 4 * scale)
                            .background(Color(red: 0.89, green: 0.97, blue: 0.90), in: Capsule())
                        Spacer(minLength: 0)
                        Button("查看完整SOP") {
                            onOpenFullSOP()
                        }
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(Color(red: 0.30, green: 0.50, blue: 0.90))
                        .buttonStyle(.plain)
                    }

                    Text(
                        cognitionSnapshot?.nextStep?.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
                            ? "下一步：\(cognitionSnapshot?.nextStep?.title ?? "")"
                            : "已完成全部步骤，去调整 SOP 页面查看复盘记录。"
                    )
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(AP.textMain.opacity(0.92))
                    .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text(task.sourceInsight?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
                        ? "来源洞察：\(task.sourceInsight!.trimmingCharacters(in: .whitespacesAndNewlines))"
                        : (task.type == .mainLine ? "主线推进任务" : "支线提升任务"))
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(AP.textMain.opacity(0.9))
                }

                if let attached = task.attachedCardName?.trimmingCharacters(in: .whitespacesAndNewlines),
                   !attached.isEmpty {
                    Text("已装配认知卡牌：\(attached)")
                        .gameFont(.hint, scale: scale)
                        .foregroundStyle(Color(red: 0.72, green: 0.48, blue: 0.08))
                        .fixedSize(horizontal: false, vertical: true)
                }

                HStack(spacing: 14 * scale) {
                    metric("clock", "\(task.estimatedMinutes)min")
                    metric("dial.medium", "×\(task.difficulty)")
                    Button {
                        gameState.refreshCurrentEnergyIfNewCalendarDay()
                        showRemainingEnergyTip = true
                    } label: {
                        HStack(spacing: 4 * scale) {
                            Text("⚡️")
                                .gameFont(.chip, scale: scale)
                                .accessibilityHidden(true)
                            Text("精力")
                                .gameFont(.chip, scale: scale)
                                .foregroundStyle(AP.textMain)
                            Text("\(taskEnergyDisplay)")
                                .gameFont(.chip, scale: scale)
                                .foregroundStyle(Color.orange)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("精力，本场消耗 \(taskEnergyDisplay)，点击查看剩余")
                }

                Button(action: onStart) {
                    HStack(spacing: 6 * scale) {
                        Image(systemName: actionIcon)
                            .gameFont(.microBold, scale: scale)
                        Text(actionTitle)
                            .gameFont(.bodyBold, scale: scale)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14 * scale)
                    .padding(.vertical, 6 * scale)
                    .background(actionColor, in: Capsule())
                }
                .buttonStyle(.plain)
                .disabled(
                    task.status == .completed ||
                        (rankLocked && task.status == .pending)
                )

                if cognitiveOverloaded, task.status != .completed {
                    Text("认知过载，当前仅能积累汗水经验。")
                        .gameFont(.caption, scale: scale)
                        .foregroundStyle(Color.red.opacity(0.82))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            taskIllustrationSlot
        }
        .padding(.horizontal, 10 * scale)
        .padding(.vertical, 10 * scale)
        .background {
            RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                .fill(cardColor)
                .shadow(color: .black.opacity(0.08), radius: 6, y: 2)
                .overlay {
                    RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.78), lineWidth: 1)
                }
        }
        .opacity(task.status == .completed ? 0.55 : 1.0)
        .alert("精力", isPresented: $showRemainingEnergyTip) {
            Button("好的", role: .cancel) {}
        } message: {
            Text("还剩 \(gameState.currentEnergy) 精力值。")
        }
    }

    private func metric(_ icon: String, _ value: String, iconTint: Color = AP.textMain.opacity(0.7)) -> some View {
        HStack(spacing: 4 * scale) {
            Image(systemName: icon)
                .gameFont(.body, scale: scale)
                .foregroundStyle(iconTint)
            Text(value)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(AP.textMain)
        }
    }

    private var cardColor: Color {
        switch task.status {
        case .pending: return Color.white.opacity(0.93)
        case .inProgress: return Color(red: 0.89, green: 0.97, blue: 0.90)
        case .completed: return Color(red: 0.93, green: 0.96, blue: 0.98)
        }
    }

    private var actionTitle: String {
        if rankLocked && task.status == .pending { return "需先突破段位" }
        switch task.status {
        case .pending: return "开始作战"
        case .inProgress: return "继续作战"
        case .completed: return "已完成"
        }
    }

    private var actionIcon: String {
        switch task.status {
        case .pending, .inProgress: return "play.fill"
        case .completed: return "checkmark"
        }
    }

    private var actionColor: Color {
        switch task.status {
        case .pending: return AP.blue
        case .inProgress: return AP.green
        case .completed: return Color.gray
        }
    }
}

private struct SwipeableTaskRow<Content: View>: View {
    let scale: CGFloat
    let onEdit: () -> Void
    let onDelete: () -> Void
    @ViewBuilder let content: () -> Content

    @State private var offsetX: CGFloat = 0
    @GestureState private var dragX: CGFloat = 0

    private var totalOffset: CGFloat { offsetX + dragX }
    private var actionWidth: CGFloat { 90 * scale }
    private var maxReveal: CGFloat { actionWidth }
    /// 提高横滑触发门槛，减少对纵向滚动的抢占，让任务列表上下滑更灵敏。
    private var horizontalActivateDistance: CGFloat { 28 }
    private var horizontalOpenThreshold: CGFloat { 52 }

    /// 静止时为 0：底层橙/红按钮完全透明，避免右侧透出淡红；滑动后才渐显。
    private var swipeActionsRevealProgress: CGFloat {
        min(1, abs(totalOffset) / max(maxReveal, 1))
    }

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 20)
            .updating($dragX) { value, state, _ in
                guard isHorizontalSwipe(value) else {
                    state = 0
                    return
                }
                let limited = min(max(value.translation.width, -maxReveal), maxReveal)
                state = limited
            }
            .onEnded { value in
                guard isHorizontalSwipe(value) else { return }
                let translation = value.translation.width
                withAnimation(.spring(response: 0.25, dampingFraction: 0.9)) {
                    if translation > horizontalOpenThreshold {
                        offsetX = maxReveal
                    } else if translation < -horizontalOpenThreshold {
                        offsetX = -maxReveal
                    } else {
                        offsetX = 0
                    }
                }
            }
    }

    private var tapToCloseGesture: some Gesture {
        TapGesture().onEnded {
            guard offsetX != 0 else { return }
            withAnimation(.spring(response: 0.25, dampingFraction: 0.9)) {
                offsetX = 0
            }
        }
    }

    /// 仅在「明显横向」时才接管，避免抢占纵向 ScrollView 的手势。
    private func isHorizontalSwipe(_ value: DragGesture.Value) -> Bool {
        let tx = abs(value.translation.width)
        let ty = abs(value.translation.height)
        return tx > horizontalActivateDistance && tx > ty * 2.5
    }

    var body: some View {
        ZStack {
            swipeActionsLayer
            .compositingGroup()
            .opacity(swipeActionsRevealProgress)
            .allowsHitTesting(swipeActionsRevealProgress > 0.12)
            .clipShape(RoundedRectangle(cornerRadius: 16 * scale, style: .continuous))

            content()
                .offset(x: totalOffset)
                .simultaneousGesture(dragGesture)
                .simultaneousGesture(tapToCloseGesture)
        }
        .frame(minHeight: 124 * scale)
        .clipped()
    }

    private var swipeActionsLayer: some View {
        HStack(spacing: 0) {
            Button(action: {
                withAnimation(.spring(response: 0.25, dampingFraction: 0.9)) {
                    offsetX = 0
                }
                onEdit()
            }) {
                HStack(spacing: 5 * scale) {
                    Image(systemName: "pencil")
                    Text("编辑")
                }
                .gameFont(.bodyBold, scale: scale)
                .foregroundStyle(.white)
                .frame(width: actionWidth)
                .frame(maxHeight: .infinity)
                .background(Color.orange)
            }
            Spacer()
            Button(action: {
                withAnimation(.spring(response: 0.25, dampingFraction: 0.9)) {
                    offsetX = 0
                }
                onDelete()
            }) {
                HStack(spacing: 5 * scale) {
                    Image(systemName: "trash")
                    Text("删除")
                }
                .gameFont(.bodyBold, scale: scale)
                .foregroundStyle(.white)
                .frame(width: actionWidth)
                .frame(maxHeight: .infinity)
                .background(Color.red)
            }
        }
    }
}

private struct FocusActivityShareBridge: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

private enum DailyTargetLineSheetMode: String, Identifiable {
    case task
    case minutes
    var id: String { rawValue }
}

private enum DailyTargetLineSetupFocus {
    case task
    case minutes
}

private struct DailyTargetLineSetupSheet: View {
    let scale: CGFloat
    let focus: DailyTargetLineSetupFocus
    let tasks: [TaskItem]
    let minuteRange: ClosedRange<Int>
    let clampMinutes: (Int) -> Int
    @Binding var targetMinutes: Int
    @Binding var linkedTaskId: String
    let onCancel: () -> Void
    let onSave: () -> Void
    let onEditLinkedTask: () -> Void

    private static let quickMinuteOptions = [15, 25, 60]

    private var s: CGFloat { scale }

    @State private var draftMinutes: Int = 15
    @State private var draftTaskId: String = ""
    @State private var customMinutesText: String = ""
    @FocusState private var customMinutesFieldFocused: Bool

    private var sliderLower: Double { Double(max(1, minuteRange.lowerBound)) }
    private var sliderUpper: Double { Double(min(minuteRange.upperBound, 240)) }

    private func syncDraftTextFromMinutes() {
        customMinutesText = "\(draftMinutes)"
    }

    private func commitCustomMinutesText() {
        let digits = customMinutesText.filter(\.isNumber)
        if digits.isEmpty {
            draftMinutes = clampMinutes(draftMinutes)
            syncDraftTextFromMinutes()
            return
        }
        if let v = Int(digits) {
            draftMinutes = clampMinutes(v)
        }
        syncDraftTextFromMinutes()
    }

    private var sheetTitle: String {
        switch focus {
        case .task: return "选择达标任务"
        case .minutes: return "选择达标时长"
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                if focus == .minutes {
                    Section {
                        HStack(spacing: 8 * s) {
                            ForEach(Self.quickMinuteOptions, id: \.self) { m in
                                Button {
                                    draftMinutes = clampMinutes(m)
                                    syncDraftTextFromMinutes()
                                } label: {
                                    Text("\(m) 分")
                                        .gameFont(.chip, scale: s)
                                        .padding(.horizontal, 12 * s)
                                        .padding(.vertical, 8 * s)
                                        .background(
                                            Capsule(style: .continuous)
                                                .fill(
                                                    draftMinutes == m
                                                        ? Color(red: 0.18, green: 0.48, blue: 0.88)
                                                        : Color(.secondarySystemFill)
                                                )
                                        )
                                        .foregroundStyle(draftMinutes == m ? .white : .primary)
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        HStack {
                            Text("达标时长")
                            Spacer()
                            Text("\(draftMinutes) 分钟")
                                .gameFont(.section, scale: s)
                                .foregroundStyle(Color(red: 0.18, green: 0.48, blue: 0.88))
                        }
                        Slider(
                            value: Binding(
                                get: { Double(draftMinutes) },
                                set: {
                                    draftMinutes = clampMinutes(Int($0.rounded()))
                                    syncDraftTextFromMinutes()
                                }
                            ),
                            in: sliderLower ... max(sliderLower, sliderUpper),
                            step: 1
                        )
                        LabeledContent("自定义时长（分钟）") {
                            TextField(
                                "",
                                text: Binding(
                                    get: { customMinutesText },
                                    set: { customMinutesText = $0.filter(\.isNumber) }
                                )
                            )
                            .focused($customMinutesFieldFocused)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .gameFont(.section, scale: s)
                            .foregroundStyle(Color(red: 0.18, green: 0.48, blue: 0.88))
                        }
                        Text("可拖动滑杆或输入 \(minuteRange.lowerBound)～\(minuteRange.upperBound) 之间的任意整数分钟。")
                            .gameFont(.hint, scale: s)
                            .foregroundStyle(.secondary)
                    } header: {
                        Text("今日专注达标时长")
                    }
                }

                if focus == .task {
                    Section {
                        if tasks.isEmpty {
                            Text("暂无可用任务，请先在远征列表添加任务。")
                                .gameFont(.hint, scale: s)
                                .foregroundStyle(.secondary)
                        } else {
                            Picker("达标任务", selection: $draftTaskId) {
                                Text("不绑定（显示「一」）").tag("")
                                ForEach(tasks) { task in
                                    let name = task.name.trimmingCharacters(in: .whitespacesAndNewlines)
                                    let label = name.isEmpty ? "未命名任务" : name
                                    let suffix = task.type == .mainLine ? " · 主线" : " · 支线"
                                    Text(label + suffix).tag(task.id)
                                }
                            }
                            .pickerStyle(.inline)

                            if !draftTaskId.isEmpty {
                                Button {
                                    linkedTaskId = draftTaskId
                                    onEditLinkedTask()
                                } label: {
                                    HStack {
                                        Text("编辑任务详情（名称 / 线路 / 领地）")
                                        Spacer()
                                        Image(systemName: "square.and.pencil")
                                    }
                                    .gameFont(.body, scale: s)
                                }
                            }
                        }
                        Text("选定后，主页「」内会显示任务名；点主页任务名可直接改任务。")
                            .gameFont(.hint, scale: s)
                            .foregroundStyle(.secondary)
                    } header: {
                        Text("达标任务")
                    }
                }
            }
            .navigationTitle(sheetTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("完成") {
                        commitCustomMinutesText()
                        customMinutesFieldFocused = false
                    }
                    .fontWeight(.semibold)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { onCancel() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        commitCustomMinutesText()
                        customMinutesFieldFocused = false
                        targetMinutes = draftMinutes
                        linkedTaskId = draftTaskId
                        onSave()
                    }
                    .fontWeight(.bold)
                }
            }
            .onAppear {
                draftMinutes = clampMinutes(targetMinutes)
                draftTaskId = linkedTaskId
                syncDraftTextFromMinutes()
            }
            .onChange(of: draftMinutes) { _, _ in
                guard !customMinutesFieldFocused else { return }
                syncDraftTextFromMinutes()
            }
            .onChange(of: customMinutesFieldFocused) { _, focused in
                if !focused { commitCustomMinutesText() }
            }
        }
    }
}

private struct FocusSessionSetupSheet: View {
    @EnvironmentObject private var gameState: GameState
    let scale: CGFloat
    let clampMinutes: (Int) -> Int
    @Binding var minutes: Int
    @Binding var dailyTargetMinutes: Int
    @Binding var covenantStake: Int
    @Binding var covenantPlannedStart: Date
    @Binding var phoneLockEnabled: Bool
    let onCancel: () -> Void
    let onStart: () -> Void

    private static let sessionDurationPresets = [15, 25, 30, 45, 60, 90]

    private var s: CGFloat { scale }

    @State private var showSessionDurationPicker = false
    @State private var showStartTimePicker = false
    @State private var showCustomStakeSheet = false
    @State private var customStakeText = ""

    private func timeText(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("今日达标时长") {
                        Text("\(dailyTargetMinutes) 分钟")
                            .gameFont(.section, scale: s)
                            .foregroundStyle(Color(red: 0.18, green: 0.48, blue: 0.88))
                    }
                    Text("累计专注达到该时长即达标；可在行动主页点击「今日达标线」卡片修改时长与绑定任务。")
                        .gameFont(.hint, scale: s)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("今日达标线")
                }

                Section {
                    Button {
                        showSessionDurationPicker = true
                    } label: {
                        HStack {
                            Text("设定本局时长")
                            Spacer()
                            Text("\(minutes) 分钟")
                                .gameFont(.section, scale: s)
                                .foregroundStyle(Color(red: 0.18, green: 0.48, blue: 0.88))
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .buttonStyle(.plain)
                    Text("本局倒计时以所选时长为准；默认 15 分钟，可切换其他常用时长。")
                        .gameFont(.hint, scale: s)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("本局时长")
                }

                Section {
                    Button {
                        showStartTimePicker = true
                    } label: {
                        HStack {
                            Text("开始时间设定")
                            Spacer()
                            Text(timeText(covenantPlannedStart))
                                .gameFont(.section, scale: s)
                                .foregroundStyle(Color(red: 0.18, green: 0.48, blue: 0.88))
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .buttonStyle(.plain)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("押注金币设定")
                            .gameFont(.body, scale: s)
                        HStack(spacing: 16) {
                            stakeOption(30)
                            stakeOption(50)
                            stakeOption(100)
                            Button("自定义") {
                                customStakeText = "\(covenantStake)"
                                showCustomStakeSheet = true
                            }
                            .gameFont(.chip, scale: s)
                            .buttonStyle(.plain)
                        }
                    }

                    Toggle("手机锁屏设定", isOn: $phoneLockEnabled)
                    Text("开启后：第 1～3 次切屏警告；第 4 次、单次离开超过 30 秒或关闭 App 将导致本局失败。")
                        .gameFont(.hint, scale: s)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("开局契约")
                }
            }
            .navigationTitle("专注设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { onCancel() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("开始专注") {
                        onStart()
                    }
                    .fontWeight(.bold)
                }
            }
            .onAppear {
                if !Self.sessionDurationPresets.contains(minutes) {
                    minutes = clampMinutes(minutes)
                } else {
                    minutes = clampMinutes(minutes)
                }
                if covenantStake < 1 { covenantStake = 50 }
            }
            .sheet(isPresented: $showSessionDurationPicker) {
                NavigationStack {
                    List {
                        ForEach(Self.sessionDurationPresets, id: \.self) { preset in
                            Button {
                                minutes = clampMinutes(preset)
                                showSessionDurationPicker = false
                            } label: {
                                HStack {
                                    Text("\(preset) 分钟")
                                    Spacer()
                                    if minutes == preset {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(Color(red: 0.18, green: 0.48, blue: 0.88))
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .navigationTitle("选择本局时长")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("取消") { showSessionDurationPicker = false }
                        }
                    }
                }
                .presentationDetents([.medium])
            }
            .sheet(isPresented: $showStartTimePicker) {
                VStack(spacing: 12 * s) {
                    Text("开始时间设定")
                        .gameFont(.subtitle, scale: s)
                    DatePicker(
                        "",
                        selection: $covenantPlannedStart,
                        displayedComponents: .hourAndMinute
                    )
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                    .frame(maxHeight: 180 * s)
                    Button("确认") { showStartTimePicker = false }
                        .gameFont(.rowTitle, scale: s)
                        .fontWeight(.semibold)
                }
                .padding(16 * s)
                .presentationDetents([.height(300 * s)])
            }
            .sheet(isPresented: $showCustomStakeSheet) {
                VStack(spacing: 12 * s) {
                    Text("输入押注金币")
                        .gameFont(.subtitle, scale: s)
                    TextField("例如 66", text: $customStakeText)
                        .keyboardType(.numberPad)
                        .textFieldStyle(.roundedBorder)
                    Button("确认") {
                        let raw = Int(customStakeText.trimmingCharacters(in: .whitespacesAndNewlines)) ?? covenantStake
                        covenantStake = min(9999, max(1, raw))
                        showCustomStakeSheet = false
                    }
                    .gameFont(.rowTitle, scale: s)
                    .fontWeight(.semibold)
                }
                .padding(16 * s)
                .presentationDetents([.height(190 * s)])
            }
        }
    }

    private func stakeOption(_ value: Int) -> some View {
        Button(action: { covenantStake = value }) {
            HStack(spacing: 6 * s) {
                Circle()
                    .stroke(Color(red: 0.35, green: 0.40, blue: 0.45), lineWidth: 2)
                    .background(
                        Circle()
                            .fill(covenantStake == value ? Color(red: 0.23, green: 0.55, blue: 0.94) : .clear)
                            .frame(width: 10 * s, height: 10 * s)
                    )
                    .frame(width: 16 * s, height: 16 * s)
                Text("\(value)")
                    .gameFont(.chip, scale: s)
            }
            .foregroundStyle(.primary)
        }
        .buttonStyle(.plain)
    }
}

/// 「今日第一步」弹窗：选择今日要推进的任务。
private struct FirstStepTaskPickerSheet: View {
    let scale: CGFloat
    let tasks: [AbyssModeSetupTaskOption]
    let initialTaskId: String?
    let onCancel: () -> Void
    let onSelect: (_ taskId: String) -> Void

    @State private var selectedTaskId: String = ""
    private var s: CGFloat { scale }
    private var accent: Color { Color(red: 0.09, green: 0.43, blue: 0.95) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 10 * s) {
                    if tasks.isEmpty {
                        Text("暂无待办任务，请先在远征主页同步或添加任务。")
                            .gameFont(.body, scale: s)
                            .foregroundStyle(AP.textMain.opacity(0.62))
                            .padding(.top, 12 * s)
                    } else {
                        ForEach(tasks) { task in
                            taskRow(task)
                        }
                    }
                }
                .padding(.horizontal, 16 * s)
                .padding(.bottom, 20 * s)
            }
            .background(Color(red: 0.93, green: 0.95, blue: 0.98).ignoresSafeArea())
            .navigationTitle("选择今日任务")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消", action: onCancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("确定") {
                        guard tasks.contains(where: { $0.id == selectedTaskId }) else { return }
                        onSelect(selectedTaskId)
                    }
                    .disabled(!tasks.contains(where: { $0.id == selectedTaskId }))
                }
            }
            .onAppear {
                if let initialTaskId,
                   tasks.contains(where: { $0.id == initialTaskId })
                {
                    selectedTaskId = initialTaskId
                } else {
                    selectedTaskId = tasks.first?.id ?? ""
                }
            }
        }
    }

    private func taskRow(_ task: AbyssModeSetupTaskOption) -> some View {
        let selected = selectedTaskId == task.id
        return Button(action: { selectedTaskId = task.id }) {
            HStack(spacing: 10 * s) {
                VStack(alignment: .leading, spacing: 4 * s) {
                    Text(task.title)
                        .gameFont(.rowTitle, scale: s)
                        .foregroundStyle(AP.textMain)
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)
                    Text(task.lineLabel)
                        .gameFont(.hint, scale: s)
                        .foregroundStyle(selected ? accent : AP.textMain.opacity(0.55))
                }
                Spacer(minLength: 0)
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 18 * s, weight: .semibold))
                    .foregroundStyle(selected ? accent : AP.textMain.opacity(0.28))
            }
            .padding(.horizontal, 12 * s)
            .padding(.vertical, 11 * s)
            .background(
                RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                    .fill(selected ? accent.opacity(0.12) : Color.white.opacity(0.94))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                    .strokeBorder(selected ? accent.opacity(0.55) : Color.clear, lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
    }
}

/// 「今日第一步」弹窗：选择本局专注时长（15 分钟 = 1 枚行动晶石）。
private struct FirstStepDurationPickerSheet: View {
    let scale: CGFloat
    let initialMinutes: Int
    let minuteRange: ClosedRange<Int>
    let onCancel: () -> Void
    let onConfirm: (_ minutes: Int) -> Void

    @State private var minutes: Int = 15
    @State private var showCustomMinutesSheet = false
    @State private var customMinutesText = ""

    private static let minutePresets = [15, 30, 45, 60]
    private var s: CGFloat { scale }
    private var accent: Color { Color(red: 0.09, green: 0.43, blue: 0.95) }
    private var isCustomMinutes: Bool { !Self.minutePresets.contains(minutes) }
    private var crystalReward: Int { FocusCrystalRewardRules.normalSuccessReward(minutes: minutes) }

    var body: some View {
        ScrollView {
            VStack(spacing: 16 * s) {
                Capsule()
                    .fill(Color.secondary.opacity(0.28))
                    .frame(width: 36 * s, height: 5 * s)
                    .padding(.top, 8 * s)

                Text("选择专注时长")
                    .gameFont(.heroLarge, scale: s)
                    .foregroundStyle(AP.textMain)

                Text("每满 15 分钟获得 1 枚行动晶石。本局完成预计 +\(crystalReward) 晶石。")
                    .gameFont(.body, scale: s)
                    .foregroundStyle(AP.textMain.opacity(0.72))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8 * s)

                HStack(spacing: 8 * s) {
                    ForEach(Self.minutePresets, id: \.self) { value in
                        minutesChip(value)
                    }
                }

                Button {
                    customMinutesText = "\(minutes)"
                    showCustomMinutesSheet = true
                } label: {
                    Text(isCustomMinutes ? "自定义 \(minutes) 分" : "自定义时长")
                        .gameFont(.chip, scale: s)
                        .foregroundStyle(isCustomMinutes ? .white : AP.textMain)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11 * s)
                        .background(
                            RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                                .fill(isCustomMinutes ? accent : Color(red: 0.90, green: 0.93, blue: 0.96))
                        )
                }
                .buttonStyle(.plain)

                HStack(spacing: 12 * s) {
                    Button(action: onCancel) {
                        Text("取消")
                            .gameFont(.subtitle, scale: s)
                            .foregroundStyle(AP.textMain)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14 * s)
                            .background(
                                RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                                    .fill(Color.white.opacity(0.94))
                            )
                    }
                    .buttonStyle(.plain)

                    Button(action: { onConfirm(minutes) }) {
                        Text("确定")
                            .gameFont(.subtitle, scale: s)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14 * s)
                            .background(
                                RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                                    .fill(accent)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16 * s)
            .padding(.bottom, 20 * s)
        }
        .background(Color(red: 0.93, green: 0.95, blue: 0.98).ignoresSafeArea())
        .onAppear {
            minutes = max(minuteRange.lowerBound, min(minuteRange.upperBound, initialMinutes))
        }
        .sheet(isPresented: $showCustomMinutesSheet) {
            VStack(spacing: 12 * s) {
                Text("输入专注时长（分钟）")
                    .gameFont(.subtitle, scale: s)
                TextField("例如 45", text: $customMinutesText)
                    .keyboardType(.numberPad)
                    .textFieldStyle(.roundedBorder)
                HStack(spacing: 12 * s) {
                    Button("取消") { showCustomMinutesSheet = false }
                        .gameFont(.rowTitle, scale: s)
                    Button("确认") {
                        let raw = Int(customMinutesText.trimmingCharacters(in: .whitespacesAndNewlines)) ?? minutes
                        minutes = min(minuteRange.upperBound, max(minuteRange.lowerBound, raw))
                        showCustomMinutesSheet = false
                    }
                    .gameFont(.rowTitle, scale: s)
                    .fontWeight(.semibold)
                }
            }
            .padding(16 * s)
            .presentationDetents([.height(210 * max(s, 0.85))])
        }
    }

    private func minutesChip(_ value: Int) -> some View {
        let selected = minutes == value
        return Button(action: { minutes = value }) {
            Text("\(value)分")
                .gameFont(.chip, scale: s)
                .foregroundStyle(selected ? .white : AP.textMain)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11 * s)
                .background(
                    RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                        .fill(selected ? accent : Color(red: 0.90, green: 0.93, blue: 0.96))
                )
        }
        .buttonStyle(.plain)
    }
}

/// 深渊设置弹窗里的可选任务行。
private struct AbyssModeSetupTaskOption: Identifiable, Equatable {
    let id: String
    let title: String
    let lineLabel: String
}

/// 远征主页「深渊模式」弹窗：选择任务与专注时长；晶石押注/成败由 `FocusCrystalRewardRules` 决定。
private struct AbyssModeSetupSheet: View {
    let scale: CGFloat
    let initialMinutes: Int
    let tasks: [AbyssModeSetupTaskOption]
    let initialTaskId: String?
    let onCancel: () -> Void
    let onConfirm: (_ minutes: Int, _ taskId: String) -> Void

    @State private var minutes: Int = 15
    @State private var selectedTaskId: String = ""
    @State private var showCustomMinutesSheet = false
    @State private var customMinutesText = ""

    private static let minutePresets = [15, 30, 45, 60]
    private var s: CGFloat { scale }
    private var accent: Color { Color(red: 0.35, green: 0.28, blue: 0.88) }
    private var isCustomMinutes: Bool { !Self.minutePresets.contains(minutes) }
    private var hasSelectableTask: Bool { tasks.contains(where: { $0.id == selectedTaskId }) }
    private var settlementPreview: FocusCrystalSettlement {
        FocusCrystalRewardRules.settle(mode: .abyss, minutes: minutes, completed: true)
    }
    private var canConfirm: Bool {
        settlementPreview.stake > 0 && hasSelectableTask
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16 * s) {
                Capsule()
                    .fill(Color.secondary.opacity(0.28))
                    .frame(width: 36 * s, height: 5 * s)
                    .padding(.top, 8 * s)

                Text("深渊模式")
                    .gameFont(.heroLarge, scale: s)
                    .foregroundStyle(AP.textMain)

                Text("选择任务与专注时长后签订晶石契约。")
                    .gameFont(.body, scale: s)
                    .foregroundStyle(AP.textMain.opacity(0.72))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8 * s)

                VStack(alignment: .leading, spacing: 10 * s) {
                    Text("选择任务")
                        .gameFont(.subtitle, scale: s)
                        .foregroundStyle(AP.textMain)
                    if tasks.isEmpty {
                        Text("暂无待办任务，请先在远征主页同步或添加任务。")
                            .gameFont(.body, scale: s)
                            .foregroundStyle(AP.textMain.opacity(0.62))
                    } else {
                        VStack(spacing: 8 * s) {
                            ForEach(tasks) { task in
                                taskRow(task)
                            }
                        }
                    }
                }
                .padding(14 * s)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                        .fill(Color.white.opacity(0.94))
                )

                VStack(alignment: .leading, spacing: 10 * s) {
                    Text("专注时长")
                        .gameFont(.subtitle, scale: s)
                        .foregroundStyle(AP.textMain)
                    HStack(spacing: 8 * s) {
                        ForEach(Self.minutePresets, id: \.self) { value in
                            minutesChip(value)
                        }
                    }
                    Button {
                        customMinutesText = "\(minutes)"
                        showCustomMinutesSheet = true
                    } label: {
                        Text(isCustomMinutes ? "自定义 \(minutes) 分" : "自定义时长")
                            .gameFont(.chip, scale: s)
                            .foregroundStyle(isCustomMinutes ? .white : AP.textMain)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11 * s)
                            .background(
                                RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                                    .fill(isCustomMinutes ? accent : Color(red: 0.90, green: 0.93, blue: 0.96))
                            )
                    }
                    .buttonStyle(.plain)
                }
                .padding(14 * s)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                        .fill(Color.white.opacity(0.94))
                )

                VStack(alignment: .leading, spacing: 10 * s) {
                    Text("晶石契约")
                        .gameFont(.subtitle, scale: s)
                        .foregroundStyle(AP.textMain)
                    Text("押注 \(settlementPreview.stake) 晶石")
                        .gameFont(.section, scale: s)
                        .foregroundStyle(accent)
                    Text("成功 +\(settlementPreview.successRewardPreview) 晶石 · 失败 -\(settlementPreview.stake) 晶石")
                        .gameFont(.body, scale: s)
                        .foregroundStyle(AP.textMain.opacity(0.78))
                    Text("规则：每满 15 分钟累加 1 单位（与普通模式相同）。深渊成功翻倍，失败扣除押注。")
                        .gameFont(.hint, scale: s)
                        .foregroundStyle(AP.textMain.opacity(0.62))
                }
                .padding(14 * s)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                        .fill(Color.white.opacity(0.94))
                )

                Text("若中途专注失败则扣除晶石。若专注成功则获得翻倍晶石。")
                    .gameFont(.body, scale: s)
                    .foregroundStyle(Color(red: 0.55, green: 0.28, blue: 0.18))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 10 * s)
                    .padding(.vertical, 12 * s)
                    .frame(maxWidth: .infinity)
                    .background(
                        RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                            .fill(Color(red: 1.0, green: 0.95, blue: 0.88))
                    )

                HStack(spacing: 12 * s) {
                    Button(action: onCancel) {
                        Text("取消")
                            .gameFont(.subtitle, scale: s)
                            .foregroundStyle(AP.textMain)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14 * s)
                            .background(
                                RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                                    .fill(Color.white.opacity(0.94))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                                            .strokeBorder(Color(red: 0.88, green: 0.90, blue: 0.93), lineWidth: 1)
                                    )
                            )
                    }
                    .buttonStyle(.plain)

                    Button(action: {
                        guard hasSelectableTask else { return }
                        onConfirm(minutes, selectedTaskId)
                    }) {
                        Text("确认")
                            .gameFont(.subtitle, scale: s)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14 * s)
                            .background(
                                RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                                    .fill(accent)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(!canConfirm)
                    .opacity(canConfirm ? 1 : 0.45)
                }
            }
            .padding(.horizontal, 16 * s)
            .padding(.bottom, 20 * s)
        }
        .background(Color(red: 0.93, green: 0.95, blue: 0.98).ignoresSafeArea())
        .onAppear {
            minutes = max(1, min(1_440, initialMinutes))
            if let initialTaskId,
               tasks.contains(where: { $0.id == initialTaskId })
            {
                selectedTaskId = initialTaskId
            } else {
                selectedTaskId = tasks.first?.id ?? ""
            }
        }
        .sheet(isPresented: $showCustomMinutesSheet) {
            customNumberEditor(
                title: "输入专注时长（分钟）",
                placeholder: "例如 45",
                text: $customMinutesText,
                onConfirm: {
                    let raw = Int(customMinutesText.trimmingCharacters(in: .whitespacesAndNewlines)) ?? minutes
                    minutes = min(1_440, max(1, raw))
                    showCustomMinutesSheet = false
                },
                onCancel: { showCustomMinutesSheet = false }
            )
            .presentationDetents([.height(210 * max(s, 0.85))])
        }
    }

    private func taskRow(_ task: AbyssModeSetupTaskOption) -> some View {
        let selected = selectedTaskId == task.id
        return Button(action: { selectedTaskId = task.id }) {
            HStack(spacing: 10 * s) {
                VStack(alignment: .leading, spacing: 4 * s) {
                    Text(task.title)
                        .gameFont(.rowTitle, scale: s)
                        .foregroundStyle(AP.textMain)
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)
                    Text(task.lineLabel)
                        .gameFont(.hint, scale: s)
                        .foregroundStyle(selected ? accent : AP.textMain.opacity(0.55))
                }
                Spacer(minLength: 0)
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 18 * s, weight: .semibold))
                    .foregroundStyle(selected ? accent : AP.textMain.opacity(0.28))
            }
            .padding(.horizontal, 12 * s)
            .padding(.vertical, 11 * s)
            .background(
                RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                    .fill(selected ? accent.opacity(0.12) : Color(red: 0.90, green: 0.93, blue: 0.96))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                    .strokeBorder(selected ? accent.opacity(0.55) : Color.clear, lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
    }

    private func minutesChip(_ value: Int) -> some View {
        let selected = minutes == value
        return Button(action: { minutes = value }) {
            Text("\(value)分")
                .gameFont(.chip, scale: s)
                .foregroundStyle(selected ? .white : AP.textMain)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11 * s)
                .background(
                    RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                        .fill(selected ? accent : Color(red: 0.90, green: 0.93, blue: 0.96))
                )
        }
        .buttonStyle(.plain)
    }

    private func customNumberEditor(
        title: String,
        placeholder: String,
        text: Binding<String>,
        onConfirm: @escaping () -> Void,
        onCancel: @escaping () -> Void
    ) -> some View {
        VStack(spacing: 12 * s) {
            Text(title)
                .gameFont(.subtitle, scale: s)
            TextField(placeholder, text: text)
                .keyboardType(.numberPad)
                .textFieldStyle(.roundedBorder)
            HStack(spacing: 12 * s) {
                Button("取消", action: onCancel)
                    .gameFont(.rowTitle, scale: s)
                Button("确认", action: onConfirm)
                    .gameFont(.rowTitle, scale: s)
                    .fontWeight(.semibold)
            }
        }
        .padding(16 * s)
    }
}

private struct AbyssBadgePulseModifier: ViewModifier {
    @State private var pulse = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(pulse ? 1.06 : 1.0)
            .animation(.easeInOut(duration: 0.55).repeatForever(autoreverses: true), value: pulse)
            .onAppear { pulse = true }
    }
}

private struct ActionTerritoryDetailPage: View {
    let scale: CGFloat
    let context: TerritoryDetailContext
    let onClose: () -> Void

    var body: some View {
        ZStack(alignment: .top) {
            Color(red: 0.96, green: 0.985, blue: 1.0).ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12 * scale) {
                    topBar
                    hero
                    statsCard
                    detailCard
                }
                .padding(.horizontal, 12 * scale)
                .padding(.top, AppSafeAreaInset.keyWindowTop() + 8 * scale)
                .padding(.bottom, AppSafeAreaInset.keyWindowBottom() + 24 * scale)
            }
        }
    }

    private var topBar: some View {
        HStack {
            Button(action: onClose) {
                Image(systemName: "chevron.left")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(AP.textMain)
                    .frame(width: 36 * scale, height: 36 * scale)
                    .background(Color.white, in: Circle())
            }
            .buttonStyle(.plain)
            Spacer(minLength: 0)
            Text("\(context.sourceLabel)领地")
                .gameFont(.section, scale: scale)
                .foregroundStyle(AP.textMain)
            Spacer(minLength: 0)
            Color.clear.frame(width: 36 * scale, height: 36 * scale)
        }
    }

    private var hero: some View {
        ZStack(alignment: .bottomLeading) {
            Image("5379a")
                .resizable()
                .scaledToFill()
                .frame(height: 182 * scale)
                .clipped()
            LinearGradient(colors: [.clear, .black.opacity(0.42)], startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 4 * scale) {
                Text("领地实时概览")
                    .font(.system(size: 19 * scale, weight: .heavy))
                    .foregroundStyle(.white)
                Text("来自当前任务池，不使用写死文案")
                    .gameFont(.hint, scale: scale)
                    .foregroundStyle(Color.white.opacity(0.9))
            }
            .padding(12 * scale)
        }
        .frame(height: 182 * scale)
        .clipShape(RoundedRectangle(cornerRadius: 16 * scale, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                .strokeBorder(Color.white.opacity(0.75), lineWidth: 1)
        )
    }

    private var statsCard: some View {
        VStack(alignment: .leading, spacing: 10 * scale) {
            Text("任务状态")
                .gameFont(.subtitle, scale: scale)
                .foregroundStyle(AP.textMain)
            HStack(spacing: 8 * scale) {
                chip("总数", "\(context.totalCount)")
                chip("待开始", "\(context.pendingCount)")
                chip("进行中", "\(context.inProgressCount)")
                chip("已完成", "\(context.completedCount)")
            }
            HStack(spacing: 8 * scale) {
                chip("预计总时长", "\(context.totalEstimatedMinutes)min")
                chip("平均难度", String(format: "%.1f", context.averageDifficulty))
            }
        }
        .padding(12 * scale)
        .background(RoundedRectangle(cornerRadius: 14 * scale).fill(Color.white.opacity(0.95)))
    }

    private var detailCard: some View {
        VStack(alignment: .leading, spacing: 8 * scale) {
            Text("下一步行动")
                .gameFont(.chip, scale: scale)
                .foregroundStyle(AP.textMain)
            Text(context.nextActionTitle)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(Color(red: 0.16, green: 0.24, blue: 0.3))
                .fixedSize(horizontal: false, vertical: true)
            Divider()
            Text("最近任务")
                .gameFont(.chip, scale: scale)
                .foregroundStyle(AP.textMain)
            Text(context.latestTaskTitle)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(Color(red: 0.16, green: 0.24, blue: 0.3))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12 * scale)
        .background(RoundedRectangle(cornerRadius: 14 * scale).fill(Color.white.opacity(0.95)))
    }

    private func chip(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2 * scale) {
            Text(title)
                .gameFont(.caption, scale: scale)
                .foregroundStyle(Color(red: 0.42, green: 0.5, blue: 0.56))
            Text(value)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(AP.textMain)
        }
        .padding(.horizontal, 10 * scale)
        .padding(.vertical, 8 * scale)
        .background(Color(red: 0.93, green: 0.97, blue: 1.0), in: RoundedRectangle(cornerRadius: 10 * scale))
    }
}

/// 草地天空风「专注倒计时」主战面（与设计稿对齐；交互延用既有结算与 SOP）。
private struct BeginnerExpeditionFocusPage: View {
    /// 新手远征「完成本步」需先专注满 1 分钟才可点亮。
    private static let completeStepMinimumElapsedSeconds = 60

    let scale: CGFloat
    let taskTitle: String
    let remainingSeconds: Int
    let elapsedSeconds: Int
    let coinBalance: Int
    let isPaused: Bool
    let onTogglePause: () -> Void
    let onFinishStep: () -> Void
    var showBackgroundInterruptOverlay: Bool = false
    var backgroundInterruptMessage: String = "请保持在专注页面。切屏会暂停新手引导专注，本轮需要重新开始。"
    var onRestartAfterBackgroundInterrupt: () -> Void = {}

    private let refW: CGFloat = 853
    private let refH: CGFloat = 1844

    private var canCompleteStep: Bool {
        elapsedSeconds >= Self.completeStepMinimumElapsedSeconds
    }

    var body: some View {
        GeometryReader { geo in
            let s = max(geo.size.width / refW, geo.size.height / refH)
            let canvasW = refW * s
            let canvasH = refH * s
            let ox = (geo.size.width - canvasW) / 2
            let oy = (geo.size.height - canvasH) / 2

            ZStack {
                ZStack(alignment: .topLeading) {
                    Image("be12")
                        .renderingMode(.original)
                        .resizable()
                        .scaledToFill()
                        .frame(width: canvasW, height: canvasH)
                        .clipped()

                    liveOverlay(scale: s)
                        .frame(width: canvasW, height: canvasH, alignment: .topLeading)
                }
                .offset(x: ox, y: oy)
                .disabled(showBackgroundInterruptOverlay)

                if showBackgroundInterruptOverlay {
                    focusBackgroundInterruptLayer(
                        scale: scale,
                        backgroundInterruptMessage: backgroundInterruptMessage,
                        onRestart: onRestartAfterBackgroundInterrupt
                    )
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .ignoresSafeArea()
        }
    }

    private func liveOverlay(scale s: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            coinPill(scale: s)
                .position(x: 719 * s, y: 145 * s)

            VStack(spacing: 12 * s) {
                HStack(spacing: 9 * s) {
                    Image(systemName: "clock")
                        .font(.system(size: 34 * s, weight: .bold))
                    if isPaused {
                        Text("已暂停")
                            .font(.system(size: 32 * s, weight: .heavy))
                    } else {
                        Text("专注中")
                            .font(.system(size: 32 * s, weight: .heavy))
                    }
                }
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.22), radius: 4 * s, y: 2 * s)

                Text(formattedCountdown(remainingSeconds))
                    .font(.system(size: 90 * s, weight: .black, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.22), radius: 8 * s, y: 4 * s)
            }
            .frame(width: 360 * s)
            .position(x: 426.5 * s, y: 292 * s)

            HStack(spacing: 18 * s) {
                Rectangle()
                    .fill(Color.white.opacity(0.70))
                    .frame(width: 72 * s, height: 2 * s)
                Text("当前步骤")
                    .font(.system(size: 30 * s, weight: .black))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.24), radius: 4 * s, y: 2 * s)
                Rectangle()
                    .fill(Color.white.opacity(0.70))
                    .frame(width: 72 * s, height: 2 * s)
            }
            .position(x: 426.5 * s, y: 524 * s)

            stepCard(scale: s)
                .position(x: 426.5 * s, y: 802 * s)

            bottomControls(scale: s)
                .position(x: 426.5 * s, y: 1710 * s)
        }
    }

    private func coinPill(scale s: CGFloat) -> some View {
        HStack(spacing: 12 * s) {
            Image("628")
                .renderingMode(.original)
                .resizable()
                .scaledToFit()
                .frame(width: 44 * s, height: 44 * s)
            Text("\(max(0, coinBalance))")
                .font(.system(size: 38 * s, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .monospacedDigit()
        }
        .padding(.horizontal, 28 * s)
        .frame(height: 82 * s)
        .background(Capsule(style: .continuous).fill(Color(red: 0.02, green: 0.20, blue: 0.40).opacity(0.74)))
        .overlay(Capsule(style: .continuous).stroke(Color.white.opacity(0.18), lineWidth: 1.2 * s))
    }

    private func stepCard(scale s: CGFloat) -> some View {
        VStack(spacing: 40 * s) {
            ZStack {
                Circle()
                    .fill(LinearGradient(colors: [Color(red: 0.34, green: 0.68, blue: 1.0), Color(red: 0.08, green: 0.39, blue: 0.92)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 144 * s, height: 144 * s)
                    .shadow(color: Color.blue.opacity(0.35), radius: 20 * s, y: 10 * s)
                Image(systemName: "scope")
                    .font(.system(size: 70 * s, weight: .black))
                    .foregroundStyle(.white)
            }

            Text(taskTitle.isEmpty ? "清理一个阻塞项" : taskTitle)
                .font(.system(size: 50 * s, weight: .black))
                .foregroundStyle(Color(red: 0.10, green: 0.10, blue: 0.10))
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.62)
                .lineLimit(2)
                .frame(width: 610 * s, height: 110 * s)

            HStack(spacing: 10 * s) {
                Text("步骤")
                    .font(.system(size: 32 * s, weight: .black))
                    .foregroundStyle(Color(red: 0.36, green: 0.36, blue: 0.38))
                Text("1/1")
                    .font(.system(size: 34 * s, weight: .black))
                    .foregroundStyle(Color(red: 0.04, green: 0.38, blue: 0.92))
            }
        }
        .frame(width: 654 * s, height: 480 * s)
        .background(
            RoundedRectangle(cornerRadius: 48 * s, style: .continuous)
                .fill(Color(red: 0.98, green: 0.96, blue: 0.93).opacity(0.98))
                .shadow(color: .black.opacity(0.18), radius: 15 * s, y: 8 * s)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 48 * s, style: .continuous)
                .stroke(Color.white.opacity(0.85), lineWidth: 2 * s)
        )
    }

    private func bottomControls(scale s: CGFloat) -> some View {
        HStack(spacing: 33 * s) {
            Button(action: onTogglePause) {
                HStack(spacing: 18 * s) {
                    Image(systemName: isPaused ? "play.fill" : "pause.fill")
                    Text("暂停")
                }
                .font(.system(size: 34 * s, weight: .black))
                .foregroundStyle(Color(red: 0.32, green: 0.30, blue: 0.30))
                .frame(width: 296 * s, height: 112 * s)
                .background(Capsule(style: .continuous).fill(Color.white.opacity(0.96)))
                .shadow(color: .black.opacity(0.24), radius: 6 * s, y: 4 * s)
            }
            .buttonStyle(.plain)

            Button(action: onFinishStep) {
                Text("完成本步")
                    .font(.system(size: 38 * s, weight: .black))
                    .foregroundStyle(.white)
                    .frame(width: 386 * s, height: 112 * s)
                    .background(
                        Capsule(style: .continuous)
                            .fill(
                                canCompleteStep
                                    ? LinearGradient(colors: [Color(red: 0.20, green: 0.68, blue: 1.0), Color(red: 0.00, green: 0.31, blue: 0.92)], startPoint: .top, endPoint: .bottom)
                                    : LinearGradient(colors: [Color(red: 0.55, green: 0.58, blue: 0.64), Color(red: 0.38, green: 0.40, blue: 0.46)], startPoint: .top, endPoint: .bottom)
                            )
                    )
                    .shadow(color: Color.blue.opacity(canCompleteStep ? 0.45 : 0.12), radius: 7 * s, y: 4 * s)
            }
            .buttonStyle(.plain)
            .opacity(canCompleteStep ? 1 : 0.55)
            .disabled(!canCompleteStep)
        }
    }

    private func formattedCountdown(_ seconds: Int) -> String {
        let seconds = max(0, seconds)
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }
}

private struct ActionBattlePage: View {
    let scale: CGFloat
    let task: ActionTaskItem
    let plannedSessionMinutes: Int
    let countdownBaselineSeconds: Int
    let usesCountDown: Bool
    let remainingSeconds: Int
    let elapsedSeconds: Int
    let isPaused: Bool
    let onExit: () -> Void
    let onTogglePause: () -> Void
    let onFinishNow: () -> Void
    let onTapArcNeedHelp: () -> Void
    let onShare: () -> Void
    /// 拆解子步骤专注段不允许「提前完成」整段交付，仅允许暂停。
    var allowsEarlySettlement: Bool = true
    var showBackgroundInterruptOverlay: Bool = false
    var backgroundInterruptMessage: String = "请保持在专注页面。切屏会暂停本次专注，本轮需要重新开始。"
    var onRestartAfterBackgroundInterrupt: () -> Void = {}
    var abyssSessionActive: Bool = false
    var showAbyssDepthInterruptOverlay: Bool = false
    var onBattleAppear: () -> Void = {}
    /// 深渊失败弹窗「返回主页」；默认走 `onExit`。
    var onReturnHomeAfterAbyssFail: (() -> Void)? = nil

    @State private var showingTaskDetailPopup = false

    private var ringDiameter: CGFloat { 246 * scale }
    private var ringLineWidth: CGFloat { 16 * scale }

    private var centerSeconds: Int {
        usesCountDown ? max(0, remainingSeconds) : max(0, elapsedSeconds)
    }

    private var livePopupSummary: ActionTaskLivePopupSummary {
        makeActionTaskLivePopupSummary(task: task, plannedMinutes: plannedSessionMinutes)
    }

    private var elapsedFraction: CGFloat {
        let denom = CGFloat(max(1, countdownBaselineSeconds))
        if usesCountDown {
            return 1 - CGFloat(max(0, remainingSeconds)) / denom
        }
        return min(1, CGFloat(max(0, elapsedSeconds)) / denom)
    }

    private var centerTimeText: String {
        let t = centerSeconds
        return String(format: "%02d:%02d", t / 60, t % 60)
    }

    private var elapsedRowText: String {
        let e = max(0, elapsedSeconds)
        return String(format: "%02d:%02d", e / 60, e % 60)
    }

    private var comboMultiplier: Double {
        1.0 + Double(max(0, elapsedSeconds) / 600) * 0.1
    }

    private var headlineXPEstimate: Int {
        max(8, xpReward(taskType: task.type) + max(5, plannedSessionMinutes) * 6)
    }

    /// 圆弧内实时经验：沿用战时 1 秒 1 XP 展示口径。
    private var sessionXpSoFar: Int { max(0, elapsedSeconds) }

    private var immersionLabel: String {
        if isPaused { return "专注已暂停" }
        if abyssSessionActive { return "深渊专注中" }
        return "沉浸模式已开启"
    }

    private var immersionPillTint: (leaf: Color, text: Color, fill: Color) {
        if abyssSessionActive && !isPaused {
            return (
                Color(red: 0.92, green: 0.22, blue: 0.22),
                Color(red: 0.45, green: 0.08, blue: 0.10),
                Color(red: 1.0, green: 0.90, blue: 0.90)
            )
        }
        return (
            Color(red: 0.18, green: 0.62, blue: 0.32),
            Color(red: 0.12, green: 0.42, blue: 0.22),
            Color(red: 0.88, green: 0.98, blue: 0.74)
        )
    }

    var body: some View {
        let headerTop = AppSafeAreaInset.keyWindowTop() + 12 * scale
        let topBarReserve: CGFloat = headerTop + 52 * scale
        let interruptCoversContent = showBackgroundInterruptOverlay || showAbyssDepthInterruptOverlay
        ZStack(alignment: .topLeading) {
            focusBackdrop

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18 * scale) {
                    Color.clear.frame(height: topBarReserve)

                    titleSticker
                        .frame(maxWidth: .infinity)

                    if !interruptCoversContent {
                        immersionPill
                    }

                    currentTaskRibbon

                    arcNeedHelpTapArea
                        .padding(.horizontal, 4 * scale)

                    statisticsStrip
                        .padding(.horizontal, 4 * scale)

                    if !allowsEarlySettlement {
                        Text("本子步骤需在倒计时归零后自动完成，暂不可提前收尾。")
                            .gameFont(.hint, scale: scale)
                            .foregroundStyle(Color.white.opacity(0.92))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 20 * scale)
                    }

                    footerControls
                        .padding(.top, 6 * scale)
                        .padding(.bottom, AppSafeAreaInset.keyWindowBottom() + 86 * scale)
                }
                .padding(.horizontal, 16 * scale)
            }
            .disabled(interruptCoversContent)

            if showAbyssDepthInterruptOverlay {
                abyssDepthInterruptLayer(
                    scale: scale,
                    isAbyssContract: abyssSessionActive,
                    onRestart: onRestartAfterBackgroundInterrupt,
                    onReturnHome: onReturnHomeAfterAbyssFail ?? onExit
                )
            } else if showBackgroundInterruptOverlay {
                focusBackgroundInterruptLayer(
                    scale: scale,
                    backgroundInterruptMessage: backgroundInterruptMessage,
                    onRestart: onRestartAfterBackgroundInterrupt
                )
            }

            VStack(spacing: 0) {
                battleTopBar
                    .padding(.top, headerTop)
                    .padding(.horizontal, 16 * scale)
                Spacer(minLength: 0)
            }
            .allowsHitTesting(true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear(perform: onBattleAppear)
        .alert("任务详情🔎", isPresented: $showingTaskDetailPopup) {
            Button("好的", role: .cancel) {}
        } message: {
            let summary = livePopupSummary
            Text("正在推进：\(summary.progressingTitle)\n\n本次目标：\n\(summary.currentGoal)\n\n预计收益：\n\(summary.expectedBenefitLines.joined(separator: "\n"))")
        }
    }

    private var focusBackdrop: some View {
        Image("img_bg_main")
            .resizable()
            .scaledToFill()
            .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
            .clipped()
            .ignoresSafeArea()
            .allowsHitTesting(false)
    }

    private var battleTopBar: some View {
        HStack(alignment: .center, spacing: 10 * scale) {
            if abyssSessionActive {
                abyssModeBadge(scale: scale)
            } else {
                circleChromeButton(icon: "chevron.left", action: onExit)
            }
            Spacer(minLength: 0)
            taskDetailButton
            circleChromeButton(icon: "square.and.arrow.up", action: onShare)
        }
    }

    private func abyssModeBadge(scale: CGFloat) -> some View {
        HStack(spacing: 5 * scale) {
            Image(systemName: "flame.fill")
                .gameFont(.captionBold, scale: scale)
            Text("深渊模式已开启")
                .gameFont(.captionHeavy, scale: scale)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 10 * scale)
        .padding(.vertical, 6 * scale)
        .background(
            Capsule(style: .continuous)
                .fill(Color(red: 0.88, green: 0.12, blue: 0.16))
        )
        .overlay(
            Capsule(style: .continuous)
                .stroke(Color.white.opacity(0.35), lineWidth: 1)
        )
        .shadow(color: Color.red.opacity(0.45), radius: 6 * scale, y: 2 * scale)
        .modifier(AbyssBadgePulseModifier())
    }

    private func circleChromeButton(icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .gameFont(.section, scale: scale)
                .foregroundStyle(Color(red: 0.18, green: 0.48, blue: 0.88))
                .frame(width: 44 * scale, height: 44 * scale)
                .background {
                    Circle()
                        .fill(Color.white)
                        .shadow(color: Color.black.opacity(0.08), radius: 10 * scale, y: 4 * scale)
                        .overlay(Circle().stroke(Color.black.opacity(0.06), lineWidth: 1))
                }
        }
        .buttonStyle(.plain)
    }

    private var immersionPill: some View {
        let tint = immersionPillTint
        return HStack(spacing: 8 * scale) {
            Image(systemName: abyssSessionActive && !isPaused ? "bolt.fill" : "leaf.fill")
                .gameFont(.rowTitle, scale: scale)
                .symbolRenderingMode(.palette)
                .foregroundStyle(tint.leaf)
            Text(immersionLabel)
                .gameFont(.captionHeavy, scale: scale)
                .foregroundStyle(tint.text)
        }
            .padding(.horizontal, 14 * scale)
            .padding(.vertical, 8 * scale)
            .background(
                Capsule(style: .continuous)
                    .fill(tint.fill)
                    .overlay(Capsule().stroke(Color.white.opacity(0.65), lineWidth: 1))
            )
            .shadow(color: Color.black.opacity(0.06), radius: 10 * scale, y: 3 * scale)
    }

    private var titleSticker: some View {
        (Text("✦ ")
            .gameFont(.chip, scale: scale)
            .foregroundStyle(.white.opacity(0.92))
         + Text(abyssSessionActive ? "深渊专注" : "专注倒计时")
            .font(.system(size: 29 * scale, weight: .black, design: .rounded))
            .foregroundStyle(abyssSessionActive ? Color(red: 0.72, green: 0.10, blue: 0.14) : Color(red: 0.18, green: 0.48, blue: 0.96))
         + Text(" ✦")
            .gameFont(.chip, scale: scale)
            .foregroundStyle(.white.opacity(0.92)))
            .shadow(color: .white.opacity(0.95), radius: 0, x: 0, y: 1)
            .shadow(color: Color.black.opacity(0.12), radius: 2 * scale, y: 1 * scale)
            .multilineTextAlignment(.center)
    }

    /// 与设计稿一致的「圆弧点按 → 需要帮助」。
    private var arcNeedHelpTapArea: some View {
        VStack(spacing: 10 * scale) {
            Button(action: onTapArcNeedHelp) {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.45), lineWidth: ringLineWidth)
                        .frame(width: ringDiameter, height: ringDiameter)
                        .shadow(color: Color(red: 0.55, green: 0.82, blue: 0.98).opacity(0.5), radius: 16 * scale)

                    Circle()
                        .trim(from: 0, to: CGFloat(min(1, max(0, elapsedFraction))))
                        .stroke(
                            AngularGradient(
                                colors: [
                                    Color(red: 0.52, green: 0.86, blue: 0.96),
                                    Color(red: 0.22, green: 0.58, blue: 0.98),
                                    Color(red: 0.72, green: 0.52, blue: 0.98),
                                ],
                                center: .center,
                                angle: .degrees(-20)
                            ),
                            style: StrokeStyle(lineWidth: ringLineWidth, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .frame(width: ringDiameter, height: ringDiameter)
                        .animation(.easeInOut(duration: 0.35), value: elapsedFraction)

                    Circle()
                        .fill(Color.white)
                        .frame(width: 18 * scale, height: 18 * scale)
                        .overlay(Circle().stroke(Color(red: 0.75, green: 0.88, blue: 0.98), lineWidth: 2))
                        .offset(y: -(ringDiameter * 0.5 - ringLineWidth * 0.5))
                        .rotationEffect(.degrees(Double(elapsedFraction) * 360 - 90))
                        .animation(.easeInOut(duration: 0.35), value: elapsedFraction)

                    VStack(spacing: 10 * scale) {
                        Image(systemName: "leaf.fill")
                            .gameFont(.heroLarge, scale: scale)
                            .foregroundStyle(Color(red: 0.22, green: 0.78, blue: 0.38))
                            .shadow(color: Color.black.opacity(0.06), radius: 2)
                        Text(centerTimeText)
                            .font(.system(size: 52 * scale, weight: .black, design: .rounded))
                            .foregroundStyle(Color(red: 0.16, green: 0.46, blue: 0.92))
                            .monospacedDigit()
                        Text("本次目标 \(plannedSessionMinutes) 分钟 · \(usesCountDown ? "倒计时" : "正计时")")
                            .gameFont(.chip, scale: scale)
                            .foregroundStyle(Color(red: 0.28, green: 0.36, blue: 0.44))

                        Text("点按圆环需要帮助")
                            .gameFont(.captionBold, scale: scale)
                            .foregroundStyle(Color.white.opacity(0.85))
                            .shadow(color: .black.opacity(0.08), radius: 1)
                    }
                }
                .frame(width: ringDiameter + 28 * scale, height: ringDiameter + 28 * scale)
                .contentShape(Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.bottom, 4 * scale)
    }

    private var currentTaskRibbon: some View {
        HStack(spacing: 14 * scale) {
            Image("de3e")
                .resizable()
                .interpolation(.high)
                .scaledToFill()
                .frame(width: 52 * scale, height: 52 * scale)
                .clipShape(RoundedRectangle(cornerRadius: 16 * scale, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                        .stroke(Color(red: 0.82, green: 0.90, blue: 0.98), lineWidth: 1)
                )

            VStack(alignment: .leading, spacing: 4 * scale) {
                Text("当前任务")
                    .gameFont(.captionHeavy, scale: scale)
                    .foregroundStyle(Color(red: 0.22, green: 0.58, blue: 0.92))
                Text(task.name)
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(Color(red: 0.12, green: 0.18, blue: 0.26))
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8 * scale)

            HStack(spacing: 6 * scale) {
                Image(systemName: "star.fill")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(Color(red: 0.98, green: 0.78, blue: 0.18))
                    .shadow(color: Color.orange.opacity(0.25), radius: 2)
                Text("+\(headlineXPEstimate) XP")
                    .gameFont(.body, scale: scale)
                    .foregroundStyle(Color(red: 0.36, green: 0.28, blue: 0.12))
            }
            .padding(.horizontal, 10 * scale)
            .padding(.vertical, 8 * scale)
            .background(
                Capsule(style: .continuous)
                    .fill(Color(red: 1.0, green: 0.96, blue: 0.78))
                    .overlay(Capsule().stroke(Color.orange.opacity(0.35), lineWidth: 1))
            )
        }
        .padding(16 * scale)
        .background(
            RoundedRectangle(cornerRadius: 24 * scale, style: .continuous)
                .fill(Color.white.opacity(0.95))
                .shadow(color: Color.black.opacity(0.08), radius: 22 * scale, y: 9 * scale)
                .overlay(
                    RoundedRectangle(cornerRadius: 24 * scale, style: .continuous)
                        .stroke(Color.white.opacity(0.92), lineWidth: 1.2)
                )
        )
    }

    private var taskDetailButton: some View {
        Button {
            showingTaskDetailPopup = true
        } label: {
            HStack(spacing: 8 * scale) {
                Image(systemName: "doc.text.magnifyingglass")
                    .gameFont(.body, scale: scale)
                Text("任务详情🔎")
                    .gameFont(.captionHeavy, scale: scale)
            }
            .foregroundStyle(Color(red: 0.16, green: 0.46, blue: 0.92))
            .padding(.horizontal, 12 * scale)
            .frame(height: 44 * scale)
            .background(
                Capsule(style: .continuous)
                    .fill(Color.white)
                    .shadow(color: Color.black.opacity(0.08), radius: 10 * scale, y: 4 * scale)
                    .overlay(
                        Capsule(style: .continuous)
                            .stroke(Color(red: 0.70, green: 0.84, blue: 1.0).opacity(0.9), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("任务详情")
    }

    private var statisticsStrip: some View {
        HStack(spacing: 0) {
            statMiniColumn(
                sf: "stopwatch.fill",
                tint: Color(red: 0.26, green: 0.78, blue: 0.52),
                label: "已专注",
                value: elapsedRowText,
                subtitle: ""
            )
            Rectangle()
                .fill(Color.black.opacity(0.08))
                .frame(width: 1, height: 56 * scale)
            statMiniColumn(
                sf: "bolt.fill",
                tint: Color(red: 0.98, green: 0.74, blue: 0.12),
                label: "连击",
                value: String(format: "×%.1f", comboMultiplier),
                subtitle: "每10分钟+0.1"
            )
            Rectangle()
                .fill(Color.black.opacity(0.08))
                .frame(width: 1, height: 56 * scale)
            statMiniColumn(
                sf: "sparkles",
                tint: Color(red: 0.96, green: 0.34, blue: 0.38),
                label: "经验值",
                value: "+\(sessionXpSoFar)",
                subtitle: "+1 XP/秒",
                emphasized: false
            )
        }
        .padding(.horizontal, 10 * scale)
        .padding(.vertical, 16 * scale)
        .background(
            RoundedRectangle(cornerRadius: 22 * scale, style: .continuous)
                .fill(Color.white.opacity(0.96))
                .shadow(color: Color.black.opacity(0.06), radius: 16 * scale, y: 8 * scale)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22 * scale, style: .continuous)
                .stroke(Color.white.opacity(0.9), lineWidth: 1)
        )
    }

    private func statMiniColumn(sf: String, tint: Color, label: String, value: String, subtitle: String, emphasized: Bool = true) -> some View {
        VStack(spacing: 10 * scale) {
            Image(systemName: sf)
                .gameFont(.statValue, scale: scale)
                .foregroundStyle(tint)
            Text(label)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(Color(red: 0.42, green: 0.46, blue: 0.52))
            Text(value)
                .font(.system(size: emphasized ? 22 * scale : 22 * scale, weight: .black, design: .rounded))
                .foregroundStyle(Color(red: 0.08, green: 0.14, blue: 0.22))
            if !subtitle.isEmpty {
                Text(subtitle)
                    .gameFont(.micro, scale: scale)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .multilineTextAlignment(.center)
    }

    private var footerControls: some View {
        HStack(alignment: .center, spacing: 12 * scale) {
            Button(action: onTogglePause) {
                HStack(spacing: 10 * scale) {
                    Image(systemName: isPaused ? "play.fill" : "pause.fill")
                        .gameFont(.section, scale: scale)
                    Text(isPaused ? "继续" : "暂停")
                        .gameFont(.section, scale: scale)
                }
                .foregroundStyle(Color(red: 0.26, green: 0.34, blue: 0.42))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16 * scale)
                .background(
                    RoundedRectangle(cornerRadius: 22 * scale, style: .continuous)
                        .fill(Color.white.opacity(0.95))
                        .shadow(color: Color.black.opacity(0.06), radius: 10 * scale, y: 3 * scale)
                )
            }
            .buttonStyle(.plain)

            Button(action: onFinishNow) {
                HStack(spacing: 8 * scale) {
                    Image(systemName: "sparkles")
                        .gameFont(.section, scale: scale)
                    Text(allowsEarlySettlement ? "完成专注" : "完成（锁定）")
                        .gameFont(.section, scale: scale)
                }
                .foregroundStyle(Color.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16 * scale)
                .background(
                    RoundedRectangle(cornerRadius: 22 * scale, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.22, green: 0.55, blue: 0.98),
                                    Color(red: 0.36, green: 0.72, blue: 0.98),
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .shadow(color: Color(red: 0.2, green: 0.45, blue: 0.95).opacity(0.45), radius: 14 * scale, y: 5 * scale)
                )
            }
            .buttonStyle(.plain)
            .opacity(allowsEarlySettlement ? 1 : 0.38)
            .disabled(!allowsEarlySettlement)
        }
        .padding(.horizontal, 2 * scale)
    }
}

/// 专注切出后的提示：新手引导会立即触发，普通专注仍由上层阈值控制。
@ViewBuilder
private func focusBackgroundInterruptLayer(
    scale: CGFloat,
    backgroundInterruptMessage: String,
    onRestart: @escaping () -> Void
) -> some View {
    ZStack {
        Color.black.opacity(0.26).ignoresSafeArea()
        VStack(spacing: 16 * scale) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 34 * scale, weight: .bold))
                .foregroundStyle(Color(red: 0.96, green: 0.45, blue: 0.10))
            Text("切屏警告")
                .gameFont(.hero, scale: scale)
                .foregroundStyle(Color(red: 0.12, green: 0.22, blue: 0.32))
                .multilineTextAlignment(.center)
            Text(backgroundInterruptMessage)
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(Color(red: 0.38, green: 0.45, blue: 0.52))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button(action: onRestart) {
                Text("重新开始")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14 * scale)
                    .background(
                        RoundedRectangle(cornerRadius: 20 * scale, style: .continuous)
                            .fill(Color(red: 0.26, green: 0.58, blue: 0.96))
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(26 * scale)
        .frame(maxWidth: 300 * scale)
        .background(
            RoundedRectangle(cornerRadius: 22 * scale, style: .continuous)
                .fill(Color.white.opacity(0.96))
                .shadow(color: Color.black.opacity(0.1), radius: 18 * scale, y: 6 * scale)
        )
    }
}

/// 在沙滩 fullScreenCover 内读取 scenePhase（父级 ActionPageLayout 的 scenePhase 在 cover 展示时可能不更新）。
private struct FocusStepCoverScenePhaseBridge: View {
    @Environment(\.scenePhase) private var scenePhase
    let onChange: (ScenePhase) -> Void

    var body: some View {
        Color.clear
            .frame(width: 0, height: 0)
            .accessibilityHidden(true)
            .onAppear { onChange(.active) }
            .onChange(of: scenePhase) { _, phase in
                onChange(phase)
            }
    }
}

/// 第 4 次切屏 / 单次离屏超 30 秒 / 关闭 App 后的全屏失败反馈。
@ViewBuilder
private func abyssDepthInterruptLayer(
    scale: CGFloat,
    isAbyssContract: Bool = true,
    onRestart: @escaping () -> Void,
    onReturnHome: (() -> Void)? = nil
) -> some View {
    ZStack {
        Color.black.opacity(0.94).ignoresSafeArea()
        VStack(spacing: 22 * scale) {
            Image(systemName: "bolt.trianglebadge.exclamationmark.fill")
                .font(.system(size: 44 * scale, weight: .bold))
                .foregroundStyle(Color.red.opacity(0.85))
                .padding(.bottom, 4 * scale)
            Text(isAbyssContract ? "深渊模式：专注中断" : "本局专注失败")
                .gameFont(.hero, scale: scale)
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
            Text(isAbyssContract ? "你未能战胜深渊。\n坚持是唯一的出路。" : "你离开了专注页面太久。\n这一局没有完成。")
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(Color.white.opacity(0.78))
                .multilineTextAlignment(.center)
            Text("切屏超过 3 次、单次离开超过 30 秒或关闭 App 会导致本局失败。路径标记 ❌，不收路边晶石\(isAbyssContract ? "；晶石按未完成契约结算" : "")。")
                .gameFont(.hint, scale: scale)
                .foregroundStyle(Color.white.opacity(0.55))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8 * scale)
            Button(action: onRestart) {
                Text("重新开始")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(Color.black.opacity(0.88))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14 * scale)
                    .background(
                        RoundedRectangle(cornerRadius: 20 * scale, style: .continuous)
                            .fill(Color.white.opacity(0.92))
                    )
            }
            .buttonStyle(.plain)
            .padding(.top, 8 * scale)
            if let onReturnHome {
                Button(action: onReturnHome) {
                    Text("返回主页")
                        .gameFont(.section, scale: scale)
                        .foregroundStyle(Color.white.opacity(0.9))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14 * scale)
                        .background(
                            RoundedRectangle(cornerRadius: 20 * scale, style: .continuous)
                                .stroke(Color.white.opacity(0.55), lineWidth: 1.5 * scale)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(28 * scale)
        .frame(maxWidth: 340 * scale)
    }
}

private struct ActionTodayResultCard: View {
    let scale: CGFloat
    let data: ActionTodayResultData
    let growthSummaryLine: String
    let isChestReady: Bool
    let chestOpenedToday: Bool
    let onTapChest: () -> Void
    let onTapOpenDailyReview: () -> Void
    let pulse: Bool

    var body: some View {
        HStack(spacing: 10 * scale) {
            Button(action: onTapOpenDailyReview) {
                VStack(alignment: .leading, spacing: 8 * scale) {
                    HStack(spacing: 6 * scale) {
                        Image(systemName: "chart.bar.fill")
                            .gameFont(.statValue, scale: scale)
                            .foregroundStyle(AP.blue)
                        Text("今日成果")
                            .gameFont(.section, scale: scale)
                            .foregroundStyle(Color(red: 0.13, green: 0.47, blue: 0.42))
                        Image(systemName: "chevron.right")
                            .gameFont(.chip, scale: scale)
                            .foregroundStyle(AP.textMain.opacity(0.35))
                    }

                    VStack(alignment: .leading, spacing: 6 * scale) {
                        Text("累计专注： \(data.totalMinutes)分钟")
                        Text(growthSummaryLine)
                            .gameFont(.chip, scale: scale)
                            .foregroundStyle(Color(red: 0.18, green: 0.52, blue: 0.36))
                        Text("战利品倍率： x\(data.lootMultiplier.cleanPercent)")
                        Text(data.lootMultiplierFootnote)
                            .gameFont(.hint, scale: scale)
                            .foregroundStyle(AP.textMain.opacity(0.78))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(AP.textMain)
                    .padding(10 * scale)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background {
                        RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                            .fill(Color(red: 0.94, green: 0.96, blue: 0.985))
                            .overlay {
                                RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                                    .strokeBorder(Color(red: 0.70, green: 0.78, blue: 0.88).opacity(0.38), lineWidth: 1)
                            }
                    }
                }
            }
            .buttonStyle(.plain)
            Button(action: onTapChest) {
                apImage(ActionPic.todayResult, height: 112 * scale)
                    .frame(width: 128 * scale)
                    .scaleEffect(isChestReady && !chestOpenedToday ? (pulse ? 1.06 : 0.94) : 1.0)
                    .shadow(color: isChestReady && !chestOpenedToday ? .yellow.opacity(0.75) : .clear, radius: 10 * scale)
                    .overlay(alignment: .top) {
                        if isChestReady && !chestOpenedToday {
                            Text("可开启")
                                .gameFont(.captionBold, scale: scale)
                                .foregroundStyle(.white)
                                .padding(.horizontal, 8 * scale)
                                .padding(.vertical, 3 * scale)
                                .background(Color.orange, in: Capsule())
                                .offset(y: -6 * scale)
                        } else if chestOpenedToday {
                            Text("已开启")
                                .gameFont(.captionBold, scale: scale)
                                .foregroundStyle(.white)
                                .padding(.horizontal, 8 * scale)
                                .padding(.vertical, 3 * scale)
                                .background(Color.gray, in: Capsule())
                                .offset(y: -6 * scale)
                        }
                    }
            }
            .buttonStyle(.plain)
        }
        .padding(12 * scale)
        .background {
            RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                .fill(Color.white.opacity(0.92))
                .overlay {
                    RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.8), lineWidth: 1)
                }
        }
    }
}

/// 远征「查看全部」页：今日成果简化为专注时长与任务完成数。
private struct ActionExpeditionListTodayResultCard: View {
    let scale: CGFloat
    let focusMinutes: Int
    let completedTaskCount: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 10 * scale) {
            HStack(spacing: 6 * scale) {
                Image(systemName: "chart.bar.fill")
                    .gameFont(.statValue, scale: scale)
                    .foregroundStyle(AP.blue)
                Text("今日成果")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(Color(red: 0.13, green: 0.47, blue: 0.42))
            }

            VStack(alignment: .leading, spacing: 6 * scale) {
                Text("专注时长：\(focusMinutes) 分钟")
                Text("任务完成：\(completedTaskCount) 个")
            }
            .gameFont(.chip, scale: scale)
            .foregroundStyle(AP.textMain)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - 已完成任务详情（设计稿还原 + SOP 真实数据）

private struct CompletedTaskFlowModel {
    let payload: ActionSOPAssistPersistedPayload
    /// 用户在详情页点选流程链路上的某一环时，覆盖默认的「当前阶段」推断。
    var stageBrowseOverride: Int? = nil

    var stages: [String] { payload.stages }
    var steps: [SOPAssistAtomStep] { payload.steps }

    var assistUsesSemanticPins: Bool {
        steps.contains {
            let b = $0.belongsToStageName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let sid = $0.belongsToStageID?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return !b.isEmpty || !sid.isEmpty
        }
    }

    private var workflowDescriptors: [SOPAssistStageDescriptor] {
        stages.enumerated().map { idx, name in
            let sid: String = {
                if idx < payload.stageIDs.count {
                    let raw = payload.stageIDs[idx].trimmingCharacters(in: .whitespacesAndNewlines)
                    if !raw.isEmpty { return raw }
                }
                return "stage-\(idx + 1)"
            }()
            return SOPAssistStageDescriptor(id: sid, name: name)
        }
    }

    private var stepsPerStageBucket: Int {
        guard !stages.isEmpty, !steps.isEmpty else { return 1 }
        return max(1, Int(ceil(Double(steps.count) / Double(stages.count))))
    }

    func stepIndices(forStage stageIndex: Int) -> [Int] {
        guard !steps.isEmpty, stageIndex >= 0, stageIndex < stages.count else { return [] }
        if assistUsesSemanticPins || !payload.stageIDs.isEmpty {
            let stage = workflowDescriptors[stageIndex]
            return steps.indices.filter { i in
                let step = steps[i]
                let byID = (step.belongsToStageID?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "") == stage.id
                if byID { return true }
                let byName = (step.belongsToStageName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "") == stage.name
                return byName
            }
        }
        let bucket = stepsPerStageBucket
        let start = stageIndex * bucket
        let end = min(steps.count, start + bucket)
        guard start < end else { return [] }
        return Array(start ..< end)
    }

    var autoSuggestedListStageIndex: Int {
        guard !stages.isEmpty, !steps.isEmpty else { return 0 }
        for si in stages.indices {
            let idxs = stepIndices(forStage: si)
            if idxs.contains(where: { steps[$0].status != .done }) { return si }
        }
        return max(0, stages.count - 1)
    }

    var effectiveListStageIndex: Int {
        if let o = stageBrowseOverride, o >= 0, o < stages.count { return o }
        return autoSuggestedListStageIndex
    }

    /// 全局子步骤下标 `i` 所属阶段（用于恢复 SOP 草稿时的阶段筛选）。
    func stageIndexContaining(globalStep i: Int) -> Int {
        guard i >= 0, i < steps.count else { return effectiveListStageIndex }
        for si in stages.indices {
            if stepIndices(forStage: si).contains(i) { return si }
        }
        return effectiveListStageIndex
    }

    var lastFullyDoneSequentialStageIndex: Int? {
        var last: Int?
        for si in stages.indices {
            let idxs = stepIndices(forStage: si)
            guard !idxs.isEmpty else { continue }
            if idxs.allSatisfy({ steps[$0].status == .done }) {
                last = si
            } else {
                break
            }
        }
        return last
    }

    var listIndices: [Int] { stepIndices(forStage: effectiveListStageIndex) }

    var phaseRailHighlightIndex: Int {
        guard !stages.isEmpty, !steps.isEmpty else { return 0 }
        if assistUsesSemanticPins {
            for si in stages.indices {
                let idxs = stepIndices(forStage: si)
                if idxs.contains(where: { steps[$0].status != .done }) { return si }
            }
            return max(0, stages.count - 1)
        }
        let d = steps.filter { $0.status == .done }.count
        let per = max(1, Int(ceil(Double(steps.count) / Double(stages.count))))
        return min(d / per, stages.count - 1)
    }

    var phaseFooter: (done: Int, total: Int, remaining: Int) {
        let idxs = listIndices
        let total = idxs.count
        let done = idxs.filter { steps[$0].status == .done }.count
        return (done, total, max(0, total - done))
    }

    var traceListIndex: Int? {
        let idxs = listIndices
        if let ai = idxs.first(where: { steps[$0].status == .active }) { return ai }
        return idxs.first(where: { steps[$0].status != .done })
    }
}

private struct ActionCompletedTaskDetailPage: View {
    let nav: CompletedTaskDetailNavItem
    let onClose: () -> Void
    /// 选定子步骤后：任务 id、全局子步骤下标、该子步骤分钟数。
    let onContinueFocus: (_ taskId: String, _ globalStepIndex: Int, _ segmentMinutes: Int) -> Void

    @State private var showShareSheet = false
    @State private var stageBrowseOverride: Int? = nil
    @State private var selectedGlobalStepIndex: Int?

    /// 设计稿基准宽 473pt，与行动页一致；`u` 为当前屏相对倍率，用于「一比一」等比还原第二张效果图。
    private static func u(_ screenW: CGFloat) -> CGFloat { screenW / GamePageTypography.refWidth }

    private static let doneTimeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "yyyy.MM.dd HH:mm"
        return f
    }()

    private var shareSummary: String {
        let p = resolveAssistPayload()
        let m = CompletedTaskFlowModel(payload: p, stageBrowseOverride: nil)
        return "【My Life OS】已完成：\(nav.taskName)\n阶段：\(m.stages.joined(separator: " → "))\n完成时间：\(formattedCompletedAt())"
    }

    private func formattedCompletedAt() -> String {
        if let d = nav.completedAt {
            return Self.doneTimeFormatter.string(from: d)
        }
        return "未记录（旧版已完成任务）"
    }

    private func resolveAssistPayload() -> ActionSOPAssistPersistedPayload {
        if let s = ActionCompletedTaskSOPSnapshot.load(taskId: nav.taskId), !s.steps.isEmpty { return s }
        if let p = ActionSOPAssistPersistence.load(taskId: nav.taskId), !p.steps.isEmpty { return p }
        let name = nav.taskName.trimmingCharacters(in: .whitespacesAndNewlines)
        return ActionSOPAssistPersistedPayload(
            stages: ["整任务交付"],
            stageIDs: ["stage-whole"],
            steps: [
                SOPAssistAtomStep(
                    title: name.isEmpty ? "任务" : name,
                    durationMinutes: max(1, nav.estimatedMinutes),
                    status: .done,
                    belongsToStageName: "整任务交付",
                    belongsToStageID: "stage-whole"
                )
            ],
            selectedStageFilterIndex: 0,
            detailedSOPWorkspaceUnlocked: true,
            editablePlanMinutes: max(1, nav.estimatedMinutes),
            coachMessages: [],
            remainingStageRenameAdjustments: 3
        )
    }

    var body: some View {
        let screenW = UIScreen.main.bounds.width
        let u = Self.u(screenW)
        let payload = resolveAssistPayload()
        let model = CompletedTaskFlowModel(payload: payload, stageBrowseOverride: stageBrowseOverride)
        ZStack(alignment: .top) {
            Image("img_bg_main")
                .resizable()
                .interpolation(.high)
                .scaledToFill()
                .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
                .clipped()
                .ignoresSafeArea()

            VStack(spacing: 0) {
                topChrome(u: u)
                GeometryReader { scrollGeo in
                    ScrollView {
                        VStack(spacing: 10 * u) {
                            summaryStrip(u: u)
                            mainFlowCard(u: u, model: model)
                            Spacer(minLength: 0)
                        }
                        .frame(maxWidth: .infinity, minHeight: scrollGeo.size.height, alignment: .top)
                        .padding(.horizontal, 16 * u)
                        .padding(.top, 8 * u)
                        .padding(.bottom, 12 * u + scrollGeo.safeAreaInsets.bottom)
                    }
                    .scrollContentBackground(.hidden)
                    .scrollBounceBehavior(.basedOnSize, axes: .vertical)
                    .frame(width: scrollGeo.size.width, height: scrollGeo.size.height)
                    .onChange(of: stageBrowseOverride) { _, _ in
                        selectedGlobalStepIndex = nil
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .sheet(isPresented: $showShareSheet) {
            FocusActivityShareBridge(activityItems: [shareSummary])
        }
    }

    /// 效果图顶栏：通栏浅蓝天际条 + 白圆按钮 + 标题白字蓝晕 + 四角星屑点缀。
    private func topChrome(u: CGFloat) -> some View {
        let btn: CGFloat = 38 * u
        let icon = 16 * u
        let titleSz = 18 * u
        let spark = 11 * u
        let sideSlot: CGFloat = btn + 6 * u
        return VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 0) {
                Button(action: onClose) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: icon, weight: .bold))
                        .foregroundStyle(Color(red: 0.22, green: 0.52, blue: 0.94))
                        .frame(width: btn, height: btn)
                        .background(Circle().fill(Color.white.opacity(0.98)))
                        .shadow(color: .black.opacity(0.12), radius: 3 * u, y: 1 * u)
                }
                .buttonStyle(.plain)
                .frame(width: sideSlot, alignment: .leading)

                Spacer(minLength: 6 * u)

                HStack(spacing: 6 * u) {
                    Text("✦")
                        .font(.system(size: spark, weight: .black))
                        .foregroundStyle(Color.yellow.opacity(0.95))
                    Text("已完成任务详情")
                        .font(.system(size: titleSz, weight: .heavy))
                        .foregroundStyle(.white)
                        .shadow(color: Color(red: 0.20, green: 0.48, blue: 0.96).opacity(0.72), radius: 8 * u, y: 0)
                        .shadow(color: .black.opacity(0.22), radius: 1, y: 1)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                    Text("✦")
                        .font(.system(size: spark, weight: .black))
                        .foregroundStyle(Color.yellow.opacity(0.95))
                }
                .layoutPriority(1)

                Spacer(minLength: 6 * u)

                Button(action: { showShareSheet = true }) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: icon, weight: .semibold))
                        .foregroundStyle(Color(red: 0.22, green: 0.52, blue: 0.94))
                        .frame(width: btn, height: btn)
                        .background(Circle().fill(Color.white.opacity(0.98)))
                }
                .buttonStyle(.plain)
                .frame(width: sideSlot, alignment: .trailing)
            }
            .padding(.horizontal, 14 * u)
            .padding(.top, 10 * u)
            .padding(.bottom, 10 * u)
        }
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.50, green: 0.78, blue: 0.99),
                    Color(red: 0.62, green: 0.86, blue: 1.0),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
    }

    /// 效果图上卡：白底细蓝边 + de3e 剪贴板角标 + 星/钟在彩色圆底上。
    private func summaryStrip(u: CGFloat) -> some View {
        let thumb = 86 * u
        let titleLine = 16 * u
        let timeLine = 14 * u
        let metaRing = 22 * u
        return HStack(alignment: .center, spacing: 12 * u) {
            Image("de3e")
                .resizable()
                .interpolation(.high)
                .scaledToFill()
                .frame(width: thumb, height: thumb)
                .clipShape(RoundedRectangle(cornerRadius: 14 * u, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14 * u, style: .continuous)
                        .stroke(Color(red: 0.78, green: 0.88, blue: 0.98), lineWidth: 1)
                )
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: "checkmark.circle.fill")
                        .gameFont(.section, scale: u)
                        .foregroundStyle(Color(red: 0.18, green: 0.72, blue: 0.38))
                        .background(Circle().fill(Color.white).padding(-1))
                        .offset(x: 4 * u, y: 4 * u)
                }

            VStack(alignment: .leading, spacing: 6 * u) {
                HStack(alignment: .center, spacing: 8 * u) {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [Color(red: 1.0, green: 0.62, blue: 0.18), Color(red: 1.0, green: 0.86, blue: 0.28)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: metaRing, height: metaRing)
                        Image(systemName: "star.fill")
                            .gameFont(.captionBold, scale: u)
                            .foregroundStyle(.white)
                    }
                    Text("任务标题：\(nav.taskName)")
                        .font(.system(size: titleLine, weight: .heavy))
                        .foregroundStyle(Color(red: 0.10, green: 0.18, blue: 0.28))
                        .fixedSize(horizontal: false, vertical: true)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                }
                HStack(alignment: .center, spacing: 8 * u) {
                    ZStack {
                        Circle()
                            .fill(Color(red: 0.22, green: 0.55, blue: 0.96))
                            .frame(width: metaRing, height: metaRing)
                        Image(systemName: "clock.fill")
                            .gameFont(.captionBold, scale: u)
                            .foregroundStyle(.white)
                    }
                    Text("完成时间：\(formattedCompletedAt())")
                        .font(.system(size: timeLine, weight: .semibold))
                        .foregroundStyle(Color(red: 0.22, green: 0.32, blue: 0.38))
                        .lineLimit(2)
                        .minimumScaleFactor(0.82)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14 * u)
        .padding(.vertical, 9 * u)
        .background {
            RoundedRectangle(cornerRadius: 16 * u, style: .continuous)
                .fill(Color.white.opacity(0.98))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 16 * u, style: .continuous)
                .strokeBorder(Color(red: 0.72, green: 0.86, blue: 0.98), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.08), radius: 10 * u, y: 4 * u)
    }

    /// 已完成任务详情：阶段内每一行（含「当前溯源」行）均可点选，用于选定任意子步骤后进入专注复盘；不再禁用首条溯源行，避免出现整框第一条长期灰色不可点。
    private func stepEligibleForContinueFocus(model: CompletedTaskFlowModel, globalIndex i: Int, atom: SOPAssistAtomStep) -> Bool {
        true
    }

    private func canSubmitContinueFocus(model: CompletedTaskFlowModel) -> Bool {
        guard let gi = selectedGlobalStepIndex, gi >= 0, gi < model.steps.count else { return false }
        return stepEligibleForContinueFocus(model: model, globalIndex: gi, atom: model.steps[gi])
    }

    private func mainFlowCard(u: CGFloat, model: CompletedTaskFlowModel) -> some View {
        let bannerStage: String? = {
            guard let l = model.lastFullyDoneSequentialStageIndex,
                  l >= 0, l < model.stages.count else { return nil }
            return model.stages[l]
        }()
        let foot = model.phaseFooter

        let tab = HStack(spacing: 5 * u) {
            Image(systemName: "map.fill")
                .gameFont(.bodyBold, scale: u)
                .foregroundStyle(.white)
            Text("所属流程")
                .gameFont(.captionHeavy, scale: u)
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 12 * u)
        .padding(.vertical, 6 * u)
        .background(
            UnevenRoundedRectangle(
                topLeadingRadius: 12 * u,
                bottomLeadingRadius: 4 * u,
                bottomTrailingRadius: 12 * u,
                topTrailingRadius: 12 * u,
                style: .continuous
            )
            .fill(
                LinearGradient(
                    colors: [
                        Color(red: 0.16, green: 0.46, blue: 0.90),
                        Color(red: 0.28, green: 0.58, blue: 0.98),
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
        )

        return VStack(alignment: .leading, spacing: 12 * u) {
                HStack(alignment: .center, spacing: 0) {
                    tab
                    Spacer(minLength: 0)
                }

                HStack(alignment: .firstTextBaseline, spacing: 6 * u) {
                    Image(systemName: "scope")
                        .gameFont(.chip, scale: u)
                        .foregroundStyle(Color(red: 0.22, green: 0.52, blue: 0.94))
                    Text("总目标：\(nav.taskName)")
                        .gameFont(.rowTitle, scale: u)
                        .foregroundStyle(Color(red: 0.10, green: 0.30, blue: 0.20))
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                }
                .padding(.horizontal, 12 * u)
                .padding(.vertical, 10 * u)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 12 * u, style: .continuous)
                        .fill(Color(red: 0.92, green: 0.96, blue: 1.0))
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 12 * u, style: .continuous)
                        .strokeBorder(Color(red: 0.76, green: 0.86, blue: 0.98), lineWidth: 1)
                }

                VStack(alignment: .leading, spacing: 8 * u) {
                    VStack(alignment: .leading, spacing: 4 * u) {
                        Text("总流程进度链路（点选切换阶段）")
                            .gameFont(.bodyBold, scale: u)
                            .foregroundStyle(Color(red: 0.32, green: 0.38, blue: 0.40))
                        phaseRail(u: u, model: model) { si in
                            stageBrowseOverride = si
                        }
                    }

                    if let bs = bannerStage {
                        HStack(spacing: 6 * u) {
                            Image(systemName: "checkmark.square.fill")
                                .gameFont(.subtitle, scale: u)
                                .foregroundStyle(Color(red: 0.12, green: 0.62, blue: 0.34))
                            Text("当前已完成阶段：\(bs)")
                                .gameFont(.captionHeavy, scale: u)
                                .foregroundStyle(Color(red: 0.10, green: 0.38, blue: 0.20))
                                .lineLimit(2)
                                .minimumScaleFactor(0.82)
                        }
                        .padding(.horizontal, 12 * u)
                        .padding(.vertical, 9 * u)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 12 * u, style: .continuous)
                                .fill(Color(red: 0.86, green: 0.96, blue: 0.88))
                        )
                    } else {
                        Text("当前已完成阶段：尚无整阶段全部勾选完成")
                            .gameFont(.hint, scale: u)
                            .foregroundStyle(Color(red: 0.38, green: 0.40, blue: 0.42))
                            .padding(.horizontal, 12 * u)
                            .padding(.vertical, 9 * u)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 12 * u, style: .continuous)
                                    .fill(Color(red: 0.94, green: 0.95, blue: 0.96))
                            )
                    }

                    Text("该阶段下辖任务列表（点选一行以选定子任务）")
                        .gameFont(.bodyBold, scale: u)
                        .foregroundStyle(Color(red: 0.32, green: 0.38, blue: 0.40))

                    VStack(alignment: .leading, spacing: 0) {
                        let idxs = model.listIndices
                        if idxs.isEmpty {
                            Text("（此阶段暂无原子步骤）")
                                .gameFont(.hint, scale: u)
                                .foregroundStyle(.secondary)
                                .padding(10 * u)
                        } else {
                            ForEach(idxs, id: \.self) { i in
                                let atom = model.steps[i]
                                let eligible = stepEligibleForContinueFocus(model: model, globalIndex: i, atom: atom)
                                subtaskRow(
                                    u: u,
                                    atom: atom,
                                    showTrace: model.traceListIndex == i,
                                    isSelected: selectedGlobalStepIndex == i,
                                    eligible: eligible
                                ) {
                                    selectedGlobalStepIndex = i
                                }
                                if i != idxs.last {
                                    Divider().opacity(0.14).padding(.leading, 28 * u)
                                }
                            }
                        }
                    }
                    .padding(.vertical, 4 * u)
                    .padding(.horizontal, 4 * u)
                    .background(
                        RoundedRectangle(cornerRadius: 12 * u, style: .continuous)
                            .fill(Color(red: 0.96, green: 0.97, blue: 0.99))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12 * u, style: .continuous)
                            .strokeBorder(Color(red: 0.78, green: 0.82, blue: 0.88).opacity(0.9), lineWidth: 1)
                    )

                    HStack(alignment: .center) {
                        HStack(spacing: 5 * u) {
                            Image(systemName: "chart.bar.fill")
                                .gameFont(.body, scale: u)
                                .foregroundStyle(Color(red: 0.22, green: 0.52, blue: 0.94))
                            Text("阶段进度：\(foot.done)/\(max(foot.total, 1))")
                                .gameFont(.chip, scale: u)
                                .foregroundStyle(Color(red: 0.14, green: 0.26, blue: 0.30))
                        }
                        Spacer()
                        Text("剩余 \(foot.remaining) 个待完成任务")
                            .gameFont(.hint, scale: u)
                            .foregroundStyle(Color(red: 0.22, green: 0.52, blue: 0.94))
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)
                    }
                    .padding(.top, 4 * u)

                    VStack(alignment: .leading, spacing: 8 * u) {
                        Text("继续完成")
                            .gameFont(.captionHeavy, scale: u)
                            .foregroundStyle(Color(red: 0.14, green: 0.26, blue: 0.30))
                        Text("可点任意子任务（含已完成与「当前溯源」行）选定后进入专注。")
                            .gameFont(.caption, scale: u)
                            .foregroundStyle(Color(red: 0.38, green: 0.40, blue: 0.44))
                            .fixedSize(horizontal: false, vertical: true)
                        Button {
                            guard let gi = selectedGlobalStepIndex, gi >= 0, gi < model.steps.count else { return }
                            let mins = max(1, model.steps[gi].durationMinutes)
                            onContinueFocus(nav.taskId, gi, mins)
                        } label: {
                            Text("一键进入专注")
                                .gameFont(.rowTitle, scale: u)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12 * u)
                                .background(
                                    RoundedRectangle(cornerRadius: 14 * u, style: .continuous)
                                        .fill(
                                            LinearGradient(
                                                colors: [
                                                    Color(red: 0.14, green: 0.55, blue: 0.36),
                                                    Color(red: 0.28, green: 0.72, blue: 0.46),
                                                ],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                        )
                                )
                        }
                        .buttonStyle(.plain)
                        .disabled(!canSubmitContinueFocus(model: model))
                        .opacity(canSubmitContinueFocus(model: model) ? 1 : 0.45)
                    }
                    .padding(.top, 6 * u)
                }
            }
            .padding(.horizontal, 14 * u)
            .padding(.top, 12 * u)
            .padding(.bottom, 12 * u)
            .background {
                RoundedRectangle(cornerRadius: 18 * u, style: .continuous)
                    .fill(Color.white.opacity(0.98))
                    .shadow(color: .black.opacity(0.07), radius: 12 * u, y: 4 * u)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 18 * u, style: .continuous)
                    .strokeBorder(Color(red: 0.78, green: 0.88, blue: 0.98), lineWidth: 1)
            }
    }

    private func phaseRail(u: CGFloat, model: CompletedTaskFlowModel, onSelectStage: @escaping (Int) -> Void) -> some View {
        let lastBlue = model.lastFullyDoneSequentialStageIndex ?? -1
        let ring: CGFloat = 30 * u
        let browseHighlight = model.stageBrowseOverride ?? model.phaseRailHighlightIndex
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 0) {
                ForEach(model.stages.indices, id: \.self) { si in
                    if si > 0 {
                        Image(systemName: "arrow.right")
                            .gameFont(.chip, scale: u)
                            .foregroundStyle(Color(red: 0.22, green: 0.52, blue: 0.94).opacity(0.85))
                            .padding(.horizontal, 4 * u)
                    }
                    Button {
                        onSelectStage(si)
                    } label: {
                        VStack(spacing: 5 * u) {
                            ZStack {
                                Circle()
                                    .fill(si <= lastBlue ? Color(red: 0.22, green: 0.52, blue: 0.94) : Color.white)
                                    .frame(width: ring, height: ring)
                                    .overlay {
                                        Circle()
                                            .strokeBorder(
                                                si <= lastBlue ? Color.clear : Color.gray.opacity(0.38),
                                                lineWidth: 1.5
                                            )
                                    }
                                Text("\(si + 1)")
                                    .gameFont(.captionHeavy, scale: u)
                                    .foregroundStyle(si <= lastBlue ? Color.white : Color.gray.opacity(0.55))
                            }
                            Text(model.stages[si])
                                .gameFont(.micro, scale: u)
                                .foregroundStyle(Color(red: 0.16, green: 0.26, blue: 0.24))
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                                .minimumScaleFactor(0.76)
                                .frame(width: 78 * u)
                                .padding(.horizontal, 3 * u)
                                .padding(.vertical, 3 * u)
                                .background(
                                    RoundedRectangle(cornerRadius: 8 * u, style: .continuous)
                                        .fill(si == browseHighlight ? Color(red: 0.86, green: 0.93, blue: 1.0) : Color.clear)
                                )
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 4 * u)
        }
        .frame(maxHeight: 64 * u)
    }

    private func subtaskRow(
        u: CGFloat,
        atom: SOPAssistAtomStep,
        showTrace: Bool,
        isSelected: Bool,
        eligible: Bool,
        onTap: @escaping () -> Void
    ) -> some View {
        Button(action: onTap) {
            HStack(alignment: .center, spacing: 8 * u) {
                switch atom.status {
                case .done:
                    Image(systemName: "checkmark.circle.fill")
                        .gameFont(.section, scale: u)
                        .foregroundStyle(Color(red: 0.12, green: 0.62, blue: 0.35))
                case .active:
                    Image(systemName: "star.fill")
                        .gameFont(.section, scale: u)
                        .foregroundStyle(Color.yellow.opacity(0.95))
                case .todo:
                    RoundedRectangle(cornerRadius: 3 * u, style: .continuous)
                        .strokeBorder(Color.gray.opacity(0.45), lineWidth: 1.5)
                        .frame(width: 17 * u, height: 17 * u)
                }

                Text("\(atom.title) · \(atom.durationMinutes)分钟")
                    .gameFont(.body, scale: u)
                    .foregroundStyle(Color(red: 0.14, green: 0.22, blue: 0.28))
                    .fixedSize(horizontal: false, vertical: true)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)

                Spacer(minLength: 0)

                if showTrace {
                    Text("<- 当前溯源任务")
                        .gameFont(.microHeavy, scale: u)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8 * u)
                        .padding(.vertical, 4 * u)
                        .background(
                            Capsule()
                                .fill(Color.orange.opacity(0.94))
                        )
                }

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .gameFont(.section, scale: u)
                        .foregroundStyle(Color(red: 0.14, green: 0.55, blue: 0.36))
                }
            }
            .padding(.vertical, 7 * u)
            .padding(.horizontal, 6 * u)
            .background(
                RoundedRectangle(cornerRadius: 10 * u, style: .continuous)
                    .fill(
                        isSelected
                            ? Color(red: 0.88, green: 0.96, blue: 0.90)
                            : Color.white
                    )
            )
            .overlay {
                RoundedRectangle(cornerRadius: 10 * u, style: .continuous)
                    .strokeBorder(
                        isSelected ? Color(red: 0.28, green: 0.72, blue: 0.46).opacity(0.55) : Color(red: 0.82, green: 0.86, blue: 0.92),
                        lineWidth: 1
                    )
            }
        }
        .buttonStyle(.plain)
        .disabled(!eligible)
        .opacity(eligible ? 1 : 0.55)
    }
}

private struct ActionAddTaskSheet: View {
    @Binding var taskName: String
    @Binding var taskType: GameTaskType
    @Binding var estimatedMinutes: Int
    let minuteRange: ClosedRange<Int>
    @Binding var difficulty: Int
    let onCancel: () -> Void
    let onSubmit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("新增任务")
                .font(.system(size: 20, weight: .bold))
            TextField("任务名称", text: $taskName)
                .textFieldStyle(.roundedBorder)

            Picker("任务类型", selection: $taskType) {
                ForEach(GameTaskType.allCases, id: \.self) { type in
                    Text(type.rawValue).tag(type)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 8) {
                Text("挑战难度（成果竞技分倍率）")
                    .font(.system(size: 14, weight: .semibold))
                Picker("", selection: $difficulty) {
                    Text("×1").tag(1)
                    Text("×2").tag(2)
                    Text("×3").tag(3)
                }
                .pickerStyle(.segmented)
            }

            VStack(alignment: .leading, spacing: 6) {
                ActionMinutesEditorSection(
                    title: "预计时间",
                    minutes: $estimatedMinutes,
                    minuteRange: minuteRange
                )
            }

            HStack {
                Button("取消", action: onCancel)
                Spacer()
                Button("确定", action: onSubmit)
                    .disabled(taskName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(20)
    }
}

private struct ActionEditTimeSheet: View {
    @Binding var minutes: Int
    let minuteRange: ClosedRange<Int>
    let onCancel: () -> Void
    let onSubmit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("修改预计时长")
                .font(.system(size: 20, weight: .bold))
            ActionMinutesEditorSection(
                title: "当前时长",
                minutes: $minutes,
                minuteRange: minuteRange
            )
            HStack {
                Button("取消", action: onCancel)
                Spacer()
                Button("保存", action: onSubmit)
            }
        }
        .padding(20)
    }
}

private struct MainLineTaskDetailSnapshot {
    let territory: String
    let currentStage: String
    let currentLevel: String
    let currentKeyStep: String
    let estimatedMinutes: Int
}

private struct MainLineTaskDetailSheet: View {
    let scale: CGFloat
    let taskName: String
    let reloadContext: () -> ExpeditionBlueprintMainLineContext
    let minuteRange: ClosedRange<Int>
    let initialLevelOrder: Int
    let initialStepIndex: Int
    let initialMinutes: Int
    let onApply: (Int, Int, Int) -> Void
    let onDismiss: () -> Void

    @State private var context: ExpeditionBlueprintMainLineContext
    @State private var selectedPhaseIndex: Int = 0
    @State private var selectedLevelOrder: Int = 1
    @State private var selectedStepIndex: Int = 0
    @State private var selectedMinutes: Int = 15

    init(
        scale: CGFloat,
        taskName: String,
        context: ExpeditionBlueprintMainLineContext,
        reloadContext: @escaping () -> ExpeditionBlueprintMainLineContext,
        minuteRange: ClosedRange<Int>,
        initialLevelOrder: Int,
        initialStepIndex: Int,
        initialMinutes: Int,
        onApply: @escaping (Int, Int, Int) -> Void,
        onDismiss: @escaping () -> Void
    ) {
        self.scale = scale
        self.taskName = taskName
        self.reloadContext = reloadContext
        self.minuteRange = minuteRange
        self.initialLevelOrder = initialLevelOrder
        self.initialStepIndex = initialStepIndex
        self.initialMinutes = initialMinutes
        self.onApply = onApply
        self.onDismiss = onDismiss
        _context = State(initialValue: context)
    }

    private var s: CGFloat { scale }

    private static let panelStroke = Color(red: 0.88, green: 0.9, blue: 0.93)

    private func whitePanel(cornerRadius: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(Color.white)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Self.panelStroke, lineWidth: 1)
            )
    }

    private var activeLevel: ExpeditionBlueprintLevelOption? {
        context.levelOption(for: selectedLevelOrder)
    }

    private var activeKeySteps: [ExpeditionBlueprintKeyStepOption] {
        activeLevel?.keyStepOptions ?? []
    }

    private var phaseOptions: [(index: Int, label: String, hint: String)] {
        let maxCount = max(1, context.levelOptions.map(\.keyStepOptions.count).max() ?? 1)
        return (0..<maxCount).map { idx in
            let hint = context.levelOptions.compactMap { lvl -> String? in
                guard idx < lvl.keyStepOptions.count else { return nil }
                let t = lvl.keyStepOptions[idx].title.trimmingCharacters(in: .whitespacesAndNewlines)
                return t.isEmpty ? nil : t
            }.first ?? ""
            return (idx, expeditionStageLabel(forStepIndex: idx), hint)
        }
    }

    private var activeDetail: ExpeditionBlueprintMainLineDetail {
        context.detail(
            levelOrder: selectedLevelOrder,
            stepIndex: selectedStepIndex,
            estimatedMinutes: selectedMinutes
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16 * s) {
                    if !taskName.isEmpty {
                        Text(taskName)
                            .font(.system(size: 20 * s, weight: .heavy, design: .rounded))
                            .foregroundStyle(AP.textMain)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    summaryCard

                    if phaseOptions.count > 1 {
                        pickerSection(
                            title: "选择当前阶段",
                            hint: "与蓝图顶栏「当前阶段」一致，先选阶段再选关卡。"
                        ) {
                            ForEach(phaseOptions, id: \.index) { phase in
                                phaseOptionRow(index: phase.index, label: phase.label, hint: phase.hint)
                            }
                        }
                    }

                    if !context.levelOptions.isEmpty {
                        pickerSection(
                            title: "选择当前关卡",
                            hint: "与蓝图底部栏「关卡」一致。"
                        ) {
                            ForEach(context.levelOptions) { lvl in
                                levelOptionRow(lvl)
                            }
                        }
                    }

                    if !activeKeySteps.isEmpty {
                        pickerSection(
                            title: "选择关键步骤",
                            hint: "与蓝图「关键动作」一致，点选今日要推进的一步。"
                        ) {
                            ForEach(activeKeySteps) { opt in
                                keyStepOptionRow(opt)
                            }
                        }
                    }

                    pickerSection(
                        title: "预估时间",
                        hint: "默认 \(actionDefaultFocusMinutes) 分钟，可自定义；影响今日建议与开始专注时长。"
                    ) {
                        ActionMinutesEditorSection(
                            title: "专注时长",
                            minutes: $selectedMinutes,
                            minuteRange: minuteRange
                        )
                        .onChange(of: selectedMinutes) { _, newValue in
                            emitApply(minutes: newValue)
                        }
                    }
                }
                .padding(.horizontal, 20 * s)
                .padding(.top, 10 * s)
                .padding(.bottom, 18 * s)
            }
            .scrollContentBackground(.hidden)
            .background(Color.white)
            .navigationTitle("主线任务")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.white, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { onDismiss() }
                        .font(.system(size: 17 * s, weight: .semibold))
                        .foregroundStyle(AppTheme.actionBlue)
                }
            }
            .onAppear {
                context = reloadContext()
                selectedLevelOrder = initialLevelOrder
                selectedPhaseIndex = initialStepIndex
                selectedStepIndex = initialStepIndex
                selectedMinutes = initialMinutes
                clampStepIndexToPhaseAndLevel()
            }
            .background(Color.white)
        }
        .background(Color.white)
    }

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 14 * s) {
            detailRow(label: "所属领地", value: context.territory)
            detailRow(label: "当前阶段", value: activeDetail.currentStage)
            detailRow(label: "当前关卡", value: activeDetail.currentLevel)
            detailRow(label: "关键动作", value: activeDetail.currentKeyStep)
            detailRow(label: "预估时间", value: "\(activeDetail.estimatedMinutes) 分钟")
        }
        .padding(16 * s)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { whitePanel(cornerRadius: 18 * s) }
    }

    private func pickerSection<Content: View>(
        title: String,
        hint: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10 * s) {
            Text(title)
                .font(.system(size: 17 * s, weight: .heavy, design: .rounded))
                .foregroundStyle(AP.textMain)
            Text(hint)
                .font(.system(size: 14 * s, weight: .medium))
                .foregroundStyle(AP.textMain.opacity(0.55))
                .fixedSize(horizontal: false, vertical: true)
            content()
        }
        .padding(16 * s)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { whitePanel(cornerRadius: 18 * s) }
    }

    private func levelOptionRow(_ lvl: ExpeditionBlueprintLevelOption) -> some View {
        let selected = selectedLevelOrder == lvl.order
        return Button {
            guard selectedLevelOrder != lvl.order else { return }
            selectedLevelOrder = lvl.order
            clampStepIndexToPhaseAndLevel()
            emitApply()
        } label: {
            selectionRow(
                selected: selected,
                primary: lvl.displayLine,
                secondary: nil
            )
        }
        .buttonStyle(.plain)
    }

    private func phaseOptionRow(index: Int, label: String, hint: String) -> some View {
        let selected = selectedPhaseIndex == index
        return Button {
            guard selectedPhaseIndex != index else { return }
            selectedPhaseIndex = index
            clampStepIndexToPhaseAndLevel()
            emitApply()
        } label: {
            selectionRow(
                selected: selected,
                primary: label,
                secondary: hint.isEmpty ? nil : hint
            )
        }
        .buttonStyle(.plain)
    }

    private func clampStepIndexToPhaseAndLevel() {
        guard let lvl = activeLevel else { return }
        let n = lvl.keyStepOptions.count
        guard n > 0 else { return }
        selectedPhaseIndex = min(max(0, selectedPhaseIndex), max(0, phaseOptions.count - 1))
        if selectedPhaseIndex < n {
            selectedStepIndex = selectedPhaseIndex
        } else {
            selectedStepIndex = min(max(0, selectedStepIndex), n - 1)
        }
    }

    private func keyStepOptionRow(_ opt: ExpeditionBlueprintKeyStepOption) -> some View {
        let selected = selectedStepIndex == opt.index
        let done = opt.isCompleted
        return Button {
            guard selectedStepIndex != opt.index else { return }
            selectedStepIndex = opt.index
            selectedPhaseIndex = opt.index
            emitApply()
        } label: {
            HStack(alignment: .top, spacing: 10 * s) {
                Group {
                    if done {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(Color(red: 0.18, green: 0.72, blue: 0.35))
                    } else if selected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(AppTheme.actionBlue)
                    } else {
                        Image(systemName: "circle")
                            .foregroundStyle(AP.textMain.opacity(0.28))
                    }
                }
                .font(.system(size: 22 * s, weight: .semibold))
                .padding(.top, 2 * s)

                VStack(alignment: .leading, spacing: 4 * s) {
                    HStack(spacing: 6 * s) {
                        Text(opt.actionLabel)
                            .font(.system(size: 13 * s, weight: .bold))
                            .foregroundStyle(
                                done
                                    ? Color(red: 0.18, green: 0.72, blue: 0.35)
                                    : (selected ? AppTheme.actionBlue : AP.textMain.opacity(0.5))
                            )
                        if done {
                            Text("✅")
                                .font(.system(size: 14 * s))
                        }
                    }
                    Text(opt.title)
                        .font(.system(size: 16 * s, weight: selected ? .heavy : .semibold, design: .rounded))
                        .foregroundStyle(done ? AP.textMain.opacity(0.55) : AP.textMain)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(12 * s)
            .background(selectionBackground(selected: selected && !done))
            .overlay(selectionBorder(selected: selected && !done))
        }
        .buttonStyle(.plain)
    }

    private func selectionRow(selected: Bool, primary: String, secondary: String?) -> some View {
        HStack(alignment: .top, spacing: 10 * s) {
            Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 22 * s, weight: .semibold))
                .foregroundStyle(selected ? AppTheme.actionBlue : AP.textMain.opacity(0.28))
                .padding(.top, 2 * s)

            VStack(alignment: .leading, spacing: 4 * s) {
                Text(primary)
                    .font(.system(size: 16 * s, weight: selected ? .heavy : .semibold, design: .rounded))
                    .foregroundStyle(AP.textMain)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                if let secondary, !secondary.isEmpty {
                    Text(secondary)
                        .font(.system(size: 14 * s, weight: .medium))
                        .foregroundStyle(AP.textMain.opacity(0.5))
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12 * s)
        .background(selectionBackground(selected: selected))
        .overlay(selectionBorder(selected: selected))
    }

    private func selectionBackground(selected: Bool) -> some View {
        RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
            .fill(selected ? Color(red: 0.94, green: 0.97, blue: 1.0) : Color.white)
    }

    private func selectionBorder(selected: Bool) -> some View {
        RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
            .strokeBorder(
                selected ? AppTheme.actionBlue.opacity(0.45) : Self.panelStroke,
                lineWidth: 1
            )
    }

    private func emitApply(minutes: Int? = nil) {
        if let minutes {
            selectedMinutes = minutes
        }
        onApply(selectedLevelOrder, selectedStepIndex, selectedMinutes)
    }

    private func detailRow(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 6 * s) {
            Text(label)
                .font(.system(size: 15 * s, weight: .semibold))
                .foregroundStyle(AP.textMain.opacity(0.58))
            Text(value)
                .font(.system(size: 18 * s, weight: .heavy, design: .rounded))
                .foregroundStyle(AP.textMain)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct ExpeditionAltTaskPick: Identifiable {
    var id: String { taskID }
    let taskID: String
    let title: String
    var canPromote: Bool = true
}

/// 备选任务操作：替代系统 `confirmationDialog` 底部气泡，改为 Sheet 自屏幕中部抬起。
private struct ExpeditionAltTaskCenterSheet: View {
    let pick: ExpeditionAltTaskPick
    let onPromote: () -> Void
    let onEdit: () -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Text("备选任务")
                .font(.system(size: 22, weight: .heavy))
            Text(pick.title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 8)

            VStack(spacing: 12) {
                if pick.canPromote {
                    Button(action: onPromote) {
                        Text("升级为主线任务")
                            .font(.system(size: 17, weight: .heavy))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(Color(red: 0.16, green: 0.48, blue: 0.92))
                            )
                    }
                    .buttonStyle(.plain)
                }

                Button(action: onEdit) {
                    Text("修改任务")
                        .font(.system(size: 17, weight: .heavy))
                        .foregroundStyle(Color(red: 0.16, green: 0.48, blue: 0.92))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color(red: 0.94, green: 0.95, blue: 0.97))
                        )
                }
                .buttonStyle(.plain)

                Button("取消", role: .cancel, action: onCancel)
                    .font(.system(size: 17, weight: .semibold))
            }
        }
        .padding(.horizontal, 22)
        .padding(.top, 10)
        .padding(.bottom, 12)
    }
}

private struct ExpeditionTerritoryPickerSection: View {
    @Binding var territory: TaskItemSource
    let choices: [(TaskItemSource, String)]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("所属领地")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)
            Picker("所属领地", selection: $territory) {
                ForEach(choices, id: \.0.rawValue) { pair in
                    Text(pair.1).tag(pair.0)
                }
            }
            .pickerStyle(.menu)
        }
    }
}

private struct ActionExpeditionManualCreateTaskSheet: View {
    @Binding var taskName: String
    @Binding var taskLineKind: GameTaskType
    @Binding var territory: TaskItemSource
    @Binding var minutes: Int
    let territoryChoices: [(TaskItemSource, String)]
    let minuteRange: ClosedRange<Int>
    let onCancel: () -> Void
    let onSubmit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("新建任务")
                .font(.system(size: 20, weight: .bold))

            Text("任务名称")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)
            TextField("名称", text: $taskName)
                .textFieldStyle(.roundedBorder)

            VStack(alignment: .leading, spacing: 8) {
                Text("线路")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.secondary)
                Picker("线路", selection: $taskLineKind) {
                    ForEach(GameTaskType.allCases, id: \.self) { kind in
                        Text(kind.rawValue).tag(kind)
                    }
                }
                .pickerStyle(.segmented)
            }

            ExpeditionTerritoryPickerSection(territory: $territory, choices: territoryChoices)

            ActionMinutesEditorSection(
                title: "专注时长",
                minutes: $minutes,
                minuteRange: minuteRange
            )

            HStack {
                Button("取消", action: onCancel)
                Spacer()
                Button("添加", action: onSubmit)
                    .disabled(taskName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(20)
    }
}

private struct ActionExpeditionTaskEditSheet: View {
    @Binding var taskName: String
    @Binding var minutes: Int
    @Binding var taskLineKind: GameTaskType
    @Binding var territorySource: TaskItemSource
    let territoryChoices: [(TaskItemSource, String)]
    let minuteRange: ClosedRange<Int>
    let onCancel: () -> Void
    let onSubmit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("修改任务")
                .font(.system(size: 20, weight: .bold))

            Text("任务名称")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)
            TextField("名称", text: $taskName)
                .textFieldStyle(.roundedBorder)

            VStack(alignment: .leading, spacing: 8) {
                Text("线路")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.secondary)
                Picker("线路", selection: $taskLineKind) {
                    ForEach(GameTaskType.allCases, id: \.self) { kind in
                        Text(kind.rawValue).tag(kind)
                    }
                }
                .pickerStyle(.segmented)
            }

            ExpeditionTerritoryPickerSection(territory: $territorySource, choices: territoryChoices)

            ActionMinutesEditorSection(
                title: "专注时长",
                minutes: $minutes,
                minuteRange: minuteRange
            )

            HStack {
                Button("取消", action: onCancel)
                Spacer()
                Button("保存", action: onSubmit)
                    .disabled(taskName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(20)
    }
}

private struct ActionMinutesEditorSection: View {
    let title: String
    @Binding var minutes: Int
    let minuteRange: ClosedRange<Int>
    @State private var minuteText: String = ""

    private var sliderUpperBound: Int {
        max(minuteRange.lowerBound, min(240, minuteRange.upperBound))
    }

    private var sliderBinding: Binding<Double> {
        Binding<Double>(
            get: { Double(min(max(minutes, minuteRange.lowerBound), sliderUpperBound)) },
            set: { newValue in
                let rounded = Int(newValue.rounded())
                minutes = clampedMinutes(rounded)
            }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("\(title)：\(minutes) 分钟")
                .font(.system(size: 14, weight: .semibold))

            HStack(spacing: 8) {
                Button {
                    minutes = clampedMinutes(minutes - 1)
                } label: {
                    Image(systemName: "minus")
                        .frame(width: 30, height: 30)
                }
                .buttonStyle(.bordered)

                TextField("分钟", text: $minuteText)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.center)
                    .textFieldStyle(.roundedBorder)
                    .onChange(of: minuteText) { _, newValue in
                        let filtered = newValue.filter(\.isNumber)
                        if filtered != newValue {
                            minuteText = filtered
                            return
                        }
                        guard !filtered.isEmpty, let parsed = Int(filtered) else { return }
                        minutes = clampedMinutes(parsed)
                    }
                    .onSubmit {
                        commitTextFieldMinutes()
                    }

                Button {
                    minutes = clampedMinutes(minutes + 1)
                } label: {
                    Image(systemName: "plus")
                        .frame(width: 30, height: 30)
                }
                .buttonStyle(.bordered)
            }

            Slider(value: sliderBinding, in: Double(minuteRange.lowerBound)...Double(sliderUpperBound), step: 1)

            Text("支持自定义输入 \(minuteRange.lowerBound)~\(minuteRange.upperBound) 分钟；滑条快捷到 \(sliderUpperBound) 分钟。")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        }
        .onAppear {
            minuteText = "\(minutes)"
        }
        .onChange(of: minutes) { _, newValue in
            minuteText = "\(newValue)"
        }
    }

    private func clampedMinutes(_ value: Int) -> Int {
        min(minuteRange.upperBound, max(minuteRange.lowerBound, value))
    }

    private func commitTextFieldMinutes() {
        guard let parsed = Int(minuteText), !minuteText.isEmpty else {
            minuteText = "\(minutes)"
            return
        }
        minutes = clampedMinutes(parsed)
        minuteText = "\(minutes)"
    }
}

private struct ActionProofUploadPage: View {
    @EnvironmentObject private var gameState: GameState
    let scale: CGFloat
    @Binding var proofUploaded: Bool
    let onBack: () -> Void
    let onSubmit: () -> Void

    @State private var proofSessionToken = ""

    /// 与 `GamePageContainer` 底部留白对齐，使 `ScrollView` 内仍有一块「视口级」高度用于垂直居中。
    private var proofUploadCenteringMinHeight: CGFloat {
        max(520, UIScreen.main.bounds.height - GamePageLayout.scrollBottomInset - 48)
    }

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            VStack(spacing: 16 * scale) {
                Text("凭证上传")
                    .font(.system(size: 30 * scale, weight: .heavy))
                Text("提前完成需使用相机拍摄防伪凭证后方可结算（禁止相册导入）。")
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12 * scale)

                AntiCheatProofCaptureControls(
                    scale: scale,
                    proofUploaded: $proofUploaded,
                    proofToken: $proofSessionToken,
                    competitiveScore: gameState.competitiveScore,
                    idleTitle: "点击防伪拍摄",
                    doneTitle: "已抓拍防伪凭证"
                )
                .padding(.horizontal, 20 * scale)

                HStack {
                    Button("返回", action: onBack)
                    Spacer()
                    Button("提交结算", action: onSubmit)
                        .disabled(!proofUploaded)
                }
                .padding(.horizontal, 20 * scale)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, minHeight: proofUploadCenteringMinHeight)
    }
}

private struct AssistSOPListChrome: ViewModifier {
    let scale: CGFloat
    func body(content: Content) -> some View {
        let s = scale
        /// 列表主列与屏幕左右留白（留白一大，内容视觉上更窄、更居中）
        let h = 30 * s
        content
            .listRowInsets(EdgeInsets(top: 14 * s, leading: h, bottom: 14 * s, trailing: h))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
    }
}

private extension View {
    func assistSOPListRow(scale: CGFloat) -> some View {
        modifier(AssistSOPListChrome(scale: scale))
    }

    /// 与「当前目标」白卡一致的列表行底（不透明）。
    func assistSOPWhiteCardListRow(scale: CGFloat, cornerRadius: CGFloat = 24) -> some View {
        modifier(AssistSOPWhiteCardListChrome(scale: scale, cornerRadius: cornerRadius))
    }
}

private struct AssistSOPWhiteCardListChrome: ViewModifier {
    let scale: CGFloat
    let cornerRadius: CGFloat
    func body(content: Content) -> some View {
        let s = scale
        let r = cornerRadius * s
        /// 与白卡、`AssistSOPListChrome` 一致，避免贴边。
        let h = 30 * s
        content
            .listRowInsets(EdgeInsets(top: 14 * s, leading: h, bottom: 14 * s, trailing: h))
            .listRowSeparator(.hidden)
            .listRowBackground(
                RoundedRectangle(cornerRadius: r, style: .continuous)
                    .fill(Color.white)
                    .shadow(color: Color.black.opacity(0.1), radius: 20 * s, x: 0, y: 10 * s)
                    .overlay(
                        RoundedRectangle(cornerRadius: r, style: .continuous)
                            .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                    )
            )
    }
}

/// 滚动页内独立白卡（与旧 List 行卡片视觉一致，用于设计稿 1 单列布局）。
private struct AssistSOPPageSolidCardChrome: ViewModifier {
    let scale: CGFloat
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        let s = scale
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.white)
                    .shadow(color: Color.black.opacity(0.075), radius: 14 * s, x: 0, y: 6 * s)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color(red: 0.90, green: 0.92, blue: 0.94), lineWidth: 1)
            )
    }
}

private extension View {
    func assistSOPScrollPageCard(scale: CGFloat, cornerRadius: CGFloat) -> some View {
        modifier(AssistSOPPageSolidCardChrome(scale: scale, cornerRadius: cornerRadius))
    }
}

/// 行动页 SOP 子步骤行内编辑弹层状态。
private struct AssistSOPStepEditorState: Identifiable {
    let id: String
    var title: String
    var durationMinutes: Int
}

private struct AssistSOPStepEditSheet: View {
    let scale: CGFloat
    let draft: AssistSOPStepEditorState
    let onCancel: () -> Void
    let onSave: (String, Int) -> Void

    @State private var titleText: String
    @State private var minutesField: String

    private var s: CGFloat { scale }

    init(scale: CGFloat, draft: AssistSOPStepEditorState, onCancel: @escaping () -> Void, onSave: @escaping (String, Int) -> Void) {
        self.scale = scale
        self.draft = draft
        self.onCancel = onCancel
        self.onSave = onSave
        _titleText = State(initialValue: draft.title)
        _minutesField = State(initialValue: String(draft.durationMinutes))
    }

    private func parsedClampedMinutes() -> Int {
        let raw = minutesField.trimmingCharacters(in: .whitespacesAndNewlines)
        let n = Int(raw) ?? draft.durationMinutes
        return min(assistSOPStepMinuteRange.upperBound, max(assistSOPStepMinuteRange.lowerBound, n))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("子步骤名称", text: $titleText)
                        .gameFont(.subtitle, scale: s)
                }
                Section {
                    TextField("预计专注分钟（整数）", text: $minutesField)
                        .keyboardType(.numberPad)
                        .gameFont(.subtitle, scale: s)
                    Text("可在 \(assistSOPStepMinuteRange.lowerBound)～\(assistSOPStepMinuteRange.upperBound) 分钟之间。")
                        .gameFont(.hint, scale: s)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("编辑子步骤")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消", action: onCancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        onSave(titleText, parsedClampedMinutes())
                    }
                    .fontWeight(.bold)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

/// 总流程进度星轨：阶段名称编辑弹层状态。
private struct AssistSOPStageEditorState: Identifiable {
    let stageIndex: Int
    var name: String
    var id: Int { stageIndex }
}

private struct AssistSOPStageEditSheet: View {
    let scale: CGFloat
    let draft: AssistSOPStageEditorState
    let onCancel: () -> Void
    let onSave: (String) -> Void

    @State private var nameText: String

    private var s: CGFloat { scale }

    init(scale: CGFloat, draft: AssistSOPStageEditorState, onCancel: @escaping () -> Void, onSave: @escaping (String) -> Void) {
        self.scale = scale
        self.draft = draft
        self.onCancel = onCancel
        self.onSave = onSave
        _nameText = State(initialValue: draft.name)
    }

    private var trimmed: String {
        nameText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("阶段名称", text: $nameText)
                        .gameFont(.subtitle, scale: s)
                }
            }
            .navigationTitle("编辑阶段")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消", action: onCancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        onSave(trimmed)
                    }
                    .fontWeight(.bold)
                    .disabled(trimmed.isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

/// 调整阶段弹层内：一行一个阶段，需稳定 `id` 以支持排序/删除。
private struct AssistSOPStageDraftRow: Identifiable, Equatable {
    let id: UUID
    var title: String
}

/// 总流程进度：拖动排序、滑动删除、添加行；与子步骤分摊共同生效（最多 20 阶，不少于 10 档规划空间）。
private struct AssistSOPStagesBatchAdjustSheet: View {
    static let minimumStageCount = 1
    /// 用户需求：至少保留扩到不少于 10 段的能力；封顶 20 与 AI prompt 对齐。
    static let maximumStageCount = 20

    let scale: CGFloat
    let initialStages: [String]
    let remainingBeforeSave: Int
    let onCancel: () -> Void
    /// 返回 `true` 表示相对进入弹层前有变动，应扣减一次调整机会。
    let onSave: (_ newNames: [String], _ shouldConsumeBudget: Bool) -> Void

    @State private var draftRows: [AssistSOPStageDraftRow]
    @State private var showSaveBlockedAlert = false
    @State private var saveBlockedMessage = ""
    @State private var showMaxStagesHint = false
    @State private var showMinStagesDeleteHint = false

    private var s: CGFloat { scale }

    init(
        scale: CGFloat,
        initialStages: [String],
        remainingBeforeSave: Int,
        onCancel: @escaping () -> Void,
        onSave: @escaping (_ newNames: [String], _ shouldConsumeBudget: Bool) -> Void
    ) {
        self.scale = scale
        self.initialStages = initialStages
        self.remainingBeforeSave = remainingBeforeSave
        self.onCancel = onCancel
        self.onSave = onSave
        let seed = initialStages.isEmpty ? ["阶段 1"] : initialStages
        _draftRows = State(initialValue: seed.map { AssistSOPStageDraftRow(id: UUID(), title: $0) })
    }

    private var trimmedTitles: [String] {
        draftRows.map { $0.title.trimmingCharacters(in: .whitespacesAndNewlines) }
    }

    private func normalizedTitles() -> [String]? {
        let t = trimmedTitles
        guard !t.isEmpty, t.allSatisfy({ !$0.isEmpty }) else { return nil }
        guard t.count >= Self.minimumStageCount, t.count <= Self.maximumStageCount else { return nil }
        return t
    }

    private func shouldConsumeRenameBudget(_ titles: [String]) -> Bool {
        let a = titles
        let b = initialStages.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        return a != b
    }

    private func stageTitleBinding(id: UUID) -> Binding<String> {
        Binding(
            get: { draftRows.first(where: { $0.id == id })?.title ?? "" },
            set: { newValue in
                if let ix = draftRows.firstIndex(where: { $0.id == id }) {
                    draftRows[ix].title = newValue
                }
            }
        )
    }

    private func deleteRows(at offsets: IndexSet) {
        guard draftRows.count - offsets.count >= Self.minimumStageCount else {
            showMinStagesDeleteHint = true
            return
        }
        draftRows.remove(atOffsets: offsets)
    }

    private func moveRows(from source: IndexSet, to destination: Int) {
        draftRows.move(fromOffsets: source, toOffset: destination)
    }

    private func addRow() {
        guard draftRows.count < Self.maximumStageCount else {
            showMaxStagesHint = true
            return
        }
        draftRows.append(
            AssistSOPStageDraftRow(id: UUID(), title: "阶段 \(draftRows.count + 1)")
        )
    }

    private func presentSaveBlocked(_ message: String) {
        saveBlockedMessage = message
        showSaveBlockedAlert = true
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("每成功保存一轮变更（名称、顺序、增删阶段），扣除 1 次机会（还剩 \(remainingBeforeSave) 次）。\n点右上角「编辑」后：拖动手柄排序；向左滑删除。当前 \(draftRows.count) 阶，至多 \(Self.maximumStageCount) 阶（可覆盖不少于 10 段的大流程）。")
                        .gameFont(.body, scale: s)
                        .foregroundStyle(.secondary)
                        .listRowInsets(EdgeInsets(top: 8, leading: 4, bottom: 8, trailing: 4))
                }
                Section {
                    ForEach(Array(draftRows.enumerated()), id: \.element.id) { idx, row in
                        HStack(alignment: .center, spacing: 10 * s) {
                            Text("阶段 \(idx + 1)")
                                .gameFont(.captionHeavy, scale: s)
                                .foregroundStyle(.secondary)
                                .frame(width: 62 * s, alignment: .leading)
                            TextField("阶段名称", text: stageTitleBinding(id: row.id))
                                .gameFont(.subtitle, scale: s)
                        }
                        .padding(.vertical, 4 * s)
                    }
                    .onDelete(perform: deleteRows)
                    .onMove(perform: moveRows)
                } header: {
                    Text("阶段列表（编辑模式下拖动排序）")
                } footer: {
                    Text("至少保留 \(Self.minimumStageCount) 个阶段；最多 \(Self.maximumStageCount) 个。")
                        .gameFont(.hint, scale: s)
                }

                Section {
                    Button {
                        addRow()
                    } label: {
                        Label("添加新阶段", systemImage: "plus.circle.fill")
                            .gameFont(.subtitle, scale: s)
                    }
                    .disabled(draftRows.count >= Self.maximumStageCount)
                }

                if remainingBeforeSave <= 0 {
                    Section {
                        Text("调整次数已用完，保存有效变更将被拒绝。")
                            .gameFont(.chip, scale: s)
                            .foregroundStyle(Color.red.opacity(0.85))
                    }
                }
            }
            .navigationTitle("调整阶段")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消", action: onCancel)
                }
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    EditButton()
                        .gameFont(.subtitle, scale: s)
                    Button("保存") {
                        guard let t = normalizedTitles() else {
                            let parts = trimmedTitles
                            let emptyName = parts.isEmpty || parts.contains(where: { $0.isEmpty })
                            if emptyName {
                                presentSaveBlocked("每个阶段的名称不能为空，请补齐后再保存。")
                            } else if draftRows.count < Self.minimumStageCount || draftRows.count > Self.maximumStageCount {
                                presentSaveBlocked(
                                    "阶段数量须在 \(Self.minimumStageCount)～\(Self.maximumStageCount) 之间。"
                                )
                            } else {
                                presentSaveBlocked("请检查阶段列表填写是否完整。")
                            }
                            return
                        }
                        let consume = shouldConsumeRenameBudget(t)
                        guard consume else {
                            onSave(t, false)
                            return
                        }
                        guard remainingBeforeSave > 0 else {
                            presentSaveBlocked("阶段的调整次数已用完。")
                            return
                        }
                        onSave(t, true)
                    }
                    .fontWeight(.bold)
                }
            }
            .alert("提示", isPresented: $showSaveBlockedAlert) {
                Button("好的", role: .cancel) {}
            } message: {
                Text(saveBlockedMessage)
            }
            .alert("无法删除", isPresented: $showMinStagesDeleteHint) {
                Button("好的", role: .cancel) {}
            } message: {
                Text("至少需要保留 \(Self.minimumStageCount) 个阶段。")
            }
            .alert("已达到上限", isPresented: $showMaxStagesHint) {
                Button("好的", role: .cancel) {}
            } message: {
                Text("最多只能添加 \(Self.maximumStageCount) 个阶段。")
            }
        }
        .presentationDetents([.medium, .large])
    }
}

/// 治愈风主按钮：按下轻微缩放。
private struct HealingPillPressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

// MARK: - SOP 协助页草稿持久化 & 难题全屏

private enum ActionSOPStageRenameBudget {
    static let maxAdjustmentsPerDraft = 3
}

private struct ActionSOPDifficultCoachFullScreen: View {
    let scale: CGFloat
    var screenTitle: String = "难题拆解"
    @Binding var messages: [DifficultCoachChatMessage]
    @Binding var composerText: String
    let isSolving: Bool
    let isConvertingToTasks: Bool
    /// 最近一次教练回复出现后展示：一键拆任务 / 直接去专注。
    let showCoachFollowUpActions: Bool
    let onSendCoachTurn: () -> Void
    let onConvertToTaskList: () -> Void
    let onBeginFocus: () -> Void
    let onDismiss: () -> Void

    @FocusState private var composerFocused: Bool

    private var s: CGFloat { scale }

    private var trimmedComposer: String {
        composerText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSendCoach: Bool {
        !trimmedComposer.isEmpty && !isSolving && !isConvertingToTasks
    }

    private var showPostCoachActionRow: Bool {
        showCoachFollowUpActions && !isSolving
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 12 * s) {
                            ForEach(messages) { msg in
                                coachBubble(msg)
                                    .id(msg.id)
                            }
                            Color.clear.frame(height: 12 * s).id("__sop_coach_tail__")
                        }
                        .padding(16 * s)
                        .padding(.bottom, 8 * s)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .scrollContentBackground(.hidden)
                    .onAppear {
                        scrollToBottom(proxy: proxy)
                    }
                    .onChange(of: messages) { _, newVal in
                        scrollToBottom(proxy: proxy, lastId: newVal.last?.id)
                    }
                }
            }
            .background(Color(red: 0.94, green: 0.96, blue: 0.99))
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 12 * s) {
                    if isSolving {
                        HStack(spacing: 10 * s) {
                            ProgressView()
                            Text("正在分析…")
                                .gameFont(.chip, scale: s)
                                .foregroundStyle(Color(red: 0.22, green: 0.36, blue: 0.52))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12 * s)
                        .background {
                            RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                                .fill(Color.white)
                                .shadow(color: Color.black.opacity(0.1), radius: 20 * s, x: 0, y: 10 * s)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                                        .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                                )
                        }
                    }

                    if showPostCoachActionRow {
                        HStack(spacing: 10 * s) {
                            Button(action: onConvertToTaskList) {
                                Group {
                                    if isConvertingToTasks {
                                        HStack(spacing: 8 * s) {
                                            ProgressView()
                                            Text("生成清单…")
                                        }
                                    } else {
                                        Label("转为任务列表", systemImage: "checklist")
                                    }
                                }
                                .gameFont(.rowTitle, scale: s)
                                .foregroundStyle(Color(red: 0.08, green: 0.32, blue: 0.58))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14 * s)
                                .background(
                                    RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                                        .fill(Color.white)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                                        .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                                )
                                .shadow(color: Color.black.opacity(0.1), radius: 20 * s, x: 0, y: 10 * s)
                            }
                            .buttonStyle(HealingPillPressButtonStyle())
                            .disabled(isConvertingToTasks || isSolving || messages.count < 2)

                            Button(action: onBeginFocus) {
                                Label("进入专注", systemImage: "timer")
                                    .gameFont(.rowTitle, scale: s)
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14 * s)
                                    .background(
                                        RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                                            .fill(
                                                LinearGradient(
                                                    colors: [
                                                        Color(red: 0.14, green: 0.32, blue: 0.72),
                                                        Color(red: 0.36, green: 0.70, blue: 0.98),
                                                    ],
                                                    startPoint: .leading,
                                                    endPoint: .trailing
                                                )
                                            )
                                    )
                            }
                            .buttonStyle(HealingPillPressButtonStyle())
                            .disabled(isSolving || isConvertingToTasks)
                        }
                    }

                    HStack(alignment: .center, spacing: 10 * s) {
                        TextField(
                            "",
                            text: $composerText,
                            prompt: Text("继续说出困难或追问…")
                                .foregroundStyle(Color(red: 0.45, green: 0.52, blue: 0.58).opacity(0.65))
                        )
                        .textFieldStyle(.plain)
                        .gameFont(.rowTitle, scale: s)
                        .foregroundStyle(Color(red: 0.10, green: 0.18, blue: 0.28))
                        .lineLimit(4)
                        .frame(maxWidth: .infinity, minHeight: 44 * s, alignment: .leading)
                        .submitLabel(.send)
                        .onSubmit {
                            guard canSendCoach else { return }
                            onSendCoachTurn()
                        }
                        .focused($composerFocused)
                        .disabled(isSolving || isConvertingToTasks)

                        Button {
                            guard canSendCoach else { return }
                            onSendCoachTurn()
                        } label: {
                            Text("发送")
                                .gameFont(.subtitle, scale: s)
                                .foregroundStyle(.white)
                                .padding(.horizontal, 16 * s)
                                .padding(.vertical, 12 * s)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(
                                            LinearGradient(
                                                colors: [
                                                    Color(red: 0.14, green: 0.32, blue: 0.72),
                                                    Color(red: 0.36, green: 0.70, blue: 0.98),
                                                ],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                        )
                                )
                                .opacity(canSendCoach ? 1 : 0.45)
                        }
                        .buttonStyle(HealingPillPressButtonStyle())
                        .disabled(!canSendCoach)
                    }
                    .padding(.horizontal, 16 * s)
                    .padding(.vertical, 14 * s)
                    .background(
                        RoundedRectangle(cornerRadius: 18 * s, style: .continuous)
                            .fill(Color.white)
                            .shadow(color: Color.black.opacity(0.1), radius: 20 * s, x: 0, y: 10 * s)
                            .overlay(
                                RoundedRectangle(cornerRadius: 18 * s, style: .continuous)
                                    .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                            )
                    )
                }
                .padding(.horizontal, 14 * s)
                .padding(.top, 8 * s)
                .padding(
                    .bottom,
                    max(
                        4 * s,
                        AppSafeAreaInset.keyWindowBottom() + 12 * s - 38 * s
                    )
                )
                .frame(maxWidth: .infinity)
                .background {
                    Rectangle()
                        .fill(Color.white)
                        .overlay(alignment: .top) {
                            Rectangle()
                                .fill(Color(red: 0.88, green: 0.88, blue: 0.89))
                                .frame(height: 1)
                        }
                        .ignoresSafeArea(edges: .bottom)
                }
            }
            .navigationTitle(screenTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成", action: onDismiss)
                        .gameFont(.subtitle, scale: s)
                }
            }
        }
    }

    private func scrollToBottom(proxy: ScrollViewProxy, lastId: String? = nil) {
        let target = lastId ?? messages.last?.id ?? "__sop_coach_tail__"
        DispatchQueue.main.async {
            withAnimation(.easeOut(duration: 0.25)) {
                proxy.scrollTo(target, anchor: .bottom)
            }
        }
    }

    private func coachBubble(_ msg: DifficultCoachChatMessage) -> some View {
        Group {
            if msg.role == .user {
                HStack(alignment: .top) {
                    Spacer(minLength: 36 * s)
                    Text(msg.content)
                        .gameFont(.rowTitle, scale: s)
                        .foregroundStyle(Color(red: 0.10, green: 0.16, blue: 0.28))
                        .padding(14 * s)
                        .background(
                            RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                                .fill(Color(red: 0.86, green: 0.92, blue: 0.99))
                                .shadow(color: Color.black.opacity(0.1), radius: 20 * s, x: 0, y: 10 * s)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                                        .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                                )
                        )
                }
            } else {
                HStack(alignment: .top) {
                    Text(msg.content)
                        .gameFont(.rowTitle, scale: s)
                        .foregroundStyle(Color(red: 0.12, green: 0.18, blue: 0.28))
                        .padding(14 * s)
                        .background(
                            RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                                .fill(Color.white)
                                .shadow(color: Color.black.opacity(0.1), radius: 20 * s, x: 0, y: 10 * s)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                                        .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                                )
                        )
                    Spacer(minLength: 36 * s)
                }
            }
        }
    }
}

private struct ActionSOPAssistPage: View {
    @EnvironmentObject private var gameState: GameState

    let scale: CGFloat
    let rankTitle: String
    let taskTitle: String
    let taskId: String
    /// 与专注页任务一致的计划时长（分钟）；首次进入时作为「预计」初值。
    let taskEstimatedMinutes: Int
    let minuteRange: ClosedRange<Int>
    let normalizeMinutes: (Int) -> Int
    let onCommitEstimatedMinutes: (Int) -> Void
    let onBack: () -> Void
    /// 开始专注：参数为【当前子步骤】的预计分钟，与深渊倒计时一致。
    let onBeginFocusSegment: (Int) -> Void

    @State private var stages: [String] = []
    @State private var stageIDs: [String] = []
    @State private var steps: [SOPAssistAtomStep] = []
    @State private var isLoading = false
    @State private var genError: String?
    @State private var problemInput = ""
    @State private var coachMessages: [DifficultCoachChatMessage] = []
    @State private var isSolving = false
    @State private var showNextPhaseSheet = false
    @State private var stepEditor: AssistSOPStepEditorState? = nil
    @State private var stageEditor: AssistSOPStageEditorState? = nil
    /// 修改阶段标题的剩余次数（与草稿一并持久化，重新「生成步骤」时重置）。
    @State private var remainingStageRenameAdjustments: Int = ActionSOPStageRenameBudget.maxAdjustmentsPerDraft
    @State private var showStagesBatchAdjustSheet = false
    /// 列表中展示哪一阶段的子步骤（点进度 1/2…切换）。
    @State private var selectedStageFilterIndex: Int = 0
    /// 仅在用户成功「生成步骤」后展示：当前目标与合并后的总流程进度（含子步骤）等。
    @State private var detailedSOPWorkspaceUnlocked = false
    /// 用户在目标卡上编辑后的计划时长（分钟），与任务 `estimatedMinutes` 同步。
    @State private var editablePlanMinutes: Int = 0
    @State private var showPlanMinuteSheet = false
    @State private var planMinuteDraft: Int = 10
    @State private var showCoachFullscreen = false
    @State private var isConvertingCoachSteps = false
    @State private var coachConvertError: String?
    @State private var showStageRenameNoQuotaAlert = false
    @State private var stepFullTitleBubbleStepId: String? = nil

    private var s: CGFloat { scale }

    /// 教练已回复本轮后，在全屏拆解底栏展示「转任务列表 / 进入专注」。
    private var coachShowsAssistantFollowUpChrome: Bool {
        guard coachMessages.count >= 2, let last = coachMessages.last else { return false }
        return last.role == .assistant
    }

    private var totalMinutes: Int {
        steps.reduce(0) { $0 + $1.durationMinutes }
    }

    /// 展示用计划时长：优先用户在本页编辑值，否则任务时长，再退回子步加总。
    private var planMinutesForMetrics: Int {
        let fromEdit = editablePlanMinutes > 0 ? editablePlanMinutes : 0
        if fromEdit > 0 { return max(1, normalizeMinutes(fromEdit)) }
        if taskEstimatedMinutes > 0 { return max(1, normalizeMinutes(taskEstimatedMinutes)) }
        return max(0, totalMinutes)
    }

    /// 当前目标卡片上的「预计」：有拆解子步骤时必须等于下方各子步分钟加总。
    private var assistGoalEstimatedMinutesForDisplay: Int {
        if detailedSOPWorkspaceUnlocked, !steps.isEmpty {
            return max(1, totalMinutes)
        }
        return max(0, planMinutesForMetrics)
    }

    private var energyCost: Int {
        let base = assistGoalEstimatedMinutesForDisplay
        guard base > 0 else { return 1 }
        return max(1, base / max(1, 6))
    }

    private var filteredStepIndices: [Int] {
        guard !stages.isEmpty, !steps.isEmpty else { return Array(steps.indices) }
        let idx = min(max(0, selectedStageFilterIndex), stages.count - 1)
        return stepIndices(forStage: idx)
    }

    private var filteredStepModelsForList: [SOPAssistAtomStep] {
        filteredStepIndices.map { steps[$0] }
    }

    private var completedInFilteredStage: Int {
        filteredStepIndices.filter { steps[$0].status == .done }.count
    }

    private var assistUsesSemanticStagePins: Bool {
        steps.contains {
            let b = $0.belongsToStageName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let sid = $0.belongsToStageID?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return !b.isEmpty || !sid.isEmpty
        }
    }

    private var workflowStages: [SOPAssistStageDescriptor] {
        stages.enumerated().map { idx, name in
            let sid: String = {
                if idx < stageIDs.count {
                    let raw = stageIDs[idx].trimmingCharacters(in: .whitespacesAndNewlines)
                    if !raw.isEmpty { return raw }
                }
                return "stage-\(idx + 1)"
            }()
            return SOPAssistStageDescriptor(id: sid, name: name)
        }
    }

    private var phaseHighlightIndex: Int {
        guard !stages.isEmpty, !steps.isEmpty else { return 0 }
        if assistUsesSemanticStagePins {
            for si in stages.indices {
                let idxs = stepIndices(forStage: si)
                if idxs.contains(where: { steps[$0].status != .done }) { return si }
            }
            return max(0, stages.count - 1)
        }
        let done = steps.filter { $0.status == .done }.count
        let perStage = max(1, Int(ceil(Double(steps.count) / Double(stages.count))))
        return min(done / perStage, stages.count - 1)
    }

    private var currentSubtitle: String {
        guard phaseHighlightIndex >= 0, phaseHighlightIndex < stages.count else { return "" }
        return stages[phaseHighlightIndex]
    }

    /// 「开始执行」绑定的倒计时分钟：优先进行中子步，其次第一个未完子步。
    private var focusMinutesFromCurrentAssistStep: Int? {
        if let i = steps.firstIndex(where: { $0.status == .active }) {
            return min(assistSOPStepMinuteRange.upperBound, max(assistSOPStepMinuteRange.lowerBound, steps[i].durationMinutes))
        }
        if let i = steps.firstIndex(where: { $0.status != .done }) {
            return min(assistSOPStepMinuteRange.upperBound, max(assistSOPStepMinuteRange.lowerBound, steps[i].durationMinutes))
        }
        return nil
    }

    /// 与 `phaseHighlightIndex` 一致：每阶段对应连续子步数量。
    private var stepsPerStageBucket: Int {
        guard !stages.isEmpty, !steps.isEmpty else { return 1 }
        return max(1, Int(ceil(Double(steps.count) / Double(stages.count))))
    }

    private func stepIndices(forStage stageIndex: Int) -> [Int] {
        guard !steps.isEmpty, stageIndex >= 0, stageIndex < stages.count else { return [] }
        if assistUsesSemanticStagePins || !stageIDs.isEmpty {
            let stage = workflowStages[stageIndex]
            return steps.indices.filter { i in
                let step = steps[i]
                let byID = (step.belongsToStageID?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "") == stage.id
                if byID { return true }
                let byName = (step.belongsToStageName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "") == stage.name
                if byName { return true }
                return false
            }
        }
        let bucket = stepsPerStageBucket
        let start = stageIndex * bucket
        let end = min(steps.count, start + bucket)
        guard start < end else { return [] }
        return Array(start ..< end)
    }

    /// 「下一阶段」在 `stages` 中的下标；已是最后阶段时为 `nil`。
    private var nextPhaseStageIndex: Int? {
        guard !stages.isEmpty else { return nil }
        let n = phaseHighlightIndex + 1
        return n < stages.count ? n : nil
    }

    /// 与滚动区、底栏共用；约 1cm（随 `s` ≈38pt）整页内容再向左收边。
    private var assistOneCmPts: CGFloat { 38 * s }
    private var assistLeadingBase: CGFloat { 8 }
    private var assistTrailingBase: CGFloat { 16 }
    private var assistPageLeadingInset: CGFloat { max(0, assistLeadingBase - assistOneCmPts) }
    private var assistPageTrailingInset: CGFloat {
        assistTrailingBase + assistOneCmPts + (assistLeadingBase - assistPageLeadingInset)
    }
    /// 与原左右 asymmetric 留白总宽度一致的单侧 inset（对称），整块主内容横向居中。
    private var assistPageHorizontalInsetEach: CGFloat {
        (assistPageLeadingInset + assistPageTrailingInset) / 2
    }

    /// 与段位特权挂钩的成长文案；白银等基础段位展示约 1.2% 底板数值以贴近视觉稿。
    private var assistGrowthPercentLabel: String {
        let priv = privileges(forRankIndex: gameState.rankIndex, accumulatedActiveDays: gameState.accumulatedActiveDays)
        let fromRank = (priv.xpMultiplier - 1.0) * 100.0
        let pct = fromRank >= 0.05 ? fromRank : 1.2
        return String(format: "+%.1f%%成长", pct)
    }

    private var assistDisplayedPhaseTitle: String {
        guard !stages.isEmpty else { return currentSubtitle.isEmpty ? "进行中" : currentSubtitle }
        let i = min(max(0, selectedStageFilterIndex), stages.count - 1)
        return stages[i]
    }

    /// 顶栏避让：与行动主页一致，额外留出标题区，避免「SOP流程拆解」被刘海 / 灵动岛遮挡。
    private func assistTopContentInset(safeTop: CGFloat) -> CGFloat {
        max(safeTop, AppSafeAreaInset.keyWindowTop()) + 18 * s
    }

    /// 与行动 Tab 主页同一张全屏插画，铺满含底栏 / 宠物区，避免 `tmp_file` 与 `0bfde` 叠层造成底部接缝。
    @ViewBuilder
    private func assistUnifiedFullScreenBackground() -> some View {
        let assetName = MainTab.action.fullScreenBackgroundAssetName
        let bounds = UIScreen.main.bounds
        let w = bounds.width
        let h = bounds.height
        Group {
            if UIImage(named: assetName) != nil {
                Image(assetName)
                    .renderingMode(.original)
                    .interpolation(.high)
                    .antialiased(true)
                    .resizable()
                    .scaledToFill()
            } else if UIImage(named: "0bfde") != nil {
                Image("0bfde")
                    .renderingMode(.original)
                    .interpolation(.high)
                    .resizable()
                    .scaledToFill()
            } else {
                LinearGradient(
                    colors: [
                        Color(red: 0.45, green: 0.78, blue: 0.98),
                        Color(red: 0.18, green: 0.62, blue: 0.88)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
        .frame(width: w, height: h, alignment: .top)
        .clipped()
        .position(x: w / 2, y: h / 2)
        .ignoresSafeArea()
    }

    var body: some View {
        GeometryReader { geo in
            let safeTop = max(geo.safeAreaInsets.top, AppSafeAreaInset.keyWindowTop())
            let topContentInset = assistTopContentInset(safeTop: safeTop)

            ZStack {
                assistUnifiedFullScreenBackground()

                VStack(spacing: 0) {
                    GeometryReader { proxy in
                        ScrollView(.vertical, showsIndicators: false) {
                            VStack(alignment: .center, spacing: 0) {
                                Color.clear
                                    .frame(height: topContentInset)

                                assistHeroHeaderDesign1
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .padding(.bottom, 4 * s)

                            if detailedSOPWorkspaceUnlocked {
                                assistGoalCardDesign1
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .assistSOPScrollPageCard(scale: s, cornerRadius: 23 * s)
                                    .padding(.top, 10 * s)

                                assistTimelineCardDesign1
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .assistSOPScrollPageCard(scale: s, cornerRadius: 23 * s)
                                    .padding(.top, 17 * s)

                                assistSingleCurrentStepCardDesign1
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .assistSOPScrollPageCard(scale: s, cornerRadius: 23 * s)
                                    .padding(.top, 17 * s)
                            } else {
                                sopHealingLandingCard
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .assistSOPScrollPageCard(scale: s, cornerRadius: 23 * s)
                                    .padding(.top, 12 * s)
                            }

                            Color.clear
                                .frame(height: 20 * s)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: proxy.size.height, alignment: .center)
                        .padding(.horizontal, assistPageHorizontalInsetEach)
                    }
                    .scrollContentBackground(.hidden)
                    .scrollDismissesKeyboard(.interactively)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }

                    assistBottomDockDesign1
                }

                if isLoading {
                    Color(red: 0.12, green: 0.14, blue: 0.17)
                        .ignoresSafeArea()
                    VStack(spacing: 14 * s) {
                        ProgressView()
                            .scaleEffect(1.35)
                            .tint(.white)
                        Text("AI 正在生成…")
                            .gameFont(.rowTitle, scale: s)
                            .foregroundStyle(.white)
                    }
                }
            }
        }
        .sheet(isPresented: $showNextPhaseSheet) {
            nextPhasePeekSheet
        }
        .sheet(item: $stepEditor) { draft in
            AssistSOPStepEditSheet(
                scale: s,
                draft: draft,
                onCancel: { stepEditor = nil },
                onSave: { title, mins in
                    applyStepEdit(id: draft.id, title: title, minutes: mins)
                    stepEditor = nil
                }
            )
        }
        .sheet(item: $stageEditor) { draft in
            AssistSOPStageEditSheet(
                scale: s,
                draft: draft,
                onCancel: { stageEditor = nil },
                onSave: { name in
                    if outcomeForStageRename(stageIndex: draft.stageIndex, name: name) == .failedNoQuota {
                        showStageRenameNoQuotaAlert = true
                    }
                    stageEditor = nil
                }
            )
        }
        .sheet(isPresented: $showStagesBatchAdjustSheet) {
            AssistSOPStagesBatchAdjustSheet(
                scale: s,
                initialStages: stages,
                remainingBeforeSave: remainingStageRenameAdjustments,
                onCancel: { showStagesBatchAdjustSheet = false },
                onSave: { newNames, shouldConsumeBudget in
                    var oldPairs: [String: String] = [:]
                    for (n, sid) in zip(stages, stageIDs) where oldPairs[n] == nil {
                        oldPairs[n] = sid
                    }
                    stages = newNames
                    stageIDs = newNames.map { oldPairs[$0] ?? UUID().uuidString }
                    selectedStageFilterIndex = min(max(0, selectedStageFilterIndex), max(0, newNames.count - 1))
                    if shouldConsumeBudget {
                        remainingStageRenameAdjustments = max(0, remainingStageRenameAdjustments - 1)
                    }
                    showStagesBatchAdjustSheet = false
                    persistAssistDraft()
                }
            )
        }
        .sheet(isPresented: $showPlanMinuteSheet) {
            ActionEditTimeSheet(
                minutes: $planMinuteDraft,
                minuteRange: minuteRange,
                onCancel: { showPlanMinuteSheet = false },
                onSubmit: {
                    let v = normalizeMinutes(planMinuteDraft)
                    editablePlanMinutes = max(1, v)
                    onCommitEstimatedMinutes(editablePlanMinutes)
                    showPlanMinuteSheet = false
                    persistAssistDraft()
                }
            )
            .presentationDetents([.height(250)])
        }
        .fullScreenCover(isPresented: $showCoachFullscreen) {
            ActionSOPDifficultCoachFullScreen(
                scale: s,
                messages: $coachMessages,
                composerText: $problemInput,
                isSolving: isSolving,
                isConvertingToTasks: isConvertingCoachSteps,
                showCoachFollowUpActions: coachShowsAssistantFollowUpChrome,
                onSendCoachTurn: { submitDifficultyFromComposer() },
                onConvertToTaskList: { convertCoachTranscriptIntoAssistSteps() },
                onBeginFocus: { enterFocusClosingCoachFullscreen() },
                onDismiss: { showCoachFullscreen = false }
            )
        }
        .alert("未能生成清单", isPresented: Binding(
            get: { coachConvertError != nil },
            set: { if !$0 { coachConvertError = nil } }
        )) {
            Button("好的", role: .cancel) { coachConvertError = nil }
        } message: {
            Text(coachConvertError ?? "")
        }
        .alert("调整次数已用完", isPresented: $showStageRenameNoQuotaAlert) {
            Button("好的", role: .cancel) {}
        } message: {
            Text("阶段名称最多只能调整 \(ActionSOPStageRenameBudget.maxAdjustmentsPerDraft) 次。如需全新命名，请重新「生成步骤」。")
        }
        .onAppear {
            loadAssistDraft()
        }
        .onDisappear {
            persistAssistDraft()
        }
        .onChange(of: stages.count) { _, newCount in
            guard newCount > 0 else {
                selectedStageFilterIndex = 0
                stageIDs = []
                return
            }
            if stageIDs.count != newCount {
                var ids = stageIDs
                if ids.count > newCount {
                    ids = Array(ids.prefix(newCount))
                } else {
                    while ids.count < newCount { ids.append(UUID().uuidString) }
                }
                stageIDs = ids
            }
            if selectedStageFilterIndex >= newCount {
                selectedStageFilterIndex = newCount - 1
            }
            persistAssistDraft()
        }
        .onChange(of: stages) { _, _ in persistAssistDraft() }
        .onChange(of: steps) { _, _ in persistAssistDraft() }
        .onChange(of: selectedStageFilterIndex) { _, _ in persistAssistDraft() }
        .onChange(of: detailedSOPWorkspaceUnlocked) { _, _ in persistAssistDraft() }
        .onChange(of: editablePlanMinutes) { _, _ in persistAssistDraft() }
        .onChange(of: coachMessages) { _, _ in persistAssistDraft() }
        .onChange(of: remainingStageRenameAdjustments) { _, _ in persistAssistDraft() }
        .onChange(of: taskEstimatedMinutes) { _, newVal in
            guard editablePlanMinutes == 0 else { return }
            if newVal > 0 {
                editablePlanMinutes = normalizeMinutes(newVal)
            }
        }
    }

    private func loadAssistDraft() {
        if taskId.isEmpty {
            let seed = taskEstimatedMinutes > 0 ? taskEstimatedMinutes : max(1, totalMinutes > 0 ? totalMinutes : 10)
            if editablePlanMinutes == 0 {
                editablePlanMinutes = max(1, normalizeMinutes(seed))
            }
            return
        }
        guard let p = ActionSOPAssistPersistence.load(taskId: taskId) else {
            if editablePlanMinutes == 0 {
                let seed = taskEstimatedMinutes > 0 ? taskEstimatedMinutes : max(1, totalMinutes > 0 ? totalMinutes : 10)
                editablePlanMinutes = max(1, normalizeMinutes(seed))
            }
            return
        }
        stages = p.stages
        stageIDs = p.stageIDs
        if stageIDs.count != stages.count {
            stageIDs = stages.enumerated().map { idx, _ in
                idx < p.stageIDs.count ? p.stageIDs[idx] : UUID().uuidString
            }
        }
        steps = p.steps
        selectedStageFilterIndex = p.selectedStageFilterIndex
        detailedSOPWorkspaceUnlocked = p.detailedSOPWorkspaceUnlocked
        coachMessages = p.coachMessages
        editablePlanMinutes = max(1, normalizeMinutes(p.editablePlanMinutes))
        remainingStageRenameAdjustments = min(
            ActionSOPStageRenameBudget.maxAdjustmentsPerDraft,
            max(0, p.remainingStageRenameAdjustments)
        )
    }

    private func persistAssistDraft() {
        guard !taskId.isEmpty else { return }
        let mins = editablePlanMinutes > 0 ? editablePlanMinutes : max(1, normalizeMinutes(taskEstimatedMinutes > 0 ? taskEstimatedMinutes : max(1, totalMinutes)))
        let payload = ActionSOPAssistPersistedPayload(
            stages: stages,
            stageIDs: stageIDs,
            steps: steps,
            selectedStageFilterIndex: selectedStageFilterIndex,
            detailedSOPWorkspaceUnlocked: detailedSOPWorkspaceUnlocked,
            editablePlanMinutes: max(1, normalizeMinutes(mins)),
            coachMessages: coachMessages,
            remainingStageRenameAdjustments: min(
                ActionSOPStageRenameBudget.maxAdjustmentsPerDraft,
                max(0, remainingStageRenameAdjustments)
            )
        )
        ActionSOPAssistPersistence.save(taskId: taskId, payload)
    }

    private func beginFocusFromAssist(minutes: Int) {
        persistAssistDraft()
        onBeginFocusSegment(minutes)
    }

    private func commitAssistDraftAndBack() {
        persistAssistDraft()
        onBack()
    }

    /// 未生成步骤时的治愈风引导：仅保留「生成步骤」入口，不展示进度与子步骤区。
    private var sopHealingLandingCard: some View {
        VStack(alignment: .leading, spacing: 20 * s) {
            HStack(alignment: .top, spacing: 16 * s) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.70, green: 0.88, blue: 1.0),
                                    Color(red: 0.48, green: 0.80, blue: 0.94),
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 56 * s, height: 56 * s)
                        .shadow(color: Color(red: 0.4, green: 0.7, blue: 1.0).opacity(0.35), radius: 12 * s, y: 4 * s)
                    Image(systemName: "sparkles")
                        .gameFont(.heroLarge, scale: s)
                        .foregroundStyle(.white)
                }
                VStack(alignment: .leading, spacing: 10 * s) {
                    Text(taskTitle.isEmpty ? "当前任务" : taskTitle)
                        .gameFont(.statValue, scale: s)
                        .foregroundStyle(Color(red: 0.10, green: 0.20, blue: 0.30))
                        .fixedSize(horizontal: false, vertical: true)
                    Text("生成一小份只属于你的原子步骤后，会展开进度星轨与可勾选微光。现在，一次轻触就好。")
                        .gameFont(.chip, scale: s)
                        .foregroundStyle(Color(red: 0.38, green: 0.44, blue: 0.52))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if let err = genError {
                Text(err)
                    .gameFont(.chip, scale: s)
                    .foregroundStyle(Color.red.opacity(0.88))
            }
            Button {
                Task { await runGenerate() }
            } label: {
                HStack(spacing: 12 * s) {
                    Image(systemName: "wand.and.stars")
                        .gameFont(.statValue, scale: s)
                    Text(isLoading ? "星光汇聚中…" : "生成步骤（AI）")
                        .gameFont(.section, scale: s)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16 * s)
                .background(
                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.14, green: 0.32, blue: 0.72),
                                    Color(red: 0.36, green: 0.68, blue: 0.98),
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .shadow(color: Color.black.opacity(0.05), radius: 10 * s, x: 0, y: 5 * s)
                )
            }
            .buttonStyle(HealingPillPressButtonStyle())
            .disabled(isLoading || taskTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .padding(22 * s)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func runGenerate() async {
        let name = taskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            genError = "当前无任务名称，无法请求 AI。"
            return
        }
        isLoading = true
        genError = nil
        defer { isLoading = false }
        do {
            let result = try await SOPGenerator.generateRealSOP(taskName: name)
            withAnimation(.spring(response: 0.52, dampingFraction: 0.84)) {
                stages = result.stages.map(\.name)
                stageIDs = result.stages.map(\.id)
                steps = result.steps
                selectedStageFilterIndex = 0
                coachMessages = []
                detailedSOPWorkspaceUnlocked = true
                remainingStageRenameAdjustments = ActionSOPStageRenameBudget.maxAdjustmentsPerDraft
            }
            persistAssistDraft()
        } catch {
            genError = error.localizedDescription
            stages = []
            stageIDs = []
            steps = []
            selectedStageFilterIndex = 0
        }
    }

    private func currentCoachStepContext() -> (oneBased: Int, total: Int, title: String) {
        let total = max(1, steps.count)
        if let i = steps.firstIndex(where: { $0.status == .active }) {
            return (i + 1, total, steps[i].title)
        }
        if let i = steps.firstIndex(where: { $0.status != .done }) {
            return (i + 1, total, steps[i].title)
        }
        if let last = steps.indices.last {
            return (last + 1, total, steps[last].title)
        }
        return (1, 1, "")
    }

    private func submitDifficultyFromComposer() {
        let trimmed = problemInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard !isSolving, !isConvertingCoachSteps, !isLoading else { return }
        problemInput = ""
        coachMessages.append(DifficultCoachChatMessage(role: .user, content: trimmed))
        showCoachFullscreen = true
        Task { await runCoachStreamingTurn() }
    }

    private func convertCoachTranscriptIntoAssistSteps() {
        guard !coachMessages.isEmpty else { return }
        Task { @MainActor in
            isConvertingCoachSteps = true
            coachConvertError = nil
        }
        Task {
            do {
                let name = taskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                let taskLabel = name.isEmpty ? "当前任务" : name
                let extraction = try await SOPGenerator.coachDialogToAssistSteps(
                    messages: coachMessages,
                    taskName: taskLabel,
                    workflowStages: workflowStages
                )
                await MainActor.run {
                    mergeCoachDerivedAssistSteps(extraction.steps, replacementStages: extraction.replacementStages)
                    persistAssistDraft()
                    showCoachFullscreen = false
                    isConvertingCoachSteps = false
                }
            } catch {
                await MainActor.run {
                    coachConvertError = error.localizedDescription
                    isConvertingCoachSteps = false
                }
            }
        }
    }

    /// 合并对话补丁：按返回的 `target_stage_id` / `belongsToStageID` 定位到阶段后插入。
    private func mergeCoachDerivedAssistSteps(_ atoms: [SOPAssistAtomStep], replacementStages: [SOPAssistStageDescriptor]?) {
        guard !atoms.isEmpty else { return }
        if let rep = replacementStages, !rep.isEmpty, stages.isEmpty {
            stages = rep.map(\.name)
            stageIDs = rep.map(\.id)
            selectedStageFilterIndex = min(selectedStageFilterIndex, max(0, stages.count - 1))
        }
        if stages.isEmpty {
            stages = SOPGenerator.defaultProfessionalStagesForAssist
            stageIDs = stages.enumerated().map { "fallback-\($0.offset + 1)" }
            selectedStageFilterIndex = min(selectedStageFilterIndex, max(0, stages.count - 1))
        }

        var existingTitles = Set(steps.map { $0.title.trimmingCharacters(in: .whitespacesAndNewlines) })
        var toInsert: [SOPAssistAtomStep] = []
        for raw in atoms {
            let t = raw.title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !t.isEmpty, !existingTitles.contains(t) else { continue }
            existingTitles.insert(t)
            let mins = min(
                assistSOPStepMinuteRange.upperBound,
                max(assistSOPStepMinuteRange.lowerBound, raw.durationMinutes)
            )
            let sid = raw.belongsToStageID?.trimmingCharacters(in: .whitespacesAndNewlines)
            let validStageID = (sid?.isEmpty == false && stageIDs.contains(sid!)) ? sid! : (stageIDs.first ?? "")
            let stageIndex = max(0, stageIDs.firstIndex(of: validStageID) ?? 0)
            let snap = stages[min(stageIndex, max(0, stages.count - 1))]
            toInsert.append(
                SOPAssistAtomStep(
                    id: UUID().uuidString,
                    title: t,
                    durationMinutes: mins,
                    status: .todo,
                    isFromDialogue: true,
                    belongsToStageName: snap,
                    belongsToStageID: validStageID
                )
            )
        }
        guard !toInsert.isEmpty else { return }

        withAnimation(.spring(response: 0.48, dampingFraction: 0.84)) {
            var out = steps
            for row in toInsert {
                let si: Int = {
                    let sid = row.belongsToStageID?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    if let hit = stageIDs.firstIndex(of: sid) { return hit }
                    return min(max(0, selectedStageFilterIndex), max(0, stages.count - 1))
                }()
                let pos = SOPGenerator.insertionIndexForAllocatedStage(si, in: out, stageNames: stages)
                out.insert(row, at: min(pos, out.count))
            }
            steps = out
            detailedSOPWorkspaceUnlocked = true
            recomputeActiveAfterMutation()
        }
    }

    private func enterFocusClosingCoachFullscreen() {
        guard !isSolving, !isConvertingCoachSteps else { return }
        showCoachFullscreen = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            if let mins = focusMinutesFromCurrentAssistStep {
                beginFocusFromAssist(minutes: mins)
            } else {
                let fb = max(
                    assistSOPStepMinuteRange.lowerBound,
                    min(assistSOPStepMinuteRange.upperBound, normalizeMinutes(planMinutesForMetrics))
                )
                beginFocusFromAssist(minutes: fb)
            }
        }
    }

    private func runCoachStreamingTurn() async {
        guard let lastUser = coachMessages.last, lastUser.role == .user else { return }
        let prior = Array(coachMessages.dropLast())
        let titles = steps.map(\.title)
        let ctx = currentCoachStepContext()
        isSolving = true
        defer { isSolving = false }
        var accumulated = ""
        do {
            try await SOPGenerator.solveProblemStreaming(
                userMessage: lastUser.content,
                taskName: taskTitle,
                stages: stages,
                stepTitles: titles,
                currentStepOneBased: ctx.oneBased,
                totalSteps: ctx.total,
                currentStepTitle: ctx.title,
                priorVisibleMessages: prior,
                onChunk: { piece in
                    accumulated += piece
                }
            )
            let reply = accumulated.trimmingCharacters(in: .whitespacesAndNewlines)
            coachMessages.append(
                DifficultCoachChatMessage(
                    role: .assistant,
                    content: reply.isEmpty ? "（暂无回复，请稍后再试或重述困难。）" : reply
                )
            )
        } catch {
            coachMessages.append(
                DifficultCoachChatMessage(role: .assistant, content: "（请求失败）\(error.localizedDescription)")
            )
        }
    }

    private func selectStepAsPreferred(id: String) {
        guard let idx = steps.firstIndex(where: { $0.id == id }) else { return }
        guard steps[idx].status != .done else { return }
        for i in steps.indices {
            if steps[i].status == .done { continue }
            steps[i].status = (i == idx) ? .active : .todo
        }
    }

    private func recomputeActiveAfterMutation() {
        guard !steps.isEmpty else { return }
        if steps.allSatisfy({ $0.status == .done }) { return }
        if steps.contains(where: { $0.status == .active }) { return }
        guard let j = steps.firstIndex(where: { $0.status != .done }) else { return }
        for i in steps.indices {
            if steps[i].status == .done { continue }
            steps[i].status = (i == j) ? .active : .todo
        }
    }

    private func deleteStep(id: String) {
        guard let idx = steps.firstIndex(where: { $0.id == id }) else { return }
        steps.remove(at: idx)
        recomputeActiveAfterMutation()
    }

    private func addManualStep() {
        let siForPin = stages.isEmpty ? nil : min(max(0, selectedStageFilterIndex), stages.count - 1)
        let pinName = siForPin.map { stages[$0] }
        let pinID = siForPin.map { idx in idx < stageIDs.count ? stageIDs[idx] : "stage-\(idx + 1)" }
        let fresh = SOPAssistAtomStep(
            id: UUID().uuidString,
            title: "新子步骤",
            durationMinutes: 5,
            status: .todo,
            isFromDialogue: false,
            belongsToStageName: pinName,
            belongsToStageID: pinID
        )
        if stages.isEmpty {
            steps.append(fresh)
        } else if assistUsesSemanticStagePins || siForPin != nil {
            let si = siForPin ?? 0
            let pos = SOPGenerator.insertionIndexForAllocatedStage(si, in: steps, stageNames: stages)
            steps.insert(fresh, at: min(pos, steps.count))
        } else {
            let si = min(max(0, selectedStageFilterIndex), stages.count - 1)
            let idxs = stepIndices(forStage: si)
            let bucket = stepsPerStageBucket
            let insertAt: Int
            if let last = idxs.last {
                insertAt = min(last + 1, steps.count)
            } else {
                insertAt = min(si * bucket, steps.count)
            }
            steps.insert(fresh, at: insertAt)
        }
        recomputeActiveAfterMutation()
    }

    private func applyStepEdit(id: String, title: String, minutes: Int) {
        guard let idx = steps.firstIndex(where: { $0.id == id }) else { return }
        let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !t.isEmpty { steps[idx].title = t }
        steps[idx].durationMinutes = min(assistSOPStepMinuteRange.upperBound, max(assistSOPStepMinuteRange.lowerBound, minutes))
    }

    private enum StageRenameApplyOutcome {
        case unchangedOrTrimOnly
        case applied
        case failedInvalid
        case failedNoQuota
    }

    /// 单阶段改名：内容有变化时扣 1 次机会；与 `onChange` 联动持久化。
    private func outcomeForStageRename(stageIndex: Int, name: String) -> StageRenameApplyOutcome {
        let t = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard stageIndex >= 0, stageIndex < stages.count else { return .failedInvalid }
        guard !t.isEmpty else { return .failedInvalid }
        let prior = stages[stageIndex].trimmingCharacters(in: .whitespacesAndNewlines)
        guard t != prior else { return .unchangedOrTrimOnly }
        guard remainingStageRenameAdjustments > 0 else { return .failedNoQuota }
        stages[stageIndex] = t
        remainingStageRenameAdjustments -= 1
        return .applied
    }

    // MARK: - 设计稿 1：顶部 / 目标 / 总进度 / 子步骤单卡

    private var assistHeroHeaderDesign1: some View {
        HStack(spacing: 0) {
            HStack(spacing: 0) {
                Button(action: commitAssistDraftAndBack) {
                    Image(systemName: "chevron.left")
                        .gameFont(.section, scale: s)
                        .foregroundStyle(Color(red: 0.18, green: 0.48, blue: 0.88))
                        .frame(width: 42 * s, height: 42 * s)
                        .background(
                            Circle()
                                .fill(Color.white)
                                .shadow(color: Color.black.opacity(0.08), radius: 10 * s, y: 4 * s)
                                .overlay(Circle().stroke(Color.black.opacity(0.06), lineWidth: 1))
                        )
                }
                .buttonStyle(.plain)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity)

            Text("✦ SOP流程拆解 ✦")
                .gameFont(.statValue, scale: s)
                .foregroundStyle(Color.white)
                .shadow(color: Color.black.opacity(0.25), radius: 0, x: 0, y: 1 * s)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.82)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .layoutPriority(2)

            HStack(spacing: 0) {
                Spacer(minLength: 0)
                assistRankPillShield
            }
            .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 6 * s)
    }

    private var assistRankPillShield: some View {
        HStack(spacing: 6 * s) {
            Image(systemName: "shield.fill")
                .gameFont(.body, scale: s)
                .foregroundStyle(Color(red: 0.55, green: 0.58, blue: 0.65))
            Text(rankTitle)
                .gameFont(.chip, scale: s)
                .foregroundStyle(Color(red: 0.12, green: 0.22, blue: 0.36))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(.horizontal, 12 * s)
        .padding(.vertical, 7 * s)
        .background(
            Capsule(style: .continuous)
                .fill(Color.white.opacity(0.92))
                .overlay(Capsule(style: .continuous).stroke(Color.white.opacity(0.55), lineWidth: 1))
        )
    }

    private var assistGoalCardDesign1: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 14 * s) {
                assistGoalIllustrationCompact
                VStack(alignment: .leading, spacing: 8 * s) {
                    Text("当前目标")
                        .gameFont(.captionHeavy, scale: s)
                        .foregroundStyle(Color(red: 0.22, green: 0.52, blue: 0.82))
                        .padding(.horizontal, 10 * s)
                        .padding(.vertical, 5 * s)
                        .background(
                            Capsule(style: .continuous)
                                .fill(Color(red: 0.90, green: 0.96, blue: 1.0))
                        )
                    Text(taskTitle.isEmpty ? "当前任务" : taskTitle)
                        .gameFont(.statValue, scale: s)
                        .foregroundStyle(Color(red: 0.10, green: 0.20, blue: 0.38))
                        .fixedSize(horizontal: false, vertical: true)
                    Text("将大目标拆成可执行动作")
                        .gameFont(.body, scale: s)
                        .foregroundStyle(Color(red: 0.46, green: 0.50, blue: 0.56))
                    if let err = genError {
                        Text(err)
                            .gameFont(.captionBold, scale: s)
                            .foregroundStyle(Color.red.opacity(0.88))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(18 * s)

            Rectangle()
                .fill(Color(red: 0.90, green: 0.92, blue: 0.94))
                .frame(height: 1)

            HStack(spacing: 0) {
                if detailedSOPWorkspaceUnlocked, !steps.isEmpty {
                    assistGoalMetricTriple(
                        icon: "clock",
                        tint: Color(red: 0.28, green: 0.55, blue: 0.94),
                        line: assistGoalEstimatedMinutesForDisplay <= 0
                            ? "—"
                            : "全流程约\(assistGoalEstimatedMinutesForDisplay)分钟"
                    )
                    .frame(maxWidth: .infinity)
                } else {
                    Button {
                        planMinuteDraft =
                            max(
                                minuteRange.lowerBound,
                                min(
                                    minuteRange.upperBound,
                                    assistGoalEstimatedMinutesForDisplay <= 0 ? 10 : assistGoalEstimatedMinutesForDisplay
                                )
                            )
                        showPlanMinuteSheet = true
                    } label: {
                        assistGoalMetricTriple(
                            icon: "clock",
                            tint: Color(red: 0.28, green: 0.55, blue: 0.94),
                            line: assistGoalEstimatedMinutesForDisplay <= 0
                                ? "—"
                                : "预计\(assistGoalEstimatedMinutesForDisplay)分钟"
                        )
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: .infinity)
                }
                Rectangle()
                    .fill(Color(red: 0.90, green: 0.92, blue: 0.94))
                    .frame(width: 1)
                    .frame(height: 36 * s)
                metricItem(
                    icon: "bolt.fill",
                    title: assistGoalEstimatedMinutesForDisplay <= 0 ? "—" : "消耗\(energyCost)",
                    tint: Color(red: 0.94, green: 0.66, blue: 0.22)
                )
                    .frame(maxWidth: .infinity)
                Rectangle()
                    .fill(Color(red: 0.90, green: 0.92, blue: 0.94))
                    .frame(width: 1)
                    .frame(height: 36 * s)
                assistGoalMetricTriple(
                    icon: "arrow.up.forward",
                    tint: Color(red: 0.22, green: 0.70, blue: 0.44),
                    line: assistGrowthPercentLabel
                )
                .frame(maxWidth: .infinity)
            }
            .padding(.vertical, 12 * s)
            .padding(.horizontal, 6 * s)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var assistGoalIllustrationCompact: some View {
        Image("32e")
            .resizable()
            .interpolation(.high)
            .scaledToFill()
            .frame(width: 76 * s, height: 96 * s)
            .clipShape(RoundedRectangle(cornerRadius: 16 * s, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                    .stroke(Color(red: 0.82, green: 0.90, blue: 0.98), lineWidth: 1)
            )
    }

    private func assistGoalMetricTriple(icon: String, tint: Color, line: String) -> some View {
        VStack(spacing: 6 * s) {
            Image(systemName: icon)
                .gameFont(.subtitle, scale: s)
                .foregroundStyle(tint)
            Text(line)
                .gameFont(.chip, scale: s)
                .foregroundStyle(Color(red: 0.22, green: 0.28, blue: 0.36))
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.76)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity)
        .multilineTextAlignment(.center)
    }

    /// 设计稿 1：总流程进度轨道（已完成灰圆、当前蓝放大、未完浅灰）。
    private var assistTimelineCardDesign1: some View {
        VStack(alignment: .leading, spacing: 14 * s) {
            Text("总流程进度")
                .gameFont(.section, scale: s)
                .foregroundStyle(Color(red: 0.26, green: 0.32, blue: 0.40))

            if stages.isEmpty {
                Text("请先完成「生成步骤」")
                    .gameFont(.body, scale: s)
                    .foregroundStyle(Color(red: 0.50, green: 0.54, blue: 0.58))
            } else {
                assistTimelineRowDesign1
                    .padding(.top, 2 * s)

                Text("长按阶段名可微调标题 · 还剩 \(remainingStageRenameAdjustments) 次批量调整机会")
                    .gameFont(.caption, scale: s)
                    .foregroundStyle(Color(red: 0.53, green: 0.56, blue: 0.60))

                HStack {
                    Button {
                        showStagesBatchAdjustSheet = true
                    } label: {
                        Text("调整阶段")
                            .gameFont(.captionHeavy, scale: s)
                            .foregroundStyle(
                                remainingStageRenameAdjustments > 0
                                    ? Color(red: 0.18, green: 0.48, blue: 0.82)
                                    : Color(red: 0.70, green: 0.73, blue: 0.76))
                    }
                    .buttonStyle(.plain)
                    .disabled(remainingStageRenameAdjustments <= 0)
                    Spacer()
                    Button {
                        showNextPhaseSheet = true
                    } label: {
                        Text("阶段任务")
                            .gameFont(.captionHeavy, scale: s)
                            .foregroundStyle(Color(red: 0.18, green: 0.48, blue: 0.82))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(18 * s)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// 横向轨道：不足一屏时用 `minWidth` 铺满可视宽度，避免 ScrollView 把短内容水平居中（点第 1 阶看起来像第一张、点末阶才像第二张的问题）。
    private var assistTimelineRowDesign1: some View {
        let outer = assistPageLeadingInset + assistPageTrailingInset
        let timelineCardInner = 18 * s * 2
        let minRowWidth = max(220 * s, UIScreen.main.bounds.width - outer - timelineCardInner)
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 0) {
                ForEach(Array(stages.enumerated()), id: \.offset) { idx, phase in
                    assistDesign1StageSegment(idx: idx, phase: phase)
                }
                Spacer(minLength: 0)
            }
            .frame(minWidth: minRowWidth, alignment: .leading)
            .padding(.vertical, 4 * s)
        }
        .scrollContentBackground(.hidden)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func assistDesign1StageSegment(idx: Int, phase: String) -> some View {
        Button {
            selectedStageFilterIndex = idx
        } label: {
            assistDesign1StageSegmentLabel(idx: idx, phase: phase)
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button {
                stageEditor = AssistSOPStageEditorState(stageIndex: idx, name: phase)
            } label: {
                Label(
                    remainingStageRenameAdjustments > 0
                        ? "编辑阶段标题（剩余 \(remainingStageRenameAdjustments) 次）"
                        : "调整次数已用尽",
                    systemImage: "pencil"
                )
            }
            .disabled(remainingStageRenameAdjustments <= 0)
        }
    }

    private func assistDesign1StageRailState(stageIndex idx: Int) -> AssistDesign1StageRailState {
        if idx == selectedStageFilterIndex {
            return .currentBlueLarge
        }
        let idxs = stepIndices(forStage: idx)
        if idxs.isEmpty {
            return idx < selectedStageFilterIndex ? .completedGrey : .pendingLight
        }
        let allDone = idxs.allSatisfy { steps[$0].status == .done }
        if allDone { return .completedGrey }
        return .pendingLight
    }

    private func assistDesign1StageSegmentLabel(idx: Int, phase: String) -> some View {
        let rail = assistDesign1StageRailState(stageIndex: idx)
        let activeLabel = idx == selectedStageFilterIndex
        let big = rail == .currentBlueLarge
        let dia: CGFloat = big ? 30 * s : 24 * s
        let nodeWidth: CGFloat = {
            let c = max(1, stages.count)
            if c <= 3 { return 92 * s }
            if c == 4 { return 84 * s }
            if c == 5 { return 74 * s }
            return 66 * s
        }()
        let lineColor = rail == .completedGrey
            ? Color(red: 0.78, green: 0.82, blue: 0.86)
            : Color(red: 0.74, green: 0.88, blue: 0.98)

        return VStack(spacing: 10 * s) {
            HStack(spacing: 0) {
                if idx > 0 {
                    Rectangle()
                        .fill(lineColor)
                        .frame(height: 3 * s)
                        .frame(minWidth: 8 * s)
                }
                ZStack {
                    Circle()
                        .fill(rail.fillColor)
                        .frame(width: dia, height: dia)
                        .overlay(Circle().stroke(rail.ringColor, lineWidth: rail == .completedGrey ? 0 : 1))
                    Text("\(idx + 1)")
                        .font(.system(size: big ? 15 * s : 12 * s, weight: .black))
                        .foregroundStyle(rail.numberColor)
                }
                if idx < stages.count - 1 {
                    Rectangle()
                        .fill(lineColor.opacity(idx < selectedStageFilterIndex ? 1 : 0.65))
                        .frame(height: 3 * s)
                        .frame(minWidth: 8 * s)
                }
            }
            .frame(height: big ? 40 * s : 34 * s)

            Text(phase)
                .font(.system(size: (stages.count >= 6 ? 10 : 11) * s, weight: .heavy))
                .foregroundStyle(
                    activeLabel
                        ? Color(red: 0.18, green: 0.48, blue: 0.92)
                        : Color(red: 0.38, green: 0.42, blue: 0.48)
                )
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.68)
                .frame(width: nodeWidth, alignment: .top)
        }
        .padding(.horizontal, 2 * s)
    }

    private enum AssistDesign1StageRailState {
        case completedGrey
        case currentBlueLarge
        case pendingLight

        var fillColor: Color {
            switch self {
            case .completedGrey:
                return Color(red: 0.84, green: 0.86, blue: 0.90)
            case .currentBlueLarge:
                return Color(red: 0.22, green: 0.52, blue: 0.96)
            case .pendingLight:
                return Color(red: 0.95, green: 0.97, blue: 0.99)
            }
        }

        var ringColor: Color {
            switch self {
            case .completedGrey: return Color.clear
            case .currentBlueLarge: return Color(red: 0.12, green: 0.40, blue: 0.88).opacity(0.35)
            case .pendingLight: return Color(red: 0.84, green: 0.88, blue: 0.92)
            }
        }

        var numberColor: Color {
            switch self {
            case .completedGrey: return Color(red: 0.52, green: 0.55, blue: 0.62)
            case .currentBlueLarge: return Color.white
            case .pendingLight: return Color(red: 0.62, green: 0.65, blue: 0.70)
            }
        }
    }

    /// 单张「当前步骤」大卡：内含子列表 + 浅蓝进度条（设计稿 1）。
    private var assistSingleCurrentStepCardDesign1: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 12 * s) {
                Text("当前步骤：\(assistDisplayedPhaseTitle)")
                    .gameFont(.section, scale: s)
                    .foregroundStyle(Color(red: 0.10, green: 0.22, blue: 0.40))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8 * s)
                Button {
                    addManualStep()
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .gameFont(.statValue, scale: s)
                        .foregroundStyle(Color(red: 0.28, green: 0.58, blue: 0.94))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("添加子步骤")
                Menu {
                    Button("查看阶段任务清单") {
                        showNextPhaseSheet = true
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .gameFont(.statValue, scale: s)
                        .foregroundStyle(Color(red: 0.62, green: 0.66, blue: 0.72))
                }
            }
            .padding(.horizontal, 18 * s)
            .padding(.top, 18 * s)

            Divider()
                .padding(.horizontal, 18 * s)
                .padding(.top, 12 * s)
                .padding(.bottom, 4 * s)

            ForEach(Array(filteredStepModelsForList.enumerated()), id: \.element.id) { localIdx, atom in
                assistStepRowMinimalDesign1(localIndex: localIdx + 1, atom: atom)
                    .padding(.horizontal, 8 * s)
                if localIdx < filteredStepModelsForList.count - 1 {
                    Rectangle()
                        .fill(Color(red: 0.92, green: 0.94, blue: 0.96))
                        .frame(height: 1)
                        .padding(.horizontal, 18 * s)
                }
            }

            assistProgressFooterInsideCard
                .padding(.horizontal, 18 * s)
                .padding(.top, 10 * s)
                .padding(.bottom, 14 * s)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func assistStepRowMinimalDesign1(localIndex: Int, atom: SOPAssistAtomStep) -> some View {
        HStack(alignment: .center, spacing: 12 * s) {
            HStack(alignment: .center, spacing: 12 * s) {
                Text("\(localIndex)")
                    .gameFont(.chip, scale: s)
                    .foregroundStyle(atomStatus(atom).ordinalFg)
                    .frame(width: 32 * s, height: 32 * s)
                    .background(Circle().fill(atomStatus(atom).ordinalBg))

                VStack(alignment: .leading, spacing: 3 * s) {
                    if atom.isFromDialogue {
                        Text("AI建议")
                            .gameFont(.microHeavy, scale: s)
                            .foregroundStyle(Color(red: 0.48, green: 0.34, blue: 0.68))
                    }
                    Text(atom.title)
                        .gameFont(.rowTitle, scale: s)
                        .foregroundStyle(Color(red: 0.10, green: 0.18, blue: 0.28))
                        .lineLimit(2)
                        .minimumScaleFactor(0.82)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text("\(atom.durationMinutes)分钟")
                    .gameFont(.captionHeavy, scale: s)
                    .foregroundStyle(atomStatus(atom).badgeFg)
                    .padding(.horizontal, 9 * s)
                    .padding(.vertical, 5 * s)
                    .background(Capsule().fill(atomStatus(atom).badgeBg))

                Image(systemName: atomStatus(atom).symbol)
                    .font(.system(size: 19 * s, weight: .semibold))
                    .foregroundStyle(atomStatus(atom).symbolTint)
                    .frame(width: 28 * s)
                    .accessibilityLabel(
                        atom.status == .done
                            ? "已完成"
                            : "须在专注倒计时结束后完成"
                    )
            }
            .contentShape(RoundedRectangle(cornerRadius: 10 * s, style: .continuous))
            .onTapGesture(count: 2) {
                stepFullTitleBubbleStepId = atom.id
            }
            .onTapGesture(count: 1) {
                selectStepAsPreferred(id: atom.id)
            }
            .accessibilityHint("双击可查看完整步骤描述")

            Menu {
                Button("修改") {
                    stepEditor = AssistSOPStepEditorState(
                        id: atom.id,
                        title: atom.title,
                        durationMinutes: atom.durationMinutes
                    )
                }
                Button("删除", role: .destructive) {
                    deleteStep(id: atom.id)
                }
            } label: {
                Image(systemName: "chevron.forward")
                    .gameFont(.bodyBold, scale: s)
                    .foregroundStyle(Color(red: 0.78, green: 0.80, blue: 0.84))
                    .frame(width: 22 * s)
            }
            .menuStyle(.borderlessButton)
        }
        .padding(.horizontal, 10 * s)
        .padding(.vertical, 12 * s)
        .popover(
            isPresented: Binding(
                get: { stepFullTitleBubbleStepId == atom.id },
                set: { if !$0 { stepFullTitleBubbleStepId = nil } }
            ),
            attachmentAnchor: .rect(.bounds),
            arrowEdge: .top
        ) {
            assistStepFullTitlePopoverContent(fullTitle: atom.title)
                .presentationCompactAdaptation(.popover)
        }
    }

    /// 步骤条气泡：完整标题（多行），避免正文区 `lineLimit` 截断后无法阅读。
    private func assistStepFullTitlePopoverContent(fullTitle: String) -> some View {
        Text(fullTitle)
            .gameFont(.rowTitle, scale: s)
            .foregroundStyle(Color(red: 0.08, green: 0.16, blue: 0.26))
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: min(310 * s, UIScreen.main.bounds.width - 48), alignment: .leading)
            .padding(.horizontal, 14 * s)
            .padding(.vertical, 12 * s)
    }

    /// 大卡内部底部进度条（文案对齐设计稿）。
    private var assistProgressFooterInsideCard: some View {
        HStack(spacing: 8 * s) {
            Image(systemName: "chart.bar.fill")
                .gameFont(.chip, scale: s)
                .foregroundStyle(Color(red: 0.30, green: 0.64, blue: 0.90))
            Text(assistProgressFooterCombinedLabel)
                .gameFont(.chip, scale: s)
                .foregroundStyle(Color(red: 0.14, green: 0.28, blue: 0.40))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 11 * s)
        .padding(.horizontal, 12 * s)
        .background(
            RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                .fill(Color(red: 0.90, green: 0.96, blue: 1.0))
                .overlay(
                    RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                        .stroke(Color(red: 0.82, green: 0.90, blue: 0.97), lineWidth: 1)
                )
        )
    }

    private var assistProgressFooterCombinedLabel: String {
        if steps.isEmpty { return "当前进度 —" }
        let total = filteredStepIndices.count
        if total == 0 { return "当前进度 —" }
        return "当前进度 \(completedInFilteredStage)/\(total) 已完成"
    }

    private static let sopPrimaryCapsuleGradient = LinearGradient(
        colors: [
            Color(red: 0.10, green: 0.28, blue: 0.62),
            Color(red: 0.28, green: 0.58, blue: 0.96),
            Color(red: 0.52, green: 0.82, blue: 1.0),
        ],
        startPoint: .leading,
        endPoint: .trailing
    )

    private var assistBottomDockDesign1: some View {
        VStack(spacing: 8 * s) {
            HStack(spacing: 10 * s) {
                Button {
                    showCoachFullscreen = true
                } label: {
                    HStack(spacing: 6 * s) {
                        Image(systemName: "bubble.left.and.text.bubble.right")
                            .gameFont(.rowTitle, scale: s)
                        Text("输入困难")
                            .gameFont(.rowTitle, scale: s)
                    }
                    .foregroundStyle(Color(red: 0.16, green: 0.38, blue: 0.72))
                    .shadow(color: Color.white.opacity(0.85), radius: 0, x: 0, y: 0.5)
                    .shadow(color: Color.black.opacity(0.12), radius: 2 * s, x: 0, y: 1 * s)
                    .padding(.horizontal, 13 * s)
                    .padding(.vertical, 7 * s)
                    .background(
                        Capsule(style: .continuous)
                            .fill(Color.white.opacity(0.82))
                            .shadow(color: Color.black.opacity(0.08), radius: 6 * s, x: 0, y: 2 * s)
                    )
                }
                .buttonStyle(.plain)
                Spacer(minLength: 0)
                if isSolving {
                    ProgressView()
                        .scaleEffect(0.9)
                }
            }

            HStack(alignment: .center, spacing: 10 * s) {
                assistDeferredLaterCapsule
                    .frame(maxWidth: .infinity)
                assistStartExecutionCapsule
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, assistPageHorizontalInsetEach)
        .padding(.top, 10 * s)
        .padding(
            .bottom,
            max(10 * s, AppSafeAreaInset.keyWindowBottom() + 18 * s)
        )
        .frame(maxWidth: .infinity)
        .background(Color.clear)
    }

    private var nextPhasePeekSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14 * s) {
                    if stages.isEmpty {
                        Text("请先生成流程")
                            .gameFont(.rowTitle, scale: s)
                            .foregroundStyle(.secondary)
                    } else if let next = nextPhaseStageIndex {
                        Text("下一阶段：\(stages[next])")
                            .gameFont(.section, scale: s)
                            .foregroundStyle(Color(red: 0.14, green: 0.26, blue: 0.42))
                        if stepIndices(forStage: next).isEmpty {
                            Text("暂无对应子步骤（可添加子步骤后查看）")
                                .gameFont(.chip, scale: s)
                                .foregroundStyle(.secondary)
                        } else {
                            VStack(alignment: .leading, spacing: 10 * s) {
                                ForEach(stepIndices(forStage: next), id: \.self) { i in
                                    HStack(alignment: .top, spacing: 10 * s) {
                                        Text("\(i + 1)")
                                            .gameFont(.body, scale: s)
                                            .foregroundStyle(.white)
                                            .frame(width: 24 * s, height: 24 * s)
                                            .background(Circle().fill(Color(red: 0.22, green: 0.53, blue: 0.97)))
                                        VStack(alignment: .leading, spacing: 4 * s) {
                                            Text(steps[i].title)
                                                .gameFont(.rowTitle, scale: s)
                                                .foregroundStyle(Color(red: 0.12, green: 0.17, blue: 0.25))
                                            Text("\(steps[i].durationMinutes) 分钟")
                                                .gameFont(.hint, scale: s)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer(minLength: 0)
                                    }
                                    .padding(12 * s)
                                    .background(
                                        RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                                            .fill(Color(red: 0.96, green: 0.98, blue: 1.0))
                                            .shadow(color: Color.black.opacity(0.1), radius: 20 * s, x: 0, y: 10 * s)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                                                    .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                                            )
                                    )
                                }
                            }
                        }
                    } else {
                        Text("当前已是最后一个阶段")
                            .gameFont(.section, scale: s)
                            .foregroundStyle(Color(red: 0.14, green: 0.26, blue: 0.42))
                        Text("继续完成当前阶段子步骤即可。")
                            .gameFont(.chip, scale: s)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18 * s)
            }
            .scrollContentBackground(.hidden)
            .background(Color.white)
            .navigationTitle("阶段任务")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { showNextPhaseSheet = false }
                        .gameFont(.subtitle, scale: s)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private struct AtomChrome {
        let ordinalFg: Color
        let ordinalBg: Color
        let badgeFg: Color
        let badgeBg: Color
        let symbol: String
        let symbolTint: Color
    }

    private func atomStatus(_ a: SOPAssistAtomStep) -> AtomChrome {
        switch a.status {
        case .done:
            return AtomChrome(
                ordinalFg: .white,
                ordinalBg: Color(red: 0.21, green: 0.70, blue: 0.36),
                badgeFg: Color(red: 0.22, green: 0.65, blue: 0.35),
                badgeBg: Color(red: 0.89, green: 0.98, blue: 0.91),
                symbol: "checkmark.circle.fill",
                symbolTint: Color(red: 0.21, green: 0.70, blue: 0.36)
            )
        case .active:
            return AtomChrome(
                ordinalFg: .white,
                ordinalBg: Color(red: 0.42, green: 0.78, blue: 0.96),
                badgeFg: Color(red: 0.22, green: 0.52, blue: 0.72),
                badgeBg: Color(red: 0.90, green: 0.96, blue: 1.0),
                symbol: "circle.inset.filled",
                symbolTint: Color(red: 0.32, green: 0.68, blue: 0.92)
            )
        case .todo:
            return AtomChrome(
                ordinalFg: Color(red: 0.55, green: 0.58, blue: 0.64),
                ordinalBg: Color(red: 0.94, green: 0.95, blue: 0.97),
                badgeFg: Color(red: 0.44, green: 0.48, blue: 0.56),
                badgeBg: Color(red: 0.94, green: 0.96, blue: 0.99),
                symbol: "circle",
                symbolTint: Color(red: 0.70, green: 0.72, blue: 0.76)
            )
        }
    }

    private var assistStartExecutionCapsule: some View {
        Button {
            if let mins = focusMinutesFromCurrentAssistStep {
                beginFocusFromAssist(minutes: mins)
            } else {
                let fb = max(assistSOPStepMinuteRange.lowerBound, min(assistSOPStepMinuteRange.upperBound, normalizeMinutes(planMinutesForMetrics)))
                beginFocusFromAssist(minutes: fb)
            }
        } label: {
            Text("开始执行")
                .gameFont(.section, scale: s)
                .minimumScaleFactor(0.82)
                .lineLimit(1)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15 * s)
                .background(
                    Capsule(style: .continuous)
                        .fill(Self.sopPrimaryCapsuleGradient)
                        .shadow(color: Color.black.opacity(0.1), radius: 20 * s, x: 0, y: 10 * s)
                )
        }
        .buttonStyle(HealingPillPressButtonStyle())
        .disabled(detailedSOPWorkspaceUnlocked && steps.allSatisfy { $0.status == .done })
    }

    private var assistDeferredLaterCapsule: some View {
        Button(action: commitAssistDraftAndBack) {
            Text("稍后再做")
                .gameFont(.section, scale: s)
                .minimumScaleFactor(0.82)
                .lineLimit(1)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15 * s)
                .background(
                    Capsule(style: .continuous)
                        .fill(Self.sopPrimaryCapsuleGradient)
                        .shadow(color: Color.black.opacity(0.1), radius: 20 * s, x: 0, y: 10 * s)
                )
        }
        .buttonStyle(HealingPillPressButtonStyle())
    }

    private func metricItem(icon: String, title: String, tint: Color) -> some View {
        HStack(spacing: 6 * s) {
            Image(systemName: icon)
                .font(.system(size: GamePageTypography.iconPointSize(.iconBody, scale: s), weight: .bold))
                .foregroundStyle(tint)
            Text(title)
                .gameFont(.chipBold, scale: s)
                .foregroundStyle(Color(red: 0.22, green: 0.26, blue: 0.33))
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }
}

/// 行动页专注胜利：与产品设计稿对齐的主色。
private enum ActionVictoryChrome {
    /// #3B82F6 量级
    static let blue = Color(red: 0.231, green: 0.510, blue: 0.965)
    static let comboPurple = Color(red: 0.58, green: 0.33, blue: 0.88)
}

/// 专注结束后的「三选一卡牌」领奖页（全页重写）。
private struct ActionVictoryPage: View {
    let scale: CGFloat
    let focusElapsedSeconds: Int
    let comboMultiplier: Double
    /// 结算_burst 口径，与设计稿「+N XP」条一致。
    let sessionXpBurst: Int
    let completionSummary: ActionTaskLivePopupSummary?
    /// 三张奖励卡在卡底上的文案（与任务强绑定）；空则回退占位。
    let lootCardLabels: [String]
    /// 展示「推进详情」弹层（仅整局清单完成）。
    let allChecklistStepsComplete: Bool
    @Binding var pickedCardIndex: Int?
    let onPick: (Int) -> Void
    let onFlipNow: () -> Void
    let onDefer: () -> Void
    let onClose: () -> Void

    private var s: CGFloat { scale }

    /// 与沙滩步进页一致：铺满含 Home Indicator 的安全区；勿用 `.position`，否则 GeometryReader 首帧会在底部留出窗口黑条。
    private func victoryFullScreenBackground(width: CGFloat, height: CGFloat) -> some View {
        let screen = UIScreen.main.bounds
        let fillW = max(width, screen.width)
        let fillH = max(height, screen.height)
        return Group {
            if UIImage(named: "0bfde") != nil {
                Image("0bfde")
                    .interpolation(.high)
                    .resizable()
                    .scaledToFill()
            } else if UIImage(named: MainTab.action.fullScreenBackgroundAssetName) != nil {
                Image(MainTab.action.fullScreenBackgroundAssetName)
                    .interpolation(.high)
                    .resizable()
                    .scaledToFill()
            } else {
                Color(red: 0.42, green: 0.76, blue: 0.38)
            }
        }
        .frame(width: fillW, height: fillH, alignment: .top)
        .clipped()
        .allowsHitTesting(false)
    }

    /// 始终返回 3 条，供 `ForEach` 卡下脚注与「你获得了」。
    private var trioLootFootLabels: [String] {
        let pad = ["① 奖励", "② 奖励", "③ 奖励"]
        var lines = lootCardLabels
        if lines.isEmpty {
            return zip(0 ..< 3, pad).map { i, p in "\(p)\(i + 1)" }
        }
        while lines.count < 3 {
            let i = lines.count
            lines.append(i < pad.count ? "\(pad[i])\(i + 1)" : "奖励\(i + 1)")
        }
        return Array(lines.prefix(3))
    }

    @State private var cardFlipAngle: Double = 0
    /// 仅居中放大阶段的轻微弹性；窄排阶段不受影响。
    @State private var expandedRevealScale: CGFloat = 1
    /// 「另两张退场」仍为同一排的窄卡尺寸；为 true 时切换居中大卡。
    @State private var expandToCenterReveal: Bool = false
    /// 翻出卡面整张图：`Button` 点选时先于 `pickedCardIndex` 提交赋值，确保首帧即稳定。
    @State private var revealedLootArtAsset: String?
    /// 第一步：结算（今日小胜利）；第二步：奖励；第三步：详情；之后进入三选一。
    @State private var showingTaskSummaryPopup = true
    @State private var showingLootPreviewPopup = false
    @State private var showingDetailPreviewPopup = false
    @State private var showVictoryRewardConfetti = false

    private static let victoryRevealedFacePool = ["459c", "dea", "e4c8", "fc1c", "809d", "dea", "94a5", "96df"]

    /// 与卡面插画上的品名一致，用于「你获得了：」展示（不写程序结算数值）。
    private static func victoryMaterialDisplayTitle(forAsset asset: String?) -> String {
        switch asset {
        case "459c": return "金币"
        case "dea": return "经验值"
        case "e4c8": return "认知碎片"
        case "fc1c": return "宝箱券"
        case "809d": return "宠物蛋"
        case "94a5": return "机甲碎片"
        case "96df": return "盲盒钥匙"
        default: return "惊喜奖励"
        }
    }

    /// 大卡区域宽度（选牌后）。
    private func victoryRevealedCardWidth(screenW: CGFloat) -> CGFloat {
        min(screenW - 56 * s, 288 * s)
    }

    private var cardCorner: CGFloat { 18 * s }

    private let panelShadow: (Color, CGFloat, CGFloat, CGFloat) = (Color.black.opacity(0.12), 14, 0, 7)

    private var focusDurationDisplay: String {
        let sec = max(0, focusElapsedSeconds)
        if sec == 0 { return "0 秒" }
        if sec < 60 { return "\(sec) 秒" }
        let m = sec / 60
        let r = sec % 60
        if r == 0 { return "\(m) 分钟" }
        return "\(m) 分 \(r) 秒"
    }

    private var comboLabel: String {
        let v = comboMultiplier
        let rounded = abs(v * 10 - Double(Int(v * 10 + 0.0001))) < 0.011
        return rounded ? String(format: "x%.1f", v) : String(format: "x%.2f", v)
    }

    private var accentBlue: Color { ActionVictoryChrome.blue }

    /// 今日小胜利三行文案：必须由实时任务结算推导，不写死。
    private func dynamicVictoryLines(from summary: ActionTaskLivePopupSummary) -> [String] {
        if allChecklistStepsComplete {
            let total: Int = {
                if let m = summary.realResult.firstMatch(of: /全部\s*(\d+)\s*项/) {
                    return Int(m.output.1) ?? 1
                }
                if let m = summary.realResult.firstMatch(of: /(\d+)\/(\d+)/) {
                    return Int(m.output.2) ?? 1
                }
                return 1
            }()
            let line3 = summary.completionBenefitLines.first(where: { $0.contains("+") })
                ?? "\(summary.progressingTitle) +1.0%"
            return [
                "本局全部 \(total) 项清单已插旗完成",
                "清单进度 \(total)/\(total)",
                line3,
            ]
        }

        let line1: String = {
            if let quoted = summary.realResult.firstMatch(of: /完成「([^」]+)」/)?.output.1 {
                return "完成「\(quoted)」第1步"
            }
            let title = summary.completedTitle.trimmingCharacters(in: .whitespacesAndNewlines)
            return "完成「\(title.isEmpty ? "当前任务" : title)」第1步"
        }()

        let line2: String = {
            if let progress = summary.realResult.firstMatch(of: /(\d+)\/(\d+)/) {
                let doneAfter = Int(progress.output.1) ?? 1
                let total = Int(progress.output.2) ?? max(doneAfter, 1)
                let doneBefore = max(0, doneAfter - 1)
                return "目标进度 \(doneBefore)/\(total) → \(doneAfter)/\(total)"
            }
            return "目标进度 0/1 → 1/1"
        }()

        let line3: String = {
            if let growth = summary.completionBenefitLines.first(where: { $0.contains("领域 +") }) {
                return growth.replacingOccurrences(of: "领域 ", with: " ")
            }
            if let anyGrowth = summary.completionBenefitLines.first(where: { $0.contains("+") }) {
                return anyGrowth
            }
            return "\(summary.progressingTitle) +1.0%"
        }()

        return [line1, line2, line3]
    }

    var body: some View {
        ZStack {
            /// 首帧底图未铺满时兜底，避免 Home Indicator 区露出 UIWindow 黑底。
            Color(red: 0.42, green: 0.76, blue: 0.38)
                .ignoresSafeArea()

            victoryPageContent
        }
        .ignoresSafeArea()
    }

    private var victoryPageContent: some View {
        GeometryReader { geo in
            let topInset = max(geo.safeAreaInsets.top, AppSafeAreaInset.keyWindowTop())
            /// 结算页保留悬浮底栏避让区，避免「立即翻牌」等按钮被 Tab 挡住。
            let tabBarClearance = GamePageLayout.actionTabFloatingBottomInset()
            let bottomPad = max(geo.safeAreaInsets.bottom + 14 * s, 28) + tabBarClearance
            /// 近似内容高度基准（与设计稿缩放 `s` 同步），用于小屏纵向压缩整块结算页——避免滚动。
            let idealVictoryColumnH = 620 * Swift.max(s, 0.01)
            let fitScale =
                Swift.min(
                    1.02,
                    Swift.max(
                        0.74,
                        (geo.size.height - topInset - bottomPad - 10) / idealVictoryColumnH
                    )
                )
            ZStack {
                victoryFullScreenBackground(width: geo.size.width, height: geo.size.height)

                VStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 8 * s) {
                        victoryTopBar(topInset: topInset)

                        victoryHeroTitleRow

                        victoryRibbonBanner

                        victoryStatStrip
                            .padding(.top, 2 * s)

                        victoryTripleCardsBlock
                            .padding(.top, 6 * s)

                        victoryPickupHintBand
                            .padding(.top, 6 * s)

                        victoryFooterBlock
                            .padding(.top, 14 * s)
                    }
                    .padding(.horizontal, 16 * s)
                    Spacer(minLength: 0)
                }
                .scaleEffect(fitScale, anchor: .top)
                .frame(width: geo.size.width / fitScale, alignment: .top)
                .padding(.bottom, bottomPad)

                if showingTaskSummaryPopup {
                    taskSummaryCompletionPopup
                } else if showingLootPreviewPopup {
                    lootPreviewCompletionPopup
                } else if showingDetailPreviewPopup {
                    detailCompletionPopup
                }

                if showVictoryRewardConfetti {
                    VictoryRewardConfettiOverlay(width: geo.size.width, height: geo.size.height, scale: s)
                        .zIndex(80)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .onAppear {
                resetVictoryCompletionPopupsForDisplay()
            }
            .onChange(of: pickedCardIndex) { _, newIndex in
                if newIndex != nil {
                    if revealedLootArtAsset == nil {
                        revealedLootArtAsset =
                            Self.victoryRevealedFacePool.randomElement()
                            ?? Self.victoryRevealedFacePool[0]
                    }
                    expandToCenterReveal = false
                    cardFlipAngle = 0
                    expandedRevealScale = 0.94
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                        guard pickedCardIndex != nil else { return }
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.88)) {
                            expandToCenterReveal = true
                        }
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                        guard pickedCardIndex != nil else { return }
                        withAnimation(.spring(response: 0.52, dampingFraction: 0.82)) {
                            expandedRevealScale = 1.03
                        }
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.58) {
                        guard pickedCardIndex != nil else { return }
                        triggerVictoryPageRewardCelebration()
                        withAnimation(.spring(response: 0.62, dampingFraction: 0.84)) {
                            cardFlipAngle = 180
                        }
                    }
                } else {
                    expandToCenterReveal = false
                    cardFlipAngle = 0
                    expandedRevealScale = 1
                    revealedLootArtAsset = nil
                }
            }
        }
    }

    /// 第一步弹窗：今日小胜利（任务摘要）；第二步：获得战利品。
    private var taskSummaryCompletionPopup: some View {
        let summary = completionSummary ?? ActionTaskLivePopupSummary(
            progressingTitle: "当前任务",
            currentGoal: "完成当前任务",
            expectedBenefitLines: [],
            completedTitle: "当前任务",
            realResult: "完成本次专注任务",
            completionBenefitLines: ["经验值 +\(max(0, sessionXpBurst)) XP"]
        )
        let lines = dynamicVictoryLines(from: summary)
        return victoryCompletionChrome {
            VStack(alignment: .leading, spacing: 16 * s) {
                Text("今日小胜利")
                    .gameFont(.heroLarge, scale: s)
                    .foregroundStyle(Color(red: 0.12, green: 0.22, blue: 0.34))
                    .frame(maxWidth: .infinity, alignment: .center)

                HStack(alignment: .top, spacing: 10 * s) {
                    Image(systemName: "pawprint.fill")
                        .gameFont(.statValue, scale: s)
                        .foregroundStyle(Color(red: 0.45, green: 0.62, blue: 0.95))
                        .frame(width: 34 * s, height: 34 * s)
                        .background(Circle().fill(Color(red: 0.92, green: 0.96, blue: 1.0)))
                    VStack(alignment: .leading, spacing: 5 * s) {
                        Text("宠物战报官：")
                            .gameFont(.chip, scale: s)
                            .foregroundStyle(Color(red: 0.28, green: 0.38, blue: 0.55))
                        Text("不用完美，你已经完成了一次真实推进。")
                            .gameFont(.rowTitle, scale: s)
                            .foregroundStyle(Color(red: 0.16, green: 0.22, blue: 0.30))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .padding(12 * s)
                .background(
                    RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                        .fill(Color(red: 0.94, green: 0.97, blue: 1.0))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                        .strokeBorder(Color(red: 0.75, green: 0.84, blue: 0.96), lineWidth: 1)
                )

                VStack(alignment: .leading, spacing: 8 * s) {
                    ForEach(lines, id: \.self) { line in
                        Text(line)
                            .gameFont(.rowTitle, scale: s)
                            .foregroundStyle(Color(red: 0.16, green: 0.22, blue: 0.30))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(12 * s)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                        .fill(Color.white)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                        .stroke(Color(red: 0.86, green: 0.90, blue: 0.95), lineWidth: 1)
                )

                Button {
                    advanceFromTaskSummaryPopup()
                } label: {
                    Text("[ 领取战利品 ]")
                        .gameFont(.section, scale: s)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14 * s)
                        .background(
                            RoundedRectangle(cornerRadius: 18 * s, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            Color(red: 0.22, green: 0.55, blue: 0.98),
                                            Color(red: 0.36, green: 0.72, blue: 0.98),
                                        ],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .shadow(color: Color(red: 0.2, green: 0.45, blue: 0.95).opacity(0.42), radius: 12 * s, y: 4 * s)
                        )
                }
                .buttonStyle(.plain)
                .padding(.top, 4 * s)
            }
        }
    }

    /// 第二步弹窗：获得战利品（时长 / XP / 连击），再进入选卡
    private var lootPreviewCompletionPopup: some View {
        victoryCompletionChrome {
            VStack(alignment: .leading, spacing: 16 * s) {
                VStack(spacing: 10 * s) {
                    HStack(spacing: 6 * s) {
                        Image(systemName: "sparkles")
                            .gameFont(.subtitle, scale: s)
                            .foregroundStyle(Color(red: 0.95, green: 0.72, blue: 0.2))
                        Image(systemName: "gift.fill")
                            .gameFont(.statValue, scale: s)
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.98, green: 0.45, blue: 0.35),
                                        Color(red: 0.92, green: 0.28, blue: 0.55),
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        Image(systemName: "sparkles")
                            .gameFont(.subtitle, scale: s)
                            .foregroundStyle(Color(red: 0.95, green: 0.72, blue: 0.2))
                    }
                    Text("获得战利品")
                        .gameFont(.heroLarge, scale: s)
                        .foregroundStyle(Color(red: 0.12, green: 0.22, blue: 0.34))
                    HStack(spacing: 14 * s) {
                        ForEach(["trophy.fill", "crown.fill", "star.circle.fill"], id: \.self) { name in
                            Image(systemName: name)
                                .gameFont(.chip, scale: s)
                                .foregroundStyle(Color(red: 0.35, green: 0.55, blue: 0.92).opacity(0.85))
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .center)

                HStack(alignment: .top, spacing: 4 * s) {
                    lootPreviewStatColumn(
                        emoji: "📊",
                        iconTint: Color(red: 0.22, green: 0.52, blue: 0.95),
                        caption: "本次专注",
                        value: focusDurationDisplay
                    )
                    lootPreviewStatColumn(
                        emoji: "✨",
                        iconTint: Color(red: 0.98, green: 0.72, blue: 0.12),
                        caption: "经验值增加",
                        value: "+\(max(0, sessionXpBurst)) XP"
                    )
                    lootPreviewStatColumn(
                        emoji: "⚡️",
                        iconTint: Color(red: 0.98, green: 0.42, blue: 0.28),
                        caption: "连击加成",
                        value: comboLabel
                    )
                }
                .frame(maxWidth: .infinity)

                HStack(alignment: .center, spacing: 8 * s) {
                    Image(systemName: "rectangle.stack.fill")
                        .gameFont(.section, scale: s)
                        .foregroundStyle(Color(red: 0.24, green: 0.48, blue: 0.88))
                    Text("请选择 1 张奖励卡牌")
                        .gameFont(.rowTitle, scale: s)
                        .foregroundStyle(Color(red: 0.24, green: 0.48, blue: 0.88))
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.top, 2 * s)

                Button {
                    advanceFromLootPreviewPopup()
                } label: {
                    Text(allChecklistStepsComplete ? "[ 查看推进详情 ]" : "[ 进入三选一 ]")
                        .gameFont(.section, scale: s)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14 * s)
                        .background(
                            RoundedRectangle(cornerRadius: 18 * s, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            Color(red: 0.22, green: 0.55, blue: 0.98),
                                            Color(red: 0.36, green: 0.72, blue: 0.98),
                                        ],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .shadow(color: Color(red: 0.2, green: 0.45, blue: 0.95).opacity(0.42), radius: 12 * s, y: 4 * s)
                        )
                }
                .buttonStyle(.plain)
                .padding(.top, 4 * s)
            }
        }
    }

    /// 第三步弹窗：推进详情（整局清单完成时展示）。
    private var detailCompletionPopup: some View {
        let summary = completionSummary ?? ActionTaskLivePopupSummary(
            progressingTitle: "当前任务",
            currentGoal: "完成当前任务",
            expectedBenefitLines: [],
            completedTitle: "当前任务",
            realResult: "完成本局全部清单",
            completionBenefitLines: ["经验值 +\(max(0, sessionXpBurst)) XP"]
        )
        return victoryCompletionChrome {
            VStack(alignment: .leading, spacing: 14 * s) {
                Text("推进详情")
                    .gameFont(.heroLarge, scale: s)
                    .foregroundStyle(Color(red: 0.12, green: 0.22, blue: 0.34))
                    .frame(maxWidth: .infinity, alignment: .center)

                victoryCompletionPopupSection(
                    title: "本局目标",
                    body: summary.currentGoal
                )
                victoryCompletionPopupSection(
                    title: "完成结果",
                    body: summary.realResult
                )

                VStack(alignment: .leading, spacing: 6 * s) {
                    Text("成长收益")
                        .gameFont(.chip, scale: s)
                        .foregroundStyle(Color(red: 0.24, green: 0.48, blue: 0.88))
                    ForEach(summary.completionBenefitLines, id: \.self) { line in
                        Text(line)
                            .gameFont(.rowTitle, scale: s)
                            .foregroundStyle(Color(red: 0.16, green: 0.22, blue: 0.30))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(12 * s)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                        .fill(Color.white)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                        .stroke(Color(red: 0.86, green: 0.90, blue: 0.95), lineWidth: 1)
                )

                Button {
                    advanceFromDetailPreviewPopup()
                } label: {
                    Text("[ 进入三选一 ]")
                        .gameFont(.section, scale: s)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14 * s)
                        .background(
                            RoundedRectangle(cornerRadius: 18 * s, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            Color(red: 0.22, green: 0.55, blue: 0.98),
                                            Color(red: 0.36, green: 0.72, blue: 0.98),
                                        ],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .shadow(color: Color(red: 0.2, green: 0.45, blue: 0.95).opacity(0.42), radius: 12 * s, y: 4 * s)
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func advanceFromTaskSummaryPopup() {
        ActionCrystalRewardSFX.playVictoryLootReward()
        showingTaskSummaryPopup = false
        showingLootPreviewPopup = true
    }

    private func advanceFromLootPreviewPopup() {
        showingLootPreviewPopup = false
        if allChecklistStepsComplete {
            showingDetailPreviewPopup = true
        }
    }

    private func advanceFromDetailPreviewPopup() {
        showingDetailPreviewPopup = false
    }

    private func resetVictoryCompletionPopupsForDisplay() {
        showingTaskSummaryPopup = true
        showingLootPreviewPopup = false
        showingDetailPreviewPopup = false
    }

    private func triggerVictoryPageRewardCelebration() {
        showVictoryRewardConfetti = false
        ActionCrystalRewardSFX.playVictoryRewardCelebration()
        DispatchQueue.main.async {
            showVictoryRewardConfetti = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.6) {
            showVictoryRewardConfetti = false
        }
    }

    /// 获得战利品弹窗：横向三列中的一列（上 emoji、下标签与数值）。
    private func lootPreviewStatColumn(emoji: String, iconTint: Color, caption: String, value: String) -> some View {
        VStack(spacing: 6 * s) {
            ZStack {
                RoundedRectangle(cornerRadius: 11 * s, style: .continuous)
                    .fill(iconTint.opacity(0.16))
                    .frame(width: 40 * s, height: 40 * s)
                Text(emoji)
                    .gameFont(.statValue, scale: s)
                    .baselineOffset(-1 * s)
                    .accessibilityHidden(true)
            }
            Text(caption)
                .gameFont(.microHeavy, scale: s)
                .foregroundStyle(Color(red: 0.38, green: 0.45, blue: 0.55))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.82)
                .fixedSize(horizontal: false, vertical: true)
            Text(value)
                .gameFont(.bodyBold, scale: s)
                .foregroundStyle(Color(red: 0.10, green: 0.16, blue: 0.24))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.78)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
    }

    /// 共用半透明遮罩 + 白卡片容器
    private func victoryCompletionChrome<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        ZStack {
            Color.black.opacity(0.36)
                .ignoresSafeArea()

            content()
                .padding(24 * s)
                .frame(maxWidth: 330 * s)
                .background(
                    RoundedRectangle(cornerRadius: 26 * s, style: .continuous)
                        .fill(Color.white.opacity(0.98))
                        .shadow(color: Color.black.opacity(0.18), radius: 24 * s, y: 10 * s)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 26 * s, style: .continuous)
                        .stroke(Color.white.opacity(0.92), lineWidth: 1.2)
                )
                .padding(.horizontal, 22 * s)
        }
    }

    private func victoryCompletionPopupSection(title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 5 * s) {
            Text(title)
                .gameFont(.chip, scale: s)
                .foregroundStyle(Color(red: 0.24, green: 0.48, blue: 0.88))
            Text(body)
                .gameFont(.subtitle, scale: s)
                .foregroundStyle(Color(red: 0.10, green: 0.16, blue: 0.24))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func victoryTopBar(topInset: CGFloat) -> some View {
        HStack {
            Button(action: onDefer) {
                Image(systemName: "chevron.left")
                    .gameFont(.section, scale: s)
                    .foregroundStyle(accentBlue)
                    .frame(width: 44 * s, height: 44 * s)
                    .background(Circle().fill(Color.white))
                    .shadow(color: panelShadow.0, radius: panelShadow.1, x: panelShadow.2, y: panelShadow.3)
            }
            .buttonStyle(.plain)
            Spacer()
        }
        .padding(.top, topInset + 8 * s)
    }

    private var victoryHeroTitleRow: some View {
        ZStack {
            HStack(spacing: 12 * s) {
                laurelSparkleColumn
                Spacer()
                laurelSparkleColumn
            }
            HStack(spacing: 10 * s) {
                Image(systemName: "laurel.leading")
                    .font(.system(size: 50 * s, weight: .bold))
                    .foregroundStyle(Color(red: 0.93, green: 0.78, blue: 0.35))
                Text("今日小胜利")
                    .font(.system(size: 36 * s, weight: .black))
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.78)
                    .shadow(color: Color(red: 0.08, green: 0.25, blue: 0.55).opacity(0.55), radius: 0, x: 0, y: 2 * s)
                Image(systemName: "laurel.trailing")
                    .font(.system(size: 50 * s, weight: .bold))
                    .foregroundStyle(Color(red: 0.93, green: 0.78, blue: 0.35))
            }
            .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .allowsHitTesting(false)
    }

    private var laurelSparkleColumn: some View {
        VStack(spacing: 14 * s) {
            Image(systemName: "sparkle")
                .gameFont(.bodyBold, scale: s)
                .foregroundStyle(Color(red: 1.0, green: 0.92, blue: 0.45))
            Image(systemName: "star.fill")
                .gameFont(.captionBold, scale: s)
                .foregroundStyle(.white)
        }
    }

    private var victoryRibbonBanner: some View {
        Text("请选择 1 张奖励卡牌")
            .gameFont(.rowTitle, scale: s)
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9 * s)
            .padding(.horizontal, 20 * s)
            .background(
                RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [accentBlue, Color(red: 0.26, green: 0.55, blue: 0.96)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                            .stroke(Color.white.opacity(0.42), lineWidth: 1.2)
                    }
                    .shadow(color: accentBlue.opacity(0.38), radius: 10 * s, y: 5 * s)
            )
    }

    private var victoryStatStrip: some View {
        let colW = max(92 * s, (UIScreen.main.bounds.width - 54 * s) / 3)
        let xpBurst = max(0, sessionXpBurst)
        return HStack(spacing: 0) {
            victoryStatTile(
                asset: "48a2",
                title: "本次专注",
                value: focusDurationDisplay,
                tint: accentBlue,
                width: colW
            )
            victoryStatHairline(height: 52 * s)
            victoryStatTile(
                asset: "f9b",
                title: "经验值增加",
                value: "+\(xpBurst) XP",
                tint: accentBlue,
                width: colW
            )
            victoryStatHairline(height: 52 * s)
            victoryStatTile(
                asset: "983",
                title: "连击加成",
                value: comboLabel,
                tint: ActionVictoryChrome.comboPurple,
                width: colW
            )
        }
        .padding(.vertical, 10 * s)
        .padding(.horizontal, 4 * s)
        .background(
            RoundedRectangle(cornerRadius: cardCorner + 4 * s, style: .continuous)
                .fill(Color.white)
                .shadow(color: panelShadow.0, radius: panelShadow.1, x: panelShadow.2, y: panelShadow.3)
        )
        .overlay {
            RoundedRectangle(cornerRadius: cardCorner + 4 * s, style: .continuous)
                .stroke(Color(red: 0.90, green: 0.92, blue: 0.94), lineWidth: 1)
        }
    }

    private func victoryStatTile(asset: String, title: String, value: String, tint: Color, width: CGFloat) -> some View {
        VStack(spacing: 7 * s) {
            Image(asset)
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: 30 * s, height: 30 * s)
            Text(title)
                .gameFont(.captionBold, scale: s)
                .foregroundStyle(Color(red: 0.26, green: 0.32, blue: 0.40))
                .multilineTextAlignment(.center)
            Text(value)
                .gameFont(.rowTitle, scale: s)
                .foregroundStyle(tint)
                .multilineTextAlignment(.center)
        }
        .frame(width: width)
    }

    private func victoryStatHairline(height: CGFloat) -> some View {
        Rectangle()
            .fill(Color(red: 0.87, green: 0.90, blue: 0.93))
            .frame(width: 1)
            .frame(height: height)
            .padding(.vertical, 4 * s)
    }

    @ViewBuilder
    private var victoryTripleCardsBlock: some View {
        let screenW = UIScreen.main.bounds.width
        /// 三张卡始终同屏并排；收窄单卡宽约 1.48 以降低整页纵向占用。
        let cardW = max(88 * s, (screenW - 48 * s) / 3.48)
        let cardH = cardW * 1.42
        let revealW = victoryRevealedCardWidth(screenW: screenW)
        let revealH = revealW * 1.42

        Group {
            if expandToCenterReveal, let picked = pickedCardIndex {
                VStack(spacing: 10 * s) {
                    victoryRevealedCardChrome(
                        width: revealW,
                        height: revealH,
                        card: victoryFlipCard(slot: picked, width: revealW, height: revealH)
                            .scaleEffect(expandedRevealScale)
                    )
                }
                .frame(maxWidth: .infinity)
                .transition(.opacity.combined(with: .scale(scale: 0.94)))
            } else {
                HStack(spacing: 0) {
                    if pickedCardIndex != nil {
                        Spacer(minLength: 0)
                    }
                    HStack(alignment: .top, spacing: 10 * s) {
                        ForEach(0 ..< 3, id: \.self) { idx in
                            let trioMode = pickedCardIndex == nil
                            let thisPick = pickedCardIndex == idx
                            let colW = trioMode ? cardW : (thisPick ? cardW : 0)
                            let colVisible = trioMode || thisPick

                            VStack(spacing: 8 * s) {
                                Group {
                                    if trioMode {
                                        Button {
                                            revealedLootArtAsset =
                                                Self.victoryRevealedFacePool.randomElement()
                                                ?? Self.victoryRevealedFacePool[0]
                                            onPick(idx)
                                        } label: {
                                            victoryFlipCard(slot: idx, width: cardW, height: cardH)
                                        }
                                        .buttonStyle(.plain)
                                    } else {
                                        victoryFlipCard(slot: idx, width: cardW, height: cardH)
                                            .allowsHitTesting(false)
                                    }
                                }

                                // 卡底文案按设计去除，保留纯卡面三选一。
                            }
                            .frame(width: colW)
                            .clipped()
                            .opacity(colVisible ? 1 : 0)
                        }
                    }
                    if pickedCardIndex != nil {
                        Spacer(minLength: 0)
                    }
                }
                .frame(maxWidth: .infinity)
                .allowsHitTesting(pickedCardIndex == nil)
            }
        }
        /// 另两张列宽收为 0 并淡出；大卡阶段由 expandToCenterReveal 切换。
        .animation(.easeOut(duration: 0.22), value: pickedCardIndex)
        .animation(.spring(response: 0.34, dampingFraction: 0.88), value: expandToCenterReveal)
    }

    /// 翻牌后仅保留轻投影，不叠光效（卡面以素材图为准）。
    private func victoryRevealedCardChrome<CardContent: View>(
        width: CGFloat,
        height: CGFloat,
        card: CardContent
    ) -> some View {
        card
            .shadow(color: Color.black.opacity(0.2), radius: 24 * s, x: 0, y: 14 * s)
    }

    @ViewBuilder
    private func victoryFlipCard(slot: Int, width: CGFloat, height: CGFloat) -> some View {
        let picked = pickedCardIndex == slot
        if picked {
            ZStack {
                victoryCardPlaceholderBack(width: width, height: height)
                    .rotation3DEffect(.degrees(cardFlipAngle), axis: (x: 0, y: 1, z: 0), perspective: 0.52)
                victoryRewardFullBleedFace(width: width, height: height)
                    .rotation3DEffect(.degrees(cardFlipAngle + 180), axis: (x: 0, y: 1, z: 0), perspective: 0.52)
            }
            .frame(width: width, height: height)
            .compositingGroup()
        } else {
            victoryCardPlaceholderBack(width: width, height: height)
                .frame(width: width, height: height)
                .compositingGroup()
        }
    }

    /// 未翻开：纯白卡背 + 「?」（不预先展示奖池插画）。
    private func victoryCardPlaceholderBack(width: CGFloat, height: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: cardCorner, style: .continuous)
        let qSize = Swift.min(width, height) * 0.34
        return ZStack {
            shape.fill(Color.white)
            Text("?")
                .font(.system(size: qSize, weight: .black))
                .foregroundStyle(Color(red: 0.72, green: 0.75, blue: 0.80))
        }
        .frame(width: width, height: height)
        .clipShape(shape)
        .overlay {
            shape.strokeBorder(Color(red: 0.86, green: 0.88, blue: 0.92), lineWidth: 1.6 * s)
        }
        .shadow(color: panelShadow.0, radius: panelShadow.1 - 4, x: 0, y: 6 * s)
    }

    /// 翻开：仅展示抽中的整张素材图（品名由 `victoryMaterialDisplayTitle(forAsset:)` 与「你获得了」区配合，不再叠程序结算字）。
    private func victoryRewardFullBleedFace(width: CGFloat, height: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: cardCorner, style: .continuous)
        let asset = revealedLootArtAsset ?? Self.victoryRevealedFacePool[0]
        return Image(asset)
            .resizable()
            .interpolation(.high)
            .scaledToFill()
            .frame(width: width, height: height)
            .clipShape(shape)
            .allowsHitTesting(false)
    }

    @ViewBuilder
    private var victoryPickupHintBand: some View {
        if pickedCardIndex == nil {
            Text("⭐ 请选择 1 张卡牌，开启今日战利品 ⭐")
                .gameFont(.captionHeavy, scale: s)
                .foregroundStyle(Color(red: 1.0, green: 0.92, blue: 0.42))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        } else if revealedLootArtAsset != nil, let pick = pickedCardIndex {
            let gained = trioLootFootLabels[min(max(0, pick), 2)]
            Text("你获得了：\(gained)")
                .gameFont(.chip, scale: s)
                .foregroundStyle(Color(red: 0.14, green: 0.28, blue: 0.48))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16 * s)
                .padding(.vertical, 12 * s)
                .background(
                    Capsule(style: .continuous)
                        .fill(Color.white)
                        .shadow(color: panelShadow.0.opacity(0.85), radius: 10 * s, y: 3 * s)
                )
                .frame(maxWidth: .infinity)
        }
    }

    private var victoryFooterBlock: some View {
        VStack(spacing: 10 * s) {
            if pickedCardIndex == nil {
                Button(action: onFlipNow) {
                    HStack(spacing: 8 * s) {
                        Image(systemName: "sparkles").gameFont(.subtitle, scale: s)
                        Text("立即翻牌").gameFont(.section, scale: s)
                        Image(systemName: "sparkles").gameFont(.subtitle, scale: s)
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12 * s)
                    .background(
                        Capsule(style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [accentBlue, Color(red: 0.30, green: 0.62, blue: 0.98)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .shadow(color: accentBlue.opacity(0.42), radius: 12 * s, y: 5 * s)
                    )
                }
                .buttonStyle(.plain)

                Button(action: onDefer) {
                    Text("稍后选择")
                        .gameFont(.rowTitle, scale: s)
                        .foregroundStyle(.white.opacity(0.95))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6 * s)
                }
                .buttonStyle(.plain)
            } else {
                Button(action: onClose) {
                    Text("收下奖励 ✦")
                        .gameFont(.section, scale: s)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12 * s)
                        .background(
                            Capsule(style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [accentBlue, Color(red: 0.30, green: 0.62, blue: 0.98)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .shadow(color: accentBlue.opacity(0.45), radius: 12 * s, y: 5 * s)
                        )
                }
                .buttonStyle(.plain)

                Button(action: onClose) {
                    Text("继续前往")
                        .gameFont(.rowTitle, scale: s)
                        .foregroundStyle(.white.opacity(0.94))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8 * s)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct VictoryRewardConfettiOverlay: View {
    let width: CGFloat
    let height: CGFloat
    let scale: CGFloat

    @State private var falling = false

    private let colors: [Color] = [
        Color(red: 1.00, green: 0.80, blue: 0.22),
        Color(red: 0.22, green: 0.62, blue: 1.00),
        Color(red: 0.36, green: 0.92, blue: 0.56),
        Color(red: 1.00, green: 0.38, blue: 0.52),
        Color.white.opacity(0.96),
    ]

    var body: some View {
        ZStack {
            ForEach(0..<56, id: \.self) { index in
                RoundedRectangle(cornerRadius: 1.6 * scale, style: .continuous)
                    .fill(colors[index % colors.count])
                    .frame(
                        width: CGFloat(5 + (index % 4) * 2) * scale,
                        height: CGFloat(10 + (index % 5) * 2) * scale
                    )
                    .rotationEffect(.degrees(falling ? Double((index * 37) % 360) : Double((index * 13) % 180)))
                    .position(
                        x: width * (0.08 + CGFloat((index * 23) % 85) / 100),
                        y: falling
                            ? height * (0.22 + CGFloat((index * 17) % 66) / 100)
                            : height * (-0.08 - CGFloat(index % 8) / 100)
                    )
                    .opacity(falling ? 0.02 : 1)
                    .animation(
                        .easeOut(duration: 2.8 + Double(index % 7) * 0.12)
                            .delay(Double(index % 9) * 0.055),
                        value: falling
                    )
            }
        }
        .frame(width: width, height: height)
        .allowsHitTesting(false)
        .onAppear {
            falling = false
            DispatchQueue.main.async {
                falling = true
            }
        }
    }
}

private struct ActionPromotionChallengePage: View {
    @EnvironmentObject private var gameState: GameState
    @AppStorage("user_display_name_v1") private var displayName: String = "Life OS 用户"

    let scale: CGFloat
    let milestones: [String]
    @Binding var selectedMilestone: String
    @Binding var proofUploaded: Bool
    @Binding var promotionProofToken: String
    let competitiveScore: Int
    let breakthroughFullyUnlocked: Bool
    let scoreConditionReady: Bool
    let milestoneConditionReady: Bool
    let activeDaysConditionReady: Bool
    let dailyPracticeHint: String?
    let rankTitle: String
    let onBack: () -> Void
    let onConfirm: () -> Void

    @State private var showAntiCheatCamera = false
    @State private var showRankDetailFromChallenge = false
    @State private var showingExifWarning = false
    @State private var genericCaptureAlert = false
    @State private var genericCaptureMessage = ""
    #if targetEnvironment(simulator)
    @State private var showSimulatorProofNotice = false
    #endif

    private var s: CGFloat { scale }
    private var inkBrown: Color { Color(red: 0.22, green: 0.17, blue: 0.10) }
    private var cardFill: Color { Color.white.opacity(0.97) }
    private var accentBlue: Color { Color(red: 0.18, green: 0.50, blue: 0.96) }

    private var scoreTarget: Int { promotionPointsRequirement(forRankIndex: gameState.rankIndex) ?? 0 }
    private var activeDaysTarget: Int {
        promotionAccumulatedDaysRequirement(rankConfigs: GameState.rankConfigs, forRankIndex: gameState.rankIndex) ?? 0
    }
    private var milestoneTarget: Int { promotionMilestoneRequirement(forRankIndex: gameState.rankIndex) ?? 0 }

    private var canSubmit: Bool {
        breakthroughFullyUnlocked && !selectedMilestone.isEmpty && proofUploaded
    }

    private var promotionChecklistFooter: String? {
        if !milestoneConditionReady, milestoneTarget > 0 {
            let need = max(0, milestoneTarget - gameState.milestoneCount)
            return "还需完成 \(need) 个里程碑凭证"
        }
        if !activeDaysConditionReady, activeDaysTarget > 0 {
            let need = max(0, activeDaysTarget - gameState.accumulatedActiveDays)
            return "还需累计 \(need) 天活跃专注日"
        }
        if !scoreConditionReady, scoreTarget > 0 {
            let need = max(0, scoreTarget - gameState.competitiveScore)
            return "还需 \(need) 竞技分达标"
        }
        return nil
    }

    private func ensureSelectedMilestoneIfNeeded() {
        guard !milestones.isEmpty else { return }
        if selectedMilestone.isEmpty || !milestones.contains(selectedMilestone) {
            selectedMilestone = milestones[0]
        }
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                // Full-bleed nature background
                Image("0bfde")
                    .resizable()
                    .scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                    .ignoresSafeArea()

                // Scrollable content + fixed submit button
                VStack(spacing: 0) {
                    // Top bar（嵌在外层 ScrollView 时 `geo.safeAreaInsets.top` 常为 0，需与 keyWindow 对齐以免顶进刘海）
                    challengeTopBar(s: s, topInset: max(geo.safeAreaInsets.top, AppSafeAreaInset.keyWindowTop()))

                    // Scrollable cards
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(spacing: 14 * s) {
                            Color.clear.frame(height: 40 * s)
                            verificationCard(s: s)
                            cameraCard(s: s)
                            if let hint = dailyPracticeHint {
                                Text(hint)
                                    .gameFont(.chip, scale: s)
                                    .foregroundStyle(Color(red: 0.92, green: 0.48, blue: 0.12))
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 24 * s)
                            }
                            submitBar(s: s)
                        }
                        .padding(.horizontal, 16 * s)
                        .padding(.top, 10 * s)
                    }
                }
            }
        }
        .ignoresSafeArea(edges: .all)
        .fullScreenCover(isPresented: $showAntiCheatCamera) {
            AntiCheatProofCameraPresenter(
                isPresented: $showAntiCheatCamera,
                displayUserName: displayName,
                competitiveScore: competitiveScore,
                onCaptured: { result in
                    switch result {
                    case .success(let artifact):
                        proofUploaded = true
                        promotionProofToken = artifact.token
                    case .failure(let err as NSError):
                        if err.domain == "AntiCheatCamera", err.code == 0 { return }
                        if err.domain == "AntiCheatExif", err.code == 10 {
                            showingExifWarning = true
                            return
                        }
                        genericCaptureMessage = err.localizedDescription
                        genericCaptureAlert = true
                    case .failure(let err):
                        genericCaptureMessage = err.localizedDescription
                        genericCaptureAlert = true
                    }
                }
            )
        }
        .fullScreenCover(isPresented: $showRankDetailFromChallenge) {
            ActionRankDetailPage(
                scale: scale,
                onBack: { showRankDetailFromChallenge = false },
                onEnterPromotionChallenge: { showRankDetailFromChallenge = false }
            )
            .environmentObject(gameState)
        }
        .alert("图片异常", isPresented: $showingExifWarning) {
            Button("我知道了", role: .cancel) {}
        } message: {
            Text("检测到图片异常，请拍摄真实照片（缺少相机机型/镜头等 EXIF）。")
        }
        .alert("拍摄未完成", isPresented: $genericCaptureAlert) {
            Button("好的", role: .cancel) {}
        } message: {
            Text(genericCaptureMessage)
        }
        #if targetEnvironment(simulator)
        .alert("模拟器环境", isPresented: $showSimulatorProofNotice) {
            Button("好的") { confirmSimulatorStubPromotionProof() }
        } message: {
            Text("检测到运行环境为模拟器，已自动生成模拟凭证")
        }
        #endif
        .onAppear { ensureSelectedMilestoneIfNeeded() }
    }

    #if targetEnvironment(simulator)
    private func confirmSimulatorStubPromotionProof() {
        do {
            let artifact = try SimulatorMilestoneProofFactory.synthesize(
                displayUserName: displayName,
                competitiveScore: competitiveScore
            )
            proofUploaded = true
            promotionProofToken = artifact.token
        } catch {
            genericCaptureMessage = error.localizedDescription
            genericCaptureAlert = true
        }
    }
    #endif

    // MARK: - Top Bar

    @ViewBuilder
    private func challengeTopBar(s: CGFloat, topInset: CGFloat) -> some View {
        HStack(alignment: .center, spacing: 0) {
            // Back button
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .gameFont(.section, scale: s)
                    .foregroundStyle(accentBlue)
                    .frame(width: 44 * s, height: 44 * s)
                    .contentShape(Circle())
                    .background(Circle().fill(Color.white.opacity(0.95)))
                    .shadow(color: .black.opacity(0.13), radius: 5 * s, y: 2 * s)
            }
            .buttonStyle(.plain)

            Spacer()

            // Centered title
            HStack(spacing: 6 * s) {
                leafIcon(s: s, mirror: true)
                Text("晋级挑战")
                    .font(.system(size: max(26, 24 * s), weight: .black))
                    .foregroundStyle(.white)
                    .shadow(color: Color(red: 0.05, green: 0.28, blue: 0.75).opacity(0.7), radius: 0, x: 0, y: 1.5 * s)
                leafIcon(s: s, mirror: false)
            }

            Spacer()

            // Rank badge
            Button { showRankDetailFromChallenge = true } label: {
                HStack(spacing: 5 * s) {
                    Image(systemName: "trophy.fill")
                        .gameFont(.bodyBold, scale: s)
                        .foregroundStyle(Color(red: 0.97, green: 0.80, blue: 0.22))
                    Text(rankTitle)
                        .gameFont(.captionHeavy, scale: s)
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 11 * s)
                .padding(.vertical, 7 * s)
                .background(
                    Capsule(style: .continuous)
                        .fill(Color(red: 0.12, green: 0.40, blue: 0.85).opacity(0.55))
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(Color.white.opacity(0.45), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
        }
        .padding(.top, topInset + 12 * s)
        .padding(.horizontal, 14 * s)
        .padding(.bottom, 10 * s)
    }

    private func leafIcon(s: CGFloat, mirror: Bool) -> some View {
        Image(systemName: "leaf.fill")
            .gameFont(.rowTitle, scale: s)
            .foregroundStyle(Color(red: 0.30, green: 0.82, blue: 0.46))
            .rotationEffect(.degrees(mirror ? -35 : 35))
            .scaleEffect(x: mirror ? -1 : 1, y: 1)
    }

    // MARK: - Verification Card

    private func verificationCard(s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            // Card header
            HStack(spacing: 10 * s) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8 * s, style: .continuous)
                        .fill(Color(red: 0.96, green: 0.91, blue: 0.80))
                        .frame(width: 38 * s, height: 38 * s)
                    Image(systemName: "list.clipboard.fill")
                        .gameFont(.statValue, scale: s)
                        .foregroundStyle(Color(red: 0.48, green: 0.32, blue: 0.14))
                }
                Text("晋升校验")
                    .gameFont(.statValue, scale: s)
                    .foregroundStyle(inkBrown)
                Spacer(minLength: 8 * s)
                Button(action: onBack) {
                    HStack(spacing: 4 * s) {
                        Image(systemName: "chevron.backward")
                            .gameFont(.chip, scale: s)
                        Text("返回")
                            .gameFont(.chip, scale: s)
                    }
                    .foregroundStyle(accentBlue)
                    .padding(.horizontal, 12 * s)
                    .padding(.vertical, 7 * s)
                    .contentShape(Capsule(style: .continuous))
                    .background(
                        Capsule(style: .continuous)
                            .fill(Color(red: 0.90, green: 0.94, blue: 1.0))
                    )
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(accentBlue.opacity(0.35), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
            .padding(.bottom, 14 * s)

            checkRow(s: s, met: scoreConditionReady,
                     title: "竞技分达标：",
                     value: scoreFmt(gameState.competitiveScore, scoreTarget, suffix: ""))
            checkRow(s: s, met: activeDaysConditionReady,
                     title: "累计活跃天数：",
                     value: scoreFmt(gameState.accumulatedActiveDays, activeDaysTarget, suffix: "天"))
            milestoneRow(s: s, met: milestoneConditionReady,
                         current: gameState.milestoneCount, target: milestoneTarget)

            // Dashed divider with star
            dashedDividerWithStar(s: s)
                .padding(.vertical, 10 * s)

            // Footer hint or success
            if let footer = promotionChecklistFooter {
                HStack {
                    Spacer()
                    Text("还需完成 ")
                        .gameFont(.rowTitle, scale: s)
                        .foregroundStyle(inkBrown)
                    + Text("\(needCount(footer))")
                        .gameFont(.section, scale: s)
                        .foregroundStyle(Color(red: 0.92, green: 0.38, blue: 0.10))
                    + Text(" \(needSuffix(footer))")
                        .gameFont(.rowTitle, scale: s)
                        .foregroundStyle(inkBrown)
                    Spacer()
                }
                .padding(.bottom, 6 * s)
            } else {
                HStack {
                    Spacer()
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(Color(red: 0.12, green: 0.68, blue: 0.34))
                    Text("全部条件已达标")
                        .gameFont(.chip, scale: s)
                        .foregroundStyle(Color(red: 0.12, green: 0.68, blue: 0.34))
                    Spacer()
                }
                .gameFont(.chip, scale: s)
                .padding(.bottom, 6 * s)
            }
        }
        .padding(.horizontal, 16 * s)
        .padding(.vertical, 16 * s)
        .background(
            RoundedRectangle(cornerRadius: 20 * s, style: .continuous)
                .fill(cardFill)
        )
        .shadow(color: .black.opacity(0.12), radius: 12 * s, y: 4 * s)
    }

    private func scoreFmt(_ current: Int, _ target: Int, suffix: String) -> String {
        guard target > 0 else { return "\(current)\(suffix)" }
        return "\(current)/\(target)\(suffix)"
    }

    private func needCount(_ footer: String) -> String {
        // Extract leading digit from footer like "还需完成 2 个里程碑凭证"
        let parts = footer.components(separatedBy: " ")
        return parts.first(where: { Int($0) != nil }) ?? "1"
    }

    private func needSuffix(_ footer: String) -> String {
        if footer.contains("里程碑") { return "个里程碑凭证" }
        if footer.contains("活跃") { return "天活跃专注日" }
        if footer.contains("竞技分") { return "竞技分达标" }
        return ""
    }

    private func checkRow(s: CGFloat, met: Bool, title: String, value: String) -> some View {
        HStack(alignment: .center, spacing: 10 * s) {
            checkboxIcon(s: s, met: met)
            Text(title)
                .gameFont(.subtitle, scale: s)
                .foregroundStyle(inkBrown)
            Spacer(minLength: 4)
            Text(value)
                .gameFont(.subtitle, scale: s)
                .foregroundStyle(met ? Color(red: 0.10, green: 0.62, blue: 0.28) : Color(red: 0.92, green: 0.48, blue: 0.12))
        }
        .padding(.vertical, 5 * s)
    }

    private func milestoneRow(s: CGFloat, met: Bool, current: Int, target: Int) -> some View {
        HStack(alignment: .center, spacing: 10 * s) {
            checkboxIcon(s: s, met: met)
            Text("里程碑数达标：")
                .gameFont(.subtitle, scale: s)
                .foregroundStyle(inkBrown)
            Spacer(minLength: 4)
            HStack(spacing: 0) {
                Text("\(current)")
                    .foregroundStyle(met ? Color(red: 0.10, green: 0.62, blue: 0.28) : Color(red: 0.92, green: 0.48, blue: 0.12))
                Text("/\(target)个")
                    .foregroundStyle(inkBrown)
            }
            .gameFont(.subtitle, scale: s)
        }
        .padding(.vertical, 5 * s)
    }

    private func checkboxIcon(s: CGFloat, met: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 5 * s, style: .continuous)
                .fill(met ? Color(red: 0.10, green: 0.68, blue: 0.28) : Color(red: 0.88, green: 0.88, blue: 0.88))
                .frame(width: 22 * s, height: 22 * s)
            if met {
                Image(systemName: "checkmark")
                    .gameFont(.body, scale: s)
                    .foregroundStyle(.white)
            }
        }
    }

    @ViewBuilder
    private func dashedDividerWithStar(s: CGFloat) -> some View {
        ZStack(alignment: .center) {
            Canvas { ctx, size in
                var path = Path()
                path.move(to: CGPoint(x: 0, y: size.height / 2))
                path.addLine(to: CGPoint(x: size.width, y: size.height / 2))
                ctx.stroke(path, with: .color(.black.opacity(0.14)),
                           style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
            }
            .frame(height: 12 * s)

            Image(systemName: "star.fill")
                .gameFont(.micro, scale: s)
                .foregroundStyle(Color(red: 0.95, green: 0.80, blue: 0.28))
                .padding(.horizontal, 8 * s)
                .background(cardFill)
        }
    }

    // MARK: - Camera Card

    private func cameraCard(s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            // Card header
            HStack(spacing: 10 * s) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8 * s, style: .continuous)
                        .fill(Color(red: 0.88, green: 0.94, blue: 1.0))
                        .frame(width: 38 * s, height: 38 * s)
                    Image(systemName: "camera.viewfinder")
                        .gameFont(.statValue, scale: s)
                        .foregroundStyle(accentBlue)
                }
                Text("防伪凭证拍摄")
                    .gameFont(.statValue, scale: s)
                    .foregroundStyle(inkBrown)
                Spacer()
                Image(systemName: "leaf.fill")
                    .gameFont(.chip, scale: s)
                    .foregroundStyle(Color(red: 0.28, green: 0.72, blue: 0.38).opacity(0.75))
            }
            .padding(.bottom, 14 * s)

            // Viewfinder area
            viewfinderArea(s: s)
                .frame(height: 190 * s)
                .clipped()

            // Selected credential line
            HStack(alignment: .top, spacing: 5 * s) {
                Image(systemName: "leaf.fill")
                    .gameFont(.captionBold, scale: s)
                    .foregroundStyle(Color(red: 0.24, green: 0.68, blue: 0.34))
                    .padding(.top, 1.5 * s)
                Text(credentialSummary)
                    .gameFont(.hint, scale: s)
                    .foregroundStyle(inkBrown.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 12 * s)
            .padding(.bottom, 10 * s)

            // Action buttons
            HStack(spacing: 10 * s) {
                Button {
                    genericCaptureAlert = false
                    showingExifWarning = false
                    #if targetEnvironment(simulator)
                    showSimulatorProofNotice = true
                    #else
                    showAntiCheatCamera = true
                    #endif
                } label: {
                    HStack(spacing: 7 * s) {
                        Image(systemName: "camera.fill")
                        Text("拍照上传")
                    }
                    .gameFont(.rowTitle, scale: s)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13 * s)
                    .background(
                        RoundedRectangle(cornerRadius: 13 * s, style: .continuous)
                            .fill(accentBlue)
                    )
                    .shadow(color: accentBlue.opacity(0.38), radius: 7 * s, y: 3 * s)
                }
                .buttonStyle(.borderless)

                Button {} label: {
                    HStack(spacing: 7 * s) {
                        Image(systemName: "photo.on.rectangle.angled")
                        Text("从相册选择 (禁用)")
                    }
                    .gameFont(.body, scale: s)
                    .foregroundStyle(Color(red: 0.60, green: 0.60, blue: 0.60))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13 * s)
                    .background(
                        RoundedRectangle(cornerRadius: 13 * s, style: .continuous)
                            .fill(Color(red: 0.90, green: 0.90, blue: 0.90))
                    )
                }
                .buttonStyle(.plain)
                .disabled(true)
            }

            if proofUploaded, !promotionProofToken.isEmpty {
                Text("防伪编码：\(promotionProofToken)")
                    .font(.system(size: 10 * s, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .padding(.top, 8 * s)
            }
        }
        .padding(16 * s)
        .background(
            RoundedRectangle(cornerRadius: 20 * s, style: .continuous)
                .fill(cardFill)
        )
        .shadow(color: .black.opacity(0.12), radius: 12 * s, y: 4 * s)
    }

    private var credentialSummary: String {
        if milestones.isEmpty {
            return selectedMilestone.isEmpty ? "已选凭证：尚未配置凭证项" : "已选凭证：\(selectedMilestone)"
        }
        return "已选凭证：" + milestones.joined(separator: " · ")
    }

    private func viewfinderArea(s: CGFloat) -> some View {
        ZStack {
            // Sky-blue cloud background
            RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.82, green: 0.92, blue: 1.0),
                            Color(red: 0.90, green: 0.96, blue: 1.0)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // Subtle scene overlay
            Image("0bfde")
                .resizable()
                .scaledToFill()
                .opacity(0.08)
                .clipShape(RoundedRectangle(cornerRadius: 14 * s, style: .continuous))

            // Text instructions
            VStack(spacing: 7 * s) {
                Text(proofUploaded ? "已上传防伪凭证 ✓" : "相机取景框区域")
                    .gameFont(.subtitle, scale: s)
                Text("仅限实时拍摄 | 自动时间水印")
                    .gameFont(.hint, scale: s)
                Text("禁止截图 / 伪造图片")
                    .gameFont(.hint, scale: s)
            }
            .foregroundStyle(Color(red: 0.12, green: 0.42, blue: 0.85))
            .multilineTextAlignment(.center)

            // Corner brackets
            viewfinderBrackets(s: s)
        }
    }

    private func viewfinderBrackets(s: CGFloat) -> some View {
        let w: CGFloat = 24 * s
        let t: CGFloat = 2.8 * s
        let c = Color(red: 0.15, green: 0.44, blue: 0.90)
        return VStack(spacing: 0) {
            HStack(spacing: 0) {
                bracketShape(c: c, w: w, t: t)
                Spacer()
                bracketShape(c: c, w: w, t: t)
                    .rotationEffect(.degrees(90))
            }
            Spacer()
            HStack(spacing: 0) {
                bracketShape(c: c, w: w, t: t)
                    .rotationEffect(.degrees(-90))
                Spacer()
                bracketShape(c: c, w: w, t: t)
                    .rotationEffect(.degrees(180))
            }
        }
        .padding(14 * s)
        .allowsHitTesting(false)
    }

    private func bracketShape(c: Color, w: CGFloat, t: CGFloat) -> some View {
        Path { p in
            p.move(to: CGPoint(x: 0, y: w))
            p.addLine(to: CGPoint(x: 0, y: 0))
            p.addLine(to: CGPoint(x: w, y: 0))
        }
        .stroke(c, style: StrokeStyle(lineWidth: t, lineCap: .round, lineJoin: .round))
        .frame(width: w, height: w)
    }

    // MARK: - Submit Bar

    private func submitBar(s: CGFloat) -> some View {
        Button {
            onConfirm()
        } label: {
            HStack(spacing: 10 * s) {
                Image(systemName: "sparkles")
                    .gameFont(.chip, scale: s)
                Text("确认提交")
                    .gameFont(.statValue, scale: s)
                Image(systemName: "sparkles")
                    .gameFont(.chip, scale: s)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17 * s)
            .background(
                Capsule(style: .continuous)
                    .fill(
                        canSubmit
                        ? LinearGradient(
                            colors: [Color(red: 0.25, green: 0.58, blue: 0.98),
                                     Color(red: 0.12, green: 0.38, blue: 0.88)],
                            startPoint: .topLeading, endPoint: .bottomTrailing)
                        : LinearGradient(
                            colors: [Color.gray.opacity(0.55), Color.gray.opacity(0.45)],
                            startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
            )
            .shadow(
                color: canSubmit ? Color(red: 0.18, green: 0.42, blue: 0.90).opacity(0.45) : Color.clear,
                radius: 12 * s, y: 4 * s
            )
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 4 * s)
        .padding(.top, 2 * s)
        .padding(.bottom, 24 * s)
    }
}

private struct ActionPromotionCelebratePage: View {
    @EnvironmentObject private var gameState: GameState
    let scale: CGFloat
    let promotedToRankIndex: Int
    let fromRankIndex: Int
    let fromRankTitle: String
    let newRankTitle: String
    let fromRankAsset: String
    let toRankAsset: String
    let scoreBefore: Int
    let scoreGain: Int
    let scoreTarget: Int
    let coinReward: Int
    let chestRewardCount: Int
    let chestRewardTitle: String
    let assetReward: Int
    let onClose: () -> Void
    @State private var playConfetti = false
    @State private var showPromotionPoster = false

    private let refW: CGFloat = 486
    private let refH: CGFloat = 1024

    private var resolvedToRankIndex: Int {
        min(max(fromRankIndex + 1, promotedToRankIndex), totalRankLevels() - 1)
    }
    private var displayReward: RankPromotionReward {
        promotionReward(forTargetRankIndex: resolvedToRankIndex)
    }
    private var abilityBeforeRequirement: RankPromotionAbilityRequirement {
        rankPromotionAbilityRequirement(forRankIndex: fromRankIndex)
    }
    private var abilityAfterRequirement: RankPromotionAbilityRequirement {
        rankPromotionAbilityRequirement(forRankIndex: resolvedToRankIndex)
    }
    private var focusAfter: Int { abilityAfterRequirement.focusMinutes }
    private var focusBefore: Int { abilityBeforeRequirement.focusMinutes }
    private var monstersAfter: Int { abilityAfterRequirement.monsters }
    private var monstersBefore: Int { abilityBeforeRequirement.monsters }
    private var gatesAfter: Int { abilityAfterRequirement.gates }
    private var gatesBefore: Int { abilityBeforeRequirement.gates }

    /// 段位提升卡片专用：大段晋升离开「卡点」视为该段 **满星**；进入新大段第一小段为 **零星**（三颗均未点亮）。
    private var promotionCelebrateCompareLitStarsBefore: Int { 3 }
    private var promotionCelebrateCompareLitStarsAfter: Int { rankSubTierLitStarCount(forRankIndex: resolvedToRankIndex) }
    private var focusProgress: CGFloat { 1 }
    private var monstersProgress: CGFloat { 1 }
    private var gatesProgress: CGFloat { 1 }

    var body: some View {
        let screenW = UIScreen.main.bounds.width
        let screenH = UIScreen.main.bounds.height
        let s = min(screenW / refW, screenH / refH)
        let ox = (screenW - refW * s) / 2
        let oy = (screenH - refH * s) / 2

        ZStack(alignment: .topLeading) {
            promotionBackdrop(screenW: screenW, screenH: screenH)

            promotionContent(s: s)
                .frame(width: refW * s, height: refH * s)
                .offset(x: ox, y: oy)

            PromotionConfettiOverlay(scale: s, animate: playConfetti)
                .frame(width: screenW, height: screenH)
                .allowsHitTesting(false)
        }
        .frame(width: screenW, height: screenH)
        .ignoresSafeArea()
        .onAppear {
            ActionCrystalRewardSFX.playRankPromotionCelebration()
            playConfetti = true
        }
        .fullScreenCover(isPresented: $showPromotionPoster) {
            RankPromotionPosterView(
                newRankTitle: rankDisplay(forRankIndex: resolvedToRankIndex).title,
                rankBadgeAsset: rankBadgeAsset(forRankIndex: resolvedToRankIndex)
            )
                .environmentObject(gameState)
        }
    }

    private func promotionBackdrop(screenW: CGFloat, screenH: CGFloat) -> some View {
        Image("0bfde")
            .interpolation(.high)
            .antialiased(true)
            .resizable()
            .scaledToFill()
        .frame(width: screenW, height: screenH)
        .clipped()
        .ignoresSafeArea()
    }

    private func mountainLayer(screenW: CGFloat, screenH: CGFloat) -> some View {
        ZStack {
            MountainShape()
                .fill(LinearGradient(colors: [Color.white.opacity(0.96), Color(red: 0.62, green: 0.82, blue: 0.92).opacity(0.72)], startPoint: .top, endPoint: .bottom))
                .frame(width: screenW * 0.56, height: screenH * 0.22)
                .position(x: screenW * 0.80, y: screenH * 0.34)
            MountainShape()
                .fill(LinearGradient(colors: [Color.white.opacity(0.86), Color(red: 0.52, green: 0.74, blue: 0.86).opacity(0.62)], startPoint: .top, endPoint: .bottom))
                .frame(width: screenW * 0.48, height: screenH * 0.18)
                .position(x: screenW * 0.15, y: screenH * 0.37)
        }
    }

    private func promotionContent(s: CGFloat) -> some View {
        let safeTop = AppSafeAreaInset.keyWindowTop()
        return ZStack(alignment: .topLeading) {
            Button(action: onClose) {
                HStack(spacing: 4 * s) {
                    Image(systemName: "chevron.left")
                        .gameFont(.section, scale: s)
                    Text("返回")
                        .gameFont(.chip, scale: s)
                }
                .foregroundStyle(Color(red: 0.10, green: 0.36, blue: 0.74))
                .padding(.horizontal, 12 * s)
                .frame(height: 38 * s)
                .background(Capsule().fill(Color.white.opacity(0.95)))
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.85), lineWidth: 1.2 * s))
            }
            .buttonStyle(.plain)
            .position(x: 52 * s, y: safeTop + 34 * s)

            topBrandRow(s: s)
                .position(x: 243 * s, y: 42 * s)

            titleBlock(s: s)
                .position(x: 250 * s, y: 126 * s)

            mainCard(s: s)
                .position(x: 243 * s, y: 508 * s)

            Button {
                showPromotionPoster = true
            } label: {
                HStack(spacing: 10 * s) {
                    Image(systemName: "square.and.arrow.up")
                        .gameFont(.statValue, scale: s)
                    Text("一键分享")
                        .font(.system(size: 25 * s, weight: .black))
                }
                .foregroundStyle(.white)
                .frame(width: 288 * s, height: 58 * s)
                .background(
                    Capsule()
                        .fill(LinearGradient(colors: [Color(red: 1.0, green: 0.78, blue: 0.12), Color(red: 0.95, green: 0.56, blue: 0.05)], startPoint: .top, endPoint: .bottom))
                )
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.72), lineWidth: 1.4 * s))
                .shadow(color: Color.orange.opacity(0.42), radius: 9 * s, y: 4 * s)
            }
            .buttonStyle(.plain)
            .position(x: 243 * s, y: 864 * s)
        }
    }

    private func topBrandRow(s: CGFloat) -> some View {
        HStack(alignment: .top) {
            HStack(spacing: 7 * s) {
                fwShield(s: s, side: 31)
                Text("FOCUS WARRIOR")
                    .gameFont(.chip, scale: s)
                    .foregroundStyle(Color(red: 0.10, green: 0.34, blue: 0.73))
                Text("//")
                    .gameFont(.chip, scale: s)
                    .foregroundStyle(Color(red: 0.10, green: 0.34, blue: 0.73).opacity(0.65))
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 1 * s) {
                Text("STAY FOCUSED")
                Text("KEEP LEVELING UP")
            }
            .font(.system(size: 8 * s, weight: .black))
            .foregroundStyle(Color(red: 0.10, green: 0.25, blue: 0.54))
            Image(systemName: "star.fill")
                .gameFont(.captionHeavy, scale: s)
                .foregroundStyle(Color(red: 1.0, green: 0.80, blue: 0.12))
                .frame(width: 22 * s, height: 22 * s)
                .background(RoundedRectangle(cornerRadius: 4 * s).fill(Color(red: 0.12, green: 0.50, blue: 0.92)))
        }
        .frame(width: 426 * s, height: 34 * s)
    }

    private func titleBlock(s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 5 * s) {
            Text("段位提升")
                .font(.system(size: 40 * s, weight: .black))
                .foregroundStyle(.white)
                .shadow(color: Color(red: 0.07, green: 0.35, blue: 0.80).opacity(0.95), radius: 0, x: 3 * s, y: 5 * s)
            Text("RANK UPGRADED")
                .gameFont(.micro, scale: s)
                .tracking(3.5 * s)
                .foregroundStyle(Color(red: 0.14, green: 0.35, blue: 0.76))
            HStack(alignment: .center, spacing: 8 * s) {
                Text("恭喜！你已晋升至")
                    .gameFont(.rowTitle, scale: s)
                    .foregroundStyle(Color(red: 0.10, green: 0.18, blue: 0.32))
                HStack(spacing: 3 * s) {
                    Image(systemName: "laurel.leading")
                    Text(rankDisplay(forRankIndex: resolvedToRankIndex).title)
                    Image(systemName: "laurel.trailing")
                }
                .gameFont(.heroLarge, scale: s)
                .foregroundStyle(LinearGradient(colors: [Color.white, Color(red: 1.0, green: 0.79, blue: 0.08)], startPoint: .top, endPoint: .bottom))
                .shadow(color: Color.orange.opacity(0.3), radius: 2 * s, y: 2 * s)
            }
            .padding(.top, 6 * s)
        }
        .frame(width: 356 * s, alignment: .leading)
    }

    private func mainCard(s: CGFloat) -> some View {
        VStack(spacing: 0) {
            rankCompareSection(s: s)
                .frame(height: 236 * s)
            Divider().opacity(0.32)
            rewardsSection(s: s)
                .frame(height: 156 * s)
            Divider().opacity(0.32)
            abilitySection(s: s)
                .frame(height: 180 * s)
        }
        .frame(width: 390 * s, height: 572 * s)
        .padding(.horizontal, 18 * s)
        .padding(.vertical, 14 * s)
        .background(RoundedRectangle(cornerRadius: 28 * s, style: .continuous).fill(Color.white.opacity(0.92)))
        .overlay(RoundedRectangle(cornerRadius: 28 * s, style: .continuous).strokeBorder(Color.white.opacity(0.70), lineWidth: 1.4 * s))
        .shadow(color: Color(red: 0.20, green: 0.45, blue: 0.20).opacity(0.12), radius: 16 * s, y: 6 * s)
    }

    private func rankCompareSection(s: CGFloat) -> some View {
        HStack(spacing: 14 * s) {
            rankColumn(
                title: "晋升前",
                asset: rankBadgeAsset(forRankIndex: fromRankIndex),
                name: rankDisplay(forRankIndex: fromRankIndex).title,
                stars: promotionCelebrateCompareLitStarsBefore,
                badgeSide: 96,
                s: s
            )
            Text("»")
                .font(.system(size: 46 * s, weight: .black))
                .foregroundStyle(Color(red: 0.28, green: 0.65, blue: 0.96).opacity(0.52))
            rankColumn(
                title: "晋升后",
                asset: rankBadgeAsset(forRankIndex: resolvedToRankIndex),
                name: rankDisplay(forRankIndex: resolvedToRankIndex).title,
                stars: promotionCelebrateCompareLitStarsAfter,
                badgeSide: 96,
                s: s
            )
        }
    }

    private func rankColumn(title: String, asset: String, name: String, stars: Int, badgeSide: CGFloat, s: CGFloat) -> some View {
        VStack(spacing: 10 * s) {
            Text(title)
                .gameFont(.section, scale: s)
                .foregroundStyle(Color(red: 0.45, green: 0.47, blue: 0.52))
            Image(asset)
                .renderingMode(.original)
                .resizable()
                .scaledToFit()
                .frame(width: badgeSide * s * 1.12, height: badgeSide * s * 1.12)
            Text(name)
                .gameFont(.statValue, scale: s)
                .foregroundStyle(Color(red: 0.18, green: 0.20, blue: 0.24))
            HStack(spacing: 2 * s) {
                ForEach(0..<3, id: \.self) { idx in
                    Image(systemName: "star.fill")
                        .gameFont(.subtitle, scale: s)
                        .foregroundStyle(idx < stars ? Color(red: 1.0, green: 0.73, blue: 0.10) : Color.gray.opacity(0.28))
                }
            }
        }
        .frame(width: 134 * s)
    }

    private func rewardsSection(s: CGFloat) -> some View {
        VStack(spacing: 7 * s) {
            sectionTitle("段位提升奖励", s: s)
            HStack(spacing: 25 * s) {
                rewardItem(asset: "628", title: "金币", value: "+\(displayReward.goldCoins)", s: s)
                rewardItem(asset: "65e7", title: displayReward.chestTitle, value: "x\(displayReward.chestCount)", s: s)
                rewardItem(asset: "06ce", title: "身价奖励", value: "+\(displayReward.assetValue)", s: s)
            }
        }
    }

    private func rewardItem(asset: String, title: String, value: String, s: CGFloat) -> some View {
        VStack(spacing: 7 * s) {
            Image(asset)
                .renderingMode(.original)
                .resizable()
                .scaledToFit()
                .frame(width: 62 * s * (asset == "65e7" ? 1.1 : 1.0), height: 62 * s * (asset == "65e7" ? 1.1 : 1.0))
            Text(title)
                .gameFont(.chip, scale: s)
                .foregroundStyle(Color(red: 0.24, green: 0.33, blue: 0.46))
            Text(value)
                .gameFont(.section, scale: s)
                .foregroundStyle(Color(red: 0.05, green: 0.42, blue: 0.70))
        }
        .frame(width: 92 * s)
    }

    private func abilitySection(s: CGFloat) -> some View {
        VStack(spacing: 8 * s) {
            sectionTitle("能力提升", s: s)
            abilityRow(icon: "scope", title: "专注时长", before: "\(focusBefore)分钟", after: "\(focusAfter)分钟", progress: focusProgress, s: s)
            abilityRow(icon: "ant.fill", title: "驯服怪兽", before: "\(monstersBefore)只", after: "\(monstersAfter)只", progress: monstersProgress, s: s)
            abilityRow(icon: "flag.fill", title: "攻占领地", before: "\(gatesBefore)个", after: "\(gatesAfter)个", progress: gatesProgress, s: s)
            Text("每一次专注，都是通往更强的自己！")
                .gameFont(.chip, scale: s)
                .foregroundStyle(Color(red: 0.08, green: 0.45, blue: 0.83))
                .padding(.top, 4 * s)
        }
    }

    private func abilityRow(icon: String, title: String, before: String, after: String, progress: CGFloat, s: CGFloat) -> some View {
        HStack(spacing: 9 * s) {
            Image(systemName: icon)
                .gameFont(.section, scale: s)
                .foregroundStyle(Color(red: 0.08, green: 0.44, blue: 0.80))
                .frame(width: 28 * s)
            Text(title)
                .gameFont(.captionHeavy, scale: s)
                .foregroundStyle(Color(red: 0.25, green: 0.34, blue: 0.44))
                .frame(width: 78 * s, alignment: .leading)
            VStack(spacing: 5 * s) {
                HStack {
                    Text(before)
                        .gameFont(.chip, scale: s)
                        .foregroundStyle(Color(red: 0.43, green: 0.45, blue: 0.50))
                    Text("»")
                        .gameFont(.section, scale: s)
                        .foregroundStyle(Color(red: 0.40, green: 0.65, blue: 0.86).opacity(0.50))
                    Text(after)
                        .gameFont(.chip, scale: s)
                        .foregroundStyle(Color(red: 0.08, green: 0.62, blue: 0.33))
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color(red: 0.84, green: 0.90, blue: 0.94))
                        Capsule()
                            .fill(LinearGradient(colors: [Color(red: 0.06, green: 0.45, blue: 0.86), Color(red: 0.33, green: 0.86, blue: 0.48)], startPoint: .leading, endPoint: .trailing))
                            .frame(width: geo.size.width * progress)
                    }
                }
                .frame(height: 6 * s)
            }
        }
    }

    private func sectionTitle(_ title: String, s: CGFloat) -> some View {
        HStack(spacing: 6 * s) {
            Image(systemName: "chevron.right")
            Text(title)
            Image(systemName: "leaf.fill")
        }
        .gameFont(.subtitle, scale: s)
        .foregroundStyle(Color(red: 0.10, green: 0.39, blue: 0.76))
    }

    private func fwShield(s: CGFloat, side: CGFloat) -> some View {
        ZStack {
            Image(systemName: "shield.fill")
                .font(.system(size: side * s, weight: .bold))
                .foregroundStyle(Color(red: 0.14, green: 0.45, blue: 0.88))
            Text("W")
                .font(.system(size: side * 0.44 * s, weight: .black))
                .foregroundStyle(.white)
                .offset(y: -0.5 * s)
        }
    }

    private func majorOnly(_ title: String) -> String {
        title.components(separatedBy: " ").first ?? title
    }

    private func promoTopBtn(_ system: String) -> some View {
        Image(systemName: system)
            .gameFont(.subtitle, scale: scale)
            .foregroundStyle(Color(red: 0.47, green: 0.34, blue: 0.12))
            .frame(width: 42 * scale, height: 42 * scale)
            .background(Circle().fill(Color.white.opacity(0.92)))
    }
}

private struct CloudShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addEllipse(in: CGRect(x: rect.minX + rect.width * 0.02, y: rect.minY + rect.height * 0.40, width: rect.width * 0.30, height: rect.height * 0.42))
        path.addEllipse(in: CGRect(x: rect.minX + rect.width * 0.18, y: rect.minY + rect.height * 0.16, width: rect.width * 0.38, height: rect.height * 0.58))
        path.addEllipse(in: CGRect(x: rect.minX + rect.width * 0.44, y: rect.minY + rect.height * 0.28, width: rect.width * 0.34, height: rect.height * 0.48))
        path.addRoundedRect(in: CGRect(x: rect.minX + rect.width * 0.08, y: rect.minY + rect.height * 0.48, width: rect.width * 0.80, height: rect.height * 0.34), cornerSize: CGSize(width: rect.height * 0.18, height: rect.height * 0.18))
        return path
    }
}

private struct MountainShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.28, y: rect.minY + rect.height * 0.38))
        path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.42, y: rect.minY + rect.height * 0.58))
        path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.62, y: rect.minY + rect.height * 0.18))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

private struct PromotionHillShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.32))
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.18),
            control1: CGPoint(x: rect.minX + rect.width * 0.30, y: rect.minY + rect.height * 0.02),
            control2: CGPoint(x: rect.minX + rect.width * 0.72, y: rect.minY + rect.height * 0.40)
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

private struct PromotionConfettiOverlay: View {
    let scale: CGFloat
    let animate: Bool
    private let colors: [Color] = [
        Color(red: 0.96, green: 0.31, blue: 0.38),
        Color(red: 0.18, green: 0.73, blue: 0.43),
        Color(red: 0.27, green: 0.58, blue: 0.96),
        Color(red: 0.98, green: 0.82, blue: 0.23),
        Color(red: 0.66, green: 0.46, blue: 0.94)
    ]

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(0..<28, id: \.self) { idx in
                    let baseX = geo.size.width * (CGFloat((idx * 37) % 100) / 100.0)
                    let drift = CGFloat(((idx * 19) % 11) - 5) * 6 * scale
                    let duration = 2.4 + Double(idx % 7) * 0.25
                    let delay = Double(idx % 9) * 0.08
                    RoundedRectangle(cornerRadius: 2 * scale, style: .continuous)
                        .fill(colors[idx % colors.count])
                        .frame(width: 7 * scale, height: (idx % 2 == 0 ? 14 : 10) * scale)
                        .rotationEffect(.degrees(Double((idx * 27) % 360)))
                        .position(
                            x: baseX + (animate ? drift : -drift),
                            y: animate ? geo.size.height + 30 * scale : -30 * scale
                        )
                        .opacity(0.95)
                        .animation(.linear(duration: duration).repeatForever(autoreverses: false).delay(delay), value: animate)
                }
            }
        }
    }
}

/// 等级系统说明页：底板 `bce6bbf1`，规则插画 `b6`；收起时隐藏「等级列表」整块；展开后显示履历表与「当前进阶」行。
private struct ActionLevelSystemPage: View {
    @EnvironmentObject private var gameState: GameState
    let scale: CGFloat
    let onBack: () -> Void

    /// false：仅表格内显示历史已达成等级；true：附带规则插画、表格末行「当前 Lv→下一级」、底部提示。
    @State private var levelListExpanded = false

    private enum LVS {
        static let primaryBlue = Color(red: 0.290, green: 0.565, blue: 0.886)
        static let headlineBlue = Color(red: 0.18, green: 0.42, blue: 0.82)
        static let limeGreenTop = Color(red: 126 / 255, green: 211 / 255, blue: 33 / 255)
        static let limeGreenBot = Color(red: 100 / 255, green: 178 / 255, blue: 24 / 255)
        static let cardCream = Color(red: 1.0, green: 0.982, blue: 0.945)
        static let beigeRow = Color(red: 1.0, green: 0.962, blue: 0.90)
        static let milestoneYellow = Color(red: 1.0, green: 0.98, blue: 0.82)
        static let chromeFill = Color(red: 1.0, green: 0.96, blue: 0.88)
        static let brownIcon = Color(red: 0.42, green: 0.30, blue: 0.16)
    }

    private var needForNext: Int { xpRequiredForNextLevel(level: gameState.level) }
    private var curXP: Int { max(0, gameState.xp) }
    private var remainingToNext: Int { max(0, needForNext - curXP) }
    private var nextLv: Int { gameState.level + 1 }
    private var barFrac: CGFloat {
        CGFloat(min(1, max(0, Double(curXP) / Double(max(1, needForNext)))))
    }

    /// 历史行：`from ∈ 1..<level`，表示升级到该 `from+1` 级所需 XP（已全部完成）。
    private var historicalFromLevels: [Int] {
        guard gameState.level > 1 else { return [] }
        return Array(1..<(gameState.level))
    }

    private var shareText: String {
        "我在 Life OS 当前 Lv.\(gameState.level)，进度 \(Self.fmtThousands(curXP))/\(Self.fmtThousands(needForNext)) XP，距离 Lv.\(nextLv) 还差 \(Self.fmtThousands(remainingToNext)) XP。"
    }

    private var levelMilestoneRewardRows: [(level: Int, reward: Int)] {
        [(10, 1_000), (20, 2_000), (50, 5_000), (80, 10_000)]
    }

    var body: some View {
        let topPad = AppSafeAreaInset.keyWindowTop()
        let screenW = UIScreen.main.bounds.width
        let screenH = UIScreen.main.bounds.height
        ZStack {
            LevelPromotionSceneBackdrop(screenWidth: screenW, screenHeight: screenH)

            VStack(spacing: 0) {
                topChrome(topPad: topPad)

                headerTitles
                    .padding(.top, 0)

                ScrollViewReader { proxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        mainCard
                            .padding(.horizontal, 16 * scale)
                            .padding(.top, levelListExpanded ? (2 * scale) : (34 * scale))
                            .padding(.bottom, AppSafeAreaInset.keyWindowBottom() + 26 * scale)
                    }
                    .onAppear {
                        scrollLevelTable(proxy: proxy, toCurrentTier: levelListExpanded)
                    }
                    .onChange(of: gameState.level) { _, _ in
                        scrollLevelTable(proxy: proxy, toCurrentTier: levelListExpanded)
                    }
                    .onChange(of: levelListExpanded) { _, expanded in
                        scrollLevelTable(proxy: proxy, toCurrentTier: expanded)
                    }
                }
            }
        }
    }

    private func scrollLevelTable(proxy: ScrollViewProxy, toCurrentTier expanded: Bool) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
            withAnimation(.easeInOut(duration: 0.45)) {
                if expanded {
                    proxy.scrollTo(gameState.level, anchor: .center)
                } else {
                    proxy.scrollTo("levelCompactAnchor", anchor: .top)
                }
            }
        }
    }

    private func topChrome(topPad: CGFloat) -> some View {
        HStack {
            Button(action: onBack) {
                chromeBadge {
                    Image(systemName: "chevron.left")
                        .gameFont(.section, scale: scale)
                }
            }
            .buttonStyle(.plain)
            Spacer()
            ShareLink(item: shareText) {
                HStack(spacing: 8 * scale) {
                    Image(systemName: "square.and.arrow.up")
                        .gameFont(.chip, scale: scale)
                    Text("一键分享")
                        .gameFont(.chip, scale: scale)
                }
                .foregroundStyle(LVS.brownIcon)
                .padding(.horizontal, 14 * scale)
                .frame(height: 44 * scale)
                .background(Capsule().fill(LVS.chromeFill.opacity(0.96)))
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.88), lineWidth: 1.2))
                .shadow(color: Color.black.opacity(0.13), radius: 6 * scale, y: 2 * scale)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 18 * scale)
        .padding(.top, topPad + 6 * scale)
    }

    @ViewBuilder
    private func chromeBadge<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .foregroundStyle(LVS.brownIcon)
            .frame(width: 44 * scale, height: 44 * scale)
            .background(Circle().fill(LVS.chromeFill.opacity(0.96)))
            .overlay(Circle().strokeBorder(Color.white.opacity(0.88), lineWidth: 1.2))
            .shadow(color: Color.black.opacity(0.13), radius: 6 * scale, y: 2 * scale)
    }

    private var headerTitles: some View {
        Color.clear
            .frame(height: 0)
    }

    private var mainCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            if levelListExpanded {
                rulesAndDecoration
                    .padding(.bottom, 22 * scale)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            statusHero
                .padding(.bottom, 18 * scale)
                .id("levelCompactAnchor")

            progressCapsuleHero
                .padding(.bottom, levelListExpanded ? 18 * scale : 10 * scale)

            milestoneRewardOverview
                .padding(.bottom, 12 * scale)

            listExpandToggleRow
                .padding(.bottom, levelListExpanded ? 14 * scale : 10 * scale)

            if levelListExpanded {
                leafSectionTitle("等级列表")
                    .padding(.bottom, 10 * scale)
                    .id("lvTableTop")

                levelTableBlock
                    .transition(.opacity.combined(with: .move(edge: .bottom)))

                footerTip
                    .padding(.top, 16 * scale)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .padding(22 * scale)
        .padding(.bottom, 4 * scale)
        .animation(.spring(response: 0.42, dampingFraction: 0.84), value: levelListExpanded)
        .background {
            RoundedRectangle(cornerRadius: 34 * scale, style: .continuous)
                .fill(LVS.cardCream.opacity(0.982))
                .shadow(color: Color.black.opacity(0.10), radius: 26 * scale, y: 15 * scale)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 34 * scale, style: .continuous)
                .strokeBorder(Color.white.opacity(0.93), lineWidth: 2.2 * scale)
                .allowsHitTesting(false)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 34 * scale, style: .continuous)
                .strokeBorder(Color.black.opacity(0.04), lineWidth: 1)
                .blendMode(.multiply)
                .allowsHitTesting(false)
        }
    }

    private var rulesAndDecoration: some View {
        HStack(alignment: .center, spacing: 12 * scale) {
            VStack(alignment: .leading, spacing: 9 * scale) {
                Text("等级系统")
                    .font(.system(size: 36 * scale, weight: .black))
                    .foregroundStyle(LVS.headlineBlue)
                    .padding(.bottom, 2 * scale)
                bulletRule("每专注 1 秒 = 1 XP")
                bulletRule("等级越高，升级所需 XP 越多")
                bulletRule("每升 5 级，奖励身价资产 +500")
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            rulesIllustrationB6
        }
        .padding(13 * scale)
        .background {
            RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                .fill(Color.white.opacity(0.78))
                .overlay(
                    RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                        .strokeBorder(LVS.primaryBlue.opacity(0.13), lineWidth: 1)
                )
        }
    }

    private func bulletRule(_ s: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8 * scale) {
            Circle()
                .fill(LVS.headlineBlue)
                .frame(width: 7 * scale, height: 7 * scale)
            Text(s)
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(LVS.headlineBlue)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var rulesIllustrationB6: some View {
        Image("b6")
            .interpolation(.high)
            .resizable()
            .scaledToFit()
            .frame(width: 128 * scale, height: 108 * scale)
            .shadow(color: Color.black.opacity(0.06), radius: 8 * scale, y: 4 * scale)
            .accessibilityHidden(true)
    }

    /// 折叠 / 展开等级列表入口。
    private var listExpandToggleRow: some View {
        Button {
            withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) {
                levelListExpanded.toggle()
            }
        } label: {
            HStack(spacing: 10 * scale) {
                expandToggleLabel(levelListExpanded ? "收起当前等级" : "展开当前等级")
                Spacer(minLength: 8 * scale)
                Image(systemName: "chevron.down")
                    .gameFont(.subtitle, scale: scale)
                    .foregroundStyle(LVS.primaryBlue)
                    .rotationEffect(.degrees(levelListExpanded ? 180 : 0))
            }
            .padding(.horizontal, 4 * scale)
            .padding(.vertical, 12 * scale)
            .frame(maxWidth: .infinity)
            .contentShape(RoundedRectangle(cornerRadius: 16 * scale, style: .continuous))
            .background(
                RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                    .fill(Color.white.opacity(0.82))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                            .strokeBorder(LVS.primaryBlue.opacity(0.16), lineWidth: 1.2)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private func expandToggleLabel(_ title: String) -> some View {
        HStack(spacing: 8 * scale) {
            Image(systemName: "leaf.fill")
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(LVS.primaryBlue.opacity(0.92))
                .rotationEffect(.degrees(-12))
            Text(title)
                .gameFont(.section, scale: scale)
                .foregroundStyle(LVS.primaryBlue)
                .minimumScaleFactor(0.82)
                .lineLimit(1)
            Image(systemName: "leaf.fill")
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(LVS.primaryBlue.opacity(0.92))
                .rotationEffect(.degrees(12))
                .scaleEffect(x: -1, y: 1)
        }
    }

    private var statusHero: some View {
        HStack(alignment: .center, spacing: 16 * scale) {
            levelShieldBadge

            VStack(alignment: .leading, spacing: 10 * scale) {
                Text("当前等级 Lv.\(gameState.level)")
                    .font(.system(size: 29 * scale, weight: .black))
                    .foregroundStyle(LVS.headlineBlue)
                    .minimumScaleFactor(0.78)
                    .lineLimit(1)

                (Text("距离 ")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(Color(red: 0.41, green: 0.45, blue: 0.48))
                 + Text("Lv.\(nextLv)")
                    .gameFont(.statValue, scale: scale)
                    .foregroundStyle(LVS.headlineBlue)
                 + Text(" 还需 ")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(Color(red: 0.41, green: 0.45, blue: 0.48))
                 + Text(Self.fmtThousands(remainingToNext))
                    .gameFont(.statValue, scale: scale)
                    .foregroundStyle(LVS.headlineBlue)
                 + Text(" XP")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(Color(red: 0.41, green: 0.45, blue: 0.48)))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }

    private var levelShieldBadge: some View {
        ZStack {
            Image(systemName: "shield.fill")
                .font(.system(size: 118 * scale))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color(red: 1.0, green: 0.86, blue: 0.22), Color(red: 0.78, green: 0.48, blue: 0.05)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Image(systemName: "shield.fill")
                .font(.system(size: 104 * scale))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color(red: 0.30, green: 0.64, blue: 0.95), Color(red: 0.10, green: 0.40, blue: 0.88)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .offset(y: -1 * scale)

            VStack(spacing: 0) {
                Spacer(minLength: 26 * scale)
                Text("Lv.\(gameState.level)")
                    .gameFont(.heroLarge, scale: scale)
                    .foregroundStyle(Color.white.opacity(0.98))
                    .shadow(color: Color.black.opacity(0.42), radius: 0.5 * scale, y: 2 * scale)
                Spacer().frame(height: 14 * scale)
                Image(systemName: "star.fill")
                    .gameFont(.subtitle, scale: scale)
                    .foregroundStyle(Color(red: 1.0, green: 0.90, blue: 0.18))
                Spacer().frame(height: 18 * scale)
            }
            .frame(height: 116 * scale)
        }
        .frame(width: 124 * scale, height: 124 * scale)
        .accessibilityLabel("盾牌等级徽章 Lv\(gameState.level)")
    }

    private var progressCapsuleHero: some View {
        GeometryReader { g in
            let w = g.size.width
            let h: CGFloat = 48 * scale
            let fillW = max(h * 0.88, w * barFrac)
            ZStack {
                Capsule(style: .continuous)
                    .fill(Color(red: 0.93, green: 0.90, blue: 0.82))

                HStack(spacing: 0) {
                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(colors: [LVS.limeGreenTop, LVS.limeGreenBot], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .frame(width: fillW, height: h)
                    Spacer(minLength: 0)
                }
                .animation(.easeOut(duration: 0.28), value: barFrac)

                Text("\(Self.fmtThousands(curXP)) / \(Self.fmtThousands(needForNext)) XP")
                    .gameFont(.statValue, scale: scale)
                    .foregroundStyle(Color.white.opacity(0.97))
                    .shadow(color: Color.black.opacity(0.48), radius: 1.2 * scale, y: 1.8 * scale)
                    .minimumScaleFactor(0.62)
                    .lineLimit(1)
                    .allowsTightening(true)
            }
            .frame(height: h)
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(Color.black.opacity(0.06), lineWidth: 1)
            )
        }
        .frame(height: 48 * scale)
    }

    private var milestoneRewardOverview: some View {
        VStack(alignment: .leading, spacing: 10 * scale) {
            leafSectionTitle("等级奖励规则")

            VStack(spacing: 0) {
                rewardRuleRow(title: "每升 5 级", value: "身价资产 +500", tint: Color(red: 0.56, green: 0.38, blue: 0.07))
                tableHairlineDivider
                ForEach(Array(levelMilestoneRewardRows.enumerated()), id: \.offset) { idx, row in
                    rewardRuleRow(
                        title: "Lv.\(row.level) 里程碑",
                        value: "身价资产 +\(Self.fmtThousands(row.reward))",
                        tint: LVS.headlineBlue
                    )
                    if idx + 1 < levelMilestoneRewardRows.count {
                        tableHairlineDivider
                    }
                }
            }
            .background(Color.white.opacity(0.78))
            .clipShape(RoundedRectangle(cornerRadius: 14 * scale, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                    .strokeBorder(LVS.primaryBlue.opacity(0.12), lineWidth: 1)
            )
        }
    }

    private func rewardRuleRow(title: String, value: String, tint: Color) -> some View {
        HStack {
            Text(title)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(Color(red: 0.30, green: 0.34, blue: 0.36))
            Spacer()
            Text(value)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(tint)
        }
        .padding(.horizontal, 12 * scale)
        .padding(.vertical, 10 * scale)
    }

    private func leafSectionTitle(_ title: String) -> some View {
        HStack(spacing: 8 * scale) {
            Image(systemName: "leaf.fill")
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(LVS.primaryBlue.opacity(0.95))
                .rotationEffect(.degrees(-14))
            Text(title)
                .font(.system(size: 19 * scale, weight: .heavy))
                .foregroundStyle(LVS.primaryBlue)
            Image(systemName: "leaf.fill")
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(LVS.primaryBlue.opacity(0.95))
                .rotationEffect(.degrees(14))
                .scaleEffect(x: -1, y: 1)
        }
        .frame(maxWidth: .infinity)
    }

    private var levelTableBlock: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                lvHeaderCell("等级")
                lvHeaderCell("升级所需 XP")
                lvHeaderCell("奖励")
            }
            .padding(.vertical, 13 * scale)
            .background(LVS.primaryBlue)

            VStack(spacing: 0) {
                if historicalFromLevels.isEmpty && !levelListExpanded {
                    historicalEmptyPlaceholder
                } else {
                    ForEach(Array(historicalFromLevels.enumerated()), id: \.element) { index, from in
                        levelTableRow(fromLevel: from, isCurrentTier: false)
                            .id(from)

                        let hasFollowingHistorical = index + 1 < historicalFromLevels.count
                        let hasCurrentAfter = levelListExpanded
                        if hasFollowingHistorical || hasCurrentAfter {
                            tableHairlineDivider
                        }
                    }

                    if levelListExpanded {
                        levelTableRow(fromLevel: gameState.level, isCurrentTier: true)
                            .id(gameState.level)
                    }
                }
            }
            .background(Color.white.opacity(0.35))
        }
        .clipShape(RoundedRectangle(cornerRadius: 14 * scale, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                .strokeBorder(Color.black.opacity(0.078), lineWidth: 1)
                .allowsHitTesting(false)
        )
    }

    private var tableHairlineDivider: some View {
        Rectangle()
            .fill(Color.black.opacity(0.068))
            .frame(height: 1 / max(1.0, CGFloat(UIScreen.main.scale)))
    }

    private var historicalEmptyPlaceholder: some View {
        Text("尚未产生等级履历。完成作战升级后，将在此显示你已走过的阶梯。")
            .gameFont(.rowTitle, scale: scale)
            .foregroundStyle(Color(red: 0.42, green: 0.46, blue: 0.48))
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16 * scale)
            .background(Color.white.opacity(0.45))
    }

    private func lvHeaderCell(_ t: String) -> some View {
        Text(t)
            .gameFont(.rowTitle, scale: scale)
            .foregroundStyle(Color.white.opacity(0.98))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
    }

    private func levelTableRow(fromLevel: Int, isCurrentTier: Bool) -> some View {
        let dest = fromLevel + 1
        let req = xpRequiredForNextLevel(level: fromLevel)
        let milestone = dest % 5 == 0

        let bg: Color = {
            if isCurrentTier { return Color(red: 0.92, green: 0.97, blue: 1.0).opacity(0.98) }
            if milestone { return LVS.milestoneYellow.opacity(0.92) }
            return fromLevel % 2 == 1 ? Color.white.opacity(0.55) : LVS.beigeRow.opacity(0.55)
        }()

        return HStack(spacing: 0) {
            Text("Lv.\(fromLevel) → Lv.\(dest)")
                .font(.system(size: 14 * scale, weight: isCurrentTier ? .bold : .semibold))
                .foregroundStyle(isCurrentTier ? LVS.headlineBlue : Color(red: 0.34, green: 0.38, blue: 0.40))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .layoutPriority(3)

            Text("\(Self.fmtThousands(req))")
                .font(.system(size: 15 * scale, weight: isCurrentTier ? .bold : .medium, design: .rounded))
                .foregroundStyle(isCurrentTier ? LVS.headlineBlue : Color(red: 0.38, green: 0.42, blue: 0.44))
                .frame(maxWidth: .infinity)
                .layoutPriority(3)

            Group {
                if milestone {
                    HStack(spacing: 5 * scale) {
                        Text("🪙")
                            .gameFont(.section, scale: scale)
                        Text("+500")
                            .gameFont(.chip, scale: scale)
                        Text("身价")
                            .gameFont(.chip, scale: scale)
                    }
                    .foregroundStyle(Color(red: 0.55, green: 0.34, blue: 0.05))
                    .minimumScaleFactor(0.82)
                    .lineLimit(1)
                    .allowsTightening(true)
                    .multilineTextAlignment(.center)
                } else {
                    Text("—")
                        .gameFont(.section, scale: scale)
                        .foregroundStyle(Color.black.opacity(0.22))
                        .multilineTextAlignment(.center)
                }
            }
            .frame(maxWidth: .infinity)
            .layoutPriority(3)
        }
        .padding(.vertical, 13 * scale)
        .padding(.horizontal, 4 * scale)
        .background(bg)
        .overlay(
            Rectangle()
                .stroke(isCurrentTier ? LVS.primaryBlue.opacity(0.82) : Color.clear, lineWidth: isCurrentTier ? 1.8 * scale : 0)
        )
    }

    private var footerTip: some View {
        HStack(alignment: .top, spacing: 10 * scale) {
            Image(systemName: "leaf.circle.fill")
                .gameFont(.statValue, scale: scale)
                .symbolRenderingMode(.palette)
                .foregroundStyle(LVS.limeGreenBot, Color.white.opacity(0.95))
                .shadow(color: LVS.limeGreenTop.opacity(0.35), radius: 0, y: 1 * scale)
            Text("只要开启作战，经验就会持续增长，等级永远不会卡住。")
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(Color(red: 0.43, green: 0.47, blue: 0.45))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 2 * scale)
    }

    private static func fmtThousands(_ raw: Int) -> String {
        let n = NumberFormatter()
        n.numberStyle = .decimal
        n.locale = Locale(identifier: "zh_CN")
        n.groupingSeparator = ","
        return n.string(from: NSNumber(value: raw)) ?? "\(raw)"
    }
}

/// 等级晋升页：`bce6bbf1` 背景与纸屑保持不变；结构与参考稿一致（上分「此前/当前」+ 成长条；下白卡片三栏 +「本级进度」）。
private struct ActionLevelCelebratePage: View {
    let scale: CGFloat
    let fromLevel: Int
    let toLevel: Int
    let xpRequiredPreviousTier: Int
    let xpGain: Int
    let xpInCurrentLevel: Int
    let lifetimeTotalXP: Int
    let xpNeededForCurrentLevel: Int
    let shareMessage: String
    let onBack: () -> Void
    let onOpenLevelSystem: () -> Void

    @State private var showConfetti = false

    private var xpProgress: Double {
        let need = max(1, xpNeededForCurrentLevel)
        return min(1, max(0, Double(xpInCurrentLevel) / Double(need)))
    }

    var body: some View {
        GeometryReader { geo in
            let s = scale
            ZStack(alignment: .top) {
                Image("0bfde")
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    // Top chrome
                    HStack {
                        Button(action: onBack) {
                            Image(systemName: "chevron.left")
                                .gameFont(.section, scale: s)
                                .foregroundStyle(LU.heroGreenStroke)
                                .frame(width: 44 * s, height: 44 * s)
                                .background(Circle().fill(Color.white.opacity(0.96)))
                                .shadow(color: .black.opacity(0.13), radius: 8 * s, y: 3 * s)
                        }
                        .buttonStyle(.plain)
                        Spacer()
                        ShareLink(item: shareMessage) {
                            Image(systemName: "arrowshape.turn.up.right.fill")
                                .gameFont(.section, scale: s)
                                .foregroundStyle(LU.heroGreenStroke)
                                .frame(width: 44 * s, height: 44 * s)
                                .background(Circle().fill(Color.white.opacity(0.96)))
                                .shadow(color: .black.opacity(0.13), radius: 8 * s, y: 3 * s)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 20 * s)
                    .padding(.top, geo.safeAreaInsets.top + 10 * s)
                    .padding(.bottom, 0)

                    // Push card to upper-middle area
                    Spacer().frame(height: 70 * s)

                    // Main card – narrower with generous horizontal padding
                    mainCard(s: s)
                        .padding(.horizontal, 38 * s)

                    Spacer(minLength: 40 * s)
                }
            }
            .ignoresSafeArea(edges: .top)

            PromotionConfettiOverlay(scale: s, animate: showConfetti)
                .allowsHitTesting(false)
                .ignoresSafeArea()
        }
        .onAppear { showConfetti = true }
    }

    private func mainCard(s: CGFloat) -> some View {
        VStack(spacing: 0) {
            // Title row
            HStack(spacing: 7 * s) {
                Image(systemName: "sparkle")
                    .gameFont(.section, scale: s)
                    .foregroundStyle(Color(red: 0.82, green: 0.60, blue: 0.08))
                Text("等级提升")
                    .gameFont(.statValue, scale: s)
                    .foregroundStyle(Color(red: 0.18, green: 0.20, blue: 0.18))
                Image(systemName: "sparkle")
                    .gameFont(.section, scale: s)
                    .foregroundStyle(Color(red: 0.82, green: 0.60, blue: 0.08))
            }
            .padding(.top, 22 * s)
            .padding(.bottom, 22 * s)

            // Level badges row
            HStack(alignment: .center, spacing: 0) {
                Spacer(minLength: 0)
                // Old level – green shield
                ZStack {
                    Image("0a5a")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 136 * s, height: 136 * s)
                    Text("L.\(fromLevel)")
                        .font(.system(size: 30 * s, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.30), radius: 1 * s, y: 1 * s)
                }

                Spacer(minLength: 0)
                Image(systemName: "arrow.right")
                    .gameFont(.statValue, scale: s)
                    .foregroundStyle(Color(red: 0.40, green: 0.42, blue: 0.40))
                Spacer(minLength: 0)

                // New level – gold shield (bigger, glow)
                ZStack {
                    Circle()
                        .fill(Color(red: 1.0, green: 0.82, blue: 0.10).opacity(0.35))
                        .frame(width: 148 * s, height: 148 * s)
                        .blur(radius: 20 * s)
                    Image("849")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 138 * s, height: 138 * s)
                        .shadow(color: Color(red: 1.0, green: 0.75, blue: 0.08).opacity(0.55), radius: 16 * s, y: 4 * s)
                    Text("L.\(toLevel)")
                        .font(.system(size: 30 * s, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.35), radius: 1 * s, y: 1 * s)
                }
                Spacer(minLength: 0)
            }
            .padding(.bottom, 20 * s)

            // Success banner
            Text("升级成功！")
                .gameFont(.statValue, scale: s)
                .foregroundStyle(.white)
                .padding(.horizontal, 28 * s)
                .padding(.vertical, 10 * s)
                .background(
                    RoundedRectangle(cornerRadius: 10 * s, style: .continuous)
                        .fill(LinearGradient(
                            colors: [Color(red: 0.26, green: 0.74, blue: 0.35), Color(red: 0.09, green: 0.54, blue: 0.20)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ))
                        .shadow(color: Color(red: 0.10, green: 0.50, blue: 0.20).opacity(0.30), radius: 6 * s, y: 3 * s)
                )

            // Subtitle
            Text("你已从 L.\(fromLevel) 晋升至 L.\(toLevel)")
                .gameFont(.rowTitle, scale: s)
                .foregroundStyle(Color(red: 0.35, green: 0.36, blue: 0.35))
                .padding(.top, 10 * s)
                .padding(.bottom, 18 * s)

            // XP stats inner card
            xpStatsCard(s: s)
                .padding(.horizontal, 16 * s)

            // Gold CTA button
            Button(action: onOpenLevelSystem) {
                Text("查看等级")
                    .gameFont(.statValue, scale: s)
                    .foregroundStyle(Color(red: 0.45, green: 0.22, blue: 0.02))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16 * s)
                    .background(
                        RoundedRectangle(cornerRadius: 50 * s, style: .continuous)
                            .fill(LinearGradient(
                                colors: [Color(red: 1.0, green: 0.88, blue: 0.32), Color(red: 0.97, green: 0.70, blue: 0.10)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ))
                    )
                    .shadow(color: Color(red: 0.85, green: 0.52, blue: 0.05).opacity(0.40), radius: 10 * s, y: 4 * s)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 16 * s)
            .padding(.top, 18 * s)

            // Footer
            Button(action: onBack) {
                Text("继续前往荣耀")
                    .gameFont(.body, scale: s)
                    .foregroundStyle(Color(red: 0.53, green: 0.53, blue: 0.53))
            }
            .buttonStyle(.plain)
            .padding(.top, 12 * s)
            .padding(.bottom, 22 * s)
        }
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 38 * s, style: .continuous)
                .fill(Color(red: 1.0, green: 0.98, blue: 0.95))
                .shadow(color: .black.opacity(0.14), radius: 24 * s, y: 8 * s)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 38 * s, style: .continuous)
                .strokeBorder(Color(red: 0.91, green: 0.82, blue: 0.68).opacity(0.75), lineWidth: 1.5 * s)
        )
    }

    private func xpStatsCard(s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 10 * s) {
            HStack(alignment: .center, spacing: 10 * s) {
                // Left: label + number on one line, pill below
                VStack(alignment: .leading, spacing: 5 * s) {
                    HStack(alignment: .firstTextBaseline, spacing: 8 * s) {
                        Text("当前经验")
                            .gameFont(.captionHeavy, scale: s)
                            .foregroundStyle(Color(red: 0.34, green: 0.36, blue: 0.34))
                            .fixedSize()
                        Text(Self.formatThousands(lifetimeTotalXP))
                            .font(.system(size: 34 * s, weight: .black, design: .rounded))
                            .foregroundStyle(Color(red: 0.10, green: 0.18, blue: 0.10))
                            .lineLimit(1)
                            .minimumScaleFactor(0.45)
                    }
                    // Pill below the number
                    Text("+\(Self.formatThousands(xpGain))")
                        .gameFont(.body, scale: s)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8 * s)
                        .padding(.vertical, 3 * s)
                        .background(Capsule(style: .continuous).fill(LU.progressGreen))
                }

                Spacer(minLength: 0)

                VStack(spacing: 4 * s) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 34 * s))
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(Color.white, LU.progressGreen)
                    Text("经验已达\n升级要求")
                        .gameFont(.captionBold, scale: s)
                        .foregroundStyle(Color(red: 0.30, green: 0.32, blue: 0.30))
                        .multilineTextAlignment(.center)
                }
            }

            // Progress bar
            GeometryReader { barGeo in
                let trackW = barGeo.size.width
                let fillW = max(trackW * 0.04, trackW * CGFloat(xpProgress))
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(Color(red: 0.88, green: 0.92, blue: 0.88))
                        .frame(height: 10 * s)
                    Capsule(style: .continuous)
                        .fill(LU.barFillHue)
                        .frame(width: fillW, height: 10 * s)
                }
            }
            .frame(height: 10 * s)

            Text("\(Self.formatThousands(xpInCurrentLevel))/\(Self.formatThousands(xpNeededForCurrentLevel))")
                .gameFont(.bodyBold, scale: s)
                .foregroundStyle(LU.progressGreen)
        }
        .padding(.horizontal, 14 * s)
        .padding(.vertical, 14 * s)
        .background(
            RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                .fill(Color(red: 0.95, green: 0.98, blue: 0.95))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                .strokeBorder(Color(red: 0.78, green: 0.92, blue: 0.78).opacity(0.6), lineWidth: 1)
        )
    }

    private static func formatThousands(_ raw: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.locale = Locale(identifier: "zh_CN")
        f.groupingSeparator = ","
        return f.string(from: NSNumber(value: raw)) ?? "\(raw)"
    }
}

/// 主按钮两侧小叶饰（段位晋升按钮）。
private struct CelebrateCTALeafAccent: View {
    let scale: CGFloat

    var body: some View {
        ZStack {
            Image(systemName: "leaf.fill")
                .gameFont(.chip, scale: scale)
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color(red: 0.55, green: 0.92, blue: 0.38), Color(red: 0.08, green: 0.48, blue: 0.16)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .rotationEffect(.degrees(-36))
                .offset(x: -4 * scale, y: 2 * scale)
            Image(systemName: "leaf.fill")
                .gameFont(.chip, scale: scale)
                .foregroundStyle(Color(red: 0.16, green: 0.62, blue: 0.22).opacity(0.95))
                .rotationEffect(.degrees(12))
                .offset(x: 4 * scale, y: 5 * scale)
        }
        .allowsHitTesting(false)
    }
}

// MARK: - 等级晋升页设计语言（对齐设计稿色谱）

private enum LU {
    static let heroGreenStroke = Color(red: 0.16, green: 0.63, blue: 0.28)
    static let laurelGradient = LinearGradient(
        colors: [Color(red: 1.0, green: 0.93, blue: 0.35), Color(red: 0.78, green: 0.52, blue: 0.08)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let silverFaceFill = LinearGradient(
        colors: [
            Color(red: 0.93, green: 0.94, blue: 0.96),
            Color(red: 0.71, green: 0.74, blue: 0.78),
        ],
        startPoint: .top,
        endPoint: .bottom
    )
    static let progressGreen = Color(red: 0.18, green: 0.62, blue: 0.28)
    static let bannerMintSoftGradient = LinearGradient(
        colors: [
            Color(red: 0.91, green: 0.98, blue: 0.93),
            Color(red: 0.84, green: 0.95, blue: 0.88),
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    /// 等级页主数据卡背景。
    static let levelCardFillGradient = LinearGradient(
        colors: [
            Color(red: 1.0, green: 0.998, blue: 0.99),
            Color(red: 0.97, green: 0.99, blue: 0.97),
        ],
        startPoint: .top,
        endPoint: .bottom
    )
    /// 卡内分区浅底。
    static let levelSectionFill = Color(red: 0.97, green: 0.99, blue: 0.97).opacity(0.92)
    static let crownMetal = LinearGradient(
        colors: [Color(red: 1.0, green: 0.96, blue: 0.55), Color(red: 0.85, green: 0.58, blue: 0.08)],
        startPoint: .top,
        endPoint: .bottom
    )
    static let leafAccent = LinearGradient(colors: [
        Color(red: 1.0, green: 0.88, blue: 0.18),
        Color(red: 0.58, green: 0.46, blue: 0.08),
    ], startPoint: .topLeading, endPoint: .bottomTrailing)

    static let barFillHue = LinearGradient(
        colors: [Color(red: 0.32, green: 0.85, blue: 0.43), LU.progressGreen.opacity(0.96)],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let bigCTAGrad = LinearGradient(
        colors: [Color(red: 0.26, green: 0.78, blue: 0.43), Color(red: 0.05, green: 0.45, blue: 0.18)],
        startPoint: .top,
        endPoint: .bottom
    )
}

/// 与设计稿底板一致：`bce6bbf1` 全屏铺图。
private struct LevelPromotionSceneBackdrop: View {
    let screenWidth: CGFloat
    let screenHeight: CGFloat

    var body: some View {
        Image("bce6bbf1")
            .interpolation(.high)
            .antialiased(true)
            .resizable()
            .scaledToFill()
            .frame(width: screenWidth, height: screenHeight)
            .clipped()
            .ignoresSafeArea()
    }
}

private struct ActionLevelMilestoneRewardPage: View {
    @EnvironmentObject private var gameState: GameState
    let scale: CGFloat
    let level: Int
    let rewardValue: Int
    let onClose: () -> Void
    @State private var playConfetti = false
    @State private var fireworkStartDate: Date?

    private let refW: CGFloat = 486
    private let refH: CGFloat = 1024
    private var milestoneBadgeAsset: String { rankBadgeAsset(forRankIndex: gameState.rankIndex) }
    private var milestoneCountReached: Int { [10, 20, 50, 80].filter { $0 <= level }.count }
    private var nextMilestoneText: String {
        if let next = [10, 20, 50, 80].first(where: { $0 > level }) {
            return "Lv.\(next)"
        }
        return "MAX"
    }
    private var coinReward: Int {
        switch level {
        case 80...: return 3_888
        case 50...: return 2_888
        case 20...: return 888
        case 10...: return 388
        default: return max(188, level * 18)
        }
    }

    var body: some View {
        let screenW = UIScreen.main.bounds.width
        let screenH = UIScreen.main.bounds.height
        let s = min(screenW / refW, screenH / refH)
        let ox = (screenW - refW * s) / 2
        let oy = (screenH - refH * s) / 2
        let contentLiftY = -70 * s

        ZStack(alignment: .topLeading) {
            Image("bce6bbf1")
                .interpolation(.high)
                .antialiased(true)
                .resizable()
                .scaledToFill()
                .frame(width: screenW, height: screenH)
                .clipped()
                .ignoresSafeArea()

            milestoneBlueBurstBackground(s: s)
                .frame(width: refW * s, height: refH * s)
                .offset(x: ox, y: oy + contentLiftY)
                .allowsHitTesting(false)

            milestoneContent(s: s)
                .frame(width: refW * s, height: refH * s)
                .offset(x: ox, y: oy + contentLiftY)

            MilestoneFireworkBurstOverlay(scale: s, startDate: fireworkStartDate)
                .frame(width: screenW, height: screenH)
                .allowsHitTesting(false)

            PromotionConfettiOverlay(scale: s, animate: playConfetti)
                .frame(width: screenW, height: screenH)
                .allowsHitTesting(false)
                .ignoresSafeArea()
        }
        .frame(width: screenW, height: screenH)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
        .onAppear {
            playConfetti = true
            fireworkStartDate = Date()
        }
    }

    private func x(_ ref: CGFloat, _ s: CGFloat) -> CGFloat { ref * s }
    private func y(_ ref: CGFloat, _ s: CGFloat) -> CGFloat { ref * s }

    private func milestoneBlueBurstBackground(s: CGFloat) -> some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.02, green: 0.38, blue: 0.96).opacity(0.96),
                    Color(red: 0.06, green: 0.58, blue: 0.98).opacity(0.72),
                    Color.clear
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 515 * s)
            .frame(maxHeight: .infinity, alignment: .top)

            MilestoneSunburstRays()
                .fill(Color.white.opacity(0.18))
                .frame(width: 560 * s, height: 430 * s)
                .position(x: x(243, s), y: y(245, s))
                .blendMode(.screen)

            RadialGradient(
                colors: [.white.opacity(0.8), Color(red: 0.16, green: 0.74, blue: 1).opacity(0.34), .clear],
                center: .center,
                startRadius: 2 * s,
                endRadius: 185 * s
            )
            .frame(width: 380 * s, height: 300 * s)
            .position(x: x(243, s), y: y(318, s))
            .blendMode(.screen)
        }
    }

    private func milestoneContent(s: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            topChrome(s: s)
                .position(x: x(243, s), y: y(46, s))

            closeButton(s: s)
                .position(x: x(60, s), y: y(84, s))

            VStack(spacing: 7 * s) {
                Text("每20级解锁一次")
                    .gameFont(.rowTitle, scale: s)
                    .foregroundStyle(.white.opacity(0.92))
                Text("里程碑达成")
                    .font(.system(size: 52 * s, weight: .black))
                    .foregroundStyle(.white)
                    .shadow(color: Color(red: 0.05, green: 0.25, blue: 0.78).opacity(0.95), radius: 0, x: 2 * s, y: 5 * s)
                    .shadow(color: .black.opacity(0.18), radius: 3 * s, y: 2 * s)
                levelRibbon(s: s)
            }
            .frame(width: 420 * s)
            .position(x: x(243, s), y: y(155, s))

            heroBadge(s: s)
                .position(x: x(243, s), y: y(346, s))

            HStack(spacing: 6 * s) {
                Image(systemName: "laurel.leading")
                Text("恭喜！你已达成 \(level)级里程碑")
                Image(systemName: "laurel.trailing")
            }
            .font(.system(size: 19 * s, weight: .heavy))
            .foregroundStyle(.white)
            .shadow(color: Color(red: 0.05, green: 0.30, blue: 0.38).opacity(0.55), radius: 2 * s, y: 1 * s)
            .position(x: x(243, s), y: y(526, s))

            HStack(spacing: 12 * s) {
                rewardCard(title: "金币奖励", value: "+\(coinReward)", kind: .coins, s: s)
                rewardCard(title: "身价分类奖励", value: "+\(rewardValue)", kind: .badge, s: s)
            }
            .position(x: x(243, s), y: y(642, s))

            Text("每20级，你都将获得一次里程碑奖励。")
                .gameFont(.chip, scale: s)
                .foregroundStyle(.white)
                .shadow(color: Color(red: 0.05, green: 0.30, blue: 0.34).opacity(0.45), radius: 2 * s, y: 1 * s)
                .position(x: x(243, s), y: y(762, s))

            incomeSummaryCard(s: s)
                .position(x: x(243, s), y: y(840, s))

            claimButton(s: s)
                .position(x: x(243, s), y: y(944, s))

            footerRow(s: s)
                .position(x: x(243, s), y: y(996, s))
        }
    }

    private func topChrome(s: CGFloat) -> some View {
        HStack(alignment: .top) {
            HStack(spacing: 7 * s) {
                fwMiniShield(s: s)
                Text("FOCUS WARRIOR //")
                    .gameFont(.caption, scale: s)
                    .foregroundStyle(.white)
                    .shadow(color: Color.blue.opacity(0.4), radius: 1 * s)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 1 * s) {
                Text("STAY FOCUSED")
                Text("KEEP GOING")
            }
            .font(.system(size: 7 * s, weight: .black))
            .foregroundStyle(.white)
            fwMiniShield(s: s)
        }
        .frame(width: 430 * s, height: 38 * s)
    }

    private func closeButton(s: CGFloat) -> some View {
        Button(action: onClose) {
            HStack(spacing: 6 * s) {
                Image(systemName: "chevron.left")
                    .gameFont(.subtitle, scale: s)
                Text("关闭")
                    .gameFont(.rowTitle, scale: s)
            }
            .foregroundStyle(Color(red: 0.10, green: 0.24, blue: 0.42))
            .padding(.horizontal, 14 * s)
            .padding(.vertical, 9 * s)
            .background(Capsule().fill(Color.white.opacity(0.96)))
            .shadow(color: .black.opacity(0.10), radius: 5 * s, y: 2 * s)
        }
        .buttonStyle(.plain)
    }

    private func levelRibbon(s: CGFloat) -> some View {
        Text("Lv.\(level) 里程碑")
            .gameFont(.statValue, scale: s)
            .foregroundStyle(.white)
            .padding(.horizontal, 22 * s)
            .padding(.vertical, 6 * s)
            .background(
                Capsule()
                    .fill(LinearGradient(colors: [Color(red: 0.20, green: 0.47, blue: 0.95), Color(red: 0.06, green: 0.25, blue: 0.70)], startPoint: .top, endPoint: .bottom))
            )
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.65), lineWidth: 1.2 * s))
            .shadow(color: Color.blue.opacity(0.35), radius: 6 * s, y: 3 * s)
    }

    private func heroBadge(s: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [.white.opacity(0.95), .white.opacity(0.45), .clear], center: .center, startRadius: 2 * s, endRadius: 132 * s))
                .frame(width: 280 * s, height: 280 * s)
                .blendMode(.screen)
            Image(milestoneBadgeAsset)
                .renderingMode(.original)
                .resizable()
                .scaledToFit()
                .frame(width: 250 * s, height: 250 * s)
                .shadow(color: .black.opacity(0.28), radius: 16 * s, y: 8 * s)
            Text("\(level)")
                .font(.system(size: 72 * s, weight: .black, design: .rounded))
                .foregroundStyle(LinearGradient(colors: [Color.white, Color(red: 1.0, green: 0.73, blue: 0.13)], startPoint: .top, endPoint: .bottom))
                .shadow(color: Color(red: 0.42, green: 0.20, blue: 0.02).opacity(0.65), radius: 2 * s, y: 2 * s)
                .offset(y: 58 * s)
            Text("里程碑达成")
                .gameFont(.section, scale: s)
                .foregroundStyle(.white)
                .padding(.horizontal, 24 * s)
                .padding(.vertical, 7 * s)
                .background(Capsule().fill(Color(red: 0.10, green: 0.39, blue: 0.86)))
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.55), lineWidth: 1 * s))
                .offset(y: 105 * s)
        }
    }

    private enum RewardKind { case coins, badge }

    private func rewardCard(title: String, value: String, kind: RewardKind, s: CGFloat) -> some View {
        VStack(spacing: 5 * s) {
            Text("✦ \(title) ✦")
                .gameFont(.rowTitle, scale: s)
                .foregroundStyle(Color(red: 0.08, green: 0.36, blue: 0.78))
            ZStack {
                RoundedRectangle(cornerRadius: 18 * s, style: .continuous)
                    .fill(RadialGradient(colors: [Color.white, Color(red: 0.88, green: 0.96, blue: 1.0)], center: .center, startRadius: 10 * s, endRadius: 95 * s))
                Image(kind == .coins ? "3a2" : "2b9b")
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 132 * s, height: 104 * s)
            }
            .frame(height: 116 * s)

            Text(value)
                .font(.system(size: 32 * s, weight: .black, design: .rounded))
                .foregroundStyle(LinearGradient(colors: [Color.white, Color(red: 1.0, green: 0.77, blue: 0.18)], startPoint: .top, endPoint: .bottom))
                .shadow(color: Color(red: 0.07, green: 0.28, blue: 0.76), radius: 0, x: 0, y: 2 * s)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4 * s)
                .background(Capsule().fill(LinearGradient(colors: [Color(red: 0.26, green: 0.58, blue: 0.95), Color(red: 0.07, green: 0.32, blue: 0.76)], startPoint: .top, endPoint: .bottom)))
        }
        .padding(10 * s)
        .frame(width: 202 * s, height: 210 * s)
        .background(RoundedRectangle(cornerRadius: 18 * s, style: .continuous).fill(Color.white.opacity(0.92)))
        .overlay(RoundedRectangle(cornerRadius: 18 * s, style: .continuous).strokeBorder(Color(red: 0.60, green: 0.84, blue: 0.98), lineWidth: 1.2 * s))
        .shadow(color: Color(red: 0.02, green: 0.36, blue: 0.50).opacity(0.18), radius: 9 * s, y: 4 * s)
    }

    private func coinPile(s: CGFloat) -> some View {
        ZStack {
            ForEach(0..<12, id: \.self) { idx in
                let x = CGFloat((idx % 4) - 2) * 22 * s + CGFloat(idx % 2) * 10 * s
                let y = CGFloat(idx / 4) * 15 * s
                Circle()
                    .fill(LinearGradient(colors: [Color(red: 1.0, green: 0.88, blue: 0.25), Color(red: 0.95, green: 0.55, blue: 0.05)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 42 * s, height: 42 * s)
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.5), lineWidth: 1 * s))
                    .overlay(Text("W").gameFont(.section, scale: s).foregroundStyle(Color.white.opacity(0.85)))
                    .offset(x: x, y: y)
            }
        }
        .offset(y: -18 * s)
    }

    private func incomeSummaryCard(s: CGFloat) -> some View {
        VStack(spacing: 12 * s) {
            Text("✦ 本次里程碑收获 ✦")
                .gameFont(.section, scale: s)
                .foregroundStyle(Color(red: 0.08, green: 0.36, blue: 0.78))
            HStack(spacing: 0) {
                summaryColumn(icon: "chart.line.uptrend.xyaxis", title: "累计升级", value: "\(level)级", s: s)
                verticalDivider(s: s)
                summaryColumn(icon: "rosette", title: "已达成里程碑", value: "\(milestoneCountReached)次", s: s)
                verticalDivider(s: s)
                summaryColumn(icon: "scope", title: "下一里程碑", value: nextMilestoneText, s: s)
            }
        }
        .padding(.horizontal, 18 * s)
        .padding(.vertical, 13 * s)
        .frame(width: 424 * s, height: 128 * s)
        .background(RoundedRectangle(cornerRadius: 18 * s, style: .continuous).fill(Color.white.opacity(0.94)))
        .overlay(RoundedRectangle(cornerRadius: 18 * s, style: .continuous).strokeBorder(Color(red: 0.62, green: 0.86, blue: 0.98), lineWidth: 1.2 * s))
        .shadow(color: Color(red: 0.02, green: 0.36, blue: 0.50).opacity(0.16), radius: 8 * s, y: 4 * s)
    }

    private func summaryColumn(icon: String, title: String, value: String, s: CGFloat) -> some View {
        VStack(spacing: 5 * s) {
            Image(systemName: icon)
                .gameFont(.statValue, scale: s)
                .foregroundStyle(.white)
                .frame(width: 36 * s, height: 36 * s)
                .background(Circle().fill(Color(red: 0.15, green: 0.59, blue: 0.96)))
            Text(title)
                .gameFont(.captionBold, scale: s)
                .foregroundStyle(Color(red: 0.27, green: 0.34, blue: 0.43))
            Text(value)
                .font(.system(size: 19 * s, weight: .heavy, design: .rounded))
                .foregroundStyle(Color(red: 0.06, green: 0.24, blue: 0.47))
        }
        .frame(maxWidth: .infinity)
    }

    private func verticalDivider(s: CGFloat) -> some View {
        Rectangle()
            .fill(Color(red: 0.80, green: 0.84, blue: 0.90))
            .frame(width: 1 * s, height: 66 * s)
    }

    private func claimButton(s: CGFloat) -> some View {
        Button(action: onClose) {
            Text("立即领取")
                .gameFont(.heroLarge, scale: s)
                .foregroundStyle(.white)
                .frame(width: 250 * s, height: 58 * s)
                .background(
                    Capsule()
                        .fill(LinearGradient(colors: [Color(red: 0.18, green: 0.65, blue: 1), Color(red: 0.06, green: 0.30, blue: 0.90)], startPoint: .top, endPoint: .bottom))
                )
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.72), lineWidth: 1.6 * s))
                .shadow(color: Color.blue.opacity(0.55), radius: 10 * s, y: 4 * s)
        }
        .buttonStyle(.plain)
    }

    private func footerRow(s: CGFloat) -> some View {
        HStack {
            fwMiniShield(s: s)
            Text("KEEP GOING / THE BEST IS YET TO COME.")
                .font(.system(size: 7 * s, weight: .heavy))
                .foregroundStyle(.white)
            Spacer()
            Text("FOCUS · PLAN · CONQUER")
                .font(.system(size: 8 * s, weight: .black))
                .foregroundStyle(.white)
        }
        .frame(width: 430 * s)
    }

    private func fwMiniShield(s: CGFloat) -> some View {
        ZStack {
            Image(systemName: "shield.fill")
                .gameFont(.section, scale: s)
                .foregroundStyle(Color(red: 0.16, green: 0.55, blue: 1.0))
            Text("W")
                .font(.system(size: 8 * s, weight: .black))
                .foregroundStyle(.white)
                .offset(y: -0.5 * s)
        }
    }
}

private struct MilestoneSunburstRays: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = max(rect.width, rect.height) * 0.72
        for idx in 0..<18 {
            let a0 = CGFloat(idx) * (.pi * 2 / 18) - 0.035
            let a1 = a0 + 0.07
            path.move(to: center)
            path.addLine(to: CGPoint(x: center.x + cos(a0) * radius, y: center.y + sin(a0) * radius))
            path.addLine(to: CGPoint(x: center.x + cos(a1) * radius, y: center.y + sin(a1) * radius))
            path.closeSubpath()
        }
        return path
    }
}

private struct MilestoneFireworkBurstOverlay: View {
    let scale: CGFloat
    let startDate: Date?
    private let colors: [Color] = [
        Color(red: 1.0, green: 0.90, blue: 0.22),
        Color(red: 0.23, green: 0.70, blue: 1.0),
        Color(red: 1.0, green: 0.42, blue: 0.28),
        Color(red: 0.42, green: 0.93, blue: 0.45),
        Color.white
    ]

    var body: some View {
        TimelineView(.animation) { timeline in
            GeometryReader { geo in
                let duration = 1.55
                let elapsed = startDate.map { timeline.date.timeIntervalSince($0) } ?? duration
                let phase = min(1, max(0, elapsed / duration))
                ZStack {
                    ForEach(0..<54, id: \.self) { idx in
                        let localPhase = min(1, max(0, phase - Double(idx % 9) * 0.025))
                        let angle = Double(idx) * (.pi * 2 / 54) + Double(idx % 5) * 0.11
                        let distance = (32 + 260 * localPhase) * scale
                        let cx = geo.size.width * 0.5
                        let cy = geo.size.height * 0.32
                        RoundedRectangle(cornerRadius: 2 * scale, style: .continuous)
                            .fill(colors[idx % colors.count])
                            .frame(width: (idx % 3 == 0 ? 5 : 7) * scale, height: (idx % 2 == 0 ? 16 : 11) * scale)
                            .rotationEffect(.degrees(Double(idx * 23) + localPhase * 360))
                            .position(
                                x: cx + CGFloat(cos(angle)) * distance,
                                y: cy + CGFloat(sin(angle)) * distance + CGFloat(localPhase) * 54 * scale
                            )
                            .opacity(max(0, 1 - localPhase))
                    }
                }
            }
        }
    }
}

private extension Double {
    var cleanPercent: String {
        if self.rounded() == self {
            return String(format: "%.0f", self)
        }
        return String(format: "%.1f", self)
    }
}

#if DEBUG
#Preview("Action") {
    struct Harness: View {
        @State private var tab = MainTab.action
        var body: some View {
            GamePageContainer(fullBackgroundName: MainTab.action.fullScreenBackgroundAssetName, selectedTab: $tab) {
                ActionPageContent()
            }
        }
    }
    return Harness()
        .environmentObject(GameState())
}
#endif
