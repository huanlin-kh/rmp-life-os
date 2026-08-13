//
//  CompanionReviewAdjustPickerOverlay.swift
//  mylifeos
//
//  宠物帮助菜单「复盘调整」→ 选择领地任务复盘或执行烦恼 SOP 复盘。
//

import SwiftUI
import UIKit

enum CompanionReviewAdjustKind {
    case territory(
        taskId: String?,
        stepTitle: String,
        sourceRaw: String,
        levelOrder: Int,
        stepIndex: Int
    )
    case worrySOP(monsterId: String, monsterName: String)
}

struct CompanionReviewAdjustSelection {
    let kind: CompanionReviewAdjustKind
}

private enum CRAPMode: String, CaseIterable, Identifiable {
    case territory
    case worrySOP

    var id: String { rawValue }

    var title: String {
        switch self {
        case .territory: return "领地任务复盘"
        case .worrySOP: return "烦恼 SOP 复盘"
        }
    }

    var subtitle: String {
        switch self {
        case .territory: return "选领地 · 阶段 · 关卡 · 步骤"
        case .worrySOP: return "选烦恼 · 调整执行 SOP"
        }
    }
}

private enum CRAP {
    static let refW: CGFloat = 473
    static func s(_ width: CGFloat) -> CGFloat { max(width / refW, 0.82) }

    static let ink = Color(red: 0.12, green: 0.14, blue: 0.18)
    static let inkSoft = Color(red: 0.45, green: 0.48, blue: 0.54)
    static let accent = Color(red: 0.94, green: 0.42, blue: 0.62)
    static let accentDeep = Color(red: 0.82, green: 0.28, blue: 0.48)
    static let panelFill = Color(red: 0.97, green: 0.98, blue: 1.0)

    static func haptic() {
        let g = UIImpactFeedbackGenerator(style: .medium)
        g.prepare()
        g.impactOccurred(intensity: 0.92)
    }
}

private struct CRAPPhaseOption: Identifiable, Equatable {
    let index: Int
    let label: String
    let hint: String
    var id: Int { index }
}

private struct CRAPPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .opacity(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.78), value: configuration.isPressed)
    }
}

struct CompanionReviewAdjustPickerOverlay: View {
    @Binding var isPresented: Bool
    let onConfirm: (CompanionReviewAdjustSelection) -> Void

    private var actionTasksStore: String {
        LegacyRuntimeBoundary.string(for: .actionTasksV2)
    }
    @AppStorage("blueprint_created_sources_v1") private var blueprintCreatedSourcesStore: String = ""
    @AppStorage("insightTamingMonsters.v1") private var tamingMonstersData: Data = Data()

    @ObservedObject private var blueprintStore = ExpeditionBlueprintStore.shared

    @State private var mode: CRAPMode = .territory
    @State private var selectedTerritory: TaskItemSource?
    @State private var selectedPhaseIndex: Int = 0
    @State private var selectedLevelOrder: Int = 1
    @State private var selectedStepIndex: Int = 0
    @State private var selectedMonsterId: String?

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

    private var activeMonsters: [InsightTamingMonster] {
        let active = monsters.filter { !$0.isPendingCase }
        return active.isEmpty ? monsters : active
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

    private var phaseOptions: [CRAPPhaseOption] {
        guard let ctx = blueprintContext else { return [] }
        let maxCount = max(1, ctx.levelOptions.map(\.keyStepOptions.count).max() ?? 1)
        return (0..<maxCount).map { idx in
            let hint = ctx.levelOptions.compactMap { lvl -> String? in
                guard idx < lvl.keyStepOptions.count else { return nil }
                let t = lvl.keyStepOptions[idx].title.trimmingCharacters(in: .whitespacesAndNewlines)
                return t.isEmpty ? nil : t
            }.first ?? ""
            return CRAPPhaseOption(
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
            estimatedMinutes: actionDefaultFocusMinutes
        )
    }

    private var selectedMonster: InsightTamingMonster? {
        if let id = selectedMonsterId {
            return activeMonsters.first(where: { $0.id == id })
        }
        return activeMonsters.first
    }

    private var canConfirm: Bool {
        switch mode {
        case .territory:
            return activeBlueprintDetail != nil
        case .worrySOP:
            return selectedMonster != nil
        }
    }

    private var confirmSummary: String {
        switch mode {
        case .territory:
            guard let detail = activeBlueprintDetail else { return "请选择要复盘的领地任务" }
            return "\(detail.currentKeyStep) · \(detail.territory)"
        case .worrySOP:
            guard let monster = selectedMonster else { return "请选择要复盘的烦恼" }
            return "「\(monster.name)」· 更新 SOP v2"
        }
    }

    var body: some View {
        let w = UIScreen.main.bounds.width
        let s = CRAP.s(w)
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
                        case .territory:
                            territorySection(scale: s)
                        case .worrySOP:
                            worrySOPSection(scale: s)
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
        CRAP.haptic()
        withAnimation(.spring(response: 0.28, dampingFraction: 0.88)) {
            isPresented = false
        }
    }

    private func bootstrapDefaults() {
        selectedTerritory = territoryChoices.first?.0
        syncBlueprintSelectionFromContext()
        if selectedMonsterId == nil {
            selectedMonsterId = activeMonsters.first?.id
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

    private func buildSelection() -> CompanionReviewAdjustSelection {
        switch mode {
        case .territory:
            let detail = activeBlueprintDetail
            let taskId = activeBlueprintTask?.id
            let src = activeTerritory
            return CompanionReviewAdjustSelection(
                kind: .territory(
                    taskId: taskId,
                    stepTitle: detail?.currentKeyStep ?? "当前步骤",
                    sourceRaw: src.rawValue,
                    levelOrder: selectedLevelOrder,
                    stepIndex: selectedStepIndex
                )
            )
        case .worrySOP:
            let monster = selectedMonster
            return CompanionReviewAdjustSelection(
                kind: .worrySOP(
                    monsterId: monster?.id ?? "",
                    monsterName: monster?.name ?? "烦恼"
                )
            )
        }
    }

    // MARK: - Header

    private func header(scale s: CGFloat, cardWidth: CGFloat) -> some View {
        HStack(alignment: .center, spacing: 8 * s) {
            VStack(alignment: .leading, spacing: 3 * s) {
                Text("复盘调整")
                    .gameFont(.section, scale: s)
                    .foregroundStyle(CRAP.ink)
                Text("今天没做好？先选复盘类型")
                    .gameFont(.caption, scale: s)
                    .foregroundStyle(CRAP.inkSoft)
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
            ForEach(CRAPMode.allCases) { item in
                Button {
                    CRAP.haptic()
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
                    .foregroundStyle(mode == item ? .white : CRAP.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 10 * s)
                    .padding(.vertical, 9 * s)
                    .background(
                        RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                            .fill(
                                mode == item
                                    ? LinearGradient(
                                        colors: [Color(red: 0.98, green: 0.58, blue: 0.72), CRAP.accentDeep],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                    : LinearGradient(
                                        colors: [CRAP.panelFill, CRAP.panelFill],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                            )
                    )
                }
                .buttonStyle(CRAPPressStyle())
            }
        }
    }

    // MARK: - Territory

    @ViewBuilder
    private func territorySection(scale s: CGFloat) -> some View {
        pickerBlock(title: "相关领地", hint: "选择今天要复盘的蓝图领地", scale: s) {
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
            pickerBlock(title: "相关阶段", hint: "先选阶段再选关卡", scale: s) {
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
        }

        if let ctx = blueprintContext, ctx.levelOptions.count > 1 {
            pickerBlock(title: "相关关卡", hint: "选择要复盘的具体关卡", scale: s) {
                ForEach(ctx.levelOptions, id: \.order) { lvl in
                    selectionChip(
                        selected: selectedLevelOrder == lvl.order,
                        primary: "关卡 \(String(format: "%02d", lvl.order))",
                        secondary: lvl.displayLine,
                        scale: s
                    ) {
                        selectedLevelOrder = lvl.order
                        clampStepIndexToPhaseAndLevel()
                    }
                }
            }
        }

        if let lvl = activeLevel, lvl.keyStepOptions.count > 1 {
            pickerBlock(title: "具体步骤", hint: "选择要复盘的执行步骤", scale: s) {
                ForEach(lvl.keyStepOptions, id: \.index) { step in
                    selectionChip(
                        selected: selectedStepIndex == step.index,
                        primary: step.title,
                        secondary: step.actionLabel,
                        scale: s
                    ) {
                        selectedStepIndex = step.index
                    }
                }
            }
        }
    }

    // MARK: - Worry SOP

    @ViewBuilder
    private func worrySOPSection(scale s: CGFloat) -> some View {
        pickerBlock(title: "选择烦恼", hint: "复盘执行 SOP，找不适合点并更新 v2", scale: s) {
            if activeMonsters.isEmpty {
                emptyHint("暂无烦恼，请先在认知页立案", scale: s)
            } else {
                ForEach(activeMonsters) { monster in
                    let stepCount = monster.sopSteps.filter {
                        !$0.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    }.count
                    selectionChip(
                        selected: selectedMonsterId == monster.id,
                        primary: monster.name,
                        secondary: stepCount > 0 ? "共 \(stepCount) 条 SOP 步骤" : "尚未生成 SOP",
                        scale: s
                    ) {
                        selectedMonsterId = monster.id
                    }
                }
            }
        }

        if let monster = selectedMonster {
            summaryCard(scale: s, rows: [
                ("烦恼", monster.name),
                ("复盘方向", "找卡点 · 更新 SOP v2"),
            ])
        }
    }

    // MARK: - Shared UI

    private func summaryCard(scale s: CGFloat, rows: [(String, String)]) -> some View {
        VStack(alignment: .leading, spacing: 8 * s) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(alignment: .top, spacing: 8 * s) {
                    Text(row.0)
                        .gameFont(.caption, scale: s)
                        .foregroundStyle(CRAP.inkSoft)
                        .frame(width: 44 * s, alignment: .leading)
                    Text(row.1)
                        .gameFont(.bodyBold, scale: s)
                        .foregroundStyle(CRAP.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(12 * s)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                .fill(CRAP.panelFill)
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
                .foregroundStyle(CRAP.ink)
            Text(hint)
                .gameFont(.caption, scale: s)
                .foregroundStyle(CRAP.inkSoft)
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
        action: @escaping () -> Void
    ) -> some View {
        Button(action: {
            CRAP.haptic()
            action()
        }) {
            HStack(alignment: .top, spacing: 10 * s) {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20 * s, weight: .semibold))
                    .foregroundStyle(selected ? CRAP.accent : CRAP.inkSoft.opacity(0.55))
                    .padding(.top, 1 * s)
                VStack(alignment: .leading, spacing: 3 * s) {
                    Text(primary)
                        .gameFont(.bodyBold, scale: s)
                        .foregroundStyle(CRAP.ink)
                        .multilineTextAlignment(.leading)
                    if let secondary, !secondary.isEmpty {
                        Text(secondary)
                            .gameFont(.caption, scale: s)
                            .foregroundStyle(CRAP.inkSoft)
                            .multilineTextAlignment(.leading)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10 * s)
            .padding(.vertical, 9 * s)
            .background(
                RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                    .fill(selected ? CRAP.accent.opacity(0.08) : Color(red: 0.98, green: 0.98, blue: 0.99))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                    .stroke(selected ? CRAP.accent.opacity(0.35) : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(CRAPPressStyle())
    }

    private func emptyHint(_ text: String, scale s: CGFloat) -> some View {
        Text(text)
            .gameFont(.caption, scale: s)
            .foregroundStyle(CRAP.inkSoft)
            .padding(.vertical, 4 * s)
    }

    // MARK: - Footer

    private func footer(scale s: CGFloat, cardWidth: CGFloat) -> some View {
        VStack(spacing: 10 * s) {
            Text(confirmSummary)
                .gameFont(.caption, scale: s)
                .foregroundStyle(CRAP.inkSoft)
                .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                guard canConfirm else { return }
                CRAP.haptic()
                let selection = buildSelection()
                isPresented = false
                onConfirm(selection)
            } label: {
                HStack(spacing: 8 * s) {
                    Image(systemName: "checklist")
                        .font(.system(size: 18 * s, weight: .semibold))
                    Text(canConfirm ? "进入复盘" : "请先完成选择")
                        .gameFont(.bodyBold, scale: s)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14 * s)
                .background(
                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: canConfirm
                                    ? [Color(red: 0.98, green: 0.58, blue: 0.72), CRAP.accentDeep]
                                    : [Color.gray.opacity(0.45), Color.gray.opacity(0.38)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
            }
            .buttonStyle(CRAPPressStyle())
            .disabled(!canConfirm)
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
}
