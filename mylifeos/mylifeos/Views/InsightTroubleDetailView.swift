//
//  InsightTroubleDetailView.swift
//  mylifeos
//
//  烦恼作战档案 — 设计稿 473pt 基准一比一（底图 tmp_ 1）
//

import SwiftUI
import UIKit
import AudioToolbox
import Combine

private typealias IOT = InsightPanelChrome.OverlayTypography

// MARK: - Tokens

private enum BA {
    static let refW: CGFloat = 473
    static func s(_ width: CGFloat) -> CGFloat { max(width / refW, 0.82) }

    static let ink = Color(red: 0.12, green: 0.16, blue: 0.24)
    static let inkSoft = Color(red: 0.38, green: 0.44, blue: 0.52)
    static let muted = Color(red: 0.55, green: 0.58, blue: 0.64)
    static let primary = Color(red: 0.23, green: 0.47, blue: 0.96)
    static let primaryDeep = Color(red: 0.15, green: 0.36, blue: 0.86)
    static let success = Color(red: 0.18, green: 0.62, blue: 0.38)
    static let pillBg = InsightPanelChrome.pillFill
    static let pageBg = InsightPanelChrome.overlayPageBackground
    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }
    static func font(_ size: CGFloat, scale: CGFloat, weight: Font.Weight = .regular) -> Font {
        InsightPanelChrome.OverlayTypography.font(size, scale: scale, weight: weight)
    }

    static func haptic() {
        let g = UIImpactFeedbackGenerator(style: .heavy)
        g.prepare()
        g.impactOccurred(intensity: 1.0)
    }
}

private struct BAPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.76), value: configuration.isPressed)
    }
}

// MARK: - Content

private struct BattleArchiveContent {
    let troubleTitle: String
    let filedDate: String
    let stageLabel: String
    let troubleName: String
    let statusText: String
    let triggers: String
    let coreStuck: String
    let oldThought: String
    let newThought: String
    let todayActionTitle: String
    let actionLine: String
    let actionDurationSeconds: Int
    let completionLine: String
    let nextAdvice: String

    static func parseDurationSeconds(from text: String) -> Int {
        let patterns: [(String, Int)] = [
            (#"(\d+)\s*秒"#, 1),
            (#"(\d+)\s*分钟"#, 60),
            (#"(\d+)\s*分"#, 60),
        ]
        for (pattern, multiplier) in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern),
                  let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
                  match.numberOfRanges > 1,
                  let range = Range(match.range(at: 1), in: text),
                  let value = Int(text[range]) else { continue }
            return max(5, value * multiplier)
        }
        return 30
    }

    static func build(monster: InsightTamingMonster?) -> BattleArchiveContent {
        let name = monster?.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
            ? monster!.name.trimmingCharacters(in: .whitespacesAndNewlines)
            : "害怕被评价"
        let wisdom = monster?.strategicBlueprint?.cognitionCard
        let oldB = (wisdom?.oldBelief ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let newB = (wisdom?.newBelief ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let insight = (wisdom?.insight ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

        let filed = Self.filedDateString(monster: monster)
        let stage = monster?.currentStageLabel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
            ? monster!.currentStageLabel
            : "执行中"
        let status = monster?.isPendingCase == true
            ? "待立案"
            : (stage.contains("执行") ? "⌛ 执行中" : "⌛ \(stage)")

        let triggers = Self.triggerText(monster: monster, title: name)
        let sopFirst = monster?.sopSteps.first?.content.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let actionLine = sopFirst.isEmpty
            ? "用30秒说出：「我不太确定，但我的初步想法是……」"
            : sopFirst

        return BattleArchiveContent(
            troubleTitle: name,
            filedDate: filed,
            stageLabel: stage,
            troubleName: name.contains("会议") || name.contains("发言") || name.contains("评价")
                ? "害怕在会议上发言"
                : name,
            statusText: status,
            triggers: triggers,
            coreStuck: insight.isEmpty
                ? "你害怕的不是发言，而是把「别人不同意」理解成「我不够好」。"
                : (insight.hasPrefix("核心") ? insight : "核心卡点：\(insight)"),
            oldThought: oldB.isEmpty ? "如果我说错，别人会觉得我很差。" : oldB,
            newThought: newB.isEmpty ? "表达不完美，不等于我没有价值。" : newB,
            todayActionTitle: sopFirst.isEmpty
                ? "说出一句不完美的想法"
                : String(sopFirst.prefix(24)),
            actionLine: actionLine,
            actionDurationSeconds: Self.parseDurationSeconds(from: actionLine),
            completionLine: "只要说出口，就算完成",
            nextAdvice: "继续执行当前行动，难度适中。"
        )
    }

    private static func filedDateString(monster: InsightTamingMonster?) -> String {
        if let rev = monster?.versionHistory.revisions.first {
            let f = DateFormatter()
            f.dateFormat = "yyyy.MM.dd"
            return f.string(from: Date(timeIntervalSince1970: rev.createdAt))
        }
        let f = DateFormatter()
        f.dateFormat = "yyyy.MM.dd"
        return f.string(from: Date())
    }

    private static func triggerText(monster: InsightTamingMonster?, title: String) -> String {
        if title.contains("会议") || title.contains("发言") || title.contains("评价") {
            return "准备发言、被领导提问、需要表达不同意见"
        }
        if title.contains("启动") || title.contains("拖延") {
            return "坐到桌前、打开任务清单、需要开始第一步"
        }
        if let goal = monster?.strategicBlueprint?.mainGoal.trimmingCharacters(in: .whitespacesAndNewlines), !goal.isEmpty {
            return String(goal.prefix(48))
        }
        return "高压场景、被他人评价、需要当众表达"
    }
}

private struct BattleArchiveCountdownPayload: Identifiable {
    let id = UUID()
    let actionTitle: String
    let actionLine: String
    let totalSeconds: Int
}

private struct InsightBattleArchiveCountdownView: View {
    let scale: CGFloat
    let actionTitle: String
    let actionLine: String
    let totalSeconds: Int
    let onClose: () -> Void
    let onFinished: () -> Void

    @State private var remaining: Int
    @State private var firedFinish = false

    init(
        scale: CGFloat,
        actionTitle: String,
        actionLine: String,
        totalSeconds: Int,
        onClose: @escaping () -> Void,
        onFinished: @escaping () -> Void
    ) {
        self.scale = scale
        self.actionTitle = actionTitle
        self.actionLine = actionLine
        self.totalSeconds = totalSeconds
        self.onClose = onClose
        self.onFinished = onFinished
        _remaining = State(initialValue: max(1, totalSeconds))
    }

    var body: some View {
        ZStack {
            InsightPanelChrome.FullPageBackground(assetName: BA.pageBg)
                .ignoresSafeArea()

            VStack(spacing: BA.pt(18, scale: scale)) {
                HStack {
                    Button {
                        BA.haptic()
                        onClose()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(BA.font(IOT.navIcon, scale: scale, weight: .bold))
                            .foregroundStyle(BA.inkSoft)
                            .frame(width: BA.pt(40, scale: scale), height: BA.pt(40, scale: scale))
                            .background(Circle().fill(Color.white.opacity(0.94)))
                    }
                    .buttonStyle(BAPressStyle())
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, BA.pt(16, scale: scale))
                .padding(.top, AppSafeAreaInset.keyWindowTop() + BA.pt(6, scale: scale))

                Text("一键行动")
                    .font(BA.font(IOT.woodPlankTitle, scale: scale, weight: .heavy))
                    .foregroundStyle(BA.ink)

                Text(actionTitle)
                    .font(BA.font(IOT.sectionTitle, scale: scale, weight: .heavy))
                    .foregroundStyle(BA.ink)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, BA.pt(20, scale: scale))

                if shouldShowActionLine {
                    Text(actionLine)
                        .font(BA.font(IOT.body, scale: scale, weight: .semibold))
                        .foregroundStyle(BA.inkSoft)
                        .multilineTextAlignment(.center)
                        .lineSpacing(BA.pt(4, scale: scale))
                        .padding(.horizontal, BA.pt(24, scale: scale))
                }

                ZStack {
                    Circle()
                        .stroke(BA.primary.opacity(0.14), lineWidth: BA.pt(10, scale: scale))
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(
                            LinearGradient(
                                colors: [Color(red: 0.35, green: 0.68, blue: 0.98), BA.primaryDeep],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            style: StrokeStyle(lineWidth: BA.pt(10, scale: scale), lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                    Text(timeLabel)
                        .font(.system(size: BA.pt(44, scale: scale), weight: .heavy, design: .rounded))
                        .foregroundStyle(BA.primaryDeep)
                        .monospacedDigit()
                }
                .frame(width: BA.pt(180, scale: scale), height: BA.pt(180, scale: scale))
                .padding(.top, BA.pt(8, scale: scale))

                Text(totalSeconds < 60 ? "专注 \(totalSeconds) 秒，说完即完成" : "倒计时结束后自动记录完成")
                    .font(BA.font(IOT.bodySecondary, scale: scale, weight: .semibold))
                    .foregroundStyle(BA.muted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, BA.pt(28, scale: scale))

                Spacer(minLength: 0)
            }
        }
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in
            guard !firedFinish else { return }
            if remaining <= 1 {
                firedFinish = true
                remaining = 0
                BA.haptic()
                AudioServicesPlaySystemSound(1104)
                onFinished()
                return
            }
            remaining -= 1
        }
    }

    private var progress: CGFloat {
        let total = CGFloat(max(1, totalSeconds))
        return CGFloat(max(0, remaining)) / total
    }

    private var shouldShowActionLine: Bool {
        let line = actionLine.trimmingCharacters(in: .whitespacesAndNewlines)
        let title = actionTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        return !line.isEmpty && line != title
    }

    private var timeLabel: String {
        if totalSeconds < 60 {
            return String(format: "%02d", max(0, remaining))
        }
        let sec = max(0, remaining)
        return String(format: "%02d:%02d", sec / 60, sec % 60)
    }
}

// MARK: - Main view

struct InsightTroubleDetailView: View {
    let scale: CGFloat
    @Environment(\.applicationIntent) private var applicationIntent
    @ObservedObject var cognition: ApplicationCognitionIntentBoundary
    let monsterId: String
    let onBack: () -> Void
    let onAdjustAction: () -> Void
    let onViewGrowthRecord: () -> Void

    @State private var countdownPayload: BattleArchiveCountdownPayload?

    private var monster: InsightTamingMonster? {
        cognition.tamingMonsters.first(where: { $0.id == monsterId })
    }

    private var content: BattleArchiveContent {
        BattleArchiveContent.build(monster: monster)
    }

    private var isQuickActionDone: Bool {
        cognition.isBattleArchiveQuickActionDone(monsterId: monsterId, actionLine: content.actionLine)
    }

    var body: some View {
        let s = scale
        let bottomPad = GamePageLayout.insightMainListBottomInset() + 20 * s

        ZStack(alignment: .top) {
            InsightPanelChrome.FullPageBackground(assetName: BA.pageBg)
                .ignoresSafeArea()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: BA.pt(12, scale: s)) {
                    topBar(scale: s)
                    metaPill(scale: s)
                    card1(scale: s)
                    card2(scale: s)
                    card3(scale: s)
                    card4TodayAction(scale: s)
                    footerActionButtons(scale: s)
                }
                .padding(.horizontal, BA.pt(14, scale: s))
                .padding(.top, AppSafeAreaInset.keyWindowTop() + BA.pt(4, scale: s))
                .padding(.bottom, bottomPad)
            }
            .scrollContentBackground(.hidden)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .fullScreenCover(item: $countdownPayload) { payload in
            InsightBattleArchiveCountdownView(
                scale: scale,
                actionTitle: payload.actionTitle,
                actionLine: payload.actionLine,
                totalSeconds: payload.totalSeconds,
                onClose: { countdownPayload = nil },
                onFinished: {
                    cognition.markBattleArchiveQuickActionDone(
                        monsterId: monsterId,
                        actionTitle: payload.actionTitle,
                        actionLine: payload.actionLine,
                        durationSeconds: payload.totalSeconds
                    )
                    countdownPayload = nil
                }
            )
        }
    }

    // MARK: - Chrome

    private func topBar(scale s: CGFloat) -> some View {
        HStack(spacing: BA.pt(8, scale: s)) {
            circleIconButton(systemName: "chevron.left", scale: s, action: onBack)
            Spacer(minLength: 0)
            Text("\(content.troubleTitle) · 作战档案")
                .font(BA.font(IOT.woodPlankTitle, scale: s, weight: .heavy))
                .foregroundStyle(BA.ink)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
                .multilineTextAlignment(.center)
            Spacer(minLength: 0)
            HStack(spacing: BA.pt(8, scale: s)) {
                circleIconButton(systemName: "list.bullet", scale: s) { BA.haptic() }
                circleIconButton(systemName: "square.and.arrow.up", scale: s) { BA.haptic() }
            }
        }
    }

    private func circleIconButton(systemName: String, scale s: CGFloat, action: @escaping () -> Void) -> some View {
        Button {
            BA.haptic()
            action()
        } label: {
            Image(systemName: systemName)
                .font(BA.font(IOT.navIcon, scale: s, weight: .bold))
                .foregroundStyle(BA.inkSoft)
                .frame(width: BA.pt(40, scale: s), height: BA.pt(40, scale: s))
                .background(Circle().fill(Color.white.opacity(0.94)))
                .shadow(color: .black.opacity(0.08), radius: BA.pt(4, scale: s), y: BA.pt(2, scale: s))
        }
        .buttonStyle(BAPressStyle())
    }

    private func metaPill(scale s: CGFloat) -> some View {
        Text("立案：\(content.filedDate)  |  当前阶段：⌛ \(content.stageLabel)")
            .font(BA.font(IOT.caption, scale: s, weight: .semibold))
            .foregroundStyle(BA.inkSoft)
            .padding(.horizontal, BA.pt(14, scale: s))
            .padding(.vertical, BA.pt(8, scale: s))
            .frame(maxWidth: .infinity)
            .background(
                Capsule()
                    .fill(BA.pillBg)
                    .overlay(Capsule().stroke(Color.white.opacity(0.9), lineWidth: 1))
            )
            .shadow(color: .black.opacity(0.06), radius: BA.pt(6, scale: s), y: BA.pt(2, scale: s))
    }

    // MARK: - Card 1

    private func card1(scale s: CGFloat) -> some View {
        archiveCard(scale: s) {
            sectionHeader(scale: s, emoji: "🐉", title: "1. 这次烦恼是什么？")
            VStack(spacing: 0) {
                infoInlineRow(scale: s, label: "烦恼名称", value: content.troubleName)
                divider(s)
                infoInlineRow(scale: s, label: "当前状态", value: content.statusText)
                divider(s)
                infoInlineRow(scale: s, label: "触发场景", value: content.triggers, valueMultiline: true)
            }
            .padding(.horizontal, BA.pt(12, scale: s))
            .padding(.vertical, BA.pt(4, scale: s))
            .background(innerPanel(cornerRadius: BA.pt(12, scale: s)))
        }
    }

    // MARK: - Card 2

    private func card2(scale s: CGFloat) -> some View {
        archiveCard(scale: s) {
            sectionHeader(scale: s, emoji: "🧠", title: "2. 你真正卡在哪？")
            HStack(alignment: .top, spacing: BA.pt(10, scale: s)) {
                ZStack {
                    Circle()
                        .fill(BA.primary.opacity(0.12))
                        .frame(width: BA.pt(36, scale: s), height: BA.pt(36, scale: s))
                    Image(systemName: "star.fill")
                        .font(BA.font(IOT.statValue, scale: s, weight: .semibold))
                        .foregroundStyle(BA.primary)
                }
                Text(content.coreStuck.hasPrefix("核心") ? content.coreStuck : "核心卡点：\(content.coreStuck)")
                    .font(BA.font(IOT.body, scale: s, weight: .semibold))
                    .foregroundStyle(BA.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(BA.pt(12, scale: s))
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(innerPanel(cornerRadius: BA.pt(12, scale: s)))
        }
    }

    // MARK: - Card 3

    private func card3(scale s: CGFloat) -> some View {
        archiveCard(scale: s) {
            sectionHeader(scale: s, emoji: "💡", title: "3. 今天怎么破局？")
            cognitionShiftBox(scale: s)
        }
    }

    // MARK: - Card 4 接下来要做什么

    private func card4TodayAction(scale s: CGFloat) -> some View {
        archiveCard(scale: s) {
            sectionHeader(scale: s, emoji: "🎯", title: "4. 接下来要做什么？")
            todayActionBox(scale: s)
        }
    }

    private func footerActionButtons(scale s: CGFloat) -> some View {
        HStack(spacing: BA.pt(10, scale: s)) {
            secondaryButton(scale: s, icon: "arrow.triangle.2.circlepath", title: "调整行动", action: onAdjustAction)
            secondaryButton(scale: s, icon: "doc.text", title: "查看成长记录", action: onViewGrowthRecord)
        }
        .padding(.top, BA.pt(4, scale: s))
    }

    private func cognitionShiftBox(scale s: CGFloat) -> some View {
        HStack(alignment: .center, spacing: BA.pt(8, scale: s)) {
            VStack(alignment: .leading, spacing: BA.pt(6, scale: s)) {
                pillLabel("原念头", fg: BA.muted, scale: s)
                Text(content.oldThought)
                    .font(BA.font(IOT.bodySecondary, scale: s, weight: .semibold))
                    .foregroundStyle(BA.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Image(systemName: "arrow.right")
                .font(BA.font(IOT.bodySecondary, scale: s, weight: .bold))
                .foregroundStyle(BA.primary)

            VStack(alignment: .leading, spacing: BA.pt(6, scale: s)) {
                pillLabel("新认知", fg: BA.success, scale: s)
                Text(content.newThought)
                    .font(BA.font(IOT.bodySecondary, scale: s, weight: .semibold))
                    .foregroundStyle(BA.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(BA.pt(12, scale: s))
        .background(innerPanel(cornerRadius: BA.pt(12, scale: s)))
    }

    private func todayActionBox(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: BA.pt(10, scale: s)) {
            Text(content.todayActionTitle)
                .font(BA.font(IOT.body, scale: s, weight: .heavy))
                .foregroundStyle(BA.ink)
                .fixedSize(horizontal: false, vertical: true)
            actionLine(scale: s, icon: "clock", text: content.actionLine)
            completionStandardRow(scale: s)
        }
        .padding(BA.pt(12, scale: s))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(innerPanel(cornerRadius: BA.pt(12, scale: s)))
    }

    private func actionLine(scale s: CGFloat, icon: String, text: String) -> some View {
        HStack(alignment: .top, spacing: BA.pt(8, scale: s)) {
            Image(systemName: icon == "clock" ? "clock.fill" : "checkmark.circle.fill")
                .font(BA.font(IOT.bodySecondary, scale: s, weight: .semibold))
                .foregroundStyle(icon == "clock" ? BA.primary : BA.success)
                .frame(width: BA.pt(18, scale: s))
            Text(text)
                .font(BA.font(IOT.bodySecondary, scale: s, weight: .semibold))
                .foregroundStyle(BA.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func completionStandardRow(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: BA.pt(10, scale: s)) {
            HStack(alignment: .top, spacing: BA.pt(8, scale: s)) {
                Image(systemName: "checkmark.circle.fill")
                    .font(BA.font(IOT.bodySecondary, scale: s, weight: .semibold))
                    .foregroundStyle(BA.success)
                    .frame(width: BA.pt(18, scale: s))
                Text("完成标准：\(content.completionLine)")
                    .font(BA.font(IOT.bodySecondary, scale: s, weight: .semibold))
                    .foregroundStyle(BA.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            HStack {
                Spacer(minLength: 0)
                quickActionButton(scale: s)
            }
        }
    }

    private func quickActionButton(scale s: CGFloat) -> some View {
        Button {
            guard !isQuickActionDone else { return }
            BA.haptic()
            countdownPayload = BattleArchiveCountdownPayload(
                actionTitle: content.todayActionTitle,
                actionLine: content.actionLine,
                totalSeconds: content.actionDurationSeconds
            )
        } label: {
            ZStack {
                HStack(spacing: BA.pt(5, scale: s)) {
                    Image(systemName: isQuickActionDone ? "checkmark.seal.fill" : "bolt.fill")
                        .font(BA.font(IOT.caption, scale: s, weight: .bold))
                    Text(isQuickActionDone ? "已完成" : "一键行动")
                        .font(BA.font(IOT.buttonPrimary, scale: s, weight: .heavy))
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, BA.pt(14, scale: s))
                .padding(.vertical, BA.pt(8, scale: s))
                .background(
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: isQuickActionDone
                                    ? [Color(red: 0.42, green: 0.78, blue: 0.52), BA.success]
                                    : [Color(red: 0.35, green: 0.68, blue: 0.98), BA.primaryDeep],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )

                if isQuickActionDone {
                    quickActionCompletedStamp(scale: s)
                }
            }
        }
        .buttonStyle(BAPressStyle())
        .disabled(isQuickActionDone)
        .fixedSize(horizontal: true, vertical: false)
    }

    private func quickActionCompletedStamp(scale s: CGFloat) -> some View {
        Text("完成")
            .font(BA.font(IOT.micro, scale: s, weight: .heavy))
            .foregroundStyle(Color(red: 0.86, green: 0.16, blue: 0.14))
            .padding(.horizontal, BA.pt(7, scale: s))
            .padding(.vertical, BA.pt(3, scale: s))
            .background(Color.white.opacity(0.92))
            .overlay(
                RoundedRectangle(cornerRadius: BA.pt(4, scale: s), style: .continuous)
                    .stroke(Color(red: 0.86, green: 0.16, blue: 0.14), lineWidth: 1.8)
            )
            .rotationEffect(.degrees(-16))
            .offset(x: BA.pt(18, scale: s), y: BA.pt(-14, scale: s))
            .shadow(color: .black.opacity(0.08), radius: 2 * s, y: 1 * s)
            .allowsHitTesting(false)
    }

    private func secondaryButton(scale s: CGFloat, icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button {
            BA.haptic()
            action()
        } label: {
            HStack(spacing: BA.pt(4, scale: s)) {
                Image(systemName: icon)
                    .font(BA.font(IOT.caption, scale: s, weight: .semibold))
                Text(title)
                    .font(BA.font(IOT.buttonSecondary, scale: s, weight: .heavy))
            }
            .foregroundStyle(BA.primary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, BA.pt(12, scale: s))
            .background(innerPanel(cornerRadius: BA.pt(12, scale: s)))
            .overlay(
                RoundedRectangle(cornerRadius: BA.pt(12, scale: s), style: .continuous)
                    .stroke(BA.primary.opacity(0.35), lineWidth: 1)
            )
        }
        .buttonStyle(BAPressStyle())
    }

    // MARK: - Primitives

    private func archiveCard<Content: View>(scale s: CGFloat, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: BA.pt(12, scale: s)) {
            content()
        }
        .padding(BA.pt(14, scale: s))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(InsightPanelChrome.mainCardBackground(cornerRadius: BA.pt(16, scale: s), scale: s))
    }

    private func innerPanel(cornerRadius: CGFloat) -> some View {
        InsightPanelChrome.innerPanelBackground(cornerRadius: cornerRadius)
    }

    private func sectionHeader(scale s: CGFloat, emoji: String, title: String) -> some View {
        HStack(spacing: BA.pt(6, scale: s)) {
            Text(emoji)
                .font(BA.font(IOT.sectionEmoji, scale: s))
            Text(title)
                .font(BA.font(IOT.sectionTitle, scale: s, weight: .heavy))
                .foregroundStyle(BA.ink)
        }
    }

    /// 标签与内容同一行，例如「烦恼名称  计划启动困难卡」
    private func infoInlineRow(
        scale s: CGFloat,
        label: String,
        value: String,
        valueMultiline: Bool = false
    ) -> some View {
        HStack(alignment: valueMultiline ? .top : .firstTextBaseline, spacing: BA.pt(10, scale: s)) {
            Text(label)
                .font(BA.font(IOT.rowLabel, scale: s, weight: .bold))
                .foregroundStyle(BA.muted)
                .fixedSize(horizontal: true, vertical: false)
            Text(value)
                .font(BA.font(IOT.body, scale: s, weight: .semibold))
                .foregroundStyle(BA.ink)
                .lineLimit(valueMultiline ? nil : 2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, BA.pt(9, scale: s))
    }

    private func divider(_ s: CGFloat) -> some View {
        Rectangle()
            .fill(Color.black.opacity(0.06))
            .frame(height: 1)
    }

    private func pillLabel(_ text: String, fg: Color, scale s: CGFloat) -> some View {
        Text(text)
            .font(BA.font(IOT.micro, scale: s, weight: .heavy))
            .foregroundStyle(fg)
            .padding(.horizontal, BA.pt(8, scale: s))
            .padding(.vertical, BA.pt(3, scale: s))
    }
}
