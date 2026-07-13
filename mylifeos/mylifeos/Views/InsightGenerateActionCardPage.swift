//
//  InsightGenerateActionCardPage.swift
//  mylifeos
//
//  生成行动卡 — 设计稿 473pt 基准一比一（全页底图 9cd）
//

import SwiftUI
import UIKit

// MARK: - Tokens

private enum GAC {
    static let refW: CGFloat = 473
    static func s(_ width: CGFloat) -> CGFloat { max(width / refW, 0.82) }

    static let pageBg = "9cd"
    static let mascot = "111"
    static let treasureArt = "4027"

    static let ink = Color(red: 0.12, green: 0.16, blue: 0.24)
    static let inkSoft = Color(red: 0.38, green: 0.44, blue: 0.52)
    static let muted = Color(red: 0.55, green: 0.58, blue: 0.64)
    static let primary = Color(red: 0.23, green: 0.47, blue: 0.96)
    static let primaryDeep = Color(red: 0.15, green: 0.36, blue: 0.86)
    static let success = Color(red: 0.18, green: 0.62, blue: 0.38)
    static let titleWhite = Color.white

    /// 设计稿：目标卡宽约 286pt
    static let goalCardWidth: CGFloat = 286
    /// 底栏白卡左右缝（设计稿 pt）
    static let sheetHorizontalGutter: CGFloat = 16
    /// 底栏白卡顶边
    static let sheetTopRatio: CGFloat = 0.43
    /// 目标卡顶边（继续上移）
    static let goalTopRatio: CGFloat = 0.265

    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }
    static func font(_ design: CGFloat, scale: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: design * scale, weight: weight)
    }

    static func haptic() {
        let g = UIImpactFeedbackGenerator(style: .heavy)
        g.prepare()
        g.impactOccurred(intensity: 1.0)
    }
}

private struct GACPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.76), value: configuration.isPressed)
    }
}

// MARK: - Content

private struct GenerateActionCardContent {
    let mainGoal: String
    let estimatedMinutes: Int
    let executionScene: String
    let expectedOutcome: String
    let firstStepTitle: String
    let firstStepMinutes: Int
    let tip: String

    static func build(monster: InsightTamingMonster?) -> GenerateActionCardContent {
        let name = monster?.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
            ? monster!.name.trimmingCharacters(in: .whitespacesAndNewlines)
            : "当前烦恼"
        let wisdom = monster?.strategicBlueprint?.cognitionCard
        let mainGoalRaw = monster?.strategicBlueprint?.mainGoal.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let steps = monster?.sopSteps ?? []
        let stepTexts = steps
            .map { $0.content.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let meetingTheme = name.contains("会议") || name.contains("发言") || name.contains("评价")
        let salaryTheme = name.contains("提薪") || name.contains("谈判") || name.contains("薪资")

        let mainGoal: String
        if !mainGoalRaw.isEmpty {
            mainGoal = mainGoalRaw
        } else if meetingTheme {
            mainGoal = "在下次团队会议中\n提出1条建设性不同意见"
        } else if salaryTheme {
            mainGoal = "整理1条可验证的提薪证据\n并在合适场景表达出来"
        } else if let first = stepTexts.last, first.count >= 8 {
            mainGoal = first
        } else {
            mainGoal = "围绕「\(name)」\n完成今天最小可执行一步"
        }

        let firstStep = stepTexts.first ?? "写下你认为可以优化的点"
        let firstMinutes = max(2, steps.first?.estimatedMinutes ?? parseMinutes(from: firstStep, fallback: 5))
        let totalMinutes = max(firstMinutes, steps.map(\.estimatedMinutes).reduce(0, +))
        let displayTotal = totalMinutes > 0 ? totalMinutes : 20

        let scene: String
        if meetingTheme { scene = "团队会议" }
        else if salaryTheme { scene = "一对一沟通" }
        else if name.contains("熟人") || name.contains("朋友") { scene = "熟人对话" }
        else { scene = "真实场景" }

        let outcome: String
        if meetingTheme { outcome = "表达1条建议" }
        else if salaryTheme { outcome = "说出1条证据" }
        else if let last = stepTexts.last, last.count <= 16 { outcome = last }
        else { outcome = String(firstStep.prefix(12)) }

        return GenerateActionCardContent(
            mainGoal: mainGoal,
            estimatedMinutes: displayTotal,
            executionScene: scene,
            expectedOutcome: outcome,
            firstStepTitle: firstStep,
            firstStepMinutes: firstMinutes,
            tip: "不追求完美，先开始，进步自然来。"
        )
    }

    private static func parseMinutes(from text: String, fallback: Int) -> Int {
        let patterns: [(String, Int)] = [
            (#"(\d+)\s*分钟"#, 1),
            (#"(\d+)\s*分"#, 1),
            (#"(\d+)\s*min"#, 1),
        ]
        for (pattern, multiplier) in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
                  let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
                  match.numberOfRanges > 1,
                  let range = Range(match.range(at: 1), in: text),
                  let value = Int(text[range]) else { continue }
            return max(2, value * multiplier)
        }
        return fallback
    }
}

// MARK: - Page

struct InsightGenerateActionCardPage: View {
    let scale: CGFloat
    @ObservedObject var cognition: CognitionViewModel
    let monsterId: String
    let onBack: () -> Void

    private var monster: InsightTamingMonster? {
        cognition.tamingMonsters.first(where: { $0.id == monsterId })
    }

    private var content: GenerateActionCardContent {
        GenerateActionCardContent.build(monster: monster)
    }

    var body: some View {
        let s = scale
        GeometryReader { geo in
            let safeTop = AppSafeAreaInset.keyWindowTop()
            let goalTop = geo.size.height * GAC.goalTopRatio
            let sheetTop = geo.size.height * GAC.sheetTopRatio

            ZStack(alignment: .top) {
                pageBackground(width: geo.size.width, height: geo.size.height)

                topChrome(scale: s, width: geo.size.width)
                    .padding(.top, safeTop + GAC.pt(2, scale: s))

                HStack(spacing: 0) {
                    Spacer(minLength: 0)
                    goalCard(scale: s)
                        .frame(width: GAC.pt(GAC.goalCardWidth, scale: s))
                    Spacer(minLength: 0)
                }
                .padding(.top, goalTop)
                .zIndex(2)

                HStack(spacing: 0) {
                    Spacer(minLength: 0)
                    bottomSheet(scale: s)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, GAC.pt(GAC.sheetHorizontalGutter, scale: s))
                .padding(.top, sheetTop)
                .zIndex(1)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
    }

    // MARK: - Background

    @ViewBuilder
    private func pageBackground(width: CGFloat, height: CGFloat) -> some View {
        if UIImage(named: GAC.pageBg) != nil {
            Image(GAC.pageBg)
                .resizable()
                .renderingMode(.original)
                .interpolation(.high)
                .scaledToFill()
                .frame(width: width, height: height, alignment: .top)
                .clipped()
        } else {
            LinearGradient(
                colors: [
                    Color(red: 0.45, green: 0.78, blue: 0.98),
                    Color(red: 0.22, green: 0.58, blue: 0.90),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }

    // MARK: - Top chrome

    private func topChrome(scale s: CGFloat, width: CGFloat) -> some View {
        ZStack(alignment: .top) {
            HStack {
                Button {
                    GAC.haptic()
                    onBack()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(GAC.font(16, scale: s, weight: .bold))
                        .foregroundStyle(GAC.inkSoft)
                        .frame(width: GAC.pt(40, scale: s), height: GAC.pt(40, scale: s))
                        .background(Circle().fill(Color.white.opacity(0.96)))
                        .shadow(color: .black.opacity(0.10), radius: GAC.pt(4, scale: s), y: GAC.pt(2, scale: s))
                }
                .buttonStyle(GACPressStyle())
                Spacer(minLength: 0)
            }
            .padding(.horizontal, GAC.pt(14, scale: s))

            VStack(spacing: GAC.pt(6, scale: s)) {
                HStack(spacing: GAC.pt(8, scale: s)) {
                    Image(systemName: "leaf.fill")
                        .font(.system(size: GAC.pt(14, scale: s), weight: .bold))
                        .foregroundStyle(Color(red: 0.42, green: 0.82, blue: 0.38))
                        .rotationEffect(.degrees(-28))
                    Text("生成行动卡")
                        .font(GAC.font(26, scale: s, weight: .heavy))
                        .foregroundStyle(GAC.titleWhite)
                        .shadow(color: .black.opacity(0.30), radius: GAC.pt(4, scale: s), y: GAC.pt(2, scale: s))
                    Image(systemName: "leaf.fill")
                        .font(.system(size: GAC.pt(14, scale: s), weight: .bold))
                        .foregroundStyle(Color(red: 0.42, green: 0.82, blue: 0.38))
                        .rotationEffect(.degrees(28))
                        .scaleEffect(x: -1, y: 1)
                }

                woodSubtitle(scale: s)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, GAC.pt(12, scale: s))

            HStack {
                Spacer(minLength: 0)
                mascotBubble(scale: s)
            }
            .padding(.trailing, GAC.pt(6, scale: s))
            .offset(y: GAC.pt(30, scale: s))
        }
        .frame(width: width)
    }

    private func woodSubtitle(scale s: CGFloat) -> some View {
        Text("把认知落地为具体行动")
            .font(GAC.font(12, scale: s, weight: .heavy))
            .foregroundStyle(Color.white.opacity(0.94))
            .shadow(color: .black.opacity(0.22), radius: GAC.pt(2, scale: s), y: GAC.pt(1, scale: s))
    }

    private func mascotBubble(scale s: CGFloat) -> some View {
        VStack(alignment: .trailing, spacing: GAC.pt(2, scale: s)) {
            Text("一个小行动，带来大改变！")
                .font(GAC.font(10, scale: s, weight: .heavy))
                .foregroundStyle(GAC.ink)
                .multilineTextAlignment(.trailing)
                .lineLimit(2)
                .padding(.horizontal, GAC.pt(9, scale: s))
                .padding(.vertical, GAC.pt(6, scale: s))
                .background {
                    RoundedRectangle(cornerRadius: GAC.pt(10, scale: s), style: .continuous)
                        .fill(Color.white.opacity(0.96))
                        .shadow(color: .black.opacity(0.08), radius: GAC.pt(4, scale: s), y: GAC.pt(2, scale: s))
                }

            if UIImage(named: GAC.mascot) != nil {
                Image(GAC.mascot)
                    .resizable()
                    .renderingMode(.original)
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(width: GAC.pt(68, scale: s), height: GAC.pt(68, scale: s))
            }
        }
    }

    // MARK: - Goal card

    private func goalCard(scale s: CGFloat) -> some View {
        VStack(spacing: GAC.pt(6, scale: s)) {
            Text("本次目标")
                .font(GAC.font(12, scale: s, weight: .heavy))
                .foregroundStyle(GAC.success)

            Text(content.mainGoal)
                .font(GAC.font(17, scale: s, weight: .heavy))
                .foregroundStyle(GAC.ink)
                .multilineTextAlignment(.center)
                .lineSpacing(GAC.pt(2, scale: s))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, GAC.pt(16, scale: s))
        .padding(.vertical, GAC.pt(14, scale: s))
        .background {
            RoundedRectangle(cornerRadius: GAC.pt(16, scale: s), style: .continuous)
                .fill(Color.white.opacity(0.90))
                .background {
                    RoundedRectangle(cornerRadius: GAC.pt(16, scale: s), style: .continuous)
                        .fill(.ultraThinMaterial)
                }
                .shadow(color: .black.opacity(0.10), radius: GAC.pt(8, scale: s), y: GAC.pt(3, scale: s))
        }
    }

    // MARK: - Bottom sheet

    private func bottomSheet(scale s: CGFloat) -> some View {
        VStack(spacing: GAC.pt(14, scale: s)) {
            metricsRow(scale: s)
            firstStepCard(scale: s)
            tipRow(scale: s)
            startButton(scale: s)
            saveLink(scale: s)
        }
        .padding(.horizontal, GAC.pt(14, scale: s))
        .padding(.top, GAC.pt(12, scale: s))
        .padding(.bottom, GAC.pt(14, scale: s))
        .frame(maxWidth: .infinity)
        .background {
            RoundedRectangle(cornerRadius: GAC.pt(20, scale: s), style: .continuous)
                .fill(Color.white)
                .shadow(color: .black.opacity(0.12), radius: GAC.pt(14, scale: s), y: GAC.pt(4, scale: s))
        }
    }

    private func metricsRow(scale s: CGFloat) -> some View {
        HStack(spacing: 0) {
            metricColumn(
                scale: s,
                icon: "scope",
                iconTint: Color(red: 0.92, green: 0.28, blue: 0.24),
                label: "预计时长",
                value: "\(content.estimatedMinutes) 分钟",
                valueTint: GAC.success
            )
            metricDivider(s)
            metricColumn(
                scale: s,
                icon: "mappin.and.ellipse",
                iconTint: Color(red: 0.92, green: 0.28, blue: 0.24),
                label: "执行场景",
                value: content.executionScene,
                valueTint: GAC.ink
            )
            metricDivider(s)
            metricColumn(
                scale: s,
                icon: "star.fill",
                iconTint: GAC.primary,
                label: "预期成果",
                value: content.expectedOutcome,
                valueTint: GAC.ink
            )
        }
        .padding(.vertical, GAC.pt(6, scale: s))
    }

    private func metricColumn(
        scale s: CGFloat,
        icon: String,
        iconTint: Color,
        label: String,
        value: String,
        valueTint: Color
    ) -> some View {
        VStack(spacing: GAC.pt(7, scale: s)) {
            Image(systemName: icon)
                .font(.system(size: GAC.pt(26, scale: s), weight: .semibold))
                .foregroundStyle(iconTint)
            Text(label)
                .font(GAC.font(13, scale: s, weight: .semibold))
                .foregroundStyle(GAC.muted)
            Text(value)
                .font(GAC.font(16, scale: s, weight: .heavy))
                .foregroundStyle(valueTint)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity)
    }

    private func metricDivider(_ s: CGFloat) -> some View {
        Rectangle()
            .fill(Color.black.opacity(0.06))
            .frame(width: 1, height: GAC.pt(62, scale: s))
    }

    private func firstStepCard(scale s: CGFloat) -> some View {
        ZStack(alignment: .leading) {
            HStack {
                Spacer(minLength: 0)
                if UIImage(named: GAC.treasureArt) != nil {
                    Image(GAC.treasureArt)
                        .resizable()
                        .renderingMode(.original)
                        .interpolation(.high)
                        .scaledToFill()
                        .frame(width: GAC.pt(118, scale: s), height: GAC.pt(78, scale: s))
                        .clipped()
                }
            }

            LinearGradient(
                colors: [
                    Color(red: 0.94, green: 0.98, blue: 1.0),
                    Color(red: 0.99, green: 0.99, blue: 1.0).opacity(0.78),
                    Color.white.opacity(0.08),
                ],
                startPoint: .leading,
                endPoint: .trailing
            )

            VStack(alignment: .leading, spacing: GAC.pt(7, scale: s)) {
                HStack(spacing: GAC.pt(5, scale: s)) {
                    Image(systemName: "figure.walk")
                        .font(GAC.font(14, scale: s, weight: .bold))
                        .foregroundStyle(GAC.success)
                    Text("今天的第一步")
                        .font(GAC.font(15, scale: s, weight: .heavy))
                        .foregroundStyle(GAC.success)
                }

                Text(content.firstStepTitle)
                    .font(GAC.font(17, scale: s, weight: .heavy))
                    .foregroundStyle(GAC.ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.9)
                    .frame(maxWidth: GAC.pt(210, scale: s), alignment: .leading)

                HStack(spacing: GAC.pt(4, scale: s)) {
                    Image(systemName: "clock")
                        .font(GAC.font(12, scale: s, weight: .semibold))
                        .foregroundStyle(GAC.muted)
                    Text("预计 \(content.firstStepMinutes) 分钟")
                        .font(GAC.font(12, scale: s, weight: .semibold))
                        .foregroundStyle(GAC.muted)
                }
            }
            .padding(.horizontal, GAC.pt(12, scale: s))
            .padding(.vertical, GAC.pt(12, scale: s))
        }
        .frame(maxWidth: .infinity, minHeight: GAC.pt(88, scale: s), maxHeight: GAC.pt(94, scale: s), alignment: .leading)
        .clipShape(RoundedRectangle(cornerRadius: GAC.pt(12, scale: s), style: .continuous))
    }

    private func tipRow(scale s: CGFloat) -> some View {
        HStack(alignment: .top, spacing: GAC.pt(6, scale: s)) {
            Image(systemName: "sailboat.fill")
                .font(GAC.font(14, scale: s, weight: .semibold))
                .foregroundStyle(GAC.primary)
            Text("小贴士")
                .font(GAC.font(13, scale: s, weight: .heavy))
                .foregroundStyle(GAC.primary)
            Text(content.tip)
                .font(GAC.font(13, scale: s, weight: .semibold))
                .foregroundStyle(GAC.inkSoft)
                .lineLimit(2)
                .minimumScaleFactor(0.9)
        }
        .padding(.horizontal, GAC.pt(12, scale: s))
        .padding(.vertical, GAC.pt(11, scale: s))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: GAC.pt(10, scale: s), style: .continuous)
                .fill(Color(red: 0.94, green: 0.97, blue: 1.0))
        }
    }

    private func startButton(scale s: CGFloat) -> some View {
        Button {
            GAC.haptic()
            cognition.syncMonsterSOPToActionTab(monsterId: monsterId)
            NotificationCenter.default.post(
                name: .insightRequestOpenActionFocus,
                object: [
                    "forceAbyss": false,
                    "stepTitle": content.firstStepTitle,
                    "stepMinutes": content.firstStepMinutes,
                    "monsterId": monsterId,
                ] as [String: Any]
            )
            onBack()
        } label: {
            HStack(spacing: GAC.pt(8, scale: s)) {
                Image(systemName: "flag.fill")
                    .font(GAC.font(16, scale: s, weight: .bold))
                Text("开始执行")
                    .font(GAC.font(18, scale: s, weight: .heavy))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, GAC.pt(15, scale: s))
            .background {
                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.35, green: 0.68, blue: 0.98), GAC.primaryDeep],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: GAC.primary.opacity(0.32), radius: GAC.pt(7, scale: s), y: GAC.pt(3, scale: s))
            }
        }
        .buttonStyle(GACPressStyle())
    }

    private func saveLink(scale s: CGFloat) -> some View {
        Button {
            GAC.haptic()
            cognition.syncMonsterSOPToActionTab(monsterId: monsterId)
            onBack()
        } label: {
            HStack(spacing: GAC.pt(6, scale: s)) {
                Image(systemName: "tray.and.arrow.down.fill")
                    .font(GAC.font(14, scale: s, weight: .semibold))
                Text("保存到计划")
                    .font(GAC.font(15, scale: s, weight: .heavy))
            }
            .foregroundStyle(GAC.primary)
        }
        .buttonStyle(GACPressStyle())
        .frame(maxWidth: .infinity)
        .padding(.top, GAC.pt(4, scale: s))
        .padding(.bottom, GAC.pt(2, scale: s))
    }
}

#if DEBUG
#Preview("Generate Action Card") {
    InsightGenerateActionCardPage(
        scale: 1,
        cognition: CognitionViewModel(),
        monsterId: "preview",
        onBack: {}
    )
}
#endif
