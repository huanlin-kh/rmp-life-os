//
//  RankPromotionPosterView.swift
//  mylifeos
//
//  段位晋升分享海报：底板 `bce6bbf1`，前景按参考图 486×1024 坐标绘制；全服地球 `69f`；段位名/徽章/数据动态。
//

import SwiftUI
import UIKit

/// 由竞技分、专注、段位等综合得出的「超越比例」展示值（无服务端时的本地可重复算法）。
func rankPosterCommanderPercentile(competitiveScore: Int, focusMinutesRounded: Int, rankIndex: Int, milestones: Int) -> Int {
    var hash = 5381
    for v in [competitiveScore, focusMinutesRounded, rankIndex, milestones] {
        hash = ((hash << 5) &- hash) &+ v
    }
    let span = 38
    return min(99, max(55, 58 + (abs(hash) % span)))
}

private enum PosterPalette {
    /// 主蓝 ≈ #1A56B8
    static let primaryBlue = Color(red: 26 / 255, green: 86 / 255, blue: 184 / 255)
    static let titleGold = Color(red: 1.0, green: 0.84, blue: 0.0)
    static let subtitleBlue = Color(red: 0.15, green: 0.38, blue: 0.82)
    static let quoteCream = Color(red: 0.995, green: 0.978, blue: 0.945)
    static let shareBlueTop = Color(red: 0.22, green: 0.52, blue: 0.96)
    static let shareBlueBottom = Color(red: 0.12, green: 0.36, blue: 0.82)
    static let barFillStart = Color(red: 1.0, green: 0.72, blue: 0.22)
    static let barFillEnd = Color(red: 1.0, green: 0.55, blue: 0.12)
}

// MARK: - 进度条末端斜纹（未填充段）

private struct PosterBarStripeMask: View {
    let stripeW: CGFloat
    let lineW: CGFloat

    var body: some View {
        GeometryReader { g in
            Canvas { cx, sz in
                var x: CGFloat = -sz.height
                while x < sz.width + sz.height {
                    var path = Path()
                    path.move(to: CGPoint(x: x, y: sz.height))
                    path.addLine(to: CGPoint(x: x + sz.height + sz.width, y: -sz.height))
                    cx.stroke(path, with: .color(.white.opacity(0.9)), lineWidth: lineW)
                    x += stripeW + stripeW
                }
            }
        }
    }
}

/// 卡片标题行右侧装饰短线（稿面斜刻感简化）
private struct PosterCardHeaderRule: View {
    let s: CGFloat

    var body: some View {
        HStack(spacing: 3 * s) {
            Capsule()
                .fill(Color(red: 0.78, green: 0.85, blue: 0.96))
                .frame(width: 22 * s, height: 2)
            Image(systemName: "chevron.right")
                .font(.system(size: 7 * s, weight: .heavy))
                .foregroundStyle(Color(red: 0.80, green: 0.86, blue: 0.95))
        }
    }
}

/// 海报画布逻辑尺寸（用户参考图 486×1024）
private enum RankPosterDesignAsset {
    static let refWidth: CGFloat = 486
    static let refHeight: CGFloat = 1024
    static var aspectHeightPerWidth: CGFloat { refHeight / refWidth }
}

/// 画布：底板 `bce6bbf1` + 全代码前景（段位晋升 / 徽章 / 卡片 / `69f` 地球）。
private struct RankPromotionPosterCanvas: View {
    let width: CGFloat
    let newRankTitle: String
    let rankBadgeAsset: String
    let focusHours: Int
    let monstersTamed: Int
    let gatesAttacked: Int
    let commanderPercentile: Int
    var viewportHeight: CGFloat?
    var onShareTap: (() -> Void)? = nil

    private var canvasH: CGFloat { width * RankPosterDesignAsset.aspectHeightPerWidth }
    private var totalH: CGFloat { viewportHeight ?? canvasH }
    /// 让完整参考稿在屏内留出一点呼吸感，背景仍铺满整屏。
    private var s: CGFloat {
        min(width / RankPosterDesignAsset.refWidth, totalH / RankPosterDesignAsset.refHeight) * 0.94
    }
    private var contentOriginX: CGFloat { (width - RankPosterDesignAsset.refWidth * s) / 2 }
    private var contentOriginY: CGFloat { (totalH - RankPosterDesignAsset.refHeight * s) / 2 }
    /// 真机全屏截图里动态岛/导航栏会让视觉中心略偏左，前景整体做轻微回正。
    private var visualCenterCorrectionX: CGFloat { -34 * s }

    private var badgeSide: CGFloat {
        rankBadgeAsset == "5005" ? 220 * s : 205 * s
    }

    var body: some View {
        ZStack(alignment: .top) {
            Image("bce6bbf1")
                .interpolation(.high)
                .antialiased(true)
                .resizable()
                .scaledToFill()
                .frame(width: width, height: totalH)
                .clipped()
            posterForegroundStack
                .frame(width: width, height: totalH, alignment: .top)
        }
        .frame(width: width, height: totalH, alignment: .top)
        .clipped()
    }

    private func ry(_ refY: CGFloat) -> CGFloat { refY * s }

    private var posterForegroundStack: some View {
        ZStack(alignment: .topLeading) {
            posterBrandTopRow
                .frame(width: 430 * s, height: 34 * s, alignment: .topLeading)
                .position(x: 243 * s, y: ry(39))

            posterRankTitleBlock
                .frame(width: 226 * s, height: 94 * s, alignment: .leading)
                .position(x: 138 * s, y: ry(176))

            Text("恭喜！你已晋升至")
                .gameFont(.section, scale: s)
                .foregroundStyle(Color(red: 0.10, green: 0.14, blue: 0.20))
                .shadow(color: .white.opacity(0.5), radius: 0, x: 0, y: 1)
                .frame(width: 180 * s, alignment: .center)
                .position(x: 111 * s, y: ry(258))

            rankNameLaurelRow
                .frame(width: 212 * s, height: 55 * s)
                .position(x: 111 * s, y: ry(305))

            rankTagCapsule
                .frame(width: 168 * s)
                .position(x: 114 * s, y: ry(378))

            pedestalBadgeHero
                .frame(width: 270 * s, height: 240 * s)
                .position(x: 341 * s, y: ry(295))

            quoteCard
                .frame(width: 432 * s, height: 74 * s)
                .position(x: 243 * s, y: ry(482))

            expeditionCard
                .frame(width: 432 * s, height: 172 * s)
                .position(x: 243 * s, y: ry(616))

            serverRankingCard
                .frame(width: 432 * s, height: 166 * s)
                .position(x: 243 * s, y: ry(801))

            shareCapsuleWithSparkles(interactive: onShareTap)
                .frame(width: 238 * s, height: 55 * s)
                .position(x: 243 * s, y: ry(943))

            posterFooterRow
                .frame(width: 430 * s, height: 32 * s)
                .position(x: 243 * s, y: ry(991))
        }
        .frame(width: RankPosterDesignAsset.refWidth * s, height: RankPosterDesignAsset.refHeight * s, alignment: .topLeading)
        .offset(x: contentOriginX + visualCenterCorrectionX, y: contentOriginY)
    }

    // MARK: - 顶栏品牌

    private var posterBrandTopRow: some View {
        HStack(alignment: .top, spacing: 0) {
            HStack(spacing: 5 * s) {
                fwShieldMark
                Text("FOCUS WARRIOR")
                    .gameFont(.chip, scale: s)
                    .foregroundStyle(PosterPalette.primaryBlue)
                diagonalStripesPair
            }
            Spacer(minLength: 6 * s)
            HStack(alignment: .top, spacing: 5 * s) {
                VStack(alignment: .trailing, spacing: 1) {
                    Text("STAY FOCUSED")
                    Text("KEEP LEVELING UP")
                }
                .font(.system(size: 6.2 * s, weight: .heavy))
                .foregroundStyle(Color(red: 0.06, green: 0.20, blue: 0.46))
                Image(systemName: "star.fill")
                    .font(.system(size: 8 * s))
                    .foregroundStyle(Color(red: 1.0, green: 0.82, blue: 0.12))
                ZStack {
                    RoundedRectangle(cornerRadius: 2.5 * s, style: .continuous)
                        .fill(PosterPalette.primaryBlue)
                        .frame(width: 15 * s, height: 15 * s)
                    Image(systemName: "star.fill")
                        .font(.system(size: 7 * s, weight: .bold))
                        .foregroundStyle(Color(red: 1.0, green: 0.92, blue: 0.35))
                }
            }
        }
    }

    private var fwShieldMark: some View {
        ZStack {
            Image(systemName: "shield.fill")
                .font(.system(size: 32 * s))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color(red: 0.22, green: 0.52, blue: 0.95), PosterPalette.primaryBlue],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            Text("W")
                .gameFont(.subtitle, scale: s)
                .foregroundStyle(.white)
                .offset(y: -0.5 * s)
        }
    }

    private var diagonalStripesPair: some View {
        HStack(spacing: 2 * s) {
            ForEach(0..<2, id: \.self) { _ in
                Rectangle()
                    .fill(PosterPalette.primaryBlue)
                    .frame(width: 3 * s, height: 13 * s)
                    .rotationEffect(.degrees(16))
            }
        }
    }

    // MARK: - 段位晋升标题区

    private var posterRankTitleBlock: some View {
        VStack(spacing: 3 * s) {
            Text("段位晋升")
                .font(.system(size: 54 * s, weight: .black))
                .foregroundStyle(.white)
                .shadow(color: PosterPalette.primaryBlue.opacity(0.9), radius: 0, x: 2.2 * s, y: 5 * s)
                .shadow(color: .black.opacity(0.22), radius: 2, y: 1.5)
            HStack(spacing: 5 * s) {
                Image(systemName: "leaf.fill")
                    .gameFont(.micro, scale: s)
                    .foregroundStyle(PosterPalette.subtitleBlue)
                Text("RANK UPGRADED")
                    .gameFont(.chip, scale: s)
                    .foregroundStyle(PosterPalette.subtitleBlue)
                Image(systemName: "leaf.fill")
                    .gameFont(.micro, scale: s)
                    .foregroundStyle(PosterPalette.subtitleBlue)
            }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var rankNameLaurelRow: some View {
        HStack(spacing: 4 * s) {
            Image(systemName: "laurel.leading")
                .font(.system(size: 34 * s))
                .foregroundStyle(
                    LinearGradient(colors: [Color(red: 1.0, green: 0.95, blue: 0.55), PosterPalette.titleGold], startPoint: .top, endPoint: .bottom)
                )
            Text(newRankTitle)
                .font(.system(size: 44 * s, weight: .heavy, design: .rounded))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color(red: 1.0, green: 0.93, blue: 0.45), PosterPalette.titleGold],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .minimumScaleFactor(0.42)
                .lineLimit(1)
                .shadow(color: PosterPalette.titleGold.opacity(0.55), radius: 0, x: 0, y: 0)
                .shadow(color: .black.opacity(0.2), radius: 3 * s, y: 2 * s)
            Image(systemName: "laurel.trailing")
                .font(.system(size: 34 * s))
                .foregroundStyle(
                    LinearGradient(colors: [Color(red: 1.0, green: 0.95, blue: 0.55), PosterPalette.titleGold], startPoint: .top, endPoint: .bottom)
                )
        }
        .frame(maxWidth: .infinity)
    }

    private var rankTagCapsule: some View {
        Text("段位图标 · \(newRankTitle)")
            .gameFont(.chip, scale: s)
            .foregroundStyle(.white)
            .lineLimit(1)
            .minimumScaleFactor(0.55)
            .padding(.horizontal, 14 * s)
            .padding(.vertical, 6 * s)
            .background(
                Capsule(style: .continuous)
                    .fill(PosterPalette.primaryBlue)
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(Color.white.opacity(0.35), lineWidth: 0.5)
            )
    }

    // MARK: - 徽章（无石台坑）

    private var pedestalBadgeHero: some View {
        let heroW = badgeSide * 1.12
        return Image(rankBadgeAsset)
            .renderingMode(.original)
            .resizable()
            .scaledToFit()
            .frame(width: heroW, height: heroW)
            .shadow(color: .black.opacity(0.18), radius: 10 * s, y: 6 * s)
    }

    // MARK: - 引言卡

    private var quoteCard: some View {
        VStack(alignment: .leading, spacing: 3 * s) {
            Text("每一分钟专注，\n都在让你变得不可替代。")
                .font(.system(size: 19 * s, weight: .semibold))
                .foregroundStyle(Color(red: 0.18, green: 0.22, blue: 0.28))
                .lineSpacing(1)
                .lineLimit(4)
                .minimumScaleFactor(0.78)
                .fixedSize(horizontal: false, vertical: true)

            HStack {
                Spacer()
                Text("— FOCUS WARRIOR")
                    .gameFont(.microHeavy, scale: s)
                    .foregroundStyle(PosterPalette.primaryBlue)
            }
        }
        .padding(.horizontal, 11 * s)
        .padding(.vertical, 13 * s)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 24 * s, style: .continuous)
                .fill(PosterPalette.quoteCream)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24 * s, style: .continuous)
                .strokeBorder(Color(red: 0.88, green: 0.84, blue: 0.76), lineWidth: 1)
        )
        .overlay(alignment: .topTrailing) {
            Image(systemName: "leaf.fill")
                .font(.system(size: 8 * s))
                .foregroundStyle(Color(red: 0.65, green: 0.76, blue: 0.48).opacity(0.22))
                .rotationEffect(.degrees(18))
                .padding(7 * s)
        }
        .overlay(alignment: .bottomLeading) {
            Image(systemName: "leaf.fill")
                .font(.system(size: 8 * s))
                .foregroundStyle(Color(red: 0.65, green: 0.76, blue: 0.48).opacity(0.2))
                .rotationEffect(.degrees(-14))
                .padding(7 * s)
        }
        .shadow(color: .black.opacity(0.06), radius: 6 * s, y: 3 * s)
    }

    // MARK: - 远征数据卡

    private var expeditionCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            cardSectionHeader(title: "你的远征数据", subtitle: "EXPEDITION DATA")

            HStack(alignment: .center, spacing: 0) {
                expeditionStatColumn(icon: "clock.fill", caption: "累计专注", bigNumber: "\(focusHours)", unit: "小时")
                verticalHairline(height: 90 * s)
                expeditionStatColumn(icon: "figure.fantasy", caption: "驯服怪兽", bigNumber: "\(monstersTamed)", unit: "只")
                verticalHairline(height: 90 * s)
                expeditionStatColumn(icon: "flag.fill", caption: "攻占领地", bigNumber: "\(gatesAttacked)", unit: "个")
            }
            .frame(maxWidth: .infinity, minHeight: 112 * s)
            .background(
                RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                    .fill(Color(red: 1.0, green: 0.985, blue: 0.955))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.86), lineWidth: 1)
            )
        }
        .padding(12 * s)
        .background(
            RoundedRectangle(cornerRadius: 26 * s, style: .continuous)
                .fill(Color.white.opacity(0.94))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 26 * s, style: .continuous)
                .strokeBorder(Color(red: 0.86, green: 0.89, blue: 0.94), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.05), radius: 8 * s, y: 4 * s)
    }

    @ViewBuilder
    private func cardSectionHeader(title: String, subtitle: String) -> some View {
        HStack(alignment: .center, spacing: 5 * s) {
            Text(title)
                .gameFont(.statValue, scale: s)
                .foregroundStyle(PosterPalette.primaryBlue)
            Text(subtitle)
                .gameFont(.microBold, scale: s)
                .foregroundStyle(PosterPalette.primaryBlue.opacity(0.48))
            Spacer(minLength: 4 * s)
            PosterCardHeaderRule(s: s)
        }
        .padding(.bottom, 9 * s)
    }

    // MARK: - 全服位置卡（地球 `69f`）

    private var serverRankingCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            cardSectionHeader(title: "你在全服的位置", subtitle: "SERVER RANKING")

            ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                    .fill(Color(red: 1.0, green: 0.985, blue: 0.955))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.86), lineWidth: 1)
                    )

                Image("69f")
                    .interpolation(.high)
                    .antialiased(true)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 245 * s, height: 104 * s)
                    .opacity(0.88)
                    .position(x: 278 * s, y: 48 * s)

                VStack(alignment: .leading, spacing: 0) {
                    Text("超越了")
                        .gameFont(.section, scale: s)
                        .foregroundStyle(Color(red: 0.20, green: 0.24, blue: 0.30))
                    Text("\(commanderPercentile)%")
                        .font(.system(size: 60 * s, weight: .black, design: .rounded))
                        .foregroundStyle(PosterPalette.primaryBlue)
                        .minimumScaleFactor(0.75)
                    Text("的指挥官")
                        .gameFont(.section, scale: s)
                        .foregroundStyle(Color(red: 0.20, green: 0.24, blue: 0.30))
                }
                .frame(width: 150 * s, alignment: .leading)
                .position(x: 86 * s, y: 53 * s)

                percentileBarStrip
                    .frame(width: 254 * s, height: 13 * s)
                    .position(x: 278 * s, y: 88 * s)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 108 * s)
        }
        .padding(12 * s)
        .background(
            RoundedRectangle(cornerRadius: 26 * s, style: .continuous)
                .fill(Color.white.opacity(0.94))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 26 * s, style: .continuous)
                .strokeBorder(Color(red: 0.86, green: 0.89, blue: 0.94), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.05), radius: 8 * s, y: 4 * s)
    }

    private func verticalHairline(height: CGFloat) -> some View {
        Rectangle()
            .fill(Color.gray.opacity(0.22))
            .frame(width: 1 / max(UIScreen.main.scale, 1), height: height)
            .padding(.horizontal, 2 * s)
    }

    private func expeditionStatColumn(icon: String, caption: String, bigNumber: String, unit: String) -> some View {
        VStack(spacing: 4 * s) {
            Image(systemName: icon)
                .gameFont(.heroLarge, scale: s)
                .foregroundStyle(PosterPalette.primaryBlue)
            Text(caption)
                .gameFont(.chip, scale: s)
                .foregroundStyle(Color(red: 0.45, green: 0.50, blue: 0.56))
                .multilineTextAlignment(.center)
            Text(bigNumber)
                .font(.system(size: 40 * s, weight: .black, design: .rounded))
                .foregroundStyle(PosterPalette.primaryBlue)
            Text(unit)
                .gameFont(.chip, scale: s)
                .foregroundStyle(Color(red: 0.42, green: 0.48, blue: 0.54))
        }
        .frame(maxWidth: .infinity)
        .minimumScaleFactor(0.72)
        .multilineTextAlignment(.center)
    }

    private var percentileBarStrip: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let pct = CGFloat(commanderPercentile) / 100
            let fillW = max(24 * s, min(w, w * pct))

            ZStack {
                Capsule()
                    .fill(Color(red: 0.88, green: 0.91, blue: 0.96))

                HStack(spacing: 0) {
                    LinearGradient(
                        colors: [PosterPalette.barFillStart, PosterPalette.barFillEnd],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: fillW)

                    ZStack {
                        LinearGradient(colors: [
                            PosterPalette.shareBlueBottom.opacity(0.42),
                            Color(red: 0.82, green: 0.88, blue: 0.99)
                        ], startPoint: .leading, endPoint: .trailing)
                        PosterBarStripeMask(stripeW: 5 * s, lineW: 1)
                            .blendMode(.plusLighter)
                            .opacity(0.72)
                        LinearGradient(
                            colors: [.white.opacity(0.42), .clear],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        .blendMode(.overlay)
                    }
                    .frame(width: max(0, w - fillW))
                }
                .clipShape(Capsule())

                Capsule()
                    .strokeBorder(Color.white.opacity(0.55), lineWidth: 1)
            }
            .frame(height: 11 * s)
        }
        .frame(height: 11 * s)
    }

    // MARK: - 分享 + 星光

    private func shareCapsuleWithSparkles(interactive: (() -> Void)?) -> some View {
        shareCapsule(interactive: interactive)
            .overlay {
                GeometryReader { geo in
                    let w = geo.size.width
                    let h = geo.size.height
                    ZStack {
                        Image(systemName: "sparkle")
                            .font(.system(size: 8 * s, weight: .bold))
                            .foregroundStyle(.white.opacity(0.92))
                            .position(x: w * 0.12, y: h * 0.35)
                        Image(systemName: "sparkle")
                            .font(.system(size: 6 * s, weight: .bold))
                            .foregroundStyle(.white.opacity(0.78))
                            .position(x: w * 0.88, y: h * 0.38)
                        Image(systemName: "sparkle")
                            .font(.system(size: 7 * s, weight: .bold))
                            .foregroundStyle(.white.opacity(0.85))
                            .position(x: w * 0.18, y: h * 0.72)
                        Image(systemName: "sparkle")
                            .font(.system(size: 5.5 * s, weight: .bold))
                            .foregroundStyle(.white.opacity(0.7))
                            .position(x: w * 0.82, y: h * 0.68)
                    }
                    .allowsHitTesting(false)
                }
                .allowsHitTesting(false)
            }
    }

    @ViewBuilder private func shareCapsule(interactive: (() -> Void)?) -> some View {
        let capsuleLabel = shareCapsuleContent
            .foregroundStyle(.white)
            .shadow(color: .white.opacity(0.35), radius: 0, x: 0, y: 1)

        let base = capsuleLabel
            .frame(maxWidth: .infinity)
            .padding(.vertical, 11 * s)
            .background(
                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [PosterPalette.shareBlueTop, PosterPalette.shareBlueBottom],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(Color.white.opacity(0.55), lineWidth: 1.2)
                    .blendMode(.screen)
            )
            .shadow(color: PosterPalette.shareBlueTop.opacity(0.38), radius: 8 * s, y: 3 * s)
            .padding(.top, 2 * s)

        if let interactive {
            Button(action: interactive) { base }.buttonStyle(.plain)
        } else {
            base.allowsHitTesting(false)
        }
    }

    private var shareCapsuleContent: some View {
        HStack(spacing: 8 * s) {
            Image(systemName: "square.and.arrow.up")
                .gameFont(.statValue, scale: s)
            Text("一键分享")
                .gameFont(.hero, scale: s)
        }
    }

    private var posterFooterRow: some View {
        HStack(alignment: .center, spacing: 0) {
            HStack(spacing: 4 * s) {
                Image(systemName: "shield.fill")
                    .gameFont(.hero, scale: s)
                    .foregroundStyle(PosterPalette.primaryBlue.opacity(0.85))
                Text("KEEP GOING / THE BEST IS YET TO COME.")
                    .font(.system(size: 8 * s, weight: .semibold))
                    .foregroundStyle(Color(red: 0.22, green: 0.28, blue: 0.38))
            }
            .lineLimit(1)
            .minimumScaleFactor(0.65)
            Spacer(minLength: 6 * s)
            Text("FOCUS · PLAN · CONQUER")
                .font(.system(size: 8 * s, weight: .heavy, design: .rounded))
                .foregroundStyle(PosterPalette.primaryBlue)
                .lineLimit(1)
        }
        .padding(.top, 4 * s)
    }
}

// MARK: - Full screen + share

struct RankPromotionPosterView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.applicationIntent) private var applicationIntent
    private var totalFocusSeconds: Int { applicationIntent.productionFlowViewState.totalFocusSeconds }
    private var totalFocusMinutes: Int { applicationIntent.productionFlowViewState.totalFocusMinutes }
    private var monstersTamed: Int { applicationIntent.productionFlowViewState.monstersTamed }
    private var gatesAttacked: Int { applicationIntent.productionFlowViewState.gatesAttacked }

    let newRankTitle: String
    let rankBadgeAsset: String

    @State private var sharePayload: RankPosterSharePayload?
    @State private var isRenderingShare = false

    private var focusHours: Int {
        let fromSeconds = totalFocusSeconds / 3600
        let fromMinutes = totalFocusMinutes / 60
        return max(fromSeconds, fromMinutes)
    }

    private var commanderPercentile: Int {
        rankPosterCommanderPercentile(
            competitiveScore: applicationIntent.actionGameState.competitiveScore,
            focusMinutesRounded: max(totalFocusMinutes, totalFocusSeconds / 60),
            rankIndex: applicationIntent.actionGameState.rankIndex,
            milestones: applicationIntent.actionGameState.milestoneCount
        )
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Image("bce6bbf1")
                    .interpolation(.high)
                    .antialiased(true)
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()

                GeometryReader { geo in
                    RankPromotionPosterCanvas(
                        width: geo.size.width,
                        newRankTitle: newRankTitle,
                        rankBadgeAsset: rankBadgeAsset,
                        focusHours: focusHours,
                        monstersTamed: monstersTamed,
                        gatesAttacked: gatesAttacked,
                        commanderPercentile: commanderPercentile,
                        viewportHeight: geo.size.height,
                        onShareTap: { Task { await exportAndPresentShare() } }
                    )
                    .frame(width: geo.size.width, height: geo.size.height)
                    .ignoresSafeArea()
                }
                .ignoresSafeArea()

                if isRenderingShare {
                    Color.black.opacity(0.35)
                        .ignoresSafeArea()
                    ProgressView()
                        .tint(.white)
                        .scaleEffect(1.2)
                        .padding(24)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
            .navigationTitle("晋升海报")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("关闭") { dismiss() }
                }
            }
        }
        .sheet(item: $sharePayload) { payload in
            ActivityView(activityItems: payload.items)
        }
    }

    /// 按比例稿高度缩放宽度，保证一屏纵向容纳（不写 ScrollView）。
    private func posterCanvasFitWidth(maxWidth: CGFloat, availableHeight: CGFloat) -> CGFloat {
        let ratio = RankPosterDesignAsset.aspectHeightPerWidth
        var w = maxWidth
        while w > 268 && (w * ratio) > availableHeight + 1 {
            w -= 3
        }
        return max(268, w)
    }

    @MainActor
    private func exportAndPresentShare() async {
        isRenderingShare = true
        defer { isRenderingShare = false }

        let w: CGFloat = RankPosterDesignAsset.refWidth
        let exportH = w * RankPosterDesignAsset.aspectHeightPerWidth
        let canvas = RankPromotionPosterCanvas(
            width: w,
            newRankTitle: newRankTitle,
            rankBadgeAsset: rankBadgeAsset,
            focusHours: focusHours,
            monstersTamed: monstersTamed,
            gatesAttacked: gatesAttacked,
            commanderPercentile: commanderPercentile,
            viewportHeight: exportH,
            onShareTap: nil
        )
        let box = CGSize(width: w, height: canvas.heightForExport(width: w))
        let renderer = ImageRenderer(content: canvas.frame(width: box.width, height: box.height))
        renderer.scale = UIScreen.main.scale
        renderer.proposedSize = ProposedViewSize(width: box.width, height: box.height)

        guard let ui = renderer.uiImage else {
            sharePayload = RankPosterSharePayload(items: [sharePlainText()])
            return
        }
        sharePayload = RankPosterSharePayload(items: [ui, sharePlainText()])
    }

    private func sharePlainText() -> String {
        """
        FOCUS WARRIOR · 段位晋升
        \(newRankTitle)
        累计专注 \(focusHours) 小时 · 驯服怪兽 \(monstersTamed) 只 · 攻占领地 \(gatesAttacked) 个
        超越 \(commanderPercentile)% 指挥官（本地估值）
        """
    }
}

private extension RankPromotionPosterCanvas {
    func heightForExport(width w: CGFloat) -> CGFloat {
        w * RankPosterDesignAsset.aspectHeightPerWidth
    }
}

private struct RankPosterSharePayload: Identifiable {
    let id = UUID()
    let items: [Any]
}

private struct ActivityView: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

#Preview {
    RankPromotionPosterView(newRankTitle: "黄金 I", rankBadgeAsset: "d337")
        .environmentObject(GameState())
}
