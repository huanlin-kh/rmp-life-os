//
//  InsightGrowthRecordView.swift
//  mylifeos
//
//  成长记录 — 设计稿 473pt 基准一比一（底图 e0a）
//

import SwiftUI
import UIKit

// MARK: - Tokens

private enum GR {
    static let refW: CGFloat = 473
    static func s(_ width: CGFloat) -> CGFloat { max(width / refW, 0.82) }

    static let pageBg = InsightPanelChrome.overlayPageBackground
    static let ink = Color(red: 0.12, green: 0.16, blue: 0.24)
    static let inkSoft = Color(red: 0.38, green: 0.44, blue: 0.52)
    static let muted = Color(red: 0.55, green: 0.58, blue: 0.64)
    static let primary = Color(red: 0.23, green: 0.47, blue: 0.96)
    static let primaryDeep = Color(red: 0.15, green: 0.36, blue: 0.86)
    static let success = Color(red: 0.18, green: 0.62, blue: 0.38)
    static let successBg = Color(red: 0.88, green: 0.97, blue: 0.90)
    static let boxPurpleBg = Color(red: 0.95, green: 0.93, blue: 1.0)
    static let boxPurpleBorder = Color(red: 0.86, green: 0.82, blue: 0.96)
    static let pillBg = InsightPanelChrome.pillFill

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

private struct GRPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.76), value: configuration.isPressed)
    }
}

// MARK: - Content

private struct GrowthActionItem: Identifiable {
    let id: String
    let dateLabel: String
    let title: String
}

private struct GrowthRecordContent {
    let troubleTitle: String
    let filedDate: String
    let daysProcessed: Int
    let completedActionCount: Int
    let currentStage: String
    let stageDone: Int
    let stageTotal: Int
    let actions: [GrowthActionItem]
    let oldThought: String
    let newCognitionBullets: [String]
    let settledCognition: String

    static func build(monster: InsightTamingMonster?, logs: [InsightProcessLogEntry]) -> GrowthRecordContent {
        let name = monster?.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
            ? monster!.name.trimmingCharacters(in: .whitespacesAndNewlines)
            : "害怕被评价"
        let wisdom = monster?.strategicBlueprint?.cognitionCard
        let oldB = (wisdom?.oldBelief ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let newB = (wisdom?.newBelief ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

        let filed = filedDateString(monster: monster)
        let filedDate = dateFromFiledString(filed) ?? Date()
        let days = max(1, Calendar.current.dateComponents([.day], from: filedDate, to: Date()).day ?? 1)

        let stage = monster?.currentStageLabel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
            ? monster!.currentStageLabel
            : "表达练习期"

        let steps = monster?.sopSteps ?? []
        let total = max(steps.count, 8)
        let done = steps.filter { $0.status == .done }.count
        let stageDone = done > 0 ? done : min(4, total)

        var actions = buildActions(monster: monster, logs: logs)
        if actions.isEmpty {
            actions = defaultActions()
        }

        let bullets = cognitionBullets(from: newB)
        let settled = bullets.last ?? (newB.isEmpty ? "表达不完美 ≠ 我没有价值" : newB)

        return GrowthRecordContent(
            troubleTitle: name,
            filedDate: filed,
            daysProcessed: days,
            completedActionCount: max(actions.count, stageDone),
            currentStage: stage.contains("练习") || stage.contains("表达") ? stage : "表达练习期",
            stageDone: stageDone,
            stageTotal: total,
            actions: actions,
            oldThought: oldB.isEmpty ? "如果我说错，别人会觉得我很差。" : oldB,
            newCognitionBullets: bullets.isEmpty ? defaultBullets() : bullets,
            settledCognition: settled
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

    private static func dateFromFiledString(_ s: String) -> Date? {
        let f = DateFormatter()
        f.dateFormat = "yyyy.MM.dd"
        return f.date(from: s)
    }

    private static func buildActions(monster: InsightTamingMonster?, logs: [InsightProcessLogEntry]) -> [GrowthActionItem] {
        let df = DateFormatter()
        df.dateFormat = "MM.dd"

        var items: [GrowthActionItem] = []
        let completedLogs = logs.filter(\.isCompleted).sorted { $0.createdAtTimeInterval > $1.createdAtTimeInterval }
        for log in completedLogs.prefix(6) {
            let title = log.title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !title.isEmpty else { continue }
            items.append(
                GrowthActionItem(
                    id: log.id.uuidString,
                    dateLabel: df.string(from: Date(timeIntervalSince1970: log.createdAtTimeInterval)),
                    title: title
                )
            )
        }

        if items.isEmpty, let steps = monster?.sopSteps {
            for step in steps where step.status == .done {
                let t = step.content.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !t.isEmpty else { continue }
                items.append(GrowthActionItem(id: step.id.uuidString, dateLabel: df.string(from: Date()), title: t))
            }
        }
        return items.reversed()
    }

    private static func defaultActions() -> [GrowthActionItem] {
        [
            GrowthActionItem(id: "1", dateLabel: "05.18", title: "写下想说的一句话"),
            GrowthActionItem(id: "2", dateLabel: "05.19", title: "向熟人表达一个不完整想法"),
            GrowthActionItem(id: "3", dateLabel: "05.20", title: "在会议中说出一句真实想法"),
            GrowthActionItem(id: "4", dateLabel: "05.21", title: "主动补充一个不同意见"),
        ]
    }

    private static func cognitionBullets(from text: String) -> [String] {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return [] }
        let parts = t
            .replacingOccurrences(of: "；", with: "。")
            .split(whereSeparator: { $0 == "。" || $0 == "\n" || $0 == ";" })
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        if parts.count >= 2 { return Array(parts.prefix(3)) }
        return [
            "说错一句话 ≠ 整个个人很差",
            "别人不同意 ≠ 否定我这个人",
            "表达不完美 ≠ 我没有价值",
        ]
    }

    private static func defaultBullets() -> [String] {
        [
            "说错一句话 ≠ 整个个人很差",
            "别人不同意 ≠ 否定我这个人",
            "表达不完美 ≠ 我没有价值",
        ]
    }
}

// MARK: - Main view

struct InsightGrowthRecordView: View {
    let scale: CGFloat
    @Environment(\.applicationIntent) private var applicationIntent
    @ObservedObject var cognition: ApplicationCognitionIntentBoundary
    let monsterId: String
    let onBack: () -> Void
    let onContinueCurrentAction: () -> Void
    let onReturnToArchive: () -> Void

    private var monster: InsightTamingMonster? {
        cognition.tamingMonsters.first(where: { $0.id == monsterId })
    }

    private var content: GrowthRecordContent {
        GrowthRecordContent.build(
            monster: monster,
            logs: cognition.processLogProjection(for: monsterId)
        )
    }

    var body: some View {
        let s = scale
        let scrollBottom = GamePageLayout.insightMainListBottomInset() + GR.pt(12, scale: s)

        ZStack(alignment: .top) {
            InsightPanelChrome.FullPageBackground(assetName: GR.pageBg)
                .ignoresSafeArea()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: GR.pt(12, scale: s)) {
                    topBar(scale: s)
                    metaPill(scale: s)
                    card1(scale: s)
                    card2(scale: s)
                    card3Cognition(scale: s)
                    actionFooter(scale: s)
                }
                .padding(.horizontal, GR.pt(14, scale: s))
                .padding(.top, AppSafeAreaInset.keyWindowTop() + GR.pt(4, scale: s))
                .padding(.bottom, scrollBottom)
            }
            .scrollContentBackground(.hidden)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Chrome

    private func topBar(scale s: CGFloat) -> some View {
        HStack(spacing: GR.pt(8, scale: s)) {
            circleIconButton(systemName: "chevron.left", scale: s, action: onBack)
            Spacer(minLength: 0)
            HStack(spacing: 0) {
                Text("成长记录")
                    .font(GR.font(24, scale: s, weight: .heavy))
                    .foregroundStyle(GR.ink)
                Text(" · \(content.troubleTitle)")
                    .font(GR.font(20, scale: s, weight: .heavy))
                    .foregroundStyle(GR.ink)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.72)
            Spacer(minLength: 0)
            HStack(spacing: GR.pt(8, scale: s)) {
                circleIconButton(systemName: "clock.arrow.circlepath", scale: s) { GR.haptic() }
                circleIconButton(systemName: "square.and.arrow.up", scale: s) { GR.haptic() }
            }
        }
    }

    private func circleIconButton(systemName: String, scale s: CGFloat, action: @escaping () -> Void) -> some View {
        Button {
            GR.haptic()
            action()
        } label: {
            Image(systemName: systemName)
                .font(GR.font(16, scale: s, weight: .bold))
                .foregroundStyle(GR.inkSoft)
                .frame(width: GR.pt(40, scale: s), height: GR.pt(40, scale: s))
                .background(Circle().fill(Color.white.opacity(0.94)))
                .shadow(color: .black.opacity(0.08), radius: GR.pt(4, scale: s), y: GR.pt(2, scale: s))
        }
        .buttonStyle(GRPressStyle())
    }

    private func metaPill(scale s: CGFloat) -> some View {
        Text("立案：\(content.filedDate)  |  已处理 \(content.daysProcessed) 天  |  完成 \(content.completedActionCount) 次行动")
            .font(GR.font(12, scale: s, weight: .semibold))
            .foregroundStyle(GR.inkSoft)
            .padding(.horizontal, GR.pt(12, scale: s))
            .padding(.vertical, GR.pt(8, scale: s))
            .frame(maxWidth: .infinity)
            .background(
                Capsule()
                    .fill(GR.pillBg)
                    .overlay(Capsule().stroke(Color.white.opacity(0.9), lineWidth: 1))
            )
            .shadow(color: .black.opacity(0.06), radius: GR.pt(6, scale: s), y: GR.pt(2, scale: s))
    }

    // MARK: - Cards

    private func card1(scale s: CGFloat) -> some View {
        recordCard(scale: s) {
            sectionHeader(scale: s, emoji: "🌱", title: "1. 我处理这个烦恼多久了？")
            VStack(spacing: 0) {
                metricRow(scale: s, icon: "calendar", label: "立案时间：", value: content.filedDate)
                divider(s)
                metricRow(scale: s, icon: "clock", label: "已持续处理：", value: "\(content.daysProcessed) 天")
                divider(s)
                metricRow(scale: s, icon: "mountain.2", label: "当前阶段：", value: content.currentStage)
                divider(s)
                metricRow(scale: s, icon: "target", label: "阶段进度：", value: "\(content.stageDone) / \(content.stageTotal) 次")
            }
            stageProgressBar(scale: s)
        }
    }

    private func stageProgressBar(scale s: CGFloat) -> some View {
        let ratio = content.stageTotal > 0
            ? CGFloat(content.stageDone) / CGFloat(content.stageTotal)
            : 0.5
        return GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.black.opacity(0.08))
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.35, green: 0.68, blue: 0.98), GR.primaryDeep],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(GR.pt(8, scale: s), g.size.width * min(1, ratio)))
            }
        }
        .frame(height: GR.pt(10, scale: s))
        .padding(.top, GR.pt(4, scale: s))
    }

    private func card2(scale s: CGFloat) -> some View {
        recordCard(scale: s) {
            sectionHeader(scale: s, emoji: "📋", title: "2. 我做过哪些行动？")
            VStack(alignment: .leading, spacing: GR.pt(10, scale: s)) {
                ForEach(content.actions) { item in
                    actionHistoryRow(scale: s, item: item)
                }
            }
            HStack(spacing: GR.pt(8, scale: s)) {
                Image(systemName: "star.fill")
                    .font(GR.font(14, scale: s))
                    .foregroundStyle(GR.primary)
                Text("已完成 \(content.completedActionCount) 次真实表达练习")
                    .font(GR.font(14, scale: s, weight: .semibold))
                    .foregroundStyle(GR.primary)
            }
            .padding(GR.pt(10, scale: s))
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(InsightPanelChrome.innerPanelBackground(cornerRadius: GR.pt(10, scale: s)))
        }
    }

    private func actionHistoryRow(scale s: CGFloat, item: GrowthActionItem) -> some View {
        HStack(alignment: .center, spacing: GR.pt(10, scale: s)) {
            Image(systemName: "checkmark.circle.fill")
                .font(GR.font(18, scale: s))
                .foregroundStyle(GR.success)
            Text(item.dateLabel)
                .font(GR.font(12, scale: s, weight: .heavy))
                .foregroundStyle(GR.primary)
                .padding(.horizontal, GR.pt(8, scale: s))
                .padding(.vertical, GR.pt(3, scale: s))
                .background(Capsule().fill(Color(red: 0.90, green: 0.95, blue: 1.0)))
            Text(item.title)
                .font(GR.font(15, scale: s, weight: .semibold))
                .foregroundStyle(GR.ink)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    private func card3Cognition(scale s: CGFloat) -> some View {
        recordCard(scale: s) {
            sectionHeader(scale: s, emoji: "📖", title: "3. 我学到了什么新认知？")
            VStack(alignment: .leading, spacing: GR.pt(10, scale: s)) {
                Text("原来的念头")
                    .font(GR.font(12, scale: s, weight: .heavy))
                    .foregroundStyle(GR.primary)
                    .padding(.horizontal, GR.pt(8, scale: s))
                    .padding(.vertical, GR.pt(3, scale: s))
                    .background(Capsule().fill(Color(red: 0.90, green: 0.95, blue: 1.0)))
                Text(content.oldThought)
                    .font(GR.font(15, scale: s, weight: .semibold))
                    .foregroundStyle(GR.ink)
                    .padding(GR.pt(12, scale: s))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(InsightPanelChrome.innerPanelBackground(cornerRadius: GR.pt(10, scale: s)))
            }

            VStack(alignment: .leading, spacing: GR.pt(8, scale: s)) {
                Text("现在的新认知")
                    .font(GR.font(12, scale: s, weight: .heavy))
                    .foregroundStyle(Color(red: 0.45, green: 0.32, blue: 0.78))
                    .padding(.horizontal, GR.pt(8, scale: s))
                    .padding(.vertical, GR.pt(3, scale: s))
                    .background(Capsule().fill(GR.boxPurpleBg))
                VStack(alignment: .leading, spacing: GR.pt(6, scale: s)) {
                    ForEach(Array(content.newCognitionBullets.enumerated()), id: \.offset) { idx, line in
                        Text("\(idx + 1). \(line)")
                            .font(GR.font(14, scale: s, weight: .semibold))
                            .foregroundStyle(GR.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(GR.pt(12, scale: s))
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: GR.pt(10, scale: s), style: .continuous)
                        .fill(GR.boxPurpleBg)
                        .overlay(
                            RoundedRectangle(cornerRadius: GR.pt(10, scale: s), style: .continuous)
                                .stroke(GR.boxPurpleBorder, lineWidth: 1)
                        )
                )
            }

            HStack(spacing: GR.pt(8, scale: s)) {
                Image(systemName: "diamond.fill")
                    .font(GR.font(14, scale: s))
                    .foregroundStyle(Color(red: 0.55, green: 0.38, blue: 0.92))
                Text("已沉淀认知：\(content.settledCognition)")
                    .font(GR.font(14, scale: s, weight: .semibold))
                    .foregroundStyle(Color(red: 0.45, green: 0.32, blue: 0.78))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(GR.pt(12, scale: s))
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: GR.pt(10, scale: s), style: .continuous)
                    .fill(GR.boxPurpleBg)
            )
        }
    }

    // MARK: - Actions (inline, same pattern as 作战档案)

    private func actionFooter(scale s: CGFloat) -> some View {
        HStack(spacing: GR.pt(10, scale: s)) {
            Button {
                GR.haptic()
                onContinueCurrentAction()
            } label: {
                HStack(spacing: GR.pt(6, scale: s)) {
                    Image(systemName: "paperplane.fill")
                        .font(GR.font(14, scale: s, weight: .bold))
                    Text("继续执行当前行动")
                        .font(GR.font(15, scale: s, weight: .heavy))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, GR.pt(14, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: GR.pt(14, scale: s), style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.35, green: 0.68, blue: 0.98), GR.primaryDeep],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
            }
            .buttonStyle(GRPressStyle())

            Button {
                GR.haptic()
                onReturnToArchive()
            } label: {
                HStack(spacing: GR.pt(4, scale: s)) {
                    Image(systemName: "folder.fill")
                        .font(GR.font(13, scale: s, weight: .semibold))
                    Text("返回详情页")
                        .font(GR.font(14, scale: s, weight: .heavy))
                }
                .foregroundStyle(GR.primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, GR.pt(14, scale: s))
                .background(InsightPanelChrome.innerPanelBackground(cornerRadius: GR.pt(14, scale: s)))
                .overlay(
                    RoundedRectangle(cornerRadius: GR.pt(14, scale: s), style: .continuous)
                        .stroke(GR.primary.opacity(0.35), lineWidth: 1)
                )
            }
            .buttonStyle(GRPressStyle())
        }
        .padding(.top, GR.pt(4, scale: s))
    }

    // MARK: - Primitives

    private func recordCard<Content: View>(scale s: CGFloat, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: GR.pt(12, scale: s)) {
            content()
        }
        .padding(GR.pt(14, scale: s))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(InsightPanelChrome.mainCardBackground(cornerRadius: GR.pt(16, scale: s), scale: s))
    }

    private func sectionHeader(scale s: CGFloat, emoji: String, title: String) -> some View {
        HStack(spacing: GR.pt(6, scale: s)) {
            Text(emoji)
                .font(GR.font(18, scale: s))
            Text(title)
                .font(GR.font(16, scale: s, weight: .heavy))
                .foregroundStyle(GR.ink)
        }
    }

    private func metricRow(scale s: CGFloat, icon: String, label: String, value: String) -> some View {
        HStack(spacing: GR.pt(10, scale: s)) {
            Image(systemName: icon)
                .font(GR.font(14, scale: s, weight: .semibold))
                .foregroundStyle(GR.primary)
                .frame(width: GR.pt(22, scale: s))
            HStack(spacing: 0) {
                Text(label)
                    .font(GR.font(14, scale: s, weight: .semibold))
                    .foregroundStyle(GR.muted)
                Text(value)
                    .font(GR.font(14, scale: s, weight: .heavy))
                    .foregroundStyle(GR.ink)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, GR.pt(10, scale: s))
    }

    private func divider(_ s: CGFloat) -> some View {
        Rectangle()
            .fill(Color.black.opacity(0.06))
            .frame(height: 1)
    }
}
