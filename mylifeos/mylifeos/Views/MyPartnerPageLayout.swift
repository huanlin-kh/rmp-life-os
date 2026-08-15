//
//  MyPartnerPageLayout.swift
//  mylifeos
//
//  我的伙伴 · 参考稿 473pt 基准的一比一布局（左宠右状态、色值与模块间距对齐设计稿）。
//

import SwiftUI
import UIKit

private func partnerDecodedTasks(from store: String) -> [TaskItem] {
    guard let data = store.data(using: .utf8),
          let rows = try? JSONDecoder().decode([TaskItem].self, from: data) else { return [] }
    return rows
}

private enum PartnerPage {
    /// 设计稿参考宽度（用于等比缩放）
    static let refW: CGFloat = 473
    static func scale(_ screenW: CGFloat) -> CGFloat { max(screenW / refW, 0.82) }

    // MARK: 色值（伙伴页设计稿：浅蓝白 + 品牌蓝 + 关系粉）
    /// 主蓝 #4A90E2（按钮、心形进度、强调）
    static let primaryBlue = Color(red: 0x4A / 255, green: 0x90 / 255, blue: 0xE2 / 255)
    /// 关系进度粉（稿 #FF6B81）
    static let relationshipPink = Color(red: 0xFF / 255, green: 0x6B / 255, blue: 0x81 / 255)
    static let relationshipPinkEnd = Color(red: 1.0, green: 0.52, blue: 0.68)
    /// 浅蓝底 #EBF3FF（次按钮、放大镜衬底）
    static let softBlueFill = Color(red: 0xEB / 255, green: 0xF3 / 255, blue: 0xFF / 255)
    /// 主绿（盲盒/图鉴等子页仍沿用）
    static let moodBarGreen = Color(red: 0x76 / 255, green: 0xB9 / 255, blue: 0x47 / 255)
    static let brandGreen = moodBarGreen
    /// 饥饿条（约 #F39C12）
    static let hungerBarOrange = Color(red: 0xF3 / 255, green: 0x9C / 255, blue: 0x12 / 255)
    static let hungerOrange = hungerBarOrange
    /// 主字 #333
    static let textPrimary = Color(red: 0x33 / 255, green: 0x33 / 255, blue: 0x33 / 255)
    /// 正文灰 #666
    static let textSecondary = Color(red: 0x66 / 255, green: 0x66 / 255, blue: 0x66 / 255)
    /// 辅助说明 #999
    static let textTertiary = Color(red: 0x99 / 255, green: 0x99 / 255, blue: 0x99 / 255)
    /// 「有点饿」红橙字
    static let hungerAlert = Color(red: 0.93, green: 0.42, blue: 0.22)

    /// 页背景（稿 #F0F4F8 → #F5F9FF）
    static let skyBlueTop = Color(red: 0xF0 / 255, green: 0xF4 / 255, blue: 0xF8 / 255)
    static let mintBottom = Color(red: 0xF5 / 255, green: 0xF9 / 255, blue: 1.0)

    /// 大卡片圆角（稿约 24pt）
    static let cardRadius: CGFloat = 24
    static let mainPetCardRadius: CGFloat = 24

    /// 左栏主宠图宽约卡内宽度 41–44%
    static let petColumnMaxWidthFractionOfCard: CGFloat = 0.43
    /// 左栏展示区最大高度（一屏留白）
    static let petShowcaseMaxScreenFraction: CGFloat = 0.33
    static let petShowcaseMaxHeightPoints: CGFloat = 252

    /// 左栏整块主素材（已移除背景）
    static let showcasePetAsset = "111"
    /// 占位宽高比（默认 @1×）
    static let petFallbackW: CGFloat = 473
    static let petFallbackH: CGFloat = 1024

    /// 薄荷区内底部「宠物元素」快捷图标（与下方大按钮语义一致）
    static let petElementIconAssets: [String] = ["7a314", "1fdf3", "a7c08"]

    /// 主模块纵向间距
    static let sectionGap: CGFloat = 14

    /// 页左右边距与设计稿卡片内边距基准
    static let pageHorizontalPadding: CGFloat = 16

    static let confideAsset = "a7c08"
    static let blindBoxAsset = "775"
    static let blindBoxPetAsset = "111"
}

struct MyPartnerPageView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var showingConfidePage = false

    var body: some View {
        let w = UIScreen.main.bounds.width
        let s = PartnerPage.scale(w)
        let contentW = w - PartnerPage.pageHorizontalPadding * 2 * s

        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [PartnerPage.skyBlueTop, PartnerPage.mintBottom],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 11 * s) {
                        PartnerHeroRelationshipCard(scale: s, cardContentWidth: contentW)
                        PartnerObservationCard(scale: s)
                        PartnerSuggestionCard(scale: s)
                        PartnerMemoryCard(scale: s)
                        Color.clear.frame(height: 118 * s)
                    }
                    .padding(.horizontal, PartnerPage.pageHorizontalPadding * s)
                }
                .scrollContentBackground(.hidden)
                .scrollClipDisabled()
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                PartnerBottomActionStrip(
                    scale: s,
                    onStartSuggested: { dismiss() },
                    onConfide: { showingConfidePage = true }
                )
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                            .gameFont(.section, scale: s)
                            .foregroundStyle(PartnerPage.textPrimary)
                            .frame(width: 38 * s, height: 38 * s)
                            .background {
                                Circle()
                                    .fill(Color.white.opacity(0.96))
                                    .shadow(color: .black.opacity(0.06), radius: 8 * s, y: 3 * s)
                            }
                    }
                    .buttonStyle(.plain)
                }
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 6 * s) {
                        Text("🐾")
                            .font(.system(size: 19 * s))
                            .opacity(0.92)
                        Text("我的伙伴")
                            .gameFont(.section, scale: s)
                            .foregroundStyle(PartnerPage.textPrimary)
                    }
                    .minimumScaleFactor(0.82)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: {}) {
                        Image(systemName: "square.and.arrow.up")
                            .gameFont(.subtitle, scale: s)
                            .foregroundStyle(PartnerPage.textPrimary)
                            .frame(width: 38 * s, height: 38 * s)
                            .background {
                                Circle()
                                    .fill(Color.white.opacity(0.96))
                                    .shadow(color: .black.opacity(0.06), radius: 8 * s, y: 3 * s)
                            }
                    }
                    .buttonStyle(.plain)
                }
            }
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarBackground(Color.white.opacity(0.001), for: .navigationBar)
        }
        .accentColor(.primary)
        .preferredColorScheme(.light)
        .presentationDragIndicator(.visible)
        .fullScreenCover(isPresented: $showingConfidePage) {
            PartnerConfidePage(isPresented: $showingConfidePage)
        }
    }
}

// MARK: - 主卡片：宠物状态 + 关系进度（设计稿）

private struct PartnerHeroRelationshipCard: View {
    @Environment(\.applicationIntent) private var applicationIntent
    private var tasksStore: String { applicationIntent.productionFlowViewState.tasksStore }
    private var hungerValueStored: Double { applicationIntent.productionFlowViewState.partnerHungerValue }
    private var hungerLastUpdateTS: Double { applicationIntent.productionFlowViewState.partnerHungerLastUpdate }

    let scale: CGFloat
    let cardContentWidth: CGFloat

    private var tasks: [TaskItem] { partnerDecodedTasks(from: tasksStore) }

    private var recordedCompletedCount: Int {
        tasks.filter { $0.status == .completed }.count
    }

    private var relationshipProgress: CGFloat {
        CGFloat(min(1, max(0, Double(recordedCompletedCount) / 15.0)))
    }

    private var relationshipPercentText: String {
        "\(Int((relationshipProgress * 100).rounded()))%"
    }

    private var filledHearts: Int {
        min(5, Int(floor(relationshipProgress * 5 + 0.001)))
    }

    private var hungerPercent: CGFloat {
        let base = CGFloat(min(0.96, max(0.08, hungerValueStored)))
        guard hungerLastUpdateTS > 0 else { return base }
        let hours = max(0, Date().timeIntervalSince1970 - hungerLastUpdateTS) / 3600.0
        let recovered = base + CGFloat(hours) * 0.03
        return min(0.96, max(0.08, recovered))
    }

    private var petStatusBody: String {
        if hungerPercent >= 0.45 {
            return "今天有点饿，但它更关心你的行动状态。"
        }
        return "它今天状态不错，依然最关心你的行动进展。"
    }

    private var relationshipDetailLine: String {
        "它已经记录你 \(recordedCompletedCount) 次行动，越来越懂你的拖延模式。"
    }

    private var petSlot: (w: CGFloat, h: CGFloat) {
        PartnerPetShowcaseBlock.dimensions(
            cardInnerWidth: cardContentWidth - PartnerPage.pageHorizontalPadding * 2 * scale,
            scale: scale,
            compact: true
        )
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10 * scale) {
            PartnerPetShowcaseBlock(
                scale: scale,
                slotWidth: petSlot.w,
                slotHeight: petSlot.h,
                compact: true
            )

            VStack(alignment: .leading, spacing: 0) {
                partnerStatusBlock
                PartnerHorizontalDashedRule(scale: scale)
                    .padding(.vertical, 12 * scale)
                relationshipBlock
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(EdgeInsets(top: 14 * scale, leading: 14 * scale, bottom: 14 * scale, trailing: 16 * scale))
        .partnerCard(scale: scale, cornerRadius: PartnerPage.mainPetCardRadius)
    }

    private var partnerStatusBlock: some View {
        VStack(alignment: .leading, spacing: 8 * scale) {
            HStack(spacing: 8 * scale) {
                Image(systemName: "pawprint.fill")
                    .gameFont(.subtitle, scale: scale)
                    .foregroundStyle(PartnerPage.primaryBlue)
                Text("宠物状态")
                    .gameFont(.subtitle, scale: scale)
                    .foregroundStyle(PartnerPage.textPrimary)
            }
            Text(petStatusBody)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(PartnerPage.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var relationshipBlock: some View {
        VStack(alignment: .leading, spacing: 10 * scale) {
            HStack(spacing: 8 * scale) {
                Image(systemName: "heart.fill")
                    .gameFont(.rowTitle, scale: scale)
                    .foregroundStyle(PartnerPage.primaryBlue)
                Text("关系进度")
                    .gameFont(.subtitle, scale: scale)
                    .foregroundStyle(PartnerPage.textPrimary)
            }
            Text(relationshipDetailLine)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(PartnerPage.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            PartnerRelationshipHeartsRow(filledCount: filledHearts, total: 5, scale: scale)

            PartnerRelationshipBarRow(
                progress: relationshipProgress,
                percentText: relationshipPercentText,
                scale: scale
            )

            Text("关系升温中，继续一起成长吧！")
                .gameFont(.hint, scale: scale)
                .foregroundStyle(PartnerPage.textTertiary)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }
}

private struct PartnerHorizontalDashedRule: View {
    let scale: CGFloat

    var body: some View {
        GeometryReader { geo in
            Path { path in
                let dash: CGFloat = 5 * scale
                let gap: CGFloat = 4 * scale
                var x: CGFloat = 0
                while x < geo.size.width {
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: min(x + dash, geo.size.width), y: 0))
                    x += dash + gap
                }
            }
            .stroke(Color(red: 0.88, green: 0.89, blue: 0.91), lineWidth: 1)
        }
        .frame(height: 1)
    }
}

private struct PartnerRelationshipHeartsRow: View {
    let filledCount: Int
    let total: Int
    let scale: CGFloat

    private var heartGradient: LinearGradient {
        LinearGradient(
            colors: [PartnerPage.relationshipPink, PartnerPage.relationshipPinkEnd],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var body: some View {
        HStack(spacing: 7 * scale) {
            ForEach(0 ..< total, id: \.self) { i in
                if i < filledCount {
                    Image(systemName: "heart.fill")
                        .gameFont(.subtitle, scale: scale)
                        .foregroundStyle(heartGradient)
                } else {
                    Image(systemName: "heart")
                        .gameFont(.subtitle, scale: scale)
                        .foregroundStyle(Color(red: 0.90, green: 0.91, blue: 0.93))
                }
            }
        }
    }
}

private struct PartnerRelationshipBarRow: View {
    let progress: CGFloat
    let percentText: String
    let scale: CGFloat

    var body: some View {
        HStack(alignment: .center, spacing: 10 * scale) {
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(red: 0.90, green: 0.91, blue: 0.93))
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [PartnerPage.relationshipPink, PartnerPage.relationshipPinkEnd],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(8 * scale, g.size.width * progress))
                }
            }
            .frame(height: 9 * scale)

            Text(percentText)
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(PartnerPage.primaryBlue)
                .frame(minWidth: 38 * scale, alignment: .trailing)
        }
    }
}

// MARK: - 伙伴记忆

private struct PartnerMemoryCard: View {
    @Environment(\.applicationIntent) private var applicationIntent
    private var tasksStore: String { applicationIntent.productionFlowViewState.tasksStore }
    private var tamingMonstersStoreData: Data { applicationIntent.productionFlowViewState.tamingMonstersData }

    let scale: CGFloat

    private var tasks: [TaskItem] { partnerDecodedTasks(from: tasksStore) }

    private var completedActionsCount: Int {
        tasks.filter { $0.status == .completed }.count
    }

    /// 名称中含启动/拖延/开头等 Friction 的任务完成次数（近似「启动困难」）
    private var startupDifficultySessionsCount: Int {
        let keys = ["启动", "拖延", "开头", "难事", "卡住"]
        return tasks.filter { task in
            guard task.status == .completed else { return false }
            return keys.contains { task.name.contains($0) }
        }.count
    }

    /// 曾装配过的认知卡牌（按卡牌展示名去重）
    private var distinctCognitionCardsCount: Int {
        let names = tasks.compactMap(\.attachedCardName).map {
            $0.trimmingCharacters(in: .whitespacesAndNewlines)
        }.filter { !$0.isEmpty }
        return Set(names).count
    }

    private var insightMonsters: [InsightTamingMonster] {
        (try? JSONDecoder().decode([InsightTamingMonster].self, from: tamingMonstersStoreData)) ?? []
    }

    /// 高频卡点：优先统计行动中绑定的不同烦恼；否则用认知页已立案烦恼数
    private var highFrequencyStickingPointsCount: Int {
        let bound = Set(tasks.compactMap(\.attachedMonsterId).filter { !$0.isEmpty })
        if !bound.isEmpty { return bound.count }
        let filed = insightMonsters.filter { !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        return filed.count
    }

    private var memoryBody: String {
        "它已经记录你 \(completedActionsCount) 次行动、\(startupDifficultySessionsCount) 次启动困难、\(distinctCognitionCardsCount) 张认知卡、\(highFrequencyStickingPointsCount) 个高频卡点。"
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12 * scale) {
            VStack(alignment: .leading, spacing: 8 * scale) {
                HStack(alignment: .center, spacing: 10 * scale) {
                    ZStack {
                        Circle()
                            .fill(PartnerPage.softBlueFill)
                        Image(systemName: "square.stack.3d.up.fill")
                            .gameFont(.section, scale: scale)
                            .foregroundStyle(PartnerPage.primaryBlue)
                    }
                    .frame(width: 44 * scale, height: 44 * scale)

                    Text("伙伴记忆")
                        .gameFont(.subtitle, scale: scale)
                        .foregroundStyle(PartnerPage.textPrimary)
                }

                Text(memoryBody)
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(PartnerPage.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            PartnerMemoryStackIllustration(scale: scale)
                .frame(width: 80 * scale, height: 80 * scale)
        }
        .padding(PartnerPage.pageHorizontalPadding * scale)
        .partnerCard(scale: scale)
    }
}

// MARK: - 今日观察 / 伙伴建议

private struct PartnerObservationCard: View {
    @Environment(\.applicationIntent) private var applicationIntent
    private var tasksStore: String { applicationIntent.productionFlowViewState.tasksStore }
    let scale: CGFloat

    private var tasks: [TaskItem] { partnerDecodedTasks(from: tasksStore) }

    private var observationBody: String {
        let keyword = "社交发言"
        let subset = tasks.filter { $0.name.contains(keyword) }
        let label: String = {
            if let n = subset.first?.name { return "【\(n)】" }
            if let pending = tasks.first(where: { $0.status != .completed })?.name { return "【\(pending)】" }
            return "【社交发言卡点】"
        }()
        let days = stallDaysSinceLastTouch(keyword: keyword, tasks: tasks)
        return "你已经连续 \(days) 天没有处理\(label)。"
    }

    private func stallDaysSinceLastTouch(keyword: String, tasks: [TaskItem]) -> Int {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let subset = tasks.filter { $0.name.contains(keyword) }
        let completions = subset.filter { $0.status == .completed }.compactMap(\.completedAtTimeInterval)
        guard let last = completions.max() else { return 2 }
        let lastDay = cal.startOfDay(for: Date(timeIntervalSince1970: last))
        let d = cal.dateComponents([.day], from: lastDay, to: today).day ?? 0
        return max(1, d)
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12 * scale) {
            VStack(alignment: .leading, spacing: 8 * scale) {
                HStack(alignment: .center, spacing: 10 * scale) {
                    ZStack {
                        Circle()
                            .fill(PartnerPage.softBlueFill)
                        Image(systemName: "magnifyingglass")
                            .gameFont(.section, scale: scale)
                            .foregroundStyle(PartnerPage.primaryBlue)
                    }
                    .frame(width: 44 * scale, height: 44 * scale)

                    Text("今日观察")
                        .gameFont(.subtitle, scale: scale)
                        .foregroundStyle(PartnerPage.textPrimary)
                }

                Text(observationBody)
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(PartnerPage.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            PartnerClipboardIllustration(scale: scale)
                .frame(width: 80 * scale, height: 80 * scale)
        }
        .padding(PartnerPage.pageHorizontalPadding * scale)
        .partnerCard(scale: scale)
    }
}

private struct PartnerSuggestionCard: View {
    let scale: CGFloat

    private var suggestionBody: String {
        "今天只做一次 5 分钟话术演练。"
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12 * scale) {
            VStack(alignment: .leading, spacing: 8 * scale) {
                HStack(alignment: .center, spacing: 10 * scale) {
                    ZStack {
                        Circle()
                            .fill(Color(red: 1.0, green: 0.96, blue: 0.88))
                        Image(systemName: "lightbulb.fill")
                            .gameFont(.section, scale: scale)
                            .foregroundStyle(Color(red: 1.0, green: 0.72, blue: 0.28))
                    }
                    .frame(width: 44 * scale, height: 44 * scale)

                    Text("伙伴建议")
                        .gameFont(.subtitle, scale: scale)
                        .foregroundStyle(PartnerPage.textPrimary)
                }

                Text(suggestionBody)
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(PartnerPage.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            PartnerSpeechBubbleIllustration(scale: scale)
                .frame(width: 80 * scale, height: 80 * scale)
        }
        .padding(PartnerPage.pageHorizontalPadding * scale)
        .partnerCard(scale: scale)
    }
}

// MARK: - 右侧装饰插画（矢量近似设计稿）

/// 稿图剪贴板 / 气泡旁的浅蓝星光点缀
private struct PartnerSparkleCluster: View {
    let scale: CGFloat

    private let offsets: [(CGFloat, CGFloat)] = [
        (14, -11), (-11, 9), (-17, 13), (17, -7), (9, -17), (-7, -14)
    ]
    private let diameters: [CGFloat] = [3.2, 2.6, 4, 2.4, 3, 2.2]
    private let opacities: [Double] = [0.42, 0.55, 0.35, 0.48, 0.4, 0.52]

    var body: some View {
        ZStack {
            ForEach(0 ..< offsets.count, id: \.self) { i in
                Circle()
                    .fill(PartnerPage.primaryBlue.opacity(opacities[i]))
                    .frame(width: diameters[i] * scale, height: diameters[i] * scale)
                    .offset(x: offsets[i].0 * scale, y: offsets[i].1 * scale)
            }
        }
        .allowsHitTesting(false)
    }
}

private struct PartnerClipboardIllustration: View {
    let scale: CGFloat

    var body: some View {
        ZStack {
            leafBackdrop
            PartnerSparkleCluster(scale: scale)
            VStack(spacing: 0) {
                RoundedRectangle(cornerRadius: 3 * scale, style: .continuous)
                    .fill(Color(red: 0.93, green: 0.94, blue: 0.96))
                    .frame(width: 52 * scale, height: 8 * scale)
                    .padding(.bottom, 6 * scale)
                RoundedRectangle(cornerRadius: 10 * scale, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.white, Color(red: 0.97, green: 0.98, blue: 1.0)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 54 * scale, height: 62 * scale)
                    .overlay {
                        VStack(alignment: .leading, spacing: 6 * scale) {
                            checklistRow(scale: scale, on: true)
                            checklistRow(scale: scale, on: true)
                            checklistRow(scale: scale, on: false)
                        }
                        .padding(.horizontal, 8 * scale)
                        .padding(.vertical, 10 * scale)
                    }
                    .shadow(color: .black.opacity(0.07), radius: 4 * scale, y: 2 * scale)
            }
        }
    }

    private var leafBackdrop: some View {
        ZStack {
            Ellipse()
                .fill(Color(red: 0.72, green: 0.88, blue: 0.72).opacity(0.55))
                .frame(width: 38 * scale, height: 22 * scale)
                .rotationEffect(.degrees(-28))
                .offset(x: -18 * scale, y: 16 * scale)
            Ellipse()
                .fill(Color(red: 0.62, green: 0.82, blue: 0.62).opacity(0.5))
                .frame(width: 36 * scale, height: 20 * scale)
                .rotationEffect(.degrees(18))
                .offset(x: 20 * scale, y: 14 * scale)
        }
    }

    private func checklistRow(scale: CGFloat, on: Bool) -> some View {
        HStack(spacing: 5 * scale) {
            ZStack {
                if on {
                    Circle()
                        .fill(PartnerPage.primaryBlue.opacity(0.15))
                        .frame(width: 10 * scale, height: 10 * scale)
                }
                Circle()
                    .strokeBorder(on ? PartnerPage.primaryBlue : PartnerPage.textTertiary.opacity(0.5), lineWidth: 1.2)
                    .frame(width: 10 * scale, height: 10 * scale)
            }
            RoundedRectangle(cornerRadius: 2 * scale, style: .continuous)
                .fill(Color(red: 0.88, green: 0.89, blue: 0.91))
                .frame(height: 5 * scale)
        }
    }
}

private struct PartnerSpeechBubbleIllustration: View {
    let scale: CGFloat

    var body: some View {
        ZStack {
            PartnerSparkleCluster(scale: scale)
                .offset(x: 4 * scale, y: -6 * scale)
            ZStack {
                Ellipse()
                    .fill(Color(red: 0.72, green: 0.88, blue: 0.72).opacity(0.45))
                    .frame(width: 40 * scale, height: 22 * scale)
                    .rotationEffect(.degrees(22))
                    .offset(x: 18 * scale, y: 18 * scale)
                Ellipse()
                    .fill(Color(red: 0.62, green: 0.82, blue: 0.62).opacity(0.45))
                    .frame(width: 34 * scale, height: 18 * scale)
                    .rotationEffect(.degrees(-35))
                    .offset(x: -16 * scale, y: 16 * scale)
            }
            ZStack(alignment: .bottomTrailing) {
                RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                PartnerPage.primaryBlue.opacity(0.98),
                                Color(red: 0.33, green: 0.62, blue: 0.94)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 58 * scale, height: 48 * scale)
                    .overlay {
                        HStack(spacing: 5 * scale) {
                            ForEach(0 ..< 3, id: \.self) { _ in
                                Circle()
                                    .fill(Color.white.opacity(0.92))
                                    .frame(width: 6 * scale, height: 6 * scale)
                            }
                        }
                    }
                    .shadow(color: Color.blue.opacity(0.18), radius: 6 * scale, y: 3 * scale)

                Path { p in
                    p.move(to: CGPoint(x: 12 * scale, y: 44 * scale))
                    p.addLine(to: CGPoint(x: 22 * scale, y: 52 * scale))
                    p.addLine(to: CGPoint(x: 18 * scale, y: 40 * scale))
                    p.closeSubpath()
                }
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.38, green: 0.64, blue: 0.94),
                            Color(red: 0.28, green: 0.54, blue: 0.90)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .offset(x: -6 * scale, y: 4 * scale)
            }
        }
    }
}

/// 记忆卡片：层叠便签 / 档案感，与观察、建议卡右侧插画尺寸一致
private struct PartnerMemoryStackIllustration: View {
    let scale: CGFloat

    var body: some View {
        ZStack {
            PartnerSparkleCluster(scale: scale)
                .offset(x: -4 * scale, y: 8 * scale)
            ZStack {
                RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.93, green: 0.95, blue: 0.99),
                                Color(red: 0.88, green: 0.92, blue: 0.98)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 46 * scale, height: 54 * scale)
                    .rotationEffect(.degrees(-6))
                    .offset(x: -6 * scale, y: 6 * scale)
                    .shadow(color: .black.opacity(0.06), radius: 3 * scale, y: 2 * scale)

                RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                    .fill(Color.white)
                    .frame(width: 50 * scale, height: 58 * scale)
                    .overlay {
                        VStack(alignment: .leading, spacing: 5 * scale) {
                            RoundedRectangle(cornerRadius: 2 * scale, style: .continuous)
                                .fill(PartnerPage.primaryBlue.opacity(0.22))
                                .frame(height: 4 * scale)
                            RoundedRectangle(cornerRadius: 2 * scale, style: .continuous)
                                .fill(Color(red: 0.88, green: 0.90, blue: 0.93))
                                .frame(width: 36 * scale, height: 3 * scale)
                            RoundedRectangle(cornerRadius: 2 * scale, style: .continuous)
                                .fill(Color(red: 0.88, green: 0.90, blue: 0.93))
                                .frame(width: 28 * scale, height: 3 * scale)
                            Spacer(minLength: 0)
                            HStack(spacing: 3 * scale) {
                                Image(systemName: "bookmark.fill")
                                    .font(.system(size: 9 * scale, weight: .semibold))
                                    .foregroundStyle(PartnerPage.primaryBlue.opacity(0.85))
                                Text("记忆")
                                    .font(.system(size: 9 * scale, weight: .bold, design: .rounded))
                                    .foregroundStyle(PartnerPage.textTertiary)
                            }
                        }
                        .padding(.horizontal, 8 * scale)
                        .padding(.vertical, 9 * scale)
                    }
                    .shadow(color: .black.opacity(0.08), radius: 5 * scale, y: 3 * scale)
            }
        }
    }
}

// MARK: - 底部主行动条

private struct PartnerBottomActionStrip: View {
    @Environment(\.applicationIntent) private var applicationIntent
    private var hungerValueStored: Double { applicationIntent.productionFlowViewState.partnerHungerValue }
    private var hungerLastUpdateTS: Double { applicationIntent.productionFlowViewState.partnerHungerLastUpdate }
    private var lastFeedTS: Double { applicationIntent.productionFlowViewState.partnerLastFeed }
    private var confideCountToday: Int { applicationIntent.productionFlowViewState.partnerConfideCountToday }

    let scale: CGFloat
    let onStartSuggested: () -> Void
    let onConfide: () -> Void

    private var hungerPercent: CGFloat {
        let base = CGFloat(min(0.96, max(0.08, hungerValueStored)))
        guard hungerLastUpdateTS > 0 else { return base }
        let hours = max(0, Date().timeIntervalSince1970 - hungerLastUpdateTS) / 3600.0
        let recovered = base + CGFloat(hours) * 0.03
        return min(0.96, max(0.08, recovered))
    }

    private func feedNow() {
        let now = Date().timeIntervalSince1970
        let lowered = max(0.08, Double(hungerPercent) - 0.42)
        Task { _ = await applicationIntent.feedCompanion(hungerValue: lowered, at: now) }
    }

    var body: some View {
        VStack(spacing: 10 * scale) {
            Button(action: onStartSuggested) {
                HStack(spacing: 12 * scale) {
                    ZStack {
                        Circle()
                            .fill(Color.white.opacity(0.28))
                            .frame(width: 30 * scale, height: 30 * scale)
                        Image(systemName: "play.fill")
                            .gameFont(.bodyBold, scale: scale)
                            .foregroundStyle(.white)
                            .offset(x: 1 * scale)
                    }
                    Text("开始它建议的行动")
                        .gameFont(.subtitle, scale: scale)
                        .foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15 * scale)
                .background {
                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    PartnerPage.primaryBlue,
                                    Color(red: 0x3A / 255, green: 0x7D / 255, blue: 0xD6 / 255)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .shadow(color: PartnerPage.primaryBlue.opacity(0.32), radius: 12 * scale, y: 5 * scale)
                }
            }
            .buttonStyle(.plain)

            HStack(spacing: 10 * scale) {
                Button {
                    Task { _ = await applicationIntent.recordCompanionConfide(count: confideCountToday + 1) }
                    onConfide()
                } label: {
                    HStack(spacing: 8 * scale) {
                        Image(systemName: "ellipsis.bubble.fill")
                            .gameFont(.section, scale: scale)
                            .foregroundStyle(PartnerPage.primaryBlue)
                        Text("倾诉一下")
                            .gameFont(.rowTitle, scale: scale)
                    }
                    .foregroundStyle(PartnerPage.primaryBlue)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13 * scale)
                    .background {
                        RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                            .fill(PartnerPage.softBlueFill)
                    }
                }
                .buttonStyle(.plain)

                Button(action: feedNow) {
                    HStack(spacing: 8 * scale) {
                        Text("🍗")
                            .gameFont(.section, scale: scale)
                        Text("喂食")
                            .gameFont(.rowTitle, scale: scale)
                    }
                    .foregroundStyle(PartnerPage.primaryBlue)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13 * scale)
                    .background {
                        RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                            .fill(PartnerPage.softBlueFill)
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, PartnerPage.pageHorizontalPadding * scale)
        .padding(.top, 18 * scale)
        .padding(.bottom, AppSafeAreaInset.keyWindowBottom() + 12 * scale)
        .background {
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            PartnerPage.mintBottom.opacity(0),
                            PartnerPage.skyBlueTop.opacity(0.97)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .ignoresSafeArea(edges: .bottom)
        }
    }
}

/// 左栏主宠素材
private struct PartnerPetShowcaseBlock: View {
    let scale: CGFloat
    let slotWidth: CGFloat
    let slotHeight: CGFloat
    var compact: Bool = false

    private static func imageAspect() -> CGFloat {
        if let cg = UIImage(named: PartnerPage.showcasePetAsset)?.cgImage {
            return CGFloat(cg.width) / CGFloat(max(cg.height, 1))
        }
        return PartnerPage.petFallbackW / PartnerPage.petFallbackH
    }

    private func mainImageIdealHeight(for imageMaxH: CGFloat) -> CGFloat {
        let aspect = Self.imageAspect()
        let naturalH = slotWidth / aspect
        return min(max(naturalH, 44), imageMaxH)
    }

    var body: some View {
        let elementRowH = 38 * scale
        let gapV = 8 * scale
        let reserve: CGFloat = compact ? 0 : (elementRowH + gapV + 6 * scale)
        let imgCap = max(slotHeight - reserve, 96 * scale)
        let imgH = mainImageIdealHeight(for: imgCap)

        VStack(spacing: gapV) {
            petMainImageScaled(heightCap: imgH)
        }
        .padding(.horizontal, 4 * scale)
        .padding(.vertical, 8 * scale)
        .frame(width: slotWidth, height: slotHeight, alignment: .center)
    }

    @ViewBuilder
    private func petMainImageScaled(heightCap: CGFloat) -> some View {
        Group {
            if UIImage(named: PartnerPage.showcasePetAsset) != nil {
                Image(PartnerPage.showcasePetAsset)
                    .renderingMode(.original)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(maxWidth: slotWidth - 16 * scale)
                    .frame(maxHeight: heightCap)
            } else {
                VStack(spacing: 8 * scale) {
                    Image(systemName: "pawprint.fill")
                        .gameFont(.heroLarge, scale: scale)
                        .foregroundStyle(PartnerPage.textTertiary)
                    Text("宠物图 \(PartnerPage.showcasePetAsset)")
                        .gameFont(.micro, scale: scale)
                        .foregroundStyle(PartnerPage.textTertiary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .frame(height: heightCap)
                .background(Color.white.opacity(0.35))
                .clipShape(RoundedRectangle(cornerRadius: 10 * scale, style: .continuous))
            }
        }
    }

    static func dimensions(cardInnerWidth: CGFloat, scale: CGFloat, compact: Bool = false) -> (CGFloat, CGFloat) {
        let screenH = UIScreen.main.bounds.height
        let colW = cardInnerWidth * PartnerPage.petColumnMaxWidthFractionOfCard

        let aspect = imageAspect()

        let elementStrip: CGFloat = compact ? 0 : (38 * scale + 8 * scale + 6 * scale + 16 * scale)

        let maxOuterH = min(screenH * PartnerPage.petShowcaseMaxScreenFraction, PartnerPage.petShowcaseMaxHeightPoints)

        var imageH = colW / aspect
        imageH = min(imageH, maxOuterH - elementStrip)
        imageH = max(imageH, 72 * scale)

        var imgW = imageH * aspect
        if imgW > colW - 12 * scale {
            imgW = colW - 12 * scale
            imageH = imgW / aspect
        }

        let totalH = min(imageH + elementStrip, maxOuterH)
        return (max(colW, 1), max(totalH, 96 * scale))
    }
}

private extension View {
    func partnerCard(scale: CGFloat, cornerRadius: CGFloat = PartnerPage.cardRadius) -> some View {
        let r = cornerRadius * scale
        let isMainPetCard = cornerRadius >= PartnerPage.mainPetCardRadius - 0.5
        let shadowR = isMainPetCard ? 12 * scale : 10 * scale
        let shadowY = isMainPetCard ? 4 * scale : 3 * scale
        return background {
            RoundedRectangle(cornerRadius: r, style: .continuous)
                .fill(Color.white.opacity(0.995))
                .shadow(
                    color: .black.opacity(0.045),
                    radius: shadowR,
                    y: shadowY
                )
        }
        .overlay {
            RoundedRectangle(cornerRadius: r, style: .continuous)
                .stroke(Color.white.opacity(0.92), lineWidth: 1)
        }
    }
}

private struct PartnerGuardianBestiaryPage: View {
    @Binding var isPresented: Bool
    let monstersStoreData: Data
    @State private var selectedMonster: PartnerGuardianBestiaryEntry?
    @State private var selectedCategory: String = "全部"
    @State private var selectedUnlockFilter: PartnerGuardianUnlockFilter = .unlocked

    private var monsters: [InsightTamingMonster] {
        guard let rows = try? JSONDecoder().decode([InsightTamingMonster].self, from: monstersStoreData) else { return [] }
        return rows.filter { !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    private var allRows: [PartnerGuardianBestiaryEntry] {
        let templates = PartnerGuardianBestiaryEntry.templates
        let existing = monsters
        let hasAnyFiledTrouble = existing.contains { !$0.isPendingCase }
        let rows: [PartnerGuardianBestiaryEntry] = templates.map { template in
            let matched = existing.first { monster in
                PartnerGuardianBestiaryEntry.matchesTemplate(template, monsterName: monster.name)
            }
            return PartnerGuardianBestiaryEntry(
                template: template,
                sourceMonster: matched,
                hasAnyFiledTrouble: hasAnyFiledTrouble
            )
        }

        return rows.sorted { lhs, rhs in
            if lhs.statusRank != rhs.statusRank { return lhs.statusRank < rhs.statusRank }
            return lhs.name < rhs.name
        }
    }

    private var categoryTabs: [String] {
        var tabs = ["全部"]
        for t in PartnerGuardianBestiaryEntry.templates where !tabs.contains(t.category) {
            tabs.append(t.category)
        }
        return tabs
    }

    private var displayRows: [PartnerGuardianBestiaryEntry] {
        allRows.filter { row in
            let categoryMatched = selectedCategory == "全部" || row.category == selectedCategory
            let unlockMatched: Bool = {
                switch selectedUnlockFilter {
                case .unlocked: return row.status != .locked
                case .locked: return row.status == .locked
                }
            }()
            return categoryMatched && unlockMatched
        }
    }

    private var solvedMonsters: [PartnerGuardianBestiaryEntry] {
        allRows.filter { $0.status == .tamed }
    }

    private var tamingMonsters: [PartnerGuardianBestiaryEntry] {
        allRows.filter { $0.status == .taming }
    }

    private var lockedMonsters: [PartnerGuardianBestiaryEntry] {
        allRows.filter { $0.status == .locked }
    }

    var body: some View {
        let s = PartnerPage.scale(UIScreen.main.bounds.width)
        let sidePadding = 14 * s
        let gridSpacing = 12 * s
        let cardWidth = max(96 * s, (UIScreen.main.bounds.width - sidePadding * 2 - gridSpacing * 2) / 3)
        let contentTopInset = max(12 * s, AppSafeAreaInset.keyWindowTop() + 14 * s)
        NavigationStack {
            ZStack {
                Image("tmp_ 1")
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14 * s) {
                        countStrip(scale: s)
                        unlockFilterBar(scale: s)
                        categoryFilterBar(scale: s)

                        if displayRows.isEmpty {
                            emptyStateCard(scale: s)
                                .padding(.horizontal, sidePadding)
                        } else {
                            LazyVGrid(
                                columns: Array(repeating: GridItem(.fixed(cardWidth), spacing: gridSpacing), count: 3),
                                spacing: 12 * s
                            ) {
                                ForEach(displayRows, id: \.id) { monster in
                                    monsterCard(monster, scale: s, cardWidth: cardWidth)
                                }
                            }
                            .padding(.horizontal, sidePadding)
                        }

                        Spacer(minLength: 0)
                    }
                    .padding(.top, contentTopInset)
                    .padding(.bottom, AppSafeAreaInset.keyWindowBottom() + 18 * s)
                }
            }
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        isPresented = false
                    } label: {
                        Image(systemName: "chevron.left")
                            .gameFont(.section, scale: s)
                            .foregroundStyle(PartnerPage.textPrimary)
                            .frame(width: 38 * s, height: 38 * s)
                            .background {
                                Circle()
                                    .fill(Color.white.opacity(0.94))
                            }
                    }
                }
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 4 * s) {
                        Text("🐾")
                        Text("守护兽图鉴")
                    }
                    .gameFont(.statValue, scale: s)
                    .foregroundStyle(PartnerPage.textPrimary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Image(systemName: "square.and.arrow.up")
                        .gameFont(.subtitle, scale: s)
                        .foregroundStyle(PartnerPage.textPrimary)
                        .frame(width: 38 * s, height: 38 * s)
                        .background {
                            Circle()
                                .fill(Color.white.opacity(0.94))
                        }
                }
            }
            .fullScreenCover(
                isPresented: Binding(
                    get: { selectedMonster != nil },
                    set: { if !$0 { selectedMonster = nil } }
                )
            ) {
                if let monster = selectedMonster {
                    NavigationStack {
                        PartnerGuardianMonsterDetailPage(entry: monster)
                    }
                }
            }
        }
    }

    private func emptyStateCard(scale: CGFloat) -> some View {
        VStack(spacing: 8 * scale) {
            Text("📚")
                .gameFont(.heroLarge, scale: scale)
            Text("当前筛选下暂无守护兽")
                .gameFont(.subtitle, scale: scale)
                .foregroundStyle(PartnerPage.textPrimary)
            Text("可切换分类或解锁状态查看其它守护兽。")
                .gameFont(.body, scale: scale)
                .foregroundStyle(PartnerPage.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 14 * scale)
        .padding(.vertical, 18 * scale)
        .background(Color.white.opacity(0.9), in: RoundedRectangle(cornerRadius: 16 * scale, style: .continuous))
    }

    private func unlockFilterBar(scale: CGFloat) -> some View {
        HStack(spacing: 8 * scale) {
            unlockFilterButton(.unlocked, title: "已解锁", scale: scale)
            unlockFilterButton(.locked, title: "未解锁", scale: scale)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14 * scale)
    }

    private func unlockFilterButton(_ filter: PartnerGuardianUnlockFilter, title: String, scale: CGFloat) -> some View {
        let selected = selectedUnlockFilter == filter
        return Button {
            selectedUnlockFilter = filter
        } label: {
            Text(title)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(selected ? .white : PartnerPage.textPrimary)
                .padding(.horizontal, 12 * scale)
                .padding(.vertical, 7 * scale)
                .background(
                    Capsule(style: .continuous)
                        .fill(selected ? Color(red: 0.25, green: 0.52, blue: 0.82) : Color.white.opacity(0.86))
                )
                .overlay(
                    Capsule(style: .continuous)
                        .stroke(Color.white.opacity(selected ? 0 : 0.65), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }

    private func categoryFilterBar(scale: CGFloat) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8 * scale) {
                ForEach(categoryTabs, id: \.self) { category in
                    let selected = selectedCategory == category
                    Button {
                        selectedCategory = category
                    } label: {
                        Text(category)
                            .gameFont(.hint, scale: scale)
                            .foregroundStyle(selected ? .white : PartnerPage.textPrimary)
                            .padding(.horizontal, 12 * scale)
                            .padding(.vertical, 7 * scale)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(selected ? PartnerPage.brandGreen : Color.white.opacity(0.86))
                            )
                            .overlay(
                                Capsule(style: .continuous)
                                    .stroke(Color.white.opacity(selected ? 0 : 0.65), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14 * scale)
        }
    }

    private func countStrip(scale: CGFloat) -> some View {
        HStack {
            countItem(label: "已驯服", value: solvedMonsters.count, color: PartnerPage.brandGreen, scale: scale)
            Spacer(minLength: 0)
            countItem(label: "驯服中", value: tamingMonsters.count, color: PartnerPage.hungerBarOrange, scale: scale)
            Spacer(minLength: 0)
            countItem(label: "未解锁", value: lockedMonsters.count, color: Color(red: 0.25, green: 0.52, blue: 0.82), scale: scale)
        }
        .padding(.horizontal, 16 * scale)
        .padding(.vertical, 12 * scale)
        .background(Color.white.opacity(0.86), in: RoundedRectangle(cornerRadius: 12 * scale, style: .continuous))
        .padding(.horizontal, 14 * scale)
    }

    private func countItem(label: String, value: Int, color: Color, scale: CGFloat) -> some View {
        HStack(spacing: 2 * scale) {
            Text("\(label)：")
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(PartnerPage.textSecondary)
            Text("\(max(0, value))只")
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(color)
        }
    }

    private func monsterCard(_ monster: PartnerGuardianBestiaryEntry, scale: CGFloat, cardWidth: CGFloat) -> some View {
        return Button {
            selectedMonster = monster
        } label: {
            VStack(alignment: .leading, spacing: 8 * scale) {
                Text(monster.status == .locked ? "🔒 待驯服" : "🐉 \(monster.name)")
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(PartnerPage.textPrimary)
                    .lineLimit(1)

                RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                    .fill(Color.white.opacity(0.78))
                    .frame(height: 78 * scale)
                    .overlay {
                        if monster.status == .locked {
                            ZStack {
                                Image(monster.imageAsset)
                                    .resizable()
                                    .scaledToFit()
                                    .padding(8 * scale)
                                    .opacity(0.18)
                                    .saturation(0)
                                Image(systemName: "lock.fill")
                                    .gameFont(.subtitle, scale: scale)
                                    .foregroundStyle(Color.gray.opacity(0.72))
                            }
                        } else {
                            Image(monster.imageAsset)
                                .resizable()
                                .scaledToFit()
                                .padding(6 * scale)
                        }
                    }

                if monster.status == .locked {
                    Text("新怪兽")
                        .gameFont(.hint, scale: scale)
                        .foregroundStyle(Color(red: 0.18, green: 0.48, blue: 0.84))
                } else if monster.status == .tamed {
                    Text("✅ 已驯服")
                        .gameFont(.hint, scale: scale)
                        .foregroundStyle(PartnerPage.brandGreen)
                } else {
                    Text("🛠️ 驯服中")
                        .gameFont(.hint, scale: scale)
                        .foregroundStyle(PartnerPage.hungerBarOrange)
                }

                if monster.status == .locked {
                    Text("语录：等待你驯服")
                        .gameFont(.caption, scale: scale)
                        .foregroundStyle(PartnerPage.textSecondary)
                        .lineLimit(1)
                } else if monster.status == .tamed {
                    Text("语录：\(monster.currentStageLabel)")
                        .gameFont(.caption, scale: scale)
                        .foregroundStyle(PartnerPage.textSecondary)
                        .lineLimit(2)
                } else {
                    Text("驯服进度：\(Int((monster.progress * 100).rounded()))%")
                        .gameFont(.caption, scale: scale)
                        .foregroundStyle(PartnerPage.textSecondary)
                        .lineLimit(1)
                }
            }
            .padding(10 * scale)
            .frame(width: cardWidth, alignment: .leading)
            .background(Color.white.opacity(0.9), in: RoundedRectangle(cornerRadius: 16 * scale, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                    .stroke(Color.white.opacity(0.7), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.08), radius: 4 * scale, x: 0, y: 1 * scale)
        }
        .buttonStyle(.plain)
    }
}

private struct PartnerGuardianMonsterDetailPage: View {
    let entry: PartnerGuardianBestiaryEntry
    @Environment(\.dismiss) private var dismiss
    @State private var selectedRevision: TroubleVersionRevision?
    @State private var showRevisionDetail: Bool = false

    private var solved: Bool {
        entry.status == .tamed
    }

    private var archiveDateText: String {
        let ts = entry.sourceMonster?.versionHistory.revisions.last?.createdAt ?? Date().timeIntervalSince1970
        let d = Date(timeIntervalSince1970: ts)
        let f = DateFormatter()
        f.dateFormat = "yyyy.MM.dd"
        return f.string(from: d)
    }

    private var weaknessText: String {
        let line = entry.sourceMonster?.statusLine.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !line.isEmpty { return line }
        return entry.weakness
    }

    private var firstFiledDateText: String {
        let ts = entry.sourceMonster?.versionHistory.revisions.map(\.createdAt).min() ?? Date().timeIntervalSince1970
        return yyyyMMddText(ts)
    }

    private var totalTamedCount: Int {
        let count = entry.sourceMonster?.versionHistory.revisions.count ?? 0
        return max(1, count)
    }

    private var battleOfficerTitle: String {
        let v = entry.sourceMonster?.strategicBlueprint?.summonedExpert?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return v.isEmpty ? "全局模式洞察" : v
    }

    private var battleInsightText: String {
        if let history = entry.sourceMonster?.chatHistory {
            let assistantLines = history
                .filter { $0.role == "assistant" }
                .map { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            if let latest = assistantLines.last {
                return String(latest.prefix(130))
            }
        }
        let stage = entry.sourceMonster?.currentStageLabel.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !stage.isEmpty {
            return "当前关键阶段：\(stage)。\(weaknessText)"
        }
        return weaknessText
    }

    private struct TimelineRecord: Identifiable {
        let id: String
        let title: String
        let body: String
        let revision: TroubleVersionRevision?
    }

    private var timelineRows: [TimelineRecord] {
        let revisions = entry.sourceMonster?.versionHistory.revisions ?? []
        if revisions.isEmpty {
            return [
                TimelineRecord(
                    id: "fallback-empty",
                    title: "首次立案：\(firstFiledDateText)",
                    body: "暂无结构化驯服记录，继续推进可自动沉淀过程档案。",
                    revision: nil
                ),
            ]
        }
        return revisions
            .sorted(by: { $0.createdAt > $1.createdAt })
            .prefix(4)
            .map { rev in
                let date = yyyyMMddText(rev.createdAt)
                let trigger = rev.trigger.trimmingCharacters(in: .whitespacesAndNewlines)
                let reason = rev.reason.trimmingCharacters(in: .whitespacesAndNewlines)
                return TimelineRecord(
                    id: rev.id,
                    title: "\(date) · \(trigger.isEmpty ? "阶段推进" : trigger)",
                    body: reason.isEmpty ? "（无备注）" : reason,
                    revision: rev
                )
            }
    }

    private func yyyyMMddText(_ ts: TimeInterval) -> String {
        let d = Date(timeIntervalSince1970: ts)
        let f = DateFormatter()
        f.dateFormat = "yyyy.MM.dd"
        return f.string(from: d)
    }

    private func wireframeSectionCard(
        title: String,
        icon: String,
        scale: CGFloat,
        content: AnyView
    ) -> some View {
        VStack(alignment: .leading, spacing: 10 * scale) {
            HStack(spacing: 6 * scale) {
                Text(icon)
                Text(title)
                    .font(.system(size: 20 / 473 * 18 * scale / (20 / 473), weight: .bold))
                    .foregroundStyle(PartnerPage.textPrimary)
                Spacer(minLength: 0)
            }
            content
        }
        .padding(14 * scale)
        .background(Color.white.opacity(0.94), in: RoundedRectangle(cornerRadius: 14 * scale, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                .stroke(Color.black.opacity(0.18), lineWidth: 1)
        )
    }

    private func statusOverviewSection(scale: CGFloat) -> some View {
        wireframeSectionCard(title: "守护概况", icon: "🐉", scale: scale, content: AnyView(
            VStack(alignment: .leading, spacing: 8 * scale) {
                Text("状态：\(solved ? "✅ 已驯服" : (entry.status == .locked ? "🔒 待驯服" : "🛠 驯服中"))    累计驯服：\(totalTamedCount)次    首次立案：\(firstFiledDateText)")
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(PartnerPage.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text("核心弱点：\(entry.weakness)")
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(PartnerPage.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(10 * scale)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 10 * scale, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10 * scale, style: .continuous)
                    .stroke(Color.black.opacity(0.15), lineWidth: 1)
            )
        ))
    }

    private func battleInsightSection(scale: CGFloat) -> some View {
        wireframeSectionCard(title: "战报官 · \(battleOfficerTitle)", icon: "🧠", scale: scale, content: AnyView(
            Text(battleInsightText)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(PartnerPage.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10 * scale)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 10 * scale, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10 * scale, style: .continuous)
                        .stroke(Color.black.opacity(0.15), lineWidth: 1)
                )
        ))
    }

    private func timelineSection(scale: CGFloat) -> some View {
        wireframeSectionCard(title: "驯服历程 · 时间轴", icon: "📜", scale: scale, content: AnyView(
            VStack(alignment: .leading, spacing: 8 * scale) {
                ForEach(Array(timelineRows.enumerated()), id: \.offset) { _, row in
                    VStack(alignment: .leading, spacing: 6 * scale) {
                        Text(row.title)
                            .gameFont(.chip, scale: scale)
                            .foregroundStyle(PartnerPage.textPrimary)
                        Text(row.body)
                            .gameFont(.chip, scale: scale)
                            .foregroundStyle(PartnerPage.textSecondary)
                        Button {
                            selectedRevision = row.revision
                            showRevisionDetail = true
                        } label: {
                            Text("查看详情")
                                .gameFont(.chip, scale: scale)
                                .foregroundStyle(Color(red: 0.20, green: 0.52, blue: 0.88))
                                .padding(.horizontal, 10 * scale)
                                .padding(.vertical, 5 * scale)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(Color(red: 0.90, green: 0.95, blue: 1.0))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10 * scale)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 10 * scale, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10 * scale, style: .continuous)
                            .stroke(Color.black.opacity(0.15), lineWidth: 1)
                    )
                }
            }
        ))
    }

    var body: some View {
        let s = PartnerPage.scale(UIScreen.main.bounds.width)
        let detailTopInset = max(34 * s, AppSafeAreaInset.keyWindowTop() + 12 * s)
        ZStack {
            Image("tmp_ 1")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 14 * s) {
                    topProfileCard(scale: s)
                    statusOverviewSection(scale: s)
                    battleInsightSection(scale: s)
                    timelineSection(scale: s)
                    Spacer(minLength: AppSafeAreaInset.keyWindowBottom() + 10 * s)
                }
                .padding(.horizontal, 12 * s)
                .padding(.top, detailTopInset)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .gameFont(.section, scale: s)
                }
            }
            ToolbarItem(placement: .principal) {
                Text("\(entry.name) · 专属档案")
                    .gameFont(.section, scale: s)
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                Image(systemName: "arrow.clockwise")
                Image(systemName: "arrowshape.turn.up.right")
            }
        }
        .fullScreenCover(isPresented: $showRevisionDetail, onDismiss: {
            selectedRevision = nil
        }) {
            NavigationStack {
                PartnerGuardianRevisionDetailPage(entry: entry, revision: selectedRevision)
            }
        }
    }

    private func topProfileCard(scale: CGFloat) -> some View {
        HStack(spacing: 10 * scale) {
            RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                .fill(Color.white.opacity(0.88))
                .frame(width: 160 * scale, height: 146 * scale)
                .overlay {
                    Image(entry.imageAsset)
                        .resizable()
                        .scaledToFit()
                        .padding(8 * scale)
                        .opacity(entry.status == .locked ? 0.35 : 1)
                }

            VStack(alignment: .leading, spacing: 7 * scale) {
                Text(entry.name)
                    .font(.system(size: 30 / 473 * 24 * scale / (30 / 473), weight: .heavy))
                    .foregroundStyle(PartnerPage.textPrimary)
                    .lineLimit(1)
                HStack(spacing: 4 * scale) {
                    Text("状态：")
                    Text(entry.status == .locked ? "🔒 待立案" : (solved ? "✅ 已驯服" : "🛠️ 驯服中"))
                        .foregroundStyle(entry.status == .locked ? PartnerPage.textTertiary : (solved ? PartnerPage.brandGreen : PartnerPage.hungerBarOrange))
                }
                .gameFont(.subtitle, scale: scale)
                HStack(spacing: 4 * scale) {
                    Text("驯服达成日期：")
                    Text(archiveDateText)
                        .foregroundStyle(PartnerPage.brandGreen)
                }
                .gameFont(.rowTitle, scale: scale)
            }
            Spacer(minLength: 0)
        }
        .padding(12 * scale)
        .background(Color.white.opacity(0.92), in: RoundedRectangle(cornerRadius: 20 * scale, style: .continuous))
    }
}

private struct PartnerGuardianRevisionDetailPage: View {
    let entry: PartnerGuardianBestiaryEntry
    let revision: TroubleVersionRevision?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.applicationIntent) private var applicationIntent
    private var tamingMonstersStoreData: Data { applicationIntent.productionFlowViewState.tamingMonstersData }
    @State private var showGuardianBestiary: Bool = false

    private var dateText: String {
        guard let revision else { return "未记录" }
        let f = DateFormatter()
        f.dateFormat = "yyyy.MM.dd"
        return f.string(from: Date(timeIntervalSince1970: revision.createdAt))
    }

    private var triggerText: String {
        let raw = revision?.trigger.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return raw.isEmpty ? "暂无来源烦恼记录" : raw
    }

    private var insightText: String {
        let raw = revision?.reason.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !raw.isEmpty { return raw }
        let stage = entry.sourceMonster?.currentStageLabel.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return stage.isEmpty ? "暂无洞察内容" : "当前阶段：\(stage)"
    }

    private var hasCommittedConvertedSOP: Bool {
        guard let monster = entry.sourceMonster else { return false }
        if monster.strategicBlueprint != nil { return true }
        if monster.statusLine.contains("SOP 已同步") || monster.statusLine.contains("深度 SOP 已立案") { return true }
        return monster.chatHistory.contains { msg in
            msg.role == "user"
                && (msg.text.contains("一键转换SOP") || msg.text.contains("生成解决方案"))
        }
    }

    private var sopLines: [String] {
        guard hasCommittedConvertedSOP else { return [] }
        let rows = entry.sourceMonster?.sopSteps.map { $0.content.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty } ?? []
        return Array(rows.prefix(3))
    }

    private var revisionDisplayIndex: Int {
        guard
            let revision,
            let revisions = entry.sourceMonster?.versionHistory.revisions,
            !revisions.isEmpty
        else { return 1 }
        let ordered = revisions.sorted(by: { $0.createdAt < $1.createdAt })
        guard let idx = ordered.firstIndex(where: { $0.id == revision.id }) else { return max(1, ordered.count) }
        return idx + 1
    }

    @ViewBuilder
    private func revisionDetailScrollContent(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 12 * s) {
            sectionCard(number: "01", title: "立案信息", titleColor: Color(red: 0.76, green: 0.48, blue: 0.14), scale: s) {
                HStack(spacing: 10 * s) {
                    VStack(spacing: 8 * s) {
                        infoRow(icon: "calendar", text: "立案时间：\(dateText)", scale: s)
                        infoRow(icon: "questionmark", text: "来源烦恼：\(triggerText)", scale: s)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Image(entry.imageAsset)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 94 * s, height: 94 * s)
                }
            }

            sectionCard(number: "02", title: "AI 深度洞察", titleColor: Color(red: 0.16, green: 0.45, blue: 0.80), scale: s) {
                Text(insightText)
                    .gameFont(.subtitle, scale: s)
                    .foregroundStyle(Color(red: 0.18, green: 0.24, blue: 0.34))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12 * s)
                    .background(Color(red: 0.92, green: 0.96, blue: 1.0), in: RoundedRectangle(cornerRadius: 12 * s, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                            .stroke(Color(red: 0.70, green: 0.84, blue: 0.94), lineWidth: 1)
                    )
            }

            sectionCard(number: "03", title: "专属作战 SOP", titleColor: Color(red: 0.19, green: 0.55, blue: 0.26), scale: s) {
                VStack(alignment: .leading, spacing: 6 * s) {
                    if sopLines.isEmpty {
                        Text("暂无")
                    } else {
                        ForEach(Array(sopLines.enumerated()), id: \.offset) { idx, line in
                            let prefix = idx == 1 ? "☁️" : "✅"
                            let stepText = idx == 1 ? "复盘感悟" : "第\(idx + 1)步"
                            Text("\(prefix) \(stepText)：\(line)")
                        }
                    }
                }
                .gameFont(.rowTitle, scale: s)
                .foregroundStyle(Color(red: 0.20, green: 0.24, blue: 0.18))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12 * s)
                .background(Color(red: 0.95, green: 0.98, blue: 0.92), in: RoundedRectangle(cornerRadius: 12 * s, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                        .stroke(Color(red: 0.82, green: 0.90, blue: 0.76), lineWidth: 1)
                )
            }

            sectionCard(number: "04", title: "驯服掉落 · 专属神卡", titleColor: Color(red: 0.78, green: 0.49, blue: 0.15), scale: s) {
                HStack(spacing: 12 * s) {
                    RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                        .fill(Color.white.opacity(0.97))
                        .frame(width: 96 * s, height: 96 * s)
                        .overlay(
                            Image(systemName: "message.fill")
                                .font(.system(size: 46 * s, weight: .semibold))
                                .foregroundStyle(Color(red: 0.70, green: 0.74, blue: 0.78))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                                .stroke(Color(red: 0.90, green: 0.90, blue: 0.90), lineWidth: 1)
                        )

                    VStack(alignment: .leading, spacing: 8 * s) {
                        Text("💡 先完成再完美")
                            .gameFont(.statValue, scale: s)
                            .foregroundStyle(Color(red: 0.78, green: 0.53, blue: 0.14))
                        Text("核心真谛：")
                            .gameFont(.subtitle, scale: s)
                            .foregroundStyle(Color(red: 0.22, green: 0.22, blue: 0.22))
                        Text("完美不是一次性写出，是迭代改出")
                            .gameFont(.rowTitle, scale: s)
                            .foregroundStyle(Color(red: 0.24, green: 0.24, blue: 0.24))
                            .fixedSize(horizontal: false, vertical: true)
                        Button {
                            showGuardianBestiary = true
                        } label: {
                            Text("查看完整卡牌图鉴 →")
                                .gameFont(.section, scale: s)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 9 * s)
                                .background(
                                    LinearGradient(
                                        colors: [Color(red: 0.97, green: 0.72, blue: 0.31), Color(red: 0.93, green: 0.52, blue: 0.15)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    ),
                                    in: Capsule(style: .continuous)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(.horizontal, 14 * s)
        .padding(.top, AppSafeAreaInset.keyWindowTop() + 14 * s)
        .padding(.bottom, AppSafeAreaInset.keyWindowBottom() + 16 * s)
    }

    var body: some View {
        let s = PartnerPage.scale(UIScreen.main.bounds.width)
        ZStack {
            Image("tmp_ 1")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                revisionDetailScrollContent(scale: s)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .gameFont(.section, scale: s)
                        .foregroundStyle(Color(red: 0.20, green: 0.34, blue: 0.58))
                        .frame(width: 38 * s, height: 38 * s)
                        .background(Color.white.opacity(0.93), in: Circle())
                }
            }
            ToolbarItem(placement: .principal) {
                Text("\(entry.name) · 第\(revisionDisplayIndex)次驯服记录")
                    .gameFont(.section, scale: s)
                    .foregroundStyle(Color(red: 0.20, green: 0.34, blue: 0.58))
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                Image(systemName: "doc.text.magnifyingglass")
                    .gameFont(.rowTitle, scale: s)
                    .foregroundStyle(Color(red: 0.20, green: 0.34, blue: 0.58))
                    .frame(width: 34 * s, height: 34 * s)
                    .background(Color.white.opacity(0.93), in: Circle())
                Image(systemName: "arrowshape.turn.up.right")
                    .gameFont(.rowTitle, scale: s)
                    .foregroundStyle(Color(red: 0.20, green: 0.34, blue: 0.58))
                    .frame(width: 34 * s, height: 34 * s)
                    .background(Color.white.opacity(0.93), in: Circle())
            }
        }
        .fullScreenCover(isPresented: $showGuardianBestiary) {
            PartnerGuardianBestiaryPage(
                isPresented: $showGuardianBestiary,
                monstersStoreData: tamingMonstersStoreData
            )
        }
    }

    private func sectionCard<Content: View>(
        number: String,
        title: String,
        titleColor: Color,
        scale: CGFloat,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10 * scale) {
            HStack(spacing: 8 * scale) {
                Text(number)
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 9 * scale)
                    .padding(.vertical, 5 * scale)
                    .background(
                        RoundedRectangle(cornerRadius: 9 * scale, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color(red: 1.0, green: 0.83, blue: 0.24), Color(red: 0.96, green: 0.62, blue: 0.13)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    )
                Text(title)
                    .font(.system(size: 33 / 473 * 18 * scale / (33 / 473), weight: .heavy))
                    .foregroundStyle(titleColor)
                Spacer(minLength: 0)
            }
            content()
        }
        .padding(12 * scale)
        .background(Color.white.opacity(0.94), in: RoundedRectangle(cornerRadius: 18 * scale, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                .stroke(Color(red: 0.88, green: 0.89, blue: 0.84), lineWidth: 1)
        )
    }

    private func infoRow(icon: String, text: String, scale: CGFloat) -> some View {
        HStack(spacing: 8 * scale) {
            Image(systemName: icon)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(Color(red: 0.93, green: 0.56, blue: 0.25))
                .frame(width: 22 * scale, height: 22 * scale)
                .background(Color(red: 1.0, green: 0.98, blue: 0.93), in: RoundedRectangle(cornerRadius: 6 * scale, style: .continuous))
            Text(text)
                .gameFont(.subtitle, scale: scale)
                .foregroundStyle(Color(red: 0.46, green: 0.34, blue: 0.20))
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 10 * scale)
        .padding(.vertical, 9 * scale)
        .background(Color(red: 0.99, green: 0.96, blue: 0.90), in: RoundedRectangle(cornerRadius: 10 * scale, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10 * scale, style: .continuous)
                .stroke(Color(red: 0.94, green: 0.87, blue: 0.74), lineWidth: 1)
        )
    }
}

private enum PartnerGuardianDisplayStatus {
    case locked
    case taming
    case tamed
}

private struct PartnerGuardianBestiaryEntry: Identifiable {
    struct Template {
        let id: String
        let name: String
        let category: String
        let weakness: String
        let imageAsset: String
    }

    static let imagePool = ["cbe4", "17ec", "8832", "8183", "3039", "225e", "7443", "f5ec", "d93", "797"]

    static let templates: [Template] = {
        GuardianBeast.fullCatalog().enumerated().map { idx, beast in
            return Template(
                id: "catalog-\(idx)",
                name: beast.name,
                category: beast.category,
                weakness: beast.weakness,
                imageAsset: imagePool[idx % imagePool.count]
            )
        }
    }()

    static func matchesTemplate(_ template: Template, monsterName: String) -> Bool {
        let normalizedMonster = normalize(monsterName)
        let normalizedTemplate = normalize(template.name)
        if normalizedMonster == normalizedTemplate { return true }
        if normalizedMonster.contains(normalizedTemplate) || normalizedTemplate.contains(normalizedMonster) { return true }
        let matched = GuardianBeast.matchedBeastName(for: monsterName) ?? ""
        let normalizedMatched = normalize(matched.hasSuffix("兽") ? String(matched.dropLast()) : matched)
        return !normalizedMatched.isEmpty && normalizedMatched == normalizedTemplate
    }

    private static func normalize(_ raw: String) -> String {
        raw
            .replacingOccurrences(of: "兽", with: "")
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "　", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
    }

    let id: String
    let name: String
    let category: String
    let weakness: String
    let imageAsset: String
    let status: PartnerGuardianDisplayStatus
    let progress: Double
    let currentStageLabel: String
    let sourceMonster: InsightTamingMonster?

    var statusRank: Int {
        switch status {
        case .tamed: return 0
        case .taming: return 1
        case .locked: return 2
        }
    }

    init(template: Template, sourceMonster: InsightTamingMonster?, hasAnyFiledTrouble: Bool) {
        self.id = template.id
        self.name = template.name
        self.category = template.category
        self.weakness = template.weakness
        self.imageAsset = template.imageAsset
        self.sourceMonster = sourceMonster
        let solved = sourceMonster.map { $0.progress >= 0.999 || $0.statusLine.contains("已完成") || $0.statusLine.contains("已驯服") } ?? false
        let pending = sourceMonster?.isPendingCase ?? true
        let shouldAutoUnlockDelayBeast = template.name == "拖延兽" && hasAnyFiledTrouble
        if solved {
            status = .tamed
        } else if shouldAutoUnlockDelayBeast {
            status = .taming
        } else if pending {
            status = .locked
        } else {
            status = .taming
        }
        if let src = sourceMonster {
            progress = src.progress
            currentStageLabel = src.currentStageLabel
        } else if shouldAutoUnlockDelayBeast {
            progress = 0.01
            currentStageLabel = "已根据立案自动解锁"
        } else {
            progress = 0
            currentStageLabel = "等待你在认知页立案"
        }
    }
}

private enum PartnerGuardianUnlockFilter {
    case unlocked
    case locked
}

private struct PartnerConfidePage: View {
    @Binding var isPresented: Bool
    @State private var draft: String = ""
    @State private var messages: [String] = ["伙伴：我在，慢慢说，我会一直听你。"]

    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(Array(messages.enumerated()), id: \.offset) { _, msg in
                            Text(msg)
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(Color(red: 0.16, green: 0.20, blue: 0.28))
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.white.opacity(0.92), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.top, 10)
                }

                HStack(spacing: 8) {
                    TextField("把想说的告诉伙伴…", text: $draft)
                        .textFieldStyle(.roundedBorder)
                    Button("发送") {
                        let trimmed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        messages.append("你：\(trimmed)")
                        messages.append("伙伴：收到，我会陪你把这件事走完。")
                        draft = ""
                    }
                    .font(.system(size: 14, weight: .bold))
                }
                .padding(.horizontal, 14)
                .padding(.bottom, AppSafeAreaInset.keyWindowBottom() + 8)
            }
            .background(
                LinearGradient(
                    colors: [PartnerPage.skyBlueTop, PartnerPage.mintBottom],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
            )
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("关闭") { isPresented = false }
                }
                ToolbarItem(placement: .principal) {
                    Text("伙伴倾诉")
                        .font(.system(size: 17, weight: .bold))
                }
            }
        }
    }
}

private struct PartnerBlindBoxOpenPage: View {
    @Binding var isPresented: Bool

    var body: some View {
        let w = UIScreen.main.bounds.width
        let s = PartnerPage.scale(w)
        ZStack {
            Color(red: 0.96, green: 0.96, blue: 0.97).ignoresSafeArea()
            VStack(spacing: 0) {
                Spacer().frame(height: 56 * s)
                topBar(scale: s)
                    .padding(.horizontal, 16 * s)

                HStack(spacing: 6 * s) {
                    Text("🎁")
                    Text("盲盒开启")
                        .font(.system(size: 44 / 473 * 34 * s / (44 / 473), weight: .heavy))
                        .foregroundStyle(Color(red: 0.18, green: 0.22, blue: 0.28))
                }
                .padding(.top, 28 * s)

                Image(PartnerPage.blindBoxAsset)
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 300 * s, height: 300 * s)
                    .padding(.top, 14 * s)

                Text("✨（ 盒子摇晃特效 ）✨")
                    .gameFont(.subtitle, scale: s)
                    .foregroundStyle(Color(red: 0.56, green: 0.52, blue: 0.44))
                    .padding(.top, 8 * s)

                rewardCard(scale: s)
                    .padding(.horizontal, 20 * s)
                    .padding(.top, 22 * s)

                Spacer(minLength: 20 * s)

                Button {
                    isPresented = false
                } label: {
                    Text("收下")
                        .font(.system(size: 22 / 473 * 20 * s / (22 / 473), weight: .heavy))
                        .foregroundStyle(Color.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16 * s)
                        .background(
                            RoundedRectangle(cornerRadius: 20 * s, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [Color(red: 0.30, green: 0.54, blue: 0.97), Color(red: 0.22, green: 0.45, blue: 0.93)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                        )
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 20 * s)
                .padding(.bottom, 26 * s)
            }
        }
    }

    private func rewardCard(scale: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 12 * scale) {
            Text("恭喜获得：")
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(Color(red: 0.22, green: 0.22, blue: 0.24))

            rewardRow(icon: "moon.fill", text: "金币  +188", scale: scale)
            rewardPetRow(scale: scale)
            rewardRow(icon: "puzzlepiece.extension.fill", text: "卡牌碎片【连击】 x1", scale: scale)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 22 * scale)
        .padding(.vertical, 18 * scale)
        .background(
            RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                .fill(Color.white.opacity(0.95))
        )
        .overlay {
            RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                .strokeBorder(Color.white.opacity(0.9), lineWidth: 1)
        }
    }

    private func rewardRow(icon: String, text: String, scale: CGFloat) -> some View {
        HStack(spacing: 10 * scale) {
            Image(systemName: icon)
                .gameFont(.statValue, scale: scale)
                .foregroundStyle(Color(red: 0.45, green: 0.45, blue: 0.48))
                .frame(width: 26 * scale)
            Text(text)
                .font(.system(size: 36 / 473 * 18 * scale / (36 / 473), weight: .heavy))
                .foregroundStyle(Color(red: 0.16, green: 0.18, blue: 0.22))
        }
    }

    private func rewardPetRow(scale: CGFloat) -> some View {
        HStack(spacing: 10 * scale) {
            Image(PartnerPage.blindBoxPetAsset)
                .renderingMode(.original)
                .resizable()
                .scaledToFit()
                .frame(width: 26 * scale, height: 26 * scale)
            Text("宠物食物  x2")
                .font(.system(size: 36 / 473 * 18 * scale / (36 / 473), weight: .heavy))
                .foregroundStyle(Color(red: 0.16, green: 0.18, blue: 0.22))
        }
    }

    private func topBar(scale: CGFloat) -> some View {
        HStack {
            roundBtn("chevron.left", scale: scale) { isPresented = false }
            Spacer(minLength: 0)
            HStack(spacing: 8 * scale) {
                roundBtn("arrow.clockwise", scale: scale) {}
                roundBtn("arrowshape.turn.up.right", scale: scale) {}
            }
        }
    }

    private func roundBtn(_ icon: String, scale: CGFloat, onTap: @escaping () -> Void) -> some View {
        Button(action: onTap) {
            Image(systemName: icon)
                .gameFont(.section, scale: scale)
                .foregroundStyle(Color(red: 0.12, green: 0.16, blue: 0.2))
                .frame(width: 46 * scale, height: 46 * scale)
                .background(
                    RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                        .fill(Color.white.opacity(0.98))
                        .shadow(color: .black.opacity(0.08), radius: 6 * scale, y: 2 * scale)
                )
        }
        .buttonStyle(.plain)
    }
}
