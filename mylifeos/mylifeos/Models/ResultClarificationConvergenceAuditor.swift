//
//  ResultClarificationConvergenceAuditor.swift
//  mylifeos
//
//  收敛审查器 V1：防止系统提前收敛。
//  五道审查题全部通过 → ALLOW_CONVERGENCE；任意失败 → CONTINUE_ASKING。
//

import Foundation

enum ResultClarificationConvergenceAuditor {

    enum ResultType: String, Codable, Equatable, CaseIterable {
        case vision = "VISION"
        case method = "METHOD"
        case emotion = "EMOTION"
        case problem = "PROBLEM"
        case result = "RESULT"
    }

    enum Verdict: String, Codable, Equatable {
        case allowConvergence = "ALLOW_CONVERGENCE"
        case continueAsking = "CONTINUE_ASKING"
    }

    enum CheckId: String, Codable, Equatable, CaseIterable {
        case resultType = "result_type"
        case userCanJudgeCompletion = "user_can_judge_completion"
        case hasCompletionCriteria = "has_completion_criteria"
        case isMethod = "is_method"
        case isVision = "is_vision"
    }

    struct CheckResult: Equatable, Codable {
        let id: CheckId
        let passed: Bool
        let reason: String
    }

    struct Report: Equatable, Codable {
        let verdict: Verdict
        let resultType: ResultType
        let checks: [CheckResult]
        let reason: String

        var allowsConvergence: Bool { verdict == .allowConvergence }
        var failures: [String] { checks.filter { !$0.passed }.map(\.reason) }

        func jsonString() -> String {
            let payload: [String: Any] = [
                "verdict": verdict.rawValue,
                "resultType": resultType.rawValue,
                "reason": reason,
                "checks": checks.map { [
                    "id": $0.id.rawValue,
                    "passed": $0.passed,
                    "reason": $0.reason,
                ] },
            ]
            guard JSONSerialization.isValidJSONObject(payload),
                  let data = try? JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys]),
                  let text = String(data: data, encoding: .utf8)
            else { return "" }
            return text
        }
    }

    /// 收敛审查器专用 Prompt（与本地 `audit` 对齐）
    static let auditorPrompt = """
    # RMP 收敛审查器（Convergence Auditor）V1

    唯一任务：防止系统提前收敛。
    禁止：生成问题 · 生成候选 · 生成计划 · 生成验证目标

    ## 审查问题1 · 当前结果属于什么类型？
    VISION · METHOD · EMOTION · PROBLEM · RESULT
    如果不是 RESULT → FAIL · 禁止收敛

    ## 审查问题2 · 用户是否能够判断完成？
    获得Offer → YES · 成功/自由/创业 → NO
    如果 NO → FAIL

    ## 审查问题3 · 结果是否存在明确完成标准？
    减重10公斤/获得100用户 → YES · 提高能力 → NO
    如果 NO → FAIL

    ## 审查问题4 · 结果是否属于方法？
    创业/写作/考研/做自媒体/学习编程/健身/时间管理 → YES → FAIL

    ## 审查问题5 · 结果是否属于愿景？
    成功/改变命运/自由/幸福/优秀/证明自己 → YES → FAIL

    ## 输出规则
    全部通过 → ALLOW_CONVERGENCE
    任意失败 → CONTINUE_ASKING

    ## 最终原则
    宁可多问一轮。不要把创业/赚钱方向/成功/改变命运/自由/变优秀收敛成最终结果。

    本地硬门禁：`ResultClarificationConvergenceAuditor.audit`
    """

    // MARK: - Public

    /// 收敛审查主入口
    static func audit(currentNode: String) -> Report {
        let text = stripped(currentNode)
        let corpus = text.lowercased()
        let resultType = classifyResultType(text: text, corpus: corpus)
        let checks = [
            checkResultType(resultType),
            checkUserCanJudgeCompletion(text: text, corpus: corpus, resultType: resultType),
            checkHasCompletionCriteria(text: text, corpus: corpus, resultType: resultType),
            checkIsMethod(text: text, corpus: corpus),
            checkIsVision(text: text, corpus: corpus),
        ]
        let allPassed = checks.allSatisfy(\.passed)
        let verdict: Verdict = allPassed ? .allowConvergence : .continueAsking
        let reason: String
        if allPassed {
            reason = "五道审查全部通过，允许收敛"
        } else if let first = checks.first(where: { !$0.passed }) {
            reason = first.reason
        } else {
            reason = "审查未通过，继续澄清"
        }
        return Report(verdict: verdict, resultType: resultType, checks: checks, reason: reason)
    }

    static func allowsConvergence(currentNode: String) -> Bool {
        audit(currentNode: currentNode).allowsConvergence
    }

    // MARK: - Question 1

    static func classifyResultType(text: String, corpus: String) -> ResultType {
        guard !corpus.isEmpty else { return .vision }

        if GoalClarificationStopGate.passesResultSentenceGate(currentNode: text) {
            return .result
        }

        let gate = GoalClarificationStopGate.evaluate(currentNode: text)
        switch gate.layer {
        case .vision:
            return .vision
        case .means, .execution, .direction:
            return .method
        case .emotion, .psychologicalMotivation:
            return .emotion
        case .dilemma:
            return .problem
        case .outcome:
            return .result
        case .verificationTarget:
            return .method
        }
    }

    private static func checkResultType(_ type: ResultType) -> CheckResult {
        if type == .result {
            return CheckResult(
                id: .resultType,
                passed: true,
                reason: "当前类型为 RESULT，可进入后续审查"
            )
        }
        return CheckResult(
            id: .resultType,
            passed: false,
            reason: "当前类型为 \(type.rawValue)，不是 RESULT，禁止收敛"
        )
    }

    // MARK: - Question 2

    private static func checkUserCanJudgeCompletion(
        text: String,
        corpus: String,
        resultType: ResultType
    ) -> CheckResult {
        if resultType != .result {
            return CheckResult(
                id: .userCanJudgeCompletion,
                passed: false,
                reason: "非 RESULT 类型，用户无法判断完成"
            )
        }
        if cannotJudgeCompletionMarkers.contains(where: { matchesMarker($0, in: corpus) }) {
            return CheckResult(
                id: .userCanJudgeCompletion,
                passed: false,
                reason: "用户无法判断「\(text)」是否完成"
            )
        }
        if hasCompletionJudgmentMarkers(corpus) {
            return CheckResult(
                id: .userCanJudgeCompletion,
                passed: true,
                reason: "用户可判断完成与否"
            )
        }
        return CheckResult(
            id: .userCanJudgeCompletion,
            passed: false,
            reason: "缺少可判断完成的终点信号"
        )
    }

    // MARK: - Question 3

    private static func checkHasCompletionCriteria(
        text: String,
        corpus: String,
        resultType: ResultType
    ) -> CheckResult {
        if resultType != .result {
            return CheckResult(
                id: .hasCompletionCriteria,
                passed: false,
                reason: "非 RESULT 类型，无明确完成标准"
            )
        }
        if vagueCapabilityMarkers.contains(where: { matchesMarker($0, in: corpus) }) {
            return CheckResult(
                id: .hasCompletionCriteria,
                passed: false,
                reason: "「\(text)」缺少明确完成标准"
            )
        }
        if hasExplicitCompletionCriteria(corpus) {
            return CheckResult(
                id: .hasCompletionCriteria,
                passed: true,
                reason: "存在明确完成标准"
            )
        }
        return CheckResult(
            id: .hasCompletionCriteria,
            passed: false,
            reason: "完成标准不够明确"
        )
    }

    // MARK: - Question 4

    private static func checkIsMethod(text: String, corpus: String) -> CheckResult {
        if methodMarkers.contains(where: { matchesMarker($0, in: corpus) }) {
            return CheckResult(
                id: .isMethod,
                passed: false,
                reason: "「\(text)」属于方法，禁止收敛"
            )
        }
        let gate = GoalClarificationStopGate.evaluate(currentNode: text)
        if gate.layer == .means || gate.layer == .execution {
            return CheckResult(
                id: .isMethod,
                passed: false,
                reason: "手段/执行层不是结果，禁止收敛"
            )
        }
        return CheckResult(
            id: .isMethod,
            passed: true,
            reason: "不属于方法"
        )
    }

    // MARK: - Question 5

    private static func checkIsVision(text: String, corpus: String) -> CheckResult {
        if visionMarkers.contains(where: { matchesMarker($0, in: corpus) }) {
            return CheckResult(
                id: .isVision,
                passed: false,
                reason: "「\(text)」属于愿景，禁止收敛"
            )
        }
        let gate = GoalClarificationStopGate.evaluate(currentNode: text)
        if gate.layer == .vision || gate.layer == .psychologicalMotivation {
            return CheckResult(
                id: .isVision,
                passed: false,
                reason: "愿景/心理感受不是结果，禁止收敛"
            )
        }
        return CheckResult(
            id: .isVision,
            passed: true,
            reason: "不属于愿景"
        )
    }

    // MARK: - Markers

    private static let cannotJudgeCompletionMarkers = [
        "成功", "自由", "创业", "优秀", "幸福", "证明自己", "改变命运",
        "有底气", "翻身", "逆袭", "掌控人生", "赚钱方向", "找到方向",
        "找到赚钱方向", "找到适合自己的赚钱方向", "变优秀", "变好",
        "赚钱", "获得收入", "增加收入", "提高收入",
    ]

    private static let vagueCapabilityMarkers = [
        "提高能力", "提升能力", "增强能力", "改善能力", "获得能力",
        "提升自己", "改善自己", "优化自己", "自我提升", "能力提升",
    ]

    private static let methodMarkers = [
        "创业", "写作", "考研", "做自媒体", "学习编程", "健身", "时间管理",
        "做短视频", "做直播", "学英语", "学编程", "考证", "读书",
        "学日语", "学法语", "练瑜伽", "跑步", "游泳",
    ]

    private static let visionMarkers = [
        "成功", "改变命运", "自由", "幸福", "优秀", "证明自己",
        "有底气", "翻身", "逆袭", "掌控人生", "变优秀", "被认可",
        "活得精彩", "有价值", "人生赢家", "财务自由",
    ]

    private static func hasCompletionJudgmentMarkers(_ corpus: String) -> Bool {
        let endpointMarkers = [
            "offer", "录用", "录取", "资格", "上岸", "脱单", "伴侣",
            "客户", "用户", "粉丝", "付费", "收入", "工资", "月入", "年入",
            "减到", "降到", "瘦到", "减重", "kg", "公斤", "斤",
            "证书", "面试", "编制", "岗位", "关系", "表达", "边界",
            "覆盖生活费", "第一笔", "副业收入", "稳定收入",
        ]
        if endpointMarkers.contains(where: corpus.contains) { return true }
        if corpus.range(of: #"\d+"#, options: .regularExpression) != nil { return true }
        return GoalClarificationStopGate.passesResultSentenceGate(currentNode: corpus)
    }

    private static func hasExplicitCompletionCriteria(_ corpus: String) -> Bool {
        if corpus.range(of: #"\d+"#, options: .regularExpression) != nil { return true }
        if corpus.contains("offer") || corpus.contains("录用") || corpus.contains("录取") { return true }
        if corpus.contains("减到") || corpus.contains("降到") || corpus.contains("瘦到") { return true }
        if (corpus.contains("用户") || corpus.contains("客户") || corpus.contains("粉丝"))
            && (corpus.contains("付费") || corpus.contains("个") || corpus.contains("位")) {
            return true
        }
        if corpus.contains("覆盖") && (corpus.contains("生活费") || corpus.contains("支出")) {
            return true
        }
        if corpus.contains("第一笔") && (corpus.contains("收入") || corpus.contains("钱")) {
            return true
        }
        if corpus.contains("副业收入") || corpus.contains("稳定收入") || corpus.contains("稳定副业") {
            return true
        }
        if corpus.contains("稳定客户") || corpus.contains("项目交付") || corpus.contains("通过考试")
            || corpus.contains("进入大厂") || corpus.contains("早起习惯") {
            return true
        }
        if corpus.contains("表达") && corpus.contains("需求") { return true }
        if corpus.contains("稳定") && corpus.contains("关系") { return true }
        if corpus.contains("脱单") || corpus.contains("找到伴侣") { return true }

        let dims = ResultClarificationRefinement.assessVerifiability(corpus)
        if dims.objectClear && dims.metricClear { return true }
        return false
    }

    private static func matchesMarker(_ marker: String, in corpus: String) -> Bool {
        let lower = marker.lowercased()
        if corpus == lower { return true }
        let exactOnly = ["创业", "自由", "成功", "优秀", "幸福", "写作", "考研", "健身"]
        if exactOnly.contains(marker) {
            return corpus == lower
        }
        return corpus.contains(lower)
    }

    private static func stripped(_ text: String) -> String {
        var s = text.trimmingCharacters(in: .whitespacesAndNewlines)
        for prefix in ["我要", "我想", "想要", "希望", "目标是", "计划"] {
            if s.hasPrefix(prefix) {
                s = String(s.dropFirst(prefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
                break
            }
        }
        return s
    }
}
