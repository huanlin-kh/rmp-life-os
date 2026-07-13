//
//  SOPGenerator.swift
//  mylifeos
//
//  行动页「帮助 / SOP」逻辑大脑：DeepSeek Chat Completions（OpenAI 兼容）+ JSON 解析。
//

import Foundation

/// UI 绑定的原子步骤行（含勾选状态，不由 AI 返回）。
struct SOPAssistAtomStep: Identifiable, Equatable {
    let id: String
    var title: String
    var durationMinutes: Int
    var status: SOPAssistAtomStatus
    /// 难题对话「转为任务列表」写入的步骤。
    var isFromDialogue: Bool
    /// 与 `stages[i]` 中文案一致（或经程序归一）的专业阶段名；`nil` 时 UI 回退到均分桶。
    var belongsToStageName: String?
    /// 阶段唯一 ID（动态阶段引擎返回）；用于精确父子归属与补丁插入。
    var belongsToStageID: String?

    enum CodingKeys: String, CodingKey {
        case id, title, durationMinutes, status, isFromDialogue, belongsToStageName, belongsToStageID
        case belongs_to_stage_id
    }

    init(id: String = UUID().uuidString,
         title: String,
         durationMinutes: Int,
         status: SOPAssistAtomStatus,
         isFromDialogue: Bool = false,
         belongsToStageName: String? = nil,
         belongsToStageID: String? = nil) {
        self.id = id
        self.title = title
        self.durationMinutes = durationMinutes
        self.status = status
        self.isFromDialogue = isFromDialogue
        self.belongsToStageName = belongsToStageName
        self.belongsToStageID = belongsToStageID
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        title = try c.decode(String.self, forKey: .title)
        durationMinutes = try c.decode(Int.self, forKey: .durationMinutes)
        status = try c.decode(SOPAssistAtomStatus.self, forKey: .status)
        isFromDialogue = try c.decodeIfPresent(Bool.self, forKey: .isFromDialogue) ?? false
        belongsToStageName = try c.decodeIfPresent(String.self, forKey: .belongsToStageName)
        belongsToStageID =
            try c.decodeIfPresent(String.self, forKey: .belongsToStageID)
            ?? c.decodeIfPresent(String.self, forKey: .belongs_to_stage_id)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(title, forKey: .title)
        try c.encode(durationMinutes, forKey: .durationMinutes)
        try c.encode(status, forKey: .status)
        try c.encode(isFromDialogue, forKey: .isFromDialogue)
        try c.encodeIfPresent(belongsToStageName, forKey: .belongsToStageName)
        try c.encodeIfPresent(belongsToStageID, forKey: .belongsToStageID)
    }
}

extension SOPAssistAtomStep: Codable {}

struct SOPAssistStageDescriptor: Identifiable, Codable, Equatable {
    let id: String
    let name: String
}

enum SOPAssistAtomStatus: String, Equatable, Codable {
    case done
    case active
    case todo
}

enum SOPGenerator {
    private struct ChatMessage: Codable {
        let role: String
        let content: String
    }

    private struct ChatRequest: Encodable {
        let model: String
        let temperature: Double
        let messages: [ChatMessage]
        var stream: Bool?

        private enum CodingKeys: String, CodingKey {
            case model, temperature, messages, stream
        }

        func encode(to encoder: Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            try c.encode(model, forKey: .model)
            try c.encode(temperature, forKey: .temperature)
            try c.encode(messages, forKey: .messages)
            try c.encodeIfPresent(stream, forKey: .stream)
        }
    }

    private struct ChatResponse: Codable {
        struct Choice: Codable {
            struct Message: Codable { let role: String; let content: String }
            let message: Message
        }
        let choices: [Choice]
    }

    private struct StreamChunk: Codable {
        struct Choice: Codable {
            struct Delta: Codable { let content: String? }
            let delta: Delta
        }
        let choices: [Choice]
    }

    /// Wire：单条原子动作（主链路 / 对话摘录共用）。
    private struct DomainWireStep: Codable {
        let title: String?
        let taskTitle: String?
        let duration: Int?
        let belongsToStageName: String?
        let belongsToStageID: String?
        let targetStageID: String?

        private enum CodingKeys: String, CodingKey {
            case title, taskTitle, duration
            case belongsToStageName
            case belongs_to_stage_name
            case belongsToStageID
            case belongs_to_stage_id
            case targetStageID
            case target_stage_id
        }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            title = try c.decodeIfPresent(String.self, forKey: .title)
            taskTitle = try c.decodeIfPresent(String.self, forKey: .taskTitle)
            duration = try c.decodeIfPresent(Int.self, forKey: .duration)
            belongsToStageName =
                try c.decodeIfPresent(String.self, forKey: .belongsToStageName)
                ?? c.decodeIfPresent(String.self, forKey: .belongs_to_stage_name)
            belongsToStageID =
                try c.decodeIfPresent(String.self, forKey: .belongsToStageID)
                ?? c.decodeIfPresent(String.self, forKey: .belongs_to_stage_id)
            targetStageID =
                try c.decodeIfPresent(String.self, forKey: .targetStageID)
                ?? c.decodeIfPresent(String.self, forKey: .target_stage_id)
        }

        func encode(to encoder: Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            try c.encodeIfPresent(title, forKey: .title)
            try c.encodeIfPresent(taskTitle, forKey: .taskTitle)
            try c.encodeIfPresent(duration, forKey: .duration)
            try c.encodeIfPresent(belongsToStageName, forKey: .belongsToStageName)
            try c.encodeIfPresent(belongsToStageID, forKey: .belongsToStageID)
            try c.encodeIfPresent(targetStageID, forKey: .targetStageID)
        }
    }

    private struct DomainWireStage: Decodable {
        let stageID: String?
        let name: String
        let steps: [DomainWireStep]

        private enum CodingKeys: String, CodingKey {
            case stageID
            case stage_id
            case name
            case steps
        }

        /// 兼容「仅阶段名占位」的对话摘录旧格式。
        init(stageID: String? = nil, name: String, steps: [DomainWireStep] = []) {
            self.stageID = stageID
            self.name = name
            self.steps = steps
        }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            stageID = try c.decodeIfPresent(String.self, forKey: .stageID) ?? c.decodeIfPresent(String.self, forKey: .stage_id)
            name = try c.decode(String.self, forKey: .name)
            steps = try c.decodeIfPresent([DomainWireStep].self, forKey: .steps) ?? []
        }
    }

    private struct RealSOPPayload: Decodable {
        let stages: [DomainWireStage]
    }

    private struct CoachExtractPayload: Decodable {
        let stages: [DomainWireStage]?
        let steps: [DomainWireStep]

        enum CodingKeys: String, CodingKey {
            case stages, steps
        }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            if c.contains(.stages), !(try c.decodeNil(forKey: .stages)) {
                var unkeyed = try c.nestedUnkeyedContainer(forKey: .stages)
                var out: [DomainWireStage] = []
                while !unkeyed.isAtEnd {
                    if let title = try? unkeyed.decode(String.self) {
                        let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !t.isEmpty { out.append(DomainWireStage(name: t, steps: [])) }
                    } else {
                        out.append(try unkeyed.decode(DomainWireStage.self))
                    }
                }
                stages = out.isEmpty ? nil : out
            } else {
                stages = nil
            }
            steps = try c.decodeIfPresent([DomainWireStep].self, forKey: .steps) ?? []
        }
    }

    // MARK: - 阶段名归一 · 语义分配（领域专家链路）

    private static func normKey(_ s: String) -> String {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        return t
            .lowercased()
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "　", with: "")
    }

    /// 仅画布尚未拆解时占位（可被 AI / 摘录覆盖）。
    static let defaultProfessionalStagesForAssist: [String] = [
        "需求澄清", "方案设计", "执行落地",
    ]

    /// 规整为 3~6 个阶段；不足时补齐到 3，超出时截断到 6。
    private static func normalizeDynamicStages(_ raw: [String]) -> [String] {
        let cleaned = raw
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        if cleaned.isEmpty { return defaultProfessionalStagesForAssist }
        if cleaned.count >= 3, cleaned.count <= 6 { return cleaned }
        if cleaned.count > 6 { return Array(cleaned.prefix(6)) }
        var out = cleaned
        while out.count < 3 {
            out.append("阶段\(out.count + 1)")
        }
        return out
    }

    private static func levenshtein(_ a: String, _ b: String) -> Int {
        let A = Array(a)
        let B = Array(b)
        var dp = [[Int]](repeating: [Int](repeating: 0, count: B.count + 1), count: A.count + 1)
        for i in 0 ... A.count { dp[i][0] = i }
        for j in 0 ... B.count { dp[0][j] = j }
        for i in 1 ... A.count {
            for j in 1 ... B.count {
                let cost = A[i - 1] == B[j - 1] ? 0 : 1
                dp[i][j] = min(
                    dp[i - 1][j] + 1,
                    dp[i][j - 1] + 1,
                    dp[i - 1][j - 1] + cost
                )
            }
        }
        return dp[A.count][B.count]
    }

    /// 先做精确匹配索引；无则 substring；再无则小编辑距离命中。
    private static func directMatchStageIndex(_ belongs: String, _ stageNames: [String]) -> Int? {
        let bn = normKey(belongs)
        guard !bn.isEmpty else { return nil }
        for (i, s) in stageNames.enumerated() where normKey(s) == bn { return i }
        for (i, s) in stageNames.enumerated() {
            let sn = normKey(s)
            guard !sn.isEmpty else { continue }
            if sn.contains(bn) || bn.contains(sn) { return i }
        }
        var bestDist: Int?
        var bestIdx: Int?
        for (i, s) in stageNames.enumerated() {
            let d = levenshtein(bn, normKey(s))
            guard d <= 3 else { continue }
            if bestDist == nil || d < bestDist! {
                bestDist = d
                bestIdx = i
            }
        }
        return bestIdx
    }

    /// 标题 / 归因里出现典型词时，把步骤推向最合理的阶段关键词。
    private static func keywordAnchoredStageIndex(_ blobNorm: String, _ stageNames: [String]) -> Int? {
        struct Hint { let needles: [String]; let stageSubstrings: [String] }
        let hints: [Hint] = [
            Hint(needles: ["原型", "线框", "交互", "配色", "视觉", "figma", "sketch", "界面", "排版", "动效"], stageSubstrings: ["设计", "方案", "规划", "ui", "ux"]),
            Hint(needles: ["需求", "可行性", "调研", "对齐", "干系", "范围", "用户故事"], stageSubstrings: ["需求", "分析", "立项", "研究"]),
            Hint(needles: ["开发", "编码", "实现", "重构", "接口", "联调", "集成", "build", "api"], stageSubstrings: ["开发", "实现", "构建", "工程"]),
            Hint(needles: ["测试", "用例", "回归", "bug", "验收", "自测", "质量", "压测"], stageSubstrings: ["测试", "验证", "质量", "质检"]),
            Hint(needles: ["发布", "上线", "部署", "打包", "提审", "灰度", "运维", "交付"], stageSubstrings: ["发布", "上线", "交付", "运维"]),
        ]
        for h in hints {
            guard h.needles.contains(where: { blobNorm.contains(normKey($0)) }) else { continue }
            for (i, st) in stageNames.enumerated() {
                let sn = normKey(st)
                if h.stageSubstrings.contains(where: { sn.contains(normKey($0)) }) { return i }
            }
        }
        return nil
    }

    /// 将一条动作归属到 `stageNames` 的下标；**不丢弃**。
    static func allocateStageIndex(
        belongsRaw: String?,
        title: String,
        stageNames: [String]
    ) -> Int {
        let sc = max(1, stageNames.count)
        let blob = normKey((belongsRaw ?? "") + title)

        if let b = belongsRaw?.trimmingCharacters(in: .whitespacesAndNewlines), !b.isEmpty {
            if let j = directMatchStageIndex(b, stageNames) { return min(j, sc - 1) }
        }
        if let j = keywordAnchoredStageIndex(blob, stageNames) { return min(j, sc - 1) }
        if let b = belongsRaw?.trimmingCharacters(in: .whitespacesAndNewlines), !b.isEmpty {
            if let j = directMatchStageIndex(b, stageNames) { return min(j, sc - 1) }
        }
        if let j = keywordAnchoredStageIndex(normKey(title), stageNames) { return min(j, sc - 1) }

        return min(sc - 1, max(0, sc / 2))
    }

    /// 写入规范阶段名字符串（与 `stages` 数组完全一致）。
    private static func canonicalStageName(stageIndex: Int, stageNames: [String]) -> String {
        guard stageIndex >= 0, stageIndex < stageNames.count else { return stageNames.first ?? "" }
        return stageNames[stageIndex]
    }

    /// 供 UI：在任意当前 `stageNames` 下列出规范阶段名。
    static func snappedCanonicalStageName(belongsRaw: String?, title: String, stageNames: [String]) -> String {
        let idx = allocateStageIndex(belongsRaw: belongsRaw, title: title, stageNames: stageNames)
        return canonicalStageName(stageIndex: idx, stageNames: stageNames)
    }

    private static func wireTitle(_ w: DomainWireStep) -> String {
        let a = w.taskTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !a.isEmpty { return a }
        let b = w.title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return b
    }

    private static func wireMinutes(_ w: DomainWireStep) -> Int {
        max(1, w.duration ?? 8)
    }

    /// 主链路生成后：按归属阶段排序，并把 `belongsToStageName` 写成规范名。
    private static func buildSortedAtomsFromWires(_ wires: [DomainWireStep], stageNames: [String]) -> [SOPAssistAtomStep] {
        let sortedPairs = wires.enumerated().sorted { a, b in
            let ia = allocateStageIndex(
                belongsRaw: a.element.belongsToStageName,
                title: wireTitle(a.element),
                stageNames: stageNames
            )
            let ib = allocateStageIndex(
                belongsRaw: b.element.belongsToStageName,
                title: wireTitle(b.element),
                stageNames: stageNames
            )
            if ia != ib { return ia < ib }
            return a.offset < b.offset
        }
        return sortedPairs.map { pair in
            let w = pair.element
            let title = wireTitle(w)
            let mins = min(45, max(1, wireMinutes(w)))
            let idx = allocateStageIndex(belongsRaw: w.belongsToStageName, title: title, stageNames: stageNames)
            let canon = canonicalStageName(stageIndex: idx, stageNames: stageNames)
            return SOPAssistAtomStep(
                id: UUID().uuidString,
                title: title,
                durationMinutes: mins,
                status: .todo,
                isFromDialogue: false,
                belongsToStageName: canon,
                belongsToStageID: nil
            )
        }
    }

    /// 新主链路：直接消费「阶段内嵌步骤」父子结构，按阶段顺序平铺成 UI 可渲染列表。
    private static func buildAtomsFromNestedStages(_ stages: [DomainWireStage]) -> (stageDescriptors: [SOPAssistStageDescriptor], atoms: [SOPAssistAtomStep]) {
        var descriptors: [SOPAssistStageDescriptor] = []
        var atoms: [SOPAssistAtomStep] = []
        var seenStageNames = Set<String>()
        var seenTitles = Set<String>()

        for stage in stages {
            let stageName = stage.name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !stageName.isEmpty else { continue }
            guard !seenStageNames.contains(normKey(stageName)) else { continue }
            seenStageNames.insert(normKey(stageName))

            let stageIDRaw = stage.stageID?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let stageID = stageIDRaw.isEmpty ? UUID().uuidString : stageIDRaw
            descriptors.append(SOPAssistStageDescriptor(id: stageID, name: stageName))

            for wire in stage.steps {
                let title = wireTitle(wire).trimmingCharacters(in: .whitespacesAndNewlines)
                guard !title.isEmpty, !seenTitles.contains(title) else { continue }
                seenTitles.insert(title)
                atoms.append(
                    SOPAssistAtomStep(
                        id: UUID().uuidString,
                        title: title,
                        durationMinutes: min(45, max(1, wireMinutes(wire))),
                        status: .todo,
                        isFromDialogue: false,
                        belongsToStageName: stageName,
                        belongsToStageID: stageID
                    )
                )
            }
        }
        if let first = atoms.indices.first {
            atoms[first].status = .active
        }
        return (descriptors, atoms)
    }

    /// 对话补丁：插入到「该阶段块」末尾之后（无同阶段则顶到更高阶段前）。
    static func insertionIndexForAllocatedStage(
        _ stageIdx: Int,
        in steps: [SOPAssistAtomStep],
        stageNames: [String]
    ) -> Int {
        let sc = max(1, stageNames.count)
        let target = min(max(0, stageIdx), sc - 1)
        var lastSame = -1
        for (i, st) in steps.enumerated() {
            let si = allocateStageIndex(belongsRaw: st.belongsToStageName, title: st.title, stageNames: stageNames)
            if si == target { lastSame = i }
        }
        if lastSame >= 0 { return min(lastSame + 1, steps.count) }
        for (i, st) in steps.enumerated() {
            let si = allocateStageIndex(belongsRaw: st.belongsToStageName, title: st.title, stageNames: stageNames)
            if si > target { return i }
        }
        return steps.count
    }

    // MARK: - Public

    /// 路径 B（导师流式回复）末行前缀；须与 `SOPAIService` 的 Prompt、`splitCoachAssistantBody` 保持一致。
    static let coachActionMarker = "<<<ACTION>>>"

    /// 将助手全文拆成展示用正文（不含标记行后半段起的「行动短语」）与标记后的单行短语（供一键写入步骤列表）。
    static func splitCoachAssistantBody(_ raw: String) -> (visibleBody: String, actionPhrase: String?) {
        let full = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let r = full.range(of: coachActionMarker) else {
            return (full, nil)
        }
        let before = full[..<r.lowerBound].trimmingCharacters(in: .whitespacesAndNewlines)
        let after = full[r.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines)
        let phrase: String? = after.isEmpty ? nil : String(after)
        return (String(before), phrase)
    }

    /// 调用真实 API，解析 JSON；失败则 `throws`（不写死示例文案）。
    static func generateRealSOP(taskName: String) async throws -> (stages: [SOPAssistStageDescriptor], steps: [SOPAssistAtomStep]) {
        guard let apiKey = resolvedAPIKey(), !apiKey.isEmpty else {
            throw SOPGeneratorError.missingAPIKey
        }

        let sys = """
        你是资深领域顾问与流程架构师。你必须从零分析任务，不得套用固定模板。
        只输出一段合法 JSON（不要 markdown、不要解释）。

        【动态阶段引擎】
        - 不要预设阶段数量和名称。
        - 深入分析任务后，自然拆解为 3 到 6 个核心阶段。
        - 阶段名必须是该领域可识别的专业术语，禁止「准备/执行/收尾」等泛化词。

        【父子层级结构（严格）】
        - 顶层只允许 `stages` 数组。
        - 每个 stage 对象必须包含：`stage_id`、`name`、`steps`。
        - `steps` 必须直接嵌套在所属 stage 下，禁止输出顶层扁平 steps。
        - 每个 step 需包含：`taskTitle` 或 `title`，以及整数 `duration`（2~45 分钟）。

        输出形状：
        {"stages":[{"stage_id":"s1","name":"专业阶段名","steps":[{"taskTitle":"动词开头动作","duration":8}]}]}
        """

        let user = "任务名称：\(taskName)\n请按该任务领域做原生分析，生成 3~6 个核心阶段，并在每个阶段内直接给出该阶段步骤。"

        let body = ChatRequest(
            model: APIConfig.deepSeekChatModel,
            temperature: 0.35,
            messages: [
                ChatMessage(role: "system", content: sys),
                ChatMessage(role: "user", content: user),
            ]
        )

        let data = try await postChat(body: body, apiKey: apiKey, timeout: 35)
        let chat = try JSONDecoder().decode(ChatResponse.self, from: data)
        guard let raw = chat.choices.first?.message.content else {
            throw SOPGeneratorError.emptyResponse
        }

        let cleaned = stripCodeFence(raw)
        guard let jsonData = cleaned.data(using: .utf8) else {
            throw SOPGeneratorError.invalidJSON
        }

        let payload = try JSONDecoder().decode(RealSOPPayload.self, from: jsonData)
        let normalizedNames = normalizeDynamicStages(payload.stages.map(\.name))
        let filteredStages = payload.stages.filter { st in
            normalizedNames.contains { normKey($0) == normKey(st.name) }
        }
        let result = buildAtomsFromNestedStages(filteredStages)
        guard result.stageDescriptors.count >= 3, result.stageDescriptors.count <= 6, !result.atoms.isEmpty else {
            throw SOPGeneratorError.invalidJSON
        }
        return (result.stageDescriptors, result.atoms)
    }

    /// 深度教练模式：多轮诊断；`priorVisibleMessages` 为当前用户输入之前的可见对话（user/assistant 交替）。
    /// `onChunk` 在主线程被调用。
    static func solveProblemStreaming(
        userMessage: String,
        taskName: String,
        stages: [String],
        stepTitles: [String],
        currentStepOneBased: Int,
        totalSteps: Int,
        currentStepTitle: String,
        priorVisibleMessages: [DifficultCoachChatMessage],
        onChunk: @escaping @Sendable (String) -> Void
    ) async throws {
        guard let apiKey = resolvedAPIKey(), !apiKey.isEmpty else {
            throw SOPGeneratorError.missingAPIKey
        }

        let ctxStages = stages.joined(separator: " / ")
        let ctxSteps = stepTitles.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "\n")
        let stepTitleLine = currentStepTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let safeStepTitle = stepTitleLine.isEmpty ? "（未命名步骤）" : stepTitleLine
        let isOpeningTurn = priorVisibleMessages.isEmpty

        var sys = """
        你是一位顶级效率教练。面对用户的困难，你的首要任务不是直接给答案，而是通过「先问后答」找到问题根源。

        【对话策略】
        第一轮（背景调查）：用户描述困难后，先弄清业务背景与操作细节（数据形态、工具与环境、当前进度、原始材料状态等）。本轮以追问为主，不要长篇罗列方案。
        第二轮（挖掘卡点）：结合用户补充，判断主导障碍属于：认知不清（不知道怎么做）、工具不熟（不会用具体功能）、情绪抵触（压力、拖延、畏难）中的一种或混合；继续收窄，仍优先提问而非直接给终点答案。
        第三轮（给药方）：当信息已足够判断时，输出：① 恰好 1 条认知层面的建议（视角、原则或判断标准）；② 恰好 3 条「现在就能做」的微动作（每条 5–10 分钟内可完成，动词开头，具体可验证）。此轮不必再提问，除非用户明确表示仍完全卡住。

        【输出约束】
        - 语言专业、克制、有启发性；避免空洞鸡汤。
        - 处于第一、二轮时，整条回复中的「问句」合计不得超过 3 个（含句末问号与需用户选择作答的问法）。
        - 不要输出 JSON；不要使用 markdown 代码块。

        【任务与步骤上下文（勿向用户复述本段标题或标签）】
        任务名：\(taskName)
        阶段概览：\(ctxStages.isEmpty ? "（尚无）" : ctxStages)
        当前步骤清单：
        \(ctxSteps.isEmpty ? "（尚无）" : ctxSteps)
        用户当前处于第 \(currentStepOneBased) 步（共 \(max(1, totalSteps)) 步），该步标题：「\(safeStepTitle)」。用户在此步执行 SOP 时遇到困难，请据此衔接对话。
        """

        if isOpeningTurn {
            sys += """

            【内部提醒·勿在回复中引用或复述本句】当前用户刚刚开始本段「难题对话」，请从第一轮背景调查切入（最多 3 个问题）。
            """
        }

        var apiMessages: [ChatMessage] = [ChatMessage(role: "system", content: sys)]
        for m in priorVisibleMessages {
            let role = m.role == .user ? "user" : "assistant"
            apiMessages.append(ChatMessage(role: role, content: m.content))
        }
        apiMessages.append(ChatMessage(role: "user", content: userMessage))

        var reqBody = ChatRequest(
            model: APIConfig.deepSeekChatModel,
            temperature: 0.42,
            messages: apiMessages
        )
        reqBody.stream = true

        guard let url = URL(string: APIConfig.deepSeekChatCompletionsURL),
              let encoded = try? JSONEncoder().encode(reqBody)
        else { throw SOPGeneratorError.network }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        req.httpBody = encoded
        req.timeoutInterval = 60

        let (bytes, response): (URLSession.AsyncBytes, URLResponse)
        do {
            (bytes, response) = try await APIConfig.deepSeekURLSession.bytes(for: req)
        } catch {
            throw APIConfig.AIHTTPError.transport(underlying: error, provider: .deepSeek)
        }
        guard let http = response as? HTTPURLResponse, (200 ..< 300).contains(http.statusCode) else {
            let code = (response as? HTTPURLResponse)?.statusCode ?? -1
            throw APIConfig.AIHTTPError.badStatus(code: code, summary: nil, provider: .deepSeek)
        }

        for try await line in bytes.lines {
            guard line.hasPrefix("data: ") else { continue }
            let payload = String(line.dropFirst(6)).trimmingCharacters(in: .whitespaces)
            if payload == "[DONE]" { break }
            guard let d = payload.data(using: .utf8),
                  let chunk = try? JSONDecoder().decode(StreamChunk.self, from: d),
                  let piece = chunk.choices.first?.delta.content
            else { continue }
            await MainActor.run { onChunk(piece) }
        }
    }

    /// 对话摘录：**每条**须有 `belongsToStageName`；可选附带 `stages`（5 条）用于占位阶段未被定义时写入。
    static func coachDialogToAssistSteps(
        messages: [DifficultCoachChatMessage],
        taskName: String,
        workflowStages: [SOPAssistStageDescriptor]
    ) async throws -> (steps: [SOPAssistAtomStep], replacementStages: [SOPAssistStageDescriptor]?) {
        guard let apiKey = resolvedAPIKey(), !apiKey.isEmpty else {
            throw SOPGeneratorError.missingAPIKey
        }
        let trimmed = messages.filter { !$0.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        guard !trimmed.isEmpty else { throw SOPGeneratorError.emptyResponse }

        let transcript = trimmed.map { m in
            let tag = m.role == .user ? "用户" : "教练"
            return "\(tag)：\(m.content.trimmingCharacters(in: .whitespacesAndNewlines))"
        }.joined(separator: "\n\n")

        let stageLedger: String = {
            if workflowStages.isEmpty {
                return "当前尚无阶段。请先生成 3~6 个专业阶段（`stages` 数组，含 `stage_id`、`name`、`steps`），再给 `steps`。"
            }
            let line = workflowStages.enumerated()
                .map { "\($0.offset + 1). [\($0.element.id)] \($0.element.name)" }
                .joined(separator: "；")
            return "现有阶段如下：\(line)。你输出的每条 steps 必须提供 `target_stage_id`，且值必须取自上述 ID。"
        }()

        let sys = """
        你是项目管理助理，要把聊天中的可执行结论落成「带阶段归属」的 JSON。
        **只输出**合法 JSON（无 markdown）。
        \(stageLedger)

        顶层：`{"stages"? :[{"stage_id":"s1","name":"阶段名","steps":[...]}], "steps":[{"taskTitle"或"title":"动词开头动作","duration":整数分钟,"target_stage_id":"阶段ID"}, ...]}`
        • `steps` 至少 1 条至多 14 条；duration 区间 2～45；
        • 若已提供现有阶段，禁止新建阶段名，必须把新动作补丁到最合适的现有阶段 ID；
        • 若未提供现有阶段，可先输出 3~6 个新阶段后再给 steps。
        """

        let user = "任务名提示：\(taskName)\n\n聊天记录：\n\n\(transcript)"

        let body = ChatRequest(
            model: APIConfig.deepSeekChatModel,
            temperature: 0.35,
            messages: [
                ChatMessage(role: "system", content: sys),
                ChatMessage(role: "user", content: user),
            ]
        )

        let data = try await postChat(body: body, apiKey: apiKey, timeout: 45)
        let chat = try JSONDecoder().decode(ChatResponse.self, from: data)
        guard let raw = chat.choices.first?.message.content else {
            throw SOPGeneratorError.emptyResponse
        }
        let cleaned = stripCodeFence(raw)
        guard let jsonData = cleaned.data(using: .utf8) else {
            throw SOPGeneratorError.invalidJSON
        }
        let payload = try JSONDecoder().decode(CoachExtractPayload.self, from: jsonData)

        let stagePool: [SOPAssistStageDescriptor]
        let replacementStages: [SOPAssistStageDescriptor]?
        if let st = payload.stages, !st.isEmpty {
            let built = normalizeDynamicStages(st.map(\.name)).enumerated().map { idx, n in
                let stageID: String = {
                    guard idx < st.count else { return UUID().uuidString }
                    let candidate = st[idx].stageID?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    return candidate.isEmpty ? UUID().uuidString : candidate
                }()
                return SOPAssistStageDescriptor(id: stageID, name: n)
            }
            stagePool = built
            replacementStages = built
        } else if !workflowStages.isEmpty {
            stagePool = workflowStages
            replacementStages = nil
        } else {
            let fallback = normalizeDynamicStages(defaultProfessionalStagesForAssist)
            stagePool = fallback.enumerated().map { SOPAssistStageDescriptor(id: "fallback-\($0.offset + 1)", name: $0.element) }
            replacementStages = stagePool
        }

        var seen = Set<String>()
        let rawSteps = payload.steps.filter {
            let t = wireTitle($0).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !t.isEmpty else { return false }
            if seen.contains(t) { return false }
            seen.insert(t)
            return true
        }
        guard !rawSteps.isEmpty else { throw SOPGeneratorError.invalidJSON }

        let atoms: [SOPAssistAtomStep] = rawSteps.map { w in
            let title = wireTitle(w)
            let mins = min(45, max(2, wireMinutes(w)))
            let explicitStageID = w.targetStageID?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let stageByID = stagePool.first(where: { $0.id == explicitStageID })
            let resolvedStage: SOPAssistStageDescriptor
            if let stageByID {
                resolvedStage = stageByID
            } else {
                let names = stagePool.map(\.name)
                let idx = allocateStageIndex(belongsRaw: w.belongsToStageName, title: title, stageNames: names)
                resolvedStage = stagePool[min(max(0, idx), max(0, stagePool.count - 1))]
            }
            return SOPAssistAtomStep(
                id: UUID().uuidString,
                title: title,
                durationMinutes: mins,
                status: .todo,
                isFromDialogue: false,
                belongsToStageName: resolvedStage.name,
                belongsToStageID: resolvedStage.id
            )
        }
        return (atoms, replacementStages)
    }

    // MARK: - Internals

    enum SOPGeneratorError: LocalizedError {
        case missingAPIKey
        case emptyResponse
        case invalidJSON
        case network

        var errorDescription: String? {
            switch self {
            case .missingAPIKey: return "未配置 DeepSeek API Key（请检查 APIConfig）"
            case .emptyResponse: return "AI 未返回内容"
            case .invalidJSON: return "无法解析 AI 返回的 JSON"
            case .network: return "网络请求失败"
            }
        }
    }

    private static func postChat(body: ChatRequest, apiKey: String, timeout: TimeInterval) async throws -> Data {
        guard let url = URL(string: APIConfig.deepSeekChatCompletionsURL) else {
            throw SOPGeneratorError.network
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        req.httpBody = try JSONEncoder().encode(body)
        req.timeoutInterval = timeout
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await APIConfig.deepSeekURLSession.data(for: req)
        } catch {
            throw APIConfig.AIHTTPError.transport(underlying: error, provider: .deepSeek)
        }
        guard let http = response as? HTTPURLResponse else {
            throw APIConfig.AIHTTPError.badStatus(code: -1, summary: nil, provider: .deepSeek)
        }
        guard (200 ..< 300).contains(http.statusCode) else {
            let summary = APIConfig.deepSeekErrorSummary(from: data)
            throw APIConfig.AIHTTPError.badStatus(code: http.statusCode, summary: summary, provider: .deepSeek)
        }
        return data
    }

    private static func resolvedAPIKey() -> String? {
        APIConfig.resolvedAPIKey()
    }

    private static func stripCodeFence(_ text: String) -> String {
        var s = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("```") {
            s = s.replacingOccurrences(of: "```json", with: "")
                .replacingOccurrences(of: "```", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return s
    }
}
