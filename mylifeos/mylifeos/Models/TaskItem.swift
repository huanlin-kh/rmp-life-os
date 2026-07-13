//
//  TaskItem.swift
//  mylifeos
//
//  行动页任务条（与 `action_tasks_v2` JSON 一一对应）。
//

import Foundation

enum TaskItemStatus: String, Codable, Equatable {
    case pending
    case inProgress
    case completed
}

enum TaskItemSource: String, Codable, Equatable {
    case expedition = "远征"
    case taskBreakdown = "任务拆解"
    case reframe = "转念"
    case cognitionBreakdown = "认知拆解"
    case expeditionP2 = "远征-2"
    case taskBreakdownP2 = "任务拆解-2"
    case reframeP2 = "转念-2"
    case cognitionBreakdownP2 = "认知拆解-2"
}

struct TaskItem: Identifiable, Codable, Equatable {
    enum CodingKeys: String, CodingKey {
        case id
        case type
        case source
        case sourceTitle
        case sourceInsight
        case mainLineGoalTitle
        case completionStandard
        case name
        case estimatedMinutes
        case actualSeconds
        case illustration
        case status
        case difficulty
        case completedAtTimeInterval
        case attachedCardName
        case attachedCardSteps
        case attachedMonsterId
        case attachedModuleTag
    }

    let id: String
    var type: GameTaskType
    var source: TaskItemSource
    var sourceTitle: String?
    var sourceInsight: String?
    /// 主线追溯用：如蓝图大线「财富自由」，与 `sourceTitle` 组合成「来自：财富自由 / 职场沟通」。
    var mainLineGoalTitle: String?
    /// 本条主线完成口径（可执行、可核对；避免只写死数据）。
    var completionStandard: String?
    var name: String
    var estimatedMinutes: Int
    var actualSeconds: Int?
    var illustration: String
    var status: TaskItemStatus
    var difficulty: Int
    var completedAtTimeInterval: TimeInterval?
    /// 最近一次「认知卡牌装配」所绑定的卡牌展示名。
    var attachedCardName: String?
    /// 该次装配写入的步骤文案（与行动页 SOP 草稿追加内容一致）。
    var attachedCardSteps: [String]?
    /// 所属烦恼 ID（用于「查看完整 SOP」跳转）。
    var attachedMonsterId: String?
    /// 当前步骤所属模块标签（如「哼唱素材库」）。
    var attachedModuleTag: String?

    init(
        id: String = UUID().uuidString,
        type: GameTaskType,
        source: TaskItemSource = .expedition,
        sourceTitle: String? = nil,
        sourceInsight: String? = nil,
        mainLineGoalTitle: String? = nil,
        completionStandard: String? = nil,
        name: String,
        estimatedMinutes: Int,
        actualSeconds: Int? = nil,
        illustration: String,
        status: TaskItemStatus,
        difficulty: Int = 2,
        completedAtTimeInterval: TimeInterval? = nil,
        attachedCardName: String? = nil,
        attachedCardSteps: [String]? = nil,
        attachedMonsterId: String? = nil,
        attachedModuleTag: String? = nil
    ) {
        self.id = id
        self.type = type
        self.source = source
        self.sourceTitle = sourceTitle
        self.sourceInsight = sourceInsight
        self.mainLineGoalTitle = mainLineGoalTitle
        self.completionStandard = completionStandard
        self.name = name
        self.estimatedMinutes = estimatedMinutes
        self.actualSeconds = actualSeconds
        self.illustration = illustration
        self.status = status
        self.difficulty = min(3, max(1, difficulty))
        self.completedAtTimeInterval = completedAtTimeInterval
        self.attachedCardName = attachedCardName
        self.attachedCardSteps = attachedCardSteps
        self.attachedMonsterId = attachedMonsterId
        self.attachedModuleTag = attachedModuleTag
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        type = try container.decode(GameTaskType.self, forKey: .type)
        source = try container.decodeIfPresent(TaskItemSource.self, forKey: .source) ?? .expedition
        sourceTitle = try container.decodeIfPresent(String.self, forKey: .sourceTitle)
        sourceInsight = try container.decodeIfPresent(String.self, forKey: .sourceInsight)
        mainLineGoalTitle = try container.decodeIfPresent(String.self, forKey: .mainLineGoalTitle)
        completionStandard = try container.decodeIfPresent(String.self, forKey: .completionStandard)
        name = try container.decode(String.self, forKey: .name)
        estimatedMinutes = try container.decode(Int.self, forKey: .estimatedMinutes)
        actualSeconds = try container.decodeIfPresent(Int.self, forKey: .actualSeconds)
        illustration = try container.decode(String.self, forKey: .illustration)
        status = try container.decode(TaskItemStatus.self, forKey: .status)
        let raw = try container.decodeIfPresent(Int.self, forKey: .difficulty) ?? 2
        difficulty = min(3, max(1, raw))
        completedAtTimeInterval = try container.decodeIfPresent(TimeInterval.self, forKey: .completedAtTimeInterval)
        attachedCardName = try container.decodeIfPresent(String.self, forKey: .attachedCardName)
        attachedCardSteps = try container.decodeIfPresent([String].self, forKey: .attachedCardSteps)
        attachedMonsterId = try container.decodeIfPresent(String.self, forKey: .attachedMonsterId)
        attachedModuleTag = try container.decodeIfPresent(String.self, forKey: .attachedModuleTag)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(type, forKey: .type)
        try container.encode(source, forKey: .source)
        try container.encodeIfPresent(sourceTitle, forKey: .sourceTitle)
        try container.encodeIfPresent(sourceInsight, forKey: .sourceInsight)
        try container.encodeIfPresent(mainLineGoalTitle, forKey: .mainLineGoalTitle)
        try container.encodeIfPresent(completionStandard, forKey: .completionStandard)
        try container.encode(name, forKey: .name)
        try container.encode(estimatedMinutes, forKey: .estimatedMinutes)
        try container.encodeIfPresent(actualSeconds, forKey: .actualSeconds)
        try container.encode(illustration, forKey: .illustration)
        try container.encode(status, forKey: .status)
        try container.encode(difficulty, forKey: .difficulty)
        try container.encodeIfPresent(completedAtTimeInterval, forKey: .completedAtTimeInterval)
        try container.encodeIfPresent(attachedCardName, forKey: .attachedCardName)
        try container.encodeIfPresent(attachedCardSteps, forKey: .attachedCardSteps)
        try container.encodeIfPresent(attachedMonsterId, forKey: .attachedMonsterId)
        try container.encodeIfPresent(attachedModuleTag, forKey: .attachedModuleTag)
    }
}

extension TaskItem {
    var assemblyStatusLine: String {
        switch status {
        case .pending: return "未开始"
        case .inProgress: return "进行中"
        case .completed: return "已完成"
        }
    }

    var territoryLabel: String {
        source.rawValue
    }
}
