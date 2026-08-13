//
//  TaskViewModel.swift
//  mylifeos
//
//  行动页任务列表读写（与 `ActionPageContent` 共用 `action_tasks_v2`）。
//

import Combine
import Foundation

@MainActor
final class TaskViewModel: ObservableObject {
    static let storageKey = "action_tasks_v2"

    @Published private(set) var tasks: [TaskItem] = []

    /// 进行中或未开始（排除已完成；当前模型无单独「暂停」状态）。
    var activeTasksForAssembly: [TaskItem] {
        tasks.filter { $0.status == .pending || $0.status == .inProgress }
    }

    func reloadFromStore() {
        guard let raw = UserDefaults.standard.string(forKey: Self.storageKey),
              !raw.isEmpty,
              let data = raw.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([TaskItem].self, from: data),
              !decoded.isEmpty
        else {
            tasks = []
            return
        }
        tasks = decoded
    }

    func saveToStore(_ list: [TaskItem]) {
        tasks = list
        guard let data = try? JSONEncoder().encode(list),
              let encoded = String(data: data, encoding: .utf8) else { return }
        try? LegacyRuntimeBoundary.send(
            .setString(encoded, key: LegacyRuntimeKey.actionTasksV2.rawValue)
        )
        NotificationCenter.default.post(name: .actionTasksStoreDidMutateExternally, object: nil)
    }

    /// 将认知卡牌的 SOP 行追加到任务 SOP 草稿末尾，并记录装配元数据。
    @discardableResult
    func appendCognitionCardAssembly(
        taskId: String,
        cardDisplayName: String,
        stepLines: [String]
    ) -> Bool {
        reloadFromStore()
        guard let idx = tasks.firstIndex(where: { $0.id == taskId }) else { return false }

        let cleaned = stepLines
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !cleaned.isEmpty else { return false }

        var payload = ActionSOPAssistPersistence.load(taskId: taskId)
        if payload == nil {
            let st = SOPGenerator.defaultProfessionalStagesForAssist
            payload = ActionSOPAssistPersistedPayload(
                stages: st,
                stageIDs: st.enumerated().map { "seed-\($0.offset)" },
                steps: [],
                selectedStageFilterIndex: 0,
                detailedSOPWorkspaceUnlocked: true,
                editablePlanMinutes: max(1, tasks[idx].estimatedMinutes),
                coachMessages: [],
                remainingStageRenameAdjustments: 3
            )
        }
        guard var p = payload else { return false }

        if p.stageIDs.count != p.stages.count {
            p.stageIDs = p.stages.enumerated().map { i, _ in
                i < p.stageIDs.count ? p.stageIDs[i] : UUID().uuidString
            }
        }

        let lastStageIdx = max(0, p.stages.count - 1)
        let stageName = p.stages[lastStageIdx]
        let stageID: String = {
            if p.stageIDs.indices.contains(lastStageIdx) { return p.stageIDs[lastStageIdx] }
            return p.stageIDs.last ?? UUID().uuidString
        }()

        var seen = Set(p.steps.map { $0.title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() })
        for line in cleaned {
            let key = line.lowercased()
            guard !seen.contains(key) else { continue }
            seen.insert(key)
            let mins = cognitionAssemblyMinutesHint(from: line)
            p.steps.append(
                SOPAssistAtomStep(
                    title: line,
                    durationMinutes: mins,
                    status: .todo,
                    isFromDialogue: false,
                    belongsToStageName: stageName,
                    belongsToStageID: stageID
                )
            )
        }

        ActionSOPAssistPersistence.save(taskId: taskId, p)

        var next = tasks[idx]
        next.attachedCardName = cardDisplayName.trimmingCharacters(in: .whitespacesAndNewlines)
        next.attachedCardSteps = cleaned
        tasks[idx] = next
        saveToStore(tasks)
        return true
    }

    private func cognitionAssemblyMinutesHint(from raw: String) -> Int {
        let digits = raw.compactMap { $0.isNumber ? String($0) : nil }.joined()
        let parsed = Int(digits) ?? 5
        return min(10, max(2, parsed))
    }
}
