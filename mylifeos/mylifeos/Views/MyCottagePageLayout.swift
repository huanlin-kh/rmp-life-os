//
//  MyCottagePageLayout.swift
//  mylifeos
//
//  我的小屋 — 设计稿 473pt 基准一比一（基地「我的小屋」入口）。
//  底图 bea；室内页底图 5ec7；图标 c693 商店、64 装饰模式、45b2 进入室内、a40 小屋升级、503 奖励礼盒。
//

import SwiftUI
import UIKit

// MARK: - Tokens

private enum MC {
    static func scale(_ w: CGFloat) -> CGFloat { GamePageTypography.scale(for: w) }

    static let titleWhite = Color.white
    static let infoPanelFill = Color(red: 0.12, green: 0.28, blue: 0.48).opacity(0.72)
    static let infoPanelStroke = Color.white.opacity(0.35)
    static let statLabel = Color.white.opacity(0.92)
    static let statMuted = Color.white.opacity(0.78)
    static let progressTrack = Color.white.opacity(0.28)
    static let progressFill = Color(red: 1.0, green: 0.82, blue: 0.22)
    static let accentBlue = Color(red: 0.22, green: 0.52, blue: 0.92)
    static let rewardPanelFill = Color(red: 0.99, green: 0.97, blue: 0.93)
    static let rewardInk = Color(red: 0.12, green: 0.14, blue: 0.18)
    static let rewardMuted = Color(red: 0.38, green: 0.42, blue: 0.48)

    static let pagePad: CGFloat = 14
}

// MARK: - Page

struct MyCottagePageView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.applicationIntent) private var applicationIntent
    private var totalCoins: Int { applicationIntent.productionFlowViewState.totalCoins }
    private var cottageLevel: Int { applicationIntent.productionFlowViewState.cottageLevel }
    private var upgradeProgress: Int { applicationIntent.productionFlowViewState.cottageUpgradeProgress }
    private var focusRoundsToday: Int { applicationIntent.productionFlowViewState.cottageFocusRoundsToday }
    private var focusRoundGoal: Int { applicationIntent.productionFlowViewState.cottageFocusRoundGoal }
    private var focusRewardCoins: Int { applicationIntent.productionFlowViewState.cottageFocusRewardCoins }

    @State private var showArchiveHint = false
    @State private var showIndoorClosedHint = false
    @State private var showShopSheet = false

    private var upgradeGoal: Int { 600 }
    private var upgradeFraction: CGFloat {
        CGFloat(min(max(0, upgradeProgress), upgradeGoal)) / CGFloat(max(1, upgradeGoal))
    }

    private var focusRemaining: Int {
        max(0, focusRoundGoal - focusRoundsToday)
    }

    var body: some View {
        GeometryReader { geo in
            let s = MC.scale(geo.size.width)
            let safeTop = AppSafeAreaInset.keyWindowTop()
            let safeBottom = AppSafeAreaInset.keyWindowBottom()

            ZStack(alignment: .top) {
                cottageBackdrop

                VStack(spacing: 0) {
                    topBar(scale: s, safeTop: safeTop)
                        .padding(.top, safeTop + 4 * s)

                    statusRow(scale: s)
                        .padding(.horizontal, MC.pagePad * s)
                        .padding(.top, 10 * s)

                    Spacer(minLength: 0)

                    actionButtonsRow(scale: s)
                        .padding(.bottom, 12 * s)

                    rewardPanel(scale: s)
                        .padding(.horizontal, MC.pagePad * s)
                        .padding(.bottom, max(safeBottom, 8) + 10 * s)
                }
                .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
            }
        }
        .ignoresSafeArea()
        .alert("小屋档案", isPresented: $showArchiveHint) {
            Button("好的", role: .cancel) {}
        } message: {
            Text("记录小屋等级、装饰与专注奖励的成长历程，后续版本将开放完整档案页。")
        }
        .alert("进入室内", isPresented: $showIndoorClosedHint) {
            Button("好的", role: .cancel) {}
        } message: {
            Text("暂不开放")
        }
        .fullScreenCover(isPresented: $showShopSheet) {
            SeaBreezeShopPageView()
        }
    }

    // MARK: - Background

    private var cottageBackdrop: some View {
        Group {
            if UIImage(named: "bea") != nil {
                Image("bea")
                    .resizable()
                    .renderingMode(.original)
                    .interpolation(.high)
                    .scaledToFill()
            } else {
                LinearGradient(
                    colors: [
                        Color(red: 0.45, green: 0.78, blue: 0.98),
                        Color(red: 0.55, green: 0.85, blue: 0.72),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
        .frame(width: UIScreen.main.bounds.width, height: UIScreen.main.bounds.height)
        .clipped()
        .ignoresSafeArea()
    }

    // MARK: - Top bar

    private func topBar(scale s: CGFloat, safeTop: CGFloat) -> some View {
        HStack(alignment: .center, spacing: 8 * s) {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left")
                    .gameFont(.rowTitle, scale: s)
                    .foregroundStyle(MC.accentBlue)
                    .frame(width: 40 * s, height: 40 * s)
                    .background(Circle().fill(Color.white.opacity(0.95)))
                    .shadow(color: .black.opacity(0.12), radius: 5 * s, y: 2 * s)
            }
            .buttonStyle(.plain)

            HStack(spacing: 5 * s) {
                Text("我的小屋")
                    .gameFont(.heroLarge, scale: s)
                    .foregroundStyle(MC.titleWhite)
                    .shadow(color: .black.opacity(0.35), radius: 4 * s, y: 2 * s)
                Button {} label: {
                    Image(systemName: "info.circle.fill")
                        .font(GamePageTypography.font(.chipBold, scale: s))
                        .foregroundStyle(MC.accentBlue)
                        .frame(width: 24 * s, height: 24 * s)
                        .background(Circle().fill(Color.white.opacity(0.95)))
                }
                .buttonStyle(.plain)
            }

            Spacer(minLength: 0)

            coinCapsule(scale: s)
        }
        .padding(.horizontal, MC.pagePad * s)
        .padding(.bottom, 4 * s)
    }

    private func coinCapsule(scale s: CGFloat) -> some View {
        HStack(spacing: 5 * s) {
            cottageAssetImage("628", scale: s, size: 18 * s)
            Text(formattedNumber(totalCoins))
                .gameFont(.hint, scale: s)
                .foregroundStyle(MC.titleWhite)
        }
        .padding(.horizontal, 12 * s)
        .padding(.vertical, 7 * s)
        .background(
            Capsule(style: .continuous)
                .fill(Color(red: 0.10, green: 0.22, blue: 0.42).opacity(0.55))
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(Color.white.opacity(0.28), lineWidth: 1)
                }
        )
    }

    // MARK: - Status row

    private func statusRow(scale s: CGFloat) -> some View {
        HStack(alignment: .top, spacing: 10 * s) {
            levelInfoCard(scale: s)
            Spacer(minLength: 0)
            archiveButton(scale: s)
        }
    }

    private func levelInfoCard(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 6 * s) {
            Text("等级 Lv.\(max(1, cottageLevel))")
                .gameFont(.rowTitle, scale: s)
                .foregroundStyle(MC.statLabel)
                .lineLimit(1)
                .minimumScaleFactor(0.85)

            GeometryReader { barGeo in
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(MC.progressTrack)
                    Capsule(style: .continuous)
                        .fill(MC.progressFill)
                        .frame(width: max(8 * s, barGeo.size.width * upgradeFraction))
                }
            }
            .frame(height: 10 * s)

            Text("\(upgradeProgress)/\(upgradeGoal)")
                .gameFont(.caption, scale: s)
                .foregroundStyle(MC.statMuted)
                .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 10 * s)
        .padding(.vertical, 8 * s)
        .frame(maxWidth: 248 * s, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                .fill(MC.infoPanelFill)
                .overlay {
                    RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                        .strokeBorder(MC.infoPanelStroke, lineWidth: 1)
                }
        }
    }

    private func archiveButton(scale s: CGFloat) -> some View {
        Button {
            showArchiveHint = true
        } label: {
            VStack(spacing: 4 * s) {
                Image(systemName: "book.closed.fill")
                    .font(GamePageTypography.font(.iconStat, scale: s))
                    .foregroundStyle(.white)
                    .frame(width: 44 * s, height: 44 * s)
                    .background(
                        Circle()
                            .fill(Color.white.opacity(0.22))
                            .overlay {
                                Circle()
                                    .strokeBorder(Color.white.opacity(0.45), lineWidth: 1)
                            }
                    )
                    .shadow(color: .black.opacity(0.2), radius: 4 * s, y: 2 * s)
                Text("小屋档案")
                    .gameFont(.microHeavy, scale: s)
                    .foregroundStyle(MC.titleWhite)
                    .shadow(color: .black.opacity(0.3), radius: 2 * s, y: 1 * s)
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Action buttons

    private func actionButtonsRow(scale s: CGFloat) -> some View {
        HStack(alignment: .bottom, spacing: 14 * s) {
            cottageActionButton(
                scale: s,
                asset: "c693",
                label: "商店",
                emphasized: false,
                showsBadge: false,
                action: openSeaBreezeShop
            )
            cottageActionButton(
                scale: s,
                asset: "45b2",
                label: "进入室内",
                emphasized: true,
                showsBadge: false,
                action: { showIndoorClosedHint = true }
            )
            cottageActionButton(
                scale: s,
                asset: "a40",
                label: "小屋升级",
                emphasized: false,
                showsBadge: true,
                action: { /* 升级页待接；保留按钮与红点 */ }
            )
        }
        .padding(.horizontal, 22 * s)
    }

    private func cottageActionButton(
        scale s: CGFloat,
        asset: String,
        label: String,
        emphasized: Bool,
        showsBadge: Bool,
        action: @escaping () -> Void
    ) -> some View {
        let outer: CGFloat = emphasized ? 108 * s : 94 * s
        let inner: CGFloat = emphasized ? 84 * s : 74 * s
        let icon: CGFloat = emphasized ? 60 * s : 52 * s

        return Button(action: action) {
            VStack(spacing: 6 * s) {
                ZStack {
                    if emphasized {
                        Circle()
                            .stroke(
                                LinearGradient(
                                    colors: [
                                        Color(red: 1.0, green: 0.92, blue: 0.45),
                                        Color(red: 1.0, green: 0.65, blue: 0.12),
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 3.5 * s
                            )
                            .frame(width: outer, height: outer)
                            .shadow(color: Color(red: 1.0, green: 0.75, blue: 0.2).opacity(0.65), radius: 10 * s)
                    }

                    Circle()
                        .fill(Color.white.opacity(0.96))
                        .frame(width: inner, height: inner)
                        .shadow(color: .black.opacity(0.14), radius: 6 * s, y: 3 * s)

                    cottageAssetImage(asset, scale: s, size: icon)

                    if showsBadge {
                        Circle()
                            .fill(Color(red: 0.95, green: 0.22, blue: 0.18))
                            .frame(width: 10 * s, height: 10 * s)
                            .overlay {
                                Circle().strokeBorder(Color.white, lineWidth: 1.5)
                            }
                            .offset(x: inner * 0.36, y: -inner * 0.36)
                    }
                }
                .frame(width: outer, height: outer)

                Text(label)
                    .gameFont(.rowTitle, scale: s)
                    .foregroundStyle(MC.titleWhite)
                    .shadow(color: .black.opacity(0.4), radius: 3 * s, y: 1 * s)
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Reward panel

    private func rewardPanel(scale s: CGFloat) -> some View {
        HStack(alignment: .center, spacing: 10 * s) {
            VStack(alignment: .leading, spacing: 7 * s) {
                Text("完成专注可获得金币")
                    .gameFont(.section, scale: s)
                    .foregroundStyle(MC.rewardInk)
                Text("今日专注 \(focusRoundsToday)/\(max(1, focusRoundGoal)) 局")
                    .gameFont(.rowTitle, scale: s)
                    .foregroundStyle(MC.accentBlue)
                HStack(spacing: 5 * s) {
                    Text("再完成\(focusRemaining)局可领取")
                        .gameFont(.hint, scale: s)
                        .foregroundStyle(MC.rewardMuted)
                    cottageAssetImage("628", scale: s, size: 16 * s)
                    Text("\(focusRewardCoins)")
                        .gameFont(.chipBold, scale: s)
                        .foregroundStyle(MC.rewardMuted)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            cottageAssetImage("503", scale: s, size: 72 * s)
                .frame(width: 80 * s, height: 80 * s)
        }
        .padding(.horizontal, 14 * s)
        .padding(.vertical, 12 * s)
        .background {
            RoundedRectangle(cornerRadius: 18 * s, style: .continuous)
                .fill(MC.rewardPanelFill)
                .shadow(color: .black.opacity(0.1), radius: 8 * s, y: 3 * s)
                .overlay {
                    RoundedRectangle(cornerRadius: 18 * s, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.85), lineWidth: 1)
                }
        }
    }

    // MARK: - Actions

    /// 在小屋层直接打开海风商店，不先退回基地页。
    private func openSeaBreezeShop() {
        showShopSheet = true
    }

    // MARK: - Helpers

    @ViewBuilder
    private func cottageAssetImage(_ name: String, scale s: CGFloat, size: CGFloat) -> some View {
        if UIImage(named: name) != nil {
            Image(name)
                .resizable()
                .renderingMode(.original)
                .interpolation(.high)
                .scaledToFit()
                .frame(width: size, height: size)
        }
    }

    private func formattedNumber(_ value: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        return f.string(from: NSNumber(value: value)) ?? "\(value)"
    }
}

// MARK: - Indoor

/// 小屋「进入室内」：全屏 `5ec7` 室内场景；点空白唤起底栏（返回外观 / 装饰模式 / 前往商店）。
struct CottageIndoorPageView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var showIndoorActionBar = false
    @State private var showDecorationModePage = false
    @State private var showShopSheet = false

    private let inactiveIconNavy = Color(red: 0.10, green: 0.17, blue: 0.30)
    private let buttonCream = Color(red: 0.99, green: 0.99, blue: 0.97)

    var body: some View {
        GeometryReader { geo in
            let s = MC.scale(geo.size.width)
            let safeTop = AppSafeAreaInset.keyWindowTop()
            let safeBottom = AppSafeAreaInset.keyWindowBottom()

            ZStack(alignment: .bottom) {
                indoorBackdrop
                    .contentShape(Rectangle())
                    .onTapGesture {
                        withAnimation(.easeOut(duration: 0.22)) {
                            showIndoorActionBar.toggle()
                        }
                    }

                VStack {
                    HStack {
                        Button { dismiss() } label: {
                            Image(systemName: "chevron.left")
                                .gameFont(.rowTitle, scale: s)
                                .foregroundStyle(MC.accentBlue)
                                .frame(width: 40 * s, height: 40 * s)
                                .background(Circle().fill(Color.white.opacity(0.95)))
                                .shadow(color: .black.opacity(0.12), radius: 5 * s, y: 2 * s)
                        }
                        .buttonStyle(.plain)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, MC.pagePad * s)
                    .padding(.top, safeTop + 4 * s)
                    Spacer(minLength: 0)
                }
                .allowsHitTesting(true)

                if showIndoorActionBar {
                    indoorActionBar(scale: s)
                        .padding(.horizontal, 20 * s)
                        .padding(.bottom, max(safeBottom, 10) + 78 * s)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
        .animation(.easeOut(duration: 0.22), value: showIndoorActionBar)
        .onAppear {
            showIndoorActionBar = true
        }
        .fullScreenCover(isPresented: $showDecorationModePage) {
            CottageDecorationModePageView()
        }
        .fullScreenCover(isPresented: $showShopSheet) {
            SeaBreezeShopPageView()
        }
    }

    private func indoorActionBar(scale s: CGFloat) -> some View {
        HStack(alignment: .bottom, spacing: 22 * s) {
            indoorActionButton(
                scale: s,
                label: "返回外观",
                emphasized: false,
                action: { dismiss() }
            ) {
                indoorSystemIcon("arrow.left", scale: s, size: 34 * s, color: inactiveIconNavy, weight: .bold)
            }

            indoorActionButton(
                scale: s,
                label: "装饰模式",
                emphasized: true,
                action: openDecorationMode
            ) {
                indoorAssetOrSystemIcon(asset: "64", system: "wrench.and.screwdriver.fill", scale: s, size: 38 * s, color: inactiveIconNavy)
            }

            indoorActionButton(
                scale: s,
                label: "前往商店",
                emphasized: false,
                action: openShop
            ) {
                indoorAssetOrSystemIcon(asset: "c693", system: "bag.fill", scale: s, size: 38 * s, color: inactiveIconNavy)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func indoorActionButton<Icon: View>(
        scale s: CGFloat,
        label: String,
        emphasized: Bool,
        action: @escaping () -> Void,
        @ViewBuilder icon: () -> Icon
    ) -> some View {
        let outer: CGFloat = emphasized ? 88 * s : 76 * s
        let inner: CGFloat = emphasized ? 68 * s : 60 * s

        return Button(action: action) {
            VStack(spacing: 7 * s) {
                ZStack {
                    if emphasized {
                        Circle()
                            .stroke(
                                LinearGradient(
                                    colors: [
                                        Color(red: 1.0, green: 0.93, blue: 0.48),
                                        Color(red: 1.0, green: 0.68, blue: 0.14),
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 3.5 * s
                            )
                            .frame(width: outer, height: outer)
                            .shadow(color: Color(red: 1.0, green: 0.78, blue: 0.18).opacity(0.72), radius: 12 * s)
                    }

                    Circle()
                        .fill(buttonCream)
                        .frame(width: inner, height: inner)
                        .shadow(color: .black.opacity(0.16), radius: 5 * s, y: 3 * s)

                    icon()
                }
                .frame(width: outer, height: outer)

                Text(label)
                    .gameFont(.rowTitle, scale: s)
                    .foregroundStyle(MC.titleWhite)
                    .shadow(color: .black.opacity(0.55), radius: 0, x: 0, y: 1 * s)
                    .shadow(color: .black.opacity(0.35), radius: 3 * s, y: 1 * s)
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func indoorSystemIcon(
        _ name: String,
        scale s: CGFloat,
        size: CGFloat,
        color: Color,
        weight: Font.Weight
    ) -> some View {
        Image(systemName: name)
            .font(.system(size: size * 0.52, weight: weight))
            .foregroundStyle(color)
            .frame(width: size, height: size)
    }

    @ViewBuilder
    private func indoorAssetOrSystemIcon(
        asset: String,
        system: String,
        scale s: CGFloat,
        size: CGFloat,
        color: Color
    ) -> some View {
        if UIImage(named: asset) != nil {
            Image(asset)
                .resizable()
                .renderingMode(.original)
                .interpolation(.high)
                .scaledToFit()
                .frame(width: size, height: size)
        } else {
            indoorSystemIcon(system, scale: s, size: size, color: color, weight: .semibold)
        }
    }

    private func openDecorationMode() {
        showIndoorActionBar = false
        showDecorationModePage = true
    }

    private func openShop() {
        showIndoorActionBar = false
        showShopSheet = true
    }

    private var indoorBackdrop: some View {
        Group {
            if UIImage(named: "5ec7") != nil {
                Image("5ec7")
                    .resizable()
                    .renderingMode(.original)
                    .interpolation(.high)
                    .scaledToFill()
            } else {
                Color(red: 0.72, green: 0.58, blue: 0.42)
            }
        }
        .frame(width: UIScreen.main.bounds.width, height: UIScreen.main.bounds.height)
        .clipped()
        .ignoresSafeArea()
    }
}

#if DEBUG
#Preview("My Cottage") {
    MyCottagePageView()
}

#Preview("Cottage Indoor") {
    CottageIndoorPageView()
}
#endif
