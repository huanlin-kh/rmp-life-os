//
//  BlueprintPageLayout.swift
//  mylifeos
//
//  蓝图 tab：全屏底图 `img_bg_main`，各占位见 BlueprintPic；底栏由 GamePageContainer。
//

import SwiftUI
import UIKit
import AudioToolbox
import AVFoundation

extension TaskItemSource: CaseIterable, Identifiable {
    var id: String { rawValue }
    static var allCases: [TaskItemSource] {
        [
            .expedition, .taskBreakdown, .reframe, .cognitionBreakdown,
            .expeditionP2, .taskBreakdownP2, .reframeP2, .cognitionBreakdownP2
        ]
    }
}

// MARK: - 设计稿素材 ID（与 Assets 中 imageset 名称一致）

private enum BlueprintPic {
    /// 与 `MainTab.blueprint.fullScreenBackgroundAssetName`（img_bg_main）一致，供 Preview 使用
    static let previewBackground = "img_bg_main"

    /// 「蓝图」两字左侧图形
    static let titleLeading = "d496a993"
    /// 「远征地图尚未解锁」上方图形
    static let expeditionMapTopArt = "23a"
    /// 「远征地图尚未解锁」卡片右侧插画（与正文横排、底对齐）
    static let expeditionCardTrailing = "938b7b74"
    /// 「解锁后你可以：」一行右侧大卡图
    static let ribbonRowRightArt = "ef07606e"
    /// 远征地图解锁后展示主素材
    static let expeditionUnlockedArt = "dc6e"
    /// 累计专注满 10 小时后：蓝图主页主素材（Assets imageset 名）
    static let expeditionUnlockedHero = "888"
    /// 点击地图某块领地后进入的全屏底图
    static let expeditionTerritoryDetailHero = "5379"
    /// 「今日成果」内右侧插画（原抠图宝箱位）
    static let todayResultsArt = "6bd87586"

    /// 列表四行图标（攻占关卡为宝箱示意 `4ea0`，与远征卡右侧 `938b7b74` 区分）
    static let rowCreateTerritory = "0c4e25b8"
    static let rowPlanRoutes = "4b383"
    static let rowStrategy = "1f054abe"
    static let rowCaptureTreasure = "4ea0"
}

// MARK: Design tokens

private enum BP {
    static func scale(_ w: CGFloat) -> CGFloat { GamePageTypography.scale(for: w) }

    static let brandForest = Color(red: 45 / 255, green: 125 / 255, blue: 70 / 255) // #2D7D46
    static let progressFill = Color(red: 86 / 255, green: 175 / 255, blue: 1.0)
    static let primaryText = Color(red: 45 / 255, green: 75 / 255, blue: 68 / 255)
    static let linkBlue = Color(red: 74 / 255, green: 144 / 255, blue: 226 / 255)
    static let growthGreen = Color(red: 46 / 255, green: 125 / 255, blue: 50 / 255)
    static let captionGray = Color(red: 0.45, green: 0.48, blue: 0.50)
    static let ribbonGreen = Color(red: 45 / 255, green: 125 / 255, blue: 93 / 255)
    static let cardRadius: CGFloat = 23
    static let innerRadius: CGFloat = 14
    static let innerCream = Color(red: 1.0, green: 0.984, blue: 0.902)
}

private func bpImage(_ name: String, height: CGFloat) -> some View {
    Image(name)
        .renderingMode(.original)
        .resizable()
        .scaledToFit()
        .frame(height: height)
}

// MARK: Public

struct BlueprintPageOverlayContent: View {
    @Environment(\.applicationIntent) private var applicationIntent
    @Binding var selectedTab: MainTab
    var starterGuidePositionEntryID: UUID? = nil
    var onStarterGuidePositionEntryConsumed: () -> Void = {}
    var onPlanningFlowVisibilityChanged: (Bool) -> Void = { _ in }
    private var totalFocusMinutes: Int { applicationIntent.blueprintViewState.totalFocusMinutes }

    var body: some View {
        /// 基础人生蓝图默认开放；10 小时门槛仅用于「终极高级规划能力」等呈现（见 `BlueprintAdvancedUnlock`），不再整页上锁。
        BlueprintExpeditionLivePage(
            selectedTab: $selectedTab,
            totalFocusMinutes: totalFocusMinutes,
            starterGuidePositionEntryID: starterGuidePositionEntryID,
            onStarterGuidePositionEntryConsumed: onStarterGuidePositionEntryConsumed,
            onPlanningFlowVisibilityChanged: onPlanningFlowVisibilityChanged
        )
            .transition(.opacity.combined(with: .scale(scale: 1.01)))
    }

    private func blueprintStack(width: CGFloat) -> some View {
        let s = BP.scale(width)
        let hPad = 16 * s
        let cardSpacing = 14 * s
        return VStack(spacing: 0) {
            BlueprintTopChrome(scale: s)
                .padding(.horizontal, hPad)
                .padding(.top, 28 * s)

            Spacer().frame(height: 14 * s)

            BlueprintScreenHeader(scale: s)
                .padding(.horizontal, hPad)

            Spacer().frame(height: 18 * s)

            BlueprintUnlockMapCard(scale: s)
                .padding(.horizontal, hPad)

            Spacer().frame(height: cardSpacing)

            BlueprintFeaturePreviewCard(scale: s, selectedTab: $selectedTab)
                .padding(.horizontal, hPad)

            Spacer().frame(height: cardSpacing)

            BlueprintTodayCard(scale: s)
                .padding(.horizontal, hPad)

            Spacer().frame(height: 4 * s)
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 8)
    }
}

/// 远征地图上四块领地槽位（相对整屏归一化坐标；真机对齐稿件时可微调）
private enum BlueprintExpeditionMapZones {
    static let slots: [BlueprintMapSlot] = [
        BlueprintMapSlot(
            slotIndex: 0,
            rect: CGRect(x: 0.50, y: 0.14, width: 0.48, height: 0.24),
            nameRect: CGRect(x: 0.58, y: 0.245, width: 0.20, height: 0.05),
            accessibilityLabel: "右上领地"
        ),
        BlueprintMapSlot(
            slotIndex: 1,
            rect: CGRect(x: 0.02, y: 0.34, width: 0.46, height: 0.24),
            nameRect: CGRect(x: 0.13, y: 0.438, width: 0.20, height: 0.05),
            accessibilityLabel: "左中领地"
        ),
        BlueprintMapSlot(
            slotIndex: 2,
            rect: CGRect(x: 0.02, y: 0.54, width: 0.46, height: 0.24),
            nameRect: CGRect(x: 0.13, y: 0.637, width: 0.20, height: 0.05),
            accessibilityLabel: "左下领地"
        ),
        BlueprintMapSlot(
            slotIndex: 3,
            rect: CGRect(x: 0.50, y: 0.52, width: 0.48, height: 0.26),
            nameRect: CGRect(x: 0.58, y: 0.637, width: 0.20, height: 0.05),
            accessibilityLabel: "右下领地"
        )
    ]
}

/// 「我的远征」次页：五座人生领域岛（背景 `6e7`；右滑进入）
private struct LifeStrategyMapSlot: Identifiable {
    var id: Int { slotIndex }
    let slotIndex: Int
    let rect: CGRect
    let nameRect: CGRect
    let islandAsset: String
    let presetTitle: String
    let source: TaskItemSource
    let accessibilityLabel: String
}

private enum BlueprintLifeStrategyMapZones {
    static let backgroundAsset = "6e7"

    static let slots: [LifeStrategyMapSlot] = [
        LifeStrategyMapSlot(
            slotIndex: 0,
            rect: CGRect(x: 0.29, y: 0.08, width: 0.44, height: 0.22),
            nameRect: CGRect(x: 0.50, y: 0.278, width: 0.36, height: 0.048),
            islandAsset: "5d1",
            presetTitle: "财富自由",
            source: .expedition,
            accessibilityLabel: "财富自由"
        ),
        LifeStrategyMapSlot(
            slotIndex: 1,
            rect: CGRect(x: 0.02, y: 0.30, width: 0.40, height: 0.20),
            nameRect: CGRect(x: 0.24, y: 0.468, width: 0.34, height: 0.048),
            islandAsset: "327",
            presetTitle: "学习成长",
            source: .cognitionBreakdown,
            accessibilityLabel: "学习成长"
        ),
        LifeStrategyMapSlot(
            slotIndex: 2,
            rect: CGRect(x: 0.58, y: 0.30, width: 0.40, height: 0.20),
            nameRect: CGRect(x: 0.76, y: 0.468, width: 0.34, height: 0.048),
            islandAsset: "57af",
            presetTitle: "身体健康",
            source: .taskBreakdown,
            accessibilityLabel: "身体健康"
        ),
        LifeStrategyMapSlot(
            slotIndex: 3,
            rect: CGRect(x: 0.06, y: 0.50, width: 0.38, height: 0.19),
            nameRect: CGRect(x: 0.30, y: 0.658, width: 0.34, height: 0.048),
            islandAsset: "07e7",
            presetTitle: "关系经营",
            source: .reframe,
            accessibilityLabel: "关系经营"
        ),
        LifeStrategyMapSlot(
            slotIndex: 4,
            rect: CGRect(x: 0.56, y: 0.50, width: 0.38, height: 0.19),
            nameRect: CGRect(x: 0.70, y: 0.658, width: 0.34, height: 0.048),
            islandAsset: "fe4",
            presetTitle: "心灵提升",
            source: .expeditionP2,
            accessibilityLabel: "心灵提升"
        )
    ]
}

private struct BlueprintMapSlot: Identifiable {
    var id: Int { slotIndex }
    let slotIndex: Int
    let rect: CGRect
    let nameRect: CGRect
    let accessibilityLabel: String
}

/// 单击 / 双击 / 长按分离：双击进入详情，长按弹出编辑与删除（`single` 需 `require(toFail: double)`）。
private struct MapZoneTapGestureBridge: UIViewRepresentable {
    var onSingleTap: () -> Void
    var onDoubleTap: () -> Void
    var onLongPress: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> UIView {
        let v = UIView()
        v.backgroundColor = .clear
        v.isUserInteractionEnabled = true
        v.isMultipleTouchEnabled = false
        let doubleG = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.didDouble))
        doubleG.numberOfTapsRequired = 2
        let singleG = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.didSingle))
        singleG.numberOfTapsRequired = 1
        singleG.require(toFail: doubleG)
        let longG = UILongPressGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.didLongPress(_:)))
        longG.minimumPressDuration = 0.55
        v.addGestureRecognizer(doubleG)
        v.addGestureRecognizer(singleG)
        v.addGestureRecognizer(longG)
        return v
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.onSingle = onSingleTap
        context.coordinator.onDouble = onDoubleTap
        context.coordinator.onLongPress = onLongPress
    }

    final class Coordinator: NSObject {
        var onSingle: () -> Void = {}
        var onDouble: () -> Void = {}
        var onLongPress: () -> Void = {}

        @objc func didSingle() { onSingle() }
        @objc func didDouble() { onDouble() }
        @objc func didLongPress(_ gesture: UILongPressGestureRecognizer) {
            guard gesture.state == .began else { return }
            onLongPress()
        }
    }
}

/// 地图「领地｜状态」角标：单独成类型，避免嵌在 `ForEach` 里的长修饰链导致编译器类型检查超时。
private struct TerritoryMapSlotNameLabelView: View {
    let title: String
    let status: String
    let nameRect: CGRect
    let scale: CGFloat
    let isAnimating: Bool

    private var positive: Bool {
        status == "今日已推进" || status == "推进良好"
    }

    private var foregroundColor: Color {
        positive
            ? Color(red: 0.10, green: 0.48, blue: 0.34)
            : BP.primaryText.opacity(0.92)
    }

    private var shadowColor: Color {
        if isAnimating { return Color.yellow.opacity(0.45) }
        if positive { return Color(red: 0.2, green: 0.65, blue: 0.45).opacity(0.18) }
        return Color.black.opacity(0.06)
    }

    private var fillOpacity: CGFloat { positive ? 0.72 : 0.62 }

    var body: some View {
        let s = scale
        Text("\(title)｜\(status)")
            .gameFont(.chip, scale: s)
            .foregroundStyle(foregroundColor)
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .minimumScaleFactor(0.74)
            .padding(.horizontal, 9 * s)
            .padding(.vertical, 7 * s)
            .frame(width: nameRect.width + 28 * s, height: nameRect.height + 28 * s, alignment: .center)
            .background(
                RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                    .fill(Color.white.opacity(fillOpacity))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                    .stroke(Color.white.opacity(0.55), lineWidth: 0.5)
            )
            .clipped()
            .scaleEffect(isAnimating ? 1.2 : 1)
            .opacity(isAnimating ? 1 : 0.96)
            .shadow(color: shadowColor, radius: 12 * s, y: 2 * s)
            .animation(.easeInOut(duration: 0.35), value: positive)
            .animation(.spring(response: 0.32, dampingFraction: 0.58), value: isAnimating)
            .position(x: nameRect.midX, y: nameRect.midY)
            .allowsHitTesting(false)
    }
}

/// 新建领地规划流程：单 overlay 内切步，避免系统 modal 留下透明遮罩卡住触摸。
private enum TerritoryPlanningFlowStep: String, Identifiable {
    case chooseTerritory
    case planningChat
    case resultClarificationDeep
    case setSpecificGoal
    case growthPath
    case quickDirection
    case locatePosition
    case obstacle
    case timeResources
    case blueprintGenerating
    case blueprintGenerated
    case planningStatus

    var id: String { rawValue }
}

private struct BlueprintExpeditionLivePage: View {
    @Environment(\.applicationIntent) private var applicationIntent
    @Binding var selectedTab: MainTab
    let totalFocusMinutes: Int
    let starterGuidePositionEntryID: UUID?
    let onStarterGuidePositionEntryConsumed: () -> Void
    let onPlanningFlowVisibilityChanged: (Bool) -> Void
    private var tasksStore: String { applicationIntent.blueprintViewState.tasksStore }
    private var createdSourcesStore: String { applicationIntent.blueprintViewState.createdSourcesStore }
    private var didBootstrapZeroTerritory: Bool { applicationIntent.blueprintViewState.didBootstrapZeroTerritory }
    /// 2026-05: 解锁蓝图后统一恢复到「空领地背景态」，避免旧版本残留导致一进来就有领地。
    private var didApplyUnlockEmptyMigration: Bool { applicationIntent.blueprintViewState.didApplyUnlockEmptyMigration }
    private var monthlyRenameCount: Int { applicationIntent.blueprintViewState.monthlyRenameCount }
    private var monthlyRenameMonthTag: String { applicationIntent.blueprintViewState.monthlyRenameMonthTag }
    private var isProMember: Bool { applicationIntent.isProMember }
    @State private var allTasks: [TaskItem] = []
    @State private var selectedTerritory: TaskItemSource?
    @State private var planningFlowStep: TerritoryPlanningFlowStep?
    @State private var isPlanningFlowCoverShown = false
    @State private var pendingPlanningTerritoryName = ""
    @State private var planningChatMessages: [ExpeditionChatMessage] = []
    @State private var planningAIEndpointSuggestions: [String] = []
    @State private var planningDraft = TerritoryPlanningDraft()
    @State private var endpointProofsLoadKey = ""
    @State private var isLoadingEndpointProofs = false
    @State private var isRunningPositionEngine = false
    @State private var isLoadingObstacleAI = false
    @State private var isLoadingActionResourcesAI = false
    @State private var showObstacleAIHelpSheet = false
    @State private var obstacleAIHelpText = ""
    @State private var obstacleAILoadKey = ""
    @State private var actionResourcesAILoadKey = ""
    @State private var specificGoalSuggestionsLoadKey = ""
    @State private var applicationAIErrorText = ""
    @State private var showProResultClarificationDeepSheet = false
    @State private var showProTerritoryUnlockSheet = false
    @State private var pendingBlueprintGeneration: Task<BlueprintPlanGenerationResult, Error>?
    @State private var showPositionAnalysisChat = false
    @State private var positionAnalysisMessages: [ExpeditionChatMessage] = []
    @State private var generatedPlanningBlueprintPreview: TerritoryPlanningBlueprintPreview?
    @State private var generatedPlanningRawJSON: String?
    @State private var showTodayFirstGamePaywall = false
    @State private var pendingCreateSource: TaskItemSource?
    @State private var renameDialogSource: TaskItemSource?
    @State private var renameDraft: String = ""
    @State private var showRenameDialog: Bool = false
    @State private var territoryActionMenuSource: TaskItemSource?
    @State private var pendingDeleteTerritorySource: TaskItemSource?
    /// 右上角「+」与改名限额等共用的阻塞提示（文案按类型区分）。
    private enum RenameLimitGateAlertKind: Equatable {
        case monthlyNamingQuotaExhausted
        case territorySlotsFull
        case emptyTerritoryName
    }

    @State private var renameLimitGateKind: RenameLimitGateAlertKind = .monthlyNamingQuotaExhausted
    @State private var showRenameLimitAlert: Bool = false
    /// 领域 ≥5 天未推进 → 引导认知拆解（同一领域当日只提示一次）。
    @State private var stagnationAlertSource: TaskItemSource?
    @State private var showBlueprintStagnationAlert = false
    private var stagnationSnoozeJSON: String { applicationIntent.blueprintViewState.stagnationSnoozeJSON }
    @State private var animatingSourceID: String?
    @State private var spawnEffectPhase: Bool = false
    @State private var landingJoltOffset: CGSize = .zero
    @State private var spawnSFXPlayer: AVAudioPlayer?
    /// 主图分页：每一页都使用同一套岛屿主图模式。
    @State private var mapScrollPage: Int? = 0
    private struct TerritorySheetTag: Identifiable, Equatable {
        let source: TaskItemSource
        var id: String { source.rawValue }
    }

    @State private var stagnationHelpTerritory: TerritorySheetTag?
    @State private var territoryNeedsPlanningChat: TaskItemSource?

    private struct TerritorySummary: Identifiable {
        var id: String { source.rawValue }
        let source: TaskItemSource
        let title: String
        let taskCount: Int
        let doneCount: Int
        let nextTaskName: String
    }

    private struct PageSlotBinding: Identifiable {
        let slot: BlueprintMapSlot
        let source: TaskItemSource
        var id: String { "\(source.rawValue)-\(slot.slotIndex)" }
    }

    private let territoryIslandAssets: [String] = ["tmp_f 1", "tmp_ 3", "tmp_fi", "tmp"]
    private static let primaryPageSources: [TaskItemSource] = [
        .expedition, .cognitionBreakdown, .taskBreakdown, .reframe,
    ]
    private static let secondaryPageSources: [TaskItemSource] = [
        .expeditionP2, .cognitionBreakdownP2, .taskBreakdownP2, .reframeP2,
    ]

    private var activeSources: [TaskItemSource] { Self.primaryPageSources }

    private var creatableSources: [TaskItemSource] {
        Array(applicationIntent.allBlueprintTerritorySources.prefix(applicationIntent.maxBlueprintTerritories))
    }

    private var secondarySources: [TaskItemSource] { Self.secondaryPageSources }

    /// Pro 或已有第二页领地时展示地图第二页
    private var showsSecondaryMapPage: Bool {
        if isProMember { return true }
        return Self.secondaryPageSources.contains(where: isTerritoryCreated)
    }

    private var onLifeStrategyPage: Bool { false }

    private func presentPlanningFlow(step: TerritoryPlanningFlowStep) {
        if !isPlanningFlowCoverShown {
            resetPlanningFlowDraftState()
        }
        planningFlowStep = step
        isPlanningFlowCoverShown = true
    }

    private func presentStarterGuidePositionEntryIfNeeded() {
        guard starterGuidePositionEntryID != nil else { return }
        defer { onStarterGuidePositionEntryConsumed() }

        let snapshot = applicationIntent.expeditionSnapshot(for: .expedition)
        let goal = snapshot.ultimateGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !goal.isEmpty,
              let decomposition = snapshot.goalDecomposition,
              !decomposition.milestones.isEmpty
        else { return }

        let territoryName = applicationIntent.expeditionDisplayName(for: .expedition)
        var draft = TerritoryPlanningDraft.from(snapshot: snapshot, territoryName: territoryName)
        draft.specificGoal = goal
        draft.vagueWish = goal
        draft.northStarResult = goal
        draft.aiPlanningStagesEndpointKey = goal
        draft.planningStageId = 1
        draft.aiPlanningStages = decomposition.milestones.enumerated().map { index, milestone in
            TerritoryPlanningPersonalizedStage(
                id: index + 1,
                phaseLabel: "阶段 \(index + 1)",
                cardTitle: milestone.title,
                subtitle: milestone.completionCriteria,
                goals: milestone.evidence,
                activities: []
            )
        }
        if let position = snapshot.startingPointPosition {
            draft.evidencePhaseLabel = position.currentMilestone
            draft.positionEvidenceSummary = position.displaySummary
            if let index = decomposition.milestones.firstIndex(where: { $0.title == position.currentMilestone }) {
                draft.planningStageId = index + 1
            }
        }

        clearPlanningFlowTransientInteractionBlocks()
        pendingPlanningTerritoryName = territoryName
        planningDraft = draft
        planningFlowStep = .locatePosition
        isPlanningFlowCoverShown = true
    }

    private func finishPlanningFlowCoverPresentation() {
        clearPlanningFlowTransientInteractionBlocks()
        pendingBlueprintGeneration?.cancel()
        pendingBlueprintGeneration = nil
        planningFlowStep = nil
    }

    private func clearPlanningFlowTransientInteractionBlocks() {
        showProResultClarificationDeepSheet = false
        showPositionAnalysisChat = false
        showObstacleAIHelpSheet = false
        showTodayFirstGamePaywall = false
    }

    private func setPlanningFlowGlobalChromeHidden(_ hidden: Bool) {
        onPlanningFlowVisibilityChanged(hidden)
        NotificationCenter.default.post(name: .insightOverlayModeChanged, object: hidden)
        NotificationCenter.default.post(name: .gameContainerHideCompanionOrb, object: hidden)
    }

    private func resetPlanningFlowDraftState() {
        pendingPlanningTerritoryName = ""
        planningChatMessages = []
        planningAIEndpointSuggestions = []
        generatedPlanningBlueprintPreview = nil
        generatedPlanningRawJSON = nil
        planningDraft = TerritoryPlanningDraft()
    }

    private func dismissPlanningFlowByUser() {
        guard isPlanningFlowCoverShown else { return }
        isPlanningFlowCoverShown = false
        finishPlanningFlowCoverPresentation()
        pendingCreateSource = nil
        resetPlanningFlowDraftState()
    }

    private func cancelPlanningFlow() {
        dismissPlanningFlowByUser()
    }

    private func completePlanningFlowPresentation() {
        finishPlanningFlowCoverPresentation()
        resetPlanningFlowDraftState()
        isPlanningFlowCoverShown = false
    }

    private func bottomActionCenterY(screenHeight: CGFloat, scale s: CGFloat) -> CGFloat {
        let buttonHeight = 54 * s
        let tabBarHeight: CGFloat = 74 + 6 + 12
        let safeBottom = AppSafeAreaInset.keyWindowBottom()
        let gap = 12 * s
        return screenHeight - safeBottom - tabBarHeight - gap - buttonHeight / 2
    }

    @ViewBuilder
    private func blueprintMapBottomActions(scale s: CGFloat, screenWidth: CGFloat) -> some View {
        if onLifeStrategyPage {
            Button {
                NotificationCenter.default.post(name: .blueprintRequestStartTodaySession, object: nil)
            } label: {
                Text("开始今日远征")
                    .font(.system(size: 16 * s, weight: .heavy))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                    .frame(maxWidth: .infinity)
                    .frame(height: 54 * s)
                    .background(
                        RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.30, green: 0.57, blue: 0.97),
                                        Color(red: 0.13, green: 0.38, blue: 0.92)
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                            .stroke(Color.white.opacity(0.38), lineWidth: 0.8 * s)
                    )
                    .shadow(color: .black.opacity(0.18), radius: 6 * s, y: 3 * s)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("开始今日远征")
            .accessibilityHint("选择领地或任务，开始今日远征")
        } else {
            HStack(spacing: 10 * s) {
                Button(action: createNextTerritoryFromButton) {
                    Text("新建领地")
                        .font(.system(size: 15 * s, weight: .heavy))
                        .foregroundStyle(Color(red: 0.13, green: 0.38, blue: 0.92))
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54 * s)
                        .background(
                            RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                                .fill(Color.white.opacity(0.94))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                                .stroke(Color(red: 0.13, green: 0.38, blue: 0.92).opacity(0.35), lineWidth: 1.2 * s)
                        )
                        .shadow(color: .black.opacity(0.12), radius: 5 * s, y: 2 * s)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("新建领地")
                .accessibilityHint("创建新的蓝图领地")

                Button {
                    NotificationCenter.default.post(name: .blueprintRequestStartTodaySession, object: nil)
                } label: {
                    Text("今天远征")
                        .font(.system(size: 15 * s, weight: .heavy))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54 * s)
                        .background(
                            RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            Color(red: 0.30, green: 0.57, blue: 0.97),
                                            Color(red: 0.13, green: 0.38, blue: 0.92)
                                        ],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                                .stroke(Color.white.opacity(0.38), lineWidth: 0.8 * s)
                        )
                        .shadow(color: .black.opacity(0.18), radius: 6 * s, y: 3 * s)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("今天远征")
                .accessibilityHint("选择领地或任务，开始今日远征")
            }
        }
    }

    private var createdLifeStrategySlots: [LifeStrategyMapSlot] {
        BlueprintLifeStrategyMapZones.slots.filter { isTerritoryCreated($0.source) }
    }

    private var territories: [TerritorySummary] {
        createdSources().compactMap { source in
            let scoped = allTasks.filter { $0.source == source }
            let done = scoped.filter { $0.status == .completed }.count
            let next = scoped.first(where: { $0.status != .completed })?.name ?? "本领地任务已完成"
            return TerritorySummary(
                source: source,
                title: applicationIntent.expeditionDisplayName(for: source),
                taskCount: scoped.count,
                doneCount: done,
                nextTaskName: next
            )
        }
    }

    private var resolvedBlueprintHeroAsset: String? {
        if UIImage(named: BlueprintPic.expeditionUnlockedHero) != nil {
            return BlueprintPic.expeditionUnlockedHero
        }
        if UIImage(named: "e44f") != nil {
            return "e44f"
        }
        return nil
    }

    private var planningFlowOverlay: some View {
        ZStack {
            if isPlanningFlowCoverShown {
                Color.black.opacity(0.001)
                    .ignoresSafeArea()
                    .contentShape(Rectangle())

                territoryPlanningFlowContent(step: planningFlowStep ?? .chooseTerritory)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.clear)
                    .ignoresSafeArea()
                    .transition(.opacity)
                    .zIndex(1)
                    .overlay {
                        if showProResultClarificationDeepSheet {
                            ProResultClarificationDeepUnlockSheet(
                                onActivate: {
                                    Task { _ = await applicationIntent.activateProMembership() }
                                    showProResultClarificationDeepSheet = false
                                    planningFlowStep = .resultClarificationDeep
                                },
                                onDismiss: {
                                    showProResultClarificationDeepSheet = false
                                }
                            )
                        }
                    }
            }
        }
        .allowsHitTesting(isPlanningFlowCoverShown)
        .zIndex(9_999)
        .animation(.easeOut(duration: 0.16), value: isPlanningFlowCoverShown)
    }

    var body: some View {
        let s = BP.scale(UIScreen.main.bounds.width)
        let bounds = UIScreen.main.bounds
        ZStack(alignment: .top) {
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                blueprintMapPager(width: w, height: h, scale: s)
            }
            .frame(width: bounds.width, height: bounds.height)

            if UIImage(named: "60f5") != nil {
                Image("60f5")
                    .resizable()
                    .renderingMode(.original)
                    .scaledToFit()
                    .frame(height: 54 * s)
                    .shadow(color: .black.opacity(0.2), radius: 4 * s, y: 1)
                    .padding(.top, AppSafeAreaInset.keyWindowTop() + 8 * s)
                    .frame(maxWidth: .infinity, alignment: .top)
                    .accessibilityLabel("我的远征")
                    .allowsHitTesting(false)
            }

            VStack(spacing: 0) {
                Spacer(minLength: 0)
                blueprintMapBottomActions(scale: s, screenWidth: bounds.width)
                    .padding(.horizontal, 16 * s)
                    .padding(.bottom, AppSafeAreaInset.keyWindowBottom() + 74 + 6 + 12)
            }
            .frame(width: bounds.width, height: bounds.height)
        }
        .overlay(alignment: .topTrailing) {
            if !isPlanningFlowCoverShown {
                Button {
                    createNextTerritoryFromButton()
                } label: {
                    ZStack {
                        Circle()
                            .fill(Color.white.opacity(0.94))
                            .frame(width: 44 * s, height: 44 * s)
                        Image(systemName: "plus")
                            .gameFont(.statValue, scale: s)
                            .foregroundStyle(Color(red: 0.16, green: 0.46, blue: 0.78))
                    }
                    .shadow(color: .black.opacity(0.2), radius: 4 * s, y: 1)
                }
                .buttonStyle(.plain)
                .contentShape(Circle())
                .padding(.top, AppSafeAreaInset.keyWindowTop() + 4 * s)
                .padding(.trailing, 10 * s)
            }
        }
        .onAppear(perform: reloadTasks)
        .onAppear(perform: bootstrapZeroTerritoryIfNeeded)
        .onAppear(perform: applyUnlockEmptyTerritoryMigrationIfNeeded)
        .onAppear(perform: normalizeMonthlyRenameQuotaIfNeeded)
        .onAppear {
            evaluateBlueprintStagnationPrompt()
            setPlanningFlowGlobalChromeHidden(isPlanningFlowCoverShown)
        }
        .onDisappear { setPlanningFlowGlobalChromeHidden(false) }
        .onAppear(perform: resumePendingTerritoryDetailFromActionFocusIfNeeded)
        .onAppear(perform: resumePendingGoalBlueprintTerritoryIfNeeded)
        .task(id: starterGuidePositionEntryID) {
            presentStarterGuidePositionEntryIfNeeded()
        }
        .onChange(of: isPlanningFlowCoverShown) { _, shown in
            setPlanningFlowGlobalChromeHidden(shown)
        }
        .onChange(of: tasksStore) { _, _ in
            reloadTasks()
            evaluateBlueprintStagnationPrompt()
        }
        .onReceive(NotificationCenter.default.publisher(for: .actionTasksStoreDidMutateExternally)) { _ in
            reloadTasks()
            evaluateBlueprintStagnationPrompt()
        }
        .onReceive(NotificationCenter.default.publisher(for: .blueprintRequestCreateTerritory)) { _ in
            createNextTerritoryFromButton()
        }
        .overlay {
            if showProTerritoryUnlockSheet {
                ProBlueprintTerritoryUnlockSheet(
                    onActivate: {
                        Task {
                            if await applicationIntent.activateProMembership() {
                                await MainActor.run {
                                    showProTerritoryUnlockSheet = false
                                    createNextTerritoryFromButton()
                                }
                            }
                        }
                    },
                    onDismiss: {
                        showProTerritoryUnlockSheet = false
                    }
                )
            }
        }
        .alert("修改领地名称", isPresented: $showRenameDialog, presenting: renameDialogSource) { source in
            TextField("领地名称", text: $renameDraft)
            Button("取消", role: .cancel) {
                renameDialogSource = nil
            }
            Button("保存") {
                let name = renameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                applicationIntent.scheduleExpeditionDisplayName(name.isEmpty ? nil : name, for: source)
                consumeMonthlyRenameQuota()
                renameDialogSource = nil
            }
        } message: { source in
            Text("每月仅可修改 4 次名称，您已使用 \(monthlyRenameCount) 次。留空则恢复默认名称「\(source.rawValue)」。")
        }
        .alert("删除领地", isPresented: Binding(
            get: { pendingDeleteTerritorySource != nil },
            set: { if !$0 { pendingDeleteTerritorySource = nil } }
        ), presenting: pendingDeleteTerritorySource) { source in
            Button("取消", role: .cancel) {
                pendingDeleteTerritorySource = nil
            }
            Button("删除", role: .destructive) {
                deleteTerritory(source)
                pendingDeleteTerritorySource = nil
            }
        } message: { source in
            Text("将移除「\(applicationIntent.expeditionDisplayName(for: source))」及其路线数据，关联任务也会从行动中清除。")
        }
        .fullScreenCover(item: $selectedTerritory) { source in
            DragonLairTerritoryDetailPage(
                source: source,
                allTasks: $allTasks,
                onPersist: persistTasks,
                onClose: { selectedTerritory = nil },
                openPlanningChatOnAppear: territoryNeedsPlanningChat == source
            )
            .onAppear {
                if territoryNeedsPlanningChat == source {
                    territoryNeedsPlanningChat = nil
                }
            }
        }
        .sheet(item: $stagnationHelpTerritory) { tag in
            NavigationStack {
                VStack(alignment: .leading, spacing: 14) {
                    Text("这块领地好像停住了")
                        .font(.title3.weight(.heavy))
                        .foregroundStyle(BP.primaryText)
                    Text("可以先做一次很小的认知拆解，把卡点说清楚，再回到行动里推进一小步。")
                        .font(.subheadline)
                        .foregroundStyle(BP.captionGray)
                    Button {
                        let domain = applicationIntent.expeditionDisplayName(for: tag.source).trimmingCharacters(in: .whitespacesAndNewlines)
                        let cardName = domain.isEmpty ? "启动困难卡" : "\(domain)启动困难卡"
                        NotificationCenter.default.post(
                            name: .blueprintRequestOpenCognitionStagnation,
                            object: ["monsterName": cardName]
                        )
                        stagnationHelpTerritory = nil
                    } label: {
                        Text("为什么卡住？去认知拆解")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 14).fill(BP.linkBlue))
                    }
                    .buttonStyle(.plain)
                    Button {
                        stagnationHelpTerritory = nil
                        selectedTerritory = tag.source
                    } label: {
                        Text("查看远征路线")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(BP.linkBlue)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                    Spacer(minLength: 0)
                }
                .padding(20)
                .navigationTitle("领地协助")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("关闭") { stagnationHelpTerritory = nil }
                    }
                }
            }
            .presentationDetents([.medium])
        }
        .alert(renameLimitGateTitle(), isPresented: $showRenameLimitAlert) {
            Button("知道了", role: .cancel) {}
        } message: {
            Text(renameLimitGateMessage())
        }
        .alert("领域推进提醒", isPresented: $showBlueprintStagnationAlert) {
            Button("暂不", role: .cancel) {
                if let s = stagnationAlertSource { setStagnationSnooze(for: s) }
                stagnationAlertSource = nil
            }
            Button("去认知拆解") {
                if let s = stagnationAlertSource {
                    setStagnationSnooze(for: s)
                    let domain = applicationIntent.expeditionDisplayName(for: s).trimmingCharacters(in: .whitespacesAndNewlines)
                    let cardName = domain.isEmpty ? "启动困难卡" : "\(domain)启动困难卡"
                    NotificationCenter.default.post(
                        name: .blueprintRequestOpenCognitionStagnation,
                        object: ["monsterName": cardName]
                    )
                }
                stagnationAlertSource = nil
            }
        } message: {
            Text(blueprintStagnationAlertMessage())
        }
        .overlay { planningFlowOverlay }
    }

    /// 与行动页远征主页主线选择一致（`TaskItem` 存储于 `action_tasks_v2`）。
    private func resolvedBlueprintMainExpeditionTaskId() -> String? {
        let list = allTasks
        return list.first(where: { $0.type == .mainLine && $0.status != .completed })?.id
    }

    private func calendarDayTag() -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }

    private func stagnationSnoozeMap() -> [String: String] {
        guard let data = stagnationSnoozeJSON.data(using: .utf8),
              let obj = try? JSONDecoder().decode([String: String].self, from: data) else { return [:] }
        return obj
    }

    private func setStagnationSnooze(for source: TaskItemSource) {
        var m = stagnationSnoozeMap()
        m[source.rawValue] = calendarDayTag()
        guard let data = try? JSONEncoder().encode(m),
              let s = String(data: data, encoding: .utf8) else { return }
        Task { _ = await applicationIntent.setBlueprintStagnationSnooze(s) }
    }

    private func isStagnationSnoozedToday(for source: TaskItemSource) -> Bool {
        stagnationSnoozeMap()[source.rawValue] == calendarDayTag()
    }

    private func daysSinceLastCompletion(for source: TaskItemSource) -> Int? {
        let scoped = allTasks.filter { $0.source == source }
        let doneDates = scoped.filter { $0.status == .completed }.compactMap(\.completedAtTimeInterval)
        guard let latest = doneDates.max() else { return nil }
        return max(0, Int((Date().timeIntervalSince1970 - latest) / 86_400))
    }

    private func territoryHasPendingWork(for source: TaskItemSource) -> Bool {
        allTasks.contains { $0.source == source && $0.status != .completed }
    }

    private func shouldPromptStagnation(for source: TaskItemSource) -> Bool {
        guard territoryHasPendingWork(for: source) else { return false }
        guard let days = daysSinceLastCompletion(for: source), days >= 5 else { return false }
        return true
    }

    private func worstStagnantTerritorySource() -> TaskItemSource? {
        let stagnant = createdSources().filter { shouldPromptStagnation(for: $0) }
        guard !stagnant.isEmpty else { return nil }
        return stagnant.max(by: { (daysSinceLastCompletion(for: $0) ?? 0) < (daysSinceLastCompletion(for: $1) ?? 0) })
    }

    private func evaluateBlueprintStagnationPrompt() {
        guard !showBlueprintStagnationAlert else { return }
        guard let src = worstStagnantTerritorySource() else { return }
        guard !isStagnationSnoozedToday(for: src) else { return }
        stagnationAlertSource = src
        showBlueprintStagnationAlert = true
    }

    private func blueprintStagnationAlertMessage() -> String {
        guard let s = stagnationAlertSource else { return "" }
        let domain = applicationIntent.expeditionDisplayName(for: s).trimmingCharacters(in: .whitespacesAndNewlines)
        let label = domain.isEmpty ? "该领域" : domain
        return "\(label)已 5 天未推进，是否进入认知拆解，看看为什么卡住？"
    }

    @ViewBuilder
    private func blueprintLifeStrategyHeader(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 5 * s) {
            HStack(alignment: .firstTextBaseline) {
                Text("我的远征")
                    .font(.system(size: 25 * s, weight: .heavy, design: .rounded))
                    .foregroundStyle(BP.brandForest)
                Spacer(minLength: 0)
                if BlueprintAdvancedUnlock.isUltimatePlanningUnlocked(totalFocusMinutes: totalFocusMinutes) {
                    Text("终极规划")
                        .gameFont(.captionBold, scale: s)
                        .foregroundStyle(BP.primaryText.opacity(0.9))
                        .padding(.horizontal, 9 * s)
                        .padding(.vertical, 4 * s)
                        .background(Capsule().fill(Color.white.opacity(0.5)))
                }
            }
            if !BlueprintAdvancedUnlock.isAdvancedBlueprintUnlocked(totalFocusMinutes: totalFocusMinutes) {
                Text(
                    "高级蓝图：完成领地推进 \(BlueprintAdvancedUnlock.expeditionCompletions)/3 次 · 累计专注 \(min(totalFocusMinutes, 180))/180 分钟 · 认知卡 \(BlueprintAdvancedUnlock.cognitionCardsGenerated)/1 张"
                )
                .gameFont(.micro, scale: s)
                .foregroundStyle(BP.captionGray)
                .lineLimit(2)
                .minimumScaleFactor(0.86)
            }
        }
        .padding(.horizontal, 16 * s)
        .padding(.top, AppSafeAreaInset.keyWindowTop() + 50 * s)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func blueprintMapPager(width w: CGFloat, height h: CGFloat, scale s: CGFloat) -> some View {
        if showsSecondaryMapPage {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 0) {
                    territoryMainPage(width: w, height: h, scale: s, pageIndex: 0)
                        .frame(width: w, height: h)
                        .id(0)
                    territoryMainPage(width: w, height: h, scale: s, pageIndex: 1)
                        .frame(width: w, height: h)
                        .id(1)
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $mapScrollPage)
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        } else {
            territoryMainPage(width: w, height: h, scale: s, pageIndex: 0)
                .frame(width: w, height: h)
                .onAppear {
                    if mapScrollPage != 0 {
                        mapScrollPage = 0
                    }
                }
        }
    }

    @ViewBuilder
    private func lifeStrategyPage(width w: CGFloat, height h: CGFloat, scale s: CGFloat) -> some View {
        ZStack {
            expeditionMapBackground(primaryAssetName: BlueprintLifeStrategyMapZones.backgroundAsset, width: w, height: h)
            lifeStrategyGestureLayers(width: w, height: h)
            lifeStrategyIslandLayers(width: w, height: h, scale: s)
            lifeStrategyNameLabelLayers(width: w, height: h, scale: s)
            mapTerritoryActionMenuLayer(width: w, height: h, scale: s, pageIndex: 0)
            mapSpawnEffectLayer(width: w, height: h, scale: s, pageIndex: 0)
        }
        .offset(joltOffsetForPage(0))
    }

    @ViewBuilder
    private func territoryMainPage(width w: CGFloat, height h: CGFloat, scale s: CGFloat, pageIndex: Int) -> some View {
        ZStack {
            expeditionMapBackground(primaryAssetName: "62d2", width: w, height: h)
            mapGestureLayers(width: w, height: h, pageIndex: pageIndex)
            mapIslandSpriteLayers(width: w, height: h, scale: s, pageIndex: pageIndex)
            mapNameLabelLayers(width: w, height: h, scale: s, pageIndex: pageIndex)
            mapTerritoryActionMenuLayer(width: w, height: h, scale: s, pageIndex: pageIndex)
            mapSpawnEffectLayer(width: w, height: h, scale: s, pageIndex: pageIndex)
            emptyTerritoryHintIfNeeded(pageIndex: pageIndex, scale: s)
        }
        .offset(joltOffsetForPage(pageIndex))
    }

    @ViewBuilder
    private func expeditionMapBackground(primaryAssetName: String, width: CGFloat, height: CGFloat) -> some View {
        if let asset = resolvedPageBackgroundAsset(primaryAssetName: primaryAssetName) {
            Image(asset)
                .resizable()
                .renderingMode(.original)
                .interpolation(.high)
                .scaledToFill()
                .frame(width: width, height: height)
                .clipped()
        } else {
            LinearGradient(
                colors: [
                    Color(red: 0.12, green: 0.38, blue: 0.52),
                    Color(red: 0.06, green: 0.22, blue: 0.35)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(width: width, height: height)
        }
    }

    private func resolvedPageBackgroundAsset(primaryAssetName: String) -> String? {
        if UIImage(named: primaryAssetName) != nil {
            return primaryAssetName
        }
        return resolvedBlueprintHeroAsset
    }

    @ViewBuilder
    private func mapGestureLayers(width w: CGFloat, height h: CGFloat, pageIndex: Int) -> some View {
        ForEach(slotsWithSources(for: pageIndex)) { entry in
            let zone = entry.slot
            let source = entry.source
            let rw = zone.rect.width * w
            let rh = zone.rect.height * h
            let cx = (zone.rect.origin.x + zone.rect.width / 2) * w
            let cy = (zone.rect.origin.y + zone.rect.height / 2) * h

            // 领地大区域：单击进入详情；长按弹出编辑与删除。
            MapZoneTapGestureBridge(
                onSingleTap: {
                    if territoryActionMenuSource != nil {
                        territoryActionMenuSource = nil
                    } else {
                        territoryActionMenuSource = nil
                        selectedTerritory = source
                    }
                },
                onDoubleTap: {
                    territoryActionMenuSource = nil
                    selectedTerritory = source
                },
                onLongPress: {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
                        territoryActionMenuSource = source
                    }
                }
            )
            .frame(width: rw, height: rh)
            .position(x: cx, y: cy)
            .accessibilityLabel("\(zone.accessibilityLabel)：\(applicationIntent.expeditionDisplayName(for: source))")
            .accessibilityHint("点按打开详情，长按显示编辑与删除")
        }
    }

    @ViewBuilder
    private func lifeStrategyGestureLayers(width w: CGFloat, height h: CGFloat) -> some View {
        ForEach(createdLifeStrategySlots) { slot in
            let rw = slot.rect.width * w
            let rh = slot.rect.height * h
            let cx = (slot.rect.origin.x + slot.rect.width / 2) * w
            let cy = (slot.rect.origin.y + slot.rect.height / 2) * h
            let source = slot.source

            MapZoneTapGestureBridge(
                onSingleTap: {
                    if territoryActionMenuSource != nil {
                        territoryActionMenuSource = nil
                    }
                },
                onDoubleTap: {
                    territoryActionMenuSource = nil
                    handleLifeStrategyIslandDoubleTap(source: source, presetTitle: slot.presetTitle)
                },
                onLongPress: {
                    guard isTerritoryCreated(source) else { return }
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
                        territoryActionMenuSource = source
                    }
                }
            )
            .frame(width: rw, height: rh)
            .position(x: cx, y: cy)
            .accessibilityLabel("\(slot.accessibilityLabel)：\(lifeStrategyLabelTitle(for: source, preset: slot.presetTitle))")
            .accessibilityHint("快速点两下开始规划或打开详情，长按可编辑已创建领地")
        }
    }

    @ViewBuilder
    private func lifeStrategyIslandLayers(width w: CGFloat, height h: CGFloat, scale s: CGFloat) -> some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: false)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            ForEach(createdLifeStrategySlots) { slot in
                let center = CGPoint(
                    x: (slot.rect.origin.x + slot.rect.width / 2) * w,
                    y: (slot.rect.origin.y + slot.rect.height / 2) * h
                )
                let floatY = CGFloat(sin(t * 1.15 + Double(slot.slotIndex) * 0.9)) * 4 * s
                let boost: CGFloat = slot.slotIndex == 0 ? 1.08 : 1.0
                let size = CGSize(
                    width: slot.rect.width * w * boost,
                    height: slot.rect.height * h * boost
                )
                let source = slot.source
                let isAnimating = animatingSourceID == source.rawValue
                let islandLit = territoryIslandLit(for: source)
                if UIImage(named: slot.islandAsset) != nil {
                    Image(slot.islandAsset)
                        .resizable()
                        .renderingMode(.original)
                        .interpolation(.high)
                        .scaledToFit()
                        .frame(width: size.width, height: size.height)
                        .brightness(islandLit ? 0.09 : 0)
                        .saturation(islandLit ? 1.14 : 1.0)
                        .scaleEffect(isAnimating ? 1.08 : (islandLit ? 1.02 : 1))
                        .shadow(
                            color: islandLit
                                ? Color(red: 1, green: 0.88, blue: 0.52).opacity(0.45)
                                : Color.black.opacity(0.24),
                            radius: islandLit ? 14 * s : 8 * s,
                            y: 4 * s
                        )
                        .animation(.easeInOut(duration: 0.42), value: islandLit)
                        .animation(.spring(response: 0.28, dampingFraction: 0.62), value: isAnimating)
                        .position(x: center.x, y: center.y + floatY)
                        .allowsHitTesting(false)
                }
            }
        }
    }

    @ViewBuilder
    private func lifeStrategyNameLabelLayers(width w: CGFloat, height h: CGFloat, scale s: CGFloat) -> some View {
        ForEach(createdLifeStrategySlots) { slot in
            let source = slot.source
            let nr = CGRect(
                x: slot.nameRect.origin.x * w,
                y: slot.nameRect.origin.y * h,
                width: slot.nameRect.width * w,
                height: slot.nameRect.height * h
            )
            TerritoryMapSlotNameLabelView(
                title: lifeStrategyLabelTitle(for: source, preset: slot.presetTitle),
                status: lifeStrategyStatus(for: source),
                nameRect: nr,
                scale: s,
                isAnimating: animatingSourceID == source.rawValue
            )
        }
    }

    private func lifeStrategyLabelTitle(for source: TaskItemSource, preset: String) -> String {
        guard isTerritoryCreated(source) else { return preset }
        let custom = applicationIntent.expeditionDisplayName(for: source).trimmingCharacters(in: .whitespacesAndNewlines)
        return custom.isEmpty ? preset : custom
    }

    private func lifeStrategyStatus(for source: TaskItemSource) -> String {
        guard isTerritoryCreated(source) else { return "待拆解" }
        return territoryStrategicStatus(for: source)
    }

    private func handleLifeStrategyIslandDoubleTap(source: TaskItemSource, presetTitle: String) {
        if isTerritoryCreated(source) {
            selectedTerritory = source
            return
        }
        beginCreateTerritory(for: source, presetName: presetTitle)
    }

    private func beginCreateTerritory(for source: TaskItemSource, presetName: String? = nil) {
        guard applicationIntent.allBlueprintTerritorySources.contains(source) else { return }
        guard !isTerritoryCreated(source) else {
            selectedTerritory = source
            return
        }
        guard applicationIntent.canCreateBlueprintTerritory(existingCount: createdSources().count) else {
            if !isProMember {
                showProTerritoryUnlockSheet = true
            } else {
                renameLimitGateKind = .territorySlotsFull
                showRenameLimitAlert = true
            }
            return
        }
        guard creatableSources.contains(source) else {
            if !isProMember {
                showProTerritoryUnlockSheet = true
            }
            return
        }
        if let presetName {
            applicationIntent.scheduleExpeditionDisplayName(presetName, for: source)
        }
        pendingCreateSource = source
        presentPlanningFlow(step: .chooseTerritory)
    }

    @ViewBuilder
    private func mapTerritoryActionMenuLayer(width w: CGFloat, height h: CGFloat, scale s: CGFloat, pageIndex: Int) -> some View {
        if let active = territoryActionMenuSource {
            let nameRect: CGRect? = {
                if let entry = slotsWithSources(for: pageIndex).first(where: { $0.source == active }) {
                    let zone = entry.slot
                    return CGRect(
                        x: zone.nameRect.origin.x * w,
                        y: zone.nameRect.origin.y * h,
                        width: zone.nameRect.width * w,
                        height: zone.nameRect.height * h
                    )
                }
                return nil
            }()
            if let nr = nameRect {
                mapTerritoryActionButtons(scale: s, source: active)
                    .frame(width: nr.width + 80 * s, alignment: .center)
                    .position(x: nr.midX, y: nr.midY + nr.height * 0.5 + 28 * s)
                    .transition(.opacity.combined(with: .scale(scale: 0.92)))
                    .zIndex(120)
            }
        }
    }

    private func mapTerritoryActionButtons(scale s: CGFloat, source: TaskItemSource) -> some View {
        HStack(spacing: 8 * s) {
            Button {
                territoryActionMenuSource = nil
                presentRenameSheet(for: source)
            } label: {
                Label("编辑", systemImage: "pencil")
                    .gameFont(.chip, scale: s)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 11 * s)
                    .padding(.vertical, 7 * s)
                    .background(Capsule(style: .continuous).fill(BP.linkBlue))
            }
            .buttonStyle(.plain)

            Button {
                territoryActionMenuSource = nil
                pendingDeleteTerritorySource = source
            } label: {
                Label("删除", systemImage: "trash.fill")
                    .gameFont(.chip, scale: s)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 11 * s)
                    .padding(.vertical, 7 * s)
                    .background(Capsule(style: .continuous).fill(Color(red: 0.86, green: 0.20, blue: 0.18)))
            }
            .buttonStyle(.plain)
        }
        .padding(6 * s)
        .background(Color.black.opacity(0.18), in: Capsule(style: .continuous))
    }

    @ViewBuilder
    private func mapIslandSpriteLayers(width w: CGFloat, height h: CGFloat, scale s: CGFloat, pageIndex: Int) -> some View {
        ForEach(slotsWithSources(for: pageIndex)) { entry in
            let zone = entry.slot
            let idx = zone.slotIndex % territoryIslandAssets.count
            let asset = territoryIslandAssets[idx]
            let center = CGPoint(
                x: (zone.rect.origin.x + zone.rect.width / 2) * w,
                y: (zone.rect.origin.y + zone.rect.height / 2) * h
            )
            let boost: CGFloat = zone.slotIndex == 0 ? 1.62 : 1.2
            let size = CGSize(width: zone.rect.width * w * boost, height: zone.rect.height * h * boost)
            let isAnimating = animatingSourceID == entry.source.rawValue
            let islandLit = territoryIslandLit(for: entry.source)
            if UIImage(named: asset) != nil {
                Image(asset)
                    .resizable()
                    .renderingMode(.original)
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(width: size.width, height: size.height)
                    .brightness(islandLit ? 0.09 : 0)
                    .saturation(islandLit ? 1.14 : 1.0)
                    .scaleEffect(isAnimating ? 1.08 : (islandLit ? 1.02 : 1))
                    .shadow(
                        color: islandLit
                            ? Color(red: 1, green: 0.88, blue: 0.52).opacity(0.45)
                            : Color.black.opacity(0.24),
                        radius: islandLit ? 14 * s : 8 * s,
                        y: 4 * s
                    )
                    .animation(.easeInOut(duration: 0.42), value: islandLit)
                    .animation(.spring(response: 0.28, dampingFraction: 0.62), value: isAnimating)
                    .position(x: center.x, y: center.y)
                    .allowsHitTesting(false)
            }
        }
    }

    @ViewBuilder
    private func mapNameLabelLayers(width w: CGFloat, height h: CGFloat, scale s: CGFloat, pageIndex: Int) -> some View {
        ForEach(slotsWithSources(for: pageIndex)) { entry in
            let zone = entry.slot
            let source = entry.source
            let nr = CGRect(
                x: zone.nameRect.origin.x * w,
                y: zone.nameRect.origin.y * h,
                width: zone.nameRect.width * w,
                height: zone.nameRect.height * h
            )
            TerritoryMapSlotNameLabelView(
                title: applicationIntent.expeditionDisplayName(for: source),
                status: territoryStrategicStatus(for: source),
                nameRect: nr,
                scale: s,
                isAnimating: animatingSourceID == source.rawValue
            )
        }
    }

    private func territoryScopedTasks(for source: TaskItemSource) -> [TaskItem] {
        allTasks.filter { $0.source == source }
    }

    private func completedTodayForTerritory(_ source: TaskItemSource) -> Bool {
        guard let dayStart = Calendar.current.dateInterval(of: .day, for: Date())?.start else { return false }
        let stamp = dayStart.timeIntervalSince1970
        return allTasks.contains {
            $0.source == source && $0.status == .completed && ($0.completedAtTimeInterval ?? 0) >= stamp
        }
    }

    /// 地图标签右侧「领地状态」：与行动回流、荣耀周报口径对齐。
    private func territoryStrategicStatus(for source: TaskItemSource) -> String {
        let scoped = territoryScopedTasks(for: source)
        if completedTodayForTerritory(source) { return "今日已推进" }
        let days = daysSinceLastCompletion(for: source)
        if let d = days, d >= 5 { return "\(d) 天停滞" }
        if scoped.isEmpty { return "待拆解" }
        let hasCompleted = scoped.contains { $0.status == .completed }
        if !hasCompleted { return "待拆解" }
        if let d = days, d >= 3, d < 5 { return "待恢复" }
        return "推进良好"
    }

    /// 每完成一条关联任务 +3%，封顶 100（关卡卡片等仍沿用）。
    private func territoryMapProgressPercent(for source: TaskItemSource) -> Int {
        let done = territoryScopedTasks(for: source).filter { $0.status == .completed }.count
        return min(100, done * 3)
    }

    private func territoryIslandLit(for source: TaskItemSource) -> Bool {
        completedTodayForTerritory(source)
            || territoryScopedTasks(for: source).contains { $0.status == .completed }
    }

    @ViewBuilder
    private func mapSpawnEffectLayer(width w: CGFloat, height h: CGFloat, scale s: CGFloat, pageIndex: Int) -> some View {
        if let source = animatingSource(on: pageIndex),
           let slot = slotForSource(source) {
            let center = CGPoint(x: slot.nameRect.midX * w, y: slot.nameRect.midY * h)
            ZStack {
                Circle()
                    .stroke(Color.yellow.opacity(spawnEffectPhase ? 0 : 0.78), lineWidth: 3 * s)
                    .frame(width: (spawnEffectPhase ? 120 : 20) * s, height: (spawnEffectPhase ? 120 : 20) * s)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.white.opacity(spawnEffectPhase ? 0 : 0.7),
                                Color.yellow.opacity(spawnEffectPhase ? 0 : 0.34),
                                .clear
                            ],
                            center: .center,
                            startRadius: 2 * s,
                            endRadius: 48 * s
                        )
                    )
                    .frame(width: 128 * s, height: 128 * s)

                ForEach(0..<8, id: \.self) { idx in
                    let angle = Double(idx) * .pi / 4
                    Circle()
                        .fill(Color.white.opacity(0.92))
                        .frame(width: 7 * s, height: 7 * s)
                        .offset(
                            x: CGFloat(cos(angle)) * (spawnEffectPhase ? 46 * s : 6 * s),
                            y: CGFloat(sin(angle)) * (spawnEffectPhase ? 46 * s : 6 * s)
                        )
                        .opacity(spawnEffectPhase ? 0 : 1)
                }

                Text("+1 新领地")
                    .gameFont(.rowTitle, scale: s)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12 * s)
                    .padding(.vertical, 7 * s)
                    .background(
                        Capsule(style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.98, green: 0.75, blue: 0.2),
                                        Color(red: 1.0, green: 0.57, blue: 0.1)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    )
                    .shadow(color: .black.opacity(0.25), radius: 6 * s, y: 2 * s)
                    .offset(y: spawnEffectPhase ? -62 * s : -24 * s)
                    .opacity(spawnEffectPhase ? 0 : 1)
            }
            .position(x: center.x, y: center.y)
            .allowsHitTesting(false)
            .zIndex(170)
        }
    }

    @ViewBuilder
    private func emptyTerritoryHintIfNeeded(pageIndex: Int, scale s: CGFloat) -> some View {
        if createdTerritoryCount(on: pageIndex) == 0 {
            Text("暂无领地，点击右上角「+」开始创建")
                .gameFont(.chip, scale: s)
                .foregroundStyle(.white)
                .padding(.horizontal, 14 * s)
                .padding(.vertical, 10 * s)
                .background(
                    RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                        .fill(Color.black.opacity(0.35))
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .padding(.top, AppSafeAreaInset.keyWindowTop() + 68 * s)
                .transition(.opacity)
        }
    }

    private func createdTerritoryCount(on pageIndex: Int) -> Int {
        sourcesForPage(pageIndex).filter { isTerritoryCreated($0) }.count
    }

    private func sourcesForPage(_ pageIndex: Int) -> [TaskItemSource] {
        pageIndex == 0 ? activeSources : secondarySources
    }

    private func sourceForSlot(pageSources: [TaskItemSource], slotIndex: Int) -> TaskItemSource? {
        guard slotIndex >= 0, slotIndex < pageSources.count else { return nil }
        return pageSources[slotIndex]
    }

    private func slotForSource(_ source: TaskItemSource) -> BlueprintMapSlot? {
        guard let pageIndex = pageIndex(for: source),
              let index = sourcesForPage(pageIndex).firstIndex(of: source) else { return nil }
        return BlueprintExpeditionMapZones.slots.first(where: { $0.slotIndex == index })
    }

    private func animatingSource(on pageIndex: Int) -> TaskItemSource? {
        guard let id = animatingSourceID else { return nil }
        return sourcesForPage(pageIndex).first(where: { $0.rawValue == id })
    }

    private func pageIndex(for source: TaskItemSource) -> Int? {
        if activeSources.contains(source) { return 0 }
        if secondarySources.contains(source) { return 1 }
        return nil
    }

    private func joltOffsetForPage(_ pageIndex: Int) -> CGSize {
        animatingSource(on: pageIndex) == nil ? .zero : landingJoltOffset
    }

    private func playTerritorySpawnSFX() {
        let candidates = ["territory_spawn.wav", "territory_spawn.mp3", "territory_spawn.m4a"]
        for file in candidates {
            let parts = file.split(separator: ".", maxSplits: 1).map(String.init)
            guard parts.count == 2,
                  let url = Bundle.main.url(forResource: parts[0], withExtension: parts[1]) else { continue }
            do {
                let p = try AVAudioPlayer(contentsOf: url)
                p.volume = 0.92
                p.prepareToPlay()
                p.play()
                spawnSFXPlayer = p
                return
            } catch {
                continue
            }
        }
        AudioServicesPlaySystemSound(1104)
    }

    private func slotsWithSources(for pageIndex: Int) -> [PageSlotBinding] {
        let pageSources = sourcesForPage(pageIndex)
        return BlueprintExpeditionMapZones.slots.compactMap { slot in
            guard let source = sourceForSlot(pageSources: pageSources, slotIndex: slot.slotIndex),
                  isTerritoryCreated(source) else { return nil }
            return PageSlotBinding(slot: slot, source: source)
        }
    }

    private func isTerritoryCreated(_ source: TaskItemSource) -> Bool {
        createdSources().contains(source)
    }

    /// 行动页关卡专注结算后回跳蓝图：HomeView 写入待恢复领地 raw，蓝图页出现时打开龙窟全屏。
    private func resumePendingTerritoryDetailFromActionFocusIfNeeded() {
        Task {
            guard let source = await applicationIntent.consumePendingBlueprintTerritoryResume() else { return }
            await MainActor.run { selectedTerritory = source }
        }
    }

    /// 「我有目标想做」结果页「查看完整地图 / 关卡详情 / 全部动作」→ 切蓝图 Tab 后打开对应领地。
    private func resumePendingGoalBlueprintTerritoryIfNeeded() {
        Task {
            guard let source = await applicationIntent.consumePendingGoalBlueprintTerritory() else { return }
            await MainActor.run { selectedTerritory = source }
        }
    }

    private func reloadTasks() {
        guard let data = tasksStore.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([TaskItem].self, from: data) else {
            allTasks = []
            return
        }
        allTasks = decoded
    }

    private func bootstrapZeroTerritoryIfNeeded() {
        guard !didBootstrapZeroTerritory else { return }
        Task { _ = await applicationIntent.setBlueprintCreatedSources("") }
        // 新建流程改版后，首次进入强制清空旧版残留命名，确保起始为 0 领地。
        for source in creatableSources {
            applicationIntent.scheduleExpeditionDisplayName(nil, for: source)
        }
        Task { _ = await applicationIntent.setBlueprintBootstrapCompleted(true) }
    }

    /// 迁移一次：确保从旧版本升级后，蓝图解锁页先回到「无领地」背景，再由用户手动创建并触发动效。
    private func applyUnlockEmptyTerritoryMigrationIfNeeded() {
        guard !didApplyUnlockEmptyMigration else { return }
        Task { _ = await applicationIntent.setBlueprintCreatedSources("") }
        for source in creatableSources {
            applicationIntent.scheduleExpeditionDisplayName(nil, for: source)
        }
        animatingSourceID = nil
        spawnEffectPhase = false
        landingJoltOffset = .zero
        Task { _ = await applicationIntent.setBlueprintUnlockMigrationCompleted(true) }
    }

    private func persistTasks() {
        guard let data = try? JSONEncoder().encode(allTasks),
              let encoded = String(data: data, encoding: .utf8) else { return }
        Task { _ = await applicationIntent.setBlueprintTasksStore(encoded) }
        NotificationCenter.default.post(name: .actionTasksStoreDidMutateExternally, object: nil)
    }

    private func currentMonthTag() -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM"
        return formatter.string(from: Date())
    }

    private func normalizeMonthlyRenameQuotaIfNeeded() {
        let tag = currentMonthTag()
        if monthlyRenameMonthTag != tag {
            Task { _ = await applicationIntent.setBlueprintRenameQuota(monthTag: tag, count: 0) }
        }
    }

    private func consumeMonthlyRenameQuota() {
        normalizeMonthlyRenameQuotaIfNeeded()
        Task {
            _ = await applicationIntent.setBlueprintRenameQuota(
                monthTag: currentMonthTag(),
                count: monthlyRenameMonthTag == currentMonthTag() ? monthlyRenameCount + 1 : 1
            )
        }
    }

    private func monthlyTerritoryNamingQuota() -> Int { 4 }

    private func renameLimitGateTitle() -> String {
        switch renameLimitGateKind {
        case .monthlyNamingQuotaExhausted:
            return "本月领地命名次数已用完"
        case .territorySlotsFull:
            return "无法新建领地"
        case .emptyTerritoryName:
            return "提示"
        }
    }

    private func renameLimitGateMessage() -> String {
        switch renameLimitGateKind {
        case .monthlyNamingQuotaExhausted:
            return "为了保持蓝图稳定，\n每月最多调整 4 个领地名称。\n\n下月可继续修改。"
        case .territorySlotsFull:
            if isProMember {
                return "领地位已满（最多 \(applicationIntent.proBlueprintTerritoryLimit) 个）。"
            }
            return "免费版最多创建 \(applicationIntent.freeBlueprintTerritoryLimit) 个领地。\n开通 Pro 可解锁 \(applicationIntent.proBlueprintTerritoryLimit) 个领地。"
        case .emptyTerritoryName:
            return "请先填写领地名称，再创建领地。"
        }
    }

    private func deleteTerritory(_ source: TaskItemSource) {
        var list = createdSources()
        list.removeAll { $0 == source }
        setCreatedSources(list)
        applicationIntent.scheduleRemoveExpeditionTerritory(source)
        allTasks.removeAll { $0.source == source }
        persistTasks()
        if selectedTerritory == source {
            selectedTerritory = nil
        }
        if territoryActionMenuSource == source {
            territoryActionMenuSource = nil
        }
        if territoryNeedsPlanningChat == source {
            territoryNeedsPlanningChat = nil
        }
    }

    private func presentRenameSheet(for source: TaskItemSource) {
        normalizeMonthlyRenameQuotaIfNeeded()
        let maxCount = monthlyTerritoryNamingQuota()
        if monthlyRenameCount >= maxCount {
            renameLimitGateKind = .monthlyNamingQuotaExhausted
            showRenameLimitAlert = true
            return
        }
        renameDialogSource = source
        renameDraft = applicationIntent.expeditionDisplayName(for: source)
        showRenameDialog = true
    }

    private func allocateSourceForNewTerritory() -> TaskItemSource? {
        guard applicationIntent.canCreateBlueprintTerritory(existingCount: createdSources().count) else {
            return nil
        }
        return applicationIntent.allBlueprintTerritorySources.first(where: { !isTerritoryCreated($0) })
    }

    private func createdSources() -> [TaskItemSource] {
        let ids = createdSourcesStore
            .split(separator: ",")
            .map { String($0) }
        return ids.compactMap { raw in
            applicationIntent.allBlueprintTerritorySources.first(where: { $0.rawValue == raw })
        }
    }

    private func setCreatedSources(_ sources: [TaskItemSource]) {
        Task {
            _ = await applicationIntent.setBlueprintCreatedSources(sources.map(\.rawValue).joined(separator: ","))
        }
    }

    private func markTerritoryCreated(_ source: TaskItemSource) {
        var list = createdSources()
        guard !list.contains(source) else { return }
        list.append(source)
        setCreatedSources(list)
    }

    private func createNextTerritoryFromButton() {
        guard applicationIntent.canCreateBlueprintTerritory(existingCount: createdSources().count) else {
            if !isProMember {
                showProTerritoryUnlockSheet = true
            } else {
                renameLimitGateKind = .territorySlotsFull
                showRenameLimitAlert = true
            }
            return
        }
        guard let source = allocateSourceForNewTerritory() else {
            renameLimitGateKind = .territorySlotsFull
            showRenameLimitAlert = true
            return
        }
        pendingCreateSource = source
        presentPlanningFlow(step: .chooseTerritory)
    }

    @ViewBuilder
    private var todayFirstGamePlanningPage: some View {
        let preview = generatedPlanningBlueprintPreview
            ?? TerritoryPlanningBlueprintPreview.from(draft: planningDraft)
        let presentation = RMPCoreBridge.presentationForTodayFirstGame(from: planningDraft)
            ?? BlueprintPresentationDTO.from(preview: preview, draft: planningDraft)
        TodayFirstGamePage(
            presentation: presentation,
            onBack: { planningFlowStep = .blueprintGenerating },
            onStartAction: {
                handleBlueprintGeneratedConfirm(
                    preview: preview,
                    rawBlueprintPlanJSON: generatedPlanningRawJSON
                )
            },
            onUnlockPro: { showTodayFirstGamePaywall = true }
        )
        .overlay {
            if showTodayFirstGamePaywall {
                ProBlueprintDepthUnlockSheet(
                    onActivate: {
                        Task {
                            if await applicationIntent.activateProMembership() {
                                await MainActor.run { showTodayFirstGamePaywall = false }
                            }
                        }
                    },
                    onDismiss: { showTodayFirstGamePaywall = false }
                )
            }
        }
    }

    @ViewBuilder
    private func territoryPlanningFlowContent(step: TerritoryPlanningFlowStep) -> some View {
        switch step {
        case .chooseTerritory:
            ChooseTerritoryPage(
                totalSteps: 7,
                onConfirm: { option, customName in
                    handleChooseTerritoryStartPlanning(option, customName: customName)
                },
                onClose: {
                    cancelPlanningFlow()
                }
            )
            .task {
                await Task.detached(priority: .utility) {
                    ResultClarificationCaseLibrary.warmUp()
                }.value
            }
        case .setSpecificGoal:
            TerritoryPlanningSetSpecificGoalPage(
                territoryName: pendingPlanningTerritoryName,
                vagueWish: planningVagueWishFromChat(),
                clarifiedMainLine: planningClarifiedMainLineFromChat(),
                resultCategory: planningResultCategoryFromChat(),
                northStarResult: planningNorthStarFromChat(),
                supplementInfo: planningDirectionSupplementFromChat(),
                initialSpecificGoal: planningDraft.specificGoal,
                quickDirectionResult: planningDraft.quickDirection,
                aiGoalSuggestions: planningDraft.aiSpecificGoalSuggestions,
                aiPrimaryGoalRecommendation: planningDraft.aiPrimaryGoalRecommendation,
                aiRecommendedGoalReason: planningDraft.aiRecommendedGoalReason,
                rmpVerificationTiers: planningDraft.rmpVerificationTiers,
                currentStep: 3,
                totalSteps: 7,
                onRequestQuickDirection: { handleQuickDirectionEntryRequest() },
                onBack: { planningFlowStep = .planningChat },
                onConfirm: { goal in
                    handleSetSpecificGoalConfirm(goal)
                }
            )
            .task(id: planningVagueWishFromChat()) {
                await loadSpecificGoalSuggestionsIfNeeded()
            }
        case .growthPath:
            TerritoryPlanningGrowthPathPage(
                verificationGoal: planningDraft.specificGoal,
                endpoint: planningDraft.endpoint,
                stageMap: planningDraft.positionStageMap,
                aiStages: planningDraft.aiPlanningStages,
                isLoadingStages: isRunningPositionEngine,
                currentStep: 4,
                totalSteps: 7,
                onBack: { planningFlowStep = .setSpecificGoal },
                onRegenerate: { handleGrowthPathRegenerate() },
                onConfirm: { handleGrowthPathConfirm() }
            )
            .task(id: planningStagesLoadKey()) {
                await runPositionEngineIfNeeded()
            }
        case .planningChat:
            TerritoryPlanningAIChatPage(
                territoryName: pendingPlanningTerritoryName,
                initialMessages: planningChatMessages,
                currentStep: 2,
                totalSteps: 7,
                onBack: { planningFlowStep = .chooseTerritory },
                onComplete: { messages, endpointSuggestions in
                    handlePlanningChatComplete(messages: messages, endpointSuggestions: endpointSuggestions)
                },
                onRequestDeepAnalysis: { handleResultClarificationDeepEntry() }
            )
            .onAppear(perform: clearPlanningFlowTransientInteractionBlocks)
        case .resultClarificationDeep:
            TerritoryPlanningResultClarificationDeepPage(
                territoryName: pendingPlanningTerritoryName,
                initialWish: planningInitialWishSnippet(),
                onBack: { planningFlowStep = .planningChat },
                onConfirmResult: { record in
                    handleResultClarificationDeepConfirm(record)
                }
            )
        case .quickDirection:
            TerritoryPlanningQuickDirectionPage(
                territoryName: pendingPlanningTerritoryName,
                endpointWish: planningVagueWishFromChat(),
                onBack: { planningFlowStep = .setSpecificGoal },
                onAdoptDirection: { record in
                    handleQuickDirectionAdopt(record)
                },
                onResultArchived: { record in
                    handleQuickDirectionResultArchived(record)
                }
            )
        case .locatePosition:
            ZStack {
                TerritoryPlanningLocatePositionPage(
                    territoryName: planningDraft.territoryName.isEmpty
                        ? pendingPlanningTerritoryName
                        : planningDraft.territoryName,
                    endpoint: planningDraft.endpoint,
                    aiStages: planningDraft.aiPlanningStages,
                    isLoadingStages: false,
                    initialStageId: planningDraft.planningStageId,
                    currentStep: 5,
                    totalSteps: 7,
                    specificGoal: planningDraft.specificGoal,
                    evidencePhaseLabel: planningDraft.evidencePhaseLabel,
                    evidenceSummary: planningDraft.positionEvidenceSummary,
                    onBack: { planningFlowStep = .growthPath },
                    onConfirm: { stageId, stageTitle in
                        handleLocatePositionConfirm(stageId: stageId, stageTitle: stageTitle)
                    },
                    onRequestAnalysis: {
                        handleLocatePositionAnalysisRequest()
                    }
                )

                if showPositionAnalysisChat {
                    TerritoryPlanningPositionAnalysisChatPage(
                        territoryName: planningDraft.territoryName.isEmpty
                            ? pendingPlanningTerritoryName
                            : planningDraft.territoryName,
                        specificGoal: planningDraft.specificGoal,
                        endpoint: planningDraft.endpoint,
                        stages: planningStagesForAnalysis(),
                        messages: $positionAnalysisMessages,
                        onBack: { showPositionAnalysisChat = false },
                        onConfirmStage: { stageId, stageTitle, evidencePhase, evidenceNote in
                            handlePositionAnalysisConfirm(
                                stageId: stageId,
                                stageTitle: stageTitle,
                                evidencePhase: evidencePhase,
                                evidenceNote: evidenceNote
                            )
                        }
                    )
                    .transition(.opacity.combined(with: .scale(scale: 0.98)))
                    .zIndex(2)
                }
            }
            .animation(.spring(response: 0.28, dampingFraction: 0.86), value: showPositionAnalysisChat)
        case .obstacle:
            TerritoryPlanningObstaclePage(
                territoryName: planningDraft.territoryName.isEmpty
                    ? pendingPlanningTerritoryName
                    : planningDraft.territoryName,
                endpoint: planningDraft.endpoint,
                aiStages: planningDraft.aiPlanningStages,
                currentStageTitle: planningDraft.planningStageTitle.isEmpty
                    ? planningDraft.currentProgress
                    : planningDraft.planningStageTitle,
                planningStageId: planningDraft.planningStageId,
                specificGoal: planningDraft.specificGoal,
                currentPositionLabel: planningDraft.evidencePhaseLabel,
                initialObstacleIds: planningDraft.obstacleOptionIds.isEmpty
                    ? Self.parsedObstacleOptionIds(planningDraft.obstacleOptionId)
                    : planningDraft.obstacleOptionIds,
                initialObstacleHint: planningDraft.biggestObstacle,
                aiRecommendedObstacleId: planningDraft.aiRecommendedObstacleId,
                aiObstacleReason: planningDraft.aiObstacleReason,
                isLoadingObstacleAI: isLoadingObstacleAI,
                currentStep: 6,
                totalSteps: 7,
                onBack: { planningFlowStep = .locatePosition },
                onConfirm: { optionId, title, detail in
                    handleObstacleConfirm(optionId: optionId, title: title, detail: detail)
                },
                onSkip: { handleObstacleSkip() },
                onPickHelp: { handleObstaclePickHelp() }
            )
            .task(id: obstacleStepLoadKey()) {
                await loadObstacleRecommendationIfNeeded()
            }
            .sheet(isPresented: $showObstacleAIHelpSheet) {
                obstacleAIHelpSheet
            }
        case .timeResources:
            TerritoryPlanningTimeResourcesPage(
                selectedOptionId: $planningDraft.timeResourceOptionId,
                customTimeDraft: $planningDraft.customDailyTime,
                actionResources: $planningDraft.actionResources,
                currentStep: 7,
                totalSteps: 7,
                onBack: { planningFlowStep = .obstacle },
                onConfirm: { handleTimeResourcesConfirm() }
            )
            .task(id: actionResourcesStepLoadKey()) {
                await loadActionResourcesRecommendationIfNeeded()
            }
        case .blueprintGenerating:
            TerritoryPlanningBlueprintGeneratingPage(
                onGenerate: { try await consumePendingBlueprintGeneration() },
                onContinue: { preview, rawJSON in
                    handleBlueprintGeneratingContinue(preview: preview, rawBlueprintPlanJSON: rawJSON)
                }
            )
        case .blueprintGenerated:
            if isProMember {
                TerritoryPlanningBlueprintGeneratedPage(
                    draft: planningDraft,
                    preview: generatedPlanningBlueprintPreview,
                    onBack: { planningFlowStep = .blueprintGenerating },
                    onReanalyze: { handleBlueprintGeneratedReanalyze() },
                    onGenerateVisualBlueprint: { _, _ in
                        try await handleBlueprintGeneratedVisualRouteAI()
                    }
                )
            } else {
                todayFirstGamePlanningPage
            }
        case .planningStatus:
            TerritoryPlanningStatusPage(
                territoryName: planningDraft.territoryName,
                endpoint: planningDraft.endpoint,
                draft: $planningDraft,
                onBack: { planningFlowStep = .blueprintGenerated },
                onConfirm: { handlePlanningStatusConfirm() }
            )
        }
    }

    private func handleChooseTerritoryStartPlanning(_ option: ChooseTerritoryOption, customName: String?) {
        let name: String
        if option.isCustom {
            let trimmed = (customName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                renameLimitGateKind = .emptyTerritoryName
                showRenameLimitAlert = true
                return
            }
            name = trimmed
        } else {
            name = option.title
        }
        pendingPlanningTerritoryName = name
        planningChatMessages = []
        planningAIEndpointSuggestions = []
        planningDraft.vagueWish = ""
        planningDraft.specificGoal = ""
        planningDraft.planningPath = ""
        planningDraft.quickDirection = nil
        planningDraft.resultClarificationDeep = nil
        planningDraft.evidencePhaseLabel = ""
        planningDraft.positionEvidenceSummary = ""
        planningDraft.aiSpecificGoalSuggestions = []
        planningDraft.aiPrimaryGoalRecommendation = ""
        planningDraft.aiRecommendedGoalReason = ""
        planningDraft.aiPathSuggestions = []
        planningDraft.aiPrimaryPathRecommendation = ""
        planningDraft.aiRecommendedPathReason = ""
        planningDraft.aiRecommendedObstacleId = ""
        planningDraft.aiObstacleReason = ""
        planningDraft.aiActionResourcesSummary = ""
        planningDraft.actionResourcesAIPrefilled = false
        endpointProofsLoadKey = ""
        obstacleAILoadKey = ""
        actionResourcesAILoadKey = ""
        specificGoalSuggestionsLoadKey = ""
        obstacleAIHelpText = ""
        showObstacleAIHelpSheet = false
        positionAnalysisMessages = []
        showPositionAnalysisChat = false
        generatedPlanningBlueprintPreview = nil
        generatedPlanningRawJSON = nil
        planningFlowStep = .planningChat
    }

    private func handlePlanningChatComplete(messages: [ExpeditionChatMessage], endpointSuggestions: [String]) {
        planningChatMessages = messages
        if let clarified = applicationIntent.extractedClarifiedResult(from: messages) {
            let northStar = clarified.title.trimmingCharacters(in: .whitespacesAndNewlines)
            let mainLine = clarified.mainLineForFlow.trimmingCharacters(in: .whitespacesAndNewlines)
            if !northStar.isEmpty {
                planningDraft.northStarResult = northStar
                RMPCoreBridge.hydrateAfterResultClarification(resultText: northStar, into: &planningDraft)
            }
            if !mainLine.isEmpty {
                planningDraft.vagueWish = mainLine
            }
        }
        if planningDraft.vagueWish.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let fallback = applicationIntent.extractedVagueWish(from: messages)
            if !fallback.isEmpty {
                planningDraft.vagueWish = fallback
            }
        }
        if planningDraft.rmpVerificationTiers == nil {
            planningDraft.aiSpecificGoalSuggestions = []
            planningDraft.aiPrimaryGoalRecommendation = ""
            planningDraft.aiRecommendedGoalReason = ""
            specificGoalSuggestionsLoadKey = ""
        }
        planningAIEndpointSuggestions = []
        planningFlowStep = .setSpecificGoal
    }

    private func planningInitialWishSnippet() -> String {
        if let clarified = applicationIntent.extractedClarifiedResult(from: planningChatMessages) {
            let flow = clarified.mainLineForFlow
            if !flow.isEmpty { return flow }
        }
        return planningChatMessages
            .filter { $0.role == "user" }
            .map { $0.content.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty } ?? planningDraft.vagueWish
    }

    private func handleResultClarificationDeepEntry() {
        if applicationIntent.isProMember {
            planningFlowStep = .resultClarificationDeep
        } else {
            showProResultClarificationDeepSheet = true
        }
    }

    private func handleResultClarificationDeepConfirm(_ record: ResultClarificationDeepRecord) {
        planningDraft.resultClarificationDeep = record
        let trueResult = record.trueResult.trimmingCharacters(in: .whitespacesAndNewlines)
        let surface = record.surfaceGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        let title = !trueResult.isEmpty ? trueResult : surface
        guard !title.isEmpty else { return }

        planningDraft.vagueWish = title
        RMPCoreBridge.hydrateAfterResultClarification(resultText: title, into: &planningDraft)
        let clarified = ApplicationClarifiedResult(
            title: title,
            subtitle: record.deepMotivation,
            motivation: record.deepMotivation,
            isAbstract: false
        )
        planningChatMessages = applicationIntent.clarificationCompletionMessages(
            history: record.chatMessages,
            clarifiedResult: clarified
        )
        persistDirectionAnalysesToPendingSource(chatMessages: planningChatMessages)
        planningFlowStep = .setSpecificGoal
    }

    private func handleSetSpecificGoalConfirm(_ goal: String) {
        let trimmed = goal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        planningDraft.specificGoal = trimmed
        planningDraft.planningPath = ""
        planningDraft.aiPathSuggestions = []
        planningDraft.aiPrimaryPathRecommendation = ""
        planningDraft.aiRecommendedPathReason = ""
        planningDraft.aiPlanningStages = []
        planningDraft.aiPlanningStagesEndpointKey = ""
        planningDraft.positionStageMap = nil
        planningDraft.positionAssessment = nil
        planningDraft.positionEvidence = []
        if var quick = planningDraft.quickDirection {
            quick.recommendedDirection = trimmed
            if quick.currentState.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                quick.currentState = planningVagueWishFromChat()
            }
            planningDraft.quickDirection = quick
        } else {
            planningDraft.quickDirection = QuickDirectionRecord(
                currentState: planningVagueWishFromChat(),
                recommendedDirection: trimmed
            )
        }
        RMPCoreBridge.refreshAfterVerificationConfirmed(verificationGoal: trimmed, into: &planningDraft)
        applyPlanningEndpoint(resolveDefaultEndpoint())
        planningFlowStep = .growthPath
    }

    private func handleGrowthPathConfirm() {
        planningFlowStep = .locatePosition
    }

    private func handleGrowthPathRegenerate() {
        planningDraft.positionStageMap = nil
        planningDraft.positionAssessment = nil
        planningDraft.positionEvidence = []
        planningDraft.aiPlanningStages = []
        planningDraft.aiPlanningStagesEndpointKey = ""
        planningDraft.evidencePhaseLabel = ""
        planningDraft.positionEvidenceSummary = ""
        positionAnalysisMessages = []
        showPositionAnalysisChat = false
        Task {
            await runPositionEngineIfNeeded()
        }
    }

    private func handleQuickDirectionEntryRequest() {
        planningFlowStep = .quickDirection
    }

    /// 报告生成后立即存档：写入规划草稿 + 待创建领地快照（Pro 仅控制是否可查看完整报告）。
    private func handleQuickDirectionResultArchived(_ record: QuickDirectionRecord) {
        planningDraft.quickDirection = record
        planningDraft.currentProgress = record.currentState
        planningDraft.biggestObstacle = record.biggestObstacle
        let focused = record.recommendedDirection.trimmingCharacters(in: .whitespacesAndNewlines)
        if !focused.isEmpty {
            planningDraft.specificGoal = focused
        }
        persistDirectionAnalysesToPendingSource(quickDirection: record, chatMessages: record.chatMessages)
    }

    private func handleQuickDirectionAdopt(_ record: QuickDirectionRecord) {
        planningDraft.quickDirection = record
        planningDraft.currentProgress = record.currentState
        planningDraft.biggestObstacle = record.biggestObstacle
        let focused = record.recommendedDirection.trimmingCharacters(in: .whitespacesAndNewlines)
        if !focused.isEmpty {
            planningDraft.specificGoal = focused
        }
        endpointProofsLoadKey = ""
        planningAIEndpointSuggestions = []
        persistDirectionAnalysesToPendingSource(quickDirection: record, chatMessages: record.chatMessages)
        planningFlowStep = .setSpecificGoal
    }

    private func endpointSuggestionsFromQuickDirection(_ record: QuickDirectionRecord) -> [String] {
        let endpointHint = record.ninetyDayGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !endpointHint.isEmpty else { return [] }

        let specificGoal = record.recommendedDirection.trimmingCharacters(in: .whitespacesAndNewlines)
        if applicationIntent.isInvalidCompletionProof(endpointHint, specificGoal: specificGoal) {
            return []
        }

        let reason = record.recommendedReasons.first ?? "证明具体目标已完成"
        let context = specificGoal.isEmpty ? "AI目标聚焦" : "证明「\(specificGoal)」完成"
        return [
            "\(endpointHint)｜适合：\(context)｜成功标准：\(endpointHint)｜推荐理由：\(reason)"
        ]
    }

    @MainActor
    private func loadCompletionProofsIfNeeded() async {
        let goal = planningDraft.specificGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !goal.isEmpty else { return }

        let territory = planningDraft.territoryName.isEmpty
            ? pendingPlanningTerritoryName
            : planningDraft.territoryName
        let loadKey = "\(territory)|\(goal)"
        if endpointProofsLoadKey == loadKey, !planningAIEndpointSuggestions.isEmpty {
            return
        }

        if let quick = planningDraft.quickDirection {
            let fromQuick = endpointSuggestionsFromQuickDirection(quick)
            if !fromQuick.isEmpty {
                planningAIEndpointSuggestions = fromQuick
                endpointProofsLoadKey = loadKey
                return
            }
        }

        isLoadingEndpointProofs = true
        defer { isLoadingEndpointProofs = false }

        let vague = planningVagueWishFromChat()
        let context = planningAIContext(upToStep: 3)
        let aiItems = (try? await applicationIntent.generateCompletionProofs(
            territoryName: territory,
            specificGoal: goal,
            vagueWish: vague,
            planningContext: context,
            source: "BlueprintExpeditionLivePage.endpointProofs"
        )) ?? applicationIntent.localCompletionProofSuggestions(
            specificGoal: goal,
            vagueWish: vague,
            territoryName: territory
        )

        if planningDraft.specificGoal.trimmingCharacters(in: .whitespacesAndNewlines) == goal {
            planningAIEndpointSuggestions = aiItems
            endpointProofsLoadKey = loadKey
        }
    }

    private func parseEndpointSuggestionTitle(_ item: String) -> String {
        item.components(separatedBy: "｜").first?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            ?? item.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// 跳过「设定终点」页时，根据具体目标与 AI 候选自动推断完成证明。
    private func resolveDefaultEndpoint() -> String {
        let goal = planningDraft.specificGoal.trimmingCharacters(in: .whitespacesAndNewlines)

        if let quick = planningDraft.quickDirection {
            let hint = quick.ninetyDayGoal.trimmingCharacters(in: .whitespacesAndNewlines)
            if !hint.isEmpty,
               !applicationIntent.isInvalidCompletionProof(hint, specificGoal: goal) {
                return hint
            }
        }

        if let first = planningAIEndpointSuggestions.first {
            let title = parseEndpointSuggestionTitle(first)
            if !title.isEmpty,
               !applicationIntent.isInvalidCompletionProof(title, specificGoal: goal) {
                return title
            }
        }

        let territory = planningDraft.territoryName.isEmpty
            ? pendingPlanningTerritoryName
            : planningDraft.territoryName
        let vague = planningVagueWishFromChat()
        let local = applicationIntent.localCompletionProofSuggestions(
            specificGoal: goal,
            vagueWish: vague,
            territoryName: territory
        )
        if let first = local.first {
            let title = parseEndpointSuggestionTitle(first)
            if !title.isEmpty { return title }
        }

        return goal
    }

    private func applyPlanningEndpoint(_ endpoint: String) {
        let trimmedEndpoint = endpoint.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedEndpoint.isEmpty else { return }
        let territory = pendingPlanningTerritoryName
        planningDraft.territoryName = territory
        if planningDraft.endpoint != trimmedEndpoint {
            planningDraft.aiPlanningStages = applicationIntent.localPlanningStages(
                territoryName: territory,
                endpoint: trimmedEndpoint,
                specificGoal: planningDraft.specificGoal
            )
            planningDraft.aiPlanningStagesEndpointKey = ""
            positionAnalysisMessages = []
            showPositionAnalysisChat = false
        }
        planningDraft.endpoint = trimmedEndpoint
        planningDraft.evidencePhaseLabel = ""
        planningDraft.positionEvidenceSummary = ""
        planningDraft.planningStageId = 2
        planningDraft.planningStageTitle = ""
    }

    /// 结果澄清模块写入聊天 token 的【清晰结果】，验证目标等后续步骤的唯一主线依据。
    private func planningClarifiedMainLineFromChat() -> String {
        if let clarified = applicationIntent.extractedClarifiedResult(from: planningChatMessages) {
            let flow = clarified.mainLineForFlow.trimmingCharacters(in: .whitespacesAndNewlines)
            if !flow.isEmpty { return flow }
        }
        let fromDraft = planningDraft.vagueWish.trimmingCharacters(in: .whitespacesAndNewlines)
        if !fromDraft.isEmpty { return fromDraft }
        if let vague = planningDraft.quickDirection?.currentState
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !vague.isEmpty {
            return vague
        }
        return applicationIntent.extractedVagueWish(from: planningChatMessages)
    }

    private func planningResultCategoryFromChat() -> String {
        if let clarified = applicationIntent.extractedClarifiedResult(from: planningChatMessages) {
            let fromToken = clarified.currentCategory.trimmingCharacters(in: .whitespacesAndNewlines)
            if !fromToken.isEmpty { return fromToken }
        }
        let mainLine = planningClarifiedMainLineFromChat()
        guard !mainLine.isEmpty else { return "" }
        return ResultClarificationClarifyTree.detectCategory(for: mainLine) ?? ""
    }

    private func planningVagueWishFromChat() -> String {
        planningClarifiedMainLineFromChat()
    }

    /// 将 AI 目标聚焦写入待创建领地的蓝图快照，便于中途退出后仍可保留。
    private func persistDirectionAnalysesToPendingSource(
        quickDirection: QuickDirectionRecord? = nil,
        deepDiagnosis: DeepDiagnosisRecord? = nil,
        chatMessages: [ExpeditionChatMessage]? = nil
    ) {
        guard let source = pendingCreateSource else { return }
        if let quick = quickDirection, let json = quick.encodedJSON() {
            applicationIntent.scheduleUpdateExpeditionQuickDirection(json, for: source)
        }
        if let deep = deepDiagnosis, let json = deep.encodedJSON() {
            applicationIntent.scheduleUpdateExpeditionDiagnosis(json, for: source)
        }
        if let chat = chatMessages, !chat.isEmpty {
            applicationIntent.scheduleReplaceExpeditionChat(chat, for: source)
        }
    }

    @MainActor
    private func runPositionEngineIfNeeded() async {
        prefillPlanningStagesFromRMPCoreIfNeeded()

        let verificationGoal = planningDraft.specificGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        let endpoint = planningDraft.endpoint.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !verificationGoal.isEmpty || !endpoint.isEmpty else { return }

        let goal = verificationGoal.isEmpty ? endpoint : verificationGoal
        let fingerprint = PositionEngineFingerprint.make(for: goal, completionProof: endpoint)
        if planningDraft.positionStageMap?.goalFingerprint == fingerprint,
           planningDraft.positionAssessment != nil,
           !planningDraft.aiPlanningStages.isEmpty {
            syncLegacyPositionFieldsFromAssessment()
            return
        }

        isRunningPositionEngine = true
        defer { isRunningPositionEngine = false }

        let context = makePositionEngineContext(userEvidenceStatements: [])
        let result = await PositionEngine.run(context: context, draft: planningDraft)
        PositionEngine.apply(to: &planningDraft, result: result)
    }

    private func makePositionEngineContext(userEvidenceStatements: [String]) -> PositionEngine.Context {
        let specificGoal = planningDraft.specificGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        let endpoint = planningDraft.endpoint.trimmingCharacters(in: .whitespacesAndNewlines)
        return PositionEngine.Context(
            verificationGoal: specificGoal.isEmpty ? endpoint : specificGoal,
            completionProof: endpoint,
            northStar: planningNorthStarFromChat(),
            mainLine: planningVagueWishFromChat(),
            territoryName: planningDraft.territoryName.isEmpty
                ? pendingPlanningTerritoryName
                : planningDraft.territoryName,
            quickDirection: planningDraft.quickDirection,
            chatMessages: planningChatMessages,
            userEvidenceStatements: userEvidenceStatements
        )
    }

    private func syncLegacyPositionFieldsFromAssessment() {
        guard let stageMap = planningDraft.positionStageMap,
              let assessment = planningDraft.positionAssessment else { return }
        let gateFailures = PositionStageMapValidator.passesOutputGate(
            assessment,
            stageMap: stageMap,
            evidence: planningDraft.positionEvidence
        )
        let result = PositionEngine.Result(
            stageMap: stageMap,
            evidence: planningDraft.positionEvidence,
            assessment: assessment,
            gateFailures: gateFailures
        )
        PositionEngine.apply(to: &planningDraft, result: result)
    }

    @MainActor
    private func appendPositionEvidenceAndReassess(_ statements: [String]) async {
        let context = makePositionEngineContext(userEvidenceStatements: statements)
        let result = await PositionEngine.run(context: context, draft: planningDraft)
        PositionEngine.apply(to: &planningDraft, result: result)
    }

    private func planningStagesLoadKey() -> String {
        [
            planningDraft.endpoint,
            planningDraft.specificGoal,
        ].joined(separator: "|")
    }

    private func prefillPlanningStagesFromRMPCoreIfNeeded() {
        guard planningDraft.aiPlanningStages.isEmpty,
              let blueprint = planningDraft.rmpBlueprint else { return }
        let stages = RMPCorePlanningStages.personalizedStages(from: blueprint)
        guard !stages.isEmpty else { return }
        planningDraft.aiPlanningStages = stages
        planningDraft.aiPlanningStagesEndpointKey = planningStagesLoadKey()
    }

    private func handleLocatePositionConfirm(stageId: Int, stageTitle: String) {
        planningDraft.planningStageId = stageId
        planningDraft.planningStageTitle = stageTitle
        planningDraft.currentProgress = stageTitle
        planningFlowStep = .obstacle
    }

    private func handleLocatePositionAnalysisRequest() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        if positionAnalysisMessages.isEmpty {
            positionAnalysisMessages = [
                ExpeditionChatMessage(
                    role: "assistant",
                    content: applicationIntent.positionAnalysisOpeningMessage(
                        specificGoal: planningDraft.specificGoal,
                        endpoint: planningDraft.endpoint,
                        stages: planningStagesForAnalysis()
                    )
                )
            ]
        }
        showPositionAnalysisChat = true
    }

    private func handlePositionAnalysisConfirm(
        stageId: Int,
        stageTitle: String,
        evidencePhase: String,
        evidenceNote: String
    ) {
        showPositionAnalysisChat = false
        planningDraft.planningStageId = stageId
        planningDraft.planningStageTitle = stageTitle
        planningDraft.currentProgress = stageTitle
        planningDraft.evidencePhaseLabel = evidencePhase
        let note = evidenceNote.trimmingCharacters(in: .whitespacesAndNewlines)
        if note.isEmpty {
            planningDraft.positionEvidenceSummary = stageTitle
        } else {
            planningDraft.positionEvidenceSummary = evidencePhase.isEmpty ? note : "\(evidencePhase)，\(note)"
        }
        planningFlowStep = .obstacle
    }

    private func planningStagesForAnalysis() -> [TerritoryPlanningPersonalizedStage] {
        TerritoryPlanningPathPersonalizer.stages(
            territoryName: planningDraft.territoryName.isEmpty
                ? pendingPlanningTerritoryName
                : planningDraft.territoryName,
            endpoint: planningDraft.endpoint,
            aiStages: planningDraft.aiPlanningStages
        )
    }

    private static func parsedObstacleOptionIds(_ raw: String) -> [String] {
        raw.split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && $0 != "custom" }
    }

    private func handleObstacleConfirm(optionId: String, title: String, detail: String) {
        let ids = optionId
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && $0 != "custom" }
        planningDraft.obstacleOptionIds = ids
        planningDraft.obstacleOptionId = ids.first ?? optionId
        planningDraft.biggestObstacle = title
        planningDraft.obstacleDetail = detail
        planningFlowStep = .timeResources
    }

    private func handleObstacleSkip() {
        Task { @MainActor in
            await loadActionResourcesRecommendationIfNeeded()
            startPendingBlueprintGeneration()
            planningFlowStep = .blueprintGenerating
        }
    }

    private func handleTimeResourcesConfirm() {
        let dailyLabel = TerritoryPlanningResourceChoice.resolvedLabel(
            optionId: planningDraft.timeResourceOptionId,
            customNote: planningDraft.customDailyTime,
            catalog: TerritoryPlanningActionResources.dailyTimeCatalog
        )
        planningDraft.dailyTime = dailyLabel
        if planningDraft.timeResourceOptionId == "custom" {
            planningDraft.customDailyTime = dailyLabel
        }
        startPendingBlueprintGeneration()
        planningFlowStep = .blueprintGenerating
    }

    private func startPendingBlueprintGeneration() {
        pendingBlueprintGeneration?.cancel()
        pendingBlueprintGeneration = Task {
            try await generateBlueprintPlanFromPlanningDraft()
        }
    }

    private func consumePendingBlueprintGeneration() async throws -> BlueprintPlanGenerationResult {
        if let pending = pendingBlueprintGeneration {
            defer { pendingBlueprintGeneration = nil }
            return try await pending.value
        }
        return try await generateBlueprintPlanFromPlanningDraft()
    }

    private func generateBlueprintPlanFromPlanningDraft(requiresAI: Bool = false) async throws -> BlueprintPlanGenerationResult {
        let priorConversation = planningChatMessages
            .map { "\($0.role)：\($0.content)" }
        let input = TerritoryPlanningBlueprintInputBuilder.makeInput(
            draft: planningDraft,
            chatMessages: planningChatMessages,
            priorConversation: priorConversation,
            endpointSuggestions: planningAIEndpointSuggestions
        )
        return try await applicationIntent.generateBlueprintPlan(
            input: input,
            requiresAI: requiresAI,
            source: "BlueprintExpeditionLivePage.blueprintPlan"
        )
    }

    private func handleBlueprintGeneratingContinue(
        preview: TerritoryPlanningBlueprintPreview,
        rawBlueprintPlanJSON: String?
    ) {
        if let raw = rawBlueprintPlanJSON?.data(using: .utf8),
           let plan = try? JSONDecoder().decode(BlueprintPlanPayload.self, from: raw) {
            generatedPlanningBlueprintPreview = TerritoryPlanningBlueprintPreview.from(
                plan: plan,
                draft: planningDraft
            )
        } else {
            generatedPlanningBlueprintPreview = preview.enriched(with: planningDraft)
        }
        generatedPlanningRawJSON = rawBlueprintPlanJSON
        planningFlowStep = .blueprintGenerated
    }

    private func handleBlueprintGeneratedReanalyze() {
        generatedPlanningBlueprintPreview = nil
        generatedPlanningRawJSON = nil
        startPendingBlueprintGeneration()
        planningFlowStep = .blueprintGenerating
    }

    private func handleBlueprintGeneratedVisualRouteAI() async throws {
        let result = try await generateBlueprintPlanFromPlanningDraft(requiresAI: true)
        let aiPreview = TerritoryPlanningBlueprintPreview.from(
            plan: result.plan,
            draft: planningDraft
        )
        generatedPlanningBlueprintPreview = aiPreview
        generatedPlanningRawJSON = result.rawJSON
        handleBlueprintGeneratedConfirm(
            preview: aiPreview,
            rawBlueprintPlanJSON: result.rawJSON
        )
    }

    private func handleBlueprintGeneratedConfirm(
        preview: TerritoryPlanningBlueprintPreview,
        rawBlueprintPlanJSON: String? = nil
    ) {
        commitCreateTerritoryFromPlanningDraft(
            blueprintPreview: preview,
            rawBlueprintPlanJSON: rawBlueprintPlanJSON
        )
        completePlanningFlowPresentation()
    }

    private func handleObstaclePickHelp() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        if !obstacleAIHelpText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            showObstacleAIHelpSheet = true
            return
        }
        Task { @MainActor in
            isLoadingObstacleAI = true
            defer { isLoadingObstacleAI = false }
            let territory = planningDraft.territoryName.isEmpty
                ? pendingPlanningTerritoryName
                : planningDraft.territoryName
            let candidates = TerritoryPlanningPathPersonalizer.obstacles(
                territoryName: territory,
                endpoint: planningDraft.endpoint,
                specificGoal: planningDraft.specificGoal
            )
            let execution = await applicationIntent.explainObstacleChoice(
                planningContext: planningAIContext(upToStep: 5),
                candidateOptions: candidates,
                source: "BlueprintExpeditionLivePage.obstacleExplanation"
            )
            switch execution {
            case .success(let value):
                applicationAIErrorText = ""
                obstacleAIHelpText = value
            case .failure(let error):
                applicationAIErrorText = applicationIntent.operationViewState.errorMessage ?? error.userMessage
                obstacleAIHelpText = error.userMessage
            }
            showObstacleAIHelpSheet = true
        }
    }

    private var obstacleAIHelpSheet: some View {
        NavigationStack {
            ScrollView {
                Text(obstacleAIHelpText)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
            }
            .navigationTitle("AI 帮你选障碍")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("知道了") { showObstacleAIHelpSheet = false }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func planningAIContext(upToStep: Int) -> String {
        TerritoryPlanningContextBuilder.makePromptContext(
            draft: planningDraft,
            chatMessages: planningChatMessages,
            endpointSuggestions: planningAIEndpointSuggestions,
            upToStep: upToStep
        )
    }

    private func obstacleStepLoadKey() -> String {
        [
            planningDraft.specificGoal,
            planningDraft.endpoint,
            planningDraft.evidencePhaseLabel,
            String(planningDraft.planningStageId),
        ].joined(separator: "|")
    }

    private func actionResourcesStepLoadKey() -> String {
        [
            planningDraft.obstacleOptionId,
            planningDraft.biggestObstacle,
            planningDraft.evidencePhaseLabel,
        ].joined(separator: "|")
    }

    @MainActor
    private func loadSpecificGoalSuggestionsIfNeeded() async {
        let wish = planningVagueWishFromChat()
        guard !wish.isEmpty else { return }
        let northStar = planningNorthStarFromChat()
        let supplement = planningDirectionSupplementFromChat()
        let loadKey = "\(pendingPlanningTerritoryName)|\(wish)|\(northStar)|\(planningResultCategoryFromChat())"

        if let tiers = planningDraft.rmpVerificationTiers {
            planningDraft.aiSpecificGoalSuggestions = [
                tiers.conservative,
                tiers.standard,
                tiers.aggressive,
            ]
            planningDraft.aiPrimaryGoalRecommendation = tiers.standard
            planningDraft.aiRecommendedGoalReason = tiers.whyReasons.joined(separator: "；")
            specificGoalSuggestionsLoadKey = loadKey
            return
        }

        if specificGoalSuggestionsLoadKey == loadKey,
           !planningDraft.aiSpecificGoalSuggestions.isEmpty,
           !planningDraft.aiPrimaryGoalRecommendation.isEmpty {
            return
        }
        if !planningDraft.specificGoal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           !planningDraft.aiSpecificGoalSuggestions.isEmpty {
            return
        }

        let execution = await applicationIntent.suggestGoalConfirmation(
            planningContext: planningAIContext(upToStep: 2),
            territoryName: pendingPlanningTerritoryName,
            vagueWish: wish,
            northStar: northStar,
            supplement: supplement,
            resultCategory: planningResultCategoryFromChat(),
            source: "BlueprintExpeditionLivePage.goalConfirmation"
        )
        let result: ApplicationGoalConfirmationResult
        switch execution {
        case .success(let value):
            applicationAIErrorText = ""
            result = value
        case .failure(let error):
            applicationAIErrorText = applicationIntent.operationViewState.errorMessage ?? error.userMessage
            return
        }
        guard planningVagueWishFromChat() == wish else { return }
        planningDraft.aiSpecificGoalSuggestions = result.goalCandidates
        planningDraft.aiPrimaryGoalRecommendation = result.primaryRecommendation
        planningDraft.aiRecommendedGoalReason = result.recommendedReason
        specificGoalSuggestionsLoadKey = loadKey
    }

    private func planningNorthStarFromChat() -> String {
        let fromDraft = planningDraft.northStarResult.trimmingCharacters(in: .whitespacesAndNewlines)
        if !fromDraft.isEmpty { return fromDraft }

        return applicationIntent.extractedClarifiedResult(from: planningChatMessages)?
            .title
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    private func planningDirectionSupplementFromChat() -> String {
        guard let clarified = applicationIntent.extractedClarifiedResult(from: planningChatMessages) else {
            return ""
        }
        var parts: [String] = []
        let deferList = clarified.deferList.trimmingCharacters(in: .whitespacesAndNewlines)
        let conclusion = clarified.motivation.trimmingCharacters(in: .whitespacesAndNewlines)
        if !deferList.isEmpty { parts.append("放弃清单：\(deferList)") }
        if !conclusion.isEmpty { parts.append("定向结论：\(conclusion)") }
        return parts.joined(separator: "；")
    }

    @MainActor
    private func loadObstacleRecommendationIfNeeded() async {
        let loadKey = obstacleStepLoadKey()
        if obstacleAILoadKey == loadKey,
           !planningDraft.aiRecommendedObstacleId.isEmpty {
            return
        }

        isLoadingObstacleAI = true
        defer { isLoadingObstacleAI = false }

        let territory = planningDraft.territoryName.isEmpty
            ? pendingPlanningTerritoryName
            : planningDraft.territoryName
        let candidates = TerritoryPlanningPathPersonalizer.obstacles(
            territoryName: territory,
            endpoint: planningDraft.endpoint,
            specificGoal: planningDraft.specificGoal
        )
        let execution = await applicationIntent.recommendObstacle(
            planningContext: planningAIContext(upToStep: 5),
            candidateOptions: candidates,
            source: "BlueprintExpeditionLivePage.obstacleRecommendation"
        )
        let recommendation: ApplicationObstacleRecommendation
        switch execution {
        case .success(let value):
            applicationAIErrorText = ""
            recommendation = value
        case .failure(let error):
            applicationAIErrorText = applicationIntent.operationViewState.errorMessage ?? error.userMessage
            return
        }
        guard obstacleStepLoadKey() == loadKey else { return }

        planningDraft.aiRecommendedObstacleId = recommendation.recommendedId
        planningDraft.aiObstacleReason = recommendation.reason
        obstacleAILoadKey = loadKey

        if planningDraft.obstacleOptionId == "inconsistent_progress"
            || planningDraft.obstacleOptionId.isEmpty {
            planningDraft.obstacleOptionId = recommendation.recommendedId
            planningDraft.obstacleOptionIds = [recommendation.recommendedId]
        }
        if planningDraft.biggestObstacle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            planningDraft.biggestObstacle = recommendation.title
        }
    }

    @MainActor
    private func loadActionResourcesRecommendationIfNeeded() async {
        let loadKey = actionResourcesStepLoadKey()
        if actionResourcesAILoadKey == loadKey, planningDraft.actionResourcesAIPrefilled {
            return
        }

        isLoadingActionResourcesAI = true
        defer { isLoadingActionResourcesAI = false }

        let execution = await applicationIntent.recommendActionResources(
            planningContext: planningAIContext(upToStep: 6),
            source: "BlueprintExpeditionLivePage.actionResources"
        )
        let recommendation: ApplicationActionResourcesRecommendation
        switch execution {
        case .success(let value):
            applicationAIErrorText = ""
            recommendation = value
        case .failure(let error):
            applicationAIErrorText = applicationIntent.operationViewState.errorMessage ?? error.userMessage
            return
        }
        guard actionResourcesStepLoadKey() == loadKey else { return }

        applyActionResourcesRecommendation(recommendation)
        actionResourcesAILoadKey = loadKey
    }

    private func applyActionResourcesRecommendation(
        _ recommendation: ApplicationActionResourcesRecommendation
    ) {
        guard !planningDraft.actionResourcesAIPrefilled else { return }

        planningDraft.timeResourceOptionId = recommendation.dailyTimeOptionId
        if !recommendation.weeklyDaysOptionId.isEmpty {
            planningDraft.actionResources.weeklyDaysOptionId = recommendation.weeklyDaysOptionId
        }
        if !recommendation.budgetOptionId.isEmpty {
            planningDraft.actionResources.budgetOptionId = recommendation.budgetOptionId
        }
        if !recommendation.helpOptionId.isEmpty {
            planningDraft.actionResources.helpOptionId = recommendation.helpOptionId
        }
        if !recommendation.assetsOptionId.isEmpty {
            planningDraft.actionResources.assetsOptionId = recommendation.assetsOptionId
        }
        if !recommendation.assetsNote.isEmpty {
            planningDraft.actionResources.assetsNote = recommendation.assetsNote
            if recommendation.assetsOptionId == "custom" {
                planningDraft.actionResources.assetsOptionId = "custom"
            }
        }
        if !recommendation.deadlineNote.isEmpty {
            planningDraft.actionResources.deadlineNote = recommendation.deadlineNote
        }
        planningDraft.aiActionResourcesSummary = recommendation.summary
        planningDraft.actionResourcesAIPrefilled = true
    }

    private func handlePlanningStatusConfirm() {
        guard planningDraft.isStatusStepReady else { return }
        commitCreateTerritoryFromPlanningDraft(
            blueprintPreview: TerritoryPlanningBlueprintPreview.from(draft: planningDraft)
        )
        completePlanningFlowPresentation()
    }

    private func commitCreateTerritoryFromPlanningDraft(
        blueprintPreview: TerritoryPlanningBlueprintPreview? = nil,
        rawBlueprintPlanJSON: String? = nil
    ) {
        let name = planningDraft.territoryName.trimmingCharacters(in: .whitespacesAndNewlines)
        let endpoint = planningDraft.endpoint.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, !endpoint.isEmpty else { return }
        guard let source = pendingCreateSource else { return }

        markTerritoryCreated(source)
        applicationIntent.scheduleExpeditionDisplayName(name, for: source)
        if !planningChatMessages.isEmpty {
            applicationIntent.scheduleReplaceExpeditionChat(planningChatMessages, for: source)
        }
        if let rawBlueprintPlanJSON {
            applicationIntent.scheduleUpdateExpeditionRawPlan(rawBlueprintPlanJSON, for: source)
        }
        persistDirectionAnalysesToPendingSource(
            quickDirection: planningDraft.quickDirection,
            deepDiagnosis: planningDraft.deepDiagnosis,
            chatMessages: planningChatMessages.isEmpty ? nil : planningChatMessages
        )

        let progress = planningDraft.currentProgress.trimmingCharacters(in: .whitespacesAndNewlines)
        let past = planningDraft.pastFailure.trimmingCharacters(in: .whitespacesAndNewlines)
        let whyLine = past.isEmpty ? progress : "\(progress)\n过往放弃：\(past)"
        applicationIntent.scheduleUpdateGoalResearchContext(
            dailyTimeInvestment: planningDraft.dailyTime,
            biggestObstacle: planningDraft.biggestObstacle,
            whyWantToComplete: whyLine,
            ultimateGoal: endpoint,
            for: source
        )

        let preview = blueprintPreview ?? TerritoryPlanningBlueprintPreview.from(draft: planningDraft)
        if TerritoryPlanningBlueprintBridge.hasSyncableBlueprint(preview) {
            applicationIntent.scheduleApplyExpeditionPreview(
                preview,
                ultimateGoal: endpoint,
                for: source
            )
        } else {
            applicationIntent.scheduleUpdateExpeditionPlan(ultimateGoal: endpoint, milestones: [], for: source)
        }

        pendingCreateSource = nil
        if !TerritoryPlanningBlueprintBridge.hasSyncableBlueprint(preview) {
            territoryNeedsPlanningChat = source
        }
        playTerritoryCreateCelebration(source: source)
    }

    private func playTerritoryCreateCelebration(source: TaskItemSource) {
        if let pageIndex = pageIndex(for: source) {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                mapScrollPage = pageIndex
            }
        }
        animatingSourceID = source.rawValue
        spawnEffectPhase = false
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        playTerritorySpawnSFX()
        withAnimation(.easeOut(duration: 0.08)) {
            landingJoltOffset = CGSize(width: 0, height: 8)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            withAnimation(.spring(response: 0.24, dampingFraction: 0.55)) {
                landingJoltOffset = .zero
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.02) {
            withAnimation(.easeOut(duration: 0.55)) {
                spawnEffectPhase = true
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) {
            withAnimation(.easeOut(duration: 0.2)) {
                if animatingSourceID == source.rawValue {
                    animatingSourceID = nil
                }
            }
        }
    }
}

private struct BlueprintTerritoryRenameSheet: View {
    let source: TaskItemSource
    let initialName: String
    let usedCount: Int
    let maxCount: Int
    let onSave: (String?) -> Void
    let onCancel: () -> Void

    @State private var draft: String

    init(
        source: TaskItemSource,
        initialName: String,
        usedCount: Int,
        maxCount: Int,
        onSave: @escaping (String?) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.source = source
        self.initialName = initialName
        self.usedCount = usedCount
        self.maxCount = maxCount
        self.onSave = onSave
        self.onCancel = onCancel
        _draft = State(initialValue: initialName)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("领地名称", text: $draft)
                } footer: {
                    Text("每月仅可修改 \(maxCount) 次名称，您已经使用 \(usedCount) 次。保存本次后将变为 \(min(usedCount + 1, maxCount)) 次。留空则恢复默认名称「\(source.rawValue)」。")
                }
            }
            .navigationTitle("重命名领地")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消", action: onCancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let t = draft.trimmingCharacters(in: .whitespacesAndNewlines)
                        onSave(t.isEmpty ? nil : t)
                    }
                }
            }
        }
    }
}

private struct ExpeditionPlanningChatSheet: View {
    let source: TaskItemSource
    @Environment(\.applicationIntent) private var applicationIntent
    @Environment(\.dismiss) private var dismiss

    @State private var input = ""
    @State private var isSending = false
    @State private var isExtracting = false
    @State private var applicationAIErrorText = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        if applicationIntent.expeditionSnapshot(for: source).chatMessages.isEmpty {
                            Text("功能范围：厘清本领地的终极目标与路径里程碑。整理完成后，才能进入「生成关卡」。不会直接生成模板关卡。")
                                .font(.system(size: 14))
                                .foregroundStyle(.secondary)
                                .padding(.vertical, 8)
                        }
                        ForEach(applicationIntent.expeditionSnapshot(for: source).chatMessages) { m in
                            HStack(alignment: .top) {
                                if m.role == "user" { Spacer(minLength: 48) }
                                Text(m.content)
                                    .font(.system(size: 15))
                                    .padding(10)
                                    .background(m.role == "user" ? Color.blue.opacity(0.16) : Color(UIColor.secondarySystemBackground))
                                    .cornerRadius(12)
                                if m.role != "user" { Spacer(minLength: 48) }
                            }
                        }
                    }
                    .padding()
                }
                Divider()
                HStack(alignment: .bottom, spacing: 10) {
                    TextField("输入你的想法…", text: $input, axis: .vertical)
                        .lineLimit(1 ... 5)
                        .textFieldStyle(.roundedBorder)
                        .keyboardType(.default)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .submitLabel(.send)
                        .onSubmit {
                            Task { await send() }
                        }
                    Button(action: { Task { await send() } }) {
                        Group {
                            if isSending { ProgressView() }
                            else { Text("发送") }
                        }
                        .frame(minWidth: 52)
                    }
                    .disabled(isSending || input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .padding()
            }
            .navigationTitle("AI 规划对话")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("整理为路径") {
                        Task { await extractPlan() }
                    }
                    .disabled(isExtracting || applicationIntent.expeditionSnapshot(for: source).chatMessages.isEmpty)
                }
            }
        }
    }

    private func send() async {
        let line = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !line.isEmpty else { return }
        isSending = true
        defer { isSending = false }
        let hist = applicationIntent.expeditionSnapshot(for: source).chatMessages
        let execution = await applicationIntent.expeditionPlanningReply(
            userLine: line,
            history: hist,
            source: "ExpeditionPlanningChatSheet.reply"
        )
        let reply: String
        switch execution {
        case .success(let value):
            applicationAIErrorText = ""
            reply = value
        case .failure(let error):
            applicationAIErrorText = applicationIntent.operationViewState.errorMessage ?? error.userMessage
            return
        }
        let processed = applicationIntent.summarizeStrategicDiagnosisIfNeeded(reply)
        _ = await applicationIntent.appendExpeditionChat(ExpeditionChatMessage(role: "user", content: line), for: source)
        _ = await applicationIntent.appendExpeditionChat(ExpeditionChatMessage(role: "assistant", content: processed.displayText), for: source)
        if let diagnosisJSON = processed.diagnosisJSON {
            _ = await applicationIntent.updateExpeditionDiagnosis(diagnosisJSON, for: source)
        }
        input = ""
    }

    private func extractPlan() async {
        isExtracting = true
        defer { isExtracting = false }
        let hist = applicationIntent.expeditionSnapshot(for: source).chatMessages
        let execution = await applicationIntent.expeditionExtractPlan(
            history: hist,
            source: "ExpeditionPlanningChatSheet.extractPlan"
        )
        let result: (ultimate: String, milestones: [String])
        switch execution {
        case .success(let value):
            applicationAIErrorText = ""
            result = value
        case .failure(let error):
            applicationAIErrorText = applicationIntent.operationViewState.errorMessage ?? error.userMessage
            return
        }
        applicationIntent.scheduleUpdateExpeditionPlan(ultimateGoal: result.ultimate, milestones: result.milestones, for: source)
        dismiss()
    }
}

/// 领地详情页的关卡生成对话：用户聊天后可一键生成（最多 5 关）。
private struct ExpeditionLevelChatSheet: View {
    let source: TaskItemSource
    let onGenerate: () -> Void

    @Environment(\.applicationIntent) private var applicationIntent
    @Environment(\.dismiss) private var dismiss
    @State private var input = ""
    @State private var isSending = false
    @State private var readinessHint = ""
    @State private var applicationAIErrorText = ""

    private var readiness: (ready: Bool, hint: String) {
        applicationIntent.expeditionReadiness(for: source)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("功能范围")
                                .font(.system(size: 14, weight: .heavy))
                            Text("根据对话生成本领地最多 5 个关卡（含完成标准与关键动作）。不会直接替你完成任务，也不会在信息不足时硬生成模板关卡。")
                                .font(.system(size: 13))
                                .foregroundStyle(.secondary)
                        }
                        .padding(12)
                        .background(Color(UIColor.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))

                        if !readinessHint.isEmpty {
                            Text(readinessHint)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.orange)
                                .padding(10)
                                .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
                        } else if applicationIntent.expeditionSnapshot(for: source).chatMessages.isEmpty {
                            Text("和 AI 聊聊：你想在这个领地达成什么、目前的阻碍是什么、你能投入哪些资源。至少 2 轮后再点「生成关卡」。")
                                .font(.system(size: 14))
                                .foregroundStyle(.secondary)
                                .padding(.vertical, 8)
                        }
                        ForEach(applicationIntent.expeditionSnapshot(for: source).chatMessages) { m in
                            HStack(alignment: .top) {
                                if m.role == "user" { Spacer(minLength: 48) }
                                Text(m.content)
                                    .font(.system(size: 15))
                                    .padding(10)
                                    .background(m.role == "user" ? Color.blue.opacity(0.16) : Color(UIColor.secondarySystemBackground))
                                    .cornerRadius(12)
                                if m.role != "user" { Spacer(minLength: 48) }
                            }
                        }
                    }
                    .padding()
                }
                Divider()
                HStack(alignment: .bottom, spacing: 10) {
                    TextField("输入你的想法…", text: $input, axis: .vertical)
                        .lineLimit(1 ... 5)
                        .textFieldStyle(.roundedBorder)
                        .keyboardType(.default)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .submitLabel(.send)
                        .onSubmit {
                            Task { await send() }
                        }
                    Button(action: { Task { await send() } }) {
                        Group {
                            if isSending { ProgressView() }
                            else { Text("发送") }
                        }
                        .frame(minWidth: 52)
                    }
                    .disabled(isSending || input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .padding()
            }
            .navigationTitle("关卡规划对话")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("生成关卡") {
                        onGenerate()
                        dismiss()
                    }
                    .disabled(!readiness.ready)
                }
            }
            .onAppear {
                readinessHint = readiness.ready ? "" : readiness.hint
            }
        }
    }

    private func send() async {
        let line = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !line.isEmpty else { return }
        isSending = true
        defer { isSending = false }
        let hist = applicationIntent.expeditionSnapshot(for: source).chatMessages
        let execution = await applicationIntent.expeditionPlanningReply(
            userLine: line,
            history: hist,
            source: "ExpeditionLevelChatSheet.reply"
        )
        let reply: String
        switch execution {
        case .success(let value):
            applicationAIErrorText = ""
            reply = value
        case .failure(let error):
            applicationAIErrorText = applicationIntent.operationViewState.errorMessage ?? error.userMessage
            readinessHint = error.userMessage
            return
        }
        let processed = applicationIntent.summarizeStrategicDiagnosisIfNeeded(reply)
        _ = await applicationIntent.appendExpeditionChat(ExpeditionChatMessage(role: "user", content: line), for: source)
        _ = await applicationIntent.appendExpeditionChat(ExpeditionChatMessage(role: "assistant", content: processed.displayText), for: source)
        if let diagnosisJSON = processed.diagnosisJSON {
            _ = await applicationIntent.updateExpeditionDiagnosis(diagnosisJSON, for: source)
        }
        input = ""
        readinessHint = readiness.ready ? "" : readiness.hint
    }
}

private struct BlueprintTerritoryDetailPage: View {
    let source: TaskItemSource
    @Binding var allTasks: [TaskItem]
    let onPersist: () -> Void
    let onClose: () -> Void

    @Environment(\.applicationIntent) private var applicationIntent
    @State private var editingTask: TaskItem?
    @State private var showLevelChat = false
    @State private var isGeneratingLevels = false
    @State private var isEditingTerritoryInfo = false
    @State private var territoryNameDraft = ""
    @State private var ultimateGoalDraft = ""
    @State private var milestonesDraftText = ""
    @State private var newlyGeneratedLevelIDs: Set<String> = []
    @State private var levelSpawnJoltY: CGFloat = 0
    @State private var didAutoGenerateOnAppear = false
    @State private var showResetLevelsAlert = false
    @State private var showCreateLevelAlert = false
    @State private var newLevelNameDraft = ""
    @State private var showLevelLimitAlert = false
    @State private var selectedRewardStageOrder: Int? = nil
    @State private var selectedTaskStageOrder: Int? = nil
    @State private var showEditLevelAlert = false
    @State private var editingLevelOrder: Int? = nil
    @State private var editLevelTitleDraft = ""
    @State private var editLevelDetailDraft = ""
    @State private var swipedActionStageOrder: Int? = nil
    @State private var isRegeneratingByFeedback = false
    @State private var showInsufficientInfoAlert = false
    @State private var insufficientInfoMessage = ""
    @State private var applicationAIErrorText = ""

    private var scopedTasks: [TaskItem] {
        allTasks.filter { $0.source == source }
    }

    private var territoryProgress: Double {
        let t = scopedTasks
        guard !t.isEmpty else { return 0 }
        let done = t.filter { $0.status == .completed }.count
        return Double(done) / Double(t.count)
    }

    private func syncGeneratedLevelsToTasks() {
        let snap = applicationIntent.expeditionSnapshot(for: source)
        let theme = applicationIntent.expeditionDisplayName(for: source)
        var added = 0
        for level in snap.generatedLevels {
            let exists = allTasks.contains { $0.source == source && $0.name == level.title }
            if exists { continue }
            let item = TaskItem(
                type: .mainLine,
                source: source,
                sourceTitle: theme,
                sourceInsight: level.detail,
                name: level.title,
                estimatedMinutes: level.estimatedMinutes,
                actualSeconds: nil,
                illustration: "4ea0",
                status: .pending,
                difficulty: 2
            )
            allTasks.append(item)
            added += 1
        }
        if added > 0 { onPersist() }
    }

    private func loadDrafts(from snap: ExpeditionTerritorySnapshot) {
        territoryNameDraft = applicationIntent.expeditionDisplayName(for: source)
        ultimateGoalDraft = snap.ultimateGoal
        milestonesDraftText = snap.pathMilestones.joined(separator: "\n")
    }

    private func saveTerritoryInfo() {
        let cleanedName = territoryNameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanedGoal = ultimateGoalDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanedMilestones = milestonesDraftText
            .split(whereSeparator: \.isNewline)
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        applicationIntent.scheduleExpeditionDisplayName(cleanedName, for: source)
        applicationIntent.scheduleUpdateExpeditionPlan(
            ultimateGoal: cleanedGoal,
            milestones: cleanedMilestones,
            for: source
        )

        var touched = false
        for idx in allTasks.indices where allTasks[idx].source == source {
            allTasks[idx].sourceTitle = cleanedName.isEmpty ? nil : cleanedName
            touched = true
        }
        if touched { onPersist() }
    }

    private var resolvedTerritoryDetailBackgroundAsset: String? {
        if UIImage(named: "9f4") != nil { return "9f4" }
        if UIImage(named: BlueprintPic.expeditionTerritoryDetailHero) != nil { return BlueprintPic.expeditionTerritoryDetailHero }
        return nil
    }

    private func triggerLevelSpawnFeedback() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        AudioServicesPlaySystemSound(1110)
        withAnimation(.easeOut(duration: 0.08)) {
            levelSpawnJoltY = 10
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            withAnimation(.spring(response: 0.26, dampingFraction: 0.58)) {
                levelSpawnJoltY = 0
            }
        }
    }

    private func generateLevelsFromConversation(triggeredByUser: Bool) async {
        let current = applicationIntent.expeditionSnapshot(for: source)
        if !triggeredByUser, current.chatMessages.isEmpty { return }
        let readiness = applicationIntent.expeditionReadiness(for: source)
        guard readiness.ready else {
            insufficientInfoMessage = readiness.hint
            showInsufficientInfoAlert = true
            return
        }
        isGeneratingLevels = true
        defer { isGeneratingLevels = false }
        let theme = applicationIntent.expeditionDisplayName(for: source)
        let ult = current.ultimateGoal
        let path = current.pathMilestones
        let existing = current.generatedLevels.sorted { $0.order < $1.order }
        let existingIDs = Set(existing.map(\.id))
        let execution = await applicationIntent.expeditionGenerateLevels(
            territoryTheme: theme,
            ultimateGoal: ult,
            pathMilestones: path,
            userFeedbackSignals: applicationIntent.recentExpeditionFeedback(for: source),
            chatHistory: current.chatMessages,
            quickDirectionJSON: current.quickDirectionJSON,
            strategicDiagnosisJSON: current.strategicDiagnosisJSON,
            onAuditLog: { log in
                applicationIntent.scheduleAppendExpeditionAudit(log, for: source)
            },
            source: "BlueprintTerritoryDetailPage.generateLevels"
        )
        let generated: [ExpeditionGeneratedLevel]
        switch execution {
        case .success(let value):
            applicationAIErrorText = ""
            generated = value
        case .failure(let error):
            applicationAIErrorText = applicationIntent.operationViewState.errorMessage ?? error.userMessage
            insufficientInfoMessage = error.userMessage
            showInsufficientInfoAlert = true
            return
        }
        // 最多 5 关；逐个落地插入以实现动效/声效。
        let capped = Array(generated.sorted { $0.order < $1.order }.prefix(5))
        let newOnes = capped.filter { !existingIDs.contains($0.id) }
        if newOnes.isEmpty {
            applicationIntent.scheduleSetExpeditionLevels(capped, for: source)
            return
        }

        var acc = existing
        for lvl in newOnes {
            acc.append(lvl)
            // 重新按 order 排序并重写 order，保证显示稳定
            let normalized = acc
                .sorted { $0.order < $1.order }
                .enumerated()
                .map { i, l in ExpeditionGeneratedLevel(order: i + 1, title: l.title, detail: l.detail, estimatedMinutes: l.estimatedMinutes) }
            applicationIntent.scheduleSetExpeditionLevels(normalized, for: source)
            newlyGeneratedLevelIDs = [lvl.id]
            triggerLevelSpawnFeedback()
            try? await Task.sleep(nanoseconds: 280_000_000)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            newlyGeneratedLevelIDs.removeAll()
        }
    }

    private func regenerateFollowingLevels(after stage: StageVM) async {
        guard !isRegeneratingByFeedback else { return }
        isRegeneratingByFeedback = true
        defer { isRegeneratingByFeedback = false }
        let current = applicationIntent.expeditionSnapshot(for: source)
        let existing = displayLevels(for: current)
        guard !existing.isEmpty else { return }
        let keepCount = max(1, min(stage.order, existing.count))
        let keepPrefix = Array(existing.prefix(keepCount))
        let execution = await applicationIntent.expeditionGenerateLevels(
            territoryTheme: applicationIntent.expeditionDisplayName(for: source),
            ultimateGoal: current.ultimateGoal,
            pathMilestones: current.pathMilestones,
            userFeedbackSignals: applicationIntent.recentExpeditionFeedback(for: source),
            chatHistory: current.chatMessages,
            quickDirectionJSON: current.quickDirectionJSON,
            strategicDiagnosisJSON: current.strategicDiagnosisJSON,
            onAuditLog: { log in
                applicationIntent.scheduleAppendExpeditionAudit(log, for: source)
            },
            source: "BlueprintTerritoryDetailPage.regenerateFollowingLevels"
        )
        let generated: [ExpeditionGeneratedLevel]
        switch execution {
        case .success(let value):
            applicationAIErrorText = ""
            generated = value
        case .failure(let error):
            applicationAIErrorText = applicationIntent.operationViewState.errorMessage ?? error.userMessage
            insufficientInfoMessage = error.userMessage
            showInsufficientInfoAlert = true
            return
        }
        let generatedTail = Array(generated.dropFirst(keepCount))
        let merged = (keepPrefix + generatedTail)
            .prefix(5)
            .enumerated()
            .map { idx, level in
                ExpeditionGeneratedLevel(
                    order: idx + 1,
                    title: level.title,
                    detail: level.detail,
                    estimatedMinutes: level.estimatedMinutes
                )
            }
        applicationIntent.scheduleSetExpeditionLevels(Array(merged), for: source)
    }

    private func handleStageFeedback(_ signal: String, stage: StageVM) {
        applicationIntent.scheduleAppendExpeditionFeedback("第\(stage.order)关|\(signal)", for: source)
        Task { await regenerateFollowingLevels(after: stage) }
    }

    private func levelArtAsset(for level: ExpeditionGeneratedLevel, totalCount: Int) -> String? {
        if level.order >= totalCount { return UIImage(named: "591e") != nil ? "591e" : nil }
        let ordered = ["79eb", "cfbf", "4b23", "5d54"]
        let idx = max(0, min(level.order - 1, ordered.count - 1))
        let asset = ordered[idx]
        return UIImage(named: asset) != nil ? asset : nil
    }

    private func clearGeneratedLevelsForCurrentTerritory() {
        applicationIntent.scheduleSetExpeditionLevels([], for: source)
        newlyGeneratedLevelIDs.removeAll()
    }

    private func createLevelButtonTapped() {
        let current = displayLevels(for: applicationIntent.expeditionSnapshot(for: source))
        if current.count >= 5 {
            showLevelLimitAlert = true
            return
        }
        showLevelChat = true
    }

    private func appendManualLevel() {
        let title = newLevelNameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        var current = displayLevels(for: applicationIntent.expeditionSnapshot(for: source))
        guard current.count < 5 else {
            showLevelLimitAlert = true
            return
        }
        let level = ExpeditionGeneratedLevel(
            order: current.count + 1,
            title: title,
            detail: "完成标准：与 AI 对话完善这一关的执行步骤，并同步到行动任务。",
            estimatedMinutes: 15
        )
        current.append(level)
        applicationIntent.scheduleSetExpeditionLevels(current, for: source)
        newlyGeneratedLevelIDs = [level.id]
        triggerLevelSpawnFeedback()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            newlyGeneratedLevelIDs.removeAll()
        }
    }

    private func presentEditLevel(for stage: StageVM) {
        editingLevelOrder = stage.order
        editLevelTitleDraft = stage.title
        editLevelDetailDraft = fullGoalText(for: stage)
        swipedActionStageOrder = nil
        showEditLevelAlert = true
    }

    private func commitEditLevel() {
        guard let order = editingLevelOrder else { return }
        let title = editLevelTitleDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let detail = editLevelDetailDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }

        let current = displayLevels(for: applicationIntent.expeditionSnapshot(for: source))
        let updated = current.map { level in
            guard level.order == order else { return level }
            return ExpeditionGeneratedLevel(
                order: level.order,
                title: title,
                detail: detail.isEmpty ? level.detail : detail,
                estimatedMinutes: level.estimatedMinutes
            )
        }
        applicationIntent.scheduleSetExpeditionLevels(updated, for: source)
        selectedRewardStageOrder = nil
        selectedTaskStageOrder = nil
        swipedActionStageOrder = nil
        editingLevelOrder = nil
    }

    private func deleteLevel(_ stage: StageVM) {
        let current = displayLevels(for: applicationIntent.expeditionSnapshot(for: source))
        let updated = current
            .filter { $0.order != stage.order }
            .enumerated()
            .map { idx, level in
                ExpeditionGeneratedLevel(
                    order: idx + 1,
                    title: level.title,
                    detail: level.detail,
                    estimatedMinutes: level.estimatedMinutes
                )
            }
        applicationIntent.scheduleSetExpeditionLevels(updated, for: source)
        selectedRewardStageOrder = nil
        selectedTaskStageOrder = nil
        swipedActionStageOrder = nil
    }

    private func displayLevels(for snap: ExpeditionTerritorySnapshot) -> [ExpeditionGeneratedLevel] {
        // 严格最多 5 关；并且不再做任何“默认自动生成”。
        Array(snap.generatedLevels.sorted { $0.order < $1.order }.prefix(5))
    }

    private func levelTitleText(_ level: ExpeditionGeneratedLevel) -> String {
        let t = level.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !t.isEmpty { return t }
        return "关卡 \(level.order)"
    }

    private func levelDetailText(_ level: ExpeditionGeneratedLevel) -> String {
        let d = level.detail.trimmingCharacters(in: .whitespacesAndNewlines)
        if !d.isEmpty { return d }
        return "完成标准：通过对话生成本关目标与关键动作。"
    }

    private func levelMinutesText(_ level: ExpeditionGeneratedLevel) -> String {
        levelMinutesTextFromMinutes(level.estimatedMinutes)
    }

    private func levelMinutesTextFromMinutes(_ minutes: Int) -> String {
        let m = max(minutes, 5)
        return "\(m)min"
    }

    private func fullGoalText(for stage: StageVM) -> String {
        let text = stage.detail
            .split(whereSeparator: \.isNewline)
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        return text.isEmpty ? "完成本关目标" : text
    }

    private func ordinalLevelLabel(_ order: Int) -> String {
        let labels = ["第一个关卡", "第二个关卡", "第三个关卡", "第四个关卡", "第五个关卡"]
        guard order > 0, order <= labels.count else { return "第\(order)个关卡" }
        return labels[order - 1]
    }

    var body: some View {
        let s = BP.scale(UIScreen.main.bounds.width)
        let snap = applicationIntent.expeditionSnapshot(for: source)
        let shownLevels = displayLevels(for: snap)
        let stageModels = stageViewModels(levels: shownLevels)
        ZStack(alignment: .top) {
            Group {
                if let bgAsset = resolvedTerritoryDetailBackgroundAsset {
                    Image(bgAsset)
                        .resizable()
                        .renderingMode(.original)
                        .interpolation(.high)
                        .scaledToFill()
                } else {
                    LinearGradient(
                        colors: [
                            Color(red: 0.10, green: 0.42, blue: 0.58),
                            Color(red: 0.05, green: 0.20, blue: 0.32)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
            }
            .frame(width: UIScreen.main.bounds.width, height: UIScreen.main.bounds.height)
            .clipped()
            .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 5 * s) {
                    topBar(scale: s)
                    if shownLevels.isEmpty {
                        emptyLevelState(scale: s)
                    } else {
                        ForEach(Array(stageModels.enumerated()), id: \.offset) { idx, stage in
                            stageRow(scale: s, stage: stage, stageIndex: idx, totalCount: stageModels.count)
                        }
                        if let selectedOrder = selectedRewardStageOrder,
                           let selectedStage = stageModels.first(where: { $0.order == selectedOrder }) {
                            selectedStageTreasureDetailCard(scale: s, stage: selectedStage)
                        }
                    }

                    bottomActionBar(scale: s)
                }
                .padding(.horizontal, 12 * s)
                .padding(.bottom, AppSafeAreaInset.keyWindowBottom() + 18 * s)
            }
        }
        .sheet(item: $editingTask) { task in
            BlueprintTaskEditorSheet(
                task: task,
                onSave: { updated in
                    guard let idx = allTasks.firstIndex(where: { $0.id == updated.id }) else { return }
                    allTasks[idx] = updated
                    onPersist()
                }
            )
        }
        .sheet(isPresented: $showLevelChat) {
            ExpeditionLevelChatSheet(
                source: source,
                onGenerate: {
                    Task { await generateLevelsFromConversation(triggeredByUser: true) }
                }
            )
        }
        .alert("重置关卡（仅此领地）", isPresented: $showResetLevelsAlert) {
            Button("取消", role: .cancel) {}
            Button("重置", role: .destructive) {
                clearGeneratedLevelsForCurrentTerritory()
            }
        } message: {
            Text("会清空当前领地已生成的关卡数据，不影响其他领地。")
        }
        .alert("新建关卡", isPresented: $showCreateLevelAlert) {
            TextField("请输入关卡名称", text: $newLevelNameDraft)
            Button("取消", role: .cancel) {
                newLevelNameDraft = ""
            }
            Button("创建") {
                appendManualLevel()
            }
        } message: {
            Text("最多只能创建 5 个关卡。")
        }
        .alert("修改关卡", isPresented: $showEditLevelAlert) {
            TextField("关卡名称", text: $editLevelTitleDraft)
            TextField("完成标准", text: $editLevelDetailDraft)
            Button("取消", role: .cancel) {
                editingLevelOrder = nil
            }
            Button("保存") {
                commitEditLevel()
            }
        } message: {
            Text("左滑关卡可修改名称与完成标准。")
        }
        .alert("关卡已达上限", isPresented: $showLevelLimitAlert) {
            Button("知道了", role: .cancel) {}
        } message: {
            Text("当前领地最多只能创建 5 个关卡。")
        }
        .alert("暂时无法生成", isPresented: $showInsufficientInfoAlert) {
            Button("继续对话") { showLevelChat = true }
            Button("知道了", role: .cancel) {}
        } message: {
            Text(insufficientInfoMessage)
        }
        .onAppear {
            loadDrafts(from: snap)
        }
    }

    private struct StageVM {
        let order: Int
        let title: String
        let detail: String
        let minutes: Int
        let status: String
        let artAsset: String?
        let isTreasure: Bool
    }

    private func stageViewModels(levels: [ExpeditionGeneratedLevel]) -> [StageVM] {
        let completedCount = levels.filter { level in
            scopedTasks.first(where: { $0.name == levelTitleText(level) && $0.status == .completed }) != nil
        }.count
        return levels.enumerated().map { idx, level in
            let order = idx + 1
            let status: String
            if order <= completedCount { status = "已完成" }
            else if order == completedCount + 1 { status = "进行中" }
            else { status = order == levels.count ? "未解锁" : "锁定" }
            return StageVM(
                order: order,
                title: levelTitleText(level),
                detail: levelDetailText(level),
                minutes: max(level.estimatedMinutes, 5),
                status: status,
                artAsset: levelArtAsset(for: level, totalCount: levels.count),
                isTreasure: order == levels.count
            )
        }
    }

    private func stageDomainProgressDeltaPercent(for stage: StageVM) -> Int {
        if stage.isTreasure { return max(8, min(15, 6 + stage.order * 2)) }
        return min(3 + (stage.order - 1) * 2, 12)
    }

    private func stageCognitionFragmentDelta(for stage: StageVM) -> Int {
        stage.isTreasure ? 3 : 1
    }

    private func stageStartupAbilityDelta(for stage: StageVM) -> Int {
        stage.isTreasure ? 2 : 1
    }

    private func stageCoinLoot(for stage: StageVM) -> Int {
        50 + stage.order * 15
    }

    private func stageDragonFlameLoot(for stage: StageVM) -> Int {
        stage.isTreasure ? 3 : max(1, min(3, stage.order))
    }

    private func stageTreasureCoins(for stage: StageVM) -> Int {
        stage.isTreasure ? 1_000 : 120 + (stage.order - 1) * 110
    }

    private func stageTreasureXP(for stage: StageVM) -> Int {
        stage.isTreasure ? 300 : 30 + (stage.order - 1) * 25
    }

    private func stageTreasureChestLabel(for stage: StageVM) -> String {
        let labels = ["木质宝箱", "青铜宝箱", "白银宝箱", "黄金宝箱", "宝箱"]
        let idx = max(0, min(stage.order - 1, labels.count - 1))
        return stage.isTreasure ? "宝箱" : labels[idx]
    }

    private func requiredTaskTitles(for stage: StageVM) -> [String] {
        var raw = fullGoalText(for: stage)
        for prefix in ["完成标准：", "完成标准:", "目标：", "目标:"] where raw.hasPrefix(prefix) {
            raw = String(raw.dropFirst(prefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        var parts = raw
            .components(separatedBy: CharacterSet(charactersIn: "，,；;。\n"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        if parts.count < 4, parts.isEmpty {
            return ["请通过对话生成本关关键动作"]
        }
        if parts.count < 4 {
            return parts
        }
        return Array(parts.prefix(4))
    }

    private func requiredTaskCompletedCount(for stage: StageVM, total: Int) -> Int {
        switch stage.status {
        case "已完成":
            return total
        case "进行中":
            return min(total, 1)
        default:
            return 0
        }
    }

    private func startFocusForStage(_ stage: StageVM) {
        syncGeneratedLevelsToTasks()
        let matchedTaskId = allTasks.first {
            $0.source == source && $0.name == stage.title && $0.status != .completed
        }?.id
        onClose()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            var payload: [String: Any] = ["forceAbyss": false]
            if let matchedTaskId {
                payload["taskId"] = matchedTaskId
            }
            NotificationCenter.default.post(name: .blueprintRequestOpenExpeditionMainTask, object: payload)
        }
    }

    private func territoryTitleText() -> String {
        let raw = applicationIntent.expeditionDisplayName(for: source).trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmed = raw.hasPrefix("我的") ? String(raw.dropFirst(2)) : raw
        return trimmed.isEmpty ? "财富自由" : trimmed
    }

    @ViewBuilder
    private func topBar(scale s: CGFloat) -> some View {
        HStack(spacing: 8 * s) {
            Button(action: onClose) {
                Image(systemName: "chevron.left")
                    .gameFont(.subtitle, scale: s)
                    .foregroundStyle(BP.primaryText)
                    .frame(width: 34 * s, height: 34 * s)
                    .background(Color.white.opacity(0.96), in: Circle())
            }
            .buttonStyle(.plain)

            ZStack {
                RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                    .fill(Color.white.opacity(0.78))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                            .stroke(Color.black.opacity(0.08), lineWidth: 1)
                    )
                Text("龙穴 · \(territoryTitleText())")
                    .gameFont(.rowTitle, scale: s)
                    .foregroundStyle(BP.primaryText)
                    .padding(.horizontal, 14 * s)
            }
            .frame(height: 36 * s)
            .frame(maxWidth: .infinity)

            HStack(spacing: 6 * s) {
                roundIconButton(system: "bubble.left.and.bubble.right.fill") {
                    showLevelChat = true
                }
                roundIconButton(system: "arrow.counterclockwise") {
                    showResetLevelsAlert = true
                }
            }
        }
            .padding(.top, AppSafeAreaInset.keyWindowTop() + 2 * s)
    }

    @ViewBuilder
    private func emptyLevelState(scale s: CGFloat) -> some View {
        VStack(spacing: 10 * s) {
            Text("这里还是空白的冒险地图")
                .gameFont(.section, scale: s)
                .foregroundStyle(Color.white)
                .shadow(color: .black.opacity(0.35), radius: 3, y: 1)
            Text("点击下方「新建关卡」并和 AI 聊聊\n即可生成最多 5 个关卡")
                .gameFont(.chip, scale: s)
                .foregroundStyle(Color.white.opacity(0.95))
                .multilineTextAlignment(.center)
                .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
            Button {
                showLevelChat = true
            } label: {
                Text("新建关卡")
                    .gameFont(.subtitle, scale: s)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18 * s)
                    .padding(.vertical, 10 * s)
                    .background(Capsule().fill(BP.linkBlue))
                    .shadow(color: .black.opacity(0.25), radius: 6 * s, y: 2 * s)
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 28 * s)
        .padding(.bottom, 8 * s)
    }

    @ViewBuilder
    private func distancePill(scale s: CGFloat, levels: [ExpeditionGeneratedLevel]) -> some View {
        let completedCount = completedStageCount(levels: levels)
        let remain = max(0, levels.count - completedCount)
        HStack {
            Text("距离宝藏还需闯关  \(remain)  个关卡")
                .gameFont(.body, scale: s)
                .foregroundStyle(BP.primaryText)
                .padding(.horizontal, 14 * s)
                .padding(.vertical, 7 * s)
                .background(Capsule().fill(Color.white.opacity(0.86)))
            Spacer()
        }
    }

    private func completedStageCount(levels: [ExpeditionGeneratedLevel]) -> Int {
        var count = 0
        for level in levels {
            let title = levelTitleText(level)
            let matched = scopedTasks.first(where: { $0.name == title && $0.status == .completed }) != nil
            if matched { count += 1 }
        }
        return count
    }

    @ViewBuilder
    private func stageRow(scale s: CGFloat, stage: StageVM, stageIndex: Int, totalCount: Int) -> some View {
        let isRewardExpanded = selectedRewardStageOrder == stage.order
        let isTaskExpanded = selectedTaskStageOrder == stage.order
        let artColumnWidth = 132 * s
        let artSize = 126 * s
        let cardWidth = max(218 * s, UIScreen.main.bounds.width - 164 * s)
        HStack(alignment: .top, spacing: 8 * s) {
            VStack(spacing: 0) {
                if let art = stage.artAsset {
                    Image(art)
                        .resizable()
                        .renderingMode(.original)
                        .scaledToFit()
                        .frame(width: artSize, height: artSize)
                        .opacity(stage.status == "锁定" || stage.status == "未解锁" ? 0.76 : 1)
                        .shadow(color: .black.opacity(0.18), radius: 8 * s, y: 3 * s)
                } else {
                    Circle().fill(Color.white.opacity(0.9)).frame(width: artSize * 0.88, height: artSize * 0.88)
                }
                if stageIndex < totalCount - 1 {
                    Rectangle()
                        .fill(Color.white.opacity(0.85))
                        .frame(width: 3 * s, height: 18 * s)
                }
            }
            .frame(width: artColumnWidth)
            .overlay(alignment: .topTrailing) {
                Text(stage.order == totalCount ? "宝藏" : "第\(stage.order)关")
                    .gameFont(.chip, scale: s)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 7 * s)
                    .padding(.vertical, 4 * s)
                    .background(Capsule().fill(Color.black.opacity(0.58)))
                    .offset(x: 2 * s, y: 4 * s)
            }
            .contentShape(Rectangle())
            .onTapGesture {
                withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
                    selectedRewardStageOrder = isRewardExpanded ? nil : stage.order
                    selectedTaskStageOrder = nil
                    swipedActionStageOrder = nil
                }
            }

            VStack(alignment: .leading, spacing: 3 * s) {
                HStack(spacing: 5 * s) {
                    Text(ordinalLevelLabel(stage.order))
                        .gameFont(.chip, scale: s)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 7 * s)
                        .padding(.vertical, 2 * s)
                        .background(Capsule().fill(BP.linkBlue))

                    Text(stage.status)
                        .gameFont(.chip, scale: s)
                        .foregroundStyle(BP.primaryText.opacity(0.86))

                }

                Text(stage.title)
                    .gameFont(.rowTitle, scale: s)
                    .foregroundStyle(BP.primaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)

                Text("完成标准：\(fullGoalText(for: stage))")
                    .gameFont(.hint, scale: s)
                    .foregroundStyle(BP.primaryText)
                    .fixedSize(horizontal: false, vertical: true)

                Text("单击任务 · 点左侧素材切换宝藏")
                    .gameFont(.hint, scale: s)
                    .foregroundStyle(BP.primaryText.opacity(0.78))
                    .lineLimit(1)
                    .minimumScaleFactor(0.68)

                if isTaskExpanded {
                    stageRequiredTaskBlock(scale: s, stage: stage)
                        .padding(.top, 3 * s)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }

            }
            .padding(.horizontal, 10 * s)
            .padding(.vertical, 9 * s)
            .frame(width: cardWidth, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                    .fill(Color(red: 0.96, green: 0.95, blue: 0.90).opacity(0.96))
            )
            .contentShape(RoundedRectangle(cornerRadius: 14 * s, style: .continuous))
            .onTapGesture(count: 1) {
                withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
                    selectedTaskStageOrder = isTaskExpanded ? nil : stage.order
                    selectedRewardStageOrder = nil
                    swipedActionStageOrder = nil
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .simultaneousGesture(
            DragGesture(minimumDistance: 28 * s)
                .onEnded { value in
                    let width = value.translation.width
                    let height = value.translation.height
                    guard abs(width) > abs(height), abs(width) > 60 * s else { return }
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
                        swipedActionStageOrder = stage.order
                        selectedRewardStageOrder = nil
                        selectedTaskStageOrder = nil
                    }
                }
        )
        .overlay(alignment: .bottomTrailing) {
            if swipedActionStageOrder == stage.order {
                stageSwipeActionButtons(scale: s, stage: stage)
                    .padding(.trailing, 10 * s)
                    .padding(.bottom, 8 * s)
                    .transition(.opacity.combined(with: .move(edge: .trailing)))
            }
        }
    }

    @ViewBuilder
    private func stageSwipeActionButtons(scale s: CGFloat, stage: StageVM) -> some View {
        HStack(spacing: 8 * s) {
            Button {
                presentEditLevel(for: stage)
            } label: {
                Label("修改", systemImage: "pencil")
                    .gameFont(.chip, scale: s)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 11 * s)
                    .padding(.vertical, 7 * s)
                    .background(Capsule(style: .continuous).fill(BP.linkBlue))
            }
            .buttonStyle(.plain)

            Button {
                deleteLevel(stage)
            } label: {
                Label("删除", systemImage: "trash.fill")
                    .gameFont(.chip, scale: s)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 11 * s)
                    .padding(.vertical, 7 * s)
                    .background(Capsule(style: .continuous).fill(Color(red: 0.86, green: 0.20, blue: 0.18)))
            }
            .buttonStyle(.plain)
        }
        .padding(6 * s)
        .background(Color.black.opacity(0.18), in: Capsule(style: .continuous))
    }

    @ViewBuilder
    private func stageRequiredTaskBlock(scale s: CGFloat, stage: StageVM) -> some View {
        let tasks = requiredTaskTitles(for: stage)
        let doneCount = requiredTaskCompletedCount(for: stage, total: tasks.count)
        VStack(alignment: .leading, spacing: 5 * s) {
            Text("所需完成任务（\(doneCount)/\(tasks.count)）")
                .gameFont(.captionHeavy, scale: s)
                .foregroundStyle(BP.primaryText)

            VStack(alignment: .leading, spacing: 3 * s) {
                ForEach(Array(tasks.enumerated()), id: \.offset) { idx, title in
                    HStack(alignment: .top, spacing: 5 * s) {
                        Image(systemName: idx < doneCount ? "checkmark.square.fill" : "square")
                            .gameFont(.microBold, scale: s)
                            .foregroundStyle(idx < doneCount ? Color(red: 0.18, green: 0.62, blue: 0.28) : BP.primaryText.opacity(0.62))
                        Text(title)
                            .gameFont(.micro, scale: s)
                            .foregroundStyle(BP.primaryText.opacity(0.88))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            if stage.status == "进行中" {
                Button {
                    startFocusForStage(stage)
                } label: {
                    Text("开始专注执行 →")
                        .gameFont(.captionHeavy, scale: s)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12 * s)
                        .padding(.vertical, 5 * s)
                        .background(Capsule().fill(BP.linkBlue))
                }
                .buttonStyle(.plain)
                .padding(.top, 2 * s)
            }

            VStack(alignment: .leading, spacing: 6 * s) {
                Text("关卡反馈（会回写并重生后续关卡）")
                    .gameFont(.microHeavy, scale: s)
                    .foregroundStyle(BP.primaryText.opacity(0.72))
                HStack(spacing: 6 * s) {
                    feedbackChip(scale: s, title: "很准，写入蓝图") { handleStageFeedback("很准，写入蓝图", stage: stage) }
                    feedbackChip(scale: s, title: "太难，降低难度") { handleStageFeedback("太难，降低难度", stage: stage) }
                }
                HStack(spacing: 6 * s) {
                    feedbackChip(scale: s, title: "不准，重新分析") { handleStageFeedback("不准，重新分析", stage: stage) }
                    feedbackChip(scale: s, title: "换一个方向") { handleStageFeedback("换一个方向", stage: stage) }
                    feedbackChip(scale: s, title: "已完成这关") { handleStageFeedback("已完成这关", stage: stage) }
                }
                if isRegeneratingByFeedback {
                    Text("正在根据反馈重生后续关卡…")
                        .gameFont(.micro, scale: s)
                        .foregroundStyle(BP.linkBlue)
                }
            }
            .padding(.top, 4 * s)
        }
        .padding(8 * s)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.58), in: RoundedRectangle(cornerRadius: 10 * s, style: .continuous))
    }

    @ViewBuilder
    private func feedbackChip(scale s: CGFloat, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .gameFont(.microBold, scale: s)
                .foregroundStyle(BP.primaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .padding(.horizontal, 8 * s)
                .padding(.vertical, 5 * s)
                .background(Capsule(style: .continuous).fill(Color.white.opacity(0.86)))
        }
        .buttonStyle(.plain)
        .disabled(isRegeneratingByFeedback)
    }

    @ViewBuilder
    private func selectedStageTreasureDetailCard(scale s: CGFloat, stage: StageVM) -> some View {
        VStack(alignment: .leading, spacing: 8 * s) {
            HStack(spacing: 6 * s) {
                Image(systemName: "gift.fill")
                    .gameFont(.captionHeavy, scale: s)
                    .foregroundStyle(BP.linkBlue)
                Text("\(ordinalLevelLabel(stage.order)) · 宝藏详情")
                    .gameFont(.rowTitle, scale: s)
                    .foregroundStyle(BP.primaryText)
                Spacer(minLength: 0)
                Button {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
                        selectedRewardStageOrder = nil
                    }
                } label: {
                    Text("收起")
                        .gameFont(.chip, scale: s)
                        .foregroundStyle(BP.linkBlue)
                        .padding(.horizontal, 9 * s)
                        .padding(.vertical, 5 * s)
                        .background(Color.white.opacity(0.62), in: Capsule(style: .continuous))
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 6 * s) {
                rewardImageTile(scale: s, asset: "3a2", title: "金币 +\(stageTreasureCoins(for: stage))")
                rewardImageTile(scale: s, asset: "401", title: "经验 +\(stageTreasureXP(for: stage))")
                rewardImageTile(scale: s, asset: "已移除背景的9feebb75-c80e-478d-aaa0-489f5ebb56c7", title: stageTreasureChestLabel(for: stage))
            }

            Text("完成后推进：")
                .gameFont(.chip, scale: s)
                .foregroundStyle(BP.primaryText)
            Text("\(territoryTitleText())领域 +\(stageDomainProgressDeltaPercent(for: stage))%")
            Text("启动能力 +\(stageStartupAbilityDelta(for: stage))")
            Text("认知卡碎片 +\(stageCognitionFragmentDelta(for: stage))")
        }
        .gameFont(.hint, scale: s)
        .foregroundStyle(BP.primaryText.opacity(0.88))
        .padding(12 * s)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                .fill(Color(red: 0.96, green: 0.95, blue: 0.90).opacity(0.96))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                .stroke(Color.white.opacity(0.64), lineWidth: 1)
        )
        .padding(.top, 2 * s)
    }

    @ViewBuilder
    private func finalTreasureRewardCard(scale s: CGFloat, completedCount: Int, totalCount: Int) -> some View {
        let unlocked = totalCount > 0 && completedCount >= totalCount
        let finalStage = StageVM(
            order: max(1, totalCount),
            title: "最终宝藏",
            detail: "",
            minutes: 5,
            status: unlocked ? "已完成" : "未解锁",
            artAsset: nil,
            isTreasure: true
        )
        VStack(alignment: .leading, spacing: 8 * s) {
            HStack(spacing: 6 * s) {
                Image(systemName: unlocked ? "checkmark.seal.fill" : "lock.fill")
                    .gameFont(.captionHeavy, scale: s)
                    .foregroundStyle(unlocked ? Color(red: 0.18, green: 0.62, blue: 0.28) : BP.primaryText.opacity(0.7))
                Text("最终宝藏（\(unlocked ? "可领取" : "未解锁")）")
                    .gameFont(.rowTitle, scale: s)
                    .foregroundStyle(BP.primaryText)
            }

            HStack(spacing: 8 * s) {
                rewardImageTile(scale: s, asset: "3a2", title: "金币 +\(stageTreasureCoins(for: finalStage))")
                rewardImageTile(scale: s, asset: "401", title: "经验 +\(stageTreasureXP(for: finalStage))")
                rewardImageTile(scale: s, asset: "已移除背景的9feebb75-c80e-478d-aaa0-489f5ebb56c7", title: "宝箱")
            }

            Text("解锁条件：完成第\(max(1, totalCount))关")
                .gameFont(.hint, scale: s)
                .foregroundStyle(BP.primaryText.opacity(0.82))
        }
        .padding(12 * s)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                .fill(Color(red: 0.96, green: 0.95, blue: 0.90).opacity(0.96))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                .stroke(Color.white.opacity(0.64), lineWidth: 1)
        )
        .padding(.top, 2 * s)
    }

    private func rewardImageTile(scale s: CGFloat, asset: String, title: String) -> some View {
        VStack(spacing: 5 * s) {
            Image(asset)
                .resizable()
                .renderingMode(.original)
                .scaledToFit()
                .frame(height: 34 * s)
            Text(title)
                .gameFont(.chip, scale: s)
                .foregroundStyle(BP.primaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 9 * s)
        .background(Color.white.opacity(0.48), in: RoundedRectangle(cornerRadius: 10 * s, style: .continuous))
    }

    @ViewBuilder
    private func bottomActionBar(scale s: CGFloat) -> some View {
        HStack(spacing: 8 * s) {
            Button {
                showLevelChat = true
            } label: {
                Label("规划AI", systemImage: "brain.head.profile")
                    .gameFont(.captionHeavy, scale: s)
                    .foregroundStyle(BP.primaryText)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8 * s)
                    .background(RoundedRectangle(cornerRadius: 12 * s).fill(Color.white.opacity(0.92)))
            }
            .buttonStyle(.plain)

            Button {
                showLevelChat = true
            } label: {
                Label("规划对话", systemImage: "bubble.left.and.bubble.right.fill")
                    .gameFont(.captionHeavy, scale: s)
                    .foregroundStyle(BP.primaryText)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8 * s)
                    .background(RoundedRectangle(cornerRadius: 12 * s).fill(Color.white.opacity(0.92)))
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private func roundIconButton(system: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: system)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(BP.linkBlue)
                .frame(width: 32, height: 32)
                .background(Color.white.opacity(0.96), in: Circle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func territoryPlanCard(scale s: CGFloat, snap: ExpeditionTerritorySnapshot, isEditing: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8 * s) {
            Text("终极目标与路径")
                .gameFont(.rowTitle, scale: s)
                .foregroundStyle(BP.primaryText)
            if isEditing {
                VStack(alignment: .leading, spacing: 6 * s) {
                    Text("领地名称")
                        .gameFont(.hint, scale: s)
                        .foregroundStyle(BP.captionGray)
                    TextField("请输入领地名称", text: $territoryNameDraft)
                        .textFieldStyle(.roundedBorder)

                    Text("终极目标")
                        .gameFont(.hint, scale: s)
                        .foregroundStyle(BP.captionGray)
                    TextField("请输入终极目标", text: $ultimateGoalDraft, axis: .vertical)
                        .lineLimit(2 ... 5)
                        .textFieldStyle(.roundedBorder)

                    Text("路径里程碑（每行一个）")
                        .gameFont(.hint, scale: s)
                        .foregroundStyle(BP.captionGray)
                    TextField("例如：\n完成第一桶金\n建立稳定副业\n达成财务自由", text: $milestonesDraftText, axis: .vertical)
                        .lineLimit(4 ... 10)
                        .textFieldStyle(.roundedBorder)
                }
            } else {
                if snap.ultimateGoal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                   snap.pathMilestones.isEmpty {
                    Text("尚未整理。打开「AI 规划对话」，聊天结束后点「整理为路径」即可写入这里。")
                        .gameFont(.body, scale: s)
                        .foregroundStyle(BP.captionGray)
                } else {
                    if !snap.ultimateGoal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text(snap.ultimateGoal)
                            .gameFont(.chip, scale: s)
                            .foregroundStyle(BP.primaryText)
                    }
                    if !snap.pathMilestones.isEmpty {
                        VStack(alignment: .leading, spacing: 4 * s) {
                            ForEach(Array(snap.pathMilestones.enumerated()), id: \.offset) { i, m in
                                Text("\(i + 1). \(m)")
                                    .gameFont(.body, scale: s)
                                    .foregroundStyle(BP.captionGray)
                            }
                        }
                    }
                }
            }
        }
        .padding(12 * s)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14 * s).fill(Color.white.opacity(0.94)))
        .padding(.horizontal, 12 * s)
    }
}

private struct BlueprintTaskEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var draft: TaskItem

    let onSave: (TaskItem) -> Void

    init(task: TaskItem, onSave: @escaping (TaskItem) -> Void) {
        _draft = State(initialValue: task)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("任务名", text: $draft.name)
                Stepper("预计分钟：\(draft.estimatedMinutes)", value: $draft.estimatedMinutes, in: 1 ... 240)
                Picker("状态", selection: $draft.status) {
                    Text("待开始").tag(TaskItemStatus.pending)
                    Text("进行中").tag(TaskItemStatus.inProgress)
                    Text("已完成").tag(TaskItemStatus.completed)
                }
            }
            .navigationTitle("编辑任务")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        draft.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
                        if draft.name.isEmpty { draft.name = "未命名任务" }
                        onSave(draft)
                        dismiss()
                    }
                }
            }
        }
    }
}

private struct BlueprintUnlockedFullScreenPage: View {
    private var resolvedUnlockedAssetName: String? {
        if UIImage(named: BlueprintPic.expeditionUnlockedArt) != nil {
            return BlueprintPic.expeditionUnlockedArt
        }
        if UIImage(named: "223f") != nil {
            return "223f"
        }
        if UIImage(named: "dc6e") != nil {
            return "dc6e"
        }
        if UIImage(named: "b6") != nil {
            return "b6"
        }
        return nil
    }

    var body: some View {
        let screen = UIScreen.main.bounds
        ZStack {
            if let asset = resolvedUnlockedAssetName {
                Image(asset)
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFill()
                    .frame(width: screen.width, height: screen.height)
                    .clipped()
                    .ignoresSafeArea()
            } else {
                Text("解锁页素材加载失败")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(Color.black.opacity(0.45), in: Capsule(style: .continuous))
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: screen.height)
    }
}

// MARK: - 顶栏（白圆 + 黑返回 / 蓝操作）

private struct BlueprintTopChrome: View {
    let scale: CGFloat

    var body: some View {
        HStack(spacing: 12 * scale) {
            chromeCircle {
                Image(systemName: "chevron.left")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(.black)
            }

            Spacer(minLength: 0)

            HStack(spacing: 11 * scale) {
                chromeCircle {
                    Image(systemName: "forward.end.alt.fill")
                        .gameFont(.rowTitle, scale: scale)
                        .foregroundStyle(BP.linkBlue)
                }
                chromeCircle {
                    Image(systemName: "square.and.arrow.up")
                        .gameFont(.rowTitle, scale: scale)
                        .foregroundStyle(BP.linkBlue)
                }
            }
        }
    }

    private func chromeCircle<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        Button(action: {}) {
            content()
                .frame(width: 40 * scale, height: 40 * scale)
                .background {
                    Circle()
                        .fill(Color.white.opacity(0.98))
                        .shadow(color: .black.opacity(0.12), radius: 10 * scale, y: 3 * scale)
                }
                .overlay {
                    Circle()
                        .strokeBorder(Color(red: 0.88, green: 0.9, blue: 0.94).opacity(0.95), lineWidth: 0.8)
                }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 标题行「蓝图」

private struct BlueprintScreenHeader: View {
    let scale: CGFloat

    var body: some View {
        HStack(spacing: 10 * scale) {
            bpImage(BlueprintPic.titleLeading, height: 30 * scale)

            Text("蓝图")
                .font(.system(size: 31 * scale, weight: .bold, design: .rounded))
                .foregroundStyle(BP.brandForest)
                .shadow(color: .white.opacity(0.92), radius: 0, x: 0, y: 0)
                .shadow(color: .white.opacity(0.75), radius: 2 * scale, x: 0, y: 0)
                .shadow(color: .black.opacity(0.06), radius: 1 * scale, x: 0, y: 1 * scale)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Card 1

private struct BlueprintUnlockMapCard: View {
    @Environment(\.applicationIntent) private var applicationIntent
    private var totalFocusMinutes: Int { applicationIntent.blueprintViewState.totalFocusMinutes }
    let scale: CGFloat
    @State private var unlockPulse: CGFloat = 0
    @State private var unlockGlowOpacity: CGFloat = 0
    @State private var lockIconRotation: CGFloat = 0
    @State private var lockIconScale: CGFloat = 1
    @State private var unlockedArtVisible: Bool = false
    @State private var lastKnownAdvancedUnlocked: Bool = false
    /// 用于进度条弹簧动画（与 `combinedUnlockProgress` 同步）。
    @State private var displayedCombinedProgress: CGFloat = 0

    private var isUnlocked: Bool {
        BlueprintAdvancedUnlock.isAdvancedBlueprintUnlocked(totalFocusMinutes: totalFocusMinutes)
    }

    /// 三项条件均衡进度（远征 / 专注 / 认知卡）。
    private var combinedUnlockProgress: CGFloat {
        let e = min(Double(BlueprintAdvancedUnlock.expeditionCompletions), 3) / 3
        let f = min(Double(max(0, totalFocusMinutes)), 180) / 180
        let c = min(Double(BlueprintAdvancedUnlock.cognitionCardsGenerated), 1)
        return CGFloat(min(1, max(0, (e + f + c) / 3)))
    }

    var body: some View {
        VStack(spacing: 12 * scale) {
            bpImage(BlueprintPic.expeditionMapTopArt, height: 44 * scale)
                .padding(.top, 4 * scale)

            Text(isUnlocked ? "高级蓝图已解锁" : "高级蓝图尚未解锁")
                .gameFont(.section, scale: scale)
                .foregroundStyle(BP.brandForest)
                .multilineTextAlignment(.center)

            // 正文区与右侧装饰横排（稿图：左侧进度条与说明，右侧 938b7b74）
            HStack(alignment: .bottom, spacing: 12 * scale) {
                VStack(alignment: .leading, spacing: 10 * scale) {
                    advancedUnlockConditionsRichText(scale: scale)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    BlueprintProgressBarRow(scale: scale, progress: displayedCombinedProgress)

                    Text(
                        isUnlocked
                            ? "已完成解锁条件，高级规划能力入口已开启"
                            : "完成 3 次今日远征 · 累计专注 3 小时 · 生成 1 张认知卡"
                    )
                        .gameFont(.hint, scale: scale)
                        .foregroundStyle(BP.captionGray)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                ZStack {
                    if isUnlocked {
                        bpImage(BlueprintPic.expeditionUnlockedArt, height: 118 * scale)
                            .frame(width: 104 * scale, alignment: .bottom)
                            .scaleEffect(unlockedArtVisible ? 1 : 0.82)
                            .opacity(unlockedArtVisible ? 1 : 0)
                    } else {
                        bpImage(BlueprintPic.expeditionCardTrailing, height: 118 * scale)
                            .frame(width: 100 * scale, alignment: .bottom)
                    }

                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color(red: 1.0, green: 0.95, blue: 0.45).opacity(0.55),
                                    .clear
                                ],
                                center: .center,
                                startRadius: 4 * scale,
                                endRadius: 56 * scale
                            )
                        )
                        .frame(width: 120 * scale, height: 120 * scale)
                        .scaleEffect(1 + unlockPulse)
                        .opacity(unlockGlowOpacity)

                    if !isUnlocked {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 19 * scale, weight: .bold))
                            .foregroundStyle(Color.white)
                            .frame(width: 34 * scale, height: 34 * scale)
                            .background(Color(red: 0.34, green: 0.52, blue: 0.84), in: Circle())
                            .rotationEffect(.degrees(lockIconRotation))
                            .scaleEffect(lockIconScale)
                            .shadow(color: .black.opacity(0.18), radius: 4 * scale, y: 1 * scale)
                    }
                }
                .frame(width: 108 * scale, height: 120 * scale, alignment: .bottom)
            }
        }
        .padding(.horizontal, 18 * scale)
        .padding(.bottom, 12 * scale)
        .frame(maxWidth: .infinity)
        .blueprintCard(scale: scale)
        .onAppear {
            lastKnownAdvancedUnlocked = isUnlocked
            unlockedArtVisible = isUnlocked
            displayedCombinedProgress = combinedUnlockProgress
        }
        .onChange(of: totalFocusMinutes) { _, _ in
            syncAdvancedUnlockPresentation()
            animateDisplayedProgressToCurrent()
        }
        .onReceive(NotificationCenter.default.publisher(for: .blueprintAdvancedUnlockProgressChanged)) { _ in
            syncAdvancedUnlockPresentation()
            animateDisplayedProgressToCurrent()
        }
    }

    private func animateDisplayedProgressToCurrent() {
        let target = combinedUnlockProgress
        withAnimation(.spring(response: 0.58, dampingFraction: 0.82)) {
            displayedCombinedProgress = target
        }
    }

    private func advancedUnlockConditionsRichText(scale: CGFloat) -> some View {
        let exp = min(3, BlueprintAdvancedUnlock.expeditionCompletions)
        let card = min(1, BlueprintAdvancedUnlock.cognitionCardsGenerated)
        let focusCap = 180
        let focusCur = max(0, min(totalFocusMinutes, focusCap))
        let focusLabel: String = {
            let h = focusCur / 60
            let m = focusCur % 60
            if focusCur >= focusCap { return "累计专注 3 / 3 小时" }
            if h > 0 { return "累计专注 \(h) 小时 \(m) 分 / 3 小时" }
            return "累计专注 \(focusCur) 分钟 / 3 小时"
        }()
        return VStack(alignment: .leading, spacing: 6 * scale) {
            Text("今日远征 \(exp) / 3")
            Text(focusLabel)
            Text("认知卡 \(card) / 1")
        }
        .gameFont(.chip, scale: scale)
        .foregroundStyle(BP.primaryText)
    }

    private func syncAdvancedUnlockPresentation() {
        let now = isUnlocked
        if !lastKnownAdvancedUnlocked, now {
            playUnlockAnimation()
        } else if now {
            unlockedArtVisible = true
        }
        lastKnownAdvancedUnlocked = now
    }

    private func playUnlockAnimation() {
        unlockedArtVisible = false
        unlockPulse = 0
        unlockGlowOpacity = 0
        lockIconRotation = 0
        lockIconScale = 1

        withAnimation(.spring(response: 0.22, dampingFraction: 0.62)) {
            lockIconScale = 1.22
            lockIconRotation = -10
            unlockGlowOpacity = 0.85
            unlockPulse = 0.22
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            withAnimation(.spring(response: 0.24, dampingFraction: 0.72)) {
                lockIconScale = 0.01
                lockIconRotation = 18
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
            withAnimation(.easeOut(duration: 0.28)) {
                unlockedArtVisible = true
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.36) {
            withAnimation(.easeOut(duration: 0.46)) {
                unlockGlowOpacity = 0
                unlockPulse = 0.46
            }
        }
    }
}

// MARK: Progress bar（综合解锁：标注 + 分段刻度 + 动效）

private struct BlueprintProgressBarRow: View {
    let scale: CGFloat
    /// 已做 0…1 钳制的展示进度（由外层 `spring` 驱动）。
    let progress: CGFloat

    @State private var fillHeadPulse: CGFloat = 1
    @State private var sweepLeading: CGFloat = -1
    @State private var sweepOpacity: CGFloat = 0
    /// 避免弹簧动画逐帧触发多次扫光；约对应「完成一项条件」的量级。
    @State private var lastSweepTriggerProgress: CGFloat = -0.2

    private var p: CGFloat { min(1, max(0, progress)) }

    private var percentText: String {
        "\(Int((p * 100).rounded()))%"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8 * scale) {
            HStack(alignment: .firstTextBaseline, spacing: 10 * scale) {
                VStack(alignment: .leading, spacing: 2 * scale) {
                    Text("综合解锁进度")
                        .gameFont(.captionHeavy, scale: scale)
                        .foregroundStyle(BP.primaryText)
                    Text("三项各占约 ⅓：每完成一项条件，总进度向前推进一格")
                        .gameFont(.caption, scale: scale)
                        .foregroundStyle(BP.captionGray)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 6 * scale)
                Text(percentText)
                    .gameFont(.rowTitle, scale: scale)
                    .foregroundStyle(BP.progressFill)
                    .contentTransition(.numericText())
                    .animation(.spring(response: 0.45, dampingFraction: 0.86), value: percentText)
            }

            GeometryReader { g in
                let w = max(g.size.width, 1)
                let h = max(g.size.height, 1)
                let fw = w * p
                let spacing = max(5.5 * scale, 5)
                let dotSz = 2.8 * scale

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(white: 0.9))

                    Capsule()
                        .strokeBorder(Color.black.opacity(0.05), lineWidth: 0.5)

                    // 三等分刻度（对应三项条件各贡献 ⅓）
                    HStack(spacing: 0) {
                        Rectangle()
                            .fill(Color.clear)
                            .frame(width: w / 3)
                        Rectangle()
                            .fill(Color.black.opacity(0.09))
                            .frame(width: 1, height: h * 0.65)
                        Rectangle()
                            .fill(Color.clear)
                            .frame(width: w / 3 - 1)
                        Rectangle()
                            .fill(Color.black.opacity(0.09))
                            .frame(width: 1, height: h * 0.65)
                        Spacer(minLength: 0)
                    }
                    .allowsHitTesting(false)

                    let maxDots = Swift.max(0, min(24, Int(Swift.max(0, w - fw - 6) / spacing)))
                    ForEach(0..<maxDots, id: \.self) { i in
                        Circle()
                            .fill(Color.gray.opacity(0.42))
                            .frame(width: dotSz, height: dotSz)
                            .position(x: fw + CGFloat(i + 1) * spacing, y: h / 2)
                    }

                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        BP.progressFill.opacity(0.95),
                                        BP.progressFill.opacity(0.78),
                                        BP.linkBlue.opacity(0.92),
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: max(fw - 0.5, 0))
                            .overlay(alignment: .leading) {
                                if fw > 14 {
                                    LinearGradient(
                                        colors: [
                                            Color.white.opacity(0),
                                            Color.white.opacity(0.55),
                                            Color.white.opacity(0),
                                        ],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                    .frame(width: min(40 * scale, fw * 0.55))
                                    .offset(x: sweepLeading * fw)
                                    .opacity(sweepOpacity)
                                    .allowsHitTesting(false)
                                }
                            }
                            .clipShape(Capsule())

                        if fw > 8 {
                            Circle()
                                .fill(Color.white.opacity(0.92))
                                .frame(width: 5.2 * scale, height: 5.2 * scale)
                                .scaleEffect(fillHeadPulse)
                                .shadow(color: BP.progressFill.opacity(0.45), radius: 3 * scale, y: 0)
                                .position(x: max(fw - 2.8 * scale, 2.8 * scale), y: h / 2)
                                .allowsHitTesting(false)
                        }
                    }
                }
                .frame(height: max(12 * scale, 11))
                .onChange(of: progress) { _, newRaw in
                    let n = min(1, max(0, newRaw))
                    let threshold: CGFloat = 0.075
                    if n - lastSweepTriggerProgress >= threshold {
                        lastSweepTriggerProgress = n
                        playProgressAdvanceEffects()
                    }
                }
            }
            .frame(height: max(12 * scale, 11))

            HStack(spacing: 0) {
                pillarLabel("今日远征", "每完成 1 次\n约 +11%")
                pillarLabel("累计专注", "满 3 小时\n约 +33%")
                pillarLabel("认知卡", "生成 1 张\n约 +33%")
            }
        }
        .onAppear {
            lastSweepTriggerProgress = min(1, max(0, progress))
        }
    }

    private func pillarLabel(_ title: String, _ subtitle: String) -> some View {
        VStack(alignment: .center, spacing: 3 * scale) {
            Text(title)
                .gameFont(.microHeavy, scale: scale)
                .foregroundStyle(BP.primaryText)
                .multilineTextAlignment(.center)
            Text(subtitle)
                .font(.system(size: 9 * scale, weight: .semibold))
                .foregroundStyle(BP.captionGray)
                .multilineTextAlignment(.center)
                .lineSpacing(1)
        }
        .frame(maxWidth: .infinity)
    }

    private func playProgressAdvanceEffects() {
        sweepLeading = -0.35
        sweepOpacity = 0
        fillHeadPulse = 1
        withAnimation(.easeOut(duration: 0.05)) {
            sweepOpacity = 1
        }
        withAnimation(.easeOut(duration: 0.62)) {
            sweepLeading = 1.15
        }
        withAnimation(.spring(response: 0.28, dampingFraction: 0.52)) {
            fillHeadPulse = 1.55
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.72)) {
                fillHeadPulse = 1
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
            withAnimation(.easeOut(duration: 0.25)) {
                sweepOpacity = 0
            }
        }
    }
}

// MARK: Card 2

private struct BlueprintFeaturePreviewCard: View {
    let scale: CGFloat
    @Binding var selectedTab: MainTab

    private let rows: [(String, String)] = [
        (BlueprintPic.rowCreateTerritory, "创建属于你的人生领地"),
        (BlueprintPic.rowPlanRoutes, "规划远征路线与关卡"),
        (BlueprintPic.rowStrategy, "查看领地攻略进度"),
        (BlueprintPic.rowCaptureTreasure, "攻占关卡，获得宝藏")
    ]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("解锁后你可以：")
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16 * scale)
                    .padding(.vertical, 10 * scale)
                    .background(BP.ribbonGreen)
                    .clipShape(
                        UnevenRoundedRectangle(
                            topLeadingRadius: 8 * scale,
                            bottomLeadingRadius: 0,
                            bottomTrailingRadius: 14 * scale,
                            topTrailingRadius: 0,
                            style: .continuous
                        )
                    )
                Spacer(minLength: 0)
            }

            HStack(alignment: .top, spacing: 10 * scale) {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                        HStack(alignment: .center, spacing: 10 * scale) {
                            bpImage(row.0, height: 26 * scale)
                                .frame(width: 28 * scale, alignment: .center)

                            Text(row.1)
                                .gameFont(.chip, scale: scale)
                                .foregroundStyle(BP.primaryText)
                                .fixedSize(horizontal: false, vertical: true)

                            Spacer(minLength: 0)
                        }
                        .padding(.vertical, 10 * scale)

                        if index < rows.count - 1 {
                            Divider()
                                .background(Color.black.opacity(0.08))
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                bpImage(BlueprintPic.ribbonRowRightArt, height: 154 * scale)
                    .frame(maxWidth: 150 * scale)
                    .frame(height: 172 * scale)
                    .clipped()
            }
            .padding(.horizontal, 14 * scale)
            .padding(.top, 14 * scale)
            .padding(.bottom, 10 * scale)

            Button {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                    selectedTab = .action
                }
            } label: {
                Text("[ 去 RMP 累积专注时长 ]")
                    .gameFont(.rowTitle, scale: scale)
                    .foregroundStyle(BP.linkBlue)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12 * scale)
            }
            .buttonStyle(RMPFocusButtonStyle(scale: scale))
        }
        .blueprintCard(scale: scale)
    }
}

// MARK: Card 3

private struct BlueprintTodayCard: View {
    @Environment(\.applicationIntent) private var applicationIntent
    private var todayFocusSeconds: Int { applicationIntent.blueprintViewState.todayFocusSeconds }
    let scale: CGFloat

    private var todayFocusMinutesText: String {
        "\(max(0, Int((Double(todayFocusSeconds) / 60.0).rounded())))分钟"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8 * scale) {
                Image(systemName: "chart.bar.fill")
                    .gameFont(.statValue, scale: scale)
                    .foregroundStyle(BP.linkBlue)

                Text("今日成果")
                    .font(.system(size: 19 * scale, weight: .heavy))
                    .foregroundStyle(BP.brandForest)
            }
            .padding(.bottom, 10 * scale)

            HStack(alignment: .center, spacing: 12 * scale) {
                VStack(alignment: .leading, spacing: 8 * scale) {
                    todayLinePlain(scale: scale, bold: todayFocusMinutesText)
                    lootLine(scale: scale)
                    Button {
                        addOneHourFocusForTesting()
                    } label: {
                        Text("测试专注 +1小时")
                            .gameFont(.bodyBold, scale: scale)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10 * scale)
                            .padding(.vertical, 6 * scale)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(BP.linkBlue)
                            )
                    }
                    .buttonStyle(.plain)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                bpImage(BlueprintPic.todayResultsArt, height: 98 * scale)
                    .frame(width: 108 * scale, height: 98 * scale)
            }
            .padding(14 * scale)
            .background(
                RoundedRectangle(cornerRadius: BP.innerRadius * scale, style: .continuous)
                    .fill(BP.innerCream)
                    .overlay {
                        RoundedRectangle(cornerRadius: BP.innerRadius * scale, style: .continuous)
                            .strokeBorder(Color(red: 0.55, green: 0.72, blue: 0.45).opacity(0.45), lineWidth: 1)
                    }
            )
            .padding(.bottom, 4 * scale)
        }
        .padding(16 * scale)
        .blueprintCard(scale: scale)
    }

    private func todayLinePlain(scale: CGFloat, bold: String) -> some View {
        (Text("累计专注：").foregroundStyle(BP.primaryText)
            + Text(bold).foregroundStyle(BP.growthGreen).fontWeight(.bold))
            .gameFont(.rowTitle, scale: scale)
    }

    private func lootLine(scale: CGFloat) -> some View {
        (Text("战利品倍率：")
            .foregroundStyle(BP.primaryText)
            + Text("x1.5 ").foregroundStyle(BP.growthGreen).fontWeight(.semibold)
            + Text("(再专注15分钟升至x2.0)").foregroundStyle(BP.primaryText.opacity(0.92)))
            .gameFont(.chip, scale: scale)
    }

    private func addOneHourFocusForTesting() {
        Task { _ = await applicationIntent.addBlueprintFocusForTesting(seconds: 3600, minutes: 60) }
    }
}

// MARK: Card chrome & button

private extension View {
    func blueprintCard(scale: CGFloat) -> some View {
        self
            .background {
                RoundedRectangle(cornerRadius: BP.cardRadius * scale, style: .continuous)
                    .fill(Color.white)
                    .shadow(color: Color.black.opacity(0.12), radius: 14 * scale, y: 5 * scale)
            }
    }
}

struct RMPFocusButtonStyle: ButtonStyle {
    var scale: CGFloat = 1

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .background {
                RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                    .fill(BP.linkBlue.opacity(configuration.isPressed ? 0.14 : 0))
            }
            .animation(.spring(response: 0.2, dampingFraction: 0.75), value: configuration.isPressed)
    }
}

#if DEBUG
private struct BlueprintPagePreviewHarness: View {
    @State private var tab = MainTab.blueprint

    var body: some View {
        GamePageContainer(
            fullBackgroundName: BlueprintPic.previewBackground,
            selectedTab: $tab
        ) {
            BlueprintPageOverlayContent(selectedTab: $tab)
        }
    }
}

#Preview("Blueprint overlay") {
    BlueprintPagePreviewHarness()
}
#endif
