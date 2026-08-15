//
//  InsightBeautyPlanSOPView.swift
//  mylifeos
//
//  认知 tab · 查看 SOP — 设计稿 473pt 基准一比一（海滩底图 + 模块化卡片）
//

import SwiftUI
import UIKit

private typealias IOT = InsightPanelChrome.OverlayTypography

// MARK: - Tokens

private enum BPS {
    static let refW: CGFloat = 473
    static func s(_ width: CGFloat) -> CGFloat { max(width / refW, 0.82) }
    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }
    static func font(_ size: CGFloat, scale: CGFloat, weight: Font.Weight = .regular) -> Font {
        InsightPanelChrome.OverlayTypography.font(size, scale: scale, weight: weight)
    }

    static let pageBg = "0c9f"
    static let woodPlank = "9e21"
    static let mascotArt = "111"
    static let ink = Color(red: 0.12, green: 0.16, blue: 0.24)
    static let inkSoft = Color(red: 0.38, green: 0.44, blue: 0.52)
    static let wood = Color(red: 0.62, green: 0.42, blue: 0.22)
    static let woodDeep = Color(red: 0.48, green: 0.30, blue: 0.14)
    static let sky = Color(red: 0.36, green: 0.72, blue: 0.96)
    static let primary = Color(red: 0.20, green: 0.52, blue: 0.94)
    static let accent = Color(red: 0.98, green: 0.62, blue: 0.18)
    static let progress = Color(red: 0.42, green: 0.78, blue: 0.34)

    static func haptic() {
        let g = UIImpactFeedbackGenerator(style: .heavy)
        g.prepare()
        g.impactOccurred(intensity: 1.0)
    }
}

private struct BPSPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.76), value: configuration.isPressed)
    }
}

// MARK: - Content model

private struct BeautyPlanModuleRow: Identifiable {
    let id = UUID()
    let icon: String
    let tint: Color
    let title: String
    let subtitle: String
    let progress: Double
}

private struct BeautyPlanStageNode: Identifiable {
    let id = UUID()
    let label: String
    let locked: Bool
    let active: Bool
}

private struct BeautyPlanVersionRow: Identifiable {
    let id: String
    let version: String
    let date: String
    let note: String
    let isCurrent: Bool
}

private struct BeautyPlanSOPContent {
    let navTitle: String
    let versionLabel: String
    let mascotLine: String
    let caseGoal: String
    let needLine: String
    let statusSummary: String
    let modules: [BeautyPlanModuleRow]
    let stageTitle: String
    let stageSubtitle: String
    let daysToNext: Int
    let stages: [BeautyPlanStageNode]
    let versions: [BeautyPlanVersionRow]

    static func build(cognition: ApplicationCognitionIntentBoundary, monsterId: String) -> BeautyPlanSOPContent {
        let monster = cognition.tamingMonsters.first(where: { $0.id == monsterId })
        let bp = monster?.strategicBlueprint
        let name = monster?.name.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let isBeauty = name.contains("变美") || name.contains("形象") || name.contains("外貌")
            || (bp?.category.contains("变美") == true)

        let navTitle = isBeauty ? "我的变美计划 SOP" : "\(name.isEmpty ? "专属方案" : name) SOP"
        let version = bp?.projectVersion ?? monster?.versionHistory.currentVersion ?? "v1.0"

        let caseGoal = (bp?.mainGoal ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? (isBeauty ? "改善容貌焦虑，建立变美系统" : "拆解卡点，建立可执行系统")
            : bp!.mainGoal

        let needLine: String = {
            if let insight = bp?.cognitionCard?.insight.trimmingCharacters(in: .whitespacesAndNewlines), !insight.isEmpty {
                return insight.replacingOccurrences(of: "。", with: " · ")
            }
            return isBeauty ? "想变美 · 想自信 · 想被认可" : "想推进 · 想稳定 · 想被看见"
        }()

        let statusSummary: String = {
            let line = monster?.statusLine.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !line.isEmpty { return line }
            return isBeauty ? "熬夜 · 混油皮 · BMI 22.5 · 预算1000元/月 · 可用时间每天1-1.5小时" : "待补充现状 · 可在聊天页完善调研"
        }()

        let modules: [BeautyPlanModuleRow] = {
            if let mods = bp?.solveModules, mods.count >= 6 {
                return mods.map { mod in
                    let title = mod.moduleName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "作战模块" : mod.moduleName
                    let subtitle = mod.target.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ? "建立可验证的小步推进"
                        : mod.target
                    let done = mod.steps.filter {
                        cognition.isModuleStepCompleted(monsterId: monsterId, moduleName: title, stepText: $0.text)
                    }.count
                    let total = max(1, mod.steps.count)
                    let ratio = Double(done) / Double(total)
                    return BeautyPlanModuleRow(
                        icon: iconForModule(title),
                        tint: tintForModule(title),
                        title: title,
                        subtitle: subtitle,
                        progress: ratio
                    )
                }
            }
            if let mods = bp?.solveModules, !mods.isEmpty {
                var rows = mods.map { mod in
                    let title = mod.moduleName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "作战模块" : mod.moduleName
                    let subtitle = mod.target.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ? "建立可验证的小步推进"
                        : mod.target
                    let done = mod.steps.filter {
                        cognition.isModuleStepCompleted(monsterId: monsterId, moduleName: title, stepText: $0.text)
                    }.count
                    let total = max(1, mod.steps.count)
                    let ratio = Double(done) / Double(total)
                    return BeautyPlanModuleRow(
                        icon: iconForModule(title),
                        tint: tintForModule(title),
                        title: title,
                        subtitle: subtitle,
                        progress: ratio
                    )
                }
                let defaults = defaultModules(isBeauty: true)
                while rows.count < 6, rows.count < defaults.count {
                    rows.append(defaults[rows.count])
                }
                return rows
            }
            return defaultModules(isBeauty: true)
        }()

        let stageTitle = monster?.currentStageLabel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
            ? monster!.currentStageLabel
            : "第1周 · 打基础期"
        let stageSubtitle = bp?.milestonesTimeline.first?.event.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
            ? bp!.milestonesTimeline.first!.event
            : "根立基础习惯，调整作息饮食，基础护肤开始"

        let stages: [BeautyPlanStageNode] = {
            let labels = ["第1周", "第2-4周", "第2月", "第3月+"]
            let activeIdx = min(3, max(0, Int((monster?.progress ?? 0.12) * 4)))
            return labels.enumerated().map { idx, label in
                BeautyPlanStageNode(label: label, locked: idx > activeIdx, active: idx == activeIdx)
            }
        }()

        let versions: [BeautyPlanVersionRow] = {
            let revs = monster?.versionHistory.revisions.sorted { $0.createdAt > $1.createdAt } ?? []
            if !revs.isEmpty {
                return revs.enumerated().map { idx, rev in
                    BeautyPlanVersionRow(
                        id: rev.id,
                        version: rev.version,
                        date: shortDate(rev.createdAt),
                        note: rev.reason.isEmpty ? rev.trigger : rev.reason,
                        isCurrent: idx == 0
                    )
                }
            }
            return [
                .init(id: "v1", version: version, date: shortDate(Date().timeIntervalSince1970), note: "根据初始问卷生成的专属方案", isCurrent: true),
                .init(id: "v0.2", version: "v0.2", date: "2024.05.10", note: "增加身材管理模块", isCurrent: false),
                .init(id: "v0.1", version: "v0.1", date: "2024.04.28", note: "初始版本", isCurrent: false),
            ]
        }()

        return BeautyPlanSOPContent(
            navTitle: navTitle,
            versionLabel: version,
            mascotLine: isBeauty ? "这是专属你的变美方案~" : "这是专属你的作战方案~",
            caseGoal: caseGoal,
            needLine: needLine,
            statusSummary: statusSummary,
            modules: modules,
            stageTitle: stageTitle,
            stageSubtitle: stageSubtitle,
            daysToNext: 5,
            stages: stages,
            versions: versions
        )
    }

    private static func defaultModules(isBeauty: Bool) -> [BeautyPlanModuleRow] {
        if isBeauty {
            return [
                .init(icon: "🏋️", tint: Color(red: 0.98, green: 0.55, blue: 0.62), title: "身材管理", subtitle: "建立可持续的运动习惯", progress: 0.15),
                .init(icon: "🥗", tint: Color(red: 0.42, green: 0.78, blue: 0.38), title: "饮食管理", subtitle: "控制热量与营养均衡", progress: 0.20),
                .init(icon: "🧴", tint: Color(red: 0.92, green: 0.62, blue: 0.78), title: "护肤与化妆", subtitle: "建立基础护肤流程", progress: 0.25),
                .init(icon: "👗", tint: Color(red: 0.62, green: 0.48, blue: 0.92), title: "穿搭学习", subtitle: "找到适合的风格", progress: 0.10),
                .init(icon: "📷", tint: Color(red: 0.36, green: 0.62, blue: 0.92), title: "拍照与姿态", subtitle: "练习镜头前的自信", progress: 0.0),
                .init(icon: "💬", tint: Color(red: 0.98, green: 0.72, blue: 0.32), title: "自信表达", subtitle: "从内而外的气场训练", progress: 0.05),
            ]
        }
        return [
            .init(icon: "🎯", tint: BPS.primary, title: "诊断对齐", subtitle: "厘清真实卡点与边界", progress: 0.12),
            .init(icon: "⚙️", tint: Color(red: 0.42, green: 0.72, blue: 0.38), title: "最小行动", subtitle: "今天就能完成的一小步", progress: 0.08),
            .init(icon: "📈", tint: Color(red: 0.92, green: 0.58, blue: 0.22), title: "复盘迭代", subtitle: "用证据校准打法", progress: 0.05),
        ]
    }

    private static func iconForModule(_ name: String) -> String {
        if name.contains("身材") || name.contains("运动") { return "🏋️" }
        if name.contains("饮食") || name.contains("营养") { return "🥗" }
        if name.contains("护肤") || name.contains("化妆") { return "🧴" }
        if name.contains("穿搭") || name.contains("衣橱") { return "👗" }
        if name.contains("拍照") || name.contains("姿态") { return "📷" }
        if name.contains("自信") || name.contains("表达") { return "💬" }
        if name.contains("环境") || name.contains("筑基") { return "🛠️" }
        if name.contains("语法") || name.contains("基础") { return "📘" }
        if name.contains("项目") || name.contains("实战") { return "🚀" }
        return "📦"
    }

    private static func tintForModule(_ name: String) -> Color {
        if name.contains("身材") { return Color(red: 0.98, green: 0.55, blue: 0.62) }
        if name.contains("饮食") { return Color(red: 0.42, green: 0.78, blue: 0.38) }
        if name.contains("护肤") { return Color(red: 0.92, green: 0.62, blue: 0.78) }
        return BPS.primary
    }

    private static func shortDate(_ ts: TimeInterval) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy.MM.dd"
        return f.string(from: Date(timeIntervalSince1970: ts))
    }
}

// MARK: - Main view

struct InsightBeautyPlanSOPView: View {
    let scale: CGFloat
    @Environment(\.applicationIntent) private var applicationIntent
    @ObservedObject var cognition: ApplicationCognitionIntentBoundary
    let monsterId: String
    let onBack: () -> Void
    let onFeedbackAdjust: () -> Void
    let onStartToday: () -> Void

    @State private var showHelp = false

    private var content: BeautyPlanSOPContent {
        BeautyPlanSOPContent.build(cognition: cognition, monsterId: monsterId)
    }

    var body: some View {
        let s = scale
        let bottomPad = GamePageLayout.insightMainListBottomInset() + BPS.pt(96, scale: s)

        ZStack(alignment: .bottom) {
            InsightPanelChrome.FullPageBackground(assetName: BPS.pageBg)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                navigationChrome(scale: s)
                    .padding(.horizontal, BPS.pt(14, scale: s))
                    .padding(.top, AppSafeAreaInset.keyWindowTop() + BPS.pt(6, scale: s))
                    .zIndex(10)

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: BPS.pt(10, scale: s)) {
                        decorativeHeaderSection(scale: s)
                        summaryCard(scale: s)
                        modulesSection(scale: s)
                        stageSection(scale: s)
                        versionSection(scale: s)
                        Color.clear.frame(height: bottomPad)
                    }
                    .padding(.horizontal, BPS.pt(14, scale: s))
                    .padding(.top, BPS.pt(6, scale: s))
                }
                .scrollContentBackground(.hidden)
            }

            bottomActionBar(scale: s)
        }
        .alert("SOP 说明", isPresented: $showHelp) {
            Button("知道了", role: .cancel) {}
        } message: {
            Text("本页展示你的专属并行模块方案。每个模块独立推进，完成可上传物理凭证；版本号随反馈自动升级。")
        }
        .onAppear {
            NotificationCenter.default.post(name: .insightOverlayModeChanged, object: true)
        }
        .onDisappear {
            NotificationCenter.default.post(name: .insightOverlayModeChanged, object: false)
        }
    }

    // MARK: Header

    /// 固定顶栏：返回 / 说明，不随 ScrollView 滚动，避免被装饰头图遮挡。
    private func navigationChrome(scale s: CGFloat) -> some View {
        HStack(alignment: .center) {
            Button {
                BPS.haptic()
                onBack()
            } label: {
                Image(systemName: "chevron.left")
                    .font(BPS.font(IOT.navIcon, scale: s, weight: .bold))
                    .foregroundStyle(BPS.ink)
                    .frame(width: BPS.pt(40, scale: s), height: BPS.pt(40, scale: s))
                    .background(Circle().fill(Color.white.opacity(0.94)))
                    .overlay(Circle().stroke(Color.black.opacity(0.08), lineWidth: 1))
                    .shadow(color: .black.opacity(0.08), radius: BPS.pt(4, scale: s), y: BPS.pt(2, scale: s))
            }
            .buttonStyle(BPSPressStyle())
            .accessibilityLabel("返回")

            Spacer(minLength: 0)

            Button {
                BPS.haptic()
                showHelp = true
            } label: {
                HStack(spacing: BPS.pt(4, scale: s)) {
                    Image(systemName: "questionmark.circle.fill")
                        .font(BPS.font(IOT.navHelpIcon, scale: s))
                    Text("SOP说明")
                        .font(BPS.font(IOT.navHelpLabel, scale: s, weight: .semibold))
                }
                .foregroundStyle(BPS.primary)
                .padding(.horizontal, BPS.pt(10, scale: s))
                .padding(.vertical, BPS.pt(6, scale: s))
                .background(Capsule().fill(Color.white.opacity(0.92)))
            }
            .buttonStyle(BPSPressStyle())
        }
    }

    private func decorativeHeaderSection(scale s: CGFloat) -> some View {
        VStack(spacing: BPS.pt(4, scale: s)) {
            InsightPanelChrome.WoodPlankTitleSign(
                title: content.navTitle,
                scale: s,
                plankWidth: 360,
                plankHeight: 98,
                subtitle: content.versionLabel
            )

            HStack(alignment: .bottom, spacing: BPS.pt(8, scale: s)) {
                headerSpeechBubble(scale: s, line: content.mascotLine)
                Spacer(minLength: 0)
                headerMascot(scale: s)
            }
            .padding(.top, BPS.pt(2, scale: s))
        }
        .padding(.bottom, BPS.pt(6, scale: s))
    }

    private func headerSpeechBubble(scale s: CGFloat, line: String) -> some View {
        Text(line)
            .font(BPS.font(IOT.caption, scale: s, weight: .semibold))
            .foregroundStyle(BPS.ink)
            .padding(.horizontal, BPS.pt(10, scale: s))
            .padding(.vertical, BPS.pt(7, scale: s))
            .background(
                RoundedRectangle(cornerRadius: BPS.pt(12, scale: s), style: .continuous)
                    .fill(Color.white.opacity(0.94))
                    .overlay(
                        RoundedRectangle(cornerRadius: BPS.pt(12, scale: s), style: .continuous)
                            .stroke(BPS.sky.opacity(0.45), lineWidth: 1)
                    )
            )
    }

    @ViewBuilder
    private func headerMascot(scale s: CGFloat) -> some View {
        if UIImage(named: BPS.mascotArt) != nil {
            Image(BPS.mascotArt)
                .resizable()
                .renderingMode(.original)
                .interpolation(.high)
                .scaledToFit()
                .frame(width: BPS.pt(74, scale: s), height: BPS.pt(74, scale: s))
        } else if UIImage(named: "bc69") != nil {
            Image("bc69")
                .resizable()
                .scaledToFit()
                .frame(width: BPS.pt(68, scale: s), height: BPS.pt(68, scale: s))
        }
    }

    // MARK: Summary

    private func summaryCard(scale s: CGFloat) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 0) {
                summaryColumn(scale: s, icon: "🎯", title: "案件目标", body: content.caseGoal)
                divider(scale: s)
                summaryColumn(scale: s, icon: "❤️", title: "需求识别", body: content.needLine)
                divider(scale: s)
                summaryColumn(scale: s, icon: "📋", title: "现状摘要", body: content.statusSummary)
            }
            .padding(.vertical, BPS.pt(12, scale: s))

            Button {
                BPS.haptic()
            } label: {
                Text("查看完整现状详情  >")
                    .font(BPS.font(IOT.caption, scale: s, weight: .semibold))
                    .foregroundStyle(BPS.primary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, BPS.pt(8, scale: s))
            }
            .buttonStyle(BPSPressStyle())
        }
        .background(whiteCard(scale: s, radius: BPS.pt(16, scale: s)))
    }

    private func summaryColumn(scale s: CGFloat, icon: String, title: String, body: String) -> some View {
        VStack(spacing: BPS.pt(6, scale: s)) {
            Text(icon)
                .font(BPS.font(IOT.emojiMedium, scale: s))
            Text(title)
                .font(BPS.font(IOT.bodySecondary, scale: s, weight: .heavy))
                .foregroundStyle(BPS.ink)
            Text(body)
                .font(BPS.font(IOT.caption, scale: s, weight: .medium))
                .foregroundStyle(BPS.inkSoft)
                .multilineTextAlignment(.center)
                .lineLimit(4)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, BPS.pt(4, scale: s))
    }

    private func divider(scale s: CGFloat) -> some View {
        Rectangle()
            .fill(Color.black.opacity(0.08))
            .frame(width: 1)
            .padding(.vertical, BPS.pt(4, scale: s))
    }

    // MARK: Modules

    private func modulesSection(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: BPS.pt(8, scale: s)) {
            sectionWoodHeader(scale: s, title: "解决模块", trailing: "查看全部模块  >")
            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: BPS.pt(8, scale: s)),
                    GridItem(.flexible(), spacing: BPS.pt(8, scale: s)),
                ],
                spacing: BPS.pt(8, scale: s)
            ) {
                ForEach(content.modules) { mod in
                    moduleCard(scale: s, mod: mod)
                }
            }
        }
    }

    private func moduleCard(scale s: CGFloat, mod: BeautyPlanModuleRow) -> some View {
        VStack(alignment: .leading, spacing: BPS.pt(6, scale: s)) {
            HStack(spacing: BPS.pt(6, scale: s)) {
                Text(mod.icon)
                    .font(BPS.font(IOT.statValue, scale: s))
                    .frame(width: BPS.pt(30, scale: s), height: BPS.pt(30, scale: s))
                    .background(Circle().fill(mod.tint.opacity(0.18)))
                Text(mod.title)
                    .font(BPS.font(IOT.bodySecondary, scale: s, weight: .heavy))
                    .foregroundStyle(BPS.ink)
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            Text(mod.subtitle)
                .font(BPS.font(IOT.caption, scale: s))
                .foregroundStyle(BPS.inkSoft)
                .lineLimit(2)
                .frame(minHeight: BPS.pt(28, scale: s), alignment: .topLeading)
            HStack(spacing: BPS.pt(6, scale: s)) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.black.opacity(0.08))
                        Capsule()
                            .fill(BPS.progress)
                            .frame(width: max(BPS.pt(6, scale: s), geo.size.width * mod.progress))
                    }
                }
                .frame(height: BPS.pt(6, scale: s))
                Text("\(Int(mod.progress * 100))%")
                    .font(BPS.font(IOT.caption, scale: s, weight: .bold))
                    .foregroundStyle(BPS.progress)
            }
        }
        .padding(BPS.pt(10, scale: s))
        .background(whiteCard(scale: s, radius: BPS.pt(14, scale: s)))
    }

    // MARK: Stage

    private func stageSection(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: BPS.pt(8, scale: s)) {
            HStack {
                sectionWoodHeader(scale: s, title: "当前阶段", trailing: nil)
                Spacer(minLength: 0)
                Text("距离下一阶段 \(content.daysToNext)天")
                    .font(BPS.font(IOT.caption, scale: s, weight: .bold))
                    .foregroundStyle(Color(red: 0.78, green: 0.48, blue: 0.08))
                    .padding(.horizontal, BPS.pt(8, scale: s))
                    .padding(.vertical, BPS.pt(4, scale: s))
                    .background(Capsule().fill(Color(red: 1.0, green: 0.96, blue: 0.82)))
            }

            VStack(alignment: .leading, spacing: BPS.pt(8, scale: s)) {
                Text(content.stageTitle)
                    .font(BPS.font(IOT.body, scale: s, weight: .heavy))
                    .foregroundStyle(BPS.ink)
                Text(content.stageSubtitle)
                    .font(BPS.font(IOT.bodySecondary, scale: s))
                    .foregroundStyle(BPS.inkSoft)

                HStack(spacing: 0) {
                    ForEach(Array(content.stages.enumerated()), id: \.element.id) { idx, node in
                        VStack(spacing: BPS.pt(4, scale: s)) {
                            ZStack {
                                Text("🏝️")
                                    .font(BPS.font(node.active ? IOT.emojiMedium : IOT.statValue, scale: s))
                                    .opacity(node.locked ? 0.35 : 1)
                                if node.locked {
                                    Image(systemName: "lock.fill")
                                        .font(BPS.font(IOT.micro, scale: s))
                                        .foregroundStyle(BPS.inkSoft)
                                        .offset(y: BPS.pt(8, scale: s))
                                }
                            }
                            Text(node.label)
                                .font(BPS.font(IOT.caption, scale: s, weight: node.active ? .bold : .medium))
                                .foregroundStyle(node.active ? BPS.primary : BPS.inkSoft)
                        }
                        .frame(maxWidth: .infinity)
                        if idx < content.stages.count - 1 {
                            Rectangle()
                                .fill(node.active ? BPS.sky.opacity(0.5) : Color.black.opacity(0.12))
                                .frame(height: 2)
                                .frame(maxWidth: BPS.pt(28, scale: s))
                                .padding(.bottom, BPS.pt(18, scale: s))
                        }
                    }
                }
                .padding(.top, BPS.pt(4, scale: s))
            }
            .padding(BPS.pt(12, scale: s))
            .background(whiteCard(scale: s, radius: BPS.pt(16, scale: s)))
        }
    }

    // MARK: Versions

    private func versionSection(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: BPS.pt(8, scale: s)) {
            sectionWoodHeader(scale: s, title: "SOP 版本记录", trailing: nil)
            VStack(spacing: BPS.pt(8, scale: s)) {
                ForEach(content.versions) { row in
                    HStack(alignment: .top, spacing: BPS.pt(10, scale: s)) {
                        VStack(alignment: .leading, spacing: BPS.pt(4, scale: s)) {
                            HStack(spacing: BPS.pt(6, scale: s)) {
                                Text(row.version)
                                    .font(BPS.font(IOT.bodySecondary, scale: s, weight: .heavy))
                                    .foregroundStyle(BPS.ink)
                                if row.isCurrent {
                                    Text("当前")
                                        .font(BPS.font(IOT.micro, scale: s, weight: .bold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, BPS.pt(6, scale: s))
                                        .padding(.vertical, BPS.pt(2, scale: s))
                                        .background(Capsule().fill(BPS.primary))
                                    Text("使用中")
                                        .font(BPS.font(IOT.micro, scale: s, weight: .bold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, BPS.pt(6, scale: s))
                                        .padding(.vertical, BPS.pt(2, scale: s))
                                        .background(Capsule().fill(BPS.progress))
                                }
                            }
                            Text(row.date)
                                .font(BPS.font(IOT.caption, scale: s))
                                .foregroundStyle(BPS.inkSoft)
                            Text(row.note)
                                .font(BPS.font(IOT.bodySecondary, scale: s))
                                .foregroundStyle(BPS.ink)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                        if !row.isCurrent {
                            Image(systemName: "chevron.right")
                                .font(BPS.font(IOT.caption, scale: s, weight: .semibold))
                                .foregroundStyle(BPS.inkSoft)
                        }
                    }
                    .padding(BPS.pt(10, scale: s))
                    .background(whiteCard(scale: s, radius: BPS.pt(12, scale: s)))
                }
            }
        }
    }

    // MARK: Bottom bar

    private func bottomActionBar(scale s: CGFloat) -> some View {
        let plankH = BPS.pt(84, scale: s)
        return HStack(alignment: .center, spacing: BPS.pt(12, scale: s)) {
            Button {
                BPS.haptic()
                onFeedbackAdjust()
            } label: {
                ZStack {
                    woodPlankImage(scale: s, width: nil, height: plankH)
                    HStack(spacing: BPS.pt(8, scale: s)) {
                        Image(systemName: "doc.text.fill")
                            .font(BPS.font(IOT.navHelpIcon, scale: s))
                        VStack(alignment: .leading, spacing: BPS.pt(2, scale: s)) {
                            Text("反馈与调整")
                                .font(BPS.font(IOT.sectionTitle, scale: s, weight: .heavy))
                            Text("根据执行情况优化方案")
                                .font(BPS.font(IOT.caption, scale: s))
                                .opacity(0.92)
                        }
                    }
                    .foregroundStyle(Color(red: 0.98, green: 0.94, blue: 0.86))
                    .shadow(color: .black.opacity(0.28), radius: BPS.pt(2, scale: s), y: BPS.pt(1, scale: s))
                    .padding(.horizontal, BPS.pt(12, scale: s))
                }
                .frame(height: plankH)
                .shadow(color: .black.opacity(0.14), radius: BPS.pt(6, scale: s), y: BPS.pt(3, scale: s))
            }
            .buttonStyle(BPSPressStyle())
            .frame(maxWidth: .infinity)

            Button {
                BPS.haptic()
                onStartToday()
            } label: {
                ZStack(alignment: .bottomTrailing) {
                    ZStack {
                        woodPlankImage(scale: s, width: nil, height: plankH)
                        HStack(spacing: BPS.pt(8, scale: s)) {
                            ZStack {
                                Circle()
                                    .fill(Color.white.opacity(0.95))
                                    .frame(width: BPS.pt(32, scale: s), height: BPS.pt(32, scale: s))
                                Image(systemName: "play.fill")
                                    .font(BPS.font(IOT.inlineIcon, scale: s, weight: .bold))
                                    .foregroundStyle(BPS.accent)
                                    .offset(x: BPS.pt(1, scale: s))
                            }
                            VStack(alignment: .leading, spacing: BPS.pt(2, scale: s)) {
                                Text("开始今日执行")
                                    .font(BPS.font(IOT.body, scale: s, weight: .heavy))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.9)
                                Text("去完成今日任务")
                                    .font(BPS.font(IOT.caption, scale: s))
                                    .opacity(0.92)
                            }
                            Spacer(minLength: BPS.pt(8, scale: s))
                        }
                        .foregroundStyle(Color(red: 0.98, green: 0.94, blue: 0.86))
                        .shadow(color: .black.opacity(0.28), radius: BPS.pt(2, scale: s), y: BPS.pt(1, scale: s))
                        .padding(.horizontal, BPS.pt(14, scale: s))
                    }
                    .frame(height: plankH)
                    .shadow(color: BPS.accent.opacity(0.28), radius: BPS.pt(8, scale: s), y: BPS.pt(4, scale: s))

                    if UIImage(named: BPS.mascotArt) != nil {
                        Image(BPS.mascotArt)
                            .resizable()
                            .renderingMode(.original)
                            .scaledToFit()
                            .frame(width: BPS.pt(46, scale: s), height: BPS.pt(46, scale: s))
                            .offset(x: BPS.pt(2, scale: s), y: BPS.pt(12, scale: s))
                    }
                }
            }
            .buttonStyle(BPSPressStyle())
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.horizontal, BPS.pt(14, scale: s))
        .padding(.top, BPS.pt(10, scale: s))
        .padding(.bottom, max(BPS.pt(10, scale: s), AppSafeAreaInset.keyWindowBottom() + BPS.pt(6, scale: s)))
        .background(
            LinearGradient(
                colors: [Color.white.opacity(0.0), Color.white.opacity(0.72), Color(red: 0.98, green: 0.94, blue: 0.86).opacity(0.92)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .bottom)
        )
    }

    // MARK: Chrome helpers

    @ViewBuilder
    private func woodPlankImage(scale s: CGFloat, width: CGFloat?, height: CGFloat) -> some View {
        InsightPanelChrome.woodPlankBackground(scale: s, width: width, height: height)
    }

    private func sectionWoodHeader(scale s: CGFloat, title: String, trailing: String?) -> some View {
        HStack(alignment: .center, spacing: BPS.pt(8, scale: s)) {
            ZStack {
                woodPlankImage(
                    scale: s,
                    width: BPS.pt(CGFloat(max(112, title.count * 15)), scale: s),
                    height: BPS.pt(36, scale: s)
                )
                Text(title)
                    .font(BPS.font(IOT.bodySecondary, scale: s, weight: .heavy))
                    .foregroundStyle(Color(red: 0.98, green: 0.94, blue: 0.86))
                    .shadow(color: .black.opacity(0.22), radius: BPS.pt(1, scale: s), y: BPS.pt(1, scale: s))
                    .padding(.horizontal, BPS.pt(14, scale: s))
            }
            Spacer(minLength: 0)
            if let trailing {
                Button {
                    BPS.haptic()
                } label: {
                    Text(trailing)
                        .font(BPS.font(IOT.caption, scale: s, weight: .semibold))
                        .foregroundStyle(BPS.primary)
                }
                .buttonStyle(BPSPressStyle())
            }
        }
    }

    private func whiteCard(scale s: CGFloat, radius: CGFloat) -> some View {
        InsightPanelChrome.mainCardBackground(cornerRadius: radius, scale: s)
    }
}
