//
//  ResultClarificationGoalLadder.swift
//  mylifeos
//
//  四层目标阶梯：愿景 → 方向 → 结果 → 验证目标
//  愿景/方向层禁止收敛、禁止补充数量/时间、禁止进入验证目标。
//

import Foundation

enum ResultClarificationGoalLadder {

    enum Level: String, Codable, Equatable {
        case vision = "愿景层"
        case direction = "方向层"
        case result = "结果层"
        case verification = "验证目标层"
    }

    static let visionToDirectionOptions = [
        "财富成功",
        "事业成功",
        "家庭成功",
        "健康成功",
        "影响力成功",
    ]

    private static let directionSuffixes = ["财富成功", "事业成功", "家庭成功", "健康成功", "影响力成功"]
    private static let legacyDirectionMarkers = [
        "经济成功", "职业成功", "学业成功", "生活状态成功",
        "经济翻身", "职业翻身", "学业翻身", "生活品质翻身",
    ]

    private static let resultMarkers = [
        "获得稳定收入", "获得第一批客户", "产品上线", "团队建立",
        "获得晋升", "建立个人品牌", "拥有稳定家庭", "获得100万资产",
        "公司连续盈利", "盈亏平衡", "首轮融资", "获得稳定客户", "月收入达到",
        "年收入达到", "存款达到", "资产达到", "成功录取", "成功转行",
    ]

    private static let directionProgressMarkers = [
        "创业成功", "职场成功", "专业成就", "个人品牌",
        "财富成功", "事业成功", "家庭成功", "健康成功", "影响力成功",
    ]

    private static let supplementPromptMarkers = [
        "补充数量", "补充时间", "补充结果类型", "补充统计口径", "补充一句",
    ]

    // MARK: - Detection

    static func isPureVisionExpression(_ text: String) -> Bool {
        let corpus = stripped(text).lowercased()
        guard !corpus.isEmpty else { return false }
        if isDirectionExpression(corpus) || isResultExpression(corpus) { return false }

        let markers = [
            "掌控人生", "改变命运", "改变人生", "翻身", "逆袭", "有底气",
            "停止漂泊", "拥有选择权", "有资格选择", "活出精彩", "理想人生",
            "人生赢家", "光宗耀祖", "衣锦还乡", "影响世界", "伟大", "自由",
            "活得有意义", "有出息", "被认可", "骄傲", "自己的事业", "拥有事业",
            "不想像", "不像这样", "证明自己", "活得有尊严", "不再害怕未来",
            "优秀的人", "更优秀的人", "很优秀的人", "变优秀", "成为优秀",
        ]
        if markers.contains(where: { corpus.contains($0) }) { return true }

        if corpus == "成功" || corpus.hasSuffix("成功") && corpus.count <= 6 {
            return true
        }
        if corpus.contains("成功") && !directionSuffixes.contains(where: { corpus.contains($0) })
            && !resultMarkers.contains(where: { corpus.contains($0) })
            && !corpus.contains("创业") && !corpus.contains("晋升") {
            let bare = corpus.replacingOccurrences(of: "我想", with: "")
                .replacingOccurrences(of: "我要", with: "")
                .replacingOccurrences(of: "想要", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if bare == "成功" || bare == "要成功" { return true }
        }
        return false
    }

    static func isDirectionExpression(_ text: String) -> Bool {
        let corpus = stripped(text).lowercased()
        if directionSuffixes.contains(where: { corpus.contains($0) }) { return true }
        return legacyDirectionMarkers.contains(where: { corpus.contains($0) })
    }

    static func isResultExpression(_ text: String) -> Bool {
        let corpus = stripped(text).lowercased()
        return resultMarkers.contains(where: { corpus.contains($0) })
            || (corpus.contains("成功") && (corpus.contains("创业") || corpus.contains("盈利") || corpus.contains("晋升")))
    }

    static func isVerificationReady(_ text: String) -> Bool {
        let corpus = stripped(text).lowercased()
        if corpus.range(of: #"\d+"#, options: .regularExpression) == nil { return false }
        let hasTime = corpus.contains("天") || corpus.contains("月") || corpus.contains("年")
            || corpus.contains("周") || corpus.contains("个月内") || corpus.contains("年内")
        let hasMetric = corpus.contains("万") || corpus.contains("元") || corpus.contains("用户")
            || corpus.contains("客户") || corpus.contains("粉丝") || corpus.contains("付费")
            || corpus.contains("收入") || corpus.contains("盈利") || corpus.contains("kg")
        if hasTime && hasMetric { return true }
        return hasMetric && corpus.range(of: #"\d+"#, options: .regularExpression) != nil
    }

    static func currentLevel(
        initialWish: String,
        selectedPath: [String],
        draftGoal: String,
        lastChoice: String = ""
    ) -> Level {
        ResultClarificationProgressRuleEngine.ladderLevel(
            initialWish: initialWish,
            selectedPath: selectedPath,
            draftGoal: draftGoal,
            lastChoice: lastChoice
        )
    }

    static func mustBlockConvergence(level: Level) -> Bool {
        level == .vision || level == .direction
    }

    static func mustBlockSupplementPrompt(level: Level) -> Bool {
        level == .vision || level == .direction
    }

    static func isSupplementQuantityTimePrompt(_ options: [String]) -> Bool {
        let joined = options.joined(separator: " ")
        return supplementPromptMarkers.contains { joined.localizedCaseInsensitiveContains($0) }
    }

    // MARK: - Ladder navigation

    static func directionToResultOptions(for direction: String) -> [String] {
        let ctx = ResultClarificationNextStepMap.FollowUpContext(
            currentNode: direction,
            initialWish: direction,
            lastSelection: direction
        )
        return ResultClarificationProgressRuleEngine.nextOptions(context: ctx)
            ?? legacyDirectionToResultOptions(for: direction)
    }

    static func resultToVerificationOptions(for result: String) -> [String] {
        let ctx = ResultClarificationNextStepMap.FollowUpContext(
            currentNode: result,
            initialWish: result,
            lastSelection: result
        )
        return ResultClarificationProgressRuleEngine.nextOptions(context: ctx)
            ?? legacyResultToVerificationOptions(for: result)
    }

    static func nextLadderOptions(
        initialWish: String,
        selectedPath: [String],
        currentNode: String,
        lastSelection: String
    ) -> [String]? {
        let ctx = ResultClarificationNextStepMap.FollowUpContext(
            currentNode: currentNode,
            confirmedPath: selectedPath,
            initialWish: initialWish,
            lastSelection: lastSelection
        )
        return ResultClarificationProgressRuleEngine.nextOptions(context: ctx)
    }

    static func canProceedToVerification(
        initialWish: String,
        selectedPath: [String],
        draftGoal: String
    ) -> Bool {
        ResultClarificationProgressRuleEngine.canProceedToVerification(
            initialWish: initialWish,
            selectedPath: selectedPath,
            draftGoal: draftGoal
        )
    }

    static func ladderQuestionLead(level: Level, anchor: String) -> String {
        switch level {
        case .vision:
            return "你说的「\(anchor)」属于愿景层，还不能直接进入验证目标。请先选择你更接近哪一种成功方向："
        case .direction:
            return "从「\(anchor)」继续，请选择你更接近哪一种目标结果："
        case .result:
            return "从「\(anchor)」继续，请确认你的目标结果："
        case .verification:
            return "请确认目标结果："
        }
    }

    // MARK: - Private

    private static func pathContainsDirectionLayer(_ corpus: String) -> Bool {
        directionSuffixes.contains(where: { corpus.contains($0) })
            || legacyDirectionMarkers.contains(where: { corpus.contains($0) })
    }

    private static func pathContainsResultLayer(_ corpus: String) -> Bool {
        resultMarkers.contains(where: { corpus.contains($0) })
            || directionProgressMarkers.contains(where: { corpus.contains($0) && corpus.contains("获得") })
            || corpus.contains("获得稳定收入") || corpus.contains("获得第一批客户")
            || corpus.contains("连续盈利") || corpus.contains("稳定客户")
    }

    private static func legacyDirectionToResultOptions(for direction: String) -> [String] {
        let key = stripped(direction).lowercased()
        if key.contains("事业") || key.contains("职业") {
            return ["创业成功", "职场成功", "专业成就", "个人品牌"]
        }
        return ["获得一项可验证结果", "建立个人品牌", "获得稳定收入", "完成阶段性突破"]
    }

    private static func legacyResultToVerificationOptions(for result: String) -> [String] {
        let key = stripped(result).lowercased()
        if key.contains("收入") || key.contains("客户") {
            return ["90天获得10位付费客户", "6个月内盈亏平衡", "1年内稳定收入", "自定义验证标准"]
        }
        return ["90天内达成可验证结果", "6个月内达成可验证结果", "1年内达成可验证结果", "自定义时间周期"]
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
