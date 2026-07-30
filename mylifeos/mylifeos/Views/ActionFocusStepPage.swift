//
//  ActionFocusStepPage.swift
//  mylifeos
//
//  行动页「开始专注」入口：沙滩步骤战报（设计稿 473×1024，底图 be12）。
//

import SwiftUI
import UIKit
import AudioToolbox
import AVFoundation
import Combine

/// 地图页三面旗：每个关键阶段及其包含的清单项数量。
struct ActionFocusRouteStage: Equatable {
    let order: Int
    let name: String
    let itemCount: Int
    let completedCount: Int
    let totalMinutes: Int
    let status: SOPAssistAtomStatus
}

/// 专注入口页展示的步骤上下文（由 `ActionSOPAssistPersistence` 解析）。
struct ActionFocusStepDisplayContext: Equatable {
    let stepTitle: String
    let stepIndex: Int
    let totalSteps: Int
    let stepMinutes: Int
    let stepStatuses: [SOPAssistAtomStatus]
    let stepTitles: [String]
    let hasDetailedSteps: Bool
    /// 清单副标题左侧：如「产品岛」
    let islandLabel: String
    /// 清单副标题右侧：如「命核首页」（当前任务名）
    let taskScopeLabel: String
    /// 各步完成可获金币（与沙滩插旗奖励一致）
    let stepCoinRewards: [Int]
    /// 地图三面旗对应的 3 个关键阶段（每阶段含若干清单项）
    let routeStages: [ActionFocusRouteStage]

    static func buildRouteStages(
        stages: [String],
        stageIDs: [String],
        steps: [SOPAssistAtomStep],
        fallbackMinutes: Int
    ) -> [ActionFocusRouteStage] {
        let stageCount = 3
        let names = normalizedMapStageNames(from: stages, count: stageCount)
        var buckets = Array(repeating: [Int](), count: stageCount)
        var boundCount = 0

        for (idx, step) in steps.enumerated() {
            let bucket = bucketIndex(
                for: step,
                payloadStages: stages,
                payloadStageIDs: stageIDs,
                displayNames: names
            )
            buckets[bucket].append(idx)
            if step.belongsToStageID != nil || step.belongsToStageName != nil {
                boundCount += 1
            }
        }

        if steps.isEmpty {
            return (0 ..< stageCount).map { i in
                ActionFocusRouteStage(
                    order: i + 1,
                    name: names[i],
                    itemCount: i == 0 ? 1 : 0,
                    completedCount: 0,
                    totalMinutes: max(1, fallbackMinutes),
                    status: i == 0 ? .active : .todo
                )
            }
        }

        if boundCount == 0 {
            buckets = evenlySplitIndices(count: steps.count, into: stageCount)
        } else if buckets.contains(where: { $0.isEmpty }) {
            buckets = evenlySplitIndices(count: steps.count, into: stageCount)
        }

        var firstIncomplete: Int?
        var draft: [(name: String, itemCount: Int, completed: Int, minutes: Int, status: SOPAssistAtomStatus)] = []

        for i in 0 ..< stageCount {
            let indices = buckets[i]
            let itemCount = indices.count
            let completed = indices.filter { steps[$0].status == .done }.count
            let minutes = indices.reduce(0) { partial, idx in
                partial + max(1, steps[idx].durationMinutes)
            }
            let status: SOPAssistAtomStatus
            if itemCount == 0 {
                status = .todo
            } else if completed >= itemCount {
                status = .done
            } else if firstIncomplete == nil {
                firstIncomplete = i
                status = .active
            } else {
                status = .todo
            }
            draft.append((
                name: names[i],
                itemCount: itemCount,
                completed: completed,
                minutes: max(itemCount > 0 ? minutes : fallbackMinutes, 1),
                status: status
            ))
        }

        return draft.enumerated().map { idx, row in
            ActionFocusRouteStage(
                order: idx + 1,
                name: row.name,
                itemCount: row.itemCount,
                completedCount: row.completed,
                totalMinutes: row.minutes,
                status: row.status
            )
        }
    }

    private static func normalizedMapStageNames(from stages: [String], count: Int) -> [String] {
        let defaults = SOPGenerator.defaultProfessionalStagesForAssist
        let cleaned = stages
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        var names: [String] = []
        for i in 0 ..< count {
            if i < cleaned.count {
                names.append(cleaned[i])
            } else if i < defaults.count {
                names.append(defaults[i])
            } else {
                names.append("阶段 \(i + 1)")
            }
        }
        return names
    }

    private static func evenlySplitIndices(count: Int, into parts: Int) -> [[Int]] {
        var buckets = Array(repeating: [Int](), count: parts)
        guard count > 0 else { return buckets }
        for idx in 0 ..< count {
            buckets[idx % parts].append(idx)
        }
        return buckets
    }

    private static func bucketIndex(
        for step: SOPAssistAtomStep,
        payloadStages: [String],
        payloadStageIDs: [String],
        displayNames: [String]
    ) -> Int {
        let stageCount = 3
        guard !payloadStages.isEmpty else {
            return 0
        }

        var payloadIndex = 0
        if let sid = step.belongsToStageID?.trimmingCharacters(in: .whitespacesAndNewlines),
           !sid.isEmpty,
           let hit = payloadStageIDs.firstIndex(of: sid) {
            payloadIndex = hit
        } else if let name = step.belongsToStageName?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !name.isEmpty,
                  let hit = payloadStages.firstIndex(of: name) {
            payloadIndex = hit
        } else {
            return 0
        }

        if payloadStages.count <= stageCount {
            return min(payloadIndex, stageCount - 1)
        }
        if payloadIndex == 0 { return 0 }
        if payloadIndex == 1 { return 1 }
        return 2
    }
}

/// 专注「地图」页岛屿关卡与章节进度（由 `ActionPageLayout.focusStepMapDisplayContext` 解析）。
struct ActionFocusStepMapDisplayContext: Equatable {
    let chapterSubtitle: String
    let chapterCompleted: Int
    let chapterTotal: Int
    let levelNodes: [ActionFocusMapLevelNode]
    let expeditionRemainingSeconds: Int
}

enum ActionFocusMapLevelState: Equatable {
    case completed
    case active
    case upcoming
    case lockedSideQuest
}

struct ActionFocusMapLevelNode: Identifiable, Equatable {
    let id: Int
    let order: Int
    let state: ActionFocusMapLevelState

    init(order: Int, state: ActionFocusMapLevelState) {
        self.id = order
        self.order = order
        self.state = state
    }
}

// MARK: - Design tokens（与参考稿 473×1024 对齐）

private enum FSE {
    static let refW: CGFloat = 473
    static let refH: CGFloat = 1024

    static let bg = "be12"
    static let mapBtn = "31f9"
    static let listBtn = "986"
    static let coinIcon = "628"
    static let routeWalker = "587f"
    static let routeStone = "494"
    static let routeCompleteFlag = "f1c87"
    static let routeCrystal = "2b05"

    static let navColumnOrigin = CGPoint(x: 28, y: 66)
    static let navButtonSpacing: CGFloat = 10
    static let mapSize = CGSize(width: 61, height: 58)
    static let listSize = CGSize(width: 64, height: 56)

    static let coinTop: CGFloat = 74
    static let coinTrailing: CGFloat = 22

    static let cardCenter = CGPoint(x: 236.5, y: 420)
    static let cardSize = CGSize(width: 318, height: 200)

    static let routeCenterY: CGFloat = 786
    static let routeNodeRowHeight: CGFloat = 174
    static let routeCharacterSize = CGSize(width: 84, height: 128)
    static let routeProgressStartX: CGFloat = 62
    static let routeProgressWidth: CGFloat = 354
    static let routeProgressHeight: CGFloat = 8
    static let routeNodeSize: CGFloat = 78
    static let routeCrystalSize: CGFloat = 92
    static let bottomActionBarCenter = CGPoint(x: 236.5, y: 934)
    static let chromeScale: CGFloat = 1.38

    static let coinsPerStep = 10
    static let flyingCoinBurstCount = 5
    static let flyingCoinSize: CGFloat = 36
    static let flyingCoinFlyDuration: Double = 1.85
    static let flyingCoinStaggerDelay: Double = 0.14
    /// 完成节点后每隔多久飞一批金币到角标（秒）
    static let coinDripInterval: Double = 2
    static let coinDripWaveCount = 5

    static let focusBlue = Color(red: 0.22, green: 0.52, blue: 0.92)
    static let deepInk = Color(red: 0.18, green: 0.16, blue: 0.14)
    static let stepMuted = Color(red: 0.42, green: 0.46, blue: 0.52)

    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }
    static func font(_ design: CGFloat, scale: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: design * scale, weight: weight)
    }

    /// 卡片标题：去掉仅含时长的冗余行，以及尾部重复的 `(5min)` 类后缀。
    static func cardTitle(_ raw: String) -> String {
        let lines = raw
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let filtered = lines.filter { !isMinuteOnlyLine($0) }
        let source = filtered.isEmpty ? lines : filtered
        let cleaned = source.map { stripTrailingMinuteSuffix($0) }.filter { !$0.isEmpty }
        return cleaned.joined(separator: "\n")
    }

    private static func isMinuteOnlyLine(_ line: String) -> Bool {
        let t = line
            .replacingOccurrences(of: " ", with: "")
            .lowercased()
        let patterns = [
            #"^\(?\d+min\)?$"#,
            #"^（\d+min）$"#,
            #"^\(?\d+分钟\)?$"#,
            #"^（\d+分钟）$"#
        ]
        return patterns.contains { p in
            (try? NSRegularExpression(pattern: p)).flatMap {
                $0.firstMatch(in: t, range: NSRange(t.startIndex..., in: t)) != nil
            } ?? false
        }
    }

    private static func stripTrailingMinuteSuffix(_ text: String) -> String {
        var t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let patterns = [
            #"\s*[\(（]\s*\d+\s*min\s*[\)）]\s*$"#,
            #"\s*[\(（]\s*\d+\s*分钟\s*[\)）]\s*$"#,
            #"\s*·\s*\d+\s*分钟\s*$"#
        ]
        for p in patterns {
            guard let regex = try? NSRegularExpression(pattern: p, options: .caseInsensitive) else { continue }
            let range = NSRange(t.startIndex..., in: t)
            t = regex.stringByReplacingMatches(in: t, range: range, withTemplate: "")
        }
        return t.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

private enum FocusStepSFX {
    private static let landImpact = UIImpactFeedbackGenerator(style: .medium)
    private static let settleImpact = UIImpactFeedbackGenerator(style: .soft)
    private static var plantPlayer: AVAudioPlayer?

    /// 完成路线节点：声效与触感错开，落在节点点亮时（约 0.55s），整体更慢更沉。
    static func completeRouteNode() {
        let lift = UIImpactFeedbackGenerator(style: .light)
        lift.prepare()
        lift.impactOccurred(intensity: 0.35)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
            landImpact.prepare()
            landImpact.impactOccurred(intensity: 0.82)
            playPlantSound()
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.05) {
            settleImpact.prepare()
            settleImpact.impactOccurred(intensity: 0.42)
        }
    }

    private static func playPlantSound() {
        let candidates = [
            "sfx_action_route_complete.wav",
            "sfx_action_route_complete.mp3",
            "sfx_action_route_complete.m4a",
            "sfx_action_tap.wav",
            "sfx_action_tap.mp3"
        ]
        for name in candidates {
            let base = (name as NSString).deletingPathExtension
            let ext = (name as NSString).pathExtension
            guard let url = Bundle.main.url(forResource: base, withExtension: ext) else { continue }
            do {
                let player = try AVAudioPlayer(contentsOf: url)
                player.enableRate = true
                player.rate = 0.72
                player.volume = 0.9
                player.prepareToPlay()
                plantPlayer = player
                player.play()
                return
            } catch {
                continue
            }
        }
        AudioServicesPlaySystemSound(1104)
    }

    static func sheetOpen() {
        let light = UIImpactFeedbackGenerator(style: .light)
        light.prepare()
        light.impactOccurred()
    }
}

struct ActionFocusStepPage: View {
    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject private var gameState: GameState

    let scale: CGFloat
    let context: ActionFocusStepDisplayContext
    let mapContext: ActionFocusStepMapDisplayContext
    /// 各步插旗领币记录（与持久化 `.done` 解耦，避免 UI 已全亮但结算按钮不出现）。
    let creditedStepIndices: Set<Int>
    /// 整场任务预计时长（分钟），用于顶栏倒计时与「完成步骤」解锁。
    let taskEstimatedMinutes: Int
    /// 深渊 Deep Focus 已启动时，用契约起止时间与 DeviceActivity 对齐（含授权/选 App 耗时）。
    let plannedSessionStartDate: Date?
    let plannedSessionEndDate: Date?
    /// 深渊会话由 `ActionPageLayout` + `FocusEngine` 负责三次警告 / 多重失败；本页不再本地弹切屏警告。
    var abyssSessionActive: Bool = false
    /// 由父级注入切屏监控（沙滩页须在 cover 内闭环 scenePhase）。
    var onFocusScenePhaseChange: ((ScenePhase) -> Void)? = nil
    let onCompleteStep: (Int, Int) -> Void
    let onNeedHelp: (Int) -> Void
    let onEnterSettlement: (Int) -> Void

    @State private var sheetStepIndex: Int?
    @State private var showProofSheet = false
    @State private var currentStepProofUploaded = false
    @State private var currentStepProofToken = ""
    @State private var pulsingRouteNodeIndex: Int?
    @State private var showChecklistPage = false
    @State private var showMapPage = false
    /// 默认沉浸：仅步骤卡片 + 路线节点；点空白切换显示地图 / 清单 / 计时（金币角标常驻）。
    @State private var showChrome = false
    @State private var sessionStart = Date()
    @State private var elapsedSeconds = 0
    @AppStorage("game_total_coins_v1") private var liveCoinBalance: Int = 0
    @State private var flyingCoins: [FocusFlyingCoin] = []
    @State private var coinBadgePulse = false
    @State private var coinBadgeCenter: CGPoint = .zero
    @State private var coinRewardStartedStepIndices: Set<Int> = []
    /// 本地已完成步骤（节点点亮后立即写入，不等待父视图刷新持久化 / 领币记录）。
    @State private var completedStepIndices: Set<Int> = []
    @State private var crystalHarvestPulse = false
    @State private var crystalHarvestBurst = false
    @State private var crystalAbsorbing = false
    @State private var crystalCollected = false
    @State private var pendingScreenSwitchWarning = false
    @State private var showScreenSwitchWarning = false
    /// DEBUG：跳过整场专注等待，立刻解锁「完成步骤 / 进入结算」。
    @State private var debugForceFocusComplete = false

    private let sessionTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var fallbackCurrentStepIndex: Int {
        max(0, min(max(1, context.totalSteps) - 1, context.stepIndex - 1))
    }

    private var currentStepIndex: Int {
        let total = max(1, context.totalSteps)
        if let firstIncomplete = (0 ..< total).first(where: { !isStepComplete(at: $0) }) {
            return firstIncomplete
        }
        return min(fallbackCurrentStepIndex, total - 1)
    }

    private var displayStepNumber: Int {
        min(max(1, currentStepIndex + 1), max(1, context.totalSteps))
    }

    private var displayTitle: String {
        let raw = stepTitle(at: currentStepIndex) ?? context.stepTitle
        let cleaned = FSE.cardTitle(raw)
        return cleaned.isEmpty ? raw : cleaned
    }

    private func rawStepStatus(at index: Int) -> SOPAssistAtomStatus {
        guard index < context.stepStatuses.count else {
            return index == fallbackCurrentStepIndex ? .active : .todo
        }
        return context.stepStatuses[index]
    }

    private func stepStatus(at index: Int) -> SOPAssistAtomStatus {
        if isStepComplete(at: index) {
            return .done
        }
        return index == currentStepIndex ? .active : rawStepStatus(at: index)
    }

    private var effectiveCompletedStepIndices: Set<Int> {
        var merged = completedStepIndices
        merged.formUnion(creditedStepIndices)
        for (idx, status) in context.stepStatuses.enumerated() where status == .done {
            merged.insert(idx)
        }
        if let pulsing = pulsingRouteNodeIndex {
            merged.insert(pulsing)
        }
        return merged
    }

    private func isStepComplete(at index: Int) -> Bool {
        effectiveCompletedStepIndices.contains(index) || rawStepStatus(at: index) == .done
    }

    private var allStepsComplete: Bool {
        guard context.totalSteps > 0 else { return false }
        return (0 ..< context.totalSteps).allSatisfy { isStepComplete(at: $0) }
    }

    private var routeStepNodeCount: Int {
        max(0, context.totalSteps - 1)
    }

    private var routeNodeCount: Int {
        routeStepNodeCount + 1
    }

    private var usesWallClockFocusWindow: Bool {
        plannedSessionStartDate != nil && plannedSessionEndDate != nil
    }

    private var requiredFocusSeconds: Int {
        if usesWallClockFocusWindow,
           let start = plannedSessionStartDate,
           let end = plannedSessionEndDate
        {
            return max(1, Int(end.timeIntervalSince(start)))
        }
        return max(1, taskEstimatedMinutes) * 60
    }

    private var remainingFocusSeconds: Int {
        if debugForceFocusComplete { return 0 }
        if usesWallClockFocusWindow, let end = plannedSessionEndDate {
            return max(0, Int(ceil(end.timeIntervalSinceNow)))
        }
        return max(0, requiredFocusSeconds - elapsedSeconds)
    }

    private func syncElapsedFromFocusWindow(now: Date = Date()) {
        if debugForceFocusComplete {
            elapsedSeconds = requiredFocusSeconds
            return
        }
        if usesWallClockFocusWindow, let end = plannedSessionEndDate {
            let remaining = max(0, Int(ceil(end.timeIntervalSince(now))))
            elapsedSeconds = max(0, requiredFocusSeconds - remaining)
            return
        }
        elapsedSeconds = max(0, Int(now.timeIntervalSince(sessionStart)))
    }

    /// 时间到，或当前步已提交防伪凭证，可完成步骤（深渊会话必须等满整场时长）。
    private var canCompleteStep: Bool {
        if debugForceFocusComplete { return true }
        if elapsedSeconds >= requiredFocusSeconds { return true }
        if abyssSessionActive { return false }
        return currentStepProofUploaded
    }

    /// 整场专注时长满足后，才允许进入结算。
    private var canEnterSettlement: Bool {
        if debugForceFocusComplete { return true }
        return elapsedSeconds >= requiredFocusSeconds
    }

    private func syncCompletedStepIndicesFromExternalSources() {
        var merged = completedStepIndices
        merged.formUnion(creditedStepIndices)
        for (idx, status) in context.stepStatuses.enumerated() where status == .done {
            merged.insert(idx)
        }
        completedStepIndices = merged
    }

    private func presentHelpSheet(stepIndex idx: Int) {
        if allStepsComplete {
            guard canEnterSettlement else { return }
            onEnterSettlement(elapsedSeconds)
            return
        }
        guard idx >= 0, idx < context.totalSteps else { return }
        guard stepStatus(at: idx) != .done else { return }
        FocusStepSFX.sheetOpen()
        withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
            sheetStepIndex = idx
        }
    }

    private func completeCurrentStep() {
        guard canCompleteStep else { return }
        let idx = currentStepIndex
        guard idx >= 0, idx < context.totalSteps else { return }
        guard !isStepComplete(at: idx) else { return }

        completedStepIndices.insert(idx)
        pulsingRouteNodeIndex = idx
        FocusStepSFX.completeRouteNode()
        let sessionSecs = max(0, elapsedSeconds)
        onCompleteStep(idx, sessionSecs)
        // 深渊整场契约：计时连续累计，不因单步完成而重置。
        if !abyssSessionActive {
            sessionStart = Date()
            elapsedSeconds = 0
        }
        currentStepProofUploaded = false
        currentStepProofToken = ""
        revealChromeIfAllStepsComplete()
    }

    private func presentChecklistPage() {
        guard sheetStepIndex == nil else { return }
        FocusStepSFX.sheetOpen()
        withAnimation(.spring(response: 0.32, dampingFraction: 0.88)) {
            showMapPage = false
            showChecklistPage = true
        }
    }

    private func dismissChecklistPage() {
        withAnimation(.spring(response: 0.32, dampingFraction: 0.88)) {
            showChecklistPage = false
        }
    }

    private func presentMapPage() {
        guard sheetStepIndex == nil else { return }
        FocusStepSFX.sheetOpen()
        withAnimation(.spring(response: 0.32, dampingFraction: 0.88)) {
            showChecklistPage = false
            showMapPage = true
        }
    }

    private func dismissMapPage() {
        withAnimation(.spring(response: 0.32, dampingFraction: 0.88)) {
            showMapPage = false
        }
    }

    private func toggleChromeFromBlankTap() {
        guard sheetStepIndex == nil, !showProofSheet, !showChecklistPage, !showMapPage else { return }
        withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
            showChrome.toggle()
        }
    }

    private func revealChromeIfAllStepsComplete() {
        guard allStepsComplete else { return }
        withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
            showChrome = true
        }
    }

#if DEBUG
    private func skipFocusWaitForTesting() {
        debugForceFocusComplete = true
        elapsedSeconds = requiredFocusSeconds
        sessionStart = Date().addingTimeInterval(TimeInterval(-requiredFocusSeconds))
        withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
            showChrome = true
        }
    }
#endif

    private func handleScreenSwitchScenePhase(_ phase: ScenePhase) {
        if let onFocusScenePhaseChange {
            onFocusScenePhaseChange(phase)
            return
        }
        // 非监控会话：保留轻量切屏提示（非失败）。
        guard !abyssSessionActive else { return }
        switch phase {
        case .inactive, .background:
            pendingScreenSwitchWarning = true
        case .active:
            guard pendingScreenSwitchWarning else { return }
            pendingScreenSwitchWarning = false
            withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                showScreenSwitchWarning = true
            }
        @unknown default:
            break
        }
    }

    var body: some View {
        GeometryReader { geo in
            let fillScale = max(geo.size.width / FSE.refW, geo.size.height / FSE.refH)
            let canvasW = FSE.refW * fillScale
            let canvasH = FSE.refH * fillScale
            let offsetX = (geo.size.width - canvasW) / 2
            let offsetY = (geo.size.height - canvasH) / 2

            ZStack {
                backgroundLayer(width: geo.size.width, height: geo.size.height)

                ZStack(alignment: .topLeading) {
                    coinBadge(fillScale: fillScale, enlarged: true)
                        .zIndex(8)

                    navButtons(fillScale: fillScale, enlarged: true)
                        .opacity(showChrome ? 1 : 0.001)
                        .allowsHitTesting(showChrome)
                        .zIndex(12)
                    sessionTimerBadge(fillScale: fillScale)
                        .zIndex(12)
#if DEBUG
                    debugSkipFocusWaitButton(fillScale: fillScale)
                        .zIndex(40)
#endif

                    stepCard(fillScale: fillScale)
                        .zIndex(allStepsComplete ? 14 : 15)
                    if allStepsComplete {
                        sessionCompleteButton(fillScale: fillScale)
                            .zIndex(30)
                    } else {
                        bottomStepActionBar(fillScale: fillScale)
                            .zIndex(18)
                    }
                    focusRouteLayer(fillScale: fillScale)
                        .zIndex(6)
                    flyingCoinsOverlay(fillScale: fillScale)
                        .zIndex(9)
                }
                .frame(width: canvasW, height: canvasH, alignment: .topLeading)
                .offset(x: offsetX, y: offsetY)
                .coordinateSpace(name: FocusStepCanvasSpace.name)
                .onPreferenceChange(FocusCoinBadgeAnchorKey.self) { coinBadgeCenter = $0 }

                if let idx = sheetStepIndex {
                    stepHelpSheet(stepIndex: idx, fillScale: fillScale)
                        .frame(width: geo.size.width, height: geo.size.height)
                        .zIndex(100)
                }

                if showProofSheet {
                    stepProofSheet(fillScale: fillScale)
                        .frame(width: geo.size.width, height: geo.size.height)
                        .zIndex(110)
                }

                if showMapPage {
                    ActionFocusStepMapPage(
                        scale: fillScale,
                        context: context,
                        mapContext: mapContext,
                        elapsedSeconds: elapsedSeconds,
                        onOpenList: { presentChecklistPage() },
                        onDismiss: { dismissMapPage() },
                        onContinueExpedition: { dismissMapPage() }
                    )
                    .frame(width: geo.size.width, height: geo.size.height)
                    .transition(.opacity.combined(with: .move(edge: .leading)))
                    .zIndex(150)
                }

                if showChecklistPage {
                    ActionFocusStepChecklistPage(
                        scale: fillScale,
                        context: context,
                        onOpenMap: { presentMapPage() },
                        onDismiss: { dismissChecklistPage() }
                    )
                    .frame(width: geo.size.width, height: geo.size.height)
                    .transition(.opacity.combined(with: .move(edge: .trailing)))
                    .zIndex(150)
                }

                if showScreenSwitchWarning {
                    focusStepScreenSwitchWarningLayer(fillScale: fillScale) {
                        withAnimation(.spring(response: 0.22, dampingFraction: 0.9)) {
                            showScreenSwitchWarning = false
                        }
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                    .zIndex(300)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
        .onAppear {
            sessionStart = Date()
            elapsedSeconds = 0
            syncElapsedFromFocusWindow()
            syncCompletedStepIndicesFromExternalSources()
            revealChromeIfAllStepsComplete()
            if allStepsComplete {
                crystalCollected = true
            }
        }
        .onChange(of: taskEstimatedMinutes) { _, _ in
            sessionStart = Date()
            elapsedSeconds = 0
            syncElapsedFromFocusWindow()
        }
        .onChange(of: plannedSessionEndDate) { _, _ in
            syncElapsedFromFocusWindow()
        }
        .onReceive(sessionTimer) { _ in
            syncElapsedFromFocusWindow()
        }
        .onChange(of: context.stepStatuses) { _, _ in
            syncCompletedStepIndicesFromExternalSources()
            revealChromeIfAllStepsComplete()
        }
        .onChange(of: creditedStepIndices) { _, _ in
            syncCompletedStepIndicesFromExternalSources()
            revealChromeIfAllStepsComplete()
        }
        .onChange(of: completedStepIndices) { _, _ in
            revealChromeIfAllStepsComplete()
        }
        .onChange(of: allStepsComplete) { oldValue, newValue in
            guard !oldValue, newValue else { return }
            triggerCrystalHarvest()
        }
        .onChange(of: scenePhase) { _, phase in
            handleScreenSwitchScenePhase(phase)
        }
    }

    // MARK: - Background

    private func backgroundLayer(width: CGFloat, height: CGFloat) -> some View {
        Group {
            if UIImage(named: FSE.bg) != nil {
                Image(FSE.bg)
                    .resizable()
                    .renderingMode(.original)
                    .interpolation(.high)
                    .scaledToFill()
            } else {
                LinearGradient(
                    colors: [
                        Color(red: 0.45, green: 0.78, blue: 0.98),
                        Color(red: 0.18, green: 0.62, blue: 0.88)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
        .frame(width: width, height: height, alignment: .top)
        .clipped()
        .contentShape(Rectangle())
        .onTapGesture { toggleChromeFromBlankTap() }
    }

    // MARK: - Top chrome（点空白切换显示；显示时放大）

    private func navButtons(fillScale fs: CGFloat, enlarged: Bool) -> some View {
        let scaleMul = enlarged ? FSE.chromeScale : 1
        return VStack(spacing: FSE.pt(FSE.navButtonSpacing * scaleMul, scale: fs)) {
            assetNavButton(
                asset: FSE.mapBtn,
                fallbackSize: FSE.mapSize,
                label: "地图",
                fillScale: fs,
                sizeMultiplier: scaleMul,
                action: presentMapPage
            )

            assetNavButton(
                asset: FSE.listBtn,
                fallbackSize: FSE.listSize,
                label: "清单",
                fillScale: fs,
                sizeMultiplier: scaleMul,
                action: presentChecklistPage
            )
        }
        .offset(
            x: FSE.pt(FSE.navColumnOrigin.x, scale: fs),
            y: FSE.pt(FSE.navColumnOrigin.y, scale: fs)
        )
        .transition(.opacity.combined(with: .scale(scale: 0.92, anchor: .topLeading)))
    }

    private func assetNavButton(
        asset: String,
        fallbackSize: CGSize,
        label: String,
        fillScale fs: CGFloat,
        sizeMultiplier: CGFloat = 1,
        action: @escaping () -> Void
    ) -> some View {
        let iconW = FSE.pt(fallbackSize.width * sizeMultiplier, scale: fs)
        let iconH = FSE.pt(fallbackSize.height * sizeMultiplier, scale: fs)
        let labelFont = FSE.font(11 * sizeMultiplier, scale: fs, weight: .heavy)

        return Button(action: action) {
            VStack(spacing: FSE.pt(4 * sizeMultiplier, scale: fs)) {
                Image(asset)
                    .resizable()
                    .renderingMode(.original)
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(width: iconW, height: iconH)

                Text(label)
                    .font(labelFont)
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.45), radius: FSE.pt(2, scale: fs), y: FSE.pt(1, scale: fs))
            }
            .frame(width: iconW, alignment: .center)
        }
        .buttonStyle(.plain)
    }

    private func coinBadge(fillScale fs: CGFloat, enlarged: Bool) -> some View {
        let scaleMul = enlarged ? FSE.chromeScale : 1
        let iconSide = FSE.pt(18 * scaleMul, scale: fs)
        return HStack(spacing: FSE.pt(5 * scaleMul, scale: fs)) {
            Group {
                if UIImage(named: FSE.coinIcon) != nil {
                    Image(FSE.coinIcon)
                        .resizable()
                        .renderingMode(.original)
                        .interpolation(.high)
                        .scaledToFit()
                } else {
                    Image(systemName: "bitcoinsign.circle.fill")
                        .foregroundStyle(Color(red: 0.98, green: 0.82, blue: 0.22))
                }
            }
            .frame(width: iconSide, height: iconSide)

            Text(formattedCoins(liveCoinBalance))
                .font(FSE.font(14 * scaleMul, scale: fs, weight: .bold))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, FSE.pt(12 * scaleMul, scale: fs))
        .padding(.vertical, FSE.pt(7 * scaleMul, scale: fs))
        .background(
            Capsule(style: .continuous)
                .fill(Color.black.opacity(0.42))
        )
        .overlay(
            Capsule(style: .continuous)
                .stroke(Color.white.opacity(0.18), lineWidth: 1)
        )
        .scaleEffect(coinBadgePulse ? 1.08 : 1)
        .animation(.spring(response: 0.28, dampingFraction: 0.62), value: coinBadgePulse)
        .background {
            GeometryReader { geo in
                Color.clear
                    .preference(
                        key: FocusCoinBadgeAnchorKey.self,
                        value: geo.frame(in: .named(FocusStepCanvasSpace.name)).centerPoint
                    )
            }
        }
        .position(
            x: FSE.refW * fs - FSE.pt(FSE.coinTrailing, scale: fs) - FSE.pt(54 * scaleMul, scale: fs),
            y: FSE.pt(FSE.coinTop, scale: fs) + FSE.pt(16 * scaleMul, scale: fs)
        )
    }

    private func sessionTimerBadge(fillScale fs: CGFloat) -> some View {
        HStack(spacing: FSE.pt(6, scale: fs)) {
            Image(systemName: "timer")
                .font(.system(size: FSE.pt(14, scale: fs), weight: .semibold))
                .foregroundStyle(.white.opacity(0.92))

            Text(formattedCountdown(remainingFocusSeconds))
                .font(FSE.font(16, scale: fs, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(.white)
        }
        .padding(.horizontal, FSE.pt(14, scale: fs))
        .padding(.vertical, FSE.pt(8, scale: fs))
        .background(
            Capsule(style: .continuous)
                .fill(Color.black.opacity(0.44))
        )
        .overlay(
            Capsule(style: .continuous)
                .stroke(Color.white.opacity(0.2), lineWidth: 1)
        )
        .position(x: FSE.pt(236.5, scale: fs), y: FSE.pt(118, scale: fs))
        .transition(.opacity.combined(with: .scale(scale: 0.9)))
    }

#if DEBUG
    private func debugSkipFocusWaitButton(fillScale fs: CGFloat) -> some View {
        let btnW = FSE.pt(132, scale: fs)
        let btnH = FSE.pt(34, scale: fs)
        return Button(action: skipFocusWaitForTesting) {
            Text("测试：跳过专注")
                .font(FSE.font(13, scale: fs, weight: .bold))
                .foregroundStyle(.white.opacity(0.92))
                .frame(width: btnW, height: btnH)
                .background(
                    Capsule(style: .continuous)
                        .fill(Color.black.opacity(0.46))
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(Color.white.opacity(0.34), lineWidth: 1)
                        )
                )
        }
        .buttonStyle(FocusStepPressButtonStyle())
        .accessibilityLabel("测试：跳过专注")
        .position(x: FSE.pt(236.5, scale: fs), y: FSE.pt(162, scale: fs))
    }
#endif

    // MARK: - Step card（点击当前步骤弹出操作弹窗）

    private func stepCard(fillScale fs: CGFloat) -> some View {
        let w = FSE.pt(FSE.cardSize.width, scale: fs)
        let h = FSE.pt(FSE.cardSize.height, scale: fs)
        let cx = FSE.pt(FSE.cardCenter.x, scale: fs)
        let cy = FSE.pt(FSE.cardCenter.y, scale: fs)
        let stepIdx = currentStepIndex

        return Button {
            if allStepsComplete {
                guard canEnterSettlement else { return }
                onEnterSettlement(elapsedSeconds)
            } else {
                presentHelpSheet(stepIndex: stepIdx)
            }
        } label: {
            if allStepsComplete {
                stepCardSettlementBody(fillScale: fs, width: w, cardMinHeight: h)
                    .contentShape(RoundedRectangle(cornerRadius: FSE.pt(22, scale: fs), style: .continuous))
            } else {
                stepCardBody(fillScale: fs, width: w, cardMinHeight: h)
                    .contentShape(RoundedRectangle(cornerRadius: FSE.pt(22, scale: fs), style: .continuous))
            }
        }
        .buttonStyle(FocusStepPressButtonStyle())
        .accessibilityLabel("当前步骤：\(displayTitle)，步骤 \(displayStepNumber) 共 \(context.totalSteps)")
        .accessibilityHint(allStepsComplete ? "点按进入结算" : "点按打开帮助")
        .frame(width: w, height: h)
        .offset(x: cx - w / 2, y: cy - h / 2)
        .zIndex(15)
    }

    private func stepCardBody(fillScale fs: CGFloat, width w: CGFloat, cardMinHeight h: CGFloat) -> some View {
        VStack(spacing: FSE.pt(14, scale: fs)) {
            stepCardIcon(fillScale: fs)
            stepCardTitleBlock(fillScale: fs)
            stepCardProgressLine(fillScale: fs)
        }
        .padding(.horizontal, FSE.pt(22, scale: fs))
        .padding(.vertical, FSE.pt(24, scale: fs))
        .frame(width: w, height: h, alignment: .center)
        .background(stepCardBackground(fillScale: fs))
        .overlay(stepCardBorder(fillScale: fs))
    }

    private func stepCardIcon(fillScale fs: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.34, green: 0.68, blue: 0.98),
                            Color(red: 0.16, green: 0.46, blue: 0.92)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: FSE.pt(54, scale: fs), height: FSE.pt(54, scale: fs))
                .shadow(color: FSE.focusBlue.opacity(0.35), radius: FSE.pt(8, scale: fs), y: FSE.pt(3, scale: fs))

            Image(systemName: "scope")
                .font(.system(size: FSE.pt(24, scale: fs), weight: .bold))
                .foregroundStyle(.white)
        }
    }

    private func stepCardTitleBlock(fillScale fs: CGFloat) -> some View {
        ScrollView(.vertical, showsIndicators: false) {
            Text(displayTitle)
                .font(FSE.font(22, scale: fs, weight: .heavy))
                .foregroundStyle(FSE.deepInk)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, FSE.pt(8, scale: fs))
        }
        .frame(maxHeight: FSE.pt(132, scale: fs))
    }

    private func stepCardProgressLine(fillScale fs: CGFloat) -> some View {
        HStack(spacing: 0) {
            Text("步骤 ")
                .font(FSE.font(15, scale: fs, weight: .bold))
                .foregroundStyle(FSE.stepMuted)
            Text("\(displayStepNumber)/\(max(1, context.totalSteps))")
                .font(FSE.font(15, scale: fs, weight: .bold))
                .foregroundStyle(FSE.focusBlue)
        }
    }

    private func stepCardSettlementBody(fillScale fs: CGFloat, width w: CGFloat, cardMinHeight h: CGFloat) -> some View {
        VStack(spacing: FSE.pt(12, scale: fs)) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: FSE.pt(44, scale: fs), weight: .bold))
                .foregroundStyle(canEnterSettlement ? FSE.focusBlue : FSE.stepMuted)
            Text("全部步骤已完成")
                .font(FSE.font(20, scale: fs, weight: .heavy))
                .foregroundStyle(FSE.deepInk)
            Text(canEnterSettlement ? "点按完成并进入结算" : "专注剩余 \(formattedCountdown(remainingFocusSeconds))")
                .font(FSE.font(15, scale: fs, weight: .semibold))
                .foregroundStyle(canEnterSettlement ? FSE.focusBlue : FSE.stepMuted)
        }
        .padding(.horizontal, FSE.pt(22, scale: fs))
        .padding(.vertical, FSE.pt(24, scale: fs))
        .frame(width: w, height: h, alignment: .center)
        .background(stepCardBackground(fillScale: fs))
        .overlay(stepCardBorder(fillScale: fs))
        .opacity(canEnterSettlement ? 1 : 0.88)
    }

    private func stepCardBackground(fillScale fs: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: FSE.pt(22, scale: fs), style: .continuous)
            .fill(Color(red: 0.99, green: 0.98, blue: 0.96).opacity(0.97))
            .shadow(color: .black.opacity(0.14), radius: FSE.pt(16, scale: fs), y: FSE.pt(8, scale: fs))
    }

    private func stepCardBorder(fillScale fs: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: FSE.pt(22, scale: fs), style: .continuous)
            .stroke(Color.white.opacity(0.85), lineWidth: FSE.pt(1.2, scale: fs))
    }

    // MARK: - Route progress

    private func focusRouteLayer(fillScale fs: CGFloat) -> some View {
        let rowHeight = FSE.pt(FSE.routeNodeRowHeight, scale: fs)
        let canvasW = FSE.refW * fs
        let centerY = FSE.pt(FSE.routeCenterY, scale: fs)

        return ZStack {
            focusRouteStonePath(fillScale: fs)
                .zIndex(2)

            focusRouteCharacter(fillScale: fs)
                .zIndex(12)
        }
        .frame(width: canvasW, height: rowHeight, alignment: .topLeading)
        .offset(y: centerY - rowHeight / 2)
        .animation(.spring(response: 0.82, dampingFraction: 0.82), value: routeVisualProgressFraction)
    }

    private var routeProgressFraction: CGFloat {
        if allStepsComplete {
            return 1
        }
        let total = CGFloat(max(1, context.totalSteps))
        let completed = CGFloat(effectiveCompletedStepIndices.count)
        let progress = completed / total
        return min(max(progress, 0), 1)
    }

    private var routeVisualProgressFraction: CGFloat {
        if allStepsComplete {
            return 1
        }
        let total = CGFloat(max(1, context.totalSteps))
        let completed = CGFloat(effectiveCompletedStepIndices.count)
        let progress = completed / total
        return min(max(progress, 0), 0.44)
    }

    private func focusRouteStonePath(fillScale fs: CGFloat) -> some View {
        let w = FSE.pt(FSE.routeProgressWidth, scale: fs)
        let h = FSE.pt(FSE.routeProgressHeight, scale: fs)
        let x = FSE.pt(FSE.routeProgressStartX, scale: fs)
        let y = FSE.pt(FSE.routeNodeRowHeight * 0.70, scale: fs)

        return Button {
            if allStepsComplete {
                onEnterSettlement(elapsedSeconds)
            } else {
                presentHelpSheet(stepIndex: currentStepIndex)
            }
        } label: {
            ZStack {
                Capsule(style: .continuous)
                    .fill(Color(red: 0.45, green: 0.43, blue: 0.40).opacity(0.92))
                    .frame(width: w, height: h * 0.82)
                    .overlay(
                        Capsule(style: .continuous)
                            .stroke(Color.white.opacity(0.26), lineWidth: FSE.pt(1.2, scale: fs))
                    )
                    .shadow(color: .black.opacity(0.32), radius: FSE.pt(4, scale: fs), y: FSE.pt(2, scale: fs))

                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 1.0, green: 0.88, blue: 0.45),
                                Color(red: 1.0, green: 0.64, blue: 0.12)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(FSE.pt(8, scale: fs), w * routeVisualProgressFraction), height: FSE.pt(6, scale: fs))
                    .frame(width: w, alignment: .leading)
                    .shadow(color: Color(red: 1.0, green: 0.70, blue: 0.18).opacity(0.72), radius: FSE.pt(8, scale: fs))

                if !crystalCollected {
                    ForEach(0..<routeNodeCount, id: \.self) { index in
                        focusRouteStoneNode(index: index, fillScale: fs)
                            .position(x: FSE.pt(routeNodeX(index: index), scale: fs) - x, y: 0)
                    }
                }
            }
            .frame(width: w, height: FSE.pt(88, scale: fs))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .frame(width: w, height: FSE.pt(88, scale: fs))
        .position(x: x + w / 2, y: y)
    }

    private func focusRouteStoneNode(index: Int, fillScale fs: CGFloat) -> some View {
        let completedNodeCount = min(
            routeNodeCount - 1,
            Int((routeVisualProgressFraction * CGFloat(routeNodeCount - 1)).rounded(.down)) + 1
        )
        let isCompleted = index < completedNodeCount
        let isFinal = index == routeNodeCount - 1
        let nodeSize = FSE.pt(isFinal ? FSE.routeCrystalSize : FSE.routeNodeSize, scale: fs)

        return ZStack {
            if isFinal {
                ZStack {
                    if crystalHarvestBurst {
                        Circle()
                            .stroke(Color.cyan.opacity(0.82), lineWidth: FSE.pt(4, scale: fs))
                            .frame(width: nodeSize * 1.18, height: nodeSize * 1.18)
                            .scaleEffect(crystalHarvestPulse ? 1.42 : 0.72)
                            .opacity(crystalHarvestPulse ? 0 : 1)

                        ForEach(0..<8, id: \.self) { index in
                            Image(systemName: "sparkle")
                                .font(.system(size: nodeSize * 0.20, weight: .black))
                                .foregroundStyle(index.isMultiple(of: 2) ? Color.white : Color.cyan)
                                .offset(y: -nodeSize * 0.72)
                                .rotationEffect(.degrees(Double(index) * 45))
                        }
                    }

                    Image(FSE.routeCrystal)
                        .resizable()
                        .renderingMode(.original)
                        .interpolation(.high)
                        .scaledToFit()
                        .frame(width: nodeSize * 0.94, height: nodeSize * 1.18)
                        .shadow(color: Color(red: 0.18, green: 0.72, blue: 1.0).opacity(0.62), radius: FSE.pt(14, scale: fs))
                        .scaleEffect(crystalAbsorbing ? 0.16 : (crystalHarvestPulse ? 1.24 : 1))
                        .opacity(crystalAbsorbing ? 0 : 1)
                        .offset(
                            x: crystalAbsorbing ? -nodeSize * 0.20 : 0,
                            y: crystalAbsorbing ? -nodeSize * 0.54 : 0
                        )
                }
                .animation(.easeOut(duration: 0.62), value: crystalHarvestPulse)
                .animation(.easeIn(duration: 0.54), value: crystalAbsorbing)
                .offset(y: -nodeSize * 0.10)
            } else {
                Image(FSE.routeStone)
                    .resizable()
                    .renderingMode(.original)
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(width: nodeSize, height: nodeSize * 0.72)
                    .shadow(color: .black.opacity(0.28), radius: FSE.pt(4, scale: fs), y: FSE.pt(2, scale: fs))

                if isCompleted {
                    Image(FSE.routeCompleteFlag)
                        .resizable()
                        .renderingMode(.original)
                        .interpolation(.high)
                        .scaledToFit()
                        .frame(width: nodeSize * 0.92, height: nodeSize * 0.92)
                        .shadow(color: Color(red: 0.2, green: 0.9, blue: 0.55).opacity(0.55), radius: FSE.pt(6, scale: fs))
                        .offset(y: -nodeSize * 0.34)
                }
            }
        }
        .frame(width: nodeSize, height: nodeSize * 1.4)
    }

    private func focusRouteCharacter(fillScale fs: CGFloat) -> some View {
        let size = CGSize(
            width: FSE.pt(FSE.routeCharacterSize.width, scale: fs),
            height: FSE.pt(FSE.routeCharacterSize.height, scale: fs)
        )
        let spot = focusRouteCharacterTarget(fillScale: fs)

        return Button {
            if allStepsComplete {
                onEnterSettlement(elapsedSeconds)
            } else {
                presentHelpSheet(stepIndex: currentStepIndex)
            }
        } label: {
            Group {
                if UIImage(named: FSE.routeWalker) != nil {
                    Image(FSE.routeWalker)
                        .resizable()
                        .renderingMode(.original)
                        .interpolation(.high)
                        .scaledToFit()
                } else {
                    Image(systemName: "figure.walk")
                        .font(.system(size: size.height * 0.52, weight: .bold))
                        .foregroundStyle(Color(red: 0.48, green: 0.30, blue: 0.16))
                }
            }
            .frame(width: size.width, height: size.height)
            .shadow(color: .black.opacity(0.24), radius: FSE.pt(5, scale: fs), y: FSE.pt(3, scale: fs))
        }
        .buttonStyle(FocusStepPressButtonStyle())
        .position(
            x: spot.x,
            y: spot.y - size.height * 0.48
        )
    }

    private func focusRouteCharacterTarget(fillScale fs: CGFloat) -> CGPoint {
        let progress = routeVisualProgressFraction
        let x = FSE.pt(FSE.routeProgressStartX + FSE.routeProgressWidth * min(max(progress, 0), 1), scale: fs)
        let y = FSE.pt(FSE.routeNodeRowHeight * 0.70, scale: fs)
        return CGPoint(x: x, y: y)
    }

    private func routeNodeX(index: Int) -> CGFloat {
        if index == routeNodeCount - 1 {
            return FSE.routeProgressStartX + FSE.routeProgressWidth
        }
        let stepFraction = CGFloat(index + 1) / CGFloat(max(1, context.totalSteps))
        return FSE.routeProgressStartX + FSE.routeProgressWidth * stepFraction
    }

    private func triggerCrystalHarvest() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.82) {
            ActionCrystalRewardSFX.play()
            crystalHarvestBurst = true
            crystalHarvestPulse = false
            withAnimation(.easeOut(duration: 0.62)) {
                crystalHarvestPulse = true
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
                withAnimation(.easeIn(duration: 0.54)) {
                    crystalAbsorbing = true
                }
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.86) {
                crystalHarvestBurst = false
                crystalHarvestPulse = false
                crystalAbsorbing = false
                crystalCollected = true
            }
        }
    }

    // MARK: - Bottom step actions

    private func bottomStepActionBar(fillScale fs: CGFloat) -> some View {
        let cx = FSE.pt(FSE.bottomActionBarCenter.x, scale: fs)
        let cy = FSE.pt(FSE.bottomActionBarCenter.y, scale: fs)
        let proofW = FSE.pt(148, scale: fs)
        let completeW = FSE.pt(188, scale: fs)
        let btnH = FSE.pt(52, scale: fs)
        let spacing = FSE.pt(12, scale: fs)
        let totalW = proofW + spacing + completeW

        return HStack(spacing: spacing) {
            Button {
                FocusStepSFX.sheetOpen()
                withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                    showProofSheet = true
                }
            } label: {
                HStack(spacing: FSE.pt(6, scale: fs)) {
                    Image(systemName: currentStepProofUploaded ? "checkmark.seal.fill" : "camera.fill")
                        .font(.system(size: FSE.pt(14, scale: fs), weight: .bold))
                    Text(currentStepProofUploaded ? "已提交凭证" : "提交凭证")
                        .font(FSE.font(15, scale: fs, weight: .heavy))
                }
                .foregroundStyle(currentStepProofUploaded ? Color(red: 0.12, green: 0.58, blue: 0.28) : FSE.focusBlue)
                .frame(width: proofW, height: btnH)
                .background(
                    Capsule(style: .continuous)
                        .fill(Color.white.opacity(0.96))
                )
                .overlay(
                    Capsule(style: .continuous)
                        .stroke(
                            currentStepProofUploaded
                                ? Color(red: 0.12, green: 0.58, blue: 0.28).opacity(0.55)
                                : FSE.focusBlue.opacity(0.55),
                            lineWidth: FSE.pt(1.4, scale: fs)
                        )
                )
                .shadow(color: .black.opacity(0.16), radius: FSE.pt(4, scale: fs), y: FSE.pt(2, scale: fs))
            }
            .buttonStyle(.plain)
            .disabled(currentStepProofUploaded)

            Button(action: completeCurrentStep) {
                Text("完成步骤")
                    .font(FSE.font(16, scale: fs, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(width: completeW, height: btnH)
                    .background(
                        Capsule(style: .continuous)
                            .fill(
                                canCompleteStep
                                    ? LinearGradient(
                                        colors: [
                                            Color(red: 0.34, green: 0.68, blue: 0.98),
                                            Color(red: 0.16, green: 0.46, blue: 0.92)
                                        ],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                    : LinearGradient(
                                        colors: [
                                            Color(red: 0.55, green: 0.58, blue: 0.64),
                                            Color(red: 0.38, green: 0.40, blue: 0.46)
                                        ],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                            )
                    )
                    .shadow(color: FSE.focusBlue.opacity(canCompleteStep ? 0.38 : 0.10), radius: FSE.pt(6, scale: fs), y: FSE.pt(3, scale: fs))
            }
            .buttonStyle(FocusStepPressButtonStyle())
            .opacity(canCompleteStep ? 1 : 0.58)
            .disabled(!canCompleteStep)
        }
        .frame(width: totalW, height: btnH)
        .position(x: cx, y: cy)
    }

    // MARK: - Step help sheet

    private func stepHelpSheet(stepIndex idx: Int, fillScale fs: CGFloat) -> some View {
        let stepLabel: String = {
            if let title = stepTitle(at: idx) {
                return FSE.cardTitle(title)
            }
            return displayTitle.isEmpty ? "第 \(idx + 1) 步" : displayTitle
        }()

        return ZStack {
            Color.black.opacity(0.42)
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.9)) {
                        sheetStepIndex = nil
                    }
                }

            VStack(spacing: FSE.pt(14, scale: fs)) {
                ScrollView(.vertical, showsIndicators: false) {
                    Text(stepLabel)
                        .font(FSE.font(18, scale: fs, weight: .heavy))
                        .foregroundStyle(FSE.deepInk)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, FSE.pt(8, scale: fs))
                }
                .frame(maxHeight: FSE.pt(160, scale: fs))

                Button {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.9)) {
                        sheetStepIndex = nil
                    }
                    onNeedHelp(idx)
                } label: {
                    Text("需要帮助")
                        .font(FSE.font(16, scale: fs, weight: .semibold))
                        .foregroundStyle(FSE.focusBlue)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, FSE.pt(12, scale: fs))
                        .background(
                            Capsule(style: .continuous)
                                .stroke(FSE.focusBlue.opacity(0.55), lineWidth: FSE.pt(1.4, scale: fs))
                        )
                }
                .buttonStyle(.plain)
            }
            .padding(FSE.pt(22, scale: fs))
            .frame(maxWidth: FSE.pt(300, scale: fs))
            .background(
                RoundedRectangle(cornerRadius: FSE.pt(20, scale: fs), style: .continuous)
                    .fill(Color.white)
                    .shadow(color: .black.opacity(0.18), radius: FSE.pt(18, scale: fs), y: FSE.pt(8, scale: fs))
            )
            .padding(.horizontal, FSE.pt(28, scale: fs))
        }
        .transition(.opacity.combined(with: .scale(scale: 0.96)))
        .zIndex(20)
    }

    private func stepProofSheet(fillScale fs: CGFloat) -> some View {
        ZStack {
            Color.black.opacity(0.42)
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.9)) {
                        showProofSheet = false
                    }
                }

            VStack(spacing: FSE.pt(14, scale: fs)) {
                Text("提交步骤凭证")
                    .font(FSE.font(20, scale: fs, weight: .heavy))
                    .foregroundStyle(FSE.deepInk)

                Text("提前完成需拍摄防伪凭证。仅用相机实拍，禁止相册导入。")
                    .font(FSE.font(14, scale: fs, weight: .semibold))
                    .foregroundStyle(FSE.stepMuted)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                AntiCheatProofCaptureControls(
                    scale: fs,
                    proofUploaded: $currentStepProofUploaded,
                    proofToken: $currentStepProofToken,
                    competitiveScore: gameState.competitiveScore,
                    idleTitle: "点击拍摄步骤凭证",
                    doneTitle: "已提交步骤凭证"
                )

                Button {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.9)) {
                        showProofSheet = false
                    }
                } label: {
                    Text(currentStepProofUploaded ? "完成" : "稍后再拍")
                        .font(FSE.font(16, scale: fs, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, FSE.pt(12, scale: fs))
                        .background(
                            Capsule(style: .continuous)
                                .fill(FSE.focusBlue)
                        )
                }
                .buttonStyle(FocusStepPressButtonStyle())
            }
            .padding(FSE.pt(22, scale: fs))
            .frame(maxWidth: FSE.pt(340, scale: fs))
            .background(
                RoundedRectangle(cornerRadius: FSE.pt(20, scale: fs), style: .continuous)
                    .fill(Color.white)
                    .shadow(color: .black.opacity(0.18), radius: FSE.pt(18, scale: fs), y: FSE.pt(8, scale: fs))
            )
            .padding(.horizontal, FSE.pt(24, scale: fs))
        }
        .transition(.opacity.combined(with: .scale(scale: 0.96)))
        .zIndex(20)
    }

    private func stepTitle(at index: Int) -> String? {
        guard index >= 0, index < context.stepTitles.count else { return nil }
        let raw = context.stepTitles[index].trimmingCharacters(in: .whitespacesAndNewlines)
        return raw.isEmpty ? nil : raw
    }

    private func sessionCompleteButton(fillScale fs: CGFloat) -> some View {
        let btnW = FSE.pt(280, scale: fs)
        let btnH = FSE.pt(68, scale: fs)
        let cx = FSE.pt(FSE.refW / 2, scale: fs)
        let cy = FSE.pt(920, scale: fs)
        let enabled = canEnterSettlement

        return Button {
            guard enabled else { return }
            onEnterSettlement(elapsedSeconds)
        } label: {
            VStack(spacing: FSE.pt(4, scale: fs)) {
                Text("完成")
                    .font(FSE.font(18, scale: fs, weight: .heavy))
                    .foregroundStyle(.white)
                Text(enabled ? "进入结算" : "还剩 \(formattedCountdown(remainingFocusSeconds))")
                    .font(FSE.font(13, scale: fs, weight: .semibold))
                    .foregroundStyle(.white.opacity(enabled ? 0.92 : 0.72))
            }
            .frame(maxWidth: btnW)
            .padding(.vertical, FSE.pt(14, scale: fs))
            .background(
                Capsule(style: .continuous)
                    .fill(
                        enabled
                            ? LinearGradient(
                                colors: [
                                    Color(red: 0.34, green: 0.68, blue: 0.98),
                                    Color(red: 0.16, green: 0.46, blue: 0.92)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                            : LinearGradient(
                                colors: [
                                    Color(red: 0.55, green: 0.58, blue: 0.64),
                                    Color(red: 0.38, green: 0.40, blue: 0.46)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                    )
                    .shadow(color: FSE.focusBlue.opacity(enabled ? 0.38 : 0.10), radius: FSE.pt(10, scale: fs), y: FSE.pt(4, scale: fs))
            )
        }
        .buttonStyle(FocusStepPressButtonStyle())
        .contentShape(Capsule(style: .continuous))
        .frame(width: btnW, height: btnH)
        .offset(x: cx - btnW / 2, y: cy - btnH / 2)
        .opacity(enabled ? 1 : 0.58)
        .disabled(!enabled)
        .zIndex(30)
        .allowsHitTesting(true)
    }

    private func settlementEntryButton(fillScale fs: CGFloat) -> some View {
        let btnW = FSE.pt(280, scale: fs)
        let btnH = FSE.pt(68, scale: fs)
        let cx = FSE.pt(FSE.refW / 2, scale: fs)
        let cy = FSE.pt(920, scale: fs)

        return Button {
            onEnterSettlement(elapsedSeconds)
        } label: {
            VStack(spacing: FSE.pt(4, scale: fs)) {
                Text("进入结算")
                    .font(FSE.font(18, scale: fs, weight: .heavy))
                    .foregroundStyle(.white)
                Text("全部步骤已完成")
                    .font(FSE.font(13, scale: fs, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.92))
            }
            .frame(maxWidth: btnW)
            .padding(.vertical, FSE.pt(14, scale: fs))
            .background(
                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.34, green: 0.68, blue: 0.98),
                                Color(red: 0.16, green: 0.46, blue: 0.92)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .shadow(color: FSE.focusBlue.opacity(0.38), radius: FSE.pt(10, scale: fs), y: FSE.pt(4, scale: fs))
            )
        }
        .buttonStyle(FocusStepPressButtonStyle())
        .contentShape(Capsule(style: .continuous))
        .frame(width: btnW, height: btnH)
        .offset(x: cx - btnW / 2, y: cy - btnH / 2)
        .zIndex(30)
        .allowsHitTesting(true)
    }

    private func focusStepScreenSwitchWarningLayer(
        fillScale fs: CGFloat,
        onDismiss: @escaping () -> Void
    ) -> some View {
        ZStack {
            Color.black.opacity(0.34)
                .ignoresSafeArea()

            VStack(spacing: FSE.pt(14, scale: fs)) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: FSE.pt(44, scale: fs), weight: .black))
                    .foregroundStyle(Color(red: 0.92, green: 0.12, blue: 0.12))

                Text("切屏警告")
                    .font(FSE.font(24, scale: fs, weight: .heavy))
                    .foregroundStyle(Color(red: 0.72, green: 0.06, blue: 0.06))

                Text("请保持在当前步骤页面。切出页面会影响本次行动专注记录。")
                    .font(FSE.font(16, scale: fs, weight: .semibold))
                    .foregroundStyle(Color(red: 0.36, green: 0.12, blue: 0.12))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Button(action: onDismiss) {
                    Text("我知道了")
                        .font(FSE.font(17, scale: fs, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, FSE.pt(13, scale: fs))
                        .background(
                            Capsule(style: .continuous)
                                .fill(Color(red: 0.92, green: 0.12, blue: 0.12))
                        )
                }
                .buttonStyle(.plain)
            }
            .padding(FSE.pt(24, scale: fs))
            .frame(maxWidth: FSE.pt(326, scale: fs))
            .background(
                RoundedRectangle(cornerRadius: FSE.pt(24, scale: fs), style: .continuous)
                    .fill(Color.white.opacity(0.98))
                    .overlay(
                        RoundedRectangle(cornerRadius: FSE.pt(24, scale: fs), style: .continuous)
                            .stroke(Color(red: 0.92, green: 0.12, blue: 0.12).opacity(0.42), lineWidth: FSE.pt(1.4, scale: fs))
                    )
                    .shadow(color: Color(red: 0.72, green: 0.06, blue: 0.06).opacity(0.24), radius: FSE.pt(22, scale: fs), y: FSE.pt(9, scale: fs))
            )
            .padding(.horizontal, FSE.pt(28, scale: fs))
        }
        .transition(.opacity.combined(with: .scale(scale: 0.96)))
    }

    private func formattedCoins(_ value: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.groupingSeparator = ","
        return f.string(from: NSNumber(value: max(0, value))) ?? "\(max(0, value))"
    }

    private func formattedElapsed(_ totalSeconds: Int) -> String {
        let m = totalSeconds / 60
        let s = totalSeconds % 60
        return String(format: "%02d:%02d", m, s)
    }

    private func formattedCountdown(_ totalSeconds: Int) -> String {
        let clamped = max(0, totalSeconds)
        let m = clamped / 60
        let s = clamped % 60
        return String(format: "%02d:%02d", m, s)
    }

    private func flyingCoinsOverlay(fillScale fs: CGFloat) -> some View {
        ZStack {
            ForEach(flyingCoins) { coin in
                FocusFlyingCoinView(coin: coin, fillScale: fs)
            }
        }
        .allowsHitTesting(false)
    }

    private func beginCoinReward(fromStepIndex idx: Int, fillScale fs: CGFloat) {
        guard coinRewardStartedStepIndices.insert(idx).inserted else { return }
        let totalReward: Int = {
            if idx < context.stepCoinRewards.count { return max(1, context.stepCoinRewards[idx]) }
            return FSE.coinsPerStep
        }()
        let waves = FSE.coinDripWaveCount
        let perWave = max(1, totalReward / waves)
        let remainder = max(0, totalReward - perWave * waves)
        for wave in 0 ..< waves {
            let reward = perWave + (wave == waves - 1 ? remainder : 0)
            let burstCount = min(FSE.flyingCoinBurstCount, max(1, reward))
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(wave) * FSE.coinDripInterval) {
                spawnCoinBurst(
                    fromStepIndex: idx,
                    fillScale: fs,
                    reward: reward,
                    burstCount: burstCount
                )
            }
        }
    }

    private func routeNodeAnchor(for index: Int, fillScale fs: CGFloat) -> CGPoint {
        let rowOffsetY = FSE.pt(FSE.routeCenterY - FSE.routeNodeRowHeight / 2, scale: fs)
        let local = focusRouteCharacterTarget(fillScale: fs)
        return CGPoint(x: local.x, y: rowOffsetY + local.y)
    }

    private func spawnCoinBurst(
        fromStepIndex idx: Int,
        fillScale fs: CGFloat,
        reward: Int = FSE.coinsPerStep,
        burstCount: Int = FSE.flyingCoinBurstCount
    ) {
        let start = routeNodeAnchor(for: idx, fillScale: fs)
        let end = coinBadgeCenter == .zero ? defaultCoinBadgeCenter(fillScale: fs) : coinBadgeCenter
        let coinsInBurst = max(1, min(burstCount, reward))
        let perCoin = max(1, reward / coinsInBurst)
        let remainder = max(0, reward - perCoin * coinsInBurst)

        var batch: [FocusFlyingCoin] = []
        for i in 0 ..< coinsInBurst {
            let angle = Double(i) / Double(coinsInBurst) * (.pi * 2)
            let spread = FSE.pt(10, scale: fs)
            let origin = CGPoint(
                x: start.x + cos(angle) * spread,
                y: start.y - FSE.pt(42, scale: fs) + sin(angle) * spread * 0.35
            )
            let coinValue = perCoin + (i == 0 ? remainder : 0)
            batch.append(
                FocusFlyingCoin(
                    id: UUID(),
                    origin: origin,
                    destination: end,
                    value: coinValue,
                    delay: Double(i) * FSE.flyingCoinStaggerDelay
                )
            )
        }

        flyingCoins.append(contentsOf: batch)

        DispatchQueue.main.asyncAfter(
            deadline: .now() + FSE.flyingCoinFlyDuration + Double(coinsInBurst) * FSE.flyingCoinStaggerDelay
        ) {
            coinBadgePulse = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                coinBadgePulse = false
            }
            flyingCoins.removeAll { coin in batch.contains(where: { $0.id == coin.id }) }
        }
    }

    private func defaultCoinBadgeCenter(fillScale fs: CGFloat) -> CGPoint {
        let scaleMul = FSE.chromeScale
        return CGPoint(
            x: FSE.refW * fs - FSE.pt(FSE.coinTrailing, scale: fs) - FSE.pt(54 * scaleMul, scale: fs),
            y: FSE.pt(FSE.coinTop, scale: fs) + FSE.pt(16 * scaleMul, scale: fs)
        )
    }
}

// MARK: - Flying coins

private enum FocusStepCanvasSpace {
    static let name = "focusStepCanvas"
}

private struct FocusFlyingCoin: Identifiable, Equatable {
    let id: UUID
    let origin: CGPoint
    let destination: CGPoint
    let value: Int
    let delay: Double
}

private struct FocusCoinBadgeAnchorKey: PreferenceKey {
    static var defaultValue: CGPoint = .zero
    static func reduce(value: inout CGPoint, nextValue: () -> CGPoint) {
        value = nextValue()
    }
}

private extension CGRect {
    var centerPoint: CGPoint { CGPoint(x: midX, y: midY) }
}

private struct FocusFlyingCoinView: View {
    let coin: FocusFlyingCoin
    let fillScale: CGFloat

    @State private var progress: CGFloat = 0

    var body: some View {
        let fs = fillScale
        let side = FSE.pt(FSE.flyingCoinSize, scale: fs)
        let point = bezierPoint(progress: progress, from: coin.origin, to: coin.destination, lift: FSE.pt(100, scale: fs))

        Group {
            if UIImage(named: FSE.coinIcon) != nil {
                Image(FSE.coinIcon)
                    .resizable()
                    .renderingMode(.original)
                    .interpolation(.high)
                    .scaledToFit()
            } else {
                Image(systemName: "bitcoinsign.circle.fill")
                    .foregroundStyle(Color(red: 0.98, green: 0.82, blue: 0.22))
            }
        }
        .frame(width: side, height: side)
        .scaleEffect(0.55 + progress * 0.55)
        .opacity(1)
        .position(point)
        .onAppear {
            withAnimation(.easeInOut(duration: FSE.flyingCoinFlyDuration).delay(coin.delay)) {
                progress = 1
            }
        }
    }

    private func bezierPoint(progress t: CGFloat, from start: CGPoint, to end: CGPoint, lift: CGFloat) -> CGPoint {
        let control = CGPoint(x: (start.x + end.x) * 0.5, y: min(start.y, end.y) - lift)
        let u = 1 - t
        let x = u * u * start.x + 2 * u * t * control.x + t * t * end.x
        let y = u * u * start.y + 2 * u * t * control.y + t * t * end.y
        return CGPoint(x: x, y: y)
    }
}

private struct FocusStepPressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.76), value: configuration.isPressed)
    }
}
