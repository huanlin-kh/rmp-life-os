//
//  InsightTodayExecutionPage.swift
//  mylifeos
//
//  开始今日执行 — 设计稿 473pt 基准一比一（海滩底图 + 今日任务清单）
//

import SwiftUI
import UIKit

private typealias IOT = InsightPanelChrome.OverlayTypography

// MARK: - Tokens

private enum ITE {
    static let refW: CGFloat = 473
    static func s(_ width: CGFloat) -> CGFloat { max(width / refW, 0.82) }
    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }
    static let iconBoost: CGFloat = 1.06
    static func font(_ size: CGFloat, scale: CGFloat, weight: Font.Weight = .regular) -> Font {
        InsightPanelChrome.OverlayTypography.font(size, scale: scale, weight: weight)
    }
    static func iconPt(_ design: CGFloat, scale: CGFloat) -> CGFloat {
        design * scale * iconBoost
    }

    static let pageBg = "0c9f"
    static let treasureArt = "4027"
    static let focusIslandArt = "tmp2"

    static let ink = Color(red: 0.12, green: 0.16, blue: 0.24)
    static let inkSoft = Color(red: 0.38, green: 0.44, blue: 0.52)
    static let muted = Color(red: 0.55, green: 0.58, blue: 0.64)
    static let primary = Color(red: 0.20, green: 0.52, blue: 0.94)
    static let primaryDeep = Color(red: 0.15, green: 0.36, blue: 0.86)
    static let wood = Color(red: 0.62, green: 0.42, blue: 0.22)
    static let woodDeep = Color(red: 0.48, green: 0.30, blue: 0.14)
    static let focusBg = Color(red: 0.88, green: 0.96, blue: 1.0)

    static func haptic() {
        let g = UIImpactFeedbackGenerator(style: .heavy)
        g.prepare()
        g.impactOccurred(intensity: 1.0)
    }
}

private struct ITEPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.76), value: configuration.isPressed)
    }
}

// MARK: - Models

private struct TodayExecutionTask: Identifiable {
    let id: String
    let index: Int
    let category: String
    let title: String
    let subtitle: String
    let minutes: Int
    let icon: String
    let badgeColor: Color
    let isCompleted: Bool
}

private struct TodayExecutionContent {
    let planDay: Int
    let mascotLine: String
    let focusTitle: String
    let focusSubtitle: String
    let stageLabel: String
    let tasks: [TodayExecutionTask]

    var completedCount: Int { tasks.filter(\.isCompleted).count }
    var totalCount: Int { tasks.count }
    var totalMinutes: Int { tasks.reduce(0) { $0 + $1.minutes } }
    var progressRatio: Double {
        guard totalCount > 0 else { return 0 }
        return Double(completedCount) / Double(totalCount)
    }

    var firstPendingTask: TodayExecutionTask? {
        tasks.first(where: { !$0.isCompleted }) ?? tasks.first
    }

    static func build(cognition: ApplicationCognitionIntentBoundary, monsterId: String) -> TodayExecutionContent {
        let monster = cognition.tamingMonsters.first(where: { $0.id == monsterId })
        let name = monster?.name.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let isBeauty = name.contains("变美") || name.contains("形象") || name.contains("外貌")
            || (monster?.strategicBlueprint?.category.contains("变美") == true)

        let steps = (monster?.sopSteps ?? []).filter {
            !$0.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }

        let tasks: [TodayExecutionTask]
        if steps.isEmpty {
            tasks = defaultBeautyTasks()
        } else {
            tasks = steps.prefix(5).enumerated().map { idx, step in
                let text = step.content.trimmingCharacters(in: .whitespacesAndNewlines)
                let category = inferCategory(from: text, isBeauty: isBeauty)
                return TodayExecutionTask(
                    id: step.id.uuidString,
                    index: idx + 1,
                    category: category.label,
                    title: shortTitle(from: text),
                    subtitle: shortSubtitle(from: text, category: category.label),
                    minutes: max(2, step.estimatedMinutes > 0 ? step.estimatedMinutes : category.defaultMinutes),
                    icon: category.icon,
                    badgeColor: category.color,
                    isCompleted: step.status == .done
                )
            }
        }

        let day = max(1, Int((monster?.progress ?? 0.08) * 30) + 1)
        let focus = monster?.strategicBlueprint?.milestonesTimeline.first?.event
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let focusTitle = (focus?.isEmpty == false)
            ? focus!
            : (isBeauty ? "建立基础习惯，调整作息饮食，基础护肤开始" : "聚焦今天最小可执行动作，先完成再优化")

        let stage = monster?.currentStageLabel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
            ? monster!.currentStageLabel
            : (isBeauty ? "打基础期 · 第1周" : "推进期 · 第1周")

        return TodayExecutionContent(
            planDay: day,
            mascotLine: isBeauty
                ? "今天是你的变美计划第 \(day) 天，加油鸭!"
                : "今天是你的作战计划第 \(day) 天，加油鸭!",
            focusTitle: focusTitle,
            focusSubtitle: "完成今天的任务，为更好的自己打下坚实基础~",
            stageLabel: stage,
            tasks: tasks
        )
    }

    private static func defaultBeautyTasks() -> [TodayExecutionTask] {
        [
            .init(id: "d1", index: 1, category: "饮食管理", title: "喝够 1500ml 水", subtitle: "记录和追踪饮水量", minutes: 5, icon: "🥤", badgeColor: Color(red: 0.96, green: 0.38, blue: 0.34), isCompleted: false),
            .init(id: "d2", index: 2, category: "身材管理", title: "快走/有氧 20 分钟", subtitle: "建立可持续的运动习惯", minutes: 20, icon: "👟", badgeColor: Color(red: 0.42, green: 0.78, blue: 0.38), isCompleted: false),
            .init(id: "d3", index: 3, category: "护肤与化妆", title: "晚间护肤流程", subtitle: "清洁-爽肤-精华-面霜标准步骤", minutes: 15, icon: "🧴", badgeColor: Color(red: 0.92, green: 0.62, blue: 0.78), isCompleted: false),
            .init(id: "d4", index: 4, category: "穿搭学习", title: "学习一个穿搭知识", subtitle: "了解色彩/风格/比例基础", minutes: 10, icon: "👗", badgeColor: Color(red: 0.36, green: 0.62, blue: 0.92), isCompleted: false),
            .init(id: "d5", index: 5, category: "自信表达", title: "今天夸自己 1 句话", subtitle: "练习内在肯定与自信", minutes: 15, icon: "💬", badgeColor: Color(red: 0.98, green: 0.72, blue: 0.32), isCompleted: false),
        ]
    }

    private struct CategoryHint {
        let label: String
        let icon: String
        let color: Color
        let defaultMinutes: Int
    }

    private static func inferCategory(from text: String, isBeauty: Bool) -> CategoryHint {
        if text.contains("水") || text.contains("饮食") || text.contains("热量") {
            return .init(label: "饮食管理", icon: "🥤", color: Color(red: 0.96, green: 0.38, blue: 0.34), defaultMinutes: 5)
        }
        if text.contains("运动") || text.contains("有氧") || text.contains("快走") || text.contains("身材") {
            return .init(label: "身材管理", icon: "👟", color: Color(red: 0.42, green: 0.78, blue: 0.38), defaultMinutes: 20)
        }
        if text.contains("护肤") || text.contains("化妆") || text.contains("面霜") {
            return .init(label: "护肤与化妆", icon: "🧴", color: Color(red: 0.92, green: 0.62, blue: 0.78), defaultMinutes: 15)
        }
        if text.contains("穿搭") || text.contains("衣橱") || text.contains("风格") {
            return .init(label: "穿搭学习", icon: "👗", color: Color(red: 0.36, green: 0.62, blue: 0.92), defaultMinutes: 10)
        }
        if text.contains("夸") || text.contains("自信") || text.contains("表达") {
            return .init(label: "自信表达", icon: "💬", color: Color(red: 0.98, green: 0.72, blue: 0.32), defaultMinutes: 15)
        }
        if isBeauty {
            return .init(label: "变美行动", icon: "✨", color: ITE.primary, defaultMinutes: 10)
        }
        return .init(label: "今日行动", icon: "🎯", color: ITE.primary, defaultMinutes: 10)
    }

    private static func shortTitle(from text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.count <= 18 { return trimmed }
        return String(trimmed.prefix(18)) + "…"
    }

    private static func shortSubtitle(from text: String, category: String) -> String {
        if text.count > 20 { return String(text.prefix(20)) + "…" }
        if text.count >= 8 { return text }
        return "围绕\(category)完成一小步"
    }
}

// MARK: - Page

struct InsightTodayExecutionPage: View {
    let scale: CGFloat
    @Environment(\.applicationIntent) private var applicationIntent
    @ObservedObject var cognition: ApplicationCognitionIntentBoundary
    let monsterId: String
    let onBack: () -> Void
    let onFeedbackAdjust: () -> Void

    @State private var showHelp = false
    @State private var selectedTaskId: String?

    private var content: TodayExecutionContent {
        TodayExecutionContent.build(cognition: cognition, monsterId: monsterId)
    }

    private var selectedTask: TodayExecutionTask? {
        if let id = selectedTaskId {
            return content.tasks.first(where: { $0.id == id && !$0.isCompleted })
        }
        return content.firstPendingTask
    }

    var body: some View {
        let s = scale

        GeometryReader { geo in
            let topInset = AppSafeAreaInset.keyWindowTop()
            let bottomBarH = ITE.pt(68, scale: s) + max(ITE.pt(8, scale: s), AppSafeAreaInset.keyWindowBottom() + ITE.pt(4, scale: s))
            let navH = topInset + ITE.pt(42, scale: s)
            let usableH = geo.size.height - navH - bottomBarH
            let tight = min(1.0, max(0.84, usableH / ITE.pt(620, scale: s)))

            ZStack(alignment: .bottom) {
                InsightPanelChrome.FullPageBackground(assetName: ITE.pageBg)
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    navigationChrome(scale: s)
                        .padding(.horizontal, ITE.pt(14, scale: s))
                        .padding(.top, topInset + ITE.pt(2, scale: s))
                        .zIndex(10)

                    VStack(spacing: ITE.pt(10, scale: s) * tight) {
                        decorativeHeaderSection(scale: s, tight: tight)
                        progressRow(scale: s, tight: tight)
                        focusCard(scale: s, tight: tight)
                        tasksCard(scale: s, tight: tight)
                        rewardFooter(scale: s, tight: tight)
                    }
                    .padding(.horizontal, ITE.pt(14, scale: s))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                }

                bottomActionBar(scale: s, tight: tight)
            }
        }
        .onAppear {
            NotificationCenter.default.post(name: .insightOverlayModeChanged, object: true)
            if selectedTaskId == nil, let first = content.firstPendingTask {
                selectedTaskId = first.id
            }
        }
        .onDisappear {
            NotificationCenter.default.post(name: .insightOverlayModeChanged, object: false)
        }
        .alert("执行说明", isPresented: $showHelp) {
            Button("知道了", role: .cancel) {}
        } message: {
            Text("点选要执行的任务，再点底部「开始执行」；可随时点「反馈与调整」优化方案。")
        }
    }

    // MARK: Header

    /// 固定顶栏：返回 / 说明，不随 ScrollView 滚动，避免被装饰头图遮挡。
    private func navigationChrome(scale s: CGFloat) -> some View {
        HStack(alignment: .center) {
            Button {
                ITE.haptic()
                onBack()
            } label: {
                Image(systemName: "chevron.left")
                    .font(ITE.font(IOT.navIcon, scale: s, weight: .bold))
                    .foregroundStyle(ITE.ink)
                    .frame(width: ITE.pt(40, scale: s), height: ITE.pt(40, scale: s))
                    .background(Circle().fill(Color.white.opacity(0.94)))
                    .overlay(Circle().stroke(Color.black.opacity(0.08), lineWidth: 1))
                    .shadow(color: .black.opacity(0.08), radius: ITE.pt(4, scale: s), y: ITE.pt(2, scale: s))
            }
            .buttonStyle(ITEPressStyle())
            .accessibilityLabel("返回")

            Spacer(minLength: 0)

            Button {
                ITE.haptic()
                showHelp = true
            } label: {
                VStack(spacing: ITE.pt(2, scale: s)) {
                    Image(systemName: "questionmark.circle.fill")
                        .font(ITE.font(IOT.navHelpIcon, scale: s))
                    Text("执行说明")
                        .font(ITE.font(IOT.navHelpLabel, scale: s, weight: .semibold))
                }
                .foregroundStyle(ITE.primary)
            }
            .buttonStyle(ITEPressStyle())
        }
    }

    private func decorativeHeaderSection(scale s: CGFloat, tight: CGFloat = 1) -> some View {
        InsightPanelChrome.WoodPlankTitleSign(
            title: "开始今日执行",
            scale: s,
            plankWidth: 360,
            plankHeight: 80 * tight
        )
        .frame(maxWidth: .infinity)
        .offset(y: -ITE.pt(8, scale: s))
        .frame(height: ITE.pt(72, scale: s) * tight, alignment: .top)
    }

    // MARK: Progress

    private func progressRow(scale s: CGFloat, tight: CGFloat = 1) -> some View {
        progressCard(scale: s, tight: tight)
    }

    private func progressCard(scale s: CGFloat, tight: CGFloat = 1) -> some View {
        HStack(spacing: ITE.pt(10, scale: s)) {
            VStack(spacing: ITE.pt(3, scale: s) * tight) {
                Text("今日进度")
                    .font(ITE.font(IOT.sectionTitle, scale: s, weight: .heavy))
                    .foregroundStyle(ITE.ink)
                ZStack {
                    Circle()
                        .stroke(Color.black.opacity(0.08), lineWidth: ITE.pt(5, scale: s))
                    Circle()
                        .trim(from: 0, to: content.progressRatio)
                        .stroke(ITE.primary, style: StrokeStyle(lineWidth: ITE.pt(5, scale: s), lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text("\(Int(content.progressRatio * 100))%")
                        .font(ITE.font(IOT.caption, scale: s, weight: .heavy))
                        .foregroundStyle(ITE.primary)
                }
                .frame(width: ITE.iconPt(52, scale: s), height: ITE.iconPt(52, scale: s))
            }

            VStack(alignment: .leading, spacing: ITE.pt(4, scale: s) * tight) {
                Text("已完成 \(content.completedCount)/\(content.totalCount)")
                    .font(ITE.font(IOT.body, scale: s, weight: .heavy))
                    .foregroundStyle(ITE.ink)
                Text("预计耗时 \(content.totalMinutes)分钟")
                    .font(ITE.font(IOT.bodySecondary, scale: s, weight: .semibold))
                    .foregroundStyle(ITE.inkSoft)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, ITE.pt(12, scale: s))
        .padding(.vertical, ITE.pt(7, scale: s) * tight)
        .background(whiteCard(scale: s, radius: ITE.pt(14, scale: s)))
    }

    // MARK: Focus

    private func focusCard(scale s: CGFloat, tight: CGFloat = 1) -> some View {
        ZStack(alignment: .trailing) {
            if UIImage(named: ITE.focusIslandArt) != nil {
                Image(ITE.focusIslandArt)
                    .resizable()
                    .renderingMode(.original)
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(width: ITE.iconPt(88, scale: s), height: ITE.iconPt(72, scale: s))
                    .padding(.trailing, ITE.pt(4, scale: s))
            }

            VStack(alignment: .leading, spacing: ITE.pt(4, scale: s) * tight) {
                HStack {
                    HStack(spacing: ITE.pt(4, scale: s)) {
                        Image(systemName: "star.fill")
                            .font(ITE.font(IOT.inlineIcon, scale: s))
                            .foregroundStyle(Color(red: 0.98, green: 0.78, blue: 0.18))
                        Text("今日重点")
                            .font(ITE.font(IOT.sectionTitle, scale: s, weight: .heavy))
                            .foregroundStyle(ITE.ink)
                    }
                    Spacer(minLength: 0)
                    Text(content.stageLabel)
                        .font(ITE.font(IOT.caption, scale: s, weight: .bold))
                        .foregroundStyle(ITE.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }

                Text(content.focusTitle)
                    .font(ITE.font(IOT.body, scale: s, weight: .heavy))
                    .foregroundStyle(ITE.ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.88)

                Text(content.focusSubtitle)
                    .font(ITE.font(IOT.bodySecondary, scale: s))
                    .foregroundStyle(ITE.inkSoft)
                    .lineLimit(1)
                    .minimumScaleFactor(0.88)
            }
            .padding(.horizontal, ITE.pt(12, scale: s))
            .padding(.vertical, ITE.pt(8, scale: s) * tight)
            .padding(.trailing, ITE.pt(72, scale: s))
        }
        .background(
            RoundedRectangle(cornerRadius: ITE.pt(14, scale: s), style: .continuous)
                .fill(ITE.focusBg)
                .overlay(
                    RoundedRectangle(cornerRadius: ITE.pt(14, scale: s), style: .continuous)
                        .stroke(Color.white.opacity(0.88), lineWidth: 1)
                )
        )
    }

    // MARK: Tasks

    private func tasksCard(scale s: CGFloat, tight: CGFloat = 1) -> some View {
        VStack(alignment: .leading, spacing: ITE.pt(10, scale: s) * tight) {
            HStack {
                HStack(spacing: ITE.pt(6, scale: s)) {
                    Image(systemName: "list.clipboard.fill")
                        .font(ITE.font(IOT.actionIcon, scale: s))
                        .foregroundStyle(ITE.primary)
                    Text("今日任务 (\(content.completedCount)/\(content.totalCount))")
                        .font(ITE.font(IOT.sectionTitle, scale: s, weight: .heavy))
                        .foregroundStyle(ITE.ink)
                }
                Spacer(minLength: 0)
                Button {
                    ITE.haptic()
                    onFeedbackAdjust()
                } label: {
                    HStack(spacing: ITE.pt(4, scale: s)) {
                        Image(systemName: "pencil")
                            .font(ITE.font(IOT.inlineIcon, scale: s))
                        Text("调整计划")
                            .font(ITE.font(IOT.caption, scale: s, weight: .semibold))
                    }
                    .foregroundStyle(ITE.primary)
                }
                .buttonStyle(ITEPressStyle())
            }

            VStack(spacing: ITE.pt(8, scale: s) * tight) {
                ForEach(content.tasks) { task in
                    taskRow(scale: s, task: task, tight: tight)
                }
            }
        }
        .padding(ITE.pt(9, scale: s) * tight)
        .background(whiteCard(scale: s, radius: ITE.pt(16, scale: s)))
    }

    private func taskRow(scale s: CGFloat, task: TodayExecutionTask, tight: CGFloat = 1) -> some View {
        let isSelected = selectedTaskId == task.id
        let selectable = !task.isCompleted

        return Button {
            guard selectable else { return }
            ITE.haptic()
            selectedTaskId = task.id
        } label: {
            HStack(spacing: ITE.pt(8, scale: s)) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(ITE.font(IOT.actionIcon, scale: s, weight: .semibold))
                    .foregroundStyle(isSelected ? ITE.primary : ITE.muted.opacity(selectable ? 0.55 : 0.25))
                    .frame(width: ITE.iconPt(22, scale: s))

                Text("\(task.index)")
                    .font(ITE.font(IOT.caption, scale: s, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(width: ITE.iconPt(22, scale: s), height: ITE.iconPt(22, scale: s))
                    .background(Circle().fill(task.badgeColor))

                Text(task.icon)
                    .font(ITE.font(IOT.emojiMedium, scale: s))
                    .frame(width: ITE.iconPt(36, scale: s), height: ITE.iconPt(36, scale: s))
                    .background(
                        RoundedRectangle(cornerRadius: ITE.pt(8, scale: s), style: .continuous)
                            .fill(task.badgeColor.opacity(0.14))
                    )

                VStack(alignment: .leading, spacing: ITE.pt(1, scale: s)) {
                    Text(task.category)
                        .font(ITE.font(IOT.micro, scale: s, weight: .bold))
                        .foregroundStyle(task.badgeColor)
                    Text(task.title)
                        .font(ITE.font(IOT.body, scale: s, weight: .heavy))
                        .foregroundStyle(ITE.ink)
                        .lineLimit(1)
                    Text(task.subtitle)
                        .font(ITE.font(IOT.bodySecondary, scale: s))
                        .foregroundStyle(ITE.inkSoft)
                        .lineLimit(1)
                    Text("\(task.minutes) 分钟")
                        .font(ITE.font(IOT.caption, scale: s, weight: .semibold))
                        .foregroundStyle(ITE.muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if task.isCompleted {
                    Image(systemName: "checkmark.seal.fill")
                        .font(ITE.font(IOT.statValue, scale: s))
                        .foregroundStyle(ITE.primary.opacity(0.55))
                } else if isSelected {
                    Text("已选")
                        .font(ITE.font(IOT.buttonPrimary, scale: s, weight: .heavy))
                        .foregroundStyle(ITE.primary)
                        .padding(.horizontal, ITE.pt(8, scale: s))
                        .padding(.vertical, ITE.pt(4, scale: s) * tight)
                        .background(
                            Capsule()
                                .fill(ITE.primary.opacity(0.12))
                        )
                }
            }
            .padding(.horizontal, ITE.pt(8, scale: s))
            .padding(.vertical, ITE.pt(8, scale: s) * tight)
            .background(
                RoundedRectangle(cornerRadius: ITE.pt(12, scale: s), style: .continuous)
                    .fill(isSelected ? Color(red: 0.92, green: 0.96, blue: 1.0) : Color(red: 0.98, green: 0.99, blue: 1.0))
            )
            .overlay(
                RoundedRectangle(cornerRadius: ITE.pt(12, scale: s), style: .continuous)
                    .stroke(isSelected ? ITE.primary.opacity(0.55) : Color.clear, lineWidth: 1.5)
            )
        }
        .buttonStyle(ITEPressStyle())
        .disabled(!selectable)
        .opacity(task.isCompleted ? 0.55 : 1)
    }

    // MARK: Reward footer

    private func rewardFooter(scale s: CGFloat, tight: CGFloat = 1) -> some View {
        HStack(spacing: ITE.pt(8, scale: s)) {
            VStack(alignment: .leading, spacing: ITE.pt(3, scale: s) * tight) {
                HStack(spacing: ITE.pt(4, scale: s)) {
                    Image(systemName: "star.fill")
                        .font(ITE.font(IOT.inlineIcon, scale: s))
                        .foregroundStyle(Color(red: 0.98, green: 0.78, blue: 0.18))
                    Text("完成后的你")
                        .font(ITE.font(IOT.sectionTitle, scale: s, weight: .heavy))
                        .foregroundStyle(ITE.ink)
                }
                Text("每天进步一点点，未来的你会感激现在坚持的自己")
                    .font(ITE.font(IOT.bodySecondary, scale: s))
                    .foregroundStyle(ITE.inkSoft)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(ITE.pt(8, scale: s) * tight)
            .background(whiteCard(scale: s, radius: ITE.pt(12, scale: s)))

            VStack(spacing: ITE.pt(3, scale: s) * tight) {
                Text("完成全部任务\n可获得今日奖励")
                    .font(ITE.font(IOT.caption, scale: s, weight: .semibold))
                    .foregroundStyle(ITE.inkSoft)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                if UIImage(named: ITE.treasureArt) != nil {
                    Image(ITE.treasureArt)
                        .resizable()
                        .renderingMode(.original)
                        .interpolation(.high)
                        .scaledToFit()
                        .frame(width: ITE.iconPt(68, scale: s), height: ITE.iconPt(48, scale: s))
                }
            }
            .padding(ITE.pt(6, scale: s) * tight)
            .background(whiteCard(scale: s, radius: ITE.pt(12, scale: s)))
        }
    }

    // MARK: Bottom bar

    private func bottomActionBar(scale s: CGFloat, tight: CGFloat = 1) -> some View {
        HStack(spacing: ITE.pt(10, scale: s)) {
            Button {
                ITE.haptic()
                onFeedbackAdjust()
            } label: {
                VStack(alignment: .leading, spacing: ITE.pt(2, scale: s)) {
                    HStack(spacing: ITE.pt(4, scale: s)) {
                        Image(systemName: "doc.text.fill")
                            .font(ITE.font(IOT.inlineIcon, scale: s))
                        Text("反馈与调整")
                            .font(ITE.font(IOT.buttonSecondary, scale: s, weight: .heavy))
                    }
                    Text("哪里卡住了？告诉我")
                        .font(ITE.font(IOT.caption, scale: s))
                }
                .foregroundStyle(ITE.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, ITE.pt(12, scale: s))
                .padding(.vertical, ITE.pt(8, scale: s) * tight)
                .background(
                    InsightPanelChrome.mainCardBackground(cornerRadius: ITE.pt(14, scale: s), scale: s)
                )
            }
            .buttonStyle(ITEPressStyle())

            Button {
                ITE.haptic()
                if let task = selectedTask {
                    startTask(task)
                }
            } label: {
                HStack(spacing: ITE.pt(8, scale: s)) {
                    Image(systemName: "play.circle.fill")
                        .font(ITE.font(IOT.actionIcon, scale: s))
                    VStack(alignment: .leading, spacing: ITE.pt(2, scale: s)) {
                        Text(selectedTask == nil ? "请选择任务" : "开始执行选中任务")
                            .font(ITE.font(IOT.buttonSecondary, scale: s, weight: .heavy))
                        Text(selectedTask?.title ?? "点击上方任务进行选择")
                            .font(ITE.font(IOT.caption, scale: s))
                            .opacity(0.92)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, ITE.pt(14, scale: s))
                .padding(.vertical, ITE.pt(10, scale: s) * tight)
                .background(
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: selectedTask == nil
                                    ? [Color.gray.opacity(0.55), Color.gray.opacity(0.45)]
                                    : [Color(red: 0.35, green: 0.68, blue: 0.98), ITE.primaryDeep],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .shadow(color: (selectedTask == nil ? Color.clear : ITE.primary.opacity(0.35)), radius: ITE.pt(8, scale: s), y: ITE.pt(3, scale: s))
                )
            }
            .buttonStyle(ITEPressStyle())
            .disabled(selectedTask == nil)
        }
        .padding(.horizontal, ITE.pt(14, scale: s))
        .padding(.top, ITE.pt(6, scale: s))
        .padding(.bottom, max(ITE.pt(8, scale: s), AppSafeAreaInset.keyWindowBottom() + ITE.pt(4, scale: s)))
        .background(
            LinearGradient(
                colors: [Color.white.opacity(0.0), Color.white.opacity(0.92), Color.white],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .bottom)
        )
    }

    // MARK: Actions

    private func startTask(_ task: TodayExecutionTask) {
        cognition.syncMonsterSOPToActionTab(monsterId: monsterId)
        NotificationCenter.default.post(
            name: .insightRequestOpenActionFocus,
            object: [
                "forceAbyss": false,
                "stepTitle": task.title,
                "stepMinutes": task.minutes,
                "monsterId": monsterId,
            ] as [String: Any]
        )
        onBack()
    }

    // MARK: Chrome

    private func whiteCard(scale s: CGFloat, radius: CGFloat) -> some View {
        InsightPanelChrome.mainCardBackground(cornerRadius: radius, scale: s)
    }
}

#if DEBUG
#Preview("Today Execution") {
    InsightTodayExecutionPage(
        scale: 1,
        cognition: ApplicationAIComposition.intentRouter.cognitionBoundary,
        monsterId: "preview",
        onBack: {},
        onFeedbackAdjust: {}
    )
}
#endif
