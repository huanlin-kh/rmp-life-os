//
//  InsightFeedbackAdjustPage.swift
//  mylifeos
//
//  反馈与调整 — 设计稿 473pt 基准一比一（海滩底图 + 分步卡片）
//

import SwiftUI
import UIKit

private typealias IOT = InsightPanelChrome.OverlayTypography

// MARK: - Tokens

private enum FA {
    static let refW: CGFloat = 473
    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }
    static let iconBoost: CGFloat = 1.06
    static func font(_ size: CGFloat, scale: CGFloat, weight: Font.Weight = .regular) -> Font {
        InsightPanelChrome.OverlayTypography.font(size, scale: scale, weight: weight)
    }
    static func iconPt(_ design: CGFloat, scale: CGFloat) -> CGFloat {
        design * scale * iconBoost
    }

    static let pageBg = "0c9f"
    static let ink = Color(red: 0.12, green: 0.16, blue: 0.24)
    static let inkSoft = Color(red: 0.38, green: 0.44, blue: 0.52)
    static let muted = Color(red: 0.55, green: 0.58, blue: 0.64)
    static let wood = Color(red: 0.62, green: 0.42, blue: 0.22)
    static let woodDeep = Color(red: 0.48, green: 0.30, blue: 0.14)
    static let primary = Color(red: 0.20, green: 0.52, blue: 0.94)
    static let primaryDeep = Color(red: 0.12, green: 0.40, blue: 0.86)
    static let accent = Color(red: 0.98, green: 0.62, blue: 0.18)
    static let progress = Color(red: 0.42, green: 0.78, blue: 0.34)
    static let stepActive = Color(red: 0.38, green: 0.78, blue: 0.42)
    static let stepIdle = Color(red: 0.82, green: 0.86, blue: 0.90)

    static func haptic() {
        let g = UIImpactFeedbackGenerator(style: .heavy)
        g.prepare()
        g.impactOccurred(intensity: 1.0)
    }
}

private struct FAPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.76), value: configuration.isPressed)
    }
}

// MARK: - Models

private struct StuckReasonOption: Identifiable {
    let id: String
    let icon: String
    let title: String
    let subtitle: String
}

private struct TaskFeedbackRow: Identifiable {
    let id = UUID()
    let badge: String
    let icon: String
    let title: String
    let detail: String
}

private struct VersionChangeColumn: Identifiable {
    let id: String
    let title: String
    let icon: String
    let tint: Color
    let items: [String]
}

private struct FeedbackAdjustContent {
    let completedCount: Int
    let totalCount: Int
    let estimatedMinutes: Int
    let actualMinutes: Int
    let hardestTask: TaskFeedbackRow
    let effectiveTask: TaskFeedbackRow
    let unsuitableTask: TaskFeedbackRow
    let defaultNote: String
    let nextVersionLabel: String
    let keepItems: [String]
    let deleteItems: [String]
    let reduceItems: [String]
    let addItems: [String]

    static func build(cognition: ApplicationCognitionIntentBoundary, monsterId: String) -> FeedbackAdjustContent {
        let monster = cognition.tamingMonsters.first(where: { $0.id == monsterId })
        let steps = monster?.sopSteps.map(\.content).filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } ?? []
        let total = max(5, steps.count)
        let done = min(total, max(2, Int(((monster?.progress ?? 0.4) * Double(total)).rounded())))
        let est = steps.isEmpty ? 65 : max(30, steps.count * 13)
        let act = est + 10

        let hardest = steps.dropFirst().first ?? "快走/有氧 20 分钟"
        let effective = steps.first ?? "喝够 1500ml 水"
        let unsuitable = steps.last ?? "晚间护肤流程"

        return FeedbackAdjustContent(
            completedCount: done,
            totalCount: total,
            estimatedMinutes: est,
            actualMinutes: act,
            hardestTask: .init(badge: "最难的任务", icon: "👟", title: hardest, detail: "下班太累了，没力气"),
            effectiveTask: .init(badge: "最有效的任务", icon: "🥤", title: effective, detail: "感觉一天精神很多"),
            unsuitableTask: .init(badge: "最不适合的任务", icon: "🧴", title: unsuitable, detail: "步骤太多，太繁琐"),
            defaultNote: "今天回家比较晚，晚间任务执行起来很吃力，希望减少晚间任务量。",
            nextVersionLabel: "SOP v1.1",
            keepItems: Array(steps.prefix(2).map { $0.isEmpty ? "喝够 1500ml 水" : $0 }),
            deleteItems: [unsuitable, "复杂护肤 3 步"].filter { !$0.isEmpty }.prefix(2).map { String($0) },
            reduceItems: ["快走/有氧：每周 3 次 → 每周 1 次"],
            addItems: ["10 分钟拉伸放松"]
        )
    }
}

// MARK: - Page

struct InsightFeedbackAdjustPage: View {
    let scale: CGFloat
    @Environment(\.applicationIntent) private var applicationIntent
    @ObservedObject var cognition: ApplicationCognitionIntentBoundary
    let monsterId: String
    let onBack: () -> Void
    let onSaveFeedback: () -> Void
    let onApplyNewVersion: () -> Void

    @State private var selectedStuck: Set<String> = ["too_many"]
    @State private var otherReason = ""
    @State private var freeformNote = ""
    @State private var showHelp = false

    private var content: FeedbackAdjustContent {
        FeedbackAdjustContent.build(cognition: cognition, monsterId: monsterId)
    }

    private var completionRatio: Double {
        guard content.totalCount > 0 else { return 0 }
        return Double(content.completedCount) / Double(content.totalCount)
    }

    private var stuckOptions: [StuckReasonOption] {
        [
            .init(id: "too_many", icon: "📚", title: "任务太多", subtitle: "总量超出可执行范围"),
            .init(id: "no_time", icon: "⏰", title: "没时间", subtitle: "日程冲突 / 突发状况"),
            .init(id: "too_hard", icon: "💪", title: "任务太难", subtitle: "难度与当前能力不匹配"),
            .init(id: "no_effect", icon: "📉", title: "没有效果", subtitle: "做了但感受不到变化"),
            .init(id: "not_fit", icon: "🙅", title: "不适合我", subtitle: "打法与场景不符"),
            .init(id: "emotion", icon: "😣", title: "情绪抗拒", subtitle: "心理上不想做"),
            .init(id: "condition", icon: "🚧", title: "条件不足", subtitle: "环境 / 资源缺失"),
        ]
    }

    var body: some View {
        let s = scale
        let bottomPad = GamePageLayout.insightMainListBottomInset() + FA.pt(110, scale: s)

        ZStack(alignment: .bottom) {
            InsightPanelChrome.FullPageBackground(assetName: FA.pageBg)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                navigationChrome(scale: s)
                    .padding(.horizontal, FA.pt(14, scale: s))
                    .padding(.top, AppSafeAreaInset.keyWindowTop() + FA.pt(6, scale: s))
                    .zIndex(10)

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: FA.pt(10, scale: s)) {
                        decorativeHeaderSection(scale: s)
                        sectionCard(scale: s, number: 1, title: "今日执行结果") {
                            executionResultBody(scale: s)
                        }
                        sectionCard(scale: s, number: 2, title: "卡住原因（可多选）") {
                            stuckReasonsBody(scale: s)
                        }
                        sectionCard(scale: s, number: 3, title: "真实反馈") {
                            realFeedbackBody(scale: s)
                        }
                        aiSuggestionCard(scale: s)
                        sectionCard(scale: s, number: 5, title: "生成新版本（预览 \(content.nextVersionLabel)）") {
                            versionPreviewBody(scale: s)
                        }
                        Color.clear.frame(height: bottomPad)
                    }
                    .padding(.horizontal, FA.pt(14, scale: s))
                    .padding(.top, FA.pt(6, scale: s))
                }
                .scrollContentBackground(.hidden)
            }

            bottomActionBar(scale: s)
        }
        .onAppear {
            if freeformNote.isEmpty { freeformNote = content.defaultNote }
            NotificationCenter.default.post(name: .insightOverlayModeChanged, object: true)
        }
        .onDisappear {
            NotificationCenter.default.post(name: .insightOverlayModeChanged, object: false)
        }
        .alert("反馈说明", isPresented: $showHelp) {
            Button("知道了", role: .cancel) {}
        } message: {
            Text("填写今日执行感受与卡住原因，AI 将据此生成更贴合你的 SOP 新版本。反馈越详细，调整越精准。")
        }
    }

    // MARK: Header

    /// 固定顶栏：返回 / 说明，不随 ScrollView 滚动，避免被装饰头图遮挡。
    private func navigationChrome(scale s: CGFloat) -> some View {
        HStack(alignment: .center) {
            Button {
                FA.haptic()
                onBack()
            } label: {
                Image(systemName: "chevron.left")
                    .font(FA.font(IOT.navIcon, scale: s, weight: .bold))
                    .foregroundStyle(FA.ink)
                    .frame(width: FA.pt(40, scale: s), height: FA.pt(40, scale: s))
                    .background(Circle().fill(Color.white.opacity(0.94)))
                    .overlay(Circle().stroke(Color.black.opacity(0.08), lineWidth: 1))
                    .shadow(color: .black.opacity(0.08), radius: FA.pt(4, scale: s), y: FA.pt(2, scale: s))
            }
            .buttonStyle(FAPressStyle())
            .accessibilityLabel("返回")

            Spacer(minLength: 0)

            Button {
                FA.haptic()
                showHelp = true
            } label: {
                VStack(spacing: FA.pt(2, scale: s)) {
                    Image(systemName: "questionmark.circle.fill")
                        .font(FA.font(IOT.navHelpIcon, scale: s))
                        .foregroundStyle(FA.accent)
                    Text("反馈说明")
                        .font(FA.font(IOT.navHelpLabel, scale: s, weight: .semibold))
                        .foregroundStyle(FA.inkSoft)
                }
                .frame(width: FA.pt(52, scale: s))
            }
            .buttonStyle(FAPressStyle())
        }
    }

    private func decorativeHeaderSection(scale s: CGFloat) -> some View {
        VStack(spacing: FA.pt(4, scale: s)) {
            InsightPanelChrome.WoodPlankTitleSign(
                title: "反馈与调整",
                scale: s,
                plankWidth: 360,
                plankHeight: 80,
                titleVerticalOffset: -6
            )
            .frame(maxWidth: .infinity)
            .offset(y: -FA.pt(8, scale: s))

            Text("让方案更适合你")
                .font(FA.font(IOT.pageSubtitle, scale: s, weight: .heavy))
                .foregroundStyle(.white.opacity(0.95))
                .shadow(color: .black.opacity(0.22), radius: FA.pt(2, scale: s), y: FA.pt(1, scale: s))
        }
        .frame(height: FA.pt(72, scale: s), alignment: .top)
    }

    // MARK: Sections

    private func sectionCard<Content: View>(
        scale s: CGFloat,
        number: Int,
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: FA.pt(10, scale: s)) {
            HStack(spacing: FA.pt(6, scale: s)) {
                Text("⭐")
                    .font(FA.font(IOT.sectionEmoji, scale: s))
                Text("\(number)")
                    .font(FA.font(IOT.micro, scale: s, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(width: FA.iconPt(18, scale: s), height: FA.iconPt(18, scale: s))
                    .background(Circle().fill(FA.accent))
                Text(title)
                    .font(FA.font(IOT.sectionTitle, scale: s, weight: .heavy))
                    .foregroundStyle(FA.ink)
            }
            content()
        }
        .padding(FA.pt(12, scale: s))
        .background(whiteCard(scale: s, radius: FA.pt(16, scale: s)))
    }

    private func executionResultBody(scale s: CGFloat) -> some View {
        HStack(alignment: .center, spacing: FA.pt(8, scale: s)) {
            ZStack {
                Circle()
                    .stroke(FA.stepIdle, lineWidth: FA.pt(6, scale: s))
                Circle()
                    .trim(from: 0, to: completionRatio)
                    .stroke(FA.progress, style: StrokeStyle(lineWidth: FA.pt(6, scale: s), lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: FA.pt(2, scale: s)) {
                    Text("\(content.completedCount)/\(content.totalCount)")
                        .font(FA.font(IOT.statValue, scale: s, weight: .heavy))
                        .foregroundStyle(FA.ink)
                    Text("完成任务数")
                        .font(FA.font(IOT.micro, scale: s))
                        .foregroundStyle(FA.muted)
                }
            }
            .frame(width: FA.iconPt(72, scale: s), height: FA.iconPt(72, scale: s))

            VStack(alignment: .leading, spacing: FA.pt(6, scale: s)) {
                HStack {
                    Text("完成度：\(Int(completionRatio * 100))%")
                        .font(FA.font(IOT.bodySecondary, scale: s, weight: .heavy))
                        .foregroundStyle(FA.ink)
                    Spacer(minLength: 0)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(FA.stepIdle)
                        Capsule()
                            .fill(FA.progress)
                            .frame(width: geo.size.width * completionRatio)
                    }
                }
                .frame(height: FA.pt(6, scale: s))
                Text("预计耗时：\(content.estimatedMinutes) 分钟")
                    .font(FA.font(IOT.bodySecondary, scale: s))
                    .foregroundStyle(FA.inkSoft)
                Text("实际耗时：\(content.actualMinutes) 分钟")
                    .font(FA.font(IOT.bodySecondary, scale: s))
                    .foregroundStyle(FA.inkSoft)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: FA.pt(4, scale: s)) {
                Image(systemName: "checkmark.seal.fill")
                    .font(FA.font(IOT.actionIcon, scale: s))
                    .foregroundStyle(FA.primary)
                Text("继续加油!")
                    .font(FA.font(IOT.buttonPrimary, scale: s, weight: .heavy))
                    .foregroundStyle(FA.primary)
            }
            .padding(FA.pt(8, scale: s))
            .background(
                RoundedRectangle(cornerRadius: FA.pt(10, scale: s), style: .continuous)
                    .fill(Color(red: 0.92, green: 0.96, blue: 1.0))
            )
        }
    }

    private func stuckReasonsBody(scale s: CGFloat) -> some View {
        VStack(spacing: FA.pt(8, scale: s)) {
            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: FA.pt(8, scale: s)),
                    GridItem(.flexible(), spacing: FA.pt(8, scale: s)),
                ],
                spacing: FA.pt(8, scale: s)
            ) {
                ForEach(stuckOptions) { opt in
                    stuckReasonChip(scale: s, option: opt)
                }
                otherReasonChip(scale: s)
            }
        }
    }

    private func stuckReasonChip(scale s: CGFloat, option: StuckReasonOption) -> some View {
        let on = selectedStuck.contains(option.id)
        return Button {
            FA.haptic()
            if on { selectedStuck.remove(option.id) } else { selectedStuck.insert(option.id) }
        } label: {
            VStack(alignment: .leading, spacing: FA.pt(4, scale: s)) {
                HStack {
                    Text(option.icon)
                        .font(FA.font(IOT.statValue, scale: s))
                    Spacer(minLength: 0)
                    if on {
                        Image(systemName: "checkmark.circle.fill")
                            .font(FA.font(IOT.inlineIcon, scale: s))
                            .foregroundStyle(FA.progress)
                    }
                }
                Text(option.title)
                    .font(FA.font(IOT.bodySecondary, scale: s, weight: .heavy))
                    .foregroundStyle(FA.ink)
                Text(option.subtitle)
                    .font(FA.font(IOT.micro, scale: s))
                    .foregroundStyle(FA.muted)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            .padding(FA.pt(10, scale: s))
            .frame(maxWidth: .infinity, minHeight: FA.pt(72, scale: s), alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: FA.pt(12, scale: s), style: .continuous)
                    .fill(on ? Color(red: 0.92, green: 0.98, blue: 0.93) : Color(red: 0.97, green: 0.98, blue: 0.99))
            )
            .overlay(
                RoundedRectangle(cornerRadius: FA.pt(12, scale: s), style: .continuous)
                    .stroke(on ? FA.progress : Color.black.opacity(0.06), lineWidth: on ? 1.5 : 1)
            )
        }
        .buttonStyle(FAPressStyle())
    }

    private func otherReasonChip(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: FA.pt(6, scale: s)) {
            Text("其他原因")
                .font(FA.font(IOT.bodySecondary, scale: s, weight: .heavy))
                .foregroundStyle(FA.ink)
            TextField("请描述其他原因…", text: $otherReason)
                .font(FA.font(IOT.caption, scale: s))
                .padding(.horizontal, FA.pt(10, scale: s))
                .padding(.vertical, FA.pt(8, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: FA.pt(10, scale: s), style: .continuous)
                        .fill(Color(red: 0.97, green: 0.98, blue: 0.99))
                )
        }
        .padding(FA.pt(10, scale: s))
        .frame(maxWidth: .infinity, minHeight: FA.pt(72, scale: s), alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: FA.pt(12, scale: s), style: .continuous)
                .fill(Color(red: 0.97, green: 0.98, blue: 0.99))
        )
        .overlay(
            RoundedRectangle(cornerRadius: FA.pt(12, scale: s), style: .continuous)
                .stroke(Color.black.opacity(0.06), lineWidth: 1)
        )
    }

    private func realFeedbackBody(scale s: CGFloat) -> some View {
        VStack(spacing: FA.pt(8, scale: s)) {
            taskFeedbackRow(scale: s, row: content.hardestTask, tint: Color(red: 0.96, green: 0.55, blue: 0.18))
            taskFeedbackRow(scale: s, row: content.effectiveTask, tint: FA.progress)
            taskFeedbackRow(scale: s, row: content.unsuitableTask, tint: Color(red: 0.92, green: 0.38, blue: 0.38))

            VStack(alignment: .leading, spacing: FA.pt(6, scale: s)) {
                Text("其他想说的话…")
                    .font(FA.font(IOT.caption, scale: s, weight: .semibold))
                    .foregroundStyle(FA.inkSoft)
                TextEditor(text: $freeformNote)
                    .font(FA.font(IOT.bodySecondary, scale: s))
                    .frame(minHeight: FA.pt(72, scale: s))
                    .scrollContentBackground(.hidden)
                    .padding(FA.pt(8, scale: s))
                    .background(
                        RoundedRectangle(cornerRadius: FA.pt(10, scale: s), style: .continuous)
                            .fill(Color(red: 0.97, green: 0.98, blue: 0.99))
                    )
                Text("\(freeformNote.count)/200")
                    .font(FA.font(IOT.micro, scale: s))
                    .foregroundStyle(FA.muted)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
    }

    private func taskFeedbackRow(scale s: CGFloat, row: TaskFeedbackRow, tint: Color) -> some View {
        HStack(alignment: .top, spacing: FA.pt(10, scale: s)) {
            Text(row.icon)
                .font(FA.font(IOT.emojiMedium, scale: s))
                .frame(width: FA.iconPt(32, scale: s))
            VStack(alignment: .leading, spacing: FA.pt(4, scale: s)) {
                Text(row.badge)
                    .font(FA.font(IOT.rowLabel, scale: s, weight: .bold))
                    .foregroundStyle(tint)
                Text(row.title)
                    .font(FA.font(IOT.bodySecondary, scale: s, weight: .heavy))
                    .foregroundStyle(FA.ink)
                Text(row.detail)
                    .font(FA.font(IOT.bodySecondary, scale: s))
                    .foregroundStyle(FA.muted)
            }
            Spacer(minLength: 0)
        }
        .padding(FA.pt(10, scale: s))
        .background(
            RoundedRectangle(cornerRadius: FA.pt(12, scale: s), style: .continuous)
                .fill(Color(red: 0.98, green: 0.99, blue: 1.0))
        )
    }

    private func aiSuggestionCard(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: FA.pt(10, scale: s)) {
            HStack(spacing: FA.pt(6, scale: s)) {
                Text("🤖")
                    .font(FA.font(IOT.statValue, scale: s))
                Text("AI 调整建议")
                    .font(FA.font(IOT.sectionTitle, scale: s, weight: .heavy))
                    .foregroundStyle(FA.ink)
            }

            HStack(alignment: .top, spacing: FA.pt(10, scale: s)) {
                VStack(alignment: .leading, spacing: FA.pt(8, scale: s)) {
                    aiBulletBlock(
                        scale: s,
                        title: "当前问题分析",
                        bullets: [
                            "晚间任务占比过高，与真实精力曲线不匹配",
                            "单次任务时长偏长，容易触发拖延",
                        ]
                    )
                    aiBulletBlock(
                        scale: s,
                        title: "调整方向",
                        bullets: [
                            "压缩晚间任务，保留高反馈低阻力项",
                            "把运动类任务改为更短、更轻量的版本",
                        ]
                    )
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: FA.pt(6, scale: s)) {
                    Text("建议调整重点")
                        .font(FA.font(IOT.caption, scale: s, weight: .heavy))
                        .foregroundStyle(FA.primary)
                    aiMetricRow(scale: s, label: "任务总量", from: "\(content.totalCount) 项", to: "3 项")
                    aiMetricRow(scale: s, label: "晚间任务", from: "3 项", to: "减 2 项")
                    aiMetricRow(scale: s, label: "执行时长", from: "\(content.estimatedMinutes) 分钟", to: "45 分钟")
                    aiMetricRow(scale: s, label: "阶段目标", from: "—", to: "建立基础习惯")
                }
                .padding(FA.pt(10, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: FA.pt(12, scale: s), style: .continuous)
                        .fill(Color(red: 0.92, green: 0.96, blue: 1.0))
                )
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(FA.pt(12, scale: s))
        .background(whiteCard(scale: s, radius: FA.pt(16, scale: s)))
    }

    private func aiBulletBlock(scale s: CGFloat, title: String, bullets: [String]) -> some View {
        VStack(alignment: .leading, spacing: FA.pt(4, scale: s)) {
            Text(title)
                .font(FA.font(IOT.caption, scale: s, weight: .heavy))
                .foregroundStyle(FA.ink)
            ForEach(bullets, id: \.self) { line in
                HStack(alignment: .top, spacing: FA.pt(4, scale: s)) {
                    Text("•")
                        .font(FA.font(IOT.caption, scale: s, weight: .bold))
                        .foregroundStyle(FA.primary)
                    Text(line)
                        .font(FA.font(IOT.bodySecondary, scale: s))
                        .foregroundStyle(FA.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func aiMetricRow(scale s: CGFloat, label: String, from: String, to: String) -> some View {
        VStack(alignment: .leading, spacing: FA.pt(2, scale: s)) {
            Text(label)
                .font(FA.font(IOT.micro, scale: s, weight: .semibold))
                .foregroundStyle(FA.muted)
            Text("\(from) → \(to)")
                .font(FA.font(IOT.bodySecondary, scale: s, weight: .semibold))
                .foregroundStyle(FA.ink)
        }
    }

    private func versionPreviewBody(scale s: CGFloat) -> some View {
        let columns: [VersionChangeColumn] = [
            .init(id: "keep", title: "保留", icon: "checkmark.circle.fill", tint: FA.progress, items: content.keepItems),
            .init(id: "delete", title: "删除", icon: "xmark.circle.fill", tint: Color(red: 0.92, green: 0.32, blue: 0.28), items: content.deleteItems),
            .init(id: "reduce", title: "降低频率", icon: "arrow.down.circle.fill", tint: FA.accent, items: content.reduceItems),
            .init(id: "add", title: "新增", icon: "plus.circle.fill", tint: FA.primary, items: content.addItems),
        ]
        return HStack(alignment: .top, spacing: FA.pt(6, scale: s)) {
            ForEach(columns) { col in
                VStack(alignment: .leading, spacing: FA.pt(6, scale: s)) {
                    HStack(spacing: FA.pt(4, scale: s)) {
                        Image(systemName: col.icon)
                            .font(FA.font(IOT.caption, scale: s))
                            .foregroundStyle(col.tint)
                        Text(col.title)
                            .font(FA.font(IOT.buttonPrimary, scale: s, weight: .heavy))
                            .foregroundStyle(FA.ink)
                    }
                    ForEach(col.items, id: \.self) { item in
                        Text(item)
                            .font(FA.font(IOT.micro, scale: s))
                            .foregroundStyle(FA.inkSoft)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(FA.pt(8, scale: s))
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .background(
                    RoundedRectangle(cornerRadius: FA.pt(10, scale: s), style: .continuous)
                        .fill(Color(red: 0.98, green: 0.99, blue: 1.0))
                )
            }
        }
    }

    // MARK: Bottom bar

    private func bottomActionBar(scale s: CGFloat) -> some View {
        HStack(spacing: FA.pt(10, scale: s)) {
            Button {
                FA.haptic()
                onSaveFeedback()
            } label: {
                VStack(spacing: FA.pt(2, scale: s)) {
                    HStack(spacing: FA.pt(4, scale: s)) {
                        Image(systemName: "doc.on.clipboard.fill")
                            .font(FA.font(IOT.inlineIcon, scale: s, weight: .semibold))
                        Text("保存反馈")
                            .font(FA.font(IOT.buttonPrimary, scale: s, weight: .heavy))
                    }
                    Text("暂不生成新方案")
                        .font(FA.font(IOT.micro, scale: s))
                        .opacity(0.88)
                }
                .foregroundStyle(FA.primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, FA.pt(12, scale: s))
                .background(
                    InsightPanelChrome.mainCardBackground(cornerRadius: FA.pt(14, scale: s), scale: s)
                )
            }
            .buttonStyle(FAPressStyle())

            Button {
                FA.haptic()
                onApplyNewVersion()
            } label: {
                VStack(spacing: FA.pt(2, scale: s)) {
                    HStack(spacing: FA.pt(4, scale: s)) {
                        Image(systemName: "paperplane.fill")
                            .font(FA.font(IOT.inlineIcon, scale: s, weight: .semibold))
                        Text("更新为 \(content.nextVersionLabel)")
                            .font(FA.font(IOT.buttonPrimary, scale: s, weight: .heavy))
                    }
                    Text("AI 将生成优化后的方案")
                        .font(FA.font(IOT.micro, scale: s))
                        .opacity(0.92)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, FA.pt(12, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: FA.pt(14, scale: s), style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [FA.primary, FA.primaryDeep],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .shadow(color: FA.primary.opacity(0.35), radius: FA.pt(8, scale: s), y: FA.pt(4, scale: s))
                )
            }
            .buttonStyle(FAPressStyle())
        }
        .padding(.horizontal, FA.pt(14, scale: s))
        .padding(.top, FA.pt(10, scale: s))
        .padding(.bottom, max(FA.pt(10, scale: s), AppSafeAreaInset.keyWindowBottom() + FA.pt(6, scale: s)))
        .background(
            LinearGradient(
                colors: [Color.white.opacity(0.0), Color.white.opacity(0.88), Color(red: 0.98, green: 0.94, blue: 0.86)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .bottom)
        )
    }

    // MARK: Chrome

    private func whiteCard(scale s: CGFloat, radius: CGFloat) -> some View {
        InsightPanelChrome.mainCardBackground(cornerRadius: radius, scale: s)
    }
}

#if DEBUG
#Preview {
    InsightFeedbackAdjustPage(
        scale: FA.pt(1, scale: 1),
        cognition: ApplicationAIComposition.intentRouter.cognitionBoundary,
        monsterId: "preview",
        onBack: {},
        onSaveFeedback: {},
        onApplyNewVersion: {}
    )
}
#endif
