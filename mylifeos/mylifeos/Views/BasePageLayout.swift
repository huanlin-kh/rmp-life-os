//
//  BasePageLayout.swift
//  mylifeos
//
//  基地 tab — 全屏底图 `73a`；顶栏透明、白透渐变双卡、右侧白透竖条（背包/商城）。
//

import SwiftUI
import UIKit

private enum BaseUI {
    static func scale(_ width: CGFloat) -> CGFloat { GamePageTypography.scale(for: width) }

    static let ink = Color(red: 0.14, green: 0.18, blue: 0.24)
    static let muted = Color(red: 0.42, green: 0.46, blue: 0.50)
    static let orange = Color(red: 0.92, green: 0.48, blue: 0.12)
    static let blueGem = Color(red: 0.22, green: 0.48, blue: 0.95)
    static let goldCoin = Color(red: 0.88, green: 0.62, blue: 0.14)
}

/// 基地页 HUD：今日行动进度、连击天数、今日岛屿事件。设为 `true` 恢复展示与点击岛景展开。
private enum BasePageHUDFeature {
    static let islandProgressAndEventsEnabled = false
}

/// 参考稿：上白下透的渐变玻璃底（不用 Material，避免岛景上出现黑灰块）
private struct BaseGlassBackground: View {
    let cornerRadius: CGFloat
    let scale: CGFloat

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.94),
                        Color.white.opacity(0.58),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .shadow(color: .black.opacity(0.07), radius: 5 * scale, y: 2 * scale)
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [Color.white.opacity(0.95), Color.white.opacity(0.42)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
    }
}

/// 半透明紧凑卡片（左右等宽等高）
private struct BaseGlassCard<Content: View>: View {
    let scale: CGFloat
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(.horizontal, 10 * scale)
            .padding(.vertical, 8 * scale)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background {
                BaseGlassBackground(cornerRadius: 14 * scale, scale: scale)
            }
    }
}

struct BasePageContent: View {
    @Environment(\.applicationIntent) private var applicationIntent
    var onSelectTab: ((MainTab) -> Void)? = nil
    var onOpenHonorRoute: ((HonorReviewPageContent.Route) -> Void)? = nil
    private var totalCoins: Int { applicationIntent.productionFlowViewState.totalCoins }
    private var totalGems: Int { applicationIntent.productionFlowViewState.totalGems }
    private var displayName: String { applicationIntent.productionFlowViewState.baseDisplayName }
    private var tasksStore: String { applicationIntent.productionFlowViewState.tasksStore }

    @State private var showCottageSheet = false
    @State private var showPartnerSheet = false
    @State private var showBackpackSheet = false
    @State private var showShopSheet = false
    @State private var showIslandSpotClosedHint = false
    @State private var closedIslandSpotTitle = ""
    /// 点击岛景空白处切换：今日双卡 + 底部岛屿事件（默认收起）
    @State private var showBaseHUDPanels = false

    var body: some View {
        GeometryReader { geo in
            let s = BaseUI.scale(geo.size.width)
            let hudVisible = BasePageHUDFeature.islandProgressAndEventsEnabled && showBaseHUDPanels
            let topH = topSectionHeight(scale: s, hudVisible: hudVisible)
            let eventsH = islandEventsPanelHeight(scale: s)
            let scrollViewportH = max(120 * s, geo.size.height - topH)
            let scrollMinH = max(80 * s, scrollViewportH - eventsH - 12 * s)

            ZStack(alignment: .top) {
                Color.clear
                    .contentShape(Rectangle())
                    .baseHUDTapToToggle(enabled: BasePageHUDFeature.islandProgressAndEventsEnabled) {
                        toggleBaseHUDPanels()
                    }
                    .ignoresSafeArea()

                VStack(spacing: 6 * s) {
                    baseTopTitleBanner(scale: s)
                    topHeader(scale: s)
                        .padding(.horizontal, 14 * s)

                    if hudVisible {
                        statusCardsRow(scale: s)
                            .padding(.horizontal, 12 * s)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }

                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(spacing: 0) {
                            Color.clear
                                .frame(minHeight: hudVisible ? scrollMinH : scrollViewportH)
                                .contentShape(Rectangle())
                                .baseHUDTapToToggle(enabled: BasePageHUDFeature.islandProgressAndEventsEnabled) {
                                    toggleBaseHUDPanels()
                                }

                            if hudVisible {
                                islandEventsPanel(scale: s)
                                    .padding(.horizontal, 10 * s)
                                    .padding(.bottom, 4 * s)
                                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                            }
                        }
                    }
                    .defaultScrollAnchor(hudVisible ? .bottom : .top)
                    .scrollBounceBehavior(.basedOnSize, axes: .vertical)
                    .frame(maxHeight: .infinity)
                }
                .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
                .padding(.top, AppSafeAreaInset.keyWindowTop() + 2 * s)
                .allowsHitTesting(true)

                islandSpotLabelsLayer(scale: s, canvasWidth: geo.size.width, canvasHeight: geo.size.height)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .ignoresSafeArea()
                    .allowsHitTesting(true)
                    .zIndex(2)

                rightShortcutPanel(scale: s)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .padding(.trailing, 12 * s)
                    .padding(.top, rightShortcutTopPadding(scale: s, hudVisible: hudVisible))
                    .allowsHitTesting(true)
            }
            .animation(.easeOut(duration: 0.22), value: hudVisible)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .fullScreenCover(isPresented: $showCottageSheet) {
            MyCottagePageView()
        }
        .fullScreenCover(isPresented: $showPartnerSheet) {
            MyPartnerPageView()
        }
        .fullScreenCover(isPresented: $showBackpackSheet) {
            BackpackPageView()
        }
        .fullScreenCover(isPresented: $showShopSheet) {
            SeaBreezeShopPageView()
        }
        .onReceive(NotificationCenter.default.publisher(for: .baseRequestOpenSeaBreezeShop)) { _ in
            showShopSheet = true
        }
        .onReceive(NotificationCenter.default.publisher(for: .baseRequestOpenBackpack)) { _ in
            showBackpackSheet = true
        }
        .alert(closedIslandSpotTitle, isPresented: $showIslandSpotClosedHint) {
            Button("好的", role: .cancel) {}
        } message: {
            Text("暂未开放")
        }
    }

    private func toggleBaseHUDPanels() {
        guard BasePageHUDFeature.islandProgressAndEventsEnabled else { return }
        withAnimation(.easeOut(duration: 0.22)) {
            showBaseHUDPanels.toggle()
        }
    }

    private func topSectionHeight(scale s: CGFloat, hudVisible: Bool) -> CGFloat {
        let safeTop = AppSafeAreaInset.keyWindowTop() + 2 * s
        let titleBanner: CGFloat = baseTopTitleBannerHeight(scale: s)
        let header: CGFloat = 52 * s
        let cards: CGFloat = hudVisible ? statusCardHeight(scale: s) + 6 * s : 0
        let gaps: CGFloat = 6 * s + (hudVisible ? 6 * s : 0)
        return safeTop + titleBanner + header + cards + gaps
    }

    private func baseTopTitleBannerHeight(scale s: CGFloat) -> CGFloat {
        50 * s + 4 * s
    }

    /// 顶部木牌标题 e3（小屋基地），水平居中
    private func baseTopTitleBanner(scale s: CGFloat) -> some View {
        Image("e3")
            .resizable()
            .renderingMode(.original)
            .interpolation(.high)
            .antialiased(true)
            .scaledToFit()
            .frame(height: 50 * s)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 14 * s)
    }

    /// 岛屿事件面板估算高度（用于滚动区把面板顶在底部栏上方）
    private func islandEventsPanelHeight(scale s: CGFloat) -> CGFloat {
        168 * s
    }

    // MARK: - Top（透明，无底板）

    private func topHeader(scale s: CGFloat) -> some View {
        HStack(alignment: .center, spacing: 8 * s) {
            profileChip(scale: s)
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 6 * s) {
                HStack(spacing: 6 * s) {
                    currencyPill(
                        scale: s,
                        iconAsset: "628",
                        fallbackSystem: "star.circle.fill",
                        tint: BaseUI.goldCoin,
                        value: formattedNumber(max(0, totalCoins))
                    )
                    currencyPill(
                        scale: s,
                        iconAsset: "dcfc",
                        fallbackSystem: "diamond.fill",
                        tint: BaseUI.blueGem,
                        value: formattedNumber(max(0, totalGems)),
                        showsPlus: true
                    )
                }
                messageButton(scale: s)
            }
        }
    }

    private func profileChip(scale s: CGFloat) -> some View {
        let rank = rankDisplay(forRankIndex: applicationIntent.actionGameState.rankIndex)
        let progress = rankProgressFraction
        return HStack(spacing: 8 * s) {
            Image("bc69")
                .resizable()
                .renderingMode(.original)
                .scaledToFill()
                .frame(width: 40 * s, height: 40 * s)
                .clipShape(Circle())
                .overlay(Circle().stroke(Color.white.opacity(0.9), lineWidth: 1.5))

            VStack(alignment: .leading, spacing: 3 * s) {
                HStack(spacing: 4 * s) {
                    Text(displayName)
                        .gameFont(.chip, scale: s)
                        .foregroundStyle(BaseUI.ink)
                        .shadow(color: .white.opacity(0.85), radius: 0, x: 0, y: 0)
                        .shadow(color: .white.opacity(0.5), radius: 2, x: 0, y: 0)
                        .lineLimit(1)
                    Image(systemName: "pencil")
                        .font(GamePageTypography.font(.caption, scale: s))
                        .foregroundStyle(BaseUI.muted)
                }
                HStack(spacing: 3 * s) {
                    Text(rank.icon)
                    Text(rank.title)
                        .gameFont(.captionBold, scale: s)
                        .foregroundStyle(BaseUI.ink)
                }
                .shadow(color: .white.opacity(0.7), radius: 1, x: 0, y: 0)
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.55))
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.38, green: 0.72, blue: 0.98), Color(red: 0.18, green: 0.48, blue: 0.88)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(maxWidth: .infinity)
                        .scaleEffect(x: progress, anchor: .leading)
                }
                .frame(height: 5 * s)
                .frame(maxWidth: 120 * s)
                Text(rankProgressLabel)
                    .gameFont(.micro, scale: s)
                    .foregroundStyle(BaseUI.muted)
            }
        }
    }

    private func currencyPill(
        scale s: CGFloat,
        iconAsset: String?,
        fallbackSystem: String,
        tint: Color,
        value: String,
        showsPlus: Bool = false
    ) -> some View {
        HStack(spacing: 4 * s) {
            Group {
                if let asset = iconAsset, UIImage(named: asset) != nil {
                    Image(asset)
                        .resizable()
                        .renderingMode(.original)
                        .scaledToFit()
                        .frame(width: 16 * s, height: 16 * s)
                } else {
                    Image(systemName: fallbackSystem)
                        .font(GamePageTypography.font(.hint, scale: s))
                        .foregroundStyle(tint)
                }
            }
            Text(value)
                .gameFont(.hint, scale: s)
                .foregroundStyle(BaseUI.ink)
            if showsPlus {
                Text("+")
                    .gameFont(.hint, scale: s)
                    .foregroundStyle(.white)
                    .frame(width: 18 * s, height: 18 * s)
                    .background(Circle().fill(BaseUI.blueGem))
            }
        }
        .padding(.horizontal, 8 * s)
        .padding(.vertical, 5 * s)
        .background(
            Capsule(style: .continuous)
                .fill(Color.white.opacity(0.92))
                .shadow(color: .black.opacity(0.06), radius: 3 * s, y: 1 * s)
        )
    }

    private func messageButton(scale s: CGFloat) -> some View {
        Button {
            openTab(.insight)
        } label: {
            HStack(spacing: 4 * s) {
                Image(systemName: "envelope.fill")
                    .font(GamePageTypography.font(.hint, scale: s))
                    .foregroundStyle(Color(red: 0.35, green: 0.55, blue: 0.92))
                Text("消息")
                    .gameFont(.captionBold, scale: s)
                    .foregroundStyle(BaseUI.ink)
            }
            .padding(.horizontal, 10 * s)
            .padding(.vertical, 5 * s)
            .background(
                Capsule(style: .continuous)
                    .fill(Color.white.opacity(0.92))
                    .shadow(color: .black.opacity(0.06), radius: 3 * s, y: 1 * s)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Status cards（半透明、左右等尺寸）

    private func statusCardHeight(scale s: CGFloat) -> CGFloat { 76 * s }

    private func statusCardsRow(scale s: CGFloat) -> some View {
        let cardH = statusCardHeight(scale: s)
        return HStack(alignment: .top, spacing: 8 * s) {
            todayProgressCard(scale: s)
            streakCard(scale: s)
        }
        .frame(height: cardH)
    }

    private func todayProgressCard(scale s: CGFloat) -> some View {
        let (done, goal) = todayActionProgress
        let ratio = CGFloat(done) / CGFloat(max(1, goal))
        return BaseGlassCard(scale: s) {
            HStack(alignment: .center, spacing: 6 * s) {
                VStack(alignment: .leading, spacing: 3 * s) {
                    Text("今日行动进度")
                        .gameFont(.captionHeavy, scale: s)
                        .foregroundStyle(BaseUI.ink)
                    HStack(alignment: .firstTextBaseline, spacing: 2 * s) {
                        Text("\(done)")
                            .gameFont(.statValue, scale: s)
                            .foregroundStyle(BaseUI.orange)
                        Text("/\(goal)")
                            .gameFont(.chipBold, scale: s)
                            .foregroundStyle(BaseUI.muted)
                    }
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.orange.opacity(0.18))
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [Color(red: 1.0, green: 0.72, blue: 0.28), BaseUI.orange],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: g.size.width * min(1, ratio))
                        }
                    }
                    .frame(height: 5 * s)
                    Text(done >= goal ? "可领宝箱" : "再完成 \(max(0, goal - done)) 项领宝箱")
                        .gameFont(.micro, scale: s)
                        .foregroundStyle(BaseUI.muted)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                baseAssetImage("5bf", scale: s, width: 44 * s, height: 40 * s)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func streakCard(scale s: CGFloat) -> some View {
        BaseGlassCard(scale: s) {
            HStack(alignment: .center, spacing: 6 * s) {
                VStack(alignment: .leading, spacing: 3 * s) {
                    Text("连击天数")
                        .gameFont(.captionHeavy, scale: s)
                        .foregroundStyle(BaseUI.ink)
                    HStack(alignment: .firstTextBaseline, spacing: 3 * s) {
                        Text("\(streakDays)")
                            .gameFont(.statValue, scale: s)
                            .foregroundStyle(Color(red: 0.92, green: 0.32, blue: 0.18))
                        Text("天")
                            .gameFont(.statSuffix, scale: s)
                            .foregroundStyle(BaseUI.muted)
                        Image(systemName: "flame.fill")
                            .font(GamePageTypography.font(.chipBold, scale: s))
                            .foregroundStyle(Color(red: 1.0, green: 0.45, blue: 0.12))
                    }
                    Text("奖励 \(streakGemReward) 宝石")
                        .gameFont(.micro, scale: s)
                        .foregroundStyle(BaseUI.muted)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                baseAssetImage("ca57", scale: s, width: 44 * s, height: 40 * s)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func baseAssetImage(_ name: String, scale s: CGFloat, width: CGFloat, height: CGFloat) -> some View {
        if UIImage(named: name) != nil {
            Image(name)
                .resizable()
                .renderingMode(.original)
                .interpolation(.high)
                .scaledToFit()
                .frame(width: width, height: height)
        }
    }

    // MARK: - 右侧快捷入口（背包 / 商城，统一白透竖条容器）

    /// 与顶栏 + 双卡同一水平边距体系，落在进度卡下方。
    private func rightShortcutTopPadding(scale s: CGFloat, hudVisible: Bool) -> CGFloat {
        let titleBanner = baseTopTitleBannerHeight(scale: s)
        let headerBlock: CGFloat = 52 * s
        let gapBelowHeader: CGFloat = 6 * s
        let cardsH = hudVisible ? statusCardHeight(scale: s) + 10 * s : 0
        return AppSafeAreaInset.keyWindowTop() + 2 * s + titleBanner + headerBlock + gapBelowHeader + cardsH
    }

    // MARK: - 今日岛屿事件（素材 d2b / 62 / c2c）

    private struct BaseIslandEvent: Identifiable {
        let id: String
        let title: String
        let subtitle: String
        let asset: String
        let action: () -> Void
    }

    private func islandEvents(scale s: CGFloat) -> [BaseIslandEvent] {
        [
            BaseIslandEvent(
                id: "beach",
                title: "海滩寻宝",
                subtitle: "完成可得 120 金币",
                asset: "d2b",
                action: { openTab(.action) }
            ),
            BaseIslandEvent(
                id: "bottle",
                title: "漂流瓶",
                subtitle: "回应 3 个心事",
                asset: "62",
                action: { openTab(.insight) }
            ),
            BaseIslandEvent(
                id: "adventure",
                title: "海岛奇遇",
                subtitle: "完成可得经验",
                asset: "c2c",
                action: { openTab(.action) }
            ),
        ]
    }

    private func islandEventsPanel(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 10 * s) {
            HStack {
                Text("今日岛屿事件")
                    .gameFont(.rowTitle, scale: s)
                    .foregroundStyle(BaseUI.ink)
                Spacer(minLength: 0)
                Button {} label: {
                    Text("查看全部")
                        .gameFont(.hint, scale: s)
                        .foregroundStyle(Color(red: 0.22, green: 0.52, blue: 0.88))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 4 * s)

            HStack(alignment: .top, spacing: 8 * s) {
                ForEach(islandEvents(scale: s)) { event in
                    islandEventCard(scale: s, event: event)
                }
            }
        }
        .padding(.horizontal, 12 * s)
        .padding(.top, 14 * s)
        .padding(.bottom, 12 * s)
        .background {
            RoundedRectangle(cornerRadius: 20 * s, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.96),
                            Color.white.opacity(0.72),
                            Color.white.opacity(0.0),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .shadow(color: .black.opacity(0.06), radius: 8 * s, y: -2 * s)
        }
    }

    private func islandEventCard(scale s: CGFloat, event: BaseIslandEvent) -> some View {
        Button(action: event.action) {
            VStack(spacing: 0) {
                HStack(alignment: .center, spacing: 6 * s) {
                    baseAssetImage(event.asset, scale: s, width: 44 * s, height: 44 * s)
                        .frame(width: 48 * s, height: 48 * s)
                    VStack(alignment: .leading, spacing: 3 * s) {
                        Text(event.title)
                            .gameFont(.hint, scale: s)
                            .foregroundStyle(BaseUI.ink)
                            .lineLimit(1)
                        Text(event.subtitle)
                            .gameFont(.micro, scale: s)
                            .foregroundStyle(BaseUI.muted)
                            .lineLimit(2)
                            .minimumScaleFactor(0.85)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 8 * s)
                .padding(.top, 10 * s)
                .padding(.bottom, 8 * s)

                Text("前往")
                    .gameFont(.hint, scale: s)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7 * s)
                    .background(
                        RoundedRectangle(cornerRadius: 10 * s, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(red: 1.0, green: 0.78, blue: 0.32),
                                        Color(red: 0.98, green: 0.55, blue: 0.12),
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    )
                    .padding(.horizontal, 8 * s)
                    .padding(.bottom, 8 * s)
            }
            .background(
                RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                    .fill(Color.white.opacity(0.94))
                    .shadow(color: .black.opacity(0.06), radius: 4 * s, y: 2 * s)
            )
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
    }

    private func rightShortcutPanel(scale s: CGFloat) -> some View {
        let panelCorner: CGFloat = 20 * s
        return VStack(spacing: 10 * s) {
            rightShortcutIconButton(scale: s, asset: "39f", label: "背包", action: { showBackpackSheet = true })
            rightShortcutIconButton(scale: s, asset: "83", label: "商城", action: { showShopSheet = true })
        }
        .padding(.horizontal, 8 * s)
        .padding(.vertical, 10 * s)
        .background {
            BaseGlassBackground(cornerRadius: panelCorner, scale: s)
        }
    }

    private func rightShortcutIconButton(
        scale s: CGFloat,
        asset: String,
        label: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 3 * s) {
                Group {
                    if UIImage(named: asset) != nil {
                        baseAssetImage(asset, scale: s, width: 40 * s, height: 40 * s)
                    } else {
                        Image(systemName: asset == "83" ? "cart.fill" : "bag.fill")
                            .font(GamePageTypography.font(.iconStat, scale: s))
                            .foregroundStyle(BaseUI.ink)
                    }
                }
                .frame(width: 40 * s, height: 40 * s)
                Text(label)
                    .gameFont(.microHeavy, scale: s)
                    .foregroundStyle(BaseUI.ink)
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - 岛景标题（用户红框中心，全屏比例）

    /// 从用户标注截图提取的红框几何中心（相对整屏宽/高）。
    private enum BaseIslandAnchor {
        /// 「我的小屋」— 用户红框（海面上方、灯塔左侧）
        static let cabin = CGPoint(x: 0.4860, y: 0.3192)
        static let pet = CGPoint(x: 0.3189, y: 0.5457)
        static let sea = CGPoint(x: 0.7974, y: 0.5647)
        static let shop = CGPoint(x: 0.2410, y: 0.6647)
        static let honor = CGPoint(x: 0.5863, y: 0.7212)
        static let time = CGPoint(x: 0.8705, y: 0.7272)
    }

    private struct BaseIslandSpot: Identifiable {
        let id: String
        let title: String
        let subtitle: String
        let anchor: CGPoint
        let action: () -> Void
    }

    private func islandSpots(scale s: CGFloat) -> [BaseIslandSpot] {
        return [
            BaseIslandSpot(
                id: "cabin",
                title: "我的小屋",
                subtitle: "Lv.3",
                anchor: BaseIslandAnchor.cabin,
                action: { showCottageSheet = true }
            ),
            BaseIslandSpot(
                id: "pet",
                title: "宠物孵化",
                subtitle: "暂未开放",
                anchor: BaseIslandAnchor.pet,
                action: { showClosedIslandSpotHint(title: "宠物孵化") }
            ),
            BaseIslandSpot(
                id: "sea",
                title: "出海探索",
                subtitle: "海域 2-3",
                anchor: BaseIslandAnchor.sea,
                action: { openActionTab() }
            ),
            BaseIslandSpot(
                id: "shop",
                title: "海风商店",
                subtitle: "可兑换",
                anchor: BaseIslandAnchor.shop,
                action: { showShopSheet = true }
            ),
            BaseIslandSpot(
                id: "honor",
                title: "荣耀殿堂",
                subtitle: "段位与复盘",
                anchor: BaseIslandAnchor.honor,
                action: { onOpenHonorRoute?(.home) }
            ),
            BaseIslandSpot(
                id: "time",
                title: "时光之门",
                subtitle: "暂未开放",
                anchor: BaseIslandAnchor.time,
                action: { showClosedIslandSpotHint(title: "时光之门") }
            ),
        ]
    }

    private func islandSpotLabelsLayer(scale s: CGFloat, canvasWidth: CGFloat, canvasHeight: CGFloat) -> some View {
        ZStack {
            ForEach(islandSpots(scale: s)) { spot in
                Button(action: spot.action) {
                    islandSpotPill(scale: s, title: spot.title, subtitle: spot.subtitle)
                }
                .buttonStyle(.plain)
                .contentShape(Rectangle())
                .padding(10 * s)
                .position(
                    x: canvasWidth * spot.anchor.x,
                    y: canvasHeight * spot.anchor.y
                )
            }
        }
        .frame(width: canvasWidth, height: canvasHeight, alignment: .topLeading)
        .allowsHitTesting(true)
    }

    /// 参考稿：白底圆角条 + 主副标题 + 右侧箭头
    private func islandSpotPill(scale s: CGFloat, title: String, subtitle: String) -> some View {
        HStack(spacing: 6 * s) {
            VStack(alignment: .leading, spacing: 1 * s) {
                Text(title)
                    .gameFont(.hint, scale: s)
                    .foregroundStyle(BaseUI.ink)
                    .lineLimit(1)
                Text(subtitle)
                    .gameFont(.micro, scale: s)
                    .foregroundStyle(BaseUI.muted)
                    .lineLimit(1)
            }
            Image(systemName: "chevron.right")
                .font(GamePageTypography.font(.iconCaption, scale: s))
                .foregroundStyle(BaseUI.muted.opacity(0.55))
        }
        .padding(.horizontal, 10 * s)
        .padding(.vertical, 7 * s)
        .background(
            RoundedRectangle(cornerRadius: 10 * s, style: .continuous)
                .fill(Color.white.opacity(0.94))
                .shadow(color: .black.opacity(0.14), radius: 5 * s, x: 0, y: 2 * s)
        )
    }

    // MARK: - Data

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
        return "\(cur)/\(high)"
    }

    private var todayActionProgress: (done: Int, goal: Int) {
        let tasks = decodedTasks
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let doneToday = tasks.filter { task in
            guard task.status == .completed,
                  let ts = task.completedAtTimeInterval else { return false }
            return cal.startOfDay(for: Date(timeIntervalSince1970: ts)) == today
        }.count
        let goal = max(5, min(8, tasks.filter { $0.status != .completed }.count + doneToday))
        return (min(doneToday, goal), goal)
    }

    private var streakDays: Int {
        let cal = Calendar.current
        var streak = 0
        var day = cal.startOfDay(for: Date())
        let tasks = decodedTasks
        while true {
            let has = tasks.contains { task in
                guard task.status == .completed, let ts = task.completedAtTimeInterval else { return false }
                return cal.startOfDay(for: Date(timeIntervalSince1970: ts)) == day
            }
            if has {
                streak += 1
                guard let prev = cal.date(byAdding: .day, value: -1, to: day) else { break }
                day = prev
            } else {
                break
            }
        }
        return max(streak, streakDaysFallback)
    }

    private var streakDaysFallback: Int { 12 }

    private var streakGemReward: Int { 50 }

    private var decodedTasks: [TaskItem] {
        guard let data = tasksStore.data(using: .utf8),
              let rows = try? JSONDecoder().decode([TaskItem].self, from: data) else { return [] }
        return rows
    }

    private func formattedNumber(_ value: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        return f.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    private func openTab(_ tab: MainTab) {
        if let onSelectTab {
            onSelectTab(tab)
        } else {
            NotificationCenter.default.post(name: .baseRequestSelectMainTab, object: tab.rawValue)
        }
    }

    private func openActionTab() {
        openTab(.action)
    }

    private func openHonorRoute(_ route: HonorReviewPageContent.Route) {
        if let onOpenHonorRoute {
            onOpenHonorRoute(route)
        } else {
            NotificationCenter.default.post(name: .baseRequestOpenHonorRoute, object: route)
        }
    }

    private func showClosedIslandSpotHint(title: String) {
        closedIslandSpotTitle = title
        showIslandSpotClosedHint = true
    }
}

private extension View {
    @ViewBuilder
    func baseHUDTapToToggle(enabled: Bool, action: @escaping () -> Void) -> some View {
        if enabled {
            onTapGesture(perform: action)
        } else {
            self
        }
    }
}

extension Notification.Name {
    /// `object` 为 `Int`（`MainTab.rawValue`），由 `HomeView` 切换 Tab。
    static let baseRequestSelectMainTab = Notification.Name("baseRequestSelectMainTab")
    /// `object` 为 `HonorReviewPageContent.Route`，由 `HomeView` 切到荣耀 Tab 并打开对应子页。
    static let baseRequestOpenHonorRoute = Notification.Name("baseRequestOpenHonorRoute")
    /// 由基地页或其它入口直接打开海风商店（小屋内商店改在小屋层 present，不再经此通知绕回基地）。
    static let baseRequestOpenSeaBreezeShop = Notification.Name("baseRequestOpenSeaBreezeShop")
    static let baseRequestOpenBackpack = Notification.Name("baseRequestOpenBackpack")
}

#if DEBUG
#Preview("Base") {
    struct Wrap: View {
        @State private var tab = MainTab.base
        var body: some View {
            GamePageContainer(fullBackgroundName: "73a", selectedTab: $tab) {
                BasePageContent()
            }
            .environmentObject(GameState())
        }
    }
    return Wrap()
}
#endif
