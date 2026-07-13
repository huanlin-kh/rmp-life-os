//
//  TerritoryPlanningGrowthPathPage.swift
//  mylifeos
//
//  蓝图 · 领地规划 4/7 阶段生成（验证目标 → 判断当前位置之间；设计稿 473pt；底图 0a34）
//

import SwiftUI
import UIKit

// MARK: - Tokens

private enum TPGP {
    static let refW: CGFloat = 473
    static let pageBg = "0Volu"

    static let progressGreen = Color(red: 0.24, green: 0.88, blue: 0.42)
    static let progressActive = Color.white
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
    static let entryGreen = Color(red: 0.18, green: 0.72, blue: 0.42)
    static let exitBlue = Color(red: 0.13, green: 0.45, blue: 0.92)
    static let nextPurple = Color(red: 0.52, green: 0.34, blue: 0.92)
    static let aiInsightFill = Color(red: 0.93, green: 0.97, blue: 1.0)
    static let aiBadgeFill = Color.white.opacity(0.94)
    static let cardDivider = Color(red: 0.90, green: 0.92, blue: 0.94)

    static let topRowBelowSafe: CGFloat = 2
    static let progressBelowBackRow: CGFloat = 6
    static let heroTitleBelowProgress: CGFloat = 10
    static let heroTextBlockHeight: CGFloat = 64
    static let pageBgOffsetY: CGFloat = -20
    static let compactFooterDesignH: CGFloat = 348
    static let mapBandTopBelowHeader: CGFloat = 48
    static let endpointAnchorX: CGFloat = 0.70
    static let endpointBandY: CGFloat = 0.12
    static let endpointCalloutOffsetX: CGFloat = -0.10
    static let endpointCalloutOffsetY: CGFloat = -30
    static let aiBadgeTopBelowSafe: CGFloat = 52

    static func s(_ width: CGFloat) -> CGFloat { max(width / refW, 0.82) }
    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }
}

private struct TPGPPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.78), value: configuration.isPressed)
    }
}

// MARK: - Stage model

private enum GrowthPathStageDisplayState {
    case completed
    case current
    case upcoming
    case locked
}

private struct GrowthPathMapStage: Identifiable {
    let id: Int
    let name: String
    let subtitle: String
    let entryConditions: [String]
    let exitConditions: [String]
    let nextStageName: String
    let nextStageHint: String
    let whyBreakdown: String
    let mapAnchorX: CGFloat
    let mapBandY: CGFloat
    let infoCardAnchorX: CGFloat
    let infoCardBandY: CGFloat
    let numberOffsetXRatio: CGFloat
    let numberOffsetYDesign: CGFloat

    static let layoutCatalog: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] = [
        (0.26, 0.90, 0.70, 0.84, 0.078, 0),
        (0.74, 0.60, 0.24, 0.58, -0.078, 0),
        (0.24, 0.40, 0.62, 0.42, 0.078, 0),
        (0.54, 0.26, 0.50, 0.20, -0.078, 0),
        (0.38, 0.18, 0.72, 0.16, 0.078, 0),
    ]
}

// MARK: - Page

struct TerritoryPlanningGrowthPathPage: View {
    let verificationGoal: String
    let endpoint: String
    var stageMap: PositionStageMap?
    var aiStages: [TerritoryPlanningPersonalizedStage] = []
    var isLoadingStages: Bool = false
    var currentStep: Int = 4
    var totalSteps: Int = 7
    let onBack: () -> Void
    let onRegenerate: () -> Void
    let onConfirm: () -> Void

    @State private var selectedStageId: Int = 1

    private var mapStages: [GrowthPathMapStage] {
        resolvedMapStages()
    }

    private var selectedStage: GrowthPathMapStage {
        mapStages.first(where: { $0.id == selectedStageId })
            ?? mapStages.first
            ?? demoMapStages()[0]
    }

    /// 引擎已写入正式阶段图（区别于本地占位 demo）。
    private var hasEngineStages: Bool {
        stageMap != nil || aiStages.count >= 3
    }

    /// 地图上可点选、底部可确认：有阶段内容且不在加载中。
    private var canInteractWithRoute: Bool {
        !isLoadingStages && !mapStages.isEmpty
    }

    var body: some View {
        let w = UIScreen.main.bounds.width
        let s = TPGP.s(w)

        GeometryReader { geo in
            let safeTop = max(geo.safeAreaInsets.top, AppSafeAreaInset.keyWindowTop())
            let safeBottom = max(geo.safeAreaInsets.bottom, AppSafeAreaInset.keyWindowBottom())
            let headerH = safeTop
                + TPGP.pt(
                    TPGP.topRowBelowSafe + 36 + TPGP.progressBelowBackRow + 36
                        + TPGP.heroTitleBelowProgress + TPGP.heroTextBlockHeight,
                    scale: s
                )
            let bottomReserve = TPGP.pt(TPGP.compactFooterDesignH, scale: s) + safeBottom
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
                }
                .frame(maxWidth: .infinity, alignment: .top)
                .zIndex(10)

                aiGeneratingBadge(scale: s, safeTop: safeTop)
                    .zIndex(11)

                legendOverlay(scale: s, safeTop: safeTop, headerH: headerH, screenWidth: geo.size.width)
                mapMarkersOverlay(scale: s, screenWidth: geo.size.width, map: mapLayout)
                    .zIndex(15)
                endpointCalloutOverlay(scale: s, screenWidth: geo.size.width, map: mapLayout)
                    .zIndex(15)
            }
            .overlay(alignment: .bottom) {
                VStack(spacing: TPGP.pt(8, scale: s)) {
                    stageDetailCard(scale: s, stage: selectedStage)
                        .allowsHitTesting(false)
                    footerButtons(scale: s)
                }
                .padding(.horizontal, TPGP.pt(14, scale: s))
                .padding(.bottom, max(safeBottom, TPGP.pt(4, scale: s)))
            }
            .frame(width: geo.size.width, height: geo.size.height)

            if isLoadingStages {
                stagesLoadingOverlay(scale: s)
            }
        }
        .ignoresSafeArea(.container, edges: [.top, .bottom])
        .onChange(of: isLoadingStages) { _, loading in
            if loading, !hasEngineStages {
                selectedStageId = 1
            }
        }
        .onChange(of: mapStages.map(\.id)) { _, ids in
            guard !ids.isEmpty else { return }
            if !ids.contains(selectedStageId) {
                selectedStageId = ids[0]
            }
        }
    }

    // MARK: Data

    private func resolvedMapStages() -> [GrowthPathMapStage] {
        if let stageMap {
            return stageMap.stages.enumerated().map { index, stage in
                mapStage(from: stage, index: index, allStages: stageMap.stages)
            }
        }
        if aiStages.count >= 3 {
            return aiStages.prefix(5).enumerated().map { index, stage in
                legacyMapStage(from: stage, index: index, allStages: Array(aiStages.prefix(5)))
            }
        }
        return demoMapStages()
    }

    private func mapStage(from stage: PositionStage, index: Int, allStages: [PositionStage]) -> GrowthPathMapStage {
        let layout = GrowthPathMapStage.layoutCatalog[min(index, GrowthPathMapStage.layoutCatalog.count - 1)]
        let next = index + 1 < allStages.count ? allStages[index + 1] : nil
        return GrowthPathMapStage(
            id: stage.order,
            name: stage.name,
            subtitle: stage.objective,
            entryConditions: stage.entryConditions.filter(\.required).map(\.description),
            exitConditions: stage.exitConditions.filter(\.required).map(\.description),
            nextStageName: next?.name ?? endpointDisplayText,
            nextStageHint: next?.objective ?? "完成终点验证",
            whyBreakdown: whyBreakdown(for: stage, index: index, allStages: allStages),
            mapAnchorX: layout.0,
            mapBandY: layout.1,
            infoCardAnchorX: layout.2,
            infoCardBandY: layout.3,
            numberOffsetXRatio: layout.4,
            numberOffsetYDesign: layout.5
        )
    }

    private func legacyMapStage(
        from stage: TerritoryPlanningPersonalizedStage,
        index: Int,
        allStages: [TerritoryPlanningPersonalizedStage]
    ) -> GrowthPathMapStage {
        let layout = GrowthPathMapStage.layoutCatalog[min(index, GrowthPathMapStage.layoutCatalog.count - 1)]
        let next = index + 1 < allStages.count ? allStages[index + 1] : nil
        return GrowthPathMapStage(
            id: index + 1,
            name: stage.shortName,
            subtitle: stage.subtitle,
            entryConditions: stage.goals.prefix(1).map { $0 },
            exitConditions: Array(stage.goals.dropFirst().prefix(3)),
            nextStageName: next?.shortName ?? endpointDisplayText,
            nextStageHint: next?.subtitle ?? "完成终点验证",
            whyBreakdown: "路线按阶段顺序拆开，每一步都要先满足进入条件，才能开始拿下一阶段的证据。",
            mapAnchorX: layout.0,
            mapBandY: layout.1,
            infoCardAnchorX: layout.2,
            infoCardBandY: layout.3,
            numberOffsetXRatio: layout.4,
            numberOffsetYDesign: layout.5
        )
    }

    private func demoMapStages() -> [GrowthPathMapStage] {
        [
            GrowthPathMapStage(
                id: 1, name: "明确目标用户",
                subtitle: "找到你的核心用户群体和真实需求",
                entryConditions: ["已确认验证目标"],
                exitConditions: ["已明确目标用户画像", "已梳理核心需求"],
                nextStageName: "确定产品价值",
                nextStageHint: "验证产品是否解决问题，并获得有效反馈",
                whyBreakdown: "路线从「有人需要」→「愿意体验」→「愿意付费」→「达成目标」拆开。",
                mapAnchorX: 0.26, mapBandY: 0.90, infoCardAnchorX: 0.70, infoCardBandY: 0.84,
                numberOffsetXRatio: 0.078, numberOffsetYDesign: 0
            ),
            GrowthPathMapStage(
                id: 2, name: "确定产品价值",
                subtitle: "验证产品是否解决问题，并获得有效反馈",
                entryConditions: ["已明确目标用户"],
                exitConditions: ["至少3位用户体验", "获得有效反馈", "验证核心价值点"],
                nextStageName: "获得体验用户",
                nextStageHint: "让更多人愿意体验你的产品",
                whyBreakdown: "从「有人需要」到「有人愿意付费」之间，必须先证明产品真的解决了用户问题。",
                mapAnchorX: 0.74, mapBandY: 0.60, infoCardAnchorX: 0.24, infoCardBandY: 0.58,
                numberOffsetXRatio: -0.078, numberOffsetYDesign: 0
            ),
            GrowthPathMapStage(
                id: 3, name: "获得体验用户",
                subtitle: "让真实用户愿意体验并给出反馈",
                entryConditions: ["已验证产品价值"],
                exitConditions: ["获得体验用户", "收集有效反馈"],
                nextStageName: "获得第一位付费用户",
                nextStageHint: "验证有人愿意为此付费",
                whyBreakdown: "体验用户阶段是付费前的关键验证，先证明有人愿意用，再验证有人愿意付。",
                mapAnchorX: 0.24, mapBandY: 0.40, infoCardAnchorX: 0.62, infoCardBandY: 0.42,
                numberOffsetXRatio: 0.078, numberOffsetYDesign: 0
            ),
            GrowthPathMapStage(
                id: 4, name: "获得第一位付费用户",
                subtitle: "验证有人愿意为此付费",
                entryConditions: ["已有体验用户"],
                exitConditions: ["获得第一位付费用户"],
                nextStageName: endpointDisplayText,
                nextStageHint: "完成最终验证目标",
                whyBreakdown: "付费是验证目标是否真正成立的关键证据，比体验更能证明价值。",
                mapAnchorX: 0.54, mapBandY: 0.26, infoCardAnchorX: 0.50, infoCardBandY: 0.20,
                numberOffsetXRatio: -0.078, numberOffsetYDesign: 0
            ),
        ]
    }

    private func whyBreakdown(for stage: PositionStage, index: Int, allStages: [PositionStage]) -> String {
        let chain = allStages.map(\.name).joined(separator: " → ")
        if index + 1 < allStages.count {
            let next = allStages[index + 1].name
            return "路线按「\(chain)」顺序拆开。你现在要先完成「\(stage.name)」，才能进入「\(next)」。"
        }
        return "最后阶段「\(stage.name)」的完成标准，必须等价于你的验证目标。"
    }

    private var endpointDisplayText: String {
        let proof = endpoint.trimmingCharacters(in: .whitespacesAndNewlines)
        if !proof.isEmpty { return proof }
        return verificationGoal.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: Loading

    private func stagesLoadingOverlay(scale s: CGFloat) -> some View {
        ZStack {
            Color.black.opacity(0.18)
                .ignoresSafeArea()
            VStack(spacing: TPGP.pt(10, scale: s)) {
                ProgressView()
                    .tint(.white)
                    .scaleEffect(1.05)
                Text("AI 正在拆解你的成长路线…")
                    .font(.system(size: TPGP.pt(14, scale: s), weight: .semibold))
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, TPGP.pt(20, scale: s))
            .padding(.vertical, TPGP.pt(16, scale: s))
            .background(
                RoundedRectangle(cornerRadius: TPGP.pt(14, scale: s), style: .continuous)
                    .fill(Color.black.opacity(0.55))
            )
        }
        .allowsHitTesting(false)
    }

    // MARK: Background

    private func fullPageBackground(width: CGFloat, height: CGFloat, scale s: CGFloat) -> some View {
        let offsetY = TPGP.pt(TPGP.pageBgOffsetY, scale: s)
        return Group {
            if UIImage(named: TPGP.pageBg) != nil {
                Image(TPGP.pageBg)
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
        VStack(spacing: TPGP.pt(TPGP.progressBelowBackRow, scale: s)) {
            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: TPGP.pt(16, scale: s), weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: TPGP.pt(44, scale: s), height: TPGP.pt(44, scale: s))
                        .background(Circle().fill(TPGP.backCircle))
                }
                .buttonStyle(TPGPPressStyle())
                .contentShape(Circle())
                .accessibilityLabel("返回")
                Spacer(minLength: 0)
            }

            VStack(spacing: TPGP.pt(6, scale: s)) {
                Text("\(currentStep)/\(totalSteps) 阶段生成")
                    .font(.system(size: TPGP.pt(15, scale: s), weight: .semibold))
                    .foregroundStyle(.white)
                segmentedProgress(scale: s)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, TPGP.pt(14, scale: s))
        .padding(.top, safeTop + TPGP.pt(TPGP.topRowBelowSafe, scale: s))
        .frame(width: width)
    }

    private func segmentedProgress(scale s: CGFloat) -> some View {
        HStack(spacing: 0) {
            ForEach(1 ... totalSteps, id: \.self) { step in
                HStack(spacing: 0) {
                    Circle()
                        .fill(progressDotColor(for: step))
                        .frame(
                            width: TPGP.pt(step == currentStep ? 8 : 6, scale: s),
                            height: TPGP.pt(step == currentStep ? 8 : 6, scale: s)
                        )
                    if step < totalSteps {
                        Rectangle()
                            .fill(step < currentStep ? TPGP.progressGreen : TPGP.progressLineMuted)
                            .frame(width: TPGP.pt(14, scale: s), height: TPGP.pt(2, scale: s))
                    }
                }
            }
        }
    }

    private func progressDotColor(for step: Int) -> Color {
        if step < currentStep { return TPGP.progressGreen }
        if step == currentStep { return TPGP.progressActive }
        return TPGP.progressMuted
    }

    private func heroTitleBlock(scale s: CGFloat, width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TPGP.pt(5, scale: s)) {
            Text("AI正在拆解你的成长路线")
                .font(.system(size: TPGP.pt(24, scale: s), weight: .heavy))
                .foregroundStyle(TPGP.heroTitle)
            Text("从验证目标到最终结果，我会先帮你拆成")
                .font(.system(size: TPGP.pt(13, scale: s), weight: .semibold))
                .foregroundStyle(TPGP.heroSub)
            Text("几个必须经过的阶段。")
                .font(.system(size: TPGP.pt(13, scale: s), weight: .semibold))
                .foregroundStyle(TPGP.heroSub)
        }
        .padding(.horizontal, TPGP.pt(14, scale: s))
        .padding(.top, TPGP.pt(TPGP.heroTitleBelowProgress, scale: s))
        .frame(width: width, height: TPGP.pt(TPGP.heroTextBlockHeight, scale: s), alignment: .topLeading)
    }

    private func aiGeneratingBadge(scale s: CGFloat, safeTop: CGFloat) -> some View {
        HStack(spacing: TPGP.pt(5, scale: s)) {
            Image(systemName: "sparkles")
                .font(.system(size: TPGP.pt(12, scale: s), weight: .bold))
                .foregroundStyle(TPGP.primaryBlue)
            Text("AI智能生成中")
                .font(.system(size: TPGP.pt(11, scale: s), weight: .heavy))
                .foregroundStyle(TPGP.primaryBlue)
        }
        .padding(.horizontal, TPGP.pt(10, scale: s))
        .padding(.vertical, TPGP.pt(6, scale: s))
        .background(Capsule(style: .continuous).fill(TPGP.aiBadgeFill))
        .shadow(color: .black.opacity(0.12), radius: TPGP.pt(6, scale: s), y: TPGP.pt(2, scale: s))
        .padding(.trailing, TPGP.pt(14, scale: s))
        .padding(.top, safeTop + TPGP.pt(TPGP.aiBadgeTopBelowSafe, scale: s))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
        .allowsHitTesting(false)
        .opacity(isLoadingStages ? 1 : 0.72)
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
        let top = headerH + TPGP.pt(TPGP.mapBandTopBelowHeader, scale: s)
        let bottom = screenHeight - bottomReserve - TPGP.pt(8, scale: s)
        let height = max(TPGP.pt(120, scale: s), bottom - top)
        return PathMapLayout(top: top, height: height, bottom: top + height)
    }

    // MARK: Map overlays

    private func legendOverlay(scale s: CGFloat, safeTop: CGFloat, headerH: CGFloat, screenWidth: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TPGP.pt(6, scale: s)) {
            Text("阶段状态说明")
                .font(.system(size: TPGP.pt(12, scale: s), weight: .heavy))
                .foregroundStyle(.white)
            legendRow(icon: "checkmark.circle.fill", tint: TPGP.completedGreen, text: "已完成", scale: s)
            legendRow(icon: "circle", tint: TPGP.currentBlue, text: "当前阶段", scale: s)
            legendRow(icon: "circle", tint: TPGP.lockedInk, text: "未开始", scale: s)
            legendRow(icon: "lock.fill", tint: TPGP.lockedInk, text: "未解锁", scale: s)
        }
        .padding(.horizontal, TPGP.pt(10, scale: s))
        .padding(.vertical, TPGP.pt(9, scale: s))
        .background(
            RoundedRectangle(cornerRadius: TPGP.pt(12, scale: s), style: .continuous)
                .fill(TPGP.legendFill)
        )
        .padding(.leading, TPGP.pt(14, scale: s))
        .padding(.top, headerH + TPGP.pt(4, scale: s))
        .frame(maxWidth: screenWidth * 0.46, alignment: .leading)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .allowsHitTesting(false)
    }

    private func legendRow(icon: String, tint: Color, text: String, scale s: CGFloat) -> some View {
        HStack(spacing: TPGP.pt(6, scale: s)) {
            Image(systemName: icon)
                .font(.system(size: TPGP.pt(11, scale: s), weight: .semibold))
                .foregroundStyle(tint)
            Text(text)
                .font(.system(size: TPGP.pt(11, scale: s), weight: .medium))
                .foregroundStyle(.white.opacity(0.92))
        }
    }

    private func mapMarkersOverlay(scale s: CGFloat, screenWidth: CGFloat, map: PathMapLayout) -> some View {
        ZStack {
            ForEach(mapStages) { stage in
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

    private func displayState(for stageId: Int) -> GrowthPathStageDisplayState {
        if isLoadingStages, !hasEngineStages {
            if stageId == 1 { return .completed }
            if stageId == 2 { return .current }
            return .locked
        }
        if stageId == selectedStageId { return .current }
        return .upcoming
    }

    private func stageMarkerCluster(
        stage: GrowthPathMapStage,
        state: GrowthPathStageDisplayState,
        scale s: CGFloat,
        screenWidth: CGFloat,
        stone: CGPoint,
        map: PathMapLayout
    ) -> some View {
        let locked = state == .locked
        let tappable = !locked && canInteractWithRoute
        let numberX = stone.x + screenWidth * stage.numberOffsetXRatio
        let numberY = stone.y + TPGP.pt(stage.numberOffsetYDesign, scale: s)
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

            stageInfoCard(stage: stage, state: state, scale: s)
                .position(x: infoAnchor.x, y: infoAnchor.y)
                .contentShape(RoundedRectangle(cornerRadius: TPGP.pt(9, scale: s), style: .continuous))
                .onTapGesture {
                    selectStage(stage.id, locked: locked)
                }
                .allowsHitTesting(tappable)

            if tappable {
                Color.clear
                    .frame(width: TPGP.pt(52, scale: s), height: TPGP.pt(52, scale: s))
                    .contentShape(Rectangle())
                    .position(stone)
                    .onTapGesture {
                        selectStage(stage.id, locked: locked)
                    }
            }
        }
    }

    private func selectStage(_ stageId: Int, locked: Bool) {
        guard !locked else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        selectedStageId = stageId
    }

    private func stageNumberLabel(
        stageId: Int,
        state: GrowthPathStageDisplayState,
        scale s: CGFloat
    ) -> some View {
        Text("\(stageId)")
            .font(.system(size: TPGP.pt(22, scale: s), weight: .heavy))
            .foregroundStyle(stageNumberColor(state))
            .shadow(color: .black.opacity(0.35), radius: 0, x: 0, y: TPGP.pt(1, scale: s))
            .allowsHitTesting(false)
    }

    private func stageInfoCard(
        stage: GrowthPathMapStage,
        state: GrowthPathStageDisplayState,
        scale s: CGFloat
    ) -> some View {
        let locked = state == .locked
        let isCurrent = state == .current
        let completed = state == .completed
        let useLightCard = locked

        return VStack(alignment: .leading, spacing: TPGP.pt(3, scale: s)) {
            HStack(spacing: TPGP.pt(4, scale: s)) {
                Text("阶段\(stage.id)")
                    .font(.system(size: TPGP.pt(11, scale: s), weight: .heavy))
                    .foregroundStyle(stageInfoTitleColor(completed: completed, isCurrent: isCurrent, locked: locked, lightCard: useLightCard))

                if completed {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: TPGP.pt(10, scale: s), weight: .bold))
                        .foregroundStyle(TPGP.completedGreen)
                } else if locked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: TPGP.pt(9, scale: s), weight: .bold))
                        .foregroundStyle(TPGP.lockedLabelInk.opacity(0.75))
                }
            }

            Text(stage.name)
                .font(.system(size: TPGP.pt(11, scale: s), weight: .bold))
                .foregroundStyle(stageInfoBodyColor(completed: completed, isCurrent: isCurrent, locked: locked, lightCard: useLightCard))
                .lineLimit(2)
                .minimumScaleFactor(0.85)
                .fixedSize(horizontal: false, vertical: true)

            if !locked {
                Text(stage.subtitle)
                    .font(.system(size: TPGP.pt(9, scale: s), weight: .medium))
                    .foregroundStyle(stageInfoSubColor(completed: completed, isCurrent: isCurrent, lightCard: useLightCard))
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, TPGP.pt(9, scale: s))
        .padding(.vertical, TPGP.pt(7, scale: s))
        .frame(maxWidth: TPGP.pt(142, scale: s), alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: TPGP.pt(9, scale: s), style: .continuous)
                .fill(useLightCard ? TPGP.lockedCalloutFill : TPGP.stageCalloutFill.opacity(isCurrent ? 0.92 : 0.84))
        )
        .overlay {
            if isCurrent {
                RoundedRectangle(cornerRadius: TPGP.pt(9, scale: s), style: .continuous)
                    .stroke(TPGP.currentBlue.opacity(0.65), lineWidth: TPGP.pt(1.5, scale: s))
            }
        }
    }

    private func stageInfoTitleColor(completed: Bool, isCurrent: Bool, locked: Bool, lightCard: Bool) -> Color {
        if lightCard { return TPGP.lockedLabelInk.opacity(0.88) }
        if completed { return TPGP.completedGreen }
        if isCurrent { return TPGP.currentBlue.opacity(0.95) }
        return Color.white.opacity(0.88)
    }

    private func stageInfoBodyColor(completed: Bool, isCurrent: Bool, locked: Bool, lightCard: Bool) -> Color {
        if lightCard { return TPGP.lockedLabelInk.opacity(0.92) }
        if isCurrent { return .white.opacity(0.98) }
        if completed { return .white.opacity(0.92) }
        return .white.opacity(0.88)
    }

    private func stageInfoSubColor(completed: Bool, isCurrent: Bool, lightCard: Bool) -> Color {
        if lightCard { return TPGP.cardSub }
        if isCurrent { return .white.opacity(0.88) }
        if completed { return .white.opacity(0.78) }
        return .white.opacity(0.72)
    }

    private func stageNumberColor(_ state: GrowthPathStageDisplayState) -> Color {
        switch state {
        case .completed: return TPGP.completedGreen
        case .current: return .white
        case .upcoming: return Color.white.opacity(0.92)
        case .locked: return TPGP.lockedLabelInk.opacity(0.88)
        }
    }

    @ViewBuilder
    private func markerIcon(state: GrowthPathStageDisplayState, scale s: CGFloat, isCurrent: Bool) -> some View {
        let size = TPGP.pt(isCurrent ? 34 : 28, scale: s)
        ZStack {
            if isCurrent {
                Circle()
                    .stroke(TPGP.currentBlue.opacity(0.55), lineWidth: TPGP.pt(3, scale: s))
                    .frame(width: TPGP.pt(48, scale: s), height: TPGP.pt(48, scale: s))
            }
            Circle()
                .fill(Color.white.opacity(0.95))
                .frame(width: size, height: size)
                .shadow(color: .black.opacity(0.12), radius: TPGP.pt(4, scale: s), y: TPGP.pt(2, scale: s))
            switch state {
            case .completed:
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: TPGP.pt(22, scale: s), weight: .bold))
                    .foregroundStyle(TPGP.completedGreen)
            case .current:
                Circle()
                    .stroke(TPGP.currentBlue, lineWidth: TPGP.pt(3, scale: s))
                    .frame(width: TPGP.pt(16, scale: s), height: TPGP.pt(16, scale: s))
            case .upcoming:
                Circle()
                    .stroke(TPGP.lockedInk, lineWidth: TPGP.pt(2, scale: s))
                    .frame(width: TPGP.pt(14, scale: s), height: TPGP.pt(14, scale: s))
            case .locked:
                Image(systemName: "lock.fill")
                    .font(.system(size: TPGP.pt(16, scale: s), weight: .bold))
                    .foregroundStyle(TPGP.lockedLabelInk)
            }
        }
    }

    private func endpointCalloutOverlay(scale s: CGFloat, screenWidth: CGFloat, map: PathMapLayout) -> some View {
        let summit = map.point(xRatio: TPGP.endpointAnchorX, bandY: TPGP.endpointBandY, width: screenWidth)
        let calloutX = summit.x + screenWidth * TPGP.endpointCalloutOffsetX
        let calloutY = summit.y + TPGP.pt(TPGP.endpointCalloutOffsetY, scale: s)

        return VStack(alignment: .leading, spacing: TPGP.pt(3, scale: s)) {
            Text("最终目标")
                .font(.system(size: TPGP.pt(11, scale: s), weight: .heavy))
                .foregroundStyle(Color(red: 1.0, green: 0.88, blue: 0.35))
            Text(endpointDisplayText)
                .font(.system(size: TPGP.pt(10, scale: s), weight: .semibold))
                .foregroundStyle(.white.opacity(0.95))
                .lineLimit(2)
                .frame(maxWidth: TPGP.pt(120, scale: s), alignment: .leading)
        }
        .padding(.horizontal, TPGP.pt(9, scale: s))
        .padding(.vertical, TPGP.pt(6, scale: s))
        .background(
            RoundedRectangle(cornerRadius: TPGP.pt(8, scale: s), style: .continuous)
                .fill(TPGP.calloutFill)
        )
        .position(x: calloutX, y: calloutY)
        .allowsHitTesting(false)
    }

    // MARK: Detail card

    private func stageDetailCard(scale s: CGFloat, stage: GrowthPathMapStage) -> some View {
        VStack(alignment: .leading, spacing: TPGP.pt(10, scale: s)) {
            VStack(alignment: .leading, spacing: TPGP.pt(4, scale: s)) {
                Text("阶段\(stage.id)：\(stage.name)")
                    .font(.system(size: TPGP.pt(17, scale: s), weight: .heavy))
                    .foregroundStyle(TPGP.primaryBlue)
                Text(stage.subtitle)
                    .font(.system(size: TPGP.pt(13, scale: s), weight: .medium))
                    .foregroundStyle(TPGP.cardSub)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(alignment: .top, spacing: TPGP.pt(8, scale: s)) {
                detailColumn(
                    scale: s,
                    icon: "flag.fill",
                    tint: TPGP.entryGreen,
                    title: "进入条件",
                    items: stage.entryConditions,
                    checkTint: TPGP.entryGreen
                )
                Rectangle()
                    .fill(TPGP.cardDivider)
                    .frame(width: 1)
                detailColumn(
                    scale: s,
                    icon: "target",
                    tint: TPGP.exitBlue,
                    title: "完成标准",
                    items: stage.exitConditions,
                    checkTint: TPGP.cardSub.opacity(0.55)
                )
                Rectangle()
                    .fill(TPGP.cardDivider)
                    .frame(width: 1)
                nextStageColumn(scale: s, stage: stage)
            }

            aiInsightBox(scale: s, text: stage.whyBreakdown)
        }
        .padding(.horizontal, TPGP.pt(12, scale: s))
        .padding(.vertical, TPGP.pt(12, scale: s))
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            InsightPanelChrome.mainCardBackground(cornerRadius: TPGP.pt(16, scale: s), scale: s)
        }
    }

    private func detailColumn(
        scale s: CGFloat,
        icon: String,
        tint: Color,
        title: String,
        items: [String],
        checkTint: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: TPGP.pt(6, scale: s)) {
            HStack(spacing: TPGP.pt(4, scale: s)) {
                Image(systemName: icon)
                    .font(.system(size: TPGP.pt(12, scale: s), weight: .bold))
                    .foregroundStyle(tint)
                Text(title)
                    .font(.system(size: TPGP.pt(11, scale: s), weight: .heavy))
                    .foregroundStyle(TPGP.cardInk)
            }
            ForEach(items, id: \.self) { item in
                HStack(alignment: .top, spacing: TPGP.pt(4, scale: s)) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: TPGP.pt(10, scale: s), weight: .bold))
                        .foregroundStyle(checkTint)
                    Text(item)
                        .font(.system(size: TPGP.pt(10, scale: s), weight: .medium))
                        .foregroundStyle(TPGP.cardInk)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func nextStageColumn(scale s: CGFloat, stage: GrowthPathMapStage) -> some View {
        VStack(alignment: .leading, spacing: TPGP.pt(6, scale: s)) {
            HStack(spacing: TPGP.pt(4, scale: s)) {
                Image(systemName: "arrow.right.circle.fill")
                    .font(.system(size: TPGP.pt(12, scale: s), weight: .bold))
                    .foregroundStyle(TPGP.nextPurple)
                Text("下一阶段")
                    .font(.system(size: TPGP.pt(11, scale: s), weight: .heavy))
                    .foregroundStyle(TPGP.cardInk)
            }
            Text(stage.nextStageName)
                .font(.system(size: TPGP.pt(10, scale: s), weight: .heavy))
                .foregroundStyle(TPGP.cardInk)
                .fixedSize(horizontal: false, vertical: true)
            Text(stage.nextStageHint)
                .font(.system(size: TPGP.pt(9, scale: s), weight: .medium))
                .foregroundStyle(TPGP.cardSub)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func aiInsightBox(scale s: CGFloat, text: String) -> some View {
        HStack(alignment: .top, spacing: TPGP.pt(8, scale: s)) {
            Image(systemName: "cpu")
                .font(.system(size: TPGP.pt(16, scale: s), weight: .semibold))
                .foregroundStyle(TPGP.primaryBlue)
                .frame(width: TPGP.pt(22, scale: s))
            VStack(alignment: .leading, spacing: TPGP.pt(3, scale: s)) {
                Text("为什么这样拆？")
                    .font(.system(size: TPGP.pt(12, scale: s), weight: .heavy))
                    .foregroundStyle(TPGP.primaryBlue)
                Text(text)
                    .font(.system(size: TPGP.pt(11, scale: s), weight: .medium))
                    .foregroundStyle(TPGP.cardSub)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, TPGP.pt(10, scale: s))
        .padding(.vertical, TPGP.pt(10, scale: s))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: TPGP.pt(12, scale: s), style: .continuous)
                .fill(TPGP.aiInsightFill)
        )
    }

    // MARK: Footer

    private func footerButtons(scale s: CGFloat) -> some View {
        HStack(spacing: TPGP.pt(10, scale: s)) {
            Button {
                guard canInteractWithRoute else { return }
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                onRegenerate()
            } label: {
                HStack(spacing: TPGP.pt(5, scale: s)) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: TPGP.pt(14, scale: s), weight: .bold))
                    Text("重新拆解路线")
                        .font(.system(size: TPGP.pt(14, scale: s), weight: .heavy))
                }
                .foregroundStyle(TPGP.primaryBlue)
                .frame(maxWidth: .infinity)
                .frame(height: TPGP.pt(48, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: TPGP.pt(14, scale: s), style: .continuous)
                        .fill(Color.white)
                        .overlay(
                            RoundedRectangle(cornerRadius: TPGP.pt(14, scale: s), style: .continuous)
                                .stroke(TPGP.primaryBlue.opacity(0.35), lineWidth: TPGP.pt(1.5, scale: s))
                        )
                )
            }
            .buttonStyle(TPGPPressStyle())
            .disabled(!canInteractWithRoute)
            .allowsHitTesting(true)

            Button {
                guard canInteractWithRoute else { return }
                UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.9)
                onConfirm()
            } label: {
                HStack(spacing: TPGP.pt(5, scale: s)) {
                    Image(systemName: "checkmark")
                        .font(.system(size: TPGP.pt(14, scale: s), weight: .bold))
                    Text("确认这条路线，进入下一步")
                        .font(.system(size: TPGP.pt(14, scale: s), weight: .heavy))
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: TPGP.pt(48, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: TPGP.pt(14, scale: s), style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.30, green: 0.57, blue: 0.97),
                                    TPGP.primaryBlue,
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                )
                .shadow(color: TPGP.primaryBlue.opacity(0.28), radius: TPGP.pt(8, scale: s), y: TPGP.pt(4, scale: s))
            }
            .buttonStyle(TPGPPressStyle())
            .disabled(!canInteractWithRoute)
            .opacity(canInteractWithRoute ? 1 : 0.55)
            .allowsHitTesting(true)
        }
        .allowsHitTesting(true)
    }
}

#if DEBUG
#Preview("阶段生成 4/7") {
    TerritoryPlanningGrowthPathPage(
        verificationGoal: "获得3笔真实付费",
        endpoint: "获得3笔真实付费",
        stageMap: PositionStageGenerator.localStageMap(
            input: .init(
                verificationGoal: "获得3笔真实付费",
                completionProof: "获得3笔真实付费",
                northStar: "做出自己的产品",
                mainLine: "做出自己的产品",
                territoryName: "财富事业"
            )
        ),
        onBack: {},
        onRegenerate: {},
        onConfirm: {}
    )
}
#endif
