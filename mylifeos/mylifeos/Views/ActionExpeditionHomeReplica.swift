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
    static let check = "9f0b"
    static let growthFlag = "3f30"
    static let growthShield = "3805"
    static let growthTarget = "dd01"
    static let growthChart = "0d4b"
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
        var xpCurrent: Int = 0
        var xpRequired: Int = 3600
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
        var consecutiveDays: Int = 14
        var growthValue: Int = 2650
        var focusMinutes: Int = 15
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
    let onRouteAdvanceAnimationHandled: () -> Void
    let onFirstStepDialogOverlayActiveChanged: (Bool) -> Void
    let onStartFocus: () -> Void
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
    @State private var showRouteRewardConfetti = false

    private var ls: CGFloat { AEHR.s(screenWidth) }

    private var displayedActionCrystals: Int {
        max(0, model.actionCrystals)
    }

    private var activeRouteNodeCount: Int {
        pathCrystalSpots.count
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
        guard !showFirstStepActionDialog, !showFirstStepAIBreakdownDialog else { return }
        withAnimation(.easeOut(duration: 0.22)) {
            hudPanelsVisible.toggle()
        }
    }

    private func postFirstStepDialogOverlayActive(_ isActive: Bool) {
        DispatchQueue.main.async {
            self.onFirstStepDialogOverlayActiveChanged(isActive)
        }
    }

    private func presentFirstStepActionDialog(source: String = "unknown") {
        print("[ActionExpeditionHomeReplica] presentFirstStepActionDialog source=\(source)")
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

    private func notifyRouteAdvanceAnimationHandled() {
        DispatchQueue.main.async {
            self.onRouteAdvanceAnimationHandled()
        }
    }

    private func startFirstStepActionFromDialog() {
        postFirstStepDialogOverlayActive(false)
        showFirstStepActionDialog = false
        onStartFocus()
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
                    .padding(.top, topContentInset + topHeaderBlockHeight + AEHR.sp(8, width: screenWidth))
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
                    .padding(.top, topContentInset)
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

    private var backgroundTapSurface: some View {
        Color.clear
            .frame(width: screenWidth, height: screenHeight)
            .contentShape(Rectangle())
            .onTapGesture(perform: toggleHUDPanels)
            .allowsHitTesting(true)
    }

    @ViewBuilder
    private func routeCharacterTapTargets(viewHeight: CGFloat) -> some View {
        if !showFirstStepActionDialog && !showFirstStepAIBreakdownDialog {
            pathCharacterMarker(viewHeight: viewHeight)
                .zIndex(12)
            firstStepHintOverlay(viewHeight: viewHeight)
                .zIndex(13)
        }
    }

    private var darkGradientBands: some View {
        ZStack {
            VStack(spacing: 0) {
                LinearGradient(
                    colors: [
                        Color.black.opacity(0.72),
                        Color(red: 0.01, green: 0.07, blue: 0.12).opacity(0.55),
                        Color.black.opacity(0.22),
                        Color.clear,
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: AEHR.sp(218, width: screenWidth) + safeAreaTop)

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
                let isCompleted = index < completedRouteNodeCount
                let isHighlighted = index == highlightedCrystalIndex
                routeStepMarker(index: index, spot: spot, isCompleted: isCompleted, isHighlighted: isHighlighted)
                    .position(x: screenWidth * spot.x, y: viewHeight * spot.y)
            }
        }
        .allowsHitTesting(false)
    }

    private func routeStepMarker(
        index: Int,
        spot: (x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat),
        isCompleted: Bool,
        isHighlighted: Bool
    ) -> some View {
        let nodeW = AEHR.pt(spot.w, width: screenWidth)
        let nodeH = AEHR.pt(spot.h, width: screenWidth)
        let asset = routeNodeAsset(index: index, isCompleted: isCompleted)
        let glowSize = max(nodeW, nodeH) * (isCompleted ? 1.56 : 1.08)

        return ZStack {
            if isCompleted {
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

            assetImage(asset, width: nodeW, height: nodeH)
                .scaleEffect(isHighlighted && closestCrystalBreath ? 1.08 : 1)
                .shadow(
                    color: isCompleted
                        ? Color(red: 1, green: 0.8, blue: 0.24).opacity(isHighlighted ? 0.88 : 0.54)
                        : Color.black.opacity(0.28),
                    radius: AEHR.pt(isCompleted && closestCrystalBreath ? 10 : 4, width: screenWidth)
                )
        }
    }

    private func routeNodeAsset(index: Int, isCompleted: Bool) -> String {
        return AEHR.routeCrystalLit
    }

    private func pathCharacterMarker(viewHeight: CGFloat) -> some View {
        let characterW = routeCharacterSize.width
        let characterH = routeCharacterSize.height
        let glowSize = characterW * 1.24

        return Button(action: { presentFirstStepActionDialog(source: "route_character") }) {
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
        .position(characterPosition(viewHeight: viewHeight))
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
        .scaleEffect(firstStepHintBreath ? 1.06 : 0.94)
        .opacity(firstStepHintBreath ? 1 : 0.82)
        .position(
            x: min(screenWidth - AEHR.sp(86, width: screenWidth), target.x + AEHR.sp(128, width: screenWidth)),
            y: max(topContentInset + AEHR.sp(202, width: screenWidth), target.y - routeCharacterSize.height * 0.72)
        )
        .accessibilityLabel("开启你的第一步")
        .contentShape(Rectangle())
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

            HStack(spacing: AEHR.pt(5, width: screenWidth)) {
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
                    Text("今日计划")
                        .font(.system(size: AEHR.fz(16, width: screenWidth), weight: .black))
                        .foregroundStyle(.white)
                    Spacer(minLength: 0)
                    Text("\(completedTodayPlanCount) / \(todayPlanTargetCount)")
                        .font(.system(size: AEHR.fz(16, width: screenWidth), weight: .black))
                        .foregroundStyle(Color(red: 0.76, green: 0.98, blue: 1.0))
                }

                VStack(alignment: .leading, spacing: AEHR.pt(5, width: screenWidth)) {
                    ForEach(restoredTodayPlanItems.prefix(3)) { item in
                        HStack(spacing: AEHR.pt(6, width: screenWidth)) {
                            Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle.fill")
                                .font(.system(size: AEHR.fz(9, width: screenWidth), weight: .bold))
                                .foregroundStyle(item.isCompleted ? Color(red: 0.40, green: 0.92, blue: 0.58) : Color(red: 0.42, green: 0.77, blue: 0.83).opacity(0.34))
                            Text(item.title)
                                .font(.system(size: AEHR.fz(11, width: screenWidth), weight: .semibold))
                                .foregroundStyle(Color.white.opacity(0.78))
                                .lineLimit(1)
                                .minimumScaleFactor(0.72)
                        }
                    }
                }

                Button(action: onOpenDailyReview) {
                    HStack(spacing: AEHR.pt(4, width: screenWidth)) {
                        Text("查看今日复盘")
                            .font(.system(size: AEHR.fz(11, width: screenWidth), weight: .black))
                        Spacer(minLength: 0)
                        Text("›")
                            .font(.system(size: AEHR.fz(15, width: screenWidth), weight: .black))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, AEHR.pt(7, width: screenWidth))
                    .frame(height: AEHR.pt(20, width: screenWidth))
                    .background(
                        RoundedRectangle(cornerRadius: AEHR.pt(5, width: screenWidth), style: .continuous)
                            .fill(Color.white.opacity(0.12))
                    )
                }
                .buttonStyle(.plain)
            }
            .padding(AEHR.pt(10, width: screenWidth))
        }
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

                    HStack(spacing: AEHR.sp(14, width: screenWidth)) {
                        ZStack {
                            RoundedRectangle(cornerRadius: AEHR.sp(12, width: screenWidth), style: .continuous)
                                .fill(Color(red: 0.07, green: 0.21, blue: 0.34))
                            assetImage(AEHR.firstStepDoc, width: AEHR.sp(72, width: screenWidth), height: AEHR.sp(75, width: screenWidth))
                        }
                        .frame(width: AEHR.sp(84, width: screenWidth), height: AEHR.sp(76, width: screenWidth))

                        VStack(alignment: .leading, spacing: AEHR.sp(8, width: screenWidth)) {
                            Text("修复 1 条 AI 测试案例")
                                .font(.system(size: AEHR.fz(28, width: screenWidth), weight: .black))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                            Text("专注解决一个小问题，向前一格")
                                .font(.system(size: AEHR.fz(16, width: screenWidth), weight: .semibold))
                                .foregroundStyle(Color.white.opacity(0.66))
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, AEHR.sp(13, width: screenWidth))
                    .frame(height: AEHR.sp(92, width: screenWidth))
                    .background(
                        RoundedRectangle(cornerRadius: AEHR.sp(14, width: screenWidth), style: .continuous)
                            .fill(Color(red: 0.05, green: 0.17, blue: 0.29).opacity(0.96))
                            .overlay(
                                RoundedRectangle(cornerRadius: AEHR.sp(14, width: screenWidth), style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.10), lineWidth: 1)
                            )
                    )

                    HStack(spacing: 0) {
                        firstStepDialogMetric(systemIcon: "clock.fill", asset: nil, title: "只需 15 分钟", lines: ["专注一小局", "轻松完成"])
                        firstStepDialogDivider
                        firstStepDialogMetric(systemIcon: nil, asset: AEHR.firstStepFlag, title: "完成后", lines: ["路线前进 1 格", "你的岛屿更进一步"])
                        firstStepDialogDivider
                        firstStepDialogMetric(systemIcon: nil, asset: AEHR.firstStepReward, title: "完成奖励", lines: ["行动晶石 +1", "今日进度 +1"])
                    }
                    .frame(height: AEHR.sp(105, width: screenWidth))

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

    private var firstStepDialogDivider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.08))
            .frame(width: 1, height: AEHR.sp(72, width: screenWidth))
    }

    private func firstStepDialogMetric(systemIcon: String?, asset: String?, title: String, lines: [String]) -> some View {
        VStack(spacing: AEHR.sp(8, width: screenWidth)) {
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
                    y: topContentInset + AEHR.sp(118, width: screenWidth)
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

        return Button(action: onStartFocus) {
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
        Button(action: onOpenGrowth) {
            glassCard(cornerRadius: AEHR.pt(17, width: screenWidth)) {
                VStack(alignment: .leading, spacing: AEHR.pt(12, width: screenWidth)) {
                    HStack {
                        Text("我的成长")
                            .font(.system(size: AEHR.pt(17, width: screenWidth), weight: .black))
                            .foregroundStyle(.white)
                        Spacer()
                        Text("›")
                            .font(.system(size: AEHR.pt(26, width: screenWidth), weight: .black))
                            .foregroundStyle(.white)
                    }

                    HStack(spacing: 0) {
                        growthStat(asset: AEHR.growthFlag, w: 56, h: 64, label: "行动胜率", value: "0%")
                        statDivider
                        growthStat(asset: AEHR.growthShield, w: 56, h: 60, label: "累计局数", value: "\(model.totalRounds)")
                        statDivider
                        growthStat(asset: AEHR.growthTarget, w: 56, h: 52, label: "连续行动", value: "\(model.consecutiveDays) 天")
                        statDivider
                        growthStat(asset: AEHR.growthChart, w: 56, h: 60, label: "成长值", value: "\(model.growthValue)")
                    }
                }
                .padding(AEHR.pt(14, width: screenWidth))
            }
        }
        .buttonStyle(AEHRPressStyle())
        .frame(width: screenWidth - AEHR.sp(24, width: screenWidth), height: AEHR.sp(148, width: screenWidth))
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
        HStack(spacing: AEHR.pt(6, width: screenWidth)) {
            assetImage(asset, width: AEHR.pt(w, width: screenWidth), height: AEHR.pt(h, width: screenWidth))
            VStack(alignment: .leading, spacing: 0) {
                Text(label)
                    .font(.system(size: AEHR.pt(11, width: screenWidth), weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.85))
                    .lineLimit(1)
                Text(value)
                    .font(.system(size: AEHR.pt(22, width: screenWidth), weight: .black))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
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
        hiddenCrystalIndices.removeAll()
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
        hiddenCrystalIndices.removeAll()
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
            onRouteAdvanceAnimationHandled: {},
             onFirstStepDialogOverlayActiveChanged: { _ in },
             onStartFocus: {},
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
