//
//  ActionExpeditionHomeReplica.swift
//  mylifeos
//
//  行动 Tab 主页 · 人生路线远征风（设计稿 393×852pt；底图 0Volu，素材 f4c/e89/97e8…）
//

import SwiftUI
import UIKit
import AudioToolbox

// MARK: - Tokens

private enum AEHR {
    static let refW: CGFloat = 393
    static let refH: CGFloat = 852

    static let pageBg = "0Volu"
    static let avatar = "f4c"
    static let levelBadge = "e89"
    static let goldCrystal = "97e8"
    static let routePlate = "f29"
    static let routePlateLit = "1e1f"
    static let routePlateDark = "9210"
    static let routeCrystalLit = "97e8"
    static let routeCrystalDark = "97e8"
    static let energyCrystal = "3c70"
    static let completionMark = ActionExpeditionHomeAssets.completionMark
    static let check = ActionExpeditionHomeAssets.completionMark
    static let roundStatusCompleted = "0002"
    static let roundStatusUnfinished = "11cd"
    static let growthFlag = "19e9"
    static let growthShield = "88a7"
    static let growthTarget = "39f2"
    static let growthChart = "111b"
    static let growthValueBadge = "b31"
    static let consecutiveRecordBadge = "ab"
    static let winRateActionBadge = "a312"
    static let winRateFocusBadge = "16d5"
    static let winRateContractBadge = "fa4c"
    static let winRateTotalActionBadge = "59d"
    static let winRateTotalFocusBadge = "be4c"
    static let winRateTotalContractBadge = "d3c0"
    static let worldIsland = "ec4"
    static let actionCard = "ef65"
    static let abyssPortal = "81b8"
    static let routeCharacter = "c0fa"
    static let firstStepHero = "d66"
    static let firstStepDoc = "c227"
    static let firstStepFlag = "ac79"
    static let firstStepReward = "8040"
    static let aiBreakdownHero = "749c"
    static let aiBreakdownTooHard = "9a6b"
    static let aiBreakdownGuide = "b31"
    static let aiBreakdownPriority = "e7d8"
    static let aiBreakdownSwap = "e80"
    static let aiBreakdownEdit = "068"
    static let routeCharacterWidthScale: CGFloat = 3.10
    static let routeCharacterHeightScale: CGFloat = 2.20

    static let glassFill = Color(red: 0.03, green: 0.18, blue: 0.31).opacity(0.78)
    static let glassBorder = Color.white.opacity(0.14)
    static let pillFill = Color(red: 0.02, green: 0.14, blue: 0.24).opacity(0.82)
    static let goldText = Color(red: 1.0, green: 0.84, blue: 0.38)
    static let startBtnText = Color(red: 0.45, green: 0.27, blue: 0.02)

    /// 宽度缩放上限 1，避免 Pro Max 上字号继续放大
    static func s(_ width: CGFloat) -> CGFloat { min(width / refW, 1) }

    /// 布局间距 / 组件尺寸（相对设计稿整体收缩）
    static let spaceScale: CGFloat = 0.82

    static func sp(_ design: CGFloat, width: CGFloat) -> CGFloat { design * s(width) * spaceScale }

    /// 分级字号收缩：标题大幅缩小，辅助文字略缩
    static func fz(_ design: CGFloat, width: CGFloat) -> CGFloat {
        let factor: CGFloat = switch design {
        case 20...: 0.68
        case 15...: 0.72
        case 12...: 0.82
        default: 0.88
        }
        return design * s(width) * factor
    }

    @available(*, deprecated, message: "use sp/fz")
    static func pt(_ design: CGFloat, width: CGFloat) -> CGFloat { sp(design, width: width) }
}

private struct AEHRPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.78), value: configuration.isPressed)
    }
}

// MARK: - Model

struct ActionExpeditionHomeReplica: View {
    @Environment(\.applicationIntent) private var applicationIntent
    /// 山径晶石节点本局结果：未挑战 / 完成 / 强制退出未完成。
    enum RouteNodeOutcome: String, Equatable {
        case pending
        case succeeded
        case failed
    }

    struct PlanItem: Identifiable, Equatable {
        let id: String
        let title: String
        let isCompleted: Bool
    }

    struct CrystalRecord: Identifiable, Equatable {
        let id: String
        let dateLabel: String
        let countLabel: String
    }

    struct Model: Equatable {
        var greetingName: String = "远征者"
        var level: Int = 1
        var rankIndex: Int = 0
        var rankProgress: Double = 0
        var xpCurrent: Int = 0
        var xpRequired: Int = 3600
        var milestoneCount: Int = 0
        var accumulatedActiveDays: Int = 0
        var hasCompletedAction: Bool = false
        var actionCrystals: Int = 0
        var energy: Int = 0
        var mainGoalTitle: String = "RMP Life OS 上架"
        var mainGoalDeadline: String = "预计：2026.12.31"
        var mainGoalProgressPercent: Int = 37
        var crystalsRemaining: Int = 63
        var todayPlanItems: [PlanItem] = []
        var todayPlanCompletedCount: Int = 0
        var todayCrystalsEarned: Int = 12
        var crystalRecords: [CrystalRecord] = []
        var totalCrystals: Int = 128
        var totalRounds: Int = 68
        /// 连续成功完成的专注局数（结算时更新）。
        var consecutiveRounds: Int = 14
        /// 历史最高连续成功局数。
        var highestConsecutiveRounds: Int = 0
        /// 历史连续段排行（🥇 / 🥈 / 🥉 / 其余）。
        var consecutiveStreakRanks: [FocusConsecutiveStreakRank] = []
        var roundHistory: [FocusRoundHistoryItem] = []
        /// 有局记录的自然日 `yyyy-MM-dd`。
        var daysWithRounds: Set<String> = []
        var growthValue: Int = 0
        /// 成长值对应的累计有效行动分钟数。
        var effectiveActionMinutes: Int = 0
        /// 行动胜率（近 7 天：完成承诺行动 ÷ 承诺行动总数 × 100%）。
        var actionWinRatePercent: Int = 0
        var actionWinRateTotal: Int = 0
        /// 专注胜率（近 7 天）。
        var focusWinRatePercent: Int = 0
        var focusWinRateTotal: Int = 0
        /// 契约胜率 / 深渊契约（近 7 天）。
        var contractWinRatePercent: Int = 0
        var contractWinRateTotal: Int = 0
        /// 总胜率（全部历史）：行动 / 专注 / 契约。
        var allTimeActionWinRatePercent: Int = 0
        var allTimeActionWinRateTotal: Int = 0
        var allTimeFocusWinRatePercent: Int = 0
        var allTimeFocusWinRateTotal: Int = 0
        var allTimeContractWinRatePercent: Int = 0
        var allTimeContractWinRateTotal: Int = 0
        var winRateWindowDays: Int = GrowthWinRateSummary.defaultWindowDays
        var focusMinutes: Int = 15
        var firstStepTaskTitle: String = "修复 1 条 AI 测试案例"
        var firstStepTaskSubtitle: String = "专注解决一个小问题，向前一格"
        var firstStepCrystalReward: Int = 1
    }

    let screenWidth: CGFloat
    /// 全屏逻辑高度（`UIScreen.main.bounds.height`）
    let screenHeight: CGFloat
    /// 刘海 / 灵动岛顶部安全区（与参考稿 StatusBar 47pt 对齐）
    let safeAreaTop: CGFloat
    /// 底部安全区留白（远征主页无悬浮底栏时由 `GamePageLayout.actionExpeditionHomeBottomInset` 传入）
    let tabBarClearance: CGFloat
    let model: Model
    let routeAdvanceToken: Int
    let routeAdvanceStartRounds: Int?
    let routeProgressStep: Int
    /// 强制退出未完成的晶石下标（不推进小人）。
    let failedRouteNodeIndices: Set<Int>
    let onRouteAdvanceAnimationHandled: () -> Void
    let onFirstStepDialogOverlayActiveChanged: (Bool) -> Void
    /// 打开任务选择；选中后调用 `apply` 立刻刷新弹窗展示。
    let onSelectFirstStepTask: (_ apply: @escaping (_ title: String, _ subtitle: String, _ focusMinutes: Int) -> Void) -> Void
    /// 打开时长选择；确认后调用 `apply` 立刻刷新弹窗展示。
    let onSelectFirstStepDuration: (
        _ currentMinutes: Int,
        _ apply: @escaping (_ focusMinutes: Int, _ crystalReward: Int) -> Void
    ) -> Void
    /// 开始这一局：是否深渊 + 弹窗当前展示的专注分钟（不得再回落到任务默认 15）。
    let onStartFocus: (_ engageAbyss: Bool, _ focusMinutes: Int) -> Void
    let onOpenRankDetail: () -> Void
    let onLevelUpForDebug: () -> Void
    let onPromoteMajorRankForDebug: () -> Void
    let onOpenActionCard: () -> Void
    let onOpenAbyssMode: () -> Void
    let onOpenDailyReview: () -> Void
    let onEditMainGoal: () -> Void
    let onOpenGrowth: () -> Void
    let onOpenWorld: () -> Void

    @State private var hudPanelsVisible = true
    @State private var routeStepIndex = 0
    @State private var hiddenCrystalIndices: Set<Int> = []
    @State private var flyingCrystalIndex: Int?
    @State private var flyingCrystalAtTarget = false
    @State private var closestCrystalBreath = false
    @State private var firstStepHintBreath = false
    @State private var lastHandledRouteAdvanceToken = 0
    @State private var showFirstStepActionDialog = false
    @State private var showFirstStepAIBreakdownDialog = false
    @State private var showCharacterInfoModal = false
    @State private var firstStepAbyssModeEnabled = false
    /// 弹窗内本地草稿：避免选完任务/时长后仍显示旧的 model 快照。
    @State private var dialogTaskTitle = ""
    @State private var dialogTaskSubtitle = ""
    @State private var dialogFocusMinutes = 15
    @State private var dialogCrystalReward = 1
    @State private var showRouteRewardConfetti = false
    @State private var showWinRateDetailSheet = false
    @State private var showWinRateHelpAlert = false
    @State private var showRoundHistorySheet = false
    @State private var showRoundDayCalendarSheet = false
    @State private var selectedRoundDayKey = FocusRoundStatsRules.dayKey(for: Date())
    @State private var roundCalendarMonth = Calendar.current.date(
        from: Calendar.current.dateComponents([.year, .month], from: Date())
    ) ?? Date()
    @State private var dayListMode: DayListMode = .list
    @State private var showCategoryPicker = false
    @State private var showFocusHeatmapSheet = false
    @State private var heatmapMonth = Calendar.current.date(
        from: Calendar.current.dateComponents([.year, .month], from: Date())
    ) ?? Date()
    @State private var showConsecutiveRecordSheet = false
    @State private var showGrowthValueSheet = false

    /// 订阅持久化键：UserDefaults 写入后立刻刷新「我的成长」四格，无需点进详情 sheet。
    private var persistedTotalRounds: Int { applicationIntent.productionFlowViewState.persistedTotalRounds }
    private var persistedGrowthValue: Int { applicationIntent.productionFlowViewState.persistedGrowthValue }
    private var persistedFocusRoundEventsData: Data { applicationIntent.productionFlowViewState.persistedFocusRoundEventsData }
    private var persistedSettlementOutcomesData: Data { applicationIntent.productionFlowViewState.persistedSettlementOutcomesData }
    private var persistedCommittedActionsData: Data { applicationIntent.productionFlowViewState.persistedCommittedActionsData }
    @AppStorage(AppAppearanceStore.modeKey) private var appearanceModeRaw = AppAppearanceMode.dark.rawValue

    private enum DayListMode: Equatable {
        case list
        case timeline
        case category(FocusRoundTaskCategory)
        case review
    }

    private var ls: CGFloat { AEHR.s(screenWidth) }

    private var appearanceMode: AppAppearanceMode {
        AppAppearanceMode(rawValue: appearanceModeRaw) ?? .dark
    }

    private var appearanceTokens: GrowthDetailAppearanceTokens {
        GrowthDetailAppearanceTokens.tokens(for: appearanceMode)
    }

    private var liveTotalRounds: Int {
        max(persistedTotalRounds, model.totalRounds, 0)
    }

    private var liveGrowthValue: Int {
        max(persistedGrowthValue, model.growthValue, 0)
    }

    private var liveWinRateSnapshot: GrowthWinRateSnapshot {
        _ = persistedCommittedActionsData
        _ = persistedFocusRoundEventsData
        _ = persistedSettlementOutcomesData
        return GrowthWinRateSummary.snapshot(lastDays: max(1, model.winRateWindowDays))
    }

    private var liveAllTimeWinRateSnapshot: GrowthWinRateSnapshot {
        _ = persistedCommittedActionsData
        _ = persistedFocusRoundEventsData
        _ = persistedSettlementOutcomesData
        return GrowthWinRateSummary.allTimeSnapshot()
    }

    private var liveActionWinRatePercent: Int {
        liveWinRateSnapshot.actionWinRatePercent
    }

    private var liveActionWinRateTotal: Int {
        liveWinRateSnapshot.actionTotal
    }

    private var liveConsecutiveRounds: Int {
        _ = persistedFocusRoundEventsData
        _ = persistedSettlementOutcomesData
        return FocusRoundStatsStore.consecutiveSuccessfulCountForDisplay()
    }

    private var liveHighestConsecutiveRounds: Int {
        _ = persistedFocusRoundEventsData
        _ = persistedSettlementOutcomesData
        return FocusRoundStatsStore.highestConsecutiveSuccessfulCountForDisplay()
    }

    private var liveConsecutiveStreakRanks: [FocusConsecutiveStreakRank] {
        _ = persistedFocusRoundEventsData
        _ = persistedSettlementOutcomesData
        return FocusRoundStatsStore.rankedConsecutiveStreaksForDisplay()
    }

    private var liveRoundHistory: [FocusRoundHistoryItem] {
        _ = persistedFocusRoundEventsData
        return FocusRoundStatsStore.roundHistoryForDisplay()
    }

    private var liveDaysWithRounds: Set<String> {
        _ = persistedFocusRoundEventsData
        return FocusRoundStatsStore.daysWithRoundsForDisplay()
    }

    private var liveEffectiveActionMinutes: Int {
        GrowthValueRules.effectiveMinutes(fromGrowthValue: liveGrowthValue)
    }

    private var livePerformanceRecordModel: PerformanceRecordDisplayModel {
        let allTime = liveAllTimeWinRateSnapshot
        let history = liveRoundHistory
        return PerformanceRecordDisplayModel(
            characterAssetName: "8d3c",
            greetingName: model.greetingName,
            level: model.level,
            xpCurrent: model.xpCurrent,
            xpRequired: model.xpRequired,
            rankIndex: model.rankIndex,
            totalMatches: liveTotalRounds,
            winRateMatches: allTime.focusTotal + allTime.contractTotal,
            completedMatches: allTime.focusCompleted + allTime.contractCompleted,
            currentWinStreak: liveConsecutiveRounds,
            highestWinStreak: liveHighestConsecutiveRounds,
            recentRounds: liveRoundHistory,
            hasAnyPerfectContractWin: history.contains {
                $0.isAbyssContract && $0.settled && $0.succeeded
            }
        )
    }

    private var displayedActionCrystals: Int {
        max(0, model.actionCrystals)
    }

    private var activeRouteNodeCount: Int {
        max(pathCrystalSpots.count, displayPlanItems.count)
    }

    private var completedRouteNodeCount: Int {
        let completedItems = displayPlanItems.filter(\.isCompleted).count
        return min(activeRouteNodeCount, max(completedItems, model.todayPlanCompletedCount))
    }

    /// 岛屿主画布（全屏高度，底图由 `GamePageContainer` 铺满）
    private var mapCanvasHeight: CGFloat { screenHeight }

    /// 顶部内容：刘海正下方
    private var topContentInset: CGFloat {
        safeAreaTop + AEHR.sp(4, width: screenWidth)
    }

    /// 为“问题解决AI / 行动路径”切换栏预留独立空间。
    private var surfaceSwitcherClearance: CGFloat {
        AEHR.sp(56, width: screenWidth)
    }

    /// 顶部 HUD 的统一起点；路径人物和晶石继续使用原始画布坐标。
    private var topHUDContentInset: CGFloat {
        topContentInset + surfaceSwitcherClearance
    }

    /// 问候区高度（用于人生路线标题下移避让）
    private var topHeaderBlockHeight: CGFloat {
        AEHR.sp(56, width: screenWidth)
    }

    private var todayPlanCardWidth: CGFloat {
        max(AEHR.sp(178, width: screenWidth), (screenWidth - AEHR.sp(28, width: screenWidth)) / 2)
    }

    private func yFromDesign(_ designY: CGFloat, viewHeight: CGFloat) -> CGFloat {
        designY * (viewHeight / AEHR.refH)
    }

    private func toggleHUDPanels() {
        guard !showFirstStepActionDialog, !showFirstStepAIBreakdownDialog, !showCharacterInfoModal else { return }
        withAnimation(.easeOut(duration: 0.22)) {
            hudPanelsVisible.toggle()
        }
    }

    private func postFirstStepDialogOverlayActive(_ isActive: Bool) {
        DispatchQueue.main.async {
            self.onFirstStepDialogOverlayActiveChanged(isActive)
        }
    }

    private func syncFirstStepDialogDraftFromModel() {
        dialogTaskTitle = model.firstStepTaskTitle
        dialogTaskSubtitle = model.firstStepTaskSubtitle
        dialogFocusMinutes = max(1, model.focusMinutes)
        dialogCrystalReward = FocusCrystalRewardRules.normalSuccessReward(minutes: dialogFocusMinutes)
    }

    private func presentFirstStepActionDialog(source: String = "unknown") {
        guard !showCharacterInfoModal else { return }
        print("[ActionExpeditionHomeReplica] presentFirstStepActionDialog source=\(source)")
        firstStepAbyssModeEnabled = false
        syncFirstStepDialogDraftFromModel()
        postFirstStepDialogOverlayActive(true)
        withAnimation(.spring(response: 0.28, dampingFraction: 0.88)) {
            showFirstStepActionDialog = true
        }
    }

    private func dismissFirstStepActionDialog() {
        postFirstStepDialogOverlayActive(false)
        withAnimation(.easeOut(duration: 0.18)) {
            showFirstStepActionDialog = false
        }
    }

    private func presentFirstStepAIBreakdownDialog() {
        postFirstStepDialogOverlayActive(true)
        withAnimation(.spring(response: 0.28, dampingFraction: 0.9)) {
            showFirstStepActionDialog = false
            showFirstStepAIBreakdownDialog = true
        }
    }

    private func dismissFirstStepAIBreakdownDialog() {
        postFirstStepDialogOverlayActive(false)
        withAnimation(.easeOut(duration: 0.18)) {
            showFirstStepAIBreakdownDialog = false
        }
    }

    private func presentCharacterInfoModal() {
        guard !showCharacterInfoModal else { return }
        print("[ActionExpeditionHomeReplica] presentCharacterInfoModal")
        postFirstStepDialogOverlayActive(true)
        withAnimation(.spring(response: 0.28, dampingFraction: 0.9)) {
            showCharacterInfoModal = true
        }
    }

    private func dismissCharacterInfoModal() {
        postFirstStepDialogOverlayActive(false)
        withAnimation(.easeOut(duration: 0.18)) {
            showCharacterInfoModal = false
        }
    }

    private func notifyRouteAdvanceAnimationHandled() {
        DispatchQueue.main.async {
            self.onRouteAdvanceAnimationHandled()
        }
    }

    private func startFirstStepActionFromDialog() {
        let engageAbyss = firstStepAbyssModeEnabled
        postFirstStepDialogOverlayActive(false)
        showFirstStepActionDialog = false
        firstStepAbyssModeEnabled = false
        onStartFocus(engageAbyss, max(1, dialogFocusMinutes))
    }

    var body: some View {
        AnyView(routeHomeContent)
    }

    private var routeHomeContent: some View {
        let mapH = mapCanvasHeight

        return ZStack(alignment: .topLeading) {
            expeditionPageBackground
            backgroundTapSurface

            darkGradientBands
            pathCrystalDecorations(viewHeight: mapH)
            if hudPanelsVisible {
                flyingCrystalOverlay(viewHeight: mapH)
                    .transition(.opacity)
            }
            routeCharacterTapTargets(viewHeight: mapH)

            if hudPanelsVisible {
                lifeRouteHeader
                    .padding(.horizontal, AEHR.sp(14, width: screenWidth))
                    .padding(.top, topHUDContentInset + topHeaderBlockHeight + AEHR.sp(8, width: screenWidth))
                    .contentShape(Rectangle())
                    .onTapGesture(perform: toggleHUDPanels)
                    .transition(.opacity)
            }

        }
        .overlay(alignment: .top) {
            ZStack(alignment: .topLeading) {
                if hudPanelsVisible {
                    headerRow
                    .padding(.horizontal, AEHR.sp(12, width: screenWidth))
                    .padding(.top, topHUDContentInset)
                    .transition(.opacity)
                }

                topRightToolStack
                    .zIndex(20)
            }
        }
        .overlay(alignment: .bottom) {
            bottomStack
                .padding(.horizontal, AEHR.pt(12, width: screenWidth))
                .padding(.bottom, tabBarClearance)
        }
        .overlay {
            if showFirstStepActionDialog {
                firstStepActionDialog
                    .transition(.opacity.combined(with: .scale(scale: 0.98)))
                    .zIndex(40)
            }
            if showFirstStepAIBreakdownDialog {
                firstStepAIBreakdownDialog
                    .transition(.opacity.combined(with: .scale(scale: 0.98)))
                    .zIndex(41)
            }
            if showCharacterInfoModal {
                CharacterInfoModalReplica(
                    model: model,
                    performanceModel: livePerformanceRecordModel,
                    onClose: dismissCharacterInfoModal
                )
                    .transition(.opacity.combined(with: .scale(scale: 0.98)))
                    .zIndex(42)
            }
            routeRewardConfettiOverlay
        }
        .frame(width: screenWidth, height: screenHeight, alignment: .topLeading)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea(edges: [.top, .bottom])
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .animation(.easeOut(duration: 0.22), value: hudPanelsVisible)
        .onAppear {
            if routeAdvanceToken > lastHandledRouteAdvanceToken {
                let startRounds = routeAdvanceStartRounds ?? max(0, routeProgressStep - 1)
                syncHiddenCrystalsWithRouteProgress(rounds: startRounds)
                routeStepIndex = normalizedRouteStepIndex(for: startRounds)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                    handleExplicitRouteAdvanceIfNeeded()
                }
            } else {
                syncHiddenCrystalsWithRouteProgress(rounds: routeProgressStep)
                routeStepIndex = normalizedRouteStepIndex(for: routeProgressStep)
            }
            withAnimation(.easeInOut(duration: 1.05).repeatForever(autoreverses: true)) {
                closestCrystalBreath = true
            }
            withAnimation(.easeInOut(duration: 1.18).repeatForever(autoreverses: true)) {
                firstStepHintBreath = true
            }
        }
        .onChange(of: routeProgressStep) { oldValue, newValue in
            guard routeAdvanceToken == lastHandledRouteAdvanceToken else { return }
            handleRouteRoundChange(oldValue: oldValue, newValue: newValue)
        }
        .onChange(of: routeAdvanceToken) { _, _ in
            handleExplicitRouteAdvanceIfNeeded()
        }
        .onReceive(NotificationCenter.default.publisher(for: .actionExpeditionRouteAdvanceRequested)) { note in
            handleRouteAdvanceNotification(note)
        }
        .onReceive(NotificationCenter.default.publisher(for: .actionRequestOpenFirstStepDialog)) { note in
            let source = (note.object as? String) ?? "notification"
            presentFirstStepActionDialog(source: source)
        }
    }

    // MARK: - Background layers

    private var expeditionPageBackground: some View {
        Group {
            if UIImage(named: AEHR.pageBg) != nil {
                Image(AEHR.pageBg)
                    .renderingMode(.original)
                    .interpolation(.high)
                    .antialiased(true)
                    .resizable()
                    .scaledToFill()
            } else {
                Color(red: 0.0, green: 0.09, blue: 0.16)
            }
        }
        .frame(width: screenWidth, height: screenHeight)
        .clipped()
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    /// 保留顶部页面切换器的点击区域，避免路线页的全屏手势吞掉切换事件。
    private var backgroundTapSurfaceTopExclusion: CGFloat {
        safeAreaTop + AEHR.sp(70, width: screenWidth)
    }

    private var backgroundTapSurface: some View {
        Color.clear
            .frame(
                width: screenWidth,
                height: max(0, screenHeight - backgroundTapSurfaceTopExclusion)
            )
            .contentShape(Rectangle())
            .offset(y: backgroundTapSurfaceTopExclusion)
            .onTapGesture(perform: toggleHUDPanels)
            .allowsHitTesting(true)
    }

    @ViewBuilder
    private func routeCharacterTapTargets(viewHeight: CGFloat) -> some View {
        if !showFirstStepActionDialog && !showFirstStepAIBreakdownDialog && !showCharacterInfoModal {
            pathCharacterMarker(viewHeight: viewHeight)
                .zIndex(14)
            firstStepHintOverlay(viewHeight: viewHeight)
                .zIndex(13)
        }
    }

    private var darkGradientBands: some View {
        ZStack {
            VStack(spacing: 0) {
                LinearGradient(
                    gradient: Gradient(stops: [
                        .init(color: Color(red: 0.005, green: 0.055, blue: 0.12).opacity(0.72), location: 0.00),
                        .init(color: Color(red: 0.01, green: 0.09, blue: 0.19).opacity(0.48), location: 0.32),
                        .init(color: Color(red: 0.01, green: 0.14, blue: 0.28).opacity(0.18), location: 0.68),
                        .init(color: Color.clear, location: 1.00),
                    ]),
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: AEHR.sp(230, width: screenWidth) + safeAreaTop)

                Spacer(minLength: 0)
            }

            VStack(spacing: 0) {
                Spacer(minLength: 0)

                LinearGradient(
                    colors: [
                        Color.clear,
                        Color.black.opacity(0.30),
                        Color(red: 0.01, green: 0.07, blue: 0.12).opacity(0.66),
                        Color.black.opacity(0.86),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: AEHR.sp(300, width: screenWidth) + tabBarClearance)
            }
        }
        .frame(width: screenWidth, height: screenHeight)
        .allowsHitTesting(false)
    }

    private func pathCrystalDecorations(viewHeight: CGFloat) -> some View {
        return ZStack {
            ForEach(Array(activeRouteNodeSpots.enumerated()), id: \.offset) { index, spot in
                let outcome = routeNodeOutcome(for: index)
                let isHighlighted = index == highlightedCrystalIndex
                routeStepMarker(index: index, spot: spot, outcome: outcome, isHighlighted: isHighlighted)
                    .position(x: screenWidth * spot.x, y: viewHeight * spot.y)
            }
        }
        .allowsHitTesting(false)
    }

    private func routeNodeOutcome(for index: Int) -> RouteNodeOutcome {
        // 必须用总进度（含多圈），不能用 looping 后的 routeStepIndex。
        let collected = collectedCrystalIndices(for: routeProgressStep)
        if collected.contains(index) {
            // 飞行收起完成前先留空位，飞行结束后仍保持空位（路径图不展示完成/失败标记）。
            if flyingCrystalIndex == index {
                return .pending
            }
            return .succeeded
        }
        if failedRouteNodeIndices.contains(index) {
            return .failed
        }
        return .pending
    }

    @ViewBuilder
    private func routeStepMarker(
        index: Int,
        spot: (x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat),
        outcome: RouteNodeOutcome,
        isHighlighted: Bool
    ) -> some View {
        let nodeW = AEHR.pt(spot.w, width: screenWidth)
        let nodeH = AEHR.pt(spot.h, width: screenWidth)
        let glowSize = max(nodeW, nodeH) * (outcome == .pending && isHighlighted ? 1.56 : 1.08)
        let isFlying = flyingCrystalIndex == index

        ZStack {
            switch outcome {
            case .succeeded, .failed:
                EmptyView()
            case .pending:
                if !hiddenCrystalIndices.contains(index), !isFlying {
                    if isHighlighted {
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        Color(red: 1, green: 0.94, blue: 0.42).opacity(closestCrystalBreath ? 0.72 : 0.30),
                                        Color(red: 1, green: 0.72, blue: 0.10).opacity(closestCrystalBreath ? 0.28 : 0.10),
                                        Color.clear,
                                    ],
                                    center: .center,
                                    startRadius: 0,
                                    endRadius: glowSize / 2
                                )
                            )
                            .frame(width: glowSize, height: glowSize)
                            .scaleEffect(closestCrystalBreath ? 1.16 : 0.86)
                    }

                    assetImage(routeNodeAsset(index: index, isCompleted: false), width: nodeW, height: nodeH)
                        .scaleEffect(isHighlighted && closestCrystalBreath ? 1.08 : 1)
                        .shadow(
                            color: isHighlighted
                                ? Color(red: 1, green: 0.8, blue: 0.24).opacity(0.88)
                                : Color.black.opacity(0.28),
                            radius: AEHR.pt(isHighlighted && closestCrystalBreath ? 10 : 4, width: screenWidth)
                        )
                }
            }
        }
        .frame(width: nodeW, height: nodeH)
    }

    private func routeNodeAsset(index: Int, isCompleted: Bool) -> String {
        return AEHR.routeCrystalLit
    }

    private func pathCharacterMarker(viewHeight: CGFloat) -> some View {
        let characterW = routeCharacterSize.width
        let characterH = routeCharacterSize.height
        let glowSize = characterW * 1.24

        return Button(action: presentCharacterInfoModal) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color(red: 1, green: 0.86, blue: 0.35).opacity(0.95),
                                Color(red: 1, green: 0.71, blue: 0.16).opacity(0.35),
                                Color.clear,
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: glowSize / 2
                        )
                    )
                    .frame(width: glowSize, height: glowSize)
                    .shadow(color: Color(red: 1, green: 0.78, blue: 0.24).opacity(0.85), radius: AEHR.pt(13, width: screenWidth))

                assetImage(AEHR.routeCharacter, width: characterW, height: characterH)
                    .shadow(color: .black.opacity(0.35), radius: AEHR.pt(5, width: screenWidth), y: AEHR.pt(2, width: screenWidth))
            }
            .frame(width: max(glowSize, characterW, AEHR.sp(96, width: screenWidth)), height: max(glowSize, characterH, AEHR.sp(96, width: screenWidth)))
            .contentShape(Rectangle())
        }
        .buttonStyle(AEHRPressStyle())
        .accessibilityIdentifier("action.routeCharacter")
        .position(characterPosition(viewHeight: viewHeight))
    }

    private var firstStepHintHitSize: CGSize {
        CGSize(
            width: AEHR.sp(220, width: screenWidth),
            height: AEHR.sp(70, width: screenWidth)
        )
    }

    private func firstStepHintOverlay(viewHeight: CGFloat) -> some View {
        let target = characterPosition(viewHeight: viewHeight)
        let red = Color(red: 1, green: 0.12, blue: 0.08)

        return Button(action: { presentFirstStepActionDialog(source: "first_step_hint") }) {
            HStack(alignment: .center, spacing: AEHR.sp(8, width: screenWidth)) {
                Image(systemName: "arrow.down.left")
                    .font(.system(size: AEHR.sp(34, width: screenWidth), weight: .black))
                    .foregroundStyle(red)
                    .shadow(color: .white.opacity(0.72), radius: AEHR.sp(2, width: screenWidth))

                Text("开启你的第一步")
                    .font(.system(size: AEHR.fz(17, width: screenWidth), weight: .black))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                    .padding(.horizontal, AEHR.sp(10, width: screenWidth))
                    .padding(.vertical, AEHR.sp(6, width: screenWidth))
                    .background(
                        Capsule(style: .continuous)
                            .fill(red)
                            .shadow(color: red.opacity(firstStepHintBreath ? 0.72 : 0.34), radius: AEHR.sp(firstStepHintBreath ? 13 : 7, width: screenWidth))
                    )
            }
        }
        .buttonStyle(AEHRPressStyle())
        .frame(width: firstStepHintHitSize.width, height: firstStepHintHitSize.height)
        .contentShape(Rectangle())
        .scaleEffect(firstStepHintBreath ? 1.06 : 0.94)
        .opacity(firstStepHintBreath ? 1 : 0.82)
        .position(
            x: min(screenWidth - AEHR.sp(86, width: screenWidth), target.x + AEHR.sp(128, width: screenWidth)),
            y: max(topContentInset + AEHR.sp(202, width: screenWidth), target.y - routeCharacterSize.height * 0.72)
        )
        .accessibilityLabel("开启你的第一步")
    }

    @ViewBuilder
    private func flyingCrystalOverlay(viewHeight: CGFloat) -> some View {
        if let index = flyingCrystalIndex {
            let start = crystalPosition(index: index, viewHeight: viewHeight)
            let target = CGPoint(x: screenWidth * 0.73, y: topContentInset + AEHR.sp(18, width: screenWidth))

            assetImage(AEHR.routeCrystalLit, width: AEHR.pt(42, width: screenWidth), height: AEHR.pt(56, width: screenWidth))
                .shadow(color: Color(red: 1, green: 0.8, blue: 0.24).opacity(0.85), radius: AEHR.pt(7, width: screenWidth))
                .scaleEffect(flyingCrystalAtTarget ? 0.42 : 1)
                .opacity(flyingCrystalAtTarget ? 0.2 : 1)
                .position(flyingCrystalAtTarget ? target : start)
                .allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private var routeRewardConfettiOverlay: some View {
        if showRouteRewardConfetti {
            RouteRewardConfettiOverlay(screenWidth: screenWidth, screenHeight: screenHeight)
                .transition(.opacity)
                .zIndex(90)
        }
    }

    // MARK: - Header

    private var headerRow: some View {
        HStack(alignment: .top, spacing: AEHR.pt(8, width: screenWidth)) {
            Button(action: onOpenGrowth) {
                HStack(spacing: AEHR.pt(10, width: screenWidth)) {
                    assetImage(AEHR.avatar, width: AEHR.sp(40, width: screenWidth), height: AEHR.sp(38, width: screenWidth))
                        .clipShape(RoundedRectangle(cornerRadius: AEHR.pt(10, width: screenWidth), style: .continuous))
                        .shadow(color: .black.opacity(0.28), radius: AEHR.pt(6, width: screenWidth), y: AEHR.pt(2, width: screenWidth))

                    VStack(alignment: .leading, spacing: AEHR.pt(5, width: screenWidth)) {
                        Text("早上好，\(model.greetingName)！")
                            .font(.system(size: AEHR.pt(22, width: screenWidth), weight: .black))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)

                        HStack(spacing: AEHR.pt(8, width: screenWidth)) {
                            assetImage(AEHR.levelBadge, width: AEHR.pt(16, width: screenWidth), height: AEHR.pt(19, width: screenWidth))
                            Text("Lv.\(max(1, model.level))")
                                .font(.system(size: AEHR.fz(12, width: screenWidth), weight: .black))
                                .foregroundStyle(Color.white.opacity(0.88))

                            ZStack(alignment: .leading) {
                                Capsule().fill(Color(red: 0.18, green: 0.37, blue: 0.51))
                                Capsule()
                                    .fill(LinearGradient(colors: [Color(red: 1, green: 0.88, blue: 0.54), Color(red: 1, green: 0.76, blue: 0.37)], startPoint: .leading, endPoint: .trailing))
                                    .scaleEffect(x: xpProgress, y: 1, anchor: .leading)
                            }
                            .frame(width: AEHR.pt(55, width: screenWidth), height: AEHR.pt(7, width: screenWidth))

                            Text("\(model.xpCurrent)/\(max(1, model.xpRequired))")
                                .font(.system(size: AEHR.fz(10, width: screenWidth), weight: .semibold))
                                .foregroundStyle(Color.white.opacity(0.72))
                        }
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(AEHRPressStyle())
            .accessibilityLabel("查看等级详情，当前 Lv.\(max(1, model.level))")

            Spacer(minLength: 0)

            HStack(alignment: .top, spacing: AEHR.pt(5, width: screenWidth)) {
                VStack(alignment: .trailing, spacing: AEHR.pt(4, width: screenWidth)) {
                    rankBadgeChip
#if DEBUG
                    debugProgressionButtons
#endif
                }
                resourcePill(asset: AEHR.goldCrystal, assetW: 27, assetH: 38, value: displayedActionCrystals, label: "行动晶石")
            }
        }
    }

    private var rankBadgeChip: some View {
        let display = rankDisplay(forRankIndex: model.rankIndex)

        return Button(action: onOpenRankDetail) {
            HStack(spacing: AEHR.pt(4, width: screenWidth)) {
                Image(rankBadgeAsset(forRankIndex: model.rankIndex))
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFit()
                    .frame(width: AEHR.pt(38, width: screenWidth), height: AEHR.pt(38, width: screenWidth))

                Text(display.title)
                    .font(.system(size: AEHR.fz(10, width: screenWidth), weight: .black))
                    .foregroundStyle(Color.white.opacity(0.94))
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }
            .padding(.leading, AEHR.pt(3, width: screenWidth))
            .padding(.trailing, AEHR.pt(7, width: screenWidth))
            .padding(.vertical, AEHR.pt(3, width: screenWidth))
            .background(
                Capsule()
                    .fill(Color(red: 0.03, green: 0.16, blue: 0.28).opacity(0.72))
                    .overlay(
                        Capsule()
                            .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.22), radius: AEHR.pt(7, width: screenWidth), y: AEHR.pt(3, width: screenWidth))
            )
        }
        .buttonStyle(AEHRPressStyle())
        .accessibilityLabel("打开段位详情，当前段位：\(display.title)")
        .id(model.rankIndex)
    }

#if DEBUG
    private var debugProgressionButtons: some View {
        HStack(spacing: AEHR.pt(4, width: screenWidth)) {
            Button(action: onLevelUpForDebug) {
                Text("升级")
                    .font(.system(size: AEHR.fz(9, width: screenWidth), weight: .black))
                    .foregroundStyle(.white)
                    .padding(.horizontal, AEHR.pt(7, width: screenWidth))
                    .padding(.vertical, AEHR.pt(5, width: screenWidth))
                    .background(Color(red: 0.20, green: 0.72, blue: 0.36), in: Capsule())
            }
            .buttonStyle(AEHRPressStyle())
            .accessibilityLabel("测试：升级 1 级")

            Button(action: onPromoteMajorRankForDebug) {
                Text("晋升段位")
                    .font(.system(size: AEHR.fz(9, width: screenWidth), weight: .black))
                    .foregroundStyle(.white)
                    .padding(.horizontal, AEHR.pt(7, width: screenWidth))
                    .padding(.vertical, AEHR.pt(5, width: screenWidth))
                    .background(Color(red: 0.39, green: 0.40, blue: 0.93), in: Capsule())
            }
            .buttonStyle(AEHRPressStyle())
            .accessibilityLabel("测试：晋升下一大段位")
        }
    }
#endif

    private var xpProgress: CGFloat {
        CGFloat(min(1, Double(model.xpCurrent) / Double(max(1, model.xpRequired))))
    }

    private func resourcePill(asset: String, assetW: CGFloat, assetH: CGFloat, value: Int, label: String) -> some View {
        HStack(spacing: AEHR.pt(6, width: screenWidth)) {
            assetImage(asset, width: AEHR.pt(assetW, width: screenWidth), height: AEHR.pt(assetH, width: screenWidth))
            VStack(alignment: .leading, spacing: 0) {
                Text("\(value)")
                    .font(.system(size: AEHR.fz(17, width: screenWidth), weight: .black))
                    .foregroundStyle(.white)
                Text(label)
                    .font(.system(size: AEHR.fz(10, width: screenWidth), weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.75))
            }
        }
        .padding(.horizontal, AEHR.pt(7, width: screenWidth))
        .frame(height: AEHR.sp(38, width: screenWidth))
        .background(
            Capsule(style: .continuous)
                .fill(AEHR.pillFill)
                .shadow(color: Color.black.opacity(0.3), radius: AEHR.pt(10, width: screenWidth), y: AEHR.pt(4, width: screenWidth))
        )
    }

    // MARK: - Today plan

    private var lifeRouteHeader: some View {
        todayPlanCard
            .frame(width: todayPlanCardWidth, height: AEHR.sp(112, width: screenWidth))
    }

    private var todayPlanCard: some View {
        glassCard {
            VStack(alignment: .leading, spacing: AEHR.pt(7, width: screenWidth)) {
                HStack(alignment: .center) {
                    Text("主线目标")
                        .font(.system(size: AEHR.fz(16, width: screenWidth), weight: .black))
                        .foregroundStyle(.white)
                    Spacer(minLength: 0)
                    Button(action: onEditMainGoal) {
                        Image(systemName: "pencil")
                            .font(.system(size: AEHR.fz(11, width: screenWidth), weight: .black))
                            .foregroundStyle(Color.white.opacity(0.82))
                            .frame(width: AEHR.pt(24, width: screenWidth), height: AEHR.pt(24, width: screenWidth))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }

                Text(model.mainGoalTitle)
                    .font(.system(size: AEHR.fz(12, width: screenWidth), weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)

                HStack(spacing: AEHR.pt(6, width: screenWidth)) {
                    Text(model.mainGoalDeadline)
                    Spacer(minLength: 0)
                    Text("总进度")
                    Text("\(model.mainGoalProgressPercent)%")
                }
                .font(.system(size: AEHR.fz(9, width: screenWidth), weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.72))

                mainGoalProgressBar

                Text("还需 \(model.crystalsRemaining) 枚晶石")
                    .font(.system(size: AEHR.fz(9, width: screenWidth), weight: .semibold))
                    .foregroundStyle(Color(red: 0.76, green: 0.98, blue: 1.0))
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .padding(AEHR.pt(10, width: screenWidth))
        }
    }

    private var mainGoalProgressBar: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.16))
                Capsule()
                    .fill(Color(red: 0.76, green: 0.98, blue: 1.0))
                    .frame(
                        width: geometry.size.width * CGFloat(min(max(model.mainGoalProgressPercent, 0), 100)) / 100
                    )
            }
        }
        .frame(height: AEHR.pt(5, width: screenWidth))
        .accessibilityLabel("主线目标进度")
        .accessibilityValue("\(min(max(model.mainGoalProgressPercent, 0), 100))%")
    }

    private var displayPlanItems: [PlanItem] {
        if model.todayPlanItems.isEmpty {
            return [PlanItem(id: "route-endpoint", title: model.mainGoalTitle, isCompleted: false)]
        }
        return model.todayPlanItems
    }

    private var restoredTodayPlanItems: [PlanItem] {
        if model.todayPlanItems.isEmpty {
            return displayPlanItems
        }
        return Array(model.todayPlanItems.prefix(3))
    }

    private var allTodayPlanItems: [PlanItem] {
        if model.todayPlanItems.isEmpty {
            return displayPlanItems
        }
        return model.todayPlanItems
    }

    private var completedTodayPlanCount: Int {
        min(todayPlanTargetCount, max(model.todayPlanCompletedCount, allTodayPlanItems.filter(\.isCompleted).count))
    }

    private var todayPlanTargetCount: Int {
        max(1, allTodayPlanItems.count)
    }

    private var firstStepActionDialog: some View {
        let cardW = min(screenWidth - 28, 342 * AEHR.s(screenWidth))
        let cardCorner = AEHR.sp(20, width: screenWidth)

        return ZStack {
            Color(red: 0.0, green: 0.02, blue: 0.05)
                .opacity(0.72)
                .ignoresSafeArea()
                .onTapGesture {}

            VStack(spacing: 0) {
                ZStack(alignment: .topTrailing) {
                    assetImage(AEHR.firstStepHero, width: cardW, height: AEHR.sp(141, width: screenWidth))
                        .clipShape(
                            UnevenRoundedRectangle(
                                topLeadingRadius: cardCorner,
                                bottomLeadingRadius: 0,
                                bottomTrailingRadius: 0,
                                topTrailingRadius: cardCorner,
                                style: .continuous
                            )
                        )

                    Button(action: dismissFirstStepActionDialog) {
                        Image(systemName: "xmark")
                            .font(.system(size: AEHR.sp(24, width: screenWidth), weight: .black))
                            .foregroundStyle(.white)
                            .frame(width: AEHR.sp(54, width: screenWidth), height: AEHR.sp(54, width: screenWidth))
                            .background(Circle().fill(Color(red: 0.02, green: 0.14, blue: 0.24).opacity(0.86)))
                    }
                    .buttonStyle(AEHRPressStyle())
                    .padding(.top, AEHR.sp(12, width: screenWidth))
                    .padding(.trailing, AEHR.sp(12, width: screenWidth))
                }
                .overlay(alignment: .bottom) {
                    LinearGradient(
                        colors: [Color.clear, Color(red: 0.02, green: 0.14, blue: 0.23).opacity(0.96)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: AEHR.sp(70, width: screenWidth))
                    .allowsHitTesting(false)
                }

                VStack(spacing: AEHR.sp(17, width: screenWidth)) {
                    VStack(spacing: AEHR.sp(8, width: screenWidth)) {
                        HStack(spacing: AEHR.sp(17, width: screenWidth)) {
                            Circle().fill(AEHR.goldText).frame(width: AEHR.sp(4, width: screenWidth), height: AEHR.sp(4, width: screenWidth))
                            Text("今日第一步")
                                .font(.system(size: AEHR.fz(45, width: screenWidth), weight: .black))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.72)
                            Circle().fill(AEHR.goldText).frame(width: AEHR.sp(4, width: screenWidth), height: AEHR.sp(4, width: screenWidth))
                        }

                        Text("迈出这一小步，你的岛屿就会改变")
                            .font(.system(size: AEHR.fz(18, width: screenWidth), weight: .semibold))
                            .foregroundStyle(Color.white.opacity(0.78))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }

                    Button(action: {
                        onSelectFirstStepTask { title, subtitle, minutes in
                            dialogTaskTitle = title
                            dialogTaskSubtitle = subtitle
                            dialogFocusMinutes = max(1, minutes)
                            dialogCrystalReward = FocusCrystalRewardRules.normalSuccessReward(minutes: dialogFocusMinutes)
                        }
                    }) {
                        HStack(spacing: AEHR.sp(14, width: screenWidth)) {
                            ZStack {
                                RoundedRectangle(cornerRadius: AEHR.sp(12, width: screenWidth), style: .continuous)
                                    .fill(Color(red: 0.07, green: 0.21, blue: 0.34))
                                assetImage(AEHR.firstStepDoc, width: AEHR.sp(72, width: screenWidth), height: AEHR.sp(75, width: screenWidth))
                            }
                            .frame(width: AEHR.sp(84, width: screenWidth), height: AEHR.sp(76, width: screenWidth))

                            VStack(alignment: .leading, spacing: AEHR.sp(8, width: screenWidth)) {
                                Text(dialogTaskTitle)
                                    .font(.system(size: AEHR.fz(28, width: screenWidth), weight: .black))
                                    .foregroundStyle(.white)
                                    .lineLimit(2)
                                    .minimumScaleFactor(0.7)
                                Text(dialogTaskSubtitle)
                                    .font(.system(size: AEHR.fz(16, width: screenWidth), weight: .semibold))
                                    .foregroundStyle(Color.white.opacity(0.66))
                                    .lineLimit(2)
                                    .minimumScaleFactor(0.75)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right")
                                .font(.system(size: AEHR.sp(14, width: screenWidth), weight: .bold))
                                .foregroundStyle(Color.white.opacity(0.42))
                        }
                        .padding(.horizontal, AEHR.sp(13, width: screenWidth))
                        .frame(minHeight: AEHR.sp(92, width: screenWidth))
                        .background(
                            RoundedRectangle(cornerRadius: AEHR.sp(14, width: screenWidth), style: .continuous)
                                .fill(Color(red: 0.05, green: 0.17, blue: 0.29).opacity(0.96))
                                .overlay(
                                    RoundedRectangle(cornerRadius: AEHR.sp(14, width: screenWidth), style: .continuous)
                                        .strokeBorder(Color.white.opacity(0.10), lineWidth: 1)
                                )
                        )
                    }
                    .buttonStyle(AEHRPressStyle())

                    HStack(spacing: 0) {
                        firstStepDialogMetric(
                            systemIcon: "clock.fill",
                            asset: nil,
                            title: "只需 \(max(1, dialogFocusMinutes)) 分钟",
                            lines: ["专注一小局", "轻松完成"],
                            action: {
                                onSelectFirstStepDuration(dialogFocusMinutes) { minutes, crystalReward in
                                    dialogFocusMinutes = max(1, minutes)
                                    dialogCrystalReward = max(0, crystalReward)
                                }
                            }
                        )
                        firstStepDialogDivider
                        firstStepDialogMetric(systemIcon: nil, asset: AEHR.firstStepFlag, title: "完成后", lines: ["路线前进 1 格", "你的岛屿更进一步"])
                        firstStepDialogDivider
                        firstStepDialogMetric(
                            systemIcon: nil,
                            asset: AEHR.firstStepReward,
                            title: "完成奖励",
                            lines: ["行动晶石 +\(max(0, dialogCrystalReward))", "今日进度 +1"]
                        )
                    }
                    .frame(height: AEHR.sp(105, width: screenWidth))

                    firstStepAbyssModeToggle

                    Button(action: startFirstStepActionFromDialog) {
                        HStack(spacing: AEHR.sp(16, width: screenWidth)) {
                            Image(systemName: "play.fill")
                                .font(.system(size: AEHR.sp(34, width: screenWidth), weight: .black))
                            Text("开始这一局")
                                .font(.system(size: AEHR.fz(38, width: screenWidth), weight: .black))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: AEHR.sp(72, width: screenWidth))
                        .background(
                            Capsule(style: .continuous)
                                .fill(LinearGradient(colors: [Color(red: 0.35, green: 0.67, blue: 1.0), Color(red: 0.09, green: 0.43, blue: 0.95)], startPoint: .top, endPoint: .bottom))
                                .overlay(Capsule(style: .continuous).strokeBorder(Color.white.opacity(0.22), lineWidth: 1))
                                .shadow(color: Color(red: 0.05, green: 0.38, blue: 1.0).opacity(0.38), radius: AEHR.sp(10, width: screenWidth), y: AEHR.sp(3, width: screenWidth))
                        )
                    }
                    .buttonStyle(AEHRPressStyle())

                    Button(action: presentFirstStepAIBreakdownDialog) {
                        HStack(spacing: AEHR.sp(8, width: screenWidth)) {
                            Text("不知道怎么做？让 AI 帮你拆成更小的一步")
                            Text("›")
                                .font(.system(size: AEHR.fz(24, width: screenWidth), weight: .black))
                        }
                        .font(.system(size: AEHR.fz(15, width: screenWidth), weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.48))
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, AEHR.sp(16, width: screenWidth))
                .padding(.top, AEHR.sp(2, width: screenWidth))
                .padding(.bottom, AEHR.sp(18, width: screenWidth))
            }
            .frame(width: cardW)
            .background(
                RoundedRectangle(cornerRadius: cardCorner, style: .continuous)
                    .fill(LinearGradient(colors: [Color(red: 0.04, green: 0.20, blue: 0.34), Color(red: 0.01, green: 0.12, blue: 0.21)], startPoint: .top, endPoint: .bottom))
                    .overlay(
                        RoundedRectangle(cornerRadius: cardCorner, style: .continuous)
                            .strokeBorder(Color(red: 0.38, green: 0.69, blue: 1.0).opacity(0.46), lineWidth: 1.2)
                    )
                    .shadow(color: .black.opacity(0.42), radius: AEHR.sp(26, width: screenWidth), y: AEHR.sp(13, width: screenWidth))
            )
        }
        .frame(width: screenWidth, height: screenHeight)
    }

    private var firstStepAIBreakdownDialog: some View {
        let modalScale = AEHR.s(screenWidth)
        let cardW = min(screenWidth - 36 * modalScale, 358 * modalScale)
        let cardCorner = 22 * modalScale
        let titleColor = Color(red: 0.04, green: 0.11, blue: 0.23)
        let bodyColor = Color(red: 0.42, green: 0.49, blue: 0.61)

        return ZStack {
            Color(red: 0.0, green: 0.02, blue: 0.05)
                .opacity(0.72)
                .ignoresSafeArea()
                .onTapGesture {}

            VStack(spacing: 0) {
                ZStack(alignment: .topTrailing) {
                    VStack(spacing: 7 * modalScale) {
                        assetImage(AEHR.aiBreakdownHero, width: 82 * modalScale, height: 58 * modalScale)
                            .padding(.top, 16 * modalScale)

                        VStack(spacing: 4 * modalScale) {
                            Text("你为什么不想做这一步？")
                                .font(.system(size: AEHR.fz(31, width: screenWidth), weight: .black))
                                .foregroundStyle(titleColor)
                                .lineLimit(1)
                                .minimumScaleFactor(0.72)

                            Text("告诉我原因，我帮你调整更合适的第一步")
                                .font(.system(size: AEHR.fz(15, width: screenWidth), weight: .semibold))
                                .foregroundStyle(bodyColor)
                                .lineLimit(1)
                                .minimumScaleFactor(0.76)
                        }
                    }
                    .frame(maxWidth: .infinity)

                    Button(action: dismissFirstStepAIBreakdownDialog) {
                        Image(systemName: "xmark")
                            .font(.system(size: 22 * modalScale, weight: .black))
                            .foregroundStyle(Color(red: 0.13, green: 0.29, blue: 0.50))
                            .frame(width: 46 * modalScale, height: 46 * modalScale)
                            .background(Circle().fill(Color(red: 0.84, green: 0.92, blue: 1.0)))
                    }
                    .buttonStyle(AEHRPressStyle())
                    .padding(.top, 14 * modalScale)
                    .padding(.trailing, 14 * modalScale)
                }

                VStack(spacing: 8 * modalScale) {
                    firstStepAIBreakdownOption(index: 1, asset: AEHR.aiBreakdownTooHard, title: "太难 / 太大", subtitle: "我想把它拆成更小一步")
                    firstStepAIBreakdownOption(index: 2, asset: AEHR.aiBreakdownGuide, title: "不知道怎么做", subtitle: "需要具体步骤和指引")
                    firstStepAIBreakdownOption(index: 3, asset: AEHR.aiBreakdownPriority, title: "不是我现在最重要的事", subtitle: "帮我重新判断优先级")
                    firstStepAIBreakdownOption(index: 4, asset: AEHR.aiBreakdownSwap, title: "我想换一个", subtitle: "换一个更合适的第一步")
                    firstStepAIBreakdownOption(index: 5, asset: AEHR.aiBreakdownEdit, title: "我自己编辑", subtitle: "我想自己调整这一步")
                }
                .padding(.top, 14 * modalScale)
                .padding(.horizontal, 14 * modalScale)
                .padding(.bottom, 16 * modalScale)
            }
            .frame(width: cardW)
            .background(
                RoundedRectangle(cornerRadius: cardCorner, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.93, green: 0.97, blue: 1.0),
                                Color(red: 0.96, green: 0.98, blue: 1.0),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .shadow(color: Color.black.opacity(0.28), radius: 22 * modalScale, y: 10 * modalScale)
            )
        }
        .frame(width: screenWidth, height: screenHeight)
    }

    private func firstStepAIBreakdownOption(index: Int, asset: String, title: String, subtitle: String) -> some View {
        let modalScale = AEHR.s(screenWidth)
        let titleColor = Color(red: 0.04, green: 0.11, blue: 0.23)
        let bodyColor = Color(red: 0.43, green: 0.50, blue: 0.62)
        let blue = Color(red: 0.39, green: 0.64, blue: 0.94)

        return Button(action: {}) {
            HStack(spacing: 10 * modalScale) {
                Text("\(index)")
                    .font(.system(size: 17 * modalScale, weight: .black))
                    .foregroundStyle(.white)
                    .frame(width: 30 * modalScale, height: 30 * modalScale)
                    .background(Circle().fill(blue))
                    .shadow(color: blue.opacity(0.22), radius: 4 * modalScale, y: 2 * modalScale)

                assetImage(asset, width: 52 * modalScale, height: 46 * modalScale)

                VStack(alignment: .leading, spacing: 3 * modalScale) {
                    Text(title)
                        .font(.system(size: AEHR.fz(20, width: screenWidth), weight: .black))
                        .foregroundStyle(titleColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                    Text(subtitle)
                        .font(.system(size: AEHR.fz(14, width: screenWidth), weight: .semibold))
                        .foregroundStyle(bodyColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                }
                Spacer(minLength: 0)
                Text("›")
                    .font(.system(size: AEHR.fz(31, width: screenWidth), weight: .black))
                    .foregroundStyle(blue.opacity(0.70))
            }
            .padding(.leading, 11 * modalScale)
            .padding(.trailing, 14 * modalScale)
            .frame(height: 58 * modalScale)
            .background(
                RoundedRectangle(cornerRadius: 15 * modalScale, style: .continuous)
                    .fill(Color.white.opacity(0.80))
                    .overlay(
                        RoundedRectangle(cornerRadius: 15 * modalScale, style: .continuous)
                            .strokeBorder(Color(red: 0.82, green: 0.90, blue: 0.99), lineWidth: 1)
                    )
                    .shadow(color: Color(red: 0.25, green: 0.49, blue: 0.78).opacity(0.14), radius: 6 * modalScale, y: 2 * modalScale)
            )
        }
        .buttonStyle(AEHRPressStyle())
    }

    private var firstStepAbyssModeToggle: some View {
        Button(action: { firstStepAbyssModeEnabled.toggle() }) {
            HStack(spacing: AEHR.sp(12, width: screenWidth)) {
                ZStack {
                    RoundedRectangle(cornerRadius: AEHR.sp(12, width: screenWidth), style: .continuous)
                        .fill(Color(red: 0.10, green: 0.18, blue: 0.34))
                    assetImage(
                        AEHR.abyssPortal,
                        width: AEHR.sp(34, width: screenWidth),
                        height: AEHR.sp(26, width: screenWidth)
                    )
                }
                .frame(width: AEHR.sp(52, width: screenWidth), height: AEHR.sp(52, width: screenWidth))

                VStack(alignment: .leading, spacing: AEHR.sp(4, width: screenWidth)) {
                    Text("开启深渊模式")
                        .font(.system(size: AEHR.fz(18, width: screenWidth), weight: .black))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text("签晶石契约并屏蔽干扰应用")
                        .font(.system(size: AEHR.fz(14, width: screenWidth), weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.58))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }

                Spacer(minLength: 0)

                ZStack {
                    Capsule(style: .continuous)
                        .fill(firstStepAbyssModeEnabled ? Color(red: 0.35, green: 0.67, blue: 1.0) : Color.white.opacity(0.18))
                        .frame(width: AEHR.sp(52, width: screenWidth), height: AEHR.sp(30, width: screenWidth))
                    Circle()
                        .fill(Color.white)
                        .frame(width: AEHR.sp(24, width: screenWidth), height: AEHR.sp(24, width: screenWidth))
                        .offset(x: firstStepAbyssModeEnabled ? AEHR.sp(11, width: screenWidth) : -AEHR.sp(11, width: screenWidth))
                }
                .animation(.spring(response: 0.22, dampingFraction: 0.86), value: firstStepAbyssModeEnabled)
            }
            .padding(.horizontal, AEHR.sp(13, width: screenWidth))
            .frame(minHeight: AEHR.sp(64, width: screenWidth))
            .background(
                RoundedRectangle(cornerRadius: AEHR.sp(14, width: screenWidth), style: .continuous)
                    .fill(Color(red: 0.05, green: 0.17, blue: 0.29).opacity(firstStepAbyssModeEnabled ? 0.98 : 0.88))
                    .overlay(
                        RoundedRectangle(cornerRadius: AEHR.sp(14, width: screenWidth), style: .continuous)
                            .strokeBorder(
                                firstStepAbyssModeEnabled
                                    ? Color(red: 0.38, green: 0.69, blue: 1.0).opacity(0.72)
                                    : Color.white.opacity(0.10),
                                lineWidth: 1
                            )
                    )
            )
        }
        .buttonStyle(AEHRPressStyle())
        .accessibilityLabel(firstStepAbyssModeEnabled ? "已开启深渊模式" : "未开启深渊模式")
        .accessibilityAddTraits(firstStepAbyssModeEnabled ? .isSelected : [])
    }

    private var firstStepDialogDivider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.08))
            .frame(width: 1, height: AEHR.sp(72, width: screenWidth))
    }

    private func firstStepDialogMetric(
        systemIcon: String?,
        asset: String?,
        title: String,
        lines: [String],
        action: (() -> Void)? = nil
    ) -> some View {
        let content = VStack(spacing: AEHR.sp(8, width: screenWidth)) {
            Group {
                if let asset {
                    assetImage(asset, width: AEHR.sp(43, width: screenWidth), height: AEHR.sp(39, width: screenWidth))
                } else if let systemIcon {
                    Image(systemName: systemIcon)
                        .font(.system(size: AEHR.sp(34, width: screenWidth), weight: .black))
                        .foregroundStyle(LinearGradient(colors: [Color(red: 0.45, green: 0.82, blue: 1.0), Color(red: 0.12, green: 0.46, blue: 1.0)], startPoint: .top, endPoint: .bottom))
                }
            }
            .frame(height: AEHR.sp(38, width: screenWidth))

            Text(title)
                .font(.system(size: AEHR.fz(18, width: screenWidth), weight: .black))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            VStack(spacing: AEHR.sp(3, width: screenWidth)) {
                ForEach(lines, id: \.self) { line in
                    Text(line)
                        .font(.system(size: AEHR.fz(14, width: screenWidth), weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.58))
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                }
            }
        }
        .frame(maxWidth: .infinity)

        return Group {
            if let action {
                Button(action: action) {
                    content
                }
                .buttonStyle(AEHRPressStyle())
            } else {
                content
            }
        }
    }

    private var topRightToolStack: some View {
        Group {
            if hudPanelsVisible {
                VStack(spacing: AEHR.sp(8, width: screenWidth)) {
                    toolButton(asset: AEHR.actionCard, label: "主线任务", showsDot: true, action: onOpenActionCard)
                    toolButton(asset: AEHR.abyssPortal, label: "深渊模式", showsDot: false, action: onOpenAbyssMode)
                }
                .frame(width: AEHR.sp(78, width: screenWidth))
                .position(
                    x: screenWidth - AEHR.sp(53, width: screenWidth),
                    y: topHUDContentInset + AEHR.sp(118, width: screenWidth)
                )
                .transition(.opacity)
            }
        }
    }

    // MARK: - Bottom actions

    private var bottomStack: some View {
        Group {
            if hudPanelsVisible {
                VStack(spacing: AEHR.sp(10, width: screenWidth)) {
                    growthCard
                        .transition(.opacity)
                    worldBanner
                        .transition(.opacity)
                }
            } else {
                EmptyView()
            }
        }
    }

    private var actionBar: some View {
        let rowW = screenWidth - AEHR.sp(24, width: screenWidth)

        return startFocusButton(expanded: true)
        .frame(width: rowW)
    }

    private func startFocusButton(expanded: Bool) -> some View {
        let startW = expanded
            ? screenWidth - AEHR.sp(24, width: screenWidth)
            : AEHR.sp(270, width: screenWidth)
        let startH = expanded ? AEHR.sp(92, width: screenWidth) : AEHR.sp(76, width: screenWidth)
        let compassSize = expanded ? AEHR.sp(62, width: screenWidth) : AEHR.sp(52, width: screenWidth)
        let titleSize = expanded ? AEHR.pt(36, width: screenWidth) : AEHR.pt(30, width: screenWidth)
        let subtitleSize = expanded ? AEHR.pt(16, width: screenWidth) : AEHR.pt(14, width: screenWidth)

        return Button(action: { presentFirstStepActionDialog(source: "action_card_tool") }) {
            HStack(spacing: AEHR.pt(expanded ? 14 : 10, width: screenWidth)) {
                ZStack {
                    Circle().fill(Color.white.opacity(0.58))
                    compassGlyph(iconSize: expanded ? 20 : 18)
                }
                .frame(width: compassSize, height: compassSize)

                VStack(alignment: .leading, spacing: AEHR.pt(4, width: screenWidth)) {
                    Text("开始这一局")
                        .font(.system(size: titleSize, weight: .black))
                        .foregroundStyle(AEHR.startBtnText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Text("专注 \(max(1, model.focusMinutes)) 分钟，前进一步")
                        .font(.system(size: subtitleSize, weight: .bold))
                        .foregroundStyle(AEHR.startBtnText.opacity(0.92))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                if expanded { Spacer(minLength: 0) }
            }
            .padding(.horizontal, AEHR.pt(expanded ? 20 : 16, width: screenWidth))
            .frame(width: startW, height: startH)
            .background(
                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 1, green: 0.95, blue: 0.50),
                                Color(red: 1, green: 0.77, blue: 0.25),
                                Color(red: 0.95, green: 0.65, blue: 0.16),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .shadow(color: Color(red: 1, green: 0.82, blue: 0.24).opacity(0.92), radius: AEHR.pt(18, width: screenWidth), y: AEHR.pt(2, width: screenWidth))
            )
            .overlay {
                Capsule(style: .continuous)
                    .strokeBorder(Color.white.opacity(0.54), lineWidth: AEHR.pt(1.4, width: screenWidth))
            }
            .overlay(alignment: .bottom) {
                Capsule(style: .continuous)
                    .fill(Color(red: 0.70, green: 0.42, blue: 0.06))
                    .frame(height: AEHR.pt(4, width: screenWidth))
                    .offset(y: AEHR.pt(2, width: screenWidth))
            }
        }
        .buttonStyle(AEHRPressStyle())
    }

    private var growthCard: some View {
        glassCard(cornerRadius: AEHR.pt(17, width: screenWidth)) {
            VStack(alignment: .leading, spacing: AEHR.pt(12, width: screenWidth)) {
                Button(action: onOpenGrowth) {
                    HStack {
                        Text("我的成长")
                            .font(.system(size: AEHR.pt(17, width: screenWidth), weight: .black))
                            .foregroundStyle(.white)
                        Spacer()
                        Text("›")
                            .font(.system(size: AEHR.pt(26, width: screenWidth), weight: .black))
                            .foregroundStyle(.white)
                    }
                }
                .buttonStyle(AEHRPressStyle())

                HStack(spacing: 0) {
                    Button {
                        showWinRateDetailSheet = true
                    } label: {
                        growthStat(
                            asset: AEHR.growthFlag,
                            w: 56,
                            h: 64,
                            label: "行动胜率",
                            value: ActionWinRateRules.formattedWinRateDisplay(
                                percent: liveActionWinRatePercent,
                                totalCount: liveActionWinRateTotal
                            )
                        )
                    }
                    .buttonStyle(AEHRPressStyle())
                    statDivider
                    Button {
                        showRoundHistorySheet = true
                    } label: {
                        growthStat(asset: AEHR.growthShield, w: 56, h: 60, label: "累计局数", value: "\(liveTotalRounds)")
                    }
                    .buttonStyle(AEHRPressStyle())
                    statDivider
                    Button {
                        showConsecutiveRecordSheet = true
                    } label: {
                        growthStat(asset: AEHR.growthTarget, w: 56, h: 52, label: "连续行动", value: "\(liveConsecutiveRounds) 局")
                    }
                    .buttonStyle(AEHRPressStyle())
                    statDivider
                    Button {
                        showGrowthValueSheet = true
                    } label: {
                        growthStat(asset: AEHR.growthChart, w: 56, h: 60, label: "成长值", value: "\(liveGrowthValue)")
                    }
                    .buttonStyle(AEHRPressStyle())
                }
            }
            .padding(AEHR.pt(14, width: screenWidth))
        }
        .frame(width: screenWidth - AEHR.sp(24, width: screenWidth), height: AEHR.sp(148, width: screenWidth))
        .sheet(isPresented: $showWinRateDetailSheet) {
            winRateDetailSheet
        }
        .sheet(isPresented: $showRoundHistorySheet, onDismiss: {
            // 关闭累计局数时一并收起嵌套日历，避免残留 true 导致下次点不开。
            showRoundDayCalendarSheet = false
            showCategoryPicker = false
            dayListMode = .list
        }) {
            // 日历必须挂在「累计局数」sheet 内容上：父视图同屏只能 present 一层 sheet。
            roundHistorySheet
                .sheet(isPresented: $showRoundDayCalendarSheet, onDismiss: {
                    showCategoryPicker = false
                    dayListMode = .list
                }) {
                    roundDayCalendarSheet
                }
        }
        .sheet(isPresented: $showConsecutiveRecordSheet) {
            consecutiveRecordSheet
        }
        .sheet(isPresented: $showGrowthValueSheet) {
            growthValueSheet
        }
    }

    private var todayRoundDayKey: String {
        FocusRoundStatsRules.dayKey(for: Date())
    }

    private var todayRoundHistory: [FocusRoundHistoryItem] {
        liveRoundHistory.filter { $0.dayKey == todayRoundDayKey }
    }

    private var selectedDayRoundHistory: [FocusRoundHistoryItem] {
        liveRoundHistory.filter { $0.dayKey == selectedRoundDayKey }
    }

    private var timelineDayRounds: [FocusRoundHistoryItem] {
        FocusRoundDayViewRules.timelineSorted(selectedDayCompletedFocusRounds) { $0.startedAt }
    }

    private var heatmapMinutesByDay: [String: Int] {
        FocusRoundDayViewRules.completedFocusMinutesByDayKey(
            events: liveRoundHistory.map {
                ($0.dayKey, $0.plannedMinutes, $0.settled, $0.succeeded)
            }
        )
    }

    private var isTimelineMode: Bool {
        if case .timeline = dayListMode { return true }
        return false
    }

    private var isCategoryMode: Bool {
        if case .category = dayListMode { return true }
        return false
    }

    private var isReviewMode: Bool {
        if case .review = dayListMode { return true }
        return false
    }

    private var selectedDayCompletedFocusRounds: [FocusRoundHistoryItem] {
        FocusRoundDayViewRules.completedFocusSources(
            selectedDayRoundHistory,
            settled: { $0.settled },
            succeeded: { $0.succeeded }
        )
    }

    private func dayActionChip(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: AEHR.fz(14, width: screenWidth), weight: .bold))
                .foregroundStyle(active ? appearanceTokens.selectedChipText : appearanceTokens.unselectedChipText)
                .padding(.horizontal, AEHR.pt(10, width: screenWidth))
                .padding(.vertical, AEHR.pt(7, width: screenWidth))
                .background(
                    Capsule()
                        .fill(active ? appearanceTokens.selectedChipFill : appearanceTokens.unselectedChipFill)
                )
        }
        .buttonStyle(AEHRPressStyle())
    }

    private func timelineTimeLabel(_ startedAt: TimeInterval) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: Date(timeIntervalSince1970: startedAt))
    }

    private var roundHistorySheet: some View {
        let tokens = appearanceTokens
        return VStack(alignment: .leading, spacing: AEHR.pt(16, width: screenWidth)) {
            HStack(alignment: .top, spacing: AEHR.pt(12, width: screenWidth)) {
                VStack(alignment: .leading, spacing: AEHR.pt(4, width: screenWidth)) {
                    Text("累计局数")
                        .font(.system(size: AEHR.fz(26, width: screenWidth), weight: .black))
                        .foregroundStyle(tokens.primaryText)
                    Text("共 \(liveTotalRounds) 局 · 今天 \(todayRoundHistory.count) 局")
                        .font(.system(size: AEHR.fz(16, width: screenWidth), weight: .semibold))
                        .foregroundStyle(tokens.secondaryText)
                }
                Spacer(minLength: 0)
                Button {
                    selectedRoundDayKey = todayRoundDayKey
                    dayListMode = .list
                    roundCalendarMonth = Calendar.current.date(
                        from: Calendar.current.dateComponents([.year, .month], from: Date())
                    ) ?? Date()
                    showRoundDayCalendarSheet = true
                } label: {
                    Text("查看日期任务")
                        .font(.system(size: AEHR.fz(14, width: screenWidth), weight: .bold))
                        .foregroundStyle(tokens.selectedChipText)
                        .padding(.horizontal, AEHR.pt(10, width: screenWidth))
                        .padding(.vertical, AEHR.pt(8, width: screenWidth))
                        .background(
                            Capsule()
                                .fill(tokens.selectedChipFill)
                        )
                }
                .buttonStyle(AEHRPressStyle())
            }

            Text("今天的局")
                .font(.system(size: AEHR.fz(18, width: screenWidth), weight: .black))
                .foregroundStyle(tokens.primaryText)

            if todayRoundHistory.isEmpty {
                Text("今天还没有开始过专注局")
                    .font(.system(size: AEHR.fz(16, width: screenWidth), weight: .semibold))
                    .foregroundStyle(tokens.secondaryText)
                    .frame(maxWidth: .infinity, minHeight: AEHR.pt(80, width: screenWidth), alignment: .center)
            } else {
                ScrollView {
                    VStack(spacing: AEHR.pt(10, width: screenWidth)) {
                        ForEach(todayRoundHistory) { item in
                            roundHistoryRow(item)
                        }
                    }
                }
            }

            Spacer(minLength: 0)

            growthDetailDismissButton {
                showRoundHistorySheet = false
            }
        }
        .padding(AEHR.pt(20, width: screenWidth))
        .foregroundStyle(tokens.primaryText)
        .background(tokens.sheetBackground.ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(tokens.sheetBackground)
    }

    private var roundDayCalendarSheet: some View {
        let dayLabel = FocusRoundStatsRules.dayHeaderLabel(dayKey: selectedRoundDayKey)
        let tokens = appearanceTokens
        return GeometryReader { geo in
            let calendarHeight = max(AEHR.pt(280, width: screenWidth), geo.size.height * 0.5)
            VStack(spacing: AEHR.pt(12, width: screenWidth)) {
                VStack(alignment: .leading, spacing: AEHR.pt(4, width: screenWidth)) {
                    Text("日期任务")
                        .font(.system(size: AEHR.fz(24, width: screenWidth), weight: .black))
                        .foregroundStyle(tokens.primaryText)
                    Text("点选日期，查看当天完成/参与的局")
                        .font(.system(size: AEHR.fz(13, width: screenWidth), weight: .semibold))
                        .foregroundStyle(tokens.secondaryText)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                roundMonthCalendar
                    .frame(height: calendarHeight)
                    .frame(maxWidth: .infinity)

                HStack(alignment: .center, spacing: AEHR.pt(6, width: screenWidth)) {
                    Text("\(dayLabel) · \(selectedDayCompletedFocusRounds.count) 局")
                        .font(.system(size: AEHR.fz(20, width: screenWidth), weight: .black))
                        .foregroundStyle(tokens.primaryText)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    dayActionChip("时间线", active: isTimelineMode) {
                        if case .timeline = dayListMode {
                            dayListMode = .list
                        } else {
                            dayListMode = .timeline
                        }
                    }
                    dayActionChip("分类", active: isCategoryMode) {
                        showCategoryPicker = true
                    }
                    dayActionChip("复盘", active: isReviewMode) {
                        heatmapMonth = roundCalendarMonth
                        showFocusHeatmapSheet = true
                    }
                }

                Group {
                    switch dayListMode {
                    case .list:
                        dayRoundsDefaultList
                    case .timeline:
                        dayRoundsTimelineList
                    case .category(let category):
                        dayRoundsCategoryList(category)
                    case .review:
                        dayRoundsReviewSourceList
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)

                growthDetailDismissButton {
                    showRoundDayCalendarSheet = false
                }
            }
            .padding(AEHR.pt(20, width: screenWidth))
            .foregroundStyle(tokens.primaryText)
        }
        .background(tokens.sheetBackground.ignoresSafeArea())
        .confirmationDialog("选择分类", isPresented: $showCategoryPicker, titleVisibility: .visible) {
            ForEach(FocusRoundTaskCategory.allCases, id: \.self) { cat in
                Button(cat.rawValue) {
                    dayListMode = .category(cat)
                }
            }
            Button("取消", role: .cancel) {}
        }
        .sheet(isPresented: $showFocusHeatmapSheet) {
            focusHeatmapSheet
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(tokens.sheetBackground)
    }

    private var focusHeatmapSheet: some View {
        let calendar = Calendar.current
        let monthTitle: String = {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "zh_CN")
            formatter.dateFormat = "yyyy年M月"
            return formatter.string(from: heatmapMonth)
        }()
        let days = roundCalendarDayCells(for: heatmapMonth, calendar: calendar)
        let accent = Color(red: 0.45, green: 0.62, blue: 1.0)

        return VStack(spacing: AEHR.pt(14, width: screenWidth)) {
            Text("热力图")
                .font(.system(size: AEHR.fz(24, width: screenWidth), weight: .black))
                .foregroundStyle(appearanceTokens.primaryText)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack {
                Button {
                    heatmapMonth = calendar.date(byAdding: .month, value: -1, to: heatmapMonth) ?? heatmapMonth
                } label: {
                    Image(systemName: "chevron.left")
                        .frame(width: AEHR.pt(36, width: screenWidth), height: AEHR.pt(36, width: screenWidth))
                        .background(Circle().fill(appearanceTokens.cardFill))
                }
                .buttonStyle(AEHRPressStyle())
                Spacer()
                Text(monthTitle)
                    .font(.system(size: AEHR.fz(18, width: screenWidth), weight: .bold))
                    .foregroundStyle(appearanceTokens.primaryText)
                Spacer()
                Button {
                    heatmapMonth = calendar.date(byAdding: .month, value: 1, to: heatmapMonth) ?? heatmapMonth
                } label: {
                    Image(systemName: "chevron.right")
                        .frame(width: AEHR.pt(36, width: screenWidth), height: AEHR.pt(36, width: screenWidth))
                        .background(Circle().fill(appearanceTokens.cardFill))
                }
                .buttonStyle(AEHRPressStyle())
            }

            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: AEHR.pt(6, width: screenWidth)), count: 7),
                spacing: AEHR.pt(8, width: screenWidth)
            ) {
                ForEach(Array(days.enumerated()), id: \.offset) { _, cell in
                    if let cell {
                        let minutes = heatmapMinutesByDay[cell.dayKey] ?? 0
                        let hoursLabel = FocusRoundDayViewRules.formatHeatmapHours(plannedMinutes: minutes)
                        let intensity = min(1, Double(minutes) / 240.0)
                        Button {
                            selectedRoundDayKey = cell.dayKey
                            dayListMode = .list
                            showFocusHeatmapSheet = false
                        } label: {
                            VStack(spacing: AEHR.pt(4, width: screenWidth)) {
                                RoundedRectangle(cornerRadius: AEHR.pt(8, width: screenWidth), style: .continuous)
                                    .fill(minutes > 0 ? accent.opacity(0.25 + 0.55 * intensity) : appearanceTokens.cardFill)
                                    .overlay(
                                        Text(hoursLabel.isEmpty ? " " : hoursLabel)
                                            .font(.system(size: AEHR.fz(11, width: screenWidth), weight: .bold))
                                            .foregroundStyle(appearanceTokens.primaryText.opacity(minutes > 0 ? 0.95 : 0.25))
                                    )
                                    .frame(height: AEHR.pt(36, width: screenWidth))
                                Text("\(cell.day)")
                                    .font(.system(size: AEHR.fz(11, width: screenWidth), weight: .medium))
                                    .foregroundStyle(appearanceTokens.secondaryText)
                            }
                        }
                        .buttonStyle(AEHRPressStyle())
                        .disabled(cell.isFuture)
                    } else {
                        Color.clear.frame(height: AEHR.pt(52, width: screenWidth))
                    }
                }
            }

            Spacer(minLength: 0)
            growthDetailDismissButton { showFocusHeatmapSheet = false }
        }
        .padding(AEHR.pt(20, width: screenWidth))
        .background(appearanceTokens.sheetBackground.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    @ViewBuilder
    private var dayRoundsReviewSourceList: some View {
        let dayLabel = FocusRoundStatsRules.dayHeaderLabel(dayKey: selectedRoundDayKey)
        let dayMinutes = heatmapMinutesByDay[selectedRoundDayKey] ?? 0
        let dayHours = FocusRoundDayViewRules.formatHeatmapHours(plannedMinutes: dayMinutes)
        let dayRounds = selectedDayCompletedFocusRounds
        let tokens = appearanceTokens

        VStack(alignment: .leading, spacing: AEHR.pt(10, width: screenWidth)) {
            Text("当日专注时长来源")
                .font(.system(size: AEHR.fz(18, width: screenWidth), weight: .black))
                .foregroundStyle(tokens.primaryText)
            Text("\(dayLabel) · 合计 \(dayMinutes) 分钟\(dayHours.isEmpty ? "" : "（\(dayHours)）")")
                .font(.system(size: AEHR.fz(14, width: screenWidth), weight: .semibold))
                .foregroundStyle(tokens.primaryText)

            if dayRounds.isEmpty {
                Text("这一天还没有已完成的专注局。日历时长只统计真实完成的专注分钟。")
                    .font(.system(size: AEHR.fz(14, width: screenWidth), weight: .medium))
                    .foregroundStyle(tokens.secondaryText)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            } else {
                ScrollView {
                    VStack(spacing: AEHR.pt(8, width: screenWidth)) {
                        ForEach(dayRounds) { item in
                            heatmapDurationSourceRow(item)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    @ViewBuilder
    private var dayRoundsDefaultList: some View {
        if selectedDayCompletedFocusRounds.isEmpty {
            Text("这一天没有已完成的专注局")
                .font(.system(size: AEHR.fz(15, width: screenWidth), weight: .semibold))
                .foregroundStyle(appearanceTokens.secondaryText)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        } else {
            ScrollView {
                VStack(spacing: AEHR.pt(10, width: screenWidth)) {
                    ForEach(selectedDayCompletedFocusRounds) { item in
                        roundHistoryRow(item)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var dayRoundsTimelineList: some View {
        if timelineDayRounds.isEmpty {
            Text("这一天没有已完成的专注局")
                .font(.system(size: AEHR.fz(15, width: screenWidth), weight: .semibold))
                .foregroundStyle(appearanceTokens.secondaryText)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(timelineDayRounds) { item in
                        timelineRoundRow(item)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func dayRoundsCategoryList(_ category: FocusRoundTaskCategory) -> some View {
        let summary = FocusRoundDayViewRules.summarizeCategory(
            items: selectedDayCompletedFocusRounds.map {
                ($0.taskTitle, $0.plannedMinutes, $0.settled, $0.succeeded)
            },
            category: category
        )
        let scoped = selectedDayCompletedFocusRounds.filter {
            FocusRoundDayViewRules.inferCategory(title: $0.taskTitle) == category
        }
        let tokens = appearanceTokens
        VStack(alignment: .leading, spacing: AEHR.pt(10, width: screenWidth)) {
            Text("\(category.rawValue) · 完成 \(summary.completedCount) · 用时 \(summary.totalPlannedMinutes) 分钟")
                .font(.system(size: AEHR.fz(16, width: screenWidth), weight: .semibold))
                .foregroundStyle(tokens.primaryText)
                .fixedSize(horizontal: false, vertical: true)
            if scoped.isEmpty {
                Text("该分类下没有已完成局记录")
                    .font(.system(size: AEHR.fz(15, width: screenWidth), weight: .semibold))
                    .foregroundStyle(tokens.secondaryText)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            } else {
                ScrollView {
                    VStack(spacing: AEHR.pt(10, width: screenWidth)) {
                        ForEach(scoped) { item in
                            roundHistoryRow(item)
                        }
                    }
                }
            }
        }
    }

    private func timelineRoundRow(_ item: FocusRoundHistoryItem) -> some View {
        let tokens = appearanceTokens
        return HStack(alignment: .top, spacing: AEHR.pt(10, width: screenWidth)) {
            VStack(spacing: 0) {
                Circle()
                    .fill(tokens.ctaFill)
                    .frame(width: 10, height: 10)
                Rectangle()
                    .fill(tokens.divider)
                    .frame(width: 2)
                    .frame(maxHeight: .infinity)
            }
            .frame(width: 10)

            VStack(alignment: .leading, spacing: AEHR.pt(4, width: screenWidth)) {
                HStack {
                    Text(timelineTimeLabel(item.startedAt))
                        .font(.system(size: AEHR.fz(13, width: screenWidth), weight: .bold))
                        .foregroundStyle(tokens.primaryText)
                    Spacer(minLength: 0)
                    Text(item.statusLabel)
                        .font(.system(size: AEHR.fz(12, width: screenWidth), weight: .bold))
                        .foregroundStyle(
                            item.statusLabel == "完成"
                                ? tokens.successStatus
                                : tokens.unfinishedStatus
                        )
                }
                Text(item.taskTitle)
                    .font(.system(size: AEHR.fz(16, width: screenWidth), weight: .semibold))
                    .foregroundStyle(tokens.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
                if item.plannedMinutes > 0 {
                    Text("\(item.plannedMinutes) 分钟专注")
                        .font(.system(size: AEHR.fz(12, width: screenWidth), weight: .medium))
                        .foregroundStyle(tokens.primaryText)
                }
            }
            .padding(.bottom, AEHR.pt(14, width: screenWidth))
        }
    }

    private func heatmapDurationSourceRow(_ item: FocusRoundHistoryItem) -> some View {
        let tokens = appearanceTokens
        return HStack(alignment: .top, spacing: AEHR.pt(10, width: screenWidth)) {
            VStack(alignment: .leading, spacing: AEHR.pt(4, width: screenWidth)) {
                Text(item.taskTitle)
                    .font(.system(size: AEHR.fz(15, width: screenWidth), weight: .semibold))
                    .foregroundStyle(tokens.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(timelineTimeLabel(item.startedAt)) · 第 \(item.roundNumber) 局")
                    .font(.system(size: AEHR.fz(12, width: screenWidth), weight: .medium))
                    .foregroundStyle(tokens.primaryText)
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: AEHR.pt(4, width: screenWidth)) {
                Text("\(item.plannedMinutes) 分钟")
                    .font(.system(size: AEHR.fz(15, width: screenWidth), weight: .black))
                    .foregroundStyle(tokens.primaryText)
                Text(item.statusLabel)
                    .font(.system(size: AEHR.fz(12, width: screenWidth), weight: .bold))
                    .foregroundStyle(
                        item.statusLabel == "完成"
                            ? tokens.successStatus
                            : tokens.unfinishedStatus
                    )
            }
        }
        .padding(AEHR.pt(12, width: screenWidth))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: AEHR.pt(12, width: screenWidth), style: .continuous)
                .fill(tokens.cardFill)
        )
    }

    private var roundMonthCalendar: some View {
        let calendar = Calendar.current
        let monthTitle: String = {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "zh_CN")
            formatter.dateFormat = "yyyy年M月"
            return formatter.string(from: roundCalendarMonth)
        }()
        let days = roundCalendarDayCells(for: roundCalendarMonth, calendar: calendar)
        let accent = Color(red: 0.45, green: 0.78, blue: 1.0)

        return GeometryReader { geo in
            let hPad = AEHR.pt(8, width: screenWidth)
            let vPad = AEHR.pt(12, width: screenWidth)
            let navH = AEHR.pt(54, width: screenWidth)
            let weekdayH = AEHR.pt(26, width: screenWidth)
            let gapNav = AEHR.pt(10, width: screenWidth)
            let gapWeek = AEHR.pt(8, width: screenWidth)
            let rowCount = max(1, Int(ceil(Double(days.count) / 7.0)))
            let gridW = max(0, geo.size.width - hPad * 2)
            let gridH = max(
                0,
                geo.size.height - vPad * 2 - navH - weekdayH - gapNav - gapWeek
            )
            let colGap = AEHR.pt(2, width: screenWidth)
            let rowGap = AEHR.pt(6, width: screenWidth)
            let cellW = (gridW - colGap * 6) / 7
            let cellH = (gridH - rowGap * CGFloat(max(0, rowCount - 1))) / CGFloat(rowCount)
            let cellSide = max(AEHR.pt(36, width: screenWidth), min(cellW, cellH))
            let dayFontSize = min(cellSide * 0.54, AEHR.fz(32, width: screenWidth))
            let monthFontSize = AEHR.fz(32, width: screenWidth)

            VStack(spacing: gapNav) {
                HStack(spacing: AEHR.pt(8, width: screenWidth)) {
                    Button {
                        roundCalendarMonth = calendar.date(byAdding: .month, value: -1, to: roundCalendarMonth) ?? roundCalendarMonth
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: AEHR.fz(16, width: screenWidth), weight: .semibold))
                            .foregroundStyle(appearanceTokens.primaryText.opacity(0.85))
                            .frame(width: AEHR.pt(44, width: screenWidth), height: AEHR.pt(44, width: screenWidth))
                            .background(Circle().fill(appearanceTokens.cardFill))
                    }
                    .buttonStyle(AEHRPressStyle())

                    Spacer(minLength: 0)
                    Text(monthTitle)
                        .font(.system(size: monthFontSize, weight: .black))
                        .foregroundStyle(appearanceTokens.primaryText)
                        .tracking(0.6)
                    Spacer(minLength: 0)

                    Button {
                        roundCalendarMonth = calendar.date(byAdding: .month, value: 1, to: roundCalendarMonth) ?? roundCalendarMonth
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.system(size: AEHR.fz(16, width: screenWidth), weight: .semibold))
                            .foregroundStyle(appearanceTokens.primaryText.opacity(0.85))
                            .frame(width: AEHR.pt(44, width: screenWidth), height: AEHR.pt(44, width: screenWidth))
                            .background(Circle().fill(appearanceTokens.cardFill))
                    }
                    .buttonStyle(AEHRPressStyle())
                }
                .frame(height: navH)

                HStack(spacing: 0) {
                    ForEach(["日", "一", "二", "三", "四", "五", "六"], id: \.self) { weekday in
                        Text(weekday)
                            .font(.system(size: AEHR.fz(15, width: screenWidth), weight: .semibold))
                            .foregroundStyle(appearanceTokens.secondaryText)
                            .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: weekdayH)

                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: colGap), count: 7),
                    spacing: rowGap
                ) {
                    ForEach(Array(days.enumerated()), id: \.offset) { _, cell in
                        if let cell {
                            let isSelected = selectedRoundDayKey == cell.dayKey
                            let isToday = cell.dayKey == todayRoundDayKey
                            let completedMinutes = heatmapMinutesByDay[cell.dayKey] ?? 0
                            let hoursLabel = FocusRoundDayViewRules.formatHeatmapHours(plannedMinutes: completedMinutes)
                            Button {
                                selectedRoundDayKey = cell.dayKey
                                if !isReviewMode {
                                    dayListMode = .list
                                }
                            } label: {
                                if isReviewMode {
                                    let intensity = min(1, Double(completedMinutes) / 240.0)
                                    let hoursFontSize = min(dayFontSize * 0.5, AEHR.fz(18, width: screenWidth))
                                    // 热力块尽量正方形：以列宽为准，并给下方日期数字留空。
                                    let dayLabelReserve = dayFontSize + AEHR.pt(6, width: screenWidth)
                                    let boxSide = min(
                                        cellW * 0.92,
                                        max(AEHR.pt(34, width: screenWidth), cellSide - dayLabelReserve)
                                    )
                                    VStack(spacing: AEHR.pt(3, width: screenWidth)) {
                                        RoundedRectangle(cornerRadius: AEHR.pt(10, width: screenWidth), style: .continuous)
                                            .fill(
                                                completedMinutes > 0
                                                    ? Color(red: 0.45, green: 0.62, blue: 1.0).opacity(0.25 + 0.55 * intensity)
                                                    : Color.white.opacity(0.08)
                                            )
                                            .overlay(
                                                RoundedRectangle(cornerRadius: AEHR.pt(10, width: screenWidth), style: .continuous)
                                                    .strokeBorder(
                                                        isSelected ? Color.white.opacity(0.9) : Color.clear,
                                                        lineWidth: 1.5
                                                    )
                                            )
                                            .overlay(
                                                Text(hoursLabel.isEmpty ? " " : hoursLabel)
                                                    .font(.system(size: hoursFontSize, weight: .black))
                                                    .foregroundStyle(Color.white.opacity(completedMinutes > 0 ? 0.95 : 0.22))
                                            )
                                            .frame(width: boxSide, height: boxSide)
                                        Text("\(cell.day)")
                                            .font(.system(
                                                size: dayFontSize,
                                                weight: isSelected || isToday ? .black : .bold
                                            ))
                                            .foregroundStyle(
                                                appearanceTokens.primaryText.opacity(
                                                    cell.isFuture ? 0.28 : (isSelected ? 0.95 : 0.78)
                                                )
                                            )
                                    }
                                    .frame(maxWidth: .infinity)
                                    .frame(height: cellSide)
                                } else {
                                    ZStack {
                                        if isSelected {
                                            Circle()
                                                .fill(accent)
                                        } else if isToday {
                                            Circle()
                                                .strokeBorder(accent.opacity(0.55), lineWidth: 1.5)
                                        }

                                        VStack(spacing: 5) {
                                            Text("\(cell.day)")
                                                .font(.system(
                                                    size: dayFontSize,
                                                    weight: isSelected || isToday ? .black : .bold
                                                ))
                                                .foregroundStyle(
                                                    isSelected
                                                        ? Color.black.opacity(0.88)
                                                        : appearanceTokens.primaryText.opacity(cell.isFuture ? 0.28 : 0.92)
                                                )
                                            Circle()
                                                .fill(
                                                    cell.hasRounds
                                                        ? (isSelected ? Color.black.opacity(0.45) : Color(red: 1, green: 0.78, blue: 0.28))
                                                        : Color.clear
                                                )
                                                .frame(width: 6, height: 6)
                                        }
                                    }
                                    .frame(width: cellSide, height: cellSide)
                                    .frame(maxWidth: .infinity)
                                }
                            }
                            .buttonStyle(AEHRPressStyle())
                            .disabled(cell.isFuture)
                        } else {
                            Color.clear
                                .frame(height: cellSide)
                        }
                    }
                }
                .frame(maxHeight: .infinity, alignment: .top)
            }
            .padding(.horizontal, hPad)
            .padding(.vertical, vPad)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(
                RoundedRectangle(cornerRadius: AEHR.pt(18, width: screenWidth), style: .continuous)
                    .fill(Color.white.opacity(0.05))
                    .overlay(
                        RoundedRectangle(cornerRadius: AEHR.pt(18, width: screenWidth), style: .continuous)
                            .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
                    )
            )
        }
    }

    private struct RoundCalendarDayCell {
        let day: Int
        let dayKey: String
        let hasRounds: Bool
        let isFuture: Bool
    }

    private func roundCalendarDayCells(
        for month: Date,
        calendar: Calendar
    ) -> [RoundCalendarDayCell?] {
        guard let monthInterval = calendar.dateInterval(of: .month, for: month),
              let firstWeekday = calendar.dateComponents([.weekday], from: monthInterval.start).weekday
        else { return [] }

        let leadingEmpty = max(0, firstWeekday - calendar.firstWeekday)
        let dayCount = calendar.range(of: .day, in: .month, for: month)?.count ?? 0
        let todayKey = todayRoundDayKey
        var cells: [RoundCalendarDayCell?] = Array(repeating: nil, count: leadingEmpty)
        for day in 1...dayCount {
            var comps = calendar.dateComponents([.year, .month], from: month)
            comps.day = day
            let date = calendar.date(from: comps) ?? month
            let key = FocusRoundStatsRules.dayKey(for: date)
            cells.append(
                RoundCalendarDayCell(
                    day: day,
                    dayKey: key,
                    hasRounds: liveDaysWithRounds.contains(key) || liveRoundHistory.contains(where: { $0.dayKey == key }),
                    isFuture: key > todayKey
                )
            )
        }
        while cells.count % 7 != 0 {
            cells.append(nil)
        }
        return cells
    }

    private func roundHistoryRow(_ item: FocusRoundHistoryItem) -> some View {
        let tokens = appearanceTokens
        return VStack(alignment: .leading, spacing: AEHR.pt(6, width: screenWidth)) {
            HStack(alignment: .center, spacing: AEHR.pt(8, width: screenWidth)) {
                Text("第 \(item.roundNumber) 局")
                    .font(.system(size: AEHR.fz(16, width: screenWidth), weight: .black))
                    .foregroundStyle(tokens.primaryText)
                Text(item.dateLabel)
                    .font(.system(size: AEHR.fz(13, width: screenWidth), weight: .semibold))
                    .foregroundStyle(tokens.secondaryText)
                Spacer(minLength: 0)
                roundHistoryStatusTrailing(item)
            }
            Text(item.taskTitle)
                .font(.system(size: AEHR.fz(18, width: screenWidth), weight: .semibold))
                .foregroundStyle(tokens.primaryText)
                .fixedSize(horizontal: false, vertical: true)
            if item.plannedMinutes > 0 {
                Text("\(item.plannedMinutes) 分钟专注")
                    .font(.system(size: AEHR.fz(13, width: screenWidth), weight: .medium))
                    .foregroundStyle(tokens.secondaryText)
            }
            if item.isAbyssContract {
                Text("深渊契约")
                    .font(.system(size: AEHR.fz(11, width: screenWidth), weight: .bold))
                    .foregroundStyle(Color(red: 0.55, green: 0.40, blue: 0.92))
            }
        }
        .padding(AEHR.pt(12, width: screenWidth))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: AEHR.pt(12, width: screenWidth), style: .continuous)
                .fill(tokens.cardFill)
        )
    }

    @ViewBuilder
    private func roundHistoryStatusTrailing(_ item: FocusRoundHistoryItem) -> some View {
        let badgeSize = AEHR.pt(28, width: screenWidth)
        if item.statusLabel == "完成" {
            assetImage(AEHR.roundStatusCompleted, width: badgeSize, height: badgeSize)
        } else if item.statusLabel == "未完成" {
            assetImage(AEHR.roundStatusUnfinished, width: badgeSize, height: badgeSize)
        } else {
            Text(item.statusLabel)
                .font(.system(size: AEHR.fz(12, width: screenWidth), weight: .bold))
                .foregroundStyle(appearanceTokens.unfinishedStatus)
        }
    }

    private var consecutiveRecordSheet: some View {
        let tokens = appearanceTokens
        return VStack(alignment: .leading, spacing: AEHR.pt(16, width: screenWidth)) {
            HStack(alignment: .center, spacing: AEHR.pt(10, width: screenWidth)) {
                assetImage(
                    AEHR.consecutiveRecordBadge,
                    width: AEHR.pt(44, width: screenWidth),
                    height: AEHR.pt(44, width: screenWidth)
                )
                VStack(alignment: .leading, spacing: AEHR.pt(4, width: screenWidth)) {
                    Text("最高连续行动")
                        .font(.system(size: AEHR.fz(26, width: screenWidth), weight: .black))
                        .foregroundStyle(tokens.primaryText)
                    Text("历史最佳连续完成记录")
                        .font(.system(size: AEHR.fz(18, width: screenWidth), weight: .semibold))
                        .foregroundStyle(tokens.secondaryText)
                }
                Spacer(minLength: 0)
            }

            VStack(alignment: .leading, spacing: AEHR.pt(8, width: screenWidth)) {
                Text("\(liveHighestConsecutiveRounds) 局")
                    .font(.system(size: AEHR.fz(42, width: screenWidth), weight: .black))
                    .foregroundStyle(tokens.primaryText)
                Text("当前连续：\(liveConsecutiveRounds) 局")
                    .font(.system(size: AEHR.fz(16, width: screenWidth), weight: .semibold))
                    .foregroundStyle(tokens.secondaryText)
            }
            .padding(AEHR.pt(16, width: screenWidth))
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: AEHR.pt(12, width: screenWidth), style: .continuous)
                    .fill(tokens.cardFill)
            )

            if liveConsecutiveStreakRanks.isEmpty {
                Text("还没有连续完成记录")
                    .font(.system(size: AEHR.fz(16, width: screenWidth), weight: .semibold))
                    .foregroundStyle(tokens.secondaryText)
                    .frame(maxWidth: .infinity, minHeight: AEHR.pt(80, width: screenWidth), alignment: .center)
            } else {
                ScrollView {
                    VStack(spacing: AEHR.pt(10, width: screenWidth)) {
                        ForEach(liveConsecutiveStreakRanks) { item in
                            consecutiveStreakRankRow(item)
                        }
                    }
                }
            }

            Spacer(minLength: 0)

            growthDetailDismissButton {
                showConsecutiveRecordSheet = false
            }
        }
        .padding(AEHR.pt(20, width: screenWidth))
        .foregroundStyle(tokens.primaryText)
        .background(tokens.sheetBackground.ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(tokens.sheetBackground)
    }

    private func consecutiveStreakRankRow(_ item: FocusConsecutiveStreakRank) -> some View {
        HStack(alignment: .center, spacing: AEHR.pt(12, width: screenWidth)) {
            Text(item.rankTitle)
                .font(.system(size: AEHR.fz(18, width: screenWidth), weight: .black))
                .foregroundStyle(appearanceTokens.primaryText)
            Spacer(minLength: 0)
            Text("\(item.streakCount) 局")
                .font(.system(size: AEHR.fz(28, width: screenWidth), weight: .black))
                .foregroundStyle(appearanceTokens.primaryText)
        }
        .padding(AEHR.pt(12, width: screenWidth))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: AEHR.pt(12, width: screenWidth), style: .continuous)
                .fill(appearanceTokens.cardFill)
        )
    }

    private var growthValueSheet: some View {
        let tokens = appearanceTokens
        let durationLabel = GrowthValueRules.formattedEffectiveActionDuration(minutes: liveEffectiveActionMinutes)
        let heroFontSize = AEHR.fz(34, width: screenWidth)
        return VStack(spacing: AEHR.pt(12, width: screenWidth)) {
            VStack(alignment: .center, spacing: AEHR.pt(10, width: screenWidth)) {
                Text("成长值 \(liveGrowthValue)")
                    .font(.system(size: heroFontSize, weight: .black))
                    .foregroundStyle(tokens.primaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Text("代表你已完成：")
                    .font(.system(size: AEHR.fz(16, width: screenWidth), weight: .semibold))
                    .foregroundStyle(tokens.secondaryText)
                    .multilineTextAlignment(.center)

                HStack(alignment: .center, spacing: AEHR.pt(8, width: screenWidth)) {
                    Text("\(durationLabel)有效行动")
                        .font(.system(size: heroFontSize, weight: .black))
                        .foregroundStyle(tokens.primaryText)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)

                    assetImage(
                        AEHR.growthValueBadge,
                        width: AEHR.pt(40, width: screenWidth),
                        height: AEHR.pt(40, width: screenWidth)
                    )
                }
            }
            .padding(AEHR.pt(16, width: screenWidth))
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: AEHR.pt(16, width: screenWidth), style: .continuous)
                    .fill(tokens.cardFill)
            )

            Text("每成功完成 15 分钟专注 +1 成长值")
                .font(.system(size: AEHR.fz(13, width: screenWidth), weight: .medium))
                .foregroundStyle(tokens.secondaryText)
                .multilineTextAlignment(.center)

            growthDetailDismissButton {
                showGrowthValueSheet = false
            }
            .padding(.top, AEHR.pt(4, width: screenWidth))
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, AEHR.pt(20, width: screenWidth))
        .padding(.top, AEHR.pt(8, width: screenWidth))
        .padding(.bottom, AEHR.pt(16, width: screenWidth))
        .background(tokens.sheetBackground.ignoresSafeArea())
        .presentationDetents([.height(AEHR.pt(280, width: screenWidth))])
        .presentationDragIndicator(.visible)
        .presentationBackground(tokens.sheetBackground)
    }

    private func growthDetailDismissButton(action: @escaping () -> Void) -> some View {
        Button("知道了", action: action)
            .font(.system(size: AEHR.fz(18, width: screenWidth), weight: .bold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, AEHR.pt(12, width: screenWidth))
            .background(Capsule().fill(appearanceTokens.ctaFill))
            .foregroundStyle(.white)
    }

    private var winRateDetailSheet: some View {
        let windowLabel = "近 \(max(1, model.winRateWindowDays)) 天"
        let tokens = appearanceTokens
        return VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: AEHR.pt(16, width: screenWidth)) {
                    HStack(alignment: .center, spacing: AEHR.pt(8, width: screenWidth)) {
                        Text("胜率详情")
                            .font(.system(size: AEHR.fz(26, width: screenWidth), weight: .black))
                            .foregroundStyle(tokens.primaryText)
                        Button {
                            showWinRateHelpAlert = true
                        } label: {
                            Text("❓")
                                .font(.system(size: AEHR.fz(20, width: screenWidth)))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("胜率说明")
                        Spacer(minLength: 0)
                    }

                    Text(windowLabel)
                        .font(.system(size: AEHR.fz(20, width: screenWidth), weight: .semibold))
                        .foregroundStyle(tokens.secondaryText)

                    winRateDetailRow(
                        badge: AEHR.winRateActionBadge,
                        title: "行动胜率",
                        percent: liveWinRateSnapshot.actionWinRatePercent,
                        totalCount: liveWinRateSnapshot.actionTotal
                    )
                    winRateDetailRow(
                        badge: AEHR.winRateFocusBadge,
                        title: "专注胜率",
                        percent: liveWinRateSnapshot.focusWinRatePercent,
                        totalCount: liveWinRateSnapshot.focusTotal
                    )
                    winRateDetailRow(
                        badge: AEHR.winRateContractBadge,
                        title: "契约胜率",
                        percent: liveWinRateSnapshot.contractWinRatePercent,
                        totalCount: liveWinRateSnapshot.contractTotal
                    )

                    Text("总共")
                        .font(.system(size: AEHR.fz(20, width: screenWidth), weight: .semibold))
                        .foregroundStyle(tokens.secondaryText)
                        .padding(.top, AEHR.pt(4, width: screenWidth))

                    winRateDetailRow(
                        badge: AEHR.winRateTotalActionBadge,
                        title: "总行动胜率",
                        percent: liveAllTimeWinRateSnapshot.actionWinRatePercent,
                        totalCount: liveAllTimeWinRateSnapshot.actionTotal
                    )
                    winRateDetailRow(
                        badge: AEHR.winRateTotalFocusBadge,
                        title: "总专注胜率",
                        percent: liveAllTimeWinRateSnapshot.focusWinRatePercent,
                        totalCount: liveAllTimeWinRateSnapshot.focusTotal
                    )
                    winRateDetailRow(
                        badge: AEHR.winRateTotalContractBadge,
                        title: "总契约胜率",
                        percent: liveAllTimeWinRateSnapshot.contractWinRatePercent,
                        totalCount: liveAllTimeWinRateSnapshot.contractTotal
                    )
                }
                .padding(.horizontal, AEHR.pt(20, width: screenWidth))
                // 避开 sheet 顶部拖拽条，避免「胜率详情」被裁切。
                .padding(.top, AEHR.pt(28, width: screenWidth))
                .padding(.bottom, AEHR.pt(12, width: screenWidth))
            }

            Button("知道了") {
                showWinRateDetailSheet = false
            }
            .font(.system(size: AEHR.fz(18, width: screenWidth), weight: .bold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, AEHR.pt(12, width: screenWidth))
            .background(Capsule().fill(tokens.ctaFill))
            .foregroundStyle(.white)
            .padding(.horizontal, AEHR.pt(20, width: screenWidth))
            .padding(.bottom, AEHR.pt(20, width: screenWidth))
        }
        .foregroundStyle(tokens.primaryText)
        .background(tokens.sheetBackground.ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(tokens.sheetBackground)
        .alert("胜率说明", isPresented: $showWinRateHelpAlert) {
            Button("知道了", role: .cancel) {}
        } message: {
            Text(
                """
                行动胜率 = 已完成的承诺行动数 ÷ 已承诺的行动总数 × 100%
                专注胜率 = 成功完成的专注局 ÷ 发起的专注局
                契约胜率 = 成功深渊契约数 ÷ 发起深渊契约总数
                """
            )
        }
    }

    private func winRateDetailRow(badge: String, title: String, percent: Int, totalCount: Int) -> some View {
        HStack(alignment: .center, spacing: AEHR.pt(12, width: screenWidth)) {
            assetImage(badge, width: AEHR.pt(36, width: screenWidth), height: AEHR.pt(36, width: screenWidth))
            Text(title)
                .font(.system(size: AEHR.fz(20, width: screenWidth), weight: .black))
                .foregroundStyle(appearanceTokens.primaryText)
            Spacer(minLength: 0)
            Text(ActionWinRateRules.formattedWinRateDisplay(percent: percent, totalCount: totalCount))
                .font(.system(size: AEHR.fz(32, width: screenWidth), weight: .black))
                .foregroundStyle(appearanceTokens.primaryText)
        }
        .padding(AEHR.pt(12, width: screenWidth))
        .background(
            RoundedRectangle(cornerRadius: AEHR.pt(12, width: screenWidth), style: .continuous)
                .fill(appearanceTokens.cardFill)
        )
    }

    private var worldBanner: some View {
        Button(action: onOpenWorld) {
            HStack(spacing: AEHR.pt(12, width: screenWidth)) {
                assetImage(AEHR.worldIsland, width: AEHR.pt(92, width: screenWidth), height: AEHR.pt(68, width: screenWidth))
                    .clipShape(RoundedRectangle(cornerRadius: AEHR.pt(9, width: screenWidth), style: .continuous))

                VStack(alignment: .leading, spacing: AEHR.pt(4, width: screenWidth)) {
                    Text("查看我的世界")
                        .font(.system(size: AEHR.fz(24, width: screenWidth), weight: .black))
                        .foregroundStyle(.white)
                    Text("你的岛屿 · 你的历程 · 你的一切")
                        .font(.system(size: AEHR.fz(14, width: screenWidth), weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.88))
                }
                Spacer(minLength: 0)
                Text("›")
                    .font(.system(size: AEHR.fz(34, width: screenWidth), weight: .black))
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, AEHR.pt(16, width: screenWidth))
            .padding(.vertical, AEHR.pt(10, width: screenWidth))
            .frame(height: AEHR.sp(98, width: screenWidth))
            .background(
                RoundedRectangle(cornerRadius: AEHR.pt(18, width: screenWidth), style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.04, green: 0.56, blue: 0.80), Color(red: 0, green: 0.42, blue: 0.64)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: AEHR.pt(18, width: screenWidth), style: .continuous)
                            .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.34), radius: AEHR.pt(12, width: screenWidth), y: AEHR.pt(4, width: screenWidth))
            )
        }
        .buttonStyle(AEHRPressStyle())
        .frame(width: screenWidth - AEHR.sp(24, width: screenWidth))
    }

    // MARK: - Helpers

    private func toolButton(asset: String, label: String, showsDot: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: AEHR.pt(6, width: screenWidth)) {
                ZStack(alignment: .topTrailing) {
                    assetImage(asset, width: AEHR.pt(40, width: screenWidth), height: AEHR.pt(36, width: screenWidth))
                    if showsDot {
                        Circle()
                            .fill(Color(red: 1, green: 0.23, blue: 0.18))
                            .frame(width: AEHR.pt(10, width: screenWidth), height: AEHR.pt(10, width: screenWidth))
                            .offset(x: AEHR.pt(5, width: screenWidth), y: AEHR.pt(-5, width: screenWidth))
                    }
                }
                Text(label)
                    .font(.system(size: AEHR.pt(15, width: screenWidth), weight: .black))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .frame(height: AEHR.sp(70, width: screenWidth))
            .background(
                RoundedRectangle(cornerRadius: AEHR.pt(15, width: screenWidth), style: .continuous)
                    .fill(Color(red: 0.07, green: 0.24, blue: 0.36).opacity(0.82))
                    .overlay(
                        RoundedRectangle(cornerRadius: AEHR.pt(15, width: screenWidth), style: .continuous)
                            .strokeBorder(Color.white.opacity(0.13), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(AEHRPressStyle())
    }

    private func growthStat(asset: String, w: CGFloat, h: CGFloat, label: String, value: String) -> some View {
        let compactIconScale: CGFloat = 0.82

        return HStack(spacing: AEHR.pt(3, width: screenWidth)) {
            assetImage(
                asset,
                width: AEHR.pt(w * compactIconScale, width: screenWidth),
                height: AEHR.pt(h * compactIconScale, width: screenWidth)
            )
            VStack(alignment: .leading, spacing: 0) {
                Text(label)
                    .font(.system(size: AEHR.pt(11, width: screenWidth), weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.85))
                    .lineLimit(1)
                    .minimumScaleFactor(0.62)
                    .allowsTightening(true)
                Text(value)
                    .font(.system(size: AEHR.pt(22, width: screenWidth), weight: .black))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                    .allowsTightening(true)
            }
            .layoutPriority(1)
        }
        .frame(maxWidth: .infinity)
    }

    private var statDivider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.12))
            .frame(width: 1, height: AEHR.pt(56, width: screenWidth))
    }

    private func compassGlyph(iconSize: CGFloat = 18) -> some View {
        ZStack {
            Circle()
                .stroke(AEHR.startBtnText, lineWidth: AEHR.pt(1.5, width: screenWidth))
                .padding(AEHR.pt(8, width: screenWidth))
            Image(systemName: "location.north.fill")
                .font(.system(size: AEHR.pt(iconSize, width: screenWidth), weight: .bold))
                .foregroundStyle(AEHR.startBtnText)
        }
    }

    private func glassCard<Content: View>(cornerRadius: CGFloat? = nil, @ViewBuilder content: () -> Content) -> some View {
        let r = cornerRadius ?? AEHR.pt(15, width: screenWidth)
        return content()
            .background(
                RoundedRectangle(cornerRadius: r, style: .continuous)
                    .fill(AEHR.glassFill)
                    .overlay(
                        RoundedRectangle(cornerRadius: r, style: .continuous)
                            .strokeBorder(AEHR.glassBorder, lineWidth: 1)
                    )
                    .shadow(color: Color(red: 0, green: 0.04, blue: 0.14).opacity(0.28), radius: AEHR.pt(12, width: screenWidth), y: AEHR.pt(4, width: screenWidth))
            )
    }

    @ViewBuilder
    private func assetImage(_ name: String, width: CGFloat, height: CGFloat) -> some View {
        if UIImage(named: name) != nil {
            Image(name)
                .renderingMode(.original)
                .resizable()
                .interpolation(.high)
                .antialiased(true)
                .scaledToFit()
                .frame(width: width, height: height)
        } else {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.white.opacity(0.12))
                .frame(width: width, height: height)
        }
    }

    private func normalizedRouteStepIndex(for rounds: Int) -> Int {
        loopingRouteStepIndex(for: rounds)
    }

    private func loopingRouteStepIndex(for rounds: Int) -> Int {
        guard !activeRouteNodeSpots.isEmpty else { return 0 }
        guard rounds > 0 else { return 0 }
        return ((rounds - 1) % activeRouteNodeSpots.count) + 1
    }

    private func loopingCrystalIndex(for index: Int) -> Int {
        guard !activeRouteNodeSpots.isEmpty else { return 0 }
        let count = activeRouteNodeSpots.count
        let raw = index % count
        return raw >= 0 ? raw : raw + count
    }

    private func collectedCrystalIndex(for rounds: Int) -> Int {
        guard !activeRouteNodeSpots.isEmpty else { return 0 }
        guard rounds > 0 else { return 0 }
        return loopingRouteStepIndex(for: rounds) - 1
    }

    private func collectedCrystalIndices(for rounds: Int) -> Set<Int> {
        guard !activeRouteNodeSpots.isEmpty else { return [] }
        guard rounds > 0 else { return [] }

        let completedInLoop = rounds % activeRouteNodeSpots.count
        if completedInLoop == 0 {
            return Set(0..<activeRouteNodeSpots.count)
        }
        return Set(0..<completedInLoop)
    }

    private func syncHiddenCrystalsWithRouteProgress(rounds: Int) {
        hiddenCrystalIndices = collectedCrystalIndices(for: rounds)
    }

    private func crystalPosition(index: Int, viewHeight: CGFloat) -> CGPoint {
        guard !activeRouteNodeSpots.isEmpty else {
            return CGPoint(x: screenWidth * 0.5, y: viewHeight * 0.62)
        }
        let safeIndex = loopingCrystalIndex(for: index)
        let spot = activeRouteNodeSpots[safeIndex]
        return CGPoint(x: screenWidth * spot.x, y: viewHeight * spot.y)
    }

    private func characterPosition(viewHeight: CGFloat) -> CGPoint {
        let footLift = AEHR.pt(4, width: screenWidth)
        let footPoint = routeCharacterFootPoint(progressIndex: routeStepIndex, viewHeight: viewHeight)
        return CGPoint(x: footPoint.x, y: footPoint.y - routeCharacterSize.height / 2 + footLift)
    }

    private func routeCharacterFootPoint(progressIndex: Int, viewHeight: CGFloat) -> CGPoint {
        guard progressIndex > 0 else {
            return CGPoint(x: screenWidth * 0.425, y: viewHeight * 0.716)
        }
        let routePoint = crystalPosition(index: progressIndex - 1, viewHeight: viewHeight)
        return CGPoint(
            x: routePoint.x,
            y: routePoint.y + AEHR.pt(42, width: screenWidth)
        )
    }

    private var routeCharacterSize: CGSize {
        CGSize(
            width: AEHR.pt(46 * AEHR.routeCharacterWidthScale, width: screenWidth),
            height: AEHR.pt(56 * AEHR.routeCharacterHeightScale, width: screenWidth)
        )
    }

    private var highlightedCrystalIndex: Int? {
        guard !activeRouteNodeSpots.isEmpty else { return nil }
        let nextCrystalIndex = loopingRouteStepIndex(for: routeStepIndex + 1) - 1
        if !hiddenCrystalIndices.contains(nextCrystalIndex) {
            return nextCrystalIndex
        }

        let count = activeRouteNodeSpots.count
        for offset in 1..<count {
            let candidate = (nextCrystalIndex + offset) % count
            if !hiddenCrystalIndices.contains(candidate) {
                return candidate
            }
        }
        return nil
    }

    private func handleRouteRoundChange(oldValue: Int, newValue: Int) {
        let nextIndex = normalizedRouteStepIndex(for: newValue)
        guard newValue > oldValue else {
            syncHiddenCrystalsWithRouteProgress(rounds: newValue)
            routeStepIndex = nextIndex
            return
        }
        let collectedIndex = collectedCrystalIndex(for: newValue)

        playRouteAdvanceSound()
        // 小人一到晶石就收起路径上的晶石，避免与飞行克隆叠影。
        hiddenCrystalIndices.insert(collectedIndex)
        flyingCrystalIndex = collectedIndex
        flyingCrystalAtTarget = false

        withAnimation(.spring(response: 0.62, dampingFraction: 0.82)) {
            routeStepIndex = nextIndex
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            playCrystalCollectSound()
            triggerRouteRewardConfetti()
            withAnimation(.easeInOut(duration: 0.68)) {
                flyingCrystalAtTarget = true
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.86) {
            flyingCrystalIndex = nil
            flyingCrystalAtTarget = false
            syncHiddenCrystalsWithRouteProgress(rounds: newValue)
        }
    }

    private func handleExplicitRouteAdvanceIfNeeded() {
        guard routeAdvanceToken > lastHandledRouteAdvanceToken else { return }
        lastHandledRouteAdvanceToken = routeAdvanceToken
        let startRounds = routeAdvanceStartRounds ?? max(0, routeProgressStep - 1)
        let endRounds = max(startRounds + 1, routeProgressStep)
        print("[ActionExpeditionHomeReplica] handling route advance token=\(routeAdvanceToken) startRounds=\(startRounds) endRounds=\(endRounds)")
        routeStepIndex = normalizedRouteStepIndex(for: startRounds)
        handleRouteRoundChange(oldValue: startRounds, newValue: endRounds)
        notifyRouteAdvanceAnimationHandled()
    }

    private func handleRouteAdvanceNotification(_ note: Notification) {
        guard let userInfo = note.userInfo,
              let token = userInfo["token"] as? Int,
              let startRounds = userInfo["startRounds"] as? Int,
              let endRounds = userInfo["endRounds"] as? Int
        else { return }
        guard token > lastHandledRouteAdvanceToken else { return }
        lastHandledRouteAdvanceToken = token
        print("[ActionExpeditionHomeReplica] handling notified route advance token=\(token) startRounds=\(startRounds) endRounds=\(endRounds)")
        routeStepIndex = normalizedRouteStepIndex(for: startRounds)
        handleRouteRoundChange(oldValue: startRounds, newValue: max(startRounds + 1, endRounds))
        notifyRouteAdvanceAnimationHandled()
    }

    private func playRouteAdvanceSound() {
        AudioServicesPlaySystemSound(1104)
    }

    private func playCrystalCollectSound() {
        AudioServicesPlaySystemSound(1057)
    }

    private func triggerRouteRewardConfetti() {
        ActionCrystalRewardSFX.playConfettiCelebration()
        showRouteRewardConfetti = false
        DispatchQueue.main.async {
            withAnimation(.easeOut(duration: 0.12)) {
                showRouteRewardConfetti = true
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.45) {
            withAnimation(.easeOut(duration: 0.42)) {
                showRouteRewardConfetti = false
            }
        }
    }

    /// 当前山径步点中心（归一化坐标，原点在左上），按起点到山顶排序。
    private var pathCrystalSpots: [(x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat)] {
        [
            (0.538, 0.604, 44, 60),
            (0.642, 0.560, 44, 60),
            (0.517, 0.532, 43, 58),
            (0.419, 0.506, 43, 58),
            (0.325, 0.443, 43, 58),
            (0.463, 0.424, 43, 58),
            (0.548, 0.372, 43, 58),
            (0.421, 0.322, 42, 56),
            (0.578, 0.283, 42, 56),
        ]
    }

    private var activeRouteNodeSpots: [(x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat)] {
        let count = activeRouteNodeCount
        return Array(pathCrystalSpots.prefix(count))
    }
}

private struct RouteRewardConfettiOverlay: View {
    let screenWidth: CGFloat
    let screenHeight: CGFloat

    @State private var falling = false

    private let colors: [Color] = [
        Color(red: 1.00, green: 0.78, blue: 0.20),
        Color(red: 0.18, green: 0.72, blue: 1.00),
        Color(red: 0.30, green: 0.94, blue: 0.58),
        Color(red: 1.00, green: 0.34, blue: 0.52),
        Color.white.opacity(0.95),
    ]

    var body: some View {
        ZStack {
            ForEach(0..<52, id: \.self) { index in
                RoundedRectangle(cornerRadius: 1.6, style: .continuous)
                    .fill(colors[index % colors.count])
                    .frame(
                        width: pieceWidth(for: index),
                        height: pieceHeight(for: index)
                    )
                    .rotationEffect(.degrees(falling ? Double((index * 37) % 360) : Double((index * 13) % 180)))
                    .position(
                        x: screenWidth * xPosition(for: index),
                        y: falling ? screenHeight * endYPosition(for: index) : screenHeight * startYPosition(for: index)
                    )
                    .opacity(falling ? 0 : 1)
                    .animation(
                        .easeOut(duration: 2.8 + Double(index % 7) * 0.12)
                            .delay(Double(index % 9) * 0.055),
                        value: falling
                    )
            }
        }
        .frame(width: screenWidth, height: screenHeight)
        .allowsHitTesting(false)
        .onAppear {
            falling = false
            DispatchQueue.main.async {
                falling = true
            }
        }
    }

    private func pieceWidth(for index: Int) -> CGFloat {
        CGFloat(5 + (index % 4) * 2)
    }

    private func pieceHeight(for index: Int) -> CGFloat {
        CGFloat(10 + (index % 5) * 2)
    }

    private func xPosition(for index: Int) -> CGFloat {
        0.08 + CGFloat((index * 23) % 85) / 100
    }

    private func startYPosition(for index: Int) -> CGFloat {
        -0.08 - CGFloat(index % 8) / 100
    }

    private func endYPosition(for index: Int) -> CGFloat {
        0.28 + CGFloat((index * 17) % 58) / 100
    }
}

#if DEBUG
struct ActionExpeditionHomeReplica_Previews: PreviewProvider {
    static var previews: some View {
        ActionExpeditionHomeReplica(
            screenWidth: 393,
            screenHeight: 852,
            safeAreaTop: 47,
            tabBarClearance: 28,
            model: .init(),
            routeAdvanceToken: 0,
            routeAdvanceStartRounds: nil,
            routeProgressStep: 0,
            failedRouteNodeIndices: [],
            onRouteAdvanceAnimationHandled: {},
             onFirstStepDialogOverlayActiveChanged: { _ in },
             onSelectFirstStepTask: { _ in },
             onSelectFirstStepDuration: { _, _ in },
             onStartFocus: { _, _ in },
             onOpenRankDetail: {},
             onLevelUpForDebug: {},
             onPromoteMajorRankForDebug: {},
             onOpenActionCard: {},
            onOpenAbyssMode: {},
            onOpenDailyReview: {},
            onEditMainGoal: {},
            onOpenGrowth: {},
            onOpenWorld: {}
        )
        .background(Color.black)
    }
}
#endif
