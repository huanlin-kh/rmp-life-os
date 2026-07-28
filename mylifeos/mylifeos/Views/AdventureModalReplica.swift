import SwiftUI
import UIKit

struct AdventureModalReplica: View {
    typealias Model = ActionExpeditionHomeReplica.Model

    let model: Model
    let onClose: () -> Void
    let onContinue: () -> Void

    private let ink = Color(red: 0.19, green: 0.13, blue: 0.08)
    private let mutedInk = Color(red: 0.42, green: 0.34, blue: 0.25)
    private let parchment = Color(red: 0.96, green: 0.89, blue: 0.80)
    private let cardFill = Color(red: 0.99, green: 0.94, blue: 0.88)
    private let blue = Color(red: 0.03, green: 0.29, blue: 0.55)

    private var progressPercent: Int {
        min(100, max(0, model.mainGoalProgressPercent))
    }

    private var progress: CGFloat {
        CGFloat(progressPercent) / 100
    }

    private var goalTitle: String {
        let title = model.mainGoalTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        return title.isEmpty ? "创造 RMP Life OS" : title
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(parchment)
                .overlay(
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .stroke(Color(red: 0.48, green: 0.41, blue: 0.32), lineWidth: 4)
                )
                .frame(width: 1142, height: 1326)
                .position(x: 583, y: 674)

            mapPanel
            detailPanel
            titleBar
        }
        .frame(
            width: CharacterInfoModalReplica.referenceSize.width,
            height: CharacterInfoModalReplica.referenceSize.height,
            alignment: .topLeading
        )
        .clipped()
        .accessibilityElement(children: .contain)
        .accessibilityLabel("冒险")
        .accessibilityIdentifier("action.adventureModal")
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

            Text("冒险")
                .font(.system(size: 50, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.30), radius: 2, y: 2)

            Button(action: onClose) {
                ZStack {
                    AdventureCloseBadgeShape()
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.96, green: 0.22, blue: 0.16), Color(red: 0.65, green: 0.04, blue: 0.03)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay(AdventureCloseBadgeShape().stroke(Color(red: 0.39, green: 0.04, blue: 0.03), lineWidth: 5))
                        .shadow(color: .black.opacity(0.38), radius: 5, y: 5)

                    Image(systemName: "xmark")
                        .font(.system(size: 50, weight: .black))
                        .foregroundStyle(.white)
                }
                .frame(width: 94, height: 102)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("关闭冒险")
            .accessibilityIdentifier("action.adventureModal.close")
            .position(x: 1098, y: 47)
        }
        .frame(width: 1142, height: 96)
        .position(x: 583, y: 54)
    }

    private var mapPanel: some View {
        ZStack(alignment: .topLeading) {
            Image("ae50")
                .resizable()
                .interpolation(.high)
                .scaledToFill()
                .frame(width: 608, height: 858)
                .clipped()
                .position(x: 316, y: 429)

            mapArt("c50e", width: 116, height: 222, x: 211, y: 187)
            mapArt("e9c", width: 92, height: 91, x: 494, y: 303)
            mapArt("c2e", width: 92, height: 86, x: 141, y: 419)
            mapArt("8163", width: 105, height: 116, x: 505, y: 520)
            mapArt("900ef", width: 96, height: 58, x: 286, y: 658)
            mapArt("8820", width: 92, height: 101, x: 420, y: 747)

            mapBadge("2-4 创意工坊", color: Color(red: 0.03, green: 0.32, blue: 0.58), x: 213, y: 298)
            starRow(filled: 3).position(x: 213, y: 334)
            mapBadge("2-5 灵感之塔", color: Color(red: 0.20, green: 0.20, blue: 0.19), x: 493, y: 379)
            starRow(filled: 0).position(x: 493, y: 414)
            mapBadge("2-3 宝藏秘境", color: Color(red: 0.61, green: 0.12, blue: 0.06), x: 145, y: 482)
            starRow(filled: 3).position(x: 145, y: 518)
            mapBadge("2-2 迷雾海岸", color: Color(red: 0.20, green: 0.20, blue: 0.19), x: 288, y: 694)
            starRow(filled: 0).position(x: 288, y: 729)
            mapBadge("2-1 起航之地", color: Color(red: 0.20, green: 0.20, blue: 0.19), x: 418, y: 799)
            starRow(filled: 3).position(x: 418, y: 834)

            Label("冒险地图", systemImage: "safari.fill")
                .font(.system(size: 28, weight: .black, design: .rounded))
                .foregroundStyle(Color(red: 0.35, green: 0.25, blue: 0.16))
                .padding(.horizontal, 16)
                .frame(height: 48)
                .background(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(Color(red: 0.96, green: 0.85, blue: 0.72))
                        .overlay(RoundedRectangle(cornerRadius: 13).stroke(Color(red: 0.63, green: 0.48, blue: 0.33), lineWidth: 2))
                )
                .position(x: 112, y: 50)

            chapterProgressCard.position(x: 316, y: 966)
        }
        .frame(width: 608, height: 1138, alignment: .topLeading)
        .position(x: 316, y: 665)
        .clipped()
    }

    private var chapterProgressCard: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(red: 0.98, green: 0.84, blue: 0.67))
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color(red: 0.68, green: 0.51, blue: 0.34), lineWidth: 3))

            Text("第二章：打造作品")
                .font(.system(size: 35, weight: .black, design: .rounded))
                .foregroundStyle(ink)
                .position(x: 186, y: 45)

            Text("章节进度")
                .font(.system(size: 25, weight: .bold))
                .foregroundStyle(mutedInk)
                .position(x: 90, y: 98)

            Text("\(progressPercent)%")
                .font(.system(size: 34, weight: .black, design: .rounded))
                .foregroundStyle(Color(red: 0.78, green: 0.40, blue: 0.02))
                .position(x: 421, y: 98)

            adventureProgressBar(width: 398, height: 24)
                .position(x: 222, y: 136)

            Text("继续冒险，解锁更多精彩内容！")
                .font(.system(size: 23, weight: .bold))
                .foregroundStyle(mutedInk)
                .position(x: 206, y: 175)

            asset("8821", width: 88, height: 98)
                .position(x: 517, y: 133)
        }
        .frame(width: 570, height: 210)
    }

    private var detailPanel: some View {
        ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(Color(red: 0.96, green: 0.89, blue: 0.81))
                .frame(width: 534, height: 1138)

            sectionTitle("当前冒险", systemImage: "flag.fill", x: 31, y: 28)
            currentAdventureCard.position(x: 267, y: 183)

            sectionTitle("章节任务", systemImage: "book.closed.fill", x: 31, y: 352)
            taskCard(assetName: "216c", title: "完成第一次专注", detail: "完成一次专注局，迈出行动的第一步。", reward: 50, y: 450)
            taskCard(assetName: "e8de", title: "记录一个想法", detail: "把你的灵感记录在笔记中。", reward: 30, y: 565)
            taskCard(assetName: "216c", title: "推进一个作品", detail: "为你的作品完成一小步推进。", reward: 50, y: 680, hammer: true)
            lockedTask.position(x: 267, y: 795)

            sectionTitle("章节奖励", systemImage: "gift.fill", x: 31, y: 904)
            rewardCard.position(x: 267, y: 1001)
        }
        .frame(width: 534, height: 1138, alignment: .topLeading)
        .position(x: 887, y: 665)
    }

    private var currentAdventureCard: some View {
        ZStack(alignment: .topLeading) {
            cardBackground(cornerRadius: 18)

            Image("ae50")
                .resizable()
                .interpolation(.high)
                .scaledToFill()
                .frame(width: 214, height: 151)
                .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                .position(x: 122, y: 92)

            VStack(alignment: .leading, spacing: 8) {
                Text(goalTitle)
                    .font(.system(size: 29, weight: .black))
                    .foregroundStyle(ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.70)
                Text("第二章：打造作品")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(mutedInk)
                Text("进度   \(progressPercent)%")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(ink)
                adventureProgressBar(width: 219, height: 18)
            }
            .frame(width: 230, alignment: .leading)
            .position(x: 378, y: 92)

            Button(action: onContinue) {
                Text("继续冒险")
                    .font(.system(size: 33, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.30), radius: 1, y: 1)
                    .frame(width: 264, height: 54)
                    .background(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .fill(LinearGradient(colors: [Color(red: 1.0, green: 0.68, blue: 0.04), Color(red: 0.93, green: 0.47, blue: 0.00)], startPoint: .top, endPoint: .bottom))
                            .overlay(RoundedRectangle(cornerRadius: 13).stroke(Color(red: 0.56, green: 0.31, blue: 0.03), lineWidth: 3))
                            .shadow(color: .black.opacity(0.20), radius: 2, y: 3)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("action.adventureModal.continue")
            .position(x: 276, y: 229)
        }
        .frame(width: 500, height: 270)
    }

    private func taskCard(
        assetName: String,
        title: String,
        detail: String,
        reward: Int,
        y: CGFloat,
        hammer: Bool = false
    ) -> some View {
        ZStack(alignment: .topLeading) {
            cardBackground(cornerRadius: 15)
            if hammer {
                Image(systemName: "hammer.fill")
                    .font(.system(size: 48, weight: .black))
                    .foregroundStyle(Color(red: 0.21, green: 0.43, blue: 0.66))
                    .rotationEffect(.degrees(-38))
                    .position(x: 51, y: 52)
            } else {
                asset(assetName, width: 72, height: 72).position(x: 51, y: 52)
            }

            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 23, weight: .black)).foregroundStyle(ink)
                Text("0/1").font(.system(size: 22, weight: .bold)).foregroundStyle(ink)
                Text(detail)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(mutedInk)
                    .lineLimit(2)
                    .minimumScaleFactor(0.72)
            }
            .frame(width: 230, alignment: .leading)
            .position(x: 226, y: 55)

            VStack(spacing: 0) {
                asset("5cee", width: 48, height: 48)
                Text("x\(reward)").font(.system(size: 18, weight: .black)).foregroundStyle(ink)
            }
            .position(x: 363, y: 54)

            Button(action: {}) {
                Text("前往")
                    .font(.system(size: 24, weight: .black))
                    .foregroundStyle(.white)
                    .frame(width: 86, height: 49)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(LinearGradient(colors: [Color(red: 0.12, green: 0.48, blue: 0.76), Color(red: 0.03, green: 0.28, blue: 0.55)], startPoint: .top, endPoint: .bottom))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(red: 0.02, green: 0.20, blue: 0.42), lineWidth: 2))
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("前往\(title)")
            .position(x: 449, y: 56)
        }
        .frame(width: 500, height: 108)
        .position(x: 267, y: y)
    }

    private var lockedTask: some View {
        ZStack(alignment: .topLeading) {
            cardBackground(cornerRadius: 15)
            ZStack {
                Circle().fill(Color(red: 0.80, green: 0.74, blue: 0.66))
                Image(systemName: "lock.fill")
                    .font(.system(size: 38, weight: .black))
                    .foregroundStyle(Color(red: 0.48, green: 0.43, blue: 0.37))
            }
            .frame(width: 72, height: 72)
            .position(x: 51, y: 52)

            VStack(alignment: .leading, spacing: 6) {
                Text("完成前置任务解锁").font(.system(size: 22, weight: .black)).foregroundStyle(mutedInk)
                Text("完成以上任务解锁下一阶段。").font(.system(size: 17, weight: .bold)).foregroundStyle(mutedInk)
            }
            .position(x: 229, y: 53)

            Text("未解锁")
                .font(.system(size: 21, weight: .black))
                .foregroundStyle(.white)
                .frame(width: 86, height: 45)
                .background(RoundedRectangle(cornerRadius: 9).fill(Color(red: 0.58, green: 0.52, blue: 0.45)))
                .position(x: 449, y: 54)
        }
        .frame(width: 500, height: 108)
    }

    private var rewardCard: some View {
        HStack(spacing: 0) {
            rewardItem(assetName: "5cee", value: "x100", title: "星币")
            Divider().frame(height: 122).opacity(0.26)
            rewardItem(assetName: "8821", value: "x1", title: "宝箱")
            Divider().frame(height: 122).opacity(0.26)
            rewardItem(assetName: "aa5", value: "x1", title: "时光徽章")
        }
        .frame(width: 500, height: 176)
        .background(cardBackground(cornerRadius: 15))
    }

    private func rewardItem(assetName: String, value: String, title: String) -> some View {
        VStack(spacing: 0) {
            asset(assetName, width: 82, height: 82)
            Text(value).font(.system(size: 19, weight: .black)).foregroundStyle(ink)
            Text(title).font(.system(size: 21, weight: .black)).foregroundStyle(ink)
        }
        .frame(maxWidth: .infinity)
    }

    private func sectionTitle(_ title: String, systemImage: String, x: CGFloat, y: CGFloat) -> some View {
        Label(title, systemImage: systemImage)
            .font(.system(size: 28, weight: .black, design: .rounded))
            .foregroundStyle(ink)
            .position(x: x + 82, y: y)
    }

    private func mapBadge(_ title: String, color: Color, x: CGFloat, y: CGFloat) -> some View {
        Text(title)
            .font(.system(size: 19, weight: .black, design: .rounded))
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.65), radius: 1, y: 1)
            .padding(.horizontal, 12)
            .frame(height: 32)
            .background(
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(color)
                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.black.opacity(0.55), lineWidth: 2))
            )
            .position(x: x, y: y)
    }

    private func starRow(filled: Int) -> some View {
        HStack(spacing: 6) {
            ForEach(0..<3, id: \.self) { index in
                Image(systemName: "star.fill")
                    .font(.system(size: 22, weight: .black))
                    .foregroundStyle(index < filled ? Color(red: 1.0, green: 0.70, blue: 0.08) : Color(red: 0.42, green: 0.42, blue: 0.39))
                    .overlay(Image(systemName: "star").font(.system(size: 22, weight: .black)).foregroundStyle(Color.black.opacity(0.55)))
            }
        }
    }

    private func adventureProgressBar(width: CGFloat, height: CGFloat) -> some View {
        ZStack(alignment: .leading) {
            Capsule().fill(Color(red: 0.65, green: 0.57, blue: 0.48).opacity(0.60))
            Capsule()
                .fill(LinearGradient(colors: [Color(red: 1.0, green: 0.66, blue: 0.02), Color(red: 0.95, green: 0.45, blue: 0.00)], startPoint: .leading, endPoint: .trailing))
                .frame(width: max(height, width * progress))
        }
        .frame(width: width, height: height)
        .clipShape(Capsule())
    }

    private func mapArt(_ name: String, width: CGFloat, height: CGFloat, x: CGFloat, y: CGFloat) -> some View {
        asset(name, width: width, height: height)
            .shadow(color: .black.opacity(0.22), radius: 2, y: 2)
            .position(x: x, y: y)
    }

    private func cardBackground(cornerRadius: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(cardFill)
            .overlay(RoundedRectangle(cornerRadius: cornerRadius).stroke(Color.white.opacity(0.65), lineWidth: 2))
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
            Color.clear.frame(width: width, height: height)
        }
    }
}

private struct AdventureCloseBadgeShape: Shape {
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
