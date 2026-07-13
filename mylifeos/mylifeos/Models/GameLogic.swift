//
//  GameLogic.swift
//  mylifeos
//

import Foundation

enum GameTaskType: String, Codable, CaseIterable {
    case mainLine = "主线"
    case sideLine = "支线"
}

struct RankDisplay: Codable, Equatable {
    let title: String
    let icon: String
}

func rankBadgeAsset(forRankIndex rankIndex: Int) -> String {
    switch currentRankTier(forRankIndex: rankIndex) {
    case .bronze: return "98fc"
    case .silver: return "5005"
    case .gold: return "d337"
    case .platinum: return "223f"
    case .diamond: return "505f2"
    case .star: return "c715"
    case .king: return "88b8"
    }
}

private let rankMajorTiers: [(name: String, icon: String)] = [
    ("青铜", "🥉"),
    ("白银", "🥈"),
    ("黄金", "🥇"),
    ("铂金", "💠"),
    ("钻石", "💎"),
    ("星耀", "🌟"),
    ("王者", "👑")
]

private let rankSubTiers: [String] = ["III", "II", "I"]
private let xpPerSubTier = 100

func rankSubTierCount() -> Int {
    max(1, rankSubTiers.count)
}

func calculateRank(totalXP: Int) -> RankDisplay {
    let safeXP = max(0, totalXP)
    let totalSubTiers = rankMajorTiers.count * rankSubTiers.count
    let index = min(safeXP / xpPerSubTier, totalSubTiers - 1)
    let major = index / rankSubTiers.count
    let sub = index % rankSubTiers.count
    let tier = rankMajorTiers[major]
    return RankDisplay(title: "\(tier.name) \(rankSubTiers[sub])", icon: tier.icon)
}

func totalRankLevels() -> Int {
    rankMajorTiers.count * rankSubTierCount()
}

func rankDisplay(forRankIndex index: Int) -> RankDisplay {
    let clamped = max(0, min(index, totalRankLevels() - 1))
    let major = clamped / rankSubTiers.count
    let sub = clamped % rankSubTiers.count
    let tier = rankMajorTiers[major]
    return RankDisplay(title: "\(tier.name) \(rankSubTiers[sub])", icon: tier.icon)
}

/// 与晋升庆祝页「晋升后」一致：大段 `III` 为 0 颗亮星，随 `II`、`I` 递增至 2 颗（`rankIndex % 3`）。
func rankSubTierLitStarCount(forRankIndex rankIndex: Int) -> Int {
    let clamped = max(0, min(rankIndex, totalRankLevels() - 1))
    return clamped % rankSubTierCount()
}

// MARK: - 认知带宽 / 精力（保护竞技分含金量）

enum EnergySystemConstants {
    /// `currentEnergy` 每日自然日切换时重置为该值。
    static let initialDailyMaximum: Int = 100
    static let mainLineSettlementCost: Int = 30
    static let sideLineSettlementCost: Int = 10
    /// 专注每分钟消耗（即 5 点/小时 = 0.083…/分钟）。
    static let focusCostPerMinute: Double = 5.0 / 60.0
}

enum EnergyConsumingAction: Equatable {
    /// 行动页任务结算一次（含本条专注时长对应的专注扣点）。
    case settleTask(type: GameTaskType, focusElapsedSeconds: Int)
}

/// `consumeEnergy` 使用的扣点总量（整数；专注按 0.083 点/分钟四舍五入）。
func energyDebitPoints(for action: EnergyConsumingAction) -> Int {
    switch action {
    case let .settleTask(type, elapsed):
        let base = type == .mainLine ? EnergySystemConstants.mainLineSettlementCost : EnergySystemConstants.sideLineSettlementCost
        let focusDrain = max(0, Int((Double(max(0, elapsed)) / 60.0 * EnergySystemConstants.focusCostPerMinute).rounded()))
        return base + focusDrain
    }
}

#if DEBUG
/// 模拟「狂人」连续主线 + 专注后的精力与 CP 许可（控制台核对用）。
func debugPrintMadUserEnergySimulationScenario() {
    var energy = EnergySystemConstants.initialDailyMaximum
    let mainPerHourSeconds = 3600
    let debitPerMainHour = energyDebitPoints(for: .settleTask(type: .mainLine, focusElapsedSeconds: mainPerHourSeconds))
    print("=== DEBUG 精力模拟：每条主线按 1h 专注扣点=\(debitPerMainHour)，起点精力=\(energy) ===")
    for i in 1...3 {
        let cpOK = energy > 0
        energy = max(0, energy - debitPerMainHour)
        print("第\(i)条主线后：精力=\(energy)，本条结算前 CP 可发=\(cpOK)")
    }
    let cp4OK = energy > 0
    let energyBefore4th = energy
    energy = max(0, energy - debitPerMainHour)
    print("第4条主线：结算前精力=\(energyBefore4th)，CP 可发=\(cp4OK)；结算后精力=\(energy)")
    print("XP：上述任一条任务只要完成专注，等级经验均 100% 入账（与精力/CP 无关）。")
    print("活跃天：当日首次合规结算即 +1，与精力是否归零无关。")
}
#endif

/// 段位 `rankIndex` 所属 **大段位** 下标：0 青铜 … 6 王者。
func rankMajorTierIndex(forRankIndex index: Int) -> Int {
    let clamped = max(0, min(index, totalRankLevels() - 1))
    return clamped / rankSubTierCount()
}

/// 大段晋级奖励金币（平滑曲线）：白银 300、黄金 800、铂金 2_000、钻石 5_000、星耀 9_000、王者 15_000。
func promotionGoldCoinsForMajorTier(_ majorTierIndex: Int) -> Int {
    switch max(0, min(majorTierIndex, rankMajorTiers.count - 1)) {
    case 1: return 300
    case 2: return 800
    case 3: return 2_000
    case 4: return 5_000
    case 5: return 9_000
    case 6: return 15_000
    default: return 0
    }
}

/// 与宝箱外观文案对应：「青铜宝箱」「白银宝箱」…
func promotionChestRewardTitle(forMajorTierIndex majorTierIndex: Int) -> String {
    let idx = max(0, min(majorTierIndex, rankMajorTiers.count - 1))
    return "\(rankMajorTiers[idx].name)宝箱"
}

/// 晋升到目标大段位时的统一奖励包（用于庆祝页展示和真实入账，避免 UI 与规则脱节）。
func promotionRewardForMajorTier(_ majorTierIndex: Int) -> RankPromotionReward {
    let major = max(0, min(majorTierIndex, rankMajorTiers.count - 1))
    let coins = promotionGoldCoinsForMajorTier(major)
    let chestCount: Int
    switch major {
    case 0...2: chestCount = 1
    case 3...4: chestCount = 2
    default: chestCount = 3
    }
    let assetValue = max(0, Int((Double(coins) * 0.6).rounded()))
    let xpReward = max(500, coins / 2)
    return RankPromotionReward(
        goldCoins: coins,
        assetValue: assetValue,
        chestCount: chestCount,
        chestTitle: promotionChestRewardTitle(forMajorTierIndex: major),
        xpReward: xpReward
    )
}

/// 晋升到某个具体小段位的奖励。大段 `III` 给完整晋段奖励，`II` / `I` 给小段奖励，避免青铜小段晋升显示全 0。
func promotionReward(forTargetRankIndex targetRankIndex: Int) -> RankPromotionReward {
    let target = max(1, min(targetRankIndex, totalRankLevels() - 1))
    let major = rankMajorTierIndex(forRankIndex: target)
    let subTierMultiplier: [Double] = [1.0, 0.35, 0.55]
    let sub = min(target % rankSubTierCount(), subTierMultiplier.count - 1)
    let majorCoins = max(80, promotionGoldCoinsForMajorTier(major))
    let coins = max(20, Int((Double(majorCoins) * subTierMultiplier[sub]).rounded()))
    let baseChest = promotionRewardForMajorTier(major).chestCount
    let chestCount = sub == 0 ? baseChest : 1
    let assetValue = max(0, Int((Double(coins) * 0.6).rounded()))
    let xpReward = max(100, coins / 2)
    return RankPromotionReward(
        goldCoins: coins,
        assetValue: assetValue,
        chestCount: chestCount,
        chestTitle: promotionChestRewardTitle(forMajorTierIndex: major),
        xpReward: xpReward
    )
}

/// 段位提升祝贺页三项能力条的展示上限（与当前大段成长曲线挂钩，填满表示达到该档「进阶」标尺）。
func promotionCelebrateAbilityTierCaps(forMajorTier majorTierIndex: Int) -> (focusMinutes: Int, monsters: Int, gates: Int) {
    let m = max(0, min(majorTierIndex, 6))
    let focusBands = [120, 260, 600, 1_200, 2_400, 3_600, 5_000]
    let monsterBands = [8, 14, 24, 40, 70, 120, 190]
    let gatesBands = [2, 4, 7, 12, 20, 32, 50]
    return (focusBands[m], monsterBands[m], gatesBands[m])
}

/// 达到某个小段位需要具备的行动条件，用于晋升页展示「前一段位要求 -> 新段位要求」。
func rankPromotionAbilityRequirement(forRankIndex rankIndex: Int) -> RankPromotionAbilityRequirement {
    let clamped = max(0, min(rankIndex, totalRankLevels() - 1))
    let major = rankMajorTierIndex(forRankIndex: clamped)
    let sub = clamped % rankSubTierCount()
    let caps = promotionCelebrateAbilityTierCaps(forMajorTier: major)
    let ratios: [Double] = [1.0 / 3.0, 2.0 / 3.0, 1.0]
    let ratio = ratios[min(sub, ratios.count - 1)]
    return RankPromotionAbilityRequirement(
        focusMinutes: max(1, Int((Double(caps.focusMinutes) * ratio).rounded(.up))),
        monsters: max(1, Int((Double(caps.monsters) * ratio).rounded(.up))),
        gates: max(1, Int((Double(caps.gates) * ratio).rounded(.up)))
    )
}

func promotionCelebrateAbilityBarProgress(current: Int, tierCap: Int) -> CGFloat {
    let denom = max(1, tierCap)
    return CGFloat(min(Double(max(0, current)) / Double(denom), 1))
}

func isMajorPromotionGate(rankIndex: Int) -> Bool {
    let sub = rankIndex % rankSubTierCount()
    return sub == rankSubTierCount() - 1
}

func xpReward(taskType: GameTaskType) -> Int {
    taskType == .mainLine ? 20 : 10
}

struct MilestoneCompletion: Codable, Equatable, Identifiable {
    let id: UUID
    let milestoneTitle: String
    let vouchers: [String]
    let completedAt: Date

    init(
        id: UUID = UUID(),
        milestoneTitle: String,
        vouchers: [String],
        completedAt: Date = Date()
    ) {
        self.id = id
        self.milestoneTitle = milestoneTitle
        self.vouchers = vouchers
        self.completedAt = completedAt
    }
}

struct UserProgress: Codable, Equatable {
    var competitivePoints: Int = RankPointConstants.initialCompetitivePoints  // default 0
    var totalFocusTime: Int = 0
    var monstersTamed: Int = 0
    var gatesAttacked: Int = 0
    var milestonesCompleted: [MilestoneCompletion] = []
}

enum RankTier: String, Codable, CaseIterable {
    case bronze = "青铜"
    case silver = "白银"
    case gold = "黄金"
    case platinum = "铂金"
    case diamond = "钻石"
    case star = "星耀"
    case king = "王者"
}

struct RankInfo: Codable, Equatable {
    let tier: RankTier
    let title: String
    let minPoints: Int
    let nextTierMinPoints: Int?
}

struct PromotionEligibilityResult: Equatable {
    let canPromote: Bool
    let targetTier: RankTier?
    let requiredScore: Int?
    let requiredActiveDays: Int?
    let requiredMilestones: Int?
    let blockingReasons: [String]
}

struct RankPromotionRequirement: Equatable {
    let tier: RankTier
    let score: Int
    let activeDays: Int
    let milestones: Int
}

struct RankPromotionReward: Equatable {
    let goldCoins: Int
    let assetValue: Int
    let chestCount: Int
    let chestTitle: String
    let xpReward: Int
}

struct RankPromotionAbilityRequirement: Equatable {
    let focusMinutes: Int
    let monsters: Int
    let gates: Int
}

enum RankPointConstants {
    /// 超出「每日段位进度上限」的竞技分收益，按身价公式中与竞技分相同边际折算入 `assetReward`（竞技分每 1 分对应身价 +10）。
    static let wealthAssetPerOverflowCompetitivePoint = 10
    /// 新账号竞技分从 0 起算；段位完全由阈值与晋级赛把关。
    static let initialCompetitivePoints = 0
    static let focusPointsPerHourFirstBand = 10
    static let focusPointsPerHourSecondBand = 15
    static let focusPointsPerHourThirdBand = 20
    static let focusPointsPerMinute: Double = Double(focusPointsPerHourFirstBand) / 60.0
    static let mainLineTaskCompetitivePoints = 5
    static let sideLineTaskCompetitivePoints = 1
    static let dailyCompetitiveProgressCap = 50
    static let pointsPerMonsterTamed = sideLineTaskCompetitivePoints
    static let pointsPerGateAttacked = mainLineTaskCompetitivePoints
    static let sevenDayStreakFocusBonusMultiplier: Double = 1.0
    static let softCapOverflowXpToCompetitiveRatio: Double = 0
    static let diamondTierIdleWholeDaysBeforeDecay: Int = Int.max
    static let diamondPlusDailyIdleDecayPoints = 0
    static let milestoneRarityWealthBonusPerTier = 0
    static var focusPointsPerHour: Int { focusPointsPerHourFirstBand }
    /// 「会呼吸的段位」：除王者段位外，还须累计活跃专注日达到该门槛。
    static let kingBreathingMinAccumulatedActiveDays = 365
}

private let competitiveRankThresholds: [(tier: RankTier, minPoints: Int)] = [
    (.bronze, 0),
    (.silver, 300),
    (.gold, 1_000),
    (.platinum, 3_000),
    (.diamond, 7_000),
    (.star, 11_000),
    (.king, 15_000)
]

let rankPromotionRequirements: [RankPromotionRequirement] = [
    RankPromotionRequirement(tier: .silver, score: 300, activeDays: 7, milestones: 0),
    RankPromotionRequirement(tier: .gold, score: 1_000, activeDays: 30, milestones: 1),
    RankPromotionRequirement(tier: .platinum, score: 3_000, activeDays: 90, milestones: 3),
    RankPromotionRequirement(tier: .diamond, score: 7_000, activeDays: 180, milestones: 6),
    RankPromotionRequirement(tier: .star, score: 11_000, activeDays: 270, milestones: 9),
    RankPromotionRequirement(tier: .king, score: 15_000, activeDays: 365, milestones: 12)
]

struct RankPrivileges {
    let canAccessAllianceTab: Bool
    let xpMultiplier: Double
    let canSwitchSkin: Bool
    let hasKingBreathingEffect: Bool
}

struct LevelingState: Codable, Equatable {
    var level: Int = 1
    var xp: Int = 0
}

// MARK: - 分段式等级经验（1 秒专注 = 1 XP）

/// 当前等级 `L` 升到 `L+1` 本级条所需 XP（分段：新手阶梯 + Lv.5 起硬核线性，每级 +1500）。
func xpRequiredForNextLevel(level: Int) -> Int {
    let L = max(1, level)
    switch L {
    case 1: return 300
    case 2: return 600
    case 3: return 1200
    case 4: return 2400
    default:
        // Lv.5→6 为 3600，之后每升一级本条 +1500（与文档中 Lv.6→7 = 5100 一致）。
        return 3600 + (L - 5) * 1500
    }
}

/// 从 Lv.1 升到参数 `level` 所需的**累计总经验**（达成该等级时、进度条为 0 前已入账的 XP 总量）。`level == 1` 时为 0。
func getXPRequiredForLevel(_ level: Int) -> Int {
    let target = max(1, level)
    guard target > 1 else { return 0 }
    var total = 0
    for lv in 1..<target {
        total += xpRequiredForNextLevel(level: lv)
    }
    return total
}

#if DEBUG
/// 控制台验证：等级 1…100，`[等级, 本级所需专注时长(小时), 累计总时长(小时)]`（1 XP = 1 秒）。
func debugPrintLevelFocusHoursTableLevels1Through100() {
    print("=== 等级专注时长表 (1 秒专注 = 1 XP，分段公式) ===")
    print("[等级]\t本级所需专注时长(小时)\t累计总时长(小时)")
    for lvl in 1...100 {
        let req = xpRequiredForNextLevel(level: lvl)
        let cumulative = getXPRequiredForLevel(lvl + 1)
        let tierHours = Double(req) / 3600.0
        let totalHours = Double(cumulative) / 3600.0
        print("[\(lvl)]\t\(String(format: "%.2f", tierHours))\t\(String(format: "%.2f", totalHours))")
    }
}
#endif

/// 等级系统内：从 1 级起累计的经验总量（达成当前等级已累计部分 + 当前条上进度）。
func careerXpThroughLevelProgress(level: Int, xpTowardNextLevel: Int) -> Int {
    let L = max(1, level)
    return getXPRequiredForLevel(L) + max(0, xpTowardNextLevel)
}

// MARK: - 心流深度（分段 Combo）与挑战难度 · 竞技分折算

/// 竞技分专注段：0-120 分钟 10分/小时，121-300 分钟 15分/小时，301 分钟以上 20分/小时。
func calculateFocusScore(minutes totalMinutes: Double) -> Int {
    let M = max(0, totalMinutes)
    guard M > 0 else { return 0 }
    let seg0 = min(M, 120) / 60.0 * Double(RankPointConstants.focusPointsPerHourFirstBand)
    let seg1 = max(0, min(M, 300) - 120) / 60.0 * Double(RankPointConstants.focusPointsPerHourSecondBand)
    let seg2 = max(0, M - 300) / 60.0 * Double(RankPointConstants.focusPointsPerHourThirdBand)
    let acc = seg0 + seg1 + seg2
    return Int(acc.rounded())
}

func calculateFocusScoreFromElapsedSeconds(_ elapsedSeconds: Int) -> Int {
    calculateFocusScore(minutes: Double(max(0, elapsedSeconds)) / 60.0)
}

/// 专注页展示的「当前心流阶梯倍率」（由已进行时长所处区间决定）。
func focusDepthMultiplierDisplay(elapsedSeconds: Int) -> String {
    let m = Double(max(0, elapsedSeconds)) / 60.0
    if m <= 120 { return "10分/小时" }
    if m <= 300 { return "15分/小时" }
    return "20分/小时"
}

/// `taskBaseScore × difficulty`，`difficulty` 取值 1…3。
func calculateTaskScore(baseScore: Int, difficulty: Int) -> Int {
    let d = min(3, max(1, difficulty))
    return max(0, Int((Double(max(0, baseScore)) * Double(d)).rounded()))
}

/// 本条任务对应的成果维基础分（入账前）。
func taskCompetitiveBasePoints(taskType: GameTaskType) -> Int {
    switch taskType {
    case .mainLine: return RankPointConstants.mainLineTaskCompetitivePoints
    case .sideLine: return RankPointConstants.sideLineTaskCompetitivePoints
    }
}

func isDiamondTierOrHigher(rankIndex: Int) -> Bool {
    let major = max(0, rankIndex) / rankSubTierCount()
    return major >= 4
}

func applyFocusXP(state: inout LevelingState, gainedXP: Int) {
    guard gainedXP > 0 else { return }
    state.xp += gainedXP
    while state.xp >= xpRequiredForNextLevel(level: state.level) {
        let required = xpRequiredForNextLevel(level: state.level)
        state.xp -= required
        state.level += 1
    }
}

/// `whole minutes`，四舍五入为整分（与 `calculateFocusScore` 一致）。
func pointsFromFocus(minutes: Int) -> Int {
    calculateFocusScore(minutes: Double(max(0, minutes)))
}

/// 心流维：按分段心流深度累计（见 `calculateFocusScoreFromElapsedSeconds`）。
func pointsFromFocusElapsedSeconds(_ elapsedSeconds: Int) -> Int {
    calculateFocusScoreFromElapsedSeconds(elapsedSeconds)
}

/// 连续 7 日意志 BUFF：只放大心流分项，不与成果维（任务分）混合结算。
func focusPointsWithSevenDayStreakBuff(baseFocusPoints: Int, streakBuffActive: Bool) -> Int {
    guard baseFocusPoints > 0, streakBuffActive else { return baseFocusPoints }
    let scaled = Double(baseFocusPoints) * RankPointConstants.sevenDayStreakFocusBonusMultiplier
    return Int(scaled.rounded())
}

func getRankInfo(points: Int) -> RankInfo {
    let safePoints = max(0, points)
    var current = competitiveRankThresholds[0]
    var next: (tier: RankTier, minPoints: Int)?

    for (index, item) in competitiveRankThresholds.enumerated() {
        if safePoints >= item.minPoints {
            current = item
            next = index + 1 < competitiveRankThresholds.count ? competitiveRankThresholds[index + 1] : nil
        } else {
            break
        }
    }

    return RankInfo(
        tier: current.tier,
        title: current.tier.rawValue,
        minPoints: current.minPoints,
        nextTierMinPoints: next?.minPoints
    )
}

func privileges(for points: Int, accumulatedActiveDays: Int = 0) -> RankPrivileges {
    let tier = getRankInfo(points: points).tier
    let goldOrAbove = tier == .gold || tier == .platinum || tier == .diamond || tier == .star || tier == .king
    let diamondOrAbove = tier == .diamond || tier == .star || tier == .king
    let kingBreathing = tier == .king && accumulatedActiveDays >= RankPointConstants.kingBreathingMinAccumulatedActiveDays
    return RankPrivileges(
        canAccessAllianceTab: true,
        xpMultiplier: goldOrAbove ? 1.05 : 1.0,
        canSwitchSkin: diamondOrAbove,
        hasKingBreathingEffect: kingBreathing
    )
}

func currentRankTier(forRankIndex rankIndex: Int) -> RankTier {
    let major = max(0, rankIndex) / rankSubTierCount()
    switch major {
    case 0: return .bronze
    case 1: return .silver
    case 2: return .gold
    case 3: return .platinum
    case 4: return .diamond
    case 5: return .star
    default: return .king
    }
}

func privileges(forRankIndex rankIndex: Int, accumulatedActiveDays: Int = 0) -> RankPrivileges {
    let tier = currentRankTier(forRankIndex: rankIndex)
    let goldOrAbove = tier == .gold || tier == .platinum || tier == .diamond || tier == .star || tier == .king
    let diamondOrAbove = tier == .diamond || tier == .star || tier == .king
    let kingBreathing = tier == .king && accumulatedActiveDays >= RankPointConstants.kingBreathingMinAccumulatedActiveDays
    return RankPrivileges(
        canAccessAllianceTab: true,
        xpMultiplier: goldOrAbove ? 1.05 : 1.0,
        canSwitchSkin: diamondOrAbove,
        hasKingBreathingEffect: kingBreathing
    )
}

func promotionPointsRequirement(forRankIndex rankIndex: Int) -> Int? {
    let major = max(0, rankIndex) / rankSubTierCount()
    switch major {
    case 0: return 300 // 青铜 -> 白银
    case 1: return 1_000 // 白银 -> 黄金
    case 2: return 3_000 // 黄金 -> 铂金
    case 3: return 7_000 // 铂金 -> 钻石
    case 4: return 11_000 // 钻石 -> 星耀
    case 5: return 15_000 // 星耀 -> 王者
    default: return nil
    }
}

func promotionMilestoneRequirement(forRankIndex rankIndex: Int) -> Int? {
    promotionRequirementForNextMajor(rankIndex: rankIndex)?.milestones
}

/// 某大段「卡点」子段位对应的 `rankIndex`（如白银 I）。
func rankIndexAtMajorTierGate(majorIndex: Int) -> Int {
    let m = max(0, majorIndex)
    return min(m * rankSubTierCount() + (rankSubTierCount() - 1), totalRankLevels() - 1)
}

/// 该大段晋段赛积分门槛（与 `promotionPointsRequirement` 在卡点一致）。
func promotionScoreRequirementAtMajorGate(majorIndex: Int) -> Int? {
    promotionPointsRequirement(forRankIndex: rankIndexAtMajorTierGate(majorIndex: majorIndex))
}

/// 精简段位系统不再设置软顶。
func majorTierCompetitiveSoftCap(majorIndex: Int) -> Int? {
    nil
}

/// 精简段位系统只受每日进度上限约束；软顶逻辑保留签名但不裁剪。
func clampedCompetitiveScoreEarn(
    rankIndex: Int,
    competitiveScore: Int,
    milestoneCount: Int,
    desiredGain: Int
) -> (applied: Int, softCap: Int?) {
    guard desiredGain > 0 else { return (0, nil) }
    return (desiredGain, nil)
}

/// 大段卡点：竞技分 + 里程碑已满足晋级门槛（暂不校验累计活跃天数；与 `promotionPending` 对齐）。
func isPromotionScoreAndMilestoneReady(rankIndex: Int, competitiveScore: Int, milestoneCount: Int) -> Bool {
    guard isMajorPromotionGate(rankIndex: rankIndex),
          let req = promotionRequirementForNextMajor(rankIndex: rankIndex) else {
        return false
    }
    return competitiveScore >= req.score && milestoneCount >= req.milestones
}

/// 晋入 **`nextMajor` 大段**所需的累计活跃专注日（见 `RankConfig.requiredDays`，目标段落的门槛）。
func promotionAccumulatedDaysRequirement(rankConfigs: [RankConfig], forRankIndex rankIndex: Int) -> Int? {
    guard isMajorPromotionGate(rankIndex: rankIndex) else { return nil }
    let major = max(0, rankIndex) / rankSubTierCount()
    let nextMajor = major + 1
    guard nextMajor < rankConfigs.count else { return nil }
    return rankConfigs[nextMajor].requiredDays
}

func promotionRequirementForNextMajor(rankIndex: Int) -> RankPromotionRequirement? {
    let major = max(0, rankIndex) / rankSubTierCount()
    let nextMajor = major + 1
    guard nextMajor > 0, nextMajor < rankMajorTiers.count else { return nil }
    let idx = nextMajor - 1
    guard rankPromotionRequirements.indices.contains(idx) else { return nil }
    return rankPromotionRequirements[idx]
}

func checkPromotionEligibility(
    competitiveScore: Int,
    accumulatedActiveDays: Int,
    milestoneCount: Int
) -> PromotionEligibilityResult {
    if let reached = rankPromotionRequirements.last(where: {
        competitiveScore >= $0.score && accumulatedActiveDays >= $0.activeDays && milestoneCount >= $0.milestones
    }) {
        return PromotionEligibilityResult(
            canPromote: true,
            targetTier: reached.tier,
            requiredScore: reached.score,
            requiredActiveDays: reached.activeDays,
            requiredMilestones: reached.milestones,
            blockingReasons: []
        )
    }

    guard let target = rankPromotionRequirements.first(where: {
        competitiveScore < $0.score || accumulatedActiveDays < $0.activeDays || milestoneCount < $0.milestones
    }) else {
        return PromotionEligibilityResult(
            canPromote: false,
            targetTier: nil,
            requiredScore: nil,
            requiredActiveDays: nil,
            requiredMilestones: nil,
            blockingReasons: ["已达到最高段位条件"]
        )
    }

    var reasons: [String] = []
    if competitiveScore < target.score {
        reasons.append("竞技分不足：还差 \(target.score - competitiveScore) 分")
    }
    if accumulatedActiveDays < target.activeDays {
        reasons.append("累计活跃天数不足：还差 \(target.activeDays - accumulatedActiveDays) 天")
    }
    if milestoneCount < target.milestones {
        reasons.append("里程碑数不足：还差 \(target.milestones - milestoneCount) 个")
    }
    return PromotionEligibilityResult(
        canPromote: reasons.isEmpty,
        targetTier: target.tier,
        requiredScore: target.score,
        requiredActiveDays: target.activeDays,
        requiredMilestones: target.milestones,
        blockingReasons: reasons
    )
}

func checkPromotionEligibility(
    competitiveScore: Int,
    accumulatedActiveDays: Int
) -> PromotionEligibilityResult {
    checkPromotionEligibility(
        competitiveScore: competitiveScore,
        accumulatedActiveDays: accumulatedActiveDays,
        milestoneCount: 0
    )
}

func checkPromotionEligibility(
    rankIndex: Int,
    competitiveScore: Int,
    accumulatedActiveDays: Int,
    milestoneCount: Int
) -> PromotionEligibilityResult {
    guard let target = promotionRequirementForNextMajor(rankIndex: rankIndex) else {
        return PromotionEligibilityResult(
            canPromote: false,
            targetTier: nil,
            requiredScore: nil,
            requiredActiveDays: nil,
            requiredMilestones: nil,
            blockingReasons: ["已达到最高段位"]
        )
    }
    var reasons: [String] = []
    if competitiveScore < target.score {
        reasons.append("竞技分不足：还差 \(target.score - competitiveScore) 分")
    }
    if accumulatedActiveDays < target.activeDays {
        reasons.append("累计活跃天数不足：还差 \(target.activeDays - accumulatedActiveDays) 天")
    }
    if milestoneCount < target.milestones {
        reasons.append("里程碑数不足：还差 \(target.milestones - milestoneCount) 个")
    }
    return PromotionEligibilityResult(
        canPromote: reasons.isEmpty,
        targetTier: target.tier,
        requiredScore: target.score,
        requiredActiveDays: target.activeDays,
        requiredMilestones: target.milestones,
        blockingReasons: reasons
    )
}

func checkPromotionEligibility(
    rankIndex: Int,
    competitiveScore: Int,
    accumulatedActiveDays: Int
) -> PromotionEligibilityResult {
    checkPromotionEligibility(
        rankIndex: rankIndex,
        competitiveScore: competitiveScore,
        accumulatedActiveDays: accumulatedActiveDays,
        milestoneCount: 0
    )
}

/// **完全满足**时可发起晋级：竞技分 + 累计活跃天数 + 里程碑数。
func isRankPromotionEligible(
    rankIndex: Int,
    competitiveScore: Int,
    milestoneCount: Int,
    accumulatedActiveDays: Int,
    rankConfigs: [RankConfig]
) -> Bool {
    checkPromotionEligibility(
        rankIndex: rankIndex,
        competitiveScore: competitiveScore,
        accumulatedActiveDays: accumulatedActiveDays,
        milestoneCount: milestoneCount
    ).canPromote
}

/// 晋升弹窗：**标题 + 三行清单**（相对「下一」大段位阈值；不要求当前在卡点）。
struct PromotionNextMajorChecklistSummary: Equatable {
    let satisfiedCount: Int
    let totalCount: Int
    let alertTitle: String
    let alertMessage: String

    /// 三线全部达成分数阈值（卡点发起晋级仍单独由 `promotionEligibleForChallenge` 控制）。
    var allChecklistDone: Bool { satisfiedCount >= totalCount && totalCount > 0 }
}

/// 下一个大段位：竞技分 / 累计活跃天数 / 里程碑数，完成的行尾随 ✅。
func promotionNextMajorChecklistSummary(
    rankIndex: Int,
    competitiveScore: Int,
    milestoneCount: Int,
    accumulatedActiveDays: Int,
    rankConfigs: [RankConfig]
) -> PromotionNextMajorChecklistSummary? {
    let major = max(0, rankIndex) / rankSubTierCount()
    let nextMajor = major + 1
    guard nextMajor < rankConfigs.count else { return nil }
    let next = rankConfigs[nextMajor]
    let scoreReq = next.threshold
    let dayReq = next.requiredDays
    let mileReq = next.requiredMilestones

    let scoreMet = competitiveScore >= scoreReq
    let dayMet = dayReq <= 0 || accumulatedActiveDays >= dayReq
    let mileMet = mileReq <= 0 || milestoneCount >= mileReq

    let row1 = "1️⃣竞技分达标" + (scoreMet ? " ✅" : "")
    let row2 = "2️⃣累计活跃\(dayReq)天" + (dayMet ? " ✅" : "")
    let row3 = "3️⃣里程碑\(mileReq)个" + (mileMet ? " ✅" : "")

    let message = "\(row1)\n\(row2)\n\(row3)"
    let metCount = [scoreMet, dayMet, mileMet].filter(\.self).count
    return PromotionNextMajorChecklistSummary(
        satisfiedCount: metCount,
        totalCount: 3,
        alertTitle: "晋升下一个大段位还需要：",
        alertMessage: message
    )
}

/// 精简段位系统不再冻结竞技分池。
func isCompetitiveScorePoolLocked(rankIndex: Int, competitiveScore: Int, milestoneCount: Int) -> Bool {
    false
}

struct CompetitiveTaskSettlementResult: Equatable {
    let pointsAwarded: Int
    /// 胜利页与用户提示用语（逐项说明）。
    let detailMessages: [String]
    /// 本场因日上限未能入账竞技分、已按 `wealthAssetPerOverflowCompetitivePoint` 折算入「奖励资产」并计入身价的数额。
    let overflowWealthAssetFromDailyCap: Int
    /// 本场因精力不足以支付「主线/支线 + 专注」定额，未产出竞技分。
    let skippedCompetitiveDueToInsufficientSpirit: Bool

    static let empty = CompetitiveTaskSettlementResult(
        pointsAwarded: 0,
        detailMessages: [],
        overflowWealthAssetFromDailyCap: 0,
        skippedCompetitiveDueToInsufficientSpirit: false
    )
}

func canPromote(
    from currentTier: RankTier,
    with progress: UserProgress
) -> Bool {
    guard let req = rankPromotionRequirements.first(where: { $0.tier != currentTier && $0.score > getRankInfo(points: progress.competitivePoints).minPoints }) else {
        return false
    }
    return progress.competitivePoints >= req.score
}
