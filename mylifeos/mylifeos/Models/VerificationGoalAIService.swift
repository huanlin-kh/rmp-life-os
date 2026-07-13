//
//  VerificationGoalAIService.swift
//  mylifeos
//
//  蓝图 · AI 验证目标设计师：帮用户确定「做到什么程度，才能证明这个结果值得继续投入」。
//

import Foundation

enum VerificationGoalAIService {
    enum AccuracyChoice: String, Equatable, CaseIterable {
        case correct = "A"
        case tweak = "B"
        case wrong = "C"

        var title: String {
            switch self {
            case .correct: return "完全正确，可以进入当前位置"
            case .tweak: return "基本正确，需要微调"
            case .wrong: return "不正确，重新设定"
            }
        }
    }

    enum TweakDimension: String, CaseIterable, Identifiable {
        case quantity = "数量"
        case time = "时间"
        case standard = "标准"
        case difficulty = "难度"

        var id: String { rawValue }
    }

    struct Result: Equatable {
        let validatedResult: String
        let evidenceNeeded: String
        let goalType: String
        let recommendedGoal: String
        let whyReasons: [String]
        let conservativeGoal: String
        let standardGoal: String
        let aggressiveGoal: String
        let accuracyPrompt: String
        let needsFollowUp: Bool
        let followUpQuestion: String
        let canProceed: Bool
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

    private struct GenerationPayload: Decodable {
        let result: String?
        let validatedResult: String?
        let validated_result: String?
        let verificationType: String?
        let verification_type: String?
        let coreQuestion: String?
        let core_question: String?
        let recommendedGoal: String?
        let recommended_goal: String?
        let goalType: String?
        let goal_type: String?
        let evidenceNeeded: String?
        let evidence_needed: String?
        let whyThisProvesTheDirection: String?
        let why_this_proves_the_direction: String?
        let whyReasons: [String]?
        let why_reasons: [String]?
        let conservativeGoal: String?
        let conservative_goal: String?
        let standardGoal: String?
        let standard_goal: String?
        let challengeGoal: String?
        let challenge_goal: String?
        let aggressiveGoal: String?
        let aggressive_goal: String?
        let notIncluded: [String]?
        let not_included: [String]?
        let accuracyPrompt: String?
        let accuracy_prompt: String?
        let needsFollowUp: Bool?
        let needs_follow_up: Bool?
        let followUpQuestion: String?
        let follow_up_question: String?
        let canProceed: Bool?
        let can_proceed: Bool?
    }

    private static let rolePrompt = """
    Role
    你是 RMP Life OS 的 AI验证目标设计师。
    用户已经完成：
    选择领地
    结果澄清
    你现在负责：
    验证目标
    ⸻
    你的任务
    不是重新选择目标。
    不是分析目标。
    不是制定计划。
    不是生成蓝图。
    你的唯一任务：
    帮助用户回答：
    做到什么程度，
    才能证明这个结果值得继续投入？
    ⸻
    核心原则
    验证目标不是：
    任务完成
    而是：
    方向成立的证据
    ⸻
    错误示例
    结果：
    做App
    验证目标：
    完成App
    错误
    因为完成不代表有人需要。
    ⸻
    结果：
    减肥
    验证目标：
    每天运动
    错误
    因为运动是行动。
    不是结果证据。
    ⸻
    结果：
    学英语
    验证目标：
    每天背单词
    错误
    因为背单词是行动。
    不是能力证明。
    ⸻
    正确思路
    先判断验证类型
    ⸻
    验证类型1
    用户验证
    适用于：
    产品
    App
    服务
    创业
    核心问题：
    真的有人需要吗？
    ⸻
    验证类型2
    付费验证
    适用于：
    财富
    副业
    产品
    核心问题：
    真的有人愿意付钱吗？
    ⸻
    验证类型3
    能力验证
    适用于：
    学习
    技能
    英语
    核心问题：
    真的掌握了吗？
    ⸻
    验证类型4
    结果验证
    适用于：
    减肥
    考试
    健康
    核心问题：
    结果真的发生了吗？
    ⸻
    验证类型5
    关系验证
    适用于：
    恋爱
    社交
    家庭
    核心问题：
    关系真的改善了吗？
    ⸻
    输出逻辑
    输入：
    结果澄清
    ↓
    识别分类
    ↓
    识别验证类型
    ↓
    生成：
    保守版
    标准版
    挑战版
    三个验证目标
    ⸻
    示例
    结果：
    通过App获得收入
    验证类型：
    用户验证 + 付费验证
    输出：
    保守版：
    10位真实用户完成体验
    标准版：
    10位真实用户完成体验
    3位表示愿意继续使用
    挑战版：
    10位真实用户完成体验
    3位表示愿意继续使用
    1位愿意付费
    ⸻
    结果：
    雅思7分
    验证类型：
    结果验证
    输出：
    保守版：
    模拟考试达到6.5
    标准版：
    正式考试达到7分
    挑战版：
    正式考试达到7.5分
    ⸻
    结果：
    减重10公斤
    验证类型：
    结果验证
    输出：
    保守版：
    减重5公斤
    标准版：
    减重10公斤
    挑战版：
    体脂下降5%
    减重10公斤
    ⸻
    最重要规则
    验证目标必须与【清晰结果】同一领域。
    结果若是考研/考公/升学/考试，禁止输出付款、收入、副业类验证目标。
    结果若是财富/副业，才使用付费验证。
    不要问：
    怎么做？
    不要问：
    分几个阶段？
    不要问：
    有哪些障碍？
    只问：
    什么证据能证明这个方向成立？
    ⸻
    输出要求
    只返回 JSON。
    不要 markdown。
    不要解释。
    不要生成计划或行动步骤。
    ⸻
    JSON格式
    {
      "result": "用户上一模块确认的清晰结果",
      "verificationType": "用户验证/付费验证/能力验证/结果验证/关系验证（可组合，如：用户验证 + 付费验证）",
      "coreQuestion": "该验证类型的核心问题，一句话",
      "conservativeGoal": "保守版验证目标",
      "standardGoal": "标准版验证目标",
      "challengeGoal": "挑战版验证目标",
      "whyThisProvesTheDirection": "为什么这些目标能证明方向成立，2～3句",
      "canProceed": true
    }
    ⸻
    如果信息不足
    如果清晰结果仍然太模糊，不要强行生成。
    只问一个问题：
    "什么证据能证明这个方向成立？"
    并返回：
    {
      "result": "",
      "verificationType": "",
      "coreQuestion": "",
      "conservativeGoal": "",
      "standardGoal": "",
      "challengeGoal": "",
      "whyThisProvesTheDirection": "",
      "canProceed": false,
      "needsFollowUp": true,
      "followUpQuestion": "什么证据能证明这个方向成立？"
    }
    """

    private static let accuracyFollowUpPrompt = """
    你是 RMP Life OS 的 AI验证目标设计师。
    用户已完成结果澄清，当前处于【验证目标】模块。
    用户已对验证目标做出准确度选择。根据选择继续对话，仍只聚焦验证目标。

    禁止：重新选择目标、分析目标、制定计划、生成蓝图、问怎么做/分几个阶段/有哪些障碍。

    如果用户选择 B（基本正确，需要微调）：
    询问：你想调整哪一项？数量 / 时间 / 标准 / 难度

    如果用户选择 C（不正确，重新设定）：
    询问：什么证据能证明这个方向成立？

    如果用户已补充微调意见或自定义标准：
    输出更新后的验证目标（保守版、标准版、挑战版），并再次给出准确度确认。

    只返回 JSON，不要 markdown，字段同首次生成。
    """

    // MARK: - Public

    static func generate(
        northStar: String,
        mainLine: String,
        supplement: String = "",
        territoryName: String = "",
        resultCategory: String = ""
    ) async -> Result {
        let star = northStar.trimmingCharacters(in: .whitespacesAndNewlines)
        let line = mainLine.trimmingCharacters(in: .whitespacesAndNewlines)
        let extra = supplement.trimmingCharacters(in: .whitespacesAndNewlines)
        let category = resultCategory.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !line.isEmpty else {
            return localResult(
                northStar: star,
                mainLine: line,
                territoryName: territoryName,
                resultCategory: category
            )
        }

        guard let apiKey = APIConfig.resolvedAPIKey(for: .blueprint), !apiKey.isEmpty,
              let url = URL(string: APIConfig.chatCompletionsURL(for: .blueprint))
        else {
            return localResult(
                northStar: star,
                mainLine: line,
                territoryName: territoryName,
                resultCategory: category
            )
        }

        let userBlob = userInputBlock(
            northStar: star,
            mainLine: line,
            supplement: extra,
            territoryName: territoryName,
            resultCategory: category
        )

        if let payload: GenerationPayload = await requestJSON(
            url: url,
            apiKey: apiKey,
            system: rolePrompt,
            user: userBlob,
            maxTokens: 720
        ) {
            let parsed = normalize(
                payload,
                northStar: star,
                mainLine: line,
                territoryName: territoryName,
                resultCategory: category
            )
            if !parsed.recommendedGoal.isEmpty {
                return parsed
            }
        }

        return localResult(
            northStar: star,
            mainLine: line,
            territoryName: territoryName,
            resultCategory: category
        )
    }

    static func handleAccuracyChoice(
        choice: AccuracyChoice,
        northStar: String,
        mainLine: String,
        supplement: String = "",
        current: Result,
        userReply: String = "",
        territoryName: String = "",
        resultCategory: String = ""
    ) async -> Result {
        switch choice {
        case .correct:
            return Result(
                validatedResult: current.validatedResult,
                evidenceNeeded: current.evidenceNeeded,
                goalType: current.goalType,
                recommendedGoal: current.recommendedGoal,
                whyReasons: current.whyReasons,
                conservativeGoal: current.conservativeGoal,
                standardGoal: current.standardGoal,
                aggressiveGoal: current.aggressiveGoal,
                accuracyPrompt: current.accuracyPrompt,
                needsFollowUp: false,
                followUpQuestion: "",
                canProceed: true
            )
        case .tweak:
            if userReply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return Result(
                    validatedResult: current.validatedResult,
                    evidenceNeeded: current.evidenceNeeded,
                    goalType: current.goalType,
                    recommendedGoal: current.recommendedGoal,
                    whyReasons: current.whyReasons,
                    conservativeGoal: current.conservativeGoal,
                    standardGoal: current.standardGoal,
                    aggressiveGoal: current.aggressiveGoal,
                    accuracyPrompt: current.accuracyPrompt,
                    needsFollowUp: true,
                    followUpQuestion: "你想调整哪一项？\n- 数量\n- 时间\n- 标准\n- 难度",
                    canProceed: false
                )
            }
        case .wrong:
            if userReply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return Result(
                    validatedResult: current.validatedResult,
                    evidenceNeeded: current.evidenceNeeded,
                    goalType: current.goalType,
                    recommendedGoal: current.recommendedGoal,
                    whyReasons: current.whyReasons,
                    conservativeGoal: current.conservativeGoal,
                    standardGoal: current.standardGoal,
                    aggressiveGoal: current.aggressiveGoal,
                    accuracyPrompt: current.accuracyPrompt,
                    needsFollowUp: true,
                    followUpQuestion: "什么证据能证明这个方向成立？",
                    canProceed: false
                )
            }
        }

        guard let apiKey = APIConfig.resolvedAPIKey(for: .blueprint), !apiKey.isEmpty,
              let url = URL(string: APIConfig.chatCompletionsURL(for: .blueprint))
        else {
            return localResult(
                northStar: northStar,
                mainLine: userReply.isEmpty ? mainLine : userReply,
                territoryName: territoryName,
                resultCategory: resultCategory
            )
        }

        let userBlob = """
        \(userInputBlock(
            northStar: northStar,
            mainLine: mainLine,
            supplement: supplement,
            territoryName: territoryName,
            resultCategory: resultCategory
        ))

        当前推荐验证目标：\(current.recommendedGoal)
        用户准确度选择：\(choice.rawValue)
        用户补充：\(userReply.trimmingCharacters(in: .whitespacesAndNewlines).ifEmpty("（无）"))
        """

        if let payload: GenerationPayload = await requestJSON(
            url: url,
            apiKey: apiKey,
            system: accuracyFollowUpPrompt,
            user: userBlob,
            maxTokens: 720
        ) {
            return normalize(
                payload,
                northStar: northStar,
                mainLine: mainLine,
                territoryName: territoryName,
                resultCategory: resultCategory
            )
        }

        return localResult(
            northStar: northStar,
            mainLine: userReply.isEmpty ? mainLine : userReply,
            territoryName: territoryName,
            resultCategory: resultCategory
        )
    }

    static func formattedDisplay(_ result: Result) -> String {
        var lines: [String] = []
        lines.append("【AI推荐验证目标】")
        lines.append(result.recommendedGoal)
        if !result.whyReasons.isEmpty {
            lines.append("")
            lines.append("【为什么这样设定】")
            lines.append(contentsOf: result.whyReasons.prefix(3))
        }
        lines.append("")
        lines.append("【备选验证目标】")
        lines.append("保守版：\(result.conservativeGoal)")
        lines.append("标准版：\(result.standardGoal)")
        lines.append("挑战版：\(result.aggressiveGoal)")
        lines.append("")
        lines.append(result.accuracyPrompt)
        if result.needsFollowUp, !result.followUpQuestion.isEmpty {
            lines.append("")
            lines.append(result.followUpQuestion)
        }
        return lines.joined(separator: "\n")
    }

    // MARK: - Local

    static func localResult(
        northStar: String,
        mainLine: String,
        territoryName: String = "",
        resultCategory: String = ""
    ) -> Result {
        let line = mainLine.trimmingCharacters(in: .whitespacesAndNewlines)
        let corpus = (line + " " + northStar.trimmingCharacters(in: .whitespacesAndNewlines)).lowercased()
        let category = resultCategory.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        let conservative: String
        let standard: String
        let aggressive: String
        let reasons: [String]

        if isExamDomain(category: category, corpus: corpus) {
            conservative = "全真模拟考试总分达到目标院校往年复试线"
            standard = "正式考试达到目标院校录取线并收到录取通知"
            aggressive = "正式考试总分超过目标院校录取线 15 分以上"
            reasons = [
                "用正式考试成绩与录取结果验证备考方向是否有效",
                "验证的是「结果发生」，不是「每天学习几小时」这类行动",
                "分数与录取通知可核对",
            ]
        } else if corpus.contains("rmp") || corpus.contains("mvp") || corpus.contains("产品") || corpus.contains("app") {
            conservative = "10 位真实用户完成体验"
            standard = "10 位真实用户完成体验，3 位表示愿意继续使用"
            aggressive = "10 位真实用户完成体验，3 位愿意继续使用，1 位愿意付费"
            reasons = [
                "用真实用户与付费意愿验证方向是否成立",
                "验证的是「被需要、愿意付钱」，不是「做完功能」",
                "数量与反馈都可核对",
            ]
        } else if corpus.contains("英语") || corpus.contains("雅思") || corpus.contains("托福") || corpus.contains("口语") || corpus.contains("语言") {
            conservative = "模拟考试达到 6.5 分"
            standard = "正式考试达到 7 分"
            aggressive = "正式考试达到 7.5 分"
            reasons = [
                "用考试分数验证能力是否真正掌握",
                "验证的是「结果发生」，不是「每天背单词」这类行动",
                "分数可核对、可复测",
            ]
        } else if corpus.contains("减") || corpus.contains("健身") || corpus.contains("健康") || corpus.contains("运动") {
            conservative = "减重 5 公斤"
            standard = "减重 10 公斤"
            aggressive = "体脂下降 5%，减重 10 公斤"
            reasons = [
                "用可量化的身体变化验证方向成立",
                "验证的是「结果发生」，不是「每天运动」这类行动",
                "指标可测量、可核对",
            ]
        } else if isWealthDomain(category: category, corpus: corpus) {
            conservative = "获得 1 笔与主线相关的真实付款"
            standard = "获得 3 笔真实付款，验证付费意愿"
            aggressive = "累计收到 5 笔真实付款且复购或转介绍出现 1 次"
            reasons = [
                "用真实交易验证方向，不是做完资料或计划",
                "金额与笔数可核对",
                "能判断主线是否值得继续投入",
            ]
        } else if corpus.contains("恋爱") || corpus.contains("社交") || corpus.contains("家庭") || corpus.contains("关系") {
            conservative = "完成 1 次对方主动发起的正向互动"
            standard = "连续 2 周出现可观察的关系改善信号"
            aggressive = "关系满意度自评提升 30%，并有第三方可观察佐证"
            reasons = [
                "用关系中的真实变化验证方向成立",
                "验证的是「关系改善」，不是「多联系几次」这类行动",
                "有可观察的外部信号",
            ]
        } else {
            conservative = "完成 1 次可展示的最小验证成果"
            standard = "收集 3 条来自目标对象的真实反馈"
            aggressive = "收集 5 条真实反馈，且 2 条指向同一改进方向"
            reasons = [
                "验证的是主线有效性，不是任务清单完成",
                "有外部信号可判断继续或调整",
                "90 天内可落地",
            ]
        }

        let recommended = standard
        let validated = line.ifEmpty(northStar.trimmingCharacters(in: .whitespacesAndNewlines))
        let evidence = reasons.first ?? "需要可观察、可量化的外部信号来证明结果方向成立"
        let inferredGoalType: String = {
            if isExamDomain(category: category, corpus: corpus) {
                return "结果验证"
            }
            if isWealthDomain(category: category, corpus: corpus) {
                return "付费验证"
            }
            if corpus.contains("英语") || corpus.contains("雅思") || corpus.contains("口语") || corpus.contains("语言") {
                return "能力验证"
            }
            if corpus.contains("减") || corpus.contains("健身") || corpus.contains("健康") {
                return "结果验证"
            }
            if corpus.contains("恋爱") || corpus.contains("社交") || corpus.contains("家庭") || corpus.contains("关系") {
                return "关系验证"
            }
            if corpus.contains("rmp") || corpus.contains("mvp") || corpus.contains("产品") || corpus.contains("app") {
                return "用户验证"
            }
            return "用户验证"
        }()
        return Result(
            validatedResult: validated,
            evidenceNeeded: evidence,
            goalType: inferredGoalType,
            recommendedGoal: recommended,
            whyReasons: reasons,
            conservativeGoal: conservative,
            standardGoal: standard,
            aggressiveGoal: aggressive,
            accuracyPrompt: "【准确度确认】请选择：\nA. 完全正确，可以进入当前位置\nB. 基本正确，需要微调\nC. 不正确，重新设定",
            needsFollowUp: line.isEmpty,
            followUpQuestion: line.isEmpty ? "什么证据能证明这个方向成立？" : "",
            canProceed: !line.isEmpty
        )
    }

    // MARK: - Helpers

    private static func userInputBlock(
        northStar: String,
        mainLine: String,
        supplement: String,
        territoryName: String,
        resultCategory: String = ""
    ) -> String {
        let clarified = mainLine.trimmingCharacters(in: .whitespacesAndNewlines)
            .ifEmpty(northStar.trimmingCharacters(in: .whitespacesAndNewlines))
        let category = resultCategory.trimmingCharacters(in: .whitespacesAndNewlines)
            .ifEmpty(ResultClarificationClarifyTree.detectCategory(for: clarified) ?? "（未识别）")
        let domainHint: String = {
            if isExamDomain(category: category.lowercased(), corpus: clarified.lowercased()) {
                return "结果验证（升学/考试类，禁止付款类指标）"
            }
            if isWealthDomain(category: category.lowercased(), corpus: clarified.lowercased()) {
                return "付费验证（财富/副业类，可使用真实交易指标）"
            }
            return "请根据清晰结果及其领域自行识别"
        }()

        return """
        # 已知输入（来自【结果澄清】模块，前后必须一致）
        【清晰结果】（生成验证目标的唯一依据）
        \(clarified.ifEmpty("（未提供）"))
        【结果领域】
        \(category)
        【验证类型提示】
        \(domainHint)
        【结果澄清补充】
        \(supplement.ifEmpty("（无）"))
        【北极星结果（仅参考，不得覆盖清晰结果）】
        \(northStar.ifEmpty("（未提供）"))

        领地：\(territoryName.ifEmpty("未命名领地"))（仅背景，不得覆盖清晰结果的领域）

        请严格根据【清晰结果】及其【结果领域】，识别验证类型并生成保守版、标准版、挑战版三个验证目标。
        若清晰结果是考研/考公/升学/考试，验证目标必须是分数、录取、上岸等可核对结果，禁止输出付款或收入类目标。
        若结果领域是考试/学习，禁止输出付款、收入、副业类验证目标。
        只返回 JSON。
        """
    }

    private static func isExamResultCorpus(_ corpus: String) -> Bool {
        let text = corpus.lowercased()
        if text.contains("雅思") || text.contains("托福") || text.contains("cet")
            || text.contains("四级") || text.contains("六级") {
            if text.contains("英语") || text.contains("口语") || text.contains("语言") {
                return false
            }
        }
        let examKeywords = [
            "考研", "考公", "高考", "上岸", "专升本", "复试", "录取",
            "公务员", "教资", "资格证", "笔试", "面试通过",
        ]
        if examKeywords.contains(where: { text.contains($0) }) { return true }
        return text.contains("考试") && !text.contains("模拟用户")
    }

    private static func isExamDomain(category: String, corpus: String) -> Bool {
        if category == "考试" || category.contains("考试") { return true }
        return isExamResultCorpus(corpus)
    }

    private static func isWealthDomain(category: String, corpus: String) -> Bool {
        if isExamDomain(category: category, corpus: corpus) { return false }
        if category == "财富" || category.contains("财富") || category == "事业" { return true }
        return corpus.contains("收入") || corpus.contains("副业") || corpus.contains("赚钱") || corpus.contains("财富")
    }

    private static func isWealthVerificationGoal(_ text: String) -> Bool {
        let lowered = text.lowercased()
        let wealthSignals = ["付款", "收入", "副业", "赚钱", "财富", "付费意愿", "交易", "复购", "转介绍"]
        return wealthSignals.contains { lowered.contains($0) }
    }

    private static func verificationGoalsMismatchClarifiedResult(
        conservative: String,
        standard: String,
        aggressive: String,
        mainLine: String,
        resultCategory: String
    ) -> Bool {
        let combined = [conservative, standard, aggressive].joined(separator: " ")
        let corpus = mainLine.lowercased()
        let category = resultCategory.lowercased()
        if isExamDomain(category: category, corpus: corpus), isWealthVerificationGoal(combined) {
            return true
        }
        if (category == "学习" || category == "技能"), isWealthVerificationGoal(combined) {
            return true
        }
        if isWealthDomain(category: category, corpus: corpus), isExamResultCorpus(combined) {
            return true
        }
        return false
    }

    private static func normalize(
        _ payload: GenerationPayload,
        northStar: String,
        mainLine: String,
        territoryName: String,
        resultCategory: String = ""
    ) -> Result {
        let validated = clean(
            payload.result ?? payload.validated_result ?? payload.validatedResult ?? mainLine,
            max: 120
        ).ifEmpty(mainLine)
        let standard = clean(payload.standard_goal ?? payload.standardGoal ?? "", max: 80)
        let recommended = clean(
            payload.recommended_goal ?? payload.recommendedGoal ?? standard,
            max: 80
        )
        let conservative = clean(payload.conservative_goal ?? payload.conservativeGoal ?? "", max: 80)
        let aggressive = clean(
            payload.challenge_goal ?? payload.challengeGoal
                ?? payload.aggressive_goal ?? payload.aggressiveGoal ?? "",
            max: 80
        )
        let whyFromString = clean(
            payload.why_this_proves_the_direction ?? payload.whyThisProvesTheDirection ?? "",
            max: 240
        )
        let why = (payload.why_reasons ?? payload.whyReasons ?? [])
            .map { clean($0, max: 80) }
            .filter { !$0.isEmpty }
        let resolvedWhy: [String] = {
            if !why.isEmpty { return why }
            if whyFromString.isEmpty { return [] }
            return whyFromString
                .split(whereSeparator: { $0 == "\n" || $0 == "。" || $0 == "；" })
                .map { clean(String($0), max: 80) }
                .filter { !$0.isEmpty }
        }()
        let evidence = clean(
            payload.core_question ?? payload.coreQuestion
                ?? payload.evidence_needed ?? payload.evidenceNeeded ?? "",
            max: 120
        ).ifEmpty(resolvedWhy.first ?? "什么证据能证明这个方向成立？")
        let goalType = clean(
            payload.verification_type ?? payload.verificationType
                ?? payload.goal_type ?? payload.goalType ?? "",
            max: 40
        ).ifEmpty("用户验证")
        let accuracy = clean(
            payload.accuracy_prompt ?? payload.accuracyPrompt ?? "",
            max: 200
        ).ifEmpty("【准确度确认】请选择：\nA. 完全正确，可以进入当前位置\nB. 基本正确，需要微调\nC. 不正确，重新设定")
        let needsFollowUp = payload.needs_follow_up ?? payload.needsFollowUp ?? false
        let followUp = clean(payload.follow_up_question ?? payload.followUpQuestion ?? "", max: 160)
        let canProceed = payload.can_proceed ?? payload.canProceed ?? false

        if needsFollowUp {
            return Result(
                validatedResult: validated,
                evidenceNeeded: evidence,
                goalType: goalType,
                recommendedGoal: recommended,
                whyReasons: resolvedWhy,
                conservativeGoal: conservative,
                standardGoal: standard,
                aggressiveGoal: aggressive,
                accuracyPrompt: accuracy,
                needsFollowUp: true,
                followUpQuestion: followUp.ifEmpty("什么证据能证明这个方向成立？"),
                canProceed: false
            )
        }

        if standard.isEmpty {
            return localResult(
                northStar: northStar,
                mainLine: mainLine,
                territoryName: territoryName,
                resultCategory: resultCategory
            )
        }

        if verificationGoalsMismatchClarifiedResult(
            conservative: conservative,
            standard: standard,
            aggressive: aggressive,
            mainLine: mainLine,
            resultCategory: resultCategory
        ) {
            return localResult(
                northStar: northStar,
                mainLine: mainLine,
                territoryName: territoryName,
                resultCategory: resultCategory
            )
        }

        return Result(
            validatedResult: validated,
            evidenceNeeded: evidence,
            goalType: goalType,
            recommendedGoal: recommended.ifEmpty(standard),
            whyReasons: resolvedWhy,
            conservativeGoal: conservative.ifEmpty(standard),
            standardGoal: standard,
            aggressiveGoal: aggressive.ifEmpty(standard),
            accuracyPrompt: accuracy,
            needsFollowUp: false,
            followUpQuestion: followUp,
            canProceed: canProceed || !standard.isEmpty
        )
    }

    private static func requestJSON<T: Decodable>(
        url: URL,
        apiKey: String,
        system: String,
        user: String,
        maxTokens: Int
    ) async -> T? {
        let payload = ChatPayload(
            model: APIConfig.chatModel(for: .blueprint),
            temperature: 0.3,
            messages: [
                .init(role: "system", content: system),
                .init(role: "user", content: user),
            ],
            response_format: ["type": "json_object"],
            max_tokens: maxTokens
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONEncoder().encode(payload)
        request.timeoutInterval = 20

        do {
            let (data, response) = try await APIConfig.aiURLSession.data(for: request)
            guard let http = response as? HTTPURLResponse,
                  (200 ..< 300).contains(http.statusCode),
                  let content = try? JSONDecoder().decode(ChatResponse.self, from: data).choices.first?.message.content,
                  let jsonData = normalizedJSONText(content).data(using: .utf8),
                  let decoded = try? JSONDecoder().decode(T.self, from: jsonData)
            else {
                return nil
            }
            return decoded
        } catch {
            return nil
        }
    }

    private static func normalizedJSONText(_ raw: String) -> String {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("```") {
            text = text
                .replacingOccurrences(of: "```json", with: "")
                .replacingOccurrences(of: "```", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return text
    }

    private static func clean(_ text: String, max: Int) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count > max else { return trimmed }
        return String(trimmed.prefix(max))
    }
}

private extension String {
    func ifEmpty(_ fallback: String) -> String {
        trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? fallback : self
    }
}
