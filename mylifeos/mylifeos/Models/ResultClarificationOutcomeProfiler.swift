import Foundation

enum ResultClarificationOutcomeProfiler {
    static func profile(
        surfaceExpression: String,
        history: [String] = []
    ) -> ResultClarificationOutcomeProfile {
        let surface = stripIntentPrefix(surfaceExpression)
        let latestSpecific = latestSpecificOutcome(in: history)
        let anchor = latestSpecific.isEmpty ? surface : latestSpecific

        if let concrete = concreteProfile(from: anchor, surfaceExpression: surfaceExpression) {
            return concrete
        }
        if let method = methodProfile(from: anchor, surfaceExpression: surfaceExpression) {
            return method
        }
        return vagueProfile(from: anchor, surfaceExpression: surfaceExpression)
    }

    static func reportFallback(
        territoryName: String,
        initialWish: String,
        history: [String]
    ) -> ResultClarificationOutcomeProfile {
        let seed = firstNonEmpty([initialWish] + history) ?? territoryName
        let direct = profile(surfaceExpression: seed, history: history)
        if direct.canRecommend { return direct }

        let corpus = ([seed, territoryName] + history).joined(separator: " ")
        let lower = corpus.lowercased()
        let sentence: String
        let change: String
        let object: String
        if containsAny(lower, ["自媒体", "内容", "公众号", "短视频"]) {
            sentence = "通过内容创作获得可持续的副业收入或稳定客户"
            object = "内容创作"
            change = "获得副业收入或客户"
        } else if containsAny(lower, ["赚钱", "财富", "收入", "副业", "钱"]) {
            sentence = "通过可持续副业获得稳定收入"
            object = "副业收入"
            change = "获得稳定收入"
        } else if containsAny(lower, ["产品", "app", "mvp", "用户"]) {
            sentence = "让产品获得真实用户使用和反馈"
            object = "产品"
            change = "获得真实用户使用和反馈"
        } else if containsAny(lower, ["减肥", "体重", "健康", "身材"]) {
            sentence = "让身体指标出现可观察的改善"
            object = "身体状态"
            change = "出现可观察改善"
        } else if containsAny(lower, ["恋爱", "对象", "伴侣", "关系"]) {
            sentence = "建立一段稳定、双方确认投入的亲密关系"
            object = "亲密关系"
            change = "建立稳定关系"
        } else {
            sentence = "把当前最困扰的问题收成一个可观察的现实成果"
            object = "当前问题"
            change = "出现可观察改变"
        }

        let gate = ResultClarificationOutcomeGate.review(sentence)
        return ResultClarificationOutcomeProfile(
            surfaceExpression: seed,
            inferredDesire: "把表层愿望转成现实成果",
            desiredChange: change,
            outcomeObject: object,
            outcomeSentence: sentence,
            excludedMeanings: ["行动计划", "心理安慰", "抽象愿景"],
            evidence: evidence(from: seed, history: history),
            confidence: history.count >= 2 ? "中" : "低",
            missingSlot: gate.passed ? .none : .observableEndpoint,
            canRecommend: gate.passed
        )
    }

    private static func concreteProfile(
        from text: String,
        surfaceExpression: String
    ) -> ResultClarificationOutcomeProfile? {
        let lower = text.lowercased()
        let sentence: String
        let object: String
        if lower.contains("100个付费用户") || lower.contains("100 个付费用户") {
            sentence = "获得100个付费用户"
            object = "付费用户"
        } else if containsAny(lower, ["省考上岸", "通过省考", "省考录取"]) {
            sentence = "通过省考并获得录取资格"
            object = "省考"
        } else if containsAny(lower, ["国考上岸", "通过国考", "国考录取"]) {
            sentence = "通过国考并获得录取资格"
            object = "国考"
        } else if lower.range(of: #"\d+"#, options: .regularExpression) != nil,
                  containsAny(lower, ["用户", "客户", "粉丝", "收入", "存款", "减到", "kg", "公斤", "分"]) {
            sentence = stripIntentPrefix(text)
            object = inferredObject(from: sentence)
        } else if containsAny(lower, ["获得", "通过", "拿到", "录取", "上岸", "成交", "签约", "上线"]) {
            sentence = stripIntentPrefix(text)
            object = inferredObject(from: sentence)
        } else {
            return nil
        }

        let gate = ResultClarificationOutcomeGate.review(sentence)
        return ResultClarificationOutcomeProfile(
            surfaceExpression: surfaceExpression,
            inferredDesire: "获得明确现实成果",
            desiredChange: sentence,
            outcomeObject: object,
            outcomeSentence: sentence,
            excludedMeanings: ["只做准备", "只制定计划"],
            evidence: ["用户表达里已经出现「\(object)」", "结果句包含可观察终点"],
            confidence: gate.passed ? "高" : "中",
            missingSlot: gate.passed ? .none : .observableEndpoint,
            canRecommend: gate.passed
        )
    }

    private static func methodProfile(
        from text: String,
        surfaceExpression: String
    ) -> ResultClarificationOutcomeProfile? {
        let lower = text.lowercased()
        guard containsAny(lower, ["做自媒体", "学英语", "考证", "健身", "创业", "写公众号", "拍短视频"]) else {
            return nil
        }
        let object = methodObject(from: lower)
        return ResultClarificationOutcomeProfile(
            surfaceExpression: surfaceExpression,
            inferredDesire: "通过\(object)换来现实成果",
            desiredChange: "",
            outcomeObject: object,
            outcomeSentence: "\(object)背后的现实成果待确认",
            excludedMeanings: ["只执行\(object)", "只做计划", "只学习方法"],
            evidence: ["用户说的是手段「\(object)」", "手段还没有说明最终想换来什么"],
            confidence: "中",
            missingSlot: .desiredChange,
            canRecommend: false
        )
    }

    private static func vagueProfile(
        from text: String,
        surfaceExpression: String
    ) -> ResultClarificationOutcomeProfile {
        let lower = text.lowercased()
        let object: String
        let sentence: String
        let desire: String
        if containsAny(lower, ["赚钱", "财富", "财富自由", "钱"]) {
            object = "财富/收入"
            sentence = "获得清晰的赚钱结果待确认"
            desire = "让收入或现金流出现现实变化"
        } else if containsAny(lower, ["变优秀", "提升自己", "成长"]) {
            object = "能力/机会"
            sentence = "把变优秀收成一个可观察成果待确认"
            desire = "让某个能力、机会或评价发生变化"
        } else {
            object = "当前愿望"
            sentence = "把当前愿望收成一个可观察成果待确认"
            desire = "把模糊愿望变成现实成果"
        }
        return ResultClarificationOutcomeProfile(
            surfaceExpression: surfaceExpression,
            inferredDesire: desire,
            desiredChange: "",
            outcomeObject: object,
            outcomeSentence: sentence,
            excludedMeanings: ["抽象愿景", "心理安慰", "执行动作"],
            evidence: ["用户表达「\(surfaceExpression)」还没有现实终点", "需要先确定对象和变化"],
            confidence: "低",
            missingSlot: .observableEndpoint,
            canRecommend: false
        )
    }

    private static func stripIntentPrefix(_ text: String) -> String {
        var value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        for prefix in ["我想要", "我想", "我要", "希望", "计划", "目标是"] {
            if value.hasPrefix(prefix) {
                value = String(value.dropFirst(prefix.count))
                break
            }
        }
        return value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func latestSpecificOutcome(in history: [String]) -> String {
        for line in history.reversed() {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            if ResultClarificationOutcomeGate.review(trimmed).passed {
                return trimmed
            }
        }
        return ""
    }

    private static func inferredObject(from sentence: String) -> String {
        if sentence.contains("付费用户") { return "付费用户" }
        if sentence.contains("省考") { return "省考" }
        if sentence.contains("国考") { return "国考" }
        if sentence.contains("客户") { return "客户" }
        if sentence.contains("收入") { return "收入" }
        if sentence.contains("存款") { return "存款" }
        return sentence
    }

    private static func methodObject(from text: String) -> String {
        if text.contains("自媒体") || text.contains("公众号") || text.contains("短视频") { return "自媒体" }
        if text.contains("英语") { return "英语学习" }
        if text.contains("考证") { return "考证" }
        if text.contains("健身") { return "健身" }
        if text.contains("创业") { return "创业" }
        return "这个方法"
    }

    private static func evidence(from seed: String, history: [String]) -> [String] {
        var result = ["用户最初表达「\(seed)」"]
        if let latest = history.reversed().first(where: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
            result.append("最近补充「\(latest)」")
        }
        return result
    }

    private static func firstNonEmpty(_ values: [String]) -> String? {
        values.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }
    }

    private static func containsAny(_ text: String, _ needles: [String]) -> Bool {
        needles.contains { text.localizedCaseInsensitiveContains($0) }
    }
}
