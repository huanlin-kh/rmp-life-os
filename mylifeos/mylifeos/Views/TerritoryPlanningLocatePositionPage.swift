//
//  TerritoryPlanningLocatePositionPage.swift
//  mylifeos
//
//  蓝图 · 领地规划 5/7 判断当前位置（基于已完成证据；设计稿 473pt）
//

import SwiftUI
import UIKit

// MARK: - Tokens

private enum TPLP {
    static let refW: CGFloat = 473
    static let pageBg = "0Volu"

    static let progressGreen = Color(red: 0.24, green: 0.88, blue: 0.42)
    static let progressMuted = Color.white.opacity(0.38)
    static let progressLineMuted = Color.white.opacity(0.28)
    static let heroTitle = Color.white
    static let heroSub = Color.white.opacity(0.88)
    static let cardInk = Color(red: 0.12, green: 0.14, blue: 0.18)
    static let cardSub = Color(red: 0.45, green: 0.48, blue: 0.52)
    static let primaryBlue = Color(red: 0.13, green: 0.45, blue: 0.92)
    static let backCircle = Color(red: 0.13, green: 0.45, blue: 0.92)
    static let legendFill = Color.black.opacity(0.42)
    static let calloutFill = Color.black.opacity(0.52)
    static let stageCalloutFill = Color.black.opacity(0.48)
    static let completedGreen = Color(red: 0.18, green: 0.78, blue: 0.38)
    static let currentBlue = Color(red: 0.22, green: 0.55, blue: 0.98)
    static let lockedInk = Color(red: 0.35, green: 0.42, blue: 0.52)
    static let lockedLabelInk = Color(red: 0.08, green: 0.12, blue: 0.22)
    static let lockedCalloutFill = Color.white.opacity(0.94)
    static let stageLabelFont: CGFloat = 12
    static let lockedStageLabelFont: CGFloat = 14
    static let goalCheck = Color(red: 0.13, green: 0.45, blue: 0.92)
    static let activityTint = Color(red: 0.35, green: 0.58, blue: 0.88)
    static let cardDivider = Color(red: 0.90, green: 0.92, blue: 0.94)

    static let topRowBelowSafe: CGFloat = 2
    static let progressBelowBackRow: CGFloat = 6
    static let heroTitleBelowProgress: CGFloat = 10
    static let heroTextBlockHeight: CGFloat = 64
    static let pageBgOffsetY: CGFloat = -20
    /// 底部按钮区预留（详情卡贴内容高度，不再用屏高比例顶开）
    static let compactFooterDesignH: CGFloat = 218
    static let mapBandTopBelowHeader: CGFloat = 48
    /// 路径圆石锚点：终点（山顶旗帜）
    static let endpointAnchorX: CGFloat = 0.70
    static let endpointBandY: CGFloat = 0.12
    static let endpointCalloutOffsetX: CGFloat = -0.10
    static let endpointCalloutOffsetY: CGFloat = -30

    static let cardTitleFont: CGFloat = 17
    static let cardSubFont: CGFloat = 13
    static let cardSectionFont: CGFloat = 13
    static let cardRowFont: CGFloat = 12
    static let cardRowIcon: CGFloat = 14

    static func s(_ width: CGFloat) -> CGFloat { max(width / refW, 0.82) }
    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }
}

private struct TPLPPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.78), value: configuration.isPressed)
    }
}

// MARK: - Stage model

private enum PathStageDisplayState {
    case completed
    case current
    case upcoming
}

private struct PlanningPathStage: Identifiable {
    let id: Int
    let phaseLabel: String
    let cardTitle: String
    let subtitle: String
    let goals: [String]
    let activities: [(icon: String, text: String)]
    /// 圆石中心（屏宽比例 × 山路带 0=顶 1=底）
    let mapAnchorX: CGFloat
    let mapBandY: CGFloat
    /// 阶段信息卡（红框标注区：贴岛屿空地，不挡山路）
    let infoCardAnchorX: CGFloat
    let infoCardBandY: CGFloat
    /// 阶段数字相对圆石偏移（屏宽比例 / 设计 pt）
    let numberOffsetXRatio: CGFloat
    let numberOffsetYDesign: CGFloat

    var shortPhaseName: String {
        let trimmed = phaseLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        if let space = trimmed.firstIndex(of: " ") {
            let tail = String(trimmed[trimmed.index(after: space)...]).trimmingCharacters(in: .whitespaces)
            if !tail.isEmpty { return tail }
        }
        return trimmed
    }

    static let catalog: [PlanningPathStage] = [
        .init(
            id: 1,
            phaseLabel: "阶段1 调研准备阶段",
            cardTitle: "阶段1：调研准备阶段",
            subtitle: "摸清方向，为产品验证打好基础",
            goals: ["明确目标用户", "梳理核心需求", "完成竞品调研"],
            activities: [
                ("person.2.fill", "用户访谈"),
                ("doc.text.magnifyingglass", "市场调研"),
                ("list.bullet.rectangle", "需求整理"),
            ],
            mapAnchorX: 0.26,
            mapBandY: 0.90,
            infoCardAnchorX: 0.70,
            infoCardBandY: 0.84,
            numberOffsetXRatio: 0.078,
            numberOffsetYDesign: 0
        ),
        .init(
            id: 2,
            phaseLabel: "阶段2 产品验证阶段",
            cardTitle: "阶段2：产品验证阶段",
            subtitle: "验证想法，找到可行的产品方向",
            goals: ["验证用户需求", "输出产品原型", "获得早期反馈"],
            activities: [
                ("person.fill", "用户调研"),
                ("magnifyingglass", "竞品分析"),
                ("rectangle.split.3x1", "原型设计"),
            ],
            mapAnchorX: 0.74,
            mapBandY: 0.60,
            infoCardAnchorX: 0.24,
            infoCardBandY: 0.58,
            numberOffsetXRatio: -0.078,
            numberOffsetYDesign: 0
        ),
        .init(
            id: 3,
            phaseLabel: "阶段3 产品打造阶段",
            cardTitle: "阶段3：产品打造阶段",
            subtitle: "把验证通过的方向做成可用产品",
            goals: ["搭建核心功能", "完成内测版本", "修复关键问题"],
            activities: [
                ("hammer.fill", "功能开发"),
                ("gearshape.2.fill", "技术实现"),
                ("checkmark.seal.fill", "内测迭代"),
            ],
            mapAnchorX: 0.24,
            mapBandY: 0.40,
            infoCardAnchorX: 0.62,
            infoCardBandY: 0.42,
            numberOffsetXRatio: 0.078,
            numberOffsetYDesign: 0
        ),
        .init(
            id: 4,
            phaseLabel: "阶段4 产品打磨阶段",
            cardTitle: "阶段4：产品打磨阶段",
            subtitle: "优化体验，为正式发布做准备",
            goals: ["打磨核心体验", "完善上架物料", "准备增长策略"],
            activities: [
                ("paintbrush.fill", "体验优化"),
                ("star.fill", "口碑积累"),
                ("arrow.up.right", "发布准备"),
            ],
            mapAnchorX: 0.54,
            mapBandY: 0.26,
            infoCardAnchorX: 0.50,
            infoCardBandY: 0.20,
            numberOffsetXRatio: -0.078,
            numberOffsetYDesign: 0
        ),
    ]
}

// MARK: - Page

struct TerritoryPlanningLocatePositionPage: View {
    let territoryName: String
    let endpoint: String
    var aiStages: [TerritoryPlanningPersonalizedStage] = []
    var isLoadingStages: Bool = false
    var initialStageId: Int = 2
    var currentStep: Int = 5
    var totalSteps: Int = 7
    var specificGoal: String = ""
    var evidencePhaseLabel: String = ""
    var evidenceSummary: String = ""
    let onBack: () -> Void
    let onConfirm: (Int, String) -> Void
    var onRequestAnalysis: (() -> Void)?

    @State private var selectedStageId: Int

    init(
        territoryName: String,
        endpoint: String,
        aiStages: [TerritoryPlanningPersonalizedStage] = [],
        isLoadingStages: Bool = false,
        initialStageId: Int = 2,
        currentStep: Int = 5,
        totalSteps: Int = 7,
        specificGoal: String = "",
        evidencePhaseLabel: String = "",
        evidenceSummary: String = "",
        onBack: @escaping () -> Void,
        onConfirm: @escaping (Int, String) -> Void,
        onRequestAnalysis: (() -> Void)? = nil
    ) {
        self.territoryName = territoryName
        self.endpoint = endpoint
        self.aiStages = aiStages
        self.isLoadingStages = isLoadingStages
        self.initialStageId = initialStageId
        self.currentStep = currentStep
        self.totalSteps = totalSteps
        self.specificGoal = specificGoal
        self.evidencePhaseLabel = evidencePhaseLabel
        self.evidenceSummary = evidenceSummary
        self.onBack = onBack
        self.onConfirm = onConfirm
        self.onRequestAnalysis = onRequestAnalysis
        let initialStages = Self.makePathStages(
            territoryName: territoryName,
            endpoint: endpoint,
            aiStages: aiStages
        )
        let maxStageId = max(initialStages.count, 1)
        let clamped = min(max(initialStageId, 1), maxStageId)
        _selectedStageId = State(initialValue: clamped)
    }

    private var pathStages: [PlanningPathStage] {
        Self.makePathStages(
            territoryName: territoryName,
            endpoint: endpoint,
            aiStages: aiStages
        )
    }

    private static func makePathStages(
        territoryName: String,
        endpoint: String,
        aiStages: [TerritoryPlanningPersonalizedStage]
    ) -> [PlanningPathStage] {
        let content = TerritoryPlanningPathPersonalizer.stages(
            territoryName: territoryName,
            endpoint: endpoint,
            aiStages: aiStages
        )
        return content.enumerated().map { index, stage in
            let layout = PlanningPathStage.catalog[min(index, PlanningPathStage.catalog.count - 1)]
            return PlanningPathStage(
                id: index + 1,
                phaseLabel: stage.phaseLabel,
                cardTitle: stage.cardTitle,
                subtitle: stage.subtitle,
                goals: stage.goals,
                activities: stage.activities.map { ($0.icon, $0.text) },
                mapAnchorX: layout.mapAnchorX,
                mapBandY: layout.mapBandY,
                infoCardAnchorX: layout.infoCardAnchorX,
                infoCardBandY: layout.infoCardBandY,
                numberOffsetXRatio: layout.numberOffsetXRatio,
                numberOffsetYDesign: layout.numberOffsetYDesign
            )
        }
    }

    private var selectedStage: PlanningPathStage {
        pathStages.first(where: { $0.id == selectedStageId })
            ?? pathStages[min(1, max(pathStages.count - 1, 0))]
    }

    var body: some View {
        let w = UIScreen.main.bounds.width
        let s = TPLP.s(w)

        GeometryReader { geo in
            let safeTop = max(geo.safeAreaInsets.top, AppSafeAreaInset.keyWindowTop())
            let safeBottom = max(geo.safeAreaInsets.bottom, AppSafeAreaInset.keyWindowBottom())
            let headerH = safeTop
                + TPLP.pt(
                    TPLP.topRowBelowSafe + 36 + TPLP.progressBelowBackRow + 36
                        + TPLP.heroTitleBelowProgress + TPLP.heroTextBlockHeight,
                    scale: s
                )
            let bottomReserve = TPLP.pt(TPLP.compactFooterDesignH, scale: s) + safeBottom
            let mapLayout = pathMapLayout(
                screenHeight: geo.size.height,
                headerH: headerH,
                bottomReserve: bottomReserve,
                scale: s
            )

            ZStack(alignment: .top) {
                fullPageBackground(width: geo.size.width, height: geo.size.height, scale: s)

                VStack(spacing: 0) {
                    topChromeColumn(scale: s, safeTop: safeTop, width: geo.size.width)
                    heroTitleBlock(scale: s, width: geo.size.width)
                    Spacer(minLength: 0)
                        .allowsHitTesting(false)
                }
                .zIndex(10)

                legendOverlay(scale: s, safeTop: safeTop, headerH: headerH, screenWidth: geo.size.width)
                mapMarkersOverlay(scale: s, screenWidth: geo.size.width, map: mapLayout)
                    .zIndex(1)
                endpointCalloutOverlay(scale: s, screenWidth: geo.size.width, map: mapLayout)
                    .zIndex(1)
            }
            .overlay(alignment: .bottom) {
                VStack(spacing: TPLP.pt(6, scale: s)) {
                    stageDetailCard(scale: s, stage: selectedStage)
                    confirmButton(scale: s)
                    analyzeLink(scale: s)
                }
                .padding(.horizontal, TPLP.pt(14, scale: s))
                .padding(.bottom, max(safeBottom, TPLP.pt(4, scale: s)))
            }
            .frame(width: geo.size.width, height: geo.size.height)

            if isLoadingStages {
                stagesLoadingOverlay(scale: s)
            }
        }
        .ignoresSafeArea(.container, edges: [.top, .bottom])
    }

    private func stagesLoadingOverlay(scale s: CGFloat) -> some View {
        ZStack {
            Color.black.opacity(0.28)
                .ignoresSafeArea()
            VStack(spacing: TPLP.pt(10, scale: s)) {
                ProgressView()
                    .tint(.white)
                    .scaleEffect(1.1)
                Text("AI 正在根据你的终点规划路线…")
                    .font(.system(size: TPLP.pt(14, scale: s), weight: .semibold))
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, TPLP.pt(20, scale: s))
            .padding(.vertical, TPLP.pt(16, scale: s))
            .background(
                RoundedRectangle(cornerRadius: TPLP.pt(14, scale: s), style: .continuous)
                    .fill(Color.black.opacity(0.55))
            )
        }
        .allowsHitTesting(true)
    }

    // MARK: Background

    private func fullPageBackground(width: CGFloat, height: CGFloat, scale s: CGFloat) -> some View {
        let offsetY = TPLP.pt(TPLP.pageBgOffsetY, scale: s)
        return Group {
            if UIImage(named: TPLP.pageBg) != nil {
                Image(TPLP.pageBg)
                    .renderingMode(.original)
                    .interpolation(.high)
                    .resizable()
                    .scaledToFill()
                    .frame(width: width, height: width * (1844.0 / 853.0))
                    .offset(y: offsetY)
            } else {
                LinearGradient(
                    colors: [
                        Color(red: 0.42, green: 0.76, blue: 0.98),
                        Color(red: 0.22, green: 0.58, blue: 0.42),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
        .frame(width: width, height: height)
        .clipped()
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    // MARK: Chrome

    private func topChromeColumn(scale s: CGFloat, safeTop: CGFloat, width: CGFloat) -> some View {
        VStack(spacing: TPLP.pt(TPLP.progressBelowBackRow, scale: s)) {
            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: TPLP.pt(16, scale: s), weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: TPLP.pt(44, scale: s), height: TPLP.pt(44, scale: s))
                        .background(Circle().fill(TPLP.backCircle))
                }
                .buttonStyle(TPLPPressStyle())
                .contentShape(Circle())
                .accessibilityLabel("返回")
                Spacer(minLength: 0)
            }

            VStack(spacing: TPLP.pt(6, scale: s)) {
                Text("\(currentStep)/\(totalSteps) 判断当前位置")
                    .font(.system(size: TPLP.pt(15, scale: s), weight: .semibold))
                    .foregroundStyle(.white)
                segmentedProgress(scale: s)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, TPLP.pt(14, scale: s))
        .padding(.top, safeTop + TPLP.pt(TPLP.topRowBelowSafe, scale: s))
        .frame(width: width)
    }

    private func segmentedProgress(scale s: CGFloat) -> some View {
        HStack(spacing: 0) {
            ForEach(1 ... totalSteps, id: \.self) { step in
                HStack(spacing: 0) {
                    Circle()
                        .fill(step <= currentStep ? TPLP.progressGreen : TPLP.progressMuted)
                        .frame(
                            width: TPLP.pt(step == currentStep ? 8 : 6, scale: s),
                            height: TPLP.pt(step == currentStep ? 8 : 6, scale: s)
                        )
                    if step < totalSteps {
                        Rectangle()
                            .fill(step < currentStep ? TPLP.progressGreen : TPLP.progressLineMuted)
                            .frame(width: TPLP.pt(14, scale: s), height: TPLP.pt(2, scale: s))
                    }
                }
            }
        }
    }

    private func heroTitleBlock(scale s: CGFloat, width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TPLP.pt(5, scale: s)) {
            Text("根据证据，判断当前位置")
                .font(.system(size: TPLP.pt(24, scale: s), weight: .heavy))
                .foregroundStyle(TPLP.heroTitle)
            Text("不是问你觉得在哪，而是看你")
                .font(.system(size: TPLP.pt(13, scale: s), weight: .semibold))
                .foregroundStyle(TPLP.heroSub)
            Text("已经完成了什么证据")
                .font(.system(size: TPLP.pt(13, scale: s), weight: .semibold))
                .foregroundStyle(TPLP.heroSub)
        }
        .padding(.horizontal, TPLP.pt(14, scale: s))
        .padding(.top, TPLP.pt(TPLP.heroTitleBelowProgress, scale: s))
        .frame(width: width, height: TPLP.pt(TPLP.heroTextBlockHeight, scale: s), alignment: .topLeading)
    }

    // MARK: Map layout

    private struct PathMapLayout {
        let top: CGFloat
        let height: CGFloat
        let bottom: CGFloat

        func point(xRatio: CGFloat, bandY: CGFloat, width: CGFloat) -> CGPoint {
            CGPoint(x: width * xRatio, y: top + height * bandY)
        }
    }

    private func pathMapLayout(
        screenHeight: CGFloat,
        headerH: CGFloat,
        bottomReserve: CGFloat,
        scale s: CGFloat
    ) -> PathMapLayout {
        let top = headerH + TPLP.pt(TPLP.mapBandTopBelowHeader, scale: s)
        let bottom = screenHeight - bottomReserve - TPLP.pt(8, scale: s)
        let height = max(TPLP.pt(120, scale: s), bottom - top)
        return PathMapLayout(top: top, height: height, bottom: top + height)
    }

    // MARK: Map overlays

    private func legendOverlay(scale s: CGFloat, safeTop: CGFloat, headerH: CGFloat, screenWidth: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TPLP.pt(6, scale: s)) {
            Text("阶段说明")
                .font(.system(size: TPLP.pt(12, scale: s), weight: .heavy))
                .foregroundStyle(.white)
            legendRow(icon: "checkmark.circle.fill", tint: TPLP.completedGreen, text: "已完成", scale: s)
            legendRow(icon: "mappin.circle.fill", tint: TPLP.currentBlue, text: "当前位置", scale: s)
            legendRow(icon: "circle", tint: TPLP.lockedInk, text: "未开始", scale: s)
        }
        .padding(.horizontal, TPLP.pt(10, scale: s))
        .padding(.vertical, TPLP.pt(9, scale: s))
        .background(
            RoundedRectangle(cornerRadius: TPLP.pt(12, scale: s), style: .continuous)
                .fill(TPLP.legendFill)
        )
        .padding(.leading, TPLP.pt(14, scale: s))
        .padding(.top, headerH + TPLP.pt(4, scale: s))
        .frame(maxWidth: screenWidth * 0.46, alignment: .leading)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .allowsHitTesting(false)
    }

    private func legendRow(icon: String, tint: Color, text: String, scale s: CGFloat) -> some View {
        HStack(spacing: TPLP.pt(6, scale: s)) {
            Image(systemName: icon)
                .font(.system(size: TPLP.pt(11, scale: s), weight: .semibold))
                .foregroundStyle(tint)
            Text(text)
                .font(.system(size: TPLP.pt(11, scale: s), weight: .medium))
                .foregroundStyle(.white.opacity(0.92))
        }
    }

    private func mapMarkersOverlay(scale s: CGFloat, screenWidth: CGFloat, map: PathMapLayout) -> some View {
        ZStack {
            ForEach(pathStages) { stage in
                let state = displayState(for: stage.id)
                let stone = map.point(xRatio: stage.mapAnchorX, bandY: stage.mapBandY, width: screenWidth)
                stageMarkerCluster(
                    stage: stage,
                    state: state,
                    scale: s,
                    screenWidth: screenWidth,
                    stone: stone,
                    map: map
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func stageMarkerCluster(
        stage: PlanningPathStage,
        state: PathStageDisplayState,
        scale s: CGFloat,
        screenWidth: CGFloat,
        stone: CGPoint,
        map: PathMapLayout
    ) -> some View {
        let numberX = stone.x + screenWidth * stage.numberOffsetXRatio
        let numberY = stone.y + TPLP.pt(stage.numberOffsetYDesign, scale: s)
        let infoAnchor = map.point(
            xRatio: stage.infoCardAnchorX,
            bandY: stage.infoCardBandY,
            width: screenWidth
        )
        return ZStack {
            markerIcon(state: state, scale: s, isCurrent: state == .current)
                .position(stone)
                .allowsHitTesting(false)

            stageNumberLabel(stageId: stage.id, state: state, scale: s)
                .position(x: numberX, y: numberY)
                .allowsHitTesting(false)

            stageInfoCard(stage: stage, state: state, scale: s)
                .position(x: infoAnchor.x, y: infoAnchor.y)
                .allowsHitTesting(false)

            stageTapTarget(stage: stage, scale: s)
                .frame(width: TPLP.pt(178, scale: s), height: TPLP.pt(112, scale: s))
                .position(x: (stone.x + infoAnchor.x) / 2, y: (stone.y + infoAnchor.y) / 2)
        }
        .allowsHitTesting(true)
    }

    private func stageTapTarget(stage: PlanningPathStage, scale s: CGFloat) -> some View {
        Button {
            selectStage(stage.id)
        } label: {
            Color.clear
        }
        .buttonStyle(.plain)
        .contentShape(Rectangle())
        .accessibilityLabel("查看阶段\(stage.id)详情")
    }

    private func selectStage(_ stageId: Int) {
        guard pathStages.contains(where: { $0.id == stageId }) else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        selectedStageId = stageId
    }

    private func stageNumberLabel(
        stageId: Int,
        state: PathStageDisplayState,
        scale s: CGFloat
    ) -> some View {
        Text("\(stageId)")
            .font(.system(size: TPLP.pt(22, scale: s), weight: .heavy))
            .foregroundStyle(stageNumberColor(state))
            .shadow(color: .black.opacity(0.35), radius: 0, x: 0, y: TPLP.pt(1, scale: s))
            .allowsHitTesting(false)
    }

    private func stageInfoCard(
        stage: PlanningPathStage,
        state: PathStageDisplayState,
        scale s: CGFloat
    ) -> some View {
        let isCurrent = state == .current
        let completed = state == .completed

        return VStack(alignment: .leading, spacing: TPLP.pt(3, scale: s)) {
            HStack(spacing: TPLP.pt(4, scale: s)) {
                Text("阶段\(stage.id)")
                    .font(.system(size: TPLP.pt(11, scale: s), weight: .heavy))
                    .foregroundStyle(stageInfoTitleColor(completed: completed, isCurrent: isCurrent))

                if completed {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: TPLP.pt(10, scale: s), weight: .bold))
                        .foregroundStyle(TPLP.completedGreen)
                } else if isCurrent {
                    Image(systemName: "mappin.circle.fill")
                        .font(.system(size: TPLP.pt(10, scale: s), weight: .bold))
                        .foregroundStyle(TPLP.currentBlue)
                }

                if isCurrent {
                    Text("你在这里")
                        .font(.system(size: TPLP.pt(9, scale: s), weight: .bold))
                        .foregroundStyle(TPLP.currentBlue)
                        .padding(.horizontal, TPLP.pt(5, scale: s))
                        .padding(.vertical, TPLP.pt(2, scale: s))
                        .background(Capsule().fill(Color.white.opacity(0.94)))
                }
            }

            Text(stage.shortPhaseName)
                .font(.system(size: TPLP.pt(11, scale: s), weight: .bold))
                .foregroundStyle(stageInfoBodyColor(completed: completed, isCurrent: isCurrent))
                .lineLimit(2)
                .minimumScaleFactor(0.85)
                .fixedSize(horizontal: false, vertical: true)

            Text(stage.subtitle)
                .font(.system(size: TPLP.pt(9, scale: s), weight: .medium))
                .foregroundStyle(stageInfoSubColor(completed: completed, isCurrent: isCurrent))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, TPLP.pt(9, scale: s))
        .padding(.vertical, TPLP.pt(7, scale: s))
        .frame(maxWidth: TPLP.pt(142, scale: s), alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: TPLP.pt(9, scale: s), style: .continuous)
                .fill(TPLP.stageCalloutFill.opacity(isCurrent ? 0.92 : 0.84))
        )
        .overlay {
            if isCurrent {
                RoundedRectangle(cornerRadius: TPLP.pt(9, scale: s), style: .continuous)
                    .stroke(TPLP.currentBlue.opacity(0.65), lineWidth: TPLP.pt(1.5, scale: s))
            }
        }
    }

    private func stageInfoTitleColor(completed: Bool, isCurrent: Bool) -> Color {
        if completed { return TPLP.completedGreen }
        if isCurrent { return TPLP.currentBlue.opacity(0.95) }
        return Color.white.opacity(0.88)
    }

    private func stageInfoBodyColor(completed: Bool, isCurrent: Bool) -> Color {
        if isCurrent { return .white.opacity(0.98) }
        if completed { return .white.opacity(0.92) }
        return .white.opacity(0.88)
    }

    private func stageInfoSubColor(completed: Bool, isCurrent: Bool) -> Color {
        if isCurrent { return .white.opacity(0.88) }
        if completed { return .white.opacity(0.78) }
        return .white.opacity(0.72)
    }

    private func stageNumberColor(_ state: PathStageDisplayState) -> Color {
        switch state {
        case .completed: return TPLP.completedGreen
        case .current: return .white
        case .upcoming: return Color.white.opacity(0.92)
        }
    }

    @ViewBuilder
    private func markerIcon(state: PathStageDisplayState, scale s: CGFloat, isCurrent: Bool) -> some View {
        let size = TPLP.pt(isCurrent ? 34 : 28, scale: s)
        ZStack {
            if isCurrent {
                Circle()
                    .stroke(TPLP.currentBlue.opacity(0.55), lineWidth: TPLP.pt(3, scale: s))
                    .frame(width: TPLP.pt(48, scale: s), height: TPLP.pt(48, scale: s))
            }
            Circle()
                .fill(Color.white.opacity(0.95))
                .frame(width: size, height: size)
                .shadow(color: .black.opacity(0.12), radius: TPLP.pt(4, scale: s), y: TPLP.pt(2, scale: s))
            switch state {
            case .completed:
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: TPLP.pt(22, scale: s), weight: .bold))
                    .foregroundStyle(TPLP.completedGreen)
            case .current:
                Image(systemName: "mappin.circle.fill")
                    .font(.system(size: TPLP.pt(24, scale: s), weight: .bold))
                    .foregroundStyle(TPLP.currentBlue)
            case .upcoming:
                Circle()
                    .stroke(TPLP.lockedInk, lineWidth: TPLP.pt(2, scale: s))
                    .frame(width: TPLP.pt(14, scale: s), height: TPLP.pt(14, scale: s))
            }
        }
    }

    private func endpointCalloutOverlay(scale s: CGFloat, screenWidth: CGFloat, map: PathMapLayout) -> some View {
        let summit = map.point(xRatio: TPLP.endpointAnchorX, bandY: TPLP.endpointBandY, width: screenWidth)
        let calloutX = summit.x + screenWidth * TPLP.endpointCalloutOffsetX
        let calloutY = summit.y + TPLP.pt(TPLP.endpointCalloutOffsetY, scale: s)

        return VStack(alignment: .leading, spacing: TPLP.pt(3, scale: s)) {
            Text("终点")
                .font(.system(size: TPLP.pt(11, scale: s), weight: .heavy))
                .foregroundStyle(Color(red: 1.0, green: 0.88, blue: 0.35))
            Text(endpointDisplayText)
                .font(.system(size: TPLP.pt(10, scale: s), weight: .semibold))
                .foregroundStyle(.white.opacity(0.95))
                .lineLimit(2)
                .frame(maxWidth: TPLP.pt(120, scale: s), alignment: .leading)
        }
        .padding(.horizontal, TPLP.pt(9, scale: s))
        .padding(.vertical, TPLP.pt(6, scale: s))
        .background(
            RoundedRectangle(cornerRadius: TPLP.pt(8, scale: s), style: .continuous)
                .fill(TPLP.calloutFill)
        )
        .position(x: calloutX, y: calloutY)
        .allowsHitTesting(false)
    }

    private var endpointDisplayText: String {
        endpoint.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func displayState(for stageId: Int) -> PathStageDisplayState {
        if stageId < selectedStageId { return .completed }
        if stageId == selectedStageId { return .current }
        return .upcoming
    }

    // MARK: Detail card

    private func stageDetailCard(scale s: CGFloat, stage: PlanningPathStage) -> some View {
        VStack(alignment: .leading, spacing: TPLP.pt(10, scale: s)) {
            VStack(alignment: .leading, spacing: TPLP.pt(4, scale: s)) {
                Text(stage.cardTitle)
                    .font(.system(size: TPLP.pt(TPLP.cardTitleFont, scale: s), weight: .heavy))
                    .foregroundStyle(TPLP.cardInk)
                Text(stage.subtitle)
                    .font(.system(size: TPLP.pt(TPLP.cardSubFont, scale: s), weight: .medium))
                    .foregroundStyle(TPLP.cardSub)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(alignment: .top, spacing: TPLP.pt(10, scale: s)) {
                goalsColumn(scale: s, goals: stage.goals)
                Rectangle()
                    .fill(TPLP.cardDivider)
                    .frame(width: 1)
                activitiesColumn(scale: s, activities: stage.activities)
            }
        }
        .padding(.horizontal, TPLP.pt(12, scale: s))
        .padding(.vertical, TPLP.pt(12, scale: s))
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            InsightPanelChrome.mainCardBackground(cornerRadius: TPLP.pt(16, scale: s), scale: s)
        }
    }

    private func goalsColumn(scale s: CGFloat, goals: [String]) -> some View {
        VStack(alignment: .leading, spacing: TPLP.pt(6, scale: s)) {
            Text("你会完成以下目标：")
                .font(.system(size: TPLP.pt(TPLP.cardSectionFont, scale: s), weight: .heavy))
                .foregroundStyle(TPLP.cardInk)
            ForEach(goals, id: \.self) { goal in
                HStack(alignment: .top, spacing: TPLP.pt(5, scale: s)) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: TPLP.pt(TPLP.cardRowIcon, scale: s), weight: .bold))
                        .foregroundStyle(TPLP.goalCheck)
                    Text(goal)
                        .font(.system(size: TPLP.pt(TPLP.cardRowFont, scale: s), weight: .medium))
                        .foregroundStyle(TPLP.cardInk)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func activitiesColumn(scale s: CGFloat, activities: [(icon: String, text: String)]) -> some View {
        VStack(alignment: .leading, spacing: TPLP.pt(6, scale: s)) {
            Text("你可能正在进行：")
                .font(.system(size: TPLP.pt(TPLP.cardSectionFont, scale: s), weight: .heavy))
                .foregroundStyle(TPLP.cardInk)
            ForEach(activities, id: \.text) { item in
                HStack(alignment: .top, spacing: TPLP.pt(5, scale: s)) {
                    Image(systemName: item.icon)
                        .font(.system(size: TPLP.pt(TPLP.cardRowIcon, scale: s), weight: .semibold))
                        .foregroundStyle(TPLP.activityTint)
                        .frame(width: TPLP.pt(18, scale: s))
                    Text(item.text)
                        .font(.system(size: TPLP.pt(TPLP.cardRowFont, scale: s), weight: .medium))
                        .foregroundStyle(TPLP.cardSub)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Footer

    private func confirmButton(scale s: CGFloat) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.9)
            let summary = "\(selectedStage.cardTitle) · \(selectedStage.subtitle)"
            onConfirm(selectedStageId, summary)
        } label: {
            Text("确认我在这个阶段")
                .font(.system(size: TPLP.pt(17, scale: s), weight: .heavy))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: TPLP.pt(48, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: TPLP.pt(14, scale: s), style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.30, green: 0.57, blue: 0.97),
                                    TPLP.primaryBlue,
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                )
                .shadow(color: TPLP.primaryBlue.opacity(0.28), radius: TPLP.pt(8, scale: s), y: TPLP.pt(4, scale: s))
        }
        .buttonStyle(TPLPPressStyle())
        .contentShape(Rectangle())
    }

    private func analyzeLink(scale s: CGFloat) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            onRequestAnalysis?()
        } label: {
            HStack(spacing: TPLP.pt(4, scale: s)) {
                Text("补充证据，让 AI 重新判断")
                    .font(.system(size: TPLP.pt(13, scale: s), weight: .semibold))
                Image(systemName: "chevron.right")
                    .font(.system(size: TPLP.pt(11, scale: s), weight: .bold))
            }
            .foregroundStyle(.white.opacity(0.92))
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
        .padding(.bottom, TPLP.pt(2, scale: s))
    }
}

#if DEBUG
#Preview("定位当前位置 5/7") {
    TerritoryPlanningLocatePositionPage(
        territoryName: "财富事业",
        endpoint: "做出自己的产品",
        onBack: {},
        onConfirm: { _, _ in }
    )
}
#endif
