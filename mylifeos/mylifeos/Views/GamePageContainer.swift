//
//  GamePageContainer.swift
//  mylifeos
//
//  每页一张完整全屏插画底图 + 透明 ScrollView + 悬浮底栏；禁止统一绿地 / 额外不连续补图。
//

import SwiftUI
import UIKit

enum GamePageLayout {
    /// 悬浮 TabBar + Home Indicator，ScrollView 底部留白避免内容被挡住
    static let scrollBottomInset: CGFloat = 140

    /// 认知主页 `List`：底栏（`BottomNavigationView` 约 74 + 内外边距）+ Home 条 + 右下角宠物压区，避免最后一栏被裁切。
    static func insightMainListBottomInset() -> CGFloat {
        let tabBarBlock: CGFloat = 74 + 6 + 12
        return tabBarBlock + AppSafeAreaInset.keyWindowBottom() + 96
    }

    /// 行动 Tab：`BottomNavigationView` 悬浮条（约 74 + overlay 留白）+ Home Indicator + 宠物压区；
    /// 由 `GamePageContainer` / 远征列表共用 **同一数值**，避免出现「外层 + 主页 padding」双算或 Hosting 白条。
    static func actionTabFloatingBottomInset() -> CGFloat {
        let tabBarBlock: CGFloat = 74 + 8 + 12
        return tabBarBlock + AppSafeAreaInset.keyWindowBottom() + 56
    }

    /// 远征岛屿主页无悬浮底栏：Home 条 + 少量呼吸边距。
    static func actionExpeditionHomeBottomInset() -> CGFloat {
        max(AppSafeAreaInset.keyWindowBottom(), 8) + 12
    }

    /// 基地 Tab：悬浮底栏 + Home Indicator，底部事件模块不被遮挡。
    static func baseTabBottomInset() -> CGFloat {
        let tabBarBlock: CGFloat = 74 + 6 + 16
        return tabBarBlock + AppSafeAreaInset.keyWindowBottom() + 8
    }

    /// 行动页沉浸子流程（沙滩步进等）写入后，全局 Tab 容器强制隐藏底栏与宠物。
    static let actionTabSuppressGlobalChromeKey = "action_tab_suppress_global_chrome_v1"
    /// 与 `actionTabSuppressGlobalChromeKey` 分离：胜利结算等全屏页不隐藏 Tab 底图，避免首帧未铺满时底栏区露出黑底。
    static let actionTabSuppressTabBackgroundKey = "action_tab_suppress_tab_background_v1"
    /// 行动页处于专注胜利结算链时写入；Tab 容器强制保留底图（同帧读 UserDefaults，不依赖 @AppStorage 刷新延迟）。
    static let actionTabVictorySettlementKey = "action_tab_victory_settlement_v1"
    /// 沙滩步进专注 overlay：与 `actionFocusStepImmersive` 通知同步，供容器冷启动 / 切 Tab 后从 UserDefaults 恢复。
    static let actionTabFocusStepImmersiveKey = "action_tab_focus_step_immersive_v1"
    /// 宠物帮助菜单跨 Tab 路由：先写入再切认知 Tab，由 `InsightPageContent.onAppear` 消费，避免通知早于视图挂载。
    static let pendingCompanionInsightFlowKey = "pending_companion_insight_flow_v1"
    /// 「复盘调整 · 烦恼 SOP」弹窗选中的怪兽 ID，由认知 Tab 消费后清除。
    static let pendingCompanionReviewMonsterIdKey = "pending_companion_review_monster_id_v1"

    /// 进程冷启动时清上次会话残留的沉浸标记，避免行动 Tab 首屏只露出草绿色兜底、全屏插画不显示。
    static func resetStaleActionTabChromeFlagsOnColdLaunch() {
        UserDefaults.standard.set(false, forKey: actionTabSuppressTabBackgroundKey)
        UserDefaults.standard.set(false, forKey: actionTabSuppressGlobalChromeKey)
        UserDefaults.standard.set(false, forKey: actionTabFocusStepImmersiveKey)
        UserDefaults.standard.set(false, forKey: actionTabVictorySettlementKey)
    }
}

/// 通用页面容器：`fullBackgroundName` 为当前页整张全屏插画（铺满含 Home Indicator 区域）。
struct GamePageContainer<Content: View>: View {
    @EnvironmentObject private var gameState: GameState
    let fullBackgroundName: String
    @Binding var selectedTab: MainTab
    let forceHideGlobalChrome: Bool
    /// Keep content lazy so tab switch can rebuild the routed page.
    private let contentBuilder: () -> Content

    /// 双击宠物打开「我的伙伴」
    @State private var presentMyPartnerPage = false
    /// 单击宠物打开「我可以帮你」菜单
    @State private var showCompanionHelpMenu = false
    /// 「开始今天一局」选择弹窗
    @State private var showTodaySessionPicker = false
    /// 「复盘调整」选择弹窗
    @State private var showReviewAdjustPicker = false
    /// 子页面可通过通知控制是否临时隐藏底栏（用于全屏流程页）
    @State private var hideBottomBarForOverlay = false
    @State private var actionFocusStepImmersive = false
    /// 作战档案 / 成长记录等子页自带全屏底图时，隐藏 Tab 容器底图，避免双层背景拼接。
    @State private var suppressTabBackgroundForOverlay = false
    /// 子页面可通知容器临时隐藏右下宠物（如荣耀宝箱开启页希望页面更干净，无浮动元素）。
    @State private var hideCompanionOrbForOverlay = false
    /// 用户设置在「荣耀 · 设置」中关闭右下角伙伴时使用。
    @AppStorage("ui_show_corner_companion_v1") private var cornerCompanionOrbUserEnabled = true
    @AppStorage(GamePageLayout.actionTabSuppressGlobalChromeKey) private var actionTabSuppressGlobalChrome = false
    @AppStorage(GamePageLayout.actionTabSuppressTabBackgroundKey) private var actionTabSuppressTabBackground = false
    @AppStorage(GamePageLayout.actionTabVictorySettlementKey) private var actionTabVictorySettlement = false
    @AppStorage(GamePageLayout.actionTabFocusStepImmersiveKey) private var actionTabFocusStepImmersiveStored = false
    /// 行动页「晋级挑战 / 段位庆祝」嵌在外层 `ScrollView` 内时，会抢走子视图点击；由行动页发通知临时锁死纵向滚动。
    @State private var lockMainVerticalScroll = false
    @AppStorage("app_skin_v1") private var appSkinRawValue: String = AppSkin.defaultSkin.rawValue

    init(
        fullBackgroundName: String,
        selectedTab: Binding<MainTab>,
        forceHideGlobalChrome: Bool = false,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.fullBackgroundName = fullBackgroundName
        self._selectedTab = selectedTab
        self.forceHideGlobalChrome = forceHideGlobalChrome
        self.contentBuilder = content
    }

    /// 全局底栏是否显示（以子页通知为准；勿单独读可能过期的 `@AppStorage` 沉浸标记，否则冷启动行动 Tab 会误藏底栏/宠物）。
    private var shouldShowBottomNavigationBar: Bool {
        !forceHideGlobalChrome && !hideBottomBarForOverlay && !actionFocusStepImmersive
    }

    /// 全局右下角宠物：五个主 Tab 均显示（联盟页亦保留）；沉浸行动子流程时隐藏。
    private var shouldShowCompanionOrb: Bool {
        guard !forceHideGlobalChrome, cornerCompanionOrbUserEnabled, !hideCompanionOrbForOverlay else { return false }
        return !actionFocusStepImmersive
    }

    private var suppressBottomChromeInset: Bool {
        forceHideGlobalChrome || hideBottomBarForOverlay
            || actionFocusStepImmersive
            || (selectedTab == .action && (actionTabSuppressGlobalChrome || actionTabFocusStepImmersiveStored))
    }

    /// 行动 Tab：胜利结算须保留 Tab 底图；沉浸步进页隐藏底图。用 `@AppStorage` 驱动刷新，避免冷启动只写 UserDefaults 时容器不重绘而露出窗口黑底。
    private var effectiveSuppressTabBackground: Bool {
        if selectedTab == .action {
            if actionTabVictorySettlement {
                return false
            }
            return actionTabSuppressTabBackground
        }
        return suppressTabBackgroundForOverlay
    }

    private var effectiveSuppressBottomChromeInset: Bool {
        if selectedTab == .action {
            return UserDefaults.standard.bool(forKey: GamePageLayout.actionTabSuppressGlobalChromeKey)
                || UserDefaults.standard.bool(forKey: GamePageLayout.actionTabFocusStepImmersiveKey)
        }
        return suppressBottomChromeInset
    }

    var body: some View {
        let unlocked = privileges(forRankIndex: gameState.rankIndex, accumulatedActiveDays: gameState.accumulatedActiveDays)
        let resolvedSkin = unlocked.canSwitchSkin ? (AppSkin(rawValue: appSkinRawValue) ?? .defaultSkin) : .defaultSkin
        ZStack(alignment: .top) {
            /// 行动 Tab 底图首帧 / List 空白区未铺满时，用插画底部草绿色兜底，避免 Home Indicator 区露出 UIWindow 黑底。
            if selectedTab == .action {
                Color(red: 0.0, green: 0.09, blue: 0.16)
                    .ignoresSafeArea()
            }
            if !effectiveSuppressTabBackground {
                fullScreenBackdrop
            }
            AppTheme.backgroundTint(for: resolvedSkin)
                .ignoresSafeArea()

            let bouncyTabs = selectedTab == .alliance || selectedTab == .blueprint
            // 认知页根视图内含 `List`（烦恼列表 + 滑动操作）；再包一层外层 `ScrollView` 会导致内层高度塌缩、整页只剩底图。
            if selectedTab == .insight {
                contentBuilder()
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    // safeAreaInset 只调整 List 的可滚动范围，不收缩渲染帧，避免卡片在帧边界被裁断
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        Color.clear.frame(height: effectiveSuppressBottomChromeInset ? 0 : GamePageLayout.insightMainListBottomInset())
                    }
            } else if selectedTab == .action {
                // 远征主页全屏贴底 + 自行避让悬浮 Tab；外层再叠 safeAreaInset 会在底栏区露出 `0.09` 兜底色黑带（与蓝图 Tab 同策略）。
                contentBuilder()
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            } else if selectedTab == .honor {
                // 荣耀页内含 `GeometryReader` + 自带 `ScrollView`；须占满 Tab 容器高度，否则 GeometryReader 塌缩为 0 整页为空。
                tabFillHeightContent(bottomInset: GamePageLayout.scrollBottomInset)
            } else if selectedTab == .base {
                tabFillHeightContent(bottomInset: GamePageLayout.baseTabBottomInset())
            } else if selectedTab == .blueprint {
                // 蓝图远征热区使用 UIKit 单击/双击手势；外层 `ScrollView` 会抢触摸、导致领地点击无响应。
                contentBuilder()
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    // 蓝图主图本身已全屏铺满；这里不要再人为加底部留白，否则会在底栏上方出现与底图不一致的空白带。
            } else {
                ScrollView(.vertical, showsIndicators: bouncyTabs) {
                    contentBuilder()
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, GamePageLayout.scrollBottomInset)
                }
                .scrollDisabled(lockMainVerticalScroll)
                .scrollContentBackground(.hidden)
                .background(Color.clear)
                .contentShape(Rectangle())
                .scrollBounceBehavior(bouncyTabs ? .always : .automatic, axes: .vertical)
            }
        }
        .statusBarHidden(true)
        .overlay(StatusBarHiddenBridge(hidden: true).frame(width: 0, height: 0).allowsHitTesting(false))
        .overlay(alignment: .bottomTrailing) {
            if shouldShowCompanionOrb {
                GamePageCompanionOrb(
                    screenWidth: UIScreen.main.bounds.width,
                    selectedTab: $selectedTab,
                    showPartnerSheet: $presentMyPartnerPage,
                    showHelpMenu: $showCompanionHelpMenu
                )
                .zIndex(300)
            }
        }
        .overlay {
            if showCompanionHelpMenu {
                CompanionHelpMenuOverlay(isPresented: $showCompanionHelpMenu) { action in
                    handleCompanionHelpAction(action)
                }
                .zIndex(400)
            }
        }
        .overlay {
            if showTodaySessionPicker {
                CompanionTodaySessionPickerOverlay(isPresented: $showTodaySessionPicker) { selection in
                    beginTodaySessionFromCompanionSelection(selection)
                }
                .zIndex(401)
            }
        }
        .overlay {
            if showReviewAdjustPicker {
                CompanionReviewAdjustPickerOverlay(isPresented: $showReviewAdjustPicker) { selection in
                    beginReviewAdjustFromCompanionSelection(selection)
                }
                .zIndex(401)
            }
        }
        .fullScreenCover(isPresented: $presentMyPartnerPage) {
            MyPartnerPageView()
        }
        .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
        .ignoresSafeArea()
        .onReceive(NotificationCenter.default.publisher(for: .insightOverlayModeChanged)) { note in
            if let hidden = note.object as? Bool {
                hideBottomBarForOverlay = hidden
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .actionFocusStepImmersive)) { note in
            if let immersive = note.object as? Bool {
                actionFocusStepImmersive = immersive
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .insightSuppressTabBackground)) { note in
            if let suppressed = note.object as? Bool {
                suppressTabBackgroundForOverlay = suppressed
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .gameContainerHideCompanionOrb)) { note in
            if let hidden = note.object as? Bool {
                hideCompanionOrbForOverlay = hidden
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .actionMainVerticalScrollLockChanged)) { note in
            if let locked = note.object as? Bool {
                lockMainVerticalScroll = locked
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .blueprintRequestStartTodaySession)) { _ in
            showTodaySessionPicker = true
        }
        .onChange(of: selectedTab) { oldTab, newTab in
            ButtonSFXManager.shared.currentModule = sfxModule(for: newTab)
            presentMyPartnerPage = false
            showCompanionHelpMenu = false
            showTodaySessionPicker = false
            showReviewAdjustPicker = false
            actionFocusStepImmersive = false
            /// 切 Tab 先恢复宠物；目标 Tab 子页 `onAppear` 会按需再次隐藏。
            if oldTab != newTab {
                hideCompanionOrbForOverlay = false
            }

            if newTab == .action {
                if oldTab != .action {
                    reconcileActionTabChromeFromPersistedFlags()
                }
            } else if oldTab == .action, newTab != .insight {
                hideBottomBarForOverlay = false
                suppressTabBackgroundForOverlay = false
            }

            /// 离开认知 Tab 时才恢复底栏；切到认知（如宠物菜单「我有目标想做」）勿抢先置 false，由认知页 `postInsightOverlayChrome` 决定。
            if oldTab == .insight, newTab != .insight {
                hideBottomBarForOverlay = false
                suppressTabBackgroundForOverlay = false
            }
        }
        .onChange(of: actionTabSuppressGlobalChrome) { _, _ in
            reconcileActionTabChromeFromPersistedFlags()
        }
        .onChange(of: actionTabSuppressTabBackground) { _, _ in
            reconcileActionTabChromeFromPersistedFlags()
        }
        .onChange(of: actionTabFocusStepImmersiveStored) { _, _ in
            reconcileActionTabChromeFromPersistedFlags()
        }
        .onChange(of: actionTabVictorySettlement) { _, _ in
            reconcileActionTabChromeFromPersistedFlags()
        }
        .onAppear {
            ButtonSFXManager.shared.installIfNeeded()
            ButtonSFXManager.shared.currentModule = sfxModule(for: selectedTab)
            /// 冷启动默认在行动 Tab 时，勿用上次会话残留的 AppStorage 沉浸标记抢先隐藏 chrome；
            /// 等 `ActionPageContent.onAppear` 同步后再决定是否隐藏。
            if selectedTab != .action {
                reconcileActionTabChromeFromPersistedFlags()
            } else {
                hideBottomBarForOverlay = false
                hideCompanionOrbForOverlay = false
                actionFocusStepImmersive = false
                suppressTabBackgroundForOverlay = false
                actionTabSuppressTabBackground = false
                actionTabFocusStepImmersiveStored = false
                actionTabSuppressGlobalChrome = false
            }
        }
    }

    /// 行动子流程通过通知改 chrome，但冷启动 / 首帧时通知可能早于 `onReceive`；以 AppStorage 为准恢复底图与底栏。
    private func reconcileActionTabChromeFromPersistedFlags() {
        guard selectedTab == .action else { return }
        if actionTabVictorySettlement {
            suppressTabBackgroundForOverlay = false
            actionFocusStepImmersive = false
            hideBottomBarForOverlay = actionTabSuppressGlobalChrome
            return
        }
        suppressTabBackgroundForOverlay = actionTabSuppressTabBackground
        hideBottomBarForOverlay = actionTabSuppressGlobalChrome
        actionFocusStepImmersive = actionTabFocusStepImmersiveStored
    }

    /// 荣耀 / 基地等内含 `GeometryReader` 的 Tab：须占满容器高度，否则内层 GeometryReader 塌缩为 0、整页只剩底图。
    @ViewBuilder
    private func tabFillHeightContent(bottomInset: CGFloat) -> some View {
        contentBuilder()
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                Color.clear.frame(height: effectiveSuppressBottomChromeInset ? 0 : bottomInset)
            }
    }

    /// 使用物理屏幕 bounds 铺满（含刘海 / Home Indicator 条带），避免出现底部「安全区白条」断层。
    private var fullScreenBackdrop: some View {
        let crop = selectedTab.fullScreenBackgroundBottomPaintedTabBarCrop
        let bgYOffset = selectedTab.fullScreenBackgroundVerticalOffset
        let bounds = UIScreen.main.bounds
        let w = bounds.width
        let h = bounds.height
        return Group {
            if let bg = UIImage(named: fullBackgroundName) {
                Image(uiImage: bg)
                    .renderingMode(.original)
                    .interpolation(.high)
                    .antialiased(true)
                    .resizable()
                    .scaledToFill()
            } else if let fallback = UIImage(named: "img_bg_main") {
                // Keep the original art direction when a tab asset name drifts.
                Image(uiImage: fallback)
                    .renderingMode(.original)
                    .interpolation(.high)
                    .antialiased(true)
                    .resizable()
                    .scaledToFill()
            } else {
                Color.clear
            }
        }
        .frame(width: w, height: h + crop, alignment: .top)
        .frame(width: w, height: h, alignment: .top)
        .clipped()
        .frame(width: w, height: h)
        .offset(y: bgYOffset)
        .position(x: w / 2, y: h / 2)
        .allowsHitTesting(false)
    }

    private func sfxModule(for tab: MainTab) -> ButtonSFXModule {
        switch tab {
        case .blueprint: return .blueprint
        case .insight: return .insight
        case .action: return .action
        case .honor: return .honor
        case .alliance: return .alliance
        case .base: return .blueprint
        }
    }

    private func handleCompanionHelpAction(_ action: CompanionHelpAction) {
        switch action {
        case .todaySession:
            showTodaySessionPicker = true
        case .reviewAdjust:
            showReviewAdjustPicker = true
        case .worry, .goal, .taskTooHard, .freeChat:
            if selectedTab == .insight {
                DispatchQueue.main.async {
                    NotificationCenter.default.post(
                        name: .companionHelpRouteInsightFlow,
                        object: ["flow": action.rawValue]
                    )
                }
            } else {
                UserDefaults.standard.set(action.rawValue, forKey: GamePageLayout.pendingCompanionInsightFlowKey)
                selectedTab = .insight
            }
        }
    }

    private func beginReviewAdjustFromCompanionSelection(_ selection: CompanionReviewAdjustSelection) {
        switch selection.kind {
        case let .territory(taskId, stepTitle, sourceRaw, levelOrder, stepIndex):
            selectedTab = .action
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                var payload: [String: Any] = [
                    "stepTitle": stepTitle,
                    "sourceRaw": sourceRaw,
                    "levelOrder": levelOrder,
                    "stepIndex": stepIndex,
                ]
                if let taskId = taskId?.trimmingCharacters(in: .whitespacesAndNewlines), !taskId.isEmpty {
                    payload["taskId"] = taskId
                }
                NotificationCenter.default.post(
                    name: .companionRequestOpenTerritoryExecutionFeedback,
                    object: payload
                )
            }
        case let .worrySOP(monsterId, _):
            let mid = monsterId.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !mid.isEmpty else { return }
            UserDefaults.standard.set(mid, forKey: GamePageLayout.pendingCompanionReviewMonsterIdKey)
            UserDefaults.standard.set(
                CompanionHelpAction.reviewAdjust.rawValue,
                forKey: GamePageLayout.pendingCompanionInsightFlowKey
            )
            selectedTab = .insight
            DispatchQueue.main.async {
                NotificationCenter.default.post(
                    name: .companionHelpRouteInsightFlow,
                    object: ["flow": CompanionHelpAction.reviewAdjust.rawValue]
                )
            }
        }
    }

    private func beginTodaySessionFromCompanionSelection(_ selection: CompanionTodaySessionSelection) {
        if selection.persistDailyTarget {
            if let minutes = selection.dailyTargetMinutes {
                try? LegacyRuntimeBoundary.send(
                    .setInteger(
                        max(1, minutes),
                        key: LegacyRuntimeKey.actionFocusDailyTargetMinutesV1.rawValue
                    )
                )
            }
            try? LegacyRuntimeBoundary.send(
                .setString(
                    selection.dailyTargetTaskId ?? "",
                    key: LegacyRuntimeKey.actionFocusDailyTargetTaskIdV1.rawValue
                )
            )
        }
        selectedTab = .action
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            var payload: [String: Any] = [
                "forceAbyss": false,
                "stepTitle": selection.stepTitle,
                "stepMinutes": selection.minutes,
            ]
            if let taskId = selection.taskId?.trimmingCharacters(in: .whitespacesAndNewlines), !taskId.isEmpty {
                payload["taskId"] = taskId
            }
            if let monsterId = selection.monsterId?.trimmingCharacters(in: .whitespacesAndNewlines), !monsterId.isEmpty {
                payload["monsterId"] = monsterId
            }
            if let sopRowId = selection.sopRowId?.trimmingCharacters(in: .whitespacesAndNewlines), !sopRowId.isEmpty {
                payload["sopRowId"] = sopRowId
            }
            NotificationCenter.default.post(name: .insightRequestOpenActionFocus, object: payload)
        }
    }
}

extension Notification.Name {
    static let insightOverlayModeChanged = Notification.Name("insightOverlayModeChanged")
    /// 子页使用独立全屏底图时设为 `true`，`GamePageContainer` 不再绘制 Tab 默认底图。
    static let insightSuppressTabBackground = Notification.Name("insightSuppressTabBackground")
    /// 子页面（如荣耀宝箱开启页）请求 `GamePageContainer` 临时隐藏右下角宠物：`object` 为 `Bool`。
    static let gameContainerHideCompanionOrb = Notification.Name("gameContainerHideCompanionOrb")
    static let openHonorRankDetail = Notification.Name("openHonorRankDetail")
    /// 任意 Tab 请求跳转荣耀页「段位详情」：`HomeView` 负责切 Tab + `route`。
    static let navigateToHonorRankDetail = Notification.Name("navigateToHonorRankDetail")
    /// 二级世界页请求回到行动页的「我的世界」总览。
    static let actionRequestOpenMyWorldOverview = Notification.Name("actionRequestOpenMyWorldOverview")
    /// 从认知页继续驯服进入行动专注页（先切到行动 tab）。
    static let insightRequestOpenActionFocus = Notification.Name("insightRequestOpenActionFocus")
    /// 从认知页继续驯服直接打开行动页「契约决策」页。
    static let insightRequestOpenActionCovenant = Notification.Name("insightRequestOpenActionCovenant")
    /// HomeView 转发到行动页内部：展示契约决策页。
    static let insightShowActionCovenant = Notification.Name("insightShowActionCovenant")
    /// 认知页确认后：将 SOP 任务同步到行动页统一任务列表。
    static let insightAppendCognitionSOPTasks = Notification.Name("insightAppendCognitionSOPTasks")
    /// 行动页触发的版本更新信号：要求认知页下轮开启专家级排雷对话。
    static let insightVersionUpdateRequired = Notification.Name("insightVersionUpdateRequired")
    /// `GameState` / `CognitionViewModel` 写完「驯服怪兽」UserDefaults 后广播，`调整 SOP` 等页据此刷新。
    static let insightTamingMonstersDidPersist = Notification.Name("insightTamingMonstersDidPersist")
    /// 切到行动页后，自动直达计时中的专注战斗界面。
    static let insightRequestAutoStartActionFocus = Notification.Name("insightRequestAutoStartActionFocus")
    /// 从行动页回跳认知页，直接打开指定烦恼的「调整 SOP」。
    static let actionRequestOpenInsightAdjustSOP = Notification.Name("actionRequestOpenInsightAdjustSOP")
    /// 行动页专注完成后回传给认知页：用于标记对应 SOP 步骤完成。
    static let insightActionFocusStepCompleted = Notification.Name("insightActionFocusStepCompleted")
    /// 行动页专注结束后直接写入 UserDefaults 完成记录，并广播此信号让 CognitionViewModel 重载缓存。
    static let insightSOPModuleStepCompleted = Notification.Name("insightSOPModuleStepCompleted")
    /// `object` 为 `Bool`：为 true 时锁死 `GamePageContainer` 主纵向滚动（行动页晋级流程专用）。
    static let actionMainVerticalScrollLockChanged = Notification.Name("actionMainVerticalScrollLockChanged")
    /// 沙滩专注步进页沉浸模式：`true` 时强制隐藏全局底栏（优先级高于 `insightOverlayModeChanged`）。
    static let actionFocusStepImmersive = Notification.Name("actionFocusStepImmersive")
    /// 行动远征主页：父级透明点击代理请求打开「今日第一步」弹窗。
    static let actionRequestOpenFirstStepDialog = Notification.Name("actionRequestOpenFirstStepDialog")
    /// `object` 为 `Bool`：第一步弹窗或 AI 拆解弹窗展示时，父级透明点击代理必须暂停命中。
    static let actionFirstStepDialogOverlayActiveChanged = Notification.Name("actionFirstStepDialogOverlayActiveChanged")
    /// 行动远征主页：结算奖励领取后，请路线组件播放小人前进与晶石领取动效（`userInfo`: token/startRounds/endRounds）。
    static let actionExpeditionRouteAdvanceRequested = Notification.Name("actionExpeditionRouteAdvanceRequested")
    /// 新手远征结算奖励：保持新手页展示，并在该页播放小人前进、晶石领取与礼花动效。
    static let starterGuideBeginnerExpeditionRewardRequested = Notification.Name("starterGuideBeginnerExpeditionRewardRequested")
    /// 新手远征专注页已切入倒计时：父级此时才显示行动容器，避免露出行动主页。
    static let starterGuideBeginnerExpeditionFocusPresented = Notification.Name("starterGuideBeginnerExpeditionFocusPresented")
    /// `action_tasks_v2` 被认知装配等外部路径改写后广播，行动页据此刷新内存中的任务数组。
    static let actionTasksStoreDidMutateExternally = Notification.Name("actionTasksStoreDidMutateExternally")
    /// 容器层请求蓝图页直接打开「新建领地」。
    static let blueprintRequestCreateTerritory = Notification.Name("blueprintRequestCreateTerritory")
    /// 蓝图 Tab 主按钮「今天远征」：打开宠物同款今日专注选择弹窗。
    static let blueprintRequestStartTodaySession = Notification.Name("blueprintRequestStartTodaySession")
    /// 蓝图「开始远征」：切行动 Tab 并带上主线任务 id（由 HomeView 转发为 `insightRequestAutoStartActionFocus`）。
    static let blueprintRequestOpenExpeditionMainTask = Notification.Name("blueprintRequestOpenExpeditionMainTask")
    /// 关卡页发起的专注结算结束后：回蓝图 Tab 并自动重新打开对应领地关卡全屏（`object`: `["sourceRaw": TaskItemSource.rawValue]`）。
    static let blueprintResumeTerritoryDetailAfterActionFocus = Notification.Name("blueprintResumeTerritoryDetailAfterActionFocus")
    /// 蓝图长期停滞 → 认知：切换 Tab 后由 HomeView 转发 `insightRequestBlueprintStagnationContinue`。
    static let blueprintRequestOpenCognitionStagnation = Notification.Name("blueprintRequestOpenCognitionStagnation")
    /// HomeView 转发：认知页落地后创建「{领域}启动困难卡」立项。
    static let insightRequestBlueprintStagnationContinue = Notification.Name("insightRequestBlueprintStagnationContinue")
    /// 高级蓝图解锁进度变化（今日远征次数 / 认知卡计数等），用于 UI 刷新与解锁动画。
    static let blueprintAdvancedUnlockProgressChanged = Notification.Name("blueprintAdvancedUnlockProgressChanged")
    /// 荣耀主页「回顾认知卡」：切到认知 Tab。
    static let honorRequestOpenCognitionCards = Notification.Name("honorRequestOpenCognitionCards")
    /// 荣耀主页「明日继续挑战」：切到行动 Tab。
    static let honorRequestContinueTomorrowChallenge = Notification.Name("honorRequestContinueTomorrowChallenge")
    /// 宠物帮助菜单：认知 Tab 内落地具体子流程（`object`: `["flow": CompanionHelpAction.rawValue]`）。
    static let companionHelpRouteInsightFlow = Notification.Name("companionHelpRouteInsightFlow")
    /// 宠物「领地任务复盘」：切行动 Tab 后打开执行反馈页（`object`: taskId / stepTitle / sourceRaw / levelOrder / stepIndex）。
    static let companionRequestOpenTerritoryExecutionFeedback = Notification.Name("companionRequestOpenTerritoryExecutionFeedback")
    /// 「我有目标想做」结果页跳转蓝图领地（`object`: sourceRaw / levelOrder / routeTab）。
    static let insightRequestOpenGoalBlueprintMap = Notification.Name("insightRequestOpenGoalBlueprintMap")
}

// MARK: - 全局右下角宠物（可拖动、无底框）

private struct GamePageCompanionOrb: View {
    /// 与设计稿横向 473 对齐
    private static let refWidth: CGFloat = 473

    let screenWidth: CGFloat
    @Binding var selectedTab: MainTab
    private var actionTasksStore: String {
        LegacyRuntimeBoundary.string(for: .actionTasksV2)
    }
    @AppStorage("blueprint_created_sources_v1") private var createdSourcesStore: String = ""

    /// 双击后在全屏封面展示「我的伙伴」页
    @Binding var showPartnerSheet: Bool
    /// 单击打开「我可以帮你」菜单
    @Binding var showHelpMenu: Bool

    private var scale: CGFloat { max(screenWidth / Self.refWidth, 0.82) }

    /// 显示区域边长（逻辑点），较此前更大
    private var edge: CGFloat { 168 * scale }

    private var liftsAboveTabChrome: CGFloat { AppSafeAreaInset.keyWindowBottom() + 112 }

    @AppStorage("companion_orb_offset_x_v1") private var storedOffsetX: Double = 0
    @AppStorage("companion_orb_offset_y_v1") private var storedOffsetY: Double = 0
    /// 各次拖动手势结束后的累计偏移（跨 Tab 持久化）
    @State private var accumulatedOffset = CGSize.zero
    @State private var liveDragOffset = CGSize.zero
    @State private var showAdviceBubble = true
    @State private var showAdviceDetail = false
    @State private var animatedTerritoryProgress: Double = 0
    @State private var adviceToneIndex: Int = 0
    @ObservedObject private var expeditionBlueprint = ExpeditionBlueprintStore.shared

    private var totalOffset: CGSize {
        CGSize(
            width: accumulatedOffset.width + liveDragOffset.width,
            height: accumulatedOffset.height + liveDragOffset.height
        )
    }

    private func persistCompanionOffset() {
        storedOffsetX = Double(accumulatedOffset.width)
        storedOffsetY = Double(accumulatedOffset.height)
    }

    private func restoreCompanionOffsetFromStorage() {
        accumulatedOffset = CGSize(width: storedOffsetX, height: storedOffsetY)
    }

    private var shouldShowBlueprintAdvice: Bool { selectedTab == .blueprint && showAdviceBubble }
    private var shouldShowActionEncouragement: Bool { selectedTab == .action && showAdviceBubble }
    private var createdTerritorySources: [TaskItemSource] {
        BlueprintStrategyAdvisor.createdSources(from: createdSourcesStore)
    }
    private var recommendedSource: TaskItemSource? {
        BlueprintStrategyAdvisor.recommendedSource(
            createdSources: createdTerritorySources,
            allTasks: parsedTasks
        )
    }
    private var recommendedDomainName: String {
        guard let source = recommendedSource else { return "未创建领地" }
        let name = expeditionBlueprint.displayName(for: source).trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? source.rawValue : name
    }
    private var parsedTasks: [TaskItem] {
        guard let data = actionTasksStore.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([TaskItem].self, from: data) else {
            return []
        }
        return decoded
    }
    private var scopedDomainTasks: [TaskItem] {
        guard let source = recommendedSource else { return [] }
        return parsedTasks.filter { $0.source == source }
    }
    private var completedCount: Int {
        scopedDomainTasks.filter { $0.status == .completed }.count
    }
    private var territoryProgressRaw: Double {
        guard !scopedDomainTasks.isEmpty else { return 0 }
        return min(1, max(0, Double(completedCount) / Double(scopedDomainTasks.count)))
    }
    private var pendingTask: TaskItem? {
        scopedDomainTasks.first { $0.status != .completed }
    }
    /// 与行动页 `expeditionReplicaMainTask` 一致：仅认 `type == .mainLine` 的待办。
    private var blueprintMainExpeditionTaskId: String? {
        let list = parsedTasks
        return list.first(where: { $0.type == .mainLine && $0.status != .completed })?.id
    }
    private var recommendedTaskName: String {
        guard recommendedSource != nil else { return "先创建你的第一个领地" }
        if let task = pendingTask {
            let name = task.name.trimmingCharacters(in: .whitespacesAndNewlines)
            if !name.isEmpty { return name }
        }
        return "拆分一个最小下一步"
    }
    private var recommendedMinutes: Int {
        guard recommendedSource != nil else { return 5 }
        if let m = pendingTask?.estimatedMinutes, m > 0 { return m }
        return 5
    }
    /// 统一经验口径：专注 1 分钟 = 1 XP。
    private var xpRewardByRule: Int {
        recommendedMinutes
    }
    private var cognitionShardReward: Int {
        max(1, Int(ceil(Double(recommendedMinutes) / 15.0)))
    }
    private var territoryGainPercent: Int {
        guard !scopedDomainTasks.isEmpty else { return 3 }
        return max(1, Int((100.0 / Double(scopedDomainTasks.count)).rounded()))
    }
    private var stagnationDaysText: String {
        guard recommendedSource != nil else { return "最近 0 天" }
        let latest = scopedDomainTasks
            .compactMap(\.completedAtTimeInterval)
            .max()
        guard let latest else { return "最近 3 天" }
        let days = max(1, Int((Date().timeIntervalSince1970 - latest) / 86_400))
        return "最近 \(days) 天"
    }
    private var stagnationDaysCount: Int {
        guard recommendedSource != nil else { return 0 }
        let latest = scopedDomainTasks
            .compactMap(\.completedAtTimeInterval)
            .max()
        guard let latest else { return 5 }
        return max(1, Int((Date().timeIntervalSince1970 - latest) / 86_400))
    }
    private var petSuggestionTitleLine: String { "推荐领域：\(recommendedDomainName)。" }
    private var petSuggestionActionLine: String {
        guard recommendedSource != nil else {
            return "你还没有创建领地，先点右上角 + 创建一个吧。我会立刻帮你挑一个最容易启动的小任务～"
        }
        if pendingTask == nil {
            return "我看见这个领地还没有挂任务，我们先用 5 分钟写下一个最小下一步，好吗？只要先启动，就已经在推进啦～"
        }
        return petSuggestionTemplateLines.action
    }
    private var petSuggestionReasonLine: String {
        guard recommendedSource != nil else {
            return "当前蓝图里还没有可分析的领地数据，所以我先引导你创建领地，后续建议会基于真实推进自动更新。"
        }
        return petSuggestionTemplateLines.reason
    }
    private static let actionTabEncouragementLines: [String] = [
        "先做第一项，我陪你～",
        "只做 15 分钟就好～",
        "不用完美，先开始就赢啦～",
    ]
    private var petSuggestionTemplateLines: (action: String, reason: String) {
        switch adviceToneIndex % 3 {
        case 0:
            return (
                action: "我发现你最近都没有推进\(recommendedDomainName)，今天先做一个最轻的小任务，好吗？只要做\(recommendedMinutes)分钟的\(recommendedTaskName)就可以啦～",
                reason: "我看了你全局任务的推进情况，\(recommendedDomainName)这条线已经放慢了 \(stagnationDaysCount) 天。我们先用一个很轻的起步动作，把节奏重新找回来。"
            )
        case 1:
            return (
                action: "今天我们轻轻推一下\(recommendedDomainName)吧，不求完美，只做\(recommendedMinutes)分钟的\(recommendedTaskName)。你只要开始，就已经很棒了。",
                reason: "你的任务轨迹显示：\(recommendedDomainName)这条线最近有点停住了。先完成一个最小动作，可以最快恢复行动惯性。"
            )
        default:
            return (
                action: "给你一个超小冒险：\(recommendedMinutes)分钟\(recommendedTaskName)～做完就收工，我会给你记上一次漂亮推进。",
                reason: "从全局进度看，\(recommendedDomainName)当前最需要被点亮。先拿下这个小任务，会明显降低后续启动阻力。"
            )
        }
    }

    private func companionOrbHaptic() {
        let g = UIImpactFeedbackGenerator(style: .medium)
        g.prepare()
        g.impactOccurred(intensity: 0.92)
    }

    private func companionOrbSingleTapped() {
        companionOrbHaptic()
        withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
            showHelpMenu = true
        }
    }

    private func companionOrbDoubleTapped() {
        companionOrbHaptic()
        showPartnerSheet = true
    }

    /// 用 padding 代替 `.offset`，让布局帧与视觉位置一致（offset 不改变 hit-test 区域，会导致拖走后点不到宠物）。
    private var companionTrailingPadding: CGFloat {
        max(4, 12 * scale - totalOffset.width)
    }

    private var companionBottomPadding: CGFloat {
        max(AppSafeAreaInset.keyWindowBottom() + 8, liftsAboveTabChrome - totalOffset.height)
    }

    var body: some View {
        VStack(alignment: .trailing, spacing: 2 * scale) {
            if !showHelpMenu {
                CompanionPetHintBubble(scale: scale)
            }
            Group {
                if let pet = UIImage(named: "bc69") {
                    Image(uiImage: pet)
                        .renderingMode(.original)
                        .resizable()
                        .scaledToFit()
                } else if let fallbackPet = UIImage(named: "bc69d2") {
                    Image(uiImage: fallbackPet)
                        .renderingMode(.original)
                        .resizable()
                        .scaledToFit()
                } else {
                    Image(systemName: "pawprint.circle.fill")
                        .resizable()
                        .scaledToFit()
                        .foregroundStyle(
                            LinearGradient(
                                colors: [Color.white.opacity(0.95), Color(red: 0.72, green: 0.88, blue: 0.98)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                }
            }
            .frame(width: edge, height: edge)
            .shadow(color: .black.opacity(0.22), radius: 14, y: 5)
        }
        .fixedSize(horizontal: true, vertical: true)
        .overlay {
            CompanionOrbTapGestureBridge(
                onSingleTap: { companionOrbSingleTapped() },
                onDoubleTap: { companionOrbDoubleTapped() },
                onDragChanged: { liveDragOffset = $0 },
                onDragEnded: { delta in
                    accumulatedOffset.width += delta.width
                    accumulatedOffset.height += delta.height
                    liveDragOffset = .zero
                    persistCompanionOffset()
                }
            )
        }
        .padding(.trailing, companionTrailingPadding)
        .padding(.bottom, companionBottomPadding)
        .sheet(isPresented: $showAdviceDetail) {
            adviceDetailSheet
                .presentationDetents([.fraction(0.58)])
                .presentationDragIndicator(.visible)
        }
        .onAppear {
            restoreCompanionOffsetFromStorage()
            animatedTerritoryProgress = territoryProgressRaw
        }
        .onChange(of: actionTasksStore) { _, _ in
            withAnimation(.easeInOut(duration: 0.45)) {
                animatedTerritoryProgress = territoryProgressRaw
            }
        }
        .accessibilityLabel("宠物")
        .accessibilityHint("单击打开帮助菜单，双击打开我的伙伴")
        .accessibilityAddTraits(.allowsDirectInteraction)
    }

    private var adviceBubble: some View {
        VStack(alignment: .leading, spacing: 6 * scale) {
            Text(petSuggestionTitleLine)
                .gameFont(.hint, scale: scale)
                .foregroundStyle(Color(red: 0.18, green: 0.26, blue: 0.35))
                .fixedSize(horizontal: false, vertical: true)
            Text(petSuggestionActionLine)
                .gameFont(.hint, scale: scale)
                .foregroundStyle(Color(red: 0.23, green: 0.30, blue: 0.38))
                .fixedSize(horizontal: false, vertical: true)
            Text("领地进度 \(Int((animatedTerritoryProgress * 100).rounded()))%")
                .gameFont(.caption, scale: scale)
                .foregroundStyle(Color(red: 0.19, green: 0.38, blue: 0.52))
            Button("查看详情") {
                showAdviceDetail = true
            }
            .gameFont(.chip, scale: scale)
            .foregroundStyle(Color(red: 0.16, green: 0.43, blue: 0.86))
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10 * scale)
        .padding(.vertical, 9 * scale)
        .frame(width: 220 * scale, alignment: .leading)
        .background(
            ZStack(alignment: .bottomTrailing) {
                RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                    .fill(Color.white.opacity(0.93))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                            .stroke(Color.white.opacity(0.88), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.14), radius: 7 * scale, y: 2 * scale)
                // 气泡尾巴：朝向右下宠物
                BubbleTail()
                    .fill(Color.white.opacity(0.93))
                    .frame(width: 16 * scale, height: 12 * scale)
                    .offset(x: 7 * scale, y: 7 * scale)
            }
        )
        .padding(.trailing, 6 * scale)
        .onTapGesture {
            showAdviceDetail = true
        }
    }

    /// 行动 Tab：右下角宠物短陪伴句（点击宠物切换）。
    private var actionTabEncouragementBubble: some View {
        let line = Self.actionTabEncouragementLines[adviceToneIndex % Self.actionTabEncouragementLines.count]
        return Text(line)
            .gameFont(.body, scale: scale)
            .foregroundStyle(Color(red: 0.18, green: 0.26, blue: 0.35))
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 11 * scale)
            .padding(.vertical, 10 * scale)
            .frame(width: 208 * scale, alignment: .leading)
            .background(
                ZStack(alignment: .bottomTrailing) {
                    RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                        .fill(Color.white.opacity(0.93))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                                .stroke(Color.white.opacity(0.88), lineWidth: 1)
                        )
                        .shadow(color: .black.opacity(0.14), radius: 7 * scale, y: 2 * scale)
                    BubbleTail()
                        .fill(Color.white.opacity(0.93))
                        .frame(width: 16 * scale, height: 12 * scale)
                        .offset(x: 7 * scale, y: 7 * scale)
                }
            )
            .padding(.trailing, 6 * scale)
    }

    private var adviceDetailSheet: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("战报官：")
                .font(.system(size: 17, weight: .heavy))
                .foregroundStyle(Color(red: 0.18, green: 0.30, blue: 0.27))

            Text(petSuggestionTitleLine)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Color(red: 0.18, green: 0.30, blue: 0.27))

            Text(petSuggestionReasonLine)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Color(red: 0.20, green: 0.26, blue: 0.33))
                .fixedSize(horizontal: false, vertical: true)

            Text("今日推荐领域：")
                .font(.system(size: 14, weight: .bold))
            Text(recommendedDomainName)
                .font(.system(size: 16, weight: .heavy))

            Text("今日推荐任务：")
                .font(.system(size: 14, weight: .bold))
            Text(recommendedTaskName)
                .font(.system(size: 16, weight: .heavy))
            Text("预计 \(recommendedMinutes) 分钟")
                .font(.system(size: 14, weight: .semibold))
            Text("完成后获得：XP +\(xpRewardByRule) / 认知卡碎片 x\(cognitionShardReward) / 健康领域进度 +\(territoryGainPercent)%")
                .font(.system(size: 14, weight: .semibold))
                .fixedSize(horizontal: false, vertical: true)

            Text("领地进度 \(Int((animatedTerritoryProgress * 100).rounded()))%（已完成 \(completedCount)/\(max(1, scopedDomainTasks.count))）")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color(red: 0.19, green: 0.38, blue: 0.52))

            Button("[ 开始今日远征 ]") {
                showAdviceDetail = false
                var payload: [String: Any] = ["forceAbyss": false]
                if let tid = blueprintMainExpeditionTaskId {
                    payload["taskId"] = tid
                }
                NotificationCenter.default.post(name: .blueprintRequestOpenExpeditionMainTask, object: payload)
            }
            .font(.system(size: 16, weight: .heavy))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color(red: 0.29, green: 0.55, blue: 0.92))
            )
            .buttonStyle(.plain)
            .padding(.top, 2)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 16)
    }
}

private struct BubbleTail: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.midY),
            control: CGPoint(x: rect.midX, y: rect.minY - rect.height * 0.2)
        )
        p.addQuadCurve(
            to: CGPoint(x: rect.minX, y: rect.maxY),
            control: CGPoint(x: rect.maxX * 0.75, y: rect.maxY)
        )
        p.closeSubpath()
        return p
    }
}
