//
//  SOPDetailView.swift
//  mylifeos
//
//  AI SOP 流程拆解主页面：治愈风幻想背景、横向进度、原子步骤列表，
//  双路径困难介入（Path A：SOP生成 / Path B：实时流式对话）。
//  数据源：GameState.currentTaskSOP（持久化）。
//

import SwiftUI
import UIKit
import Combine

// MARK: - Design palette

private enum P {
    static let blue     = Color(red: 74 / 255, green: 144 / 255, blue: 226 / 255)
    static let green    = Color(red: 82 / 255, green: 196 / 255, blue: 26 / 255)
    static let amber    = Color(red: 0.95, green: 0.62, blue: 0.14)
    static let grey     = Color(red: 0.60, green: 0.60, blue: 0.60)
    static let dark     = Color(red: 0.12, green: 0.20, blue: 0.30)
    static let sub      = Color(red: 0.34, green: 0.37, blue: 0.43)
    static let shadow   = Color.black.opacity(0.08)
    static let cardBg   = Color.white.opacity(0.96)
}

// MARK: - Public entry point

/// 主 SOP 展示页面：需外部传入 `taskName` 与 `GameState`，并提供
/// `onStartFocusTimer(stepContent:minutes:)` 联动回调接入专注计时器。
struct SOPDetailView: View {
    let taskName: String
    var rankTitle: String = "白银III"
    var onBack: () -> Void = {}
    /// 步骤「执行」按钮回调：(步骤内容, 预计分钟) → 联动计时器
    var onStartFocusTimer: (_ stepContent: String, _ minutes: Int) -> Void = { _, _ in }

    @EnvironmentObject private var gameState: GameState
    @Environment(\.applicationAI) private var aiService

    // UI state
    @State private var isGenerating = false
    @State private var showHelpRouter = false
    @State private var helpPath: HelpPath? = nil

    // Path B
    @State private var showChatSheet = false
    @State private var chatProblemInput = ""
    @State private var chatCommitted = false

    // Long-press assist
    @State private var longPressedStep: SOPStep? = nil
    @State private var longPressedStageIndex: Int = 0
    /// 为 true 时列表进入编辑模式，可拖动 ≣ 调整当前阶段内步骤顺序。
    @State private var sopStepsReorderMode = false

    private let s: CGFloat = 1

    private var sop: TaskSOP? { gameState.currentTaskSOP }
    private var taskId: String {
        let existing = gameState.currentActiveTask?.id.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !existing.isEmpty { return existing }
        return UUID().uuidString
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            FantasyBackgroundView()
            Rectangle()
                .fill(Color.white.opacity(0.18))
                .ignoresSafeArea()
            Rectangle()
                .fill(.ultraThinMaterial)
                .opacity(0.42)
                .ignoresSafeArea()
            mainScroll
            floatingHelpButton
        }
        // ── 路由选择 ──
        .confirmationDialog("AI 助手", isPresented: $showHelpRouter, titleVisibility: .visible) {
            Button("🔀  没思路，帮我拆解流程") { helpPath = .pathA }
            Button("💬  遇到具体难题，找 AI 聊") { helpPath = .pathB(step: longPressedStep) }
            Button("取消", role: .cancel) {}
        } message: {
            Text("选择你需要的帮助方式")
        }
        // ── Path A sheet ──
        .sheet(isPresented: Binding(
            get: { helpPath?.isA == true },
            set: { if !$0 { helpPath = nil } }
        )) {
            SOPGenerateSheet(
                taskName: taskName,
                aiService: aiService,
                isGenerating: $isGenerating,
                onGenerated: { sop in
                    gameState.currentTaskSOP = sop
                    helpPath = nil
                }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        // ── Path B sheet ──
        .sheet(isPresented: Binding(
            get: { helpPath?.isB == true },
            set: { if !$0 { helpPath = nil; chatCommitted = false; chatProblemInput = "" } }
        )) {
            SOPChatSheet(
                taskName: taskName,
                stageName: sop?.currentStageName ?? "",
                step: helpPath?.bStep,
                aiService: aiService,
                onResolved: { stepId in
                    guard var g = gameState.currentTaskSOP, let id = stepId else {
                        helpPath = nil
                        return
                    }
                    let idx = g.currentStageIndex
                    let src = g.stages.flatMap(\.steps).first(where: { $0.id == id })?.source
                    if src == .aiCoaching {
                        _ = gameState.awardCompetitiveScoreForCoachPatch(desiredGain: 2)
                    }
                    g.markStepDone(stageIndex: idx, stepId: id)
                    gameState.currentTaskSOP = g
                    helpPath = nil
                },
                onDismiss: {
                    helpPath = nil
                    chatProblemInput = ""
                    chatCommitted = false
                }
            )
            .environmentObject(gameState)
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .onChange(of: gameState.currentTaskSOP?.currentStageIndex) { _, _ in
            sopStepsReorderMode = false
        }
    }

    // MARK: - Main scroll

    private var mainScroll: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 20 * s) {
                topBar.padding(.top, AppSafeAreaInset.keyWindowTop() + 22)
                goalCard
                progressCard
                if isGenerating {
                    HealingLoadingCard(scale: s)
                } else if let sop {
                    stepsCard(sop: sop)
                } else {
                    emptyCard
                }
                startButton
                    .padding(.top, 10)
                    .opacity(sop != nil ? 1 : 0.3)
                    .disabled(sop == nil)
                deferButton
                    .padding(.top, 6)
                    .padding(.bottom, AppSafeAreaInset.keyWindowBottom() + 88)
            }
            .frame(maxWidth: 420)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 28 * s)
        }
    }

    // MARK: - Top bar

    private var topBar: some View {
        HStack {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .black))
                    .foregroundStyle(P.blue)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Color.white.opacity(0.95)))
                    .shadow(color: P.shadow, radius: 4, y: 2)
            }.buttonStyle(.plain)
            Spacer()
            VStack(spacing: 2) {
                Text("✦ SOP流程拆解 ✦")
                    .font(.system(size: 17, weight: .black))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.12), radius: 2, y: 1)
                if let taskName = sop?.taskName {
                    Text(taskName)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.85))
                }
            }
            Spacer()
            HStack(spacing: 4) {
                Image(systemName: "shield.fill").font(.system(size: 11, weight: .bold))
                Text(rankTitle).font(.system(size: 12, weight: .heavy))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(Capsule().fill(Color.white.opacity(0.22)).overlay(Capsule().stroke(Color.white.opacity(0.45), lineWidth: 1)))
        }
    }

    // MARK: - Goal summary card

    private var goalCard: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                goalIllustration.frame(width: 108, height: 108)
                VStack(alignment: .leading, spacing: 8) {
                    Text("当前目标")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(P.blue)
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Capsule().fill(Color(red: 0.90, green: 0.95, blue: 1.0)))
                    Text(sop?.taskName ?? taskName)
                        .font(.system(size: 22, weight: .black))
                        .foregroundStyle(P.dark)
                        .minimumScaleFactor(0.80).lineLimit(2)
                    Text(sop != nil ? sop!.currentStageName : "点击「AI 拆解」生成专属流程")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(P.sub)
                }
                Spacer(minLength: 0)
            }.padding(14)

            Rectangle().fill(Color.black.opacity(0.06)).frame(height: 1)

            HStack(spacing: 0) {
                metricBlock(icon: "clock.fill",
                            text: sop != nil ? "约\(sop!.totalEstimatedMinutes)分钟" : "—",
                            tint: P.blue)
                metricDiv
                metricBlock(icon: "bolt.fill",
                            text: sop != nil ? "消耗\(max(1, sop!.totalEstimatedMinutes / 5))" : "—",
                            tint: P.amber)
                metricDiv
                metricBlock(icon: "chart.line.uptrend.xyaxis",
                            text: sop != nil ? "+\(String(format: "%.1f", Double(sop!.globalCompletedCount) / max(1, Double(sop!.globalTotalCount)) * 2.4))%" : "—",
                            tint: P.green)
            }.padding(.vertical, 12)
        }
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous)
            .fill(P.cardBg).shadow(color: P.shadow, radius: 12, y: 5))
    }

    private var goalIllustration: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 0.93, green: 0.97, blue: 1.0), Color(red: 0.86, green: 0.93, blue: 0.99)], startPoint: .topLeading, endPoint: .bottomTrailing))
            VStack(spacing: 4) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color.white.opacity(0.95)).frame(width: 52, height: 62)
                        .shadow(color: .black.opacity(0.06), radius: 4, y: 2)
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(0 ..< 3, id: \.self) { i in
                            HStack(spacing: 4) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 11)).foregroundStyle(P.green.opacity(0.85))
                                RoundedRectangle(cornerRadius: 2).fill(Color(red: 0.85, green: 0.90, blue: 0.96))
                                    .frame(width: 22 - CGFloat(i) * 4, height: 5)
                            }
                        }
                    }
                }
                Image(systemName: "sparkles").font(.system(size: 14, weight: .bold)).foregroundStyle(P.blue.opacity(0.5)).offset(y: -4)
            }
        }
    }

    private func metricBlock(icon: String, text: String, tint: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon).font(.system(size: 15, weight: .bold)).foregroundStyle(tint)
            Text(text).font(.system(size: 13, weight: .bold)).foregroundStyle(Color(red: 0.22, green: 0.26, blue: 0.33))
        }.frame(maxWidth: .infinity)
    }

    private var metricDiv: some View {
        Rectangle().fill(Color.black.opacity(0.08)).frame(width: 1, height: 32)
    }

    // MARK: - Progress card

    private var progressCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("总流程进度")
                    .font(.system(size: 17, weight: .black))
                    .foregroundStyle(Color(red: 0.15, green: 0.28, blue: 0.43))
                Spacer()
                Text("\(gameState.currentTaskSOP?.globalCompletedCount ?? 0)/\(gameState.currentTaskSOP?.globalTotalCount ?? 0) 已完成")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(P.blue)
            }
            SOPPhaseProgressRow(
                labels: sop?.allPhaseLabels ?? ["阶段1", "阶段2", "阶段3"],
                currentIndex: sop?.currentStageIndex ?? 0,
                scale: s
            )
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(P.cardBg).shadow(color: P.shadow, radius: 12, y: 5))
    }

    // MARK: - Steps card

    private func stepsCard(sop: TaskSOP) -> some View {
        // 直接从 gameState 读取，绕过本地 sop 快照，确保 @Published 变化实时反映
        let liveSOP = gameState.currentTaskSOP ?? sop
        let doneCount = liveSOP.currentSteps.filter { $0.status == .done }.count
        let rowApprox: CGFloat = 96 * s
        let listH = max(rowApprox, CGFloat(liveSOP.currentSteps.count) * rowApprox + 8 * s)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("当前步骤：\(liveSOP.currentStageName)")
                        .font(.system(size: 17, weight: .black))
                        .foregroundStyle(Color(red: 0.14, green: 0.26, blue: 0.42))
                    Text(sopStepsReorderMode ? "拖动右侧 ≣ 调整顺序，最先做的排在最上" : "长按步骤可唤起 AI 助手")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(P.grey)
                }
                Spacer(minLength: 8)
                Button {
                    sopStepsReorderMode.toggle()
                } label: {
                    Text(sopStepsReorderMode ? "完成" : "调顺序")
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(Capsule().fill(sopStepsReorderMode ? P.green : P.blue))
                }
                .buttonStyle(.plain)
            }

            List {
                ForEach(Array(liveSOP.currentSteps.enumerated()), id: \.element.id) { idx, step in
                    SOPStepRow(
                        step: step,
                        index: idx + 1,
                        reorderMode: sopStepsReorderMode,
                        onExecute: {
                            gameState.activeStepPointer = (monsterID: taskName, stepID: step.id)
                            gameState.initiateSOPStepFocus(
                                stepID: step.id,
                                stageIndex: liveSOP.currentStageIndex,
                                title: step.content,
                                minutes: step.estimatedMinutes,
                                taskID: taskId
                            )
                            onStartFocusTimer(step.content, step.estimatedMinutes)
                        },
                        onLongPress: {
                            longPressedStep = step
                            longPressedStageIndex = sop.currentStageIndex
                            helpPath = nil
                            showHelpRouter = true
                        },
                        onTapDone: {
                            if step.status == .done { return }
                            if step.source == .aiCoaching {
                                _ = gameState.awardCompetitiveScoreForCoachPatch(desiredGain: 2)
                            }
                            guard var g = gameState.currentTaskSOP else { return }
                            g.markStepDone(stageIndex: liveSOP.currentStageIndex, stepId: step.id)
                            gameState.currentTaskSOP = g
                        }
                    )
                    .listRowInsets(EdgeInsets(top: 5 * s, leading: 0, bottom: 5 * s, trailing: 0))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }
                .onMove { from, to in
                    guard var g = gameState.currentTaskSOP else { return }
                    g.moveSteps(inStage: liveSOP.currentStageIndex, fromOffsets: from, toOffset: to)
                    gameState.currentTaskSOP = g
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .scrollDisabled(true)
            .environment(\.editMode, .constant(sopStepsReorderMode ? .active : .inactive))
            .frame(height: listH)

            HStack(spacing: 8) {
                Image(systemName: "chart.bar.fill").font(.system(size: 15, weight: .bold)).foregroundStyle(P.blue)
                Text("当前进度 \(doneCount)/\(liveSOP.currentSteps.count) 已完成")
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundStyle(Color(red: 0.16, green: 0.28, blue: 0.44))
                Spacer()
                Text("全局: \(gameState.currentTaskSOP?.globalCompletedCount ?? 0)/\(gameState.currentTaskSOP?.globalTotalCount ?? 0)")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(P.blue.opacity(0.75))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .padding(.horizontal, 12)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color(red: 0.89, green: 0.94, blue: 1.0)))
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(P.cardBg).shadow(color: P.shadow, radius: 12, y: 5))
    }

    // MARK: - Empty state

    private var emptyCard: some View {
        VStack(spacing: 16) {
            Image(systemName: "wand.and.stars")
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(P.blue.opacity(0.6))
            Text("还没有 SOP 流程")
                .font(.system(size: 18, weight: .black))
                .foregroundStyle(P.dark)
            Text("点击右下角「遇到困难？」或「没思路」\n让 AI 帮你拆解可执行的步骤")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(P.sub)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
        .padding(.horizontal, 24)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(P.cardBg).shadow(color: P.shadow, radius: 12, y: 5))
    }

    // MARK: - Buttons

    private var startButton: some View {
        Button(action: {
            guard let currentSOP = sop,
                  let step = currentSOP.currentSteps.first(where: { $0.status == .active })
                          ?? currentSOP.currentSteps.first else {
                print("❌ [SOP-DISPATCH] startButton 失败：SOP 为空或没有可执行步骤")
                return
            }
            // 使用原子函数写入快照，防止 ActionPageLayout.onChange 覆盖坐标
            gameState.activeStepPointer = (monsterID: taskName, stepID: step.id)
            gameState.initiateSOPStepFocus(
                stepID: step.id,
                stageIndex: currentSOP.currentStageIndex,
                title: step.content,
                minutes: step.estimatedMinutes,
                taskID: taskId
            )
            onStartFocusTimer(step.content, step.estimatedMinutes)
        }) {
            Text("开始执行")
                .font(.system(size: 20, weight: .black)).foregroundStyle(.white)
                .frame(maxWidth: .infinity).padding(.vertical, 16)
                .background(
                    Capsule().fill(LinearGradient(
                        colors: [Color(red: 0.38, green: 0.65, blue: 0.98), P.blue, Color(red: 0.18, green: 0.44, blue: 0.88)],
                        startPoint: .leading, endPoint: .trailing))
                    .shadow(color: P.blue.opacity(0.38), radius: 10, y: 4)
                )
        }.buttonStyle(.plain)
    }

    private var deferButton: some View {
        Button(action: onBack) {
            Text("稍后再做")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(P.grey)
                .frame(maxWidth: .infinity)
        }.buttonStyle(.plain)
    }

    // MARK: - Floating help button

    private var floatingHelpButton: some View {
        Button {
            longPressedStep = sop?.currentSteps.first(where: { $0.status == .active })
                ?? sop?.currentSteps.first(where: { $0.status == .todo })
            longPressedStageIndex = sop?.currentStageIndex ?? 0
            showHelpRouter = true
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "sparkles").font(.system(size: 15, weight: .bold))
                Text("遇到困难？").font(.system(size: 14, weight: .heavy))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 16).padding(.vertical, 12)
            .background(
                Capsule().fill(LinearGradient(
                    colors: [Color(red: 0.45, green: 0.55, blue: 0.95), P.blue, Color(red: 0.22, green: 0.42, blue: 0.88)],
                    startPoint: .topLeading, endPoint: .bottomTrailing))
                .shadow(color: P.blue.opacity(0.45), radius: 10, y: 4)
            )
        }
        .buttonStyle(.plain)
        .padding(.trailing, 28)
        .padding(.bottom, AppSafeAreaInset.keyWindowBottom() + 12)
    }
}

// MARK: - HelpPath enum

private enum HelpPath {
    case pathA
    case pathB(step: SOPStep?)

    var isA: Bool { if case .pathA = self { return true }; return false }
    var isB: Bool { if case .pathB = self { return true }; return false }
    var bStep: SOPStep? { if case .pathB(let s) = self { return s }; return nil }
}

// MARK: - Phase progress row

private struct SOPPhaseProgressRow: View {
    let labels: [String]
    let currentIndex: Int
    let scale: CGFloat

    private var s: CGFloat { scale }

    var body: some View {
        let count = max(labels.count, 1)
        let rowH: CGFloat = 78 * s
        ZStack {
            GeometryReader { geo in
                let w = geo.size.width
                let cx = (0 ..< count).map { i in w * (CGFloat(i) + 0.5) / CGFloat(count) }
                let ly: CGFloat = 22 * s
                ForEach(0 ..< max(0, count - 1), id: \.self) { seg in
                    Path { p in
                        p.move(to: CGPoint(x: cx[seg], y: ly))
                        p.addLine(to: CGPoint(x: cx[seg + 1], y: ly))
                    }
                    .stroke(
                        seg < currentIndex ? P.blue : Color.gray.opacity(0.28),
                        style: StrokeStyle(lineWidth: seg < currentIndex ? 4 * s : 2 * s, lineCap: .round)
                    )
                }
            }
            .frame(height: rowH * 0.55)
            HStack(alignment: .top, spacing: 0) {
                ForEach(Array(labels.enumerated()), id: \.offset) { idx, label in
                    VStack(spacing: 8 * s) {
                        phaseNode(idx: idx, currentIndex: currentIndex, s: s)
                        Text(label)
                            .gameFont(.chip, scale: s)
                            .foregroundStyle(idx == currentIndex ? P.blue : Color(red: 0.22, green: 0.24, blue: 0.30))
                            .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.75)
                    }.frame(maxWidth: .infinity)
                }
            }
        }
        .frame(height: rowH)
    }
}

@ViewBuilder
private func phaseNode(idx: Int, currentIndex: Int, s: CGFloat) -> some View {
    let done   = idx < currentIndex
    let active = idx == currentIndex
    let size: CGFloat = (active ? 34 : 28) * s
    ZStack {
        if done {
            Circle().fill(P.green.opacity(0.92)).frame(width: size * 0.95, height: size * 0.95)
            Image(systemName: "checkmark").gameFont(.body, scale: s).foregroundStyle(.white)
        } else if active {
            Circle().fill(P.blue).frame(width: size, height: size)
                .shadow(color: P.blue.opacity(0.35), radius: 6 * s, y: 2 * s)
            Text("\(idx + 1)").gameFont(.rowTitle, scale: s).foregroundStyle(.white)
        } else {
            Circle().stroke(Color.gray.opacity(0.35), lineWidth: 2 * s)
                .background(Circle().fill(Color(red: 0.93, green: 0.94, blue: 0.96))).frame(width: size * 0.92, height: size * 0.92)
            Text("\(idx + 1)").gameFont(.chip, scale: s).foregroundStyle(Color.gray.opacity(0.55))
        }
    }.frame(height: 36 * s)
}

// MARK: - Step row

private struct SOPStepRow: View {
    let step: SOPStep
    let index: Int
    var reorderMode: Bool = false
    var onExecute: () -> Void = {}
    var onLongPress: () -> Void = {}
    var onTapDone: () -> Void = {}

    /// 对话/教练写入的步骤：柔和淡紫区分主流程。
    private var dialogueChrome: Bool { step.isFromDialogue || step.source == .aiCoaching }
    private var rowBg: Color {
        if dialogueChrome {
            return Color(red: 0.94, green: 0.91, blue: 0.98)
        }
        return Color.white.opacity(step.status == .active ? 0.98 : 0.92)
    }
    private var rowStroke: Color {
        if dialogueChrome {
            return Color(red: 0.78, green: 0.68, blue: 0.92).opacity(step.status == .active ? 0.55 : 0.42)
        }
        return step.status == .active ? P.blue.opacity(0.3) : Color.black.opacity(0.05)
    }
    private var executeCapsuleFill: Color { dialogueChrome ? Color(red: 0.72, green: 0.52, blue: 0.88) : P.blue }

    var body: some View {
        let row = HStack(alignment: .center, spacing: 12) {
            // Ordinal badge
            Text("\(index)")
                .font(.system(size: 14, weight: .black))
                .foregroundStyle(ordFg)
                .frame(width: 30, height: 30)
                .background(Circle().fill(ordBg))

            // Content
            VStack(alignment: .leading, spacing: 4) {
                if dialogueChrome {
                    Text("✨AI建议")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(Color(red: 0.48, green: 0.34, blue: 0.68))
                }
                Text(step.content)
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundStyle(P.dark)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 4) {
                    Image(systemName: "clock").font(.system(size: 11, weight: .bold))
                    Text("\(step.estimatedMinutes)分钟")
                        .font(.system(size: 12, weight: .bold))
                }
                .foregroundStyle(durationColor)
            }

            Spacer(minLength: 8)

            // Right: execute button OR status icon
            if step.status == .active {
                Button(action: onExecute) {
                    Text("执行")
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Capsule().fill(executeCapsuleFill))
                }
                .buttonStyle(.plain)
                .disabled(reorderMode)
            } else {
                Button(action: onTapDone) {
                    Image(systemName: trailIcon)
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(trailTint)
                }
                .buttonStyle(.plain)
                .disabled(step.status == .done || reorderMode)
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(rowBg)
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(rowStroke, lineWidth: step.status == .active ? 1.5 : 1))
        )
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

        Group {
            if reorderMode {
                row
            } else {
                row.onLongPressGesture(minimumDuration: 0.5) {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    onLongPress()
                }
            }
        }
    }

    private var ordFg: Color {
        switch step.status {
        case .done:   return .white
        case .active: return .white
        case .todo:   return Color.gray.opacity(0.55)
        }
    }
    private var ordBg: Color {
        switch step.status {
        case .done:   return P.green.opacity(0.9)
        case .active: return dialogueChrome ? Color(red: 0.72, green: 0.52, blue: 0.88) : P.blue
        case .todo:   return Color(red: 0.93, green: 0.94, blue: 0.96)
        }
    }
    private var durationColor: Color {
        switch step.status {
        case .done:   return P.green
        case .active: return dialogueChrome ? Color(red: 0.62, green: 0.38, blue: 0.78) : P.blue
        case .todo:   return P.grey
        }
    }
    private var trailIcon: String {
        switch step.status {
        case .done:   return "checkmark.circle.fill"
        case .active: return "circle.inset.filled"
        case .todo:   return "circle"
        }
    }
    private var trailTint: Color {
        switch step.status {
        case .done:   return P.green
        case .active: return dialogueChrome ? Color(red: 0.62, green: 0.38, blue: 0.78) : P.blue
        case .todo:   return Color.gray.opacity(0.45)
        }
    }
}

// MARK: - Healing loading card

private struct HealingLoadingCard: View {
    let scale: CGFloat
    @State private var phase = 0.0
    @State private var dotIndex = 0
    private let timer = Timer.publish(every: 0.4, on: .main, in: .common).autoconnect()

    private let dots = ["●○○", "○●○", "○○●"]

    var body: some View {
        VStack(spacing: 20 * scale) {
            ZStack {
                ForEach(0 ..< 3, id: \.self) { i in
                    Circle()
                        .fill(P.blue.opacity(0.18 + 0.1 * Double(i)))
                        .frame(width: (60 - CGFloat(i) * 16) * scale)
                        .scaleEffect(1.0 + 0.08 * sin(phase + Double(i) * 1.2))
                        .animation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true).delay(Double(i) * 0.3), value: phase)
                }
                Image(systemName: "sparkles")
                    .gameFont(.statValue, scale: scale)
                    .foregroundStyle(P.blue)
                    .rotationEffect(.degrees(phase * 30))
                    .animation(.linear(duration: 4).repeatForever(autoreverses: false), value: phase)
            }
            .frame(height: 70 * scale)

            Text("AI 正在为你拆解流程")
                .gameFont(.subtitle, scale: scale)
                .foregroundStyle(P.dark)

            Text(dots[dotIndex])
                .gameFont(.chip, scale: scale)
                .foregroundStyle(P.blue)
                .animation(.easeInOut, value: dotIndex)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40 * scale)
        .background(RoundedRectangle(cornerRadius: 22 * scale, style: .continuous).fill(P.cardBg).shadow(color: P.shadow, radius: 12, y: 5))
        .onAppear { phase = .pi * 2 }
        .onReceive(timer) { _ in dotIndex = (dotIndex + 1) % dots.count }
    }
}

// MARK: - Path A sheet: SOP generation

private struct SOPGenerateSheet: View {
    let taskName: String
    let aiService: ApplicationAICapability
    @Binding var isGenerating: Bool
    let onGenerated: (TaskSOP) -> Void

    @State private var phase = 0.0
    @State private var dotIdx = 0
    @State private var hasStarted = false
    private let timer = Timer.publish(every: 0.45, on: .main, in: .common).autoconnect()
    private let dots = ["⬤○○", "○⬤○", "○○⬤"]

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(colors: [Color(red: 0.94, green: 0.97, blue: 1.0), Color(red: 0.88, green: 0.93, blue: 0.99)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()

                VStack(spacing: 28) {
                    ZStack {
                        ForEach(0 ..< 4, id: \.self) { i in
                            Circle()
                                .fill(P.blue.opacity(0.06 + 0.04 * Double(i)))
                                .frame(width: 120 - CGFloat(i) * 22)
                                .scaleEffect(1 + 0.1 * sin(phase + Double(i) * 1.0))
                                .animation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true).delay(Double(i) * 0.25), value: phase)
                        }
                        Image(systemName: "wand.and.stars.inverse")
                            .font(.system(size: 38, weight: .bold))
                            .foregroundStyle(P.blue)
                            .rotationEffect(.degrees(isGenerating ? 360 : 0))
                            .animation(isGenerating ? .linear(duration: 3).repeatForever(autoreverses: false) : .default, value: isGenerating)
                    }
                    .frame(height: 130)

                    VStack(spacing: 8) {
                        Text(isGenerating ? "世界级流程专家正在拆解…" : "即将生成专属流程")
                            .font(.system(size: 20, weight: .black)).foregroundStyle(P.dark)
                        Text("任务：\(taskName)")
                            .font(.system(size: 15, weight: .semibold)).foregroundStyle(P.sub)
                    }

                    if isGenerating {
                        Text(dots[dotIdx])
                            .font(.system(size: 18, weight: .heavy)).foregroundStyle(P.blue)
                            .animation(.easeInOut, value: dotIdx)
                    }

                    Text("动态 3~6 阶段 × 原子动作\n每步 2-10 分钟，动词开头，防呆语气")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(P.grey)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 32)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { onGenerated(SOPAIService.localFallback(taskName: taskName)) }
                }
            }
        }
        .task {
            guard !hasStarted else { return }
            hasStarted = true
            isGenerating = true
            phase = .pi * 2
            do {
                let sop = try await aiService.generateSOP(
                    taskName: taskName,
                    source: "SOPDetailView.generateSOP"
                )
                onGenerated(sop)
            } catch {
                onGenerated(SOPAIService.localFallback(taskName: taskName))
            }
            isGenerating = false
        }
        .onReceive(timer) { _ in dotIdx = (dotIdx + 1) % dots.count }
    }
}

// MARK: - Path B sheet: streaming chat

private struct SOPChatSheet: View {
    @EnvironmentObject private var gameState: GameState

    let taskName: String
    let stageName: String
    let step: SOPStep?
    let aiService: ApplicationAICapability
    let onResolved: (UUID?) -> Void
    let onDismiss: () -> Void

    @State private var problemInput = ""
    @State private var committed = false
    @State private var applicationAIErrorText = ""
    /// 本条流式会话内是否已经把 `<<<ACTION>>>` 写入当前 TaskSOP。
    @State private var didInsertCoachPatchFromStream = false
    @FocusState private var inputFocused: Bool

    private var stepTitle: String { step?.content ?? "" }

    private var streamingCoachVisible: String {
        SOPGenerator.splitCoachAssistantBody(aiService.streamingText).visibleBody
    }

    private var streamingCoachActionPhrase: String? {
        guard !aiService.isStreaming else { return nil }
        return SOPGenerator.splitCoachAssistantBody(aiService.streamingText).actionPhrase
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(colors: [Color(red: 0.94, green: 0.97, blue: 1.0), Color(red: 0.90, green: 0.94, blue: 0.99)], startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {

                        // AI avatar + title
                        HStack(alignment: .top, spacing: 12) {
                            ZStack {
                                Circle().fill(LinearGradient(colors: [Color(red: 0.55, green: 0.78, blue: 1.0), P.blue], startPoint: .topLeading, endPoint: .bottomTrailing)).frame(width: 52, height: 52)
                                Image(systemName: "brain.head.profile").font(.system(size: 24, weight: .bold)).foregroundStyle(.white)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text("AI 助手").font(.system(size: 20, weight: .black)).foregroundStyle(P.dark)
                                Text(stepTitle.isEmpty ? stageName : "针对「\(stepTitle)」")
                                    .font(.system(size: 14, weight: .semibold)).foregroundStyle(P.sub)
                            }
                            Spacer()
                        }

                        // User input (shown only before submit)
                        if !committed {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("说说你遇到的具体困难")
                                    .font(.system(size: 15, weight: .heavy)).foregroundStyle(P.dark)
                                ZStack(alignment: .topLeading) {
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(Color.white.opacity(0.92))
                                        .shadow(color: P.shadow, radius: 6, y: 2)
                                        .frame(minHeight: 90)
                                    TextEditor(text: $problemInput)
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(P.dark)
                                        .padding(12)
                                        .focused($inputFocused)
                                    if problemInput.isEmpty {
                                        Text("例如：找不到需要的文件 / 不明白这一步的要求…")
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(P.grey)
                                            .padding(16)
                                            .allowsHitTesting(false)
                                    }
                                }
                                .frame(minHeight: 90)

                                Button {
                                    inputFocused = false
                                    committed = true
                                    Task {
                                        let execution = await aiService.streamSolution(
                                            taskName: taskName,
                                            stageName: stageName,
                                            stepContent: stepTitle,
                                            problemInput: problemInput,
                                            source: "SOPDetailView.streamSolution"
                                        )
                                        switch execution {
                                        case .success:
                                            applicationAIErrorText = ""
                                        case .failure(let error):
                                            committed = false
                                            applicationAIErrorText = error.userMessage
                                        }
                                    }
                                } label: {
                                    Text(problemInput.trimmingCharacters(in: .whitespaces).isEmpty ? "直接帮我分析" : "发送给 AI")
                                        .font(.system(size: 16, weight: .heavy)).foregroundStyle(.white)
                                        .frame(maxWidth: .infinity).padding(.vertical, 13)
                                        .background(Capsule().fill(LinearGradient(colors: [P.blue, Color(red: 0.18, green: 0.44, blue: 0.88)], startPoint: .leading, endPoint: .trailing)))
                                }.buttonStyle(.plain)
                            }
                        } else if !applicationAIErrorText.isEmpty {
                            Text(applicationAIErrorText)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.red)
                        } else {
                            // User bubble
                            HStack {
                                Spacer()
                                Group {
                                    if problemInput.trimmingCharacters(in: .whitespaces).isEmpty {
                                        Text("帮我分析「\(stepTitle)」这一步的困难")
                                    } else {
                                        Text(problemInput)
                                    }
                                }
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 14).padding(.vertical, 10)
                                .background(Capsule().fill(P.blue.opacity(0.88)))
                            }
                        }

                        // Streaming reply
                        if committed {
                            if aiService.isStreaming && aiService.streamingText.isEmpty {
                                HStack(spacing: 8) {
                                    ProgressView().scaleEffect(0.8)
                                    Text("AI 导师正在思考…").font(.system(size: 14, weight: .semibold)).foregroundStyle(P.sub)
                                }
                            }
                            if !aiService.streamingText.isEmpty {
                                VStack(alignment: .leading, spacing: 0) {
                                    ForEach(bulletLines(streamingCoachVisible), id: \.self) { line in
                                        HStack(alignment: .top, spacing: 10) {
                                            Text("💡").font(.system(size: 18))
                                            Text(line)
                                                .font(.system(size: 15, weight: .semibold))
                                                .foregroundStyle(P.dark)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                        .padding(14)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(0.92)).shadow(color: P.shadow, radius: 8, y: 3))
                                        .padding(.bottom, 8)
                                    }
                                }
                                .transition(.opacity.combined(with: .move(edge: .bottom)))
                                .animation(.easeOut(duration: 0.3), value: aiService.streamingText)
                            }

                            if let phrase = streamingCoachActionPhrase, !phrase.isEmpty, !didInsertCoachPatchFromStream {
                                Button {
                                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                    gameState.insertPatchStepIntoCurrentTaskSOP(description: phrase)
                                    didInsertCoachPatchFromStream = true
                                } label: {
                                    Label("加入当前流程", systemImage: "arrow.down.circle.fill")
                                        .font(.system(size: 16, weight: .heavy))
                                        .foregroundStyle(Color(red: 0.42, green: 0.28, blue: 0.62))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .background(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .fill(Color(red: 0.96, green: 0.92, blue: 0.995))
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                        .stroke(Color(red: 0.72, green: 0.58, blue: 0.92).opacity(0.55), lineWidth: 1)
                                                )
                                        )
                                }
                                .buttonStyle(.plain)
                                .padding(.top, 6)
                                .transition(.move(edge: .bottom).combined(with: .opacity))
                            }

                            // Resolved / dismiss buttons
                            if !aiService.isStreaming, !aiService.streamingText.isEmpty {
                                VStack(spacing: 10) {
                                    Button(action: { onResolved(step?.id) }) {
                                        Label("已解决，标记步骤完成", systemImage: "checkmark.seal.fill")
                                            .font(.system(size: 16, weight: .heavy)).foregroundStyle(.white)
                                            .frame(maxWidth: .infinity).padding(.vertical, 13)
                                            .background(Capsule().fill(P.green))
                                    }.buttonStyle(.plain)

                                    Button(action: onDismiss) {
                                        Text("先保留，稍后处理")
                                            .font(.system(size: 14, weight: .semibold)).foregroundStyle(P.grey).frame(maxWidth: .infinity)
                                    }.buttonStyle(.plain)
                                }
                                .padding(.top, 8)
                            }
                        }

                        Spacer(minLength: 20)
                    }
                    .padding(20)
                    .padding(.bottom, 12)
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { onDismiss() }
                }
            }
        }
    }

    /// 将 "• x\n• y\n• z" 格式的文本解析为数组（过滤空行）。
    private func bulletLines(_ text: String) -> [String] {
        text.components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "^[•\\-\\*]\\s*", with: "", options: .regularExpression) }
            .filter { !$0.isEmpty }
    }
}

// MARK: - Legacy display models (kept for compatibility)

enum SOPDetailStepStatus: Equatable { case done, active, todo }
struct SOPDetailStep: Identifiable {
    let id: String; let title: String; let minutes: Int; let status: SOPDetailStepStatus
}
struct SOPDetailViewContent {
    var goalTitle, goalSubtitle, growthPercentText: String
    var estimatedMinutes, energyCost, currentPhaseIndex: Int
    var phaseLabels: [String]
    var steps: [SOPDetailStep]
    static let preview = SOPDetailViewContent(
        goalTitle: "认证考试", goalSubtitle: "将大目标拆成可执行动作",
        growthPercentText: "+1.2%", estimatedMinutes: 45, energyCost: 8, currentPhaseIndex: 1,
        phaseLabels: ["明确要求", "准备资料", "模拟练习", "提交完成"],
        steps: [
            SOPDetailStep(id: "1", title: "查看考试说明", minutes: 3, status: .done),
            SOPDetailStep(id: "2", title: "整理身份证明", minutes: 5, status: .active),
            SOPDetailStep(id: "3", title: "下载报名表", minutes: 2, status: .todo),
            SOPDetailStep(id: "4", title: "填写基础信息", minutes: 8, status: .todo),
        ]
    )
    mutating func markStepResolved(stepId: String) {
        guard let i = steps.firstIndex(where: { $0.id == stepId }) else { return }
        var new = steps
        new[i] = SOPDetailStep(id: new[i].id, title: new[i].title, minutes: new[i].minutes, status: .done)
        if i + 1 < new.count { new[i + 1] = SOPDetailStep(id: new[i+1].id, title: new[i+1].title, minutes: new[i+1].minutes, status: .active) }
        steps = new
    }
}

// MARK: - Preview

#Preview("SOPDetailView") {
    let gs = GameState()
    return SOPDetailView(taskName: "认证考试", rankTitle: "白银III")
        .environmentObject(gs)
}
