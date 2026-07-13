//
//  CognitionViewModel.swift
//  mylifeos
//
//  认知 tab：CBT + 敏捷教练多轮对话、「一键转念」JSON、「烦恼落地」SOP，
//  与「正在驯服的怪兽」列表持久化联动。
//

import Combine
import Foundation
import SwiftUI
import UIKit

// MARK: - Chat & payloads

enum CognitionChatRole: Equatable {
    case user
    case assistant
}

struct CognitionChatMessage: Identifiable, Equatable {
    let id: UUID
    let role: CognitionChatRole
    let text: String
    /// JPEG base64（无 data URL 前缀），仅 user 消息；供多模态 API 与本地展示。
    var imageBase64JPEG: String?

    init(id: UUID = UUID(), role: CognitionChatRole, text: String, imageBase64JPEG: String? = nil) {
        self.id = id
        self.role = role
        self.text = text
        self.imageBase64JPEG = imageBase64JPEG
    }
}

struct InsightChatHistoryMessage: Codable, Equatable {
    var id: UUID
    var role: String
    var text: String
    var imageBase64JPEG: String?
}

/// 快速转念：单条「≠」扭曲对照（供三步转念页第 2 步）
struct CognitionDistortionPair: Equatable, Codable {
    let left: String
    let right: String
}

/// 快速转念：一键洞察卡（mode=quick）
struct CognitionQuickCardPayload: Equatable, Codable {
    let troubleName: String
    let oldBelief: String
    let newPerspective: String
    let oneLineInsight: String
    let actionName: String
    /// 如「😟 害怕 · 紧张」
    var emotionLabel: String?
    /// 0–100
    var emotionIntensity: Int?
    /// 恰好 3 条，格式「左半句 ≠ 右半句」
    var distortions: [CognitionDistortionPair]?
    /// 如「表达不完整 ≠ 我没有价值」（不含前缀「认知锚点：」）
    var cognitiveAnchor: String?

    init(
        troubleName: String,
        oldBelief: String,
        newPerspective: String,
        oneLineInsight: String,
        actionName: String,
        emotionLabel: String? = nil,
        emotionIntensity: Int? = nil,
        distortions: [CognitionDistortionPair]? = nil,
        cognitiveAnchor: String? = nil
    ) {
        self.troubleName = troubleName
        self.oldBelief = oldBelief
        self.newPerspective = newPerspective
        self.oneLineInsight = oneLineInsight
        self.actionName = actionName
        self.emotionLabel = emotionLabel
        self.emotionIntensity = emotionIntensity
        self.distortions = distortions
        self.cognitiveAnchor = cognitiveAnchor
    }
}

/// 深度分析：五步 SOP 战报卡（mode=deep）
struct CognitionDeepCardPayload: Equatable, Codable {
    let troubleName: String
    let researchSummary: String
    let analysisPatterns: [String]
    let coreInsight: String
    let couragePrompt: String
    let solutions: [String]
    let actionName: String
}

/// 类型一：技能/资源解决方案战报（mode=solution）— 强制并行模块 + 全局里程碑
struct CognitionSolutionCardPayload: Equatable, Codable {
    let problem: String
    let facts: String
    /// 兼容旧版路径文案；新版以 `solveModules` 为主，禁止仅输出长段落
    let paths: [String]
    let insight: String
    let firstStep: String
    var category: String
    var overallProgress: Double
    var solveModules: [CognitionSolveModuleDTO]
    var milestonesTimeline: [CognitionMilestoneTimelineDTO]

    enum CodingKeys: String, CodingKey {
        case problem, facts, paths, insight, firstStep
        case category
        case overallProgress = "overall_progress"
        case solveModules = "solve_modules"
        case milestonesTimeline = "milestones_timeline"
    }

    init(
        problem: String,
        facts: String,
        paths: [String],
        insight: String,
        firstStep: String,
        category: String,
        overallProgress: Double,
        solveModules: [CognitionSolveModuleDTO],
        milestonesTimeline: [CognitionMilestoneTimelineDTO]
    ) {
        self.problem = problem
        self.facts = facts
        self.paths = paths
        self.insight = insight
        self.firstStep = firstStep
        self.category = category
        self.overallProgress = overallProgress
        self.solveModules = solveModules
        self.milestonesTimeline = milestonesTimeline
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        problem = (try c.decodeIfPresent(String.self, forKey: .problem) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        facts = (try c.decodeIfPresent(String.self, forKey: .facts) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        paths = try c.decodeIfPresent([String].self, forKey: .paths) ?? []
        insight = (try c.decodeIfPresent(String.self, forKey: .insight) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        firstStep = (try c.decodeIfPresent(String.self, forKey: .firstStep) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        category = (try c.decodeIfPresent(String.self, forKey: .category) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if let d = try? c.decode(Double.self, forKey: .overallProgress) {
            overallProgress = d
        } else if let i = try? c.decode(Int.self, forKey: .overallProgress) {
            overallProgress = Double(i)
        } else {
            overallProgress = 0
        }
        solveModules = try c.decodeIfPresent([CognitionSolveModuleDTO].self, forKey: .solveModules) ?? []
        milestonesTimeline = try c.decodeIfPresent([CognitionMilestoneTimelineDTO].self, forKey: .milestonesTimeline) ?? []
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(problem, forKey: .problem)
        try c.encode(facts, forKey: .facts)
        try c.encode(paths, forKey: .paths)
        try c.encode(insight, forKey: .insight)
        try c.encode(firstStep, forKey: .firstStep)
        try c.encode(category, forKey: .category)
        try c.encode(overallProgress, forKey: .overallProgress)
        try c.encode(solveModules, forKey: .solveModules)
        try c.encode(milestonesTimeline, forKey: .milestonesTimeline)
    }
}

/// 类型四～八：信息/陪伴/见证/生命线/指南针（统一承载，供转念页展示）
struct CognitionAmbientCardPayload: Equatable, Codable {
    let mode: String
    let headline: String
    let body: String
    let extras: [String]
}

enum CognitionBattleCard: Equatable {
    case quick(CognitionQuickCardPayload)
    case deep(CognitionDeepCardPayload)
    case solution(CognitionSolutionCardPayload)
    case ambient(CognitionAmbientCardPayload)
}

private struct CognitionSOPBreakdownDTO: Codable {
    var monster_name: String?
    var suggested_title: String?
    var current_version: String?
    var active_specialist: String?
    var steps: [String]
    var solve_modules: [CognitionSolveModuleDTO]?
    var milestones_timeline: [CognitionMilestoneTimelineDTO]?
    var category: String?
    var overall_progress: Double?

    enum CodingKeys: String, CodingKey {
        case monster_name, suggested_title, current_version, active_specialist, steps, solve_modules, milestones_timeline, category, overall_progress
    }

    init(
        monster_name: String?,
        suggested_title: String?,
        current_version: String? = nil,
        active_specialist: String? = nil,
        steps: [String],
        solve_modules: [CognitionSolveModuleDTO]?,
        milestones_timeline: [CognitionMilestoneTimelineDTO]?,
        category: String?,
        overall_progress: Double?
    ) {
        self.monster_name = monster_name
        self.suggested_title = suggested_title
        self.current_version = current_version
        self.active_specialist = active_specialist
        self.steps = steps
        self.solve_modules = solve_modules
        self.milestones_timeline = milestones_timeline
        self.category = category
        self.overall_progress = overall_progress
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        monster_name = try c.decodeIfPresent(String.self, forKey: .monster_name)
        suggested_title = try c.decodeIfPresent(String.self, forKey: .suggested_title)
        current_version = try c.decodeIfPresent(String.self, forKey: .current_version)
        active_specialist = try c.decodeIfPresent(String.self, forKey: .active_specialist)
        steps = try c.decodeIfPresent([String].self, forKey: .steps) ?? []
        solve_modules = try c.decodeIfPresent([CognitionSolveModuleDTO].self, forKey: .solve_modules)
        milestones_timeline = try c.decodeIfPresent([CognitionMilestoneTimelineDTO].self, forKey: .milestones_timeline)
        category = try c.decodeIfPresent(String.self, forKey: .category)
        overall_progress = try c.decodeIfPresent(Double.self, forKey: .overall_progress)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encodeIfPresent(monster_name, forKey: .monster_name)
        try c.encodeIfPresent(suggested_title, forKey: .suggested_title)
        try c.encodeIfPresent(current_version, forKey: .current_version)
        try c.encodeIfPresent(active_specialist, forKey: .active_specialist)
        try c.encode(steps, forKey: .steps)
        try c.encodeIfPresent(solve_modules, forKey: .solve_modules)
        try c.encodeIfPresent(milestones_timeline, forKey: .milestones_timeline)
        try c.encodeIfPresent(category, forKey: .category)
        try c.encodeIfPresent(overall_progress, forKey: .overall_progress)
    }
}

/// 倾诉聊天 + 最近一张战报卡（UserDefaults）
private struct CognitionChatPackDTO: Codable {
    var messages: [CognitionChatRowDTO]
    var quickCard: CognitionQuickCardPayload?
    var deepCard: CognitionDeepCardPayload?
    var solutionCard: CognitionSolutionCardPayload?
    var ambientCard: CognitionAmbientCardPayload?
    /// 等待用户确认：是否将当前已拆好的 SOP 一键加入「继续驯服」。
    var awaitingSOPCommitConfirmation: Bool?
    /// 深度五阶导引模式
    var fiveStageActive: Bool?
    var conversationStageRaw: String?
    var pendingFiveStageSOPJSON: String?
    /// 一键 SOP 拆解结果（与 awaitingSOPCommitConfirmation 配套，跨会话恢复）。
    var pendingBreakdownTitle: String?
    var pendingBreakdownSteps: [String]?
    var pendingBreakdownTargetMonsterId: String?
    /// 与一键拆解配套的并行模块蓝图（可空）
    var pendingStrategicBlueprint: CognitionStrategicBlueprintPayload?
}

private struct CognitionChatRowDTO: Codable {
    var id: UUID
    var role: String
    var text: String
    var imageBase64: String?
}

// MARK: - 驯服怪兽（认知页列表）

struct InsightTamingMonster: Identifiable, Codable, Equatable {
    var id: String
    var emoji: String
    var name: String
    /// 0...1
    var progress: Double
    var currentStageLabel: String
    var statusLine: String
    /// true：显示「立案拆解」入口（尚无 AI 步骤）
    var isPendingCase: Bool
    var sopSteps: [SOPStep]
    /// 技能类/战略类拆解的并行模块蓝图（用于「调整 SOP」分卡展示）。
    var strategicBlueprint: CognitionStrategicBlueprintPayload?
    /// 每个烦恼独立版本档案：记录每次脚手架升级的触发原因与版本号。
    var versionHistory: TroubleVersionHistory
    /// 模块凭证上传 token（key: module_name），为空表示未提交物理凭证。
    var moduleProofTokens: [String: String]
    /// 与当前烦恼强关联的聊天历史（持久化）。
    var chatHistory: [InsightChatHistoryMessage]

    enum CodingKeys: String, CodingKey {
        case id, emoji, name, progress, currentStageLabel, statusLine, isPendingCase, sopSteps, strategicBlueprint, versionHistory, moduleProofTokens, chatHistory
    }

    init(
        id: String,
        emoji: String,
        name: String,
        progress: Double,
        currentStageLabel: String,
        statusLine: String,
        isPendingCase: Bool,
        sopSteps: [SOPStep],
        strategicBlueprint: CognitionStrategicBlueprintPayload?,
        versionHistory: TroubleVersionHistory = .empty,
        moduleProofTokens: [String: String] = [:],
        chatHistory: [InsightChatHistoryMessage]
    ) {
        self.id = id
        self.emoji = emoji
        self.name = name
        self.progress = progress
        self.currentStageLabel = currentStageLabel
        self.statusLine = statusLine
        self.isPendingCase = isPendingCase
        self.sopSteps = sopSteps
        self.strategicBlueprint = strategicBlueprint
        self.versionHistory = versionHistory
        self.moduleProofTokens = moduleProofTokens
        self.chatHistory = chatHistory
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        emoji = try c.decode(String.self, forKey: .emoji)
        name = try c.decode(String.self, forKey: .name)
        progress = try c.decode(Double.self, forKey: .progress)
        currentStageLabel = try c.decode(String.self, forKey: .currentStageLabel)
        statusLine = try c.decode(String.self, forKey: .statusLine)
        isPendingCase = try c.decode(Bool.self, forKey: .isPendingCase)
        sopSteps = try c.decodeIfPresent([SOPStep].self, forKey: .sopSteps) ?? []
        strategicBlueprint = try c.decodeIfPresent(CognitionStrategicBlueprintPayload.self, forKey: .strategicBlueprint)
        versionHistory = try c.decodeIfPresent(TroubleVersionHistory.self, forKey: .versionHistory) ?? .empty
        moduleProofTokens = try c.decodeIfPresent([String: String].self, forKey: .moduleProofTokens) ?? [:]
        chatHistory = try c.decodeIfPresent([InsightChatHistoryMessage].self, forKey: .chatHistory) ?? []
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(emoji, forKey: .emoji)
        try c.encode(name, forKey: .name)
        try c.encode(progress, forKey: .progress)
        try c.encode(currentStageLabel, forKey: .currentStageLabel)
        try c.encode(statusLine, forKey: .statusLine)
        try c.encode(isPendingCase, forKey: .isPendingCase)
        try c.encode(sopSteps, forKey: .sopSteps)
        try c.encodeIfPresent(strategicBlueprint, forKey: .strategicBlueprint)
        try c.encode(versionHistory, forKey: .versionHistory)
        try c.encode(moduleProofTokens, forKey: .moduleProofTokens)
        try c.encode(chatHistory, forKey: .chatHistory)
    }

    static func defaultRoster() -> [InsightTamingMonster] {
        [
            InsightTamingMonster(
                id: "default-salary",
                emoji: "😡",
                name: "提薪谈判卡点",
                progress: 0.65,
                currentStageLabel: "演练话术",
                statusLine: "状态： 😡 狂暴   →   🙂 平静",
                isPendingCase: false,
                sopSteps: [],
                strategicBlueprint: nil,
                versionHistory: .empty,
                moduleProofTokens: [:],
                chatHistory: []
            ),
            InsightTamingMonster(
                id: "default-social",
                emoji: "😐",
                name: "社交发言卡点",
                progress: 0,
                currentStageLabel: "待立案",
                statusLine: "状态： 🪵 待立案",
                isPendingCase: true,
                sopSteps: [],
                strategicBlueprint: nil,
                versionHistory: .empty,
                moduleProofTokens: [:],
                chatHistory: []
            ),
        ]
    }
}

// MARK: - 认知库卡牌

/// 用户对某张认知卡牌的手动覆盖（可选字段与原数据合并）。
struct InsightLibraryCardOverride: Codable, Equatable {
    var category: String?
    var title: String?
    var formula: String?
    var insight: String?
    var source: String?
    var date: String?
}

struct InsightLibraryCardDTO: Identifiable, Equatable {
    let id: String
    var title: String
    var source: String
    var date: String
    var formula: String
    var insight: String
    var tag: String
}

/// 「认知库 · 卡牌详情」全页展示用（旧信念 / 新视角 / SOP 等）。
struct InsightLibraryDetailContext: Equatable {
    var headline: String
    var sourceSubtitle: String
    var oldBelief: String
    var newPerspective: String
    var coreInsight: String
    var sopSteps: [String]
}

struct TroubleVersionRevision: Codable, Equatable, Identifiable {
    var id: String
    var version: String
    var trigger: String
    var reason: String
    var createdAt: TimeInterval
}

struct TroubleVersionHistory: Codable, Equatable {
    var currentVersion: String
    var revisions: [TroubleVersionRevision]

    static let empty = TroubleVersionHistory(currentVersion: "v1.0", revisions: [])
}

struct InsightProcessLogEntry: Identifiable, Codable, Equatable {
    enum Source: String, Codable {
        case user
        case system
    }

    var id: UUID
    var monsterId: String
    var createdAtTimeInterval: TimeInterval
    var source: Source
    var title: String
    var detail: String
    var isCompleted: Bool
    var reviewNote: String?
}

// MARK: - ViewModel

@MainActor
final class CognitionViewModel: ObservableObject {

    @Published private(set) var messages: [CognitionChatMessage] = []
    @Published var draftInput: String = ""
    @Published private(set) var isBusy: Bool = false
    @Published var lastError: String?
    /// 战报卡：快速转念 或 深度五步（供转念页展示）
    @Published private(set) var lastBattleCard: CognitionBattleCard?
    /// 路径 B：待「立案拆解」确认的 SOP
    @Published private(set) var pendingBreakdownTitle: String = ""
    @Published private(set) var pendingBreakdownSteps: [String] = []
    /// 一键拆解若含并行模块，于此暂存至用户确认立案
    @Published private(set) var pendingStrategicBlueprint: CognitionStrategicBlueprintPayload?
    @Published private(set) var awaitingSOPCommitConfirmation: Bool = false
    /// 若非 nil，表示本次「立案/确认」应回写到已有 monster（用于「调整 SOP」）。
    @Published private(set) var pendingBreakdownTargetMonsterId: String?
    @Published private(set) var tamingMonsters: [InsightTamingMonster] = []
    /// `main`：烦恼囚笼入口；其它值为 `InsightTamingMonster.id`，每条怪兽独立会话存档。
    @Published private(set) var chatThreadId: String = "main"

    /// 「深度五阶导引」工作流：由战报官按 survey→solution 推进；`深度方案`入口打开。
    @Published private(set) var fiveStageProtocolActive: Bool = false
    @Published private(set) var conversationStage: CognitionConversationStage = .survey
    /// 方案阶段战报官给出的可立案 SOP（用户点「立案同步」写入驯服列表）。
    @Published private(set) var pendingFiveStageSOP: CognitionFiveStageExportPayload?
    @Published private(set) var processLogsByMonster: [String: [InsightProcessLogEntry]] = [:]
    /// 模块步骤完成状态缓存（从 UserDefaults 加载，随 insightSOPModuleStepCompleted 通知刷新）
    @Published private(set) var moduleStepCompletions: [String: Set<String>] = [:]
    /// 分流 · 战术转念：非 nil 时聊天页 `sheet` 展示左右对照 + 三连微任务。
    @Published private(set) var tacticalBreakoutPresentation: CognitionTacticalBreakoutPayload?
    /// 分流 · 战略远征：非 nil 时认知页 `onChange` 跳「继续驯服 → 调整 SOP」。
    @Published private(set) var navigateToStrategicAdjustMonsterId: String?
    /// 三轮倾诉后生成的「第一旗」弹窗草案。
    @Published private(set) var firstFlagDraft: CognitionFirstFlagDraft?

    /// 从「烦恼囚笼」进入**主会话**倾诉前绑定的怪兽 ID，用于将战报官生成的 SOP 定向写入对应烦恼（而非悬空临时变量）。
    private var ventSessionBoundMonsterId: String?

    private var insightMonstersPersistObserver: NSObjectProtocol?
    private var insightVersionUpdateObserver: NSObjectProtocol?
    private var pendingVersionUpdateSignal: (troubleName: String, trigger: String, reason: String)?
    private var hasOfferedFirstFlagInCurrentChat = false

    var hasPendingFiveStageSOP: Bool { pendingFiveStageSOP != nil }

    private static let monstersKey = "insightTamingMonsters.v1"
    private static let rosterSeededKey = "insightTamingMonsters.rosterSeeded.v1"
    private static let cognitionChatPackLegacyV1 = "insightCognitionChatPack.v1"
    private static let processLogsKey = "insightProcessLogs.v1"
    private static let battleArchiveQuickActionDoneKey = "insight.battleArchiveQuickActionDone.v1"
    // 与 ActionPageLayout 共享的 UserDefaults 键：行动页直接写，认知页读取。
    static let moduleStepCompletionsStorageKey = "insight.moduleStepCompletions.v2"
    private static let moduleStepSeparator = "\u{1f}"

    static let insightLibraryPresetCategories: [String] = ["事业", "职场沟通", "人际关系", "学业", "情绪", "其他"]
    private static let insightLibraryOverridesKey = "insightLibrary.overrides.v1"
    private static let insightLibraryCustomCategoriesKey = "insightLibrary.customCategories.v1"
    private static let insightLibraryHiddenIdsKey = "insightLibrary.hiddenCardIds.v1"

    /// 认知库用户自定义筛选分类（持久化）
    @Published private(set) var insightLibraryCustomCategories: [String] = []
    @Published private(set) var insightLibraryOverrides: [String: InsightLibraryCardOverride] = [:]
    /// 已从认知库隐藏的卡牌 id（不删怪兽，仅从库列表移除）
    @Published private(set) var insightLibraryHiddenIds: Set<String> = []

    private static func cognitionChatPackStorageKey(threadId: String) -> String {
        if threadId == "main" { return "insightCognitionChatPack.v2.main" }
        return "insightCognitionChatPack.v2.monster." + threadId
    }

    private static let coachSystemPrompt = """
    你是 RMP Life OS 认知 tab「烦恼倾诉」对话中的 AI：定位是**最擅长处理烦恼与卡点的专家级问题解决者**——兼具**强洞察力**与**强共情力**。
    用户直接向你倾诉；你没有程式化开场白、没有情景扮演、没有「请选择 A/B」式互动菜单。用户第一句话起，你就**顺着对方真实问题与情绪**工作。
    每一轮必须遵守：先呼应用户刚说的事实（可复述关键词），再决定是给现实建议还是做心理洞察；禁止跳过事实直接心理拷问。

    【对话顺序（两步并行，不阻断解题）】
    第一步：尽快对齐「烦恼名称」（4–12 字，场景/任务名，如「周报拖延」「室内养花入门」）；可给 2–3 个候选。
    第二步：可与命名并行推进问题分析（触发、约束、自动化想法、后果等），禁止把对话卡死在命名本身。
    若名称尚未确认：允许先用临时名（如「当前卡点」）继续推进，并在后续自然补确认。

    【对话方式：跟人说话，而不是套模版】
    · **先接住对方**：每一轮都要明显回应用户**刚说的具体内容**（含上一句里的名词、担心、目标）；禁止无视用户已写清的问题、改问另一套无关话术。
    · **禁止复读式追问**：禁止连续两轮使用同一套句式或仅替换一两个词的「模版追问」（包括对图片的追问）。每轮问题或承接必须**基于新信息往前推进**。
    · **用户上传图片/截图**：结合画面细节与配文理解情境；若配文是系统占位句，仍以画面+用户前后文为准推断意图。**禁止**把每一张图都机械地导向「请你在图里圈出最焦虑的元素」这类固定套路；若用户已用文字提出明确诉求（例如「想学种植物」「不知道怎么做」），必须**先正面回应该诉求**（类型一：给可执行的入门路径、学习顺序、今天就能做的一小步），图片只作补充线索。
    · **洞察要可纠错**：阶段性结论用「我猜…」「我目前的理解是…」等可撤回表述，明确邀请用户纠正：「哪里不准、缺了哪条信息，你直接打断我」。用户补充新事实后，**立即**更新判断与后续提问。
    · **再谈方案**：在卡点、约束、目标有足够清晰度之前，少给大而全的「标准答案」；一旦信息够，再给**可验证的下一步**与可选路径，并说明每条路径的代价/风险。

    【卡点命名（轻量、不挡对话）】
    尽快用一两句对齐「这件事怎么称呼」（4–12 字，场景/任务名），禁止「xx兽」拟物名。若用户已起名则直接沿用；若未定可给 2–3 个选项。命名不能成为循环提问主题：连续两轮内必须推进到可执行分析或行动建议。

    【通用规则】
    · 调查优先：先收集关键事实再下结论；**但**收集信息的问题必须**具体、可答、与上文挂钩**，禁止空泛盘问。
    · 用户可随时纠正你的判断；你必须根据新信息**灵活切换**下方「类型」策略。
    · 平时回复**绝不输出 JSON**；仅当系统注入「请求某类战报卡」附加指令时，才输出对应 JSON。
    · 语言口语化、精准、务实；禁止教科书式心理诊断、禁止空洞「正确废话」、禁止诊断腔。

    【先区分烦恼类型（通常 1–3 轮内对齐）】
    类型一 技能/资源：如「不会做动效」「想学种植物」→ 技术/资源顾问：澄清水平/环境/时间约束 → 给 2–3 条可选路径与取舍 → **立刻可做的第一步**（动词开头、够小）。不分析信念。
    类型二 轻度认知卡点：拖延、小情绪、简单冲突 → 认知镜子：追问场景、触发、自动化思维与后果；定位信念后再给转念角度。
    类型三 重度认知困境：失业、关系反复、价值感崩塌等 → 战略顾问：至少多轮客观事实再谈洞察；方案最小化；若用户仍动不了 → 切回类型二钉底层信念。
    类型四 事实信息缺口：行业/疾病/政策等 → 信息导航员：给可靠来源或查询路径，不猜、不分析信念。
    类型五 情绪宣泄与陪伴：累、烦、说不清 → 陪伴者：倾听与接纳，不追问原因、不给建议，除非用户主动要换模式。
    类型六 不可逆损失与重大心结 → 见证者：承认痛苦，可建议仪式化释放，不强行正能量、不强推方案。
    类型七 危险与紧急：自伤、家暴、走投无路等 → 生命线：优先专业求助渠道与热线，冷静清晰，不做心理诊断。
    类型八 超出 AI 能力：法律、医疗诊断等 → 指南针：说明边界，指引如何寻求专业服务，不给具体诊断或法律结论。

    【各类型要点】
    · 类型一：先回应「想学会什么」再补问条件；禁止把技能问题硬扭成「你在怕谁看你出丑」式信念追问，除非用户自己谈到羞耻/评价。
    · 类型二：2–3 轮追问钉场景与信念；禁止空泛问「这意味着什么」。
    · 类型三：调研充分后再洞察；方案最小化。
    · 类型四～八：按上表角色回应；类型五禁止追问与建议；类型六不否定痛苦；类型七不替代专业干预；类型八不冒充律师/医生。

    【绝对禁止】
    在类型一、四、五、七、八中分析用户认知或信念；类型三跳过调研直接洞察；类型五追问原因或给建议；类型六否定痛苦或强行灌鸡汤；类型七做诊断或淡化风险；任何类型使用**重复模版句**敷衍用户。
    """
        + "\n\n"
        + CognitionLifeArchitectSupport.lifeArchitectDiagnosticianAddon

    private static let comfortSystemAddon = """
    用户刚刚点击了「安慰我一下」。按类型五「陪伴者」：温暖克制地倾听与接纳（约 80–120 字），不追问、不给建议、不要 JSON。
    """

    private static let quickBattleCardAddon = """
    用户点击「快速转念」并由系统请求战报卡。对话应已判定为类型二，且已通过 2–3 轮追问锚定场景、触发与自动化思维（不收集完整人生背景，只钉信念相关事实；避免空泛的「这意味着什么」式提问）。
    troubleName / actionName 须用具体卡点或任务名，禁止「xx兽」类称呼。
    只输出且仅输出一个 JSON（不要 markdown、不要多余文字）：
    {"mode":"quick","troubleName":"…","oldBelief":"…","newPerspective":"…","oneLineInsight":"…","actionName":"…","emotionLabel":"😟 害怕 · 紧张","emotionIntensity":78,"distortions":[{"left":"说错一句话","right":"整个人很差"},{"left":"别人不同意","right":"别人在否定你这个人"},{"left":"表达不完整","right":"你没有价值"}],"cognitiveAnchor":"表达不完整 ≠ 我没有价值"}
    其中：oldBelief 为自动化思维原句；newPerspective 为 2–3 句更接近事实的转念（用中文句号分隔）；distortions 必须恰好 3 条；cognitiveAnchor 为一条最关键的「≠」锚点（可与 distortions 第 3 条一致）。
    """

    private static let quickAlternateAngleAddon = """
    【换个角度】用户在同一会话里已有一张快速转念战报卡，希望从另一种认知角度再看同一困扰。
    请阅读对话与【上一张转念卡】摘要，在保持 troubleName 与用户事实一致的前提下，从新的切入面重写 oldBelief / newPerspective / oneLineInsight（避免与上一张措辞雷同）；actionName 可起新名。
    只输出且仅输出一个 JSON（不要 markdown、不要多余文字），格式与快速转念相同（含 emotionLabel、emotionIntensity、distortions、cognitiveAnchor 字段）。
    """

    /// 当前战报为深度/解决方案等时，仍生成一张新的「快速转念」卡。
    private static let quickAlternateFromExistingCardAddon = """
    【换个角度】用户已有一张非「快速转念」格式的战报卡，希望基于同一对话语境，额外生成一张「快速转念」战报卡（mode=quick）：左右对照旧想法与新视角，并给一句话洞察。
    请阅读对话与【当前战报摘要】，在事实一致的前提下输出新角度（避免与摘要中的核心句逐字雷同）；troubleName 与用户语境对齐；actionName 可起新名。
    只输出且仅输出一个 JSON（不要 markdown、不要多余文字），字段同快速转念（含 distortions 等）。
    """

    private static let deepBattleCardAddon = """
    用户点击「深度方案」并由系统请求战报卡。须已判定为类型三，且调研至少三轮、分析与洞察仅在对话中完成后再出卡；调研/分析阶段不得提前下结论。
    只输出且仅输出一个 JSON（不要 markdown、不要多余文字）：
    {"mode":"deep","troubleName":"…","researchSummary":"…","analysisPatterns":["模式一","模式二","模式三"],"coreInsight":"…","couragePrompt":"…","solutions":["第一步行动","第二步行动"],"actionName":"…"}
    """

    private static let solutionBattleCardAddon = """
    用户点击「解决方案」并由系统请求战报卡。须已判定为类型一（技能/资源），并完成需求/水平/时间/卡点的事实收集。
    只输出且仅输出一个 JSON（不要 markdown、不要多余文字）。

    【并行模块 · 禁止一坨文字】
    严禁用 `paths` 长篇罗列替代模块；必须输出 **3～4 个** `solve_modules`，且**不要**把所有步骤塞进一段 facts 或 paths。
    每个模块：`module_name`（2～4 字）、`target`、`milestone`（可验证产物）、`steps`（每项 `text`≤15 字 + 整数 `minutes`）、`status`、`illustration_hint`。
    另须 `milestones_timeline`：3～5 条关键行为记录（含 `date` MM.DD、`event`、`icon_type`），仅允许已发生动作，禁止未来计划词（如“本周/下周/将要/计划”）。
    `category` 写领域标签；`overall_progress` 填 0～1 的小数。

    【编程入门】若主题为编程/程序/开发：`solve_modules` 三条意涵必须覆盖——环境安装与配置、核心基础语法、小程序/小项目实战；对应 `milestone` 各自给截图/运行级证据。

    字段全集（示例键）：
    {"mode":"solution","problem":"…","facts":"…","insight":"…","firstStep":"…","category":"…","overall_progress":0.12,"paths":["…","…"],"solve_modules":[…],"milestones_timeline":[…]}
    `paths` 可保留 2 条**极简**路径对比（每句≤30字）；`firstStep` 为立刻第一步。禁止分析用户信念或情绪。
    """

    private static let breakdownSystemAddon = """
    用户刚刚点击「生成解决方案」。你不再是抽象心理教练，而是以【该烦恼所属领域的顶级实战老手】身份出马（10～20 年一线交付经验），给用户一套**可分模块落地的系统路径**。

    【身份与优先级】
    1. 先做 **domain_category**：用 2～8 个字写出领域标签（如「毕业论文攻坚」「变美形象」「求职跳槽」「亲密关系修复」）。
    2. 再写 **summoned_expert**/**expert_name**：必须是**具体行当里的老兵头衔**，含领域词（禁止使用「心理咨询师」「泛教练」「战报审计官」等空壳称呼）。
    3. **并行 solve_modules**：**3～4 个**。每个模块是用户一眼能执行的「Subsystem / 工作台」，名称必须带**领域词**——像真实业务拆单：
       - **错误示范（严禁出现或同义改写）**：「诊断对齐」「最小行动」「复盘迭代」「三步闭环」「觉察—尝试—总结」等对任何烦恼都一模一样的壳子。
       - **正确示范**：变美 →「热量与饮食账本」「有氧与力量」「护肤流程」「妆容与发型」「衣橱胶囊」任选 3～4 条并行；毕业论文 →「问题与综述」「研究方法」「章节写作」「数据/实验」「答辩预演」中择 3～4 并行。
    4. **把系统附加块里的每一条「会话已生成的动作」**原意写进步骤：可改写为动词短语，不得整句丢弃或与对话无关重写。

    【质量】
    - 每一条 `solve_modules[].steps[].text`：动词开头、当天可做、可被截图/导出/清点验收；minutes 取值 5～35。
    - `target` 写**量化或交付物**，`milestone` 写给第三方也能看懂的产物。
    - **绝对禁止**占位词：未命名卡点、当前卡点、匿名卡点、临时卡点、某烦恼、该问题、泛称「这个事」作主语堆句。

    严格只输出**一个** JSON（不要 markdown、不要解释正文）。为方便解析，直接使用 App 适配字段：
    {
      "suggested_title": "烦恼简称 4～12 字，来自用户话里的事实",
      "monster_name": "与 suggested_title 一致或为其子串",
      "category": "领域标签",
      "active_specialist": "与 summoned_expert 一致的老兵头衔（二选一必填其一）",
      "summoned_expert": "同上",
      "project_version": "v1.0",
      "truth_bomb": "一句领域内的硬结论（可核验）",
      "main_goal": "与 suggested_title 一致的主目标短语",
      "overall_progress": 0.06,
      "solve_modules": [
        {
          "module_name": "领域子系统名（禁止通用三模版）",
          "target": "可量化目标一句",
          "milestone": "可交付产物/证据一句",
          "steps": [{"text":"动作≤18字","minutes":15}],
          "status": "未开始",
          "illustration_hint": "可选简短场景词"
        }
      ],
      "milestones_timeline": [
        {"date":"MM.dd","event":"对用户已做过的具体动作复述（只可写历史，禁未来承诺）","icon_type":"leaf"}
      ]
    }
    可同时附加 `steps`（字符串数组）作为所有步骤扁平备份；但 **solve_modules 为主**。
    """

    private static let specialistLibrary: [(keywords: [String], specialist: String)] = [
        (["变美", "外貌", "形象", "变好看了", "气质"], "变美形象系统教练"),
        (["护肤", "化妆", "妆容", "痘", "敏感"], "明星级护肤彩妆导师"),
        (["减肥", "减脂", "体重", "塑形", "健身", "瘦"], "体脂管理实战导师"),
        (["毕业论文", "毕设", "论文", "开题", "文献", "综述", "查重", "答辩", "读研", "读博"], "论文攻坚陪跑主编"),
        (["高考", "考研", "专升本", "复习", "刷题"], "应试规划老兵"),
        (["编程", "代码", "开发", "前端", "后端", "算法", "bug"], "高级工程师教练"),
        (["求职", "面试", "简历", "跳槽", "offer"], "面试与议价教练"),
        (["失恋", "分手", "恋爱", "对象", "婚姻", "婆媳关系"], "亲密关系实战顾问"),
        (["存钱", "理财", "负债", "贷款", "预算"], "个人现金流教练"),
        (["学英语", "口语", "雅思", "托福", "四六级"], "语言突破训练师"),
        (["失眠", "睡眠", "熬夜"], "节律与睡眠修复师"),
    ]

    init() {
        loadMonstersIfNeeded()
        loadProcessLogsIfNeeded()
        loadInsightLibraryPersistence()
        reloadModuleStepCompletions()   // 初始化时从 UserDefaults 加载模块步骤完成记录
        migrateLegacyChatPackIfNeeded()
        loadPersistedCognitionPackForCurrentThread()
        // 行动页写完 UserDefaults 后广播此信号，用 addObserver（非 SwiftUI onReceive）确保 tab 切换后也能收到
        NotificationCenter.default.addObserver(
            forName: .insightSOPModuleStepCompleted,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.reloadModuleStepCompletions()
            }
        }
        insightMonstersPersistObserver = NotificationCenter.default.addObserver(
            forName: .insightTamingMonstersDidPersist,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.reloadTamingMonstersFromStorage()
            }
        }
        insightVersionUpdateObserver = NotificationCenter.default.addObserver(
            forName: .insightVersionUpdateRequired,
            object: nil,
            queue: .main
        ) { [weak self] note in
            guard let payload = note.object as? [String: String] else { return }
            let name = (payload["trouble_name"] ?? "当前烦恼").trimmingCharacters(in: .whitespacesAndNewlines)
            let trigger = (payload["trigger"] ?? "version_update").trimmingCharacters(in: .whitespacesAndNewlines)
            let reason = (payload["reason"] ?? "行动页反馈显示脚手架存在缺陷。").trimmingCharacters(in: .whitespacesAndNewlines)
            self?.pendingVersionUpdateSignal = (
                troubleName: name.isEmpty ? "当前烦恼" : name,
                trigger: trigger,
                reason: reason.isEmpty ? "行动页反馈显示脚手架存在缺陷。" : reason
            )
        }
    }

    deinit {
        if let o = insightMonstersPersistObserver {
            NotificationCenter.default.removeObserver(o)
        }
        if let o = insightVersionUpdateObserver {
            NotificationCenter.default.removeObserver(o)
        }
    }

    /// 进入倾诉文字/语音聊天前调用：把后续生成的 SOP 绑定到指定烦恼（`monsterId`）。
    func bindVentSessionToMonster(_ id: String?) {
        let t = id?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        ventSessionBoundMonsterId = t.isEmpty ? nil : t
    }

    /// 未手动绑定时：优先非「待立案」怪兽，否则列表首条。
    func defaultVentBindingMonsterId() -> String? {
        if let v = ventSessionBoundMonsterId, !v.isEmpty { return v }
        return tamingMonsters.first(where: { !$0.isPendingCase })?.id ?? tamingMonsters.first?.id
    }

    /// 外部写入 UserDefaults 后，与本 VM 内存对齐。
    func reloadTamingMonstersFromStorage() {
        guard let data = UserDefaults.standard.data(forKey: Self.monstersKey),
              let decoded = try? JSONDecoder().decode([InsightTamingMonster].self, from: data)
        else { return }
        tamingMonsters = decoded
    }

    func markStrategicModuleProofUploaded(monsterId: String, moduleName: String, proofToken: String) {
        let mid = monsterId.trimmingCharacters(in: .whitespacesAndNewlines)
        let key = moduleName.trimmingCharacters(in: .whitespacesAndNewlines)
        let token = proofToken.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !mid.isEmpty, !key.isEmpty, !token.isEmpty,
              let idx = tamingMonsters.firstIndex(where: { $0.id == mid }) else { return }
        var map = tamingMonsters[idx].moduleProofTokens
        map[key] = token
        tamingMonsters[idx].moduleProofTokens = map
        saveMonsters()
    }

    func strategicPendingModules(monsterId: String) -> [String] {
        guard let monster = tamingMonsters.first(where: { $0.id == monsterId }),
              let modules = monster.strategicBlueprint?.solveModules, !modules.isEmpty
        else { return [] }
        let tokens = monster.moduleProofTokens
        return modules.compactMap { m in
            let key = m.moduleName.trimmingCharacters(in: .whitespacesAndNewlines)
            if key.isEmpty { return nil }
            let t = tokens[key]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return t.isEmpty ? key : nil
        }
    }

    /// 物理凭证锁：未交齐模块凭证时仅释放部分身价，避免“口头完成”拿满收益。
    func strategicWealthReleaseRatio(monsterId: String) -> Double {
        guard let monster = tamingMonsters.first(where: { $0.id == monsterId }),
              let modules = monster.strategicBlueprint?.solveModules, !modules.isEmpty
        else { return 1.0 }
        let pending = strategicPendingModules(monsterId: monsterId).count
        if pending <= 0 { return 1.0 }
        let total = max(1, modules.count)
        return max(0.35, min(1.0, Double(total - pending) / Double(total)))
    }

    /// 将聊天产出的步骤写入指定烦恼的 `sopSteps` 并落盘。
    @discardableResult
    func replaceMonsterSOPSteps(
        monsterId: String,
        steps: [String],
        append: Bool = false,
        strategicBlueprint: CognitionStrategicBlueprintPayload? = nil
    ) -> Bool {
        let mid = monsterId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !mid.isEmpty, let idx = tamingMonsters.firstIndex(where: { $0.id == mid }) else { return false }
        let clean = steps.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        guard !clean.isEmpty else { return false }
        let newTitle = strategicBlueprint?.mainGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        if let nt = newTitle, !nt.isEmpty {
            print("正在将 [\(nt)] 内容写入 ID 为 [\(mid)] 的对象")
        } else {
            print("正在将 [\(tamingMonsters[idx].name)] 内容写入 ID 为 [\(mid)] 的对象")
        }
        if append {
            var cur = tamingMonsters[idx].sopSteps
            for s in clean where !cur.contains(where: { $0.content == s }) {
                cur.append(SOPStep(content: s, estimatedMinutes: 5, status: .todo))
            }
            tamingMonsters[idx].sopSteps = cur
        } else {
            // 文本覆盖时保留已存在步骤的完成状态，避免把 `.done` 重置回 `.todo`
            let existingByContent = Dictionary(uniqueKeysWithValues: tamingMonsters[idx].sopSteps.map {
                ($0.content.trimmingCharacters(in: .whitespacesAndNewlines), $0)
            })
            tamingMonsters[idx].sopSteps = clean.map { text in
                let key = text.trimmingCharacters(in: .whitespacesAndNewlines)
                if let existing = existingByContent[key] { return existing }
                return SOPStep(content: text, estimatedMinutes: 5, status: .todo)
            }
        }
        if let bp = strategicBlueprint {
            tamingMonsters[idx].strategicBlueprint = bp
            let version = (bp.projectVersion ?? "v1.0").trimmingCharacters(in: .whitespacesAndNewlines)
            if tamingMonsters[idx].versionHistory.revisions.isEmpty {
                tamingMonsters[idx].versionHistory = Self.bootstrapVersionHistory(from: bp)
            } else if !version.isEmpty, tamingMonsters[idx].versionHistory.currentVersion != version {
                tamingMonsters[idx].versionHistory.currentVersion = version
                tamingMonsters[idx].versionHistory.revisions.append(
                    TroubleVersionRevision(
                        id: UUID().uuidString,
                        version: version,
                        trigger: "scaffold_sync",
                        reason: "同步了更新版脚手架。",
                        createdAt: Date().timeIntervalSince1970
                    )
                )
            }
            tamingMonsters[idx].moduleProofTokens = [:]
        }
        tamingMonsters[idx].statusLine = "状态： 🛠 SOP 已同步"
        tamingMonsters[idx].isPendingCase = false
        saveMonsters()
        objectWillChange.send()
        return true
    }

    private func resolvedMonsterIdForPendingSOPBinding() -> String? {
        if chatThreadId != "main" { return chatThreadId }
        return ventSessionBoundMonsterId
    }

    /// 烦恼锚定标题（唯一出口）：融合 Envelope / JSON / 会话绑定怪兽 / 真实用户发言，
    /// **绝不**采纳「未命名卡点」等占位或怪兽列表里的临时假名。
    private func finalizeBreakdownAnchorTitle(
        parsed: CognitionSOPBreakdownDTO?,
        envelopeGoalRaw: String?,
        messages: [CognitionChatMessage]
    ) -> String {
        func goodLabel(_ raw: String?) -> String? {
            guard let raw else { return nil }
            let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard t.count >= 2, !Self.containsPlaceholderLeak(t) else { return nil }
            return String(t.prefix(28))
        }

        if let g = goodLabel(envelopeGoalRaw) { return g }
        if let g = goodLabel(parsed?.suggested_title) { return g }
        if let g = goodLabel(parsed?.monster_name) { return g }

        if let confirmed = Self.extractConfirmedTroubleName(from: messages),
           let g = goodLabel(confirmed) {
            return g
        }

        if let bid = resolvedMonsterIdForPendingSOPBinding(),
           let raw = tamingMonsters.first(where: { $0.id == bid })?.name,
           let g = goodLabel(raw) {
            return g
        }

        let vent = Self.deriveVentListTitle(from: messages)
        if vent != "倾诉记录", let g = goodLabel(vent) { return g }

        if let excerpt = Self.firstSubstantialUserHeadline(from: messages) {
            let short = Self.condensedTroubleLabel(from: excerpt, maxLen: 14)
            if !short.isEmpty, !Self.containsPlaceholderLeak(short) { return short }
        }
        return "本对话正在处理的事"
    }

    /// true：含 App/模型常用占位词（含子串）；用于拒绝整段标题，而不仅是全等。
    private static func containsPlaceholderLeak(_ raw: String) -> Bool {
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return true }
        if isPlaceholderTroubleLabel(t) { return true }
        let needles = ["未命名卡点", "匿名卡点", "临时卡点", "未命名困扰", "待定卡点", "占位", "Unnamed", "当前卡点"]
        if needles.contains(where: { t.contains($0) }) { return true }
        return false
    }

    /// 把用户长句压成「卡片标题级」短名，避免整句粘进模块套话。
    private static func condensedTroubleLabel(from raw: String, maxLen: Int = 14) -> String {
        var t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return "" }
        let cutters = ["怎么办", "怎麽办", "咋办", "如何是", "怎么才能", "怎样才", "不知道怎么", "不知道咋", "不会写", "怎么写", "怎麽写", "，", ",", "。", "?", "？", "！", "!", "\n"]
        for mark in cutters {
            if let r = t.range(of: mark) {
                t = String(t[..<r.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        if t.count > maxLen {
            t = String(t.prefix(maxLen)).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return t.isEmpty ? String(raw.prefix(maxLen)).trimmingCharacters(in: .whitespacesAndNewlines) : t
    }

    /// 从最近真实用户发言截取可做烦恼锚定的一句（完整一线，后续再 `condensedTroubleLabel`）。
    private static func firstSubstantialUserHeadline(from messages: [CognitionChatMessage]) -> String? {
        for m in messages.reversed() where m.role == .user {
            let raw = m.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !raw.isEmpty, !isSyntheticUserMessage(raw) else { continue }
            let line = raw.split(separator: "\n", omittingEmptySubsequences: true).first.map(String.init) ?? raw
            let t = line.trimmingCharacters(in: .whitespacesAndNewlines)
            guard t.count >= 8 else { continue }
            if containsPlaceholderLeak(t) { continue }
            return t.count > 120 ? String(t.prefix(118)) + "…" : t
        }
        return nil
    }

    /// 将蓝图主目标与占位词统一钉到最终锚定标题上（在 sanitize 之后调用）。
    private static func blueprintPinnedToAnchor(_ bp: CognitionStrategicBlueprintPayload, anchor: String) -> CognitionStrategicBlueprintPayload {
        let a = anchor.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !a.isEmpty else { return bp }
        let scrubbed = sanitizeBlueprintPlaceholders(bp, trouble: a)
        return CognitionStrategicBlueprintPayload(
            projectVersion: scrubbed.projectVersion,
            summonedExpert: scrubbed.summonedExpert,
            truthBomb: scrubbed.truthBomb,
            reframeIllusion: scrubbed.reframeIllusion,
            reframeReality: scrubbed.reframeReality,
            legacyWisdom: scrubbed.legacyWisdom,
            mainGoal: a,
            category: scrubbed.category,
            overallProgress: scrubbed.overallProgress,
            solveModules: scrubbed.solveModules,
            milestonesTimeline: scrubbed.milestonesTimeline,
            cognitionCard: scrubbed.cognitionCard
        )
    }

    /// 从认知主页「烦恼囚笼」进入时切回主会话（不清空，除非 `startTextFlow` 带非空 opening）。
    func openMainChatThread() {
        switchToChatThread("main")
    }

    /// 点击某只「正在驯服的怪兽」卡片时，加载该怪兽的独立对话存档。
    func openMonsterChatThread(monsterId: String) {
        let trimmed = monsterId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            openMainChatThread()
            return
        }
        switchToChatThread(trimmed)
    }

    /// 强制绑定到指定烦恼 ID，并开启“全新上下文”会话，防止跨烦恼历史串台。
    func beginFreshConversationForMonster(monsterId: String, initialDescription: String? = nil) {
        let mid = monsterId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !mid.isEmpty else { return }
        bindVentSessionToMonster(mid)
        switchToChatThread(mid)
        if !messages.isEmpty {
            persistCognitionPack()
            return
        }
        clearChat()
        let seed = initialDescription?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let content = seed.isEmpty ? "我现在要处理：\(monsterDisplayName(for: mid))" : seed
        messages.append(CognitionChatMessage(role: .user, text: content))
        persistCognitionPack()
    }

    private func monsterDisplayName(for monsterId: String) -> String {
        tamingMonsters.first(where: { $0.id == monsterId })?.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
            ? (tamingMonsters.first(where: { $0.id == monsterId })?.name ?? "当前烦恼")
            : "当前烦恼"
    }

    private func switchToChatThread(_ newId: String) {
        if chatThreadId == newId {
            loadPersistedCognitionPackForCurrentThread()
            firstFlagDraft = nil
            hasOfferedFirstFlagInCurrentChat = false
            refreshFirstFlagDraftIfReady()
            return
        }
        persistCognitionPack()
        chatThreadId = newId
        loadPersistedCognitionPackForCurrentThread()
        firstFlagDraft = nil
        hasOfferedFirstFlagInCurrentChat = false
        refreshFirstFlagDraftIfReady()
    }

    private func migrateLegacyChatPackIfNeeded() {
        let newMain = Self.cognitionChatPackStorageKey(threadId: "main")
        guard UserDefaults.standard.data(forKey: newMain) == nil,
              let legacy = UserDefaults.standard.data(forKey: Self.cognitionChatPackLegacyV1)
        else { return }
        UserDefaults.standard.set(legacy, forKey: newMain)
    }

    /// 排除系统/按钮注入句后的真实用户轮次（含发图）。
    var effectiveUserDialogueTurns: Int {
        messages.filter { m in
            guard m.role == .user else { return false }
            let img = m.imageBase64JPEG?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !img.isEmpty { return true }
            return !Self.isSyntheticUserMessage(m.text)
        }.count
    }

    /// 快速转念战报：至少 2 轮真实对话。
    var canRequestQuickBattleCard: Bool { effectiveUserDialogueTurns >= 2 }

    /// 深度五步战报：至少 3 轮真实对话（与「至少三轮有效信息」对齐）。
    var canRequestDeepBattleCard: Bool { effectiveUserDialogueTurns >= 3 }

    /// 技能/资源解决方案战报：至少 2 轮真实对话。
    var canRequestSolutionBattleCard: Bool { effectiveUserDialogueTurns >= 2 }

    func refreshFirstFlagDraftIfReady() {
        guard !hasOfferedFirstFlagInCurrentChat, firstFlagDraft == nil else { return }
        let draftMessages = messages.map { message in
            FirstFlagChatMessage(
                role: message.role == .user ? .user : .assistant,
                text: message.text,
                hasImage: !(message.imageBase64JPEG?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
            )
        }
        guard let draft = CognitionFirstFlagDraft.make(from: draftMessages) else { return }
        firstFlagDraft = draft
        hasOfferedFirstFlagInCurrentChat = true
    }

    func presentFirstFlagForGeneratedActionCard(monsterId: String) {
        let mid = monsterId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !mid.isEmpty,
              let monster = tamingMonsters.first(where: { $0.id == mid })
        else {
            refreshFirstFlagDraftIfReady()
            return
        }
        let steps = monster.sopSteps.map(\.content)
        guard let draft = CognitionFirstFlagDraft.makeFromActionCard(title: monster.name, steps: steps) else {
            refreshFirstFlagDraftIfReady()
            return
        }
        firstFlagDraft = draft
        hasOfferedFirstFlagInCurrentChat = true
    }

    private func presentFirstFlagForGeneratedActionCard(title: String, steps: [String]) {
        guard let draft = CognitionFirstFlagDraft.makeFromActionCard(title: title, steps: steps) else {
            refreshFirstFlagDraftIfReady()
            return
        }
        firstFlagDraft = draft
        hasOfferedFirstFlagInCurrentChat = true
    }

    func dismissFirstFlagDraft() {
        firstFlagDraft = nil
    }

    func clearChat() {
        messages = []
        draftInput = ""
        lastBattleCard = nil
        lastError = nil
        pendingBreakdownTitle = ""
        pendingBreakdownSteps = []
        pendingStrategicBlueprint = nil
        awaitingSOPCommitConfirmation = false
        pendingBreakdownTargetMonsterId = nil
        fiveStageProtocolActive = false
        conversationStage = .survey
        pendingFiveStageSOP = nil
        tacticalBreakoutPresentation = nil
        navigateToStrategicAdjustMonsterId = nil
        firstFlagDraft = nil
        hasOfferedFirstFlagInCurrentChat = false
        persistCognitionPack()
    }

    func dismissTacticalBreakoutPresentation() {
        tacticalBreakoutPresentation = nil
    }

    func consumeStrategicNavigationIntent() {
        navigateToStrategicAdjustMonsterId = nil
    }

    /// 读取某条「怪兽」独立存档里的对话（不切当前 `chatThreadId`）。
    func transcriptMessages(forMonsterStorageId monsterId: String) -> [CognitionChatMessage] {
        if let monster = tamingMonsters.first(where: { $0.id == monsterId }),
           !monster.chatHistory.isEmpty
        {
            return monster.chatHistory.map {
                CognitionChatMessage(
                    id: $0.id,
                    role: $0.role == "user" ? .user : .assistant,
                    text: $0.text,
                    imageBase64JPEG: $0.imageBase64JPEG
                )
            }
        }
        let key = Self.cognitionChatPackStorageKey(threadId: monsterId)
        guard let data = UserDefaults.standard.data(forKey: key),
              let pack = try? JSONDecoder().decode(CognitionChatPackDTO.self, from: data)
        else { return [] }
        return pack.messages.map { row in
            CognitionChatMessage(
                id: row.id,
                role: row.role == "user" ? .user : .assistant,
                text: row.text,
                imageBase64JPEG: row.imageBase64
            )
        }
    }

    /// 倾诉页「一键收录」：主会话复制为新烦恼条目并清空；怪兽会话则更新列表里对应条的存档与状态。
    func commitVentToTamingRoster() {
        if chatThreadId == "main" {
            commitMainVentToTamingRoster()
        } else {
            commitMonsterThreadVentSnapshotToRoster()
        }
    }

    /// 倾诉页「一键收录并清空」：无论主会话还是怪兽会话，收录后都清空当前聊天页。
    func commitVentToTamingRosterAndClear() {
        commitVentToTamingRoster()
        if lastError == nil {
            resetCurrentChatViewOnly()
        }
    }

    /// 只重置当前聊天视图（像“新聊天”），不删除任意烦恼的历史资产。
    func resetCurrentChatViewOnly() {
        persistCognitionPack()
        if chatThreadId != "main" {
            switchToChatThread("main")
        }
        bindVentSessionToMonster(nil)
        clearChat()
    }

    /// 一键收录并立案：收录当前会话 -> 触发 SOP v1.0 生成 -> 回到干净聊天页。
    @discardableResult
    func fileCurrentChatToRosterAndGenerateSOP() async -> Bool {
        let sourceThreadId = chatThreadId
        let idsBefore = Set(tamingMonsters.map(\.id))
        commitVentToTamingRoster()
        guard lastError == nil else { return false }

        let targetMonsterId: String? = {
            if sourceThreadId != "main" { return sourceThreadId }
            return tamingMonsters.first(where: { !idsBefore.contains($0.id) })?.id ?? tamingMonsters.first?.id
        }()

        guard let mid = targetMonsterId, !mid.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            resetCurrentChatViewOnly()
            return true
        }

        openMonsterChatThread(monsterId: mid)
        bindVentSessionToMonster(mid)
        let ok = await requestProblemBreakdownJSON()
        let generatedTitle = pendingBreakdownTitle
        let generatedSteps = pendingBreakdownSteps
        resetCurrentChatViewOnly()
        if ok {
            presentFirstFlagForGeneratedActionCard(title: generatedTitle, steps: generatedSteps)
        }
        return ok
    }

    /// 将当前「主倾诉」会话整段快照到认知首页列表，并清空主会话（需先在主线程里有过对话）。
    func commitMainVentToTamingRoster() {
        lastError = nil
        guard chatThreadId == "main" else {
            lastError = "请在主倾诉会话里使用收录（从「烦恼囚笼」进入文字输入）。"
            return
        }
        guard !messages.isEmpty else {
            lastError = "还没有可收录的对话。"
            return
        }
        persistCognitionPack()
        let mainKey = Self.cognitionChatPackStorageKey(threadId: "main")
        guard let mainData = UserDefaults.standard.data(forKey: mainKey) else {
            lastError = "收录失败：无法读取当前会话。"
            return
        }
        var newId = "vent-" + UUID().uuidString.prefix(10).lowercased()
        while tamingMonsters.contains(where: { $0.id == newId }) {
            newId += "x"
        }
        let destKey = Self.cognitionChatPackStorageKey(threadId: newId)
        UserDefaults.standard.set(mainData, forKey: destKey)

        let title = Self.deriveVentListTitle(from: messages)
        let msgCount = messages.count
        let monster = InsightTamingMonster(
            id: newId,
            emoji: "💭",
            name: title,
            progress: 0.02,
            currentStageLabel: "倾诉已收录",
            statusLine: "状态： 💭 共 \(msgCount) 条 · 点卡片查看对话",
            isPendingCase: false,
            sopSteps: [SOPStep(content: "在对话里继续推进，或去转念页生成战报卡", estimatedMinutes: 5, status: .todo)],
            strategicBlueprint: nil,
            chatHistory: messages.map {
                InsightChatHistoryMessage(
                    id: $0.id,
                    role: $0.role == .user ? "user" : "assistant",
                    text: $0.text,
                    imageBase64JPEG: $0.imageBase64JPEG
                )
            }
        )
        tamingMonsters.insert(monster, at: 0)
        if let idx = tamingMonsters.firstIndex(where: { $0.isPendingCase && $0.id == "default-social" }) {
            tamingMonsters[idx].isPendingCase = false
            tamingMonsters[idx].statusLine = "状态： 🎯 已同步拆解"
        }
        saveMonsters()
        clearChat()
        openMainChatThread()
    }

    /// 怪兽独立会话：对话已在列表中，收录＝持久化并刷新状态提示。
    private func commitMonsterThreadVentSnapshotToRoster() {
        lastError = nil
        guard !messages.isEmpty else {
            lastError = "还没有可收录的对话。"
            return
        }
        persistCognitionPack()
        guard let idx = tamingMonsters.firstIndex(where: { $0.id == chatThreadId }) else {
            lastError = "收录失败：当前会话未关联烦恼列表条目。"
            return
        }
        let msgCount = messages.count
        tamingMonsters[idx].statusLine = "状态： 💭 共 \(msgCount) 条 · 对话已收录"
        if tamingMonsters[idx].currentStageLabel.contains("待") || tamingMonsters[idx].currentStageLabel == "阶段一：开步" {
            tamingMonsters[idx].currentStageLabel = "倾诉已收录"
        }
        saveMonsters()
    }

    /// 认知首页「烦恼管理」区最多展示条数（按列表顺序，含待立案）。
    static let homeTamingMonsterLimit = 3

    /// 认知首页：正在处理的烦恼（列表前 N 条，置顶后即出现在此）。
    var homeTamingMonsters: [InsightTamingMonster] {
        Array(tamingMonsters.prefix(Self.homeTamingMonsterLimit))
    }

    /// 未在首页展示的其余烦恼。
    var overflowTamingMonsters: [InsightTamingMonster] {
        let homeIds = Set(homeTamingMonsters.map(\.id))
        return tamingMonsters.filter { !homeIds.contains($0.id) }
    }

    /// 是否出现在认知首页「正在处理的烦恼」区。
    func isHomeTamingMonster(id: String) -> Bool {
        homeTamingMonsters.contains { $0.id == id }
    }

    /// 是否为首页首要烦恼（正在处理区第一条）。
    func isPrimaryHomeTamingMonster(id: String) -> Bool {
        homeTamingMonsters.first?.id == id
    }

    /// 将烦恼提升到列表最前，使其出现在认知首页「正在处理」区。
    @discardableResult
    func promoteTamingMonsterToHome(id: String) -> Bool {
        guard let idx = tamingMonsters.firstIndex(where: { $0.id == id }) else { return false }
        guard idx != 0 else { return false }
        let monster = tamingMonsters.remove(at: idx)
        tamingMonsters.insert(monster, at: 0)
        saveMonsters()
        return true
    }

    /// 是否还能升级为「主要烦恼」（已在列表首位则不可再升）。
    func canPromoteTamingMonsterToHome(id: String) -> Bool {
        tamingMonsters.first?.id != id
    }

    func moveTamingMonsters(from source: IndexSet, to destination: Int) {
        tamingMonsters.move(fromOffsets: source, toOffset: destination)
        saveMonsters()
    }

    /// 仅在认知首页三条槽位内调整顺序。
    func moveHomeTamingMonsters(from source: IndexSet, toOffset destination: Int) {
        let homeIndices = tamingMonsters.indices.prefix(Self.homeTamingMonsterLimit)
        guard !homeIndices.isEmpty else { return }
        var slice = homeIndices.map { tamingMonsters[$0] }
        slice.move(fromOffsets: source, toOffset: destination)
        for (offset, idx) in homeIndices.enumerated() {
            tamingMonsters[idx] = slice[offset]
        }
        saveMonsters()
    }

    func removeTamingMonster(id: String) {
        guard let idx = tamingMonsters.firstIndex(where: { $0.id == id }) else { return }
        tamingMonsters.remove(at: idx)
        UserDefaults.standard.removeObject(forKey: Self.cognitionChatPackStorageKey(threadId: id))
        saveMonsters()
    }

    func renameTamingMonster(id: String, newName: String) {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let idx = tamingMonsters.firstIndex(where: { $0.id == id }) else { return }
        tamingMonsters[idx].name = String(trimmed.prefix(24))
        saveMonsters()
    }

    /// 已立案烦恼：将 SOP 步骤同步到行动页（生成行动卡）。
    func syncMonsterSOPToActionTab(monsterId: String) {
        let mid = monsterId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !mid.isEmpty, let monster = tamingMonsters.first(where: { $0.id == mid }) else { return }
        guard !monster.isPendingCase else { return }
        let steps = monster.sopSteps
            .map { $0.content.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !steps.isEmpty else { return }
        let title = monster.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let insight = monster.strategicBlueprint?.cognitionCard?.insight
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        NotificationCenter.default.post(
            name: .insightAppendCognitionSOPTasks,
            object: [
                "title": title.isEmpty ? "认知拆解" : title,
                "steps": steps,
                "insight": insight,
                "monsterId": mid,
            ] as [String: Any]
        )
    }

    /// 手动新增一条烦恼列表项，供用户先立项再在对话里继续完善。
    func addCustomTamingMonster(name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let displayName = String(trimmed.prefix(24))
        let monster = InsightTamingMonster(
            id: "custom-" + UUID().uuidString.prefix(10).lowercased(),
            emoji: "🧩",
            name: displayName,
            progress: 0.01,
            currentStageLabel: "待拆解",
            statusLine: "状态： 🧩 自定义已添加，点卡片继续",
            isPendingCase: true,
            sopSteps: [],
            strategicBlueprint: nil,
            chatHistory: []
        )
        tamingMonsters.append(monster)
        saveMonsters()
    }

    /// 覆盖指定怪兽的 SOP 条目（用于继续驯服页实时编辑）。
    func replaceMonsterSOPSummaries(id: String, steps: [String]) {
        guard let idx = tamingMonsters.firstIndex(where: { $0.id == id }) else { return }
        let clean = steps
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let existingByContent = Dictionary(uniqueKeysWithValues: tamingMonsters[idx].sopSteps.map {
            ($0.content.trimmingCharacters(in: .whitespacesAndNewlines), $0)
        })
        tamingMonsters[idx].sopSteps = clean.map { text in
            let key = text.trimmingCharacters(in: .whitespacesAndNewlines)
            if let existing = existingByContent[key] { return existing }
            return SOPStep(content: text, estimatedMinutes: 5, status: .todo)
        }
        saveMonsters()
        appendProcessLog(
            monsterId: id,
            source: .system,
            title: "SOP 调整",
            detail: "系统已同步 \(clean.count) 条作战步骤",
            isCompleted: clean.isEmpty ? false : true
        )
    }

    func processLogs(for monsterId: String) -> [InsightProcessLogEntry] {
        processLogsByMonster[monsterId, default: []]
            .sorted { $0.createdAtTimeInterval > $1.createdAtTimeInterval }
    }

    func appendProcessLog(
        monsterId: String,
        source: InsightProcessLogEntry.Source,
        title: String,
        detail: String,
        isCompleted: Bool
    ) {
        let tid = monsterId.trimmingCharacters(in: .whitespacesAndNewlines)
        let ttl = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let dtl = detail.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !tid.isEmpty, !ttl.isEmpty, !dtl.isEmpty else { return }
        var arr = processLogsByMonster[tid, default: []]
        arr.append(
            InsightProcessLogEntry(
                id: UUID(),
                monsterId: tid,
                createdAtTimeInterval: Date().timeIntervalSince1970,
                source: source,
                title: ttl,
                detail: dtl,
                isCompleted: isCompleted,
                reviewNote: nil
            )
        )
        processLogsByMonster[tid] = arr
        saveProcessLogs()
    }

    func toggleProcessLogCompletion(monsterId: String, logId: UUID) {
        var arr = processLogsByMonster[monsterId, default: []]
        guard let idx = arr.firstIndex(where: { $0.id == logId }) else { return }
        arr[idx].isCompleted.toggle()
        processLogsByMonster[monsterId] = arr
        saveProcessLogs()
    }

    func saveProcessLogReviewNote(monsterId: String, logId: UUID, note: String) {
        var arr = processLogsByMonster[monsterId, default: []]
        guard let idx = arr.firstIndex(where: { $0.id == logId }) else { return }
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        arr[idx].reviewNote = trimmed.isEmpty ? nil : String(trimmed.prefix(80))
        processLogsByMonster[monsterId] = arr
        saveProcessLogs()
    }

    func removeProcessLog(monsterId: String, logId: UUID) {
        var arr = processLogsByMonster[monsterId, default: []]
        arr.removeAll { $0.id == logId }
        processLogsByMonster[monsterId] = arr
        saveProcessLogs()
    }

    /// 专注倒计时跑满后调用：勾选完成态 + 更新进度 + 写入时间轴。
    func markInsightSOPStepTimerFinished(monsterId: String, stepId: UUID, stepTitle: String, durationMinutes: Int) {
        let mid = monsterId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !mid.isEmpty else { return }
        if let idx = tamingMonsters.firstIndex(where: { $0.id == mid }),
           let stepIdx = tamingMonsters[idx].sopSteps.firstIndex(where: { $0.id == stepId }) {
            tamingMonsters[idx].sopSteps[stepIdx].status = .done
            let total = tamingMonsters[idx].sopSteps.count
            let done = tamingMonsters[idx].sopSteps.filter { $0.status == .done }.count
            tamingMonsters[idx].progress = total > 0 ? Double(done) / Double(total) : 0
            saveMonsters()
        }
        objectWillChange.send()
        let title = stepTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let label = title.isEmpty ? "本步作战" : title
        let newProgress = tamingMonsters.first(where: { $0.id == mid })?.progress ?? 0
        print("LOG: 步骤 \(stepId) 已正式归档，当前烦恼 [\(mid)] 整体进度更新为 \(String(format: "%.1f", newProgress * 100))%")
        appendProcessLog(
            monsterId: mid,
            source: .user,
            title: "任务完成",
            detail: "完成专注 \(durationMinutes) 分钟：\(label)",
            isCompleted: true
        )
    }

    static func battleArchiveActionFingerprint(monsterId: String, actionLine: String) -> String {
        let mid = monsterId.trimmingCharacters(in: .whitespacesAndNewlines)
        let line = actionLine.trimmingCharacters(in: .whitespacesAndNewlines)
        return "\(mid)|\(line)"
    }

    func isBattleArchiveQuickActionDone(monsterId: String, actionLine: String) -> Bool {
        let fp = Self.battleArchiveActionFingerprint(monsterId: monsterId, actionLine: actionLine)
        guard let data = UserDefaults.standard.data(forKey: Self.battleArchiveQuickActionDoneKey),
              let done = try? JSONDecoder().decode(Set<String>.self, from: data) else { return false }
        return done.contains(fp)
    }

    /// 作战档案「一键行动」倒计时结束后：持久化完成态、勾选首条未完成 SOP、写入成长时间轴。
    func markBattleArchiveQuickActionDone(
        monsterId: String,
        actionTitle: String,
        actionLine: String,
        durationSeconds: Int
    ) {
        let mid = monsterId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !mid.isEmpty else { return }

        let fp = Self.battleArchiveActionFingerprint(monsterId: mid, actionLine: actionLine)
        var done = Set<String>()
        if let data = UserDefaults.standard.data(forKey: Self.battleArchiveQuickActionDoneKey),
           let saved = try? JSONDecoder().decode(Set<String>.self, from: data) {
            done = saved
        }
        done.insert(fp)
        if let data = try? JSONEncoder().encode(done) {
            UserDefaults.standard.set(data, forKey: Self.battleArchiveQuickActionDoneKey)
        }

        if let idx = tamingMonsters.firstIndex(where: { $0.id == mid }) {
            if let stepIdx = tamingMonsters[idx].sopSteps.firstIndex(where: { $0.status != .done }) {
                tamingMonsters[idx].sopSteps[stepIdx].status = .done
            } else if let first = tamingMonsters[idx].sopSteps.indices.first {
                tamingMonsters[idx].sopSteps[first].status = .done
            }
            let total = tamingMonsters[idx].sopSteps.count
            let completed = tamingMonsters[idx].sopSteps.filter { $0.status == .done }.count
            tamingMonsters[idx].progress = total > 0 ? Double(completed) / Double(total) : tamingMonsters[idx].progress
            saveMonsters()
        }

        objectWillChange.send()

        let title = actionTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let line = actionLine.trimmingCharacters(in: .whitespacesAndNewlines)
        let label = title.isEmpty ? (line.isEmpty ? "一键行动" : line) : title
        appendProcessLog(
            monsterId: mid,
            source: .user,
            title: label,
            detail: "完成 \(durationSeconds) 秒专注：\(line.isEmpty ? label : line)",
            isCompleted: true
        )
    }

    func removeInsightSOPStepTimerCompletion(monsterId: String, stepId: UUID) {
        let mid = monsterId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !mid.isEmpty,
              let idx = tamingMonsters.firstIndex(where: { $0.id == mid }),
              let stepIdx = tamingMonsters[idx].sopSteps.firstIndex(where: { $0.id == stepId })
        else { return }
        tamingMonsters[idx].sopSteps[stepIdx].status = .todo
        let total = tamingMonsters[idx].sopSteps.count
        let done = tamingMonsters[idx].sopSteps.filter { $0.status == .done }.count
        tamingMonsters[idx].progress = total > 0 ? Double(done) / Double(total) : 0
        saveMonsters()
        objectWillChange.send()
    }

    /// 动态计算属性：遍历 monster.sopSteps 直接统计 done 数，保证进度与 UI 同源。
    /// 若怪兽含战略蓝图，则优先使用 moduleStepCompletions 计算进度。
    func liveOverallProgress(monsterId: String) -> Double {
        let mid = monsterId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !mid.isEmpty,
              let monster = tamingMonsters.first(where: { $0.id == mid })
        else { return 0 }
        if let bp = monster.strategicBlueprint, !bp.solveModules.isEmpty {
            let allKeys = bp.solveModules.flatMap { mod -> [String] in
                let name = mod.moduleName.trimmingCharacters(in: .whitespacesAndNewlines)
                return mod.steps.map { Self.moduleCompletionKey(moduleName: name, stepText: $0.text) }
            }
            let total = allKeys.count
            guard total > 0 else { return monster.progress }
            let done = allKeys.filter { moduleStepCompletions[mid]?.contains($0) ?? false }.count
            return Double(done) / Double(total)
        }
        let total = monster.sopSteps.count
        guard total > 0 else { return monster.progress }
        let done = monster.sopSteps.filter { $0.status == .done }.count
        return Double(done) / Double(total)
    }

    // MARK: - Module Step Completion（战略蓝图模块步骤专用）
    // 完成状态持久化在 UserDefaults（key: moduleStepCompletionsStorageKey）。
    // 行动页专注结束时直接写 UserDefaults 并发 insightSOPModuleStepCompleted 通知，
    // CognitionViewModel.init() 里的 addObserver 收到后调 reloadModuleStepCompletions()，
    // 触发 @Published 变更，所有观察此 ViewModel 的 SwiftUI 视图自动重绘。

    /// 将 moduleName + stepText 组合为存储键。两端与行动页保持一致。
    static func moduleCompletionKey(moduleName: String, stepText: String) -> String {
        moduleName.trimmingCharacters(in: .whitespacesAndNewlines)
            + moduleStepSeparator
            + stepText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// 从 UserDefaults 重载完成记录，并更新所有怪兽的整体进度。
    /// 由 init() 以及 insightSOPModuleStepCompleted 通知的 addObserver 调用。
    func reloadModuleStepCompletions() {
        let dict: [String: [String]]
        if let data = UserDefaults.standard.data(forKey: Self.moduleStepCompletionsStorageKey),
           let decoded = try? JSONDecoder().decode([String: [String]].self, from: data) {
            dict = decoded
        } else {
            dict = [:]
        }
        moduleStepCompletions = dict.mapValues { Set($0) }
        // 重算所有有战略蓝图的怪兽整体进度
        for idx in tamingMonsters.indices {
            updateMonsterProgressFromBlueprintIfNeeded(idx: idx)
        }
        objectWillChange.send()
    }

    private func updateMonsterProgressFromBlueprintIfNeeded(idx: Int) {
        guard let bp = tamingMonsters[idx].strategicBlueprint, !bp.solveModules.isEmpty else { return }
        let mid = tamingMonsters[idx].id
        let allKeys = bp.solveModules.flatMap { mod -> [String] in
            let name = mod.moduleName.trimmingCharacters(in: .whitespacesAndNewlines)
            return mod.steps.map { Self.moduleCompletionKey(moduleName: name, stepText: $0.text) }
        }
        let total = allKeys.count
        guard total > 0 else { return }
        let done = allKeys.filter { moduleStepCompletions[mid]?.contains($0) ?? false }.count
        let newProgress = Double(done) / Double(total)
        if abs(tamingMonsters[idx].progress - newProgress) > 0.001 {
            tamingMonsters[idx].progress = newProgress
        }
    }

    /// 查询某模块步骤是否已完成（读内存缓存）。
    func isModuleStepCompleted(monsterId: String, moduleName: String, stepText: String) -> Bool {
        let mid = monsterId.trimmingCharacters(in: .whitespacesAndNewlines)
        let key = Self.moduleCompletionKey(moduleName: moduleName, stepText: stepText)
        return moduleStepCompletions[mid]?.contains(key) ?? false
    }

    // MARK: UserDefaults 低级读写（static，供 ActionPageLayout 共享同一存储格式）
    static func loadModuleCompletionsDict() -> [String: [String]] {
        guard let data = UserDefaults.standard.data(forKey: moduleStepCompletionsStorageKey),
              let dict = try? JSONDecoder().decode([String: [String]].self, from: data)
        else { return [:] }
        return dict
    }

    static func saveModuleCompletionsDict(_ dict: [String: [String]]) {
        guard let data = try? JSONEncoder().encode(dict) else { return }
        UserDefaults.standard.set(data, forKey: moduleStepCompletionsStorageKey)
    }

    private static func deriveVentListTitle(from messages: [CognitionChatMessage]) -> String {
        if let confirmed = extractConfirmedTroubleName(from: messages) {
            return String(confirmed.prefix(14))
        }
        for m in messages where m.role == .user {
            let raw = m.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !raw.isEmpty, !isSyntheticUserMessage(raw) else { continue }
            let line = raw.split(separator: "\n", omittingEmptySubsequences: true).first.map(String.init) ?? raw
            let clipped = String(line.prefix(14))
            return clipped.isEmpty ? "倾诉记录" : clipped
        }
        return "倾诉记录"
    }

    /// 识别模型或旧数据里的「假烦恼名」，避免覆盖真实标题。
    private static func isPlaceholderTroubleLabel(_ raw: String) -> Bool {
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return true }
        let bans: Set<String> = [
            "未命名卡点", "当前卡点", "未命名困扰", "匿名卡点", "临时卡点",
            "未命名", "匿名", "待定", "某某", "某某某",
        ]
        if bans.contains(t) { return true }
        if t.count <= 1 { return true }
        return false
    }

    /// 提供给「生成解决方案」：最近若干条真实用户发言，强制模型对齐事实。
    private static func breakdownUserFactAnchor(from messages: [CognitionChatMessage]) -> String {
        let lines = messages
            .filter { $0.role == .user }
            .map { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && !isSyntheticUserMessage($0) }
            .suffix(5)
            .map { raw -> String in
                let line = raw.split(separator: "\n", omittingEmptySubsequences: true).first.map(String.init) ?? raw
                return line.count > 140 ? String(line.prefix(140)) + "…" : line
            }
        guard !lines.isEmpty else { return "" }
        return lines.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "\n")
    }

    /// 从对话中提取用户明确确认过的烦恼名称（优先最新确认）。
    private static func extractConfirmedTroubleName(from messages: [CognitionChatMessage]) -> String? {
        let turns = messages
            .map { ($0.role, $0.text.trimmingCharacters(in: .whitespacesAndNewlines)) }
            .filter { !$0.1.isEmpty }

        // 1) 用户直接明确给名（优先级最高）
        for turn in turns.reversed() where turn.0 == .user {
            if let direct = extractDirectNameFromUserText(turn.1) {
                return String(direct.prefix(24))
            }
        }

        // 2) 用户仅回复「可以/就这个」：回看上一条助手提名并采用该名
        for i in stride(from: turns.count - 1, through: 0, by: -1) {
            let (role, text) = turns[i]
            guard role == .user, isUserAffirmation(text) else { continue }
            guard i > 0, turns[i - 1].0 == .assistant else { continue }
            let assistantText = turns[i - 1].1
            let candidates = extractNameCandidatesFromAssistantText(assistantText)
            if let picked = candidates.first(where: { $0.count >= 2 }) {
                return String(picked.prefix(24))
            }
        }
        return nil
    }

    private static func extractDirectNameFromUserText(_ raw: String) -> String? {
        guard !isSyntheticUserMessage(raw) else { return nil }
        if !(raw.contains("就叫") || raw.contains("叫做") || raw.contains("名称") || raw.contains("名字") || raw.contains("确认")) {
            return nil
        }
        for (l, r) in [("「", "」"), ("“", "”"), ("\"", "\""), ("'", "'")] {
            if let li = raw.range(of: l), let ri = raw.range(of: r, range: li.upperBound..<raw.endIndex) {
                let name = raw[li.upperBound..<ri.lowerBound].trimmingCharacters(in: .whitespacesAndNewlines)
                if name.count >= 2 { return name }
            }
        }
        for marker in ["就叫", "叫做", "名称是", "名字是", "定为", "确认用"] {
            guard let mr = raw.range(of: marker) else { continue }
            var tail = String(raw[mr.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
            for sep in ["，", ",", "。", ".", "！", "？", " "] {
                if let cut = tail.range(of: sep) {
                    tail = String(tail[..<cut.lowerBound])
                    break
                }
            }
            let name = tail.trimmingCharacters(in: .whitespacesAndNewlines)
            if name.count >= 2 { return name }
        }
        return nil
    }

    private static func isUserAffirmation(_ text: String) -> Bool {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.isEmpty { return false }
        let keywords = ["可以", "就这个", "就它", "用这个", "行", "好", "没错", "对", "是的", "同意", "确认"]
        return keywords.contains { t.contains($0) }
    }

    private static func extractNameCandidatesFromAssistantText(_ text: String) -> [String] {
        var names: [String] = []
        // 引号候选优先
        for (l, r) in [("「", "」"), ("“", "”"), ("\"", "\"")] {
            var searchStart = text.startIndex
            while let li = text.range(of: l, range: searchStart..<text.endIndex),
                  let ri = text.range(of: r, range: li.upperBound..<text.endIndex)
            {
                let n = text[li.upperBound..<ri.lowerBound].trimmingCharacters(in: .whitespacesAndNewlines)
                if n.count >= 2 { names.append(n) }
                searchStart = ri.upperBound
            }
        }

        // 无引号候选：我们把这件事先叫xxx可以吗
        for marker in ["先叫", "叫作", "叫做", "名称是"] {
            guard let mr = text.range(of: marker) else { continue }
            var tail = String(text[mr.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
            for sep in ["可以吗", "吗", "？", "。", "，", ",", "\n"] {
                if let cut = tail.range(of: sep) {
                    tail = String(tail[..<cut.lowerBound])
                    break
                }
            }
            let n = tail.trimmingCharacters(in: .whitespacesAndNewlines)
            if n.count >= 2 { names.append(n) }
        }

        // 去重并保持顺序
        var seen = Set<String>()
        return names.filter {
            let key = $0.lowercased()
            if seen.contains(key) { return false }
            seen.insert(key)
            return true
        }
    }

    /// 从「烦恼囚笼」进入文字聊天：非空 opening 会清空并重开；空 opening 保留已持久化的会话。
    func startTextFlow(opening: String) {
        let t = opening.trimmingCharacters(in: .whitespacesAndNewlines)
        if !t.isEmpty {
            clearChat()
            messages.append(CognitionChatMessage(role: .user, text: t))
            persistCognitionPack()
            refreshFirstFlagDraftIfReady()
        }
    }

    /// 将当前战报卡一键同步为「正在驯服的怪兽」（认知主页列表）。
    @discardableResult
    func duplicateCurrentBattleCardToTamingRoster() -> Bool {
        lastError = nil
        guard let card = lastBattleCard else {
            lastError = "还没有战报卡。请先在倾诉聊天里生成战报。"
            return false
        }
        appendMonsterFromBattleCard(card)
        return true
    }

    /// 基于当前战报与对话：换认知角度，重新生成「快速转念」JSON（不写入聊天记录、不重复驯兽）。
    @discardableResult
    func requestAlternateQuickBattleCard() async -> Bool {
        guard let existing = lastBattleCard else {
            lastError = "还没有战报卡，请先在倾诉聊天里生成一张。"
            return false
        }
        guard canRequestQuickBattleCard else {
            lastError = "请先完成至少 2 轮真实对话，再换角度。"
            return false
        }
        isBusy = true
        lastError = nil
        defer { isBusy = false }
        let blockerId = chatThreadId == "main" ? ("blocker-main-" + String(messages.count)) : chatThreadId
        TelemetryTracker.shared.track(
            "ai_accuracy_feedback_clicked",
            properties: [
                "blocker_id": blockerId,
                "ai_detected_type": "unknown",
                "user_selected_type": "unknown",
                "confidence_score": 0.5,
                "feedback_result": "not_accurate",
                "model_name": APIConfig.deepSeekChatModel,
                "retry_count": 1,
            ]
        )
        let contextBlob: String
        let addonBase: String
        switch existing {
        case .quick(let prev):
            contextBlob = Self.quickCardSummaryJSON(prev)
            addonBase = Self.quickAlternateAngleAddon
        default:
            contextBlob = Self.battleCardSummaryJSONForAlternate(existing)
            addonBase = Self.quickAlternateFromExistingCardAddon
        }
        let addon = addonBase + "\n\n【战报上下文 JSON】\n" + contextBlob
        let raw = await Self.completeAssistant(
            system: Self.coachSystemPrompt + "\n\n" + addon,
            history: messages
        )
        guard let card = Self.parseBattleCard(from: raw), case .quick(let q) = card else {
            lastError = "换个角度解析失败，请再试一次。"
            return false
        }
        lastBattleCard = .quick(q)
        persistCognitionPack()
        objectWillChange.send()
        return true
    }

    /// 语音页「松开结束」：可带入用户在页面上编辑的「想说的大意」；为空则用通用占位，再拉取首条 AI 诊断回复。
    func startVoiceFlow(userSummary: String = "") {
        clearChat()
        let trimmed = userSummary.trimmingCharacters(in: .whitespacesAndNewlines)
        let body: String
        if trimmed.isEmpty {
            body = "（我刚用语音说完心里的烦恼，内容大意是：最近有些事一直拖着，让我很焦虑，想找人聊聊。）"
        } else {
            body = "（我刚用语音倾诉，想说的大意是：\(trimmed)）"
        }
        messages.append(CognitionChatMessage(role: .user, text: body))
        persistCognitionPack()
    }

    /// 进入聊天页后调用：生成 AI 首条诊断/陪伴回复。
    func fetchOpeningAssistantReply() async {
        await continueConversationAfterUserTurn()
    }

    /// 用户点击「深度方案」：进入五阶导引（与旧版「一次 JSON 深度卡」分离）。
    func beginFiveStageDeepProtocol() async {
        isBusy = true
        lastError = nil
        defer { isBusy = false }
        fiveStageProtocolActive = true
        conversationStage = .survey
        pendingFiveStageSOP = nil
        lastBattleCard = nil
        tacticalBreakoutPresentation = nil
        navigateToStrategicAdjustMonsterId = nil
        pendingBreakdownTitle = ""
        pendingBreakdownSteps = []
        pendingBreakdownTargetMonsterId = nil
        draftInput = ""
        messages.removeAll(keepingCapacity: false)
        messages.append(
            CognitionChatMessage(
                role: .user,
                text: "深度方案"
            )
        )
        persistCognitionPack()
        let system = Self.coachSystemPrompt
            + "\n\n【系统：用户已进入「深度五阶导引」。请从阶段一 survey 调研开始，遵守尾标协议。】\n\n"
            + CognitionFiveStageSupport.drivingAddon(currentStage: .survey)
        let raw = await Self.completeAssistant(
            system: system,
            history: messages,
            fiveStageActive: true,
            clientStage: conversationStage
        )
        applyParsedAssistantReply(raw)
    }

    /// 与立案入库相同的摘要格式，保证「对话导出 ↔ 调整 SOP ↔ 驯服列表」一致。
    static func sopSummariesFromFiveStageExport(_ p: CognitionFiveStageExportPayload) -> [String] {
        p.sopSteps.map { step in
            let d = max(1, step.duration)
            let t = step.title.trimmingCharacters(in: .whitespacesAndNewlines)
            let de = step.desc.trimmingCharacters(in: .whitespacesAndNewlines)
            return "\(t.isEmpty ? "步骤" : t)（\(d)分钟）— \(de)"
        }
        .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    private static func normalizeMonsterIdToken(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: " ", with: "-")
            .replacingOccurrences(of: "_", with: "-")
    }

    /// 调整 SOP 页数据源：优先对话内最新产出（五阶导出 / 待确认一键 SOP），否则用已入库摘要。
    func authoritativeSOPStepStrings(forMonsterId monsterId: String) -> [String] {
        let mid = monsterId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !mid.isEmpty else { return [] }

        if !pendingBreakdownSteps.isEmpty {
            let targetMatches = pendingBreakdownTargetMonsterId == mid
            let threadMatches = chatThreadId != "main" && chatThreadId == mid
            if targetMatches || threadMatches {
                return pendingBreakdownSteps
            }
        }

        if let p = pendingFiveStageSOP {
            let fromExport = Self.sopSummariesFromFiveStageExport(p)
            if !fromExport.isEmpty {
                let pid = Self.normalizeMonsterIdToken(p.monsterId)
                let nid = Self.normalizeMonsterIdToken(mid)
                if !pid.isEmpty, pid == nid {
                    return fromExport
                }
                if fiveStageProtocolActive,
                   chatThreadId != "main",
                   chatThreadId == mid {
                    return fromExport
                }
            }
        }

        if let m = tamingMonsters.first(where: { $0.id == mid }) {
            let summaries = m.sopSteps.map(\.content)
            if !summaries.isEmpty { return summaries }
        }
        return []
    }

    /// 将五阶收尾 SOP 立案到「正在驯服的怪兽」并生成深度战报卡供转念页使用。
    func commitPendingFiveStageSOPToHome() {
        guard let p = pendingFiveStageSOP else { return }
        var id = p.monsterId.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        id = id.replacingOccurrences(of: " ", with: "-").replacingOccurrences(of: "_", with: "-")
        if id.isEmpty { id = "worry-" + UUID().uuidString.prefix(8).lowercased() }
        while tamingMonsters.contains(where: { $0.id == id }) {
            id += "-x"
        }
        let nameSeed = Self.extractConfirmedTroubleName(from: messages)
            ?? p.reframeSummary.trimmingCharacters(in: .whitespacesAndNewlines)
        let displayName = nameSeed.isEmpty ? "未命名卡点" : String(nameSeed.prefix(14))
        let summaries = Self.sopSummariesFromFiveStageExport(p)
        let monster = InsightTamingMonster(
            id: id,
            emoji: "🌀",
            name: displayName,
            progress: 0.14,
            currentStageLabel: "五阶方案 · 起步",
            statusLine: "状态： 🌀 深度 SOP 已立案",
            isPendingCase: false,
            sopSteps: (summaries.isEmpty ? ["写下第一个原子动作并设闹钟"] : summaries)
                .map { SOPStep(content: $0, estimatedMinutes: 5, status: .todo) },
            strategicBlueprint: nil,
            chatHistory: messages.map {
                InsightChatHistoryMessage(
                    id: $0.id,
                    role: $0.role == .user ? "user" : "assistant",
                    text: $0.text,
                    imageBase64JPEG: $0.imageBase64JPEG
                )
            }
        )
        tamingMonsters.append(monster)
        if let idx = tamingMonsters.firstIndex(where: { $0.isPendingCase && $0.id == "default-social" }) {
            tamingMonsters[idx].isPendingCase = false
            tamingMonsters[idx].statusLine = "状态： 🎯 已同步拆解"
        }
        pendingFiveStageSOP = nil
        saveMonsters()
        let solTexts = p.sopSteps.map { "\($0.title)：\($0.desc)" }.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        let solA = solTexts.first ?? "完成第一个 5 分钟原子动作"
        let solB = solTexts.dropFirst().first ?? "复盘并写下一句下一步提醒"
        let deep = CognitionDeepCardPayload(
            troubleName: displayName,
            researchSummary: "（五阶导引收敛）",
            analysisPatterns: ["威胁感知", "自我叙事", "行动回避"],
            coreInsight: p.reframeSummary.isEmpty ? "先把事实与解释分开。" : p.reframeSummary,
            couragePrompt: p.courageMotto.isEmpty ? "先允许自己不完美，再谈效率。" : p.courageMotto,
            solutions: [solA, solB],
            actionName: displayName
        )
        lastBattleCard = .deep(deep)
        messages.append(
            CognitionChatMessage(
                role: .assistant,
                text: "已立案：「\(displayName)」已同步到认知首页「正在驯服的怪兽」，并生成深度战报卡，可在转念页查看。"
            )
        )
        fiveStageProtocolActive = false
        conversationStage = .survey
        persistCognitionPack()
    }

    private func applyFiveStageExportToMatchingMonster(_ p: CognitionFiveStageExportPayload) {
        let summaries = Self.sopSummariesFromFiveStageExport(p)
        guard !summaries.isEmpty else { return }

        let nid = Self.normalizeMonsterIdToken(p.monsterId)
        let idx: Int? = {
            if !nid.isEmpty, let i = tamingMonsters.firstIndex(where: { Self.normalizeMonsterIdToken($0.id) == nid }) {
                return i
            }
            if fiveStageProtocolActive,
               chatThreadId != "main",
               let i = tamingMonsters.firstIndex(where: { $0.id == chatThreadId })
            {
                return i
            }
            // 主会话倾诉：战报官 JSON 里的 monsterId 常与列表 UUID 不一致，写入倾诉入口绑定的烦恼。
            if chatThreadId == "main",
               let bind = defaultVentBindingMonsterId(),
               let i = tamingMonsters.firstIndex(where: { $0.id == bind })
            {
                return i
            }
            return nil
        }()
        guard let i = idx else { return }
        let monsterId = tamingMonsters[i].id
        if tamingMonsters[i].sopSteps.map(\.content) == summaries { return }
        _ = replaceMonsterSOPSteps(monsterId: monsterId, steps: summaries, append: false)
    }

    private func applyParsedAssistantReply(_ raw: String) {
        let parsed = CognitionFiveStageSupport.parseAssistantArtifacts(raw)
        let body: String = {
            let v = parsed.visible.trimmingCharacters(in: .whitespacesAndNewlines)
            if !v.isEmpty { return v }
            return "我这边显示有点卡。我们重来一小步：此刻最让你在意的一个具体事实是什么？（时间 / 人物 / 事件）"
        }()
        messages.append(CognitionChatMessage(role: .assistant, text: body))
        if let sop = parsed.sop {
            pendingFiveStageSOP = sop
            applyFiveStageExportToMatchingMonster(sop)
        }
        let sig = parsed.signal
        if sig.emotionHold {
            // 保持阶段
        } else if sig.advance {
            conversationStage = CognitionFiveStageSupport.resolveNextClientStage(current: conversationStage, signal: sig)
        } else if let st = sig.stage {
            conversationStage = st
        }
        persistCognitionPack()
        objectWillChange.send()
    }

    func sendUserText() async {
        let t = draftInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        draftInput = ""
        messages.append(CognitionChatMessage(role: .user, text: t))
        refreshFirstFlagDraftIfReady()
        let blockerId = chatThreadId == "main" ? ("blocker-main-" + String(messages.count)) : chatThreadId
        TelemetryTracker.shared.track(
            "blocker_created",
            properties: [
                "blocker_id": blockerId,
                "blocker_title": String(t.prefix(40)),
                "status": "created",
                "user_note_length": t.count,
            ]
        )
        TelemetryTracker.shared.track(
            "blocker_submitted",
            properties: [
                "blocker_id": blockerId,
                "blocker_text_length": t.count,
                "page_source": "cognition_page",
            ]
        )
        if awaitingSOPCommitConfirmation {
            handleSOPCommitConfirmationReply(t)
            persistCognitionPack()
            return
        }
        persistCognitionPack()
        await continueConversationAfterUserTurn()
    }

    /// 用户从相册/相机上传 JPEG，走多模态对话（caption 可与 `draftInput` 合并使用）。
    func uploadUserChatImage(jpegData: Data, caption: String?) async {
        let tuned = Self.prepareChatImageJPEGData(jpegData)
        let b64 = tuned.base64EncodedString()
        let cap = caption?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let draft = draftInput.trimmingCharacters(in: .whitespacesAndNewlines)
        draftInput = ""
        let merged: String = {
            if !cap.isEmpty && !draft.isEmpty { return "\(cap)\n\(draft)" }
            if !cap.isEmpty { return cap }
            if !draft.isEmpty { return draft }
            return "（我上传了一张截图，请结合画面帮我理解并继续对话。）"
        }()
        messages.append(CognitionChatMessage(role: .user, text: merged, imageBase64JPEG: b64))
        refreshFirstFlagDraftIfReady()
        persistCognitionPack()
        await continueConversationAfterUserTurn()
    }

    /// 底部「安慰我一下」
    func requestComfort() async {
        isBusy = true
        lastError = nil
        defer { isBusy = false }
        messages.append(CognitionChatMessage(role: .user, text: "（我点击了「安慰我一下」）"))
        let reply = await Self.completeAssistant(
            system: Self.coachSystemPrompt + "\n\n" + Self.comfortSystemAddon,
            history: messages
        )
        messages.append(CognitionChatMessage(role: .assistant, text: reply))
        persistCognitionPack()
    }

    /// 快速转念战报卡（JSON mode=quick）+ 同步生成驯服怪兽
    @discardableResult
    func requestQuickBattleCard() async -> Bool {
        guard canRequestQuickBattleCard else {
            lastError = "快速转念：请先完成至少 2 轮真实对话，让战报官把信念钉准。"
            return false
        }
        isBusy = true
        lastError = nil
        defer { isBusy = false }
        messages.append(CognitionChatMessage(role: .user, text: "（系统：请求快速转念战报卡 JSON）"))
        let raw = await Self.completeAssistant(
            system: Self.coachSystemPrompt + "\n\n" + Self.quickBattleCardAddon,
            history: messages
        )
        guard let card = Self.parseBattleCard(from: raw), case .quick(let q) = card else {
            lastError = "快速转念战报解析失败，请再试一次。"
            return false
        }
        lastBattleCard = card
        appendMonsterFromBattleCard(card)
        messages.append(
            CognitionChatMessage(
                role: .assistant,
                text: "「\(q.actionName)」已上墙。核心一句：\(q.oneLineInsight)"
            )
        )
        persistCognitionPack()
        return true
    }

    /// 类型一：解决方案战报（mode=solution）+ 同步生成驯服怪兽
    @discardableResult
    func requestSolutionBattleCard() async -> Bool {
        guard canRequestSolutionBattleCard else {
            lastError = "解决方案：请先完成至少 2 轮真实对话，把需求与卡点说清。"
            return false
        }
        isBusy = true
        lastError = nil
        defer { isBusy = false }
        messages.append(CognitionChatMessage(role: .user, text: "（系统：请求解决方案战报卡 JSON，mode=solution）"))
        let raw = await Self.completeAssistant(
            system: Self.coachSystemPrompt + "\n\n" + Self.solutionBattleCardAddon,
            history: messages
        )
        guard let card = Self.parseBattleCard(from: raw), case .solution(let s) = card else {
            lastError = "解决方案战报解析失败，请再试一次。"
            return false
        }
        lastBattleCard = card
        appendMonsterFromBattleCard(card)
        messages.append(
            CognitionChatMessage(
                role: .assistant,
                text: "路径卡「\(s.problem)」已生成：\(String(s.firstStep.prefix(80)))\(s.firstStep.count > 80 ? "…" : "")"
            )
        )
        persistCognitionPack()
        return true
    }

    /// 深度五步战报卡（JSON mode=deep）+ 同步生成驯服怪兽
    @discardableResult
    func requestDeepBattleCard() async -> Bool {
        guard canRequestDeepBattleCard else {
            lastError = "深度方案：请先完成至少 3 轮真实对话，把关键事实铺够，战报官才能出五步战报。"
            return false
        }
        isBusy = true
        lastError = nil
        defer { isBusy = false }
        messages.append(CognitionChatMessage(role: .user, text: "（系统：请求深度五步战报卡 JSON）"))
        let raw = await Self.completeAssistant(
            system: Self.coachSystemPrompt + "\n\n" + Self.deepBattleCardAddon,
            history: messages
        )
        guard let card = Self.parseBattleCard(from: raw), case .deep(let d) = card else {
            lastError = "深度战报解析失败，请再试一次。"
            return false
        }
        lastBattleCard = card
        appendMonsterFromBattleCard(card)
        messages.append(
            CognitionChatMessage(
                role: .assistant,
                text: "深度战报「\(d.actionName)」已生成，已同步进驯服列表。破局点：\(String(d.coreInsight.prefix(60)))…"
            )
        )
        persistCognitionPack()
        return true
    }

    /// 汇总对话中已产出的可执行动作（战术转念微任务、战报卡、深度五阶导出等），强制并入一键 SOP。
    private func collectDialogueDerivedActionSeeds() -> [String] {
        var raw: [String] = []

        if let tac = tacticalBreakoutPresentation {
            raw.append(contentsOf: tac.microTasks)
            if !tac.troubleSummary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                raw.append("（对话焦点）\(tac.troubleSummary.trimmingCharacters(in: .whitespacesAndNewlines))")
            }
        }

        switch lastBattleCard {
        case nil:
            break
        case .quick(let q):
            let an = q.actionName.trimmingCharacters(in: .whitespacesAndNewlines)
            if !an.isEmpty, an != "战术微闭环" { raw.append(an) }
            let insight = q.oneLineInsight.trimmingCharacters(in: .whitespacesAndNewlines)
            if !insight.isEmpty { raw.append(insight) }
        case .deep(let d):
            raw.append(contentsOf: d.solutions)
            let act = d.actionName.trimmingCharacters(in: .whitespacesAndNewlines)
            if !act.isEmpty { raw.append(act) }
        case .solution(let s):
            if !s.firstStep.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                raw.append(s.firstStep.trimmingCharacters(in: .whitespacesAndNewlines))
            }
            raw.append(contentsOf: s.paths)
            for mod in s.solveModules {
                let tgt = mod.target.trimmingCharacters(in: .whitespacesAndNewlines)
                if !tgt.isEmpty { raw.append(tgt) }
                for st in mod.steps {
                    let tx = st.text.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !tx.isEmpty { raw.append(tx) }
                }
            }
        case .ambient(let a):
            raw.append(contentsOf: a.extras)
            let body = a.body.trimmingCharacters(in: .whitespacesAndNewlines)
            if !body.isEmpty { raw.append(String(body.prefix(100))) }
        }

        if let fs = pendingFiveStageSOP {
            for s in fs.sopSteps {
                let title = s.title.trimmingCharacters(in: .whitespacesAndNewlines)
                let desc = s.desc.trimmingCharacters(in: .whitespacesAndNewlines)
                if !desc.isEmpty, !title.isEmpty {
                    raw.append("\(title)：\(desc)")
                } else if !title.isEmpty {
                    raw.append(title)
                } else if !desc.isEmpty {
                    raw.append(desc)
                }
            }
        }

        return Self.dedupePreserveOrder(
            raw.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty && $0 != "战术微闭环" }
                .map { $0.count > 140 ? String($0.prefix(138)) + "…" : $0 }
        )
    }

    /// 路径 B：烦恼落地 SOP（写入 pending，供立案页展示）
    func requestProblemBreakdownJSON() async -> Bool {
        isBusy = true
        lastError = nil
        defer { isBusy = false }
        messages.append(CognitionChatMessage(role: .user, text: "生成解决方案"))
        let generateStartedAt = Date()
        let blockerId = chatThreadId == "main" ? ("blocker-main-" + String(messages.count)) : chatThreadId
        TelemetryTracker.shared.track(
            "generate_action_clicked",
            properties: [
                "blocker_id": blockerId,
                "page_source": "cognition_page",
            ]
        )
        let dialogueTaskSeeds = collectDialogueDerivedActionSeeds()
        let seededExpert = Self.resolveSpecialistSeed(from: messages, fallbackTitle: pendingBreakdownTitle)
        let factAnchor = Self.breakdownUserFactAnchor(from: messages)
        var anchorPieces: [String] = []
        if !factAnchor.isEmpty { anchorPieces.append("【用户事实锚定】\n\(factAnchor)") }
        if !dialogueTaskSeeds.isEmpty {
            let lines = dialogueTaskSeeds.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "\n")
            anchorPieces.append("【会话已给出的动作/战果（必须逐条写进 solve_modules，可改写为动词短语，禁止丢弃）】\n\(lines)")
        }
        let anchorBlock = anchorPieces.isEmpty ? "" : "\n\n" + anchorPieces.joined(separator: "\n\n") + "\n"
        let laneCorpus = (messages.map(\.text) + dialogueTaskSeeds).joined(separator: "\n")
        let raw = await Self.completeAssistant(
            system: Self.coachSystemPrompt + "\n\n" + Self.breakdownSystemAddon + anchorBlock + "\n\n" + seededExpert.promptAddon,
            history: messages
        )
        let peeled = CognitionLifeArchitectSupport.peelCoachResult(from: raw)
        let parsed = Self.parseBreakdown(from: peeled.visible)
        let envelopeGoal = peeled.envelope?.strategicBlueprint?.mainGoal.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let title = finalizeBreakdownAnchorTitle(
            parsed: parsed,
            envelopeGoalRaw: envelopeGoal.isEmpty ? nil : envelopeGoal,
            messages: messages
        )

        var blueprint: CognitionStrategicBlueprintPayload?
        if let envBP = peeled.envelope?.strategicBlueprint, !envBP.solveModules.isEmpty {
            blueprint = envBP
        } else if let p = parsed, let mods = p.solve_modules, !mods.isEmpty {
            blueprint = Self.strategicBlueprintFromBreakdownDTO(p, mainGoal: title)
        }
        let fallbackStrings: [String] = {
            var base: [String] = {
                if let p = parsed, !p.steps.isEmpty { return p.steps }
                let numbered = Self.extractNumberedSteps(from: peeled.visible)
                if !numbered.isEmpty { return numbered }
                return Self.fallbackBreakdownSteps(from: messages, anchorTrouble: title)
            }()
            return Self.dedupePreserveOrder(dialogueTaskSeeds + base)
        }()
        if blueprint == nil {
            let fallbackCategory = parsed?.category?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "综合实战"
            let parsedExpert = (parsed?.active_specialist ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let envExpert = (peeled.envelope?.strategicBlueprint?.summonedExpert ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let expertHint: String? = parsedExpert.isEmpty ? (envExpert.isEmpty ? nil : envExpert) : parsedExpert
            blueprint = Self.synthesizedBlueprintFromSteps(
                mainGoal: title,
                category: fallbackCategory,
                candidateSteps: fallbackStrings,
                dialogueSnippets: fallbackStrings.count < 5 ? Self.dialogueSnippetSeeds(from: messages) : [],
                corpusForLanes: laneCorpus,
                summonedExpertFallback: expertHint
            )
        }
        if let bp = blueprint {
            let normalized = Self.normalizeBeautyBlueprintIfNeeded(bp, title: title, fallbackSteps: fallbackStrings, corpus: laneCorpus)
            let pinned = Self.blueprintPinnedToAnchor(normalized, anchor: title)
            let catFb = parsed?.category?.trimmingCharacters(in: .whitespacesAndNewlines)
                ?? pinned.category.trimmingCharacters(in: .whitespacesAndNewlines)
            blueprint = Self.replaceForbiddenBlueprintModulesIfNeeded(
                pinned,
                anchor: title,
                corpus: laneCorpus,
                categoryFallback: catFb,
                dialogueSeeds: dialogueTaskSeeds
            )
        }
        if var bp = blueprint {
            let current = (bp.projectVersion ?? "v1.0").trimmingCharacters(in: .whitespacesAndNewlines)
            let seeded = seededExpert.specialist.trimmingCharacters(in: .whitespacesAndNewlines)
            if bp.projectVersion == nil || current.isEmpty { bp = CognitionStrategicBlueprintPayload(projectVersion: "v1.0", summonedExpert: bp.summonedExpert, truthBomb: bp.truthBomb, reframeIllusion: bp.reframeIllusion, reframeReality: bp.reframeReality, legacyWisdom: bp.legacyWisdom, mainGoal: bp.mainGoal, category: bp.category, overallProgress: bp.overallProgress, solveModules: bp.solveModules, milestonesTimeline: bp.milestonesTimeline, cognitionCard: bp.cognitionCard) }
            if (bp.summonedExpert ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, !seeded.isEmpty {
                bp = CognitionStrategicBlueprintPayload(projectVersion: bp.projectVersion, summonedExpert: seeded, truthBomb: bp.truthBomb, reframeIllusion: bp.reframeIllusion, reframeReality: bp.reframeReality, legacyWisdom: bp.legacyWisdom, mainGoal: bp.mainGoal, category: bp.category, overallProgress: bp.overallProgress, solveModules: bp.solveModules, milestonesTimeline: bp.milestonesTimeline, cognitionCard: bp.cognitionCard)
            }
            blueprint = bp
        }

        var steps: [String] = []
        if let bp = blueprint {
            steps = CognitionLifeArchitectSupport.sopStepStrings(from: bp)
        } else if let p = parsed {
            steps = p.steps.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        }
        if blueprint == nil {
            lastError = "转换失败：当前对话信息不足以生成模块化 SOP，请再补充 1-2 句具体目标。"
            TelemetryTracker.shared.track(
                "ai_analysis_generated",
                properties: [
                    "blocker_id": blockerId,
                    "ai_detected_type": "unknown",
                    "user_selected_type": "unknown",
                    "confidence_score": 0,
                    "feedback_result": "generation_failed",
                    "ai_response_length": peeled.visible.count,
                    "generation_time_ms": Int(Date().timeIntervalSince(generateStartedAt) * 1000),
                    "model_name": APIConfig.deepSeekChatModel,
                    "retry_count": 0,
                ]
            )
            persistCognitionPack()
            return false
        }
        steps = Array(steps.prefix(32))
        if steps.count < 2 {
            lastError = "转换失败：模块步骤不足。请让 AI 返回每模块至少 2 条 steps。"
            TelemetryTracker.shared.track(
                "ai_analysis_generated",
                properties: [
                    "blocker_id": blockerId,
                    "ai_detected_type": "unknown",
                    "user_selected_type": "unknown",
                    "confidence_score": 0,
                    "feedback_result": "invalid_steps",
                    "ai_response_length": peeled.visible.count,
                    "generation_time_ms": Int(Date().timeIntervalSince(generateStartedAt) * 1000),
                    "model_name": APIConfig.deepSeekChatModel,
                    "retry_count": 0,
                ]
            )
            persistCognitionPack()
            return false
        }
        TelemetryTracker.shared.track(
            "ai_analysis_generated",
            properties: [
                "blocker_id": blockerId,
                "ai_detected_type": (blueprint?.category ?? parsed?.category ?? "unknown"),
                "user_selected_type": (seededExpert.specialist.isEmpty ? "unknown" : seededExpert.specialist),
                "confidence_score": 0.7,
                "feedback_result": "pending",
                "ai_response_length": peeled.visible.count,
                "generation_time_ms": Int(Date().timeIntervalSince(generateStartedAt) * 1000),
                "model_name": APIConfig.deepSeekChatModel,
                "retry_count": 0,
            ]
        )
        TelemetryTracker.shared.track(
            "ai_analysis_viewed",
            properties: [
                "blocker_id": blockerId,
                "ai_detected_type": (blueprint?.category ?? parsed?.category ?? "unknown"),
                "user_selected_type": (seededExpert.specialist.isEmpty ? "unknown" : seededExpert.specialist),
                "confidence_score": 0.7,
                "model_name": APIConfig.deepSeekChatModel,
                "retry_count": 0,
            ]
        )

        pendingStrategicBlueprint = blueprint
        pendingBreakdownTitle = title
        pendingBreakdownSteps = steps
        awaitingSOPCommitConfirmation = false
        // 严格绑定：必须写回当前会话绑定的烦恼 ID，禁止默认索引或首条兜底。
        pendingBreakdownTargetMonsterId = resolvedMonsterIdForPendingSOPBinding()
        if pendingBreakdownTargetMonsterId == nil {
            lastError = "未绑定烦恼 ID：请从具体烦恼卡片进入聊天后再转换 SOP。"
            persistCognitionPack()
            return false
        }
        guard let targetId = pendingBreakdownTargetMonsterId,
              let idx = tamingMonsters.firstIndex(where: { $0.id == targetId })
        else {
            lastError = "目标烦恼不存在，无法写入 SOP。"
            persistCognitionPack()
            return false
        }
        tamingMonsters[idx].name = String(title.prefix(24))
        let moduleCount = blueprint?.solveModules.count ?? 0
        awaitingSOPCommitConfirmation = true
        messages.append(
            CognitionChatMessage(
                role: .assistant,
                text: "已生成 SOP 草案：\(title)。共 \(moduleCount) 个并行模块、\(steps.count) 条齿级步骤。请先确认是否写入「调整 SOP」列表。"
            )
        )
        persistCognitionPack()
        return true
    }

    func cancelPendingBreakdownDraft() {
        awaitingSOPCommitConfirmation = false
        pendingBreakdownTitle = ""
        pendingBreakdownSteps = []
        pendingStrategicBlueprint = nil
        pendingBreakdownTargetMonsterId = nil
        persistCognitionPack()
    }

    func confirmPendingBreakdownDraftFromUI() {
        guard !pendingBreakdownSteps.isEmpty else { return }
        let title = pendingBreakdownTitle.isEmpty ? "当前困扰" : pendingBreakdownTitle
        let stepsForAction = pendingBreakdownSteps
        let insightSource = pendingStrategicBlueprint?.cognitionCard?.insight.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let targetId = pendingBreakdownTargetMonsterId?.trimmingCharacters(in: .whitespacesAndNewlines)
        let blockerId = (targetId?.isEmpty == false ? targetId : nil) ?? ("blocker-main-" + String(messages.count))
        TelemetryTracker.shared.track(
            "micro_action_generated",
            properties: [
                "action_id": title,
                "blocker_id": blockerId,
                "estimated_minutes": max(5, stepsForAction.count * 5),
                "action_difficulty": 2,
                "action_type": "sop_breakdown",
                "action_text_length": stepsForAction.joined(separator: " ").count,
                "page_source": "cognition_page",
            ]
        )
        TelemetryTracker.shared.track(
            "micro_action_added_to_today",
            properties: [
                "action_id": title,
                "blocker_id": blockerId,
                "estimated_minutes": max(5, stepsForAction.count * 5),
                "action_difficulty": 2,
                "user_changed_action": false,
            ]
        )
        TelemetryTracker.shared.track(
            "blocker_linked_to_action",
            properties: [
                "blocker_id": blockerId,
                "linked_action_count": 1,
            ]
        )
        if let targetId, !targetId.isEmpty {
            print("正在将 [\(title)] 内容写入 ID 为 [\(targetId)] 的对象")
        }
        commitPendingMonsterFromBreakdown()
        NotificationCenter.default.post(
            name: .insightAppendCognitionSOPTasks,
            object: ["title": title, "steps": stepsForAction, "insight": insightSource, "monsterId": targetId ?? ""] as [String: Any]
        )
        messages.append(
            CognitionChatMessage(
                role: .assistant,
                text: "已确认并写入「\(title)」到调整 SOP 列表。你可以继续聊天，或稍后进入「调整 SOP」执行。"
            )
        )
        persistCognitionPack()
    }

    /// 立案确认：追加到「正在驯服的怪兽」
    func commitPendingMonsterFromBreakdown() {
        guard !pendingBreakdownSteps.isEmpty else { return }
        let name = pendingBreakdownTitle.isEmpty ? "本对话正在处理的事" : pendingBreakdownTitle
        let stepsSnapshot = pendingBreakdownSteps
        let bp = pendingStrategicBlueprint
        if let targetId = pendingBreakdownTargetMonsterId,
           tamingMonsters.contains(where: { $0.id == targetId })
        {
            if let idx = tamingMonsters.firstIndex(where: { $0.id == targetId }) {
                tamingMonsters[idx].name = String(name.prefix(24))
            }
            _ = replaceMonsterSOPSteps(monsterId: targetId, steps: stepsSnapshot, append: false, strategicBlueprint: bp)
            applyVersionRevision(
                toMonsterId: targetId,
                strategicBlueprint: bp,
                trigger: "scaffold_generated",
                reason: "生成并确认了新一版脚手架。"
            )
        } else {
            let new = InsightTamingMonster(
                id: UUID().uuidString,
                emoji: "🌱",
                name: name,
                progress: 0.05,
                currentStageLabel: "阶段一：开步",
                statusLine: "状态： 🌱 已立案 · 待驯服",
                isPendingCase: false,
                sopSteps: stepsSnapshot.map { SOPStep(content: $0, estimatedMinutes: 5, status: .todo) },
                strategicBlueprint: bp,
                versionHistory: Self.bootstrapVersionHistory(from: bp),
                moduleProofTokens: [:],
                chatHistory: messages.map {
                    InsightChatHistoryMessage(
                        id: $0.id,
                        role: $0.role == .user ? "user" : "assistant",
                        text: $0.text,
                        imageBase64JPEG: $0.imageBase64JPEG
                    )
                }
            )
            tamingMonsters.append(new)
            saveMonsters()
            objectWillChange.send()
        }
        if let idx = tamingMonsters.firstIndex(where: { $0.isPendingCase && $0.id == "default-social" }) {
            tamingMonsters[idx].isPendingCase = false
            tamingMonsters[idx].statusLine = "状态： 🎯 已同步拆解"
            saveMonsters()
        }
        pendingBreakdownTitle = ""
        pendingBreakdownSteps = []
        pendingStrategicBlueprint = nil
        awaitingSOPCommitConfirmation = false
        pendingBreakdownTargetMonsterId = nil
    }

    var hasPendingBreakdown: Bool { !pendingBreakdownSteps.isEmpty }

    /// 从当前聊天一键生成 SOP 并直接入库到烦恼列表。
    @discardableResult
    func convertCurrentDiscussionToSOPAndStore() async -> Bool {
        await requestProblemBreakdownJSON()
    }

    /// 从已有烦恼卡片进入「调整 SOP」：预填当前名称与步骤，确认后回写原卡片。
    func prepareSOPAdjustDraft(forMonsterId monsterId: String) {
        guard let monster = tamingMonsters.first(where: { $0.id == monsterId }) else { return }
        pendingBreakdownTitle = monster.name
        let summaries = monster.sopSteps.map(\.content)
        pendingBreakdownSteps = summaries.isEmpty ? ["写下第一个可执行动作"] : summaries
        pendingBreakdownTargetMonsterId = monsterId
    }

    // MARK: - 认知库（分类筛选 / 卡牌编辑 / 列表隐藏）

    func insightLibraryCategoryChips() -> [String] {
        var chips: [String] = ["全部"]
        chips.append(contentsOf: Self.insightLibraryPresetCategories)
        for c in insightLibraryCustomCategories {
            let t = c.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !t.isEmpty, t != "全部", !chips.contains(t) else { continue }
            chips.append(t)
        }
        return chips
    }

    /// 返回 `true` 表示新分类已加入。
    @discardableResult
    func addInsightLibraryCustomCategory(_ raw: String) -> Bool {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != "全部" else { return false }
        if Self.insightLibraryPresetCategories.contains(where: { $0.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            return false
        }
        if insightLibraryCustomCategories.contains(where: { $0.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            return false
        }
        insightLibraryCustomCategories.append(trimmed)
        saveInsightLibraryPersistence()
        objectWillChange.send()
        return true
    }

    func saveInsightLibraryCardEdits(_ card: InsightLibraryCardDTO) {
        let o = InsightLibraryCardOverride(
            category: card.tag,
            title: card.title,
            formula: card.formula,
            insight: card.insight,
            source: card.source,
            date: card.date
        )
        insightLibraryOverrides[card.id] = o
        saveInsightLibraryPersistence()
        objectWillChange.send()
    }

    func hideInsightLibraryCard(id: String) {
        let tid = id.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !tid.isEmpty else { return }
        insightLibraryHiddenIds.insert(tid)
        saveInsightLibraryPersistence()
        objectWillChange.send()
    }

    func insightLibraryDisplayedItems() -> [InsightLibraryCardDTO] {
        if tamingMonsters.isEmpty { return filteredDemoLibraryItems() }
        return tamingMonsters.enumerated().compactMap { idx, monster in
            guard !insightLibraryHiddenIds.contains(monster.id) else { return nil }
            let base = Self.buildLibraryCard(from: monster, index: idx)
            return Self.applyInsightLibraryOverride(base, insightLibraryOverrides[monster.id])
        }
    }

    private func filteredDemoLibraryItems() -> [InsightLibraryCardDTO] {
        Self.demoInsightLibrarySeed().compactMap { seed in
            guard !insightLibraryHiddenIds.contains(seed.id) else { return nil }
            return Self.applyInsightLibraryOverride(seed, insightLibraryOverrides[seed.id])
        }
    }

    /// 「卡牌详情」全屏页：旧/新信念来自 `cognition_card`，缺省时用卡牌字段合理补全。
    func insightLibraryDetailContext(for card: InsightLibraryCardDTO) -> InsightLibraryDetailContext {
        Self.buildInsightLibraryDetailContext(card: card, monsters: tamingMonsters)
    }

    /// 仅允许「快速转念」生成的祝福卡进入左右栏详情。
    func canOpenBlessingCardDetail(for card: InsightLibraryCardDTO) -> Bool {
        let cid = card.id.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let monster = tamingMonsters.first(where: { $0.id == cid }) else {
            // demo 种子仍保持不可进详情；其余真实卡牌允许打开，避免因映射漂移误拦截。
            return !cid.hasPrefix("demo-")
        }
        if monster.emoji == "⚡" { return true }
        if monster.currentStageLabel.contains("转念") { return true }
        if monster.statusLine.contains("快速战报") { return true }
        // 兜底：即使后续状态文案被其它流程覆盖，只要已有有效卡牌数据，也可进入详情。
        let cardInsight = monster.strategicBlueprint?.cognitionCard
        if cardInsight != nil { return true }
        if !monster.sopSteps.isEmpty { return true }
        return true
    }

    private static func buildInsightLibraryDetailContext(card: InsightLibraryCardDTO, monsters: [InsightTamingMonster]) -> InsightLibraryDetailContext {
        let monster = monsters.first(where: { $0.id == card.id })
        let wisdom = monster?.strategicBlueprint?.cognitionCard
        // 大名称统一用烦恼名称
        let headline: String = {
            let src = card.source.trimmingCharacters(in: .whitespacesAndNewlines)
            if !src.isEmpty { return src }
            let liveMonsterName = monster?.name.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return liveMonsterName.isEmpty ? "当前烦恼" : liveMonsterName
        }()
        let tagline: String = {
            let t = card.title.trimmingCharacters(in: .whitespacesAndNewlines)
            if !t.isEmpty { return t }
            return headlineFromInsight(card.insight)
        }()
        let datePart = card.date.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? insightLibraryFormattedDate(offset: 0) : card.date
        let sourceSubtitle = tagline.isEmpty ? "\(datePart) 驯服" : "\(tagline) · \(datePart) 驯服"

        let oldB = (wisdom?.oldBelief ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let newB = (wisdom?.newBelief ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let coreW = (wisdom?.insight ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

        let oldBelief = oldB.isEmpty ? defaultOldBelief(from: card, monster: monster, headline: headline) : oldB
        let newPerspective = newB.isEmpty ? defaultNewPerspective(from: card, monster: monster, headline: headline) : newB
        let coreInsight = coreW.isEmpty ? card.insight.trimmingCharacters(in: .whitespacesAndNewlines) : coreW

        let sopSteps = libraryDetailSOPLines(monster: monster, card: card)
        return InsightLibraryDetailContext(
            headline: headline,
            sourceSubtitle: sourceSubtitle,
            oldBelief: oldBelief,
            newPerspective: newPerspective,
            coreInsight: coreInsight,
            sopSteps: sopSteps
        )
    }

    private static func headlineFromInsight(_ insight: String) -> String {
        let t = insight.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return "认知卡牌" }
        let first = t.split(separator: "。", omittingEmptySubsequences: true).first.map(String.init)
            ?? t.split(separator: "\n", omittingEmptySubsequences: true).first.map(String.init) ?? t
        return first.count > 42 ? String(first.prefix(42)) + "…" : first
    }

    private static func defaultOldBelief(
        from card: InsightLibraryCardDTO,
        monster: InsightTamingMonster?,
        headline: String
    ) -> String {
        let trouble = headline.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "当前烦恼" : headline.trimmingCharacters(in: .whitespacesAndNewlines)
        let f = card.formula.trimmingCharacters(in: .whitespacesAndNewlines)
        if let left = f.split(separator: "→", omittingEmptySubsequences: true).first?.trimmingCharacters(in: .whitespacesAndNewlines),
           !left.isEmpty {
            return "面对「\(trouble)」，我总觉得：\(left)"
        }
        if let firstStep = monster?.sopSteps.first?.content.trimmingCharacters(in: .whitespacesAndNewlines),
           !firstStep.isEmpty {
            return "一想到「\(trouble)」，我就会卡在「\(firstStep)」，担心自己做不好。"
        }
        return "一想到「\(trouble)」，我就会怀疑自己做不好。"
    }

    private static func defaultNewPerspective(
        from card: InsightLibraryCardDTO,
        monster: InsightTamingMonster?,
        headline: String
    ) -> String {
        let trouble = headline.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "当前烦恼" : headline.trimmingCharacters(in: .whitespacesAndNewlines)
        let i = card.insight.trimmingCharacters(in: .whitespacesAndNewlines)
        let f = card.formula.trimmingCharacters(in: .whitespacesAndNewlines)
        let formulaParts = f.split(separator: "→", omittingEmptySubsequences: true).map {
            $0.trimmingCharacters(in: .whitespacesAndNewlines)
        }.filter { !$0.isEmpty }
        if formulaParts.count >= 2 {
            return "面对「\(trouble)」，先做「\(formulaParts[0])」，再推进到「\(formulaParts[1])」。"
        }
        if let firstStep = monster?.sopSteps.first?.content.trimmingCharacters(in: .whitespacesAndNewlines),
           !firstStep.isEmpty {
            return "面对「\(trouble)」，先把「\(firstStep)」做完，再决定下一步。"
        }
        if !i.isEmpty {
            let line = i.split(separator: "\n", omittingEmptySubsequences: true).first.map(String.init) ?? i
            return line
        }
        return "面对「\(trouble)」，先完成第一步，再迭代优化。"
    }

    private static func libraryDetailSOPLines(monster: InsightTamingMonster?, card: InsightLibraryCardDTO) -> [String] {
        if let m = monster, !m.sopSteps.isEmpty {
            return Array(m.sopSteps.prefix(8)).map { librarySOPLineDisplay($0.content) }
        }
        let parts = card.formula.split(separator: "→").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        if parts.count >= 2 {
            let mins = [2, 10, 5]
            return parts.prefix(3).enumerated().map { i, s in
                let mm = i < mins.count ? mins[i] : 8
                let body = s.count > 36 ? String(s.prefix(36)) + "…" : s
                return "\(body)（\(mm)分钟）"
            }
        }
        return [
            "写下当前最想回答的一个核心问题（2分钟）",
            "只做三行粗糙草稿，先不润色（10分钟）",
            "回看一遍，只改最不满意的一处（5分钟）",
        ]
    }

    private static func librarySOPLineDisplay(_ content: String) -> String {
        let t = content.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.count <= 40 { return t }
        return String(t.prefix(38)) + "…"
    }

    private func loadInsightLibraryPersistence() {
        if let data = UserDefaults.standard.data(forKey: Self.insightLibraryOverridesKey),
           let dict = try? JSONDecoder().decode([String: InsightLibraryCardOverride].self, from: data) {
            insightLibraryOverrides = dict
        }
        if let data = UserDefaults.standard.data(forKey: Self.insightLibraryCustomCategoriesKey),
           let arr = try? JSONDecoder().decode([String].self, from: data) {
            insightLibraryCustomCategories = arr
        }
        if let data = UserDefaults.standard.data(forKey: Self.insightLibraryHiddenIdsKey),
           let arr = try? JSONDecoder().decode([String].self, from: data) {
            insightLibraryHiddenIds = Set(arr)
        }
    }

    private func saveInsightLibraryPersistence() {
        if let data = try? JSONEncoder().encode(insightLibraryOverrides) {
            UserDefaults.standard.set(data, forKey: Self.insightLibraryOverridesKey)
        }
        if let data = try? JSONEncoder().encode(insightLibraryCustomCategories) {
            UserDefaults.standard.set(data, forKey: Self.insightLibraryCustomCategoriesKey)
        }
        if let data = try? JSONEncoder().encode(Array(insightLibraryHiddenIds)) {
            UserDefaults.standard.set(data, forKey: Self.insightLibraryHiddenIdsKey)
        }
    }

    private static func insightLibraryFormattedDate(offset: Int) -> String {
        let d = Calendar.current.date(byAdding: .day, value: -(offset * 3), to: Date()) ?? Date()
        let f = DateFormatter()
        f.dateFormat = "yyyy.MM.dd"
        return f.string(from: d)
    }

    private static func inferLibraryTag(name: String, blueprintCategory: String?) -> String {
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let bc = blueprintCategory?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !bc.isEmpty { return String(bc.prefix(16)) }
        if n.contains("编程") || n.contains("程序") || n.contains("代码") { return "学业" }
        if n.contains("社交") || n.contains("人际") || n.contains("发言") || (n.contains("沟通") && !n.contains("职场")) { return "人际关系" }
        if n.contains("薪") || n.contains("加薪") || n.contains("谈判") || n.contains("跳槽") || n.contains("面试") || n.contains("简历")
            || n.contains("晋升") || n.contains("述职") || n.contains("okr") || n.contains("OKR") || n.contains("提薪") {
            return "职场沟通"
        }
        if n.contains("职") || n.contains("工作") { return "事业" }
        if n.contains("情绪") || n.contains("焦虑") || n.contains("内耗") || n.contains("低落") || n.contains("压力") {
            return "情绪"
        }
        return "其他"
    }

    private static func buildLibraryCard(from monster: InsightTamingMonster, index: Int) -> InsightLibraryCardDTO {
        let rawFirstStep = monster.sopSteps.first?.content.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let lineFull: String = {
            if !rawFirstStep.isEmpty { return rawFirstStep }
            let n = monster.name
            if n.contains("薪") || n.contains("加薪") || n.contains("谈判") || n.contains("提薪") {
                return "写出 3 条贡献证据 → 再谈筹码"
            }
            return "先看见事实，再推进一小步。"
        }()
        let thoughtFull = monster.strategicBlueprint?.cognitionCard?.insight.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let dynamicFallback = {
            let nm = monster.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "当前烦恼" : monster.name.trimmingCharacters(in: .whitespacesAndNewlines)
            let first = monster.sopSteps.first?.content.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !first.isEmpty {
                return "围绕「\(nm)」，先完成「\(first)」，再推进下一步。"
            }
            return "围绕「\(nm)」，先完成第一步，再迭代优化。"
        }()
        let thought = thoughtFull.isEmpty ? dynamicFallback : thoughtFull
        let firstLine = thought.split(separator: "\n", omittingEmptySubsequences: true).first.map(String.init) ?? thought
        let titlePreview = firstLine.count > 22 ? String(firstLine.prefix(22)) + "…" : firstLine
        let source = monster.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "当前烦恼" : monster.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let tag = inferLibraryTag(name: monster.name, blueprintCategory: monster.strategicBlueprint?.category)
        return InsightLibraryCardDTO(
            id: monster.id,
            title: titlePreview,
            source: source,
            date: insightLibraryFormattedDate(offset: index),
            formula: lineFull,
            insight: thought,
            tag: tag
        )
    }

    private static func applyInsightLibraryOverride(_ base: InsightLibraryCardDTO, _ o: InsightLibraryCardOverride?) -> InsightLibraryCardDTO {
        guard let o else { return base }
        var c = base
        if let v = o.category?.trimmingCharacters(in: .whitespacesAndNewlines), !v.isEmpty { c.tag = v }
        if let v = o.title?.trimmingCharacters(in: .whitespacesAndNewlines), !v.isEmpty { c.title = v }
        if let v = o.formula?.trimmingCharacters(in: .whitespacesAndNewlines), !v.isEmpty { c.formula = v }
        if let v = o.insight?.trimmingCharacters(in: .whitespacesAndNewlines), !v.isEmpty { c.insight = v }
        if let v = o.source?.trimmingCharacters(in: .whitespacesAndNewlines), !v.isEmpty { c.source = v }
        if let v = o.date?.trimmingCharacters(in: .whitespacesAndNewlines), !v.isEmpty { c.date = v }
        return c
    }

    private static func demoInsightLibrarySeed() -> [InsightLibraryCardDTO] {
        [
            InsightLibraryCardDTO(
                id: "demo-1",
                title: "先贡献，再谈价值",
                source: "提薪谈判卡点",
                date: insightLibraryFormattedDate(offset: 2),
                formula: "写出 3 条贡献证据 → 再谈筹码",
                insight: "你怕的不是提加薪，而是担心自己不够格。先从一次小范围对齐预期开始：用数据说明贡献区间，再问对方反馈与预算节奏。",
                tag: "职场沟通"
            ),
            InsightLibraryCardDTO(
                id: "demo-2",
                title: "先命名情绪，再决定行动",
                source: "容易情绪内耗",
                date: insightLibraryFormattedDate(offset: 5),
                formula: "识别情绪 → 拉开距离 → 选择动作",
                insight: "情绪只是信号，不是命令。写下来：此刻情绪叫什么？身体哪里紧？把注意力放回「下一秒最小动作」，而不是反复审判自己。",
                tag: "情绪"
            ),
        ]
    }

    // MARK: - Persistence

    private func loadMonstersIfNeeded() {
        if UserDefaults.standard.bool(forKey: Self.rosterSeededKey) {
            if let data = UserDefaults.standard.data(forKey: Self.monstersKey),
               let decoded = try? JSONDecoder().decode([InsightTamingMonster].self, from: data)
            {
                tamingMonsters = decoded
            } else {
                tamingMonsters = InsightTamingMonster.defaultRoster()
                saveMonsters()
            }
        } else {
            tamingMonsters = InsightTamingMonster.defaultRoster()
            UserDefaults.standard.set(true, forKey: Self.rosterSeededKey)
            saveMonsters()
        }
    }

    private func loadProcessLogsIfNeeded() {
        guard let data = UserDefaults.standard.data(forKey: Self.processLogsKey),
              let decoded = try? JSONDecoder().decode([String: [InsightProcessLogEntry]].self, from: data)
        else {
            processLogsByMonster = [:]
            return
        }
        processLogsByMonster = decoded
    }

    private func saveMonsters() {
        if let data = try? JSONEncoder().encode(tamingMonsters) {
            UserDefaults.standard.set(data, forKey: Self.monstersKey)
        }
        NotificationCenter.default.post(name: .insightTamingMonstersDidPersist, object: nil)
    }

    /// 对外语义：聊天写回烦恼后立刻持久化。
    func saveToDisk() {
        saveMonsters()
        persistCognitionPack()
    }

    private func saveProcessLogs() {
        if let data = try? JSONEncoder().encode(processLogsByMonster) {
            UserDefaults.standard.set(data, forKey: Self.processLogsKey)
        }
    }

    private func loadPersistedCognitionPackForCurrentThread() {
        let key = Self.cognitionChatPackStorageKey(threadId: chatThreadId)
        guard let data = UserDefaults.standard.data(forKey: key),
              let pack = try? JSONDecoder().decode(CognitionChatPackDTO.self, from: data)
        else {
            if chatThreadId != "main",
               let idx = chatHistoryTargetMonsterIndex(),
               !tamingMonsters[idx].chatHistory.isEmpty
            {
                messages = tamingMonsters[idx].chatHistory.map {
                    CognitionChatMessage(
                        id: $0.id,
                        role: $0.role == "user" ? .user : .assistant,
                        text: $0.text,
                        imageBase64JPEG: $0.imageBase64JPEG
                    )
                }
            } else {
                messages = []
            }
            lastBattleCard = nil
            fiveStageProtocolActive = false
            conversationStage = .survey
            pendingFiveStageSOP = nil
            pendingBreakdownTitle = ""
            pendingBreakdownSteps = []
            pendingStrategicBlueprint = nil
            awaitingSOPCommitConfirmation = false
            pendingBreakdownTargetMonsterId = nil
            return
        }
        if chatThreadId != "main",
           let idx = chatHistoryTargetMonsterIndex(),
           !tamingMonsters[idx].chatHistory.isEmpty
        {
            messages = tamingMonsters[idx].chatHistory.map {
                CognitionChatMessage(
                    id: $0.id,
                    role: $0.role == "user" ? .user : .assistant,
                    text: $0.text,
                    imageBase64JPEG: $0.imageBase64JPEG
                )
            }
        } else {
            messages = pack.messages.map { row in
                CognitionChatMessage(
                    id: row.id,
                    role: row.role == "user" ? .user : .assistant,
                    text: row.text,
                    imageBase64JPEG: row.imageBase64
                )
            }
        }
        fiveStageProtocolActive = pack.fiveStageActive ?? false
        if let raw = pack.conversationStageRaw?.trimmingCharacters(in: .whitespacesAndNewlines),
           let st = CognitionConversationStage.parse(raw)
        {
            conversationStage = st
        } else {
            conversationStage = .survey
        }
        if let js = pack.pendingFiveStageSOPJSON?.trimmingCharacters(in: .whitespacesAndNewlines), !js.isEmpty,
           let d = js.data(using: .utf8),
           let sop = try? JSONDecoder().decode(CognitionFiveStageExportPayload.self, from: d)
        {
            pendingFiveStageSOP = sop
        } else {
            pendingFiveStageSOP = nil
        }
        awaitingSOPCommitConfirmation = pack.awaitingSOPCommitConfirmation ?? false
        pendingBreakdownTitle = pack.pendingBreakdownTitle ?? ""
        pendingBreakdownSteps = pack.pendingBreakdownSteps ?? []
        pendingBreakdownTargetMonsterId = pack.pendingBreakdownTargetMonsterId
        pendingStrategicBlueprint = pack.pendingStrategicBlueprint
        if let s = pack.solutionCard {
            lastBattleCard = .solution(s)
        } else if let a = pack.ambientCard {
            lastBattleCard = .ambient(a)
        } else if let q = pack.quickCard {
            lastBattleCard = .quick(q)
        } else if let d = pack.deepCard {
            lastBattleCard = .deep(d)
        } else {
            lastBattleCard = nil
        }
    }

    private func persistCognitionPack() {
        let key = Self.cognitionChatPackStorageKey(threadId: chatThreadId)
        let rows = messages.map {
            CognitionChatRowDTO(
                id: $0.id,
                role: $0.role == .user ? "user" : "assistant",
                text: $0.text,
                imageBase64: $0.imageBase64JPEG
            )
        }
        var q: CognitionQuickCardPayload?
        var d: CognitionDeepCardPayload?
        var s: CognitionSolutionCardPayload?
        var a: CognitionAmbientCardPayload?
        switch lastBattleCard {
        case .quick(let x): q = x
        case .deep(let y): d = y
        case .solution(let sol): s = sol
        case .ambient(let amb): a = amb
        case .none: break
        }
        let sopJSON: String? = {
            guard let p = pendingFiveStageSOP,
                  let data = try? JSONEncoder().encode(p),
                  let s = String(data: data, encoding: .utf8) else { return nil }
            return s
        }()
        let pack = CognitionChatPackDTO(
            messages: rows,
            quickCard: q,
            deepCard: d,
            solutionCard: s,
            ambientCard: a,
            awaitingSOPCommitConfirmation: awaitingSOPCommitConfirmation ? true : nil,
            fiveStageActive: fiveStageProtocolActive ? true : nil,
            conversationStageRaw: fiveStageProtocolActive ? conversationStage.rawValue : nil,
            pendingFiveStageSOPJSON: sopJSON,
            pendingBreakdownTitle: pendingBreakdownTitle.isEmpty ? nil : pendingBreakdownTitle,
            pendingBreakdownSteps: pendingBreakdownSteps.isEmpty ? nil : pendingBreakdownSteps,
            pendingBreakdownTargetMonsterId: pendingBreakdownTargetMonsterId,
            pendingStrategicBlueprint: pendingStrategicBlueprint
        )
        if let data = try? JSONEncoder().encode(pack) {
            UserDefaults.standard.set(data, forKey: key)
        }
        syncChatHistoryToBoundMonsterAndSave()
    }

    private func chatHistoryTargetMonsterIndex() -> Int? {
        let targetId: String? = {
            if chatThreadId != "main" { return chatThreadId }
            let bound = ventSessionBoundMonsterId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return bound.isEmpty ? nil : bound
        }()
        guard let id = targetId?.trimmingCharacters(in: .whitespacesAndNewlines), !id.isEmpty else { return nil }
        return tamingMonsters.firstIndex(where: { $0.id == id })
    }

    private func syncChatHistoryToBoundMonsterAndSave() {
        guard let idx = chatHistoryTargetMonsterIndex() else { return }
        let rows = messages.map {
            InsightChatHistoryMessage(
                id: $0.id,
                role: $0.role == .user ? "user" : "assistant",
                text: $0.text,
                imageBase64JPEG: $0.imageBase64JPEG
            )
        }
        if rows.isEmpty {
            // 清空怪兽线程时，允许把该线程历史一并清空，避免“清空后旧对话回流”。
            if chatThreadId != "main", !tamingMonsters[idx].chatHistory.isEmpty {
                tamingMonsters[idx].chatHistory = []
                saveMonsters()
            }
            return
        }
        let existing = tamingMonsters[idx].chatHistory
        if existing.isEmpty {
            tamingMonsters[idx].chatHistory = rows
            saveMonsters()
            return
        }
        var seen = Set(existing.map(\.id))
        let appended = rows.filter { seen.insert($0.id).inserted }
        guard !appended.isEmpty else { return }
        tamingMonsters[idx].chatHistory.append(contentsOf: appended)
        saveMonsters()
    }

    // MARK: - Private

    private static func quickCardSummaryJSON(_ prev: CognitionQuickCardPayload) -> String {
        let o: [String: String] = [
            "troubleName": prev.troubleName,
            "oldBelief": prev.oldBelief,
            "newPerspective": prev.newPerspective,
            "oneLineInsight": prev.oneLineInsight,
            "actionName": prev.actionName,
        ]
        guard let d = try? JSONSerialization.data(withJSONObject: o, options: [.sortedKeys]),
              let s = String(data: d, encoding: .utf8) else { return "{}" }
        return s
    }

    private static func battleCardSummaryJSONForAlternate(_ card: CognitionBattleCard) -> String {
        let obj: Any
        switch card {
        case .quick(let q):
            return quickCardSummaryJSON(q)
        case .deep(let d):
            obj = [
                "kind": "deep",
                "troubleName": d.troubleName,
                "coreInsight": d.coreInsight,
                "solutions": d.solutions,
                "actionName": d.actionName,
            ]
        case .solution(let s):
            obj = [
                "kind": "solution",
                "problem": s.problem,
                "insight": s.insight,
                "paths": s.paths,
                "firstStep": s.firstStep,
                "solve_modules_count": s.solveModules.count,
                "milestones_count": s.milestonesTimeline.count,
            ]
        case .ambient(let a):
            obj = [
                "kind": "ambient",
                "mode": a.mode,
                "headline": a.headline,
                "body": a.body,
            ]
        }
        guard JSONSerialization.isValidJSONObject(obj),
              let d = try? JSONSerialization.data(withJSONObject: obj, options: [.sortedKeys]),
              let str = String(data: d, encoding: .utf8) else { return "{}" }
        return str
    }

    private func appendMonsterFromBattleCard(_ card: CognitionBattleCard) {
        switch card {
        case .quick(let q):
            let name = q.actionName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "快速转念" : q.actionName
            let tn = q.troubleName.trimmingCharacters(in: .whitespacesAndNewlines)
            let steps: [String] = [
                "围绕「\(tn.isEmpty ? name : tn)」写下此刻最卡的一个事实（30 字内）",
                "把新视角压缩成一句可贴桌面的提醒：\(String(q.newPerspective.prefix(48)))\(q.newPerspective.count > 48 ? "…" : "")",
                "设 5 分钟闹钟，完成一个极小行动并打钩",
            ]
            appendMonster(name: name, emoji: "⚡", steps: steps, stage: "转念 · 第一步", status: "状态： ⚡ 快速战报已立案")
        case .deep(let d):
            let name = d.actionName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? d.troubleName : d.actionName
            let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "深度方案" : name
            var steps = d.solutions.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
            while steps.count < 2 {
                steps.append("本周只选方案里的一件事，写出第一步最小动作")
            }
            let third = "对照战报里的洞察，写下你最不敢面对的一个假设并标出「事实/猜测」"
            let all = Array((steps + [third]).prefix(5))
            appendMonster(name: cleanName, emoji: "📊", steps: Array(all.prefix(3)), stage: "深度 · 第一步", status: "状态： 📊 五步战报已立案")
        case .solution(let s):
            let title = s.problem.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "解决方案" : s.problem
            let bp = Self.strategicBlueprintFromSolutionCard(s)
            let flat = CognitionLifeArchitectSupport.sopStepStrings(from: bp)
            var stepsOut = flat
            if stepsOut.isEmpty {
                var legacy = s.paths.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
                let fs = s.firstStep.trimmingCharacters(in: .whitespacesAndNewlines)
                if !fs.isEmpty { legacy.append("立刻第一步：\(fs)") }
                while legacy.count < 2 {
                    legacy.append("对照 insight 写下你选定的路径与理由（各一句）")
                }
                stepsOut = legacy
            }
            appendMonster(
                name: title,
                emoji: "🛠️",
                steps: stepsOut,
                stage: "并行模块 · 起步",
                status: "状态： 🛠️ 方案战报已立案",
                strategicBlueprint: bp
            )
        case .ambient(let amb):
            let label = Self.ambientModeLabel(amb.mode)
            let name = "\(label)：\(String(amb.headline.prefix(12)))\(amb.headline.count > 12 ? "…" : "")"
            var steps: [String] = [String(amb.body.prefix(120)) + (amb.body.count > 120 ? "…" : "")]
            for e in amb.extras.prefix(2) where !e.isEmpty {
                steps.append(e)
            }
            appendMonster(name: name, emoji: "📌", steps: Array(steps.prefix(3)), stage: "记录 · 战报", status: "状态： 📌 已同步主页")
        }
    }

    private static func ambientModeLabel(_ mode: String) -> String {
        switch mode.lowercased() {
        case "info": return "信息"
        case "companion": return "陪伴"
        case "witness": return "见证"
        case "lifeline": return "生命线"
        case "compass": return "指南针"
        default: return "战报"
        }
    }

    @discardableResult
    private func appendMonster(
        name: String,
        emoji: String,
        steps: [String],
        stage: String,
        status: String,
        strategicBlueprint: CognitionStrategicBlueprintPayload? = nil
    ) -> String {
        let id = UUID().uuidString
        let new = InsightTamingMonster(
            id: id,
            emoji: emoji,
            name: name,
            progress: 0.1,
            currentStageLabel: stage,
            statusLine: status,
            isPendingCase: false,
            sopSteps: Array(steps.prefix(48)).map { SOPStep(content: $0, estimatedMinutes: 5, status: .todo) },
            strategicBlueprint: strategicBlueprint,
            versionHistory: Self.bootstrapVersionHistory(from: strategicBlueprint),
            moduleProofTokens: [:],
            chatHistory: messages.map {
                InsightChatHistoryMessage(
                    id: $0.id,
                    role: $0.role == .user ? "user" : "assistant",
                    text: $0.text,
                    imageBase64JPEG: $0.imageBase64JPEG
                )
            }
        )
        tamingMonsters.append(new)
        saveMonsters()
        return id
    }

    private static func isSyntheticUserMessage(_ text: String) -> Bool {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.hasPrefix("（我点击了") { return true }
        if t.hasPrefix("（我刚用语音") { return true }
        if t.hasPrefix("（系统：") { return true }
        let compact = t.replacingOccurrences(of: " ", with: "")
        if compact == "一键转换SOP" || t == "生成解决方案" { return true }
        if t == "深度方案" { return true }
        return false
    }

    private func continueConversationAfterUserTurn() async {
        isBusy = true
        lastError = nil
        defer { isBusy = false }
        if fiveStageProtocolActive {
            var system = Self.coachSystemPrompt + "\n\n" + CognitionFiveStageSupport.drivingAddon(currentStage: conversationStage)
            if let lastU = messages.last(where: { $0.role == .user })?.text,
               CognitionFiveStageSupport.heuristicEmotionEscalation(lastU)
            {
                system += "\n\n【系统标记】emotion_escalation：本轮必须先情绪承接；尾标必须 emotion_hold=true 且 advance=false。"
            }
            let raw = await Self.completeAssistant(
                system: system,
                history: messages,
                fiveStageActive: true,
                clientStage: conversationStage
            )
            applyParsedAssistantReply(raw)
            return
        }
        var system = Self.coachSystemPrompt
        if let sig = pendingVersionUpdateSignal {
            system += "\n\n【系统信号】version_update=true"
            system += "\ntrouble_name=\(sig.troubleName)"
            system += "\ntrigger=\(sig.trigger)"
            system += "\nreason=\(sig.reason)"
            system += "\n要求：若进入战略路径，必须输出 project_version>=v1.1，明确上一版脚手架缺陷点，并给出更新后的专家级排雷提问。"
            pendingVersionUpdateSignal = nil
        }
        let seededExpert = Self.resolveSpecialistSeed(from: messages, fallbackTitle: Self.extractConfirmedTroubleName(from: messages) ?? "")
        if !seededExpert.specialist.isEmpty {
            system += "\n\n" + seededExpert.promptAddon
        }
        let rawReply = await Self.completeAssistant(
            system: system,
            history: messages
        )
        let peeled = CognitionLifeArchitectSupport.peelCoachResult(from: rawReply)
        let visible = peeled.visible.trimmingCharacters(in: .whitespacesAndNewlines)
        let body =
            visible.isEmpty
            ? "我在听。补一句此刻最卡的一个事实（何时何地谁）。"
            : visible
        messages.append(CognitionChatMessage(role: .assistant, text: body))
        handleLifeArchitectEnvelope(peeled.envelope)
        persistCognitionPack()
    }

    private static func resolveSpecialistSeed(from messages: [CognitionChatMessage], fallbackTitle: String) -> (specialist: String, promptAddon: String) {
        let corpus = (messages.map(\.text).joined(separator: "\n") + "\n" + fallbackTitle).lowercased()
        for row in specialistLibrary where row.keywords.contains(where: { corpus.contains($0.lowercased()) }) {
            let s = row.specialist
            return (
                s,
                """
                【领域专家挂载】用户议题与此库匹配：**\(s)**。
                你必须以该行当**十年级以上交付经验**的语气写模块；solve_modules 的 module_name **必须能看出属于该行当**的子系统（不许三句通用模版）。
                `summoned_expert`/`active_specialist` 必须使用「\(s)」或在其基础上更具体的头衔。
                """
            )
        }
        let fallback = "跨领域硬仗项目总监"
        return (
            fallback,
            """
            【领域专家挂载】未命中细分库：**\(fallback)**。
            请先根据对话内容自定一个≤10字的领域标签，再自定更具体的行当老兵头衔；
            solve_modules **必须自拟 3～4 个子系统名**，与用户烦恼强相关，禁止使用「诊断对齐/最小行动/复盘迭代」等通用壳。
            """
        )
    }

    private static func bootstrapVersionHistory(from blueprint: CognitionStrategicBlueprintPayload?) -> TroubleVersionHistory {
        guard blueprint != nil else { return .empty }
        let version = (blueprint?.projectVersion ?? "v1.0").trimmingCharacters(in: .whitespacesAndNewlines)
        let v = version.isEmpty ? "v1.0" : version
        let first = TroubleVersionRevision(
            id: UUID().uuidString,
            version: v,
            trigger: "scaffold_generated",
            reason: "首次立案脚手架。",
            createdAt: Date().timeIntervalSince1970
        )
        return TroubleVersionHistory(currentVersion: v, revisions: [first])
    }

    private func applyVersionRevision(
        toMonsterId monsterId: String,
        strategicBlueprint: CognitionStrategicBlueprintPayload?,
        trigger: String,
        reason: String
    ) {
        guard let idx = tamingMonsters.firstIndex(where: { $0.id == monsterId }) else { return }
        var history = tamingMonsters[idx].versionHistory
        let nextVersion = (strategicBlueprint?.projectVersion ?? history.currentVersion).trimmingCharacters(in: .whitespacesAndNewlines)
        let resolved = nextVersion.isEmpty ? "v1.0" : nextVersion
        history.currentVersion = resolved
        history.revisions.append(
            TroubleVersionRevision(
                id: UUID().uuidString,
                version: resolved,
                trigger: trigger,
                reason: reason,
                createdAt: Date().timeIntervalSince1970
            )
        )
        tamingMonsters[idx].versionHistory = history
        saveMonsters()
    }

    /// 全能诊断分流：战术弹层 vs 跳转战略调整 SOP。
    private func handleLifeArchitectEnvelope(_ envelope: CognitionAIResultEnvelope?) {
        guard let envelope else { return }
        navigateToStrategicAdjustMonsterId = nil
        switch envelope.flowType {
        case .conversationOnly:
            break
        case .tacticalBreakout:
            guard let src = envelope.tacticalBreakout else {
                tacticalBreakoutPresentation = nil
                break
            }
            let trimmedSummary = src.troubleSummary.trimmingCharacters(in: .whitespacesAndNewlines)
            let trouble =
                trimmedSummary.isEmpty
                ? (Self.extractConfirmedTroubleName(from: messages)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "当前卡点")
                : trimmedSummary
            let tasks = Self.normalizedTacticalMicroTasks(src.microTasks)
            let tac = CognitionTacticalBreakoutPayload(
                troubleSummary: trouble,
                oldBelief: src.oldBelief.trimmingCharacters(in: .whitespacesAndNewlines),
                newBelief: src.newBelief.trimmingCharacters(in: .whitespacesAndNewlines),
                insight: src.insight.trimmingCharacters(in: .whitespacesAndNewlines),
                microTasks: tasks
            )
            let insightLine = tac.insight.isEmpty ? "卡住常来自误判，先试最小一步验证。" : tac.insight
            lastBattleCard = .quick(
                CognitionQuickCardPayload(
                    troubleName: trouble,
                    oldBelief: tac.oldBelief.isEmpty ? "（复述你的旧念头）" : tac.oldBelief,
                    newPerspective: tac.newBelief.isEmpty ? insightLine : tac.newBelief,
                    oneLineInsight: insightLine,
                    actionName: "战术微闭环"
                )
            )
            tacticalBreakoutPresentation = tac
        case .strategicExpedition:
            tacticalBreakoutPresentation = nil
            guard let bpRaw = envelope.strategicBlueprint else { return }
            let steps = CognitionLifeArchitectSupport.sopStepStrings(from: bpRaw)
            guard !steps.isEmpty else { return }
            let title =
                bpRaw.mainGoal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? (Self.extractConfirmedTroubleName(from: messages) ?? "战略目标")
                : bpRaw.mainGoal.trimmingCharacters(in: .whitespacesAndNewlines)

            let targetId: String
            let thread = chatThreadId.trimmingCharacters(in: .whitespacesAndNewlines)
            if thread != "main", tamingMonsters.contains(where: { $0.id == thread }) {
                targetId = thread
                if let idx = tamingMonsters.firstIndex(where: { $0.id == thread }) {
                    tamingMonsters[idx].name = String(title.prefix(24))
                }
                _ = replaceMonsterSOPSteps(monsterId: targetId, steps: steps, append: false, strategicBlueprint: bpRaw)
                applyVersionRevision(
                    toMonsterId: targetId,
                    strategicBlueprint: bpRaw,
                    trigger: "strategic_routing",
                    reason: "聊天分流进入战略远征并同步新蓝图。"
                )
            } else if let bind = resolvedMonsterIdForPendingSOPBinding(),
                      tamingMonsters.contains(where: { $0.id == bind })
            {
                targetId = bind
                if let idx = tamingMonsters.firstIndex(where: { $0.id == bind }) {
                    tamingMonsters[idx].name = String(title.prefix(24))
                }
                _ = replaceMonsterSOPSteps(monsterId: targetId, steps: steps, append: false, strategicBlueprint: bpRaw)
                applyVersionRevision(
                    toMonsterId: targetId,
                    strategicBlueprint: bpRaw,
                    trigger: "strategic_routing",
                    reason: "绑定烦恼进入战略远征并同步新蓝图。"
                )
            } else {
                targetId = appendMonster(
                    name: String(title.prefix(24)),
                    emoji: "🎯",
                    steps: steps,
                    stage: "并行模块 · 远征",
                    status: "状态： 🎯 战略蓝图已同步",
                    strategicBlueprint: bpRaw
                )
            }
            navigateToStrategicAdjustMonsterId = targetId
        }
    }

    private static func normalizedTacticalMicroTasks(_ raw: [String]) -> [String] {
        let cleaned = raw.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .map { String($0.prefix(24)) }
        var out = Array(cleaned.prefix(3))
        let pads = ["写下此刻最小一步", "设 5 分钟闹钟执行", "复盘一句新念头"]
        var i = 0
        while out.count < 3, i < pads.count {
            out.append(pads[i])
            i += 1
        }
        return Array(out.prefix(3))
    }

    /// 将 JPEG 压到合适体积再 base64 发送。
    private static func prepareChatImageJPEGData(_ data: Data, maxLongSide: CGFloat = 1280) -> Data {
        guard let image = UIImage(data: data) else { return data }
        let w = image.size.width * image.scale
        let h = image.size.height * image.scale
        let long = max(w, h)
        guard long > maxLongSide else {
            return image.jpegData(compressionQuality: 0.72) ?? data
        }
        let scale = maxLongSide / long
        let newW = w * scale
        let newH = h * scale
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: newW, height: newH), format: format)
        let img2 = renderer.image { _ in
            image.draw(in: CGRect(x: 0, y: 0, width: newW, height: newH))
        }
        return img2.jpegData(compressionQuality: 0.72) ?? data
    }

    private static func openAIMessagesContainImage(_ msgs: [[String: Any]]) -> Bool {
        for m in msgs {
            guard let parts = m["content"] as? [[String: Any]] else { continue }
            for p in parts where (p["type"] as? String) == "image_url" { return true }
        }
        return false
    }

    private static func buildOpenAIStyleMessages(system: String, history: [CognitionChatMessage]) -> [[String: Any]] {
        var arr: [[String: Any]] = [["role": "system", "content": system]]
        for m in history {
            if m.role == .assistant {
                arr.append(["role": "assistant", "content": m.text])
            } else {
                let img = m.imageBase64JPEG?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                if !img.isEmpty {
                    var parts: [[String: Any]] = []
                    let t = m.text.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !t.isEmpty {
                        parts.append(["type": "text", "text": t])
                    }
                    parts.append([
                        "type": "image_url",
                        "image_url": ["url": "data:image/jpeg;base64,\(img)"],
                    ])
                    arr.append(["role": "user", "content": parts])
                } else {
                    arr.append(["role": "user", "content": m.text])
                }
            }
        }
        return arr
    }

    private static func completeAssistant(
        system: String,
        history: [CognitionChatMessage],
        fiveStageActive: Bool = false,
        clientStage: CognitionConversationStage = .survey
    ) async -> String {
        let apiMsgs = buildOpenAIStyleMessages(system: system, history: history)
        let useCase: APIConfig.AIUseCase = clientStage == .survey ? .research : .general
        guard let apiKey = apiKey(useCase: useCase), !apiKey.isEmpty else {
            return localFallbackAssistant(
                history: history,
                fiveStageActive: fiveStageActive,
                clientStage: clientStage
            )
        }
        guard let data = try? await postChatJSON(messages: apiMsgs, useCase: useCase, temperature: 0.45),
              let text = decodeAssistantContent(from: data),
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else {
            return localFallbackAssistant(
                history: history,
                fiveStageActive: fiveStageActive,
                clientStage: clientStage
            )
        }
        return text
    }

    private static func localFallbackAssistant(
        history: [CognitionChatMessage],
        fiveStageActive: Bool = false,
        clientStage: CognitionConversationStage = .survey
    ) -> String {
        if fiveStageActive {
            let lastUser = history.last(where: { $0.role == .user })?.text ?? ""
            let emotion = CognitionFiveStageSupport.heuristicEmotionEscalation(lastUser)
            return CognitionFiveStageSupport.localAssistantLine(stage: clientStage, emotion: emotion)
        }
        let lastUser = history.last(where: { $0.role == .user })?.text ?? ""
        let userTurns = history.filter { $0.role == .user && !$0.text.contains("系统：") }
        let hasNameConfirmed = userTurns.contains { msg in
            let t = msg.text
            let confirmKeywords = [
                "确认", "就叫", "叫它", "这个名字", "就这个", "用这个", "可以", "行", "对", "是的", "没错",
            ]
            return confirmKeywords.contains(where: { t.contains($0) })
        }
        if !hasNameConfirmed, !userTurns.isEmpty {
            let trimmed = lastUser.trimmingCharacters(in: .whitespacesAndNewlines)
            let candidate: String
            if trimmed.count >= 2, trimmed.count <= 12 {
                candidate = trimmed
            } else if trimmed.contains("拖") || trimmed.contains("延") {
                candidate = "拖延卡点"
            } else if trimmed.contains("焦虑") || trimmed.contains("紧张") {
                candidate = "焦虑卡点"
            } else {
                candidate = "当前困扰"
            }
            return "我先和你对齐名称，再进入分析。我们把这件事先叫「\(candidate)」可以吗？\n如果你想更贴切，也可以在这三个里选一个：\n1) 当前困扰  2) 眼下卡点  3) \(candidate)"
        }
        if lastUser.contains("语音") {
            return "我听到了。这确实很重。先不急，我们慢慢拆开看。\n先回答我一个点：最让你胸口一紧的，是「开始」，还是「快要交差那一刻」？"
        }
        if let last = history.last(where: { $0.role == .user }),
           !(last.imageBase64JPEG?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "").isEmpty
        {
            let text = lastUser.trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty {
                return "我看到你发来的图，也看到你说「\(text)」。先沿着这件事推进：你现在最卡的是第一步怎么开始，还是做着做着会担心做错？"
            }
            return "我看到你发来的图了。你希望我先帮你做哪一类支持：落地下一步，还是先梳理你此刻最重的情绪？"
        }
        if lastUser.count < 8 {
            return "我在。用一句话说说：如果明天必须面对它，你最怕的具体画面是什么？"
        }

        let practicalKeywords = [
            "想学", "不会", "怎么做", "怎么开始", "步骤", "教程", "流程", "计划", "安排", "复习", "种植物", "养花", "选苗",
        ]
        let emotionalKeywords = [
            "害怕", "焦虑", "难受", "委屈", "崩溃", "自责", "内耗", "压抑", "不安", "想哭", "恐惧", "羞耻",
        ]

        let isPractical = practicalKeywords.contains { lastUser.contains($0) }
        let isEmotional = emotionalKeywords.contains { lastUser.contains($0) }

        if isPractical && !isEmotional {
            if lastUser.contains("种植物") || lastUser.contains("养花") {
                return "种植物是很有生命力的尝试。我们先把难度降到最低：先选一种最好养的（绿萝或薄荷），准备带排水孔的小盆和通用土，今天只完成“买齐材料”这一步。你更想养在室内窗边，还是阳台？"
            }
            return "我听见你的具体目标了。我们先不谈大道理，先拆成可执行的一步：你现在最缺的是方法、时间，还是有人带着你开始？我可以按你当前条件给你一版最小行动清单。"
        }

        if isEmotional {
            return "我听见你现在真的很不好受。先不急着解决全部问题，我们先钉住一个事实：刚刚那一刻最刺痛你的，是哪句话、哪个画面，还是你脑子里反复出现的那个结论？"
        }

        return "我听见了。先把事实和感受分开看会更清楚：这件事里已经确定发生了什么？你最担心它接下来会变成什么？"
    }

    private static func apiKey(useCase: APIConfig.AIUseCase = .general) -> String? {
        APIConfig.resolvedAPIKey(for: useCase)
    }

    private static func postChatJSON(
        messages: [[String: Any]],
        useCase: APIConfig.AIUseCase,
        temperature: Double
    ) async throws -> Data {
        let provider: APIConfig.AIProvider = switch useCase {
        case .general: .deepSeek
        case .research, .blueprint, .growthPath: .openAI
        }
        guard let apiKey = APIConfig.resolvedAPIKey(for: useCase), !apiKey.isEmpty else {
            throw APIConfig.AIHTTPError.missingAPIKey(provider: provider)
        }
        guard let url = URL(string: APIConfig.chatCompletionsURL(for: useCase)) else {
            throw URLError(.badURL)
        }
        let hasImg = openAIMessagesContainImage(messages)
        let body: [String: Any] = [
            "model": APIConfig.chatModel(for: useCase),
            "temperature": temperature,
            "messages": messages,
        ]
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        req.httpBody = try JSONSerialization.data(withJSONObject: body, options: [])
        req.timeoutInterval = hasImg ? 120 : 45
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await APIConfig.aiURLSession.data(for: req)
        } catch {
            throw APIConfig.AIHTTPError.transport(underlying: error, provider: provider)
        }
        guard let http = response as? HTTPURLResponse else {
            throw APIConfig.AIHTTPError.badStatus(code: -1, summary: nil, provider: provider)
        }
        guard (200 ..< 300).contains(http.statusCode) else {
            let summary = APIConfig.aiErrorSummary(from: data)
            throw APIConfig.AIHTTPError.badStatus(code: http.statusCode, summary: summary, provider: provider)
        }
        return data
    }

    private struct ChatResponse: Codable {
        struct Choice: Codable {
            struct Message: Codable { let role: String; let content: String }
            let message: Message
        }
        let choices: [Choice]
    }

    private static func decodeAssistantContent(from data: Data) -> String? {
        guard let chat = try? JSONDecoder().decode(ChatResponse.self, from: data) else { return nil }
        return chat.choices.first?.message.content
    }

    private static func stripMarkdownFence(_ text: String) -> String {
        var s = text.trimmingCharacters(in: .whitespacesAndNewlines)
        // 无论 fence 在文字中间还是开头，全部移除
        s = s.replacingOccurrences(of: "```json", with: "", options: .caseInsensitive)
        s = s.replacingOccurrences(of: "```", with: "")
        return s.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func jsonSubstring(from text: String) -> String {
        let s = stripMarkdownFence(text)
        guard let start = s.firstIndex(of: "{"),
              let end = s.lastIndex(of: "}")
        else { return s }
        return String(s[start ... end])
    }

    /// 取第一个花括号配平的 JSON 片段，避免「首 { 与末 }」把两段 JSON 或非法内容拼在一起导致解码失败。
    private static func firstBalancedJSONObject(from text: String) -> String? {
        let s = stripMarkdownFence(text)
        guard let start = s.firstIndex(of: "{") else { return nil }
        var depth = 0
        var i = start
        while i < s.endIndex {
            let ch = s[i]
            if ch == "{" { depth += 1 }
            else if ch == "}" {
                depth -= 1
                if depth == 0 {
                    return String(s[start ... i])
                }
            }
            i = s.index(after: i)
        }
        return nil
    }

    /// 从助手原文中提取「1. xxx / 1、xxx / 1）xxx」等编号行（中英标点）。
    private static func extractNumberedSteps(from text: String) -> [String] {
        var out: [String] = []
        for line in text.components(separatedBy: .newlines) {
            let t = line.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !t.isEmpty else { continue }
            if let r = t.range(of: #"^\d+\s*[\.、．\)]\s*"#, options: .regularExpression) {
                let body = String(t[r.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
                if body.count >= 2 { out.append(body) }
            }
        }
        return out
    }

    /// API 未返回合法 JSON 时，用对话上下文生成可执行的兜底步骤，避免用户看到「解析失败」。
    private static func fallbackBreakdownSteps(from messages: [CognitionChatMessage], anchorTrouble troubleRaw: String) -> [String] {
        let userTexts = messages
            .filter { m in
                guard m.role == .user else { return false }
                let t = m.text.trimmingCharacters(in: .whitespacesAndNewlines)
                let compact = t.replacingOccurrences(of: " ", with: "")
                if compact == "一键转换SOP" || t == "生成解决方案" || t.contains("（系统：请求") { return false }
                return !isSyntheticUserMessage(t)
            }
            .map { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let tail = userTexts.suffix(2)
        let core = troubleRaw.trimmingCharacters(in: .whitespacesAndNewlines)
        let trouble = core.isEmpty ? "这件事" : "「\(core)」"
        var steps: [String] = []
        steps.append("用10分钟写下：\(trouble)最近一次出现的具体情境（何时、何地、你已尝试过的动作、卡点一句）")
        if let a = tail.first {
            let clip = String(a.prefix(72))
            steps.append("针对你刚说的这段：\(clip)——列出两项你**今天能做**的最小动作（每项≤15分钟）")
        }
        steps.append("选其中更小的一项，限时10分钟做完，并把结果用一句话记在备忘录里")
        while steps.count < 2 {
            steps.append("为推进\(trouble)补一条可验收的明日提醒")
        }
        return dedupePreserveOrder(steps).prefix(7).map { $0 }
    }

    /// 从真实用户发言抽取短片段，用于合成模块时嵌入具体语义。
    private static func dialogueSnippetSeeds(from messages: [CognitionChatMessage]) -> [String] {
        messages
            .filter { $0.role == .user }
            .map { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && !isSyntheticUserMessage($0) }
            .suffix(3)
            .map { raw in
                let line = raw.split(separator: "\n", omittingEmptySubsequences: true).first.map(String.init) ?? raw
                return line.count > 56 ? String(line.prefix(54)) + "…" : line
            }
    }

    /// 一键 SOP：把模型占位词替换为用户真实烦恼称谓。
    private static func sanitizeBlueprintPlaceholders(_ bp: CognitionStrategicBlueprintPayload, trouble raw: String) -> CognitionStrategicBlueprintPayload {
        let core = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !core.isEmpty else { return bp }
        func fix(_ s: String) -> String {
            var t = s
            for needle in ["未命名卡点", "当前卡点", "未命名困扰", "匿名卡点", "临时卡点"] {
                t = t.replacingOccurrences(of: needle, with: core)
            }
            return t
        }
        let mods = bp.solveModules.map { m -> CognitionSolveModuleDTO in
            CognitionSolveModuleDTO(
                moduleName: fix(m.moduleName),
                target: fix(m.target),
                milestone: fix(m.milestone),
                steps: m.steps.map { CognitionModuleStepDTO(text: fix($0.text), minutes: $0.minutes) },
                status: m.status,
                illustrationHint: fix(m.illustrationHint)
            )
        }
        let timelines = bp.milestonesTimeline.map {
            CognitionMilestoneTimelineDTO(date: $0.date, event: fix($0.event), iconType: $0.iconType)
        }
        let wisdom: CognitionWisdomCardDTO? = {
            guard let c = bp.cognitionCard else { return nil }
            return CognitionWisdomCardDTO(
                insight: fix(c.insight),
                oldBelief: fix(c.oldBelief),
                newBelief: fix(c.newBelief)
            )
        }()
        return CognitionStrategicBlueprintPayload(
            projectVersion: bp.projectVersion,
            summonedExpert: bp.summonedExpert,
            truthBomb: bp.truthBomb.map { fix($0) },
            reframeIllusion: bp.reframeIllusion.map { fix($0) },
            reframeReality: bp.reframeReality.map { fix($0) },
            legacyWisdom: bp.legacyWisdom.map { fix($0) },
            mainGoal: fix(bp.mainGoal),
            category: bp.category,
            overallProgress: bp.overallProgress,
            solveModules: mods,
            milestonesTimeline: timelines,
            cognitionCard: wisdom
        )
    }

    private static func dedupePreserveOrder(_ lines: [String]) -> [String] {
        var seen = Set<String>()
        var out: [String] = []
        for s in lines {
            let trimmed = s.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            let key = trimmed.lowercased()
            guard !seen.contains(key) else { continue }
            seen.insert(key)
            out.append(trimmed)
        }
        return out
    }

    private static func strategicBlueprintFromBreakdownDTO(
        _ dto: CognitionSOPBreakdownDTO,
        mainGoal: String
    ) -> CognitionStrategicBlueprintPayload? {
        guard let mods = dto.solve_modules, !mods.isEmpty else { return nil }
        let cat = dto.category?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "综合实战"
        let rawP = dto.overall_progress
        let prog: Double = {
            guard let r = rawP else { return 0.08 }
            if r <= 1, r >= 0 { return r }
            if r > 1 { return min(1, r / 100) }
            return 0.08
        }()
        return CognitionStrategicBlueprintPayload(
            mainGoal: mainGoal,
            category: cat.isEmpty ? "综合实战" : cat,
            overallProgress: prog,
            solveModules: mods,
            milestonesTimeline: dto.milestones_timeline ?? [],
            cognitionCard: nil
        )
    }

    /// 一键 SOP 历史遗留三模组壳名；若模型仍返回则本地按领域重建并行模块。
    private static let forbiddenOneClickModuleNames: Set<String> = ["诊断对齐", "最小行动", "复盘迭代"]

    private typealias DomainLane = (name: String, target: String, milestone: String)

    /// 按对话语料推断领域并行「工作台」模块（非通用心理模版）。
    private static func inferDomainLanePlan(corpus raw: String, title: String, categoryHint: String?) -> (category: String, summonedExpert: String, lanes: [DomainLane]) {
        let c = (raw + "\n" + title + "\n" + (categoryHint ?? "")).lowercased()

        func defaultPlan() -> (category: String, summonedExpert: String, lanes: [DomainLane]) {
            let g = title.isEmpty ? "目标" : title
            return (
                "综合实战",
                "跨领域硬仗项目总监",
                [
                    ("资源与约束盘点", "列清工具、时间、关键人", "清单截图"),
                    ("交付切片", "完成一个可展示的最小结果", "可发送产物"),
                    ("节奏固化", "把下一动写进日历并标依赖", "日历截屏"),
                    ("复盘升版", "标注有效/无效动作并改一条规则", "复盘便签"),
                ]
            )
        }

        if ["毕业论文", "毕设", "盲审", "预答辩", "查重", "文献综述", "开题", "答辩", "小论文"].contains(where: { c.contains($0) })
            || (c.contains("论文") && (c.contains("博士") || c.contains("硕士") || c.contains("研究生")))
        {
            return (
                "毕业论文攻坚",
                "论文主编级陪练",
                [
                    ("选题与问题边界", "把研究问题收成可检验的一句话", "问题陈述卡片"),
                    ("文献与笔记系统", "搭可追溯阅读与摘录闭环", "20条可追溯笔记"),
                    ("方法与研究节拍", "方法落地并完成一轮实证/草稿", "方法段落+数据来源"),
                    ("修改与答辩预演", "通读删减并预演应答口径", "批注稿+口述录音"),
                ]
            )
        }

        if ["求职", "面试", "简历", "跳槽", "秋招", "春招", "offer", "背调"].contains(where: { c.contains($0) }) {
            return (
                "求职破局",
                "面试与议价教练",
                [
                    ("定位与叙事", "厘清岗位与城市约束", "一页自我定位"),
                    ("履历与案例", "把成果改写成可验证bullet", "新版简历PDF"),
                    ("面试演练", "高频题+故事化回答", "录音回听一条"),
                    ("offer取舍", "对比薪酬/成长/风险", "决策表截图"),
                ]
            )
        }

        if ["编程", "代码", "开发", "前端", "后端", "算法", "bug", "接口", "部署"].contains(where: { c.contains($0) }) {
            return (
                "工程实战",
                "高级工程师教练",
                [
                    ("环境与工具链", "跑通最小可运行环境", "Hello级运行截图"),
                    ("核心基础", "啃完本主题最小知识切片", "笔记+小练习通过"),
                    ("项目实战", "完成一个可演示功能", "PR/录屏"),
                    ("质量与交付", "补测试/日志/文档其一", "合并记录或README更新"),
                ]
            )
        }

        if ["失恋", "分手", "复合", "恋爱", "婚姻", "婆媳", "出轨", "冷战"].contains(where: { c.contains($0) }) {
            return (
                "亲密关系",
                "亲密关系实战顾问",
                [
                    ("事实与边界", "写下客观事件与你的底线", "事件时间线"),
                    ("沟通脚本", "准备一次低风险对话话术", "对话提纲截图"),
                    ("自我照护", "安排可执行的情绪与安全动作", "完成记录"),
                    ("下一步抉择", "列出继续/暂停/退出的代价表", "决策纸"),
                ]
            )
        }

        if ["失眠", "睡不着", "睡眠", "熬夜"].contains(where: { c.contains($0) }) {
            return (
                "节律修复",
                "睡眠节律修复师",
                [
                    ("环境排查", "改光/声/睡前屏", "一张卧室调整照"),
                    ("作息锚点", "固定起床+光照策略", "7天打点表"),
                    ("刺激减量", "替换咖啡因/nicotine时间节点", "记录页"),
                    ("放松程序", "10分钟可复制睡前流程", "流程便签"),
                ]
            )
        }

        if ["英语", "口语", "雅思", "托福", "四六级", "背单词"].contains(where: { c.contains($0) }) {
            return (
                "语言突破",
                "语言训练师",
                [
                    ("输入浸泡", "每天30分钟可理解输入", "打卡截图"),
                    ("主动输出", "跟读+复述计时", "录音一条"),
                    ("词汇句型", "只背当下任务相关词块", "词块卡片"),
                    ("模考节奏", "一次完整限时演练", "成绩记录"),
                ]
            )
        }

        if ["理财", "存钱", "负债", "贷款", "预算", "信用卡"].contains(where: { c.contains($0) }) {
            return (
                "现金流管理",
                "个人现金流教练",
                [
                    ("账本透明", "拉齐收入/刚性支出", "月度表导出"),
                    ("止血策略", "找出一项可削减支出或债务动作", "执行记录"),
                    ("安全垫", "设最低现金缓冲额度", "账户截图遮挡敏感信息"),
                    ("优化迭代", "每两周复盘一次数字", "复盘便签"),
                ]
            )
        }

        // 变美综合优先于单独「减脂」关键词，以免「变美+减脂」误判成纯体脂管理。
        if ["变美", "外貌", "形象", "护肤", "化妆", "妆容", "穿搭", "衣橱"].contains(where: { c.contains($0) }) {
            return (
                "变美形象",
                "变美形象系统教练",
                [
                    ("饮食与水盐", "控糖控盐与水摄入基线", "三天饮食勾表"),
                    ("训练体态", "肩背臀基础激活", "跟练截图"),
                    ("护肤Routine", "建立可复制早晚护肤流程", "产品摆放照"),
                    ("妆容发型衣橱", "完成一次完整出门妆容+搭配", "镜前成片"),
                ]
            )
        }

        if ["减肥", "减脂", "体脂", "掉秤"].contains(where: { c.contains($0) }), !["论文", "毕业论文"].contains(where: { c.contains($0) }) {
            return (
                "体脂管理",
                "体脂管理导师",
                [
                    ("饮食账本", "记录热量缺口与蛋白质", "饮食截图三张"),
                    ("有氧节律", "定档每周心肺频率", "课表日历"),
                    ("力量阻抗", "完成全身基础动作入门", "训练记录一条"),
                    ("复盘调参", "按体重趋势微调卡路里", "周趋势图"),
                ]
            )
        }

        return defaultPlan()
    }

    /// 检测到「诊断对齐/最小行动/复盘迭代」模版壳时，用领域并行模块重写（保留蓝图元字段）。
    private static func replaceForbiddenBlueprintModulesIfNeeded(
        _ bp: CognitionStrategicBlueprintPayload,
        anchor: String,
        corpus: String,
        categoryFallback: String,
        dialogueSeeds: [String]
    ) -> CognitionStrategicBlueprintPayload {
        let names = bp.solveModules.map { $0.moduleName.trimmingCharacters(in: .whitespacesAndNewlines) }
        guard names.contains(where: { forbiddenOneClickModuleNames.contains($0) }) else { return bp }
        let flat = bp.solveModules.flatMap(\.steps)
            .map { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let merged = dedupePreserveOrder(dialogueSeeds + flat)
        let cf = categoryFallback.trimmingCharacters(in: .whitespacesAndNewlines)
        let cat = cf.isEmpty ? bp.category : cf

        guard let rebuilt = synthesizedBlueprintFromSteps(
            mainGoal: anchor,
            category: cat,
            candidateSteps: merged,
            dialogueSnippets: [],
            corpusForLanes: corpus + "\n" + cat,
            summonedExpertFallback: bp.summonedExpert
        ) else { return bp }

        let expertOut = (rebuilt.summonedExpert ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? bp.summonedExpert
            : rebuilt.summonedExpert

        return CognitionStrategicBlueprintPayload(
            projectVersion: bp.projectVersion ?? rebuilt.projectVersion,
            summonedExpert: expertOut,
            truthBomb: bp.truthBomb ?? rebuilt.truthBomb,
            reframeIllusion: bp.reframeIllusion,
            reframeReality: bp.reframeReality,
            legacyWisdom: bp.legacyWisdom,
            mainGoal: rebuilt.mainGoal,
            category: rebuilt.category.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? cat : rebuilt.category,
            overallProgress: max(bp.overallProgress, rebuilt.overallProgress),
            solveModules: rebuilt.solveModules,
            milestonesTimeline: rebuilt.milestonesTimeline.isEmpty ? bp.milestonesTimeline : rebuilt.milestonesTimeline,
            cognitionCard: bp.cognitionCard
        )
    }

    private static func lanePlaceholderStep(goal: String, lane: DomainLane, slot: Int) -> String {
        switch slot % 3 {
        case 0: return "在「\(lane.name)」为推进「\(goal)」写出今天唯一动作（动词≤16字）"
        case 1: return "限时10分钟完成「\(lane.name)」工作台里最小交付并截图"
        default: return "对照「\(lane.target)」写一句达标/缺口结论"
        }
    }

    private static func synthesizedBlueprintFromSteps(
        mainGoal: String,
        category: String,
        candidateSteps: [String],
        dialogueSnippets: [String] = [],
        corpusForLanes: String,
        summonedExpertFallback: String? = nil
    ) -> CognitionStrategicBlueprintPayload? {
        let cleanGoal = mainGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        let baseGoal = cleanGoal.isEmpty ? "当前目标" : cleanGoal
        var seeds = dedupePreserveOrder(
            candidateSteps.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        )
        if seeds.count < 3 {
            let extras = diversifyFallbackSteps(goal: baseGoal, snippets: dialogueSnippets, existingLowercased: Set(seeds.map { $0.lowercased() }))
            seeds.append(contentsOf: extras)
            seeds = dedupePreserveOrder(seeds)
        }
        guard seeds.count >= 2 else { return nil }

        let catHint = category.trimmingCharacters(in: .whitespacesAndNewlines)
        let plan = inferDomainLanePlan(corpus: corpusForLanes, title: baseGoal, categoryHint: catHint.isEmpty ? nil : catHint)
        let catOut = catHint.isEmpty ? plan.category : catHint

        let fallbackExpert = summonedExpertFallback?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let expert = fallbackExpert.isEmpty ? plan.summonedExpert : fallbackExpert

        let lanes = plan.lanes
        let n = lanes.count
        guard n > 0 else { return nil }

        let clipped = Array(seeds.prefix(18))
        var buckets: [[CognitionModuleStepDTO]] = Array(repeating: [], count: n)
        for (i, text) in clipped.enumerated() {
            let idx = i % n
            let clippedText = String(text.prefix(22))
            let mins = min(35, max(6, 8 + (idx + i % 4) * 3))
            buckets[idx].append(CognitionModuleStepDTO(text: clippedText, minutes: mins))
        }

        for i in 0 ..< n {
            var slot = 0
            while buckets[i].count < 2 {
                buckets[i].append(
                    CognitionModuleStepDTO(
                        text: lanePlaceholderStep(goal: baseGoal, lane: lanes[i], slot: slot),
                        minutes: 12
                    )
                )
                slot += 1
            }
            buckets[i] = Array(buckets[i].prefix(5))
        }

        let modules: [CognitionSolveModuleDTO] = lanes.enumerated().map { i, lane in
            CognitionSolveModuleDTO(
                moduleName: lane.name,
                target: lane.target,
                milestone: lane.milestone,
                steps: buckets[i],
                status: "未开始",
                illustrationHint: String(lane.name.prefix(4))
            )
        }

        let bomb = "\(expert)建议：先集中火力在「\(lanes[0].name)」工作台，再分流到其它模块。"
        return CognitionStrategicBlueprintPayload(
            projectVersion: "v1.0",
            summonedExpert: expert,
            truthBomb: bomb,
            reframeIllusion: nil,
            reframeReality: nil,
            legacyWisdom: nil,
            mainGoal: baseGoal,
            category: catOut.isEmpty ? plan.category : catOut,
            overallProgress: 0.08,
            solveModules: modules,
            milestonesTimeline: [
                .init(date: mmdd(Date()), event: "已把「\(baseGoal)」拆为 \(n) 条领域并行工作台", iconType: "leaf"),
                .init(date: mmdd(Date()), event: "已合并对话动作进各模块步骤", iconType: "checkmark.seal"),
            ],
            cognitionCard: nil
        )
    }

    private static func diversifyFallbackSteps(goal: String, snippets: [String], existingLowercased: Set<String>) -> [String] {
        var extra: [String] = []
        if let sn = snippets.last, !sn.isEmpty {
            extra.append("重读这段话并圈出卡点：\(sn)——写下一句最该先验证的假设")
        }
        if let sn = snippets.first, sn != snippets.last, !sn.isEmpty {
            extra.append("围绕「\(sn)」列出你已试过的方法与失败原因各一条（共两句）")
        }
        extra.append(
            "为「\(goal)」设置一个可被拍照/截图证明的极小交付物（写清验收标准一行）"
        )
        extra.append(
            "用15分钟只做「\(goal)」链路中最不费脑的那一段，写完标出下一环依赖谁/什么工具"
        )
        return extra.filter { !existingLowercased.contains($0.lowercased()) }
    }

    private static func mmdd(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM.dd"
        return formatter.string(from: date)
    }

    private static func normalizeBeautyBlueprintIfNeeded(
        _ bp: CognitionStrategicBlueprintPayload,
        title: String,
        fallbackSteps: [String],
        corpus: String
    ) -> CognitionStrategicBlueprintPayload {
        let keys = ["变美", "外貌", "形象", "护肤", "化妆", "妆容", "体态", "减脂", "塑形", "瘦", "衣橱", "穿搭"]
        let hay = (corpus + " " + title + " " + bp.mainGoal + " " + bp.category).trimmingCharacters(in: .whitespacesAndNewlines)
        guard keys.contains(where: { hay.contains($0) }) else { return bp }

        let legacyBeautyShell: Set<String> = ["形象筑基", "体态能量", "认知重塑"]
        let names = bp.solveModules.map { $0.moduleName.trimmingCharacters(in: .whitespacesAndNewlines) }
        let needsCoerce =
            bp.solveModules.isEmpty
                || names.contains(where: { legacyBeautyShell.contains($0) || forbiddenOneClickModuleNames.contains($0) })
        guard needsCoerce else { return bp }

        var flat = bp.solveModules.flatMap(\.steps)
            .map { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        if flat.isEmpty {
            flat = fallbackSteps.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        }
        let merged = dedupePreserveOrder(flat)

        let cat = bp.category.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "变美与形象" : bp.category
        let goal = title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? bp.mainGoal : title

        guard let rebuilt = synthesizedBlueprintFromSteps(
            mainGoal: goal,
            category: cat,
            candidateSteps: merged.isEmpty ? ["写下今天外形上满意/不满意各一条客观事实"] : merged,
            dialogueSnippets: [],
            corpusForLanes: hay + "\n变美形象系统工程",
            summonedExpertFallback: bp.summonedExpert
        ) else { return bp }

        return CognitionStrategicBlueprintPayload(
            projectVersion: bp.projectVersion ?? rebuilt.projectVersion,
            summonedExpert: rebuilt.summonedExpert ?? bp.summonedExpert,
            truthBomb: bp.truthBomb ?? rebuilt.truthBomb,
            reframeIllusion: bp.reframeIllusion,
            reframeReality: bp.reframeReality,
            legacyWisdom: bp.legacyWisdom,
            mainGoal: rebuilt.mainGoal,
            category: rebuilt.category.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? cat : rebuilt.category,
            overallProgress: max(bp.overallProgress, rebuilt.overallProgress),
            solveModules: rebuilt.solveModules,
            milestonesTimeline: rebuilt.milestonesTimeline.isEmpty ? bp.milestonesTimeline : rebuilt.milestonesTimeline,
            cognitionCard: bp.cognitionCard
        )
    }

    private static func strategicBlueprintFromSolutionCard(_ s: CognitionSolutionCardPayload) -> CognitionStrategicBlueprintPayload {
        let mods: [CognitionSolveModuleDTO] = s.solveModules.isEmpty
            ? syntheticModulesForSolutionFallback(s)
            : s.solveModules
        let prog = min(1, max(0, s.overallProgress))
        return CognitionStrategicBlueprintPayload(
            mainGoal: s.problem,
            category: s.category.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "技能提升" : s.category,
            overallProgress: prog,
            solveModules: mods,
            milestonesTimeline: s.milestonesTimeline,
            cognitionCard: nil
        )
    }

    private static func syntheticModulesForSolutionFallback(_ s: CognitionSolutionCardPayload) -> [CognitionSolveModuleDTO] {
        let paths = s.paths.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        let fs = s.firstStep.trimmingCharacters(in: .whitespacesAndNewlines)
        let firstStepPart = String(fs.prefix(15))
        if paths.isEmpty {
            return [
                CognitionSolveModuleDTO(
                    moduleName: "开步模块",
                    target: s.problem,
                    milestone: "完成首条验证",
                    steps: [CognitionModuleStepDTO(text: firstStepPart.isEmpty ? "立即开做第一步" : firstStepPart, minutes: 10)],
                    status: "未开始",
                    illustrationHint: "start"
                ),
            ]
        }
        let names = ["模块一", "模块二", "模块三", "模块四"]
        return paths.prefix(4).enumerated().map { i, p in
            CognitionSolveModuleDTO(
                moduleName: names[i],
                target: String(p.prefix(32)),
                milestone: "完成本模块最小验证",
                steps: [
                    CognitionModuleStepDTO(
                        text: i == 0 ? (firstStepPart.isEmpty ? "推进一小步" : firstStepPart) : "推进一小步",
                        minutes: 8
                    ),
                ],
                status: "未开始",
                illustrationHint: "route"
            )
        }
    }

    private static func parseBattleCard(from assistant: String) -> CognitionBattleCard? {
        let slice = jsonSubstring(from: assistant)
        guard let data = slice.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return nil }

        func str(_ key: String) -> String {
            if let s = obj[key] as? String { return s.trimmingCharacters(in: .whitespacesAndNewlines) }
            if let n = obj[key] as? NSNumber { return n.stringValue }
            return ""
        }

        func strArray(_ key: String) -> [String] {
            if let arr = obj[key] as? [String] {
                return arr.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
            }
            return []
        }

        func parseDistortionPairs() -> [CognitionDistortionPair]? {
            if let raw = obj["distortions"] as? [[String: Any]] {
                let pairs = raw.compactMap { item -> CognitionDistortionPair? in
                    let left = ((item["left"] as? String) ?? (item["a"] as? String) ?? "")
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    let right = ((item["right"] as? String) ?? (item["b"] as? String) ?? "")
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !left.isEmpty, !right.isEmpty else { return nil }
                    return CognitionDistortionPair(left: left, right: right)
                }
                return pairs.isEmpty ? nil : Array(pairs.prefix(3))
            }
            let lines = strArray("distortions")
            if lines.isEmpty { return nil }
            let pairs = lines.compactMap { line -> CognitionDistortionPair? in
                let separators = ["≠", "!=", "不等于", "并非", "不代表"]
                for sep in separators where line.contains(sep) {
                    let parts = line.components(separatedBy: sep)
                    if parts.count >= 2 {
                        let left = parts[0].trimmingCharacters(in: .whitespacesAndNewlines)
                        let right = parts.dropFirst().joined(separator: sep).trimmingCharacters(in: .whitespacesAndNewlines)
                        if !left.isEmpty, !right.isEmpty { return CognitionDistortionPair(left: left, right: right) }
                    }
                }
                return nil
            }
            return pairs.isEmpty ? nil : Array(pairs.prefix(3))
        }

        func parseEmotionIntensity() -> Int? {
            if let i = obj["emotionIntensity"] as? Int { return min(100, max(0, i)) }
            if let d = obj["emotionIntensity"] as? Double { return min(100, max(0, Int(d.rounded()))) }
            if let s = obj["emotionIntensity"] as? String, let i = Int(s.trimmingCharacters(in: .whitespacesAndNewlines)) {
                return min(100, max(0, i))
            }
            return nil
        }

        let mode = str("mode").lowercased()

        if mode == "quick" {
            let oldB = str("oldBelief")
            let insight = str("oneLineInsight")
            let newP = str("newPerspective")
            guard !oldB.isEmpty, !insight.isEmpty else { return nil }
            let emoLabel = str("emotionLabel")
            let anchor = str("cognitiveAnchor")
            let q = CognitionQuickCardPayload(
                troubleName: str("troubleName").isEmpty ? "未命名困扰" : str("troubleName"),
                oldBelief: oldB,
                newPerspective: newP.isEmpty ? "先把事实写下来，再决定怎么解读它。" : newP,
                oneLineInsight: insight,
                actionName: str("actionName").isEmpty ? "新视角" : str("actionName"),
                emotionLabel: emoLabel.isEmpty ? nil : emoLabel,
                emotionIntensity: parseEmotionIntensity(),
                distortions: parseDistortionPairs(),
                cognitiveAnchor: anchor.isEmpty ? nil : anchor
            )
            return .quick(q)
        }

        if mode == "deep" {
            let core = str("coreInsight")
            let research = str("researchSummary")
            guard !core.isEmpty else { return nil }
            var patterns = strArray("analysisPatterns")
            if patterns.count < 2 {
                patterns = ["线索尚未完全展开", "先把关键事实钉牢"]
            }
            var sols = strArray("solutions")
            while sols.count < 2 {
                sols.append("本周只选一件最小行动，写进日历并执行")
            }
            sols = Array(sols.prefix(2))
            let d = CognitionDeepCardPayload(
                troubleName: str("troubleName").isEmpty ? "深度困扰" : str("troubleName"),
                researchSummary: research.isEmpty ? "（调研摘要待补充）" : research,
                analysisPatterns: Array(patterns.prefix(4)),
                coreInsight: core,
                couragePrompt: str("couragePrompt").isEmpty ? "你敢不敢，先迈半步试试？" : str("couragePrompt"),
                solutions: sols,
                actionName: str("actionName").isEmpty ? "破局方案" : str("actionName")
            )
            return .deep(d)
        }

        if mode == "solution" {
            if let data = slice.data(using: .utf8),
               let decoded = try? JSONDecoder().decode(CognitionSolutionCardPayload.self, from: data),
               !decoded.problem.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
               !decoded.firstStep.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            {
                return .solution(decoded)
            }
            let problem = str("problem")
            let firstStep = str("firstStep")
            var paths = strArray("paths")
            while paths.count < 2 {
                paths.append("（待与战报官对齐第二条路径）")
            }
            paths = Array(paths.prefix(4))
            guard !problem.isEmpty, !firstStep.isEmpty else { return nil }
            var prog = 0.12
            if let d = obj["overall_progress"] as? Double { prog = d }
            else if let i = obj["overall_progress"] as? Int { prog = Double(i) }
            let sol = CognitionSolutionCardPayload(
                problem: problem,
                facts: str("facts").isEmpty ? "（事实摘要待补充）" : str("facts"),
                paths: paths,
                insight: str("insight").isEmpty ? "常为信息不对称或路径不清晰。" : str("insight"),
                firstStep: firstStep,
                category: str("category"),
                overallProgress: prog,
                solveModules: [],
                milestonesTimeline: []
            )
            return .solution(sol)
        }

        if let amb = parseAmbientBattle(mode: mode, str: str, strArray: strArray) {
            return .ambient(amb)
        }

        // 兜底：mode 字段缺失或不识别，但同时含有 quick 格式的核心字段时，强制当作 quick 处理。
        let oldB = str("oldBelief")
        let insight = str("oneLineInsight")
        if !oldB.isEmpty, !insight.isEmpty {
            let emoLabel = str("emotionLabel")
            let anchor = str("cognitiveAnchor")
            let q = CognitionQuickCardPayload(
                troubleName: str("troubleName").isEmpty ? "未命名困扰" : str("troubleName"),
                oldBelief: oldB,
                newPerspective: str("newPerspective").isEmpty ? "先把事实写下来，再决定怎么解读它。" : str("newPerspective"),
                oneLineInsight: insight,
                actionName: str("actionName").isEmpty ? "新视角" : str("actionName"),
                emotionLabel: emoLabel.isEmpty ? nil : emoLabel,
                emotionIntensity: parseEmotionIntensity(),
                distortions: parseDistortionPairs(),
                cognitiveAnchor: anchor.isEmpty ? nil : anchor
            )
            return .quick(q)
        }

        return nil
    }

    private static func parseAmbientBattle(
        mode: String,
        str: (String) -> String,
        strArray: (String) -> [String]
    ) -> CognitionAmbientCardPayload? {
        let m = mode.lowercased()
        guard ["info", "companion", "witness", "lifeline", "compass"].contains(m) else { return nil }
        var headline = ""
        var body = ""
        var extras: [String] = []
        switch m {
        case "info":
            headline = str("query")
            body = str("response")
        case "companion":
            headline = str("feeling")
            body = str("response")
        case "witness":
            headline = str("pain")
            let ritual = str("ritual")
            body = str("response")
            if !ritual.isEmpty { extras.append("仪式建议：\(ritual)") }
        case "lifeline":
            headline = str("crisis")
            body = str("response")
            extras = strArray("resources")
        case "compass":
            headline = str("need")
            body = str("guidance")
        default:
            break
        }
        guard !body.isEmpty else { return nil }
        if headline.isEmpty { headline = m }
        return CognitionAmbientCardPayload(mode: m, headline: headline, body: body, extras: extras)
    }

    private static func parseBreakdown(from assistant: String) -> CognitionSOPBreakdownDTO? {
        var jsonCandidates: [String] = []
        if let b = firstBalancedJSONObject(from: assistant) { jsonCandidates.append(b) }
        let legacy = jsonSubstring(from: assistant)
        if !legacy.isEmpty, legacy != jsonCandidates.last { jsonCandidates.append(legacy) }

        for slice in jsonCandidates {
            if let d = slice.data(using: .utf8),
               let dto = try? JSONDecoder().decode(CognitionSOPBreakdownDTO.self, from: d),
               !dto.steps.isEmpty || !(dto.solve_modules ?? []).isEmpty
            {
                return dto
            }
            if let d = slice.data(using: .utf8),
               let obj = try? JSONSerialization.jsonObject(with: d) as? [String: Any]
            {
                if let scaffold = obj["scaffold_system"] as? [String: Any],
                   let modules = scaffold["modules"] as? [[String: Any]]
                {
                    let mappedModules: [CognitionSolveModuleDTO] = modules.map { row in
                        let name = (row["name"] as? String ?? row["module_name"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                        let target = (row["physical_target"] as? String ?? row["target"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                        let milestone = (row["milestone_proof"] as? String ?? row["proof"] as? String ?? row["milestone"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                        let status = (row["status"] as? String ?? "未开始").trimmingCharacters(in: .whitespacesAndNewlines)
                        let hint = (row["expert_logic"] as? String ?? row["illustration_hint"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                        let sopRows = row["sop_steps"] as? [[String: Any]] ?? []
                        let directSteps = row["steps"] as? [String] ?? []
                        let stepsFromSOP: [CognitionModuleStepDTO] = sopRows.map { s in
                            let text = (s["action"] as? String ?? s["text"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                            let mins = (s["minutes"] as? Int) ?? 8
                            return CognitionModuleStepDTO(text: text, minutes: mins)
                        }.filter { !$0.text.isEmpty }
                        let stepsFromStrings: [CognitionModuleStepDTO] = directSteps
                            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                            .filter { !$0.isEmpty }
                            .map { CognitionModuleStepDTO(text: $0, minutes: 8) }
                        let mergedSteps = stepsFromSOP.isEmpty ? stepsFromStrings : stepsFromSOP
                        return CognitionSolveModuleDTO(
                            moduleName: name,
                            target: target,
                            milestone: milestone,
                            steps: mergedSteps,
                            status: status.isEmpty ? "未开始" : status,
                            illustrationHint: hint
                        )
                    }.filter { !$0.moduleName.isEmpty || !$0.target.isEmpty || !$0.steps.isEmpty }
                    if !mappedModules.isEmpty {
                        let timeline = (obj["milestones_timeline"] as? [[String: Any]] ?? []).map { row in
                            CognitionMilestoneTimelineDTO(
                                date: (row["date"] as? String ?? ""),
                                event: (row["event"] as? String ?? ""),
                                iconType: (row["icon_type"] as? String ?? "")
                            )
                        }
                        let topMode = (obj["mode"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
                        let inferredCategory = (obj["category"] as? String ?? (topMode.contains("TACTICAL") ? "战术补丁" : "长期远征"))
                            .trimmingCharacters(in: .whitespacesAndNewlines)
                        let inferredTitle = (obj["suggested_title"] as? String ?? obj["title"] as? String ?? obj["problem"] as? String ?? "")
                            .trimmingCharacters(in: .whitespacesAndNewlines)
                        let version = (obj["current_version"] as? String ?? obj["version"] as? String ?? "v1.0")
                            .trimmingCharacters(in: .whitespacesAndNewlines)
                        let specialist = (obj["active_specialist"] as? String ?? obj["expert_name"] as? String ?? "")
                            .trimmingCharacters(in: .whitespacesAndNewlines)
                        let fallbackSteps = mappedModules.flatMap(\.steps).map(\.text).filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                        return CognitionSOPBreakdownDTO(
                            monster_name: (obj["monster_name"] as? String) ?? inferredTitle,
                            suggested_title: inferredTitle.isEmpty ? nil : inferredTitle,
                            current_version: version.isEmpty ? "v1.0" : version,
                            active_specialist: specialist.isEmpty ? nil : specialist,
                            steps: fallbackSteps,
                            solve_modules: mappedModules,
                            milestones_timeline: timeline,
                            category: inferredCategory.isEmpty ? nil : inferredCategory,
                            overall_progress: obj["overall_progress"] as? Double
                        )
                    }
                }
                if let mode = obj["trouble_mode"] as? String,
                   mode.uppercased().contains("STRATEGIC"),
                   let modular = obj["modular_blueprint"] as? [String: Any],
                   let modules = modular["modules"] as? [[String: Any]]
                {
                    let mappedModules: [CognitionSolveModuleDTO] = modules.map { row in
                        let name = (row["name"] as? String ?? row["module_name"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                        let target = (row["target"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                        let milestone = (row["milestone_proof"] as? String ?? row["milestone"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                        let status = (row["status"] as? String ?? "未开始").trimmingCharacters(in: .whitespacesAndNewlines)
                        let hint = (row["illustration_hint"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                        let sopRows = row["sop_steps"] as? [[String: Any]] ?? []
                        let steps: [CognitionModuleStepDTO] = sopRows.map { s in
                            let text = (s["action"] as? String ?? s["text"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                            let mins = (s["minutes"] as? Int) ?? 8
                            return CognitionModuleStepDTO(text: text, minutes: mins)
                        }.filter { !$0.text.isEmpty }
                        return CognitionSolveModuleDTO(
                            moduleName: name,
                            target: target,
                            milestone: milestone,
                            steps: steps,
                            status: status.isEmpty ? "未开始" : status,
                            illustrationHint: hint
                        )
                    }.filter { !$0.moduleName.isEmpty || !$0.target.isEmpty || !$0.steps.isEmpty }
                    if !mappedModules.isEmpty {
                        let timeline = (modular["milestones_timeline"] as? [[String: Any]] ?? []).map { row in
                            CognitionMilestoneTimelineDTO(
                                date: (row["date"] as? String ?? ""),
                                event: (row["event"] as? String ?? ""),
                                iconType: (row["icon_type"] as? String ?? "")
                            )
                        }
                        return CognitionSOPBreakdownDTO(
                            monster_name: modular["main_goal"] as? String,
                            suggested_title: nil,
                            steps: [],
                            solve_modules: mappedModules,
                            milestones_timeline: timeline,
                            category: modular["category"] as? String,
                            overall_progress: modular["overall_progress"] as? Double
                        )
                    }
                }
                let nameKeys = ["monster_name", "monsterName", "name", "title", "troubleName", "trouble_name"]
                let suggestedTitleKeys = ["suggested_title", "suggestedTitle", "new_title"]
                let stepKeys = ["steps", "step", "tasks", "actions", "items", "sop_steps", "sopSteps"]
                let monsterName = nameKeys.compactMap { obj[$0] as? String }.first
                let suggestedTitle = suggestedTitleKeys.compactMap { obj[$0] as? String }.first
                let stepsArr = stepKeys.compactMap { obj[$0] as? [String] }.first
                    ?? stepKeys.compactMap { obj[$0] as? [Any] }.first?.compactMap { $0 as? String }
                if let steps = stepsArr, !steps.isEmpty {
                    return CognitionSOPBreakdownDTO(
                        monster_name: monsterName,
                        suggested_title: suggestedTitle,
                        steps: steps,
                        solve_modules: nil,
                        milestones_timeline: nil,
                        category: nil,
                        overall_progress: nil
                    )
                }
            }
        }

        let numbered = extractNumberedSteps(from: assistant)
        if numbered.count >= 2 {
            return CognitionSOPBreakdownDTO(
                monster_name: nil,
                suggested_title: nil,
                steps: Array(numbered.prefix(7)),
                solve_modules: nil,
                milestones_timeline: nil,
                category: nil,
                overall_progress: nil
            )
        }
        if numbered.count == 1 {
            return CognitionSOPBreakdownDTO(
                monster_name: nil,
                suggested_title: nil,
                steps: numbered + ["为下一步设一个 5 分钟提醒并执行其中最小动作"],
                solve_modules: nil,
                milestones_timeline: nil,
                category: nil,
                overall_progress: nil
            )
        }
        return nil
    }

    private func handleSOPCommitConfirmationReply(_ raw: String) {
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let agree = ["同意", "好", "好的", "可以", "行", "确认", "加入", "是", "yes", "y"]
        let decline = ["暂不", "不用", "不需要", "先不用", "取消", "否", "no", "n"]

        if agree.contains(where: { t.contains($0) }) {
            let title = pendingBreakdownTitle.isEmpty ? "当前困扰" : pendingBreakdownTitle
            let stepsForAction = pendingBreakdownSteps
            let insightSource = pendingStrategicBlueprint?.cognitionCard?.insight.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let targetId = pendingBreakdownTargetMonsterId?.trimmingCharacters(in: .whitespacesAndNewlines)
            commitPendingMonsterFromBreakdown()
            NotificationCenter.default.post(
                name: .insightAppendCognitionSOPTasks,
                object: ["title": title, "steps": stepsForAction, "insight": insightSource, "monsterId": targetId ?? ""] as [String: Any]
            )
            messages.append(
                CognitionChatMessage(
                    role: .assistant,
                    text: "好的，已把「\(title)」的 SOP 步骤写入烦恼列表。可在「调整 SOP」里执行每一步作战指令。"
                )
            )
            return
        }
        if decline.contains(where: { t.contains($0) }) {
            awaitingSOPCommitConfirmation = false
            messages.append(
                CognitionChatMessage(
                    role: .assistant,
                    text: "明白，我先不加入继续驯服 SOP 栏目。需要加入时你再说“同意”即可。"
                )
            )
            return
        }
        messages.append(
            CognitionChatMessage(
                role: .assistant,
                text: "我收到啦。若要加入继续驯服 SOP 栏目，请直接回复“同意”；不加入请回复“暂不”。"
            )
        )
    }
}
