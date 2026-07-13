//
//  ChooseTerritoryPage.swift
//  mylifeos
//
//  蓝图 · 新建领地 · 选择你的领地（设计稿 473pt 基准；顶图 cc9，卡片岛 4e4/5d1/ac06/c5e/ef3）
//

import SwiftUI
import UIKit

// MARK: - Tokens

private enum CTP {
    static let refW: CGFloat = 473
    static let refH: CGFloat = 1024

    static let heroBg = "cc9"
    /// cc9 导出为整页 853×1844，顶栏约占设计稿高度比例
    static let heroBgAspect: CGFloat = 1844.0 / 853.0

    static let titleInk = Color(red: 0.09, green: 0.24, blue: 0.52)
    static let subtitleInk = Color(red: 0.38, green: 0.54, blue: 0.76)
    static let quotaInk = Color(red: 0.52, green: 0.60, blue: 0.70)
    static let cardTitleInk = Color(red: 0.11, green: 0.18, blue: 0.34)
    static let cardSubtitleInk = Color(red: 0.48, green: 0.54, blue: 0.62)
    static let pageFill = Color(red: 0.97, green: 0.99, blue: 1.0)
    static let sheetFill = Color(red: 0.99, green: 0.99, blue: 1.0)
    static let footerFill = Color(red: 0.90, green: 0.95, blue: 0.99)
    static let footerInk = Color(red: 0.38, green: 0.44, blue: 0.52)
    static let leafGreen = Color(red: 0.28, green: 0.72, blue: 0.42)
    static let progressGreen = Color(red: 0.24, green: 0.88, blue: 0.42)
    static let progressMuted = Color(red: 0.55, green: 0.65, blue: 0.75).opacity(0.5)
    static let progressInk = Color(red: 0.12, green: 0.28, blue: 0.48)
    static let chevronFill = Color(red: 0.94, green: 0.96, blue: 0.98)
    static let chevronInk = Color(red: 0.55, green: 0.60, blue: 0.66)
    static let primaryBtn = Color(red: 0.13, green: 0.38, blue: 0.92)
    static let primaryBtnDisabled = Color(red: 0.72, green: 0.78, blue: 0.86)
    static let selectStroke = Color(red: 0.22, green: 0.52, blue: 0.92)

    /// 从刘海下缘到白底列表顶部的距离（须盖住右侧城堡完整高度）
    static let headerBandBelowSafe: CGFloat = 388
    static let topRowBelowSafe: CGFloat = 2
    static let progressBelowBackRow: CGFloat = 8
    /// cc9 额外上拉（设计 pt，负值=背景上移、城堡露出更多）
    static let heroBgPullUp: CGFloat = 36
    /// 白底列表与顶图衔接重叠（保持很小，避免挡岛）
    static let sheetOverlap: CGFloat = 6
    /// 白底列表整体上移（设计 pt），卡片贴近 cc9 岛屿下缘且不遮挡背景岛
    static let sheetRaise: CGFloat = 24
    static let backSize: CGFloat = 40
    static let cardHeight: CGFloat = 86
    static let cardRadius: CGFloat = 18
    static let cardSpacing: CGFloat = 10
    static let hPad: CGFloat = 16
    static let islandW: CGFloat = 88
    static let categoryIcon: CGFloat = 26
    static let chevronSize: CGFloat = 30
    static let createBtnHeight: CGFloat = 52

    static func s(_ width: CGFloat) -> CGFloat { max(width / refW, 0.82) }
    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }
}

private struct CTPPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.78), value: configuration.isPressed)
    }
}

// MARK: - Option model

struct ChooseTerritoryOption: Identifiable, Equatable {
    let id: String
    let title: String
    let subtitle: String
    let islandAsset: String
    let sfSymbol: String
    let iconTint: Color
    let gradientTop: Color
    let gradientBottom: Color
    let isCustom: Bool

    static let presets: [ChooseTerritoryOption] = [
        .init(
            id: "wealth",
            title: "财富事业",
            subtitle: "打造收入，创造财富自由",
            islandAsset: "4e4",
            sfSymbol: "briefcase.fill",
            iconTint: Color(red: 0.22, green: 0.52, blue: 0.92),
            gradientTop: Color(red: 0.97, green: 0.99, blue: 1.0),
            gradientBottom: Color(red: 0.91, green: 0.96, blue: 1.0),
            isCustom: false
        ),
        .init(
            id: "learning",
            title: "学习成长",
            subtitle: "提升能力，持续成长",
            islandAsset: "5d1",
            sfSymbol: "book.fill",
            iconTint: Color(red: 0.24, green: 0.72, blue: 0.42),
            gradientTop: Color(red: 0.97, green: 1.0, blue: 0.97),
            gradientBottom: Color(red: 0.91, green: 0.98, blue: 0.93),
            isCustom: false
        ),
        .init(
            id: "health",
            title: "健康身材",
            subtitle: "强健体魄，活力生活",
            islandAsset: "ac06",
            sfSymbol: "heart.fill",
            iconTint: Color(red: 0.92, green: 0.38, blue: 0.52),
            gradientTop: Color(red: 1.0, green: 0.97, blue: 0.98),
            gradientBottom: Color(red: 0.99, green: 0.92, blue: 0.95),
            isCustom: false
        ),
        .init(
            id: "relationship",
            title: "人际关系",
            subtitle: "建立连接，收获更多支持",
            islandAsset: "c5e",
            sfSymbol: "person.2.fill",
            iconTint: Color(red: 0.58, green: 0.42, blue: 0.88),
            gradientTop: Color(red: 0.98, green: 0.96, blue: 1.0),
            gradientBottom: Color(red: 0.94, green: 0.91, blue: 0.99),
            isCustom: false
        ),
        .init(
            id: "custom",
            title: "自定义领地",
            subtitle: "创建属于你的独特目标",
            islandAsset: "ef3",
            sfSymbol: "pencil",
            iconTint: Color(red: 0.96, green: 0.62, blue: 0.18),
            gradientTop: Color(red: 1.0, green: 0.99, blue: 0.95),
            gradientBottom: Color(red: 0.99, green: 0.95, blue: 0.88),
            isCustom: true
        ),
    ]
}

// MARK: - Page

struct ChooseTerritoryPage: View {
    var currentStep: Int = 1
    var totalSteps: Int = 7
    let onConfirm: (ChooseTerritoryOption, String?) -> Void
    let onClose: () -> Void

    @State private var selectedOption: ChooseTerritoryOption?
    @State private var customTerritoryName = ""
    @FocusState private var isCustomNameFocused: Bool

    private var canConfirm: Bool {
        guard let selected = selectedOption else { return false }
        if selected.isCustom {
            return !customTerritoryName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        return true
    }

    var body: some View {
        let w = UIScreen.main.bounds.width
        let s = CTP.s(w)
        let bottomInset = AppSafeAreaInset.keyWindowBottom()

        GeometryReader { geo in
            let safeTop = AppSafeAreaInset.keyWindowTop()
            let bandH = CTP.pt(CTP.headerBandBelowSafe, scale: s)
            let overlap = CTP.pt(CTP.sheetOverlap, scale: s)
            let listTop = safeTop + bandH - overlap - CTP.pt(CTP.sheetRaise, scale: s)
            let headerClipH = listTop + overlap

            ZStack(alignment: .top) {
                cc9HeaderBackground(
                    scale: s,
                    width: geo.size.width,
                    clipHeight: headerClipH
                )

                VStack(spacing: 0) {
                    Color.clear
                        .frame(height: listTop)
                        .allowsHitTesting(false)

                    VStack(spacing: 0) {
                        ScrollView(.vertical, showsIndicators: false) {
                            VStack(spacing: CTP.pt(CTP.cardSpacing, scale: s)) {
                                ForEach(ChooseTerritoryOption.presets) { option in
                                    territoryCard(option, scale: s, isSelected: selectedOption == option)
                                }
                            }
                            .padding(.horizontal, CTP.pt(CTP.hPad, scale: s))
                            .padding(.top, CTP.pt(4, scale: s))
                            .padding(.bottom, CTP.pt(8, scale: s))
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                        bottomChrome(scale: s, bottomInset: bottomInset)
                    }
                    .frame(width: geo.size.width, height: max(0, geo.size.height - listTop), alignment: .top)
                    .background(
                        UnevenRoundedRectangle(
                            topLeadingRadius: CTP.pt(22, scale: s),
                            topTrailingRadius: CTP.pt(22, scale: s)
                        )
                        .fill(CTP.sheetFill)
                    )
                }

                heroChromeOverlay(
                    scale: s,
                    safeTop: safeTop,
                    width: geo.size.width
                )
                .zIndex(100)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .background(CTP.pageFill)
        .ignoresSafeArea(.container, edges: [.top, .bottom])
    }

    // MARK: cc9 顶区背景（铺满状态栏，不裁掉右侧城堡）

    private func cc9HeaderBackground(scale s: CGFloat, width: CGFloat, clipHeight: CGFloat) -> some View {
        let safeTop = AppSafeAreaInset.keyWindowTop()
        let offsetY = -safeTop - CTP.pt(CTP.heroBgPullUp, scale: s)
        return Group {
            if UIImage(named: CTP.heroBg) != nil {
                Image(CTP.heroBg)
                    .renderingMode(.original)
                    .interpolation(.high)
                    .resizable()
                    .scaledToFill()
                    .frame(width: width, height: width * CTP.heroBgAspect)
                    .offset(y: offsetY)
            } else {
                LinearGradient(
                    colors: [
                        Color(red: 0.45, green: 0.78, blue: 0.98),
                        Color(red: 0.72, green: 0.90, blue: 1.0)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
        .frame(width: width, height: clipHeight, alignment: .top)
        .clipped()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .allowsHitTesting(false)
    }

    // MARK: 标题叠在 cc9 上（紧贴刘海下方，不占列表布局高度）

    private func heroChromeOverlay(scale s: CGFloat, safeTop: CGFloat, width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: CTP.pt(8, scale: s)) {
            HStack {
                Button {
                    isCustomNameFocused = false
                    UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: 0.65)
                    onClose()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: CTP.pt(17, scale: s), weight: .bold))
                        .foregroundStyle(Color(red: 0.35, green: 0.40, blue: 0.48))
                        .frame(width: CTP.pt(CTP.backSize, scale: s), height: CTP.pt(CTP.backSize, scale: s))
                        .background(Circle().fill(Color.white))
                        .shadow(color: .black.opacity(0.08), radius: CTP.pt(4, scale: s), y: CTP.pt(2, scale: s))
                        .contentShape(Circle())
                }
                .buttonStyle(CTPPressStyle())
                Spacer(minLength: 0)
            }

            VStack(spacing: CTP.pt(6, scale: s)) {
                Text("\(currentStep)/\(totalSteps) 选择领地")
                    .font(.system(size: CTP.pt(15, scale: s), weight: .semibold))
                    .foregroundStyle(CTP.progressInk)
                HStack(spacing: CTP.pt(6, scale: s)) {
                    ForEach(1 ... totalSteps, id: \.self) { step in
                        Circle()
                            .fill(step == currentStep ? CTP.progressGreen : CTP.progressMuted)
                            .frame(
                                width: CTP.pt(step == currentStep ? 8 : 6, scale: s),
                                height: CTP.pt(step == currentStep ? 8 : 6, scale: s)
                            )
                    }
                }
            }
            .frame(maxWidth: .infinity)

            VStack(alignment: .leading, spacing: CTP.pt(5, scale: s)) {
                HStack(spacing: CTP.pt(6, scale: s)) {
                    Image(systemName: "leaf.fill")
                        .font(.system(size: CTP.pt(14, scale: s), weight: .bold))
                        .foregroundStyle(CTP.leafGreen)
                    Text("选择你的领地")
                        .font(.system(size: CTP.pt(26, scale: s), weight: .heavy))
                        .foregroundStyle(CTP.titleInk)
                    Image(systemName: "leaf.fill")
                        .font(.system(size: CTP.pt(14, scale: s), weight: .bold))
                        .foregroundStyle(CTP.leafGreen)
                        .scaleEffect(x: -1, y: 1)
                }
                Text("选择一个方向，开始你的专属蓝图")
                    .font(.system(size: CTP.pt(14, scale: s), weight: .semibold))
                    .foregroundStyle(CTP.subtitleInk)
                    .multilineTextAlignment(.leading)
                Text("本月领地命名：无限制")
                    .font(.system(size: CTP.pt(12, scale: s), weight: .semibold))
                    .foregroundStyle(CTP.quotaInk)
            }
            .frame(maxWidth: width * 0.56, alignment: .leading)
        }
        .padding(.horizontal, CTP.pt(CTP.hPad, scale: s))
        .padding(.top, safeTop + CTP.pt(CTP.topRowBelowSafe, scale: s))
        .frame(width: width, alignment: .topLeading)
        .allowsHitTesting(true)
    }

    // MARK: Card

    private func territoryCard(_ option: ChooseTerritoryOption, scale s: CGFloat, isSelected: Bool) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: 0.75)
            selectedOption = option
            if option.isCustom {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    isCustomNameFocused = true
                }
            } else {
                isCustomNameFocused = false
            }
        } label: {
            HStack(spacing: CTP.pt(8, scale: s)) {
                islandArt(option.islandAsset, scale: s)
                VStack(alignment: .leading, spacing: CTP.pt(4, scale: s)) {
                    HStack(spacing: CTP.pt(6, scale: s)) {
                        ZStack {
                            Circle()
                                .fill(option.iconTint)
                                .frame(width: CTP.pt(CTP.categoryIcon, scale: s), height: CTP.pt(CTP.categoryIcon, scale: s))
                            Image(systemName: option.sfSymbol)
                                .font(.system(size: CTP.pt(12, scale: s), weight: .bold))
                                .foregroundStyle(.white)
                        }
                        Text(option.isCustom && isSelected && !customTerritoryName.isEmpty ? customTerritoryName : option.title)
                            .font(.system(size: CTP.pt(17, scale: s), weight: .heavy))
                            .foregroundStyle(CTP.cardTitleInk)
                            .lineLimit(1)
                    }
                    Text(option.isCustom && isSelected ? "输入你的专属领地名称" : option.subtitle)
                        .font(.system(size: CTP.pt(13, scale: s), weight: .medium))
                        .foregroundStyle(CTP.cardSubtitleInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.88)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                ZStack {
                    Circle()
                        .fill(CTP.chevronFill)
                        .frame(width: CTP.pt(CTP.chevronSize, scale: s), height: CTP.pt(CTP.chevronSize, scale: s))
                    Image(systemName: "chevron.right")
                        .font(.system(size: CTP.pt(12, scale: s), weight: .bold))
                        .foregroundStyle(CTP.chevronInk)
                }
            }
            .padding(.leading, CTP.pt(4, scale: s))
            .padding(.trailing, CTP.pt(12, scale: s))
            .padding(.vertical, CTP.pt(6, scale: s))
            .frame(maxWidth: .infinity)
            .frame(height: CTP.pt(CTP.cardHeight, scale: s))
            .background(
                RoundedRectangle(cornerRadius: CTP.pt(CTP.cardRadius, scale: s), style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [option.gradientTop, option.gradientBottom],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: .black.opacity(isSelected ? 0.10 : 0.06), radius: CTP.pt(8, scale: s), y: CTP.pt(3, scale: s))
            )
            .overlay(
                RoundedRectangle(cornerRadius: CTP.pt(CTP.cardRadius, scale: s), style: .continuous)
                    .stroke(isSelected ? CTP.selectStroke : Color.clear, lineWidth: CTP.pt(2.5, scale: s))
            )
        }
        .buttonStyle(CTPPressStyle())
    }

    private func islandArt(_ asset: String, scale s: CGFloat) -> some View {
        Group {
            if UIImage(named: asset) != nil {
                Image(asset)
                    .renderingMode(.original)
                    .interpolation(.high)
                    .resizable()
                    .scaledToFit()
            } else {
                Color.clear
            }
        }
        .frame(width: CTP.pt(CTP.islandW, scale: s), height: CTP.pt(CTP.cardHeight - 12, scale: s))
    }

    // MARK: Bottom

    private func bottomChrome(scale s: CGFloat, bottomInset: CGFloat) -> some View {
        VStack(spacing: CTP.pt(10, scale: s)) {
            if selectedOption?.isCustom == true {
                HStack(spacing: CTP.pt(10, scale: s)) {
                    Image(systemName: "pencil.line")
                        .font(.system(size: CTP.pt(16, scale: s), weight: .semibold))
                        .foregroundStyle(Color(red: 0.96, green: 0.62, blue: 0.18))
                    TextField("输入领地名称", text: $customTerritoryName)
                        .font(.system(size: CTP.pt(16, scale: s), weight: .semibold))
                        .foregroundStyle(CTP.cardTitleInk)
                        .focused($isCustomNameFocused)
                        .submitLabel(.done)
                        .onSubmit {
                            guard canConfirm, let selected = selectedOption else { return }
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.9)
                            let name = customTerritoryName.trimmingCharacters(in: .whitespacesAndNewlines)
                            onConfirm(selected, name)
                        }
                }
                .padding(.horizontal, CTP.pt(16, scale: s))
                .padding(.vertical, CTP.pt(12, scale: s))
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: CTP.pt(14, scale: s), style: .continuous)
                        .fill(Color(red: 1.0, green: 0.99, blue: 0.95))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: CTP.pt(14, scale: s), style: .continuous)
                        .stroke(Color(red: 0.96, green: 0.62, blue: 0.18).opacity(0.35), lineWidth: CTP.pt(1.5, scale: s))
                )
            }

            HStack(spacing: CTP.pt(8, scale: s)) {
                Image(systemName: "location.north.circle.fill")
                    .font(.system(size: CTP.pt(16, scale: s), weight: .semibold))
                    .foregroundStyle(Color(red: 0.45, green: 0.58, blue: 0.72))
                Text("没有标准答案，选择最想聚焦的方向就好 🌴")
                    .font(.system(size: CTP.pt(12, scale: s), weight: .semibold))
                    .foregroundStyle(CTP.footerInk)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
            }
            .padding(.horizontal, CTP.pt(16, scale: s))
            .padding(.vertical, CTP.pt(10, scale: s))
            .frame(maxWidth: .infinity)
            .background(
                Capsule(style: .continuous)
                    .fill(CTP.footerFill)
            )

            Button {
                guard let selected = selectedOption, canConfirm else { return }
                UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.9)
                if selected.isCustom {
                    let name = customTerritoryName.trimmingCharacters(in: .whitespacesAndNewlines)
                    onConfirm(selected, name)
                } else {
                    onConfirm(selected, nil)
                }
            } label: {
                Text("开始规划")
                    .font(.system(size: CTP.pt(17, scale: s), weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: CTP.pt(CTP.createBtnHeight, scale: s))
                    .background(
                        RoundedRectangle(cornerRadius: CTP.pt(16, scale: s), style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: !canConfirm
                                        ? [CTP.primaryBtnDisabled, CTP.primaryBtnDisabled]
                                        : [
                                            Color(red: 0.30, green: 0.57, blue: 0.97),
                                            CTP.primaryBtn
                                        ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    )
                    .shadow(
                        color: !canConfirm ? .clear : CTP.primaryBtn.opacity(0.28),
                        radius: CTP.pt(8, scale: s),
                        y: CTP.pt(4, scale: s)
                    )
            }
            .buttonStyle(CTPPressStyle())
            .disabled(!canConfirm)
        }
        .padding(.horizontal, CTP.pt(CTP.hPad, scale: s))
        .padding(.top, CTP.pt(4, scale: s))
        .padding(.bottom, max(bottomInset, CTP.pt(10, scale: s)) + CTP.pt(8, scale: s))
        .background(CTP.sheetFill)
    }
}

#if DEBUG
#Preview("选择你的领地") {
    ChooseTerritoryPage(
        onConfirm: { _, _ in },
        onClose: {}
    )
}
#endif
