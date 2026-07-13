import Foundation
import Combine

struct ActiveFocusTaskSnapshot: Codable, Equatable {
    var id: String
    var title: String
    var estimatedMinutes: Int
    /// SOP 步骤 ID（`SOPStep.id`），倒计时归零后用于精准标记完成。
    var stepID: UUID?
    /// 该步骤所在的 `TaskSOP.stages` 下标，配合 stepID 定位 `markStepDone`。
    var stageIndex: Int?

    enum CodingKeys: String, CodingKey {
        case id, title, estimatedMinutes, stepID, stageIndex
    }

    init(id: String, title: String, estimatedMinutes: Int, stepID: UUID? = nil, stageIndex: Int? = nil) {
        self.id = id
        self.title = title
        self.estimatedMinutes = estimatedMinutes
        self.stepID = stepID
        self.stageIndex = stageIndex
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        title = try c.decode(String.self, forKey: .title)
        estimatedMinutes = try c.decode(Int.self, forKey: .estimatedMinutes)
        if let uuid = try? c.decode(UUID.self, forKey: .stepID) {
            stepID = uuid
        } else if let legacy = try? c.decode(String.self, forKey: .stepID) {
            stepID = UUID(uuidString: legacy)
        } else {
            stepID = nil
        }
        stageIndex = try c.decodeIfPresent(Int.self, forKey: .stageIndex)
    }
}

struct UserStats: Codable, Equatable {
    var level: Int
    var xp: Int
    var competitiveScore: Int
    var wealth: Int
}

struct RankConfig: Codable, Equatable, Identifiable {
    let id: String
    let name: String
    let icon: String
    let threshold: Int
    let requiredMilestones: Int
    /// 晋入 **本大段** 所需的累计活跃专注日（从下一段位晋升到该段时校验的目标门槛）。
    let requiredDays: Int
}

struct CurrentRankState: Codable, Equatable {
    let name: String
    let icon: String
    let progress: Double
    let currentThreshold: Int
    let nextThreshold: Int?
}

struct ScoreWealthModule: Codable, Equatable {
    let competitiveScore: Int
    let wealth: Int
    let wealthFormula: String
}

struct ProjectRevision: Codable, Equatable, Identifiable {
    var id: String
    var version: String
    var trigger: String
    var reason: String
    var createdAt: TimeInterval
}

struct VersionedProject: Codable, Equatable, Identifiable {
    var id: String
    var troubleName: String
    var currentVersion: String
    var revisions: [ProjectRevision]
}

@MainActor
final class GameState: ObservableObject {
    /// 主线频率滤网：上一场「计分」主线结算成功后，`interval` 内再结算主线竞技分清零。
    static let mainLineCompetitiveCooldownSeconds: TimeInterval = 60 * 60
    /// 频率滤网对人类文案（若常量改为非整小时可自行调整）。
    static var mainLineCompetitiveCooldownHoursLabel: Int { max(1, Int(mainLineCompetitiveCooldownSeconds / 3600)) }
    /// 主线时间滤网：关联专注时长不足该秒数则本场主线竞技分清零 **80%**（仅保留 20%）。
    static let mainLineFullCompetitiveMinimumFocusedSeconds = 30 * 60
    /// 主线时间滤网下保留的收益比例。
    static let mainLineShortSessionCompetitiveRetainFraction: Double = 0.2
    /// 低于此时长的完成视为刷点击：本条任务不计竞技分（主线/支线均适用）。
    static let competitiveScoreMinimumFocusedSeconds = 60
    /// 每条 **自然日** 内，主线任务最多 **入账** 计分几场（防刷）；与频率/时长滤网并行。
    static let mainLineCompetitiveSettlementDailyCap = 2

    static let rankConfigs: [RankConfig] = [
        RankConfig(id: "bronze", name: "青铜", icon: "🥉", threshold: 0, requiredMilestones: 0, requiredDays: 0),
        RankConfig(id: "silver", name: "白银", icon: "🥈", threshold: 300, requiredMilestones: 0, requiredDays: 7),
        RankConfig(id: "gold", name: "黄金", icon: "🥇", threshold: 1_000, requiredMilestones: 1, requiredDays: 30),
        RankConfig(id: "platinum", name: "铂金", icon: "💠", threshold: 3_000, requiredMilestones: 3, requiredDays: 90),
        RankConfig(id: "diamond", name: "钻石", icon: "💎", threshold: 7_000, requiredMilestones: 6, requiredDays: 180),
        RankConfig(id: "star", name: "星耀", icon: "🌟", threshold: 11_000, requiredMilestones: 9, requiredDays: 270),
        RankConfig(id: "king", name: "王者", icon: "👑", threshold: 15_000, requiredMilestones: 12, requiredDays: 365)
    ]

    @Published var level: Int {
        didSet { defaults.set(level, forKey: "user_level_v1") }
    }
    @Published var xp: Int {
        didSet { defaults.set(xp, forKey: "user_xp_v1") }
    }
    @Published var competitiveScore: Int {
        didSet {
            defaults.set(competitiveScore, forKey: "user_competitive_points_v1")
            refreshPromotionEligibleFlag()
            maybeEmitPromotionGuidanceAfterRelevantProgress()
        }
    }
    @Published var assetReward: Int {
        didSet { defaults.set(assetReward, forKey: "user_asset_reward_v1") }
    }
    @Published var rankIndex: Int {
        didSet {
            defaults.set(rankIndex, forKey: "game_rank_index_v2")
            refreshPromotionEligibleFlag()
            capturePromotionGuidanceBaseline()
        }
    }
    @Published var promotionPending: Bool {
        didSet { defaults.set(promotionPending, forKey: "game_promotion_pending_v2") }
    }
    @Published var milestoneCount: Int {
        didSet {
            defaults.set(milestoneCount, forKey: "user_milestone_count_v1")
            refreshPromotionEligibleFlag()
            maybeEmitPromotionGuidanceAfterRelevantProgress()
        }
    }

    /// 历史累计：**不同日历日**上至少发生过一次合规专注会话的天数。
    @Published var accumulatedActiveDays: Int {
        didSet {
            defaults.set(accumulatedActiveDays, forKey: accumulatedActiveDaysStorageKey)
            refreshPromotionEligibleFlag()
            maybeEmitPromotionGuidanceAfterRelevantProgress()
        }
    }

    /// 全局晋升条件说明弹窗（由 `maybeEmitPromotionGuidance…` / 调试按钮触发）。
    @Published var promotionGuidancePresented: Bool = false
    @Published var promotionGuidanceAlertTitle: String = "晋升指引"
    @Published var promotionGuidanceAlertMessage: String = ""
    @Published private(set) var versionedProjects: [VersionedProject] = []

    private let defaults: UserDefaults
    /// 连续专注日 streak：按「日历日是否有完成会话」递进；与段位数据分键存储。
    private let streakLastDayStartKey = "user_focus_streak_last_day_start_v1"
    private let streakConsecutiveDaysKey = "user_focus_streak_consecutive_days_v1"
    private let lastMainLineCompletionKey = "game_state_last_mainline_competitive_v1"
    private let softCapOverflowXpBankKey = "game_competitive_softcap_overflow_xp_bank_v1"
    /// 钻石及以上：最后一次「活跃」时间戳（Unix），用于待机竞技分衰减。
    private let highRankLastActivityTsKey = "game_state_high_rank_last_activity_ts_v1"
    /// 高段位衰减：上次扣除竞技分的 **日历日** start（Unix）。
    private let highRankLastDecayDayStartKey = "game_state_high_rank_last_decay_day_start_v1"
    private let accumulatedActiveDaysStorageKey = "user_accumulated_active_days_v1"
    private let accumulatedActiveLastCountedDayStartKey = "user_accum_active_last_day_start_v1"
    private let mainLineDailyCreditDayStartKey = "game_mainline_comp_credit_day_start_v1"
    private let mainLineDailyCreditCountKey = "game_mainline_comp_credit_count_v1"
    private let competitiveDailyCreditPointsKey = "game_competitive_daily_credit_points_v1"
    private let currentEnergyDayStartKey = "game_daily_spirit_energy_day_start_v1"
    private let currentEnergyPointsKey = "game_daily_spirit_energy_points_v1"
    private let currentTaskSOPKey = "game_current_task_sop_v1"
    private let abyssModeEnabledKey = "focus_abyss_mode_enabled_v1"
    private let abyssRuptureCountKey = "game_abyss_depth_rupture_count_v1"
    private let currentActiveTaskKey = "game_current_active_task_v1"
    private let versionedProjectsKey = "insight_versioned_projects_v1"

    /// 认知带宽精力池：初始满额，每日自然日 0 点重置为 `EnergySystemConstants.initialDailyMaximum`。
    @Published var currentEnergy: Int = 0 {
        didSet { defaults.set(currentEnergy, forKey: currentEnergyPointsKey) }
    }

    /// AI 当前生成的 SOP 结果，持久化到 UserDefaults。
    @Published var currentTaskSOP: TaskSOP? = nil {
        didSet {
            if let sop = currentTaskSOP,
               let data = try? JSONEncoder().encode(sop) {
                defaults.set(data, forKey: currentTaskSOPKey)
            } else if currentTaskSOP == nil {
                defaults.removeObject(forKey: currentTaskSOPKey)
            }
        }
    }

    /// 深渊模式：开启后专注会话将累计「在后台」时长，超过 30 秒则本场结算竞技分记 0（见 `FocusEngine`）。
    @Published var abyssModeEnabled: Bool = false {
        didSet { defaults.set(abyssModeEnabled, forKey: abyssModeEnabledKey) }
    }

    /// 全局当前专注任务快照（用于跨页握手显示）。
    @Published var currentActiveTask: ActiveFocusTaskSnapshot? = nil {
        didSet {
            if let task = currentActiveTask,
               let data = try? JSONEncoder().encode(task)
            {
                defaults.set(data, forKey: currentActiveTaskKey)
            } else {
                defaults.removeObject(forKey: currentActiveTaskKey)
            }
        }
    }
    /// 调整 SOP → 专注计时的唯一握手指针。
    @Published var activeStepPointer: (monsterID: String, stepID: UUID)? = nil

    /// 批量调试写入分时，暂停「逐项达标」弹窗以防连弹；结束前会同步基线快照。
    private var promotionGuidanceReconcileSuspended: Bool = false
    /// （`rankIndex`、已满足的 **有门槛**支柱数量）——用于侦测任一条件新近达成。
    private var memorizedPromotionRelevantMetCount: (rankIndex: Int, satisfied: Int)?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.level = defaults.object(forKey: "user_level_v1") as? Int ?? 1
        self.xp = defaults.object(forKey: "user_xp_v1") as? Int ?? 0
        self.competitiveScore = defaults.object(forKey: "user_competitive_points_v1") as? Int ?? RankPointConstants.initialCompetitivePoints
        self.assetReward = defaults.object(forKey: "user_asset_reward_v1") as? Int ?? 0
        self.rankIndex = defaults.object(forKey: "game_rank_index_v2") as? Int ?? 0
        self.promotionPending = defaults.object(forKey: "game_promotion_pending_v2") as? Bool ?? false
        self.milestoneCount = defaults.object(forKey: "user_milestone_count_v1") as? Int ?? 0
        self.accumulatedActiveDays = defaults.object(forKey: accumulatedActiveDaysStorageKey) as? Int ?? 0
        refreshCurrentEnergyIfNewCalendarDay()
        if let data = defaults.data(forKey: currentTaskSOPKey),
           let sop = try? JSONDecoder().decode(TaskSOP.self, from: data) {
            self.currentTaskSOP = sop
        }
        if let data = defaults.data(forKey: currentActiveTaskKey),
           let task = try? JSONDecoder().decode(ActiveFocusTaskSnapshot.self, from: data)
        {
            self.currentActiveTask = task
        }
        self.abyssModeEnabled = defaults.bool(forKey: abyssModeEnabledKey)
        if let data = defaults.data(forKey: versionedProjectsKey),
           let decoded = try? JSONDecoder().decode([VersionedProject].self, from: data) {
            self.versionedProjects = decoded
        }
        FocusEngine.reconcileAfterProcessLaunch()
#if DEBUG
        if !defaults.bool(forKey: "debug_energy_mad_user_sim_printed_v1") {
            debugPrintMadUserEnergySimulationScenario()
            defaults.set(true, forKey: "debug_energy_mad_user_sim_printed_v1")
        }
#endif
        refreshMilestoneCountIfPossible()
        refreshPromotionEligibleFlag()
        applyHighRankIdleCompetitiveDecayIfNeeded()
        capturePromotionGuidanceBaseline()
    }

    /// 记录一次「深渊」专注中断事件（身价/信用等扩展统计用，不改变既有精力与经验结算规则）。
    func recordAbyssDepthRuptureEvent() {
        let n = defaults.integer(forKey: abyssRuptureCountKey) + 1
        defaults.set(n, forKey: abyssRuptureCountKey)
    }

    /// 积分、里程碑与累计活跃天数均满足——可发起晋级挑战并完成晋段。
    var promotionEligibleForChallenge: Bool {
        isRankPromotionEligible(
            rankIndex: rankIndex,
            competitiveScore: competitiveScore,
            milestoneCount: milestoneCount,
            accumulatedActiveDays: accumulatedActiveDays,
            rankConfigs: Self.rankConfigs
        )
    }

    var userStats: UserStats {
        UserStats(
            level: level,
            xp: xp,
            competitiveScore: competitiveScore,
            wealth: calculateWealth()
        )
    }

    /// 连续日历日有合规专注会话的计数（与 `bumpFocusCalendarStreakReturningSevenDayBonus` 同源存储）。
    var focusStreakConsecutiveCalendarDays: Int {
        defaults.integer(forKey: streakConsecutiveDaysKey)
    }

    var currentRank: CurrentRankState {
        let rankConfig = currentRankConfig
        let nextConfig = nextRankConfig
        let nextRequirement = nextConfig?.threshold
        let currentRequirement = rankConfig.threshold
        let progress: Double
        if let nextRequirement {
            let span = max(1, nextRequirement - currentRequirement)
            progress = min(1, max(0, Double(competitiveScore - currentRequirement) / Double(span)))
        } else {
            progress = 1
        }
        return CurrentRankState(
            name: rankConfig.name,
            icon: rankConfig.icon,
            progress: progress,
            currentThreshold: currentRequirement,
            nextThreshold: nextRequirement
        )
    }

    var currentRankConfig: RankConfig {
        let majorIndex = max(0, rankIndex / rankSubTierCount())
        let safe = min(majorIndex, Self.rankConfigs.count - 1)
        return Self.rankConfigs[safe]
    }

    var nextRankConfig: RankConfig? {
        let majorIndex = max(0, rankIndex / rankSubTierCount())
        let nextIndex = majorIndex + 1
        guard nextIndex < Self.rankConfigs.count else { return nil }
        return Self.rankConfigs[nextIndex]
    }

    /// 本自然日已计入「段位进度」的竞技分（0…`RankPointConstants.dailyCompetitiveProgressCap`）。
    func competitiveDailyRankProgressPointsCreditedToday() -> Int {
        refreshCompetitiveDailyPointsBucketIfStale()
        return defaults.integer(forKey: competitiveDailyCreditPointsKey)
    }

    /// 今日段位进度额度已用尽（再完成任务的竞技分超额部分只折算身价资产）。
    var isDailyRankProgressCreditFullyConsumed: Bool {
        competitiveDailyRankProgressPointsCreditedToday() >= RankPointConstants.dailyCompetitiveProgressCap
    }

    /// 同步自然日并刷新 `currentEnergy`（跨日重置为满额）。
    func refreshCurrentEnergyIfNewCalendarDay() {
        let calendar = Calendar.current
        guard let todayStart = calendar.dateInterval(of: .day, for: Date())?.start else { return }
        let stamp = todayStart.timeIntervalSince1970
        if let raw = defaults.object(forKey: currentEnergyDayStartKey) as? TimeInterval,
           calendar.isDate(Date(timeIntervalSince1970: raw), inSameDayAs: todayStart) {
            let stored = defaults.integer(forKey: currentEnergyPointsKey)
            currentEnergy = min(EnergySystemConstants.initialDailyMaximum, max(0, stored))
            return
        }
        defaults.set(stamp, forKey: currentEnergyDayStartKey)
        currentEnergy = EnergySystemConstants.initialDailyMaximum
        defaults.set(currentEnergy, forKey: currentEnergyPointsKey)
    }

    /// 结算或计时结束后扣减认知带宽（不低于 0）。
    func consumeEnergy(_ action: EnergyConsumingAction) {
        refreshCurrentEnergyIfNewCalendarDay()
        let debit = energyDebitPoints(for: action)
        currentEnergy = max(0, currentEnergy - debit)
    }

    /// 难题对话转化的补丁子步骤被勾选完成时入账（默认 +2 竞技分，受每日段位进度上限约束）。
    @discardableResult
    func awardCompetitiveScoreForCoachPatch(desiredGain: Int = 2) -> Int {
        appendCompetitiveScoreApplyingDailyCap(desiredGain: max(0, desiredGain)).applied
    }

    /// 将补丁步骤写入当前持久化 `TaskSOP` 的当前阶段（插在正在进行的步骤之后）。
    func insertPatchStepIntoCurrentTaskSOP(description: String, estimatedMinutes: Int = 5, isUrgent: Bool = false) {
        guard var sop = currentTaskSOP else { return }
        sop.insertPatchStep(description: description, estimatedMinutes: estimatedMinutes, isUrgent: isUrgent)
        currentTaskSOP = sop
    }

    private func appendCompetitiveScoreApplyingDailyCap(desiredGain: Int) -> (applied: Int, capped: Bool) {
        guard desiredGain > 0 else { return (0, false) }
        refreshCompetitiveDailyPointsBucketIfStale()
        let usedToday = defaults.integer(forKey: competitiveDailyCreditPointsKey)
        let room = max(0, RankPointConstants.dailyCompetitiveProgressCap - usedToday)
        let applied = min(desiredGain, room)
        guard applied > 0 else { return (0, true) }
        competitiveScore += applied
        defaults.set(usedToday + applied, forKey: competitiveDailyCreditPointsKey)
        return (applied, applied < desiredGain)
    }

    /// 在竞技分已达软顶、里程碑未齐时，把仍获得的经验记入「闸外池」，晋级成功时按比例折成竞技分。
    func noteExperienceGainedWhileCompetitiveSoftCapped(_ xpDelta: Int) {
        guard xpDelta > 0 else { return }
        guard isCompetitiveScorePoolLocked(rankIndex: rankIndex, competitiveScore: competitiveScore, milestoneCount: milestoneCount) else {
            return
        }
        let banked = defaults.integer(forKey: softCapOverflowXpBankKey) + xpDelta
        defaults.set(banked, forKey: softCapOverflowXpBankKey)
    }

    /// 凭里程碑完成大段晋级后调用：释放闸外经验折算的竞技分增量，并返回用于 UI 展示的 bonus。
    @discardableResult
    func flushCompetitiveCompensationFromSoftCapOverflowXP() -> Int {
        let banked = max(0, defaults.integer(forKey: softCapOverflowXpBankKey))
        guard banked > 0 else { return 0 }
        let bonus = max(0, Int((Double(banked) * RankPointConstants.softCapOverflowXpToCompetitiveRatio).rounded()))
        guard bonus > 0 else { return 0 }
        defaults.set(0, forKey: softCapOverflowXpBankKey)
        competitiveScore += bonus
        return bonus
    }

    func clearCompetitiveSoftCapOverflowXPBankOnly() {
        defaults.removeObject(forKey: softCapOverflowXpBankKey)
    }

    var bankedOverflowXPFromCompetitiveSoftCap: Int {
        max(0, defaults.integer(forKey: softCapOverflowXpBankKey))
    }

    /// 当前大段软顶分数（无则 nil，如青铜/王者）。
    var currentMajorTierCompetitiveSoftCap: Int? {
        let major = max(0, rankIndex / rankSubTierCount())
        return majorTierCompetitiveSoftCap(majorIndex: major)
    }

    /// 钻石及以上段位：任意任务完成视为活跃，重置「待机衰减」计时。
    func recordEngagementForHighRankDecayWatch() {
        guard isDiamondTierOrHigher(rankIndex: rankIndex) else {
            defaults.removeObject(forKey: highRankLastActivityTsKey)
            defaults.removeObject(forKey: highRankLastDecayDayStartKey)
            return
        }
        defaults.set(Date().timeIntervalSince1970, forKey: highRankLastActivityTsKey)
    }

    /// 钻石 / 星耀 / 王者：`lastActive` 距今超过 3 天时，每个 **自然日** 至多扣除一次竞技分。
    func applyHighRankIdleCompetitiveDecayIfNeeded() {
        guard isDiamondTierOrHigher(rankIndex: rankIndex) else {
            defaults.removeObject(forKey: highRankLastActivityTsKey)
            defaults.removeObject(forKey: highRankLastDecayDayStartKey)
            return
        }

        let now = Date().timeIntervalSince1970
        if defaults.object(forKey: highRankLastActivityTsKey) == nil {
            defaults.set(now, forKey: highRankLastActivityTsKey)
            return
        }
        guard let lastAct = defaults.object(forKey: highRankLastActivityTsKey) as? TimeInterval else {
            defaults.set(now, forKey: highRankLastActivityTsKey)
            return
        }

        let idleSeconds = now - lastAct
        let threshold = Double(RankPointConstants.diamondTierIdleWholeDaysBeforeDecay) * 24 * 60 * 60
        guard idleSeconds > threshold else { return }

        let calendar = Calendar.current
        guard let todayStart = calendar.dateInterval(of: .day, for: Date())?.start else { return }
        if let lastDecay = defaults.object(forKey: highRankLastDecayDayStartKey) as? TimeInterval,
           calendar.isDate(Date(timeIntervalSince1970: lastDecay), inSameDayAs: todayStart) {
            return
        }

        let take = min(RankPointConstants.diamondPlusDailyIdleDecayPoints, competitiveScore)
        if take > 0 {
            competitiveScore = max(0, competitiveScore - take)
        }
        defaults.set(todayStart.timeIntervalSince1970, forKey: highRankLastDecayDayStartKey)
    }

    /// 专注任务快照唯一入口：统一写入，禁止 View 层直接赋值造成字段丢失。
    func startFocusTask(snapshot: ActiveFocusTaskSnapshot) {
        self.currentActiveTask = snapshot
        TelemetryTracker.shared.track(
            "focus_start_clicked",
            properties: [
                "action_id": snapshot.id,
                "estimated_minutes": snapshot.estimatedMinutes,
                "page_source": "action_page",
            ]
        )
        TelemetryTracker.shared.track(
            "focus_session_started",
            properties: [
                "action_id": snapshot.id,
                "focus_duration_planned": snapshot.estimatedMinutes,
            ]
        )
    }

    func initiateSOPStepFocus(stepID: UUID, stageIndex: Int, title: String, minutes: Int, taskID: String) {
        // 强力写入：一次性把所有身份证信息焊死
        let snapshot = ActiveFocusTaskSnapshot(
            id: taskID,
            title: title,
            estimatedMinutes: minutes,
            stepID: stepID,
            stageIndex: stageIndex
        )
        self.currentActiveTask = snapshot
        // 强制通知
        self.objectWillChange.send()
        print("📦 [SOP-SYNC] 启动器已锁定步骤: \(title), ID: \(stepID)")
    }

    /// SOP 步骤专注启动快捷入口（内部仍走 `startFocusTask(snapshot:)` 单入口）。
    func startSOPTaskFocus(title: String, minutes: Int, stepID: UUID, stageIndex: Int) {
        startFocusTask(
            snapshot: ActiveFocusTaskSnapshot(
                id: UUID().uuidString,
                title: title,
                estimatedMinutes: minutes,
                stepID: stepID,
                stageIndex: stageIndex
            )
        )
        print("📦 [SOP-SYNC] 发货成功！已锁定步骤 ID: \(stepID)")
    }

    /// 完成结算闭环：仅根据 `activeStepPointer` 精准更新怪兽步骤状态。
    func finalizeSOPStepCompletion() {
        guard let pointer = activeStepPointer else { return }
        let mid = pointer.monsterID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !mid.isEmpty else {
            activeStepPointer = nil
            return
        }
        guard let data = defaults.data(forKey: Self.insightTamingMonstersStorageKey),
              var monsters = try? JSONDecoder().decode([InsightTamingMonster].self, from: data),
              let monsterIndex = monsters.firstIndex(where: { $0.id == mid })
        else {
            activeStepPointer = nil
            return
        }
        guard let stepIndex = monsters[monsterIndex].sopSteps.firstIndex(where: { $0.id == pointer.stepID }) else {
            activeStepPointer = nil
            return
        }
        monsters[monsterIndex].sopSteps[stepIndex].status = .done
        let total = monsters[monsterIndex].sopSteps.count
        let done = monsters[monsterIndex].sopSteps.filter { $0.status == .done }.count
        monsters[monsterIndex].progress = total > 0 ? Double(done) / Double(total) : 0
        saveMonsters(monsters)
        self.objectWillChange.send()
        activeStepPointer = nil
    }

    /// 唯一入口：完成任务后的竞技分清算（精简段位：专注分 + 任务分，每日最多 `dailyCompetitiveProgressCap` 分；超额按身价公式边际折算入 `assetReward`）。
    func settleCompetitiveScoreFromTaskCompletion(
        taskType: GameTaskType,
        elapsedSeconds: Int,
        taskDifficulty: Int,
        suppressCompetitivePointsForBackgroundAway: Bool = false,
        abyssCumulativeDepthForfeit: Bool = false
    ) -> CompetitiveTaskSettlementResult {
        self.finalizeSOPStepCompletion()
        refreshCurrentEnergyIfNewCalendarDay()
        let energyBeforeSettlement = currentEnergy
        // 精力 **严格大于 0** 时发放竞技分（CP）；否则 CP 为 0（日上限溢出折算身价仍仅在有 desired 时发生）。
        let competitiveCPIncomeAllowed = energyBeforeSettlement > 0

        var lines: [String] = []
        noteAccumulatedActiveDayIfNewCalendarDay()

        let focusMinutes = Int((Double(max(0, elapsedSeconds)) / 60.0).rounded())
        let safeDifficulty = min(3, max(1, taskDifficulty))
        let focusPts = pointsFromFocusElapsedSeconds(elapsedSeconds)
        let taskBasePts = taskCompetitiveBasePoints(taskType: taskType)
        let taskPts = calculateTaskScore(baseScore: taskBasePts, difficulty: safeDifficulty)
        let desired: Int = {
            guard competitiveCPIncomeAllowed else { return 0 }
            if suppressCompetitivePointsForBackgroundAway || abyssCumulativeDepthForfeit { return 0 }
            return focusPts + taskPts
        }()
        let credit = appendCompetitiveScoreApplyingDailyCap(desiredGain: desired)
        let overflowPoints = max(0, desired - credit.applied)
        let overflowWealthAsset = overflowPoints * RankPointConstants.wealthAssetPerOverflowCompetitivePoint
        if overflowWealthAsset > 0 {
            assetReward += overflowWealthAsset
        }

        consumeEnergy(.settleTask(type: taskType, focusElapsedSeconds: elapsedSeconds))

        if abyssCumulativeDepthForfeit {
            lines.append("深渊模式：切屏累计超过 30 秒；本场竞技分 +0。")
        } else if suppressCompetitivePointsForBackgroundAway {
            lines.append("记录：离开应用超过 30 秒；本场竞技分 +0。")
        } else if !competitiveCPIncomeAllowed {
            lines.append("认知过载：本场竞技分（CP）为 0；等级经验与身价按原规则正常累积。")
            lines.append("本次竞技分 +0 分。")
        } else {
            lines.append("专注 \(focusMinutes) 分钟：+\(focusPts) 分。")
            lines.append("\(taskType.rawValue)任务（难度×\(safeDifficulty)）：+\(taskPts) 分。")
            if credit.capped {
                lines.append("每日段位进度上限 \(RankPointConstants.dailyCompetitiveProgressCap) 分，本次实际入账 +\(credit.applied) 分。")
            } else {
                lines.append("本次竞技分 +\(credit.applied) 分。")
            }
        }
        let settlement = CompetitiveTaskSettlementResult(
            pointsAwarded: credit.applied,
            detailMessages: lines,
            overflowWealthAssetFromDailyCap: overflowWealthAsset,
            skippedCompetitiveDueToInsufficientSpirit: !competitiveCPIncomeAllowed
        )
        let actionId = currentActiveTask?.id ?? "unknown"
        let completed = elapsedSeconds > 0 && !suppressCompetitivePointsForBackgroundAway && !abyssCumulativeDepthForfeit
        TelemetryTracker.shared.track(
            completed ? "focus_session_completed" : "focus_session_failed",
            properties: [
                "action_id": actionId,
                "focus_duration_actual": max(0, Int((Double(max(0, elapsedSeconds)) / 60.0).rounded())),
                "completed_status": completed ? "completed" : "failed",
                "completion_method": suppressCompetitivePointsForBackgroundAway ? "background_away" : (abyssCumulativeDepthForfeit ? "abyss_forfeit" : "normal"),
            ]
        )
        if completed {
            TelemetryTracker.shared.track(
                "action_completed_confirmed",
                properties: [
                    "action_id": actionId,
                    "completed_status": "completed",
                ]
            )
        }
        return settlement
    }

    /// 「待突破」横幅：大段卡点 + 竞技分 + 里程碑已满（尚未校验累计活跃天数）。
    func refreshPromotionEligibleFlag() {
        let next = isPromotionScoreAndMilestoneReady(
            rankIndex: rankIndex,
            competitiveScore: competitiveScore,
            milestoneCount: milestoneCount
        )
        guard promotionPending != next else { return }
        promotionPending = next
    }

    func dismissPromotionRequirementsGuidanceAlert() {
        promotionGuidancePresented = false
    }

    func runMutedPromotionGuidanceEmittingForBatchWrites(_ writes: () -> Void) {
        promotionGuidanceReconcileSuspended = true
        writes()
        promotionGuidanceReconcileSuspended = false
        capturePromotionGuidanceBaseline()
    }

    /// 加满竞技分/里程碑调试键：始终弹出清单（与设计稿一致）。
    func presentPromotionGuidanceAfterDebugToolbarTap() {
        if let summary = promotionGuidanceSnapshot() {
            promotionGuidanceAlertTitle = summary.alertTitle
            promotionGuidanceAlertMessage = summary.alertMessage
        } else {
            promotionGuidanceAlertTitle = "晋升下一个大段位还需要："
            promotionGuidanceAlertMessage = """
1️⃣竞技分达标 ✅
2️⃣里程碑上传凭证 ✅
3️⃣累积自律 ✅
"""
        }
        promotionGuidancePresented = true
        capturePromotionGuidanceBaseline()
    }

    private func promotionGuidanceSnapshot() -> PromotionNextMajorChecklistSummary? {
        promotionNextMajorChecklistSummary(
            rankIndex: rankIndex,
            competitiveScore: competitiveScore,
            milestoneCount: milestoneCount,
            accumulatedActiveDays: accumulatedActiveDays,
            rankConfigs: Self.rankConfigs
        )
    }

    private func capturePromotionGuidanceBaseline() {
        guard let summary = promotionGuidanceSnapshot() else {
            memorizedPromotionRelevantMetCount = nil
            return
        }
        memorizedPromotionRelevantMetCount = (rankIndex, summary.satisfiedCount)
    }

    private func maybeEmitPromotionGuidanceAfterRelevantProgress() {
        guard !promotionGuidanceReconcileSuspended else { return }
        guard let summary = promotionGuidanceSnapshot() else {
            memorizedPromotionRelevantMetCount = nil
            return
        }
        let previous = memorizedPromotionRelevantMetCount
        memorizedPromotionRelevantMetCount = (rankIndex, summary.satisfiedCount)
        guard let previous, previous.rankIndex == rankIndex else {
            return
        }
        guard summary.satisfiedCount > previous.satisfied else { return }

        promotionGuidanceAlertTitle = summary.alertTitle
        promotionGuidanceAlertMessage = summary.alertMessage
        promotionGuidancePresented = true
    }

    /// 本条会话已计入「合规专注」，若为本自然日首次则 **`accumulatedActiveDays` += 1**。
    private func noteAccumulatedActiveDayIfNewCalendarDay() {
        let calendar = Calendar.current
        guard let todayStart = calendar.dateInterval(of: .day, for: Date())?.start else { return }
        let stamp = todayStart.timeIntervalSince1970
        if let raw = defaults.object(forKey: accumulatedActiveLastCountedDayStartKey) as? TimeInterval {
            let lastDay = Date(timeIntervalSince1970: raw)
            if calendar.isDate(lastDay, inSameDayAs: todayStart) { return }
        }
        accumulatedActiveDays += 1
        defaults.set(stamp, forKey: accumulatedActiveLastCountedDayStartKey)
    }

    private func refreshMainlineCompetitiveDailyBucketIfStale() {
        let calendar = Calendar.current
        guard let todayStart = calendar.dateInterval(of: .day, for: Date())?.start else { return }
        let stamp = todayStart.timeIntervalSince1970
        if let raw = defaults.object(forKey: mainLineDailyCreditDayStartKey) as? TimeInterval,
           calendar.isDate(Date(timeIntervalSince1970: raw), inSameDayAs: todayStart) {
            return
        }
        defaults.set(stamp, forKey: mainLineDailyCreditDayStartKey)
        defaults.set(0, forKey: mainLineDailyCreditCountKey)
    }

    private func refreshCompetitiveDailyPointsBucketIfStale() {
        let calendar = Calendar.current
        guard let todayStart = calendar.dateInterval(of: .day, for: Date())?.start else { return }
        let stamp = todayStart.timeIntervalSince1970
        if let raw = defaults.object(forKey: mainLineDailyCreditDayStartKey) as? TimeInterval,
           calendar.isDate(Date(timeIntervalSince1970: raw), inSameDayAs: todayStart) {
            return
        }
        defaults.set(stamp, forKey: mainLineDailyCreditDayStartKey)
        defaults.set(0, forKey: competitiveDailyCreditPointsKey)
        defaults.set(0, forKey: mainLineDailyCreditCountKey)
    }

    private func registerMainlineCompetitiveSettlementSuccessIfNeeded() {
        refreshMainlineCompetitiveDailyBucketIfStale()
        let n = defaults.integer(forKey: mainLineDailyCreditCountKey)
        defaults.set(n + 1, forKey: mainLineDailyCreditCountKey)
    }

    /// 在「同一天内多次完成任务」不改变 streak；跨日连贯则累加。
    /// - Returns: 若当前 **`streak >= 7`**，本笔结算的心流分项适用 +20% 意志 BUFF（见 `focusPointsWithSevenDayStreakBuff`）。
    private func bumpFocusCalendarStreakReturningSevenDayBonus() -> Bool {
        let calendar = Calendar.current
        guard let todayStart = calendar.dateInterval(of: .day, for: Date())?.start else {
            return false
        }
        let todayStamp = todayStart.timeIntervalSince1970
        guard let rawLast = defaults.object(forKey: streakLastDayStartKey) as? TimeInterval else {
            defaults.set(todayStamp, forKey: streakLastDayStartKey)
            defaults.set(1, forKey: streakConsecutiveDaysKey)
            return false
        }
        let lastDay = Date(timeIntervalSince1970: rawLast)

        if calendar.isDate(lastDay, inSameDayAs: todayStart) {
            return defaults.integer(forKey: streakConsecutiveDaysKey) >= 7
        }

        let newCount: Int
        if let yesterdayStart = calendar.date(byAdding: .day, value: -1, to: todayStart),
           calendar.isDate(lastDay, inSameDayAs: yesterdayStart) {
            newCount = defaults.integer(forKey: streakConsecutiveDaysKey) + 1
        } else {
            newCount = 1
        }
        defaults.set(todayStamp, forKey: streakLastDayStartKey)
        defaults.set(newCount, forKey: streakConsecutiveDaysKey)
        return newCount >= 7
    }

    func calculateWealth() -> Int {
        competitiveScore * 10 + max(0, milestoneCount) * 100 + max(0, accumulatedActiveDays) * 50 + max(0, assetReward)
    }

    var scoreWealthModule: ScoreWealthModule {
        ScoreWealthModule(
            competitiveScore: competitiveScore,
            wealth: calculateWealth(),
            wealthFormula: "身价=竞技分×10+里程碑×100+累计活跃天数×50+奖励资产"
        )
    }

    func refreshMilestoneCountIfPossible() {
        guard let raw = defaults.string(forKey: "game_milestone_certificates_v2"),
              let data = raw.data(using: .utf8),
              let array = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            return
        }
        milestoneCount = array.count
    }

    /// Reset gameplay progress and related persisted stats.
    func resetAllProgress() {
        level = 1
        xp = 0
        competitiveScore = RankPointConstants.initialCompetitivePoints
        assetReward = 0
        rankIndex = 0
        promotionPending = false
        milestoneCount = 0
        accumulatedActiveDays = 0
        defaults.removeObject(forKey: lastMainLineCompletionKey)
        defaults.removeObject(forKey: softCapOverflowXpBankKey)
        defaults.removeObject(forKey: highRankLastActivityTsKey)
        defaults.removeObject(forKey: highRankLastDecayDayStartKey)
        defaults.removeObject(forKey: accumulatedActiveLastCountedDayStartKey)
        defaults.removeObject(forKey: mainLineDailyCreditDayStartKey)
        defaults.removeObject(forKey: mainLineDailyCreditCountKey)
        defaults.removeObject(forKey: competitiveDailyCreditPointsKey)
        defaults.removeObject(forKey: "game_state_competitive_energy_v1")
        defaults.removeObject(forKey: currentEnergyDayStartKey)
        defaults.removeObject(forKey: currentEnergyPointsKey)

        let keysToClear = [
            "game_total_xp_v1",
            "game_total_coins_v1",
            "game_total_energy_v1",
            "action_tasks_v2",
            "game_milestone_certificates_v2",
            streakLastDayStartKey,
            streakConsecutiveDaysKey,
            "game_inventory_v1",
            "game_chest_opened_v1",
            "user_total_focus_seconds_v1",
            "user_total_focus_minutes_v1",
            "user_calendar_focus_seconds_today_v1",
            "user_calendar_focus_day_anchor_v1",
            "user_level_reward_milestone_v1",
            "user_level_milestone_claimed_v2",
            "user_monsters_tamed_v1",
            "user_gates_attacked_v1",
            "user_guardian_rapport_v1"
        ]
        keysToClear.forEach { defaults.removeObject(forKey: $0) }
        defaults.removeObject(forKey: versionedProjectsKey)
        versionedProjects = []
        dismissPromotionRequirementsGuidanceAlert()
        memorizedPromotionRelevantMetCount = nil
        capturePromotionGuidanceBaseline()
        refreshCurrentEnergyIfNewCalendarDay()
    }

    /// 调试桥接：统一写入累计活跃天数与连续日历 streak，避免各页面口径分离。
    func debugSetFocusDaysForPromotionCheck(_ days: Int) {
        let safeDays = max(0, days)
        accumulatedActiveDays = safeDays

        let calendar = Calendar.current
        if let todayStart = calendar.dateInterval(of: .day, for: Date())?.start {
            defaults.set(todayStart.timeIntervalSince1970, forKey: streakLastDayStartKey)
        }
        defaults.set(safeDays, forKey: streakConsecutiveDaysKey)
    }

    // MARK: - 认知 · 烦恼 SOP（与 `CognitionViewModel` 共用同一 UserDefaults 键）

    /// 与 `CognitionViewModel` 内 `monstersKey` 保持一致。
    private static let insightTamingMonstersStorageKey = "insightTamingMonsters.v1"

    private func saveMonsters(_ monsters: [InsightTamingMonster]) {
        if let out = try? JSONEncoder().encode(monsters) {
            defaults.set(out, forKey: Self.insightTamingMonstersStorageKey)
        }
        DispatchQueue.main.async {
            NotificationCenter.default.post(name: .insightTamingMonstersDidPersist, object: nil)
        }
    }

    func recordVersionUpdateSignal(troubleName rawTroubleName: String, trigger: String, reason: String) {
        let troubleName = rawTroubleName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "当前烦恼" : rawTroubleName
        var all = versionedProjects
        let now = Date().timeIntervalSince1970
        if let idx = all.firstIndex(where: { $0.troubleName == troubleName }) {
            var p = all[idx]
            let nextVersion = nextVersionTag(from: p.currentVersion)
            p.currentVersion = nextVersion
            p.revisions.append(
                ProjectRevision(
                    id: UUID().uuidString,
                    version: nextVersion,
                    trigger: trigger,
                    reason: reason,
                    createdAt: now
                )
            )
            all[idx] = p
        } else {
            let firstVersion = "v1.1"
            let project = VersionedProject(
                id: UUID().uuidString,
                troubleName: troubleName,
                currentVersion: firstVersion,
                revisions: [
                    ProjectRevision(
                        id: UUID().uuidString,
                        version: firstVersion,
                        trigger: trigger,
                        reason: reason,
                        createdAt: now
                    ),
                ]
            )
            all.insert(project, at: 0)
        }
        versionedProjects = all
        if let data = try? JSONEncoder().encode(all) {
            defaults.set(data, forKey: versionedProjectsKey)
        }
        NotificationCenter.default.post(
            name: .insightVersionUpdateRequired,
            object: ["trouble_name": troubleName, "trigger": trigger, "reason": reason]
        )
    }

    private func nextVersionTag(from current: String) -> String {
        let lower = current.lowercased()
        guard lower.hasPrefix("v"),
              let majorMinor = lower.dropFirst().split(separator: ".").first.map(String.init),
              let major = Int(majorMinor)
        else { return "v1.1" }
        let parts = lower.dropFirst().split(separator: ".")
        let minor = (parts.count > 1 ? Int(parts[1]) : nil) ?? 0
        return "v\(major).\(minor + 1)"
    }
}
