//
//  CharacterInfoModalReplica.swift
//  mylifeos
//

import SwiftUI
import UIKit

struct CharacterInfoModalReplica: View {
    static let referenceSize = CGSize(width: 1166, height: 1349)

    private enum ModalTab {
        case character
        case performance
        case adventure
        case tower

        var accessibilityIdentifier: String {
            switch self {
            case .character: "action.characterInfoModal.characterTab"
            case .performance: "action.characterInfoModal.performanceTab"
            case .adventure: "action.characterInfoModal.adventureTab"
            case .tower: "action.characterInfoModal.towerTab"
            }
        }

        var title: String {
            switch self {
            case .character: "角色信息"
            case .performance: "战绩"
            case .adventure: "冒险"
            case .tower: "无尽之塔"
            }
        }
    }

    let model: ActionExpeditionHomeReplica.Model
    let performanceModel: PerformanceRecordDisplayModel
    let onClose: () -> Void

    @State private var selectedTab: ModalTab = .character
    @State private var isAppearancePresented = false
    @State private var savedAppearance = CharacterAppearanceSelectionStore.selectedSelection()

    private let ink = Color(red: 0.19, green: 0.14, blue: 0.10)
    private let mutedInk = Color(red: 0.45, green: 0.39, blue: 0.31)
    private let parchment = Color(red: 0.95, green: 0.89, blue: 0.81)
    private let cardFill = Color(red: 0.98, green: 0.93, blue: 0.87)
    private let blue = Color(red: 0.04, green: 0.27, blue: 0.51)

    private var xpProgress: CGFloat {
        CGFloat(min(1, max(0, Double(max(0, model.xpCurrent)) / Double(max(1, model.xpRequired)))))
    }

    private var rankProgress: CGFloat {
        CGFloat(min(1, max(0, model.rankProgress)))
    }

    private var goalProgress: CGFloat {
        CGFloat(min(1, max(0, Double(model.mainGoalProgressPercent) / 100)))
    }

    private var rankTitle: String {
        rankDisplay(forRankIndex: model.rankIndex).title
    }

    var body: some View {
        characterPage
    }

    private var characterPage: some View {
        GeometryReader { proxy in
            let companionScale = max(proxy.size.width / 473, 0.82)
            let availableWidth = max(1, min(proxy.size.width - 34 * companionScale, 404 * companionScale))
            let availableHeight = max(1, proxy.size.height - 24)
            let baseScale = min(
                availableWidth / Self.referenceSize.width,
                availableHeight / Self.referenceSize.height
            )
            let requestedScale = baseScale * 1.10
            let widthLimitedScale = max(1, proxy.size.width - 12) / Self.referenceSize.width
            let heightLimitedScale = max(1, proxy.size.height - 16) / (Self.referenceSize.height * 1.12)
            let scale = min(requestedScale, min(widthLimitedScale, heightLimitedScale))
            let verticalScale = scale * 1.12

            ZStack {
                Color.black.opacity(0.62)
                    .contentShape(Rectangle())

                selectedCanvas
                    .frame(width: Self.referenceSize.width, height: Self.referenceSize.height)
                    .scaleEffect(x: scale, y: verticalScale, anchor: .center)
                    .frame(
                        width: Self.referenceSize.width * scale,
                        height: Self.referenceSize.height * verticalScale
                    )
                    .shadow(color: .black.opacity(0.48), radius: 24, y: 14)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .ignoresSafeArea()
        .accessibilityElement(children: .contain)
        .accessibilityLabel(selectedTab.title)
        .accessibilityIdentifier("action.characterInfoModal")
    }

    private var selectedCanvas: some View {
        ZStack(alignment: .topLeading) {
            if isAppearancePresented {
                CharacterAppearanceModalReplica(
                    initialSelection: savedAppearance,
                    onClose: onClose,
                    onSave: { selection in
                        guard CharacterAppearanceSelectionStore.save(selection) else { return }
                        savedAppearance = selection
                        isAppearancePresented = false
                    }
                )
            } else {
                switch selectedTab {
                case .character:
                    canvas
                case .performance:
                    PerformanceRecordModalReplica(model: performanceModel, onClose: onClose)
                case .adventure:
                    AdventureModalReplica(model: model, onClose: onClose, onContinue: onClose)
                case .tower:
                    CharacterFeaturePlaceholderModalReplica(title: "无尽之塔", onClose: onClose)
                }
            }

            bottomNavigation
        }
        .frame(width: Self.referenceSize.width, height: Self.referenceSize.height, alignment: .topLeading)
    }

    private var canvas: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(parchment)
                .overlay(
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .stroke(Color(red: 0.49, green: 0.42, blue: 0.33), lineWidth: 4)
                )
                .frame(width: 1142, height: 1326)
                .position(x: 583, y: 674)

            leftIdentityPanel
            rightInformationPanel
            titleBar
        }
        .frame(width: Self.referenceSize.width, height: Self.referenceSize.height)
        .clipped()
    }

    private var titleBar: some View {
        ZStack {
            UnevenRoundedRectangle(
                topLeadingRadius: 26,
                bottomLeadingRadius: 0,
                bottomTrailingRadius: 0,
                topTrailingRadius: 26,
                style: .continuous
            )
            .fill(
                LinearGradient(
                    colors: [Color(red: 0.04, green: 0.32, blue: 0.58), blue],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .overlay(alignment: .top) {
                Rectangle().fill(Color.white.opacity(0.18)).frame(height: 3)
            }

            Text("角色信息")
                .font(.system(size: 48, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.28), radius: 2, y: 2)

            Button(action: onClose) {
                ZStack {
                    CharacterCloseBadgeShape()
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.94, green: 0.20, blue: 0.15), Color(red: 0.64, green: 0.04, blue: 0.04)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay(CharacterCloseBadgeShape().stroke(Color(red: 0.39, green: 0.04, blue: 0.03), lineWidth: 5))
                        .shadow(color: .black.opacity(0.38), radius: 5, y: 5)

                    Image(systemName: "xmark")
                        .font(.system(size: 50, weight: .black))
                        .foregroundStyle(.white)
                }
                .frame(width: 94, height: 102)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("关闭角色信息")
            .accessibilityIdentifier("action.characterInfoModal.close")
            .position(x: 1098, y: 47)
        }
        .frame(width: 1142, height: 96)
        .position(x: 583, y: 54)
    }

    private var leftIdentityPanel: some View {
        ZStack {
            Image("67c16")
                .resizable()
                .interpolation(.high)
                .scaledToFill()
                .frame(width: 587, height: 892)
                .clipped()
                .position(x: 307, y: 446)

            LinearGradient(
                colors: [Color.clear, parchment.opacity(0.16), parchment],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(width: 587, height: 260)
            .position(x: 307, y: 806)

            CharacterAppearancePreview(selection: savedAppearance)
                .scaleEffect(x: 0.88, y: 0.88, anchor: .bottom)
                .frame(width: 468, height: 648)
                .shadow(color: .black.opacity(0.28), radius: 10, y: 8)
                .position(x: 262, y: 400)

            Button {
                isAppearancePresented = true
            } label: {
                Label("更换形象", systemImage: "person.crop.circle.fill")
                    .font(.system(size: 34, weight: .black))
                    .foregroundStyle(Color(red: 0.35, green: 0.24, blue: 0.13))
                    .padding(.horizontal, 22)
                    .frame(height: 54)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color(red: 0.92, green: 0.74, blue: 0.52))
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.55), lineWidth: 2))
                    )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("action.characterInfoModal.changeAppearance")
            .position(x: 113, y: 805)

            leftProgressPanel
        }
        .frame(width: 600, height: 1122, alignment: .topLeading)
        .position(x: 307, y: 661)
        .clipped()
    }

    private var leftProgressPanel: some View {
        ZStack {
            leftProgressHeading("等级")
                .position(x: 100, y: 36)

            HStack(spacing: 10) {
                Image(systemName: "laurel.leading")
                Text("梦想建造者")
                    .font(.system(size: 35, weight: .black))
                Image(systemName: "laurel.trailing")
            }
            .foregroundStyle(Color(red: 0.83, green: 0.55, blue: 0.05))
            .frame(width: 340, height: 50)
            .background(Capsule().fill(Color.white.opacity(0.24)))
            .position(x: 282, y: 36)

            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center, spacing: 10) {
                    ZStack {
                        asset("0a5a", width: 120, height: 120)
                        Text("Lv.\(max(1, model.level))")
                            .font(.system(size: 32, weight: .black))
                            .foregroundStyle(.white)
                            .shadow(color: .black.opacity(0.52), radius: 2, y: 2)
                    }
                    .frame(width: 126, height: 126)

                    VStack(alignment: .leading, spacing: 6) {
                        CharacterProgressBar(
                            progress: xpProgress,
                            colors: [Color(red: 1.0, green: 0.70, blue: 0.04), Color(red: 0.94, green: 0.44, blue: 0.01)],
                            width: 260,
                            height: 34
                        )
                        .overlay {
                            Text("\(max(0, model.xpCurrent)) / \(max(1, model.xpRequired))")
                                .font(.system(size: 32, weight: .black))
                                .foregroundStyle(.white)
                                .shadow(color: .black.opacity(0.55), radius: 1)
                        }

                        Text("距离下一级还差 \(max(0, model.xpRequired - model.xpCurrent)) 成长值")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundStyle(mutedInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                            .frame(width: 270, alignment: .leading)
                    }
                }
            }
            .position(x: 235, y: 136)

            leftProgressHeading("段位")
                .position(x: 510, y: 36)

            VStack(spacing: 6) {
                asset(rankBadgeAsset(forRankIndex: model.rankIndex), width: 122, height: 122)
                Text(rankTitle)
                    .font(.system(size: 31, weight: .black))
                    .foregroundStyle(ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
            }
            .frame(width: 142, height: 166)
            .position(x: 510, y: 145)
        }
        .frame(width: 585, height: 238)
        .position(x: 307, y: 1020)
    }

    private func leftProgressHeading(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 29, weight: .black))
            .foregroundStyle(mutedInk)
            .frame(width: 96, height: 50)
    }

    private var rightInformationPanel: some View {
        ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(Color(red: 0.94, green: 0.87, blue: 0.78))
                .frame(width: 548, height: 1124)
                .position(x: 882, y: 660)

            sectionHeader("称号", trailing: "详情 ›", y: 135)
            titleCard.position(x: 877, y: 258)

            sectionHeader("核心能力", y: 420)
            abilityCard.position(x: 877, y: 570)

            sectionHeader("成长印记", y: 760)
            growthCard.position(x: 877, y: 870)

            sectionHeader("当前冒险", trailing: "进入冒险 ›", y: 1015)
            adventureCard.position(x: 877, y: 1125)
        }
        .frame(width: Self.referenceSize.width, height: Self.referenceSize.height, alignment: .topLeading)
    }

    private func sectionHeader(_ title: String, trailing: String? = nil, y: CGFloat) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "sparkle")
                .font(.system(size: 32, weight: .black))
                .foregroundStyle(Color(red: 0.52, green: 0.34, blue: 0.14))
            Text(title)
                .font(.system(size: 35, weight: .black))
                .foregroundStyle(ink)
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(.system(size: 26, weight: .black))
                    .foregroundStyle(mutedInk)
            }
        }
        .frame(width: 500, height: 36)
        .position(x: 877, y: y)
    }

    private var titleCard: some View {
        HStack(spacing: 14) {
            asset("f8d", width: 132, height: 132)
            VStack(alignment: .leading, spacing: 8) {
                Text("梦想建造者")
                    .font(.system(size: 38, weight: .black))
                    .foregroundStyle(Color(red: 0.01, green: 0.29, blue: 0.50))
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                Text("点亮创造力，建造属于\n自己的世界。")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(ink)
                    .lineSpacing(5)
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)
                HStack(spacing: 12) {
                    ForEach(0..<5, id: \.self) { index in
                        Image(systemName: index < min(5, max(1, model.level)) ? "star.fill" : "star.fill")
                            .font(.system(size: 31, weight: .bold))
                            .foregroundStyle(index < min(5, max(1, model.level)) ? Color(red: 1, green: 0.65, blue: 0.04) : Color(red: 0.68, green: 0.64, blue: 0.58))
                    }
                }
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 32, weight: .black))
                .foregroundStyle(Color(red: 0.66, green: 0.57, blue: 0.46))
        }
        .padding(.horizontal, 16)
        .frame(width: 510, height: 204)
        .background(cardBackground(cornerRadius: 18))
    }

    private var abilityCard: some View {
        VStack(spacing: 10) {
            abilityRow(
                assetName: "1cb",
                title: "认知",
                level: max(1, model.level),
                progress: xpProgress,
                colors: [Color(red: 0.65, green: 0.19, blue: 0.82), Color(red: 0.45, green: 0.08, blue: 0.68)]
            )
            abilityRow(
                assetName: "09d7",
                title: "行动",
                level: max(1, model.rankIndex + 1),
                progress: rankProgress,
                colors: [Color(red: 1.0, green: 0.60, blue: 0.02), Color(red: 0.94, green: 0.39, blue: 0.00)]
            )
            abilityRow(
                assetName: "e9e9",
                title: "创造",
                level: max(1, model.milestoneCount + 1),
                progress: goalProgress,
                colors: [Color(red: 0.27, green: 0.66, blue: 0.17), Color(red: 0.11, green: 0.50, blue: 0.08)]
            )
        }
        .padding(.horizontal, 30)
        .frame(width: 510, height: 258)
        .background(cardBackground(cornerRadius: 18))
    }

    private func abilityRow(
        assetName: String,
        title: String,
        level: Int,
        progress: CGFloat,
        colors: [Color]
    ) -> some View {
        HStack(spacing: 18) {
            asset(assetName, width: 82, height: 82)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(title)
                        .font(.system(size: 31, weight: .black))
                    Text("Lv.\(level)")
                        .font(.system(size: 28, weight: .black))
                }
                .foregroundStyle(ink)
                CharacterProgressBar(progress: progress, colors: colors, width: 282, height: 20)
            }
        }
        .frame(height: 76)
    }

    private var growthCard: some View {
        HStack(spacing: 0) {
            growthStamp(assetName: "fc40", title: "累计 \(max(0, model.accumulatedActiveDays)) 天")
            Divider().frame(height: 130).opacity(0.35)
            growthStamp(assetName: "0a5b", title: "专注 \(max(0, model.totalRounds)) 局")
            Divider().frame(height: 130).opacity(0.35)
            growthStamp(assetName: "2e6f", title: model.hasCompletedAction ? "首次通关" : "等待通关")
        }
        .frame(width: 510, height: 180)
        .background(cardBackground(cornerRadius: 18))
    }

    private func growthStamp(assetName: String, title: String) -> some View {
        VStack(spacing: 8) {
            asset(assetName, width: 110, height: 110)
            Text(title)
                .font(.system(size: 27, weight: .black))
                .foregroundStyle(ink)
                .lineLimit(1)
                .minimumScaleFactor(0.68)
        }
        .frame(maxWidth: .infinity)
    }

    private var adventureCard: some View {
        HStack(spacing: 20) {
            Image("7c97")
                .resizable()
                .interpolation(.high)
                .scaledToFill()
                .frame(width: 205, height: 142)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            VStack(alignment: .leading, spacing: 7) {
                Text(model.mainGoalTitle)
                    .font(.system(size: 31, weight: .black))
                    .foregroundStyle(ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.72)
                Text(model.mainGoalDeadline)
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(mutedInk)
                    .lineLimit(2)
                Text("进度：\(min(100, max(0, model.mainGoalProgressPercent)))%")
                    .font(.system(size: 26, weight: .black))
                    .foregroundStyle(ink)
                CharacterProgressBar(
                    progress: goalProgress,
                    colors: [Color(red: 1.0, green: 0.63, blue: 0.05), Color(red: 0.96, green: 0.43, blue: 0.01)],
                    width: 235,
                    height: 20
                )
            }
        }
        .padding(.horizontal, 20)
        .frame(width: 510, height: 178)
        .background(cardBackground(cornerRadius: 18))
    }

    private var bottomNavigation: some View {
        HStack(spacing: 0) {
            modalTabButton(.character, assetName: "1cfe1", title: "角色", imageSize: CGSize(width: 84, height: 84))
            modalTabButton(.performance, assetName: "9f9a6", title: "战绩", imageSize: CGSize(width: 86, height: 88))
            modalTabButton(.adventure, assetName: "f0f2", title: "冒险", imageSize: CGSize(width: 92, height: 88))
            modalTabButton(.tower, assetName: "ec76", title: "无尽之塔", imageSize: CGSize(width: 72, height: 90))
        }
        .frame(width: 1142, height: 108)
        .background(Color(red: 0.93, green: 0.87, blue: 0.79))
        .clipShape(
            UnevenRoundedRectangle(
                topLeadingRadius: 0,
                bottomLeadingRadius: 26,
                bottomTrailingRadius: 26,
                topTrailingRadius: 0,
                style: .continuous
            )
        )
        .overlay(alignment: .top) { Rectangle().fill(Color.white.opacity(0.72)).frame(height: 3) }
        .position(x: 583, y: 1288)
    }

    private func modalTabButton(
        _ tab: ModalTab,
        assetName: String,
        title: String,
        imageSize: CGSize
    ) -> some View {
        Button {
            isAppearancePresented = false
            selectedTab = tab
        } label: {
            bottomTab(
                assetName: assetName,
                title: title,
                selected: selectedTab == tab,
                imageSize: imageSize
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("打开\(title)")
        .accessibilityIdentifier(tab.accessibilityIdentifier)
    }

    private func bottomTab(assetName: String, title: String, selected: Bool, imageSize: CGSize) -> some View {
        HStack(spacing: 10) {
            asset(assetName, width: imageSize.width, height: imageSize.height)
            Text(title)
                .font(.system(size: title.count > 3 ? 34 : 38, weight: .black))
                .foregroundStyle(selected ? .white : ink)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: selected ? 22 : 0, style: .continuous)
                .fill(selected ? Color(red: 0.03, green: 0.37, blue: 0.65) : Color.clear)
                .padding(selected ? 2 : 0)
        )
        .overlay(alignment: .leading) {
            if !selected {
                Rectangle().fill(Color.white.opacity(0.48)).frame(width: 2, height: 82)
            }
        }
    }

    private func cardBackground(cornerRadius: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(cardFill)
            .overlay(RoundedRectangle(cornerRadius: cornerRadius).stroke(Color.white.opacity(0.55), lineWidth: 2))
            .shadow(color: Color(red: 0.42, green: 0.30, blue: 0.18).opacity(0.10), radius: 4, y: 3)
    }

    @ViewBuilder
    private func asset(_ name: String, width: CGFloat, height: CGFloat) -> some View {
        if UIImage(named: name) != nil {
            Image(name)
                .renderingMode(.original)
                .resizable()
                .interpolation(.high)
                .antialiased(true)
                .scaledToFit()
                .frame(width: width, height: height)
        } else {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.white.opacity(0.10))
                .frame(width: width, height: height)
        }
    }
}

private struct CharacterProgressBar: View {
    let progress: CGFloat
    let colors: [Color]
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        ZStack(alignment: .leading) {
            Capsule().fill(Color(red: 0.65, green: 0.59, blue: 0.52).opacity(0.55))
            Capsule()
                .fill(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing))
                .frame(width: max(height, width * min(1, max(0, progress))))
        }
        .frame(width: width, height: height)
        .clipShape(Capsule())
    }
}

private struct CharacterCloseBadgeShape: Shape {
    func path(in rect: CGRect) -> Path {
        let points = [
            CGPoint(x: 0.50, y: 0.00), CGPoint(x: 0.91, y: 0.22),
            CGPoint(x: 1.00, y: 0.66), CGPoint(x: 0.71, y: 0.96),
            CGPoint(x: 0.50, y: 1.00), CGPoint(x: 0.13, y: 0.76),
            CGPoint(x: 0.00, y: 0.58), CGPoint(x: 0.02, y: 0.25),
        ]
        var path = Path()
        path.move(to: CGPoint(x: points[0].x * rect.width, y: points[0].y * rect.height))
        for point in points.dropFirst() {
            path.addLine(to: CGPoint(x: point.x * rect.width, y: point.y * rect.height))
        }
        path.closeSubpath()
        return path
    }
}
