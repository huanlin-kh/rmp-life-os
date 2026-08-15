//
//  HonorHallPageLayout.swift
//  mylifeos
//
//  荣耀 tab 主页 —「荣耀殿堂」设计稿 473pt 基准；全屏底图 0c9f。
//  素材：d21、d6da、fee5、409、270、f80、7b3、8a、633f、602、747；段位徽章用 rankBadgeAsset。
//

import SwiftUI
import UIKit

// MARK: - Tokens

private enum HH {
    static func scale(_ w: CGFloat) -> CGFloat { GamePageTypography.scale(for: w) }

    static let ink = Color(red: 0x1A / 255, green: 0x3A / 255, blue: 0x5C / 255)
    static let inkSoft = Color(red: 0x4A / 255, green: 0x6A / 255, blue: 0x88 / 255)
    static let muted = Color(red: 0x7A / 255, green: 0x8E / 255, blue: 0xA8 / 255)
    static let primary = Color(red: 0x4A / 255, green: 0x90 / 255, blue: 0xE2 / 255)
    static let primaryDeep = Color(red: 0x2E / 255, green: 0x6B / 255, blue: 0xB8 / 255)
    static let winBlue = Color(red: 0x2E / 255, green: 0x7B / 255, blue: 0xE8 / 255)
    static let accentGreen = Color(red: 0x22 / 255, green: 0xA8 / 255, blue: 0x5A / 255)
    static let goldCoin = Color(red: 0xF0 / 255, green: 0xA8 / 255, blue: 0x28 / 255)
    static let blueGem = Color(red: 0x3A / 255, green: 0x7A / 255, blue: 0xE8 / 255)

    static let pagePad: CGFloat = 14
    /// 木牌标题素材在刘海下沿的额外间距（× scale）
    static let hallTitleBelowSafeTop: CGFloat = 4
    static let cardRadius: CGFloat = 20
    /// 模块卡片之间的垂直间距
    static let cardSpacing: CGFloat = 12
    static let hdTreasureChest = "已移除背景的9feebb75-c80e-478d-aaa0-489f5ebb56c7"
    /// 区块标题：纯黑（不用灰）
    static let titleBlack = Color(red: 0.08, green: 0.10, blue: 0.14)

    /// 卡片内正文/图标放大（区块标题 `.section` 仍用原始 `scale`）
    static let contentScaleBoost: CGFloat = 1.22

    static var glassGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color.white.opacity(0.92),
                Color.white.opacity(0.78),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// 复盘宝箱卡：略更透，露出底图
    static var reviewChestGlassGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color.white.opacity(0.84),
                Color.white.opacity(0.70),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var innerGlassGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color.white.opacity(0.88),
                Color.white.opacity(0.72),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var glassStroke: LinearGradient {
        LinearGradient(
            colors: [
                Color.white.opacity(0.95),
                Color(red: 0.82, green: 0.90, blue: 0.98).opacity(0.55),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

// MARK: - Page

struct HonorHallPageContent: View {
    @Environment(\.applicationIntent) private var applicationIntent
    private var tasksStore: String { applicationIntent.productionFlowViewState.tasksStore }
    let scale: CGFloat
    let topInset: CGFloat
    let onOpenLoot: () -> Void
    let onOpenSettings: () -> Void
    let onOpenRankDetail: () -> Void

    private var decodedTasks: [TaskItem] { honorHallDecodedTasks(from: tasksStore) }
    private var rankTitle: String { applicationIntent.actionGameState.currentRank.name }

    private var rankProgressFraction: CGFloat {
        let cur = applicationIntent.actionGameState.competitiveScore
        let low = applicationIntent.actionGameState.currentRank.currentThreshold
        let high = applicationIntent.actionGameState.currentRank.nextThreshold ?? max(low + 1, cur + 1)
        let span = max(1, high - low)
        return CGFloat(min(max(0, cur - low), span)) / CGFloat(span)
    }

    private var rankProgressLabel: String {
        let cur = applicationIntent.actionGameState.competitiveScore
        let high = applicationIntent.actionGameState.currentRank.nextThreshold ?? cur
        return "\(cur) / \(high)"
    }

    private var pointsToNextRank: Int {
        guard let next = applicationIntent.actionGameState.currentRank.nextThreshold else { return 0 }
        return max(0, next - applicationIntent.actionGameState.competitiveScore)
    }

    private var challengeStats: (joined: Int, wins: Int, winRate: Int, levels: Int, focusLabel: String) {
        let completed = decodedTasks.filter { $0.status == .completed }
        let joined = max(12, completed.count)
        let wins = max(8, Int((Double(joined) * 0.67).rounded()))
        let winRate = joined > 0 ? min(99, Int((Double(wins) / Double(joined) * 100).rounded())) : 67
        let levels = max(28, completed.count)
        let focusMinutes = completed.reduce(0) { partial, task in
            partial + max(1, Int((Double(task.actualSeconds ?? task.estimatedMinutes * 60) / 60.0).rounded()))
        }
        let hours = focusMinutes / 60
        let mins = focusMinutes % 60
        let focusLabel = focusMinutes > 0 ? "\(hours) 时 \(mins) 分" : "23 时 45 分"
        return (joined, wins, winRate, levels, focusLabel)
    }

    /// 木牌「荣耀殿堂」紧贴刘海下沿，仅留极小呼吸间距
    private var pageTopPadding: CGFloat {
        max(topInset, AppSafeAreaInset.keyWindowTop() + HH.hallTitleBelowSafeTop * scale)
    }

    /// 悬浮 TabBar(74) + 容器底边距(12) + Home 条 + 余量；只在此处算一次，避免与外层重复裁切。
    private var scrollBottomClearance: CGFloat {
        let tabBarBlock: CGFloat = 74 + 12
        return tabBarBlock + AppSafeAreaInset.keyWindowBottom() + 20 * scale
    }

    /// 除五个区块标题外，卡片内字号统一放大
    private var contentScale: CGFloat { scale * HH.contentScaleBoost }

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: HH.cardSpacing * scale) {
                hallHeader
                challengeRecordCard
                weekProgressCard
                medalWallCard
                reviewChestCard
            }
            .padding(.horizontal, HH.pagePad * scale)
            .padding(.top, pageTopPadding)
            .padding(.bottom, 24 * scale)
            .frame(maxWidth: .infinity, alignment: .top)
        }
        .scrollBounceBehavior(.always, axes: .vertical)
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Color.clear.frame(height: scrollBottomClearance)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .onAppear {
            TelemetryTracker.shared.track(
                "victory_report_viewed",
                properties: [
                    "report_id": "hall-" + honorHallTodayKey(),
                    "report_type": "honor_hall_home",
                    "viewed_duration": 0,
                ]
            )
        }
    }

    // MARK: - Header（木牌标题 590）

    private var hallHeader: some View {
        Image("590")
            .resizable()
            .renderingMode(.original)
            .interpolation(.high)
            .antialiased(true)
            .scaledToFit()
            .frame(height: 50 * scale)
            .frame(maxWidth: .infinity)
            .padding(.top, 2 * scale)
            .padding(.bottom, 4 * scale)
    }

    // MARK: - Card 1 挑战战绩

    private var challengeRecordCard: some View {
        hallCard(padding: 11 * scale) {
            VStack(alignment: .leading, spacing: 9 * scale) {
                sectionTitle("挑战战绩", systemIcon: "shield.lefthalf.filled")

                HStack(alignment: .top, spacing: 8 * scale) {
                    Button(action: onOpenRankDetail) {
                        VStack(spacing: 5 * scale) {
                            Image(rankBadgeAsset(forRankIndex: applicationIntent.actionGameState.rankIndex))
                                .resizable()
                                .renderingMode(.original)
                                .interpolation(.high)
                                .scaledToFit()
                                .frame(width: 108 * scale, height: 108 * scale)
                                .shadow(color: .black.opacity(0.12), radius: 6 * scale, y: 3 * scale)

                            Text(rankTitle)
                                .gameFont(.rankName, scale: contentScale)
                                .foregroundStyle(HH.ink)

                            rankProgressBar

                            Text(rankProgressLabel)
                                .gameFont(.progressLabel, scale: contentScale)
                                .foregroundStyle(HH.primary)

                            if pointsToNextRank > 0 {
                                Text("还差 \(pointsToNextRank) 分升级")
                                    .gameFont(.hint, scale: contentScale)
                                    .foregroundStyle(HH.muted)
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)

                    Rectangle()
                        .fill(Color.white.opacity(0.35))
                        .frame(width: 1)
                        .padding(.vertical, 2 * scale)

                    VStack(alignment: .leading, spacing: 8 * scale) {
                        HStack(spacing: 6 * scale) {
                            Image("270")
                                .resizable()
                                .renderingMode(.original)
                                .scaledToFit()
                                .frame(width: 26 * contentScale, height: 26 * contentScale)
                            Text("总挑战战绩")
                                .gameFont(.rowTitle, scale: contentScale)
                                .foregroundStyle(HH.titleBlack)
                        }

                        HStack(spacing: 0) {
                            statColumn(title: "参与", value: "\(challengeStats.joined)", suffix: "场")
                            statColumn(title: "胜利", value: "\(challengeStats.wins)", suffix: "场")
                            statColumn(title: "胜率", value: "\(challengeStats.winRate)%", suffix: "", valueColor: HH.winBlue)
                        }

                        VStack(alignment: .leading, spacing: 0) {
                            flagStatRow(
                                systemIcon: "flag.fill",
                                tint: HH.primary,
                                label: "总闯关数量：",
                                value: "\(challengeStats.levels) 场"
                            )
                            .padding(.top, 10 * scale)

                            flagStatRow(
                                systemIcon: "flag.fill",
                                tint: HH.primary,
                                label: "总专注时长：",
                                value: challengeStats.focusLabel
                            )
                            .padding(.top, 14 * scale)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 4 * scale)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private var rankProgressBar: some View {
        ZStack(alignment: .leading) {
            Capsule().fill(Color.white.opacity(0.40))
            Capsule()
                .fill(
                    LinearGradient(
                        colors: [Color(red: 0.45, green: 0.78, blue: 0.98), HH.primary],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .scaleEffect(x: rankProgressFraction, anchor: .leading)
        }
        .frame(height: 9 * scale)
        .frame(maxWidth: 132 * scale)
    }

    private func statColumn(title: String, value: String, suffix: String, valueColor: Color = HH.ink) -> some View {
        VStack(spacing: 2 * scale) {
            Text(title)
                .gameFont(.statLabel, scale: contentScale)
                .foregroundStyle(HH.muted)
            HStack(alignment: .firstTextBaseline, spacing: 1 * scale) {
                Text(value)
                    .gameFont(.statValue, scale: contentScale)
                    .foregroundStyle(valueColor)
                if !suffix.isEmpty {
                    Text(suffix)
                        .gameFont(.statSuffix, scale: contentScale)
                        .foregroundStyle(HH.muted)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func flagStatRow(systemIcon: String, tint: Color, label: String, value: String) -> some View {
        let iconSide = GamePageTypography.iconPointSize(.iconSection, scale: contentScale)
        return HStack(alignment: .firstTextBaseline, spacing: 7 * scale) {
            Image(systemName: systemIcon)
                .font(GamePageTypography.font(.iconSection, scale: contentScale))
                .foregroundStyle(tint)
                .frame(width: iconSide, height: iconSide, alignment: .leading)
            HStack(alignment: .firstTextBaseline, spacing: 2 * scale) {
                Text(label)
                    .gameFont(.bodyBold, scale: contentScale)
                    .foregroundStyle(HH.ink)
                Text(value)
                    .gameFont(.bodyBold, scale: contentScale)
                    .foregroundStyle(HH.ink)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.82)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Card 2 本周推进

    private var weekProgressCard: some View {
        hallCard(padding: 10 * scale) {
            VStack(alignment: .leading, spacing: 8 * scale) {
                sectionTitle("本周推进", systemIcon: "helm")
                HStack(spacing: 0) {
                    weekFlowItem(asset: "d21", title: "参与挑战", value: "\(max(28, challengeStats.joined + 16)) 场")
                    weekFlowArrow
                    weekFlowItem(asset: "d6da", title: "胜率", value: "73%")
                    weekFlowArrow
                    weekFlowItem(asset: "fee5", title: "当前关卡", value: "第 2 关")
                    weekFlowArrow
                    weekFlowItem(asset: "409", title: "下一关", value: "第 3 关")
                }
            }
        }
    }

    private var weekFlowArrow: some View {
        Image(systemName: "chevron.right")
            .font(GamePageTypography.font(.iconCaption, scale: scale))
            .foregroundStyle(HH.muted.opacity(0.45))
            .frame(width: 12 * scale)
    }

    private func weekFlowItem(asset: String, title: String, value: String) -> some View {
        VStack(spacing: 5 * scale) {
            Image(asset)
                .resizable()
                .renderingMode(.original)
                .scaledToFit()
                .frame(width: 48 * contentScale, height: 48 * contentScale)
            Text(title)
                .gameFont(.hint, scale: contentScale)
                .foregroundStyle(HH.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(value)
                .gameFont(.rowTitle, scale: contentScale)
                .foregroundStyle(HH.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Card 3 勋章墙

    private struct HonorMedalItem: Identifiable {
        let id: String
        let name: String
        let level: String
        let asset: String
        let locked: Bool
    }

    private var honorMedals: [HonorMedalItem] {
        [
            HonorMedalItem(id: "633f", name: "连胜达人", level: "Lv.2", asset: "633f", locked: false),
            HonorMedalItem(id: "f80", name: "策略之星", level: "Lv.1", asset: "f80", locked: false),
            HonorMedalItem(id: "7b3", name: "解题能手", level: "Lv.3", asset: "7b3", locked: false),
            HonorMedalItem(id: "8a-mind", name: "思维大师", level: "未解锁", asset: "8a", locked: true),
            HonorMedalItem(id: "8a-sage", name: "智者之路", level: "未解锁", asset: "8a", locked: true),
        ]
    }

    private var medalTileWidth: CGFloat { 72 * contentScale }

    private var medalWallCard: some View {
        hallCard(padding: 10 * scale) {
            VStack(alignment: .leading, spacing: 8 * scale) {
                sectionTitle("勋章墙", systemIcon: "crown.fill")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4 * scale) {
                        ForEach(honorMedals) { medal in
                            medalTile(
                                name: medal.name,
                                level: medal.level,
                                asset: medal.asset,
                                locked: medal.locked
                            )
                            .frame(width: medalTileWidth)
                        }
                    }
                }
            }
        }
    }

    private func medalTile(name: String, level: String, asset: String, locked: Bool) -> some View {
        VStack(spacing: 4 * scale) {
            ZStack {
                Image(asset)
                    .resizable()
                    .renderingMode(.original)
                    .scaledToFit()
                    .frame(width: 58 * contentScale, height: 58 * contentScale)
                    .opacity(locked ? 0.42 : 1)
                if locked {
                    Image(systemName: "lock.fill")
                        .font(GamePageTypography.font(.chipBold, scale: contentScale))
                        .foregroundStyle(HH.muted)
                }
            }
            Text(name)
                .gameFont(.captionBold, scale: contentScale)
                .foregroundStyle(locked ? HH.muted : HH.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
            Text(level)
                .gameFont(.caption, scale: contentScale)
                .foregroundStyle(locked ? HH.muted : HH.inkSoft)
        }
    }

    // MARK: - Card 4 复盘宝箱

    private var reviewChestCard: some View {
        hallCard(padding: 8 * scale, fill: HH.reviewChestGlassGradient) {
            VStack(alignment: .leading, spacing: 6 * scale) {
                sectionTitle("复盘宝箱", systemIcon: "shippingbox.fill")

                HStack(alignment: .center, spacing: 8 * scale) {
                    VStack(alignment: .leading, spacing: 3 * scale) {
                        Text("完成今日复盘即可开启宝箱")
                            .gameFont(.body, scale: contentScale)
                            .foregroundStyle(HH.inkSoft)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        Text("宝箱奖励：EXP x150 | 荣耀币 x80 | 钻石 x20")
                            .gameFont(.caption, scale: contentScale)
                            .foregroundStyle(HH.muted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    HStack(alignment: .center, spacing: 6 * scale) {
                        Image(HH.hdTreasureChest)
                            .resizable()
                            .renderingMode(.original)
                            .interpolation(.high)
                            .scaledToFit()
                            .frame(width: 64 * contentScale, height: 52 * contentScale)

                        VStack(spacing: 4 * scale) {
                            Button(action: onOpenLoot) {
                                Text("去复盘")
                                    .gameFont(.chip, scale: contentScale)
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 16 * scale)
                                    .padding(.vertical, 6 * scale)
                                    .background(
                                        LinearGradient(
                                            colors: [Color(red: 0.35, green: 0.72, blue: 0.98), HH.primary],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        ),
                                        in: Capsule(style: .continuous)
                                    )
                            }
                            .buttonStyle(.plain)

                            Text("开启条件 >")
                                .gameFont(.caption, scale: contentScale)
                                .foregroundStyle(HH.muted)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Primitives

    private func hallCard<Content: View>(
        padding: CGFloat? = nil,
        fill: LinearGradient = HH.glassGradient,
        @ViewBuilder content: () -> Content
    ) -> some View {
        let pad = padding ?? 11 * scale
        return content()
            .padding(pad)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background { hallGlassBackground(cornerRadius: HH.cardRadius * scale, fill: fill) }
    }

    private func hallGlassBackground(cornerRadius: CGFloat, fill: LinearGradient = HH.glassGradient) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(fill)
            .shadow(color: .black.opacity(0.06), radius: 8 * scale, y: 3 * scale)
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(HH.glassStroke, lineWidth: 1)
            }
    }

    private func sectionTitle(_ title: String, systemIcon: String) -> some View {
        HStack(spacing: 5 * scale) {
            Image(systemName: systemIcon == "helm" ? "sailboat.fill" : systemIcon)
                .font(GamePageTypography.font(.iconSection, scale: scale))
                .foregroundStyle(HH.primary)
            Text(title)
                .gameFont(.section, scale: scale)
                .foregroundStyle(HH.titleBlack)
        }
    }
}

// MARK: - Helpers

private func honorHallDecodedTasks(from store: String) -> [TaskItem] {
    guard let data = store.data(using: .utf8),
          let rows = try? JSONDecoder().decode([TaskItem].self, from: data) else { return [] }
    return rows
}

private func honorHallTodayKey() -> String {
    let fmt = DateFormatter()
    fmt.locale = Locale(identifier: "en_US_POSIX")
    fmt.dateFormat = "yyyy-MM-dd"
    return fmt.string(from: Date())
}
