//
//  TerritoryPlanningBlueprintGeneratingPage.swift
//  mylifeos
//
//  蓝图 · 领地规划 — 正在生成领地蓝图（设计稿 473pt；底图 d6d）
//

import SwiftUI
import UIKit

// MARK: - Tokens

private enum TPBG {
    static let refW: CGFloat = 473
    static let pageBg = "d6d"

    static let heroTitle = Color.white
    static let bubbleFill = Color(red: 1.0, green: 0.98, blue: 0.93)
    static let bubbleInk = Color(red: 0.20, green: 0.16, blue: 0.14)
    static let checklistFill = Color.black.opacity(0.50)
    static let checklistBorder = Color.white.opacity(0.30)
    static let checklistInk = Color.white.opacity(0.96)
    static let checkGreen = Color(red: 0.24, green: 0.88, blue: 0.42)
    static let checkPending = Color.white.opacity(0.28)
    static let progressTrack = Color.white.opacity(0.28)
    static let progressFill = Color(red: 0.24, green: 0.88, blue: 0.42)
    static let primaryPurple = Color(red: 0.52, green: 0.28, blue: 0.90)
    static let primaryPurpleDark = Color(red: 0.42, green: 0.20, blue: 0.78)
    static let primaryDisabled = Color(red: 0.72, green: 0.78, blue: 0.86)
    /// 海底延展色（与 d6d 底图海面一致，避免底部露草色/透明）
    static let oceanDeep = Color(red: 0.10, green: 0.38, blue: 0.72)
    static let oceanMid = Color(red: 0.22, green: 0.58, blue: 0.82)
    static let pageBgAspect: CGFloat = 1844.0 / 853.0
    /// 略上移底图，底部只保留海面区域
    static let pageBgOffsetY: CGFloat = -52

    /// 清单面板中心（下移，避开岛屿城堡）
    static let checklistCenterYRatio: CGFloat = 0.70
    /// 主标题字号 / 下移（相对 safeTop）
    static let heroTitleFont: CGFloat = 28
    static let heroSparkleSize: CGFloat = 20
    static let heroTitleTopOffset: CGFloat = 44
    /// 顶部提示气泡最大宽度（屏宽比例）
    static let messageBubbleWidthRatio: CGFloat = 0.62
    /// 底部主按钮上移（设计 pt，叠加 safeBottom）
    static let buttonBottomLift: CGFloat = 38

    static let stepInterval: TimeInterval = 0.06
    static let steps: [String] = [
        "分析你的目标",
        "评估你的现状",
        "规划最佳路线",
        "生成阶段关卡",
        "设计关键动作",
    ]

    static func s(_ width: CGFloat) -> CGFloat { max(width / refW, 0.82) }
    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }
}

private struct TPBGPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.78), value: configuration.isPressed)
    }
}

// MARK: - Page

struct TerritoryPlanningBlueprintGeneratingPage: View {
    @Environment(\.applicationIntent) private var applicationIntent
    let onGenerate: () async throws -> BlueprintPlanGenerationResult
    let onContinue: (TerritoryPlanningBlueprintPreview, String?) -> Void

    @State private var revealedStepCount = 0
    @State private var isGenerationComplete = false
    @State private var isGeneratingBlueprintPlan = false
    @State private var generationError: String?
    @State private var didAutoContinue = false
    @State private var generatedResult: BlueprintPlanGenerationResult?

    private var generationProgress: CGFloat {
        guard !TPBG.steps.isEmpty else { return 0 }
        if isGenerationComplete { return 1 }
        return CGFloat(revealedStepCount) / CGFloat(TPBG.steps.count)
    }

    var body: some View {
        let w = UIScreen.main.bounds.width
        let s = TPBG.s(w)

        GeometryReader { geo in
            let safeTop = max(geo.safeAreaInsets.top, AppSafeAreaInset.keyWindowTop())
            let safeBottom = max(geo.safeAreaInsets.bottom, AppSafeAreaInset.keyWindowBottom())
            let checklistCenterY = geo.size.height * TPBG.checklistCenterYRatio

            ZStack(alignment: .top) {
                fullPageBackground(
                    width: geo.size.width,
                    height: geo.size.height + safeBottom,
                    scale: s
                )

                VStack(spacing: 0) {
                    titleRow(scale: s, safeTop: safeTop)
                    Spacer(minLength: 0)
                }

                VStack(spacing: TPBG.pt(10, scale: s)) {
                    messageBubble(scale: s, width: geo.size.width)
                    generationProgressBar(scale: s, width: geo.size.width)
                    checklistPanel(scale: s, width: geo.size.width)
                }
                .padding(.horizontal, TPBG.pt(22, scale: s))
                .position(x: geo.size.width / 2, y: checklistCenterY)

                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    generateBlueprintButton(scale: s, safeBottom: safeBottom, width: geo.size.width)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .background(TPBG.oceanDeep.ignoresSafeArea())
        .ignoresSafeArea(.container, edges: [.top, .bottom])
        .onAppear {
            startGenerationSequence()
            Task { await generateBlueprintIfNeeded() }
        }
        .alert("生成蓝图规划失败", isPresented: Binding(
            get: { generationError != nil },
            set: { if !$0 { generationError = nil } }
        )) {
            Button("知道了", role: .cancel) {
                generationError = nil
            }
        } message: {
            Text(generationError ?? "")
        }
    }

    // MARK: Sequence

    private func startGenerationSequence() {
        revealedStepCount = 0
        isGenerationComplete = false
        runStepReveal(from: 0)
    }

    private func runStepReveal(from index: Int) {
        guard index < TPBG.steps.count else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) {
                    isGenerationComplete = true
                }
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + TPBG.stepInterval) {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                revealedStepCount = index + 1
            }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            runStepReveal(from: index + 1)
        }
    }

    // MARK: Background

    private func fullPageBackground(width: CGFloat, height: CGFloat, scale s: CGFloat) -> some View {
        let imageH = width * TPBG.pageBgAspect
        let offsetY = TPBG.pt(TPBG.pageBgOffsetY, scale: s)
        return ZStack(alignment: .top) {
            LinearGradient(
                colors: [TPBG.oceanMid, TPBG.oceanDeep],
                startPoint: .top,
                endPoint: .bottom
            )

            if UIImage(named: TPBG.pageBg) != nil {
                Image(TPBG.pageBg)
                    .renderingMode(.original)
                    .interpolation(.high)
                    .resizable()
                    .scaledToFill()
                    .frame(width: width, height: max(imageH, height + TPBG.pt(40, scale: s)))
                    .offset(y: offsetY)
            }
        }
        .frame(width: width, height: height, alignment: .top)
        .clipped()
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    // MARK: Top

    private func titleRow(scale s: CGFloat, safeTop: CGFloat) -> some View {
        HStack(spacing: TPBG.pt(8, scale: s)) {
            Image(systemName: "sparkles")
                .font(.system(size: TPBG.pt(TPBG.heroSparkleSize, scale: s), weight: .semibold))
                .foregroundStyle(TPBG.heroTitle)
            Text("正在生成你的领地蓝图")
                .font(.system(size: TPBG.pt(TPBG.heroTitleFont, scale: s), weight: .heavy))
                .foregroundStyle(TPBG.heroTitle)
        }
        .shadow(color: .black.opacity(0.22), radius: TPBG.pt(4, scale: s), y: TPBG.pt(2, scale: s))
        .padding(.top, safeTop + TPBG.pt(TPBG.heroTitleTopOffset, scale: s))
        .frame(maxWidth: .infinity)
    }

    private func messageBubble(scale s: CGFloat, width: CGFloat) -> some View {
        let bubbleW = width * TPBG.messageBubbleWidthRatio
        return VStack(alignment: .leading, spacing: TPBG.pt(4, scale: s)) {
            Text("正在为你生成专属领地蓝图...")
                .font(.system(size: TPBG.pt(14, scale: s), weight: .semibold))
                .foregroundStyle(TPBG.bubbleInk)
            Text("最多 5 秒，马上就好")
                .font(.system(size: TPBG.pt(13, scale: s), weight: .medium))
                .foregroundStyle(TPBG.bubbleInk.opacity(0.88))
        }
        .padding(.horizontal, TPBG.pt(14, scale: s))
        .padding(.vertical, TPBG.pt(12, scale: s))
        .frame(width: bubbleW, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: TPBG.pt(14, scale: s), style: .continuous)
                .fill(TPBG.bubbleFill)
                .shadow(color: .black.opacity(0.12), radius: TPBG.pt(8, scale: s), y: TPBG.pt(3, scale: s))
        )
        .frame(maxWidth: .infinity, alignment: .center)
    }

    // MARK: Progress

    private func generationProgressBar(scale s: CGFloat, width: CGFloat) -> some View {
        let barW = width - TPBG.pt(44, scale: s)
        return VStack(alignment: .leading, spacing: TPBG.pt(6, scale: s)) {
            HStack {
                Text(isGenerationComplete ? "蓝图生成完成，即将进入规划页…" : "正在生成蓝图…")
                    .font(.system(size: TPBG.pt(13, scale: s), weight: .bold))
                    .foregroundStyle(TPBG.checklistInk)
                Spacer(minLength: 0)
                Text("\(Int(generationProgress * 100))%")
                    .font(.system(size: TPBG.pt(12, scale: s), weight: .heavy))
                    .foregroundStyle(TPBG.progressFill)
            }

            GeometryReader { barGeo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(TPBG.progressTrack)
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [TPBG.progressFill, TPBG.progressFill.opacity(0.85)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(TPBG.pt(4, scale: s), barGeo.size.width * generationProgress))
                }
            }
            .frame(width: barW, height: TPBG.pt(8, scale: s))
        }
        .padding(.horizontal, TPBG.pt(14, scale: s))
        .padding(.vertical, TPBG.pt(10, scale: s))
        .frame(width: barW)
        .background(
            RoundedRectangle(cornerRadius: TPBG.pt(12, scale: s), style: .continuous)
                .fill(TPBG.checklistFill)
        )
        .overlay(
            RoundedRectangle(cornerRadius: TPBG.pt(12, scale: s), style: .continuous)
                .stroke(TPBG.checklistBorder, lineWidth: 1)
        )
    }

    // MARK: Checklist

    private func checklistPanel(scale s: CGFloat, width: CGFloat) -> some View {
        let panelR = TPBG.pt(14, scale: s)
        let panelW = width - TPBG.pt(44, scale: s)
        return VStack(alignment: .leading, spacing: TPBG.pt(10, scale: s)) {
            ForEach(Array(TPBG.steps.enumerated()), id: \.offset) { index, label in
                checklistRow(scale: s, label: label, checked: index < revealedStepCount)
            }
        }
        .padding(.horizontal, TPBG.pt(14, scale: s))
        .padding(.vertical, TPBG.pt(14, scale: s))
        .frame(width: panelW, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: panelR, style: .continuous)
                .fill(TPBG.checklistFill)
        )
        .overlay(
            RoundedRectangle(cornerRadius: panelR, style: .continuous)
                .stroke(TPBG.checklistBorder, lineWidth: 1)
        )
    }

    private func checklistRow(scale s: CGFloat, label: String, checked: Bool) -> some View {
        HStack(spacing: TPBG.pt(10, scale: s)) {
            ZStack {
                Circle()
                    .fill(checked ? TPBG.checkGreen : TPBG.checkPending)
                    .frame(width: TPBG.pt(20, scale: s), height: TPBG.pt(20, scale: s))
                if checked {
                    Image(systemName: "checkmark")
                        .font(.system(size: TPBG.pt(11, scale: s), weight: .bold))
                        .foregroundStyle(.white)
                }
            }
            Text(label)
                .font(.system(size: TPBG.pt(14, scale: s), weight: .semibold))
                .foregroundStyle(TPBG.checklistInk.opacity(checked ? 1 : 0.72))
            Spacer(minLength: 0)
        }
    }

    // MARK: Footer

    private var isReadyToContinue: Bool {
        isGenerationComplete && generatedResult != nil && generationError == nil
    }

    private func generateBlueprintButton(scale s: CGFloat, safeBottom: CGFloat, width: CGFloat) -> some View {
        Button {
            guard !isGeneratingBlueprintPlan else { return }
            UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.9)
            if let generatedResult {
                finishWithResult(generatedResult)
            } else {
                Task { await generateBlueprintIfNeeded(force: true) }
            }
        } label: {
            HStack(spacing: TPBG.pt(8, scale: s)) {
                if isGeneratingBlueprintPlan {
                    ProgressView()
                        .tint(.white)
                }
                Text(buttonTitle)
                    .font(.system(size: TPBG.pt(16, scale: s), weight: .heavy))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: TPBG.pt(50, scale: s))
            .background(
                RoundedRectangle(cornerRadius: TPBG.pt(14, scale: s), style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.62, green: 0.38, blue: 0.96), TPBG.primaryPurple],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .shadow(color: TPBG.primaryPurple.opacity(0.32), radius: TPBG.pt(8, scale: s), y: TPBG.pt(4, scale: s))
        }
        .buttonStyle(TPBGPressStyle())
        .disabled(!isReadyToContinue && (isGeneratingBlueprintPlan || generationError == nil))
        .opacity(isReadyToContinue || isGeneratingBlueprintPlan || generationError != nil ? 1 : 0.72)
        .padding(.horizontal, TPBG.pt(16, scale: s))
        .padding(.bottom, max(safeBottom + TPBG.pt(TPBG.buttonBottomLift, scale: s), TPBG.pt(48, scale: s)))
        .frame(width: width)
    }

    private var buttonTitle: String {
        if isGeneratingBlueprintPlan { return "正在生成蓝图…" }
        if generationError != nil { return "重新生成蓝图" }
        if isReadyToContinue { return "查看蓝图规划" }
        return "正在生成蓝图…"
    }

    @MainActor
    private func generateBlueprintIfNeeded(force: Bool = false) async {
        if didAutoContinue, !force { return }
        if generatedResult != nil, !force { return }
        guard !isGeneratingBlueprintPlan else { return }

        isGeneratingBlueprintPlan = true
        generationError = nil
        defer { isGeneratingBlueprintPlan = false }

        do {
            let result = try await onGenerate()
            generatedResult = result
        } catch {
            generationError = applicationIntent.safeErrorMessage(for: error)
            markGenerationComplete()
        }
    }

    @MainActor
    private func finishWithResult(_ result: BlueprintPlanGenerationResult) {
        guard !didAutoContinue else { return }
        didAutoContinue = true
        markGenerationComplete()
        let generatedPreview = TerritoryPlanningBlueprintPreview.from(plan: result.plan)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        onContinue(generatedPreview, result.rawJSON)
    }

    @MainActor
    private func markGenerationComplete() {
        withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
            revealedStepCount = TPBG.steps.count
            isGenerationComplete = true
        }
    }
}

#if DEBUG
#Preview("正在生成领地蓝图") {
    TerritoryPlanningBlueprintGeneratingPage(
        onGenerate: {
            BlueprintPlanGenerationResult(
                plan: BlueprintPlanPayload(
                    territory: .init(
                        name: "身材管理",
                        finalGoal: "3 个月减脂 8 斤",
                        currentPosition: "刚开始",
                        mainObstacle: "容易分心",
                        dailyTime: "每天 30 分钟",
                        summary: "预览蓝图",
                        currentStageName: "阶段一",
                        nextStep: "完成第一旗"
                    ),
                    stages: [],
                    todayFirstFlag: .init(
                        title: "第一旗",
                        why: "立即启动",
                        steps: ["开始 10 分钟"],
                        estimatedMinutes: 10,
                        doneStandard: "完成一次记录",
                        sourceLevelId: "level-1",
                        sourceActionId: "action-1"
                    )
                ),
                rawJSON: "{}"
            )
        },
        onContinue: { _, _ in }
    )
}
#endif
