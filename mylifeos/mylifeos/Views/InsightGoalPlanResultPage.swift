//
//  InsightGoalPlanResultPage.swift
//  mylifeos
//
//  我有目标想做 · 蓝图结果页 — 设计稿 473pt 基准一比一（底图 0c9f）
//

import SwiftUI
import UIKit

// MARK: - Tokens

private typealias IOT = InsightPanelChrome.OverlayTypography

private enum IGP {
    static let refW: CGFloat = 473
    static func s(_ width: CGFloat) -> CGFloat { max(width / refW, 0.82) }
    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }
    static func font(_ size: CGFloat, scale: CGFloat, weight: Font.Weight = .regular) -> Font {
        IOT.font(size, scale: scale, weight: weight)
    }

    static let pageBg = "0c9f"
    static let petAsset = "bc69"
    static let petFallback = "bc69d2"
    static let islandArt = "4027"
    static let stageArt = "9e21"

    static let ink = Color(red: 0.10, green: 0.12, blue: 0.16)
    static let inkSoft = Color(red: 0.42, green: 0.46, blue: 0.52)
    static let muted = Color(red: 0.58, green: 0.62, blue: 0.66)
    static let green = Color(red: 0.24, green: 0.72, blue: 0.42)
    static let greenDeep = Color(red: 0.18, green: 0.62, blue: 0.34)
    static let greenFill = Color(red: 0.90, green: 0.97, blue: 0.91)
    static let greenLight = Color(red: 0.94, green: 0.99, blue: 0.94)
    static let cardFill = Color.white
    static let speechFill = Color(red: 0.88, green: 0.95, blue: 1.0)
    static let subtitleBlue = Color(red: 0.28, green: 0.52, blue: 0.88)

    static func haptic() {
        let g = UIImpactFeedbackGenerator(style: .heavy)
        g.prepare()
        g.impactOccurred(intensity: 1.0)
    }
}

private struct IGPPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.76), value: configuration.isPressed)
    }
}

private struct BlueprintStage: Identifiable {
    let id: Int
    let title: String
    let subtitle: String
    let locked: Bool
    let active: Bool
}

private struct KeyActionNode: Identifiable {
    let id: Int
    let title: String
    let minutes: Int
    let completed: Bool
    let locked: Bool
}

// MARK: - Page

struct InsightGoalPlanResultPage: View {
    let scale: CGFloat
    let form: GoalSettingFormData
    let onBack: () -> Void
    let onReEdit: () -> Void
    let onSave: () -> Void
    let onStartToday: () -> Void
    let onOpenBlueprintMap: (GoalBlueprintNavigation) -> Void

    @State private var currentStageIndex = 0

    private var stages: [BlueprintStage] {
        [
            .init(id: 0, title: "阶段 1", subtitle: "现状梳理\n(1-2周)", locked: false, active: true),
            .init(id: 1, title: "阶段 2", subtitle: "关键突破\n(1-3月)", locked: false, active: false),
            .init(id: 2, title: "阶段 3", subtitle: "稳定推进\n(3-6月)", locked: false, active: false),
            .init(id: 3, title: "阶段 4", subtitle: "达成目标", locked: true, active: false),
        ]
    }

    private var keyActions: [KeyActionNode] {
        [
            .init(id: 1, title: "梳理现状与核心差距", minutes: 20, completed: true, locked: false),
            .init(id: 2, title: "拆解第一个可执行里程碑", minutes: 25, completed: false, locked: true),
            .init(id: 3, title: "设定本周可验证的小目标", minutes: 15, completed: false, locked: true),
            .init(id: 4, title: "执行并记录第一次推进", minutes: 30, completed: false, locked: true),
            .init(id: 5, title: "复盘并调整下一步", minutes: 15, completed: false, locked: true),
        ]
    }

    private var displayGoal: String {
        let trimmed = form.goalText.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return "设定你的目标" }
        return trimmed
    }

    private var territoryBadgeTitle: String {
        let goal = displayGoal
        if goal.count <= 8 { return goal }
        return String(goal.prefix(7)) + "…"
    }

    private var displayedResearchReport: String? {
        let trimmed = form.researchReport.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    var body: some View {
        let s = scale
        /// 底部悬浮按钮区（无白条底），仅为 ScrollView 留白
        let floatingActionH = IGP.pt(88, scale: s) + max(IGP.pt(8, scale: s), AppSafeAreaInset.keyWindowBottom())
        let bottomPad = floatingActionH + IGP.pt(100, scale: s)

        ZStack(alignment: .bottom) {
            InsightPanelChrome.FullPageBackground(assetName: IGP.pageBg)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                navigationChrome(scale: s)
                    .padding(.horizontal, IGP.pt(14, scale: s))
                    .padding(.top, AppSafeAreaInset.keyWindowTop() + IGP.pt(4, scale: s))
                    .zIndex(10)

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: IGP.pt(12, scale: s)) {
                        headerSection(scale: s)
                        goalCard(scale: s)
                        if let report = displayedResearchReport {
                            researchReportCard(scale: s, report: report)
                        }
                        blueprintSection(scale: s)
                        currentStageCard(scale: s)
                        keyActionsSection(scale: s)
                        todayRecommendCard(scale: s)
                        Color.clear.frame(height: bottomPad)
                    }
                    .padding(.horizontal, IGP.pt(14, scale: s))
                    .padding(.top, IGP.pt(4, scale: s))
                }
                .scrollContentBackground(.hidden)
            }

            bottomActionBar(scale: s)
        }
    }

    // MARK: - Chrome

    private func navigationChrome(scale s: CGFloat) -> some View {
        HStack {
            Button {
                IGP.haptic()
                onBack()
            } label: {
                Image(systemName: "chevron.left")
                    .font(IGP.font(IOT.navIcon, scale: s, weight: .bold))
                    .foregroundStyle(IGP.ink)
                    .frame(width: IGP.pt(40, scale: s), height: IGP.pt(40, scale: s))
                    .background(Circle().fill(Color.white.opacity(0.96)))
                    .shadow(color: .black.opacity(0.10), radius: IGP.pt(4, scale: s), y: IGP.pt(2, scale: s))
            }
            .buttonStyle(IGPPressStyle())

            Spacer(minLength: 0)

            Button {
                IGP.haptic()
            } label: {
                HStack(spacing: IGP.pt(4, scale: s)) {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(IGP.font(12, scale: s, weight: .semibold))
                    Text("历史目标")
                        .font(IGP.font(12, scale: s, weight: .heavy))
                }
                .foregroundStyle(IGP.ink)
                .padding(.horizontal, IGP.pt(12, scale: s))
                .padding(.vertical, IGP.pt(8, scale: s))
                .background(
                    Capsule(style: .continuous)
                        .fill(Color.white.opacity(0.94))
                        .shadow(color: .black.opacity(0.06), radius: IGP.pt(4, scale: s), y: IGP.pt(2, scale: s))
                )
            }
            .buttonStyle(IGPPressStyle())
        }
    }

    // MARK: - Header

    private func headerSection(scale s: CGFloat) -> some View {
        HStack(alignment: .top, spacing: IGP.pt(8, scale: s)) {
            Text("我有目标想做")
                .font(IGP.font(26, scale: s, weight: .heavy))
                .foregroundStyle(IGP.ink)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text("太棒了！让我们一起把目标变成一步步的行动吧！")
                .font(IGP.font(10, scale: s, weight: .heavy))
                .foregroundStyle(IGP.ink)
                .multilineTextAlignment(.trailing)
                .lineLimit(3)
                .padding(.horizontal, IGP.pt(10, scale: s))
                .padding(.vertical, IGP.pt(7, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: IGP.pt(12, scale: s), style: .continuous)
                        .fill(IGP.speechFill)
                        .shadow(color: .black.opacity(0.06), radius: IGP.pt(4, scale: s), y: IGP.pt(2, scale: s))
                )
                .frame(maxWidth: IGP.pt(148, scale: s), alignment: .trailing)
        }
    }

    @ViewBuilder
    private func petImage(scale s: CGFloat) -> some View {
        if UIImage(named: IGP.petAsset) != nil {
            Image(IGP.petAsset)
                .resizable()
                .renderingMode(.original)
                .interpolation(.high)
                .scaledToFit()
        } else if UIImage(named: IGP.petFallback) != nil {
            Image(IGP.petFallback)
                .resizable()
                .renderingMode(.original)
                .scaledToFit()
        } else {
            Image("111")
                .resizable()
                .scaledToFit()
        }
    }

    // MARK: - Goal card

    private func goalCard(scale s: CGFloat) -> some View {
        HStack(alignment: .top, spacing: IGP.pt(10, scale: s)) {
            VStack(alignment: .leading, spacing: IGP.pt(8, scale: s)) {
                HStack {
                    HStack(spacing: IGP.pt(6, scale: s)) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(IGP.font(16, scale: s))
                            .foregroundStyle(IGP.green)
                        Text("你的目标")
                            .font(IGP.font(IOT.sectionTitle, scale: s, weight: .heavy))
                            .foregroundStyle(IGP.ink)
                    }
                    Spacer(minLength: 0)
                    Button {
                        IGP.haptic()
                        onReEdit()
                    } label: {
                        Text("重新编辑")
                            .font(IGP.font(IOT.caption, scale: s, weight: .heavy))
                            .foregroundStyle(IGP.subtitleBlue)
                    }
                    .buttonStyle(IGPPressStyle())
                }

                Text(displayGoal)
                    .font(IGP.font(IOT.body, scale: s, weight: .heavy))
                    .foregroundStyle(IGP.ink)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: IGP.pt(8, scale: s)) {
                    metaTag(scale: s, icon: "chart.bar.fill", text: "当前进度：\(form.currentLevel.isEmpty ? "未填写" : form.currentLevel)")
                    metaTag(scale: s, icon: "clock.fill", text: "每天投入：\(form.availableTime.isEmpty ? "未填写" : form.availableTime)")
                }
                if !form.whyWantToComplete.isEmpty {
                    metaTag(scale: s, icon: "heart.fill", text: "动机：\(form.whyWantToComplete)")
                }
                metaTag(scale: s, icon: "target", text: "完成标准：\(form.expectedGoalLabel)")
                if !form.biggestObstacle.isEmpty {
                    metaTag(scale: s, icon: "exclamationmark.triangle.fill", text: "最大障碍：\(form.biggestObstacle)")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            islandBadge(scale: s)
        }
        .padding(IGP.pt(14, scale: s))
        .background(whiteCard(scale: s))
    }

    private func metaTag(scale s: CGFloat, icon: String, text: String) -> some View {
        HStack(spacing: IGP.pt(4, scale: s)) {
            Image(systemName: icon)
                .font(IGP.font(10, scale: s, weight: .semibold))
                .foregroundStyle(IGP.green)
            Text(text)
                .font(IGP.font(11, scale: s, weight: .semibold))
                .foregroundStyle(IGP.inkSoft)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .padding(.horizontal, IGP.pt(8, scale: s))
        .padding(.vertical, IGP.pt(4, scale: s))
        .background(Capsule().fill(IGP.greenFill.opacity(0.6)))
    }

    private func islandBadge(scale s: CGFloat) -> some View {
        VStack(spacing: IGP.pt(2, scale: s)) {
            if UIImage(named: IGP.islandArt) != nil {
                Image(IGP.islandArt)
                    .resizable()
                    .renderingMode(.original)
                    .scaledToFit()
                    .frame(width: IGP.pt(64, scale: s), height: IGP.pt(64, scale: s))
            }
            Text(territoryBadgeTitle)
                .font(IGP.font(10, scale: s, weight: .heavy))
                .foregroundStyle(IGP.ink)
                .lineLimit(2)
                .multilineTextAlignment(.center)
            Text("新领地")
                .font(IGP.font(9, scale: s, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, IGP.pt(6, scale: s))
                .padding(.vertical, IGP.pt(2, scale: s))
                .background(Capsule().fill(IGP.green))
        }
        .frame(width: IGP.pt(78, scale: s))
    }

    private func researchReportCard(scale s: CGFloat, report: String) -> some View {
        VStack(alignment: .leading, spacing: IGP.pt(8, scale: s)) {
            HStack(spacing: IGP.pt(6, scale: s)) {
                Image(systemName: "doc.text.magnifyingglass")
                    .font(IGP.font(14, scale: s, weight: .bold))
                    .foregroundStyle(IGP.subtitleBlue)
                Text("AI 调研报告")
                    .font(IGP.font(IOT.sectionTitle, scale: s, weight: .heavy))
                    .foregroundStyle(IGP.ink)
            }
            Text(report)
                .font(IGP.font(IOT.bodySecondary, scale: s, weight: .semibold))
                .foregroundStyle(IGP.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(IGP.pt(14, scale: s))
        .background(whiteCard(scale: s))
    }

    // MARK: - Blueprint

    private func blueprintSection(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: IGP.pt(10, scale: s)) {
            HStack {
                HStack(spacing: IGP.pt(4, scale: s)) {
                    Image(systemName: "sparkles")
                        .font(IGP.font(14, scale: s, weight: .bold))
                        .foregroundStyle(Color(red: 1.0, green: 0.78, blue: 0.18))
                    Text("为你生成的蓝图路线")
                        .font(IGP.font(IOT.sectionTitle, scale: s, weight: .heavy))
                        .foregroundStyle(IGP.ink)
                }
                Spacer(minLength: 0)
                Button {
                    IGP.haptic()
                    onOpenBlueprintMap(.fullMap)
                } label: {
                    HStack(spacing: IGP.pt(2, scale: s)) {
                        Text("查看完整地图")
                            .font(IGP.font(IOT.caption, scale: s, weight: .heavy))
                        Image(systemName: "chevron.right")
                            .font(.system(size: IGP.pt(10, scale: s), weight: .bold))
                    }
                    .foregroundStyle(IGP.subtitleBlue)
                }
                .buttonStyle(IGPPressStyle())
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 0) {
                    ForEach(Array(stages.enumerated()), id: \.element.id) { idx, stage in
                        HStack(spacing: 0) {
                            stageNode(scale: s, stage: stage)
                            if idx < stages.count - 1 {
                                dottedConnector(scale: s, faded: stage.locked || !stage.active)
                            }
                        }
                    }
                }
                .padding(.vertical, IGP.pt(4, scale: s))
            }
        }
        .padding(IGP.pt(14, scale: s))
        .background(whiteCard(scale: s))
    }

    private func stageNode(scale s: CGFloat, stage: BlueprintStage) -> some View {
        VStack(spacing: IGP.pt(6, scale: s)) {
            Text(stage.title)
                .font(IGP.font(11, scale: s, weight: .heavy))
                .foregroundStyle(stage.active ? IGP.ink : IGP.muted)
            Text(stage.subtitle)
                .font(IGP.font(10, scale: s, weight: .semibold))
                .foregroundStyle(stage.active ? IGP.inkSoft : IGP.muted)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .frame(width: IGP.pt(78, scale: s))

            ZStack {
                if UIImage(named: IGP.islandArt) != nil {
                    Image(IGP.islandArt)
                        .resizable()
                        .renderingMode(.original)
                        .scaledToFit()
                        .frame(width: IGP.pt(48, scale: s), height: IGP.pt(48, scale: s))
                        .opacity(stage.locked ? 0.35 : (stage.active ? 1 : 0.55))
                } else {
                    Circle()
                        .fill(stage.active ? IGP.greenFill : Color(red: 0.94, green: 0.95, blue: 0.96))
                        .frame(width: IGP.pt(48, scale: s), height: IGP.pt(48, scale: s))
                }
                if stage.locked {
                    Image(systemName: "lock.fill")
                        .font(IGP.font(14, scale: s))
                        .foregroundStyle(IGP.muted)
                } else if stage.active {
                    Image(systemName: "checkmark.circle.fill")
                        .font(IGP.font(16, scale: s))
                        .foregroundStyle(IGP.green)
                        .offset(y: IGP.pt(28, scale: s))
                }
            }
            .frame(height: IGP.pt(56, scale: s))
        }
        .frame(width: IGP.pt(88, scale: s))
    }

    private func dottedConnector(scale s: CGFloat, faded: Bool) -> some View {
        HStack(spacing: IGP.pt(3, scale: s)) {
            ForEach(0..<4, id: \.self) { _ in
                Circle()
                    .fill(faded ? IGP.muted.opacity(0.35) : IGP.green.opacity(0.5))
                    .frame(width: IGP.pt(4, scale: s), height: IGP.pt(4, scale: s))
            }
        }
        .frame(width: IGP.pt(24, scale: s))
        .padding(.bottom, IGP.pt(20, scale: s))
    }

    // MARK: - Current stage

    private func currentStageCard(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: IGP.pt(10, scale: s)) {
            HStack {
                Text("当前阶段 · 现状梳理 (1-2周)")
                    .font(IGP.font(IOT.bodySecondary, scale: s, weight: .heavy))
                    .foregroundStyle(IGP.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 0)
                Text("进行中")
                    .font(IGP.font(10, scale: s, weight: .heavy))
                    .foregroundStyle(IGP.greenDeep)
                    .padding(.horizontal, IGP.pt(8, scale: s))
                    .padding(.vertical, IGP.pt(3, scale: s))
                    .background(Capsule().fill(IGP.greenFill))
            }

            HStack(alignment: .top, spacing: IGP.pt(10, scale: s)) {
                Button { IGP.haptic(); if currentStageIndex > 0 { currentStageIndex -= 1 } } label: {
                    navArrow(scale: s, direction: .left)
                }
                .buttonStyle(IGPPressStyle())
                .opacity(currentStageIndex > 0 ? 1 : 0.3)
                .disabled(currentStageIndex == 0)

                HStack(alignment: .top, spacing: IGP.pt(10, scale: s)) {
                    stageSign(scale: s)
                    levelGoals(scale: s)
                }
                .frame(maxWidth: .infinity)

                Button { IGP.haptic(); if currentStageIndex < 3 { currentStageIndex += 1 } } label: {
                    navArrow(scale: s, direction: .right)
                }
                .buttonStyle(IGPPressStyle())
                .opacity(currentStageIndex < 3 ? 1 : 0.3)
                .disabled(currentStageIndex >= 3)
            }
        }
        .padding(IGP.pt(14, scale: s))
        .background(whiteCard(scale: s))
    }

    private enum ArrowDir { case left, right }

    private func navArrow(scale s: CGFloat, direction: ArrowDir) -> some View {
        Image(systemName: direction == .left ? "chevron.left" : "chevron.right")
            .font(IGP.font(12, scale: s, weight: .bold))
            .foregroundStyle(IGP.muted)
            .frame(width: IGP.pt(28, scale: s), height: IGP.pt(28, scale: s))
            .background(Circle().fill(Color(red: 0.96, green: 0.97, blue: 0.98)))
    }

    private func stageSign(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: IGP.pt(6, scale: s)) {
            if UIImage(named: IGP.stageArt) != nil {
                Image(IGP.stageArt)
                    .resizable()
                    .renderingMode(.original)
                    .scaledToFit()
                    .frame(width: IGP.pt(72, scale: s), height: IGP.pt(52, scale: s))
            }
            Text("当前关卡 1/4")
                .font(IGP.font(IOT.caption, scale: s, weight: .heavy))
                .foregroundStyle(IGP.ink)
            Text("梳理现状，明确差距")
                .font(IGP.font(12, scale: s, weight: .semibold))
                .foregroundStyle(IGP.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
            Text("预计用时：5-7天")
                .font(IGP.font(IOT.micro, scale: s, weight: .semibold))
                .foregroundStyle(IGP.muted)
        }
        .frame(maxWidth: IGP.pt(150, scale: s), alignment: .leading)
    }

    private func levelGoals(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: IGP.pt(6, scale: s)) {
            Text("关卡目标")
                .font(IGP.font(IOT.bodySecondary, scale: s, weight: .heavy))
                .foregroundStyle(IGP.ink)
            ForEach(levelGoalItems, id: \.self) { item in
                HStack(alignment: .top, spacing: IGP.pt(6, scale: s)) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(IGP.font(12, scale: s))
                        .foregroundStyle(IGP.green)
                    Text(item)
                        .font(IGP.font(12, scale: s, weight: .semibold))
                        .foregroundStyle(IGP.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            HStack {
                Spacer(minLength: 0)
                Button {
                    IGP.haptic()
                    onOpenBlueprintMap(.levelDetail(order: 1))
                } label: {
                    HStack(spacing: IGP.pt(2, scale: s)) {
                        Text("关卡详情")
                            .font(IGP.font(IOT.caption, scale: s, weight: .heavy))
                        Image(systemName: "chevron.right")
                            .font(.system(size: IGP.pt(10, scale: s), weight: .bold))
                    }
                    .foregroundStyle(IGP.subtitleBlue)
                }
                .buttonStyle(IGPPressStyle())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var levelGoalItems: [String] {
        [
            "明确当前进展与核心差距",
            "列出第一个最小行动",
            "设定本周可验证的小目标",
        ]
    }

    // MARK: - Key actions

    private func keyActionsSection(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: IGP.pt(10, scale: s)) {
            HStack {
                Text("本关关键动作 (共 5 个)")
                    .font(IGP.font(IOT.sectionTitle, scale: s, weight: .heavy))
                    .foregroundStyle(IGP.ink)
                Spacer(minLength: 0)
                Button {
                    IGP.haptic()
                    onOpenBlueprintMap(.keyActions(order: 1))
                } label: {
                    HStack(spacing: IGP.pt(2, scale: s)) {
                        Text("全部动作")
                            .font(IGP.font(IOT.caption, scale: s, weight: .heavy))
                        Image(systemName: "chevron.right")
                            .font(.system(size: IGP.pt(10, scale: s), weight: .bold))
                    }
                    .foregroundStyle(IGP.subtitleBlue)
                }
                .buttonStyle(IGPPressStyle())
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 0) {
                    ForEach(Array(keyActions.enumerated()), id: \.element.id) { idx, node in
                        HStack(spacing: 0) {
                            keyActionNode(scale: s, node: node)
                            if idx < keyActions.count - 1 {
                                dottedConnector(scale: s, faded: node.locked)
                            }
                        }
                    }
                }
                .padding(.vertical, IGP.pt(4, scale: s))
            }
        }
        .padding(IGP.pt(14, scale: s))
        .background(whiteCard(scale: s))
    }

    private func keyActionNode(scale s: CGFloat, node: KeyActionNode) -> some View {
        Button {
            guard !node.locked else { return }
            IGP.haptic()
            onOpenBlueprintMap(.keyActions(order: 1))
        } label: {
            keyActionNodeBody(scale: s, node: node)
        }
        .buttonStyle(IGPPressStyle())
        .disabled(node.locked)
    }

    private func keyActionNodeBody(scale s: CGFloat, node: KeyActionNode) -> some View {
        VStack(spacing: IGP.pt(6, scale: s)) {
            ZStack {
                Circle()
                    .fill(node.completed ? IGP.green : (node.locked ? Color(red: 0.92, green: 0.93, blue: 0.94) : IGP.greenFill))
                    .frame(width: IGP.pt(32, scale: s), height: IGP.pt(32, scale: s))
                if node.completed {
                    Image(systemName: "checkmark")
                        .font(IGP.font(14, scale: s, weight: .bold))
                        .foregroundStyle(.white)
                } else if node.locked {
                    Image(systemName: "lock.fill")
                        .font(IGP.font(11, scale: s))
                        .foregroundStyle(IGP.muted)
                } else {
                    Text("\(node.id)")
                        .font(IGP.font(13, scale: s, weight: .heavy))
                        .foregroundStyle(IGP.greenDeep)
                }
            }
            Text(node.title)
                .font(IGP.font(10, scale: s, weight: .heavy))
                .foregroundStyle(node.locked ? IGP.muted : IGP.ink)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .frame(width: IGP.pt(88, scale: s))
            Text("约 \(node.minutes) 分钟")
                .font(IGP.font(9, scale: s, weight: .semibold))
                .foregroundStyle(IGP.muted)
        }
        .frame(width: IGP.pt(96, scale: s))
    }

    // MARK: - Today recommend

    private func todayRecommendCard(scale s: CGFloat) -> some View {
        HStack(alignment: .center, spacing: IGP.pt(10, scale: s)) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.85))
                    .frame(width: IGP.pt(48, scale: s), height: IGP.pt(48, scale: s))
                Image(systemName: "mic.fill")
                    .font(IGP.font(20, scale: s, weight: .semibold))
                    .foregroundStyle(IGP.green)
            }

            VStack(alignment: .leading, spacing: IGP.pt(4, scale: s)) {
                HStack(spacing: IGP.pt(4, scale: s)) {
                    Image(systemName: "sparkles")
                        .font(IGP.font(12, scale: s, weight: .bold))
                        .foregroundStyle(Color(red: 1.0, green: 0.78, blue: 0.18))
                    Text("今日推荐一局")
                        .font(IGP.font(IOT.bodySecondary, scale: s, weight: .heavy))
                        .foregroundStyle(IGP.ink)
                }
                Text("从本关第 1 个动作开始")
                    .font(IGP.font(IOT.micro, scale: s, weight: .semibold))
                    .foregroundStyle(IGP.muted)
                Text("梳理现状与核心差距")
                    .font(IGP.font(IOT.body, scale: s, weight: .heavy))
                    .foregroundStyle(IGP.ink)
                Text("先明确当前进展与差距，再拆解第一个可执行动作")
                    .font(IGP.font(IOT.micro, scale: s, weight: .semibold))
                    .foregroundStyle(IGP.inkSoft)
                    .lineLimit(2)
                Text("预计用时 15 分钟")
                    .font(IGP.font(IOT.micro, scale: s, weight: .heavy))
                    .foregroundStyle(IGP.greenDeep)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .trailing, spacing: IGP.pt(2, scale: s)) {
                Text("今天只要 15 分钟，就能离目标更近一步！加油呀~")
                    .font(IGP.font(9, scale: s, weight: .heavy))
                    .foregroundStyle(IGP.ink)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(3)
                    .padding(.horizontal, IGP.pt(8, scale: s))
                    .padding(.vertical, IGP.pt(6, scale: s))
                    .background(
                        RoundedRectangle(cornerRadius: IGP.pt(10, scale: s), style: .continuous)
                            .fill(Color.white.opacity(0.92))
                    )
                    .frame(maxWidth: IGP.pt(108, scale: s))

                petImage(scale: s)
                    .frame(width: IGP.pt(48, scale: s), height: IGP.pt(48, scale: s))
            }
        }
        .padding(IGP.pt(14, scale: s))
        .background(
            RoundedRectangle(cornerRadius: IGP.pt(18, scale: s), style: .continuous)
                .fill(IGP.greenLight)
                .overlay(
                    RoundedRectangle(cornerRadius: IGP.pt(18, scale: s), style: .continuous)
                        .stroke(IGP.green.opacity(0.25), lineWidth: 1)
                )
        )
    }

    // MARK: - Bottom bar

    private func bottomActionBar(scale s: CGFloat) -> some View {
        VStack(spacing: IGP.pt(6, scale: s)) {
            HStack(spacing: IGP.pt(10, scale: s)) {
                Button {
                    IGP.haptic()
                    onSave()
                } label: {
                    HStack(spacing: IGP.pt(6, scale: s)) {
                        Image(systemName: "bookmark")
                            .font(IGP.font(14, scale: s, weight: .semibold))
                        Text("保存到我的目标")
                            .font(IGP.font(IOT.buttonSecondary, scale: s, weight: .heavy))
                    }
                    .foregroundStyle(IGP.ink)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, IGP.pt(14, scale: s))
                    .background(
                        Capsule(style: .continuous)
                            .fill(IGP.cardFill)
                            .overlay(Capsule().stroke(Color.black.opacity(0.12), lineWidth: 1.2))
                    )
                }
                .buttonStyle(IGPPressStyle())

                Button {
                    IGP.haptic()
                    onStartToday()
                } label: {
                    HStack(spacing: IGP.pt(6, scale: s)) {
                        Image(systemName: "play.fill")
                            .font(IGP.font(14, scale: s, weight: .bold))
                        Text("开始今天这一局 (15 分钟)")
                            .font(IGP.font(IOT.buttonSecondary, scale: s, weight: .heavy))
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, IGP.pt(14, scale: s))
                    .background(
                        Capsule(style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [IGP.green, IGP.greenDeep],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .shadow(color: IGP.green.opacity(0.32), radius: IGP.pt(6, scale: s), y: IGP.pt(2, scale: s))
                    )
                }
                .buttonStyle(IGPPressStyle())
            }

            HStack(spacing: IGP.pt(4, scale: s)) {
                Image(systemName: "leaf.fill")
                    .font(IGP.font(10, scale: s))
                    .foregroundStyle(IGP.green)
                Text("开始后将进入专注模式，帮你高效完成这一小步！")
                    .font(IGP.font(IOT.micro, scale: s, weight: .semibold))
                    .foregroundStyle(IGP.muted)
            }
        }
        .padding(.horizontal, IGP.pt(14, scale: s))
        .padding(.top, IGP.pt(6, scale: s))
        .padding(.bottom, max(IGP.pt(10, scale: s), AppSafeAreaInset.keyWindowBottom()))
    }

    // MARK: - Helpers

    private func whiteCard(scale s: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: IGP.pt(18, scale: s), style: .continuous)
            .fill(IGP.cardFill)
            .shadow(color: .black.opacity(0.06), radius: IGP.pt(6, scale: s), y: IGP.pt(2, scale: s))
    }
}

#if DEBUG
#Preview("Goal Plan Result") {
    InsightGoalPlanResultPage(
        scale: 1,
        form: .defaultSample,
        onBack: {},
        onReEdit: {},
        onSave: {},
        onStartToday: {},
        onOpenBlueprintMap: { _ in }
    )
}
#endif
