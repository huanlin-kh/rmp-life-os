import Foundation

enum ResultClarificationOutcomeGate {
    struct Review: Equatable {
        let passed: Bool
        let failures: [String]
    }

    static func review(_ outcome: String) -> Review {
        let text = normalized(outcome)
        var failures: [String] = []

        if text.isEmpty {
            failures.append("结果为空")
        }
        if containsAbstractPhrase(text) {
            failures.append("结果仍是愿景、心理状态或占位表达")
        }
        if containsProcessOnly(text) {
            failures.append("结果仍是手段或过程")
        }
        if !hasObservableEndpoint(text) {
            failures.append("缺少可观察的现实终点")
        }

        return Review(passed: failures.isEmpty, failures: failures)
    }

    static func containsAbstractPhrase(_ outcome: String) -> Bool {
        let text = normalized(outcome)
        let abstractTerms = [
            "成功", "变优秀", "财富自由", "改变人生", "逆袭", "幸福", "变得更好",
            "核心诉求", "真正实现", "安全感", "被爱", "建立健康生活方式",
            "健康的生活方式", "更稳定的收入来源", "清晰的赚钱结果", "待确认",
        ]
        return abstractTerms.contains { text.localizedCaseInsensitiveContains($0) }
    }

    private static func containsProcessOnly(_ outcome: String) -> Bool {
        let text = normalized(outcome)
        let processStarts = ["学习", "练习", "开始", "坚持", "做自媒体", "健身", "准备", "探索"]
        return processStarts.contains { text == $0 || text.hasPrefix($0) }
    }

    private static func hasObservableEndpoint(_ outcome: String) -> Bool {
        let text = normalized(outcome)
        if text.range(of: #"\d+"#, options: .regularExpression) != nil {
            return true
        }
        let endpointTerms = [
            "获得", "通过", "拿到", "录取", "上岸", "成交", "签约", "发布", "上线",
            "付费用户", "客户", "订单", "收入", "存款", "证书", "offer", "关系",
            "减到", "完成", "进入", "恢复", "成果", "改善",
        ]
        return endpointTerms.contains { text.localizedCaseInsensitiveContains($0) }
    }

    private static func normalized(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
    }
}
