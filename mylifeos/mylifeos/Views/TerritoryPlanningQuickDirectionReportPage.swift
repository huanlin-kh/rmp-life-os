//
//  TerritoryPlanningQuickDirectionReportPage.swift
//  mylifeos
//
//  Pro · AI 目标聚焦报告 — 设计稿 473pt 基准（素材 b66/f30/dcf0）
//

import SwiftUI
import UIKit

// MARK: - Tokens

private enum TQDR {
    static let refW: CGFloat = 473

    static let compassArt = "b66"
    static let goalBoatArt = "f30"
    static let firstFlagArt = "dcf0"

    static let ink = Color(red: 0.10, green: 0.14, blue: 0.22)
    static let inkSoft = Color(red: 0.42, green: 0.46, blue: 0.54)
    static let muted = Color(red: 0.58, green: 0.62, blue: 0.68)
    static let purple = Color(red: 0.39, green: 0.40, blue: 0.95)
    static let purpleDeep = Color(red: 0.32, green: 0.33, blue: 0.88)
    static let green = Color(red: 0.13, green: 0.74, blue: 0.42)
    static let greenFill = Color(red: 0.90, green: 0.98, blue: 0.93)
    static let greenBorder = Color(red: 0.55, green: 0.88, blue: 0.68)
    static let orange = Color(red: 0.96, green: 0.58, blue: 0.12)
    static let orangeFill = Color(red: 1.0, green: 0.96, blue: 0.90)
    static let red = Color(red: 0.94, green: 0.28, blue: 0.28)
    static let redFill = Color(red: 1.0, green: 0.95, blue: 0.95)
    static let cardFill = Color.white
    static let pageSkyTop = Color(red: 0.84, green: 0.93, blue: 1.0)
    static let pageSkyBottom = Color(red: 0.97, green: 0.98, blue: 1.0)
    static let cardShadow = Color.black.opacity(0.06)

    static func s(_ width: CGFloat) -> CGFloat { min(max(width / refW, 0.72), 1.0) }
    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }
    static func font(_ size: CGFloat, scale: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size * scale, weight: weight)
    }
}

private struct TQDRPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.76), value: configuration.isPressed)
    }
}

private struct QuickDirectionReasonCell: Identifiable {
    let id: Int
    let icon: String
    let iconColor: Color
    let iconBg: Color
    let title: String
    let subtitle: String
}

private struct SuccessMetricRow: Identifiable {
    let id: Int
    let icon: String
    let label: String
    let target: String
}

// MARK: - Page

struct TerritoryPlanningQuickDirectionReportPage: View {
    let record: QuickDirectionRecord
    let onBack: () -> Void
    let onAdopt: () -> Void
    let onReanalyze: () -> Void

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let s = TQDR.s(w)
            let hPad = TQDR.pt(14, scale: s)
            let bottomInset = max(geo.safeAreaInsets.bottom, AppSafeAreaInset.keyWindowBottom(), TQDR.pt(8, scale: s))
            let bottomBarH = TQDR.pt(178, scale: s) + bottomInset

            ZStack(alignment: .bottom) {
                LinearGradient(
                    colors: [TQDR.pageSkyTop, TQDR.pageSkyBottom, Color.white],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                VStack(spacing: 0) {
                    navigationChrome(scale: s)
                        .padding(.horizontal, hPad)
                        .padding(.top, max(geo.safeAreaInsets.top, AppSafeAreaInset.keyWindowTop()) + TQDR.pt(4, scale: s))

                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(spacing: TQDR.pt(14, scale: s)) {
                            headerHeroSection(scale: s)
                            goalTransformationBanner(scale: s)
                            recommendationCard(scale: s)
                            whyRecommendSection(scale: s)
                            alternativeDirectionsSection(scale: s)
                            goalsAndMetricsSection(scale: s)
                            firstFlagCard(scale: s)
                            riskWarningCard(scale: s)
                            Color.clear.frame(height: bottomBarH)
                        }
                        .padding(.horizontal, hPad)
                        .padding(.top, TQDR.pt(4, scale: s))
                        .frame(width: w)
                    }
                    .scrollBounceBehavior(.basedOnSize, axes: .vertical)
                    .scrollContentBackground(.hidden)
                    .clipped()
                }

                bottomActionBar(scale: s, bottomInset: bottomInset)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    // MARK: - Chrome

    private func navigationChrome(scale s: CGFloat) -> some View {
        HStack {
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                onBack()
            } label: {
                Image(systemName: "chevron.left")
                    .font(TQDR.font(16, scale: s, weight: .bold))
                    .foregroundStyle(TQDR.ink)
                    .frame(width: TQDR.pt(40, scale: s), height: TQDR.pt(40, scale: s))
                    .background(Circle().fill(Color.white.opacity(0.96)))
                    .shadow(color: TQDR.cardShadow, radius: TQDR.pt(6, scale: s), y: TQDR.pt(2, scale: s))
            }
            .buttonStyle(TQDRPressStyle())

            Spacer(minLength: 0)

            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(TQDR.font(15, scale: s, weight: .semibold))
                    .foregroundStyle(TQDR.ink)
                    .frame(width: TQDR.pt(40, scale: s), height: TQDR.pt(40, scale: s))
                    .background(Circle().fill(Color.white.opacity(0.96)))
                    .shadow(color: TQDR.cardShadow, radius: TQDR.pt(6, scale: s), y: TQDR.pt(2, scale: s))
            }
            .buttonStyle(TQDRPressStyle())
        }
    }

    private func headerHeroSection(scale s: CGFloat) -> some View {
        VStack(spacing: TQDR.pt(6, scale: s)) {
            Text("AI 目标聚焦完成")
                .font(TQDR.font(22, scale: s, weight: .heavy))
                .foregroundStyle(TQDR.ink)
                .multilineTextAlignment(.center)

            Text("根据刚刚的对话，AI 已帮你把模糊目标收成具体目标")
                .font(TQDR.font(13, scale: s, weight: .medium))
                .foregroundStyle(TQDR.inkSoft)
                .multilineTextAlignment(.center)
                .lineSpacing(TQDR.pt(2, scale: s))
                .padding(.horizontal, TQDR.pt(4, scale: s))
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - 想达到的结果 → 具体目标

    @ViewBuilder
    private func goalTransformationBanner(scale s: CGFloat) -> some View {
        let vague = record.currentState.trimmingCharacters(in: .whitespacesAndNewlines)
        let specific = record.recommendedDirection.trimmingCharacters(in: .whitespacesAndNewlines)
        if !vague.isEmpty, !specific.isEmpty {
            VStack(alignment: .leading, spacing: TQDR.pt(8, scale: s)) {
                Text("目标收束")
                    .font(TQDR.font(11, scale: s, weight: .heavy))
                    .foregroundStyle(TQDR.muted)

                HStack(alignment: .center, spacing: TQDR.pt(8, scale: s)) {
                    VStack(alignment: .leading, spacing: TQDR.pt(2, scale: s)) {
                        Text("想达到的结果")
                            .font(TQDR.font(9, scale: s, weight: .semibold))
                            .foregroundStyle(TQDR.muted)
                        Text(vague)
                            .font(TQDR.font(12, scale: s, weight: .bold))
                            .foregroundStyle(TQDR.inkSoft)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Image(systemName: "arrow.right")
                        .font(TQDR.font(12, scale: s, weight: .bold))
                        .foregroundStyle(TQDR.purple)

                    VStack(alignment: .leading, spacing: TQDR.pt(2, scale: s)) {
                        Text("具体目标")
                            .font(TQDR.font(9, scale: s, weight: .semibold))
                            .foregroundStyle(TQDR.green)
                        Text(specific)
                            .font(TQDR.font(12, scale: s, weight: .heavy))
                            .foregroundStyle(TQDR.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(TQDR.pt(12, scale: s))
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(whiteCardBackground(cornerRadius: TQDR.pt(14, scale: s)))
        }
    }

    // MARK: - 具体目标

    private func recommendationCard(scale s: CGFloat) -> some View {
        let direction = record.recommendedDirection.trimmingCharacters(in: .whitespacesAndNewlines)

        return ZStack(alignment: .bottomTrailing) {
            VStack(alignment: .leading, spacing: TQDR.pt(8, scale: s)) {
                HStack(spacing: TQDR.pt(4, scale: s)) {
                    Image(systemName: "scope")
                        .font(TQDR.font(10, scale: s, weight: .bold))
                        .foregroundStyle(TQDR.green)
                    Text("具体目标")
                        .font(TQDR.font(11, scale: s, weight: .heavy))
                        .foregroundStyle(TQDR.green)
                }
                .padding(.horizontal, TQDR.pt(8, scale: s))
                .padding(.vertical, TQDR.pt(4, scale: s))
                .background(Capsule().fill(TQDR.greenFill))

                Text(direction.isEmpty ? "待生成具体目标" : direction)
                    .font(TQDR.font(19, scale: s, weight: .heavy))
                    .foregroundStyle(TQDR.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.trailing, TQDR.pt(96, scale: s))

                HStack(spacing: TQDR.pt(4, scale: s)) {
                    Image(systemName: "star.fill")
                        .font(TQDR.font(9, scale: s))
                        .foregroundStyle(TQDR.orange)
                    Text("最优选择")
                        .font(TQDR.font(10, scale: s, weight: .heavy))
                        .foregroundStyle(TQDR.orange)
                }
                .padding(.horizontal, TQDR.pt(8, scale: s))
                .padding(.vertical, TQDR.pt(4, scale: s))
                .background(
                    Capsule().fill(TQDR.orangeFill)
                )

                Text(recommendationSubtitle)
                    .font(TQDR.font(12, scale: s, weight: .medium))
                    .foregroundStyle(TQDR.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.trailing, TQDR.pt(80, scale: s))

                featureTagsWrap(scale: s)
            }
            .padding(.horizontal, TQDR.pt(14, scale: s))
            .padding(.vertical, TQDR.pt(14, scale: s))
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(whiteCardBackground(cornerRadius: TQDR.pt(18, scale: s)))

            assetImage(TQDR.compassArt, height: TQDR.pt(98, scale: s))
                .padding(.trailing, TQDR.pt(2, scale: s))
                .padding(.bottom, TQDR.pt(6, scale: s))
                .allowsHitTesting(false)
        }
    }

    private func featureTagsWrap(scale s: CGFloat) -> some View {
        let tags: [(String, String, Color)] = [
            ("🚀", "低成本验证", Color(red: 0.90, green: 0.95, blue: 1.0)),
            ("⚡", "可快速启动", Color(red: 0.90, green: 0.98, blue: 0.93)),
            ("📊", "长期价值高", Color(red: 0.88, green: 0.97, blue: 0.97))
        ]

        return LazyVGrid(
            columns: [
                GridItem(.flexible(), spacing: TQDR.pt(6, scale: s)),
                GridItem(.flexible(), spacing: TQDR.pt(6, scale: s))
            ],
            alignment: .leading,
            spacing: TQDR.pt(6, scale: s)
        ) {
            ForEach(Array(tags.enumerated()), id: \.offset) { _, tag in
                featureTag(tag.0, tag.1, bg: tag.2, scale: s)
            }
        }
        .padding(.trailing, TQDR.pt(72, scale: s))
    }

    private func featureTag(_ emoji: String, _ text: String, bg: Color, scale s: CGFloat) -> some View {
        HStack(spacing: TQDR.pt(3, scale: s)) {
            Text(emoji)
                .font(TQDR.font(9, scale: s))
            Text(text)
                .font(TQDR.font(9, scale: s, weight: .bold))
                .foregroundStyle(TQDR.inkSoft)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, TQDR.pt(6, scale: s))
        .padding(.vertical, TQDR.pt(4, scale: s))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Capsule().fill(bg))
    }

    // MARK: - 为什么推荐

    private func whyRecommendSection(scale s: CGFloat) -> some View {
        VStack(spacing: TQDR.pt(10, scale: s)) {
            HStack(spacing: TQDR.pt(4, scale: s)) {
                Image(systemName: "diamond.fill")
                    .font(TQDR.font(10, scale: s))
                    .foregroundStyle(TQDR.purple.opacity(0.7))
                Text("为什么是它")
                    .font(TQDR.font(14, scale: s, weight: .heavy))
                    .foregroundStyle(TQDR.ink)
            }
            .frame(maxWidth: .infinity)

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: TQDR.pt(8, scale: s)),
                    GridItem(.flexible(), spacing: TQDR.pt(8, scale: s))
                ],
                spacing: TQDR.pt(8, scale: s)
            ) {
                ForEach(reasonCells) { cell in
                    reasonCellView(cell, scale: s)
                }
            }
        }
    }

    private func reasonCellView(_ cell: QuickDirectionReasonCell, scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TQDR.pt(6, scale: s)) {
            ZStack {
                RoundedRectangle(cornerRadius: TQDR.pt(10, scale: s), style: .continuous)
                    .fill(cell.iconBg)
                    .frame(width: TQDR.pt(32, scale: s), height: TQDR.pt(32, scale: s))
                Image(systemName: cell.icon)
                    .font(TQDR.font(14, scale: s, weight: .semibold))
                    .foregroundStyle(cell.iconColor)
            }

            Text(cell.title)
                .font(TQDR.font(12, scale: s, weight: .heavy))
                .foregroundStyle(TQDR.ink)
                .lineLimit(2)
                .minimumScaleFactor(0.85)

            Text(cell.subtitle)
                .font(TQDR.font(10, scale: s, weight: .medium))
                .foregroundStyle(TQDR.muted)
                .lineLimit(3)
                .minimumScaleFactor(0.85)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(TQDR.pt(10, scale: s))
        .frame(maxWidth: .infinity, minHeight: TQDR.pt(100, scale: s), alignment: .topLeading)
        .background(whiteCardBackground(cornerRadius: TQDR.pt(14, scale: s)))
    }

    // MARK: - 备选方向

    @ViewBuilder
    private func alternativeDirectionsSection(scale s: CGFloat) -> some View {
        let items = deprioritizedItems
        if !items.isEmpty {
            VStack(spacing: TQDR.pt(8, scale: s)) {
                HStack {
                    Text("暂不优先")
                        .font(TQDR.font(14, scale: s, weight: .heavy))
                        .foregroundStyle(TQDR.ink)
                    Spacer(minLength: 0)
                }

                VStack(alignment: .leading, spacing: TQDR.pt(6, scale: s)) {
                    ForEach(Array(items.enumerated()), id: \.offset) { _, line in
                        HStack(alignment: .top, spacing: TQDR.pt(6, scale: s)) {
                            Text("·")
                                .font(TQDR.font(12, scale: s, weight: .bold))
                                .foregroundStyle(TQDR.muted)
                            Text(line)
                                .font(TQDR.font(11, scale: s, weight: .medium))
                                .foregroundStyle(TQDR.inkSoft)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .padding(TQDR.pt(12, scale: s))
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(whiteCardBackground(cornerRadius: TQDR.pt(14, scale: s)))
            }
        }
    }

    // MARK: - 90 天验证标准 + 关键指标

    private func goalsAndMetricsSection(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TQDR.pt(12, scale: s)) {
            goalsColumn(scale: s)

            Rectangle()
                .fill(Color.black.opacity(0.06))
                .frame(height: 1)

            metricsColumn(scale: s)
        }
        .padding(TQDR.pt(12, scale: s))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(whiteCardBackground(cornerRadius: TQDR.pt(18, scale: s)))
    }

    private func goalsColumn(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TQDR.pt(8, scale: s)) {
            HStack(spacing: TQDR.pt(4, scale: s)) {
                Image(systemName: "target")
                    .font(TQDR.font(12, scale: s, weight: .semibold))
                    .foregroundStyle(TQDR.purple)
                Text("终点 / 完成证明")
                    .font(TQDR.font(12, scale: s, weight: .heavy))
                    .foregroundStyle(TQDR.ink)
                Text("（怎么证明具体目标完成了）")
                    .font(TQDR.font(9, scale: s, weight: .medium))
                    .foregroundStyle(TQDR.muted)
            }

            VStack(alignment: .leading, spacing: TQDR.pt(5, scale: s)) {
                ForEach(Array(ninetyDayGoalLines.enumerated()), id: \.offset) { _, line in
                    HStack(alignment: .top, spacing: TQDR.pt(5, scale: s)) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(TQDR.font(11, scale: s))
                            .foregroundStyle(TQDR.purple)
                        Text(line)
                            .font(TQDR.font(10, scale: s, weight: .semibold))
                            .foregroundStyle(TQDR.ink)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }

            ZStack(alignment: .bottom) {
                progressBar(scale: s)
                HStack {
                    Spacer(minLength: 0)
                    assetImage(TQDR.goalBoatArt, height: TQDR.pt(44, scale: s))
                        .offset(y: TQDR.pt(10, scale: s))
                }
            }
            .padding(.top, TQDR.pt(4, scale: s))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func metricsColumn(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TQDR.pt(8, scale: s)) {
            HStack(spacing: TQDR.pt(4, scale: s)) {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .font(TQDR.font(12, scale: s, weight: .semibold))
                    .foregroundStyle(Color(red: 0.20, green: 0.62, blue: 0.95))
                Text("关键成功指标")
                    .font(TQDR.font(12, scale: s, weight: .heavy))
                    .foregroundStyle(TQDR.ink)
            }

            VStack(alignment: .leading, spacing: TQDR.pt(6, scale: s)) {
                ForEach(successMetrics) { metric in
                    HStack(alignment: .top, spacing: TQDR.pt(4, scale: s)) {
                        Image(systemName: metric.icon)
                            .font(TQDR.font(9, scale: s))
                            .foregroundStyle(TQDR.muted)
                            .frame(width: TQDR.pt(14, scale: s))
                        Text(metric.label)
                            .font(TQDR.font(10, scale: s, weight: .medium))
                            .foregroundStyle(TQDR.inkSoft)
                            .lineLimit(2)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text(metric.target)
                            .font(TQDR.font(10, scale: s, weight: .heavy))
                            .foregroundStyle(TQDR.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func progressBar(scale s: CGFloat) -> some View {
        VStack(spacing: TQDR.pt(3, scale: s)) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(red: 0.92, green: 0.94, blue: 0.98))
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [TQDR.purple.opacity(0.6), TQDR.purple],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(TQDR.pt(6, scale: s), geo.size.width * 0.02))
                }
            }
            .frame(height: TQDR.pt(5, scale: s))

            HStack {
                Text("0%")
                Spacer(minLength: 0)
                Text("100%")
            }
            .font(TQDR.font(8, scale: s, weight: .semibold))
            .foregroundStyle(TQDR.muted)
        }
        .padding(.top, TQDR.pt(2, scale: s))
    }

    // MARK: - 第一面旗帜

    private func firstFlagCard(scale s: CGFloat) -> some View {
        let parsed = parsedFirstFlag

        return HStack(alignment: .top, spacing: TQDR.pt(8, scale: s)) {
            VStack(alignment: .leading, spacing: TQDR.pt(6, scale: s)) {
                HStack(spacing: TQDR.pt(4, scale: s)) {
                    Text("🚩")
                        .font(TQDR.font(12, scale: s))
                    Text("第一面旗帜")
                        .font(TQDR.font(11, scale: s, weight: .heavy))
                        .foregroundStyle(TQDR.red)
                }

                Text(parsed.title)
                    .font(TQDR.font(15, scale: s, weight: .heavy))
                    .foregroundStyle(TQDR.ink)
                    .fixedSize(horizontal: false, vertical: true)

                Text(parsed.standard)
                    .font(TQDR.font(10, scale: s, weight: .medium))
                    .foregroundStyle(TQDR.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)

                Text("预计时间 \(parsed.minutes) 分钟")
                    .font(TQDR.font(10, scale: s, weight: .semibold))
                    .foregroundStyle(TQDR.muted)

                Button {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.9)
                    onAdopt()
                } label: {
                    HStack(spacing: TQDR.pt(3, scale: s)) {
                        Text("查看任务详情")
                            .font(TQDR.font(10, scale: s, weight: .heavy))
                        Image(systemName: "chevron.right")
                            .font(TQDR.font(9, scale: s, weight: .bold))
                    }
                    .foregroundStyle(TQDR.orange)
                    .padding(.horizontal, TQDR.pt(10, scale: s))
                    .padding(.vertical, TQDR.pt(6, scale: s))
                    .background(Capsule().fill(TQDR.orangeFill))
                }
                .buttonStyle(TQDRPressStyle())
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            assetImage(TQDR.firstFlagArt, height: TQDR.pt(56, scale: s))
                .allowsHitTesting(false)
        }
        .padding(TQDR.pt(12, scale: s))
        .background(whiteCardBackground(cornerRadius: TQDR.pt(18, scale: s)))
    }

    // MARK: - 风险提示

    private func riskWarningCard(scale s: CGFloat) -> some View {
        HStack(alignment: .top, spacing: TQDR.pt(8, scale: s)) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(TQDR.font(14, scale: s))
                .foregroundStyle(TQDR.red)

            VStack(alignment: .leading, spacing: TQDR.pt(4, scale: s)) {
                Text("90 天内未达到目标需重新评估")
                    .font(TQDR.font(12, scale: s, weight: .heavy))
                    .foregroundStyle(TQDR.ink)

                Text("如果 90 天内无法完成关键指标，建议重新分析方向或调整目标。")
                    .font(TQDR.font(10, scale: s, weight: .medium))
                    .foregroundStyle(TQDR.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)

                Text("查看详情 >")
                    .font(TQDR.font(10, scale: s, weight: .semibold))
                    .foregroundStyle(TQDR.red)
            }
        }
        .padding(TQDR.pt(12, scale: s))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: TQDR.pt(14, scale: s), style: .continuous)
                .fill(TQDR.redFill)
        )
    }

    // MARK: - Bottom

    private func bottomActionBar(scale s: CGFloat, bottomInset: CGFloat) -> some View {
        VStack(spacing: TQDR.pt(10, scale: s)) {
            Button {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.9)
                onAdopt()
            } label: {
                HStack(spacing: TQDR.pt(10, scale: s)) {
                    Image(systemName: "flag.fill")
                        .font(TQDR.font(16, scale: s, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: TQDR.pt(32, scale: s), height: TQDR.pt(32, scale: s))
                        .background(Circle().fill(Color.white.opacity(0.22)))

                    VStack(alignment: .leading, spacing: TQDR.pt(2, scale: s)) {
                        Text("采用这个方向，生成我的行动蓝图")
                            .font(TQDR.font(15, scale: s, weight: .heavy))
                            .foregroundStyle(.white)
                        Text("基于 AI 分析，生成你未来 90 天的完整可执行计划")
                            .font(TQDR.font(10, scale: s, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.88))
                    }

                    Spacer(minLength: 0)

                    Image(systemName: "arrow.right.circle.fill")
                        .font(TQDR.font(22, scale: s))
                        .foregroundStyle(Color.white.opacity(0.9))
                }
                .padding(.horizontal, TQDR.pt(14, scale: s))
                .padding(.vertical, TQDR.pt(12, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: TQDR.pt(16, scale: s), style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.52, green: 0.48, blue: 0.98), TQDR.purpleDeep],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                )
            }
            .buttonStyle(TQDRPressStyle())

            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                onReanalyze()
            } label: {
                HStack(spacing: TQDR.pt(5, scale: s)) {
                    Image(systemName: "arrow.clockwise")
                        .font(TQDR.font(13, scale: s, weight: .semibold))
                    Text("重新分析")
                        .font(TQDR.font(14, scale: s, weight: .semibold))
                }
                .foregroundStyle(TQDR.muted)
            }
            .buttonStyle(TQDRPressStyle())
        }
        .padding(.horizontal, TQDR.pt(14, scale: s))
        .padding(.top, TQDR.pt(10, scale: s))
        .padding(.bottom, bottomInset)
        .background(
            LinearGradient(
                colors: [Color.white.opacity(0), Color.white.opacity(0.96)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .bottom)
        )
    }

    // MARK: - Data

    private var recommendationSubtitle: String {
        let vague = record.currentState.trimmingCharacters(in: .whitespacesAndNewlines)
        if vague.isEmpty {
            return "这是当前最容易验证，且最符合你现有资源的具体目标。"
        }
        return "从「\(vague)」收成这一步：先完成最小可验证闭环。"
    }

    private var deprioritizedItems: [String] {
        record.deprioritizedGoals
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private var reasonCells: [QuickDirectionReasonCell] {
        let reasons = record.recommendedReasons
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let specs: [(String, Color, Color)] = [
            ("scope", TQDR.green, Color(red: 0.90, green: 0.98, blue: 0.93)),
            ("person.fill", Color(red: 0.20, green: 0.55, blue: 0.95), Color(red: 0.90, green: 0.95, blue: 1.0)),
            ("checkmark.seal.fill", TQDR.purple, Color(red: 0.93, green: 0.92, blue: 1.0)),
            ("heart.fill", TQDR.orange, TQDR.orangeFill)
        ]

        if !reasons.isEmpty {
            return reasons.prefix(4).enumerated().map { index, reason in
                let spec = specs[min(index, specs.count - 1)]
                return QuickDirectionReasonCell(
                    id: index,
                    icon: spec.0,
                    iconColor: spec.1,
                    iconBg: spec.2,
                    title: reasonTitle(from: reason),
                    subtitle: reason.count > 14 ? reason : "当前优先做这个方向"
                )
            }
        }

        let goal = record.goalWish.trimmingCharacters(in: .whitespacesAndNewlines)
        let resource = record.strongestResource.trimmingCharacters(in: .whitespacesAndNewlines)

        return [
            QuickDirectionReasonCell(
                id: 0,
                icon: "scope",
                iconColor: TQDR.green,
                iconBg: Color(red: 0.90, green: 0.98, blue: 0.93),
                title: "资源匹配高",
                subtitle: resource.isEmpty ? "与现有资源直接对齐" : "可依赖 \(reasonTitle(from: resource))"
            ),
            QuickDirectionReasonCell(
                id: 1,
                icon: "checkmark.seal.fill",
                iconColor: TQDR.purple,
                iconBg: Color(red: 0.93, green: 0.92, blue: 1.0),
                title: "验证成本低",
                subtitle: "90 天内可完成最小闭环"
            ),
            QuickDirectionReasonCell(
                id: 2,
                icon: "bolt.fill",
                iconColor: Color(red: 0.20, green: 0.55, blue: 0.95),
                iconBg: Color(red: 0.90, green: 0.95, blue: 1.0),
                title: "反馈速度快",
                subtitle: goal.isEmpty ? "可快速获得可核对信号" : "直接推进「\(reasonTitle(from: goal))」"
            ),
            QuickDirectionReasonCell(
                id: 3,
                icon: "chart.line.uptrend.xyaxis",
                iconColor: TQDR.orange,
                iconBg: TQDR.orangeFill,
                title: "长期价值高",
                subtitle: "完成后可继续生成行动蓝图"
            )
        ]
    }

    private var successMetrics: [SuccessMetricRow] {
        [
            SuccessMetricRow(id: 0, icon: "person.2.fill", label: "注册用户", target: "≥ 10 人"),
            SuccessMetricRow(id: 1, icon: "bolt.fill", label: "活跃用户", target: "≥ 5 人"),
            SuccessMetricRow(id: 2, icon: "message.fill", label: "有效反馈", target: "≥ 3 条"),
            SuccessMetricRow(id: 3, icon: "checkmark.seal.fill", label: "闭环完成", target: "≥ 1 次")
        ]
    }

    private func reasonTitle(from text: String) -> String {
        if text.count <= 12 { return text }
        if let comma = text.firstIndex(where: { "，,、；;".contains($0) }) {
            return String(text[..<comma])
        }
        return String(text.prefix(12))
    }

    private var ninetyDayGoalLines: [String] {
        let raw = record.ninetyDayGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty else {
            let endpoint = record.ninetyDayGoal.trimmingCharacters(in: .whitespacesAndNewlines)
            if !endpoint.isEmpty {
                return [endpoint, "验证核心价值假设"]
            }
            let direction = record.recommendedDirection.trimmingCharacters(in: .whitespacesAndNewlines)
            return [
                direction.isEmpty ? "完成最小验证闭环" : "完成「\(direction)」",
                "获得 10 个真实用户反馈",
                "验证核心价值假设"
            ]
        }

        let segments = raw
            .replacingOccurrences(of: "并且", with: "、")
            .replacingOccurrences(of: "且", with: "、")
            .replacingOccurrences(of: "，", with: "、")
            .replacingOccurrences(of: ",", with: "、")
            .split(separator: "、")
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        if segments.count >= 2 {
            return Array(segments.prefix(3))
        }
        return [raw, "获得 10 位真实用户反馈", "验证核心价值假设"]
    }

    private var parsedFirstFlag: (title: String, standard: String, minutes: Int) {
        let raw = record.firstFlag.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty else {
            return ("完成行动页结算弹窗", "自己跑通一次完整闭环", 15)
        }

        var title = raw
        var standard = "自己跑通一次完整闭环"
        var minutes = 15

        if let range = raw.range(of: "完成标准") {
            title = String(raw[..<range.lowerBound])
                .replacingOccurrences(of: "：", with: "")
                .replacingOccurrences(of: ":", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let tail = String(raw[range.upperBound...])
                .replacingOccurrences(of: "：", with: "")
                .replacingOccurrences(of: ":", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !tail.isEmpty { standard = tail }
        }

        if let match = raw.range(of: #"(\d+)\s*分钟"#, options: .regularExpression) {
            let snippet = String(raw[match])
            if let num = Int(snippet.filter(\.isNumber)) {
                minutes = min(max(num, 1), 120)
            }
        }

        if title.isEmpty { title = raw }
        if title.count > 28 { title = String(title.prefix(28)) }

        return (title, standard, minutes)
    }

    // MARK: - Helpers

    private func whiteCardBackground(cornerRadius: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(TQDR.cardFill)
            .shadow(color: TQDR.cardShadow, radius: min(cornerRadius * 0.4, 8), y: min(cornerRadius * 0.15, 4))
    }

    @ViewBuilder
    private func assetImage(_ name: String, height: CGFloat) -> some View {
        if UIImage(named: name) != nil {
            Image(name)
                .renderingMode(.original)
                .resizable()
                .scaledToFit()
                .frame(height: height)
        }
    }
}

#if DEBUG
#Preview("AI 目标聚焦报告") {
    TerritoryPlanningQuickDirectionReportPage(
        record: QuickDirectionRecord(
            goalWish: "做出 RMP 产品",
            currentState: "财富自由",
            strongestResource: "已有 UI 基础",
            biggestObstacle: "启动困难",
            recommendedDirection: "先完成 RMP 最小闭环",
            recommendedReasons: [
                "资源匹配：已有 UI 基础可直接推进",
                "验证成本低：90 天内可验收",
                "反馈速度快：可接触真实用户"
            ],
            deprioritizedGoals: [
                "「财富自由」整体目标：范围过大，需先完成最小验证",
                "做自媒体：变现周期长，暂不优先",
                "接设计外包：难形成长期复利"
            ],
            ninetyDayGoal: "获得 10 个真实用户反馈",
            firstFlag: "用 15 分钟列出 RMP 最小闭环的 3 个核心功能"
        ),
        onBack: {},
        onAdopt: {},
        onReanalyze: {}
    )
}
#endif
