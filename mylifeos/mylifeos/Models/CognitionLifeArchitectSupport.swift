//
//  CognitionLifeArchitectSupport.swift
//  mylifeos
//
//  人生架构师分流：战术转念（聊天内弹层）vs 战略远征（模块化蓝图 + 跳转调整 SOP）
//

import CryptoKit
import Foundation

// MARK: - Flow type（与模型 JSON flow_type 对齐）

enum CognitionFlowType: String, Equatable {
    /// 战术：短期卡点，聊天内转念 + 三连微动作
    case tacticalBreakout = "TACTICAL_BREAKOUT"
    /// 战略：长期并行模块蓝图，跳转精美调整 SOP
    case strategicExpedition = "STRATEGIC_EXPEDITION"
    /// 尚在收集信息与分流（仅自然语言正文）
    case conversationOnly = "CONVERSATION_ONLY"
}

// MARK: - 战术转念（结构化）

struct CognitionTacticalBreakoutPayload: Equatable, Codable, Identifiable {
    let troubleSummary: String
    let oldBelief: String
    let newBelief: String
    let insight: String
    let microTasks: [String]

    init(
        troubleSummary: String = "",
        oldBelief: String = "",
        newBelief: String = "",
        insight: String = "",
        microTasks: [String] = []
    ) {
        self.troubleSummary = troubleSummary
        self.oldBelief = oldBelief
        self.newBelief = newBelief
        self.insight = insight
        self.microTasks = microTasks
    }

    var id: String {
        let seed = insight + microTasks.joined(separator: "\u{1e}")
        return Self.hashFingerprint(seed)
    }

    enum CodingKeys: String, CodingKey {
        case troubleSummary = "trouble_summary"
        case oldBelief = "old_belief"
        case newBelief = "new_belief"
        case insight
        case microTasks = "micro_tasks"
    }

    private static func hashFingerprint(_ s: String) -> String {
        let d = SHA256.hash(data: Data(s.utf8))
        return d.map { String(format: "%02x", $0) }.joined().prefix(24).lowercased() + ""
    }
}

// MARK: - 战略蓝图（模块化）

struct CognitionStrategicBlueprintPayload: Equatable, Codable {
    let projectVersion: String?
    let summonedExpert: String?
    let truthBomb: String?
    let reframeIllusion: String?
    let reframeReality: String?
    let legacyWisdom: String?
    let mainGoal: String
    let category: String
    /// 0...1
    let overallProgress: Double
    let solveModules: [CognitionSolveModuleDTO]
    let milestonesTimeline: [CognitionMilestoneTimelineDTO]
    let cognitionCard: CognitionWisdomCardDTO?

    enum CodingKeys: String, CodingKey {
        case projectVersion = "project_version"
        case summonedExpert = "summoned_expert"
        case auditReport = "audit_report"
        case legacyWisdom = "legacy_wisdom"
        case mainGoal = "main_goal"
        case category
        case overallProgress = "overall_progress"
        case solveModules = "solve_modules"
        case milestonesTimeline = "milestones_timeline"
        case cognitionCard = "cognition_card"
    }

    enum AuditKeys: String, CodingKey {
        case truthBomb = "truth_bomb"
        case reframe
    }

    enum ReframeKeys: String, CodingKey {
        case illusion
        case reality
    }

    init(
        projectVersion: String? = nil,
        summonedExpert: String? = nil,
        truthBomb: String? = nil,
        reframeIllusion: String? = nil,
        reframeReality: String? = nil,
        legacyWisdom: String? = nil,
        mainGoal: String,
        category: String,
        overallProgress: Double,
        solveModules: [CognitionSolveModuleDTO],
        milestonesTimeline: [CognitionMilestoneTimelineDTO],
        cognitionCard: CognitionWisdomCardDTO?
    ) {
        self.projectVersion = projectVersion
        self.summonedExpert = summonedExpert
        self.truthBomb = truthBomb
        self.reframeIllusion = reframeIllusion
        self.reframeReality = reframeReality
        self.legacyWisdom = legacyWisdom
        self.mainGoal = mainGoal
        self.category = category
        self.overallProgress = overallProgress
        self.solveModules = solveModules
        self.milestonesTimeline = milestonesTimeline
        self.cognitionCard = cognitionCard
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        projectVersion = (try c.decodeIfPresent(String.self, forKey: .projectVersion) ?? "").trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        summonedExpert = (try c.decodeIfPresent(String.self, forKey: .summonedExpert) ?? "").trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        legacyWisdom = (try c.decodeIfPresent(String.self, forKey: .legacyWisdom) ?? "").trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        if let audit = try? c.nestedContainer(keyedBy: AuditKeys.self, forKey: .auditReport) {
            truthBomb = (try audit.decodeIfPresent(String.self, forKey: .truthBomb) ?? "").trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
            if let re = try? audit.nestedContainer(keyedBy: ReframeKeys.self, forKey: .reframe) {
                reframeIllusion = (try re.decodeIfPresent(String.self, forKey: .illusion) ?? "").trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
                reframeReality = (try re.decodeIfPresent(String.self, forKey: .reality) ?? "").trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
            } else {
                reframeIllusion = nil
                reframeReality = nil
            }
        } else {
            truthBomb = nil
            reframeIllusion = nil
            reframeReality = nil
        }
        mainGoal = (try c.decodeIfPresent(String.self, forKey: .mainGoal) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        category = (try c.decodeIfPresent(String.self, forKey: .category) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if let d = try? c.decode(Double.self, forKey: .overallProgress) {
            overallProgress = Self.normalizeProgress(d)
        } else if let i = try? c.decode(Int.self, forKey: .overallProgress) {
            overallProgress = Self.normalizeProgress(Double(i))
        } else {
            overallProgress = 0
        }
        solveModules = try c.decodeIfPresent([CognitionSolveModuleDTO].self, forKey: .solveModules) ?? []
        milestonesTimeline = try c.decodeIfPresent([CognitionMilestoneTimelineDTO].self, forKey: .milestonesTimeline) ?? []
        cognitionCard = try c.decodeIfPresent(CognitionWisdomCardDTO.self, forKey: .cognitionCard)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encodeIfPresent(projectVersion, forKey: .projectVersion)
        try c.encodeIfPresent(summonedExpert, forKey: .summonedExpert)
        if truthBomb != nil || reframeIllusion != nil || reframeReality != nil {
            var audit = c.nestedContainer(keyedBy: AuditKeys.self, forKey: .auditReport)
            try audit.encodeIfPresent(truthBomb, forKey: .truthBomb)
            if reframeIllusion != nil || reframeReality != nil {
                var re = audit.nestedContainer(keyedBy: ReframeKeys.self, forKey: .reframe)
                try re.encodeIfPresent(reframeIllusion, forKey: .illusion)
                try re.encodeIfPresent(reframeReality, forKey: .reality)
            }
        }
        try c.encodeIfPresent(legacyWisdom, forKey: .legacyWisdom)
        try c.encode(mainGoal, forKey: .mainGoal)
        try c.encode(category, forKey: .category)
        try c.encode(overallProgress, forKey: .overallProgress)
        try c.encode(solveModules, forKey: .solveModules)
        try c.encode(milestonesTimeline, forKey: .milestonesTimeline)
        try c.encodeIfPresent(cognitionCard, forKey: .cognitionCard)
    }

    private static func normalizeProgress(_ raw: Double) -> Double {
        if raw <= 1, raw >= 0 { return raw }
        if raw > 1 { return min(1, raw / 100) }
        return 0
    }
}

/// 单条 SOP 步骤：对外 JSON 键 `text` + `minutes`（兼容 `title` / `estimated_minutes`）。
struct CognitionModuleStepDTO: Equatable, Codable {
    let text: String
    let minutes: Int

    enum CodingKeys: String, CodingKey {
        case text, title, task, content
        case minutes
        case estimatedMinutes = "estimated_minutes"
        case duration
    }

    init(text: String, minutes: Int) {
        self.text = text
        self.minutes = minutes
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let rawText: String
        if let t = try c.decodeIfPresent(String.self, forKey: .text) {
            rawText = t
        } else if let t = try c.decodeIfPresent(String.self, forKey: .title) {
            rawText = t
        } else if let t = try c.decodeIfPresent(String.self, forKey: .task) {
            rawText = t
        } else if let t = try c.decodeIfPresent(String.self, forKey: .content) {
            rawText = t
        } else {
            rawText = ""
        }
        text = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        if let m = try c.decodeIfPresent(Int.self, forKey: .minutes) {
            minutes = Self.clampMinutes(m)
        } else if let m = try c.decodeIfPresent(Int.self, forKey: .estimatedMinutes) {
            minutes = Self.clampMinutes(m)
        } else if let m = try c.decodeIfPresent(Int.self, forKey: .duration) {
            minutes = Self.clampMinutes(m)
        } else {
            minutes = 8
        }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(text, forKey: .text)
        try c.encode(minutes, forKey: .minutes)
    }

    private static func clampMinutes(_ m: Int) -> Int {
        max(2, min(45, m))
    }
}

struct CognitionSolveModuleDTO: Equatable, Codable {
    let moduleName: String
    let target: String
    /// 模块完成后的可验证产物 / 物理证据（优先于旧字段 milestone_status 展示）
    let milestone: String
    let steps: [CognitionModuleStepDTO]
    let status: String
    let illustrationHint: String

    enum CodingKeys: String, CodingKey {
        case moduleName = "module_name"
        case target
        case milestone
        case milestoneStatus = "milestone_status"
        case steps
        case sopSummary = "sop_summary"
        case status
        case illustrationHint = "illustration_hint"
    }

    init(
        moduleName: String,
        target: String,
        milestone: String,
        steps: [CognitionModuleStepDTO],
        status: String,
        illustrationHint: String
    ) {
        self.moduleName = moduleName
        self.target = target
        self.milestone = milestone
        self.steps = steps
        self.status = status
        self.illustrationHint = illustrationHint
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        moduleName = (try c.decodeIfPresent(String.self, forKey: .moduleName) ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        target = (try c.decodeIfPresent(String.self, forKey: .target) ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let mNew = (try c.decodeIfPresent(String.self, forKey: .milestone) ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let mLegacy = (try c.decodeIfPresent(String.self, forKey: .milestoneStatus) ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        var stepList = try c.decodeIfPresent([CognitionModuleStepDTO].self, forKey: .steps) ?? []
        let legacySop = (try c.decodeIfPresent(String.self, forKey: .sopSummary) ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if stepList.isEmpty, !legacySop.isEmpty {
            stepList = Self.stepsFromLegacySOPSummary(legacySop)
        }
        steps = stepList
        milestone = mNew.isEmpty ? mLegacy : mNew
        status = (try c.decodeIfPresent(String.self, forKey: .status) ?? "未开始")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        illustrationHint = (try c.decodeIfPresent(String.self, forKey: .illustrationHint) ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(moduleName, forKey: .moduleName)
        try c.encode(target, forKey: .target)
        try c.encode(milestone, forKey: .milestone)
        try c.encode(steps, forKey: .steps)
        try c.encode(status, forKey: .status)
        try c.encode(illustrationHint, forKey: .illustrationHint)
    }

    private static func stepsFromLegacySOPSummary(_ raw: String) -> [CognitionModuleStepDTO] {
        let parts = raw.split { $0 == "；" || $0 == ";" || $0 == "\n" }
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        if parts.isEmpty { return [] }
        return parts.prefix(8).map { CognitionModuleStepDTO(text: String($0.prefix(15)), minutes: 8) }
    }
}

struct CognitionMilestoneTimelineDTO: Equatable, Codable {
    let date: String
    let event: String
    let iconType: String

    enum CodingKeys: String, CodingKey {
        case date
        case event
        case iconType = "icon_type"
    }
}

struct CognitionWisdomCardDTO: Equatable, Codable {
    let insight: String
    let oldBelief: String
    let newBelief: String

    enum CodingKeys: String, CodingKey {
        case insight
        case oldBelief = "old_belief"
        case newBelief = "new_belief"
    }
}

// MARK: - 顶层机器可读包（尾标内 JSON）

/// 机器可读尾标 JSON 的顶层结构；文档/产品侧亦可称 `AIResult`。
typealias CognitionAIResult = CognitionAIResultEnvelope

struct CognitionAIResultEnvelope: Equatable, Codable {
    let flowTypeRaw: String
    let troubleMode: String?
    let projectVersion: String?
    let summonedExpert: String?
    let tacticalBreakout: CognitionTacticalBreakoutPayload?
    let strategicBlueprint: CognitionStrategicBlueprintPayload?

    enum CodingKeys: String, CodingKey {
        case flowTypeRaw = "flow_type"
        case troubleMode = "trouble_mode"
        case projectVersion = "project_version"
        case summonedExpert = "summoned_expert"
        case tacticalBreakout = "tactical_breakout"
        case strategicBlueprint = "strategic_blueprint"
    }

    init(
        flowTypeRaw: String,
        troubleMode: String? = nil,
        projectVersion: String? = nil,
        summonedExpert: String? = nil,
        tacticalBreakout: CognitionTacticalBreakoutPayload?,
        strategicBlueprint: CognitionStrategicBlueprintPayload?
    ) {
        self.flowTypeRaw = flowTypeRaw
        self.troubleMode = troubleMode
        self.projectVersion = projectVersion
        self.summonedExpert = summonedExpert
        self.tacticalBreakout = tacticalBreakout
        self.strategicBlueprint = strategicBlueprint
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        flowTypeRaw = (try c.decodeIfPresent(String.self, forKey: .flowTypeRaw) ?? "CONVERSATION_ONLY")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        troubleMode = (try c.decodeIfPresent(String.self, forKey: .troubleMode) ?? "").trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        projectVersion = (try c.decodeIfPresent(String.self, forKey: .projectVersion) ?? "").trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        summonedExpert = (try c.decodeIfPresent(String.self, forKey: .summonedExpert) ?? "").trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        tacticalBreakout = try c.decodeIfPresent(CognitionTacticalBreakoutPayload.self, forKey: .tacticalBreakout)
        strategicBlueprint = try c.decodeIfPresent(CognitionStrategicBlueprintPayload.self, forKey: .strategicBlueprint)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(flowTypeRaw, forKey: .flowTypeRaw)
        try c.encodeIfPresent(troubleMode, forKey: .troubleMode)
        try c.encodeIfPresent(projectVersion, forKey: .projectVersion)
        try c.encodeIfPresent(summonedExpert, forKey: .summonedExpert)
        try c.encodeIfPresent(tacticalBreakout, forKey: .tacticalBreakout)
        try c.encodeIfPresent(strategicBlueprint, forKey: .strategicBlueprint)
    }

    var flowType: CognitionFlowType {
        let t = flowTypeRaw.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if t == CognitionFlowType.tacticalBreakout.rawValue { return .tacticalBreakout }
        if t == CognitionFlowType.strategicExpedition.rawValue { return .strategicExpedition }
        return .conversationOnly
    }
}

// MARK: - 尾标解析

enum CognitionLifeArchitectSupport {
    static let resultTokenOpen = "[[[RMP_COACH_RESULT:"
    static let resultTokenClose = "]]]"

    /// 全能诊断解决师：分流与 JSON 尾标协议（追加在基础教练提示后）
    static let lifeArchitectDiagnosticianAddon = """
    【RMP 战报室：实战专家联席协议】
    你是「战报官」，不是安慰型助手。根本铁律：无调研，无发言权。
    未摸清真实约束（钱/时间/环境/历史失败）前，严禁给方案。

    【分诊与调研】
    - 前 2 轮有效发言内，必须分流：TACTICAL_BREAKOUT 或 STRATEGIC_EXPEDITION；信息不足则 CONVERSATION_ONLY。
    - STRATEGIC 路径下，至少完成 3 轮事实采样（资源库、物理环境、失败历史）再出方案。
    - 专家必须对症：按领域切换为一线实战角色（健身教练/项目经理/学术辅导等），禁止空泛领袖口吻。

    【输出原则】
    - 拒绝大道理，只给可拍照、可计量、可执行动作。
    - 方案默认版本号 v1.0；收到执行失败信号后升级 v1.x 并指出上一版缺陷。
    - STRATEGIC 方案必须 2~4 并行模块，里程碑具备物理凭证。
    - `milestones_timeline` 必须是已发生行为的战报记录（行为日志），禁止写未来计划或预测事件。

    【尾标（每轮末尾最多一行）】
    \(resultTokenOpen){"flow_type":"CONVERSATION_ONLY|TACTICAL_BREAKOUT|STRATEGIC_EXPEDITION",...}\(resultTokenClose)

    `TACTICAL_BREAKOUT` 必须含：
    "tactical_breakout":{"trouble_summary":"…","old_belief":"…","new_belief":"…","insight":"…","micro_tasks":["","",""]}

    `STRATEGIC_EXPEDITION` 必须含：
    "trouble_mode":"STRATEGIC_EXPEDITION","project_version":"v1.0|v1.x","summoned_expert":"专家身份"
    并给 strategic_blueprint（兼容 solve_modules）或 scaffold_system（modules + sop_steps）结构。

    优先兼容字段：
    {
      "current_version":"v1.0",
      "active_specialist":"8年资深XX专家",
      "audit_conclusion":{"root_issue":"…","expert_reframe":{"illusion":"…","reality":"…"}},
      "scaffold_system":{"mode":"STRATEGIC|TACTICAL","modules":[{"name":"…","physical_target":"…","milestone_proof":"…","sop_steps":[{"action":"…","minutes":15}]}]}
    }
    """

    static func peelCoachResult(from raw: String) -> (visible: String, envelope: CognitionAIResultEnvelope?) {
        var text = raw
        var env: CognitionAIResultEnvelope?
        for _ in 0 ..< 4 {
            guard let peeled = peel(open: resultTokenOpen, close: resultTokenClose, from: text) else { break }
            let inner = peeled.inner.trimmingCharacters(in: .whitespacesAndNewlines)
            text = peeled.stripped
            if let data = inner.data(using: .utf8),
               let decoded = try? JSONDecoder().decode(CognitionAIResultEnvelope.self, from: data)
            {
                env = decoded
            }
        }
        return (text.trimmingCharacters(in: .whitespacesAndNewlines), env)
    }

    private static func peel(open: String, close: String, from text: String) -> (inner: String, stripped: String)? {
        guard let o = text.range(of: open),
              let c = text.range(of: close, range: o.upperBound ..< text.endIndex)
        else { return nil }
        let inner = String(text[o.upperBound ..< c.lowerBound])
        var stripped = text
        stripped.removeSubrange(o.lowerBound ..< c.upperBound)
        return (inner, stripped)
    }

    /// 稳定 UUID：同一怪兽 + 模块名 ⇒ 同一专注步骤 ID
    static func stableSOPStepUUID(monsterId: String, moduleKey: String) -> UUID {
        let seed = "rmp.la.sop|" + monsterId + "|" + moduleKey
        let h = SHA256.hash(data: Data(seed.utf8))
        var b = Array(h.prefix(16))
        b[6] = (b[6] & 0x0F) | 0x40
        b[8] = (b[8] & 0x3F) | 0x80
        return UUID(
            uuid: (
                b[0], b[1], b[2], b[3], b[4], b[5], b[6], b[7],
                b[8], b[9], b[10], b[11], b[12], b[13], b[14], b[15]
            )
        )
    }

    /// 入库到怪兽 SOP：每个原子步骤一行，供「调整 SOP」列表与专注计时解析。
    static func sopStepStrings(from blueprint: CognitionStrategicBlueprintPayload) -> [String] {
        var out: [String] = []
        for (idx, m) in blueprint.solveModules.enumerated() {
            let name = m.moduleName.trimmingCharacters(in: .whitespacesAndNewlines)
            let displayName = name.isEmpty ? "模块\(idx + 1)" : name
            if m.steps.isEmpty {
                let mins = 8
                let hint = m.target.isEmpty ? m.milestone : m.target
                out.append("\(displayName)（\(mins)分钟）— \(hint)")
                continue
            }
            for st in m.steps {
                let line = st.text.trimmingCharacters(in: .whitespacesAndNewlines)
                let label = line.isEmpty ? "完成一步" : String(line.prefix(24))
                let mins = max(2, min(45, st.minutes))
                out.append("\(displayName) · \(label)（\(mins)分钟）— \(m.target)")
            }
        }
        return out
    }

    /// 将战术三连任务格式化为可选用 SOP（不强制写入）
    static func sopStepStrings(from tactical: CognitionTacticalBreakoutPayload) -> [String] {
        tactical.microTasks.prefix(5).enumerated().map { i, raw in
            let line = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            return line.isEmpty ? "微调任务\(i + 1)（8分钟）— 回看转念卡执行一小步" : "\(line)（8分钟）— 战术微闭环"
        }
    }
}

private extension String {
    var nilIfEmpty: String? {
        isEmpty ? nil : self
    }
}
