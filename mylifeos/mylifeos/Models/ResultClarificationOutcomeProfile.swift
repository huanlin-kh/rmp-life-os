import Foundation

struct ResultClarificationOutcomeProfile: Equatable, Codable {
    enum MissingSlot: String, Equatable, Codable {
        case none
        case outcomeObject
        case desiredChange
        case observableEndpoint
    }

    var surfaceExpression: String
    var inferredDesire: String
    var desiredChange: String
    var outcomeObject: String
    var outcomeSentence: String
    var excludedMeanings: [String]
    var evidence: [String]
    var confidence: String
    var missingSlot: MissingSlot
    var canRecommend: Bool

    var options: [String] {
        replyOptions
    }

    var reply: String {
        let basis = evidence.prefix(2).joined(separator: "；")
        let visibleBasis = basis.isEmpty ? "你刚才的表达还比较宽" : basis
        let options = replyOptions.joined(separator: "\n")
        return """
        我目前判断你最想要的是：\(outcomeSentence)
        依据是：\(visibleBasis)
        现在只需要确认\(questionSuffix)
        \(options)
        """
    }

    private var questionSuffix: String {
        switch missingSlot {
        case .none:
            return "这个结果是否就是你真正想实现的？"
        case .outcomeObject:
            return "你最想改变的对象是什么？"
        case .desiredChange:
            return "你想通过它获得什么现实成果？"
        case .observableEndpoint:
            return "什么样的现实状态出现，才算这件事真的成了？"
        }
    }

    private var replyOptions: [String] {
        if canRecommend {
            return [
                "A 就是这个结果",
                "B 接近，但我要调整描述",
                "C 不是，我想换一个结果",
                "D 我还不确定，继续帮我拆",
            ]
        }
        switch missingSlot {
        case .desiredChange:
            return [
                "A 获得收入或客户",
                "B 获得作品或影响力",
                "C 获得岗位/机会/资格",
                "D 以上都不是，我自己补充",
            ]
        case .outcomeObject:
            return [
                "A 财富/收入",
                "B 职业/机会",
                "C 关系/状态",
                "D 以上都不是，我自己补充",
            ]
        default:
            return [
                "A 结果对象还不够清楚",
                "B 现实变化还不够清楚",
                "C 达成状态还不够清楚",
                "D 我直接补充一句具体结果",
            ]
        }
    }
}
