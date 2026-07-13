//
//  SOPModels.swift
//  mylifeos
//
//  AI SOP 流程拆解的核心数据层。
//  SOPStage → 宏观大阶段（4 个）
//  SOPStep  → 原子动作（每阶段 4 个，动词开头，2-10 分钟）
//  TaskSOP  → 整份拆解结果，存入 GameState.currentTaskSOP
//

import Foundation

// MARK: - Step

/// 区分主流程拆解与难题教练插入的补丁步骤。
enum SOPStepSource: String, Codable, Equatable {
    /// AI 拆解主路径
    case pipeline
    /// 导师一键写入的补丁子步骤（完成时可额外入账竞技分等）
    case aiCoaching
}

/// 一条原子动作：动词开头，2-10 分钟。
struct SOPStep: Identifiable, Equatable {
    var id: UUID
    var content: String
    var estimatedMinutes: Int
    var status: SOPStepStatus
    /// 若为 `nil`，视为主流程生成（兼容旧持久化）。
    var source: SOPStepSource?
    /// 难题对话或教练流写入的步骤（与 `.pipeline` 主流程区分展示）。
    var isFromDialogue: Bool

    enum CodingKeys: String, CodingKey {
        case id, content, estimatedMinutes, status, source, isFromDialogue
    }

    init(id: UUID = UUID(),
         content: String,
         estimatedMinutes: Int,
         status: SOPStepStatus = .todo,
         source: SOPStepSource? = nil,
         isFromDialogue: Bool = false) {
        self.id = id
        self.content = content
        self.estimatedMinutes = estimatedMinutes
        self.status = status
        self.source = source
        self.isFromDialogue = isFromDialogue
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let decoded = try? c.decode(UUID.self, forKey: .id) {
            id = decoded
        } else if let legacy = try? c.decode(String.self, forKey: .id),
                  let parsed = UUID(uuidString: legacy) {
            id = parsed
        } else {
            id = UUID()
        }
        content = try c.decode(String.self, forKey: .content)
        estimatedMinutes = try c.decode(Int.self, forKey: .estimatedMinutes)
        status = try c.decode(SOPStepStatus.self, forKey: .status)
        source = try c.decodeIfPresent(SOPStepSource.self, forKey: .source)
        isFromDialogue = try c.decodeIfPresent(Bool.self, forKey: .isFromDialogue) ?? false
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(content, forKey: .content)
        try c.encode(estimatedMinutes, forKey: .estimatedMinutes)
        try c.encode(status, forKey: .status)
        try c.encodeIfPresent(source, forKey: .source)
        try c.encode(isFromDialogue, forKey: .isFromDialogue)
    }
}

extension SOPStep: Codable {}

enum SOPStepStatus: String, Codable, Equatable {
    case todo
    case active
    case done
}

// MARK: - Stage

/// 宏观大阶段：包含 4 条原子动作。
struct SOPStage: Identifiable, Codable, Equatable {
    var id: String
    var name: String
    var steps: [SOPStep]

    init(id: String = UUID().uuidString, name: String, steps: [SOPStep] = []) {
        self.id = id
        self.name = name
        self.steps = steps
    }

    var completedCount: Int { steps.filter { $0.status == .done }.count }
    var totalCount: Int { steps.count }
    var isComplete: Bool { totalCount > 0 && completedCount == totalCount }
}

// MARK: - TaskSOP (top-level result)

/// AI 生成的完整 SOP 结果，存入 GameState。
struct TaskSOP: Codable, Equatable {
    var taskName: String
    var stages: [SOPStage]
    /// 当前聚焦的阶段下标（0..<stages.count）
    var currentStageIndex: Int
    /// 生成时间戳（用于缓存失效判断）
    var generatedAt: Date

    init(taskName: String, stages: [SOPStage], currentStageIndex: Int = 0) {
        self.taskName = taskName
        self.stages = stages
        self.currentStageIndex = currentStageIndex
        self.generatedAt = Date()
    }

    /// 当前阶段
    var currentStage: SOPStage? {
        guard currentStageIndex >= 0, currentStageIndex < stages.count else { return nil }
        return stages[currentStageIndex]
    }

    /// 当前阶段的步骤
    var currentSteps: [SOPStep] {
        currentStage?.steps ?? []
    }

    var currentStageName: String {
        currentStage?.name ?? ""
    }

    var allPhaseLabels: [String] { stages.map(\.name) }

    var totalEstimatedMinutes: Int {
        stages.flatMap(\.steps).reduce(0) { $0 + $1.estimatedMinutes }
    }

    /// 全局完成数 / 全局总数
    var globalCompletedCount: Int { stages.flatMap(\.steps).filter { $0.status == .done }.count }
    var globalTotalCount: Int { stages.flatMap(\.steps).count }

    // MARK: Mutations

    /// 将指定 step 标为 done，同阶段下一个未完成步骤变为 active；
    /// 若当前阶段全部完成，则推进到下一阶段并将其第一步变为 active。
    mutating func markStepDone(stageIndex: Int, stepId: UUID) {
        guard stageIndex >= 0, stageIndex < stages.count else { return }
        guard let si = stages[stageIndex].steps.firstIndex(where: { $0.id == stepId }) else { return }

        stages[stageIndex].steps[si].status = .done

        // 同阶段：下一个 todo 变 active
        let nextInStage = stages[stageIndex].steps.firstIndex(where: { $0.status == .todo })
        if let ni = nextInStage {
            stages[stageIndex].steps[ni].status = .active
        } else if stages[stageIndex].isComplete && stageIndex + 1 < stages.count {
            // 推进到下一阶段
            currentStageIndex = stageIndex + 1
            if let first = stages[currentStageIndex].steps.firstIndex(where: { $0.status == .todo }) {
                stages[currentStageIndex].steps[first].status = .active
            }
        }
    }

    /// 将某步的状态直接设置为 active（用于重置当前专注步骤）。
    mutating func setStepActive(stageIndex: Int, stepId: UUID) {
        guard stageIndex >= 0, stageIndex < stages.count else { return }
        guard let si = stages[stageIndex].steps.firstIndex(where: { $0.id == stepId }) else { return }
        // 清掉同阶段其他 active
        for i in stages[stageIndex].steps.indices {
            if stages[stageIndex].steps[i].status == .active {
                stages[stageIndex].steps[i].status = .todo
            }
        }
        stages[stageIndex].steps[si].status = .active
    }

    /// 将教练补丁写入当前阶段，插在「进行中」步骤之后（无进行中则插在阶段末尾）。
    mutating func insertPatchStep(description: String, estimatedMinutes: Int = 5, isUrgent: Bool = false) {
        _ = isUrgent
        guard currentStageIndex >= 0, currentStageIndex < stages.count else { return }
        let desc = description.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !desc.isEmpty else { return }

        let si = currentStageIndex
        let mins = max(2, min(10, estimatedMinutes))
        var steps = stages[si].steps

        let normalized = steps.map { $0.content.trimmingCharacters(in: .whitespacesAndNewlines) }
        guard !normalized.contains(desc) else { return }

        guard !steps.isEmpty else {
            let only = SOPStep(content: desc, estimatedMinutes: mins, status: .active, source: .aiCoaching, isFromDialogue: true)
            stages[si].steps = [only]
            return
        }

        let insertAt: Int
        if let activeIdx = steps.firstIndex(where: { $0.status == .active }) {
            insertAt = steps.index(after: activeIdx)
        } else {
            insertAt = steps.endIndex
        }

        let patch = SOPStep(content: desc, estimatedMinutes: mins, status: .todo, source: .aiCoaching, isFromDialogue: true)
        steps.insert(patch, at: insertAt)
        stages[si].steps = steps
    }

    /// 在当前阶段内上下拖动调整步骤顺序；未完成项中，列表最靠前的一条为「进行中」。
    mutating func moveSteps(inStage stageIndex: Int, fromOffsets: IndexSet, toOffset: Int) {
        guard stageIndex >= 0, stageIndex < stages.count else { return }
        var steps = stages[stageIndex].steps
        guard let from = fromOffsets.first, fromOffsets.count == 1, from < steps.count else { return }
        let item = steps.remove(at: from)
        var insertAt = toOffset
        if from < insertAt { insertAt -= 1 }
        insertAt = min(max(0, insertAt), steps.count)
        steps.insert(item, at: insertAt)
        stages[stageIndex].steps = steps
        normalizeActiveStepOrder(inStage: stageIndex)
    }

    /// 保证同阶段内至多一条 `active`，且为数组中第一个非 `done` 步骤。
    mutating func normalizeActiveStepOrder(inStage stageIndex: Int) {
        guard stageIndex >= 0, stageIndex < stages.count else { return }
        var steps = stages[stageIndex].steps
        guard let firstIncomplete = steps.firstIndex(where: { $0.status != .done }) else { return }
        for i in steps.indices {
            switch steps[i].status {
            case .done:
                break
            case .active, .todo:
                steps[i].status = (i == firstIncomplete) ? .active : .todo
            }
        }
        stages[stageIndex].steps = steps
    }
}

// MARK: - JSON Wire shape from AI

/// AI 返回的 JSON 解析结构（Path A）
struct SOPGeneratePayload: Codable {
    let stages: [StagePayload]

    struct StagePayload: Codable {
        let name: String
        let steps: [StepPayload]
    }

    struct StepPayload: Codable {
        let content: String
        let estimatedMinutes: Int

        private enum CodingKeys: String, CodingKey {
            case content
            case estimatedMinutes = "estimated_minutes"
        }
    }

    /// 将 AI payload 转换成 TaskSOP，自动赋予状态（第一阶段第一步 active，其余 todo）。
    func toTaskSOP(taskName: String) -> TaskSOP {
        let sopStages: [SOPStage] = stages.enumerated().map { si, sp in
            let steps: [SOPStep] = sp.steps.enumerated().map { ti, tp in
                let status: SOPStepStatus = (si == 0 && ti == 0) ? .active : .todo
                return SOPStep(
                    content: tp.content.trimmingCharacters(in: .whitespacesAndNewlines),
                    estimatedMinutes: max(2, min(10, tp.estimatedMinutes)),
                    status: status,
                    source: .pipeline,
                    isFromDialogue: false
                )
            }
            return SOPStage(name: sp.name.trimmingCharacters(in: .whitespacesAndNewlines), steps: steps)
        }
        return TaskSOP(taskName: taskName, stages: sopStages, currentStageIndex: 0)
    }
}

// MARK: - 难题对话（深度教练多轮）

/// 难题对话中的一条可见消息，用于 UI 与 API 历史上下文。
struct DifficultCoachChatMessage: Identifiable, Equatable, Sendable, Codable {
    let id: String
    var role: DifficultCoachChatRole
    var content: String

    init(id: String = UUID().uuidString, role: DifficultCoachChatRole, content: String) {
        self.id = id
        self.role = role
        self.content = content
    }
}

enum DifficultCoachChatRole: String, Equatable, Sendable, Codable {
    case user
    case assistant
}
