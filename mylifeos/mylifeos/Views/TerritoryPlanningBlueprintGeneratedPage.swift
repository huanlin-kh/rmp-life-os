//
//  TerritoryPlanningBlueprintGeneratedPage.swift
//  mylifeos
//
//  蓝图 · 领地规划 — AI 蓝图规划已生成（设计稿 473pt；底图 894）
//

import SwiftUI
import UIKit

// MARK: - Tokens

private enum TPBGD {
    static let refW: CGFloat = 473
    static let pageBg = "894"
    static let territoryArt = "7e0fa"
    static let stageArt = "a34"
    static let levelArt = "a5b"
    static let keyActionArt = "fc85"
    static let mascotArt = "7c5"

    static let ink = Color(red: 0.12, green: 0.14, blue: 0.18)
    static let inkSoft = Color(red: 0.45, green: 0.48, blue: 0.52)
    static let heroTitle = Color.white
    static let cardFill = Color.white
    static let accent = Color(red: 0.13, green: 0.45, blue: 0.92)
    static let accentLight = Color(red: 0.30, green: 0.57, blue: 0.97)
    static let backCircle = Color.black.opacity(0.28)
    static let tipFill = Color.black.opacity(0.42)

    static let pageBgAspect: CGFloat = 1844.0 / 853.0
    static let pageBgOffsetY: CGFloat = -20
    /// 主标题相对导航栏下移（设计 pt，负值上移）
    static let heroTitleTopOffset: CGFloat = -6
    static let heroTitleBelowNav: CGFloat = 0
    /// 吉祥物+气泡整体最大宽度（不超过屏宽一半，避开中央城堡）
    static let mascotBlockMaxWidthRatio: CGFloat = 0.52

    static func s(_ width: CGFloat) -> CGFloat { max(width / refW, 0.82) }
    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }

    static func badgeColors(for kind: TerritoryPlanningBlueprintPreview.RouteNode.Kind) -> (fill: Color, ink: Color) {
        switch kind {
        case .ultimateGoal:
            return (Color(red: 0.90, green: 0.97, blue: 0.91), Color(red: 0.18, green: 0.62, blue: 0.34))
        case .stage:
            return (Color(red: 0.90, green: 0.95, blue: 1.0), Color(red: 0.18, green: 0.48, blue: 0.92))
        case .level:
            return (Color(red: 1.0, green: 0.94, blue: 0.88), Color(red: 0.92, green: 0.48, blue: 0.18))
        case .keyAction:
            return (Color(red: 0.94, green: 0.90, blue: 1.0), Color(red: 0.52, green: 0.28, blue: 0.90))
        }
    }

    static func iconAsset(for kind: TerritoryPlanningBlueprintPreview.RouteNode.Kind) -> String {
        switch kind {
        case .ultimateGoal: return territoryArt
        case .stage: return stageArt
        case .level: return levelArt
        case .keyAction: return keyActionArt
        }
    }
}

private enum BlueprintDetailSheet: String, Identifiable {
    case stages
    case levels
    case keyActions

    var id: String { rawValue }

    var listKind: TerritoryPlanningBlueprintListKind {
        switch self {
        case .stages: return .stages
        case .levels: return .levels
        case .keyActions: return .keyActions
        }
    }

    var title: String {
        switch self {
        case .stages: return "全部阶段"
        case .levels: return "全部关卡"
        case .keyActions: return "全部关键动作"
        }
    }

    var asset: String {
        switch self {
        case .stages: return TPBGD.stageArt
        case .levels: return TPBGD.levelArt
        case .keyActions: return TPBGD.keyActionArt
        }
    }
}

private struct BlueprintDetailEditPayload: Identifiable {
    let itemID: String
    let kind: TerritoryPlanningBlueprintListKind
    let isNew: Bool
    var id: String { isNew ? "new-\(kind.rawValue)" : itemID }
}

private struct TPBGDPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.78), value: configuration.isPressed)
    }
}

// MARK: - Page

struct TerritoryPlanningBlueprintGeneratedPage: View {
    @Environment(\.applicationIntent) private var applicationIntent
    let draft: TerritoryPlanningDraft
    let onBack: () -> Void
    let onReanalyze: () -> Void
    let onGenerateVisualBlueprint: (TerritoryPlanningBlueprintPreview, String?) async throws -> Void

    @AppStorage(ProMembershipStore.activeStorageKey) private var isProMember = false
    @State private var preview: TerritoryPlanningBlueprintPreview
    @State private var activeDetailSheet: BlueprintDetailSheet?
    @State private var showDepthPaywall = false
    @State private var isGeneratingVisualBlueprint = false
    @State private var visualBlueprintGenerationError: String?

    private var presentation: BlueprintPresentationDTO {
        BlueprintPresentationDTO.from(preview: preview, draft: draft)
    }

    init(
        draft: TerritoryPlanningDraft,
        preview: TerritoryPlanningBlueprintPreview? = nil,
        initialLevelOrder: Int? = nil,
        initialKeyActionIndex: Int = 0,
        onBack: @escaping () -> Void,
        onReanalyze: @escaping () -> Void,
        onGenerateVisualBlueprint: @escaping (TerritoryPlanningBlueprintPreview, String?) async throws -> Void
    ) {
        self.draft = draft
        self.onBack = onBack
        self.onReanalyze = onReanalyze
        self.onGenerateVisualBlueprint = onGenerateVisualBlueprint
        let resolvedPreview: TerritoryPlanningBlueprintPreview
        if let preview {
            resolvedPreview = preview.enriched(with: draft)
        } else {
            resolvedPreview = TerritoryPlanningBlueprintPreview.from(draft: draft)
        }
        _preview = State(initialValue: resolvedPreview)
    }

    var body: some View {
        let w = UIScreen.main.bounds.width
        let s = TPBGD.s(w)

        GeometryReader { geo in
            let safeTop = max(geo.safeAreaInsets.top, AppSafeAreaInset.keyWindowTop())
            let safeBottom = max(geo.safeAreaInsets.bottom, AppSafeAreaInset.keyWindowBottom())

            ZStack(alignment: .top) {
                fullPageBackground(width: geo.size.width, height: geo.size.height, scale: s)

                VStack(spacing: 0) {
                    topChrome(scale: s, safeTop: safeTop, width: geo.size.width)
                    heroSection(scale: s, width: geo.size.width)

                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(spacing: TPBGD.pt(9, scale: s)) {
                            if isProMember {
                                proGoalModule(scale: s, width: geo.size.width)
                                proVerificationModule(scale: s, width: geo.size.width)
                                proPositionModule(scale: s, width: geo.size.width)
                                stageBlueprintCard(scale: s, width: geo.size.width)
                                proCurrentGateModule(scale: s, width: geo.size.width)
                                proKeyStepsModule(scale: s, width: geo.size.width)
                                firstFlagCard(scale: s, width: geo.size.width)
                                riskReminderCard(scale: s, width: geo.size.width)
                                routeAdjustmentCard(scale: s, width: geo.size.width)
                                detailShortcutRow(scale: s, width: geo.size.width)
                            } else {
                                freeSummaryCard(scale: s, width: geo.size.width)
                                firstFlagCard(scale: s, width: geo.size.width)
                                proLockedTeaser(scale: s, width: geo.size.width, title: "证据阶段地图")
                                proLockedTeaser(scale: s, width: geo.size.width, title: "风险预测与路线调整")
                            }
                        }
                        .padding(.horizontal, TPBGD.pt(14, scale: s))
                        .padding(.top, TPBGD.pt(5, scale: s))
                        .padding(.bottom, TPBGD.pt(6, scale: s))
                    }

                    bottomActionBar(scale: s, safeBottom: safeBottom, width: geo.size.width)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea(.container, edges: [.top, .bottom])
        .overlay {
            if showDepthPaywall {
                ProBlueprintDepthUnlockSheet(
                    onActivate: {
                        ProMembershipStore.activatePro()
                        isProMember = true
                        showDepthPaywall = false
                    },
                    onDismiss: { showDepthPaywall = false }
                )
            }
        }
        .sheet(item: $activeDetailSheet) { sheet in
            TerritoryPlanningBlueprintDetailListSheet(
                sheet: sheet,
                scale: TPBGD.s(UIScreen.main.bounds.width),
                preview: $preview,
                onDismiss: { activeDetailSheet = nil }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .alert(
            "生成路径规划图失败",
            isPresented: Binding(
                get: { visualBlueprintGenerationError != nil },
                set: { isPresented in
                    if !isPresented { visualBlueprintGenerationError = nil }
                }
            )
        ) {
            Button("知道了", role: .cancel) {
                visualBlueprintGenerationError = nil
            }
        } message: {
            Text(visualBlueprintGenerationError ?? "请稍后重试。")
        }
    }

    // MARK: Background

    private func fullPageBackground(width: CGFloat, height: CGFloat, scale s: CGFloat) -> some View {
        let imageH = width * TPBGD.pageBgAspect
        let offsetY = TPBGD.pt(TPBGD.pageBgOffsetY, scale: s)
        let fillH = max(imageH, height + TPBGD.pt(48, scale: s))
        return Group {
            if UIImage(named: TPBGD.pageBg) != nil {
                Image(TPBGD.pageBg)
                    .renderingMode(.original)
                    .interpolation(.high)
                    .resizable()
                    .scaledToFill()
                    .frame(width: width, height: fillH)
                    .offset(y: offsetY)
            } else {
                LinearGradient(
                    colors: [
                        Color(red: 0.38, green: 0.78, blue: 0.98),
                        Color(red: 0.96, green: 0.88, blue: 0.62),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
        .frame(width: width, height: height, alignment: .top)
        .clipped()
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    // MARK: Chrome

    private func topChrome(scale s: CGFloat, safeTop: CGFloat, width: CGFloat) -> some View {
        HStack(alignment: .center, spacing: TPBGD.pt(8, scale: s)) {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: TPBGD.pt(16, scale: s), weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: TPBGD.pt(36, scale: s), height: TPBGD.pt(36, scale: s))
                    .background(Circle().fill(TPBGD.backCircle))
            }
            .buttonStyle(.plain)

            Spacer(minLength: 0)

            Button(action: onReanalyze) {
                HStack(spacing: TPBGD.pt(4, scale: s)) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: TPBGD.pt(12, scale: s), weight: .semibold))
                    Text("重新分析")
                        .font(.system(size: TPBGD.pt(13, scale: s), weight: .heavy))
                }
                .foregroundStyle(TPBGD.ink)
                .padding(.horizontal, TPBGD.pt(12, scale: s))
                .padding(.vertical, TPBGD.pt(8, scale: s))
                .background(
                    Capsule(style: .continuous)
                        .fill(Color.white.opacity(0.96))
                        .shadow(color: .black.opacity(0.08), radius: TPBGD.pt(4, scale: s), y: TPBGD.pt(2, scale: s))
                )
            }
            .buttonStyle(TPBGDPressStyle())
        }
        .padding(.horizontal, TPBGD.pt(14, scale: s))
        .padding(.top, safeTop + TPBGD.pt(2, scale: s))
        .frame(width: width)
    }

    private func heroSection(scale s: CGFloat, width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TPBGD.pt(8, scale: s)) {
            Text(isProMember ? "深度蓝图地图" : "AI 蓝图规划已生成")
                .font(.system(size: TPBGD.pt(31, scale: s), weight: .heavy))
                .foregroundStyle(TPBGD.heroTitle)
                .shadow(color: .black.opacity(0.18), radius: TPBGD.pt(4, scale: s), y: TPBGD.pt(2, scale: s))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, alignment: .center)
                .offset(y: TPBGD.pt(TPBGD.heroTitleTopOffset, scale: s))

            mascotBubble(scale: s, width: width)
        }
        .padding(.horizontal, TPBGD.pt(14, scale: s))
        .padding(.top, TPBGD.pt(TPBGD.heroTitleBelowNav, scale: s))
        .frame(width: width, alignment: .leading)
    }

    private func mascotBubble(scale s: CGFloat, width: CGFloat) -> some View {
        let side = TPBGD.pt(54, scale: s)
        let blockMaxW = width * TPBGD.mascotBlockMaxWidthRatio
        let bubbleMaxW = max(TPBGD.pt(120, scale: s), blockMaxW - side - TPBGD.pt(8, scale: s))
        return HStack(alignment: .bottom, spacing: TPBGD.pt(8, scale: s)) {
            Group {
                if UIImage(named: TPBGD.mascotArt) != nil {
                    Image(TPBGD.mascotArt)
                        .resizable()
                        .scaledToFit()
                } else {
                    Image(systemName: "cloud.fill")
                        .font(.system(size: TPBGD.pt(40, scale: s)))
                        .foregroundStyle(.white.opacity(0.9))
                }
            }
            .frame(width: side, height: side)

            Text(isProMember
                ? "完整证据路径、关卡链路与风险调整建议已就绪。"
                : "我根据你已确认的信息，生成了可执行蓝图。确认后即可生成可视化地图。")
                .font(.system(size: TPBGD.pt(12, scale: s), weight: .semibold))
                .foregroundStyle(TPBGD.ink)
                .multilineTextAlignment(.leading)
                .lineSpacing(TPBGD.pt(1, scale: s))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: bubbleMaxW, alignment: .leading)
                .padding(.horizontal, TPBGD.pt(9, scale: s))
                .padding(.vertical, TPBGD.pt(7, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: TPBGD.pt(12, scale: s), style: .continuous)
                        .fill(Color.white)
                )
        }
        .frame(maxWidth: blockMaxW, alignment: .leading)
    }

    // MARK: Blueprint Planner Sections

    private func freeSummaryCard(scale s: CGFloat, width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TPBGD.pt(8, scale: s)) {
            sectionTitle("今日行动摘要", scale: s)
            overviewRow(label: "目标", value: presentation.goalResult, scale: s)
            overviewRow(label: "当前位置", value: presentation.currentPosition, scale: s)
            plannerMetaRow(label: "原因", value: presentation.positionReason, scale: s)
            overviewRow(label: "当前缺口", value: presentation.currentGap, scale: s)
        }
        .padding(.horizontal, TPBGD.pt(13, scale: s))
        .padding(.vertical, TPBGD.pt(12, scale: s))
        .frame(maxWidth: width - TPBGD.pt(28, scale: s), alignment: .leading)
        .background(whiteCardBackground(scale: s))
    }

    private func proGoalModule(scale s: CGFloat, width: CGFloat) -> some View {
        moduleCard(scale: s, width: width, title: "目标结果") {
            Text(presentation.goalResult)
                .font(.system(size: TPBGD.pt(14, scale: s), weight: .semibold))
                .foregroundStyle(TPBGD.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func proVerificationModule(scale s: CGFloat, width: CGFloat) -> some View {
        moduleCard(scale: s, width: width, title: "验证目标") {
            Text(presentation.verificationGoal)
                .font(.system(size: TPBGD.pt(14, scale: s), weight: .semibold))
                .foregroundStyle(TPBGD.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func proPositionModule(scale s: CGFloat, width: CGFloat) -> some View {
        moduleCard(scale: s, width: width, title: "当前位置") {
            plannerMetaRow(label: "当前阶段", value: presentation.currentPosition, scale: s)
            plannerMetaRow(label: "为什么在这里", value: presentation.positionReason, scale: s)
        }
    }

    private func proCurrentGateModule(scale s: CGFloat, width: CGFloat) -> some View {
        moduleCard(scale: s, width: width, title: "当前关卡") {
            Text(presentation.currentEvidenceGate)
                .font(.system(size: TPBGD.pt(14, scale: s), weight: .heavy))
                .foregroundStyle(TPBGD.ink)
            if !presentation.gateStateChange.isEmpty {
                plannerMetaRow(label: "完成后状态变化", value: presentation.gateStateChange, scale: s)
            }
        }
    }

    private func proKeyStepsModule(scale s: CGFloat, width: CGFloat) -> some View {
        moduleCard(scale: s, width: width, title: "关键步骤") {
            if presentation.keySteps.isEmpty {
                Text("暂无关键步骤")
                    .font(.system(size: TPBGD.pt(13, scale: s), weight: .medium))
                    .foregroundStyle(TPBGD.inkSoft)
            } else {
                ForEach(Array(presentation.keySteps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .top, spacing: TPBGD.pt(6, scale: s)) {
                        Text("\(index + 1).")
                            .font(.system(size: TPBGD.pt(12, scale: s), weight: .bold))
                            .foregroundStyle(TPBGD.accent)
                        Text(step)
                            .font(.system(size: TPBGD.pt(12, scale: s), weight: .medium))
                            .foregroundStyle(TPBGD.inkSoft)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private func proLockedTeaser(scale s: CGFloat, width: CGFloat, title: String) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            showDepthPaywall = true
        } label: {
            HStack(spacing: TPBGD.pt(10, scale: s)) {
                Image(systemName: "lock.fill")
                    .font(.system(size: TPBGD.pt(14, scale: s), weight: .semibold))
                    .foregroundStyle(Color(red: 0.92, green: 0.58, blue: 0.12))
                VStack(alignment: .leading, spacing: TPBGD.pt(2, scale: s)) {
                    Text(title)
                        .font(.system(size: TPBGD.pt(14, scale: s), weight: .heavy))
                        .foregroundStyle(TPBGD.ink)
                    Text("开通 Pro 解锁完整蓝图地图")
                        .font(.system(size: TPBGD.pt(11, scale: s), weight: .medium))
                        .foregroundStyle(TPBGD.inkSoft)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: TPBGD.pt(12, scale: s), weight: .bold))
                    .foregroundStyle(TPBGD.inkSoft)
            }
            .padding(.horizontal, TPBGD.pt(13, scale: s))
            .padding(.vertical, TPBGD.pt(12, scale: s))
            .frame(maxWidth: width - TPBGD.pt(28, scale: s), alignment: .leading)
            .background(whiteCardBackground(scale: s))
        }
        .buttonStyle(TPBGDPressStyle())
    }

    private func moduleCard<Content: View>(
        scale s: CGFloat,
        width: CGFloat,
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: TPBGD.pt(8, scale: s)) {
            sectionTitle(title, scale: s)
            content()
        }
        .padding(.horizontal, TPBGD.pt(13, scale: s))
        .padding(.vertical, TPBGD.pt(12, scale: s))
        .frame(maxWidth: width - TPBGD.pt(28, scale: s), alignment: .leading)
        .background(whiteCardBackground(scale: s))
    }

    private func blueprintOverviewCard(scale s: CGFloat, width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TPBGD.pt(8, scale: s)) {
            sectionTitle("验证路径图", scale: s)
            overviewRow(label: "验证目标", value: preview.overview.verificationGoal, scale: s)
            if !preview.overview.successPath.isEmpty {
                VStack(alignment: .leading, spacing: TPBGD.pt(4, scale: s)) {
                    Text("成功路径")
                        .font(.system(size: TPBGD.pt(12, scale: s), weight: .bold))
                        .foregroundStyle(TPBGD.inkSoft)
                    ForEach(Array(preview.overview.successPath.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .top, spacing: TPBGD.pt(6, scale: s)) {
                            Text("\(index + 1).")
                                .font(.system(size: TPBGD.pt(12, scale: s), weight: .bold))
                                .foregroundStyle(TPBGD.accent)
                            Text(step)
                                .font(.system(size: TPBGD.pt(13, scale: s), weight: .semibold))
                                .foregroundStyle(TPBGD.ink)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
            overviewRow(label: "当前位置", value: preview.overview.currentPosition, scale: s)
            if !preview.overview.criticalGapName.isEmpty {
                overviewRow(label: "当前最大缺口", value: preview.overview.criticalGapName, scale: s)
                plannerMetaRow(label: "原因", value: preview.overview.criticalGapReason, scale: s)
            }
            if !preview.overview.nextStageCondition.isEmpty {
                overviewRow(label: "下一阶段条件", value: preview.overview.nextStageCondition, scale: s)
            }
        }
        .padding(.horizontal, TPBGD.pt(13, scale: s))
        .padding(.vertical, TPBGD.pt(12, scale: s))
        .frame(maxWidth: width - TPBGD.pt(28, scale: s), alignment: .leading)
        .background(whiteCardBackground(scale: s))
    }

    private func stageBlueprintCard(scale s: CGFloat, width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TPBGD.pt(10, scale: s)) {
            sectionTitle("阶段蓝图", scale: s)
            if preview.stageBlueprints.isEmpty {
                Text("暂无阶段拆解，请重新生成蓝图。")
                    .font(.system(size: TPBGD.pt(13, scale: s), weight: .medium))
                    .foregroundStyle(TPBGD.inkSoft)
            } else {
                ForEach(preview.stageBlueprints) { stage in
                    stageBlueprintBlock(stage: stage, scale: s)
                }
            }
        }
        .padding(.horizontal, TPBGD.pt(13, scale: s))
        .padding(.vertical, TPBGD.pt(12, scale: s))
        .frame(maxWidth: width - TPBGD.pt(28, scale: s), alignment: .leading)
        .background(whiteCardBackground(scale: s))
    }

    private func stageBlueprintBlock(stage: TerritoryPlanningStageBlueprint, scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TPBGD.pt(6, scale: s)) {
            Text(stage.name)
                .font(.system(size: TPBGD.pt(15, scale: s), weight: .heavy))
                .foregroundStyle(TPBGD.ink)
            plannerMetaRow(label: "目的", value: stage.purpose, scale: s)
            plannerMetaRow(label: "完成标志", value: stage.completionMark, scale: s)
            ForEach(Array(stage.levels.enumerated()), id: \.element.id) { levelIndex, level in
                VStack(alignment: .leading, spacing: TPBGD.pt(4, scale: s)) {
                    Text("关卡\(levelIndex + 1)：\(level.name)")
                        .font(.system(size: TPBGD.pt(13, scale: s), weight: .bold))
                        .foregroundStyle(TPBGD.ink)
                    ForEach(Array(level.steps.enumerated()), id: \.offset) { stepIndex, step in
                        HStack(alignment: .top, spacing: TPBGD.pt(6, scale: s)) {
                            Text("\(stepIndex + 1).")
                                .font(.system(size: TPBGD.pt(12, scale: s), weight: .bold))
                                .foregroundStyle(TPBGD.accent)
                            Text(step)
                                .font(.system(size: TPBGD.pt(12, scale: s), weight: .medium))
                                .foregroundStyle(TPBGD.inkSoft)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .padding(.top, TPBGD.pt(4, scale: s))
            }
            if stage.id != preview.stageBlueprints.last?.id {
                Divider()
                    .padding(.top, TPBGD.pt(4, scale: s))
            }
        }
    }

    private func priorityFocusCard(scale s: CGFloat, width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TPBGD.pt(8, scale: s)) {
            sectionTitle("当前优先关卡", scale: s)
            if !preview.priorityFocus.criticalGapName.isEmpty {
                Text("当前最大缺口：\(preview.priorityFocus.criticalGapName)")
                    .font(.system(size: TPBGD.pt(14, scale: s), weight: .heavy))
                    .foregroundStyle(TPBGD.accent)
            }
            Text(preview.priorityFocus.stageLevelLabel)
                .font(.system(size: TPBGD.pt(15, scale: s), weight: .heavy))
                .foregroundStyle(TPBGD.ink)
            plannerMetaRow(label: "原因", value: preview.priorityFocus.reason, scale: s)
        }
        .padding(.horizontal, TPBGD.pt(13, scale: s))
        .padding(.vertical, TPBGD.pt(12, scale: s))
        .frame(maxWidth: width - TPBGD.pt(28, scale: s), alignment: .leading)
        .background(whiteCardBackground(scale: s))
    }

    private func firstFlagCard(scale s: CGFloat, width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TPBGD.pt(8, scale: s)) {
            sectionTitle("今日第一旗", scale: s)
            plannerMetaRow(label: "动作", value: presentation.firstFlag, scale: s)
            plannerMetaRow(label: "为什么做", value: presentation.causalReason, scale: s)
            plannerMetaRow(label: "做完获得", value: presentation.newEvidenceAfterDone, scale: s)
            plannerMetaRow(
                label: "预计时间",
                value: "\(preview.firstFlagDetail.estimatedMinutes) 分钟以内",
                scale: s
            )
            plannerMetaRow(label: "完成标准", value: preview.firstFlagDetail.doneStandard, scale: s)
        }
        .padding(.horizontal, TPBGD.pt(13, scale: s))
        .padding(.vertical, TPBGD.pt(12, scale: s))
        .frame(maxWidth: width - TPBGD.pt(28, scale: s), alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: TPBGD.pt(16, scale: s), style: .continuous)
                .fill(Color(red: 0.92, green: 0.97, blue: 1.0))
                .overlay(
                    RoundedRectangle(cornerRadius: TPBGD.pt(16, scale: s), style: .continuous)
                        .stroke(TPBGD.accent.opacity(0.35), lineWidth: 1)
                )
        )
    }

    private func riskReminderCard(scale s: CGFloat, width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TPBGD.pt(8, scale: s)) {
            sectionTitle("风险预测", scale: s)
            if !presentation.riskPrediction.isEmpty {
                plannerMetaRow(label: "当前最大风险", value: presentation.riskPrediction, scale: s)
                plannerMetaRow(
                    label: "避免方式",
                    value: "先做 15 分钟最小验证，拿到证据再扩大投入",
                    scale: s
                )
            } else if let risk = preview.riskReminders.first {
                HStack(alignment: .top, spacing: TPBGD.pt(6, scale: s)) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: TPBGD.pt(12, scale: s), weight: .semibold))
                        .foregroundStyle(Color(red: 0.92, green: 0.48, blue: 0.18))
                    Text(risk)
                        .font(.system(size: TPBGD.pt(12, scale: s), weight: .medium))
                        .foregroundStyle(TPBGD.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(.horizontal, TPBGD.pt(13, scale: s))
        .padding(.vertical, TPBGD.pt(12, scale: s))
        .frame(maxWidth: width - TPBGD.pt(28, scale: s), alignment: .leading)
        .background(whiteCardBackground(scale: s))
    }

    private func routeAdjustmentCard(scale s: CGFloat, width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TPBGD.pt(8, scale: s)) {
            sectionTitle("路线调整", scale: s)
            Text(presentation.routeAdjustment)
                .font(.system(size: TPBGD.pt(12, scale: s), weight: .medium))
                .foregroundStyle(TPBGD.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, TPBGD.pt(13, scale: s))
        .padding(.vertical, TPBGD.pt(12, scale: s))
        .frame(maxWidth: width - TPBGD.pt(28, scale: s), alignment: .leading)
        .background(whiteCardBackground(scale: s))
    }

    private func adjustmentRulesCard(scale s: CGFloat, width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TPBGD.pt(8, scale: s)) {
            sectionTitle("调整规则", scale: s)
            Text("如果连续 3 天没有推进，需要重新检查：")
                .font(.system(size: TPBGD.pt(12, scale: s), weight: .semibold))
                .foregroundStyle(TPBGD.inkSoft)
            ForEach(TerritoryPlanningBlueprintPreview.defaultAdjustmentRules, id: \.self) { rule in
                HStack(alignment: .top, spacing: TPBGD.pt(6, scale: s)) {
                    Text("·")
                        .font(.system(size: TPBGD.pt(12, scale: s), weight: .bold))
                        .foregroundStyle(TPBGD.accent)
                    Text(rule)
                        .font(.system(size: TPBGD.pt(12, scale: s), weight: .medium))
                        .foregroundStyle(TPBGD.inkSoft)
                }
            }
        }
        .padding(.horizontal, TPBGD.pt(13, scale: s))
        .padding(.vertical, TPBGD.pt(12, scale: s))
        .frame(maxWidth: width - TPBGD.pt(28, scale: s), alignment: .leading)
        .background(whiteCardBackground(scale: s))
    }

    private func sectionTitle(_ text: String, scale s: CGFloat) -> some View {
        Text(text)
            .font(.system(size: TPBGD.pt(17, scale: s), weight: .heavy))
            .foregroundStyle(TPBGD.ink)
    }

    private func overviewRow(label: String, value: String, scale s: CGFloat) -> some View {
        HStack(alignment: .top, spacing: TPBGD.pt(8, scale: s)) {
            Text(label)
                .font(.system(size: TPBGD.pt(12, scale: s), weight: .bold))
                .foregroundStyle(TPBGD.inkSoft)
                .frame(width: TPBGD.pt(72, scale: s), alignment: .leading)
            Text(value)
                .font(.system(size: TPBGD.pt(13, scale: s), weight: .semibold))
                .foregroundStyle(TPBGD.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func plannerMetaRow(label: String, value: String, scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TPBGD.pt(2, scale: s)) {
            Text(label)
                .font(.system(size: TPBGD.pt(11, scale: s), weight: .bold))
                .foregroundStyle(TPBGD.inkSoft)
            Text(value)
                .font(.system(size: TPBGD.pt(13, scale: s), weight: .medium))
                .foregroundStyle(TPBGD.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Detail Shortcuts

    private func detailShortcutRow(scale s: CGFloat, width: CGFloat) -> some View {
        HStack(spacing: TPBGD.pt(8, scale: s)) {
            detailShortcut(
                scale: s,
                asset: TPBGD.stageArt,
                title: "查看全部阶段",
                count: preview.stageCount,
                action: { activeDetailSheet = .stages }
            )
            detailShortcut(
                scale: s,
                asset: TPBGD.levelArt,
                title: "查看全部关卡",
                count: preview.levelCount,
                action: { activeDetailSheet = .levels }
            )
            detailShortcut(
                scale: s,
                asset: TPBGD.keyActionArt,
                title: "查看全部关键动作",
                count: preview.keyActionCount,
                action: { activeDetailSheet = .keyActions }
            )
        }
        .frame(maxWidth: width - TPBGD.pt(28, scale: s))
    }

    private func detailShortcut(
        scale s: CGFloat,
        asset: String,
        title: String,
        count: Int,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        } label: {
            VStack(spacing: TPBGD.pt(6, scale: s)) {
                statIcon(asset: asset, scale: s, size: TPBGD.pt(34, scale: s))
                Text(title)
                    .font(.system(size: TPBGD.pt(11, scale: s), weight: .heavy))
                    .foregroundStyle(TPBGD.ink)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                Text("\(count) 个")
                    .font(.system(size: TPBGD.pt(12, scale: s), weight: .semibold))
                    .foregroundStyle(TPBGD.inkSoft)
            }
            .padding(.horizontal, TPBGD.pt(6, scale: s))
            .padding(.vertical, TPBGD.pt(9, scale: s))
            .frame(maxWidth: .infinity)
            .background(whiteCardBackground(scale: s))
        }
        .buttonStyle(TPBGDPressStyle())
    }

    // MARK: Bottom

    private func bottomActionBar(scale s: CGFloat, safeBottom: CGFloat, width: CGFloat) -> some View {
        VStack(spacing: TPBGD.pt(7, scale: s)) {
            Button {
                guard !isGeneratingVisualBlueprint else { return }
                UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.9)
                Task { await generateVisualBlueprintFromAI() }
            } label: {
                VStack(spacing: TPBGD.pt(2, scale: s)) {
                    HStack(spacing: TPBGD.pt(8, scale: s)) {
                        if isGeneratingVisualBlueprint {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Image(systemName: "map.fill")
                                .font(.system(size: TPBGD.pt(18, scale: s), weight: .semibold))
                        }
                        Text(isGeneratingVisualBlueprint ? "AI 正在生成路径图..." : "生成路径规划图")
                            .font(.system(size: TPBGD.pt(18, scale: s), weight: .heavy))
                    }
                    Text("根据已确认信息调用 AI 生成远征路线")
                        .font(.system(size: TPBGD.pt(13, scale: s), weight: .semibold))
                        .opacity(0.92)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: TPBGD.pt(60, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: TPBGD.pt(16, scale: s), style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [TPBGD.accentLight, TPBGD.accent],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                )
                .shadow(color: TPBGD.accent.opacity(0.32), radius: TPBGD.pt(8, scale: s), y: TPBGD.pt(4, scale: s))
            }
            .buttonStyle(TPBGDPressStyle())
            .disabled(isGeneratingVisualBlueprint)
            .opacity(isGeneratingVisualBlueprint ? 0.86 : 1)

            HStack(spacing: TPBGD.pt(6, scale: s)) {
                Image(systemName: "lightbulb.fill")
                    .font(.system(size: TPBGD.pt(13, scale: s), weight: .semibold))
                    .foregroundStyle(Color(red: 1.0, green: 0.92, blue: 0.45))
                Text("确认无误后，AI 会基于前面的目标、障碍和时间生成路径规划图")
                    .font(.system(size: TPBGD.pt(12, scale: s), weight: .semibold))
                    .foregroundStyle(.white.opacity(0.95))
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
            }
            .padding(.horizontal, TPBGD.pt(10, scale: s))
            .padding(.vertical, TPBGD.pt(7, scale: s))
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: TPBGD.pt(10, scale: s), style: .continuous)
                    .fill(TPBGD.tipFill)
            )
        }
        .padding(.horizontal, TPBGD.pt(14, scale: s))
        .padding(.bottom, max(safeBottom + TPBGD.pt(5, scale: s), TPBGD.pt(12, scale: s)))
        .frame(width: width)
    }

    @MainActor
    private func generateVisualBlueprintFromAI() async {
        guard !isGeneratingVisualBlueprint else { return }
        isGeneratingVisualBlueprint = true
        visualBlueprintGenerationError = nil
        defer { isGeneratingVisualBlueprint = false }

        do {
            try await onGenerateVisualBlueprint(preview, nil)
        } catch {
            visualBlueprintGenerationError = applicationIntent.safeErrorMessage(for: error)
        }
    }

    // MARK: Shared

    private func whiteCardBackground(scale s: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: TPBGD.pt(16, scale: s), style: .continuous)
            .fill(TPBGD.cardFill)
            .shadow(color: .black.opacity(0.06), radius: TPBGD.pt(8, scale: s), y: TPBGD.pt(3, scale: s))
    }

    @ViewBuilder
    private func statIcon(asset: String, scale s: CGFloat, size: CGFloat) -> some View {
        if UIImage(named: asset) != nil {
            Image(asset)
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
        } else {
            Image(systemName: "star.fill")
                .font(.system(size: size * 0.55, weight: .bold))
                .foregroundStyle(TPBGD.accent)
                .frame(width: size, height: size)
        }
    }
}

// MARK: - Detail List Sheet

private struct TerritoryPlanningBlueprintDetailListSheet: View {
    let sheet: BlueprintDetailSheet
    let scale: CGFloat
    @Binding var preview: TerritoryPlanningBlueprintPreview
    let onDismiss: () -> Void

    @State private var editPayload: BlueprintDetailEditPayload?
    @State private var editTitle = ""
    @State private var editSubtitle = ""

    private var kind: TerritoryPlanningBlueprintListKind { sheet.listKind }

    private var items: [TerritoryPlanningBlueprintPreview.DetailItem] {
        switch kind {
        case .stages: return preview.allStages
        case .levels: return preview.allLevels
        case .keyActions: return preview.allKeyActions
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if items.isEmpty {
                    Text("暂无内容，点击右上角 ➕ 添加")
                        .font(.system(size: TPBGD.pt(16, scale: scale), weight: .medium))
                        .foregroundStyle(TPBGD.inkSoft)
                        .listRowBackground(Color.clear)
                } else {
                    ForEach(items) { item in
                        detailRow(item: item)
                            .listRowInsets(EdgeInsets(
                                top: TPBGD.pt(6, scale: scale),
                                leading: TPBGD.pt(16, scale: scale),
                                bottom: TPBGD.pt(6, scale: scale),
                                trailing: TPBGD.pt(16, scale: scale)
                            ))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    deleteItem(item)
                                } label: {
                                    Label("删除", systemImage: "trash.fill")
                                }
                            }
                            .swipeActions(edge: .leading, allowsFullSwipe: false) {
                                Button {
                                    beginEdit(item)
                                } label: {
                                    Label("编辑", systemImage: "pencil")
                                }
                                .tint(TPBGD.accent)
                            }
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Color(red: 0.97, green: 0.98, blue: 1.0))
            .navigationTitle(sheet.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        beginAdd()
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: TPBGD.pt(19, scale: scale), weight: .semibold))
                    }
                    .accessibilityLabel("添加\(kind.titlePrefix)")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        onDismiss()
                    }
                    .font(.system(size: TPBGD.pt(17, scale: scale), weight: .semibold))
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .sheet(item: $editPayload) { payload in
            editSheet(payload: payload)
        }
    }

    private func detailRow(item: TerritoryPlanningBlueprintPreview.DetailItem) -> some View {
        HStack(alignment: .top, spacing: TPBGD.pt(10, scale: scale)) {
            detailIcon(asset: sheet.asset, size: TPBGD.pt(44, scale: scale))
            VStack(alignment: .leading, spacing: TPBGD.pt(4, scale: scale)) {
                Text(item.title)
                    .font(.system(size: TPBGD.pt(17, scale: scale), weight: .heavy))
                    .foregroundStyle(TPBGD.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(item.subtitle)
                    .font(.system(size: TPBGD.pt(14, scale: scale), weight: .medium))
                    .foregroundStyle(TPBGD.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(TPBGD.pt(12, scale: scale))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: TPBGD.pt(12, scale: scale), style: .continuous)
                .fill(Color.white)
                .shadow(color: .black.opacity(0.04), radius: TPBGD.pt(4, scale: scale), y: TPBGD.pt(2, scale: scale))
        )
        .contentShape(Rectangle())
        .onTapGesture {
            beginEdit(item)
        }
    }

    @ViewBuilder
    private func detailIcon(asset: String, size: CGFloat) -> some View {
        if UIImage(named: asset) != nil {
            Image(asset)
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
        } else {
            Image(systemName: "star.fill")
                .font(.system(size: size * 0.55, weight: .bold))
                .foregroundStyle(TPBGD.accent)
                .frame(width: size, height: size)
        }
    }

    private func editSheet(payload: BlueprintDetailEditPayload) -> some View {
        NavigationStack {
            Form {
                Section("标题") {
                    TextField("标题", text: $editTitle, axis: .vertical)
                        .lineLimit(2 ... 4)
                }
                Section("说明") {
                    TextField("说明", text: $editSubtitle, axis: .vertical)
                        .lineLimit(2 ... 6)
                }
            }
            .navigationTitle(payload.isNew ? "添加\(payload.kind.titlePrefix)" : "编辑\(payload.kind.titlePrefix)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        editPayload = nil
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        saveEdit(payload: payload)
                    }
                    .disabled(editTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }

    private func index(of item: TerritoryPlanningBlueprintPreview.DetailItem) -> Int? {
        items.firstIndex(where: { $0.id == item.id })
    }

    private func deleteItem(_ item: TerritoryPlanningBlueprintPreview.DetailItem) {
        guard let index = index(of: item) else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.85)
        preview.deleteItems(for: kind, at: IndexSet(integer: index))
    }

    private func beginEdit(_ item: TerritoryPlanningBlueprintPreview.DetailItem) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        editTitle = item.title
        editSubtitle = item.subtitle
        editPayload = BlueprintDetailEditPayload(itemID: item.id, kind: kind, isNew: false)
    }

    private func beginAdd() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        editTitle = preview.defaultNewItemTitle(for: kind)
        editSubtitle = preview.defaultNewItemSubtitle(for: kind)
        editPayload = BlueprintDetailEditPayload(itemID: "", kind: kind, isNew: true)
    }

    private func saveEdit(payload: BlueprintDetailEditPayload) {
        let title = editTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let subtitle = editSubtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        let resolvedSubtitle = subtitle.isEmpty ? "暂无说明" : subtitle
        if payload.isNew {
            preview.addItem(for: payload.kind, title: title, subtitle: resolvedSubtitle)
        } else {
            preview.updateItem(
                for: payload.kind,
                id: payload.itemID,
                title: title,
                subtitle: resolvedSubtitle
            )
        }
        editPayload = nil
    }
}

#if DEBUG
#Preview("AI 蓝图规划已生成") {
    TerritoryPlanningBlueprintGeneratedPage(
        draft: TerritoryPlanningDraft(
            territoryName: "RMP App 上架",
            endpoint: "成功上架应用商店",
            planningStageTitle: "跑通蓝图闭环",
            currentProgress: "已有产品原型"
        ),
        onBack: {},
        onReanalyze: {},
        onGenerateVisualBlueprint: { _, _ in }
    )
}
#endif
