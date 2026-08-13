//
//  CompanionTodaySessionPickerOverlay.swift
//  mylifeos
//
//  宠物帮助菜单「开始今天一局」→ 选择领地/阶段/关卡/步骤、烦恼今日任务或最小达标。
//

import SwiftUI
import UIKit

struct CompanionTodaySessionSelection {
    let taskId: String?
    let stepTitle: String
    let minutes: Int
    let monsterId: String?
    let sopRowId: String?
    let persistDailyTarget: Bool
    let dailyTargetTaskId: String?
    let dailyTargetMinutes: Int?
}

private enum CTSPMode: String, CaseIterable, Identifiable {
    case blueprint
    case worry
    case dailyTarget

    var id: String { rawValue }

    var title: String {
        switch self {
        case .blueprint: return "蓝图远征"
        case .worry: return "烦恼执行"
        case .dailyTarget: return "最小达标"
        }
    }

    var subtitle: String {
        switch self {
        case .blueprint: return "选领地 · 阶段 · 关卡 · 步骤"
        case .worry: return "选烦恼 · 今日执行内容"
        case .dailyTarget: return "选达标任务 · 专注时长"
        }
    }
}

private enum CTSP {
    static let refW: CGFloat = 473
    static func s(_ width: CGFloat) -> CGFloat { max(width / refW, 0.82) }

    static let ink = Color(red: 0.12, green: 0.14, blue: 0.18)
    static let inkSoft = Color(red: 0.45, green: 0.48, blue: 0.54)
    static let accent = Color(red: 0.20, green: 0.52, blue: 0.94)
    static let accentDeep = Color(red: 0.15, green: 0.36, blue: 0.86)
    static let panelFill = Color(red: 0.97, green: 0.98, blue: 1.0)

    static func haptic() {
        let g = UIImpactFeedbackGenerator(style: .medium)
        g.prepare()
        g.impactOccurred(intensity: 0.92)
    }
}

private struct CTSPWorryTaskOption: Identifiable, Equatable {
    let id: String
    let monsterId: String
    let monsterName: String
    let title: String
    let minutes: Int
    let isCompleted: Bool
}

private struct CTSPPhaseOption: Identifiable, Equatable {
    let index: Int
    let label: String
    let hint: String
    var id: Int { index }
}

private struct CTSPPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .opacity(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.78), value: configuration.isPressed)
    }
}

struct CompanionTodaySessionPickerOverlay: View {
    @Binding var isPresented: Bool
    let onConfirm: (CompanionTodaySessionSelection) -> Void

    private var actionTasksStore: String {
        LegacyRuntimeBoundary.string(for: .actionTasksV2)
    }
    @AppStorage("blueprint_created_sources_v1") private var blueprintCreatedSourcesStore: String = ""
    private var storedDailyTargetMinutes: Int {
        LegacyRuntimeBoundary.integer(for: .actionFocusDailyTargetMinutesV1, default: 15)
    }
    private var storedDailyTargetTaskId: String {
        LegacyRuntimeBoundary.string(for: .actionFocusDailyTargetTaskIdV1)
    }
    @AppStorage("insightTamingMonsters.v1") private var tamingMonstersData: Data = Data()

    @ObservedObject private var blueprintStore = ExpeditionBlueprintStore.shared

    @State private var mode: CTSPMode = .blueprint
    @State private var selectedTerritory: TaskItemSource?
    @State private var selectedPhaseIndex: Int = 0
    @State private var selectedLevelOrder: Int = 1
    @State private var selectedStepIndex: Int = 0
    @State private var selectedMinutes: Int = actionDefaultFocusMinutes
    @State private var selectedMonsterId: String?
    @State private var selectedWorryTaskId: String?
    @State private var selectedDailyTaskId: String = ""
    @State private var draftDailyMinutes: Int = 15

    private var tasks: [TaskItem] {
        guard !actionTasksStore.isEmpty,
              let data = actionTasksStore.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([TaskItem].self, from: data)
        else { return [] }
        return decoded
    }

    private var monsters: [InsightTamingMonster] {
        (try? JSONDecoder().decode([InsightTamingMonster].self, from: tamingMonstersData)) ?? []
    }

    private var territoryChoices: [(TaskItemSource, String)] {
        let ids = blueprintCreatedSourcesStore
            .split(separator: ",")
            .map { String($0) }
        let unlocked = ids.compactMap { raw in
            BlueprintStrategyAdvisor.strategicSources.first { $0.rawValue == raw }
        }
        let bases = unlocked.isEmpty ? [TaskItemSource.expedition] : unlocked
        var seen = Set<String>()
        return bases.compactMap { src in
            guard !seen.contains(src.rawValue) else { return nil }
            seen.insert(src.rawValue)
            return (src, blueprintStore.displayName(for: src))
        }
    }

    private var activeTerritory: TaskItemSource {
        selectedTerritory ?? territoryChoices.first?.0 ?? .expedition
    }

    private var activeBlueprintTask: TaskItem? {
        let src = activeTerritory
        let pending = tasks.filter { $0.status != .completed }
        return pending.first(where: { $0.source == src && $0.type == .mainLine })
            ?? pending.first(where: { $0.source == src })
            ?? pending.first(where: { $0.type == .mainLine })
            ?? pending.first
    }

    private var blueprintContext: ExpeditionBlueprintMainLineContext? {
        guard let task = activeBlueprintTask else { return nil }
        return resolveExpeditionBlueprintMainLineContext(
            task: task,
            allTasks: tasks,
            blueprintStore: blueprintStore
        ) ?? fallbackBlueprintContext(for: task)
    }

    private var activeLevel: ExpeditionBlueprintLevelOption? {
        blueprintContext?.levelOption(for: selectedLevelOrder)
    }

    private var activeKeySteps: [ExpeditionBlueprintKeyStepOption] {
        activeLevel?.keyStepOptions ?? []
    }

    /// 领地内各关的最大步数，用于「先选阶段」列表（与蓝图路线页顶栏阶段一致）。
    private var phaseOptions: [CTSPPhaseOption] {
        guard let ctx = blueprintContext else { return [] }
        let maxCount = max(1, ctx.levelOptions.map(\.keyStepOptions.count).max() ?? 1)
        return (0..<maxCount).map { idx in
            let hint = ctx.levelOptions.compactMap { lvl -> String? in
                guard idx < lvl.keyStepOptions.count else { return nil }
                let t = lvl.keyStepOptions[idx].title.trimmingCharacters(in: .whitespacesAndNewlines)
                return t.isEmpty ? nil : t
            }.first ?? ""
            return CTSPPhaseOption(
                index: idx,
                label: expeditionStageLabel(forStepIndex: idx),
                hint: hint
            )
        }
    }

    private var activeBlueprintDetail: ExpeditionBlueprintMainLineDetail? {
        blueprintContext?.detail(
            levelOrder: selectedLevelOrder,
            stepIndex: selectedStepIndex,
            estimatedMinutes: selectedMinutes
        )
    }

    private var worryTasks: [CTSPWorryTaskOption] {
        let activeMonsters = monsters.filter { !$0.isPendingCase }
        let pool = activeMonsters.isEmpty ? monsters : activeMonsters
        return pool.flatMap { monster in
            let steps = monster.sopSteps.filter {
                !$0.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            }
            if steps.isEmpty {
                return [
                    CTSPWorryTaskOption(
                        id: "\(monster.id)-default",
                        monsterId: monster.id,
                        monsterName: monster.name,
                        title: "完成「\(monster.name)」今天最小一步",
                        minutes: actionDefaultFocusMinutes,
                        isCompleted: false
                    ),
                ]
            }
            return steps.map { step in
                CTSPWorryTaskOption(
                    id: step.id.uuidString,
                    monsterId: monster.id,
                    monsterName: monster.name,
                    title: shortTitle(step.content),
                    minutes: max(2, step.estimatedMinutes > 0 ? step.estimatedMinutes : actionDefaultFocusMinutes),
                    isCompleted: step.status == .done
                )
            }
        }
    }

    private var filteredWorryTasks: [CTSPWorryTaskOption] {
        guard let mid = selectedMonsterId else { return worryTasks }
        return worryTasks.filter { $0.monsterId == mid }
    }

    private var selectedWorryTask: CTSPWorryTaskOption? {
        if let id = selectedWorryTaskId {
            return filteredWorryTasks.first(where: { $0.id == id && !$0.isCompleted })
        }
        return filteredWorryTasks.first(where: { !$0.isCompleted }) ?? filteredWorryTasks.first
    }

    private var pendingDailyTasks: [TaskItem] {
        tasks.filter { $0.status != .completed }
    }

    private var canStart: Bool {
        switch mode {
        case .blueprint:
            return activeBlueprintDetail != nil
        case .worry:
            return selectedWorryTask != nil
        case .dailyTarget:
            return draftDailyMinutes >= 1
        }
    }

    private var startSummary: String {
        switch mode {
        case .blueprint:
            guard let detail = activeBlueprintDetail else { return "请先在蓝图中生成关卡" }
            return "\(detail.currentKeyStep) · \(selectedMinutes) 分钟"
        case .worry:
            guard let task = selectedWorryTask else { return "请选择今日执行任务" }
            return "\(task.title) · \(task.minutes) 分钟"
        case .dailyTarget:
            let name: String = {
                let id = selectedDailyTaskId.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !id.isEmpty,
                      let task = pendingDailyTasks.first(where: { $0.id == id })
                else { return "任意任务" }
                let n = task.name.trimmingCharacters(in: .whitespacesAndNewlines)
                return n.isEmpty ? "未命名任务" : n
            }()
            return "\(name) · 达标 \(draftDailyMinutes) 分钟"
        }
    }

    var body: some View {
        let w = UIScreen.main.bounds.width
        let s = CTSP.s(w)
        let cardWidth = min(w - 28 * s, 420 * s)

        ZStack {
            Color.black.opacity(0.32)
                .background(.ultraThinMaterial.opacity(0.35))
                .ignoresSafeArea()
                .onTapGesture { dismiss() }

            VStack(spacing: 0) {
                header(scale: s, cardWidth: cardWidth)
                modeTabs(scale: s)
                    .padding(.horizontal, 16 * s)
                    .padding(.bottom, 10 * s)

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 12 * s) {
                        switch mode {
                        case .blueprint:
                            blueprintSection(scale: s)
                        case .worry:
                            worrySection(scale: s)
                        case .dailyTarget:
                            dailyTargetSection(scale: s)
                        }
                    }
                    .padding(.horizontal, 16 * s)
                    .padding(.bottom, 12 * s)
                }
                .frame(maxHeight: min(UIScreen.main.bounds.height * 0.52, 420 * s))

                footer(scale: s, cardWidth: cardWidth)
            }
            .frame(width: cardWidth)
            .background(
                RoundedRectangle(cornerRadius: 26 * s, style: .continuous)
                    .fill(Color.white)
                    .shadow(color: .black.opacity(0.16), radius: 24 * s, y: 12 * s)
            )
            .scaleEffect(isPresented ? 1 : 0.94)
            .opacity(isPresented ? 1 : 0)
            .animation(.spring(response: 0.34, dampingFraction: 0.84), value: isPresented)
        }
        .transition(.opacity)
        .onAppear(perform: bootstrapDefaults)
    }

    private func dismiss() {
        CTSP.haptic()
        withAnimation(.spring(response: 0.28, dampingFraction: 0.88)) {
            isPresented = false
        }
    }

    private func bootstrapDefaults() {
        selectedTerritory = territoryChoices.first?.0
        draftDailyMinutes = max(1, min(240, storedDailyTargetMinutes))
        selectedDailyTaskId = storedDailyTargetTaskId
        selectedMinutes = actionDefaultFocusMinutes
        syncBlueprintSelectionFromContext()
        if selectedMonsterId == nil {
            selectedMonsterId = monsters.first(where: { !$0.isPendingCase })?.id ?? monsters.first?.id
        }
        if selectedWorryTaskId == nil {
            selectedWorryTaskId = filteredWorryTasks.first(where: { !$0.isCompleted })?.id
        }
    }

    private func syncBlueprintSelectionFromContext() {
        guard let ctx = blueprintContext else { return }
        selectedLevelOrder = ctx.defaultLevelOrder
        selectedPhaseIndex = ctx.defaultStepIndex(for: selectedLevelOrder)
        selectedStepIndex = selectedPhaseIndex
        if let task = activeBlueprintTask,
           let prefs = MainLineTaskFocusPrefsStore.load(taskId: task.id, source: ctx.source)
        {
            if let order = prefs.levelOrder, ctx.levelOption(for: order) != nil {
                selectedLevelOrder = order
            }
            if let step = prefs.stepIndex,
               let lvl = ctx.levelOption(for: selectedLevelOrder),
               step >= 0, step < lvl.keyStepOptions.count
            {
                selectedPhaseIndex = step
                selectedStepIndex = step
            }
            if let m = prefs.estimatedMinutes, m > 0 {
                selectedMinutes = m
            }
        }
        clampStepIndexToPhaseAndLevel()
    }

    private func clampStepIndexToPhaseAndLevel() {
        guard let lvl = activeLevel else { return }
        let n = lvl.keyStepOptions.count
        guard n > 0 else { return }
        selectedPhaseIndex = min(max(0, selectedPhaseIndex), max(0, phaseOptions.count - 1))
        if selectedPhaseIndex < n {
            selectedStepIndex = selectedPhaseIndex
        } else {
            selectedStepIndex = min(max(0, selectedStepIndex), n - 1)
        }
    }

    private func fallbackBlueprintContext(for task: TaskItem) -> ExpeditionBlueprintMainLineContext? {
        let attached = (task.attachedCardSteps ?? [])
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let steps: [String] = {
            if !attached.isEmpty { return attached }
            let name = task.name.trimmingCharacters(in: .whitespacesAndNewlines)
            if !name.isEmpty { return [name] }
            return []
        }()
        guard !steps.isEmpty else { return nil }
        let options = steps.enumerated().map { idx, raw in
            ExpeditionBlueprintKeyStepOption(
                index: idx,
                stageLabel: expeditionStageLabel(forStepIndex: idx),
                actionLabel: expeditionActionLabel(forStepIndex: idx),
                title: expeditionKeyStepDisplayText(raw),
                estimatedMinutes: actionDefaultFocusMinutes,
                isCompleted: false
            )
        }
        return ExpeditionBlueprintMainLineContext(
            territory: blueprintStore.displayName(for: task.source),
            taskId: task.id,
            source: task.source,
            levelOptions: [
                ExpeditionBlueprintLevelOption(
                    order: 1,
                    displayLine: task.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ? "当前关卡" : task.name,
                    keyStepOptions: options,
                    defaultStepIndex: 0
                ),
            ],
            defaultLevelOrder: 1
        )
    }

    private func shortTitle(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.count <= 20 { return trimmed }
        return String(trimmed.prefix(20)) + "…"
    }

    // MARK: - Header

    private func header(scale s: CGFloat, cardWidth: CGFloat) -> some View {
        HStack(alignment: .center, spacing: 8 * s) {
            VStack(alignment: .leading, spacing: 3 * s) {
                Text("开始今天一局")
                    .gameFont(.section, scale: s)
                    .foregroundStyle(CTSP.ink)
                Text("选好内容再进入专注")
                    .gameFont(.caption, scale: s)
                    .foregroundStyle(CTSP.inkSoft)
            }
            Spacer(minLength: 0)
            Button(action: dismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 12 * s, weight: .bold))
                    .foregroundStyle(Color(red: 0.55, green: 0.58, blue: 0.62))
                    .frame(width: 28 * s, height: 28 * s)
                    .background(Circle().fill(Color(red: 0.94, green: 0.95, blue: 0.97)))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 18 * s)
        .padding(.top, 18 * s)
        .padding(.bottom, 10 * s)
        .frame(width: cardWidth)
    }

    private func modeTabs(scale s: CGFloat) -> some View {
        HStack(spacing: 8 * s) {
            ForEach(CTSPMode.allCases) { item in
                Button {
                    CTSP.haptic()
                    mode = item
                } label: {
                    VStack(alignment: .leading, spacing: 2 * s) {
                        Text(item.title)
                            .gameFont(.chipBold, scale: s)
                        Text(item.subtitle)
                            .gameFont(.caption, scale: s)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                    .foregroundStyle(mode == item ? .white : CTSP.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 10 * s)
                    .padding(.vertical, 9 * s)
                    .background(
                        RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                            .fill(
                                mode == item
                                    ? LinearGradient(
                                        colors: [Color(red: 0.35, green: 0.68, blue: 0.98), CTSP.accentDeep],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                    : LinearGradient(
                                        colors: [CTSP.panelFill, CTSP.panelFill],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                            )
                    )
                }
                .buttonStyle(CTSPPressStyle())
            }
        }
    }

    // MARK: - Blueprint

    @ViewBuilder
    private func blueprintSection(scale s: CGFloat) -> some View {
        pickerBlock(title: "相关领地", hint: "选择今天要推进的蓝图领地", scale: s) {
            if territoryChoices.isEmpty {
                emptyHint("暂无领地，请先在蓝图创建", scale: s)
            } else {
                ForEach(territoryChoices, id: \.0.rawValue) { pair in
                    selectionChip(
                        selected: activeTerritory == pair.0,
                        primary: pair.1,
                        secondary: nil,
                        scale: s
                    ) {
                        selectedTerritory = pair.0
                        syncBlueprintSelectionFromContext()
                    }
                }
            }
        }

        if let detail = activeBlueprintDetail {
            summaryCard(scale: s, rows: [
                ("领地", detail.territory),
                ("阶段", detail.currentStage),
                ("关卡", detail.currentLevel),
                ("步骤", detail.currentKeyStep),
            ])
        }

        if phaseOptions.count > 1 {
            pickerBlock(title: "相关阶段", hint: "与蓝图顶栏「当前阶段」一致，先选阶段再选关卡", scale: s) {
                ForEach(phaseOptions) { phase in
                    selectionChip(
                        selected: selectedPhaseIndex == phase.index,
                        primary: phase.label,
                        secondary: phase.hint.isEmpty ? nil : phase.hint,
                        scale: s
                    ) {
                        selectedPhaseIndex = phase.index
                        clampStepIndexToPhaseAndLevel()
                    }
                }
            }
        } else if let only = phaseOptions.first {
            pickerBlock(title: "相关阶段", hint: "当前领地仅一阶段", scale: s) {
                selectionChip(
                    selected: true,
                    primary: only.label,
                    secondary: only.hint.isEmpty ? nil : only.hint,
                    scale: s
                ) {
                    selectedPhaseIndex = only.index
                    clampStepIndexToPhaseAndLevel()
                }
            }
        }

        if let ctx = blueprintContext, !ctx.levelOptions.isEmpty {
            pickerBlock(title: "相关关卡", hint: "与蓝图底部栏「关卡」一致", scale: s) {
                ForEach(ctx.levelOptions) { lvl in
                    selectionChip(
                        selected: selectedLevelOrder == lvl.order,
                        primary: lvl.displayLine,
                        secondary: nil,
                        scale: s
                    ) {
                        selectedLevelOrder = lvl.order
                        clampStepIndexToPhaseAndLevel()
                    }
                }
            }
        }

        if !activeKeySteps.isEmpty {
            pickerBlock(title: "相关步骤", hint: "与蓝图「关键动作」一致，点选今日要推进的一步", scale: s) {
                ForEach(activeKeySteps) { opt in
                    selectionChip(
                        selected: selectedStepIndex == opt.index,
                        primary: opt.actionLabel,
                        secondary: opt.title,
                        scale: s,
                        trailing: opt.isCompleted ? "✅" : nil
                    ) {
                        selectedStepIndex = opt.index
                        selectedPhaseIndex = opt.index
                    }
                }
            }
        }

        minutesBlock(scale: s)
    }

    // MARK: - Worry

    @ViewBuilder
    private func worrySection(scale s: CGFloat) -> some View {
        pickerBlock(title: "相关烦恼", hint: "选择今日执行内容所属烦恼", scale: s) {
            if monsters.isEmpty {
                emptyHint("暂无烦恼，可先在认知页倾诉立案", scale: s)
            } else {
                ForEach(monsters.filter { !$0.isPendingCase }.isEmpty ? monsters : monsters.filter { !$0.isPendingCase }) { monster in
                    selectionChip(
                        selected: selectedMonsterId == monster.id,
                        primary: "\(monster.emoji) \(monster.name)",
                        secondary: monster.currentStageLabel,
                        scale: s
                    ) {
                        selectedMonsterId = monster.id
                        selectedWorryTaskId = filteredWorryTasks.first(where: { !$0.isCompleted })?.id
                    }
                }
            }
        }

        pickerBlock(title: "今日执行内容", hint: "选择今天要完成的具体任务", scale: s) {
            if filteredWorryTasks.isEmpty {
                emptyHint("该烦恼暂无步骤，请先在认知页生成 SOP", scale: s)
            } else {
                ForEach(filteredWorryTasks) { task in
                    selectionChip(
                        selected: selectedWorryTaskId == task.id,
                        primary: task.title,
                        secondary: "\(task.monsterName) · \(task.minutes) 分钟",
                        scale: s,
                        trailing: task.isCompleted ? "已完成" : nil
                    ) {
                        guard !task.isCompleted else { return }
                        selectedWorryTaskId = task.id
                    }
                }
            }
        }
    }

    // MARK: - Daily target

    @ViewBuilder
    private func dailyTargetSection(scale s: CGFloat) -> some View {
        pickerBlock(title: "达标任务", hint: "绑定后计入今日达标线", scale: s) {
            selectionChip(
                selected: selectedDailyTaskId.isEmpty,
                primary: "不绑定具体任务",
                secondary: "累计任意专注时长",
                scale: s
            ) {
                selectedDailyTaskId = ""
            }
            ForEach(pendingDailyTasks) { task in
                let name = task.name.trimmingCharacters(in: .whitespacesAndNewlines)
                selectionChip(
                    selected: selectedDailyTaskId == task.id,
                    primary: name.isEmpty ? "未命名任务" : name,
                    secondary: task.type == .mainLine ? "主线 · \(task.estimatedMinutes) 分" : "支线 · \(task.estimatedMinutes) 分",
                    scale: s
                ) {
                    selectedDailyTaskId = task.id
                }
            }
        }

        pickerBlock(title: "达标时长", hint: "累计专注达到该时长即视为今日达标", scale: s) {
            HStack(spacing: 8 * s) {
                ForEach([15, 25, 60], id: \.self) { m in
                    Button {
                        draftDailyMinutes = m
                    } label: {
                        Text("\(m) 分")
                            .gameFont(.chip, scale: s)
                            .padding(.horizontal, 12 * s)
                            .padding(.vertical, 8 * s)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(draftDailyMinutes == m ? CTSP.accent : Color(.secondarySystemFill))
                            )
                            .foregroundStyle(draftDailyMinutes == m ? .white : .primary)
                    }
                    .buttonStyle(.plain)
                }
            }
            HStack {
                Text("自定义")
                    .gameFont(.body, scale: s)
                Spacer()
                Text("\(draftDailyMinutes) 分钟")
                    .gameFont(.section, scale: s)
                    .foregroundStyle(CTSP.accent)
            }
            Slider(
                value: Binding(
                    get: { Double(draftDailyMinutes) },
                    set: { draftDailyMinutes = max(1, min(240, Int($0.rounded()))) }
                ),
                in: 5 ... 120,
                step: 1
            )
        }
    }

    // MARK: - Shared blocks

    private func minutesBlock(scale s: CGFloat) -> some View {
        pickerBlock(title: "专注时长", hint: "本局专注使用的分钟数", scale: s) {
            HStack(spacing: 8 * s) {
                ForEach([15, 25, 45], id: \.self) { m in
                    Button {
                        selectedMinutes = m
                    } label: {
                        Text("\(m) 分")
                            .gameFont(.chip, scale: s)
                            .padding(.horizontal, 12 * s)
                            .padding(.vertical, 8 * s)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(selectedMinutes == m ? CTSP.accent : Color(.secondarySystemFill))
                            )
                            .foregroundStyle(selectedMinutes == m ? .white : .primary)
                    }
                    .buttonStyle(.plain)
                }
            }
            HStack {
                Text("本局时长")
                    .gameFont(.body, scale: s)
                Spacer()
                Text("\(selectedMinutes) 分钟")
                    .gameFont(.section, scale: s)
                    .foregroundStyle(CTSP.accent)
            }
            Slider(
                value: Binding(
                    get: { Double(selectedMinutes) },
                    set: { selectedMinutes = max(5, min(120, Int($0.rounded()))) }
                ),
                in: 5 ... 120,
                step: 1
            )
        }
    }

    private func summaryCard(scale s: CGFloat, rows: [(String, String)]) -> some View {
        VStack(alignment: .leading, spacing: 8 * s) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(alignment: .top, spacing: 8 * s) {
                    Text(row.0)
                        .gameFont(.caption, scale: s)
                        .foregroundStyle(CTSP.inkSoft)
                        .frame(width: 44 * s, alignment: .leading)
                    Text(row.1)
                        .gameFont(.bodyBold, scale: s)
                        .foregroundStyle(CTSP.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(12 * s)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                .fill(CTSP.panelFill)
        )
    }

    private func pickerBlock<Content: View>(
        title: String,
        hint: String,
        scale s: CGFloat,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 8 * s) {
            Text(title)
                .gameFont(.bodyBold, scale: s)
                .foregroundStyle(CTSP.ink)
            Text(hint)
                .gameFont(.caption, scale: s)
                .foregroundStyle(CTSP.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
            content()
        }
        .padding(12 * s)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                        .stroke(Color(red: 0.90, green: 0.92, blue: 0.95), lineWidth: 1)
                )
        )
    }

    private func selectionChip(
        selected: Bool,
        primary: String,
        secondary: String?,
        scale s: CGFloat,
        trailing: String? = nil,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: {
            CTSP.haptic()
            action()
        }) {
            HStack(alignment: .top, spacing: 10 * s) {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20 * s, weight: .semibold))
                    .foregroundStyle(selected ? CTSP.accent : CTSP.inkSoft.opacity(0.55))
                    .padding(.top, 1 * s)
                VStack(alignment: .leading, spacing: 3 * s) {
                    Text(primary)
                        .gameFont(.bodyBold, scale: s)
                        .foregroundStyle(CTSP.ink)
                        .multilineTextAlignment(.leading)
                    if let secondary, !secondary.isEmpty {
                        Text(secondary)
                            .gameFont(.caption, scale: s)
                            .foregroundStyle(CTSP.inkSoft)
                            .multilineTextAlignment(.leading)
                    }
                }
                Spacer(minLength: 0)
                if let trailing {
                    Text(trailing)
                        .gameFont(.caption, scale: s)
                        .foregroundStyle(CTSP.inkSoft)
                }
            }
            .padding(.horizontal, 10 * s)
            .padding(.vertical, 9 * s)
            .background(
                RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                    .fill(selected ? CTSP.accent.opacity(0.08) : Color(red: 0.98, green: 0.98, blue: 0.99))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                    .stroke(selected ? CTSP.accent.opacity(0.35) : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(CTSPPressStyle())
    }

    private func emptyHint(_ text: String, scale s: CGFloat) -> some View {
        Text(text)
            .gameFont(.caption, scale: s)
            .foregroundStyle(CTSP.inkSoft)
            .padding(.vertical, 4 * s)
    }

    // MARK: - Footer

    private func footer(scale s: CGFloat, cardWidth: CGFloat) -> some View {
        VStack(spacing: 10 * s) {
            Text(startSummary)
                .gameFont(.caption, scale: s)
                .foregroundStyle(CTSP.inkSoft)
                .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                guard canStart else { return }
                CTSP.haptic()
                let selection = buildSelection()
                isPresented = false
                onConfirm(selection)
            } label: {
                HStack(spacing: 8 * s) {
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 18 * s, weight: .semibold))
                    Text(canStart ? "开始专注" : "请先完成选择")
                        .gameFont(.bodyBold, scale: s)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14 * s)
                .background(
                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: canStart
                                    ? [Color(red: 0.35, green: 0.68, blue: 0.98), CTSP.accentDeep]
                                    : [Color.gray.opacity(0.45), Color.gray.opacity(0.38)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
            }
            .buttonStyle(CTSPPressStyle())
            .disabled(!canStart)
        }
        .padding(.horizontal, 18 * s)
        .padding(.top, 10 * s)
        .padding(.bottom, 16 * s)
        .frame(width: cardWidth)
        .background(
            UnevenRoundedRectangle(
                cornerRadii: .init(bottomLeading: 26 * s, bottomTrailing: 26 * s),
                style: .continuous
            )
            .fill(Color(red: 1.0, green: 0.97, blue: 0.92))
        )
    }

    private func buildSelection() -> CompanionTodaySessionSelection {
        switch mode {
        case .blueprint:
            let detail = activeBlueprintDetail
            let taskId = activeBlueprintTask?.id
            if let task = activeBlueprintTask, let ctx = blueprintContext {
                MainLineTaskFocusPrefsStore.save(
                    taskId: task.id,
                    source: ctx.source,
                    prefs: MainLineTaskFocusPrefs(
                        levelOrder: selectedLevelOrder,
                        stepIndex: selectedStepIndex,
                        estimatedMinutes: selectedMinutes
                    )
                )
            }
            return CompanionTodaySessionSelection(
                taskId: taskId,
                stepTitle: detail?.currentKeyStep ?? "今天专注局",
                minutes: selectedMinutes,
                monsterId: nil,
                sopRowId: nil,
                persistDailyTarget: false,
                dailyTargetTaskId: nil,
                dailyTargetMinutes: nil
            )
        case .worry:
            let task = selectedWorryTask
            return CompanionTodaySessionSelection(
                taskId: nil,
                stepTitle: task?.title ?? "今天专注局",
                minutes: task?.minutes ?? actionDefaultFocusMinutes,
                monsterId: task?.monsterId,
                sopRowId: task?.id.contains("-default") == true ? nil : task?.id,
                persistDailyTarget: false,
                dailyTargetTaskId: nil,
                dailyTargetMinutes: nil
            )
        case .dailyTarget:
            let taskId = selectedDailyTaskId.trimmingCharacters(in: .whitespacesAndNewlines)
            let linkedId = taskId.isEmpty ? nil : taskId
            let title: String = {
                guard let linkedId,
                      let task = pendingDailyTasks.first(where: { $0.id == linkedId })
                else { return "今日最小达标" }
                let n = task.name.trimmingCharacters(in: .whitespacesAndNewlines)
                return n.isEmpty ? "今日最小达标" : n
            }()
            return CompanionTodaySessionSelection(
                taskId: linkedId,
                stepTitle: title,
                minutes: draftDailyMinutes,
                monsterId: nil,
                sopRowId: nil,
                persistDailyTarget: true,
                dailyTargetTaskId: linkedId,
                dailyTargetMinutes: draftDailyMinutes
            )
        }
    }
}
