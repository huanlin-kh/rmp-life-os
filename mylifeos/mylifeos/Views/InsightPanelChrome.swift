//
//  InsightPanelChrome.swift
//  mylifeos
//
//  认知子页：全屏单张底图 + 与主页烦恼卡片同款半透明面板。
//

import SwiftUI
import UIKit

enum InsightPanelChrome {
    /// 作战档案 / 成长记录共用一张全屏插画（一页一图，不叠 Tab 底图）。
    static let overlayPageBackground = "tmp_ 1"

    /// 与 `GamePageContainer.fullScreenBackdrop` 同规格铺满物理屏，避免滚动时露出第二层底图。
    struct FullPageBackground: View {
        let assetName: String

        var body: some View {
            let bounds = UIScreen.main.bounds
            let w = bounds.width
            let h = bounds.height
            Group {
                if let bg = UIImage(named: assetName) {
                    Image(uiImage: bg)
                        .renderingMode(.original)
                        .interpolation(.high)
                        .antialiased(true)
                        .resizable()
                        .scaledToFill()
                } else {
                    Color(red: 0.42, green: 0.76, blue: 0.92)
                }
            }
            .frame(width: w, height: h, alignment: .center)
            .clipped()
            .frame(width: w, height: h)
            .position(x: w / 2, y: h / 2)
            .allowsHitTesting(false)
        }
    }

    static let mainFill = Color.white.opacity(0.85)
    static let mainStroke = Color.white.opacity(0.85)
    static let innerFill = Color.white.opacity(0.92)
    static let innerStroke = Color(red: 0.84, green: 0.88, blue: 0.82)
    static let pillFill = Color.white.opacity(0.88)

    static func mainCardBackground(cornerRadius: CGFloat, scale: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(mainFill)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(mainStroke, lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.16), radius: 14 * scale, x: 0, y: 6 * scale)
            .shadow(color: .black.opacity(0.08), radius: 4 * scale, x: 0, y: 2 * scale)
    }

    static func innerPanelBackground(cornerRadius: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(innerFill)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(innerStroke, lineWidth: 1)
            )
    }

    /// 认知子页悬挂木牌标题素材（反馈与调整 / 今日执行 / 查看 SOP 共用）。
    static let woodPlankAssetName = "9e21"

    static func woodPlankPt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }

    /// 认知子页统一字号（与作战档案 `InsightTroubleDetailView` 一致，473pt 基准 × scale）。
    enum OverlayTypography {
        static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }

        static func font(_ size: CGFloat, scale: CGFloat, weight: Font.Weight = .regular) -> Font {
            .system(size: size * scale, weight: weight)
        }

        static let navIcon: CGFloat = 16
        static let navHelpIcon: CGFloat = 20
        static let navHelpLabel: CGFloat = 13
        static let pageSubtitle: CGFloat = 13
        static let woodPlankTitle: CGFloat = 21
        static let woodPlankSubtitle: CGFloat = 13
        static let sectionTitle: CGFloat = 16
        static let sectionEmoji: CGFloat = 18
        static let rowLabel: CGFloat = 14
        static let body: CGFloat = 15
        static let bodySecondary: CGFloat = 14
        static let caption: CGFloat = 13
        static let micro: CGFloat = 11
        static let buttonPrimary: CGFloat = 13
        static let buttonSecondary: CGFloat = 14
        static let statValue: CGFloat = 16
        static let inlineIcon: CGFloat = 14
        static let actionIcon: CGFloat = 16
        static let emojiMedium: CGFloat = 18
    }

    @ViewBuilder
    static func woodPlankBackground(scale: CGFloat, width: CGFloat?, height: CGFloat) -> some View {
        let wood = Color(red: 0.62, green: 0.42, blue: 0.22)
        let woodDeep = Color(red: 0.48, green: 0.30, blue: 0.14)
        if UIImage(named: woodPlankAssetName) != nil {
            Image(woodPlankAssetName)
                .renderingMode(.original)
                .interpolation(.high)
                .antialiased(true)
                .resizable()
                .scaledToFit()
                .frame(width: width, height: height)
                .frame(maxWidth: width == nil ? .infinity : width)
        } else {
            RoundedRectangle(cornerRadius: woodPlankPt(12, scale: scale), style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [wood, woodDeep],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: width, height: height)
                .frame(maxWidth: width == nil ? .infinity : width)
        }
    }

    /// 设计稿木牌标题：`9e21` 底图 + 居中标题（可选副标题）。
    struct WoodPlankTitleSign: View {
        let title: String
        let scale: CGFloat
        var plankWidth: CGFloat = 360
        var plankHeight: CGFloat = 98
        var titleFontSize: CGFloat = OverlayTypography.woodPlankTitle
        /// 负值将标题在木牌内上移（设计稿 pt）。
        var titleVerticalOffset: CGFloat = 0
        var subtitle: String? = nil
        var subtitleFontSize: CGFloat = OverlayTypography.woodPlankSubtitle

        private static let titleColor = Color(red: 0.98, green: 0.94, blue: 0.86)
        private static let woodDeep = Color(red: 0.48, green: 0.30, blue: 0.14)

        var body: some View {
            ZStack {
                woodPlankBackground(
                    scale: scale,
                    width: woodPlankPt(plankWidth, scale: scale),
                    height: woodPlankPt(plankHeight, scale: scale)
                )
                VStack(spacing: woodPlankPt(4, scale: scale)) {
                    Text(title)
                        .font(.system(size: woodPlankPt(titleFontSize, scale: scale), weight: .heavy))
                        .foregroundStyle(Self.titleColor)
                        .shadow(color: .black.opacity(0.28), radius: woodPlankPt(2, scale: scale), y: woodPlankPt(1, scale: scale))
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.82)
                        .padding(.horizontal, woodPlankPt(28, scale: scale))
                        .offset(y: woodPlankPt(titleVerticalOffset, scale: scale))
                    if let subtitle {
                        Text(subtitle)
                            .font(.system(size: woodPlankPt(subtitleFontSize, scale: scale), weight: .bold))
                            .foregroundStyle(Self.woodDeep)
                            .padding(.horizontal, woodPlankPt(10, scale: scale))
                            .padding(.vertical, woodPlankPt(2, scale: scale))
                            .background(Capsule().fill(Color(red: 0.96, green: 0.88, blue: 0.72)))
                    }
                }
                .padding(.vertical, woodPlankPt(10, scale: scale))
            }
            .frame(maxWidth: .infinity)
        }
    }
}
