//
//  InsightSOPTacticsAdjustView.swift
//  mylifeos
//
//  调整打法 — 设计稿 473pt 基准；底图与面板透明度对齐认知主页（InsightPanelChrome）。
//

import SwiftUI
import UIKit

// MARK: - Tokens

private enum STA {
    static let refW: CGFloat = 473
    static func s(_ width: CGFloat) -> CGFloat { max(width / refW, 0.82) }

    static let pageBg = InsightPanelChrome.overlayPageBackground
    static let ink = Color(red: 0.12, green: 0.16, blue: 0.24)
    static let inkSoft = Color(red: 0.38, green: 0.44, blue: 0.52)
    static let primary = Color(red: 0.23, green: 0.47, blue: 0.96)
    static let primaryDeep = Color(red: 0.15, green: 0.36, blue: 0.86)
    static let judgmentBg = Color(red: 0.90, green: 0.95, blue: 1.0)
    static let judgmentStroke = Color(red: 0.82, green: 0.90, blue: 0.98)
    static let officerBg = Color(red: 0.94, green: 0.97, blue: 1.0)
    static let officerStroke = Color(red: 0.82, green: 0.90, blue: 0.98)
    static let highlightBg = Color(red: 1.0, green: 0.97, blue: 0.88)
    static let highlightStroke = Color(red: 0.98, green: 0.90, blue: 0.62)

    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }
    static func font(_ design: CGFloat, scale: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: design * scale, weight: weight)
    }

    static func haptic() {
        let g = UIImpactFeedbackGenerator(style: .heavy)
        g.prepare()
        g.impactOccurred(intensity: 1.0)
    }
}

private struct STAPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.76), value: configuration.isPressed)
    }
}

// MARK: - Content

private struct TacticsChangeRow: Identifiable {
    let id = UUID()
    let tag: String
    let tagFg: Color
    let tagBg: Color
    let text: String
}

private struct TacticsAdjustContent {
    let troubleTitle: String
    let judgmentLine: String
    let frictionBullets: [String]
    let officerVerdict: String
    let changeRows: [TacticsChangeRow]
    let newTacticSteps: [String]
    let newHighlight: String
    let todayAction: String
    let completionStandard: String
    let estimatedMinutes: Int
    let sopStepPayloads: [String]

    static func build(state: TacticsAdjustmentApplicationViewState) -> TacticsAdjustContent {
        let name = state.troubleName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
            ? state.troubleName.trimmingCharacters(in: .whitespacesAndNewlines)
            : "害怕被评价"
        let oldB = state.oldBelief.trimmingCharacters(in: .whitespacesAndNewlines)
        let newB = state.newBelief.trimmingCharacters(in: .whitespacesAndNewlines)
        let insight = state.insight.trimmingCharacters(in: .whitespacesAndNewlines)

        let meetingTheme = name.contains("会议") || name.contains("发言") || name.contains("评价")
        let stuckKey = meetingTheme ? "会议上说出真实想法" : "推进「\(name)」的关键一步"

        let emotionLine = emotionTrend(from: state.statusLine, progress: state.progress)
        let stuckCount = max(1, state.processLogs.filter { $0.title.contains("卡住") || $0.detail.contains("卡住") || !$0.isCompleted }.prefix(5).count)
        let friction: [String] = [
            "连续\(min(3, stuckCount + 2))次卡在「\(stuckKey)」",
            "执行反馈：行动偏难 / 场景压力偏高",
            "情绪变化：\(emotionLine)，下降不明显",
        ]

        let verdict: String
        if !insight.isEmpty {
            verdict = insight.hasPrefix("问题") || insight.hasPrefix("核心") ? insight : "问题不在「\(name)」本身，而是\(insight)"
        } else if meetingTheme {
            verdict = "问题不在「表达」本身，而是从低风险练习直接跳到会议场景，跨度太大。这是打法不匹配，不是执行差。"
        } else {
            verdict = "问题不在「\(name)」本身，而是当前打法与真实场景跨度太大。这是打法不匹配，不是执行差。"
        }

        let keepText = newB.isEmpty ? "表达不完美 ≠ 我没有价值" : newB
        let adjustText = meetingTheme ? "会议表达难度" : "当前场景难度"
        let addText = meetingTheme ? "低风险过渡练习" : "更小步验证练习"
        let reduceText = "完成标准，先以「说出口」为准"

        let steps: [String]
        let projectedSOP = state.sopSteps.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        if projectedSOP.count >= 2 {
            steps = Array(projectedSOP.prefix(4))
        } else if meetingTheme {
            steps = [
                "写下你想说的话",
                "先对熟人说出口",
                "记录情绪变化",
                "再进入会议表达",
            ]
        } else {
            steps = [
                "写下今天最小一步",
                "先对熟人说出口",
                "记录情绪变化",
                "回到真实场景再试",
            ]
        }

        let highlight = meetingTheme ? "本次新增：向熟人先说出口" : "本次新增：\(steps.dropFirst().first ?? "先对熟人说出口")"
        let today = steps.dropFirst().first ?? steps.first ?? "对熟人说一句真实想法"
        let payloads = steps.enumerated().map { idx, title in
            let mins = idx == 0 ? 5 : (idx == steps.count - 1 ? 10 : 8)
            return "\(title)（\(mins)min）"
        }

        return TacticsAdjustContent(
            troubleTitle: name,
            judgmentLine: "当前判断：原打法需要校准",
            frictionBullets: friction,
            officerVerdict: verdict,
            changeRows: [
                .init(tag: "保留", tagFg: Color(red: 0.18, green: 0.62, blue: 0.38), tagBg: Color(red: 0.88, green: 0.97, blue: 0.90), text: keepText),
                .init(tag: "调整", tagFg: STA.primary, tagBg: Color(red: 0.90, green: 0.95, blue: 1.0), text: adjustText),
                .init(tag: "新增", tagFg: Color(red: 0.55, green: 0.32, blue: 0.82), tagBg: Color(red: 0.95, green: 0.93, blue: 1.0), text: addText),
                .init(tag: "降低", tagFg: Color(red: 0.85, green: 0.52, blue: 0.12), tagBg: Color(red: 1.0, green: 0.97, blue: 0.88), text: reduceText),
            ],
            newTacticSteps: steps,
            newHighlight: highlight,
            todayAction: today.contains("熟人") ? "对熟人说一句真实想法" : today,
            completionStandard: "只要说出口，就算完成",
            estimatedMinutes: 2,
            sopStepPayloads: payloads
        )
    }

    private static func emotionTrend(from statusLine: String, progress: Double) -> String {
        let nums = statusLine.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
        if nums.count >= 3 {
            return "\(nums[0]) → \(nums[1]) → \(nums[2])"
        }
        if nums.count >= 2 {
            return "\(nums[0]) → \(nums[1])"
        }
        let before = min(100, max(30, Int(((1 - progress) * 60 + 40).rounded())))
        let mid = max(10, before - 6)
        let after = max(10, mid - 2)
        return "\(before) → \(mid) → \(after)"
    }
}

// MARK: - Main view

struct InsightSOPTacticsAdjustView: View {
    @ObservedObject private var applicationIntent: ApplicationIntentRouter
    let scale: CGFloat
    let monsterId: String
    let onBack: () -> Void
    let onAdoptNewTactics: () -> Void
    let onReadjust: () -> Void
    @State private var isWorking = false
    @State private var safeErrorMessage: String?

    init(
        scale: CGFloat,
        applicationIntent: ApplicationIntentRouter,
        monsterId: String,
        onBack: @escaping () -> Void,
        onAdoptNewTactics: @escaping () -> Void,
        onReadjust: @escaping () -> Void
    ) {
        self.scale = scale
        self._applicationIntent = ObservedObject(wrappedValue: applicationIntent)
        self.monsterId = monsterId
        self.onBack = onBack
        self.onAdoptNewTactics = onAdoptNewTactics
        self.onReadjust = onReadjust
    }

    private var content: TacticsAdjustContent {
        _ = applicationIntent.cognitionTacticsRevision
        return TacticsAdjustContent.build(
            state: applicationIntent.tacticsAdjustmentViewState(monsterID: monsterId)
        )
    }

    var body: some View {
        let s = scale
        let bottomPad = GamePageLayout.insightMainListBottomInset() + STA.pt(88, scale: s)

        ZStack(alignment: .top) {
            InsightPanelChrome.FullPageBackground(assetName: STA.pageBg)
                .ignoresSafeArea()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: STA.pt(12, scale: s)) {
                    topBar(scale: s)
                    judgmentPill(scale: s)
                    card1(scale: s)
                    card2(scale: s)
                    card3(scale: s)
                    card4(scale: s)
                    card5(scale: s)
                    bottomActions(scale: s)
                }
                .padding(.horizontal, STA.pt(14, scale: s))
                .padding(.top, AppSafeAreaInset.keyWindowTop() + STA.pt(4, scale: s))
                .padding(.bottom, bottomPad)
            }
            .scrollContentBackground(.hidden)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            NotificationCenter.default.post(name: .insightOverlayModeChanged, object: true)
        }
        .onDisappear {
            NotificationCenter.default.post(name: .insightOverlayModeChanged, object: false)
        }
        .alert("操作未完成", isPresented: Binding(
            get: { safeErrorMessage != nil },
            set: { if !$0 { safeErrorMessage = nil } }
        )) {
            Button("好的", role: .cancel) { safeErrorMessage = nil }
        } message: {
            Text(safeErrorMessage ?? "")
        }
    }

    // MARK: - Chrome

    private func topBar(scale s: CGFloat) -> some View {
        HStack(spacing: STA.pt(8, scale: s)) {
            circleIconButton(systemName: "chevron.left", scale: s, action: onBack)
            Spacer(minLength: 0)
            Text("调整打法 · \(content.troubleTitle)")
                .font(STA.font(17, scale: s, weight: .heavy))
                .foregroundStyle(STA.ink)
                .lineLimit(2)
                .minimumScaleFactor(0.78)
                .multilineTextAlignment(.center)
            Spacer(minLength: 0)
            HStack(spacing: STA.pt(8, scale: s)) {
                circleIconButton(systemName: "clock.arrow.circlepath", scale: s) { STA.haptic() }
                circleIconButton(systemName: "square.and.arrow.up", scale: s) { STA.haptic() }
            }
        }
    }

    private func circleIconButton(systemName: String, scale s: CGFloat, action: @escaping () -> Void) -> some View {
        Button {
            STA.haptic()
            action()
        } label: {
            Image(systemName: systemName)
                .font(STA.font(16, scale: s, weight: .bold))
                .foregroundStyle(STA.inkSoft)
                .frame(width: STA.pt(40, scale: s), height: STA.pt(40, scale: s))
                .background(Circle().fill(InsightPanelChrome.pillFill))
                .shadow(color: .black.opacity(0.08), radius: STA.pt(4, scale: s), y: STA.pt(2, scale: s))
        }
        .buttonStyle(STAPressStyle())
    }

    private func judgmentPill(scale s: CGFloat) -> some View {
        Text(content.judgmentLine)
            .font(STA.font(14, scale: s, weight: .semibold))
            .foregroundStyle(STA.primary)
            .padding(.horizontal, STA.pt(14, scale: s))
            .padding(.vertical, STA.pt(8, scale: s))
            .frame(maxWidth: .infinity)
            .background(
                Capsule()
                    .fill(STA.judgmentBg)
                    .overlay(Capsule().stroke(STA.judgmentStroke, lineWidth: 1))
            )
    }

    // MARK: - Cards

    private func card1(scale s: CGFloat) -> some View {
        tacticsCard(scale: s) {
            sectionHeader(scale: s, emoji: "⚠️", title: "1. 当前哪里不顺？")
            VStack(alignment: .leading, spacing: STA.pt(8, scale: s)) {
                ForEach(content.frictionBullets, id: \.self) { line in
                    bulletRow(scale: s, text: line)
                }
            }
        }
    }

    private func card2(scale s: CGFloat) -> some View {
        tacticsCard(scale: s) {
            sectionHeader(scale: s, emoji: "🧠", title: "2. 真正原因是什么？")
            HStack(alignment: .top, spacing: STA.pt(10, scale: s)) {
                ZStack {
                    Circle()
                        .fill(STA.primary.opacity(0.12))
                        .frame(width: STA.pt(36, scale: s), height: STA.pt(36, scale: s))
                    Image(systemName: "shield.lefthalf.filled")
                        .font(STA.font(16, scale: s, weight: .semibold))
                        .foregroundStyle(STA.primary)
                }
                VStack(alignment: .leading, spacing: STA.pt(6, scale: s)) {
                    Text("战报官判断")
                        .font(STA.font(13, scale: s, weight: .heavy))
                        .foregroundStyle(STA.primary)
                    Text(content.officerVerdict)
                        .font(STA.font(14, scale: s, weight: .semibold))
                        .foregroundStyle(STA.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(STA.pt(12, scale: s))
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: STA.pt(12, scale: s), style: .continuous)
                    .fill(STA.officerBg)
                    .overlay(
                        RoundedRectangle(cornerRadius: STA.pt(12, scale: s), style: .continuous)
                            .stroke(STA.officerStroke, lineWidth: 1)
                    )
            )
        }
    }

    private func card3(scale s: CGFloat) -> some View {
        tacticsCard(scale: s) {
            sectionHeader(scale: s, emoji: "🧭", title: "3. 原打法哪里需要改？")
            VStack(spacing: STA.pt(8, scale: s)) {
                ForEach(content.changeRows) { row in
                    changeRow(scale: s, row: row)
                }
            }
        }
    }

    private func card4(scale s: CGFloat) -> some View {
        tacticsCard(scale: s) {
            sectionHeader(scale: s, emoji: "🎯", title: "4. 新打法是什么？")
            HStack(alignment: .top, spacing: STA.pt(10, scale: s)) {
                VStack(alignment: .leading, spacing: STA.pt(8, scale: s)) {
                    ForEach(Array(content.newTacticSteps.enumerated()), id: \.offset) { idx, step in
                        HStack(alignment: .top, spacing: STA.pt(8, scale: s)) {
                            Text("\(idx + 1)")
                                .font(STA.font(12, scale: s, weight: .heavy))
                                .foregroundStyle(.white)
                                .frame(width: STA.pt(22, scale: s), height: STA.pt(22, scale: s))
                                .background(Circle().fill(STA.primary))
                            Text(step)
                                .font(STA.font(14, scale: s, weight: .semibold))
                                .foregroundStyle(STA.ink)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                islandPathGraphic(scale: s, stepCount: content.newTacticSteps.count)
                    .frame(width: STA.pt(108, scale: s), height: STA.pt(108, scale: s))
            }

            HStack(spacing: STA.pt(6, scale: s)) {
                Image(systemName: "star.fill")
                    .font(STA.font(12, scale: s))
                    .foregroundStyle(Color(red: 0.95, green: 0.72, blue: 0.18))
                Text(content.newHighlight)
                    .font(STA.font(13, scale: s, weight: .heavy))
                    .foregroundStyle(Color(red: 0.72, green: 0.52, blue: 0.12))
            }
            .padding(.horizontal, STA.pt(10, scale: s))
            .padding(.vertical, STA.pt(8, scale: s))
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: STA.pt(10, scale: s), style: .continuous)
                    .fill(STA.highlightBg)
                    .overlay(
                        RoundedRectangle(cornerRadius: STA.pt(10, scale: s), style: .continuous)
                            .stroke(STA.highlightStroke, lineWidth: 1)
                    )
            )
        }
    }

    private func card5(scale s: CGFloat) -> some View {
        tacticsCard(scale: s) {
            sectionHeader(scale: s, emoji: "📋", title: "5. 下一步怎么继续推进？")
            VStack(alignment: .leading, spacing: STA.pt(10, scale: s)) {
                nextStepRow(scale: s, icon: "paperplane.fill", tint: STA.primary, title: "今日行动", value: content.todayAction)
                nextStepRow(scale: s, icon: "checkmark.circle.fill", tint: Color(red: 0.18, green: 0.62, blue: 0.38), title: "完成标准", value: content.completionStandard)
                nextStepRow(scale: s, icon: "clock.fill", tint: Color(red: 0.55, green: 0.58, blue: 0.64), title: "预计耗时", value: "\(content.estimatedMinutes) 分钟")
            }
        }
    }

    private func bottomActions(scale s: CGFloat) -> some View {
        HStack(spacing: STA.pt(10, scale: s)) {
            Button {
                STA.haptic()
                Task {
                    isWorking = true
                    defer { isWorking = false }
                    let result = await applicationIntent.confirmCognitionTactics(
                        monsterID: monsterId,
                        steps: content.sopStepPayloads,
                        highlight: content.newHighlight,
                        source: "InsightSOPTacticsAdjustView.adopt"
                    )
                    guard case .success = result else {
                        if case let .failure(failure) = result {
                            safeErrorMessage = applicationIntent.operationViewState.errorMessage ?? failure.userMessage
                        }
                        return
                    }
                    onAdoptNewTactics()
                }
            } label: {
                HStack(spacing: STA.pt(6, scale: s)) {
                    Image(systemName: "paperplane.fill")
                        .font(STA.font(14, scale: s, weight: .bold))
                    Text("采用新打法")
                        .font(STA.font(16, scale: s, weight: .heavy))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, STA.pt(14, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: STA.pt(14, scale: s), style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.35, green: 0.68, blue: 0.98), STA.primaryDeep],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
            }
            .buttonStyle(STAPressStyle())
            .disabled(isWorking)

            Button {
                STA.haptic()
                Task {
                    isWorking = true
                    defer { isWorking = false }
                    let result = await applicationIntent.resumeCognitionMonsterChat(
                        monsterID: monsterId,
                        source: "InsightSOPTacticsAdjustView.readjust"
                    )
                    guard case .success = result else {
                        if case let .failure(failure) = result {
                            safeErrorMessage = applicationIntent.operationViewState.errorMessage ?? failure.userMessage
                        }
                        return
                    }
                    onReadjust()
                }
            } label: {
                HStack(spacing: STA.pt(6, scale: s)) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(STA.font(14, scale: s, weight: .bold))
                    Text("重新调整")
                        .font(STA.font(16, scale: s, weight: .heavy))
                }
                .foregroundStyle(STA.primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, STA.pt(14, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: STA.pt(14, scale: s), style: .continuous)
                        .fill(InsightPanelChrome.mainFill)
                        .overlay(
                            RoundedRectangle(cornerRadius: STA.pt(14, scale: s), style: .continuous)
                                .stroke(STA.primary.opacity(0.45), lineWidth: 1.2)
                        )
                )
            }
            .buttonStyle(STAPressStyle())
            .disabled(isWorking)
        }
        .padding(.top, STA.pt(4, scale: s))
    }

    // MARK: - Primitives

    private func tacticsCard<Content: View>(scale s: CGFloat, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: STA.pt(12, scale: s)) {
            content()
        }
        .padding(STA.pt(14, scale: s))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(InsightPanelChrome.mainCardBackground(cornerRadius: STA.pt(16, scale: s), scale: s))
    }

    private func sectionHeader(scale s: CGFloat, emoji: String, title: String) -> some View {
        HStack(spacing: STA.pt(6, scale: s)) {
            Text(emoji)
                .font(STA.font(18, scale: s))
            Text(title)
                .font(STA.font(16, scale: s, weight: .heavy))
                .foregroundStyle(STA.ink)
        }
    }

    private func bulletRow(scale s: CGFloat, text: String) -> some View {
        HStack(alignment: .top, spacing: STA.pt(8, scale: s)) {
            Circle()
                .fill(STA.primary)
                .frame(width: STA.pt(6, scale: s), height: STA.pt(6, scale: s))
                .padding(.top, STA.pt(6, scale: s))
            Text(text)
                .font(STA.font(14, scale: s, weight: .semibold))
                .foregroundStyle(STA.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func changeRow(scale s: CGFloat, row: TacticsChangeRow) -> some View {
        HStack(alignment: .top, spacing: STA.pt(8, scale: s)) {
            Text(row.tag)
                .font(STA.font(11, scale: s, weight: .heavy))
                .foregroundStyle(row.tagFg)
                .padding(.horizontal, STA.pt(8, scale: s))
                .padding(.vertical, STA.pt(3, scale: s))
                .background(Capsule().fill(row.tagBg))
            Text(row.text)
                .font(STA.font(14, scale: s, weight: .semibold))
                .foregroundStyle(STA.ink)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    private func nextStepRow(scale s: CGFloat, icon: String, tint: Color, title: String, value: String) -> some View {
        HStack(alignment: .top, spacing: STA.pt(10, scale: s)) {
            Image(systemName: icon)
                .font(STA.font(14, scale: s, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: STA.pt(22, scale: s))
            VStack(alignment: .leading, spacing: STA.pt(2, scale: s)) {
                Text(title)
                    .font(STA.font(13, scale: s, weight: .bold))
                    .foregroundStyle(STA.inkSoft)
                Text(value)
                    .font(STA.font(15, scale: s, weight: .semibold))
                    .foregroundStyle(STA.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func islandPathGraphic(scale s: CGFloat, stepCount: Int) -> some View {
        let n = max(2, min(4, stepCount))
        return ZStack {
            RoundedRectangle(cornerRadius: STA.pt(14, scale: s), style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.55, green: 0.86, blue: 0.98),
                            Color(red: 0.78, green: 0.94, blue: 0.72),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            Path { path in
                path.move(to: CGPoint(x: 18, y: 78))
                path.addQuadCurve(to: CGPoint(x: 54, y: 42), control: CGPoint(x: 24, y: 48))
                path.addQuadCurve(to: CGPoint(x: 88, y: 28), control: CGPoint(x: 72, y: 24))
            }
            .stroke(Color.white.opacity(0.85), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [4, 4]))

            ForEach(0 ..< n, id: \.self) { idx in
                let positions: [CGPoint] = [
                    CGPoint(x: 18, y: 78),
                    CGPoint(x: 54, y: 42),
                    CGPoint(x: 88, y: 28),
                    CGPoint(x: 72, y: 62),
                ]
                let p = positions[min(idx, positions.count - 1)]
                Circle()
                    .fill(STA.primary)
                    .frame(width: 18, height: 18)
                    .overlay(
                        Text("\(idx + 1)")
                            .font(.system(size: 10, weight: .heavy))
                            .foregroundStyle(.white)
                    )
                    .position(p)
            }

            Image(systemName: "flag.fill")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Color(red: 0.95, green: 0.55, blue: 0.20))
                .position(x: 92, y: 22)
        }
        .clipShape(RoundedRectangle(cornerRadius: STA.pt(14, scale: s), style: .continuous))
    }

}
