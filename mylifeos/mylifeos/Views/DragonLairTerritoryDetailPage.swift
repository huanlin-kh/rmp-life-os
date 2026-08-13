//
//  DragonLairTerritoryDetailPage.swift
//  mylifeos
//
//  关卡详情页：按参考图复刻（蓝图远征风）
//

import SwiftUI
import UIKit

private enum ReplicaAsset {
    static let background = "3c5"
    static let stage1 = "79eb"
    static let stage2 = "5d54"
    static let stage3 = "4b23"
    static let stage4 = "591e"
    static let stage5 = "5d54"
    /// 与关卡路线页地图旗帜一致（绿 / 红 / 锁）
    static let flagCompleted = "fd95"
    static let flagInProgress = "6b7"
    static let flagPending = "494"
}

private struct StagePlacement: Identifiable {
    let id: Int
    let x: CGFloat
    let y: CGFloat
}

struct DragonLairTerritoryDetailPage: View {
    @Environment(\.applicationAI) private var applicationAI
    let source: TaskItemSource
    @Binding var allTasks: [TaskItem]
    let onPersist: () -> Void
    let onClose: () -> Void
    /// 新建领地后首次进入：先走规划对话，再生成关卡。
    var openPlanningChatOnAppear: Bool = false

    @ObservedObject private var blueprintStore = ExpeditionBlueprintStore.shared
    @AppStorage(ProMembershipStore.activeStorageKey) private var isProMember = false
    @State private var hasGeneratedCurrentLevel = false
    @State private var showLevelDesignChat = false
    @State private var showTerritoryPlanningChat = false
    @State private var showTextBlueprintPlan = false
    @State private var showBlueprintDepthPaywall = false
    /// 打开「文字版规划」时默认聚焦的关卡序号（单击建筑时更新）
    @State private var textPlanAnchorLevelOrder: Int?
    @State private var textPlanAnchorKeyActionIndex: Int = 0
    @State private var showInsufficientInfoAlert = false
    @State private var insufficientInfoMessage = ""
    @State private var stagedLevels: [ExpeditionGeneratedLevel] = []
    @State private var revealedStageCount = 0
    /// 单击建筑物：进入关卡路线页（顶部选阶段，地图旗帜切换各关，底部三 Tab 同步）。
    @State private var levelRoutePresentation: LevelRoutePresentation? = nil
    /// 双击建筑物：弹出该关卡阶段任务编辑面板。
    @State private var levelOpsOrder: Int?
    @State private var opsDraftTitle: String = ""
    @State private var opsDraftMinutes: String = ""
    @State private var opsDraftSteps: String = ""
    @State private var opsEditableStepLines: [String] = []
    /// 与 `opsEditableStepLines` 一一对应；本步目标分钟（保存时写入覆盖，空则按总计划均分）。
    @State private var opsEditableStepMinuteLines: [String] = []
    @State private var opsStepMinutesEdited = false
    @State private var opsSheetSaveError: String?
    @State private var pendingDeleteLevelOrder: Int?

    /// 建筑点位按参考图红框落地（归一化坐标，原点在左上）。
    /// 4：框内空地，避开 2/3/5 号建筑与文字；5：右上缓坡，避免与总进度条叠压。
    private let placements: [StagePlacement] = [
        StagePlacement(id: 1, x: 0.17, y: 0.79),
        StagePlacement(id: 2, x: 0.31, y: 0.62),
        StagePlacement(id: 3, x: 0.58, y: 0.54),
        StagePlacement(id: 4, x: 0.43, y: 0.39),
        StagePlacement(id: 5, x: 0.74, y: 0.40),
    ]

    var body: some View {
        GeometryReader { geo in
            let frame = CGRect(origin: .zero, size: geo.size)

            ZStack(alignment: .topLeading) {
                Color.black.ignoresSafeArea()

                Image(ReplicaAsset.background)
                    .resizable()
                    .renderingMode(.original)
                    .interpolation(.high)
                    .scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()

                territoryTopBar(width: geo.size.width)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    .zIndex(700)

                if hasGeneratedCurrentLevel {
                    stageMap(in: frame)
                }

                bottomActionBar(width: geo.size.width)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)

                if hasGeneratedCurrentLevel {
                    territoryBottomRightProgressBar(width: geo.size.width)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                        .zIndex(710)
                }

                if levelOpsOrder != nil {
                    levelOpsPopoverCard(maxWidth: min(geo.size.width - 32, 400))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .zIndex(950)
                }
            }
        }
        .ignoresSafeArea()
        .onAppear {
            reloadFromStore(animateReveal: false)
            if hasGeneratedCurrentLevel, refreshExpeditionFocusCompletion() {
                onPersist()
            }
            resumeExpandedLevelPanelAfterFocusIfNeeded()
            if openPlanningChatOnAppear {
                showTerritoryPlanningChat = true
            }
        }
        .onDisappear {
            persistStagedLevelsToStore()
        }
        .onChange(of: allTasks) { _, _ in
            if hasGeneratedCurrentLevel, refreshExpeditionFocusCompletion() {
                onPersist()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .actionTasksStoreDidMutateExternally)) { _ in
            if hasGeneratedCurrentLevel, refreshExpeditionFocusCompletion() {
                onPersist()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .blueprintResumeTerritoryDetailAfterActionFocus)) { note in
            let raw = ((note.object as? [String: Any])?["sourceRaw"] as? String)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard raw == source.rawValue else { return }
            resumeExpandedLevelPanelAfterFocusIfNeeded()
        }
        .sheet(isPresented: $showLevelDesignChat) {
            LevelDesignChatSheet(
                source: source,
                onCancel: { showLevelDesignChat = false },
                onGenerate: { levels in
                    let shouldAnimate = showLevelDesignChat
                    showLevelDesignChat = false
                    if levels.isEmpty {
                        insufficientInfoMessage = SOPAIService.expeditionReadinessForLevelGeneration(
                            ultimateGoal: blueprintStore.snapshot(for: source).ultimateGoal,
                            pathMilestones: blueprintStore.snapshot(for: source).pathMilestones,
                            chatHistory: blueprintStore.snapshot(for: source).chatMessages,
                            quickDirectionJSON: blueprintStore.snapshot(for: source).quickDirectionJSON,
                            strategicDiagnosisJSON: blueprintStore.snapshot(for: source).strategicDiagnosisJSON
                        ).hint
                        showInsufficientInfoAlert = true
                        return
                    }
                    applyGeneratedLevels(levels, animateReveal: shouldAnimate)
                }
            )
        }
        .sheet(isPresented: $showTerritoryPlanningChat) {
            TerritoryPlanningChatSheet(
                source: source,
                onClose: { showTerritoryPlanningChat = false }
            )
        }
        .fullScreenCover(isPresented: $showTextBlueprintPlan) {
            textBlueprintPlanCover
        }
        .alert("暂时无法生成", isPresented: $showInsufficientInfoAlert) {
            Button("继续对话") {
                showLevelDesignChat = true
            }
            Button("知道了", role: .cancel) {}
        } message: {
            Text(insufficientInfoMessage)
        }
        .fullScreenCover(item: $levelRoutePresentation) { presentation in
            if let level = stagedLevels.first(where: { $0.order == presentation.order }) {
                BlueprintLevelRoutePage(
                    source: source,
                    level: level,
                    allLevels: $stagedLevels,
                    allTasks: $allTasks,
                    initialSelectedTab: presentation.initialTab,
                    onClose: { levelRoutePresentation = nil },
                    onStartBattle: { lvl in
                        levelRoutePresentation = nil
                        startLevelFocus(level: lvl)
                    }
                )
            }
        }
        .alert("删除建筑关卡", isPresented: Binding(
            get: { pendingDeleteLevelOrder != nil },
            set: { if !$0 { pendingDeleteLevelOrder = nil } }
        )) {
            Button("取消", role: .cancel) {
                pendingDeleteLevelOrder = nil
            }
            Button("删除", role: .destructive) {
                confirmDeletePendingLevel()
            }
        } message: {
            if let order = pendingDeleteLevelOrder {
                Text("确认删除第\(order)关建筑？会同时移除该关卡步骤累计与关联任务。")
            }
        }
    }

    /// 与关卡路线页旗帜素材一致：已完成=绿旗，进行中=红旗，待开始=锁旗。
    private func expeditionStepFlagAsset(order: Int, stepIndex: Int, stepCount: Int, planMinutes: Int) -> String {
        let n = max(1, stepCount)
        var firstOpen = true
        for idx in 0..<n {
            let tgt = ExpeditionStepFocusBridge.stepTargetSecondsEffective(
                source: source,
                order: order,
                stepIndex: idx,
                stepCount: n,
                levelEstimatedMinutes: planMinutes
            )
            let acc = ExpeditionStepFocusBridge.accumulatedSeconds(source: source, order: order, stepIndex: idx)
            if acc >= tgt { continue }
            if idx == stepIndex { return ReplicaAsset.flagInProgress }
            if firstOpen { return ReplicaAsset.flagPending }
            firstOpen = false
        }
        return ReplicaAsset.flagCompleted
    }

    private func shortDurationCNForLevelOps(_ sec: Int) -> String {
        let s = max(0, sec)
        let m = s / 60
        let r = s % 60
        if m <= 0 { return "\(r)秒" }
        if r == 0 { return "\(m)分钟" }
        return "\(m)分\(r)秒"
    }

    private func levelOpsSheetParsedPlanMinutes(for order: Int) -> Int {
        let parsed = Int(opsDraftMinutes.trimmingCharacters(in: .whitespacesAndNewlines))
        return min(999, max(1, parsed ?? fallbackMinutesForOrder(order)))
    }

    /// 与 `ExpeditionLevelFocusTargetStore` 总目标一致，用于分步目标均分（避免与「完成计划时长」脱节导致无法自动完成）。
    private func effectivePlanMinutesForSteps(for order: Int) -> Int {
        max(1, requiredFocusSeconds(for: order) / 60)
    }

    private func defaultStepMinuteLines(planMinutes: Int, stepCount: Int) -> [String] {
        let n = max(1, stepCount)
        return (0..<n).map { i in
            let sec = ExpeditionStepFocusBridge.stepTargetSeconds(
                levelEstimatedMinutes: max(1, planMinutes),
                stepIndex: i,
                stepCount: n
            )
            return String(max(1, sec / 60))
        }
    }

    private func parsedLevelOpsStepMinutes(planMinutes: Int, stepCount: Int) -> [Int] {
        let defaults = defaultStepMinuteLines(planMinutes: planMinutes, stepCount: stepCount)
        return (0..<max(1, stepCount)).map { i in
            let raw = i < opsEditableStepMinuteLines.count ? opsEditableStepMinuteLines[i] : ""
            let fallback = Int(defaults[i]) ?? 1
            let parsed = Int(raw.trimmingCharacters(in: .whitespacesAndNewlines))
            return min(999, max(1, parsed ?? fallback))
        }
    }

    @ViewBuilder
    private func levelOpsDecompositionStepCards(order: Int) -> some View {
        let planM = levelOpsSheetParsedPlanMinutes(for: order)
        let n = max(1, opsEditableStepLines.count)
        VStack(spacing: 10) {
            ForEach(opsEditableStepLines.indices, id: \.self) { idx in
                levelOpsSingleStepEditCard(order: order, index: idx, stepCount: n, planMinutes: planM)
            }
            if opsEditableStepLines.count < 12 {
                Button {
                    opsEditableStepLines.append("")
                    let n2 = opsEditableStepLines.count
                    if opsStepMinutesEdited {
                        let newIdx = n2 - 1
                        let defSec = ExpeditionStepFocusBridge.stepTargetSeconds(
                            levelEstimatedMinutes: planM,
                            stepIndex: newIdx,
                            stepCount: n2
                        )
                        opsEditableStepMinuteLines.append(String(max(1, defSec / 60)))
                    } else {
                        opsEditableStepMinuteLines = defaultStepMinuteLines(planMinutes: planM, stepCount: n2)
                    }
                } label: {
                    Label("添加一步", systemImage: "plus.circle.fill")
                        .font(.system(size: 13, weight: .semibold))
                }
                .buttonStyle(.bordered)
            }
        }
    }

    @ViewBuilder
    private func levelOpsSingleStepEditCard(order: Int, index idx: Int, stepCount n: Int, planMinutes: Int) -> some View {
        let binding = Binding<String>(
            get: {
                guard idx < opsEditableStepLines.count else { return "" }
                return opsEditableStepLines[idx]
            },
            set: { newVal in
                guard idx < opsEditableStepLines.count else { return }
                opsEditableStepLines[idx] = newVal
            }
        )
        let minBinding = Binding<String>(
            get: {
                guard idx < opsEditableStepMinuteLines.count else { return "" }
                return opsEditableStepMinuteLines[idx]
            },
            set: { newVal in
                guard idx < opsEditableStepMinuteLines.count else { return }
                opsStepMinutesEdited = true
                opsEditableStepMinuteLines[idx] = newVal
            }
        )
        let parsedRowMin = Int(minBinding.wrappedValue.trimmingCharacters(in: .whitespacesAndNewlines))
        let fallbackSec = ExpeditionStepFocusBridge.stepTargetSeconds(
            levelEstimatedMinutes: planMinutes,
            stepIndex: idx,
            stepCount: n
        )
        let tgtSec: Int = {
            if let m = parsedRowMin, m >= 1 { return min(999, m) * 60 }
            return fallbackSec
        }()
        let accSec = ExpeditionStepFocusBridge.accumulatedSeconds(source: source, order: order, stepIndex: idx)
        let done = accSec >= tgtSec
        let progress = min(1, max(0, Double(accSec) / Double(max(1, tgtSec))))
        let stepNumberTint: Color = done
            ? Color(red: 0.18, green: 0.62, blue: 0.38)
            : (accSec > 0 ? Color(red: 0.23, green: 0.47, blue: 0.96) : Color(red: 0.55, green: 0.58, blue: 0.64))
        HStack(alignment: .top, spacing: 10) {
            Text("\(idx + 1)")
                .font(.system(size: 15, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(Circle().fill(stepNumberTint))
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 5) {
                TextField("步骤描述", text: binding)
                    .font(.system(size: 14, weight: .semibold))
                    .expeditionFormFieldTextStyle()
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("本步")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Color(red: 0.42, green: 0.44, blue: 0.48))
                    TextField("分", text: minBinding)
                        .keyboardType(.numberPad)
                        .expeditionFormFieldTextStyle()
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(Color.white.opacity(0.92))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(Color.black.opacity(0.08), lineWidth: 1)
                        )
                        .frame(width: 52)
                    Text("目标 \(shortDurationCNForLevelOps(tgtSec)) · 已专注 \(shortDurationCNForLevelOps(accSec))")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Color(red: 0.42, green: 0.44, blue: 0.48))
                }
                Capsule(style: .continuous)
                    .fill(Color.white.opacity(0.76))
                    .frame(height: 6)
                    .overlay(alignment: .leading) {
                        Capsule(style: .continuous)
                            .fill(done ? Color(red: 0.22, green: 0.69, blue: 0.40) : Color(red: 0.25, green: 0.55, blue: 0.95))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .mask(alignment: .leading) {
                                GeometryReader { proxy in
                                    Capsule(style: .continuous)
                                        .frame(width: proxy.size.width * progress)
                                }
                            }
                    }
            }
            if done {
                Text("✓")
                    .font(.system(size: 17, weight: .heavy))
                    .foregroundStyle(Color(red: 0.18, green: 0.55, blue: 0.35))
                    .padding(.top, 2)
            }
            if opsEditableStepLines.count > 1 {
                Button {
                    opsEditableStepLines.remove(at: idx)
                    if idx < opsEditableStepMinuteLines.count {
                        opsEditableStepMinuteLines.remove(at: idx)
                    }
                    if !opsStepMinutesEdited {
                        opsEditableStepMinuteLines = defaultStepMinuteLines(
                            planMinutes: planMinutes,
                            stepCount: opsEditableStepLines.count
                        )
                    }
                } label: {
                    Image(systemName: "minus.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(Color(red: 0.92, green: 0.38, blue: 0.36).opacity(0.9))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.90),
                            Color(red: 0.95, green: 0.94, blue: 0.91).opacity(0.96),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Color.white.opacity(0.75), lineWidth: 1)
                )
        )
        .shadow(color: Color.black.opacity(0.06), radius: 8, y: 3)
    }

    @ViewBuilder
    private func levelOpsPopoverCard(maxWidth: CGFloat) -> some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color.black.opacity(0.55),
                    Color.black.opacity(0.35),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
                .ignoresSafeArea()
                .onTapGesture {
                    levelOpsOrder = nil
                    opsSheetSaveError = nil
                }

            VStack {
                Spacer(minLength: 0)
                VStack(spacing: 0) {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("关卡编辑")
                                .font(.system(size: 20, weight: .black, design: .rounded))
                                .foregroundStyle(Color(red: 0.14, green: 0.17, blue: 0.22))
                            Text("修改关卡名称与本关关键动作")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Color(red: 0.45, green: 0.47, blue: 0.52))
                        }
                        Spacer()
                        Button {
                            levelOpsOrder = nil
                            opsSheetSaveError = nil
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 22, weight: .semibold))
                                .symbolRenderingMode(.palette)
                                .foregroundStyle(Color.secondary, Color(UIColor.secondarySystemFill))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 14)
                    .padding(.bottom, 10)

                    Divider().opacity(0.35)

                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            VStack(alignment: .leading, spacing: 14) {
                                TextField("关卡名称", text: $opsDraftTitle)
                                    .font(.system(size: 15, weight: .semibold))
                                    .expeditionFormFieldTextStyle()
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 10)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(Color.white.opacity(0.9))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .stroke(Color.black.opacity(0.08), lineWidth: 1)
                                    )
                            }
                            .padding(14)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(Color(red: 0.94, green: 0.94, blue: 0.93).opacity(0.85))
                            )

                            VStack(alignment: .leading, spacing: 10) {
                                Text("关键动作")
                                    .font(.system(size: 14, weight: .heavy))
                                    .foregroundStyle(Color(red: 0.18, green: 0.21, blue: 0.26))
                                if let ord = levelOpsOrder {
                                    levelOpsDecompositionStepCards(order: ord)
                                }
                            }
                            .padding(14)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(Color(red: 0.94, green: 0.94, blue: 0.93).opacity(0.85))
                            )

                            if let err = opsSheetSaveError, !err.isEmpty {
                                Text(err)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.red)
                            }
                        }
                        .padding(16)
                    }
                    .frame(maxHeight: 420)

                    HStack(spacing: 12) {
                        Button("取消") {
                            levelOpsOrder = nil
                            opsSheetSaveError = nil
                        }
                        .font(.system(size: 15, weight: .heavy))
                        .foregroundStyle(Color(red: 0.43, green: 0.45, blue: 0.49))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color.white.opacity(0.72))
                        )
                        Spacer(minLength: 0)
                        Button("保存") {
                            saveLevelOpsSheet()
                        }
                        .font(.system(size: 15, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            Color(red: 0.30, green: 0.58, blue: 0.97),
                                            Color(red: 0.18, green: 0.41, blue: 0.90),
                                        ],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                        )
                    }
                    .padding(16)
                }
                .frame(width: maxWidth)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color(red: 0.95, green: 0.95, blue: 0.94))
                        .shadow(color: .black.opacity(0.25), radius: 20, y: 10)
                )
                .preferredColorScheme(.light)
                Spacer(minLength: 0)
            }
        }
    }

    @ViewBuilder
    private var textBlueprintPlanCover: some View {
        let snap = blueprintStore.snapshot(for: source)
        let name = blueprintStore.displayName(for: source)
        let draft = TerritoryPlanningDraft.from(snapshot: snap, territoryName: name)
        let preview = TerritoryPlanningBlueprintPreview.from(snapshot: snap, territoryName: name)
        let presentation = BlueprintPresentationDTO.from(preview: preview, draft: draft)

        if isProMember {
            TerritoryPlanningBlueprintGeneratedPage(
                draft: draft,
                preview: preview,
                initialLevelOrder: textPlanAnchorLevelOrder ?? activeFrontierLevelOrder(),
                initialKeyActionIndex: textPlanAnchorKeyActionIndex,
                onBack: { showTextBlueprintPlan = false },
                onReanalyze: {
                    showTextBlueprintPlan = false
                    showTerritoryPlanningChat = true
                },
                onGenerateVisualBlueprint: { updatedPreview, rawJSON in
                    let endpoint = snap.ultimateGoal.trimmingCharacters(in: .whitespacesAndNewlines)
                    if let rawJSON {
                        blueprintStore.updateRawBlueprintPlanJSON(rawJSON, for: source)
                    }
                    if TerritoryPlanningBlueprintBridge.hasSyncableBlueprint(updatedPreview) {
                        TerritoryPlanningBlueprintBridge.applyPreview(
                            updatedPreview,
                            ultimateGoal: endpoint,
                            to: blueprintStore,
                            for: source
                        )
                    }
                    showTextBlueprintPlan = false
                    reloadFromStore(animateReveal: false)
                    onPersist()
                }
            )
        } else {
            TodayFirstGamePage(
                presentation: presentation,
                onBack: { showTextBlueprintPlan = false },
                onStartAction: {
                    showTextBlueprintPlan = false
                    if let order = activeFrontierLevelOrder() {
                        levelRoutePresentation = LevelRoutePresentation(order: order)
                    }
                },
                onUnlockPro: { showBlueprintDepthPaywall = true }
            )
            .overlay {
                if showBlueprintDepthPaywall {
                    ProBlueprintDepthUnlockSheet(
                        onActivate: {
                            ProMembershipStore.activatePro()
                            isProMember = true
                            showBlueprintDepthPaywall = false
                        },
                        onDismiss: { showBlueprintDepthPaywall = false }
                    )
                }
            }
        }
    }

    @ViewBuilder
    private func territoryTopBar(width: CGFloat) -> some View {
        let top = AppSafeAreaInset.keyWindowTop()
        let name = blueprintStore.displayName(for: source)
        ZStack {
            HStack {
                Spacer(minLength: 0)
                Text("\(name)领地")
                    .font(.system(size: 24, weight: .black))
                    .foregroundStyle(Color(red: 0.12, green: 0.16, blue: 0.24))
                    .shadow(color: .white.opacity(0.55), radius: 0, x: 0, y: 0)
                    .shadow(color: .black.opacity(0.35), radius: 0, x: 0, y: 1)
                    .shadow(color: .black.opacity(0.22), radius: 2, x: 0, y: 0)
                Spacer(minLength: 0)
            }
            .padding(.top, top + 8)
            .padding(.horizontal, 16)
            HStack {
                Button {
                    showTextBlueprintPlan = true
                } label: {
                    Text(isProMember ? "深度蓝图" : "今日第一局")
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundStyle(Color(red: 0.14, green: 0.18, blue: 0.24))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(
                            Capsule(style: .continuous)
                                .fill(Color.white.opacity(0.9))
                                .overlay(
                                    Capsule(style: .continuous)
                                        .stroke(Color.black.opacity(0.12), lineWidth: 1)
                                )
                        )
                }
                .buttonStyle(.plain)
                Spacer(minLength: 0)
                Button(action: addNewLevelBuilding) {
                    Image(systemName: "plus")
                        .font(.system(size: 18, weight: .black))
                        .foregroundStyle(Color(red: 0.14, green: 0.18, blue: 0.24))
                        .frame(width: 32, height: 32)
                        .background(
                            Circle()
                                .fill(Color.white.opacity(0.9))
                                .overlay(
                                    Circle().stroke(Color.black.opacity(0.12), lineWidth: 1)
                                )
                        )
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.top, top + 6)
        }
        .frame(width: width)
        .padding(.bottom, 10)
        .background(Color.clear)
    }

    @ViewBuilder
    private func territoryBottomRightProgressBar(width: CGFloat) -> some View {
        let progress = territoryOverallProgress
        let completed = territoryCompletedCount
        let total = territoryTotalCount
        let bottomInset = AppSafeAreaInset.keyWindowBottom()
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 8) {
                Text("总进度")
                    .font(.system(size: 10, weight: .heavy))
                    .foregroundStyle(Color.white.opacity(0.94))
                Text("\(completed)/\(total)")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Color.white.opacity(0.86))
                Spacer(minLength: 0)
                Text("\(Int((progress * 100).rounded()))%")
                    .font(.system(size: 10, weight: .black))
                    .foregroundStyle(Color.white)
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(Color.black.opacity(0.26))
                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.40, green: 0.84, blue: 0.51),
                                    Color(red: 0.24, green: 0.61, blue: 0.95),
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: proxy.size.width * progress)
                }
            }
            .frame(height: 6)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(width: min(width * 0.34, 136))
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(Color.black.opacity(0.24))
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .stroke(Color.white.opacity(0.16), lineWidth: 1)
                )
        )
        .padding(.trailing, 16)
        .padding(.bottom, bottomInset + 84)
    }

    @ViewBuilder
    private func bottomActionBar(width: CGFloat) -> some View {
        let bottomInset = AppSafeAreaInset.keyWindowBottom()
        HStack(spacing: 12) {
            Button {
                showLevelDesignChat = true
            } label: {
                Text("生成关卡")
                    .font(.system(size: 16, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.36, green: 0.59, blue: 0.95),
                                        Color(red: 0.17, green: 0.38, blue: 0.84),
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    )
            }
            .buttonStyle(.plain)

            Button(action: onClose) {
                Text("回到领地")
                    .font(.system(size: 16, weight: .heavy))
                    .foregroundStyle(Color(red: 0.22, green: 0.32, blue: 0.42))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.white.opacity(0.92))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(Color.black.opacity(0.12), lineWidth: 1)
                            )
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, bottomInset + 10)
        .frame(width: width)
        .background(Color.clear)
    }

    @ViewBuilder
    private func stageMap(in frame: CGRect) -> some View {
        let shown = min(revealedStageCount, stagedLevels.count, placements.count)
        let activeOrder = activeFrontierLevelOrder()
        Group {
            ForEach(0..<shown, id: \.self) { idx in
                let level = stagedLevels[idx]
                let p = placements[idx]
                stageCard(
                    level: level,
                    asset: stageAsset(for: level.order),
                    in: frame,
                    x: p.x,
                    y: p.y,
                    badge: "\(level.order)",
                    caption: milestoneCaption(for: level),
                    stepProgress: levelStepProgress(for: level),
                    stepProgressText: levelStepProgressText(for: level),
                    order: level.order,
                    isSelected: levelRoutePresentation?.order == level.order,
                    isActiveFrontier: level.order == activeOrder,
                    onSingleTap: { handleLevelOpenDetail(order: $0) },
                    onDoubleTap: { handleLevelDoubleTapMenu(order: $0) },
                    onLongPress: { handleLevelLongPressDelete(order: $0) }
                )
                .transition(.asymmetric(insertion: .move(edge: .top).combined(with: .opacity), removal: .opacity))
            }
        }
        .animation(.spring(response: 0.44, dampingFraction: 0.82), value: revealedStageCount)
    }

    /// 当前应推进的关卡：第一个未全部完成的已生成关。
    private func activeFrontierLevelOrder() -> Int? {
        for level in stagedLevels.sorted(by: { $0.order < $1.order }) {
            if levelStepProgress(for: level) < 0.999 { return level.order }
        }
        return stagedLevels.last?.order
    }

    /// 单击建筑物：进入该建筑关卡路线页，默认展示阶段一（顶部可切换阶段二…）。
    private func handleLevelOpenDetail(order: Int) {
        textPlanAnchorLevelOrder = order
        levelRoutePresentation = LevelRoutePresentation(order: order)
    }

    /// 双击建筑物：弹出该关卡阶段任务编辑面板。
    private func handleLevelDoubleTapMenu(order: Int) {
        guard let lvl = stagedLevels.first(where: { $0.order == order }) else { return }
        levelRoutePresentation = nil
        opsSheetSaveError = nil
        opsStepMinutesEdited = false
        levelOpsOrder = order
        opsDraftTitle = lvl.title.trimmingCharacters(in: .whitespacesAndNewlines)
        opsDraftMinutes = String(max(1, requiredFocusSeconds(for: order) / 60))
        let savedSteps = expeditionLevelStepTitles(level: lvl, allTasks: allTasks, source: source)
        if !savedSteps.isEmpty {
            opsDraftSteps = savedSteps.joined(separator: "\n")
        } else {
            let snap = blueprintStore.snapshot(for: source)
            opsDraftSteps = SOPAIService.localExpeditionLevelMilestones(
                territoryTheme: blueprintStore.displayName(for: source),
                ultimateGoal: snap.ultimateGoal,
                pathMilestones: snap.pathMilestones,
                levelTitle: lvl.title,
                levelDetail: lvl.detail
            ).joined(separator: "\n")
        }
        let parsedLines = opsDraftSteps
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        opsEditableStepLines = parsedLines.isEmpty ? [""] : parsedLines
        let planM = max(1, requiredFocusSeconds(for: order) / 60)
        let n = opsEditableStepLines.count
        opsEditableStepMinuteLines = (0..<n).map { i in
            if let sec = ExpeditionStepFocusBridge.stepTargetOverrideSeconds(source: source, order: order, stepIndex: i) {
                return String(sec / 60)
            }
            let s = ExpeditionStepFocusBridge.stepTargetSeconds(levelEstimatedMinutes: planM, stepIndex: i, stepCount: n)
            return String(max(1, s / 60))
        }
    }

    private func saveLevelOpsSheet() {
        guard let order = levelOpsOrder else { return }
        let titleTrim = opsDraftTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        if titleTrim.isEmpty {
            opsSheetSaveError = "关卡名称不能为空。"
            return
        }
        let lines = opsEditableStepLines
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        if lines.isEmpty {
            opsSheetSaveError = "关键动作至少保留一行。"
            return
        }
        opsSheetSaveError = nil
        applyLevelRename(order: order, newTitle: titleTrim)
        let draftMultiline = lines.joined(separator: "\n")
        applyStepsEdit(order: order, draftMultiline: draftMultiline)
        opsDraftSteps = draftMultiline
        let requestedMinutes = levelOpsSheetParsedPlanMinutes(for: order)
        let stepMinutes = parsedLevelOpsStepMinutes(planMinutes: requestedMinutes, stepCount: lines.count)
        let minutes = max(1, stepMinutes.reduce(0, +))
        opsDraftMinutes = String(minutes)
        applyFocusDurationTarget(order: order, minutesText: String(minutes))
        if let sIdx = stagedLevels.firstIndex(where: { $0.order == order }) {
            stagedLevels[sIdx].estimatedMinutes = minutes
            blueprintStore.setGeneratedLevels(stagedLevels, for: source)
        }
        if let tIdx = allTasks.firstIndex(where: { $0.source == source && $0.name == titleTrim }) {
            allTasks[tIdx].estimatedMinutes = minutes
        }
        ExpeditionStepFocusBridge.clearStepTargetOverrides(source: source, order: order)
        let lineCount = lines.count
        for i in 0..<lineCount {
            ExpeditionStepFocusBridge.setStepTargetOverrideSeconds(
                source: source,
                order: order,
                stepIndex: i,
                seconds: stepMinutes[i] * 60
            )
        }
        if refreshExpeditionFocusCompletion() {
            onPersist()
        } else {
            onPersist()
        }
        levelOpsOrder = nil
    }

    private func applyStepsEdit(order: Int, draftMultiline: String) {
        guard let idx = stagedLevels.firstIndex(where: { $0.order == order }) else { return }
        let lines = draftMultiline
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !lines.isEmpty else { return }
        let merged = lines.joined(separator: "。") + "。"
        stagedLevels[idx].detail = merged
        stagedLevels[idx].milestoneSteps = lines
        stagedLevels = expeditionLevelsWithSyncedSteps(
            liveLevels: stagedLevels,
            storedLevels: blueprintStore.snapshot(for: source).generatedLevels,
            allTasks: allTasks,
            source: source
        )
        blueprintStore.setGeneratedLevels(stagedLevels, for: source)
        if let tIdx = expeditionLevelTaskIndex(level: stagedLevels[idx], allTasks: allTasks, source: source) {
            allTasks[tIdx].attachedCardSteps = lines
            let d = stagedLevels[idx].detail.trimmingCharacters(in: .whitespacesAndNewlines)
            if !d.isEmpty {
                allTasks[tIdx].sourceInsight = d
                allTasks[tIdx].completionStandard = completionStandardLine(from: stagedLevels[idx])
            }
            onPersist()
        } else {
            ensureTasksFromLevels(stagedLevels)
        }
    }

    private func applyLevelRename(order: Int, newTitle: String) {
        let trimmed = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard let idx = stagedLevels.firstIndex(where: { $0.order == order }) else { return }
        let oldTitle = stagedLevels[idx].title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard oldTitle != trimmed else { return }
        stagedLevels[idx].title = trimmed
        blueprintStore.setGeneratedLevels(stagedLevels, for: source)
        if let tIdx = allTasks.firstIndex(where: { $0.source == source && $0.name == oldTitle }) {
            allTasks[tIdx].name = trimmed
            onPersist()
        } else {
            ensureTasksFromLevels(stagedLevels)
        }
    }

    /// 建筑旁展示与关卡路线页一致的当前阶段旗帜。
    private func currentStepFlagAsset(for level: ExpeditionGeneratedLevel) -> String {
        let rows = expeditionMilestoneRows(for: level)
        let planM = max(1, requiredFocusSeconds(for: level.order) / 60)
        let n = max(1, rows.count)
        if let idx = rows.firstIndex(where: { !$0.isDone }) {
            return expeditionStepFlagAsset(order: level.order, stepIndex: idx, stepCount: n, planMinutes: planM)
        }
        return ReplicaAsset.flagCompleted
    }

    private func stageCard(
        level: ExpeditionGeneratedLevel,
        asset: String,
        in frame: CGRect,
        x: CGFloat,
        y: CGFloat,
        badge: String,
        caption: String,
        stepProgress: Double,
        stepProgressText: String,
        order: Int,
        isSelected: Bool,
        isActiveFrontier: Bool,
        onSingleTap: @escaping (Int) -> Void,
        onDoubleTap: @escaping (Int) -> Void,
        onLongPress: @escaping (Int) -> Void
    ) -> some View {
        let labelMaxW = min(frame.width * 0.50, 220)
        let stepFlag = currentStepFlagAsset(for: level)

        return ZStack {
            VStack(spacing: 4) {
                ZStack(alignment: .bottomLeading) {
                    ZStack(alignment: .topLeading) {
                        Image(asset)
                            .resizable()
                            .renderingMode(.original)
                            .scaledToFit()
                        Text(badge)
                            .font(.system(size: 22, weight: .black))
                            .foregroundStyle(.white)
                            .frame(width: 32, height: 32)
                            .background(Circle().fill(Color(red: 0.33, green: 0.44, blue: 0.83)))
                            .offset(x: -6, y: -12)
                        Image(stepFlag)
                            .resizable()
                            .renderingMode(.original)
                            .interpolation(.high)
                            .scaledToFit()
                            .frame(width: 26, height: 26)
                            .shadow(color: .black.opacity(0.25), radius: 3, y: 1)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                            .offset(x: 8, y: -4)
                    }
                }
                Text(caption)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)
                    .frame(maxWidth: labelMaxW)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        Capsule()
                            .fill(Color.black.opacity(0.42))
                    )

                VStack(alignment: .leading, spacing: 4) {
                    Text(stepProgressText)
                        .font(.system(size: 9, weight: .heavy))
                        .foregroundStyle(.white.opacity(0.92))
                    StageStepProgressBar(progress: stepProgress)
                        .frame(height: 6)
                }
                .padding(.horizontal, 10)
                .padding(.top, 2)
                .frame(maxWidth: labelMaxW)
            }
            .frame(width: frame.width * 0.24, height: frame.height * 0.17)
        }
        .shadow(color: Color.yellow.opacity(isActiveFrontier ? 0.48 : 0.08), radius: isActiveFrontier ? 14 : 4, y: 3)
        .scaleEffect(isActiveFrontier ? 1.06 : 1.0)
        .contentShape(Rectangle())
        .gesture(
            ExclusiveGesture(
                TapGesture(count: 2).onEnded { _ in
                    guard hasGeneratedCurrentLevel else { return }
                    onDoubleTap(order)
                },
                TapGesture(count: 1).onEnded { _ in
                    guard hasGeneratedCurrentLevel else { return }
                    onSingleTap(order)
                }
            )
        )
        .onLongPressGesture(minimumDuration: 0.55) {
            guard hasGeneratedCurrentLevel else { return }
            onLongPress(order)
        }
        .position(x: frame.minX + frame.width * x, y: frame.minY + frame.height * y)
    }

    private var territoryOverallProgress: Double {
        let levels = stagedLevels
        guard !levels.isEmpty else { return 0 }
        let sum = levels.reduce(0.0) { partial, level in
            partial + levelStepProgress(for: level)
        }
        return min(1, max(0, sum / Double(levels.count)))
    }

    private var territoryCompletedCount: Int {
        stagedLevels.filter { levelStepProgress(for: $0) >= 0.999 }.count
    }

    private var territoryTotalCount: Int {
        max(1, stagedLevels.count)
    }

    private func handleLevelLongPressDelete(order: Int) {
        pendingDeleteLevelOrder = order
    }

    private func confirmDeletePendingLevel() {
        guard let order = pendingDeleteLevelOrder else { return }
        pendingDeleteLevelOrder = nil
        guard let level = stagedLevels.first(where: { $0.order == order }) else { return }
        stagedLevels.removeAll { $0.order == order }
        if stagedLevels.isEmpty {
            hasGeneratedCurrentLevel = false
            revealedStageCount = 0
        } else {
            revealedStageCount = min(revealedStageCount, stagedLevels.count)
        }
        if levelRoutePresentation?.order == order { levelRoutePresentation = nil }
        if levelOpsOrder == order { levelOpsOrder = nil }
        ExpeditionStepFocusBridge.clearLevelData(source: source, order: order)
        ExpeditionLevelFocusTargetStore.clearRequiredSeconds(source: source, order: order)
        let stableId = expeditionLevelTaskId(source: source, order: order)
        allTasks.removeAll { $0.id == stableId }
        let title = level.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !title.isEmpty {
            allTasks.removeAll { $0.source == source && $0.name == title }
        }
        blueprintStore.setGeneratedLevels(stagedLevels, for: source)
        onPersist()
    }

    private func taskIndexForLevel(_ level: ExpeditionGeneratedLevel) -> Int? {
        expeditionLevelTaskIndex(level: level, allTasks: allTasks, source: source)
    }

    /// 领地地图只认「本分关 order」在桥接里累计的专注秒数，不用任务 status / 整任务 actualSeconds 误判完成。
    private func levelBridgeAccumulatedSeconds(for level: ExpeditionGeneratedLevel) -> Int {
        let steps = expeditionLevelStepTitles(level: level, allTasks: allTasks, source: source)
        let n = max(1, steps.count)
        return ExpeditionStepFocusBridge.totalAccumulatedForLevel(source: source, order: level.order, stepCount: n)
    }

    /// 各里程碑分步目标（与 `expeditionMilestoneRows` 一致）；关卡完成须全部达标，不能只看总时长。
    private func levelMilestoneStepTargets(for level: ExpeditionGeneratedLevel) -> (planMinutes: Int, stepCount: Int) {
        let titles = expeditionLevelStepTitles(level: level, allTasks: allTasks, source: source)
        let planM = max(1, requiredFocusSeconds(for: level.order) / 60)
        return (planM, max(1, titles.count))
    }

    private func levelMeetsFocusRequirement(for level: ExpeditionGeneratedLevel) -> Bool {
        let spec = levelMilestoneStepTargets(for: level)
        return ExpeditionStepFocusBridge.allStepsMeetTargets(
            source: source,
            order: level.order,
            stepCount: spec.stepCount,
            levelEstimatedMinutes: spec.planMinutes
        )
    }

    private func levelTaskCompleted(for level: ExpeditionGeneratedLevel) -> Bool {
        levelMeetsFocusRequirement(for: level)
    }

    /// 地图与详情进度：各里程碑加权完成度（非「总时长达标但分步未完成」）。
    private func levelMilestoneFocusProgress(for level: ExpeditionGeneratedLevel) -> (fraction: Double, doneCount: Int, totalCount: Int, accumulatedSeconds: Int, requiredSeconds: Int) {
        let titles = expeditionLevelStepTitles(level: level, allTasks: allTasks, source: source)
        let spec = levelMilestoneStepTargets(for: level)
        let n = spec.stepCount
        var accWeighted = 0
        var reqTotal = 0
        var doneCount = 0
        for idx in 0..<n {
            let tgt = ExpeditionStepFocusBridge.stepTargetSecondsEffective(
                source: source,
                order: level.order,
                stepIndex: idx,
                stepCount: n,
                levelEstimatedMinutes: spec.planMinutes
            )
            let acc = ExpeditionStepFocusBridge.accumulatedSeconds(source: source, order: level.order, stepIndex: idx)
            reqTotal += tgt
            accWeighted += min(acc, tgt)
            if acc >= tgt { doneCount += 1 }
        }
        let fraction = reqTotal > 0 ? min(1, max(0, Double(accWeighted) / Double(reqTotal))) : 0
        return (fraction, doneCount, n, accWeighted, reqTotal)
    }

    /// 地图建筑进度条：各里程碑加权完成度。
    private func levelStepProgress(for level: ExpeditionGeneratedLevel) -> Double {
        levelMilestoneFocusProgress(for: level).fraction
    }

    private func levelStepProgressText(for level: ExpeditionGeneratedLevel) -> String {
        let p = levelMilestoneFocusProgress(for: level)
        let pct = Int((p.fraction * 100).rounded())
        return "\(pct)% (\(p.doneCount)/\(p.totalCount) 动作)"
    }

    private func expeditionMilestoneRows(for level: ExpeditionGeneratedLevel) -> [(title: String, isDone: Bool)] {
        let titles = expeditionLevelStepTitles(level: level, allTasks: allTasks, source: source)
        let spec = levelMilestoneStepTargets(for: level)
        let n = spec.stepCount
        return titles.enumerated().map { idx, title in
            let tgt = ExpeditionStepFocusBridge.stepTargetSecondsEffective(
                source: source,
                order: level.order,
                stepIndex: idx,
                stepCount: n,
                levelEstimatedMinutes: spec.planMinutes
            )
            let acc = ExpeditionStepFocusBridge.accumulatedSeconds(source: source, order: level.order, stepIndex: idx)
            return (title: title, isDone: acc >= tgt)
        }
    }

    /// 下一未完成里程碑序号；若已全部完成则返回最后一步。
    private func firstIncompleteMilestoneIndex(for level: ExpeditionGeneratedLevel) -> Int {
        let rows = expeditionMilestoneRows(for: level)
        if let idx = rows.firstIndex(where: { !$0.isDone }) { return idx }
        return max(0, rows.count - 1)
    }

    private func fallbackMinutesForOrder(_ order: Int) -> Int {
        stagedLevels.first(where: { $0.order == order }).map { max(1, $0.estimatedMinutes) } ?? 30
    }

    private func requiredFocusSeconds(for order: Int) -> Int {
        ExpeditionLevelFocusTargetStore.requiredSeconds(
            source: source,
            order: order,
            fallbackMinutes: fallbackMinutesForOrder(order)
        )
    }

    private func accumulatedFocusSeconds(for level: ExpeditionGeneratedLevel) -> Int {
        levelBridgeAccumulatedSeconds(for: level)
    }

    /// 分关桥接专注达标才标记完成；未达标则纠正误标的 completed（如行动页整任务结算、历史脏数据）。
    @discardableResult
    private func refreshExpeditionFocusCompletion() -> Bool {
        var mutated = false
        for level in stagedLevels {
            guard let idx = taskIndexForLevel(level) else { continue }
            let bridgeSec = levelBridgeAccumulatedSeconds(for: level)
            let syncedSeconds = bridgeSec > 0 ? bridgeSec : nil
            if allTasks[idx].actualSeconds != syncedSeconds {
                allTasks[idx].actualSeconds = syncedSeconds
                mutated = true
            }
            let fully = levelMeetsFocusRequirement(for: level)
            if fully {
                if allTasks[idx].status != .completed {
                    allTasks[idx].status = .completed
                    allTasks[idx].completedAtTimeInterval = Date().timeIntervalSince1970
                    mutated = true
                }
            } else if allTasks[idx].status == .completed {
                allTasks[idx].status = bridgeSec > 0 ? .inProgress : .pending
                allTasks[idx].completedAtTimeInterval = nil
                mutated = true
            }
        }
        return mutated
    }

    private static let pendingLevelResumeAfterFocusKey = "pending_blueprint_territory_resume_level_order_v1"
    private static let pendingLevelRouteTabKey = InsightGoalBlueprintBridge.pendingLevelRouteTabKey

    private func resumeExpandedLevelPanelAfterFocusIfNeeded() {
        guard let order = UserDefaults.standard.object(forKey: Self.pendingLevelResumeAfterFocusKey) as? Int else { return }
        UserDefaults.standard.removeObject(forKey: Self.pendingLevelResumeAfterFocusKey)
        let tab = UserDefaults.standard.object(forKey: Self.pendingLevelRouteTabKey) as? Int ?? 1
        UserDefaults.standard.removeObject(forKey: Self.pendingLevelRouteTabKey)
        guard stagedLevels.contains(where: { $0.order == order }) else { return }
        levelRoutePresentation = LevelRoutePresentation(order: order, initialTab: tab)
    }

    /// 关卡卡片「开始作战」：对准下一未完成里程碑分条累计专注。
    private func startLevelFocus(level: ExpeditionGeneratedLevel) {
        guard !levelTaskCompleted(for: level) else { return }
        guard let taskIdx = taskIndexForLevel(level) else { return }
        let task = allTasks[taskIdx]
        let spec = levelMilestoneStepTargets(for: level)
        let stepIdx = firstIncompleteMilestoneIndex(for: level)
        let tgt = ExpeditionStepFocusBridge.stepTargetSecondsEffective(
            source: source,
            order: level.order,
            stepIndex: stepIdx,
            stepCount: spec.stepCount,
            levelEstimatedMinutes: spec.planMinutes
        )
        let acc = ExpeditionStepFocusBridge.accumulatedSeconds(source: source, order: level.order, stepIndex: stepIdx)
        let remaining = max(60, tgt - acc)
        ExpeditionStepFocusBridge.setPending(
            .init(
                sourceRaw: source.rawValue,
                levelOrder: level.order,
                stepIndex: stepIdx,
                taskId: task.id,
                stepTargetSeconds: remaining
            )
        )
        let m = max(1, (remaining + 59) / 60)
        NotificationCenter.default.post(
            name: .blueprintRequestOpenExpeditionMainTask,
            object: [
                "forceAbyss": false,
                "taskId": task.id,
                "stepMinutes": m,
                "returnToTerritoryAfterFocus": true,
                "territorySourceRaw": source.rawValue,
            ] as [String: Any]
        )
        UserDefaults.standard.set(level.order, forKey: Self.pendingLevelResumeAfterFocusKey)
    }

    private func applyFocusDurationTarget(order: Int, minutesText: String) {
        let parsed = Int(minutesText.trimmingCharacters(in: .whitespacesAndNewlines))
        let fallback = fallbackMinutesForOrder(order)
        let minutes = min(999, max(1, parsed ?? fallback))
        ExpeditionLevelFocusTargetStore.setRequiredMinutes(minutes, source: source, order: order)
        if refreshExpeditionFocusCompletion() {
            onPersist()
        }
    }

    private func addNewLevelBuilding() {
        let snap = blueprintStore.snapshot(for: source)
        let readiness = SOPAIService.expeditionReadinessForLevelGeneration(
            ultimateGoal: snap.ultimateGoal,
            pathMilestones: snap.pathMilestones,
            chatHistory: snap.chatMessages,
            quickDirectionJSON: snap.quickDirectionJSON,
            strategicDiagnosisJSON: snap.strategicDiagnosisJSON
        )
        if stagedLevels.count >= placements.count {
            return
        }
        if !readiness.ready {
            insufficientInfoMessage = readiness.hint
            showInsufficientInfoAlert = true
            showTerritoryPlanningChat = true
            return
        }
        showLevelDesignChat = true
    }

    private func milestoneCaption(for level: ExpeditionGeneratedLevel) -> String {
        let raw = level.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let base = raw.isEmpty ? milestoneFallbackTitle(for: level.order) : raw
        return base
            .replacingOccurrences(of: "：", with: " · ")
            .replacingOccurrences(of: ":", with: " · ")
    }

    private func milestoneFallbackTitle(for order: Int) -> String {
        "关卡 \(order)"
    }

    private func stageAsset(for order: Int) -> String {
        switch order {
        case 1: return ReplicaAsset.stage1
        case 2: return ReplicaAsset.stage2
        case 3: return ReplicaAsset.stage3
        case 4: return ReplicaAsset.stage4
        default: return ReplicaAsset.stage5
        }
    }

    private func reloadFromStore(animateReveal: Bool) {
        let snap = blueprintStore.snapshot(for: source)
        let stored = Array(snap.generatedLevels.sorted { $0.order < $1.order }.prefix(5))
        guard !stored.isEmpty else {
            stagedLevels = []
            hasGeneratedCurrentLevel = false
            revealedStageCount = 0
            levelRoutePresentation = nil
            levelOpsOrder = nil
            opsSheetSaveError = nil
            opsEditableStepMinuteLines = []
            return
        }
        stagedLevels = expeditionLevelsWithSyncedSteps(
            liveLevels: stored,
            storedLevels: stored,
            allTasks: allTasks,
            source: source
        )
        if stagedLevels != stored {
            blueprintStore.setGeneratedLevels(stagedLevels, for: source)
        }
        hasGeneratedCurrentLevel = true
        ensureTasksFromLevels(stagedLevels)
        if animateReveal {
            revealedStageCount = 0
            Task {
                for idx in 0..<stored.count {
                    try? await Task.sleep(nanoseconds: 230_000_000)
                    await MainActor.run {
                        revealedStageCount = idx + 1
                    }
                }
            }
        } else {
            revealedStageCount = stored.count
        }
    }

    private func applyGeneratedLevels(_ levels: [ExpeditionGeneratedLevel], animateReveal: Bool) {
        let normalized = Array(levels.sorted { $0.order < $1.order }.prefix(5))
        guard !normalized.isEmpty else { return }
        stagedLevels = normalized
        hasGeneratedCurrentLevel = true
        blueprintStore.setGeneratedLevels(normalized, for: source)
        ensureTasksFromLevels(normalized)
        if animateReveal {
            revealedStageCount = 0
            Task {
                for idx in 0..<normalized.count {
                    try? await Task.sleep(nanoseconds: 230_000_000)
                    await MainActor.run {
                        revealedStageCount = idx + 1
                    }
                }
            }
        } else {
            revealedStageCount = normalized.count
        }
    }

    private func persistStagedLevelsToStore() {
        guard hasGeneratedCurrentLevel, !stagedLevels.isEmpty else { return }
        blueprintStore.setGeneratedLevels(stagedLevels, for: source)
    }

    /// 为每个生成关卡挂一条行动主线任务；`attachedCardSteps` 存里程碑（本地贴合主题，后台再尝试 AI 精修）。
    private func ensureTasksFromLevels(_ levels: [ExpeditionGeneratedLevel]) {
        let theme = blueprintStore.displayName(for: source)
        let snap = blueprintStore.snapshot(for: source)
        var changed = false
        var refineJobs: [(ExpeditionGeneratedLevel, String, [String])] = []
        for level in levels {
            let title = level.title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !title.isEmpty else { continue }
            let localSteps = SOPAIService.localExpeditionLevelMilestones(
                territoryTheme: theme,
                ultimateGoal: snap.ultimateGoal,
                pathMilestones: snap.pathMilestones,
                levelTitle: level.title,
                levelDetail: level.detail
            )
            let stableId = expeditionLevelTaskId(source: source, order: level.order)
            if let idx = allTasks.firstIndex(where: { $0.id == stableId })
                ?? allTasks.firstIndex(where: { $0.source == source && $0.name == title })
            {
                if allTasks[idx].name != title {
                    allTasks[idx].name = title
                    changed = true
                }
                if allTasks[idx].attachedCardSteps == nil || allTasks[idx].attachedCardSteps?.isEmpty == true {
                    allTasks[idx].attachedCardSteps = localSteps
                    changed = true
                    refineJobs.append((level, title, localSteps))
                }
                let insightTrim = allTasks[idx].sourceInsight?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                if insightTrim.isEmpty {
                    allTasks[idx].sourceInsight = level.detail
                    changed = true
                }
            } else {
                let item = TaskItem(
                    id: stableId,
                    type: .mainLine,
                    source: source,
                    sourceTitle: theme,
                    sourceInsight: level.detail,
                    mainLineGoalTitle: theme,
                    completionStandard: completionStandardLine(from: level),
                    name: title,
                    estimatedMinutes: max(5, level.estimatedMinutes),
                    actualSeconds: nil,
                    illustration: "4ea0",
                    status: .pending,
                    difficulty: min(3, max(1, max(1, level.estimatedMinutes / 15))),
                    attachedCardSteps: localSteps
                )
                allTasks.append(item)
                changed = true
                refineJobs.append((level, title, localSteps))
            }
        }
        let focusChanged = refreshExpeditionFocusCompletion()
        if changed || focusChanged { onPersist() }
        for job in refineJobs {
            scheduleAIMilestoneRefinement(level: job.0, taskTitle: job.1, baselineSteps: job.2)
        }
    }

    /// 在仍保留「刚写入的本地里程碑」时，用模型结果覆盖（用户若已改列表则放弃覆盖）。
    private func scheduleAIMilestoneRefinement(level: ExpeditionGeneratedLevel, taskTitle: String, baselineSteps: [String]) {
        let theme = blueprintStore.displayName(for: source)
        let snap = blueprintStore.snapshot(for: source)
        let capturedTitle = taskTitle
        Task {
            let execution = await applicationAI.expeditionGenerateLevelMilestones(
                territoryTheme: theme,
                ultimateGoal: snap.ultimateGoal,
                pathMilestones: snap.pathMilestones,
                levelTitle: level.title,
                levelDetail: level.detail,
                estimatedMinutes: level.estimatedMinutes,
                source: "DragonLairTerritoryDetailPage.milestoneRefinement"
            )
            guard case .success(let refined) = execution else { return }
            await MainActor.run {
                guard let tIdx = allTasks.firstIndex(where: { $0.source == source && $0.name == capturedTitle }) else { return }
                let current = allTasks[tIdx].attachedCardSteps ?? []
                guard current == baselineSteps else { return }
                guard refined.count >= 3 else { return }
                allTasks[tIdx].attachedCardSteps = Array(refined.prefix(6))
                _ = refreshExpeditionFocusCompletion()
                onPersist()
            }
        }
    }

    private func completionStandardLine(from level: ExpeditionGeneratedLevel) -> String {
        let t = level.detail.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.hasPrefix("完成标准") { return t }
        return "完成标准：\(t)"
    }
}

// MARK: - 关卡详情（地图旁内联；专注累计达标后自动完成）

/// 蓝图页关卡卡片：进度 + 里程碑（名称与完成勾）+ 完成标准 +「开始作战」。
private struct ExpeditionLevelInlinePanel: View {
    let level: ExpeditionGeneratedLevel
    let milestones: [(title: String, isDone: Bool)]
    let requiredFocusSeconds: Int
    let accumulatedFocusSeconds: Int
    let milestoneDoneCount: Int
    let milestoneTotalCount: Int
    let isCompleted: Bool
    let onClose: () -> Void
    let onStartBattle: () -> Void

    private var levelProgress: Double {
        let req = max(1, requiredFocusSeconds)
        return min(1, max(0, Double(accumulatedFocusSeconds) / Double(req)))
    }

    private var progressPercentText: String {
        let pct = Int((levelProgress * 100).rounded())
        let total = max(1, milestoneTotalCount)
        return "\(pct)% (\(milestoneDoneCount)/\(total) 阶段)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 8) {
                Text("\(chapterOrdinal(level.order))：\(level.title)")
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundStyle(Color(red: 0.12, green: 0.14, blue: 0.18))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Button(action: onClose) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 22, weight: .semibold))
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(Color(red: 0.45, green: 0.48, blue: 0.52), Color(UIColor.secondarySystemFill))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)
            .padding(.bottom, 10)

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text("进度")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color(red: 0.22, green: 0.26, blue: 0.30))
                    levelFocusProgressTrack(progress: levelProgress, completed: isCompleted)
                    Text(progressPercentText)
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundStyle(Color(red: 0.30, green: 0.34, blue: 0.40))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }

                if !milestones.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("阶段")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Color(red: 0.22, green: 0.26, blue: 0.30))
                        ForEach(Array(milestones.enumerated()), id: \.offset) { index, row in
                            HStack(alignment: .firstTextBaseline, spacing: 6) {
                                Text("\(index + 1)、")
                                    .font(.system(size: 12, weight: .heavy))
                                    .foregroundStyle(Color(red: 0.30, green: 0.34, blue: 0.40))
                                Text(row.title)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(Color(red: 0.24, green: 0.27, blue: 0.32))
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 4)
                                if row.isDone {
                                    Text("✓")
                                        .font(.system(size: 14, weight: .heavy))
                                        .foregroundStyle(Color(red: 0.18, green: 0.55, blue: 0.35))
                                }
                            }
                        }
                    }
                }

                Text(completionStandardLineStatic(from: level))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color(red: 0.28, green: 0.30, blue: 0.34))
                    .fixedSize(horizontal: false, vertical: true)

                if isCompleted {
                    Text("✅ 关卡已完成")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color(red: 0.18, green: 0.48, blue: 0.32))
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 10)

            Button(action: onStartBattle) {
                Text("开始作战")
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(
                                isCompleted
                                    ? Color(red: 0.55, green: 0.58, blue: 0.62)
                                    : Color(red: 0.20, green: 0.20, blue: 0.22)
                            )
                    )
            }
            .buttonStyle(.plain)
            .disabled(isCompleted)
            .padding(.horizontal, 14)
            .padding(.bottom, 14)
        }
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(red: 0.99, green: 0.97, blue: 0.92))
                .shadow(color: .black.opacity(0.22), radius: 10, y: 4)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.black.opacity(0.08), lineWidth: 1)
        )
    }

    private func chapterOrdinal(_ n: Int) -> String {
        let cn = ["零", "一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]
        guard n > 0, n < cn.count else { return "关卡\(n)" }
        return "关卡\(cn[n])"
    }

    private func levelFocusProgressTrack(progress: Double, completed: Bool) -> some View {
        let clamped = min(1, max(0, progress))
        return Capsule(style: .continuous)
            .fill(Color.black.opacity(0.10))
            .frame(height: 8)
            .frame(maxWidth: .infinity)
            .overlay(alignment: .leading) {
                Capsule(style: .continuous)
                    .fill(
                        completed
                            ? Color(red: 0.22, green: 0.69, blue: 0.40)
                            : Color(red: 0.25, green: 0.55, blue: 0.95)
                    )
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .mask(alignment: .leading) {
                        GeometryReader { proxy in
                            Capsule(style: .continuous)
                                .frame(width: max(0, proxy.size.width * clamped))
                        }
                    }
            }
    }
}

private extension View {
    /// 浅色输入框上强制深色字，避免深色模式下打字不可见。
    func expeditionFormFieldTextStyle() -> some View {
        self
            .foregroundColor(Color(red: 0.10, green: 0.12, blue: 0.16))
            .tint(Color(red: 0.18, green: 0.41, blue: 0.90))
            .colorScheme(.light)
    }
}

private func completionStandardLineStatic(from level: ExpeditionGeneratedLevel) -> String {
    let t = level.detail.trimmingCharacters(in: .whitespacesAndNewlines)
    if t.isEmpty { return "完成标准：按关卡目标推进并自检。" }
    if t.hasPrefix("完成标准") { return t }
    return "完成标准：\(t)"
}

private struct StageStepProgressBar: View {
    let progress: Double

    private var clampedProgress: Double {
        min(1, max(0, progress))
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule(style: .continuous)
                    .fill(Color.white.opacity(0.36))

                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.40, green: 0.83, blue: 0.50),
                                Color(red: 0.23, green: 0.64, blue: 0.96),
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: proxy.size.width * clampedProgress)
            }
        }
    }
}

private struct LevelDesignChatSheet: View {
    let source: TaskItemSource
    let onCancel: () -> Void
    let onGenerate: ([ExpeditionGeneratedLevel]) -> Void

    @ObservedObject private var blueprintStore = ExpeditionBlueprintStore.shared
    @Environment(\.applicationAI) private var ai
    @State private var input = ""
    @State private var messages: [ExpeditionChatMessage] = []
    @State private var isSending = false
    @State private var isGenerating = false
    @State private var readinessHint = ""
    @State private var applicationAIErrorText = ""

    private var readiness: (ready: Bool, hint: String) {
        let snap = blueprintStore.snapshot(for: source)
        return SOPAIService.expeditionReadinessForLevelGeneration(
            ultimateGoal: snap.ultimateGoal,
            pathMilestones: snap.pathMilestones,
            chatHistory: messages.isEmpty ? snap.chatMessages : messages,
            quickDirectionJSON: snap.quickDirectionJSON,
            strategicDiagnosisJSON: snap.strategicDiagnosisJSON
        )
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        scopeIntroCard
                        if !readinessHint.isEmpty {
                            Text(readinessHint)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.orange)
                                .padding(10)
                                .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
                        }
                        ForEach(messages) { m in
                            HStack {
                                if m.role == "user" { Spacer(minLength: 48) }
                                Text(m.content)
                                    .font(.system(size: 14))
                                    .padding(10)
                                    .background(m.role == "user" ? Color.blue.opacity(0.15) : Color(UIColor.secondarySystemBackground))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                if m.role != "user" { Spacer(minLength: 48) }
                            }
                        }
                    }
                    .padding()
                }
                Divider()
                HStack(spacing: 8) {
                    TextField("输入你的关卡目标…", text: $input)
                        .textFieldStyle(.roundedBorder)
                    Button("发送") {
                        Task { await send() }
                    }
                    .disabled(isSending || input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .padding()
            }
            .navigationTitle("关卡规划对话")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭", action: onCancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isGenerating ? "生成中…" : "生成关卡") {
                        Task { await generateLevels() }
                    }
                    .disabled(isGenerating || isSending || !readiness.ready)
                }
            }
            .onAppear {
                messages = blueprintStore.snapshot(for: source).chatMessages
                readinessHint = readiness.ready ? "" : readiness.hint
            }
            .onChange(of: messages.count) { _, _ in
                readinessHint = readiness.ready ? "" : readiness.hint
            }
        }
    }

    private var scopeIntroCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("本对话能做什么")
                .font(.system(size: 14, weight: .heavy))
            Text("根据你在本领地的目标、阻碍与资源，生成最多 5 个可执行关卡（含完成标准与关键动作）。")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
            Text("本对话不会做什么")
                .font(.system(size: 14, weight: .heavy))
                .padding(.top, 4)
            Text("不会直接替你完成任务、不会生成与对话无关的通用模板、不会在信息不足时硬生成关卡。")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
            Text("建议先聊清：终极目标 → 当前卡点 → 可投入时间/资源，再点「生成关卡」。")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color(red: 0.18, green: 0.42, blue: 0.78))
                .padding(.top, 4)
        }
        .padding(12)
        .background(Color(UIColor.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
    }

    private func send() async {
        let line = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !line.isEmpty else { return }
        isSending = true
        defer { isSending = false }
        let hist = messages
        let execution = await ai.expeditionPlanningReply(
            userLine: line,
            history: hist,
            source: "LevelDesignChatSheet.reply"
        )
        let reply: String
        switch execution {
        case .success(let value):
            applicationAIErrorText = ""
            reply = value
        case .failure(let error):
            applicationAIErrorText = error.userMessage
            readinessHint = error.userMessage
            return
        }
        let processed = ai.summarizeStrategicDiagnosisIfNeeded(reply)
        let userMsg = ExpeditionChatMessage(role: "user", content: line)
        let assistantMsg = ExpeditionChatMessage(role: "assistant", content: processed.displayText)
        messages.append(userMsg)
        messages.append(assistantMsg)
        blueprintStore.appendChat(userMsg, for: source)
        blueprintStore.appendChat(assistantMsg, for: source)
        if let diagnosisJSON = processed.diagnosisJSON {
            blueprintStore.updateStrategicDiagnosisJSON(diagnosisJSON, for: source)
        }
        input = ""
        readinessHint = readiness.ready ? "" : readiness.hint
    }

    private func generateLevels() async {
        guard readiness.ready else {
            readinessHint = readiness.hint
            return
        }
        isGenerating = true
        defer { isGenerating = false }

        let snap = blueprintStore.snapshot(for: source)
        let territory = blueprintStore.displayName(for: source)
        let execution = await ai.expeditionGenerateLevels(
            territoryTheme: territory,
            ultimateGoal: snap.ultimateGoal,
            pathMilestones: snap.pathMilestones,
            userFeedbackSignals: blueprintStore.recentAdaptiveFeedbackSignals(for: source),
            chatHistory: messages,
            quickDirectionJSON: snap.quickDirectionJSON,
            strategicDiagnosisJSON: snap.strategicDiagnosisJSON,
            source: "LevelDesignChatSheet.generateLevels"
        )
        switch execution {
        case .success(let levels):
            applicationAIErrorText = ""
            await MainActor.run { onGenerate(levels) }
        case .failure(let error):
            applicationAIErrorText = error.userMessage
            readinessHint = error.userMessage
        }
    }
}

private struct TerritoryPlanningChatSheet: View {
    let source: TaskItemSource
    let onClose: () -> Void

    @ObservedObject private var blueprintStore = ExpeditionBlueprintStore.shared
    @Environment(\.applicationAI) private var ai
    @State private var input = ""
    @State private var isSending = false
    @State private var isExtracting = false
    @State private var applicationAIErrorText = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("领地规划对话")
                                .font(.system(size: 14, weight: .heavy))
                            Text("功能范围：厘清本领地的终极目标与路径里程碑。整理完成后，才能进入「生成关卡」。")
                                .font(.system(size: 13))
                                .foregroundStyle(.secondary)
                            Text("不会直接生成关卡或填充模板名称。")
                                .font(.system(size: 13))
                                .foregroundStyle(.secondary)
                        }
                        .padding(12)
                        .background(Color(UIColor.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))

                        ForEach(blueprintStore.snapshot(for: source).chatMessages) { m in
                            HStack {
                                if m.role == "user" { Spacer(minLength: 48) }
                                Text(m.content)
                                    .font(.system(size: 14))
                                    .padding(10)
                                    .background(m.role == "user" ? Color.blue.opacity(0.15) : Color(UIColor.secondarySystemBackground))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                if m.role != "user" { Spacer(minLength: 48) }
                            }
                        }
                    }
                    .padding()
                }
                Divider()
                HStack(spacing: 8) {
                    TextField("输入你的想法…", text: $input, axis: .vertical)
                        .lineLimit(1 ... 4)
                        .textFieldStyle(.roundedBorder)
                    Button("发送") {
                        Task { await send() }
                    }
                    .disabled(isSending || input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .padding()
            }
            .navigationTitle("领地规划")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭", action: onClose)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isExtracting ? "整理中…" : "整理为路径") {
                        Task { await extractPlan() }
                    }
                    .disabled(isExtracting || blueprintStore.snapshot(for: source).chatMessages.isEmpty)
                }
            }
        }
    }

    private func send() async {
        let line = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !line.isEmpty else { return }
        isSending = true
        defer { isSending = false }
        let hist = blueprintStore.snapshot(for: source).chatMessages
        let execution = await ai.expeditionPlanningReply(
            userLine: line,
            history: hist,
            source: "TerritoryPlanningChatSheet.reply"
        )
        let reply: String
        switch execution {
        case .success(let value):
            applicationAIErrorText = ""
            reply = value
        case .failure(let error):
            applicationAIErrorText = error.userMessage
            return
        }
        let processed = ai.summarizeStrategicDiagnosisIfNeeded(reply)
        blueprintStore.appendChat(ExpeditionChatMessage(role: "user", content: line), for: source)
        blueprintStore.appendChat(ExpeditionChatMessage(role: "assistant", content: processed.displayText), for: source)
        if let diagnosisJSON = processed.diagnosisJSON {
            blueprintStore.updateStrategicDiagnosisJSON(diagnosisJSON, for: source)
        }
        input = ""
    }

    private func extractPlan() async {
        isExtracting = true
        defer { isExtracting = false }
        let hist = blueprintStore.snapshot(for: source).chatMessages
        let execution = await ai.expeditionExtractPlan(
            history: hist,
            source: "TerritoryPlanningChatSheet.extractPlan"
        )
        let result: (ultimate: String, milestones: [String])
        switch execution {
        case .success(let value):
            applicationAIErrorText = ""
            result = value
        case .failure(let error):
            applicationAIErrorText = error.userMessage
            return
        }
        blueprintStore.updatePlan(ultimateGoal: result.ultimate, pathMilestones: result.milestones, for: source)
        onClose()
    }
}
