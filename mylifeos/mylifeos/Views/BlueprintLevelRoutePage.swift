//
//  BlueprintLevelRoutePage.swift
//  mylifeos
//
//  领地建筑物 → 关卡路线 / 关键动作 / 阶段复盘（全页底图 e0a，动作图标 494 / 6b7 / fd95）
//

import SwiftUI
import UIKit

// MARK: - Tokens

private enum BLR {
    static let ink = Color(red: 0.12, green: 0.16, blue: 0.24)
    static let inkSoft = Color(red: 0.38, green: 0.44, blue: 0.52)
    static let muted = Color(red: 0.55, green: 0.58, blue: 0.64)
    static let primary = Color(red: 0.23, green: 0.47, blue: 0.96)
    static let primaryDeep = Color(red: 0.15, green: 0.36, blue: 0.86)
    static let success = Color(red: 0.18, green: 0.62, blue: 0.38)
    static let successSoft = Color(red: 0.22, green: 0.72, blue: 0.45)
    static let warnBg = Color(red: 1.0, green: 0.97, blue: 0.88)
    static let cardBg = Color.white
    static let pageBg = Color(red: 0.95, green: 0.97, blue: 1.0)
    static let tabRail = Color(red: 0.94, green: 0.96, blue: 0.99)

    /// 全页背景（含地图区与底部卡片后方）
    static let pageBackground = "e0a"
    static let mapBackground = pageBackground
    static let markerGreenFlag = "fd95"
    static let markerRedFlag = "6b7"
    static let markerLocked = "494"

    /// e0a 旗帜锚点（归一化 0–1）；参考图 01–05 网格布局
    static let routeMarkerPositions: [(CGFloat, CGFloat)] = [
        (0.20, 0.36), // 01 左上
        (0.48, 0.26), // 02 中上
        (0.78, 0.36), // 03 右上
        (0.20, 0.56), // 04 左下
        (0.48, 0.56), // 05 正中
        (0.78, 0.56), // 06 右下
    ]

    /// 虚线路径：01→02→03→05→04（5 关时）；含第 6 关时走 06
    static let routePathConnectionOrder: [Int] = [1, 2, 3, 5, 4, 6]

    /// 节点整体 `.position` 偏移，使旗帜/锁图标中心落在锚点（标签在图标上方，进度在下方）
    static func markerLayoutYOffset(scale s: CGFloat, showsProgress: Bool) -> CGFloat {
        let markerSide = 58 * s
        let labelBlock: CGFloat = 40 * s
        let progressBlock: CGFloat = showsProgress ? 22 * s : 0
        let gap: CGFloat = 4 * s
        let total = labelBlock + gap + markerSide + gap + progressBlock
        let flagCenterFromTop = labelBlock + gap + markerSide / 2
        return flagCenterFromTop - total / 2
    }

    // 全页统一字号阶梯（× scale）：顶栏 / 阶段卡 / Tab / 关卡卡 / 地图 共用
    static let navTitle: CGFloat = 17
    static let sectionTitle: CGFloat = 18
    static let cardTitle: CGFloat = 18
    static let label: CGFloat = 14
    static let bodyPrimary: CGFloat = 16
    static let bodySecondary: CGFloat = 16
    static let tabTitleFont: CGFloat = 15
    static let tabIconFont: CGFloat = 15
    static let caption: CGFloat = 13
    static let mapNodeLabel: CGFloat = 12

    /// 地图底图下端海水色（与 e0a 岛屿图底部采样一致）
    static let mapOceanFill = Color(red: 0.42, green: 0.76, blue: 0.92)

    static func scale(_ width: CGFloat) -> CGFloat { GamePageTypography.scale(for: width) }

    static func uiFont(size: CGFloat, scale s: CGFloat, weight: Font.Weight, rounded: Bool = false) -> Font {
        .system(size: size * s, weight: weight, design: rounded ? .rounded : .default)
    }

    static func fontNavTitle(scale s: CGFloat) -> Font {
        uiFont(size: navTitle, scale: s, weight: .heavy, rounded: true)
    }

    static func fontSectionTitle(scale s: CGFloat) -> Font {
        uiFont(size: sectionTitle, scale: s, weight: .heavy, rounded: true)
    }

    static func fontCardTitle(scale s: CGFloat) -> Font {
        uiFont(size: cardTitle, scale: s, weight: .heavy, rounded: true)
    }

    static func fontLabel(scale s: CGFloat) -> Font {
        uiFont(size: label, scale: s, weight: .heavy)
    }

    static func fontBody(scale s: CGFloat) -> Font {
        uiFont(size: bodyPrimary, scale: s, weight: .semibold)
    }

    static func fontCaption(scale s: CGFloat) -> Font {
        uiFont(size: caption, scale: s, weight: .semibold)
    }

    static func fontTab(scale s: CGFloat, active: Bool) -> Font {
        uiFont(size: tabTitleFont, scale: s, weight: active ? .heavy : .semibold, rounded: true)
    }

    static func mapImageAspectRatio() -> CGFloat {
        guard let img = UIImage(named: mapBackground), img.size.width > 0 else { return 0.82 }
        return img.size.height / img.size.width
    }
}

/// 卡片内正文约 2–3 行（按手机宽度估算字符数截断）
private func blrCompactLines(_ text: String, maxChars: Int = 78) -> String {
    let t = text
        .replacingOccurrences(of: "\n", with: " ")
        .trimmingCharacters(in: .whitespacesAndNewlines)
    guard t.count > maxChars else { return t }
    return String(t.prefix(maxChars)).trimmingCharacters(in: .whitespaces) + "…"
}

private struct RouteMapNode: Identifiable {
    /// 地图槽位 01…06（决定锚点位置）
    let mapSlot: Int
    /// 领地关卡序号（点选后驱动底部 Tab）
    let order: Int
    let title: String
    let state: NodeState

    enum NodeState {
        case completed
        case current(progress: Int)
        /// 已生成关卡、尚未开始（锁图标，可点选预览）
        case pending
        /// 领地尚未生成该关
        case locked
    }

    var id: Int { order }

    var isUnrevealed: Bool {
        if case .locked = state { return true }
        return false
    }
}

private struct KeyActionRowModel: Identifiable {
    let id: Int
    let iconSymbol: String
    let iconTint: Color
    let iconBg: Color
    let title: String
    let effect: String
    let status: Status
    let progressPercent: Int?
    let estimatedMinutes: Int

    enum Status {
        case completed
        case inProgress
        case pending
    }
}

private struct KeyActionEditContext: Identifiable {
    let levelOrder: Int
    let stepIndex: Int
    var id: String { "\(levelOrder)-\(stepIndex)" }
}

private struct ReviewGridCell: Identifiable {
    let id: String
    let icon: String
    let iconTint: Color
    let iconBg: Color
    let title: String
    let lines: [String]
    let footerLink: String?
}

/// 点击卡片/行后展示的完整正文弹窗
private struct BLRTextDetailPayload: Identifiable {
    let id: String
    let title: String
    let body: String
}

// MARK: - Page

struct BlueprintLevelRoutePage: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.applicationIntent) private var applicationIntent

    let source: TaskItemSource
    let level: ExpeditionGeneratedLevel
    @Binding var allLevels: [ExpeditionGeneratedLevel]
    @Binding var allTasks: [TaskItem]
    let onClose: () -> Void
    let onStartBattle: (ExpeditionGeneratedLevel) -> Void

    @State private var selectedTab = 1
    @State private var selectedNodeOrder: Int
    /// 本关「关键动作」中的序号（动作一、动作二…）。
    @State private var selectedPathPhaseIndex: Int
    @State private var expandedTextDetail: BLRTextDetailPayload?
    /// 底部「关卡路线 / 关键动作 / 关卡复盘」卡片是否展开
    @State private var isDetailCardExpanded = true
    @State private var keyActionEditContext: KeyActionEditContext?
    @State private var keyActionEditTitleDraft: String = ""
    private var isProMember: Bool { applicationIntent.productionFlowViewState.isProMember }
    @State private var showReviewPaywall = false
    @State private var pendingDeleteKeyActionIndex: Int?
    @State private var stepMinuteDraftByKey: [String: String] = [:]

    /// 底部白卡片顶边（略下移，避免与地图叠层裁切首行内容）
    private let cardTopRatio: CGFloat = 0.56

    /// 单击建筑物进入的关卡（与双击阶段操作为同一建筑物）
    private var anchorLevelOrder: Int { level.order }

    init(
        source: TaskItemSource,
        level: ExpeditionGeneratedLevel,
        allLevels: Binding<[ExpeditionGeneratedLevel]>,
        allTasks: Binding<[TaskItem]>,
        initialSelectedTab: Int = 1,
        onClose: @escaping () -> Void,
        onStartBattle: @escaping (ExpeditionGeneratedLevel) -> Void
    ) {
        self.source = source
        self.level = level
        self._allLevels = allLevels
        self._allTasks = allTasks
        self.onClose = onClose
        self.onStartBattle = onStartBattle
        _selectedTab = State(initialValue: min(max(0, initialSelectedTab), 2))
        _selectedNodeOrder = State(initialValue: level.order)
        _selectedPathPhaseIndex = State(initialValue: 0)
    }

    private var scale: CGFloat { BLR.scale(UIScreen.main.bounds.width) }

    /// 与领地页 `stagedLevels` 实时同步（Binding），并回填任务步骤到 `milestoneSteps`。
    private var effectiveLevels: [ExpeditionGeneratedLevel] {
        expeditionLevelsWithSyncedSteps(
            liveLevels: allLevels,
            storedLevels: applicationIntent.expeditionSnapshot(for: source).generatedLevels,
            allTasks: allTasks,
            source: source
        )
    }

    /// 领地已生成的关卡序号（按 order 排序，最多 6 个地图节点）
    private var revealedNodeOrders: [Int] {
        let orders = effectiveLevels.map(\.order).sorted()
        return orders.isEmpty ? [level.order] : orders
    }

    /// 当前应推进的关卡：第一个未达标的已生成关
    private var frontierOrder: Int {
        let sorted = effectiveLevels.sorted { $0.order < $1.order }
        for lv in sorted {
            if levelProgress(for: lv.order).fraction < 0.999 { return lv.order }
        }
        return sorted.last?.order ?? level.order
    }

    private func isNodeSelectable(_ order: Int) -> Bool {
        effectiveLevels.contains(where: { $0.order == order })
    }

    private func mapNodeState(for order: Int) -> RouteMapNode.NodeState {
        guard isNodeSelectable(order) else { return .locked }
        let prog = levelProgress(for: order)
        let pct = Int((prog.fraction * 100).rounded())
        if prog.fraction >= 0.999 { return .completed }
        if prog.fraction > 0 { return .current(progress: pct) }
        if order == frontierOrder { return .current(progress: pct) }
        return .pending
    }

    private var snapshot: ExpeditionTerritorySnapshot {
        applicationIntent.expeditionSnapshot(for: source)
    }

    private var selectedLevel: ExpeditionGeneratedLevel? {
        effectiveLevels.first(where: { $0.order == selectedNodeOrder })
    }

    private func requiredFocusSeconds(for order: Int, fallbackMinutes: Int) -> Int {
        ExpeditionLevelFocusTargetStore.requiredSeconds(
            source: source,
            order: order,
            fallbackMinutes: max(1, fallbackMinutes)
        )
    }

    private struct PathPhaseOption: Identifiable {
        let index: Int
        let label: String
        let goal: String
        /// 对应地图旗帜节点序号（01…）
        let linkedOrder: Int

        var id: Int { index }
    }

    /// 顶栏「当前关键动作」= 本建筑物在「关卡编辑」里配置的动作（动作一、动作二…）。
    private var pathPhaseOptions: [PathPhaseOption] {
        levelStepPhaseOptions(for: anchorLevelOrder)
    }

    private func levelStepPhaseOptions(for order: Int) -> [PathPhaseOption] {
        let lv = effectiveLevels.first(where: { $0.order == order }) ?? level
        var steps = expeditionLevelStepTitles(level: lv, allTasks: allTasks, source: source)
        if steps.isEmpty {
            steps = expeditionDeriveStepTitles(from: lv)
        }
        guard !steps.isEmpty else {
            return [
                PathPhaseOption(
                    index: 0,
                    label: actionCompactName(for: 0),
                    goal: lv.detail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ? lv.title
                        : lv.detail,
                    linkedOrder: order
                ),
            ]
        }
        return steps.enumerated().map { i, title in
            PathPhaseOption(
                index: i,
                label: actionCompactName(for: i),
                goal: title,
                linkedOrder: order
            )
        }
    }

    private var selectedPathPhase: PathPhaseOption? {
        let options = pathPhaseOptions
        guard !options.isEmpty else { return nil }
        let idx = min(max(0, selectedPathPhaseIndex), options.count - 1)
        return options[idx]
    }

    /// 底部 Tab 随地图旗帜选中的关卡；顶部「当前关键动作」决定各关在本动作下的进度与文案。
    private var activeLevelOrder: Int {
        selectedNodeOrder
    }

    private func chinesePhaseOrdinal(_ n: Int) -> String {
        switch n {
        case 1: return "一"
        case 2: return "二"
        case 3: return "三"
        case 4: return "四"
        case 5: return "五"
        case 6: return "六"
        default: return "\(n)"
        }
    }

    private func syncMilestoneStepsToBlueprintStore() {
        let merged = effectiveLevels
        Task { _ = await applicationIntent.setExpeditionLevels(merged, for: source) }
        allLevels = merged
    }

    private func selectPathPhase(_ option: PathPhaseOption) {
        withAnimation(.easeInOut(duration: 0.22)) {
            selectedPathPhaseIndex = option.index
            if !isNodeSelectable(selectedNodeOrder) {
                selectedNodeOrder = anchorLevelOrder
            }
        }
    }

    /// 单击地图旗帜：在保持顶部阶段不变的前提下切换当前关卡。
    private func selectMapNode(order: Int) {
        guard isNodeSelectable(order) else { return }
        withAnimation(.easeInOut(duration: 0.22)) {
            selectedNodeOrder = order
        }
    }

    private func clampSelectedNodeToRevealedLevels() {
        if isNodeSelectable(selectedNodeOrder) { return }
        selectedNodeOrder = revealedNodeOrders.contains(anchorLevelOrder)
            ? anchorLevelOrder
            : (revealedNodeOrders.first ?? anchorLevelOrder)
    }

    private func applyInitialPhaseOneContext() {
        selectedPathPhaseIndex = 0
        selectedNodeOrder = anchorLevelOrder
    }

    private func actionCompactName(for index: Int) -> String {
        "动作\(chinesePhaseOrdinal(index + 1))"
    }

    private func presentSelectedPhaseGoalDetail() {
        let name = selectedPathPhase?.label ?? actionCompactName(for: selectedPathPhaseIndex)
        let body = selectedPathPhase?.goal.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        presentTextDetail(id: "phase-goal-\(anchorLevelOrder)-\(selectedPathPhaseIndex)", title: name, body: body)
    }

    private func currentStepGoalText(for order: Int) -> String {
        let lv = effectiveLevels.first(where: { $0.order == order }) ?? level
        var steps = expeditionLevelStepTitles(level: lv, allTasks: allTasks, source: source)
        if steps.isEmpty { steps = expeditionDeriveStepTitles(from: lv) }
        let idx = min(max(0, selectedPathPhaseIndex), max(0, steps.count - 1))
        if steps.isEmpty { return lv.detail.isEmpty ? lv.title : lv.detail }
        return steps[idx]
    }

    private var currentStageCompactTitle: String {
        if let phase = selectedPathPhase {
            return phase.label
        }
        if let idx = pathPhaseOptions.firstIndex(where: { $0.linkedOrder == selectedNodeOrder }) {
            return actionCompactName(for: idx)
        }
        return actionCompactName(for: selectedPathPhaseIndex)
    }

    private func nodeTitle(for order: Int) -> String {
        if let lv = effectiveLevels.first(where: { $0.order == order }) {
            let t = lv.title.trimmingCharacters(in: .whitespacesAndNewlines)
            return t.isEmpty ? "关卡 \(order)" : t
        }
        return "待解锁关卡"
    }

    /// 地图节点短标题（详细说明在底部卡片）。
    private func nodeShortTitle(for order: Int) -> String {
        let full = nodeTitle(for: order)
        if let derived = deriveMapShortTitle(from: full) {
            return derived
        }
        return full
    }

    /// 地图旗帜上方文案：当前阶段下该关步骤标题（参考图长标签）
    private func mapNodeLabel(for order: Int) -> String {
        let lv = effectiveLevels.first(where: { $0.order == order }) ?? level
        var steps = expeditionLevelStepTitles(level: lv, allTasks: allTasks, source: source)
        if steps.isEmpty { steps = expeditionDeriveStepTitles(from: lv) }
        let idx = min(max(0, selectedPathPhaseIndex), max(0, steps.count - 1))
        if !steps.isEmpty, idx < steps.count {
            return blrCompactLines(steps[idx], maxChars: 22)
        }
        return nodeShortTitle(for: order)
    }

    private func levelProgress(for order: Int) -> (fraction: Double, done: Int, total: Int) {
        let lv = effectiveLevels.first(where: { $0.order == order }) ?? level
        let titles = expeditionLevelStepTitles(level: lv, allTasks: allTasks, source: source)
        let planM = max(1, requiredFocusSeconds(for: order, fallbackMinutes: lv.estimatedMinutes) / 60)
        let n = max(1, titles.count)
        var done = 0
        var accWeighted = 0
        var reqTotal = 0
        for idx in 0..<n {
            let tgt = ExpeditionStepFocusBridge.stepTargetSecondsEffective(
                source: source,
                order: order,
                stepIndex: idx,
                stepCount: n,
                levelEstimatedMinutes: planM
            )
            let acc = ExpeditionStepFocusBridge.accumulatedSeconds(source: source, order: order, stepIndex: idx)
            reqTotal += tgt
            accWeighted += min(acc, tgt)
            if acc >= tgt { done += 1 }
        }
        let fraction = reqTotal > 0 ? min(1, max(0, Double(accWeighted) / Double(reqTotal))) : 0
        return (fraction, done, n)
    }

    private var stageProgress: (fraction: Double, done: Int, total: Int) {
        phaseStepProgress(for: selectedNodeOrder, phaseIndex: selectedPathPhaseIndex)
    }

    /// 顶部选定阶段后，已生成关卡按 01… 槽位落在地图上。
    private var mapNodes: [RouteMapNode] {
        let orders = Array(revealedNodeOrders.prefix(BLR.routeMarkerPositions.count))
        return orders.enumerated().map { idx, order in
            RouteMapNode(
                mapSlot: idx + 1,
                order: order,
                title: mapNodeLabel(for: order),
                state: mapPhaseStepNodeState(levelOrder: order)
            )
        }
    }

    /// 当前顶部关键动作下，某一关卡对应步骤的进度与旗标状态（仅一个「进行中」旗帜发光）。
    private func mapPhaseStepNodeState(levelOrder: Int) -> RouteMapNode.NodeState {
        guard isNodeSelectable(levelOrder) else { return .locked }
        let lv = effectiveLevels.first(where: { $0.order == levelOrder }) ?? level
        var steps = expeditionLevelStepTitles(level: lv, allTasks: allTasks, source: source)
        if steps.isEmpty { steps = expeditionDeriveStepTitles(from: lv) }
        let n = max(1, steps.count)
        let phaseIdx = min(max(0, selectedPathPhaseIndex), n - 1)
        let planM = max(1, requiredFocusSeconds(for: levelOrder, fallbackMinutes: lv.estimatedMinutes) / 60)
        let tgt = ExpeditionStepFocusBridge.stepTargetSecondsEffective(
            source: source,
            order: levelOrder,
            stepIndex: phaseIdx,
            stepCount: n,
            levelEstimatedMinutes: planM
        )
        let acc = ExpeditionStepFocusBridge.accumulatedSeconds(
            source: source,
            order: levelOrder,
            stepIndex: phaseIdx
        )
        let pct = tgt > 0 ? min(99, Int((Double(acc) / Double(tgt) * 100).rounded())) : 0
        if acc >= tgt { return .completed }
        let frontierStep = firstIncompleteStepIndex(levelOrder: levelOrder, stepCount: n)
        if levelOrder == frontierOrder && phaseIdx == frontierStep {
            return .current(progress: pct)
        }
        return .pending
    }

    /// 地图上唯一应发光的节点（当前推进关 × 当前关键动作）。
    private var glowingMapNodeOrder: Int? {
        mapNodes.first(where: { node in
            if case .current = node.state { return true }
            return false
        })?.order
    }

    private func phaseStepProgress(for order: Int, phaseIndex: Int) -> (fraction: Double, done: Int, total: Int) {
        guard isNodeSelectable(order) else { return (0, 0, 1) }
        let lv = effectiveLevels.first(where: { $0.order == order }) ?? level
        var steps = expeditionLevelStepTitles(level: lv, allTasks: allTasks, source: source)
        if steps.isEmpty { steps = expeditionDeriveStepTitles(from: lv) }
        let n = max(1, steps.count)
        let idx = min(max(0, phaseIndex), n - 1)
        let planM = max(1, requiredFocusSeconds(for: order, fallbackMinutes: lv.estimatedMinutes) / 60)
        let tgt = ExpeditionStepFocusBridge.stepTargetSecondsEffective(
            source: source,
            order: order,
            stepIndex: idx,
            stepCount: n,
            levelEstimatedMinutes: planM
        )
        let acc = ExpeditionStepFocusBridge.accumulatedSeconds(source: source, order: order, stepIndex: idx)
        let fraction = tgt > 0 ? min(1, max(0, Double(acc) / Double(tgt))) : 0
        var done = 0
        for stepIdx in 0..<n {
            let stepTgt = ExpeditionStepFocusBridge.stepTargetSecondsEffective(
                source: source,
                order: order,
                stepIndex: stepIdx,
                stepCount: n,
                levelEstimatedMinutes: planM
            )
            let stepAcc = ExpeditionStepFocusBridge.accumulatedSeconds(
                source: source,
                order: order,
                stepIndex: stepIdx
            )
            if stepAcc >= stepTgt { done += 1 }
        }
        return (fraction, done, n)
    }

    private var keyActions: [KeyActionRowModel] {
        let order = selectedNodeOrder
        let lv = effectiveLevels.first(where: { $0.order == order }) ?? level
        var titles = expeditionLevelStepTitles(level: lv, allTasks: allTasks, source: source)
        if titles.isEmpty { titles = expeditionDeriveStepTitles(from: lv) }
        let effects = keyActionEffects(for: lv, stepTitles: titles)
        let planM = max(1, requiredFocusSeconds(for: order, fallbackMinutes: lv.estimatedMinutes) / 60)
        let n = max(1, titles.count)
        let firstOpen = firstIncompleteStepIndex(levelOrder: order, stepCount: n)

        return (0..<n).map { idx in
            let title = idx < titles.count ? titles[idx] : (titles.first ?? lv.title)
            let tgt = ExpeditionStepFocusBridge.stepTargetSecondsEffective(
                source: source,
                order: order,
                stepIndex: idx,
                stepCount: n,
                levelEstimatedMinutes: planM
            )
            let acc = ExpeditionStepFocusBridge.accumulatedSeconds(source: source, order: order, stepIndex: idx)
            let status: KeyActionRowModel.Status
            let progress: Int?
            if acc >= tgt {
                status = .completed
                progress = nil
            } else if idx == firstOpen {
                status = .inProgress
                progress = tgt > 0 ? min(99, Int((Double(acc) / Double(tgt) * 100).rounded())) : 0
            } else if idx < firstOpen {
                status = .completed
                progress = nil
            } else {
                status = .pending
                progress = nil
            }
            let icon = keyActionIconStyle(index: idx, status: status)
            let estMinutes = max(
                1,
                ExpeditionStepFocusBridge.stepTargetSecondsEffective(
                    source: source,
                    order: order,
                    stepIndex: idx,
                    stepCount: n,
                    levelEstimatedMinutes: planM
                ) / 60
            )
            return KeyActionRowModel(
                id: idx,
                iconSymbol: icon.symbol,
                iconTint: icon.tint,
                iconBg: icon.bg,
                title: title,
                effect: effects[min(idx, effects.count - 1)],
                status: status,
                progressPercent: progress,
                estimatedMinutes: estMinutes
            )
        }
    }

    private func stepMinuteFieldKey(levelOrder: Int, stepIndex: Int) -> String {
        "\(source.rawValue)-\(levelOrder)-\(stepIndex)"
    }

    private func milestoneTitles(for levelOrder: Int) -> [String] {
        let lv = effectiveLevels.first(where: { $0.order == levelOrder }) ?? level
        var titles = expeditionLevelStepTitles(level: lv, allTasks: allTasks, source: source)
        if titles.isEmpty { titles = expeditionDeriveStepTitles(from: lv) }
        return titles
    }

    private func applyMilestoneTitles(_ titles: [String], for levelOrder: Int) {
        guard !titles.isEmpty,
              let idx = allLevels.firstIndex(where: { $0.order == levelOrder }) else { return }
        var levels = allLevels
        levels[idx].milestoneSteps = titles
        let body = titles.joined(separator: "。")
        if !body.isEmpty {
            levels[idx].detail = body + "。"
        }
        levels = expeditionLevelsWithSyncedSteps(
            liveLevels: levels,
            storedLevels: applicationIntent.expeditionSnapshot(for: source).generatedLevels,
            allTasks: allTasks,
            source: source
        )
        if let tIdx = expeditionLevelTaskIndex(level: levels[idx], allTasks: allTasks, source: source) {
            allTasks[tIdx].attachedCardSteps = titles
            let d = levels[idx].detail.trimmingCharacters(in: .whitespacesAndNewlines)
            if !d.isEmpty {
                allTasks[tIdx].sourceInsight = d
            }
        }
        allLevels = levels
        syncMilestoneStepsToBlueprintStore()
    }

    private func refreshLevelEstimatedMinutesFromSteps(levelOrder: Int) {
        let titles = milestoneTitles(for: levelOrder)
        let n = max(1, titles.count)
        var totalMinutes = 0
        for i in 0..<n {
            let lv = effectiveLevels.first(where: { $0.order == levelOrder }) ?? level
            let planM = max(1, requiredFocusSeconds(for: levelOrder, fallbackMinutes: lv.estimatedMinutes) / 60)
            let sec = ExpeditionStepFocusBridge.stepTargetSecondsEffective(
                source: source,
                order: levelOrder,
                stepIndex: i,
                stepCount: n,
                levelEstimatedMinutes: planM
            )
            totalMinutes += max(1, sec / 60)
        }
        guard let idx = allLevels.firstIndex(where: { $0.order == levelOrder }) else { return }
        allLevels[idx].estimatedMinutes = max(1, totalMinutes)
        syncMilestoneStepsToBlueprintStore()
    }

    private func persistKeyActionMinutes(levelOrder: Int, stepIndex: Int, minutes: Int) {
        let titles = milestoneTitles(for: levelOrder)
        let n = max(1, titles.count)
        let m = min(999, max(1, minutes))
        ExpeditionStepFocusBridge.setStepTargetOverrideSeconds(
            source: source,
            order: levelOrder,
            stepIndex: stepIndex,
            seconds: m * 60
        )
        refreshLevelEstimatedMinutesFromSteps(levelOrder: levelOrder)
    }

    private func beginEditKeyAction(stepIndex: Int) {
        let titles = milestoneTitles(for: activeLevelOrder)
        guard titles.indices.contains(stepIndex) else { return }
        keyActionEditTitleDraft = titles[stepIndex]
        keyActionEditContext = KeyActionEditContext(levelOrder: activeLevelOrder, stepIndex: stepIndex)
    }

    private func saveKeyActionEdit() {
        guard let ctx = keyActionEditContext else { return }
        let trimmed = keyActionEditTitleDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var titles = milestoneTitles(for: ctx.levelOrder)
        guard titles.indices.contains(ctx.stepIndex) else { return }
        titles[ctx.stepIndex] = trimmed
        applyMilestoneTitles(titles, for: ctx.levelOrder)
        keyActionEditContext = nil
    }

    private func deleteKeyAction(at stepIndex: Int, levelOrder: Int) {
        var titles = milestoneTitles(for: levelOrder)
        guard titles.count > 1, titles.indices.contains(stepIndex) else { return }
        let oldCount = titles.count
        var minutes: [Int] = (0..<oldCount).map { idx in
            let lv = effectiveLevels.first(where: { $0.order == levelOrder }) ?? level
            let planM = max(1, requiredFocusSeconds(for: levelOrder, fallbackMinutes: lv.estimatedMinutes) / 60)
            return max(
                1,
                ExpeditionStepFocusBridge.stepTargetSecondsEffective(
                    source: source,
                    order: levelOrder,
                    stepIndex: idx,
                    stepCount: oldCount,
                    levelEstimatedMinutes: planM
                ) / 60
            )
        }
        minutes.remove(at: stepIndex)
        titles.remove(at: stepIndex)
        ExpeditionStepFocusBridge.clearLevelData(source: source, order: levelOrder)
        applyMilestoneTitles(titles, for: levelOrder)
        for (i, m) in minutes.enumerated() {
            ExpeditionStepFocusBridge.setStepTargetOverrideSeconds(
                source: source,
                order: levelOrder,
                stepIndex: i,
                seconds: m * 60
            )
        }
        refreshLevelEstimatedMinutesFromSteps(levelOrder: levelOrder)
        if stepIndex == selectedPathPhaseIndex {
            selectedPathPhaseIndex = min(selectedPathPhaseIndex, max(0, titles.count - 1))
        } else if stepIndex < selectedPathPhaseIndex {
            selectedPathPhaseIndex = max(0, selectedPathPhaseIndex - 1)
        }
        stepMinuteDraftByKey = stepMinuteDraftByKey.filter { key, _ in
            !key.hasPrefix("\(source.rawValue)-\(levelOrder)-")
        }
    }

    private func keyActionIconStyle(
        index: Int,
        status: KeyActionRowModel.Status
    ) -> (symbol: String, tint: Color, bg: Color) {
        let symbols = [
            "book.closed.fill",
            "square.grid.2x2.fill",
            "doc.text.fill",
            "pencil.and.list.clipboard",
            "checkmark.seal.fill",
            "flag.fill",
        ]
        let symbol = symbols[index % symbols.count]
        switch status {
        case .completed:
            return (symbol, BLR.success, Color(red: 0.88, green: 0.97, blue: 0.90))
        case .inProgress:
            return (symbol, BLR.primary, Color(red: 0.90, green: 0.95, blue: 1.0))
        case .pending:
            return (symbol, BLR.muted, Color(red: 0.94, green: 0.95, blue: 0.96))
        }
    }

    private func firstIncompleteStepIndex(levelOrder: Int, stepCount: Int) -> Int {
        let lv = effectiveLevels.first(where: { $0.order == levelOrder }) ?? level
        let planM = max(1, requiredFocusSeconds(for: levelOrder, fallbackMinutes: lv.estimatedMinutes) / 60)
        let n = max(1, stepCount)
        for idx in 0..<n {
            let tgt = ExpeditionStepFocusBridge.stepTargetSecondsEffective(
                source: source,
                order: levelOrder,
                stepIndex: idx,
                stepCount: n,
                levelEstimatedMinutes: planM
            )
            let acc = ExpeditionStepFocusBridge.accumulatedSeconds(source: source, order: levelOrder, stepIndex: idx)
            if acc < tgt { return idx }
        }
        return max(0, n - 1)
    }

    var body: some View {
        GeometryReader { geo in
            let s = BLR.scale(geo.size.width)
            let mapH = mapDisplayHeight(
                width: geo.size.width,
                viewportHeight: geo.size.height,
                scale: s
            )
            let headerApprox = topChromeHeight(scale: s)
            let cardTopTarget = geo.size.height * cardTopRatio
            let bottomInset = AppSafeAreaInset.keyWindowBottom() + 12 * s

            let cardTopY = cardTopTarget
            /// 地图与底部卡片轻微叠层；滚动区从卡片顶边起算，避免首行被地图遮住
            let cardOverlap: CGFloat = 8 * s

            ZStack(alignment: .top) {
                pageBackgroundImage(width: geo.size.width, height: geo.size.height)
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                    .ignoresSafeArea()
                    .allowsHitTesting(false)

                VStack(spacing: 0) {
                    Color.clear.frame(height: headerApprox)
                    routeMapSection(scale: s, width: geo.size.width, height: mapH)
                        .contentShape(Rectangle())
                        .onTapGesture { collapseDetailCardIfExpanded() }
                    Spacer(minLength: 0)
                }
                .frame(height: cardTopY, alignment: .top)
                .clipped()
                .allowsHitTesting(true)
                .zIndex(1)

                VStack(spacing: 0) {
                    Spacer(minLength: max(0, cardTopY - cardOverlap))
                        .contentShape(Rectangle())
                        .onTapGesture { collapseDetailCardIfExpanded() }
                    if isDetailCardExpanded {
                        ScrollView(.vertical, showsIndicators: false) {
                            mainContentCard(scale: s, showsTabContent: true)
                                .padding(.horizontal, 10 * s)
                                .padding(.bottom, bottomInset)
                        }
                        .scrollBounceBehavior(.basedOnSize)
                        .frame(maxHeight: geo.size.height - cardTopY + cardOverlap)
                    } else {
                        collapsedDetailCard(scale: s)
                            .padding(.horizontal, 10 * s)
                            .padding(.bottom, bottomInset)
                    }
                }
                .zIndex(2)

                topChrome(scale: s)
                    .zIndex(10)
            }
            .background {
                BLR.mapOceanFill
                    .ignoresSafeArea()
            }
        }
        .ignoresSafeArea()
        .onAppear {
            syncMilestoneStepsToBlueprintStore()
            applyInitialPhaseOneContext()
        }
        .onChange(of: allLevels) { _, _ in
            syncMilestoneStepsToBlueprintStore()
            clampSelectedNodeToRevealedLevels()
        }
        .onChange(of: allTasks) { _, _ in
            syncMilestoneStepsToBlueprintStore()
            clampSelectedNodeToRevealedLevels()
        }
        .sheet(item: $expandedTextDetail) { payload in
            blrTextDetailSheet(payload: payload)
        }
        .sheet(item: $keyActionEditContext) { ctx in
            keyActionEditSheet(context: ctx)
        }
        .alert("删除关键动作", isPresented: Binding(
            get: { pendingDeleteKeyActionIndex != nil },
            set: { if !$0 { pendingDeleteKeyActionIndex = nil } }
        )) {
            Button("取消", role: .cancel) {
                pendingDeleteKeyActionIndex = nil
            }
            Button("删除", role: .destructive) {
                if let idx = pendingDeleteKeyActionIndex {
                    deleteKeyAction(at: idx, levelOrder: activeLevelOrder)
                }
                pendingDeleteKeyActionIndex = nil
            }
        } message: {
            Text("删除后该动作的进度记录会清空，且至少需保留 1 个关键动作。")
        }
        .onChange(of: selectedNodeOrder) { _, _ in
            stepMinuteDraftByKey = [:]
        }
        .overlay {
            if showReviewPaywall {
                ProBlueprintDepthUnlockSheet(
                    onActivate: {
                        Task {
                            if await applicationIntent.activateProMembership() {
                                showReviewPaywall = false
                            }
                        }
                    },
                    onDismiss: { showReviewPaywall = false }
                )
            }
        }
    }

    private func presentTextDetail(id: String, title: String, body: String) {
        let trimmed = body.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        expandedTextDetail = BLRTextDetailPayload(id: id, title: title, body: trimmed)
    }

    private func collapseDetailCardIfExpanded() {
        guard isDetailCardExpanded else { return }
        withAnimation(.easeInOut(duration: 0.25)) {
            isDetailCardExpanded = false
        }
    }

    private func expandDetailCard() {
        guard !isDetailCardExpanded else { return }
        withAnimation(.easeInOut(duration: 0.25)) {
            isDetailCardExpanded = true
        }
    }

    private func blrTextDetailSheet(payload: BLRTextDetailPayload) -> some View {
        let s = scale
        return NavigationStack {
            ScrollView {
                Text(payload.body)
                    .font(BLR.fontBody(scale: s))
                    .foregroundStyle(BLR.inkSoft)
                    .lineSpacing(5 * s)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20 * s)
            }
            .background(BLR.pageBg)
            .navigationTitle(payload.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { expandedTextDetail = nil }
                        .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    /// 全屏固定铺底 e0a（不随底部卡片滚动）
    private func pageBackgroundImage(width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            BLR.mapOceanFill
            Image(BLR.pageBackground)
                .resizable()
                .renderingMode(.original)
                .interpolation(.high)
                .scaledToFill()
                .frame(width: width, height: height, alignment: .top)
                .clipped()
        }
        .frame(width: width, height: height)
    }

    /// 地图内容在裁切框内上移，使旗帜中心对齐 e0a 岛屿锚点
    private func mapContentShift(mapHeight: CGFloat) -> CGFloat {
        mapHeight * 0.08
    }

    private func mapDisplayHeight(width: CGFloat, viewportHeight: CGFloat, scale s: CGFloat) -> CGFloat {
        let aspectH = width * BLR.mapImageAspectRatio()
        return min(aspectH, max(400 * s, viewportHeight * 0.50))
    }

    // MARK: - 顶栏（返回 + 刘海下居中「当前阶段」）

    private func topChromeHeight(scale s: CGFloat) -> CGFloat {
        AppSafeAreaInset.keyWindowTop() + 60 * s
    }

    private func handleClose() {
        onClose()
        dismiss()
    }

    private func topChrome(scale s: CGFloat) -> some View {
        let top = AppSafeAreaInset.keyWindowTop()

        return ZStack(alignment: .top) {
            LinearGradient(
                colors: [Color.white.opacity(0.92), Color.white.opacity(0.55), Color.clear],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: topChromeHeight(scale: s))
            .allowsHitTesting(false)

            topChromeStageTitle(scale: s)
                .padding(.horizontal, 48 * s)
                .padding(.top, top + 8 * s)
                .frame(maxWidth: .infinity)

            HStack(spacing: 0) {
                Button(action: handleClose) {
                    Image(systemName: "chevron.left")
                        .font(BLR.uiFont(size: BLR.label, scale: s, weight: .bold))
                        .foregroundStyle(BLR.ink)
                        .frame(width: 44 * s, height: 44 * s)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8 * s)
            .padding(.top, top + 2 * s)
            .zIndex(2)
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func topChromeStageTitle(scale s: CGFloat) -> some View {
        let options = pathPhaseOptions
        let compact = currentStageCompactTitle
        let titleText = "当前关键动作：\(compact)"

        Group {
            if options.count > 1 {
                Menu {
                    ForEach(options) { opt in
                        Button {
                            selectPathPhase(opt)
                        } label: {
                            HStack {
                                Text(opt.label)
                                if opt.index == selectedPathPhaseIndex {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4 * s) {
                        Text(titleText)
                            .font(BLR.fontNavTitle(scale: s))
                            .foregroundStyle(BLR.ink)
                            .multilineTextAlignment(.center)
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)
                        Image(systemName: "chevron.down")
                            .font(BLR.uiFont(size: BLR.caption, scale: s, weight: .bold))
                            .foregroundStyle(BLR.muted)
                    }
                }
            } else {
                Text(titleText)
                    .font(BLR.fontNavTitle(scale: s))
                    .foregroundStyle(BLR.ink)
                    .multilineTextAlignment(.center)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }
        }
        .simultaneousGesture(
            TapGesture(count: 2).onEnded {
                presentSelectedPhaseGoalDetail()
            }
        )
    }

    // MARK: - Map

    /// 地图区叠旗帜与路径；海图由全屏固定 e0a 铺底，底部渐变白对接卡片。
    private func routeMapSection(scale s: CGFloat, width: CGFloat, height mapH: CGFloat) -> some View {
        let shift = mapContentShift(mapHeight: mapH)
        return ZStack(alignment: .bottom) {
            LinearGradient(
                colors: [
                    Color.clear,
                    Color.white.opacity(0.22),
                    Color.white.opacity(0.88),
                ],
                startPoint: UnitPoint(x: 0.5, y: 0.50),
                endPoint: .bottom
            )
            .frame(height: min(120 * s, mapH * 0.42))
            .allowsHitTesting(false)

            routePathOverlay(scale: s, width: width, height: mapH)
        }
        .offset(y: -shift)
        .frame(width: width, height: mapH)
    }

    private func markerPosition(for mapSlot: Int) -> (CGFloat, CGFloat) {
        let positions = BLR.routeMarkerPositions
        let idx = min(max(0, mapSlot - 1), positions.count - 1)
        return positions[idx]
    }

    /// 将归一化锚点转为屏幕坐标；Y 下移使旗帜中心落在锚点（标签在图标下方）
    private func markerScreenPoint(
        for mapSlot: Int,
        scale s: CGFloat,
        width: CGFloat,
        height: CGFloat,
        node: RouteMapNode
    ) -> CGPoint {
        let p = markerPosition(for: mapSlot)
        let showsProgress: Bool = {
            if case .current = node.state { return true }
            return false
        }()
        let yOff = BLR.markerLayoutYOffset(scale: s, showsProgress: showsProgress)
        return CGPoint(x: width * p.0, y: height * p.1 + yOff)
    }

    private func routePathOverlay(scale s: CGFloat, width: CGFloat, height: CGFloat) -> some View {
        let nodesBySlot = Dictionary(uniqueKeysWithValues: mapNodes.map { ($0.mapSlot, $0) })
        var pathNodes = BLR.routePathConnectionOrder.compactMap { nodesBySlot[$0] }
        if pathNodes.count < 2 {
            pathNodes = mapNodes.sorted { $0.mapSlot < $1.mapSlot }
        }
        let screenPoints = pathNodes.map {
            markerScreenPoint(for: $0.mapSlot, scale: s, width: width, height: height, node: $0)
        }
        return ZStack {
            Path { path in
                guard let first = screenPoints.first else { return }
                path.move(to: first)
                for p in screenPoints.dropFirst() {
                    path.addLine(to: p)
                }
            }
            .stroke(style: StrokeStyle(lineWidth: 2 * s, dash: [6 * s, 5 * s]))
            .foregroundStyle(Color.white.opacity(0.75))
            .allowsHitTesting(false)

            ForEach(mapNodes) { node in
                let point = markerScreenPoint(for: node.mapSlot, scale: s, width: width, height: height, node: node)
                let shouldGlow = node.order == glowingMapNodeOrder
                Button {
                    selectMapNode(order: node.order)
                } label: {
                    routeNodeView(
                        node: node,
                        scale: s,
                        shouldGlow: shouldGlow
                    )
                    .padding(10 * s)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(node.isUnrevealed)
                .position(x: point.x, y: point.y)
                .zIndex(shouldGlow ? 3 : 2)
            }
        }
        .allowsHitTesting(true)
    }

    private func markerAsset(for state: RouteMapNode.NodeState) -> String {
        switch state {
        case .completed: return BLR.markerGreenFlag
        case .current: return BLR.markerRedFlag
        case .pending, .locked: return BLR.markerLocked
        }
    }

    @ViewBuilder
    private func routeNodeView(node: RouteMapNode, scale s: CGFloat, shouldGlow: Bool) -> some View {
        let markerSide = 58 * s
        let glow = shouldGlow

        VStack(spacing: 2 * s) {
            Text(String(format: "%02d %@", node.mapSlot, node.title))
                .font(BLR.uiFont(size: BLR.mapNodeLabel, scale: s, weight: .heavy, rounded: true))
                .foregroundStyle(node.isUnrevealed ? Color.white.opacity(0.45) : .white)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.78)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 128 * s)
                .padding(.horizontal, 6 * s)
                .padding(.vertical, 4 * s)
                .background(Capsule().fill(Color.black.opacity(node.isUnrevealed ? 0.28 : 0.45)))

            ZStack {
                if glow {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color.yellow.opacity(0.55), Color.clear],
                                center: .center,
                                startRadius: 4 * s,
                                endRadius: 38 * s
                            )
                        )
                        .frame(width: 76 * s, height: 76 * s)
                }
                Image(markerAsset(for: node.state))
                    .resizable()
                    .renderingMode(.original)
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(width: markerSide, height: markerSide)
                    .shadow(
                        color: glow ? Color.yellow.opacity(0.55) : Color.black.opacity(0.22),
                        radius: glow ? 10 * s : 4 * s,
                        y: 2 * s
                    )
            }

            if case .current(let progress) = node.state {
                Text("\(progress)%")
                    .font(BLR.uiFont(size: BLR.caption, scale: s, weight: .black, rounded: true))
                    .foregroundStyle(Color(red: 0.98, green: 0.82, blue: 0.18))
                    .padding(.horizontal, 8 * s)
                    .padding(.vertical, 3 * s)
                    .background(Capsule().fill(Color.black.opacity(0.35)))
            }
        }
    }

    // MARK: - Floating tab bar

    private func floatingTabBar(scale s: CGFloat) -> some View {
        HStack(spacing: 4 * s) {
            tabPill(scale: s, index: 0, title: "关卡路线", icon: "point.topleft.down.curvedto.point.bottomright.up")
            tabPill(scale: s, index: 1, title: "关键动作", icon: "scope")
            tabPill(scale: s, index: 2, title: "关卡复盘", icon: "chart.bar.doc.horizontal")
        }
        .padding(4 * s)
        .background(
            Capsule()
                .fill(BLR.tabRail)
                .shadow(color: .black.opacity(0.1), radius: 8 * s, y: 3 * s)
        )
    }

    private func tabPill(scale s: CGFloat, index: Int, title: String, icon: String) -> some View {
        let active = selectedTab == index
        let isLockedReview = index == 2 && !isProMember
        return Button {
            if isLockedReview {
                showReviewPaywall = true
                return
            }
            if !isDetailCardExpanded { expandDetailCard() }
            withAnimation(.easeInOut(duration: 0.2)) { selectedTab = index }
        } label: {
            HStack(spacing: 4 * s) {
                Image(systemName: isLockedReview ? "lock.fill" : icon)
                    .font(BLR.uiFont(size: BLR.tabIconFont, scale: s, weight: .semibold))
                Text(title)
                    .font(BLR.fontTab(scale: s, active: active))
            }
            .foregroundStyle(active ? BLR.primary : BLR.muted)
            .padding(.horizontal, 10 * s)
            .padding(.vertical, 7 * s)
            .background(
                Group {
                    if active {
                        Capsule()
                            .fill(Color.white)
                            .shadow(color: .black.opacity(0.06), radius: 4 * s, y: 2 * s)
                    }
                }
            )
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Main card

    private func collapsedDetailCard(scale s: CGFloat) -> some View {
        detailCardChrome(scale: s, showsTabContent: false)
            .contentShape(Rectangle())
            .onTapGesture { expandDetailCard() }
    }

    private func mainContentCard(scale s: CGFloat, showsTabContent: Bool) -> some View {
        detailCardChrome(scale: s, showsTabContent: showsTabContent)
    }

    private func detailCardChrome(scale s: CGFloat, showsTabContent: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Color(BLR.cardBg)
                .frame(height: 6 * s)
            floatingTabBar(scale: s)
                .padding(.top, 8 * s)
                .padding(.bottom, showsTabContent ? 14 * s : 10 * s)

            if showsTabContent {
                Group {
                    switch selectedTab {
                    case 0: levelRouteTabContent(scale: s)
                    case 1: keyActionsContent(scale: s)
                    default:
                        if isProMember {
                            stageReviewTabContent(scale: s)
                        } else {
                            reviewPaywallInline(scale: s)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .id("\(selectedTab)-\(activeLevelOrder)-\(selectedPathPhaseIndex)")
            }
        }
        .padding(.horizontal, 16 * s)
        .padding(.bottom, showsTabContent ? 12 * s : 10 * s)
        .frame(maxWidth: .infinity, alignment: .top)
        .background(
            RoundedRectangle(cornerRadius: 20 * s, style: .continuous)
                .fill(BLR.cardBg)
                .shadow(color: .black.opacity(0.08), radius: 12 * s, y: -4 * s)
        )
    }

    // MARK: - Tab: 关卡路线（图一）

    private func levelRouteTabContent(scale s: CGFloat) -> some View {
        let order = activeLevelOrder
        let title = nodeTitle(for: order)
        let prog = phaseStepProgress(for: order, phaseIndex: selectedPathPhaseIndex)
        let pct = Int((prog.fraction * 100).rounded())
        let status = routeLevelStatus(order: order, progress: prog.fraction)

        return VStack(alignment: .leading, spacing: 14 * s) {
            HStack(alignment: .top, spacing: 8 * s) {
                Text("关卡 \(String(format: "%02d", order)) | \(title)")
                    .font(BLR.fontSectionTitle(scale: s))
                    .foregroundStyle(BLR.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4 * s)
                routeStatusBadge(status, scale: s)
            }

            HStack(alignment: .top, spacing: 12 * s) {
                VStack(alignment: .leading, spacing: 12 * s) {
                    levelInfoRow(
                        scale: s,
                        icon: "target",
                        iconTint: BLR.success,
                        title: "关卡目标",
                        body: currentStepGoalText(for: order),
                        detailId: "level-goal-\(order)-\(selectedPathPhaseIndex)",
                        bodyLineLimit: 3
                    )
                    levelInfoRow(
                        scale: s,
                        icon: "star.fill",
                        iconTint: BLR.primary,
                        title: "为什么这一关重要？",
                        body: levelImportanceText(order: order),
                        detailId: "level-importance-\(order)",
                        bodyLineLimit: 2
                    )
                    levelInfoRow(
                        scale: s,
                        icon: "waveform.path.ecg",
                        iconTint: Color(red: 0.55, green: 0.38, blue: 0.92),
                        title: "当前状态",
                        body: "\(status.label) \(pct)%",
                        detailId: "level-status-\(order)",
                        bodyLineLimit: 2,
                        expandable: false
                    )
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                largeProgressRing(percent: pct, scale: s, caption: "进度")
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    private enum RouteLevelStatus {
        case completed, inProgress, locked, pending

        var label: String {
            switch self {
            case .completed: return "已完成"
            case .inProgress: return "进行中"
            case .locked: return "未解锁"
            case .pending: return "待开始"
            }
        }
    }

    private func routeLevelStatus(order: Int, progress: Double) -> RouteLevelStatus {
        guard isNodeSelectable(order) else { return .locked }
        if progress >= 0.999 { return .completed }
        if order == frontierOrder { return progress > 0 ? .inProgress : .pending }
        if order < frontierOrder { return .completed }
        return .pending
    }

    private func routeStatusBadge(_ status: RouteLevelStatus, scale s: CGFloat) -> some View {
        let (fg, bg): (Color, Color) = {
            switch status {
            case .completed:
                return (BLR.success, Color(red: 0.88, green: 0.97, blue: 0.90))
            case .inProgress:
                return (Color(red: 0.72, green: 0.52, blue: 0.12), Color(red: 1.0, green: 0.97, blue: 0.88))
            case .locked, .pending:
                return (BLR.muted, Color(red: 0.94, green: 0.95, blue: 0.96))
            }
        }()
        return Text(status.label)
            .font(BLR.fontCaption(scale: s))
            .fontWeight(.heavy)
            .foregroundStyle(fg)
            .padding(.horizontal, 10 * s)
            .padding(.vertical, 4 * s)
            .background(Capsule().fill(bg))
    }

    @ViewBuilder
    private func levelInfoRow(
        scale s: CGFloat,
        icon: String,
        iconTint: Color,
        title: String,
        body: String,
        detailId: String,
        bodyLineLimit: Int = 3,
        expandable: Bool = true
    ) -> some View {
        let sheetBody = body.trimmingCharacters(in: .whitespacesAndNewlines)
        let row = HStack(alignment: .top, spacing: 10 * s) {
            Image(systemName: icon)
                .font(BLR.uiFont(size: BLR.label, scale: s, weight: .semibold))
                .foregroundStyle(iconTint)
                .frame(width: 24 * s, alignment: .center)
            VStack(alignment: .leading, spacing: 5 * s) {
                HStack(spacing: 4 * s) {
                    Text(title)
                        .font(BLR.fontLabel(scale: s))
                        .foregroundStyle(BLR.ink)
                    if expandable, !sheetBody.isEmpty {
                        Image(systemName: "chevron.right")
                            .font(BLR.uiFont(size: BLR.caption, scale: s, weight: .semibold))
                            .foregroundStyle(BLR.muted.opacity(0.7))
                    }
                }
                Text(body)
                    .font(BLR.fontBody(scale: s))
                    .foregroundStyle(BLR.inkSoft)
                    .lineSpacing(3 * s)
                    .lineLimit(bodyLineLimit > 0 ? bodyLineLimit : nil)
                    .truncationMode(.tail)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }

        if expandable, !sheetBody.isEmpty {
            Button {
                presentTextDetail(id: detailId, title: title, body: sheetBody)
            } label: {
                row
            }
            .buttonStyle(.plain)
        } else {
            row
        }
    }

    private func levelGoalFullText(order: Int) -> String {
        if let lv = effectiveLevels.first(where: { $0.order == order }) {
            let steps = expeditionLevelStepTitles(level: lv, allTasks: allTasks, source: source)
            if steps.count == 1, let only = steps.first {
                return only
            }
            if steps.count > 1 {
                return steps.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "\n")
            }
            let d = lv.detail.trimmingCharacters(in: .whitespacesAndNewlines)
            if !d.isEmpty { return d }
            return lv.title
        }
        return "请先在领地对话中生成本关目标。"
    }

    private func levelImportanceText(order: Int) -> String {
        if let lv = effectiveLevels.first(where: { $0.order == order }) {
            let detail = lv.detail.trimmingCharacters(in: .whitespacesAndNewlines)
            if !detail.isEmpty { return detail }
            let goal = snapshot.ultimateGoal.trimmingCharacters(in: .whitespacesAndNewlines)
            if !goal.isEmpty { return "推进「\(goal)」所需的关键一步。" }
        }
        return "完成本关后，领地路线会更接近你的终极目标。"
    }

    private func largeProgressRing(percent: Int, scale s: CGFloat, caption: String) -> some View {
        let side = 104 * s
        return ZStack {
            Circle()
                .stroke(Color.black.opacity(0.06), lineWidth: 8 * s)
            Circle()
                .trim(from: 0, to: CGFloat(min(100, max(0, percent))) / 100)
                .stroke(
                    LinearGradient(
                        colors: [BLR.successSoft, BLR.success],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    style: StrokeStyle(lineWidth: 8 * s, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
            VStack(spacing: 2 * s) {
                Text("\(percent)%")
                    .font(BLR.fontSectionTitle(scale: s))
                    .fontWeight(.black)
                    .foregroundStyle(BLR.ink)
                Text(caption)
                    .font(BLR.fontCaption(scale: s))
                    .fontWeight(.bold)
                    .foregroundStyle(BLR.muted)
            }
        }
        .frame(width: side, height: side)
    }

    // MARK: - Tab: 关键动作

    private func keyActionsContent(scale s: CGFloat) -> some View {
        return VStack(alignment: .leading, spacing: 16 * s) {
            VStack(alignment: .leading, spacing: 6 * s) {
                Text("本关关键动作")
                    .font(BLR.fontCardTitle(scale: s))
                    .foregroundStyle(BLR.ink)
                Text("真正决定通关的 1-3 个动作，不做这些，就很难真正过关。")
                    .font(BLR.fontBody(scale: s))
                    .foregroundStyle(BLR.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 4 * s)

            if keyActions.isEmpty {
                Text("请先在领地对话中为本关生成关键动作。")
                    .font(BLR.fontBody(scale: s))
                    .foregroundStyle(BLR.muted)
            } else {
                let rowH = 118 * s
                List {
                    ForEach(keyActions) { row in
                        keyActionRow(row: row, scale: s)
                            .listRowInsets(EdgeInsets(
                                top: 4 * s,
                                leading: 0,
                                bottom: 4 * s,
                                trailing: 0
                            ))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .swipeActions(edge: .leading, allowsFullSwipe: false) {
                                Button {
                                    beginEditKeyAction(stepIndex: row.id)
                                } label: {
                                    Label("编辑", systemImage: "pencil")
                                }
                                .tint(BLR.primary)
                                Button(role: .destructive) {
                                    pendingDeleteKeyActionIndex = row.id
                                } label: {
                                    Label("删除", systemImage: "trash.fill")
                                }
                            }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .scrollDisabled(true)
                .frame(height: rowH * CGFloat(keyActions.count))
            }

            recommendationBox(scale: s)
            statsRow(scale: s)

            Button {
                if let lv = selectedLevel {
                    onStartBattle(lv)
                } else {
                    onStartBattle(level)
                }
            } label: {
                HStack(spacing: 6 * s) {
                    Image(systemName: "sparkles")
                        .font(BLR.uiFont(size: BLR.label, scale: s, weight: .semibold))
                    Text("开始行动")
                        .font(BLR.fontBody(scale: s))
                        .fontWeight(.heavy)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14 * s)
                .background(
                    RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.35, green: 0.68, blue: 0.98), BLR.primaryDeep],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    private func keyActionRow(row: KeyActionRowModel, scale s: CGFloat) -> some View {
        let fullBody = "\(row.title)\n\n作用：\(row.effect)"
        let iconSide = 44 * s
        let stepCount = max(1, keyActions.count)

        return VStack(alignment: .leading, spacing: 8 * s) {
            Button {
                presentTextDetail(id: "key-action-\(row.id)-\(activeLevelOrder)", title: row.title, body: fullBody)
            } label: {
                HStack(alignment: .center, spacing: 12 * s) {
                    Image(systemName: row.iconSymbol)
                        .font(BLR.uiFont(size: BLR.label, scale: s, weight: .semibold))
                        .foregroundStyle(row.iconTint)
                        .frame(width: iconSide, height: iconSide)
                        .background(Circle().fill(row.iconBg))

                    VStack(alignment: .leading, spacing: 4 * s) {
                        Text(row.title)
                            .font(BLR.fontLabel(scale: s))
                            .fontWeight(.heavy)
                            .foregroundStyle(BLR.ink)
                            .lineLimit(2)
                            .truncationMode(.tail)
                            .multilineTextAlignment(.leading)
                        Text("作用：\(row.effect)")
                            .font(BLR.fontCaption(scale: s))
                            .foregroundStyle(effectColor(for: row.status))
                            .lineLimit(2)
                            .truncationMode(.tail)
                            .multilineTextAlignment(.leading)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    HStack(spacing: 8 * s) {
                        statusTag(row.status, scale: s)
                        statusTrailing(row: row, scale: s)
                    }
                }
            }
            .buttonStyle(.plain)

            HStack(spacing: 6 * s) {
                Text("完成预计时长")
                    .font(BLR.fontCaption(scale: s))
                    .fontWeight(.semibold)
                    .foregroundStyle(BLR.muted)
                TextField(
                    "分钟",
                    text: stepMinuteBinding(
                        levelOrder: activeLevelOrder,
                        stepIndex: row.id,
                        stepCount: stepCount,
                        fallbackMinutes: row.estimatedMinutes
                    )
                )
                .keyboardType(.numberPad)
                .font(BLR.fontLabel(scale: s))
                .fontWeight(.heavy)
                .foregroundStyle(BLR.ink)
                .multilineTextAlignment(.center)
                .frame(width: 52 * s)
                .padding(.horizontal, 8 * s)
                .padding(.vertical, 6 * s)
                .background(
                    RoundedRectangle(cornerRadius: 8 * s, style: .continuous)
                        .fill(Color(red: 0.96, green: 0.97, blue: 0.99))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8 * s, style: .continuous)
                                .stroke(Color.black.opacity(0.08), lineWidth: 1)
                        )
                )
                Text("分钟")
                    .font(BLR.fontCaption(scale: s))
                    .foregroundStyle(BLR.muted)
                Spacer(minLength: 0)
            }
        }
        .padding(.vertical, 8 * s)
        .padding(.horizontal, 4 * s)
    }

    private func stepMinuteBinding(
        levelOrder: Int,
        stepIndex: Int,
        stepCount: Int,
        fallbackMinutes: Int
    ) -> Binding<String> {
        let key = stepMinuteFieldKey(levelOrder: levelOrder, stepIndex: stepIndex)
        return Binding(
            get: {
                if let draft = stepMinuteDraftByKey[key] { return draft }
                return String(fallbackMinutes)
            },
            set: { newValue in
                let filtered = newValue.filter(\.isNumber)
                stepMinuteDraftByKey[key] = filtered
                guard let minutes = Int(filtered), minutes >= 1, minutes <= 999 else { return }
                persistKeyActionMinutes(levelOrder: levelOrder, stepIndex: stepIndex, minutes: minutes)
            }
        )
    }

    private func keyActionEditSheet(context: KeyActionEditContext) -> some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("编辑关键动作")
                    .font(.headline)
                    .foregroundStyle(BLR.ink)
                TextField("动作名称", text: $keyActionEditTitleDraft)
                    .textFieldStyle(.roundedBorder)
                Spacer(minLength: 0)
            }
            .padding(20)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { keyActionEditContext = nil }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { saveKeyActionEdit() }
                        .fontWeight(.heavy)
                }
            }
        }
        .presentationDetents([.medium])
        .onAppear {
            let titles = milestoneTitles(for: context.levelOrder)
            if titles.indices.contains(context.stepIndex) {
                keyActionEditTitleDraft = titles[context.stepIndex]
            }
        }
    }

    private func effectColor(for status: KeyActionRowModel.Status) -> Color {
        switch status {
        case .completed, .inProgress: return BLR.success
        case .pending: return BLR.muted
        }
    }

    @ViewBuilder
    private func statusTag(_ status: KeyActionRowModel.Status, scale s: CGFloat) -> some View {
        let (text, fg, bg): (String, Color, Color) = {
            switch status {
            case .completed:
                return ("已完成", BLR.success, Color(red: 0.88, green: 0.97, blue: 0.90))
            case .inProgress:
                return ("进行中", Color(red: 0.72, green: 0.52, blue: 0.12), Color(red: 1.0, green: 0.97, blue: 0.88))
            case .pending:
                return ("待开始", BLR.muted, Color(red: 0.94, green: 0.95, blue: 0.96))
            }
        }()
        Text(text)
            .font(BLR.uiFont(size: BLR.caption, scale: s, weight: .heavy, rounded: true))
            .foregroundStyle(fg)
            .padding(.horizontal, 10 * s)
            .padding(.vertical, 4 * s)
            .background(Capsule().fill(bg))
    }

    @ViewBuilder
    private func statusTrailing(row: KeyActionRowModel, scale s: CGFloat) -> some View {
        let ringSide = 44 * s
        switch row.status {
        case .completed:
            Image(systemName: "checkmark")
                .font(BLR.uiFont(size: BLR.caption, scale: s, weight: .heavy))
                .foregroundStyle(.white)
                .frame(width: ringSide, height: ringSide)
                .background(Circle().fill(BLR.success))
        case .inProgress:
            if let pct = row.progressPercent {
                ZStack {
                    Circle()
                        .stroke(Color.black.opacity(0.08), lineWidth: 4 * s)
                    Circle()
                        .trim(from: 0, to: CGFloat(pct) / 100)
                        .stroke(
                            LinearGradient(
                                colors: [BLR.successSoft, BLR.success],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            style: StrokeStyle(lineWidth: 4 * s, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                    Text("\(pct)%")
                        .font(BLR.uiFont(size: BLR.caption, scale: s, weight: .black, rounded: true))
                        .foregroundStyle(BLR.ink)
                }
                .frame(width: ringSide, height: ringSide)
            }
        case .pending:
            EmptyView()
        }
    }

    private func recommendationBox(scale s: CGFloat) -> some View {
        let text = recommendationFullText(for: activeLevelOrder)
        return Button {
            presentTextDetail(id: "recommendation-\(activeLevelOrder)", title: "今日推荐", body: text)
        } label: {
            HStack(alignment: .top, spacing: 8 * s) {
                Image(systemName: "star.fill")
                    .font(BLR.uiFont(size: BLR.label, scale: s, weight: .semibold))
                    .foregroundStyle(Color(red: 0.95, green: 0.72, blue: 0.18))
                VStack(alignment: .leading, spacing: 4 * s) {
                    Text("今日推荐")
                        .font(BLR.fontLabel(scale: s))
                    Text(text)
                        .font(BLR.fontBody(scale: s))
                        .fixedSize(horizontal: false, vertical: true)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .foregroundStyle(Color(red: 0.45, green: 0.38, blue: 0.22))
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(BLR.uiFont(size: BLR.caption, scale: s, weight: .semibold))
                    .foregroundStyle(Color(red: 0.45, green: 0.38, blue: 0.22).opacity(0.6))
            }
            .padding(12 * s)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                    .fill(BLR.warnBg)
            )
        }
        .buttonStyle(.plain)
    }

    private func recommendationFullText(for order: Int) -> String {
        let lv = effectiveLevels.first(where: { $0.order == order }) ?? level
        let steps = expeditionLevelStepTitles(level: lv, allTasks: allTasks, source: source)
        let planM = max(1, requiredFocusSeconds(for: order, fallbackMinutes: lv.estimatedMinutes) / 60)
        let n = max(1, steps.count)
        let startIdx = order == selectedNodeOrder
            ? min(max(0, selectedPathPhaseIndex), max(0, n - 1))
            : 0
        for idx in startIdx..<n {
            let tgt = ExpeditionStepFocusBridge.stepTargetSecondsEffective(
                source: source,
                order: order,
                stepIndex: idx,
                stepCount: n,
                levelEstimatedMinutes: planM
            )
            let acc = ExpeditionStepFocusBridge.accumulatedSeconds(source: source, order: order, stepIndex: idx)
            if acc < tgt, idx < steps.count {
                return steps[idx]
            }
        }
        if let last = steps.last {
            return last
        }
        return currentStepGoalText(for: order)
    }

    private func statsRow(scale s: CGFloat) -> some View {
        let prog = phaseStepProgress(for: activeLevelOrder, phaseIndex: selectedPathPhaseIndex)
        return HStack(spacing: 8 * s) {
            statTile(
                scale: s,
                icon: "chart.line.uptrend.xyaxis",
                tint: Color(red: 0.88, green: 0.94, blue: 1.0),
                iconColor: BLR.primary,
                title: "关键动作指数",
                value: "\(min(100, max(40, Int((prog.fraction * 86 + 20).rounded()))))" + "/100"
            )
            statTile(
                scale: s,
                icon: "clock.fill",
                tint: Color(red: 0.93, green: 0.90, blue: 1.0),
                iconColor: Color(red: 0.55, green: 0.38, blue: 0.92),
                title: "预计耗时",
                value: "\(estimatedMinutesLabel(for: activeLevelOrder))分钟"
            )
            statTile(
                scale: s,
                icon: "target",
                tint: Color(red: 1.0, green: 0.94, blue: 0.88),
                iconColor: Color(red: 0.95, green: 0.55, blue: 0.20),
                title: "目标贡献",
                value: "高"
            )
        }
    }

    private func estimatedMinutesLabel(for order: Int) -> Int {
        let lv = effectiveLevels.first(where: { $0.order == order }) ?? level
        return max(15, requiredFocusSeconds(for: order, fallbackMinutes: lv.estimatedMinutes) / 60)
    }

    private func statTile(
        scale s: CGFloat,
        icon: String,
        tint: Color,
        iconColor: Color,
        title: String,
        value: String
    ) -> some View {
        VStack(spacing: 6 * s) {
            Image(systemName: icon)
                .font(BLR.uiFont(size: BLR.label, scale: s, weight: .semibold))
                .foregroundStyle(iconColor)
                .frame(width: 32 * s, height: 32 * s)
                .background(RoundedRectangle(cornerRadius: 8 * s, style: .continuous).fill(tint))
            Text(title)
                .font(BLR.fontCaption(scale: s))
                .foregroundStyle(BLR.muted)
                .multilineTextAlignment(.center)
            Text(value)
                .font(BLR.fontLabel(scale: s))
                .foregroundStyle(BLR.ink)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10 * s)
        .background(
            RoundedRectangle(cornerRadius: 10 * s, style: .continuous)
                .fill(Color(red: 0.98, green: 0.99, blue: 1.0))
        )
    }

    // MARK: - Tab: 阶段复盘（图二）

    private func reviewPaywallInline(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 12 * s) {
            HStack(spacing: 8 * s) {
                Image(systemName: "lock.fill")
                    .font(BLR.uiFont(size: BLR.bodyPrimary, scale: s, weight: .semibold))
                    .foregroundStyle(Color(red: 0.92, green: 0.58, blue: 0.12))
                Text("长期复盘")
                    .font(BLR.fontSectionTitle(scale: s))
                    .foregroundStyle(BLR.ink)
            }
            Text("开通 Pro 后可查看关卡复盘、有效动作分析与下一步调整建议。")
                .font(BLR.uiFont(size: BLR.bodySecondary, scale: s, weight: .medium))
                .foregroundStyle(BLR.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                showReviewPaywall = true
            } label: {
                Text("解锁 Pro 复盘")
                    .font(BLR.uiFont(size: BLR.bodyPrimary, scale: s, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12 * s)
                    .background(
                        RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                            .fill(BLR.primary)
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4 * s)
    }

    private func stageReviewTabContent(scale s: CGFloat) -> some View {
        let pct = Int((stageProgress.fraction * 100).rounded())
        let cells = reviewGridCells(for: activeLevelOrder)

        return VStack(alignment: .leading, spacing: 16 * s) {
            HStack(alignment: .top, spacing: 8 * s) {
                Button {
                    let subtitle = stageReviewSubtitle(for: activeLevelOrder)
                    presentTextDetail(
                        id: "review-header-\(activeLevelOrder)",
                        title: "复盘总览",
                        body: "\(stageReviewTitle)\n\n\(subtitle)"
                    )
                } label: {
                    VStack(alignment: .leading, spacing: 6 * s) {
                        Text(stageReviewTitle)
                            .font(BLR.fontSectionTitle(scale: s))
                            .foregroundStyle(BLR.ink)
                            .fixedSize(horizontal: false, vertical: true)
                            .multilineTextAlignment(.leading)
                        Text(stageReviewSubtitle(for: activeLevelOrder))
                            .font(BLR.fontBody(scale: s))
                            .foregroundStyle(BLR.muted)
                            .lineSpacing(3 * s)
                            .fixedSize(horizontal: false, vertical: true)
                            .multilineTextAlignment(.leading)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
                Spacer(minLength: 4 * s)
                largeProgressRing(percent: pct, scale: s, caption: "关卡进度")
            }

            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: 10 * s), GridItem(.flexible(), spacing: 10 * s)],
                alignment: .leading,
                spacing: 10 * s
            ) {
                ForEach(cells) { cell in
                    reviewGridCard(cell: cell, scale: s)
                }
            }

            VStack(alignment: .leading, spacing: 10 * s) {
                Text("关卡奖励预览")
                    .font(BLR.fontLabel(scale: s))
                    .foregroundStyle(BLR.inkSoft)
                HStack(spacing: 10 * s) {
                    rewardChip(scale: s, icon: "bolt.fill", tint: Color.orange, label: "经验值", value: "+\(reviewRewardXP)")
                    rewardChip(scale: s, icon: "diamond.fill", tint: BLR.primary, label: "认知碎片", value: "+\(reviewRewardShards)")
                    rewardChip(scale: s, icon: "medal.fill", tint: Color(red: 0.95, green: 0.55, blue: 0.20), label: "关卡徽章", value: "+\(reviewRewardBadge)")
                }
            }

            Button {
                if let lv = selectedLevel ?? effectiveLevels.first(where: { $0.order == frontierOrder }) {
                    onStartBattle(lv)
                } else {
                    onStartBattle(level)
                }
            } label: {
                HStack(spacing: 6 * s) {
                    Image(systemName: "sparkles")
                        .font(BLR.uiFont(size: BLR.label, scale: s, weight: .semibold))
                    Text("生成下一步行动卡")
                        .font(BLR.fontBody(scale: s))
                        .fontWeight(.heavy)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14 * s)
                .background(
                    RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [BLR.successSoft, BLR.success],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    private var stageReviewTitle: String {
        "\(currentStageCompactTitle)｜复盘总览"
    }

    private func stageReviewSubtitle(for order: Int) -> String {
        let title = nodeTitle(for: order)
        let prog = levelProgress(for: order)
        if prog.fraction >= 0.999 {
            return "关卡 \(String(format: "%02d", order))「\(title)」已达标，可沉淀复盘并进入下一关。"
        }
        if prog.fraction > 0 {
            return "关卡 \(String(format: "%02d", order))「\(title)」进行中，已完成 \(prog.done)/\(prog.total) 个关键动作。"
        }
        return "关卡 \(String(format: "%02d", order))「\(title)」待开始，先完成关键动作再推进专注。"
    }

    private var reviewRewardXP: Int { 180 + activeLevelOrder * 50 }
    private var reviewRewardShards: Int { 20 + activeLevelOrder * 5 }
    private var reviewRewardBadge: Int { 1 }

    private func reviewGridCells(for order: Int) -> [ReviewGridCell] {
        let nextOrder = revealedNodeOrders.first(where: { $0 > order }) ?? order
        let nextTitle = nodeTitle(for: nextOrder)
        return [
            ReviewGridCell(
                id: "done",
                icon: "checkmark.circle.fill",
                iconTint: BLR.success,
                iconBg: Color(red: 0.88, green: 0.97, blue: 0.90),
                title: "我完成了什么？",
                lines: reviewCompletedLines(for: order),
                footerLink: nil
            ),
            ReviewGridCell(
                id: "boost",
                icon: "chart.line.uptrend.xyaxis",
                iconTint: BLR.primary,
                iconBg: Color(red: 0.90, green: 0.95, blue: 1.0),
                title: "我真正增强了什么？",
                lines: reviewBoostLines(for: order),
                footerLink: nil
            ),
            ReviewGridCell(
                id: "effective",
                icon: "lightbulb.fill",
                iconTint: Color(red: 0.95, green: 0.72, blue: 0.18),
                iconBg: BLR.warnBg,
                title: "哪些关键动作有效？",
                lines: reviewEffectiveActionLines(for: order),
                footerLink: nil
            ),
            ReviewGridCell(
                id: "fake",
                icon: "exclamationmark.triangle.fill",
                iconTint: Color(red: 0.92, green: 0.32, blue: 0.28),
                iconBg: Color(red: 1.0, green: 0.93, blue: 0.92),
                title: "哪些地方是「假努力」？",
                lines: reviewFakeEffortLines(for: order),
                footerLink: nil
            ),
            ReviewGridCell(
                id: "block",
                icon: "figure.stand",
                iconTint: Color(red: 0.55, green: 0.38, blue: 0.92),
                iconBg: Color(red: 0.93, green: 0.90, blue: 1.0),
                title: "本关卡点",
                lines: reviewBlockerLines(for: order),
                footerLink: nil
            ),
            ReviewGridCell(
                id: "next",
                icon: "paperplane.fill",
                iconTint: BLR.success,
                iconBg: Color(red: 0.88, green: 0.97, blue: 0.90),
                title: "下一步建议",
                lines: reviewNextStepLines(for: order, nextOrder: nextOrder, nextTitle: nextTitle),
                footerLink: "即将进入：关卡 \(String(format: "%02d", nextOrder))｜\(nextTitle) ›"
            ),
        ]
    }

    private func reviewEffectiveActionLines(for order: Int) -> [String] {
        let lv = effectiveLevels.first(where: { $0.order == order }) ?? level
        let steps = expeditionLevelStepTitles(level: lv, allTasks: allTasks, source: source)
        let prog = levelProgress(for: order)
        if steps.isEmpty { return ["按本关关键动作记录有效动作"] }
        let done = steps.prefix(min(prog.done, 3))
        if done.isEmpty {
            return [steps[0]]
        }
        return done.map { $0 }
    }

    private func reviewCompletedLines(for order: Int) -> [String] {
        let lv = effectiveLevels.first(where: { $0.order == order }) ?? level
        let steps = expeditionLevelStepTitles(level: lv, allTasks: allTasks, source: source)
        let prog = levelProgress(for: order)
        if steps.isEmpty {
            return ["→ \(nodeTitle(for: order))（待生成关键动作）"]
        }
        return steps.prefix(3).enumerated().map { idx, step in
            let mark: String
            if idx < prog.done { mark = "✓" }
            else if idx == prog.done, prog.done < prog.total { mark = "→" }
            else { mark = "○" }
            return "\(mark) \(step)"
        }
    }

    private func reviewGridFullText(_ cell: ReviewGridCell) -> String {
        var parts = cell.lines
        if let link = cell.footerLink {
            parts.append(link)
        }
        return parts.joined(separator: "\n")
    }

    /// 复盘格子内展示完整正文（可滚动查看，不再截断为摘要）。
    private func reviewGridDisplayText(_ cell: ReviewGridCell) -> String {
        reviewGridFullText(cell)
    }

    private func reviewFakeEffortLines(for order: Int) -> [String] {
        let prog = levelProgress(for: order)
        if prog.fraction >= 0.999 { return ["本关已达标，留意是否只做表面动作而缺少可验证证据。"] }
        if prog.fraction > 0 { return ["进行中：避免只做计划不落地，或跳过未完成的关键动作。"] }
        return ["尚未开始：警惕「收藏/计划」代替实际执行。"]
    }

    private func reviewBlockerLines(for order: Int) -> [String] {
        let lv = effectiveLevels.first(where: { $0.order == order }) ?? level
        let detail = lv.detail.trimmingCharacters(in: .whitespacesAndNewlines)
        if !detail.isEmpty {
            return [String(detail.prefix(72)) + (detail.count > 72 ? "…" : "")]
        }
        let goal = snapshot.ultimateGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        if !goal.isEmpty { return ["与终极目标「\(goal)」对齐，先攻克本关最小阻力点。"] }
        return ["双击地图建筑可编辑本关名称与关键动作。"]
    }

    private func reviewNextStepLines(for order: Int, nextOrder: Int, nextTitle: String) -> [String] {
        let prog = levelProgress(for: order)
        if prog.fraction >= 0.999, nextOrder > order {
            return ["本关已完成，优先进入「\(nextTitle)」。"]
        }
        let openIdx = firstIncompleteStepIndex(levelOrder: order, stepCount: max(1, keyActions.count))
        if openIdx < keyActions.count {
            return ["先完成：\(keyActions[openIdx].title)"]
        }
        return ["继续推进本关剩余关键动作。"]
    }

    private func reviewBoostLines(for order: Int) -> [String] {
        let imp = levelImportanceText(order: order)
        return [
            imp,
            "专注完成度 \(Int((levelProgress(for: order).fraction * 100).rounded()))%",
        ]
    }

    private func reviewGridCard(cell: ReviewGridCell, scale s: CGFloat) -> some View {
        let bodyText = reviewGridDisplayText(cell)

        return VStack(alignment: .leading, spacing: 8 * s) {
            HStack(alignment: .top, spacing: 6 * s) {
                Image(systemName: cell.icon)
                    .font(BLR.uiFont(size: BLR.label, scale: s, weight: .semibold))
                    .foregroundStyle(cell.iconTint)
                    .frame(width: 26 * s, height: 26 * s)
                    .background(RoundedRectangle(cornerRadius: 6 * s, style: .continuous).fill(cell.iconBg))
                Text(cell.title)
                    .font(BLR.fontLabel(scale: s))
                    .foregroundStyle(BLR.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if !bodyText.isEmpty {
                Text(bodyText)
                    .font(BLR.fontBody(scale: s))
                    .foregroundStyle(BLR.inkSoft)
                    .lineSpacing(3 * s)
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(12 * s)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                .fill(Color(red: 0.98, green: 0.99, blue: 1.0))
        )
    }

    private func rewardChip(scale s: CGFloat, icon: String, tint: Color, label: String, value: String) -> some View {
        HStack(spacing: 6 * s) {
            Image(systemName: icon)
                .font(BLR.uiFont(size: BLR.caption, scale: s, weight: .semibold))
                .foregroundStyle(tint)
            VStack(alignment: .leading, spacing: 1 * s) {
                Text(label)
                    .font(BLR.fontCaption(scale: s))
                    .foregroundStyle(BLR.muted)
                Text(value)
                    .font(BLR.fontLabel(scale: s))
                    .foregroundStyle(BLR.ink)
            }
        }
        .padding(.horizontal, 10 * s)
        .padding(.vertical, 8 * s)
        .background(
            RoundedRectangle(cornerRadius: 10 * s, style: .continuous)
                .fill(Color(red: 0.98, green: 0.99, blue: 1.0))
        )
    }
}

// MARK: - Data helpers
// 关卡步骤请使用 ExpeditionBlueprintModels.expeditionLevelStepTitles（勿在本文件重复定义）。

struct LevelRoutePresentation: Identifiable {
    let order: Int
    /// 底部 Tab：0 关卡路线 / 1 关键动作 / 2 阶段复盘
    let initialTab: Int

    init(order: Int, initialTab: Int = 1) {
        self.order = order
        self.initialTab = min(max(0, initialTab), 2)
    }

    var id: Int { order }
}

private func deriveMapShortTitle(from full: String) -> String? {
    var t = full.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !t.isEmpty else { return nil }
    for sep in [" · ", "·", "：", ": "] {
        if let r = t.range(of: sep) {
            t = String(t[r.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }
    if t.contains("1000") || (t.contains("破") && t.contains("100")) {
        return "破 1000"
    }
    if t.contains("资源") || t.contains("障碍") { return "剩余资源" }
    if t.contains("最小行动") || t.contains("试跑") { return "最小行动" }
    if t.contains("复盘") || t.contains("固化") { return "周期复盘" }
    if t.contains("验收") || t.contains("澄清") || t.contains("启程") { return "留存标准" }
    if t.count <= 8 { return t }
    return nil
}

private func keyActionEffects(
    for level: ExpeditionGeneratedLevel,
    stepTitles: [String]
) -> [String] {
    let detail = level.detail.trimmingCharacters(in: .whitespacesAndNewlines)
    return stepTitles.enumerated().map { idx, title in
        if !detail.isEmpty, idx == 0 {
            return "支撑本关完成标准：\(String(detail.prefix(48)))"
        }
        return "完成「\(title)」后，本关进度 +\(max(1, 100 / max(1, stepTitles.count)))%"
    }
}
