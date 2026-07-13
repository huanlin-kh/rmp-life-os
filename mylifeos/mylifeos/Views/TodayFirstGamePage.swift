//
//  TodayFirstGamePage.swift
//  mylifeos
//
//  免费版「今日第一局」— 只读呈现 DTO 免费字段，促进行动发生。
//

import SwiftUI
import UIKit

private enum TFG {
    static let refW: CGFloat = 473
    static let pageBg = "894"
    static let mascotArt = "7c5"

    static let ink = Color(red: 0.12, green: 0.14, blue: 0.18)
    static let inkSoft = Color(red: 0.45, green: 0.48, blue: 0.52)
    static let heroTitle = Color.white
    static let cardFill = Color.white
    static let accent = Color(red: 0.13, green: 0.45, blue: 0.92)
    static let accentLight = Color(red: 0.30, green: 0.57, blue: 0.97)
    static let backCircle = Color.black.opacity(0.28)
    static let highlightFill = Color(red: 0.92, green: 0.97, blue: 1.0)

    static let pageBgAspect: CGFloat = 1844.0 / 853.0
    static let pageBgOffsetY: CGFloat = -20

    static func s(_ width: CGFloat) -> CGFloat { max(width / refW, 0.82) }
    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }
}

private struct TFGPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.78), value: configuration.isPressed)
    }
}

struct TodayFirstGamePage: View {
    let presentation: BlueprintPresentationDTO
    let onBack: () -> Void
    let onStartAction: () -> Void
    var onUnlockPro: (() -> Void)?

    private var free: BlueprintPresentationDTO { presentation.freeTierSlice }

    var body: some View {
        let w = UIScreen.main.bounds.width
        let s = TFG.s(w)

        GeometryReader { geo in
            let safeTop = max(geo.safeAreaInsets.top, AppSafeAreaInset.keyWindowTop())
            let safeBottom = max(geo.safeAreaInsets.bottom, AppSafeAreaInset.keyWindowBottom())

            ZStack(alignment: .top) {
                fullPageBackground(width: geo.size.width, height: geo.size.height, scale: s)

                VStack(spacing: 0) {
                    topChrome(scale: s, safeTop: safeTop, width: geo.size.width)
                    heroSection(scale: s)

                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(spacing: TFG.pt(9, scale: s)) {
                            goalCard(scale: s, width: geo.size.width)
                            positionCard(scale: s, width: geo.size.width)
                            gapCard(scale: s, width: geo.size.width)
                            firstFlagCard(scale: s, width: geo.size.width)
                            if onUnlockPro != nil {
                                unlockHintRow(scale: s, width: geo.size.width)
                            }
                        }
                        .padding(.horizontal, TFG.pt(14, scale: s))
                        .padding(.top, TFG.pt(5, scale: s))
                        .padding(.bottom, TFG.pt(6, scale: s))
                    }

                    bottomActionBar(scale: s, safeBottom: safeBottom, width: geo.size.width)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea(.container, edges: [.top, .bottom])
    }

    // MARK: - Sections

    private func goalCard(scale s: CGFloat, width: CGFloat) -> some View {
        actionCard(scale: s, width: width, title: "目标") {
            labeledBlock(label: "你正在推进", value: free.goalResult, scale: s)
        }
    }

    private func positionCard(scale s: CGFloat, width: CGFloat) -> some View {
        actionCard(scale: s, width: width, title: "当前位置") {
            labeledBlock(label: "AI判断你现在处于", value: free.currentPosition, scale: s)
            labeledBlock(label: "原因", value: free.positionReason, scale: s)
        }
    }

    private func gapCard(scale s: CGFloat, width: CGFloat) -> some View {
        actionCard(scale: s, width: width, title: "当前缺口") {
            labeledBlock(label: "你现在最缺的是", value: free.currentGap, scale: s)
        }
    }

    private func firstFlagCard(scale s: CGFloat, width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TFG.pt(8, scale: s)) {
            sectionTitle("今日第一旗", scale: s)
            labeledBlock(label: "今天只做这一步", value: free.firstFlag, scale: s)
            labeledBlock(label: "为什么做", value: free.causalReason, scale: s)
            labeledBlock(label: "完成后获得", value: free.newEvidenceAfterDone, scale: s)
        }
        .padding(.horizontal, TFG.pt(13, scale: s))
        .padding(.vertical, TFG.pt(12, scale: s))
        .frame(maxWidth: width - TFG.pt(28, scale: s), alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: TFG.pt(16, scale: s), style: .continuous)
                .fill(TFG.highlightFill)
                .overlay(
                    RoundedRectangle(cornerRadius: TFG.pt(16, scale: s), style: .continuous)
                        .stroke(TFG.accent.opacity(0.35), lineWidth: 1)
                )
        )
    }

    private func unlockHintRow(scale s: CGFloat, width: CGFloat) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            onUnlockPro?()
        } label: {
            HStack(spacing: TFG.pt(8, scale: s)) {
                Image(systemName: "map.fill")
                    .font(.system(size: TFG.pt(14, scale: s), weight: .semibold))
                    .foregroundStyle(Color(red: 0.92, green: 0.58, blue: 0.12))
                VStack(alignment: .leading, spacing: TFG.pt(2, scale: s)) {
                    Text("想看完整证据地图？")
                        .font(.system(size: TFG.pt(13, scale: s), weight: .heavy))
                        .foregroundStyle(TFG.ink)
                    Text("开通 Pro 解锁阶段地图、风险预测与路线调整")
                        .font(.system(size: TFG.pt(11, scale: s), weight: .medium))
                        .foregroundStyle(TFG.inkSoft)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: TFG.pt(12, scale: s), weight: .bold))
                    .foregroundStyle(TFG.inkSoft)
            }
            .padding(.horizontal, TFG.pt(13, scale: s))
            .padding(.vertical, TFG.pt(11, scale: s))
            .frame(maxWidth: width - TFG.pt(28, scale: s), alignment: .leading)
            .background(whiteCardBackground(scale: s))
        }
        .buttonStyle(TFGPressStyle())
    }

    // MARK: - Chrome

    private func topChrome(scale s: CGFloat, safeTop: CGFloat, width: CGFloat) -> some View {
        HStack {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: TFG.pt(16, scale: s), weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: TFG.pt(36, scale: s), height: TFG.pt(36, scale: s))
                    .background(Circle().fill(TFG.backCircle))
            }
            .buttonStyle(.plain)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, TFG.pt(14, scale: s))
        .padding(.top, safeTop + TFG.pt(2, scale: s))
        .frame(width: width)
    }

    private func heroSection(scale s: CGFloat) -> some View {
        Text("今日第一局")
            .font(.system(size: TFG.pt(31, scale: s), weight: .heavy))
            .foregroundStyle(TFG.heroTitle)
            .shadow(color: .black.opacity(0.18), radius: TFG.pt(4, scale: s), y: TFG.pt(2, scale: s))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, TFG.pt(14, scale: s))
            .padding(.top, TFG.pt(4, scale: s))
            .padding(.bottom, TFG.pt(6, scale: s))
    }

    private func bottomActionBar(scale s: CGFloat, safeBottom: CGFloat, width: CGFloat) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.9)
            onStartAction()
        } label: {
            HStack(spacing: TFG.pt(8, scale: s)) {
                Image(systemName: "play.fill")
                    .font(.system(size: TFG.pt(18, scale: s), weight: .semibold))
                Text("开始15分钟行动")
                    .font(.system(size: TFG.pt(18, scale: s), weight: .heavy))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: TFG.pt(56, scale: s))
            .background(
                RoundedRectangle(cornerRadius: TFG.pt(16, scale: s), style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [TFG.accentLight, TFG.accent],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .shadow(color: TFG.accent.opacity(0.32), radius: TFG.pt(8, scale: s), y: TFG.pt(4, scale: s))
        }
        .buttonStyle(TFGPressStyle())
        .padding(.horizontal, TFG.pt(14, scale: s))
        .padding(.bottom, max(safeBottom + TFG.pt(5, scale: s), TFG.pt(12, scale: s)))
        .frame(width: width)
    }

    // MARK: - Shared

    private func actionCard<Content: View>(
        scale s: CGFloat,
        width: CGFloat,
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: TFG.pt(8, scale: s)) {
            sectionTitle(title, scale: s)
            content()
        }
        .padding(.horizontal, TFG.pt(13, scale: s))
        .padding(.vertical, TFG.pt(12, scale: s))
        .frame(maxWidth: width - TFG.pt(28, scale: s), alignment: .leading)
        .background(whiteCardBackground(scale: s))
    }

    private func sectionTitle(_ text: String, scale s: CGFloat) -> some View {
        Text(text)
            .font(.system(size: TFG.pt(17, scale: s), weight: .heavy))
            .foregroundStyle(TFG.ink)
    }

    private func labeledBlock(label: String, value: String, scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TFG.pt(2, scale: s)) {
            Text(label)
                .font(.system(size: TFG.pt(11, scale: s), weight: .bold))
                .foregroundStyle(TFG.inkSoft)
            Text(value)
                .font(.system(size: TFG.pt(13, scale: s), weight: .medium))
                .foregroundStyle(TFG.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func whiteCardBackground(scale s: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: TFG.pt(16, scale: s), style: .continuous)
            .fill(TFG.cardFill)
            .shadow(color: .black.opacity(0.06), radius: TFG.pt(8, scale: s), y: TFG.pt(3, scale: s))
    }

    private func fullPageBackground(width: CGFloat, height: CGFloat, scale s: CGFloat) -> some View {
        let imageH = width * TFG.pageBgAspect
        let offsetY = TFG.pt(TFG.pageBgOffsetY, scale: s)
        let fillH = max(imageH, height + TFG.pt(48, scale: s))
        return Group {
            if UIImage(named: TFG.pageBg) != nil {
                Image(TFG.pageBg)
                    .renderingMode(.original)
                    .interpolation(.high)
                    .resizable()
                    .scaledToFill()
                    .frame(width: width, height: fillH)
                    .offset(y: offsetY)
            } else {
                LinearGradient(
                    colors: [
                        Color(red: 0.38, green: 0.78, blue: 0.98),
                        Color(red: 0.96, green: 0.88, blue: 0.62),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
        .frame(width: width, height: height, alignment: .top)
        .clipped()
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

#if DEBUG
#Preview("今日第一局") {
    TodayFirstGamePage(
        presentation: BlueprintPresentationDTO(
            goalResult: "通过自媒体获得稳定副业收入",
            verificationGoal: "90天获得10位付费用户",
            currentPosition: "需求验证阶段",
            positionReason: "还没有真实付费用户",
            currentGap: "付费意愿验证",
            evidenceStages: ["需求验证", "付费验证"],
            currentEvidenceGate: "关卡1：首单验证",
            keySteps: ["发出测试报价", "记录反馈"],
            firstFlag: "向3位潜在用户发出测试报价",
            causalReason: "当前最缺付费意愿证据",
            newEvidenceAfterDone: "至少1条明确报价反馈",
            riskPrediction: "害怕收费导致一直免费试用",
            routeAdjustment: "如果本轮失败：缩小报价范围"
        ),
        onBack: {},
        onStartAction: {},
        onUnlockPro: {}
    )
}
#endif
