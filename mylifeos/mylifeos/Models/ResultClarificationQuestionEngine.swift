//
//  ResultClarificationQuestionEngine.swift
//  mylifeos
//
//  Question Engine — 问题生成器（三引擎流水线 · 第三步）
//  根据 decisionType 生成下一轮澄清问题（一个问题、一个缺口）。
//

import Foundation

enum ResultClarificationQuestionEngine {

    struct Output: Equatable, Codable {
        let question: String
        let options: [String]
        let forbiddenReasonCheck: String

        func jsonString() -> String {
            let payload: [String: Any] = [
                "question": question,
                "options": options,
                "forbiddenReasonCheck": forbiddenReasonCheck,
            ]
            guard JSONSerialization.isValidJSONObject(payload),
                  let data = try? JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys]),
                  let text = String(data: data, encoding: .utf8)
            else { return "" }
            return text
        }
    }

    private static let forbiddenMarkers = [
        "内容定位", "稳定更新", "背单词", "刷题", "打卡", "复盘",
        "计划", "步骤", "预算", "时间安排", "获客方法", "行动方案",
        "补充数量", "补充时间", "进入验证目标",
    ]

    /// AI 问题生成器系统提示词
    static let questionEnginePrompt = """
    # Question Engine 问题生成器

    你的任务是：
    根据 decisionType 生成下一轮澄清问题。
    只生成一个问题。
    只补一个缺口。
    不要输出行动方案。

    规则：

    1. CLARIFY
    用于抽象愿景。
    模板：
    当你说「{用户原词}」时，你更接近哪一种？
    选项必须是不同现实方向。
    例如：
    A 财富结果
    B 事业结果
    C 关系结果
    D 健康结果
    E 作品/影响力结果

    2. PURPOSE
    用于手段。
    模板：
    你希望通过「{用户原词}」获得什么结果？
    选项必须是结果方向，不能是执行步骤。
    例如：做自媒体
    A 获得收入
    B 打造个人品牌
    C 获得影响力
    D 给产品/业务引流
    E 表达观点/记录生活

    3. REPAIR
    用于困境。
    模板：
    你现在最想先解决哪个现实结果？
    例如：失业
    A 找到新工作
    B 获得临时收入
    C 转行进入新行业
    D 提升可求职能力
    E 以上都不是

    4. COMPONENT_OR_RESULT
    用于身份目标。
    身份本身不是结果，禁止输出 A 是/B 调整确认。
    必须直接追问：成为之后更想先获得哪种可验证结果？
    选项必须是入职 / 接单 / 获得资格 / 获得客户 / 完成作品 等现实结果。

    5. STATE_TO_RESULT
    用于情绪状态。
    模板：
    你更希望先变成哪种可观察的结果？
    例如：怕让别人失望
    A 敢表达真实想法
    B 减少讨好别人
    C 建立自我标准
    D 能接受别人不满意
    E 以上都不是

    6. CONVERGE_CHECK
    用于结果句。
    如果已经是结果句：
    输出：
    结果澄清完成：{结果句}
    下一步进入验证目标AI。
    如果还不是结果句：
    继续追问它背后的具体结果。

    全局禁止：
    内容定位、稳定更新、背单词、刷题、打卡、复盘、计划、步骤、预算、时间安排、获客方法、行动方案。

    输出格式（只返回 JSON）：
    {"question":"","options":["A ...","B ...","C ...","D ...","E 以上都不是"],"forbiddenReasonCheck":""}
    """

    // MARK: - Local generation

    static func generate(
        decision: ResultClarificationDecisionModeEngine.Decision,
        userInput: String,
        context: ResultClarificationNextStepMap.FollowUpContext? = nil
    ) -> Output {
        let trimmed = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let ctx = context ?? ResultClarificationNextStepMap.FollowUpContext(initialWish: trimmed)
        let mode = decision.decisionType
        let label = strippedLabel(trimmed)

        if mode == .convergeCheck
            && GoalClarificationStopGate.passesResultSentenceGate(currentNode: trimmed) {
            return Output(
                question: "结果澄清完成：\(trimmed)。下一步进入验证目标AI。",
                options: [],
                forbiddenReasonCheck: forbiddenCheck(question: "", options: [])
            )
        }

        let internalType = ResultClarificationDecisionModeEngine.toDecisionType(mode, userInput: trimmed)
        let anchor = ResultClarificationDecisionModeEngine.anchorKey(for: trimmed, mode: mode)

        if let plan = ResultClarificationProgressRuleEngine.planForDecisionType(
            internalType,
            anchorKey: anchor,
            context: ctx
        ) {
            return Output(
                question: plan.questionLead,
                options: plan.options,
                forbiddenReasonCheck: forbiddenCheck(question: plan.questionLead, options: plan.options)
            )
        }

        return fallbackOutput(mode: mode, label: label, userInput: trimmed)
    }

    static func generate(userInput: String) -> Output {
        let detection = ResultClarificationStructureDetector.detect(userInput: userInput)
        let decision = ResultClarificationDecisionModeEngine.decide(from: detection)
        return generate(decision: decision, userInput: userInput)
    }

    // MARK: - Private

    private static func fallbackOutput(
        mode: ResultClarificationDecisionModeEngine.DecisionMode,
        label: String,
        userInput: String
    ) -> Output {
        let question: String
        let rawOptions: [String]

        switch mode {
        case .clarify:
            question = "当你说「\(label)」时，你更接近哪一种？"
            rawOptions = ["财富结果", "事业结果", "关系结果", "健康结果", "作品/影响力结果"]
        case .purpose:
            question = "你希望通过「\(label)」获得什么结果？"
            rawOptions = ["获得收入", "打造个人品牌", "获得影响力", "给产品/业务引流", "表达观点/记录生活"]
        case .repair:
            question = "你现在最想先解决哪个现实结果？"
            rawOptions = ["找到新工作", "获得临时收入", "转行进入新行业", "提升可求职能力", "以上都不是"]
        case .componentOrResult:
            question = "成为「\(label)」之后，你更想先获得哪种可验证结果？"
            rawOptions = ["获得可入职资格", "获得第一份工作", "获得第一位客户", "完成代表作品", "以上都不是"]
        case .stateToResult:
            question = "你更希望先变成哪种可观察的结果？"
            rawOptions = ["敢表达真实想法", "减少讨好别人", "建立自我标准", "能接受别人不满意", "以上都不是"]
        case .convergeCheck:
            question = "请补充更具体的结果描述（对象、数量或可观察变化）。"
            rawOptions = ["补充具体结果", "换个说法", "我想重新描述", "以上都不是"]
        }

        return Output(
            question: question,
            options: rawOptions,
            forbiddenReasonCheck: forbiddenCheck(question: question, options: rawOptions)
        )
    }

    /// AI JSON 用：带 A/B/C/D 前缀的选项
    static func aiFormattedOutput(from output: Output) -> Output {
        Output(
            question: output.question,
            options: labelOptions(output.options),
            forbiddenReasonCheck: output.forbiddenReasonCheck
        )
    }

    private static func labelOptions(_ options: [String]) -> [String] {
        let letters = ["A", "B", "C", "D", "E", "F"]
        return options.enumerated().map { index, text in
            let letter = letters[index]
            if text.hasPrefix("A ") || text.hasPrefix("B ") { return text }
            return "\(letter) \(text)"
        }
    }

    private static func strippedLabel(_ text: String) -> String {
        var s = text.trimmingCharacters(in: .whitespacesAndNewlines)
        for prefix in ["我要", "我想", "想要", "希望"] {
            if s.hasPrefix(prefix) {
                s = String(s.dropFirst(prefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
                break
            }
        }
        return s.isEmpty ? text : s
    }

    private static func forbiddenCheck(question: String, options: [String]) -> String {
        let corpus = (question + " " + options.joined(separator: " ")).lowercased()
        let hits = forbiddenMarkers.filter { corpus.contains($0.lowercased()) }
        if hits.isEmpty { return "通过：未含执行/验证类禁用词" }
        return "未通过：含禁用词 \(hits.joined(separator: "、"))"
    }
}
