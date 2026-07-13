//
//  EndpointRecommendationAIService.swift
//  mylifeos
//
//  新建领地：根据具体目标生成 3 个「完成证明」型终点选项。
//

import Foundation

enum EndpointRecommendationAIService {
    enum EndpointAIError: LocalizedError {
        case missingInput
        case missingAPIKey
        case emptyResponse

        var errorDescription: String? {
            switch self {
            case .missingInput:
                return "先选择路径，我再帮你推荐完成证明。"
            case .missingAPIKey:
                return "未配置南坡万中转站 API Key。"
            case .emptyResponse:
                return "AI 没有返回可用终点。"
            }
        }
    }

    private struct ChatPayload: Encodable {
        struct Message: Encodable {
            let role: String
            let content: String
        }

        let model: String
        let temperature: Double
        let messages: [Message]
        let response_format: [String: String]
        let max_tokens: Int
    }

    private struct ChatResponse: Decodable {
        struct Choice: Decodable {
            struct Message: Decodable {
                let content: String?
            }

            let message: Message
        }

        let choices: [Choice]
    }

    private struct EndpointPayload: Decodable {
        struct EndpointOption: Decodable {
            let name: String?
            let title: String?
            let suitable_for: String?
            let success_standard: String?
            let recommendation_reason: String?
        }

        let endpoints: [EndpointOption]
        let endpointTitles: [String]

        private enum CodingKeys: String, CodingKey {
            case endpoints
            case endpointTitles = "endpoint_titles"
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            endpoints = (try? container.decode([EndpointOption].self, forKey: .endpoints)) ?? []
            endpointTitles =
                (try? container.decode([String].self, forKey: .endpoints))
                ?? (try? container.decode([String].self, forKey: .endpointTitles))
                ?? []
        }
    }

    /// 步骤 4：根据「具体目标」生成可验收的完成证明（终点），不是目标本身。
    static func generateCompletionProofs(
        territoryName: String,
        specificGoal: String,
        vagueWish: String = "",
        planningContext: String = ""
    ) async throws -> [String] {
        let territory = territoryName.trimmingCharacters(in: .whitespacesAndNewlines)
        let goal = specificGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !goal.isEmpty else { throw EndpointAIError.missingInput }
        guard let apiKey = APIConfig.resolvedAPIKey(for: .blueprint), !apiKey.isEmpty else {
            throw EndpointAIError.missingAPIKey
        }
        guard let url = URL(string: APIConfig.chatCompletionsURL(for: .blueprint)) else {
            throw URLError(.badURL)
        }

        let wish = vagueWish.trimmingCharacters(in: .whitespacesAndNewlines)

        let payload = ChatPayload(
            model: APIConfig.chatModel(for: .blueprint),
            temperature: 0.4,
            messages: [
                .init(
                    role: "system",
                    content: """
                    你是 RMP Life OS 的终点设定助手。用户已有一个「具体目标」，你要给出 3 个「完成证明」（终点）：客观、可核对的结果信号，用来验收目标是否完成。

                    ---
                    # 层级（必须遵守）
                    想达到的结果 → 具体目标 → 终点（完成证明）
                    示例：财富自由 → 完成 RMP 最小闭环 → 10 位真实用户完成一次完整体验并给出反馈

                    终点 ≠ 具体目标。禁止把具体目标换个说法当终点。

                    ---
                    # 先判断目标类型，再写终点
                    A. 执行型（做出产品、减重、备考、收到收入）→ 终点 = 可量化结果（人数、金额、分数、体重）
                    B. 规划/拆解型（把 X 拆成计划、梳理路径、制定方案、盘点现状）→ 终点 = 可交付物（文档、清单、里程碑表、书面方案）
                    C. 探索/验证型（验证方向是否可行）→ 终点 = 真实反馈或交易信号

                    ---
                    # 针对「规划/拆解型」目标的示例（重点）
                    具体目标：把「财富自由」拆成 90 天可验证目标
                    ✗ 错误终点：完成「把财富自由拆成 90 天可验证目标」并有成功信号
                    ✓ 正确终点：
                    - 产出含 3 个里程碑的 90 天财务行动计划（每项有金额与日期）
                    - 完成财务现状盘点表（资产/负债/月支出 + 3 项可优化点）
                    - 书面确定第一笔可验证收入路径（来源 + 目标金额 + 截止日期）

                    ---
                    # 其他好例子
                    - 具体目标：完成 RMP 最小闭环 → 终点：10 位真实用户完成一次完整体验并给出反馈
                    - 具体目标：90 天减重 5kg → 终点：体重较起点下降 5kg 并有前后对比记录
                    - 具体目标：存够 3 个月生活费 → 终点：账户余额达到 3 个月固定支出总额

                    ---
                    # 硬性禁止（出现即无效，必须重写）
                    - 复述具体目标：「完成 XXX」「完成「XXX」并有至少 1 条成功信号」
                    - 空洞套话：可验收、可核对、成功信号、完成凭证（没有具体数字/交付物时）
                    - 抽象词作终点：财富自由、变优秀、成功、变健康、幸福
                    - name 与具体目标高度重合（超过 60% 相同字）

                    ---
                    # 每个选项字段
                    1. name：完成证明，10-28 字，必须含具体数字或明确交付物
                    2. suitable_for：适合哪类人/哪种验收方式，8-18 字
                    3. success_standard：与 name 一致的量化/可核对标准，禁止比 name 更空
                    4. recommendation_reason：为什么这能证明「具体目标」完成，8-24 字

                    只返回 JSON，不要 markdown。
                    {"endpoints":[{"name":"产出含3个里程碑的90天财务行动计划","suitable_for":"规划拆解型目标","success_standard":"文档列出3项里程碑，每项有金额与完成日期","recommendation_reason":"用可交付计划表证明拆解完成"}]}
                    """
                ),
                .init(
                    role: "user",
                    content: """
                    \(planningContext.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "" : "前序规划信息：\n\(planningContext)\n\n")
                    领地：\(territory.isEmpty ? "未命名领地" : territory)
                    想达到的结果：\(wish.isEmpty ? "（未提供）" : wish)
                    具体目标：\(goal)

                    请按以下步骤思考（内心完成，不输出过程）：
                    1. 判断「具体目标」属于执行型、规划拆解型还是探索验证型
                    2. 完成后用户手上会多出什么可展示、可核对的东西？
                    3. 检查 name 是否复述了具体目标——若是，重写

                    生成正好 3 个互不重复的完成证明选项。
                    """
                )
            ],
            response_format: ["type": "json_object"],
            max_tokens: 900
        )

        let aiResults = try await performRequest(payload, specificGoal: goal)
        let valid = aiResults.filter { !isInvalidCompletionProof($0, specificGoal: goal) }
        if valid.count >= 3 {
            return Array(valid.prefix(3))
        }
        let local = localCompletionProofSuggestions(
            specificGoal: goal,
            vagueWish: wish,
            territoryName: territory
        )
        return unique(valid + local).prefix(3).map { $0 }
    }

    /// 兼容旧流程：根据模糊愿望生成候选（优先使用 generateCompletionProofs）。
    static func generateEndpoints(territoryName: String, answer: String) async throws -> [String] {
        try await generateCompletionProofs(
            territoryName: territoryName,
            specificGoal: answer,
            vagueWish: answer
        )
    }

    /// 本地兜底：AI 不可用或返回无效复述时使用。
    static func localCompletionProofSuggestions(
        specificGoal: String,
        vagueWish: String = "",
        territoryName: String = ""
    ) -> [String] {
        let text = specificGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return [] }

        let corpus = (text + vagueWish + territoryName).lowercased()
        let isPlanningGoal = ["拆成", "拆分", "拆解", "梳理", "制定", "盘点", "规划", "计划表", "路线图"]
            .contains { text.contains($0) }

        if isPlanningGoal || (text.contains("可验证目标") && text.contains("拆")) {
            return [
                "产出含3个里程碑的90天行动计划表｜适合：规划拆解型目标｜成功标准：文档列出3项里程碑，每项有量化指标与完成日期｜推荐理由：用可交付计划表证明拆解完成",
                "完成现状盘点文档并标注3个优先行动项｜适合：需要先摸清起点的人｜成功标准：盘点表含关键数据与3条可执行下一步｜推荐理由：盘点+行动项证明规划落地",
                "书面确定第一笔可验证成果路径｜适合：想先锁定近期突破口的人｜成功标准：写明来源、目标数值与90天内截止日期｜推荐理由：用具体路径证明方向已收成可执行项"
            ]
        }

        if text.contains("RMP") || text.contains("产品") || text.contains("闭环") || text.contains("MVP") {
            return [
                "10位真实用户完成一次完整体验并给出反馈｜适合：产品最小闭环验证｜成功标准：至少10位非熟人用户走通核心流程并留下有效反馈｜推荐理由：直接验证最小闭环是否被真实使用",
                "产品可被真实用户访问并完成一次核心使用｜适合：刚完成开发需验证可用性的人｜成功标准：有可访问链接且1位非开发者完成核心操作｜推荐理由：先证明产品真的能用",
                "收到3条来自目标用户的改进建议｜适合：已有初版需迭代方向的人｜成功标准：记录3条可执行的反馈并标注优先级｜推荐理由：用真实反馈证明闭环在运转"
            ]
        }
        if text.contains("减") || text.contains("健身") || text.contains("体重") || text.contains("脂") {
            return [
                "90天内减重5kg｜适合：可量化的身体目标｜成功标准：体重达到目标数值并有前后对比记录｜推荐理由：用可核对数据证明减脂目标完成",
                "连续4周每周完成3次运动打卡｜适合：需要先建立节奏的人｜成功标准：4周内每周≥3次运动记录｜推荐理由：用持续执行证明习惯已建立",
                "体脂率或腰围达到预设目标值｜适合：关注体型变化的人｜成功标准：测量值达到目标并有记录截图｜推荐理由：多维度数据交叉验证"
            ]
        }
        if text.contains("英语") || text.contains("语言") || text.contains("口语") {
            return [
                "完成100小时英语训练并完成一次10分钟英文表达｜适合：技能型目标验收｜成功标准：累计100小时训练记录 + 一次10分钟英文表达｜推荐理由：同时验证投入量与输出能力",
                "通过一次模拟考试达到目标分数｜适合：有明确考试节点的人｜成功标准：模考分数达到预设线｜推荐理由：用分数证明阶段性达标",
                "完成30天每日口语打卡｜适合：需要建立练习节奏的人｜成功标准：30天打卡记录无中断超过2天｜推荐理由：用持续练习证明执行到位"
            ]
        }
        if corpus.contains("财富") || corpus.contains("自由") || corpus.contains("收入") || corpus.contains("副业")
            || corpus.contains("赚钱") || corpus.contains("理财") || corpus.contains("储蓄") || corpus.contains("生活费") {
            return [
                "存够3个月生活费的现金储备｜适合：想先建立安全垫的人｜成功标准：账户余额达到3个月固定支出总额｜推荐理由：用可核对余额证明财务基础",
                "获得第一笔副业真实收入｜适合：想验证赚钱路径的人｜成功标准：收到第一笔与目标相关的真实付款｜推荐理由：用真实交易验证方向可行",
                "完成财务现状盘点表｜适合：还不清楚起点的人｜成功标准：列出资产/负债/月支出并标注3个可优化项｜推荐理由：盘点表是后续行动的基础交付物"
            ]
        }
        if text.contains("考") || text.contains("证") || text.contains("CET") || text.contains("六级") || text.contains("四级") {
            return [
                "考试成绩达到官方通过线或目标分数｜适合：目标考试已明确的人｜成功标准：获得官方可查的通过或成绩凭证｜推荐理由：终点清楚可直接倒推备考",
                "完成近5套真题并整理错题清单｜适合：基础不稳需摸底的人｜成功标准：5套真题完成且错题分类归档｜推荐理由：先找到最影响通过的失分点",
                "连续30天完成备考计划打卡｜适合：执行节奏不稳定的人｜成功标准：30天内每日训练记录完整｜推荐理由：先证明备考节奏能持续"
            ]
        }

        return [
            "产出1个可展示的阶段成果｜适合：想先落地可见产出的人｜成功标准：成果可被他人查看并附完成日期｜推荐理由：可见交付物比空话更可验收",
            "获得1次来自真实对象的反馈｜适合：不确定方向是否可行的人｜成功标准：记录反馈内容与来源｜推荐理由：外部反馈证明方向经过验证",
            "连续执行30天并完成一次复盘｜适合：需要建立稳定节奏的人｜成功标准：30天执行记录 + 1份复盘文档｜推荐理由：用短周期证明可持续"
        ]
    }

    /// 判断完成证明是否在复述具体目标或使用空洞模板。
    static func isInvalidCompletionProof(_ raw: String, specificGoal: String) -> Bool {
        let proof = raw
            .split(separator: "｜")
            .first
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            ?? raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let goal = specificGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !proof.isEmpty else { return true }

        if proof == goal { return true }
        if !goal.isEmpty, proof.contains(goal) { return true }
        if proof.hasPrefix("完成「"), proof.contains("」") {
            return true
        }

        let hollowPatterns = [
            "并有至少1条可核对",
            "并有至少 1 条可核对",
            "至少1条可核对的成功信号",
            "至少 1 条可核对的成功信号",
            "有可展示、可复查的完成凭证",
            "先建立可验收的完成证明",
        ]
        if hollowPatterns.contains(where: { raw.contains($0) }) { return true }

        let abstractOnly = ["财富自由", "变优秀", "成功", "变健康", "幸福"]
        if abstractOnly.contains(proof) { return true }

        if !goal.isEmpty {
            let overlap = characterOverlapRatio(proof, goal)
            if overlap > 0.55 { return true }
        }

        return false
    }

    private static func performRequest(_ payload: ChatPayload, specificGoal: String = "") async throws -> [String] {
        guard let apiKey = APIConfig.resolvedAPIKey(for: .blueprint), !apiKey.isEmpty else {
            throw EndpointAIError.missingAPIKey
        }
        guard let url = URL(string: APIConfig.chatCompletionsURL(for: .blueprint)) else {
            throw URLError(.badURL)
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(payload)
        request.timeoutInterval = 20

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await APIConfig.aiURLSession.data(for: request)
        } catch {
            throw APIConfig.AIHTTPError.transport(underlying: error, provider: .openAI)
        }

        guard let http = response as? HTTPURLResponse else {
            throw APIConfig.AIHTTPError.badStatus(code: -1, summary: nil, provider: .openAI)
        }
        guard (200 ..< 300).contains(http.statusCode) else {
            throw APIConfig.AIHTTPError.badStatus(
                code: http.statusCode,
                summary: APIConfig.aiErrorSummary(from: data),
                provider: .openAI
            )
        }

        let chat = try JSONDecoder().decode(ChatResponse.self, from: data)
        guard let content = chat.choices.first?.message.content,
              let jsonData = normalizedJSONText(content).data(using: .utf8),
              let decoded = try? JSONDecoder().decode(EndpointPayload.self, from: jsonData)
        else {
            throw EndpointAIError.emptyResponse
        }

        let structured = decoded.endpoints
            .map(flattenEndpointOption)
            .filter { !$0.isEmpty }
        let legacy = decoded.endpointTitles
            .map(cleanEndpoint)
            .filter { !$0.isEmpty }
        let endpoints = structured.isEmpty ? legacy : structured
        let filtered = specificGoal.isEmpty
            ? endpoints
            : endpoints.filter { !isInvalidCompletionProof($0, specificGoal: specificGoal) }
        guard !filtered.isEmpty else { throw EndpointAIError.emptyResponse }
        return Array(unique(filtered).prefix(3))
    }

    private static func characterOverlapRatio(_ a: String, _ b: String) -> Double {
        let setA = Set(a)
        let setB = Set(b)
        guard !setA.isEmpty, !setB.isEmpty else { return 0 }
        let intersection = setA.intersection(setB).count
        return Double(intersection) / Double(min(setA.count, setB.count))
    }

    private static func flattenEndpointOption(_ option: EndpointPayload.EndpointOption) -> String {
        let name = cleanEndpoint(option.name ?? option.title ?? "")
        guard !name.isEmpty else { return "" }
        let suitable = cleanInline(option.suitable_for ?? "", maxLength: 24)
        let standard = cleanInline(option.success_standard ?? "", maxLength: 34)
        let reason = cleanInline(option.recommendation_reason ?? "", maxLength: 34)
        return [
            name,
            suitable.isEmpty ? "" : "适合：\(suitable)",
            standard.isEmpty ? "" : "成功标准：\(standard)",
            reason.isEmpty ? "" : "推荐理由：\(reason)"
        ]
        .filter { !$0.isEmpty }
        .joined(separator: "｜")
    }

    private static func normalizedJSONText(_ raw: String) -> String {
        var text = raw
            .replacingOccurrences(of: "```json", with: "", options: .caseInsensitive)
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if let start = text.firstIndex(of: "{"), let end = text.lastIndex(of: "}"), start <= end {
            text = String(text[start ... end])
        }
        return text
    }

    private static func cleanEndpoint(_ raw: String) -> String {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let prefixes = ["终点：", "目标：", "旗帜：", "可选终点："]
        for prefix in prefixes where text.hasPrefix(prefix) {
            text.removeFirst(prefix.count)
            text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if text.count > 48 {
            text = String(text.prefix(48)).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return text
    }

    private static func cleanInline(_ raw: String, maxLength: Int) -> String {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        text = text.replacingOccurrences(of: "\n", with: " ")
        if text.count > maxLength {
            text = String(text.prefix(maxLength)).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return text
    }

    private static func unique(_ items: [String]) -> [String] {
        var seen = Set<String>()
        return items.filter { seen.insert($0).inserted }
    }
}
