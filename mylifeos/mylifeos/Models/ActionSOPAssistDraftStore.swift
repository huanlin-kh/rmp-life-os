//
//  ActionSOPAssistDraftStore.swift
//  mylifeos
//
//  行动页「SOP 协助」草稿与任务结算快照的持久化（UserDefaults）。
//

import Foundation

struct ActionSOPAssistPersistedPayload: Codable {
    var stages: [String]
    var stageIDs: [String]
    var steps: [SOPAssistAtomStep]
    var selectedStageFilterIndex: Int
    var detailedSOPWorkspaceUnlocked: Bool
    var editablePlanMinutes: Int
    var coachMessages: [DifficultCoachChatMessage]
    /// 阶段名称改动剩余次数（每成功保存一轮有变化的改名扣 1 次）。
    var remainingStageRenameAdjustments: Int

    enum CodingKeys: String, CodingKey {
        case stages, stageIDs, steps, selectedStageFilterIndex, detailedSOPWorkspaceUnlocked
        case editablePlanMinutes, coachMessages, remainingStageRenameAdjustments
    }

    init(
        stages: [String],
        stageIDs: [String] = [],
        steps: [SOPAssistAtomStep],
        selectedStageFilterIndex: Int,
        detailedSOPWorkspaceUnlocked: Bool,
        editablePlanMinutes: Int,
        coachMessages: [DifficultCoachChatMessage],
        remainingStageRenameAdjustments: Int = 3
    ) {
        self.stages = stages
        self.stageIDs = stageIDs
        self.steps = steps
        self.selectedStageFilterIndex = selectedStageFilterIndex
        self.detailedSOPWorkspaceUnlocked = detailedSOPWorkspaceUnlocked
        self.editablePlanMinutes = editablePlanMinutes
        self.coachMessages = coachMessages
        self.remainingStageRenameAdjustments = remainingStageRenameAdjustments
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        stages = try c.decode([String].self, forKey: .stages)
        stageIDs = try c.decodeIfPresent([String].self, forKey: .stageIDs) ?? []
        steps = try c.decode([SOPAssistAtomStep].self, forKey: .steps)
        selectedStageFilterIndex = try c.decode(Int.self, forKey: .selectedStageFilterIndex)
        detailedSOPWorkspaceUnlocked = try c.decode(Bool.self, forKey: .detailedSOPWorkspaceUnlocked)
        editablePlanMinutes = try c.decode(Int.self, forKey: .editablePlanMinutes)
        coachMessages = try c.decode([DifficultCoachChatMessage].self, forKey: .coachMessages)
        remainingStageRenameAdjustments = try c.decodeIfPresent(Int.self, forKey: .remainingStageRenameAdjustments) ?? 3
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(stages, forKey: .stages)
        try c.encode(stageIDs, forKey: .stageIDs)
        try c.encode(steps, forKey: .steps)
        try c.encode(selectedStageFilterIndex, forKey: .selectedStageFilterIndex)
        try c.encode(detailedSOPWorkspaceUnlocked, forKey: .detailedSOPWorkspaceUnlocked)
        try c.encode(editablePlanMinutes, forKey: .editablePlanMinutes)
        try c.encode(coachMessages, forKey: .coachMessages)
        try c.encode(remainingStageRenameAdjustments, forKey: .remainingStageRenameAdjustments)
    }
}

enum ActionSOPAssistPersistence {
    static func key(taskId: String) -> String { "action_sop_assist_draft_v1_" + taskId }

    static func load(taskId: String) -> ActionSOPAssistPersistedPayload? {
        guard !taskId.isEmpty else { return nil }
        guard let data = UserDefaults.standard.data(forKey: key(taskId: taskId)),
              let p = try? JSONDecoder().decode(ActionSOPAssistPersistedPayload.self, from: data) else { return nil }
        return p
    }

    static func save(taskId: String, _ payload: ActionSOPAssistPersistedPayload) {
        guard !taskId.isEmpty else { return }
        guard let data = try? JSONEncoder().encode(payload) else { return }
        let storageKey = key(taskId: taskId)
        guard (try? LegacyRuntimeBoundary.authorizeLegacyWrite(storageKey)) != nil else { return }
        try? LegacyRuntimeBoundary.send(.setData(data, key: storageKey))
    }

    /// 专注倒计时归零后调用：勾掉当前进行中的拆解子步骤并激活下一项。
    static func markActiveAtomDoneAfterFocusTimer(taskId: String) {
        guard !taskId.isEmpty, var p = load(taskId: taskId) else { return }
        guard let idx = p.steps.firstIndex(where: { $0.status == .active }) else { return }
        let targetId = p.steps[idx].id
        for i in p.steps.indices where p.steps[i].status == .active {
            p.steps[i].status = .todo
        }
        guard let refreshed = p.steps.firstIndex(where: { $0.id == targetId }) else { return }
        p.steps[refreshed].status = .done
        if let j = p.steps.indices.first(where: { $0 > refreshed && p.steps[$0].status != .done }) {
            p.steps[j].status = .active
        }
        save(taskId: taskId, p)
    }
}

/// 任务结算瞬间冻结的 SOP 协助草稿（与进行中草稿 key 分离）。
enum ActionCompletedTaskSOPSnapshot {
    static func key(_ taskId: String) -> String { "action_task_completed_sop_snapshot_v1_" + taskId }

    static func save(taskId: String, _ payload: ActionSOPAssistPersistedPayload) {
        guard !taskId.isEmpty else { return }
        guard let data = try? JSONEncoder().encode(payload) else { return }
        let storageKey = key(taskId)
        guard (try? LegacyRuntimeBoundary.authorizeLegacyWrite(storageKey)) != nil else { return }
        try? LegacyRuntimeBoundary.send(.setData(data, key: storageKey))
    }

    static func load(taskId: String) -> ActionSOPAssistPersistedPayload? {
        guard !taskId.isEmpty else { return nil }
        guard let data = UserDefaults.standard.data(forKey: key(taskId)),
              let p = try? JSONDecoder().decode(ActionSOPAssistPersistedPayload.self, from: data) else { return nil }
        return p
    }

    static func remove(taskId: String) {
        guard !taskId.isEmpty else { return }
        let storageKey = key(taskId)
        guard (try? LegacyRuntimeBoundary.authorizeLegacyWrite(storageKey)) != nil else { return }
        try? LegacyRuntimeBoundary.send(.remove(key: storageKey))
    }
}
