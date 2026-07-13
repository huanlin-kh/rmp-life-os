//
//  DesignSystem.swift
//  mylifeos
//
//  色彩、圆角、阴影等（对齐参考稿「治愈 / 毛玻璃 / 天蓝主色」）
//

import SwiftUI

enum AppSkin: String, CaseIterable {
    case defaultSkin = "default"
    case diamondGlow = "diamondGlow"
    case kingAura = "kingAura"
}

// MARK: - 全 Tab 统一字号（设计稿基准宽 473pt）

enum GamePageTypography {
    static let refWidth: CGFloat = 473
    static let minScale: CGFloat = 0.82

    enum Style {
        /// 卡片区块标题：挑战战绩、勋章墙
        case section
        /// 卡片内小标题：总挑战战绩
        case rowTitle
        /// 段位名、大号强调
        case rankName
        /// 正文
        case body
        case bodyBold
        /// 辅助说明
        case caption
        case captionBold
        case captionHeavy
        /// 最小字
        case micro
        case microBold
        case microHeavy
        /// 三列统计
        case statLabel
        case statValue
        case statSuffix
        /// 顶栏货币、按钮
        case chip
        case chipBold
        /// 链接「全部勋章」
        case link
        /// 次级标题（介于 rowTitle 与 section）
        case subtitle
        /// 大号数字 / 主标题强调
        case hero
        case heroLarge
        /// SF Symbol 与字号对齐
        case iconSection
        case iconBody
        case iconCaption
        case iconStat
        case hint
        case progressLabel
    }

    static func scale(for layoutWidth: CGFloat) -> CGFloat {
        max(layoutWidth / refWidth, minScale)
    }

    static func pointSize(_ style: Style) -> CGFloat {
        switch style {
        case .section: return 18
        case .rowTitle: return 15
        case .rankName: return 20
        case .body: return 13
        case .bodyBold: return 13
        case .caption: return 11
        case .captionBold: return 11
        case .captionHeavy: return 11
        case .micro: return 10
        case .microBold: return 10
        case .microHeavy: return 10
        case .statLabel: return 12
        case .statValue: return 20
        case .statSuffix: return 12
        case .chip: return 14
        case .chipBold: return 14
        case .link: return 14
        case .subtitle: return 16
        case .hero: return 24
        case .heroLarge: return 28
        case .iconSection: return 15
        case .iconBody: return 13
        case .iconCaption: return 11
        case .iconStat: return 22
        case .hint: return 12
        case .progressLabel: return 13
        }
    }

    static func font(_ style: Style, scale: CGFloat) -> Font {
        let size = pointSize(style) * scale
        switch style {
        case .section, .rankName:
            return .system(size: size, weight: .heavy, design: .rounded)
        case .subtitle:
            return .system(size: size, weight: .bold)
        case .rowTitle, .chip, .statSuffix:
            return .system(size: size, weight: .heavy)
        case .body:
            return .system(size: size, weight: .semibold)
        case .bodyBold, .captionBold, .link, .progressLabel:
            return .system(size: size, weight: .bold)
        case .caption, .statLabel, .hint, .micro:
            return .system(size: size, weight: .semibold)
        case .captionHeavy, .microHeavy:
            return .system(size: size, weight: .heavy)
        case .microBold, .chipBold:
            return .system(size: size, weight: .bold)
        case .statValue:
            return .system(size: size, weight: .black)
        case .hero, .heroLarge:
            return .system(size: size, weight: .black, design: .rounded)
        case .iconSection, .iconBody, .iconCaption, .iconStat:
            return .system(size: size, weight: .bold)
        }
    }

    static func iconPointSize(_ style: Style, scale: CGFloat) -> CGFloat {
        pointSize(style) * scale
    }
}

extension View {
    func gameFont(_ style: GamePageTypography.Style, scale: CGFloat) -> some View {
        font(GamePageTypography.font(style, scale: scale))
    }
}

extension Text {
    /// 保留 `Text` 类型，便于 `Text + Text` 拼接高亮片段。
    func gameFont(_ style: GamePageTypography.Style, scale: CGFloat) -> Text {
        font(GamePageTypography.font(style, scale: scale))
    }
}

enum AppTheme {
    /// 主按钮、主线标签蓝（与参考 RGB 约 0.35, 0.65, 1.0 一致）
    static let actionBlue = Color(red: 0.35, green: 0.65, blue: 1.0)
    static let mainLineTag = actionBlue
    static let sideLineTag = Color(red: 0.20, green: 0.78, blue: 0.45)
    static let titleGreen = Color(red: 0.10, green: 0.32, blue: 0.18)
    static let subtitleGray = Color(red: 0.35, green: 0.39, blue: 0.43)
    static let cardCorner: CGFloat = 20
    static let cardCornerInner: CGFloat = 16
    static let fieldGreenInner = Color(red: 0.90, green: 0.97, blue: 0.82)

    static func backgroundTint(for skin: AppSkin) -> Color {
        switch skin {
        case .defaultSkin:
            return .clear
        case .diamondGlow:
            return Color(red: 0.72, green: 0.86, blue: 1.0).opacity(0.10)
        case .kingAura:
            return Color(red: 0.98, green: 0.85, blue: 0.35).opacity(0.10)
        }
    }
}

extension View {
    /// 玻璃拟态：毛玻璃 + 白描边 + 轻阴影
    func glassCard(cornerRadius: CGFloat = AppTheme.cardCorner) -> some View {
        self
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .shadow(color: .black.opacity(0.08), radius: 16, y: 6)
            }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                .white.opacity(0.75),
                                .white.opacity(0.25)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
    }
}

struct KingBreathingModifier: ViewModifier {
    let enabled: Bool
    @State private var breathing = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(enabled ? (breathing ? 1.05 : 0.96) : 1.0)
            .opacity(enabled ? (breathing ? 1.0 : 0.86) : 1.0)
            .shadow(color: enabled ? Color.yellow.opacity(breathing ? 0.6 : 0.2) : .clear, radius: enabled ? (breathing ? 16 : 8) : 0)
            .animation(enabled ? .easeInOut(duration: 1.3).repeatForever(autoreverses: true) : .default, value: breathing)
            .onAppear {
                guard enabled else { return }
                breathing = true
            }
    }
}

extension View {
    func kingBreathingEffect(enabled: Bool) -> some View {
        modifier(KingBreathingModifier(enabled: enabled))
    }
}

extension String {
    /// 关卡页「模块目标」等短展示：压缩至至多 `maxCharacters` 个字（按 Character 计数），超出追加「…」。默认 10 字（约 8–10 字档）。
    func displayCompressedGoal(maxCharacters: Int = 10) -> String {
        let t = trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return t }
        guard t.count > maxCharacters else { return t }
        let end = t.index(t.startIndex, offsetBy: maxCharacters)
        return String(t[..<end]) + "…"
    }
}
