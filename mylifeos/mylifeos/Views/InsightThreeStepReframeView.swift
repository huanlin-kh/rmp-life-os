//
//  InsightThreeStepReframeView.swift
//  mylifeos
//
//  转念 · 三步修正念头 — 设计稿 473pt 基准一比一（不叠专属底图，沿用 GamePageContainer 认知 Tab 底图）
//

import SwiftUI
import UIKit

// MARK: - Tokens

private enum TS {
    static let refW: CGFloat = 473
    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }
    static func font(_ design: CGFloat, scale: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: design * scale, weight: weight)
    }

    static let ink = Color(red: 0.12, green: 0.16, blue: 0.24)
    static let inkSoft = Color(red: 0.38, green: 0.44, blue: 0.52)
    static let primary = Color(red: 0.23, green: 0.47, blue: 0.96)
    static let primaryDeep = Color(red: 0.15, green: 0.36, blue: 0.86)
    static let cardStroke = Color(red: 0.78, green: 0.88, blue: 0.96)
    static let barTrack = Color(red: 0.90, green: 0.93, blue: 0.96)
    static let anchorBg = Color(red: 1.0, green: 0.97, blue: 0.86)
    static let anchorStroke = Color(red: 0.92, green: 0.78, blue: 0.38)
    static let stagePillBg = Color.white.opacity(0.88)

    static func haptic() {
        let g = UIImpactFeedbackGenerator(style: .heavy)
        g.prepare()
        g.impactOccurred(intensity: 1.0)
    }
}

private struct TSPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.76), value: configuration.isPressed)
    }
}

// MARK: - Content

struct ThreeStepReframeDistortion: Equatable {
    let left: String
    let right: String
}

struct ThreeStepReframeContent: Equatable {
    let navSubtitle: String
    let automaticThought: String
    let emotionLabel: String
    let emotionIntensity: Int
    let distortions: [ThreeStepReframeDistortion]
    let reframedParagraph: String
    let cognitiveAnchor: String
}

enum ThreeStepReframeContentBuilder {
    static func build(cognition: ApplicationCognitionIntentBoundary, monsterId: String?) -> ThreeStepReframeContent {
        let monster = monsterId.flatMap { id in
            cognition.tamingMonsters.first(where: { $0.id == id })
        }
        let wisdom = monster?.strategicBlueprint?.cognitionCard

        var navSubtitle = "当前卡点"
        var autoThought = "如果我在会议上说错，别人会觉得我很差。"
        var reframed = "我不需要一次表达完美。我今天只需要把一个真实想法说出口。别人不同意，只代表观点不同，不代表我失败。"
        var anchor = "表达不完整 ≠ 我没有价值"
        var distortions = defaultDistortions(for: autoThought)

        if case .quick(let q) = cognition.lastBattleCard {
            let trouble = q.troubleName.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trouble.isEmpty { navSubtitle = shortTitle(trouble) }
            let old = q.oldBelief.trimmingCharacters(in: .whitespacesAndNewlines)
            if !old.isEmpty { autoThought = quoteWrap(old) }
            let neu = q.newPerspective.trimmingCharacters(in: .whitespacesAndNewlines)
            if !neu.isEmpty { reframed = formatReframedParagraph(neu) }
            let insight = q.oneLineInsight.trimmingCharacters(in: .whitespacesAndNewlines)
            if let a = q.cognitiveAnchor?.trimmingCharacters(in: .whitespacesAndNewlines), !a.isEmpty {
                anchor = anchorFromInsight(a, fallback: anchor)
            } else if !insight.isEmpty {
                anchor = anchorFromInsight(insight, fallback: distortions.last.map { "\($0.left) ≠ \($0.right)" } ?? anchor)
            }
            if let pairs = q.distortions, !pairs.isEmpty {
                distortions = pairs.map { ThreeStepReframeDistortion(left: $0.left, right: $0.right) }
            } else {
                distortions = distortionsFromBelief(old: old, new: neu, insight: insight)
            }
        } else if case .deep(let d) = cognition.lastBattleCard {
            let trouble = d.troubleName.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trouble.isEmpty { navSubtitle = shortTitle(trouble) }
            if let p = d.analysisPatterns.first, !p.isEmpty {
                autoThought = quoteWrap(p)
            }
            reframed = quoteWrap(d.coreInsight.isEmpty ? d.couragePrompt : d.coreInsight)
            distortions = d.analysisPatterns.prefix(3).map { line in
                splitDistortionLine(line) ?? ThreeStepReframeDistortion(left: line, right: "需要分开看")
            }
            if distortions.count < 3 { distortions = defaultDistortions(for: autoThought) }
        } else {
            let name = monster?.name.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !name.isEmpty { navSubtitle = shortTitle(name) }
            let oldB = (wisdom?.oldBelief ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let newB = (wisdom?.newBelief ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let insight = (wisdom?.insight ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if !oldB.isEmpty { autoThought = quoteWrap(oldB) }
            if !newB.isEmpty { reframed = quoteWrap(newB) }
            if !insight.isEmpty { anchor = anchorFromInsight(insight, fallback: anchor) }
            distortions = distortionsFromBelief(old: oldB, new: newB, insight: insight)
        }

        var (emoLabel, emoIntensity) = emotionFrom(monster: monster)
        if case .quick(let q) = cognition.lastBattleCard {
            if let label = q.emotionLabel?.trimmingCharacters(in: .whitespacesAndNewlines), !label.isEmpty {
                emoLabel = label
            }
            if let v = q.emotionIntensity { emoIntensity = min(100, max(0, v)) }
        }

        return ThreeStepReframeContent(
            navSubtitle: navSubtitle,
            automaticThought: autoThought,
            emotionLabel: emoLabel,
            emotionIntensity: emoIntensity,
            distortions: Array(distortions.prefix(3)),
            reframedParagraph: reframed,
            cognitiveAnchor: anchor
        )
    }

    private static func shortTitle(_ raw: String) -> String {
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.count <= 10 { return t }
        if t.contains("评价") || t.contains("发言") || t.contains("会议") { return "害怕被评价" }
        if t.contains("薪") || t.contains("谈判") { return "提薪开口难" }
        if t.contains("拖延") || t.contains("启动") { return "行动启动难" }
        return String(t.prefix(8))
    }

    private static func quoteWrap(_ text: String) -> String {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.hasPrefix("「") || t.hasPrefix("\"") || t.hasPrefix("“") { return t }
        return "「\(t)」"
    }

    /// 第 3 步：设计稿为开引号 + 多句换行展示
    private static func formatReframedParagraph(_ text: String) -> String {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.isEmpty { return t }
        let stripped = t
            .replacingOccurrences(of: "「", with: "")
            .replacingOccurrences(of: "」", with: "")
            .replacingOccurrences(of: "\"", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let parts = stripped
            .split(whereSeparator: { $0 == "。" || $0 == "；" || $0 == ";" })
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        if parts.count <= 1 {
            return quoteWrap(stripped)
        }
        let lines = parts.map { $0.hasSuffix("。") ? $0 : "\($0)。" }
        return "「\(lines.joined(separator: "\n"))」"
    }

    private static func defaultDistortions(for belief: String) -> [ThreeStepReframeDistortion] {
        if belief.contains("会议") || belief.contains("说错") || belief.contains("评价") {
            return [
                ThreeStepReframeDistortion(left: "说错一句话", right: "整个人很差"),
                ThreeStepReframeDistortion(left: "别人不同意", right: "别人在否定你这个人"),
                ThreeStepReframeDistortion(left: "表达不完整", right: "你没有价值"),
            ]
        }
        return [
            ThreeStepReframeDistortion(left: "一次挫折", right: "整个人失败"),
            ThreeStepReframeDistortion(left: "别人质疑", right: "否定你这个人"),
            ThreeStepReframeDistortion(left: "做得不完美", right: "你没有价值"),
        ]
    }

    private static func distortionsFromBelief(old: String, new: String, insight: String) -> [ThreeStepReframeDistortion] {
        let merged = [old, new, insight].joined(separator: " ")
        var items = defaultDistortions(for: merged)
        let parts = insight
            .replacingOccurrences(of: "≠", with: "|")
            .split(whereSeparator: { $0 == ";" || $0 == "；" || $0 == "|" || $0 == "\n" })
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        for (i, part) in parts.prefix(3).enumerated() {
            if let d = splitDistortionLine(part) {
                items[i] = d
            }
        }
        return items
    }

    private static func splitDistortionLine(_ line: String) -> ThreeStepReframeDistortion? {
        let separators = ["≠", "!=", "不等于", "并非", "不代表"]
        for sep in separators {
            if let r = line.range(of: sep) {
                let left = line[..<r.lowerBound].trimmingCharacters(in: .whitespacesAndNewlines)
                let right = line[r.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines)
                if !left.isEmpty, !right.isEmpty {
                    return ThreeStepReframeDistortion(left: left, right: right)
                }
            }
        }
        return nil
    }

    private static func anchorFromInsight(_ insight: String, fallback: String) -> String {
        let t = insight.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.contains("≠") {
            let core = t
                .replacingOccurrences(of: "认知锚点：", with: "")
                .replacingOccurrences(of: "认知：", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return core.isEmpty ? fallback : core
        }
        if let d = splitDistortionLine(t) {
            return "\(d.left) ≠ \(d.right)"
        }
        return fallback
    }

    private static func emotionFrom(monster: InsightTamingMonster?) -> (String, Int) {
        guard let m = monster else { return ("😟 害怕 · 紧张", 78) }
        let line = m.statusLine
        let nums = line.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
        if let first = nums.first {
            return ("😟 害怕 · 紧张", min(100, max(0, first)))
        }
        let intensity = min(100, max(18, Int(((1 - m.progress) * 70 + 30).rounded())))
        return ("😟 害怕 · 紧张", intensity)
    }
}

// MARK: - Main view

struct InsightThreeStepReframeView: View {
    let scale: CGFloat
    @Environment(\.applicationIntent) private var applicationIntent
    @ObservedObject var cognition: ApplicationCognitionIntentBoundary
    var monsterId: String?
    let onBack: () -> Void
    var onGenerateActionCard: (() -> Void)?
    var onReReframe: (() -> Void)?

    @State private var didAttemptAutoFetch = false

    private var content: ThreeStepReframeContent {
        ThreeStepReframeContentBuilder.build(cognition: cognition, monsterId: monsterId)
    }

    private var canTapReReframe: Bool {
        !cognition.isBusy && (cognition.lastBattleCard != nil || cognition.canRequestQuickBattleCard)
    }

    var body: some View {
        let s = scale
        let bottomBarH = TS.pt(56, scale: s) + TS.pt(12, scale: s) + max(TS.pt(8, scale: s), AppSafeAreaInset.keyWindowBottom())

        ZStack(alignment: .top) {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    topBar(scale: s)
                        .padding(.top, AppSafeAreaInset.keyWindowTop() + TS.pt(4, scale: s))

                    stagePill(scale: s)
                        .padding(.top, TS.pt(10, scale: s))

                    stepBlock(
                        scale: s,
                        index: 1,
                        icon: "cloud.fill",
                        title: "1. 我现在脑子里的自动想法是什么？",
                        showDividerAbove: false
                    ) {
                        step1Card(scale: s)
                    }

                    dashedDivider(scale: s)
                        .padding(.vertical, TS.pt(14, scale: s))

                    stepBlock(
                        scale: s,
                        index: 2,
                        icon: "magnifyingglass",
                        title: "2. 这个想法哪里夸大、扭曲、过度推断？",
                        showDividerAbove: false
                    ) {
                        step2Card(scale: s)
                    }

                    dashedDivider(scale: s)
                        .padding(.vertical, TS.pt(14, scale: s))

                    stepBlock(
                        scale: s,
                        index: 3,
                        icon: "lightbulb.fill",
                        title: "3. 更接近事实的想法是什么？",
                        showDividerAbove: false
                    ) {
                        step3Card(scale: s)
                    }

                    Color.clear.frame(height: bottomBarH + TS.pt(8, scale: s))
                }
                .padding(.horizontal, TS.pt(14, scale: s))
            }
            .scrollContentBackground(.hidden)

            VStack {
                Spacer(minLength: 0)
                bottomActionBar(scale: s)
            }
            .ignoresSafeArea(edges: .bottom)

            if cognition.isBusy {
                Color.black.opacity(0.12)
                    .ignoresSafeArea()
                ProgressView("正在重新转念…")
                    .font(TS.font(15, scale: s, weight: .semibold))
                    .padding(TS.pt(22, scale: s))
                    .background(RoundedRectangle(cornerRadius: TS.pt(16, scale: s)).fill(Color.white.opacity(0.96)))
                    .shadow(color: .black.opacity(0.12), radius: TS.pt(12, scale: s), y: TS.pt(4, scale: s))
            }

            if let err = cognition.lastError?.trimmingCharacters(in: .whitespacesAndNewlines), !err.isEmpty, !cognition.isBusy {
                VStack {
                    Spacer()
                    Text(err)
                        .font(TS.font(12, scale: s, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, TS.pt(14, scale: s))
                        .padding(.vertical, TS.pt(10, scale: s))
                        .background(Capsule().fill(Color.red.opacity(0.88)))
                        .padding(.bottom, TS.pt(120, scale: s) + AppSafeAreaInset.keyWindowBottom())
                }
                .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .preferredColorScheme(.light)
        .task(id: monsterId) {
            guard !didAttemptAutoFetch else { return }
            didAttemptAutoFetch = true
            guard cognition.lastBattleCard == nil, cognition.canRequestQuickBattleCard else { return }
            _ = await cognition.requestQuickBattleCard()
        }
    }

    // MARK: - Chrome

    private func topBar(scale s: CGFloat) -> some View {
        HStack(spacing: TS.pt(8, scale: s)) {
            circleIconButton(systemName: "chevron.left", scale: s, action: onBack)
            Spacer(minLength: 0)
            Text("转念 · \(content.navSubtitle)")
                .font(TS.font(18, scale: s, weight: .heavy))
                .foregroundStyle(TS.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
            Spacer(minLength: 0)
            HStack(spacing: TS.pt(8, scale: s)) {
                circleIconButton(systemName: "clock.arrow.circlepath", scale: s) {
                    TS.haptic()
                    onReReframe?()
                }
                circleIconButton(systemName: "square.and.arrow.up", scale: s) { TS.haptic() }
            }
        }
    }

    private func stagePill(scale s: CGFloat) -> some View {
        Text("当前阶段：🧠 修正念头")
            .font(TS.font(13, scale: s, weight: .semibold))
            .foregroundStyle(TS.inkSoft)
            .padding(.horizontal, TS.pt(16, scale: s))
            .padding(.vertical, TS.pt(8, scale: s))
            .frame(maxWidth: .infinity)
            .background(
                Capsule()
                    .fill(TS.stagePillBg)
                    .overlay(Capsule().stroke(Color.white.opacity(0.95), lineWidth: 1))
            )
            .shadow(color: .black.opacity(0.06), radius: TS.pt(6, scale: s), y: TS.pt(2, scale: s))
    }

    private func circleIconButton(systemName: String, scale s: CGFloat, action: @escaping () -> Void) -> some View {
        Button {
            TS.haptic()
            action()
        } label: {
            Image(systemName: systemName)
                .font(TS.font(15, scale: s, weight: .bold))
                .foregroundStyle(TS.inkSoft)
                .frame(width: TS.pt(40, scale: s), height: TS.pt(40, scale: s))
                .background(Circle().fill(Color.white.opacity(0.94)))
                .shadow(color: .black.opacity(0.08), radius: TS.pt(4, scale: s), y: TS.pt(2, scale: s))
        }
        .buttonStyle(TSPressStyle())
    }

    // MARK: - Steps

    private func stepBlock<Card: View>(
        scale s: CGFloat,
        index: Int,
        icon: String,
        title: String,
        showDividerAbove: Bool,
        @ViewBuilder card: () -> Card
    ) -> some View {
        VStack(alignment: .leading, spacing: TS.pt(10, scale: s)) {
            HStack(spacing: TS.pt(8, scale: s)) {
                Image(systemName: icon)
                    .font(TS.font(14, scale: s, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: TS.pt(26, scale: s), height: TS.pt(26, scale: s))
                    .background(
                        Circle()
                            .fill(Color.white.opacity(0.35))
                            .overlay(Circle().stroke(Color.white.opacity(0.55), lineWidth: 1))
                    )
                Text(title)
                    .font(TS.font(15, scale: s, weight: .bold))
                    .foregroundStyle(TS.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            card()
        }
    }

    private func reframeCard<Content: View>(scale s: CGFloat, @ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(TS.pt(14, scale: s))
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: TS.pt(16, scale: s), style: .continuous)
                    .fill(Color.white.opacity(0.96))
                    .shadow(color: .black.opacity(0.08), radius: TS.pt(10, scale: s), y: TS.pt(4, scale: s))
            )
            .overlay(
                RoundedRectangle(cornerRadius: TS.pt(16, scale: s), style: .continuous)
                    .stroke(TS.cardStroke, lineWidth: 1)
            )
    }

    private func step1Card(scale s: CGFloat) -> some View {
        reframeCard(scale: s) {
            VStack(alignment: .leading, spacing: TS.pt(12, scale: s)) {
                Text(content.automaticThought)
                    .font(TS.font(16, scale: s, weight: .semibold))
                    .foregroundStyle(TS.ink)
                    .lineSpacing(TS.pt(3, scale: s))
                    .fixedSize(horizontal: false, vertical: true)

                Text("当前情绪：\(content.emotionLabel.hasPrefix("😟") ? content.emotionLabel : "😟 \(content.emotionLabel)")")
                    .font(TS.font(13, scale: s, weight: .semibold))
                    .foregroundStyle(TS.inkSoft)

                HStack(spacing: TS.pt(8, scale: s)) {
                    Text("情绪强度")
                        .font(TS.font(12, scale: s, weight: .medium))
                        .foregroundStyle(TS.inkSoft)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(TS.barTrack)
                                .frame(height: TS.pt(8, scale: s))
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [TS.primary, TS.primaryDeep],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(
                                    width: max(TS.pt(8, scale: s), geo.size.width * CGFloat(content.emotionIntensity) / 100),
                                    height: TS.pt(8, scale: s)
                                )
                        }
                    }
                    .frame(height: TS.pt(8, scale: s))
                    Text("\(content.emotionIntensity)")
                        .font(TS.font(14, scale: s, weight: .bold))
                        .foregroundStyle(TS.primary)
                        .frame(width: TS.pt(28, scale: s), alignment: .trailing)
                }
            }
        }
    }

    private func step2Card(scale s: CGFloat) -> some View {
        reframeCard(scale: s) {
            VStack(alignment: .leading, spacing: TS.pt(12, scale: s)) {
                ForEach(Array(content.distortions.enumerated()), id: \.offset) { idx, row in
                    distortionRow(scale: s, index: idx + 1, row: row)
                }
            }
        }
    }

    private func distortionRow(scale s: CGFloat, index: Int, row: ThreeStepReframeDistortion) -> some View {
        HStack(spacing: TS.pt(6, scale: s)) {
            Text(circledNumber(index))
                .font(TS.font(14, scale: s, weight: .bold))
                .foregroundStyle(TS.ink)
            Text(row.left)
                .font(TS.font(14, scale: s, weight: .semibold))
                .foregroundStyle(TS.ink)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
            Text("≠")
                .font(TS.font(15, scale: s, weight: .heavy))
                .foregroundStyle(TS.primary)
            Text(row.right)
                .font(TS.font(14, scale: s, weight: .semibold))
                .foregroundStyle(TS.ink)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
            Spacer(minLength: 0)
        }
    }

    private func step3Card(scale s: CGFloat) -> some View {
        reframeCard(scale: s) {
            VStack(alignment: .leading, spacing: TS.pt(12, scale: s)) {
                Text(content.reframedParagraph)
                    .font(TS.font(15, scale: s, weight: .semibold))
                    .foregroundStyle(TS.ink)
                    .lineSpacing(TS.pt(4, scale: s))
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: TS.pt(6, scale: s)) {
                    Image(systemName: "bolt.fill")
                        .font(TS.font(12, scale: s, weight: .bold))
                        .foregroundStyle(Color(red: 0.92, green: 0.68, blue: 0.12))
                    Text("认知锚点：\(content.cognitiveAnchor)")
                        .font(TS.font(13, scale: s, weight: .semibold))
                        .foregroundStyle(TS.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, TS.pt(12, scale: s))
                .padding(.vertical, TS.pt(10, scale: s))
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: TS.pt(12, scale: s), style: .continuous)
                        .fill(TS.anchorBg)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: TS.pt(12, scale: s), style: .continuous)
                        .stroke(TS.anchorStroke.opacity(0.45), lineWidth: 1)
                )
            }
        }
    }

    private func dashedDivider(scale s: CGFloat) -> some View {
        Line()
            .stroke(style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
            .foregroundStyle(TS.cardStroke.opacity(0.85))
            .frame(height: 1)
    }

    private struct Line: Shape {
        func path(in rect: CGRect) -> Path {
            var p = Path()
            p.move(to: CGPoint(x: 0, y: rect.midY))
            p.addLine(to: CGPoint(x: rect.width, y: rect.midY))
            return p
        }
    }

    // MARK: - Bottom bar

    private func bottomActionBar(scale s: CGFloat) -> some View {
        HStack(spacing: TS.pt(10, scale: s)) {
            Button {
                TS.haptic()
                Task {
                    if let mid = monsterId, !mid.isEmpty {
                        _ = await cognition.syncSOPToAction(monsterId: mid)
                    } else if await cognition.duplicateCurrentBattleCardToTamingRoster() {
                        onBack()
                    }
                    onGenerateActionCard?()
                }
            } label: {
                HStack(spacing: TS.pt(6, scale: s)) {
                    Image(systemName: "star.square.fill")
                        .font(TS.font(15, scale: s, weight: .semibold))
                    Text("生成行动卡")
                        .font(TS.font(15, scale: s, weight: .bold))
                }
                .foregroundStyle(TS.primary)
                .frame(maxWidth: .infinity)
                .frame(height: TS.pt(48, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: TS.pt(14, scale: s), style: .continuous)
                        .fill(Color.white.opacity(0.96))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: TS.pt(14, scale: s), style: .continuous)
                        .stroke(TS.primary, lineWidth: 1.5)
                )
            }
            .buttonStyle(TSPressStyle())

            Button {
                TS.haptic()
                onReReframe?()
            } label: {
                HStack(spacing: TS.pt(6, scale: s)) {
                    Image(systemName: "arrow.clockwise")
                        .font(TS.font(15, scale: s, weight: .semibold))
                    Text("重新转念")
                        .font(TS.font(15, scale: s, weight: .bold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: TS.pt(48, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: TS.pt(14, scale: s), style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [TS.primary, TS.primaryDeep],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                )
                .shadow(color: TS.primary.opacity(0.35), radius: TS.pt(8, scale: s), y: TS.pt(3, scale: s))
            }
            .buttonStyle(TSPressStyle())
            .disabled(!canTapReReframe)
            .opacity(canTapReReframe ? 1 : 0.5)
        }
        .padding(.horizontal, TS.pt(14, scale: s))
        .padding(.top, TS.pt(10, scale: s))
        .padding(.bottom, max(TS.pt(10, scale: s), AppSafeAreaInset.keyWindowBottom() + TS.pt(4, scale: s)))
        .background(
            LinearGradient(
                colors: [Color.white.opacity(0), Color.white.opacity(0.75), Color.white.opacity(0.92)],
                startPoint: .top,
                endPoint: .bottom
            )
            .allowsHitTesting(false)
        )
    }

    private func circledNumber(_ n: Int) -> String {
        switch n {
        case 1: return "①"
        case 2: return "②"
        case 3: return "③"
        default: return "\(n)."
        }
    }
}
