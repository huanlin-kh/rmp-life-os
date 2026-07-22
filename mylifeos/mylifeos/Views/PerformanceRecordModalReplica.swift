import SwiftUI

struct PerformanceRecordModalReplica: View {
    typealias Model = PerformanceRecordDisplayModel

    static let referenceSize = CGSize(width: 1166, height: 1349)

    let model: Model
    let onClose: () -> Void
    let onSelectCharacter: () -> Void

    private let ink = Color(red: 0.20, green: 0.14, blue: 0.09)
    private let mutedInk = Color(red: 0.45, green: 0.38, blue: 0.29)
    private let parchment = Color(red: 0.97, green: 0.91, blue: 0.83)
    private let panelFill = Color(red: 0.99, green: 0.95, blue: 0.89)
    private let blue = Color(red: 0.03, green: 0.29, blue: 0.54)

    private var xpProgress: CGFloat {
        CGFloat(min(1, max(0, Double(model.xpCurrent) / Double(model.xpRequired))))
    }

    private var rankTitle: String {
        rankDisplay(forRankIndex: model.rankIndex).title
    }

    var body: some View {
        GeometryReader { proxy in
            let companionScale = max(proxy.size.width / 473, 0.82)
            let availableWidth = max(1, min(proxy.size.width - 34 * companionScale, 404 * companionScale))
            let availableHeight = max(1, proxy.size.height - 24)
            let scale = min(
                availableWidth / Self.referenceSize.width,
                availableHeight / Self.referenceSize.height
            )

            ZStack {
                Color.black.opacity(0.62)
                    .contentShape(Rectangle())

                canvas
                    .frame(width: Self.referenceSize.width, height: Self.referenceSize.height)
                    .scaleEffect(scale, anchor: .center)
                    .frame(
                        width: Self.referenceSize.width * scale,
                        height: Self.referenceSize.height * scale
                    )
                    .shadow(color: .black.opacity(0.48), radius: 24, y: 14)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .ignoresSafeArea()
        .accessibilityElement(children: .contain)
        .accessibilityLabel("战绩")
        .accessibilityIdentifier("action.performanceRecordModal")
    }

    private var canvas: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(parchment)
                .overlay(
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .stroke(Color(red: 0.49, green: 0.41, blue: 0.31), lineWidth: 4)
                )
                .frame(width: 1142, height: 1326)
                .position(x: 583, y: 674)

            leftIdentityPanel
            rightRecordPanel
            bottomNavigation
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
                    colors: [Color(red: 0.04, green: 0.34, blue: 0.61), blue],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .overlay(alignment: .top) {
                Rectangle().fill(Color.white.opacity(0.20)).frame(height: 3)
            }

            Text("战绩")
                .font(.system(size: 50, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.30), radius: 2, y: 2)

            Button(action: onClose) {
                ZStack {
                    PerformanceCloseBadgeShape()
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.96, green: 0.22, blue: 0.16), Color(red: 0.65, green: 0.04, blue: 0.03)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay(
                            PerformanceCloseBadgeShape()
                                .stroke(Color(red: 0.39, green: 0.04, blue: 0.03), lineWidth: 5)
                        )
                        .shadow(color: .black.opacity(0.38), radius: 5, y: 5)

                    Image(systemName: "xmark")
                        .font(.system(size: 50, weight: .black))
                        .foregroundStyle(.white)
                }
                .frame(width: 94, height: 102)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("关闭战绩")
            .accessibilityIdentifier("action.performanceRecordModal.close")
            .position(x: 1098, y: 47)
        }
        .frame(width: 1142, height: 96)
        .position(x: 583, y: 54)
    }

    private var leftIdentityPanel: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.83, green: 0.94, blue: 1.00),
                    Color(red: 0.97, green: 0.91, blue: 0.81),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(width: 418, height: 1110)
            .overlay(alignment: .trailing) {
                Rectangle().fill(Color(red: 0.67, green: 0.56, blue: 0.43).opacity(0.28)).frame(width: 2)
            }

            Circle()
                .fill(Color(red: 0.31, green: 0.75, blue: 0.93))
                .overlay(Circle().stroke(Color.white.opacity(0.85), lineWidth: 10))
                .frame(width: 300, height: 300)
                .shadow(color: .black.opacity(0.18), radius: 8, y: 5)
                .position(x: 209, y: 225)

            asset(model.characterAssetName, width: 330, height: 390)
                .position(x: 209, y: 240)
                .clipShape(Circle())

            Text(model.greetingName.isEmpty ? "远征者" : model.greetingName)
                .font(.system(size: 42, weight: .black, design: .rounded))
                .foregroundStyle(ink)
                .lineLimit(1)
                .minimumScaleFactor(0.62)
                .frame(width: 360)
                .padding(.vertical, 18)
                .background(
                    Capsule()
                        .fill(Color(red: 1.00, green: 0.88, blue: 0.64))
                        .overlay(Capsule().stroke(Color(red: 0.63, green: 0.42, blue: 0.19), lineWidth: 3))
                )
                .position(x: 209, y: 420)

            levelPanel.position(x: 209, y: 560)
            rankPanel.position(x: 209, y: 770)
            trophyPanel.position(x: 209, y: 1003)
        }
        .frame(width: 418, height: 1110)
        .position(x: 221, y: 660)
    }

    private var levelPanel: some View {
        VStack(spacing: 10) {
            Text("Lv.\(model.level)")
                .font(.system(size: 37, weight: .black))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.42), radius: 2, y: 2)
                .frame(width: 112, height: 82)
                .background(
                    shieldGradient
                        .clipShape(PerformanceShieldShape())
                        .overlay(PerformanceShieldShape().stroke(Color(red: 0.88, green: 0.57, blue: 0.08), lineWidth: 7))
                )

            PerformanceProgressBar(
                progress: xpProgress,
                colors: [Color(red: 1.0, green: 0.72, blue: 0.05), Color(red: 0.95, green: 0.44, blue: 0.01)],
                width: 320,
                height: 33
            )
            .overlay {
                Text("\(model.xpCurrent) / \(model.xpRequired)")
                    .font(.system(size: 25, weight: .black))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.55), radius: 1)
            }

            Text("距离下一级还差 \(max(0, model.xpRequired - model.xpCurrent)) 成长值")
                .font(.system(size: 23, weight: .bold))
                .foregroundStyle(mutedInk)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .frame(width: 370, height: 180)
    }

    private var shieldGradient: some View {
        LinearGradient(
            colors: [Color(red: 0.05, green: 0.48, blue: 0.75), Color(red: 0.02, green: 0.21, blue: 0.43)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var rankPanel: some View {
        VStack(spacing: 5) {
            asset(rankBadgeAsset(forRankIndex: model.rankIndex), width: 166, height: 166)
            Text(rankTitle)
                .font(.system(size: 35, weight: .black))
                .foregroundStyle(ink)
                .lineLimit(1)
                .minimumScaleFactor(0.64)
                .frame(width: 270)
        }
        .frame(width: 340, height: 220)
    }

    private var trophyPanel: some View {
        HStack(spacing: 20) {
            asset("2407", width: 116, height: 100)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(model.trophyCount)")
                    .font(.system(size: 63, weight: .black, design: .rounded))
                    .foregroundStyle(ink)
                Text("总奖杯数")
                    .font(.system(size: 29, weight: .bold))
                    .foregroundStyle(mutedInk)
            }
        }
        .frame(width: 352, height: 144)
        .background(cardBackground(cornerRadius: 18))
    }

    private var rightRecordPanel: some View {
        ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(Color(red: 0.96, green: 0.90, blue: 0.82))
                .frame(width: 724, height: 1110)
                .position(x: 780, y: 660)

            sectionHeader("战绩总览", y: 130)
            summaryCard.position(x: 780, y: 265)

            sectionHeader("契约局挑战", y: 405)
            recentChallenges.position(x: 780, y: 625)

            sectionHeader("战绩徽章", y: 850)
            medalCard.position(x: 780, y: 1008)
        }
        .frame(width: Self.referenceSize.width, height: Self.referenceSize.height, alignment: .topLeading)
    }

    private func sectionHeader(_ title: String, y: CGFloat) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "sparkle")
                .font(.system(size: 30, weight: .black))
                .foregroundStyle(Color(red: 0.53, green: 0.35, blue: 0.14))
            Text(title)
                .font(.system(size: 34, weight: .black))
                .foregroundStyle(ink)
            Spacer()
        }
        .frame(width: 660, height: 40)
        .position(x: 780, y: y)
    }

    private var summaryCard: some View {
        HStack(spacing: 0) {
            summaryItem(assetName: "6393", title: "胜率", value: model.winRateLabel, valueColor: Color(red: 0.20, green: 0.49, blue: 0.14))
            summaryDivider
            summaryItem(assetName: "c99", title: "对局", value: "\(model.totalMatches)", valueColor: Color(red: 0.05, green: 0.34, blue: 0.61))
            summaryDivider
            summaryItem(assetName: "44ea", title: "连胜", value: "\(model.currentWinStreak)", valueColor: Color(red: 0.89, green: 0.37, blue: 0.00))
            summaryDivider
            summaryItem(assetName: rankBadgeAsset(forRankIndex: model.rankIndex), title: "当前段位", value: rankTitle, valueColor: ink)
        }
        .frame(width: 670, height: 225)
        .background(cardBackground(cornerRadius: 18))
    }

    private var summaryDivider: some View {
        Rectangle()
            .fill(Color(red: 0.73, green: 0.65, blue: 0.54).opacity(0.42))
            .frame(width: 2, height: 190)
    }

    private func summaryItem(assetName: String, title: String, value: String, valueColor: Color) -> some View {
        VStack(spacing: 6) {
            asset(assetName, width: 94, height: 84)
            Text(title)
                .font(.system(size: 25, weight: .bold))
                .foregroundStyle(mutedInk)
            Text(value)
                .font(.system(size: 33, weight: .black))
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
                .frame(width: 150)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private var recentChallenges: some View {
        if model.recentRounds.isEmpty {
            VStack(spacing: 16) {
                Image(systemName: "flag.checkered")
                    .font(.system(size: 58, weight: .bold))
                    .foregroundStyle(Color(red: 0.68, green: 0.58, blue: 0.44))
                Text("暂无战绩")
                    .font(.system(size: 38, weight: .black))
                    .foregroundStyle(ink)
                Text("完成一次专注后，这里会记录你的真实战绩")
                    .font(.system(size: 25, weight: .bold))
                    .foregroundStyle(mutedInk)
            }
            .frame(width: 670, height: 360)
            .background(cardBackground(cornerRadius: 18))
        } else {
            VStack(spacing: 10) {
                ForEach(model.recentRounds) { round in
                    challengeRow(round)
                }
            }
            .frame(width: 670, height: 380, alignment: .top)
        }
    }

    private func challengeRow(_ round: FocusRoundHistoryItem) -> some View {
        let status = challengeStatus(round)
        return HStack(spacing: 14) {
            Text(status.label)
                .font(.system(size: 25, weight: .black))
                .foregroundStyle(.white)
                .frame(width: 92, height: 46)
                .background(Capsule().fill(status.color))

            VStack(alignment: .leading, spacing: 5) {
                Text("\(round.isAbyssContract ? "契约局" : "专注局") · \(round.taskTitle)")
                    .font(.system(size: 27, weight: .black))
                    .foregroundStyle(ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.64)
                Text("\(round.dateLabel) · \(max(0, round.plannedMinutes)) 分钟")
                    .font(.system(size: 21, weight: .bold))
                    .foregroundStyle(mutedInk)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Capsule()
                .fill(status.color.opacity(0.22))
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(status.color)
                        .frame(width: round.settled ? 112 : 58)
                }
                .frame(width: 112, height: 17)

            asset("c99", width: 54, height: 54)
        }
        .padding(.horizontal, 16)
        .frame(width: 670, height: 86)
        .background(cardBackground(cornerRadius: 16))
    }

    private func challengeStatus(_ round: FocusRoundHistoryItem) -> (label: String, color: Color) {
        guard round.settled else {
            return ("进行中", Color(red: 0.83, green: 0.55, blue: 0.05))
        }
        if round.succeeded {
            return ("成功", Color(red: 0.25, green: 0.56, blue: 0.14))
        }
        return ("失败", Color(red: 0.83, green: 0.14, blue: 0.11))
    }

    private var medalCard: some View {
        HStack(spacing: 0) {
            medal(
                assetName: "82dd",
                title: "首胜",
                subtitle: "获得 1 场胜利",
                unlocked: model.hasFirstWin
            )
            medalDivider
            medal(
                assetName: "2e25",
                title: "三连胜",
                subtitle: "连续成功 3 局",
                unlocked: model.hasThreeWinStreak
            )
            medalDivider
            medal(
                assetName: "09d2",
                title: "完美通关",
                subtitle: "成功完成契约局",
                unlocked: model.hasPerfectContractWin
            )
        }
        .frame(width: 670, height: 265)
        .background(cardBackground(cornerRadius: 18))
    }

    private var medalDivider: some View {
        Rectangle()
            .fill(Color(red: 0.73, green: 0.65, blue: 0.54).opacity(0.35))
            .frame(width: 2, height: 220)
    }

    private func medal(assetName: String, title: String, subtitle: String, unlocked: Bool) -> some View {
        VStack(spacing: 7) {
            asset(assetName, width: 148, height: 142)
                .saturation(unlocked ? 1 : 0)
                .opacity(unlocked ? 1 : 0.34)
            Text(title)
                .font(.system(size: 29, weight: .black))
                .foregroundStyle(ink.opacity(unlocked ? 1 : 0.45))
            Text(unlocked ? subtitle : "未解锁 · \(subtitle)")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(mutedInk.opacity(unlocked ? 1 : 0.56))
                .lineLimit(1)
                .minimumScaleFactor(0.66)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var bottomNavigation: some View {
        HStack(spacing: 0) {
            Button(action: onSelectCharacter) {
                bottomTab(assetName: "0579", title: "角色", selected: false, imageSize: CGSize(width: 84, height: 84))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("返回角色")
            .accessibilityIdentifier("action.performanceRecordModal.characterTab")

            bottomTab(assetName: "9f9a6", title: "战绩", selected: true, imageSize: CGSize(width: 86, height: 88))
            bottomTab(assetName: "f0f2", title: "冒险", selected: false, imageSize: CGSize(width: 92, height: 88))
            bottomTab(assetName: "ec76", title: "无尽之塔", selected: false, imageSize: CGSize(width: 72, height: 90))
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
            .fill(panelFill)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(Color(red: 0.73, green: 0.65, blue: 0.54).opacity(0.45), lineWidth: 2)
            )
            .shadow(color: Color(red: 0.42, green: 0.30, blue: 0.18).opacity(0.10), radius: 4, y: 3)
    }

    private func asset(_ name: String, width: CGFloat, height: CGFloat) -> some View {
        Image(name)
            .renderingMode(.original)
            .resizable()
            .interpolation(.high)
            .antialiased(true)
            .scaledToFit()
            .frame(width: width, height: height)
    }
}

private struct PerformanceProgressBar: View {
    let progress: CGFloat
    let colors: [Color]
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        ZStack(alignment: .leading) {
            Capsule().fill(Color(red: 0.64, green: 0.56, blue: 0.48).opacity(0.62))
            Capsule()
                .fill(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing))
                .frame(width: max(height, width * min(1, max(0, progress))))
        }
        .frame(width: width, height: height)
        .clipShape(Capsule())
    }
}

private struct PerformanceCloseBadgeShape: Shape {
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

private struct PerformanceShieldShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.18))
        path.addLine(to: CGPoint(x: rect.maxX * 0.91, y: rect.maxY * 0.70))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.09, y: rect.maxY * 0.70))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.18))
        path.closeSubpath()
        return path
    }
}
