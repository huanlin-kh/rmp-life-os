//
//  InsightBlockageWorkbenchView.swift
//  mylifeos
//
//  卡点工作台：全屏底图（素材 62d2）+ 透明滚动区；各子模块自带卡片背景，对齐设计稿。
//

import SwiftUI
import UIKit

private func blockageWorkbenchHaptic() {
    let g = UIImpactFeedbackGenerator(style: .heavy)
    g.prepare()
    g.impactOccurred(intensity: 1.0)
}

private struct BlockageWorkbenchPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.76), value: configuration.isPressed)
    }
}

/// 工作台正文与标签统一用黑色，避免灰字在浅色卡片上难辨认。
private let workbenchInk = Color.black

/// 立案拆解 / 调整 SOP 入口后的卡点工作台（视觉稿还原）。
struct InsightBlockageWorkbenchView: View {
    let scale: CGFloat
    @Environment(\.applicationIntent) private var applicationIntent
    @ObservedObject var cognition: ApplicationCognitionIntentBoundary
    let monsterId: String
    /// 0 对话 … 1 调整SOP …
    let initialTab: Int
    let onBack: () -> Void
    let onOpenChat: () -> Void
    let onOpenClassicAdjustSOP: () -> Void
    let onOpenTacticsAdjustPage: () -> Void
    let onOpenFeedbackAdjustPage: () -> Void
    let onOneClickReframe: (() -> Void)?
    let onGenerateActionCard: (() -> Void)?

    init(
        scale: CGFloat,
        cognition: ApplicationCognitionIntentBoundary,
        monsterId: String,
        initialTab: Int,
        onBack: @escaping () -> Void,
        onOpenChat: @escaping () -> Void,
        onOpenClassicAdjustSOP: @escaping () -> Void,
        onOpenTacticsAdjustPage: @escaping () -> Void,
        onOpenFeedbackAdjustPage: @escaping () -> Void,
        onOneClickReframe: (() -> Void)? = nil,
        onGenerateActionCard: (() -> Void)? = nil
    ) {
        self.scale = scale
        self.cognition = cognition
        self.monsterId = monsterId
        self.initialTab = initialTab
        self.onBack = onBack
        self.onOpenChat = onOpenChat
        self.onOpenClassicAdjustSOP = onOpenClassicAdjustSOP
        self.onOpenTacticsAdjustPage = onOpenTacticsAdjustPage
        self.onOpenFeedbackAdjustPage = onOpenFeedbackAdjustPage
        self.onOneClickReframe = onOneClickReframe
        self.onGenerateActionCard = onGenerateActionCard
        _selectedTab = State(initialValue: min(5, max(0, initialTab)))
    }

    @State private var selectedTab: Int
    @State private var showExpandAnalysis: Bool = false
    @State private var showPendingCommitBanner: Bool = true

    private var monster: InsightTamingMonster? {
        cognition.tamingMonsters.first(where: { $0.id == monsterId })
    }

    private var titleText: String {
        let n = monster?.name.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !n.isEmpty { return n }
        let pending = cognition.pendingBreakdownTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        return pending.isEmpty ? "当前卡点" : pending
    }

    private var categoryTag: String {
        let n = titleText
        if n.contains("薪") || n.contains("职") || n.contains("工作") { return "职业发展" }
        if n.contains("社交") || n.contains("沟通") { return "人际关系" }
        return "个人成长"
    }

    private var statusTag: String {
        if monster?.isPendingCase == true { return "待拆解" }
        return "处理中"
    }

    private var descriptionText: String {
        let fallback = "我感觉自己付出很多，但不知道怎么开口提薪，害怕被拒绝，犹豫要不要试试。"
        guard let m = monster else { return fallback }
        let userLine = m.chatHistory
            .filter { $0.role.lowercased() == "user" }
            .map { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .last
        if let u = userLine, u.count >= 8 { return String(u.prefix(120)) }
        if let s = monster?.statusLine, s.count >= 6, !s.hasPrefix("状态：") { return s }
        return fallback
    }

    private var creationDateText: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "yyyy.MM.dd"
        return f.string(from: Date())
    }

    private var blockageTypeLabel: String {
        let n = titleText
        if n.contains("薪") || n.contains("谈判") { return "害怕失败" }
        if n.contains("社交") { return "社交焦虑" }
        return "行动拖延"
    }

    private var progressStepIndex: Int {
        guard let m = monster else { return 2 }
        if m.isPendingCase { return 0 }
        let p = m.progress
        if p < 0.12 { return 0 }
        if p < 0.28 { return 1 }
        if p < 0.72 { return 2 }
        if p < 0.95 { return 3 }
        return 4
    }

    private var relatedSOPTitle: String {
        if let first = monster?.strategicBlueprint?.solveModules.first?.moduleName,
           !first.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        {
            return first.contains("SOP") ? first : "\(first) SOP"
        }
        if titleText.contains("薪") { return "提薪谈判全流程 SOP" }
        return "本卡点执行 SOP"
    }

    private var relatedSOPSubtitle: String {
        "从准备到开口的完整 5 步法"
    }

    private var mascotImageName: String {
        guard let m = monster else { return "83d9" }
        if m.name.contains("提薪") { return "83d9" }
        if m.name.contains("社交") { return "46269" }
        return "83d9"
    }

    private var showCommitStrip: Bool {
        cognition.hasPendingBreakdown
            && cognition.pendingBreakdownTargetMonsterId == monsterId
            && showPendingCommitBanner
    }

    private var reframeMyThoughtText: String {
        if case .quick(let q) = cognition.lastBattleCard {
            let t = q.oldBelief.trimmingCharacters(in: .whitespacesAndNewlines)
            if !t.isEmpty { return t }
        }
        let old = monster?.strategicBlueprint?.cognitionCard?.oldBelief
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !old.isEmpty { return old }
        let illusion = (monster?.strategicBlueprint?.reframeIllusion ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !illusion.isEmpty { return illusion }
        return "你真正卡住的不是表面问题，而是担心被否定、价值感受损。"
    }

    private var reframeObjectiveFactText: String {
        if case .quick(let q) = cognition.lastBattleCard {
            let t = q.newPerspective.trimmingCharacters(in: .whitespacesAndNewlines)
            if !t.isEmpty { return t }
        }
        let reality = (monster?.strategicBlueprint?.reframeReality ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !reality.isEmpty { return reality }
        let newB = monster?.strategicBlueprint?.cognitionCard?.newBelief
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !newB.isEmpty { return newB }
        return "把「一次沟通结果」与「自我价值」分开：准备充分、表达清晰，提出合理诉求是专业行为。"
    }

    private var reframeCognitionInsightText: String {
        if case .quick(let q) = cognition.lastBattleCard {
            let t = q.oneLineInsight.trimmingCharacters(in: .whitespacesAndNewlines)
            if !t.isEmpty { return t }
        }
        let insight = monster?.strategicBlueprint?.cognitionCard?.insight
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !insight.isEmpty { return insight }
        return "认知：你害怕的不是表达本身，而是把不同意见等同于自我否定。"
    }

    /// 标题区等保留边距；分栏条与信息条铺满屏宽。
    private var workbenchContentHorizontalInset: CGFloat { 14 * scale }

    var body: some View {
        ZStack(alignment: .top) {
            workbenchBackground
                .ignoresSafeArea()

            VStack(spacing: 0) {
                topFloatingChrome
                    .padding(.horizontal, 14 * scale)
                    .padding(.top, AppSafeAreaInset.keyWindowTop() + 6 * scale)

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 0) {
                        if showCommitStrip {
                            pendingCommitBanner
                                .padding(.bottom, 12 * scale)
                        }

                        headerBlock
                        tabStrip
                            .padding(.top, 14 * scale)
                        metaBar
                            .padding(.top, 12 * scale)

                        Group {
                            if selectedTab == 1 {
                                adjustSOPBody
                            } else {
                                tabPlaceholder
                            }
                        }
                        .padding(.top, 16 * scale)

                        Color.clear.frame(height: max(28, AppSafeAreaInset.keyWindowBottom() + 20 * scale))
                    }
                    .padding(.horizontal, workbenchContentHorizontalInset)
                    .padding(.top, 8 * scale)
                    .padding(.bottom, 8 * scale)
                }
            }
        }
        .onAppear {
            if initialTab == 1 {
                DispatchQueue.main.async {
                    onOpenTacticsAdjustPage()
                }
            }
        }
    }

    private var workbenchBackground: some View {
        ZStack {
            Image("62d2")
                .resizable()
                .scaledToFill()
                .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
                .clipped()
            // 极轻蒙版：保证顶栏按钮与深色文字在复杂底图上仍可读。
            LinearGradient(
                colors: [
                    Color.black.opacity(0.06),
                    Color.black.opacity(0.0),
                    Color.black.opacity(0.05),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .allowsHitTesting(false)
        }
    }

    private var topFloatingChrome: some View {
        HStack {
            Button {
                blockageWorkbenchHaptic()
                onBack()
            } label: {
                Image(systemName: "chevron.left")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(Color(red: 0.32, green: 0.35, blue: 0.38))
                    .frame(width: 40 * scale, height: 40 * scale)
                    .background(Circle().fill(Color.white.opacity(0.92)))
            }
            .buttonStyle(BlockageWorkbenchPressStyle())

            Spacer(minLength: 0)

            Menu {
                Button("打开怪兽对话") {
                    blockageWorkbenchHaptic()
                    onOpenChat()
                }
                Button("模块与计时（经典调整 SOP）") {
                    blockageWorkbenchHaptic()
                    onOpenClassicAdjustSOP()
                }
            } label: {
                Image(systemName: "ellipsis")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(Color(red: 0.32, green: 0.35, blue: 0.38))
                    .frame(width: 40 * scale, height: 40 * scale)
                    .background(Circle().fill(Color.white.opacity(0.92)))
            }
            .buttonStyle(BlockageWorkbenchPressStyle())
        }
    }

    private var pendingCommitBanner: some View {
        VStack(alignment: .leading, spacing: 8 * scale) {
            HStack {
                Text("已生成拆解步骤，确认后写入列表")
                    .gameFont(.bodyBold, scale: scale)
                    .foregroundStyle(Color(red: 0.22, green: 0.42, blue: 0.28))
                Spacer()
                Button {
                    blockageWorkbenchHaptic()
                    showPendingCommitBanner = false
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Color.gray.opacity(0.55))
                }
            }
            Button {
                blockageWorkbenchHaptic()
                Task {
                    _ = await cognition.commitPendingMonsterFromBreakdown()
                    showPendingCommitBanner = false
                }
            } label: {
                Text("确认，生成作战指令")
                    .gameFont(.rowTitle, scale: scale)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12 * scale)
                    .background(
                        RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                            .fill(Color(red: 0.18, green: 0.55, blue: 0.42))
                    )
            }
            .buttonStyle(BlockageWorkbenchPressStyle())
        }
        .padding(14 * scale)
        .background(
            RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                .fill(Color(red: 0.93, green: 0.98, blue: 0.94))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                .stroke(Color(red: 0.55, green: 0.82, blue: 0.62), lineWidth: 1)
        )
    }

    private var headerBlock: some View {
        HStack(alignment: .top, spacing: 10 * scale) {
            VStack(alignment: .leading, spacing: 8 * scale) {
                HStack(alignment: .firstTextBaseline, spacing: 6 * scale) {
                    Text(titleText)
                        .gameFont(.statValue, scale: scale)
                        .foregroundStyle(Color.black.opacity(0.88))
                        .lineLimit(2)
                        .shadow(color: Color.white.opacity(0.9), radius: 0, x: 0, y: 0)
                        .shadow(color: Color.white.opacity(0.45), radius: 6, x: 0, y: 0)
                    Image(systemName: "pencil")
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(workbenchInk.opacity(0.55))
                }

                HStack(spacing: 8 * scale) {
                    Text(categoryTag)
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(Color(red: 0.12, green: 0.52, blue: 0.32))
                        .padding(.horizontal, 10 * scale)
                        .padding(.vertical, 5 * scale)
                        .background(
                            Capsule().fill(Color(red: 0.88, green: 0.96, blue: 0.90))
                        )
                    Text(statusTag)
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(Color(red: 0.92, green: 0.48, blue: 0.12))
                        .padding(.horizontal, 10 * scale)
                        .padding(.vertical, 5 * scale)
                        .background(
                            Capsule().fill(Color(red: 1.0, green: 0.93, blue: 0.82))
                        )
                }

                Text("更新于 3分钟前")
                    .gameFont(.hint, scale: scale)
                    .foregroundStyle(workbenchInk.opacity(0.72))

                Text(descriptionText)
                    .gameFont(.rowTitle, scale: scale)
                    .foregroundStyle(Color.black.opacity(0.78))
                    .lineSpacing(4 * scale)
                    .fixedSize(horizontal: false, vertical: true)
                    .shadow(color: Color.white.opacity(0.7), radius: 0, x: 0, y: 0)
                    .shadow(color: Color.white.opacity(0.35), radius: 4, x: 0, y: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Image(mascotImageName)
                .renderingMode(.original)
                .resizable()
                .scaledToFit()
                .frame(width: 88 * scale, height: 88 * scale)
                .padding(.top, 4 * scale)
        }
    }

    private var tabStrip: some View {
        let items: [(String, String, Int?)] = [
            ("bubble.left.and.bubble.right.fill", "对话", nil),
            ("slider.horizontal.3", "调整SOP", nil),
            ("chart.pie.fill", "关键行为", nil),
            ("list.clipboard.fill", "今日行动", 2),
            ("key.fill", "认知卡片", nil),
            ("arrow.triangle.2.circlepath", "调整与反馈", nil),
        ]
        return HStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { idx, item in
                tabItem(icon: item.0, label: item.1, badge: item.2, index: idx)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, 12 * scale)
        .padding(.horizontal, 2 * scale)
        .background(
            RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                .fill(Color.white.opacity(0.94))
                .shadow(color: Color.black.opacity(0.06), radius: 8 * scale, y: 3 * scale)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                .stroke(Color.black.opacity(0.06), lineWidth: 1)
        )
        .padding(.horizontal, -workbenchContentHorizontalInset)
    }

    private func tabItem(icon: String, label: String, badge: Int?, index: Int) -> some View {
        let on = selectedTab == index
        return Button {
            blockageWorkbenchHaptic()
            if index == 1 {
                onOpenTacticsAdjustPage()
            } else if index == 5 {
                onOpenFeedbackAdjustPage()
            } else {
                selectedTab = index
            }
        } label: {
            VStack(spacing: 6 * scale) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: icon)
                        .font(.system(size: 18 * scale, weight: on ? .bold : .medium))
                        .foregroundStyle(on ? Color(red: 0.10, green: 0.55, blue: 0.42) : workbenchInk.opacity(0.72))
                        .frame(width: 40 * scale, height: 40 * scale)
                        .background(
                            Circle()
                                .fill(on ? Color(red: 0.88, green: 0.96, blue: 0.91) : Color.clear)
                        )
                    if let b = badge {
                        Text("\(b)")
                            .font(.system(size: 9 * scale, weight: .heavy))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 4 * scale)
                            .padding(.vertical, 2 * scale)
                            .background(Capsule().fill(Color.red.opacity(0.92)))
                            .offset(x: 10 * scale, y: -7 * scale)
                    }
                }
                .frame(height: 40 * scale)
                Text(label)
                    .font(.system(size: 10 * scale, weight: on ? .bold : .semibold))
                    .foregroundStyle(on ? Color(red: 0.10, green: 0.48, blue: 0.38) : workbenchInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .buttonStyle(.plain)
    }

    private var metaBar: some View {
        HStack(spacing: 0) {
            Label {
                Text("创建时间 \(creationDateText)")
                    .gameFont(.micro, scale: scale)
            } icon: {
                Image(systemName: "calendar")
                    .gameFont(.caption, scale: scale)
            }
            .foregroundStyle(workbenchInk)
            .frame(maxWidth: .infinity)

            Label {
                Text("卡点类型 \(blockageTypeLabel)")
                    .gameFont(.micro, scale: scale)
            } icon: {
                Image(systemName: "diamond.fill")
                    .gameFont(.micro, scale: scale)
            }
            .foregroundStyle(workbenchInk)
            .frame(maxWidth: .infinity)

            HStack(spacing: 3 * scale) {
                Image(systemName: "flame.fill")
                    .gameFont(.caption, scale: scale)
                    .foregroundStyle(Color.orange.opacity(0.88))
                Text("影响程度")
                    .gameFont(.micro, scale: scale)
                    .foregroundStyle(workbenchInk)
                starRow(rating: 4.5)
                Text("4.5")
                    .gameFont(.microHeavy, scale: scale)
                    .foregroundStyle(workbenchInk)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.vertical, 8 * scale)
        .padding(.horizontal, 6 * scale)
        .background(
            RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                .fill(Color.white.opacity(0.96))
                .shadow(color: Color.black.opacity(0.05), radius: 4 * scale, y: 1 * scale)
        )
        .padding(.horizontal, -workbenchContentHorizontalInset)
    }

    private func starRow(rating: Double) -> some View {
        HStack(spacing: 1) {
            ForEach(0 ..< 5, id: \.self) { i in
                let v = rating - Double(i)
                Image(systemName: starSymbol(for: v))
                    .gameFont(.microBold, scale: scale)
                    .foregroundStyle(Color(red: 0.95, green: 0.72, blue: 0.15))
            }
        }
    }

    private func starSymbol(for remainder: Double) -> String {
        if remainder >= 1 { return "star.fill" }
        if remainder >= 0.5 { return "star.leadinghalf.filled" }
        return "star"
    }

    private var tabPlaceholder: some View {
        VStack(alignment: .leading, spacing: 12 * scale) {
            Text(tabTitle(for: selectedTab))
                .gameFont(.section, scale: scale)
                .foregroundStyle(Color.black.opacity(0.82))
            Text("在此分栏查看与执行相关内容；设计主稿在「调整SOP」。")
                .gameFont(.chip, scale: scale)
                .foregroundStyle(workbenchInk.opacity(0.88))
            if selectedTab == 0 {
                Button {
                    blockageWorkbenchHaptic()
                    onOpenChat()
                } label: {
                    Text("打开怪兽对话")
                        .gameFont(.rowTitle, scale: scale)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14 * scale)
                        .background(
                            RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                                .fill(Color(red: 0.12, green: 0.52, blue: 0.42))
                        )
                }
                .buttonStyle(BlockageWorkbenchPressStyle())
            }
        }
        .padding(16 * scale)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                .fill(Color(red: 0.98, green: 0.98, blue: 0.97))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                .stroke(Color.black.opacity(0.06), lineWidth: 1)
        )
    }

    private func tabTitle(for tab: Int) -> String {
        switch tab {
        case 0: return "对话"
        case 1: return "调整 SOP"
        case 2: return "关键行为"
        case 3: return "今日行动"
        case 4: return "认知卡片"
        default: return "调整与反馈"
        }
    }

    private var adjustSOPBody: some View {
        VStack(alignment: .leading, spacing: 18 * scale) {
            progressSection
            reframeSection
            actionSuggestSection
            relatedSOPSection
        }
    }

    private var progressSection: some View {
        VStack(alignment: .leading, spacing: 12 * scale) {
            HStack {
                Text("当前进度")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(Color.black.opacity(0.85))
                Spacer()
                Text("查看完整轨迹 >")
                    .gameFont(.hint, scale: scale)
                    .foregroundStyle(workbenchInk.opacity(0.75))
            }
            horizontalStepper
        }
    }

    private let stepTitles = ["记录卡点", "AI分析", "制定行动", "执行中", "已破卡"]

    private var horizontalStepper: some View {
        let active = progressStepIndex
        return VStack(spacing: 10 * scale) {
            HStack(alignment: .center, spacing: 0) {
                ForEach(0 ..< 5, id: \.self) { i in
                    stepCircle(index: i, active: active)
                    if i < 4 {
                        Capsule()
                            .fill(i < active ? Color(red: 0.16, green: 0.68, blue: 0.42) : Color(red: 0.90, green: 0.91, blue: 0.92))
                            .frame(height: 3 * scale)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            HStack {
                ForEach(0 ..< 5, id: \.self) { i in
                    Text(stepTitles[i])
                        .font(.system(size: 9.5 * scale, weight: i == active ? .bold : .medium))
                        .foregroundStyle(i <= active ? Color(red: 0.12, green: 0.52, blue: 0.35) : workbenchInk.opacity(0.72))
                        .frame(maxWidth: .infinity)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                }
            }
        }
        .padding(14 * scale)
        .background(
            RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.88, green: 0.94, blue: 0.99),
                            Color(red: 0.99, green: 0.99, blue: 0.98),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                .stroke(Color.black.opacity(0.05), lineWidth: 1)
        )
    }

    private func stepCircle(index: Int, active: Int) -> some View {
        let done = index < active
        let current = index == active
        return ZStack {
            Circle()
                .fill(
                    done || current
                        ? Color(red: 0.16, green: 0.68, blue: 0.42)
                        : Color(red: 0.90, green: 0.91, blue: 0.92)
                )
                .frame(width: 28 * scale, height: 28 * scale)
            if done {
                Image(systemName: "checkmark")
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(.white)
            } else {
                Text("\(index + 1)")
                    .gameFont(.captionHeavy, scale: scale)
                    .foregroundStyle(current ? Color.white : workbenchInk.opacity(0.65))
            }
        }
    }

    private var reframeSection: some View {
        VStack(alignment: .leading, spacing: 12 * scale) {
            HStack {
                Label {
                    Text("左右栏转念")
                        .gameFont(.section, scale: scale)
                } icon: {
                    Image(systemName: "tree.fill")
                        .foregroundStyle(Color(red: 0.14, green: 0.55, blue: 0.36))
                }
                .foregroundStyle(Color.black.opacity(0.85))
                Spacer()
                Button {
                    blockageWorkbenchHaptic()
                    onOneClickReframe?()
                } label: {
                    HStack(spacing: 4 * scale) {
                        Image(systemName: "arrow.clockwise")
                        Text("重新分析")
                    }
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(Color(red: 0.14, green: 0.52, blue: 0.40))
                }
            }

            ZStack {
                HStack(alignment: .top, spacing: 6 * scale) {
                    reframeLeftCard
                    Image(systemName: "arrow.right.circle.fill")
                        .gameFont(.statValue, scale: scale)
                        .foregroundStyle(Color(red: 0.16, green: 0.65, blue: 0.40))
                        .padding(.horizontal, -2)
                        .padding(.top, 48 * scale)
                    reframeRightCard
                }
            }

            HStack(alignment: .top, spacing: 8 * scale) {
                Image(systemName: "lightbulb.max.fill")
                    .gameFont(.subtitle, scale: scale)
                    .foregroundStyle(Color(red: 0.92, green: 0.68, blue: 0.12))
                VStack(alignment: .leading, spacing: 4 * scale) {
                    Text("认知")
                        .gameFont(.captionHeavy, scale: scale)
                        .foregroundStyle(workbenchInk)
                    Text(reframeCognitionInsightText)
                        .gameFont(.hint, scale: scale)
                        .foregroundStyle(workbenchInk.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(12 * scale)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                    .fill(Color(red: 1.0, green: 0.97, blue: 0.86))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                    .stroke(Color(red: 0.92, green: 0.78, blue: 0.38).opacity(0.45), lineWidth: 1)
            )

            Button {
                blockageWorkbenchHaptic()
                showExpandAnalysis.toggle()
            } label: {
                HStack {
                    Text("展开详细分析")
                        .gameFont(.body, scale: scale)
                    Image(systemName: showExpandAnalysis ? "chevron.up" : "chevron.down")
                        .gameFont(.chip, scale: scale)
                }
                .foregroundStyle(workbenchInk.opacity(0.82))
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.plain)

            if showExpandAnalysis {
                Text("可结合对话记录，把「担心」改写成「可验证的下一步」。此处为占位说明。")
                    .gameFont(.body, scale: scale)
                    .foregroundStyle(workbenchInk.opacity(0.88))
                    .padding(.top, 4 * scale)
            }
        }
        .padding(14 * scale)
        .background(
            RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.05), radius: 10 * scale, y: 3 * scale)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                .stroke(Color.black.opacity(0.05), lineWidth: 1)
        )
    }

    private var reframeLeftCard: some View {
        VStack(alignment: .leading, spacing: 8 * scale) {
            Label {
                Text("我的想法")
                    .gameFont(.captionHeavy, scale: scale)
                    .foregroundStyle(workbenchInk)
            } icon: {
                Image(systemName: "heart.circle.fill")
                    .foregroundStyle(Color.pink.opacity(0.85))
            }
            .foregroundStyle(workbenchInk)
            Text(reframeMyThoughtText)
                .gameFont(.hint, scale: scale)
                .foregroundStyle(workbenchInk.opacity(0.9))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            HStack {
                Spacer()
                Image(mascotImageName)
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 36 * scale, height: 36 * scale)
            }
        }
        .padding(12 * scale)
        .frame(maxWidth: .infinity, minHeight: 118 * scale, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 1.0, green: 0.93, blue: 0.95),
                            Color(red: 1.0, green: 0.97, blue: 0.98),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                .stroke(Color.pink.opacity(0.22), lineWidth: 1)
        )
    }

    private var reframeRightCard: some View {
        VStack(alignment: .leading, spacing: 8 * scale) {
            Label {
                Text("客观事实")
                    .gameFont(.captionHeavy, scale: scale)
                    .foregroundStyle(workbenchInk)
            } icon: {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(Color(red: 0.14, green: 0.58, blue: 0.38))
            }
            .foregroundStyle(workbenchInk)
            Text(reframeObjectiveFactText)
                .gameFont(.hint, scale: scale)
                .foregroundStyle(workbenchInk.opacity(0.9))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            HStack(spacing: 2 * scale) {
                Spacer()
                Image(systemName: "sun.max.fill")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(Color.orange.opacity(0.78))
                Image(mascotImageName)
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 36 * scale, height: 36 * scale)
            }
        }
        .padding(12 * scale)
        .frame(maxWidth: .infinity, minHeight: 118 * scale, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.88, green: 0.97, blue: 0.90),
                            Color(red: 0.94, green: 0.99, blue: 0.95),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                .stroke(Color.green.opacity(0.22), lineWidth: 1)
        )
    }

    private var actionSuggestSection: some View {
        VStack(alignment: .leading, spacing: 12 * scale) {
            HStack {
                Label {
                    Text("破卡动作建议")
                        .gameFont(.section, scale: scale)
                } icon: {
                    Image(systemName: "scope")
                        .foregroundStyle(Color(red: 0.14, green: 0.52, blue: 0.40))
                }
                .foregroundStyle(Color.black.opacity(0.85))
                Spacer()
                Button {
                    blockageWorkbenchHaptic()
                } label: {
                    HStack(spacing: 4 * scale) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                        Text("换一批")
                    }
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(Color(red: 0.14, green: 0.52, blue: 0.40))
                }
            }

            ZStack(alignment: .bottomTrailing) {
                LinearGradient(
                    colors: [
                        Color(red: 0.98, green: 0.96, blue: 0.90),
                        Color(red: 0.94, green: 0.97, blue: 0.93),
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .clipShape(RoundedRectangle(cornerRadius: 18 * scale, style: .continuous))

                VStack(alignment: .leading, spacing: 10 * scale) {
                    HStack(alignment: .top, spacing: 8 * scale) {
                        Text("写出3条你过去3个月的关键贡献")
                            .gameFont(.subtitle, scale: scale)
                            .foregroundStyle(Color.black.opacity(0.86))
                            .fixedSize(horizontal: false, vertical: true)
                        Text("小步快跑")
                            .gameFont(.captionBold, scale: scale)
                            .foregroundStyle(Color(red: 0.92, green: 0.48, blue: 0.12))
                            .padding(.horizontal, 10 * scale)
                            .padding(.vertical, 4 * scale)
                            .background(Capsule().fill(Color(red: 1.0, green: 0.94, blue: 0.86)))
                    }
                    Text("不是谈判，只是梳理价值，建立底气。")
                        .gameFont(.body, scale: scale)
                        .foregroundStyle(workbenchInk.opacity(0.88))
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 12 * scale) {
                        actionMetaLabel(icon: "clock.fill", text: "预计时间 15分钟")
                        actionMetaLabel(icon: "chart.bar.fill", text: "难度 低")
                        actionMetaLabel(icon: "trophy.fill", text: "78% 完成率")
                    }
                    .padding(.top, 2 * scale)
                }
                .padding(16 * scale)
                .padding(.trailing, 68 * scale)

                Image(systemName: "list.clipboard.fill")
                    .font(.system(size: 42 * scale, weight: .medium))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color(red: 0.55, green: 0.78, blue: 0.52), Color(red: 0.28, green: 0.55, blue: 0.42)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(alignment: .topTrailing) {
                        Image(systemName: "pencil.line")
                            .gameFont(.subtitle, scale: scale)
                            .foregroundStyle(Color(red: 0.22, green: 0.62, blue: 0.45))
                            .offset(x: 4 * scale, y: 8 * scale)
                    }
                    .padding(.trailing, 14 * scale)
                    .padding(.bottom, 10 * scale)
            }
            .overlay(
                RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                    .stroke(Color(red: 0.90, green: 0.84, blue: 0.72), lineWidth: 1)
            )

            HStack(spacing: 10 * scale) {
                Button {
                    blockageWorkbenchHaptic()
                } label: {
                    Text("我又卡住了")
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(Color(red: 0.12, green: 0.52, blue: 0.40))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14 * scale)
                        .background(
                            RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                                .fill(Color.white)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                                .stroke(Color(red: 0.12, green: 0.52, blue: 0.40), lineWidth: 1.5)
                        )
                }
                .buttonStyle(BlockageWorkbenchPressStyle())

                Button {
                    blockageWorkbenchHaptic()
                    onGenerateActionCard?()
                } label: {
                    Text("生成行动卡")
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14 * scale)
                        .background(
                            RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                                .fill(Color(red: 0.10, green: 0.58, blue: 0.44))
                        )
                }
                .buttonStyle(BlockageWorkbenchPressStyle())
            }
        }
        .padding(14 * scale)
        .background(
            RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.05), radius: 10 * scale, y: 3 * scale)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                .stroke(Color.black.opacity(0.05), lineWidth: 1)
        )
    }

    private func actionMetaLabel(icon: String, text: String) -> some View {
        HStack(spacing: 4 * scale) {
            Image(systemName: icon)
                .gameFont(.caption, scale: scale)
                .foregroundStyle(workbenchInk.opacity(0.75))
            Text(text)
                .gameFont(.caption, scale: scale)
                .foregroundStyle(workbenchInk.opacity(0.88))
        }
    }

    private var relatedSOPSection: some View {
        VStack(alignment: .leading, spacing: 10 * scale) {
            HStack {
                Label {
                    Text("相关SOP方案")
                        .gameFont(.section, scale: scale)
                } icon: {
                    Image(systemName: "list.bullet.rectangle")
                        .foregroundStyle(Color(red: 0.14, green: 0.52, blue: 0.40))
                }
                .foregroundStyle(Color.black.opacity(0.85))
                Spacer()
                Text("全部方案 >")
                    .gameFont(.hint, scale: scale)
                    .foregroundStyle(workbenchInk.opacity(0.75))
            }

            HStack(spacing: 10 * scale) {
                RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.82, green: 0.88, blue: 0.94), Color(red: 0.72, green: 0.78, blue: 0.86)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 64 * scale, height: 64 * scale)
                    .overlay(Image(systemName: "doc.text.fill").gameFont(.statValue, scale: scale).foregroundStyle(.white.opacity(0.95)))

                VStack(alignment: .leading, spacing: 4 * scale) {
                    Text(relatedSOPTitle)
                        .gameFont(.rowTitle, scale: scale)
                        .foregroundStyle(Color.black.opacity(0.86))
                        .lineLimit(2)
                    Text(relatedSOPSubtitle)
                        .gameFont(.hint, scale: scale)
                        .foregroundStyle(workbenchInk.opacity(0.88))
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(spacing: 4 * scale) {
                    Image(systemName: "checkmark.circle.fill")
                        .gameFont(.section, scale: scale)
                        .foregroundStyle(Color(red: 0.14, green: 0.62, blue: 0.40))
                    Text("使用中")
                        .gameFont(.captionBold, scale: scale)
                        .foregroundStyle(Color(red: 0.12, green: 0.52, blue: 0.36))
                }

                RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.72, green: 0.76, blue: 0.82), Color(red: 0.55, green: 0.60, blue: 0.68)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 52 * scale, height: 52 * scale)
                    .overlay(Image(systemName: "building.2.fill").gameFont(.statValue, scale: scale).foregroundStyle(.white.opacity(0.92)))
            }
            .padding(14 * scale)
            .background(
                RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                    .fill(Color.white)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                    .stroke(Color.black.opacity(0.06), lineWidth: 1)
            )
        }
    }
}
