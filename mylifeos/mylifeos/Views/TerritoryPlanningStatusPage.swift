//
//  TerritoryPlanningStatusPage.swift
//  mylifeos
//
//  蓝图 · 领地规划 3/5 了解现状（设计稿 473pt；全屏底图 0a34，与设定终点页同系）
//

import SwiftUI
import UIKit

// MARK: - Tokens

private enum TPSP {
    static let refW: CGFloat = 473
    static let pageBg = "0a34"
    static let mascot = "50d1"

    static let progressGreen = Color(red: 0.24, green: 0.88, blue: 0.42)
    static let progressMuted = Color.white.opacity(0.38)
    static let heroTitle = Color.white
    static let heroSub = Color.white.opacity(0.88)
    static let cardInk = Color(red: 0.12, green: 0.14, blue: 0.18)
    static let cardSub = Color(red: 0.45, green: 0.48, blue: 0.52)
    static let cardFill = Color.white
    static let panelFill = Color(red: 0.99, green: 0.99, blue: 1.0)
    static let fieldFill = Color(red: 0.97, green: 0.98, blue: 1.0)
    static let accent = Color(red: 0.13, green: 0.45, blue: 0.92)
    static let accentDisabled = Color(red: 0.72, green: 0.78, blue: 0.86)
    static let tipFill = Color.black.opacity(0.42)

    static let heroTitleBelowProgress: CGFloat = 18
    static let mountainRevealMin: CGFloat = 220
    static let pageBgOffsetY: CGFloat = -48
    static let mascotSize: CGFloat = 68
    static let fieldLimit = 120

    static func s(_ width: CGFloat) -> CGFloat { max(width / refW, 0.82) }
    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }
}

private struct TPSPPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.78), value: configuration.isPressed)
    }
}

// MARK: - Page

struct TerritoryPlanningStatusPage: View {
    let territoryName: String
    let endpoint: String
    @Binding var draft: TerritoryPlanningDraft
    var currentStep: Int = 6
    var totalSteps: Int = 6
    let onBack: () -> Void
    let onConfirm: () -> Void

    @FocusState private var focusedField: Field?

    private enum Field: Hashable {
        case current, past, obstacle
    }

    var body: some View {
        let w = UIScreen.main.bounds.width
        let s = TPSP.s(w)

        GeometryReader { geo in
            let safeTop = geo.safeAreaInsets.top
            let safeBottom = geo.safeAreaInsets.bottom
            let mountainH = max(TPSP.pt(TPSP.mountainRevealMin, scale: s), geo.size.height * 0.28)
            let footerH = TPSP.pt(118, scale: s) + safeBottom

            ZStack(alignment: .top) {
                planningBackground(width: geo.size.width, height: geo.size.height, scale: s)

                VStack(spacing: 0) {
                    topChrome(scale: s, safeTop: safeTop, width: geo.size.width, stepTitle: "了解现状")
                    heroHeadline(scale: s, width: geo.size.width, endpoint: endpoint)

                    Color.clear
                        .frame(height: mountainH)
                        .allowsHitTesting(false)

                    VStack(spacing: TPSP.pt(10, scale: s)) {
                        ScrollView(.vertical, showsIndicators: false) {
                            VStack(spacing: TPSP.pt(10, scale: s)) {
                                formCard(
                                    scale: s,
                                    index: 1,
                                    prompt: "你现在做到哪一步了？",
                                    placeholder: "例如：已有产品原型，还没上架",
                                    text: $draft.currentProgress,
                                    field: .current
                                )
                                formCard(
                                    scale: s,
                                    index: 2,
                                    prompt: "过去通常在哪一步放弃？",
                                    placeholder: "例如：坚持两周后就没反馈了",
                                    text: $draft.pastFailure,
                                    field: .past
                                )
                                formCard(
                                    scale: s,
                                    index: 3,
                                    prompt: "当前最大阻碍是什么？",
                                    placeholder: "例如：任务太大、不知道下一步",
                                    text: $draft.biggestObstacle,
                                    field: .obstacle
                                )
                            }
                        }
                        .frame(maxHeight: max(TPSP.pt(320, scale: s), geo.size.height - mountainH - footerH - TPSP.pt(210, scale: s)))

                        tipBar(scale: s)
                        confirmButton(scale: s)
                    }
                    .padding(.horizontal, TPSP.pt(14, scale: s))
                    .padding(.bottom, max(safeBottom, TPSP.pt(8, scale: s)) + TPSP.pt(6, scale: s))
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea(.container, edges: [.top, .bottom])
        .onAppear {
            if draft.territoryName.isEmpty { draft.territoryName = territoryName }
            if draft.endpoint.isEmpty { draft.endpoint = endpoint }
        }
    }

    // MARK: Background

    private func planningBackground(width: CGFloat, height: CGFloat, scale s: CGFloat) -> some View {
        let offsetY = TPSP.pt(TPSP.pageBgOffsetY, scale: s)
        return Group {
            if UIImage(named: TPSP.pageBg) != nil {
                Image(TPSP.pageBg)
                    .renderingMode(.original)
                    .interpolation(.high)
                    .resizable()
                    .scaledToFill()
                    .frame(width: width, height: width * (1844.0 / 853.0))
                    .offset(y: offsetY)
            } else {
                LinearGradient(
                    colors: [
                        Color(red: 0.42, green: 0.76, blue: 0.98),
                        Color(red: 0.22, green: 0.58, blue: 0.42)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
        .frame(width: width, height: height)
        .clipped()
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    // MARK: Chrome

    private func topChrome(scale s: CGFloat, safeTop: CGFloat, width: CGFloat, stepTitle: String) -> some View {
        HStack(alignment: .center, spacing: TPSP.pt(8, scale: s)) {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: TPSP.pt(16, scale: s), weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: TPSP.pt(36, scale: s), height: TPSP.pt(36, scale: s))
                    .background(Circle().fill(Color.black.opacity(0.28)))
            }
            .buttonStyle(.plain)

            VStack(spacing: TPSP.pt(6, scale: s)) {
                Text("\(currentStep)/\(totalSteps) \(stepTitle)")
                    .font(.system(size: TPSP.pt(15, scale: s), weight: .semibold))
                    .foregroundStyle(.white)
                segmentedProgress(scale: s)
            }
            .frame(maxWidth: .infinity)

            Color.clear.frame(width: TPSP.pt(36, scale: s), height: TPSP.pt(36, scale: s))
        }
        .padding(.horizontal, TPSP.pt(14, scale: s))
        .padding(.top, safeTop + TPSP.pt(2, scale: s))
        .frame(width: width)
    }

    private func segmentedProgress(scale s: CGFloat) -> some View {
        HStack(spacing: 0) {
            ForEach(1 ... totalSteps, id: \.self) { step in
                HStack(spacing: 0) {
                    Circle()
                        .fill(step <= currentStep ? TPSP.progressGreen : TPSP.progressMuted)
                        .frame(
                            width: TPSP.pt(step == currentStep ? 8 : 6, scale: s),
                            height: TPSP.pt(step == currentStep ? 8 : 6, scale: s)
                        )
                    if step < totalSteps {
                        Rectangle()
                            .fill(step < currentStep ? TPSP.progressGreen : Color.white.opacity(0.28))
                            .frame(width: TPSP.pt(14, scale: s), height: TPSP.pt(2, scale: s))
                    }
                }
            }
        }
    }

    private func heroHeadline(scale s: CGFloat, width: CGFloat, endpoint: String) -> some View {
        VStack(alignment: .leading, spacing: TPSP.pt(6, scale: s)) {
            Text("你现在站在哪？")
                .font(.system(size: TPSP.pt(24, scale: s), weight: .heavy))
                .foregroundStyle(TPSP.heroTitle)
            Text("终点：\(endpoint)")
                .font(.system(size: TPSP.pt(13, scale: s), weight: .semibold))
                .foregroundStyle(TPSP.heroSub)
                .lineLimit(2)
            Text("如实填写，AI 才能判断从哪一关开始")
                .font(.system(size: TPSP.pt(13, scale: s), weight: .semibold))
                .foregroundStyle(TPSP.heroSub)

            HStack(alignment: .bottom, spacing: TPSP.pt(8, scale: s)) {
                mascotBubble(scale: s)
                Spacer(minLength: 0)
            }
            .padding(.top, TPSP.pt(2, scale: s))
        }
        .padding(.horizontal, TPSP.pt(14, scale: s))
        .padding(.top, TPSP.pt(TPSP.heroTitleBelowProgress, scale: s))
        .padding(.bottom, TPSP.pt(6, scale: s))
        .frame(width: width, alignment: .leading)
    }

    private func mascotBubble(scale s: CGFloat) -> some View {
        let side = TPSP.pt(TPSP.mascotSize, scale: s)
        return HStack(alignment: .bottom, spacing: TPSP.pt(8, scale: s)) {
            Group {
                if UIImage(named: TPSP.mascot) != nil {
                    Image(TPSP.mascot)
                        .resizable()
                        .scaledToFit()
                } else {
                    Image(systemName: "cloud.fill")
                        .font(.system(size: TPSP.pt(48, scale: s)))
                        .foregroundStyle(.white.opacity(0.9))
                }
            }
            .frame(width: side, height: side)

            Text("指挥官，让我先摸清你的起点～")
                .font(.system(size: TPSP.pt(13, scale: s), weight: .semibold))
                .foregroundStyle(TPSP.cardInk)
                .padding(.horizontal, TPSP.pt(10, scale: s))
                .padding(.vertical, TPSP.pt(9, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: TPSP.pt(12, scale: s), style: .continuous)
                        .fill(Color.white)
                )
        }
    }

    // MARK: Form

    private func formCard(
        scale s: CGFloat,
        index: Int,
        prompt: String,
        placeholder: String,
        text: Binding<String>,
        field: Field
    ) -> some View {
        VStack(alignment: .leading, spacing: TPSP.pt(8, scale: s)) {
            HStack(spacing: TPSP.pt(6, scale: s)) {
                Text("\(index)")
                    .font(.system(size: TPSP.pt(12, scale: s), weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(width: TPSP.pt(22, scale: s), height: TPSP.pt(22, scale: s))
                    .background(Circle().fill(TPSP.accent))
                Text(prompt)
                    .font(.system(size: TPSP.pt(14, scale: s), weight: .heavy))
                    .foregroundStyle(TPSP.cardInk)
                    .fixedSize(horizontal: false, vertical: true)
            }

            TextField(
                "",
                text: text,
                prompt: Text(placeholder).foregroundStyle(TPSP.cardSub.opacity(0.85)),
                axis: .vertical
            )
            .focused($focusedField, equals: field)
            .font(.system(size: TPSP.pt(14, scale: s), weight: .medium))
            .foregroundStyle(TPSP.cardInk)
            .lineLimit(2...4)
            .onChange(of: text.wrappedValue) { _, newValue in
                if newValue.count > TPSP.fieldLimit {
                    text.wrappedValue = String(newValue.prefix(TPSP.fieldLimit))
                }
            }
            .padding(TPSP.pt(12, scale: s))
            .background(
                RoundedRectangle(cornerRadius: TPSP.pt(12, scale: s), style: .continuous)
                    .fill(TPSP.fieldFill)
            )
        }
        .padding(TPSP.pt(12, scale: s))
        .background(
            RoundedRectangle(cornerRadius: TPSP.pt(16, scale: s), style: .continuous)
                .fill(TPSP.panelFill)
                .shadow(color: .black.opacity(0.06), radius: TPSP.pt(6, scale: s), y: TPSP.pt(2, scale: s))
        )
    }

    // MARK: Footer

    private func tipBar(scale s: CGFloat) -> some View {
        HStack(spacing: TPSP.pt(8, scale: s)) {
            Image(systemName: "lightbulb.fill")
                .font(.system(size: TPSP.pt(14, scale: s), weight: .semibold))
                .foregroundStyle(Color(red: 1.0, green: 0.92, blue: 0.45))
            Text("填写最低可稳定投入的时间，不要写理想状态哦")
                .font(.system(size: TPSP.pt(12, scale: s), weight: .semibold))
                .foregroundStyle(.white.opacity(0.95))
                .lineLimit(2)
                .minimumScaleFactor(0.85)
        }
        .padding(.horizontal, TPSP.pt(12, scale: s))
        .padding(.vertical, TPSP.pt(10, scale: s))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: TPSP.pt(12, scale: s), style: .continuous)
                .fill(TPSP.tipFill)
        )
    }

    private func confirmButton(scale s: CGFloat) -> some View {
        let enabled = draft.isStatusStepReady
        return Button {
            guard enabled else { return }
            UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.9)
            onConfirm()
        } label: {
            HStack(spacing: TPSP.pt(8, scale: s)) {
                Text("下一步，规划路线")
                    .font(.system(size: TPSP.pt(17, scale: s), weight: .heavy))
                Image(systemName: "chevron.right")
                    .font(.system(size: TPSP.pt(14, scale: s), weight: .bold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: TPSP.pt(52, scale: s))
            .background(
                RoundedRectangle(cornerRadius: TPSP.pt(16, scale: s), style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: enabled
                                ? [Color(red: 0.30, green: 0.57, blue: 0.97), TPSP.accent]
                                : [TPSP.accentDisabled, TPSP.accentDisabled],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
        }
        .buttonStyle(TPSPPressStyle())
        .disabled(!enabled)
    }
}

#if DEBUG
#Preview("了解现状 3/5") {
    TerritoryPlanningStatusPage(
        territoryName: "财富事业",
        endpoint: "完成 MVP 版本",
        draft: .constant(TerritoryPlanningDraft()),
        onBack: {},
        onConfirm: {}
    )
}
#endif
