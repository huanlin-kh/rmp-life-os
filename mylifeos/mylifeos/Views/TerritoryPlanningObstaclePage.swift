//
//  TerritoryPlanningObstaclePage.swift
//  mylifeos
//
//  蓝图 · 领地规划 6/7 识别障碍（从当前位置到终点之间最挡路的东西）
//

import SwiftUI
import UIKit

// MARK: - Tokens

private enum TPOB {
    static let refW: CGFloat = 473
    static let pageBg = "0Volu"
    static let mascot = "11f8"

    static let progressGreen = Color(red: 0.24, green: 0.88, blue: 0.42)
    static let progressMuted = Color.white.opacity(0.38)
    static let progressLineMuted = Color.white.opacity(0.28)
    static let heroTitle = Color.white
    static let heroSub = Color.white.opacity(0.88)
    static let cardInk = Color(red: 0.12, green: 0.14, blue: 0.18)
    static let cardSub = Color(red: 0.45, green: 0.48, blue: 0.52)
    static let primaryPurple = Color(red: 0.52, green: 0.28, blue: 0.90)
    static let primaryPurpleDark = Color(red: 0.42, green: 0.20, blue: 0.78)
    static let selectPurple = Color(red: 0.55, green: 0.32, blue: 0.92)
    static let backCircle = Color(red: 0.13, green: 0.45, blue: 0.92)
    static let calloutFill = Color.black.opacity(0.52)
    static let completedGreen = Color(red: 0.18, green: 0.78, blue: 0.38)
    static let lockedInk = Color.white.opacity(0.55)
    static let tileFill = Color(red: 0.99, green: 0.99, blue: 1.0)
    static let tileStroke = Color(red: 0.90, green: 0.91, blue: 0.94)
    static let hintInk = Color(red: 0.48, green: 0.52, blue: 0.58)

    static let topRowBelowSafe: CGFloat = 8
    static let progressBelowBackRow: CGFloat = 8
    static let heroTitleBelowProgress: CGFloat = 8
    static let heroTextBlockHeight: CGFloat = 68
    static let pageBgOffsetY: CGFloat = -20
    /// 白面板起始位置（下移以露出更多山路背景）
    static let panelTopRatio: CGFloat = 0.46
    static let mapBandTopBelowHeader: CGFloat = 44
    static let endpointAnchorX: CGFloat = 0.70
    static let endpointBandY: CGFloat = 0.12

    static func s(_ width: CGFloat) -> CGFloat { max(width / refW, 0.82) }
    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }
}

private struct TPOBPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.78), value: configuration.isPressed)
    }
}

// MARK: - Obstacle options

private struct ObstacleOption: Identifiable, Equatable {
    let id: String
    let title: String
    let subtitle: String
    let imageAsset: String?

    static let catalog: [ObstacleOption] = [
        .init(id: "incomplete_features", title: "功能还没开发完", subtitle: "核心流程未闭环，无法交给用户", imageAsset: "507"),
        .init(id: "no_beta_process", title: "没有真实内测流程", subtitle: "缺邀请、反馈收集和跟进机制", imageAsset: nil),
        .init(id: "user_onboarding", title: "用户不知道怎么开始", subtitle: "首次进入缺引导，用户卡住就流失", imageAsset: "149"),
        .init(id: "ai_unstable", title: "AI 输出不稳定", subtitle: "关键体验波动大，用户难完成闭环", imageAsset: nil),
        .init(id: "inconsistent_progress", title: "每天推进不稳定", subtitle: "无法稳定完成每日关键行动时段", imageAsset: "cc7"),
        .init(id: "direction", title: "下一步优先级不清", subtitle: "不知道先修哪个才能到达终点", imageAsset: "149"),
    ]

    static func personalized(from suggestion: TerritoryPlanningObstacleSuggestion) -> ObstacleOption {
        ObstacleOption(
            id: suggestion.id,
            title: suggestion.title,
            subtitle: suggestion.subtitle,
            imageAsset: suggestion.imageAsset
        )
    }
}

// MARK: - Page

struct TerritoryPlanningObstaclePage: View {
    let territoryName: String
    let endpoint: String
    var aiStages: [TerritoryPlanningPersonalizedStage] = []
    let currentStageTitle: String
    let planningStageId: Int
    var specificGoal: String = ""
    var currentPositionLabel: String = ""
    var initialObstacleIds: [String] = []
    var initialObstacleHint: String = ""
    var aiRecommendedObstacleId: String = ""
    var aiObstacleReason: String = ""
    var isLoadingObstacleAI: Bool = false
    var currentStep: Int = 6
    var totalSteps: Int = 7
    let onBack: () -> Void
    /// optionId 或 "custom"；title；detail
    let onConfirm: (String, String, String) -> Void
    let onSkip: () -> Void
    var onPickHelp: (() -> Void)?

    @State private var selectedIds: Set<String> = []
    @State private var useCustom: Bool = false
    @State private var customDraft: String = ""
    @State private var showCustomField: Bool = false
    @State private var isSelectionPanelExpanded = true
    @State private var didUserAdjustSelection = false
    @FocusState private var customFocused: Bool

    private var obstacleOptions: [ObstacleOption] {
        TerritoryPlanningPathPersonalizer.obstacles(
            territoryName: territoryName,
            endpoint: endpoint,
            specificGoal: specificGoal
        )
        .map(ObstacleOption.personalized(from:))
    }

    private var selectedPresetTitles: [String] {
        obstacleOptions.filter { selectedIds.contains($0.id) }.map(\.title)
    }

    private var resolvedObstacleTitle: String? {
        var parts = selectedPresetTitles
        if useCustom {
            let custom = customDraft.trimmingCharacters(in: .whitespacesAndNewlines)
            if !custom.isEmpty { parts.append(custom) }
        }
        let unique = parts.filter { !$0.isEmpty }
        return unique.isEmpty ? nil : unique.joined(separator: "、")
    }

    private var effectiveObstacleTitle: String {
        resolvedObstacleTitle
            ?? obstacleOptions.first?.title
            ?? ""
    }

    private var canConfirm: Bool {
        !effectiveObstacleTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var selectionCountLabel: String {
        let presetCount = selectedIds.count
        let customCount = useCustom && !customDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 1 : 0
        let total = presetCount + customCount
        return total == 0 ? "尚未选择" : "已选 \(total) 项"
    }

    var body: some View {
        let w = UIScreen.main.bounds.width
        let s = TPOB.s(w)

        GeometryReader { geo in
            let safeTop = max(geo.safeAreaInsets.top, AppSafeAreaInset.keyWindowTop())
            let safeBottom = max(geo.safeAreaInsets.bottom, AppSafeAreaInset.keyWindowBottom())
            let headerH = safeTop
                + TPOB.pt(
                    TPOB.topRowBelowSafe + 36 + TPOB.progressBelowBackRow + 36
                        + TPOB.heroTitleBelowProgress + TPOB.heroTextBlockHeight,
                    scale: s
                )
            let panelTop = max(headerH + TPOB.pt(8, scale: s), geo.size.height * TPOB.panelTopRatio)
            let mapLayout = pathMapLayout(screenHeight: geo.size.height, headerH: headerH, panelTop: panelTop, scale: s)

            let footerH = TPOB.pt(48 + 8 + 28 + 14, scale: s) + max(safeBottom, TPOB.pt(4, scale: s))
            let expandedPanelMaxH = max(TPOB.pt(240, scale: s), geo.size.height - panelTop - footerH)

            ZStack(alignment: .top) {
                fullPageBackground(width: geo.size.width, height: geo.size.height, scale: s)

                VStack(spacing: 0) {
                    topChromeColumn(scale: s, safeTop: safeTop, width: geo.size.width)
                    heroTitleBlock(scale: s, width: geo.size.width)
                    Spacer(minLength: 0)
                }

                mascotOverlay(scale: s, safeTop: safeTop)
                pathMapOverlay(
                    scale: s,
                    screenWidth: geo.size.width,
                    map: mapLayout
                )

                VStack(spacing: 0) {
                    Spacer(minLength: panelTop)

                    VStack(spacing: 0) {
                        selectionPanelHeader(scale: s)

                        if isSelectionPanelExpanded {
                            ScrollView(.vertical, showsIndicators: false) {
                                selectionPanelBody(scale: s)
                            }
                            .frame(maxHeight: expandedPanelMaxH)
                        } else {
                            collapsedSelectionSummary(scale: s)
                        }
                    }
                    .background(
                        UnevenRoundedRectangle(
                            topLeadingRadius: TPOB.pt(20, scale: s),
                            topTrailingRadius: TPOB.pt(20, scale: s)
                        )
                        .fill(Color.white)
                        .shadow(color: .black.opacity(0.08), radius: TPOB.pt(12, scale: s), y: TPOB.pt(-4, scale: s))
                    )
                    .animation(.spring(response: 0.32, dampingFraction: 0.86), value: isSelectionPanelExpanded)

                    footerActions(scale: s, safeBottom: safeBottom)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea(.container, edges: [.top, .bottom])
        .onAppear(perform: applyInitialSelection)
        .onChange(of: aiRecommendedObstacleId) { _, _ in
            guard !didUserAdjustSelection else { return }
            applyInitialSelection()
        }
        .onChange(of: initialObstacleIds) { _, _ in
            guard !didUserAdjustSelection else { return }
            applyInitialSelection()
        }
    }

    private func applyInitialSelection() {
        let savedIds = initialObstacleIds
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && $0 != "custom" }
        if !savedIds.isEmpty {
            selectedIds = Set(savedIds.filter { id in obstacleOptions.contains(where: { $0.id == id }) })
            if selectedIds.isEmpty, let first = savedIds.first, first == "custom" {
                useCustom = true
                showCustomField = true
                customDraft = planningDraftObstacleTitle
                return
            }
            useCustom = savedIds.contains("custom") || (!planningDraftObstacleTitle.isEmpty && selectedIds.isEmpty)
            if useCustom {
                showCustomField = true
                if customDraft.isEmpty { customDraft = planningDraftObstacleTitle }
            }
            if !selectedIds.isEmpty { return }
        }

        if useCustom, !planningDraftObstacleTitle.isEmpty {
            customDraft = planningDraftObstacleTitle
            showCustomField = true
            return
        }

        let aiId = aiRecommendedObstacleId.trimmingCharacters(in: .whitespacesAndNewlines)
        if !aiId.isEmpty, obstacleOptions.contains(where: { $0.id == aiId }) {
            selectedIds = [aiId]
            useCustom = false
            showCustomField = false
            return
        }

        if !selectedIds.isEmpty,
           selectedIds.allSatisfy({ id in obstacleOptions.contains(where: { $0.id == id }) }) {
            return
        }
        if let fallback = obstacleOptions.first?.id {
            selectedIds = [fallback]
        }
    }

    private var planningDraftObstacleTitle: String {
        initialObstacleHint.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: Background

    private func fullPageBackground(width: CGFloat, height: CGFloat, scale s: CGFloat) -> some View {
        let offsetY = TPOB.pt(TPOB.pageBgOffsetY, scale: s)
        return Group {
            if UIImage(named: TPOB.pageBg) != nil {
                Image(TPOB.pageBg)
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
        VStack(spacing: TPOB.pt(TPOB.progressBelowBackRow, scale: s)) {
            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: TPOB.pt(16, scale: s), weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: TPOB.pt(36, scale: s), height: TPOB.pt(36, scale: s))
                        .background(Circle().fill(TPOB.backCircle))
                }
                .buttonStyle(TPOBPressStyle())
                .contentShape(Circle())
                .accessibilityLabel("返回")
                Spacer(minLength: 0)
            }

            VStack(spacing: TPOB.pt(6, scale: s)) {
                Text("\(currentStep)/\(totalSteps) 识别障碍")
                    .font(.system(size: TPOB.pt(15, scale: s), weight: .semibold))
                    .foregroundStyle(.white)
                segmentedProgress(scale: s)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, TPOB.pt(14, scale: s))
        .padding(.top, safeTop + TPOB.pt(TPOB.topRowBelowSafe, scale: s))
        .frame(width: width)
    }

    private func segmentedProgress(scale s: CGFloat) -> some View {
        HStack(spacing: 0) {
            ForEach(1 ... totalSteps, id: \.self) { step in
                HStack(spacing: 0) {
                    Circle()
                        .fill(step <= currentStep ? TPOB.progressGreen : TPOB.progressMuted)
                        .frame(
                            width: TPOB.pt(step == currentStep ? 8 : 6, scale: s),
                            height: TPOB.pt(step == currentStep ? 8 : 6, scale: s)
                        )
                    if step < totalSteps {
                        Rectangle()
                            .fill(step < currentStep ? TPOB.progressGreen : TPOB.progressLineMuted)
                            .frame(width: TPOB.pt(14, scale: s), height: TPOB.pt(2, scale: s))
                    }
                }
            }
        }
    }

    private func heroTitleBlock(scale s: CGFloat, width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TPOB.pt(5, scale: s)) {
            Text("从当前位置到终点，什么最挡路？")
                .font(.system(size: TPOB.pt(24, scale: s), weight: .heavy))
                .foregroundStyle(TPOB.heroTitle)
                .fixedSize(horizontal: false, vertical: true)
            Text("障碍不是情绪，而是中间具体挡着前进的东西。")
                .font(.system(size: TPOB.pt(13, scale: s), weight: .semibold))
                .foregroundStyle(TPOB.heroSub)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, TPOB.pt(14, scale: s))
        .padding(.top, TPOB.pt(TPOB.heroTitleBelowProgress, scale: s))
        .frame(width: width * 0.62, height: TPOB.pt(TPOB.heroTextBlockHeight, scale: s), alignment: .topLeading)
        .frame(width: width, alignment: .leading)
    }

    private func mascotOverlay(scale s: CGFloat, safeTop: CGFloat) -> some View {
        HStack(alignment: .top, spacing: TPOB.pt(6, scale: s)) {
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: TPOB.pt(4, scale: s)) {
                Text("可多选最挡路的因素，路线会围绕它们设计突破路径。")
                    .font(.system(size: TPOB.pt(11, scale: s), weight: .semibold))
                    .foregroundStyle(TPOB.cardInk)
                    .padding(.horizontal, TPOB.pt(9, scale: s))
                    .padding(.vertical, TPOB.pt(7, scale: s))
                    .background(
                        RoundedRectangle(cornerRadius: TPOB.pt(12, scale: s), style: .continuous)
                            .fill(Color.white)
                    )
                    .frame(maxWidth: TPOB.pt(168, scale: s), alignment: .trailing)

                Group {
                    if UIImage(named: TPOB.mascot) != nil {
                        Image(TPOB.mascot)
                            .resizable()
                            .scaledToFit()
                    } else {
                        Image(systemName: "cloud.fill")
                            .font(.system(size: TPOB.pt(44, scale: s)))
                    }
                }
                .frame(width: TPOB.pt(56, scale: s), height: TPOB.pt(56, scale: s))
            }
        }
        .padding(.trailing, TPOB.pt(14, scale: s))
        .padding(.top, safeTop + TPOB.pt(108, scale: s))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
        .allowsHitTesting(false)
    }

    // MARK: Map

    private struct PathMapLayout {
        let top: CGFloat
        let height: CGFloat

        func point(xRatio: CGFloat, bandY: CGFloat, width: CGFloat) -> CGPoint {
            CGPoint(x: width * xRatio, y: top + height * bandY)
        }
    }

    private func pathMapLayout(screenHeight: CGFloat, headerH: CGFloat, panelTop: CGFloat, scale s: CGFloat) -> PathMapLayout {
        let top = headerH + TPOB.pt(TPOB.mapBandTopBelowHeader, scale: s)
        let bottom = panelTop - TPOB.pt(12, scale: s)
        let height = max(TPOB.pt(100, scale: s), bottom - top)
        return PathMapLayout(top: top, height: height)
    }

    private func pathMapOverlay(
        scale s: CGFloat,
        screenWidth: CGFloat,
        map: PathMapLayout
    ) -> some View {
        let summit = map.point(xRatio: TPOB.endpointAnchorX, bandY: TPOB.endpointBandY, width: screenWidth)
        return endpointCallout(scale: s, summit: summit, screenWidth: screenWidth)
            .allowsHitTesting(false)
    }

    private func endpointCallout(scale s: CGFloat, summit: CGPoint, screenWidth: CGFloat) -> some View {
        let text = endpoint.trimmingCharacters(in: .whitespacesAndNewlines)
        let display = text.isEmpty ? "做出自己的产品" : text
        return Text("终点 · \(display)")
            .font(.system(size: TPOB.pt(10, scale: s), weight: .bold))
            .foregroundStyle(Color(red: 1.0, green: 0.88, blue: 0.35))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, TPOB.pt(8, scale: s))
            .padding(.vertical, TPOB.pt(5, scale: s))
            .background(
                RoundedRectangle(cornerRadius: TPOB.pt(8, scale: s), style: .continuous)
                    .fill(TPOB.calloutFill)
            )
            .position(x: summit.x + screenWidth * -0.08, y: summit.y + TPOB.pt(-26, scale: s))
    }

    // MARK: Selection panel

    private func selectionPanelHeader(scale s: CGFloat) -> some View {
        VStack(spacing: TPOB.pt(8, scale: s)) {
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                isSelectionPanelExpanded.toggle()
            } label: {
                Capsule()
                    .fill(Color(red: 0.88, green: 0.89, blue: 0.92))
                    .frame(width: TPOB.pt(36, scale: s), height: TPOB.pt(4, scale: s))
            }
            .buttonStyle(.plain)
            .padding(.top, TPOB.pt(8, scale: s))

            HStack(alignment: .center, spacing: TPOB.pt(8, scale: s)) {
                VStack(alignment: .leading, spacing: TPOB.pt(3, scale: s)) {
                    Text("选择最挡路的东西（可多选）")
                        .font(.system(size: TPOB.pt(16, scale: s), weight: .heavy))
                        .foregroundStyle(TPOB.cardInk)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(selectionCountLabel)
                        .font(.system(size: TPOB.pt(11, scale: s), weight: .semibold))
                        .foregroundStyle(TPOB.hintInk)
                }

                Spacer(minLength: TPOB.pt(6, scale: s))

                if onPickHelp != nil {
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        onPickHelp?()
                    } label: {
                        HStack(spacing: TPOB.pt(3, scale: s)) {
                            Image(systemName: "lightbulb.fill")
                                .font(.system(size: TPOB.pt(13, scale: s), weight: .semibold))
                                .foregroundStyle(Color(red: 1.0, green: 0.82, blue: 0.28))
                            Text("不知道选哪个？")
                                .font(.system(size: TPOB.pt(12, scale: s), weight: .semibold))
                                .foregroundStyle(TPOB.hintInk)
                        }
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    isSelectionPanelExpanded.toggle()
                } label: {
                    Image(systemName: isSelectionPanelExpanded ? "chevron.down" : "chevron.up")
                        .font(.system(size: TPOB.pt(13, scale: s), weight: .bold))
                        .foregroundStyle(TPOB.hintInk)
                        .frame(width: TPOB.pt(28, scale: s), height: TPOB.pt(28, scale: s))
                        .background(Circle().fill(Color(red: 0.96, green: 0.97, blue: 0.99)))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, TPOB.pt(14, scale: s))
        .padding(.bottom, isSelectionPanelExpanded ? TPOB.pt(4, scale: s) : TPOB.pt(10, scale: s))
    }

    private func collapsedSelectionSummary(scale s: CGFloat) -> some View {
        let preview = resolvedObstacleTitle ?? "点上方展开，选择一项或多项障碍"
        return Text(preview)
            .font(.system(size: TPOB.pt(13, scale: s), weight: .semibold))
            .foregroundStyle(TPOB.cardInk)
            .lineLimit(2)
            .minimumScaleFactor(0.85)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, TPOB.pt(14, scale: s))
            .padding(.bottom, TPOB.pt(10, scale: s))
    }

    private func selectionPanelBody(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TPOB.pt(10, scale: s)) {
            if isLoadingObstacleAI {
                HStack(spacing: TPOB.pt(8, scale: s)) {
                    ProgressView()
                        .tint(TPOB.selectPurple)
                    Text("AI 正在结合前 5 步信息分析障碍…")
                        .font(.system(size: TPOB.pt(12, scale: s), weight: .medium))
                        .foregroundStyle(TPOB.cardSub)
                }
            }

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: TPOB.pt(8, scale: s)),
                    GridItem(.flexible(), spacing: TPOB.pt(8, scale: s)),
                ],
                spacing: TPOB.pt(8, scale: s)
            ) {
                ForEach(obstacleOptions) { option in
                    obstacleTile(option, scale: s)
                }
            }

            customObstacleRow(scale: s)
        }
        .padding(.horizontal, TPOB.pt(14, scale: s))
        .padding(.bottom, TPOB.pt(8, scale: s))
    }

    private func obstacleTile(_ option: ObstacleOption, scale s: CGFloat) -> some View {
        let selected = selectedIds.contains(option.id)
        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            didUserAdjustSelection = true
            if selected {
                selectedIds.remove(option.id)
            } else {
                selectedIds.insert(option.id)
            }
        } label: {
            VStack(spacing: TPOB.pt(4, scale: s)) {
                obstacleIcon(option: option, scale: s, selected: selected)
                Text(option.title)
                    .font(.system(size: TPOB.pt(15, scale: s), weight: .heavy))
                    .foregroundStyle(TPOB.cardInk)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                    .multilineTextAlignment(.center)
                Text(option.subtitle)
                    .font(.system(size: TPOB.pt(11, scale: s), weight: .medium))
                    .foregroundStyle(TPOB.cardSub)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                    .frame(maxWidth: .infinity)

                Image(systemName: selected ? "checkmark.square.fill" : "square")
                    .font(.system(size: TPOB.pt(18, scale: s), weight: .bold))
                    .foregroundStyle(selected ? TPOB.selectPurple : TPOB.tileStroke)
            }
            .padding(.horizontal, TPOB.pt(8, scale: s))
            .padding(.vertical, TPOB.pt(8, scale: s))
            .frame(maxWidth: .infinity, minHeight: TPOB.pt(96, scale: s))
            .background(
                RoundedRectangle(cornerRadius: TPOB.pt(12, scale: s), style: .continuous)
                    .fill(TPOB.tileFill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: TPOB.pt(12, scale: s), style: .continuous)
                    .stroke(selected ? TPOB.selectPurple : TPOB.tileStroke, lineWidth: TPOB.pt(selected ? 2 : 1, scale: s))
            )
        }
        .buttonStyle(TPOBPressStyle())
    }

    @ViewBuilder
    private func obstacleIcon(option: ObstacleOption, scale s: CGFloat, selected: Bool) -> some View {
        let side = TPOB.pt(30, scale: s)
        if let asset = option.imageAsset, UIImage(named: asset) != nil {
            Image(asset)
                .resizable()
                .scaledToFit()
                .frame(width: side, height: side)
        } else {
            Image(systemName: fallbackSymbol(for: option.id))
                .font(.system(size: TPOB.pt(28, scale: s), weight: .semibold))
                .foregroundStyle(selected ? TPOB.selectPurple : TPOB.cardSub)
                .frame(width: side, height: side)
        }
    }

    private func fallbackSymbol(for id: String) -> String {
        switch id {
        case "incomplete_features": return "hammer.fill"
        case "no_beta_process": return "person.2.fill"
        case "user_onboarding": return "signpost.right.fill"
        case "ai_unstable": return "sparkles"
        case "inconsistent_progress": return "clock.badge.exclamationmark"
        case "no_validation", "no_validation_loop", "no_tracking", "no_mock_loop", "no_portfolio_proof": return "chart.line.downtrend.xyaxis"
        case "resources": return "lock.fill"
        case "environment": return "globe.asia.australia.fill"
        case "direction": return "arrow.triangle.branch"
        case "skills": return "wrench.and.screwdriver.fill"
        default: return "exclamationmark.triangle.fill"
        }
    }

    private func customObstacleRow(scale s: CGFloat) -> some View {
        VStack(spacing: TPOB.pt(8, scale: s)) {
            Button {
                didUserAdjustSelection = true
                useCustom = true
                showCustomField = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                    customFocused = true
                }
            } label: {
                HStack(spacing: TPOB.pt(8, scale: s)) {
                    Image(systemName: "pencil")
                        .font(.system(size: TPOB.pt(16, scale: s), weight: .semibold))
                        .foregroundStyle(TPOB.selectPurple)
                    Text("其他挡路因素，自定义输入")
                        .font(.system(size: TPOB.pt(15, scale: s), weight: .semibold))
                        .foregroundStyle(TPOB.cardInk)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, TPOB.pt(12, scale: s))
                .padding(.vertical, TPOB.pt(10, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: TPOB.pt(12, scale: s), style: .continuous)
                        .fill(Color(red: 0.97, green: 0.96, blue: 0.99))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: TPOB.pt(12, scale: s), style: .continuous)
                        .stroke(useCustom ? TPOB.selectPurple : TPOB.tileStroke, lineWidth: TPOB.pt(useCustom ? 2 : 1, scale: s))
                )
            }
            .buttonStyle(.plain)

            if showCustomField || useCustom {
                TextField("例如：AI 输出不稳定 / 没有内测流程…", text: $customDraft)
                    .font(.system(size: TPOB.pt(16, scale: s), weight: .medium))
                    .foregroundStyle(TPOB.cardInk)
                    .padding(.horizontal, TPOB.pt(12, scale: s))
                    .padding(.vertical, TPOB.pt(10, scale: s))
                    .background(
                        RoundedRectangle(cornerRadius: TPOB.pt(10, scale: s), style: .continuous)
                            .fill(Color(red: 0.96, green: 0.97, blue: 0.99))
                    )
                    .focused($customFocused)
                    .onChange(of: customDraft) { _, _ in
                        useCustom = true
                    }
            }
        }
    }

    // MARK: Footer

    private func confirmObstaclePayload() -> (optionId: String, title: String, detail: String)? {
        if let title = resolvedObstacleTitle {
            var ids = Array(selectedIds)
            if useCustom, !customDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                ids.append("custom")
            }
            let optionId = ids.isEmpty ? (obstacleOptions.first?.id ?? "custom") : ids.joined(separator: ",")
            let presetDetails = obstacleOptions
                .filter { selectedIds.contains($0.id) }
                .map { "\($0.title) · \($0.subtitle)" }
            var detailParts = presetDetails
            if useCustom {
                let custom = customDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                if !custom.isEmpty { detailParts.append(custom) }
            }
            let detail = detailParts.joined(separator: "；")
            return (optionId, title, detail.isEmpty ? title : detail)
        }

        guard let fallback = obstacleOptions.first else { return nil }
        return (
            fallback.id,
            fallback.title,
            "\(fallback.title) · \(fallback.subtitle)"
        )
    }

    private func footerActions(scale s: CGFloat, safeBottom: CGFloat) -> some View {
        VStack(spacing: TPOB.pt(8, scale: s)) {
            Button {
                guard canConfirm, let payload = confirmObstaclePayload() else { return }
                UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.9)
                onConfirm(payload.optionId, payload.title, payload.detail)
            } label: {
                Text("确认障碍，继续设置行动资源")
                    .font(.system(size: TPOB.pt(16, scale: s), weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: TPOB.pt(48, scale: s))
                    .background(
                        RoundedRectangle(cornerRadius: TPOB.pt(14, scale: s), style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: canConfirm
                                        ? [Color(red: 0.62, green: 0.38, blue: 0.96), TPOB.primaryPurple]
                                        : [Color(red: 0.72, green: 0.78, blue: 0.86), Color(red: 0.72, green: 0.78, blue: 0.86)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    )
                    .shadow(color: canConfirm ? TPOB.primaryPurple.opacity(0.32) : .clear, radius: TPOB.pt(8, scale: s), y: TPOB.pt(4, scale: s))
            }
            .buttonStyle(TPOBPressStyle())
            .disabled(!canConfirm)
            .opacity(canConfirm ? 1 : 0.55)

            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                onSkip()
            } label: {
                HStack(spacing: TPOB.pt(4, scale: s)) {
                    Text("跳过此步，直接生成路线")
                        .font(.system(size: TPOB.pt(13, scale: s), weight: .semibold))
                    Image(systemName: "chevron.right")
                        .font(.system(size: TPOB.pt(11, scale: s), weight: .bold))
                }
                .foregroundStyle(TPOB.hintInk)
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity)
            .padding(.bottom, max(safeBottom, TPOB.pt(4, scale: s)))
        }
        .padding(.horizontal, TPOB.pt(14, scale: s))
        .padding(.top, TPOB.pt(6, scale: s))
        .background(Color.white)
    }
}

#if DEBUG
#Preview("识别障碍 6/7") {
    TerritoryPlanningObstaclePage(
        territoryName: "财富事业",
        endpoint: "10 位真实用户完成完整体验并给出反馈",
        currentStageTitle: "阶段2：产品验证阶段",
        planningStageId: 2,
        specificGoal: "完成 RMP 最小闭环",
        currentPositionLabel: "半成品期",
        onBack: {},
        onConfirm: { _, _, _ in },
        onSkip: {}
    )
}
#endif
