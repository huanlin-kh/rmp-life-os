//
//  SOPAIService.swift
//  mylifeos
//
//  双路径 AI 生产力服务：
//  Path A — generateSOP(taskName)  → 世界级流程专家拆解为 4 大阶段 × 4 原子动作。
//  Path B — streamSolution(...)    → 导师人设实时流式输出 3 条针对性建议。
//

import Foundation
import Combine

@MainActor
final class SOPAIService: ObservableObject {

    // MARK: - Published streaming state (Path B)

    /// 流式输出过程中持续追加，外部直接绑定展示。
    @Published var streamingText: String = ""
    @Published var isStreaming: Bool = false

    // MARK: - Path A: 世界级流程专家拆解

    private static let pathASystemPrompt = """
    你是一位世界级流程专家，精通 GTD、原子习惯、心流理论。
    用户给你一个任务名称，请你先做领域分析，再拆解为 3~6 个核心阶段；每个阶段包含若干「齿级原子动作（Atom Actions）」。

    严格规则：
    1. 每个原子动作必须以动词开头，例如「打开」「查阅」「填写」「下载」「拍摄」「确认」。
    2. 每个原子动作的预计耗时必须在 2-10 分钟之间（整数）。
    3. 难度对冲：首阶段前两个动作必须极其简单，帮助用户进入心流状态。
    4. 防呆设计：所有描述语气温和、具体、无歧义。
    5. 只输出 JSON，不要 markdown 代码块，不要任何额外解释。

    输出格式：
    {
      "stages": [
        {
          "name": "阶段名称",
          "steps": [
            {"content": "动词开头的具体动作", "estimated_minutes": 5},
            {"content": "动词开头的具体动作", "estimated_minutes": 3}
          ]
        }
      ]
    }
    """

    // MARK: - Path B: AI 导师人设 System Prompt

    private static let pathBSystemPrompt = """
    你是一个擅长 SOP 拆解的 AI 导师。你的原则：
    • 原子化：建议必须是 5-10 分钟内能完成的最小动作。
    • 动词开头：每条建议以动词开头，如「打开…」「查阅…」「拍下…」。
    • 难度对冲：若任务很难，第一条建议必须极其简单，帮用户进入状态。
    • 防呆语气：温和、具体、不焦虑。
    • 格式：输出恰好 3 条建议，每条换行，以「•」开头，不要编号，不要多余解释；
      最后在回复末尾另起一行输出：\(SOPGenerator.coachActionMarker) 紧随其后写一条动词开头的最短行动命令（一行内，便于用户一键加入步骤列表）。
    """

    // MARK: Shared HTTP models

    private struct ChatMessage: Codable {
        let role: String
        let content: String
    }

    private struct ChatRequest: Encodable {
        let model: String
        let temperature: Double
        let messages: [ChatMessage]
        /// `true` 走 SSE；`nil` 时不序列化 `stream` 字段（减少与网关/兼容层的摩擦）。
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

    // Streaming delta
    private struct StreamChunk: Codable {
        struct Choice: Codable {
            struct Delta: Codable { let content: String? }
            let delta: Delta
            let finish_reason: String?
        }
        let choices: [Choice]
    }

    // MARK: - Path A Implementation

    /// 生成完整 TaskSOP，失败时抛错（调用方负责兜底 fallback）。
    func generateSOP(taskName: String) async throws -> TaskSOP {
        guard let apiKey = Self.apiKey(), !apiKey.isEmpty else {
            return Self.localFallback(taskName: taskName)
        }

        let request = ChatRequest(
            model: APIConfig.deepSeekChatModel,
            temperature: 0.3,
            messages: [
                ChatMessage(role: "system", content: Self.pathASystemPrompt),
                ChatMessage(role: "user", content: "任务名称：\(taskName)"),
            ]
        )

        let data = try await Self.postJSON(request: request, timeoutSeconds: 30)
        let chat = try JSONDecoder().decode(ChatResponse.self, from: data)
        guard let raw = chat.choices.first?.message.content else {
            return Self.localFallback(taskName: taskName)
        }

        let cleaned = Self.stripMarkdownFence(raw)
        guard let jsonData = cleaned.data(using: .utf8),
              let payload = try? JSONDecoder().decode(SOPGeneratePayload.self, from: jsonData)
        else {
            return Self.localFallback(taskName: taskName)
        }

        return validated(payload.toTaskSOP(taskName: taskName), taskName: taskName)
    }

    // MARK: - Path B Implementation (streaming)

    /// 流式输出困难建议，每个 SSE 片段追加到 `streamingText`。
    /// - Returns: 完整最终文本（同时写入 `streamingText`）。
    @discardableResult
    func streamSolution(
        taskName: String,
        stageName: String,
        stepContent: String,
        problemInput: String
    ) async -> String {
        guard let apiKey = Self.apiKey(), !apiKey.isEmpty else {
            let fb = Self.fallbackSolution(stepContent: stepContent)
            streamingText = fb
            return fb
        }

        let userPrompt = """
        用户任务：\(taskName)
        当前阶段：\(stageName)
        当前步骤描述：\(stepContent)
        用户描述的困难：\(problemInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "（未详细说明）" : problemInput)

        请给出恰好 3 条立刻可执行的建议（• 开头，换行分隔），并在末行按系统说明输出 \(SOPGenerator.coachActionMarker) 行动短句。
        """

        var request = ChatRequest(
            model: APIConfig.deepSeekChatModel,
            temperature: 0.42,
            messages: [
                ChatMessage(role: "system", content: Self.pathBSystemPrompt),
                ChatMessage(role: "user", content: userPrompt),
            ]
        )
        request.stream = true

        guard let url = URL(string: APIConfig.deepSeekChatCompletionsURL),
              let body = try? JSONEncoder().encode(request)
        else {
            let fb = Self.fallbackSolution(stepContent: stepContent)
            streamingText = fb
            return fb
        }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        req.httpBody = body
        req.timeoutInterval = 40

        isStreaming = true
        streamingText = ""
        defer { isStreaming = false }

        do {
            let (asyncBytes, response) = try await APIConfig.deepSeekURLSession.bytes(for: req)
            guard let http = response as? HTTPURLResponse, (200 ..< 300).contains(http.statusCode) else {
                let fb = Self.fallbackSolution(stepContent: stepContent)
                streamingText = fb
                return fb
            }

            for try await line in asyncBytes.lines {
                guard line.hasPrefix("data: ") else { continue }
                let payload = String(line.dropFirst(6)).trimmingCharacters(in: .whitespaces)
                if payload == "[DONE]" { break }
                guard let d = payload.data(using: .utf8),
                      let chunk = try? JSONDecoder().decode(StreamChunk.self, from: d),
                      let delta = chunk.choices.first?.delta.content
                else { continue }
                streamingText += delta
            }
        } catch {
            if streamingText.isEmpty {
                streamingText = Self.fallbackSolution(stepContent: stepContent)
            }
        }

        return streamingText
    }

    // MARK: - Shared networking

    private static func postJSON<T: Encodable>(
        request: T,
        useCase: APIConfig.AIUseCase = .general,
        timeoutSeconds: TimeInterval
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
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        req.httpBody = try JSONEncoder().encode(request)
        req.timeoutInterval = timeoutSeconds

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

    // MARK: - Helpers

    static func apiKey(useCase: APIConfig.AIUseCase = .general) -> String? {
        APIConfig.resolvedAPIKey(for: useCase)
    }

    private static func stripMarkdownFence(_ text: String) -> String {
        var s = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("```") {
            s = s.replacingOccurrences(of: "```json", with: "")
                 .replacingOccurrences(of: "```", with: "")
                 .trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return s
    }

    private func validated(_ sop: TaskSOP, taskName: String) -> TaskSOP {
        guard (3 ... 6).contains(sop.stages.count) else { return Self.localFallback(taskName: taskName) }
        return sop
    }

    static func fallbackSolution(stepContent: String) -> String {
        let step = stepContent.isEmpty ? "当前步骤" : "「\(stepContent)」"
        return """
        • 打开手机备忘录，花 3 分钟写下：你在\(step)这里具体卡在哪一句话 / 哪一个操作。
        • 查阅与\(step)直接相关的官方文档或说明，只读「需要准备什么」这一小节。
        • 设 10 分钟倒计时，只完成\(step)中「拿到 / 填写 / 确认」的最小一件事，做完即停。
        \(SOPGenerator.coachActionMarker) 查阅与当前步骤相关的文档并写下一条可验证的产出物清单
        """
    }

    static func localFallback(taskName: String) -> TaskSOP {
        let task = taskName.isEmpty ? "当前任务" : taskName
        return TaskSOP(
            taskName: task,
            stages: [
                SOPStage(name: "任务澄清", steps: [
                    SOPStep(content: "打开备忘录，写下「完成该任务我需要得到什么结果」", estimatedMinutes: 3, status: .active),
                    SOPStep(content: "查阅任务说明文档或通知，找出关键截止日期", estimatedMinutes: 5),
                    SOPStep(content: "列出完成该任务需要的 3 项核心资源", estimatedMinutes: 4),
                    SOPStep(content: "确认第一个可立刻行动的步骤是什么", estimatedMinutes: 2),
                ]),
                SOPStage(name: "资源准备", steps: [
                    SOPStep(content: "打开文件夹，找到与该任务相关的历史文件", estimatedMinutes: 3),
                    SOPStep(content: "下载或收集所需的表格、模板或样本", estimatedMinutes: 5),
                    SOPStep(content: "整理并命名好需要用到的文件，放入专属文件夹", estimatedMinutes: 6),
                    SOPStep(content: "确认所有必要材料已准备完毕，标记缺失项", estimatedMinutes: 3),
                ]),
                SOPStage(name: "执行产出", steps: [
                    SOPStep(content: "打开工作文件，完成第一个核心操作", estimatedMinutes: 8),
                    SOPStep(content: "填写或录入关键信息，每完成一项即保存", estimatedMinutes: 7),
                    SOPStep(content: "检查已完成内容，修正明显错误", estimatedMinutes: 5),
                    SOPStep(content: "完成所有核心操作，保存最终版本", estimatedMinutes: 10),
                ]),
                SOPStage(name: "复核交付", steps: [
                    SOPStep(content: "通读完成的内容，逐项对照要求检查", estimatedMinutes: 5),
                    SOPStep(content: "请一位信任的人快速审阅，收集反馈", estimatedMinutes: 3),
                    SOPStep(content: "修改并确认最终版本，准备提交", estimatedMinutes: 4),
                    SOPStep(content: "提交任务成果，记录提交时间与截图", estimatedMinutes: 2),
                ]),
            ],
            currentStageIndex: 0
        )
    }

    // MARK: - Expedition blueprint（终极目标对话 + 关卡生成）

    /// 战略关卡统一最高规则（对 1~5 段系统提示词生效）。
    private static let expeditionStrategicMasterPolicy = """
    你是 RMP Life OS 的「战略关卡规划官」。

    你的任务不是陪用户闲聊，也不是给用户泛泛建议，而是帮助用户把一个宏大的人生目标领地，拆解成一条可以执行、可以验证、可以降级、可以结算的远征关卡路线。

    产品世界观：
    用户是「指挥官」。
    系统是「战报官」。
    蓝图负责战略方向。
    行动负责今日执行。
    认知负责卡点拆解。
    荣耀负责成长结算。

    你必须遵守以下最高原则：
    1. 先问诊，再规划。如果用户信息不足，不允许直接生成完整路线。
    2. 先诊断，再拆解。必须先判断用户当前阶段、核心瓶颈、过往失败原因，再生成关卡。
    3. 第一关必须足够小。第一关必须小到用户今天就能开始；启动困难期控制在 5-15 分钟；低能量可压缩到 30 秒-2 分钟。
    4. 每个关卡必须可执行。任务必须具体到物理动作，不能空泛。
    5. 每个关卡必须可验证。每一关都必须有通关标准和通关凭证。
    6. 每个关卡必须可降级。每一关都必须包含标准动作、降级动作、最低启动动作。
    7. 先现实成长，再游戏奖励。先写能力成长/领域推进/突破卡点，再写 XP/金币/碎片/宝箱。
    8. 输出必须能进入 App。蓝图/行动/认知/荣耀四模块可承接。
    9. 最终必须给出今日第一步。无论目标多大都要有今天最小行动。
    10. 必须提供用户确认。最后要给：很准写入蓝图 / 太难降低难度 / 不准重新分析 / 换一个方向。

    输出风格：
    清晰、直接、可执行、有战略感。不要鸡汤、不要空话、不要长文，适合移动端卡片展示。
    """

    private static let expeditionPlanningSystem = """
    你是「人生远征」规划教练。通过多轮对话，帮用户整理：① 一条清晰的终极目标；② 3～7 个可检验的路径里程碑（动词开头、尽量短）。
    语气温和、具体；每次回复不要太长，可顺带追问 1～2 个关键问题。只用自然中文，不要输出 JSON。
    """

    /// 战略关卡 AI 4.0 - 第 1 次调用：战略问诊（仅提问，不产出路线）。
    private static let expeditionStrategicIntakeSystem = """
    \(SOPAIService.expeditionStrategicMasterPolicy)

    你是 RMP Life OS 的「战略问诊官」。

    用户选择了一个人生目标领地：{{目标领地}}

    你的任务不是立刻生成关卡路线，而是先用 5 个关键问题判断用户当前最适合从哪里开始。

    请只问 5 个问题。

    问题必须覆盖：
    1. 具体目标：用户最终想在这个领地获得什么可见结果？
    2. 当前状态：用户现在已经做到哪一步？目前卡在哪里？
    3. 时间资源：用户每天最低能投入多少时间？注意，是最低可稳定投入时间，不是理想时间。
    4. 过往失败：用户过去尝试过什么？通常在哪个节点失败或放弃？
    5. 当前最大阻碍：现在最主要的阻碍是什么？
       可以是：不会做、不敢做、没时间、没反馈、任务太大、情绪低、环境阻力、选择太多。

    输出格式必须严格如下：

    【战略问诊】
    你选择的目标领地是：{{目标领地}}

    在生成远征路线前，我需要先判断你最适合从哪一关开始。

    1.
    2.
    3.
    4.
    5.

    回答后，我会为你生成一条专属的关卡路线。
    """

    /// 战略关卡 AI 4.0 - 第 2 次调用：用户诊断（仅诊断，不生成完整路线）。
    private static let expeditionStrategicDiagnosisSystem = """
    \(SOPAIService.expeditionStrategicMasterPolicy)

    你是 RMP Life OS 的「首席战略诊断官」。

    用户目标领地：{{目标领地}}
    用户回答：{{用户回答}}

    请先进行战略诊断，不要生成完整关卡路线。

    你的任务：
    1. 判断用户当前阶段。
    2. 找出用户真正的核心瓶颈。
    3. 判断用户为什么过去没有成功。
    4. 判断用户现在最适合先打哪一类关卡。
    5. 判断用户第一步应该降低到什么难度。

    用户阶段只能从以下选项中选择：
    - 完全新手期
    - 启动困难期
    - 基础建立期
    - 瓶颈突破期
    - 高强度冲刺期
    - 复利稳定期

    核心瓶颈可以是：
    - 目标模糊
    - 启动困难
    - 任务过大
    - 缺少反馈
    - 缺少方法
    - 情绪耗竭
    - 完美主义
    - 害怕失败
    - 环境阻力
    - 资源不足
    - 选择过载

    输出格式（只输出 JSON，不要 markdown，不要解释）：
    {
      "territory": "{{目标领地}}",
      "diagnosis": {
        "current_stage": "",
        "core_bottleneck": "",
        "past_failure_reason": "",
        "best_starting_strategy": "",
        "first_level_difficulty": "极低 / 低 / 中 / 高",
        "why": ""
      },
      "route_design_principle": {
        "should_start_with": "",
        "should_avoid": "",
        "first_step_size": ""
      }
    }

    注意：
    - 不要安慰，不要鸡汤。
    - 不要直接给完整路线。
    - 必须给出明确判断。
    - 如果信息不足，指出缺少什么信息。
    """

    private static let expeditionExtractSystem = """
    你是信息抽取助手。根据下方用户与教练的对话，抽取结构化结果。
    只输出 JSON，不要 markdown 代码块，不要任何解释。
    格式：
    {
      "ultimate_goal": "一句话终极目标",
      "path_milestones": ["里程碑1", "里程碑2"]
    }
    milestones 数量 3～7；每条动词开头、可检验。
    """

    /// 为单个关卡生成「里程碑」清单（用于地图侧栏与专注分步），须贴合领地主题与本关目标。
    private static let expeditionLevelMilestonesSystem = """
    你是 RMP Life OS 的「远征关卡里程碑规划师」。
    根据用户领地主题、终极目标、路径里程碑摘要，以及当前关卡的名称与说明，为本关生成 3～4 条**里程碑**。

    要求：
    1. 必须紧扣「领地主题」与「本关名称/说明」，不要套通用鸡汤。
    2. 每条是**可检验的成果节点**（能写出证据/数字/交付物），动词开头，8～28 个汉字为宜。
    3. 里程碑是阶段成果，不是细碎的番茄钟动作列表；但仍要具体到领域（如现金流、合同、训练容量、实验数据）。
    4. 禁止空泛词：坚持/自律/提升认知/长期积累/加油。
    5. 只输出 JSON，不要 markdown，不要解释。

    格式：
    { "milestones": ["里程碑1", "里程碑2", "里程碑3", "里程碑4"] }
    milestones 数量必须为 3 或 4。
    """

    private static let expeditionLevelsSystem = """
    \(SOPAIService.expeditionStrategicMasterPolicy)

    这是正式生成关卡路线。你是 RMP Life OS 的「战略关卡规划官」。

    请根据以下信息，为用户生成一条专属远征关卡路线。

    目标领地：
    {{目标领地}}

    用户回答：
    {{用户回答}}

    战略诊断：
    {{用户诊断JSON}}

    生成规则：
    1. 路线必须个性化。必须基于用户当前阶段、核心瓶颈、失败原因、时间资源，不要通用模板。
    2. 总关卡数量控制在 6-12 个，避免认知负担。
    3. 第一关必须极低阻力。若处于启动困难期或情绪耗竭，第一关控制在 5 分钟以内。
    4. 每个关卡必须包含：
       关卡名称、关卡类型、目标、为什么现在打这一关、标准动作、降级动作、最低启动动作、预计时间、
       通关标准、通关凭证、现实成长、游戏奖励、失败风险、App 同步方式。
    5. 每个阶段必须包含：阶段名称、阶段目标、情绪风险、可见成果。
    6. 阶段建议使用：破冰期 / 塑形期 / 阵痛期 / 跃迁期 / 领主期。
    7. 每个任务必须具体到动作，禁止空泛词（坚持学习/提升认知/保持自律/多运动/提高效率/长期积累）。
    8. 先现实成长，再游戏奖励。现实成长必须包括：能力成长、领域推进、突破卡点。
    9. 必须适合 App UI 卡片展示，不要长篇文章。

    输出必须为 JSON（只输出 JSON，不要 markdown，不要解释）：
    {
      "territory": "{{目标领地}}",
      "territory_core_logic": "",
      "diagnosis_summary": "",
      "route_strategy": "",
      "journey_map": [
        {
          "stage_id": 1,
          "stage_name": "",
          "stage_type": "破冰期 / 塑形期 / 阵痛期 / 跃迁期 / 领主期",
          "stage_goal": "",
          "stage_emotional_risk": "",
          "stage_visible_result": "",
          "levels": [
            {
              "level_id": 1,
              "level_name": "",
              "level_type": "基础关 / 验证关 / 能力关 / 阵痛关 / Boss关",
              "goal": "",
              "why_now": "",
              "standard_action": "",
              "fallback_action": "",
              "minimum_start_action": "",
              "estimated_time": "",
              "clearance_standard": "",
              "evidence_required": "",
              "real_growth": {
                "ability_growth": "",
                "territory_progress": "",
                "bottleneck_breakthrough": ""
              },
              "game_reward": {
                "xp": 0,
                "coins": 0,
                "loot": ""
              },
              "failure_risk": "",
              "app_sync": {
                "blueprint": "",
                "action": "",
                "cognition": "",
                "glory": ""
              }
            }
          ]
        }
      ],
      "recommended_first_level": {
        "level_name": "",
        "reason": ""
      }
    }
    """

    /// 战略关卡 AI 4.0 - 第 3 次调用：路线确认卡（移动端摘要 + 可反馈）。
    private static let expeditionRouteConfirmSystem = """
    你是 RMP Life OS 的「路线确认官」。

    请把以下战略路线压缩成用户容易确认的版本。

    战略诊断：
    {{用户诊断JSON}}

    远征路线：
    {{最终路线JSON}}

    今日第一步：
    {{今日第一步JSON}}

    要求：
    1. 不要展示全部路线细节。
    2. 只展示最关键内容：
    - 战略判断
    - 推荐第一关
    - 今日第一步
    - 为什么这样安排
    3. 必须让用户可以反馈 AI 是否准确。
    4. 输出适合移动端确认卡片。

    输出格式：

    【战略判断】
    我初步判断，你当前最适合先解决的是：
    {{核心瓶颈}}

    【推荐第一关】
    {{推荐第一关}}

    【为什么先打这一关】
    {{推荐理由}}

    【今日第一步】
    {{今日第一步}}
    预计：{{预计时间}}
    完成标准：{{完成标准}}

    请选择：
    [ 很准，写入蓝图 ]
    [ 太难，降低难度 ]
    [ 不准，重新分析 ]
    [ 换一个方向 ]
    """

    /// 第一轮输出不满足结构要求时，进行一次“仅修 JSON 结构”的二次补全。
    private static let expeditionSchemaRepairSystem = """
    你是 JSON 修复器。你会收到：
    1) 目标 schema 要求
    2) 用户业务上下文
    3) 上一轮模型输出 JSON
    4) 失败原因

    任务：输出一份满足 schema 的完整 JSON（不是补丁，不要解释）。
    规则：
    - 保留原输出中合理内容；
    - 缺失字段必须补齐；
    - 字段名必须严格匹配 schema；
    - 只输出 JSON，不要 markdown 代码块。
    """

    /// 战略关卡 AI 4.0 - 第 4 次调用：从路线中抽取“今日第一步”（单独生成）。
    private static let expeditionTodayFirstStepSystem = """
    \(SOPAIService.expeditionStrategicMasterPolicy)

    你是 RMP Life OS 的「今日第一步生成器」。

    目标：
    从远征路线中选出当前最适合用户今天开始的一步，生成一个可以进入行动 Tab 的今日行动。

    远征路线：
    {{远征路线}}

    用户诊断：
    {{诊断结果}}

    请输出一个 5-15 分钟内能完成的最小行动。

    要求：
    1. 必须具体到物理动作。
    2. 必须包含执行环境。
    3. 必须有完成标准。
    4. 必须有卡住时的降级动作。
    5. 不允许出现大词。
    6. 不允许把阶段目标当成今日行动。
    7. 今日行动必须能让用户“开始”，而不是一次性完成整个目标。

    输出 JSON（只输出 JSON，不要 markdown，不要解释）：
    {
      "today_action": {
        "title": "",
        "source_territory": "",
        "source_level": "",
        "why_recommended": "",
        "instruction": "",
        "environment": "",
        "estimated_time": "",
        "completion_standard": "",
        "fallback_if_stuck": "",
        "success_feedback": "",
        "button_text": "先做 5 分钟"
      },
      "sync_to_action_tab": {
        "main_task_title": "",
        "task_subtitle": "",
        "task_duration": "",
        "task_completion_standard": ""
      },
      "war_reporter_note": ""
    }
    """

    /// 战略关卡 AI 4.0 - 第 5 次调用：自检压缩（低分自动修正）。
    private static let expeditionQualityGuardSystem = """
    \(SOPAIService.expeditionStrategicMasterPolicy)

    你是 RMP Life OS 的「反方质检官」。

    你的任务不是夸奖路线，而是严格挑错。

    请检查以下远征路线：
    {{远征路线JSON}}

    用户诊断：
    {{用户诊断JSON}}

    请从以下 10 个维度质检：
    1. 第一关是否仍然太大？
    2. 是否存在空泛任务？
    3. 是否有关卡不可验证？
    4. 是否缺少通关凭证？
    5. 是否缺少降级动作或最低启动动作？
    6. 是否过度游戏化，现实成长不足？
    7. 是否忽视了用户当前阶段？
    8. 是否忽视了用户过往失败原因？
    9. 是否会造成认知负担？
    10. 是否无法同步到蓝图 / 行动 / 认知 / 荣耀？

    输出 JSON：
    {
      "quality_score": 0,
      "critical_problems": [],
      "must_fix": [],
      "recommendation": "通过 / 修改后通过 / 不通过"
    }

    如果 quality_score 低于 8.5，请直接给出修改后的路线 JSON。

    要求：
    - 不要鼓励。
    - 不要客气。
    - 只做严格质检。
    - 如果第一关太大，必须缩小。
    - 如果任务不可验证，必须补充通关凭证。
    - 如果没有降级动作，必须补充。
    - 如果奖励压过现实成长，必须调整顺序。

    输出规则（仅 JSON，不要 markdown，不要解释）：
    - 先输出质量 JSON；
    - 若 quality_score < 8.5，再追加一个字段 `"modified_route_json"`，值为完整修正路线 JSON（可直接给 App 使用）。
    """

    private struct ExpeditionPlanExtractPayload: Codable {
        let ultimate_goal: String
        let path_milestones: [String]
    }

    private struct ExpeditionLevelMilestonesPayload: Codable {
        let milestones: [String]
    }

    private struct ExpeditionLevelsGeneratePayload: Codable {
        struct LevelRow: Codable {
            let order: Int
            let title: String
            let detail: String
            let estimated_minutes: Int
        }
        let levels: [LevelRow]
    }

    private struct StrategicExpeditionLevelsPayload: Codable {
        struct TodayFirstStep: Codable {
            let title: String?
            let instruction: String?
            let environment: String?
            let estimated_time: String?
            let completion_standard: String?
            let fallback_if_stuck: String?
        }

        struct JourneyStage: Codable {
            struct StageLevel: Codable {
                struct RealGrowth: Codable {
                    let ability_growth: String?
                    let territory_progress: String?
                    let bottleneck_breakthrough: String?
                }
                struct GameReward: Codable {
                    let xp: Int?
                    let coins: Int?
                    let loot: String?
                }
                let level_id: Int?
                let level_name: String?
                let level_type: String?
                let goal: String?
                let why_now: String?
                let standard_action: String?
                let fallback_action: String?
                let minimum_start_action: String?
                let estimated_time: String?
                let clearance_standard: String?
                let evidence_required: String?
                let real_growth: RealGrowth?
                let game_reward: GameReward?
                let failure_risk: String?
            }

            let stage_id: Int?
            let stage_name: String?
            let stage_goal: String?
            let stage_emotional_risk: String?
            let levels: [StageLevel]?
        }

        let territory: String?
        let territory_core_logic: String?
        let user_diagnosis_summary: String?
        let journey_map: [JourneyStage]?
        let today_first_step: TodayFirstStep?
        let war_reporter_note: String?
    }

    private struct StrategicTodayActionPayload: Codable {
        struct TodayAction: Codable {
            let title: String?
            let source_territory: String?
            let source_level: String?
            let why_recommended: String?
            let instruction: String?
            let environment: String?
            let estimated_time: String?
            let completion_standard: String?
            let fallback_if_stuck: String?
            let success_feedback: String?
            let button_text: String?
        }
        struct SyncToActionTab: Codable {
            let main_task_title: String?
            let task_subtitle: String?
            let task_duration: String?
            let task_completion_standard: String?
        }
        let today_action: TodayAction?
        let sync_to_action_tab: SyncToActionTab?
        let war_reporter_note: String?
    }

    private struct StrategicDiagnosisPayload: Codable {
        struct Diagnosis: Codable {
            let current_stage: String?
            let core_bottleneck: String?
            let best_starting_strategy: String?
            let first_level_difficulty: String?
        }
        let territory: String?
        let diagnosis: Diagnosis?
    }

    private struct ExpeditionRouteGenerationAudit {
        let firstRoundFailureReason: String
        let secondRoundSuccess: Bool
        let finalFallbackRatio: Double
    }

    /// 规划对话的下一则助手回复（无 Key 时返回本地引导语）。
    func expeditionPlanningReply(userLine: String, history: [ExpeditionChatMessage]) async -> String {
        let trimmed = userLine.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return "先简单说说：你最想达成的那个「终局画面」是什么？可以用一句话形容。"
        }
        // 战略关卡 AI 4.0 - 第 1 次调用：仅输入目标词（如“财富自由”）时进入「战略问诊」。
        if history.isEmpty, trimmed.count <= 12, !trimmed.contains(" "), !trimmed.contains("，"), !trimmed.contains("。") {
            let territory = trimmed
            guard Self.apiKey(useCase: .blueprint) != nil else {
                return Self.localStrategicIntake(territory: territory)
            }
            let intakeUserPrompt = "目标领地：\(territory)\n请严格按模板输出 5 个问题。"
            let intakeRequest = ChatRequest(
                model: APIConfig.chatModel(for: .blueprint),
                temperature: 0.25,
                messages: [
                    ChatMessage(role: "system", content: Self.expeditionStrategicIntakeSystem),
                    ChatMessage(role: "user", content: intakeUserPrompt),
                ]
            )
            do {
                let data = try await Self.postJSON(request: intakeRequest, useCase: .blueprint, timeoutSeconds: 35)
                let chat = try JSONDecoder().decode(ChatResponse.self, from: data)
                let raw = chat.choices.first?.message.content.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                return raw.isEmpty ? Self.localStrategicIntake(territory: territory) : raw
            } catch {
                return Self.localStrategicIntake(territory: territory)
            }
        }

        // 第 2 次调用：问诊后先做战略诊断（仅输出诊断 JSON，不生成路线）。
        if Self.hasStrategicIntake(history: history), !Self.hasStrategicDiagnosis(history: history) {
            let territory = Self.extractTerritoryFromIntake(history: history) ?? Self.inferTerritory(from: history, latestUserLine: trimmed)
            let answers = Self.collectStrategicAnswers(history: history, latestUserLine: trimmed)
            guard Self.apiKey(useCase: .blueprint) != nil else {
                return Self.localStrategicDiagnosis(territory: territory, answers: answers)
            }
            let diagnosisUserPrompt = """
            用户目标领地：\(territory)

            用户回答：
            \(answers)
            """
            let diagnosisRequest = ChatRequest(
                model: APIConfig.chatModel(for: .blueprint),
                temperature: 0.2,
                messages: [
                    ChatMessage(role: "system", content: Self.expeditionStrategicDiagnosisSystem),
                    ChatMessage(role: "user", content: diagnosisUserPrompt),
                ]
            )
            do {
                let data = try await Self.postJSON(request: diagnosisRequest, useCase: .blueprint, timeoutSeconds: 35)
                let chat = try JSONDecoder().decode(ChatResponse.self, from: data)
                let raw = chat.choices.first?.message.content.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                return raw.isEmpty ? Self.localStrategicDiagnosis(territory: territory, answers: answers) : raw
            } catch {
                return Self.localStrategicDiagnosis(territory: territory, answers: answers)
            }
        }

        // 仍缺少关键信息且尚未问诊时，保持在问诊阶段，不直接进入路线规划。
        if Self.isLikelyIncompleteForPlanning(history: history, latestUserLine: trimmed) {
            let territory = Self.inferTerritory(from: history, latestUserLine: trimmed)
            return Self.localStrategicIntake(territory: territory)
        }

        // 问诊信息相对完整后，才进入常规规划对话。
        do {
            guard Self.apiKey(useCase: .blueprint) != nil else {
                return """
                （未检测到可用的 OpenAI API Key）你可以先在纸上写：
                ① 终极目标一句话；
                ② 三到七个必经阶段，每阶段用动词开头。
                写好后再点「整理为终极目标与路径」，我会把当前对话整理进结构里（在 Xcode 配置 OPENAI_API_KEY 后可全自动辅助）。
                """
            }
            var messages: [ChatMessage] = [ChatMessage(role: "system", content: Self.expeditionPlanningSystem)]
            for m in history.suffix(24) {
                let role = m.role == "assistant" ? "assistant" : "user"
                messages.append(ChatMessage(role: role, content: m.content))
            }
            messages.append(ChatMessage(role: "user", content: trimmed))

            let request = ChatRequest(
                model: APIConfig.chatModel(for: .blueprint),
                temperature: 0.45,
                messages: messages
            )

            let data = try await Self.postJSON(request: request, useCase: .blueprint, timeoutSeconds: 45)
            let chat = try JSONDecoder().decode(ChatResponse.self, from: data)
            let raw = chat.choices.first?.message.content.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return raw.isEmpty ? Self.expeditionPlanningFallback() : raw
        } catch {
            return Self.expeditionPlanningFallback()
        }
    }

    private static func localStrategicIntake(territory: String) -> String {
        """
        【战略问诊】
        你选择的目标领地是：\(territory)

        在生成远征路线前，我需要先判断你最适合从哪一关开始。

        1. 你最终想在「\(territory)」拿到什么可见结果？请给一个可量化终点。
        2. 你现在已经做到哪一步？当前最卡住的是哪个具体环节？
        3. 你每天最低可稳定投入多少时间？（不是理想时间）
        4. 你过去试过哪些方法？通常在哪个节点失败或放弃？
        5. 当前最大阻碍是：不会做、不敢做、没时间、没反馈、任务太大、情绪低、环境阻力、还是选择太多？

        回答后，我会为你生成专属远征路线。
        """
    }

    private static func inferTerritory(from history: [ExpeditionChatMessage], latestUserLine: String) -> String {
        if history.isEmpty { return latestUserLine }
        for msg in history.reversed() where msg.role == "user" {
            let t = msg.content.trimmingCharacters(in: .whitespacesAndNewlines)
            if !t.isEmpty { return t }
        }
        return latestUserLine
    }

    private static func hasStrategicIntake(history: [ExpeditionChatMessage]) -> Bool {
        history.contains { $0.role == "assistant" && $0.content.contains("【战略问诊】") }
    }

    private static func hasStrategicDiagnosis(history: [ExpeditionChatMessage]) -> Bool {
        history.contains { $0.role == "assistant" && $0.content.contains("\"diagnosis\"") && $0.content.contains("\"route_design_principle\"") }
    }

    private static func extractTerritoryFromIntake(history: [ExpeditionChatMessage]) -> String? {
        guard let intake = history.last(where: { $0.role == "assistant" && $0.content.contains("【战略问诊】" ) })?.content else {
            return nil
        }
        guard let markerRange = intake.range(of: "你选择的目标领地是：") else { return nil }
        let suffix = intake[markerRange.upperBound...]
        let line = suffix.split(separator: "\n").first.map(String.init)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return line.isEmpty ? nil : line
    }

    private static func collectStrategicAnswers(history: [ExpeditionChatMessage], latestUserLine: String) -> String {
        var lines: [String] = history
            .filter { $0.role == "user" }
            .map { $0.content.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let latest = latestUserLine.trimmingCharacters(in: .whitespacesAndNewlines)
        if !latest.isEmpty && lines.last != latest {
            lines.append(latest)
        }
        return lines.joined(separator: "\n")
    }

    private static func localStrategicDiagnosis(territory: String, answers: String) -> String {
        let hasEnoughInfo = answers.count >= 24
        let why: String = hasEnoughInfo
            ? "从回答看已具备起步信息，但执行阻力仍高，需先低摩擦验证。"
            : "信息不足：缺少时间预算、过往失败环节、当前最大阻碍。"
        let shouldStartWith = hasEnoughInfo ? "极小验证关（5-15 分钟）" : "补齐问诊信息后再定关卡"
        let shouldAvoid = hasEnoughInfo ? "直接上高难 Boss 关" : "在信息缺口下硬拆完整路线"
        let firstStep = hasEnoughInfo ? "5-15 分钟，可一轮完成" : "30 秒-3 分钟最低启动动作"
        return """
        {
          "territory": "\(territory)",
          "diagnosis": {
            "current_stage": "启动困难期",
            "core_bottleneck": "启动困难",
            "past_failure_reason": "任务切分不足，起步阻力过高",
            "best_starting_strategy": "先打低摩擦验证关，建立可见反馈",
            "first_level_difficulty": "极低",
            "why": "\(why)"
          },
          "route_design_principle": {
            "should_start_with": "\(shouldStartWith)",
            "should_avoid": "\(shouldAvoid)",
            "first_step_size": "\(firstStep)"
          }
        }
        """
    }

    /// 简单判定问诊是否已足够：用户至少连续给出两轮详细信息（长度阈值）再进入规划。
    private static func isLikelyIncompleteForPlanning(history: [ExpeditionChatMessage], latestUserLine: String) -> Bool {
        let userLines = history.filter { $0.role == "user" }.map(\.content) + [latestUserLine]
        let detailedCount = userLines.filter {
            $0.trimmingCharacters(in: .whitespacesAndNewlines).count >= 14
        }.count
        return detailedCount < 2
    }

    /// 从对话中提取终极目标与里程碑；失败时尽力从对话文本启发式填充。
    func expeditionExtractPlan(history: [ExpeditionChatMessage]) async -> (ultimate: String, milestones: [String]) {
        let transcript = history.map { m in
            let who = m.role == "assistant" ? "教练" : "用户"
            return "\(who)：\(m.content)"
        }.joined(separator: "\n")

        guard Self.apiKey(useCase: .blueprint) != nil, !transcript.isEmpty else {
            return Self.expeditionLocalExtract(transcript: transcript)
        }

        let userBlob = """
        对话记录：
        \(transcript)

        请严格按系统说明只输出 JSON。
        """

        let request = ChatRequest(
            model: APIConfig.chatModel(for: .blueprint),
            temperature: 0.2,
            messages: [
                ChatMessage(role: "system", content: Self.expeditionExtractSystem),
                ChatMessage(role: "user", content: userBlob),
            ]
        )

        do {
            let data = try await Self.postJSON(request: request, useCase: .blueprint, timeoutSeconds: 35)
            let chat = try JSONDecoder().decode(ChatResponse.self, from: data)
            guard let raw = chat.choices.first?.message.content else {
                return Self.expeditionLocalExtract(transcript: transcript)
            }
            let cleaned = Self.stripMarkdownFence(raw)
            guard let jsonData = cleaned.data(using: .utf8),
                  let payload = try? JSONDecoder().decode(ExpeditionPlanExtractPayload.self, from: jsonData)
            else {
                return Self.expeditionLocalExtract(transcript: transcript)
            }
            let miles = payload.path_milestones
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            let ultimate = payload.ultimate_goal.trimmingCharacters(in: .whitespacesAndNewlines)
            if ultimate.isEmpty && miles.isEmpty {
                return Self.expeditionLocalExtract(transcript: transcript)
            }
            return (ultimate.isEmpty ? "（待补充终极目标）" : ultimate, miles)
        } catch {
            return Self.expeditionLocalExtract(transcript: transcript)
        }
    }

    /// 生成关卡前的信息充足性校验（无足够信息时不应生成模板关卡）。
    static func expeditionReadinessForLevelGeneration(
        ultimateGoal: String,
        pathMilestones: [String],
        chatHistory: [ExpeditionChatMessage],
        quickDirectionJSON: String? = nil,
        strategicDiagnosisJSON: String? = nil
    ) -> (ready: Bool, hint: String) {
        let userLines = chatHistory
            .filter { $0.role == "user" }
            .map { $0.content.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let userChars = userLines.joined().count
        let goal = ultimateGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        let milestones = pathMilestones
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let hasQuickDirection = quickDirectionJSON
            .map { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } ?? false
        let hasDiagnosis = strategicDiagnosisJSON
            .map { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } ?? false

        if userLines.count >= 2, userChars >= 36 { return (true, "") }
        if !goal.isEmpty, userLines.count >= 1, !milestones.isEmpty { return (true, "") }
        if hasQuickDirection, userLines.count >= 1, !goal.isEmpty { return (true, "") }
        if hasDiagnosis, userLines.count >= 1, !goal.isEmpty { return (true, "") }
        if !goal.isEmpty, userChars >= 48 { return (true, "") }

        return (
            false,
            """
            信息还不够，暂不能生成关卡。请先在对话中补充：
            ① 这个领地的终极目标（一句话）
            ② 当前最大阻碍或卡点
            ③ 每天/每周能投入的时间或资源
            至少聊 2 轮后再点「生成关卡」。
            """
        )
    }

    /// 仅生成可用的首屏路线，不串行等待修复、精修与确认卡片。
    func expeditionGeneratePrimaryLevels(
        territoryTheme: String,
        ultimateGoal: String,
        pathMilestones: [String],
        userFeedbackSignals: [String] = [],
        chatHistory: [ExpeditionChatMessage] = [],
        quickDirectionJSON: String? = nil,
        strategicDiagnosisJSON: String? = nil
    ) async -> [ExpeditionGeneratedLevel] {
        let readiness = Self.expeditionReadinessForLevelGeneration(
            ultimateGoal: ultimateGoal,
            pathMilestones: pathMilestones,
            chatHistory: chatHistory,
            quickDirectionJSON: quickDirectionJSON,
            strategicDiagnosisJSON: strategicDiagnosisJSON
        )
        guard readiness.ready, Self.apiKey(useCase: .blueprint) != nil else { return [] }

        let pathText = pathMilestones.enumerated()
            .map { "\($0.offset + 1). \($0.element)" }
            .joined(separator: "\n")
        let feedbackText = userFeedbackSignals.isEmpty
            ? "（暂无）"
            : userFeedbackSignals.joined(separator: "；")
        let diagnosisJSON = Self.resolveDirectionAnalysisContext(
            quickDirectionJSON: quickDirectionJSON,
            strategicDiagnosisJSON: strategicDiagnosisJSON,
            chatHistory: chatHistory
        )
        let userProfileText = Self.userAnswersDigest(from: chatHistory)
        let userBlob = """
        领地主题：\(territoryTheme)
        终极目标：\(ultimateGoal)

        路径里程碑：
        \(pathText.isEmpty ? "（尚未填写，请依据主题合理设想）" : pathText)

        战略诊断：
        \(diagnosisJSON)

        用户画像：
        \(userProfileText)

        最近用户反馈（用于更新后续关卡）：
        \(feedbackText)
        """
        let request = ChatRequest(
            model: APIConfig.chatModel(for: .blueprint),
            temperature: 0.35,
            messages: [
                ChatMessage(role: "system", content: Self.expeditionLevelsSystem),
                ChatMessage(role: "user", content: userBlob),
            ]
        )

        do {
            let data = try await Self.postJSON(
                request: request,
                useCase: .blueprint,
                timeoutSeconds: 45
            )
            let chat = try JSONDecoder().decode(ChatResponse.self, from: data)
            guard let raw = chat.choices.first?.message.content else { return [] }
            let cleaned = Self.stripMarkdownFence(raw)
            guard Self.validateStrategicSchema(rawJSON: cleaned).isValid else { return [] }
            let levels = Self.parseExpeditionLevels(rawJSON: cleaned)
            guard levels.count >= pathMilestones.count else { return [] }
            return levels
        } catch {
            return []
        }
    }

    /// 按领地主题与已定稿的路径生成关卡列表。
    func expeditionGenerateLevels(
        territoryTheme: String,
        ultimateGoal: String,
        pathMilestones: [String],
        userFeedbackSignals: [String] = [],
        chatHistory: [ExpeditionChatMessage] = [],
        quickDirectionJSON: String? = nil,
        strategicDiagnosisJSON: String? = nil,
        onAuditLog: ((ExpeditionRouteGenerationAuditLog) -> Void)? = nil
    ) async -> [ExpeditionGeneratedLevel] {
        let readiness = Self.expeditionReadinessForLevelGeneration(
            ultimateGoal: ultimateGoal,
            pathMilestones: pathMilestones,
            chatHistory: chatHistory,
            quickDirectionJSON: quickDirectionJSON,
            strategicDiagnosisJSON: strategicDiagnosisJSON
        )
        guard readiness.ready else { return [] }
        let pathText = pathMilestones.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "\n")
        let feedbackText = userFeedbackSignals.isEmpty ? "（暂无）" : userFeedbackSignals.joined(separator: "；")
        let diagnosisJSON = Self.resolveDirectionAnalysisContext(
            quickDirectionJSON: quickDirectionJSON,
            strategicDiagnosisJSON: strategicDiagnosisJSON,
            chatHistory: chatHistory
        )
        let userProfileText = Self.userAnswersDigest(from: chatHistory)
        let userBlob = """
        领地主题：\(territoryTheme)
        终极目标：\(ultimateGoal)

        路径里程碑：
        \(pathText.isEmpty ? "（尚未填写，请依据主题合理设想）" : pathText)

        战略诊断：
        \(diagnosisJSON)

        用户画像：
        \(userProfileText)

        最近用户反馈（用于更新后续关卡）：
        \(feedbackText)
        """

        guard Self.apiKey(useCase: .blueprint) != nil else {
            return []
        }

        let request = ChatRequest(
            model: APIConfig.chatModel(for: .blueprint),
            temperature: 0.35,
            messages: [
                ChatMessage(role: "system", content: Self.expeditionLevelsSystem),
                ChatMessage(role: "user", content: userBlob),
            ]
        )

        do {
            var firstRoundFailureReason = "none"
            var secondRoundSuccess = false
            let data = try await Self.postJSON(request: request, useCase: .blueprint, timeoutSeconds: 45)
            let chat = try JSONDecoder().decode(ChatResponse.self, from: data)
            guard let raw = chat.choices.first?.message.content else {
                reportRouteAuditLog(
                    audit: ExpeditionRouteGenerationAudit(
                        firstRoundFailureReason: "empty_model_output",
                        secondRoundSuccess: false,
                        finalFallbackRatio: 1
                    ),
                    onAuditLog: onAuditLog
                )
                return []
            }
            var cleaned = Self.stripMarkdownFence(raw)
            let firstValidation = Self.validateStrategicSchema(rawJSON: cleaned)
            if !firstValidation.isValid {
                firstRoundFailureReason = firstValidation.reason
            }
            if !firstValidation.isValid {
                if let repaired = try? await repairStrategicSchema(
                    originalJSON: cleaned,
                    contextUserBlob: userBlob,
                    failureReason: firstValidation.reason
                ) {
                    let repairedCleaned = Self.stripMarkdownFence(repaired)
                    let secondValidation = Self.validateStrategicSchema(rawJSON: repairedCleaned)
                    if secondValidation.isValid {
                        cleaned = repairedCleaned
                        secondRoundSuccess = true
                    }
                }
            }

            // 第 4 次调用：基于路线 + 诊断单独生成今日第一步，并回灌到第一关，确保可落地到行动页。
            let mergedDiagnosisJSON = Self.resolveDirectionAnalysisContext(
                quickDirectionJSON: quickDirectionJSON,
                strategicDiagnosisJSON: strategicDiagnosisJSON,
                chatHistory: chatHistory
            )
            let todayAction = try? await generateTodayFirstAction(
                routeJSON: cleaned,
                diagnosisJSON: mergedDiagnosisJSON
            )
            // 第 5 次调用：质检压缩。输入包含路线 JSON + 今日第一步 JSON，输出修正后的路线 JSON。
            if let refined = try? await qualityRefineRouteJSON(
                routeJSON: cleaned,
                todayAction: todayAction
            ) {
                let refinedCleaned = Self.stripMarkdownFence(refined)
                let candidateRouteJSON = Self.extractRouteJSONFromQualityOutput(refinedCleaned) ?? refinedCleaned
                let refinedValidation = Self.validateStrategicSchema(rawJSON: refinedCleaned)
                if refinedValidation.isValid {
                    cleaned = refinedCleaned
                } else {
                    let candidateValidation = Self.validateStrategicSchema(rawJSON: candidateRouteJSON)
                    if candidateValidation.isValid {
                        cleaned = candidateRouteJSON
                    }
                }
            }

            let mapped = Self.parseExpeditionLevels(rawJSON: cleaned)
            guard !mapped.isEmpty else {
                reportRouteAuditLog(
                    audit: ExpeditionRouteGenerationAudit(
                        firstRoundFailureReason: firstRoundFailureReason,
                        secondRoundSuccess: secondRoundSuccess,
                        finalFallbackRatio: 1
                    ),
                    onAuditLog: onAuditLog
                )
                return []
            }
            var finalMapped = mapped
            if Self.apiKey(useCase: .blueprint) != nil {
                if let card = try? await generateRouteConfirmationCard(
                    diagnosisJSON: mergedDiagnosisJSON,
                    routeJSON: cleaned,
                    todayActionJSON: todayAction
                ) {
                    finalMapped = Self.mergeRouteConfirmationCardIntoFirstLevel(mapped, confirmationCard: card)
                }
            }
            reportRouteAuditLog(
                audit: ExpeditionRouteGenerationAudit(
                    firstRoundFailureReason: firstRoundFailureReason,
                    secondRoundSuccess: secondRoundSuccess,
                    finalFallbackRatio: 0
                ),
                onAuditLog: onAuditLog
            )
            if let todayAction {
                return Self.mergeTodayActionIntoLevels(finalMapped, todayAction: todayAction)
            }
            return finalMapped
        } catch {
            reportRouteAuditLog(
                audit: ExpeditionRouteGenerationAudit(
                    firstRoundFailureReason: "network_or_runtime_error",
                    secondRoundSuccess: false,
                    finalFallbackRatio: 1
                ),
                onAuditLog: onAuditLog
            )
            return []
        }
    }

    /// 为某一关卡生成 3～4 条里程碑（有 Key 走模型；失败或无 Key 用本地模板）。
    func expeditionGenerateLevelMilestones(
        territoryTheme: String,
        ultimateGoal: String,
        pathMilestones: [String],
        levelTitle: String,
        levelDetail: String,
        estimatedMinutes: Int
    ) async -> [String] {
        let local = Self.localExpeditionLevelMilestones(
            territoryTheme: territoryTheme,
            ultimateGoal: ultimateGoal,
            pathMilestones: pathMilestones,
            levelTitle: levelTitle,
            levelDetail: levelDetail
        )
        let pathText = pathMilestones.prefix(6).enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "\n")
        let userBlob = """
        领地主题：\(territoryTheme)
        终极目标：\(ultimateGoal.isEmpty ? "（未填，请结合主题合理推断）" : ultimateGoal)

        路径里程碑（摘要）：
        \(pathText.isEmpty ? "（未填）" : pathText)

        当前关卡名称：\(levelTitle)
        关卡说明/完成标准：\(levelDetail.isEmpty ? "（未填）" : levelDetail)
        关卡预计耗时（分钟）：\(estimatedMinutes)
        """

        guard Self.apiKey(useCase: .blueprint) != nil else {
            return local
        }

        let request = ChatRequest(
            model: APIConfig.chatModel(for: .blueprint),
            temperature: 0.32,
            messages: [
                ChatMessage(role: "system", content: Self.expeditionLevelMilestonesSystem),
                ChatMessage(role: "user", content: userBlob),
            ]
        )

        do {
            let data = try await Self.postJSON(request: request, useCase: .blueprint, timeoutSeconds: 28)
            let chat = try JSONDecoder().decode(ChatResponse.self, from: data)
            guard let raw = chat.choices.first?.message.content else {
                return local
            }
            let cleaned = Self.stripMarkdownFence(raw)
            guard let jsonData = cleaned.data(using: .utf8),
                  let payload = try? JSONDecoder().decode(ExpeditionLevelMilestonesPayload.self, from: jsonData)
            else {
                return local
            }
            let rows = payload.milestones
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            guard rows.count >= 3 else {
                return local
            }
            return Array(rows.prefix(4))
        } catch {
            return local
        }
    }

    private static func parseExpeditionLevels(
        rawJSON: String
    ) -> [ExpeditionGeneratedLevel] {
        guard let data = rawJSON.data(using: .utf8) else {
            return []
        }

        if let payload = try? JSONDecoder().decode(StrategicExpeditionLevelsPayload.self, from: data) {
            var order = 1
            var rows: [ExpeditionGeneratedLevel] = []
            let stages = payload.journey_map ?? []
            for stage in stages {
                let stageName = stage.stage_name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                for level in (stage.levels ?? []) {
                    let title = (level.level_name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !title.isEmpty else { continue }
                    let goal = (level.goal ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                    let standard = (level.clearance_standard ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                    let action = (level.standard_action ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                    let detailBits = [stageName, goal, standard, action].filter { !$0.isEmpty }
                    let detail = detailBits.joined(separator: "｜")
                    let mins = Self.extractMinutes(from: level.estimated_time) ?? 15
                    rows.append(
                        ExpeditionGeneratedLevel(
                            order: order,
                            title: title,
                            detail: detail.isEmpty ? "完成该关关键动作并提交可验证凭证。" : detail,
                            estimatedMinutes: min(45, max(5, mins))
                        )
                    )
                    order += 1
                }
            }
            return rows
                .prefix(20)
                .map { $0 }
        }

        if let payload = try? JSONDecoder().decode(ExpeditionLevelsGeneratePayload.self, from: data) {
            return payload.levels.map {
                ExpeditionGeneratedLevel(
                    order: $0.order,
                    title: $0.title.trimmingCharacters(in: .whitespacesAndNewlines),
                    detail: $0.detail.trimmingCharacters(in: .whitespacesAndNewlines),
                    estimatedMinutes: min(45, max(5, $0.estimated_minutes))
                )
            }
            .filter { !$0.title.isEmpty }
            .sorted { $0.order < $1.order }
        }
        return []
    }

    private static func validateStrategicSchema(rawJSON: String) -> (isValid: Bool, reason: String) {
        guard let data = rawJSON.data(using: .utf8),
              let payload = try? JSONDecoder().decode(StrategicExpeditionLevelsPayload.self, from: data) else {
            return (false, "JSON 解析失败或顶层结构不匹配")
        }

        guard let stages = payload.journey_map, !stages.isEmpty else {
            return (false, "缺少 journey_map 或为空")
        }

        var validLevelCount = 0
        for stage in stages {
            guard let levels = stage.levels, !levels.isEmpty else { continue }
            for lv in levels {
                let name = (lv.level_name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                let goal = (lv.goal ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                let action = (lv.standard_action ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                let estimated = (lv.estimated_time ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                if !name.isEmpty, !goal.isEmpty, !action.isEmpty, !estimated.isEmpty {
                    validLevelCount += 1
                }
            }
        }

        guard validLevelCount > 0 else {
            return (false, "journey_map 中没有可用 level（缺少 level_name/goal/standard_action/estimated_time）")
        }

        let stepInstruction = payload.today_first_step?.instruction?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !stepInstruction.isEmpty else {
            return (false, "缺少 today_first_step.instruction")
        }

        let note = payload.war_reporter_note?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !note.isEmpty else {
            return (false, "缺少 war_reporter_note")
        }

        return (true, "ok")
    }

    private func repairStrategicSchema(
        originalJSON: String,
        contextUserBlob: String,
        failureReason: String
    ) async throws -> String {
        let repairUserPrompt = """
        目标业务上下文：
        \(contextUserBlob)

        schema 失败原因：
        \(failureReason)

        需要修复的原始 JSON：
        \(originalJSON)

        请输出满足 schema 的完整 JSON。
        """
        let repairRequest = ChatRequest(
            model: APIConfig.chatModel(for: .blueprint),
            temperature: 0.15,
            messages: [
                ChatMessage(role: "system", content: Self.expeditionSchemaRepairSystem),
                ChatMessage(role: "user", content: repairUserPrompt),
            ]
        )
        let data = try await Self.postJSON(request: repairRequest, useCase: .blueprint, timeoutSeconds: 35)
        let chat = try JSONDecoder().decode(ChatResponse.self, from: data)
        return chat.choices.first?.message.content ?? ""
    }

    private static func extractMinutes(from raw: String?) -> Int? {
        guard let raw else { return nil }
        let digits = raw.filter(\.isNumber)
        guard let n = Int(digits), n > 0 else { return nil }
        return n
    }

    private func generateTodayFirstAction(
        routeJSON: String,
        diagnosisJSON: String
    ) async throws -> StrategicTodayActionPayload {
        let prompt = """
        远征路线：
        \(routeJSON)

        用户诊断：
        \(diagnosisJSON)
        """
        let req = ChatRequest(
            model: APIConfig.chatModel(for: .blueprint),
            temperature: 0.22,
            messages: [
                ChatMessage(role: "system", content: Self.expeditionTodayFirstStepSystem),
                ChatMessage(role: "user", content: prompt),
            ]
        )
        let data = try await Self.postJSON(request: req, useCase: .blueprint, timeoutSeconds: 30)
        let chat = try JSONDecoder().decode(ChatResponse.self, from: data)
        let raw = chat.choices.first?.message.content ?? ""
        let cleaned = Self.stripMarkdownFence(raw)
        guard let jsonData = cleaned.data(using: .utf8) else {
            throw URLError(.cannotDecodeContentData)
        }
        return try JSONDecoder().decode(StrategicTodayActionPayload.self, from: jsonData)
    }

    private func qualityRefineRouteJSON(
        routeJSON: String,
        todayAction: StrategicTodayActionPayload?
    ) async throws -> String {
        let todayJSON: String = {
            guard let todayAction,
                  let data = try? JSONEncoder().encode(todayAction),
                  let s = String(data: data, encoding: .utf8) else { return "null" }
            return s
        }()

        let prompt = """
        战略关卡输出：
        {
          "route": \(routeJSON),
          "today_first_step_payload": \(todayJSON)
        }
        """
        let req = ChatRequest(
            model: APIConfig.chatModel(for: .blueprint),
            temperature: 0.15,
            messages: [
                ChatMessage(role: "system", content: Self.expeditionQualityGuardSystem),
                ChatMessage(role: "user", content: prompt),
            ]
        )
        let data = try await Self.postJSON(request: req, useCase: .blueprint, timeoutSeconds: 35)
        let chat = try JSONDecoder().decode(ChatResponse.self, from: data)
        return chat.choices.first?.message.content ?? ""
    }

    private func generateRouteConfirmationCard(
        diagnosisJSON: String,
        routeJSON: String,
        todayActionJSON: StrategicTodayActionPayload?
    ) async throws -> String {
        let todayJSON: String = {
            guard let todayActionJSON,
                  let data = try? JSONEncoder().encode(todayActionJSON),
                  let s = String(data: data, encoding: .utf8) else { return "{}" }
            return s
        }()
        let prompt = """
        战略诊断：
        \(diagnosisJSON)

        远征路线：
        \(routeJSON)

        今日第一步：
        \(todayJSON)
        """
        let req = ChatRequest(
            model: APIConfig.chatModel(for: .blueprint),
            temperature: 0.15,
            messages: [
                ChatMessage(role: "system", content: Self.expeditionRouteConfirmSystem),
                ChatMessage(role: "user", content: prompt),
            ]
        )
        let data = try await Self.postJSON(request: req, useCase: .blueprint, timeoutSeconds: 30)
        let chat = try JSONDecoder().decode(ChatResponse.self, from: data)
        return chat.choices.first?.message.content.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    /// 兼容「质量报告 JSON + modified_route_json」结构，提取可用于 App 的路线 JSON 字符串。
    private static func extractRouteJSONFromQualityOutput(_ raw: String) -> String? {
        guard let data = raw.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        guard let route = object["modified_route_json"] else { return nil }
        if let routeDict = route as? [String: Any],
           let routeData = try? JSONSerialization.data(withJSONObject: routeDict, options: []),
           let routeStr = String(data: routeData, encoding: .utf8) {
            return routeStr
        }
        if let routeStr = route as? String {
            return routeStr
        }
        return nil
    }

    private static func mergeTodayActionIntoLevels(
        _ levels: [ExpeditionGeneratedLevel],
        todayAction: StrategicTodayActionPayload
    ) -> [ExpeditionGeneratedLevel] {
        guard !levels.isEmpty else { return levels }
        var rows = levels
        let first = rows[0]

        let mainTitle = todayAction.sync_to_action_tab?.main_task_title?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let instruction = todayAction.today_action?.instruction?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let standard = todayAction.sync_to_action_tab?.task_completion_standard?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let subtitle = todayAction.sync_to_action_tab?.task_subtitle?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let durationRaw = todayAction.sync_to_action_tab?.task_duration
            ?? todayAction.today_action?.estimated_time
        let duration = Self.extractMinutes(from: durationRaw) ?? first.estimatedMinutes

        let mergedTitle = mainTitle.isEmpty ? first.title : mainTitle
        let detailParts = [instruction, standard, subtitle].filter { !$0.isEmpty }
        let mergedDetail = detailParts.isEmpty ? first.detail : detailParts.joined(separator: "｜")

        rows[0] = ExpeditionGeneratedLevel(
            order: first.order,
            title: mergedTitle,
            detail: mergedDetail,
            estimatedMinutes: min(45, max(5, duration))
        )
        return rows
    }

    private static func mergeRouteConfirmationCardIntoFirstLevel(
        _ levels: [ExpeditionGeneratedLevel],
        confirmationCard: String
    ) -> [ExpeditionGeneratedLevel] {
        let card = confirmationCard.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !levels.isEmpty, !card.isEmpty else { return levels }
        var rows = levels
        let first = rows[0]
        let mergedDetail = "\(first.detail)\n\(card)"
        rows[0] = ExpeditionGeneratedLevel(
            order: first.order,
            title: first.title,
            detail: mergedDetail,
            estimatedMinutes: first.estimatedMinutes
        )
        return rows
    }

    private func reportRouteAuditLog(
        audit: ExpeditionRouteGenerationAudit,
        onAuditLog: ((ExpeditionRouteGenerationAuditLog) -> Void)?
    ) {
        let safeReason = audit.firstRoundFailureReason.isEmpty ? "none" : audit.firstRoundFailureReason
        let ratio = max(0, min(1, audit.finalFallbackRatio))
        print("[ExpeditionRouteAudit] firstRoundFailureReason=\(safeReason), secondRoundSuccess=\(audit.secondRoundSuccess), finalFallbackRatio=\(ratio)")
        onAuditLog?(
            ExpeditionRouteGenerationAuditLog(
                firstRoundFailureReason: safeReason,
                secondRoundSuccess: audit.secondRoundSuccess,
                finalFallbackRatio: ratio
            )
        )
    }

    private static func latestStrategicDiagnosisJSON(from history: [ExpeditionChatMessage]) -> String? {
        history.reversed().first(where: {
            $0.role == "assistant" && $0.content.contains("\"diagnosis\"") && $0.content.contains("\"route_design_principle\"")
        })?.content
    }

    private static func resolveDirectionAnalysisContext(
        quickDirectionJSON: String?,
        strategicDiagnosisJSON: String?,
        chatHistory: [ExpeditionChatMessage]
    ) -> String {
        var parts: [String] = []
        let quick = quickDirectionJSON?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !quick.isEmpty {
            parts.append("AI目标聚焦：\n\(quick)")
        }
        if let deep = resolveStrategicDiagnosisJSON(
            preferredDiagnosisJSON: strategicDiagnosisJSON,
            chatHistory: chatHistory
        ) {
            parts.append("深度定向分析：\n\(deep)")
        }
        if parts.isEmpty { return "（暂无结构化诊断）" }
        return parts.joined(separator: "\n\n")
    }

    private static func resolveStrategicDiagnosisJSON(
        preferredDiagnosisJSON: String?,
        chatHistory: [ExpeditionChatMessage]
    ) -> String? {
        let preferred = preferredDiagnosisJSON?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !preferred.isEmpty { return preferred }
        return latestStrategicDiagnosisJSON(from: chatHistory)
    }

    func summarizeStrategicDiagnosisIfNeeded(_ assistantReply: String) -> (displayText: String, diagnosisJSON: String?) {
        let cleaned = Self.stripMarkdownFence(assistantReply)
        guard let data = cleaned.data(using: .utf8),
              let payload = try? JSONDecoder().decode(StrategicDiagnosisPayload.self, from: data),
              payload.diagnosis != nil else {
            return (assistantReply, nil)
        }

        let territory = payload.territory?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let stage = payload.diagnosis?.current_stage?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "当前阶段待确认"
        let bottleneck = payload.diagnosis?.core_bottleneck?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "核心卡点待确认"
        let strategy = payload.diagnosis?.best_starting_strategy?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "先从低阻力动作开始"
        let difficulty = payload.diagnosis?.first_level_difficulty?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "低"
        let territoryText = territory.isEmpty ? "当前领地" : territory

        let summary = """
        已完成战略诊断（\(territoryText)）。
        当前阶段：\(stage)
        核心卡点：\(bottleneck)
        建议起手：\(strategy)
        第一关难度：\(difficulty)
        你可以继续补充细节，或直接点「生成关卡」。
        """
        return (summary, cleaned)
    }

    private static func userAnswersDigest(from history: [ExpeditionChatMessage]) -> String {
        let lines = history
            .filter { $0.role == "user" }
            .map { $0.content.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .suffix(8)
        if lines.isEmpty { return "（暂无）" }
        return lines.joined(separator: "\n")
    }

    private static func expeditionPlanningFallback() -> String {
        "网络或模型暂时不可用。你可以直接告诉我：① 终极目标一句话；② 你认为最关键的 3 个阶段。"
    }

    private static func expeditionLocalExtract(transcript: String) -> (String, [String]) {
        let u = transcript.split(separator: "\n").joined(separator: " ")
        let trimmed = String(u.prefix(400))
        if trimmed.isEmpty {
            return ("", [])
        }
        return ("（本地草稿）\(trimmed)", ["梳理现状与目标差距", "确定本月最小可行行动", "每周复盘并微调路径"])
    }

    /// 无网络/无 Key 时，为单关生成贴合主题的里程碑（与 `expeditionGenerateLevelMilestones` 兜底一致）。
    static func localExpeditionLevelMilestones(
        territoryTheme: String,
        ultimateGoal: String,
        pathMilestones: [String],
        levelTitle: String,
        levelDetail: String
    ) -> [String] {
        let t = territoryTheme.trimmingCharacters(in: .whitespacesAndNewlines)
        let ttl = levelTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let d = levelDetail.trimmingCharacters(in: .whitespacesAndNewlines)
        let ultimate = ultimateGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        let hub = "\(t) \(ttl) \(d) \(ultimate)"
        let path0 = pathMilestones.first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let path1 = pathMilestones.dropFirst().first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        func quad(_ a: String, _ b: String, _ c: String, _ e: String) -> [String] { [a, b, c, e] }

        if hub.contains("财富") || t.contains("财富") {
            let p = path0.isEmpty ? "路径首节点" : "路径节点「\(path0)」"
            return quad(
                "写出与「\(t)」对齐的三条财务验收信号（现金流/资产/风险）",
                "列出当前现金流、负债与收入来源各三条数字，并标出最大缺口",
                "把「\(ttl)」落成可截图证据：一页表或记账导出占位",
                path1.isEmpty ? "为「\(p)」写一条本周可证伪的小假设并定义推翻条件" : "对照「\(path1)」补一条本周可验证的推进里程碑"
            )
        }
        if hub.contains("健康") || t.contains("健康") {
            return quad(
                "写下与「\(t)」相关的三条可量化基线（睡眠/体感/指标）",
                "锁定一次线下或可复用的确认动作（检查/复诊/教练）并写入日历",
                "列出三条会抵消进展的触发器及对应替代动作",
                "准备 7 天极简打卡表，只勾关键信号不做长篇日记"
            )
        }
        if hub.contains("身材") || hub.contains("健身") || t.contains("身材") {
            return quad(
                "记录本周训练容量与体重/围度基线（数字即可）",
                "定义「\(ttl)」的最低有效剂量：每周几次、每次几分钟",
                "列出三条饮食或作息上的最大泄漏点并各配一条补丁",
                "预约一次复盘时间点，只看趋势不看单日波动"
            )
        }
        if hub.contains("学业") || hub.contains("成绩") || t.contains("学业") {
            return quad(
                "把「\(ttl)」拆成可打分的三条掌握信号（题型/速度/错误类型）",
                "找出一张代表性试卷或作业并标出 Top3 失分结构",
                "安排本周唯一主攻块：只攻一个结构直到可复述解法",
                "写一条「过关证据」：能给别人讲清的 3 分钟讲解提纲"
            )
        }
        let detailHint = d.isEmpty ? "本关交付物与自证方式" : String(d.prefix(52))
        return quad(
            "写清「\(t)」与「\(ttl)」过关后外界可观察到的变化",
            "列出本关 3 条可检验信号，避免主观形容词",
            d.isEmpty ? "定义最小证据包（文档/截图/链接）并命名存档位置" : "把核心说明压成清单：\(detailHint)",
            "锁定问责方式：日程提醒或同伴检查的具体时间"
        )
    }

    private static func expeditionLocalLevels(theme: String, ultimate: String) -> [ExpeditionGeneratedLevel] {
        let base = ultimate.isEmpty ? theme : ultimate
        return [
            ExpeditionGeneratedLevel(order: 1, title: "启程 · 澄清验收标准", detail: "写下「\(base)」完成后你可以用哪三个信号判断是否达成。", estimatedMinutes: 12),
            ExpeditionGeneratedLevel(order: 2, title: "测绘 · 资源与障碍", detail: "列出当前拥有的资源与最大阻碍各三条。", estimatedMinutes: 15),
            ExpeditionGeneratedLevel(order: 3, title: "试跑 · 最小行动", detail: "完成本周唯一一个最小可验证行动，并记录结果。", estimatedMinutes: 20),
            ExpeditionGeneratedLevel(order: 4, title: "固化 · 周期复盘", detail: "按周复盘进度，调整下一周的关卡优先级。", estimatedMinutes: 15),
        ]
    }
}
