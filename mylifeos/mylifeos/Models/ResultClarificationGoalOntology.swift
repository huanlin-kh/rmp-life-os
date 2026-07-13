//
//  ResultClarificationGoalOntology.swift
//  mylifeos
//
//  Goal Ontology Engine：判定用户表达属于哪一种人生目标本体。
//  禁止先提问；禁止先收敛；禁止生成验证目标。
//

import Foundation

enum ResultClarificationGoalOntology {

    enum Kind: String, Equatable, CaseIterable, Codable {
        case vision = "Vision"
        case identity = "Identity"
        case state = "State"
        case result = "Result"
        case method = "Method"
        case problem = "Problem"
        case relationship = "Relationship"
        case value = "Value"
    }

    struct Detection: Equatable {
        let ontology: Kind
        let confidence: Int
        let reason: String
    }

    /// Ontology → 专属引擎名称（Question Generator 路由用）
    static func engineName(for ontology: Kind) -> String {
        switch ontology {
        case .vision: return "愿景解释引擎"
        case .identity: return "身份拆解引擎"
        case .state: return "状态来源引擎"
        case .result: return "验证补全引擎"
        case .method: return "目的澄清引擎"
        case .problem: return "修复目标引擎"
        case .relationship: return "关系目标引擎"
        case .value: return "价值表达引擎"
        }
    }

    // MARK: - Public

    /// 本体判定主入口：收到输入后先判 Ontology，禁止提问。
    static func detect(userInput: String) -> Detection {
        let text = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let corpus = stripped(text).lowercased()
        guard !corpus.isEmpty else {
            return Detection(ontology: .vision, confidence: 0, reason: "空输入默认 Vision")
        }

        if isRecoveryInput(corpus) {
            return Detection(ontology: inferOntologyFromRecoveryContext(corpus), confidence: 50, reason: "Recovery 保留当前本体上下文")
        }

        if isResultExpression(text: text, corpus: corpus) {
            return Detection(ontology: .result, confidence: 95, reason: "具备可验证完成标准")
        }
        if isIdentityExpression(text: text, corpus: corpus) {
            return Detection(ontology: .identity, confidence: 90, reason: "身份/角色目标")
        }
        if isRelationshipExpression(corpus) {
            return Detection(ontology: .relationship, confidence: 88, reason: "关系改善表达")
        }
        if isProblemExpression(corpus) {
            return Detection(ontology: .problem, confidence: 85, reason: "困境/异常处境")
        }
        if isMethodExpression(corpus) {
            return Detection(ontology: .method, confidence: 82, reason: "手段/方法表达")
        }
        if isStateExpression(corpus) {
            return Detection(ontology: .state, confidence: 80, reason: "心理状态表达")
        }
        if isValueExpression(corpus) {
            return Detection(ontology: .value, confidence: 78, reason: "价值/意义表达")
        }
        if isVisionExpression(corpus) {
            return Detection(ontology: .vision, confidence: 75, reason: "抽象人生愿景")
        }

        return Detection(ontology: .vision, confidence: 40, reason: "未命中具体本体，兜底 Vision")
    }

    // MARK: - Result

    private static func isResultExpression(text: String, corpus: String) -> Bool {
        if isVerificationReady(text) { return true }

        let abstractWords = [
            "财富自由", "变优秀", "成功", "创业成功", "提升自己", "赚钱", "自由", "厉害",
        ]
        if abstractWords.contains(where: { text.localizedCaseInsensitiveContains($0) }) {
            return false
        }

        let resultMarkers = [
            "个付费用户", "个用户", "万", "月入", "年入", "存款", "减到", "降到", "体脂",
            "雅思", "托福", "四级", "六级", "7分", "8分", "kg", "公斤", "斤",
            "客户", "粉丝", "付费", "考过", "考到", "拿到", "证书", "上岸", "offer",
        ]
        let hasMarker = resultMarkers.contains { corpus.contains($0) }
        let hasNumber = corpus.range(of: #"\d+"#, options: .regularExpression) != nil
        if hasMarker && hasNumber { return true }

        let concreteMarkers = ["达到", "获得", "通过", "完成"]
        return concreteMarkers.contains { corpus.contains($0) } && hasNumber
    }

    // MARK: - Identity

    private static let identityRoleMarkers = [
        "成为律师", "成为医生", "成为教师", "成为老师", "成为程序员", "成为作家",
        "成为企业家", "成为健身教练", "成为心理咨询师", "成为设计师", "成为产品经理",
        "当上", "做成",
    ]

    private static func isIdentityExpression(text: String, corpus: String) -> Bool {
        if corpus.contains("成为") && !corpus.contains("成为更") && !corpus.contains("成为好") {
            if corpus.contains("的人") { return false }
            if isVisionExpression(corpus) && corpus.contains("成为") { return false }
            return true
        }
        if identityRoleMarkers.contains(where: { corpus.contains($0.lowercased()) }) { return true }
        if ResultClarificationGoalSchema.isComponentTarget(text) && corpus.contains("成为") {
            return true
        }
        return false
    }

    // MARK: - Relationship

    private static let relationshipMarkers = [
        "父母", "爸爸", "妈妈", "父亲", "母亲", "伴侣", "对象", "男友", "女友",
        "老公", "老婆", "丈夫", "妻子", "婚姻", "结婚", "离婚", "恋爱", "脱单",
        "找到伴侣", "社交", "朋友", "同事", "关系变好", "修复关系", "改善关系",
        "家庭关系", "亲密关系",
    ]

    private static func isRelationshipExpression(_ corpus: String) -> Bool {
        relationshipMarkers.contains { corpus.contains($0) }
    }

    // MARK: - Problem

    private static let problemMarkers = [
        "失业", "迷茫", "没方向", "不知道干什么", "不知道做什么", "负债", "欠债",
        "辞职", "失恋", "分手", "焦虑到", "抑郁", "内耗严重", "躺平", "摆烂",
    ]

    private static func isProblemExpression(_ corpus: String) -> Bool {
        if problemMarkers.contains(where: { corpus.contains($0) }) { return true }
        if corpus == "迷茫" || corpus == "没方向" || corpus.contains("不知道干什么") { return true }
        return false
    }

    // MARK: - Method

    private static let methodPrefixes = ["做", "学", "练", "考", "读", "写", "拍", "刷", "跑", "游"]
    private static let methodAnchors = [
        "做自媒体", "做短视频", "做直播", "学英语", "学编程", "考证", "健身",
        "读书", "考公", "考研", "考编", "移民", "创业", "副业", "自由职业",
    ]

    private static func isMethodExpression(_ corpus: String) -> Bool {
        if methodAnchors.contains(where: { corpus.contains($0) }) { return true }
        for prefix in methodPrefixes where corpus.hasPrefix(prefix) && corpus.count >= 3 {
            if !isVisionExpression(corpus) { return true }
        }
        if corpus.hasPrefix("考") && corpus.count >= 2 && corpus != "考试" { return true }
        return false
    }

    // MARK: - State

    private static let stateMarkers = [
        "有底气", "没底气", "安全感", "没安全感", "不焦虑", "焦虑", "内耗",
        "更自信", "自信", "更勇敢", "勇敢", "不内耗", "不委屈", "不被欺负",
        "有尊严", "体面", "被尊重", "被认可", "不被忽视",
    ]

    private static func isStateExpression(_ corpus: String) -> Bool {
        stateMarkers.contains { corpus.contains($0) }
    }

    // MARK: - Value

    private static let valueMarkers = [
        "活得真实", "忠于自己", "有意义", "帮助别人", "有价值", "活出价值",
        "不平庸", "有出息", "活出自我", "做自己", "纯粹", "善良", "自由灵魂",
    ]

    private static func isValueExpression(_ corpus: String) -> Bool {
        valueMarkers.contains { corpus.contains($0) }
    }

    // MARK: - Vision

    private static let visionMarkers = [
        "成功", "翻身", "逆袭", "改变命运", "掌控人生", "拥有选择权",
        "停止漂泊", "人生赢家", "出人头地", "光宗耀祖", "财务自由",
    ]

    private static func isVisionExpression(_ corpus: String) -> Bool {
        if visionMarkers.contains(where: { corpus.contains($0) }) { return true }
        return isPureVisionExpression(corpus)
    }

    private static func isPureVisionExpression(_ corpus: String) -> Bool {
        if isDirectionExpression(corpus) { return false }
        let markers = [
            "掌控人生", "改变命运", "翻身", "逆袭", "停止漂泊",
            "拥有选择权", "人生赢家", "光宗耀祖", "活得有尊严",
        ]
        if markers.contains(where: { corpus.contains($0) }) { return true }
        if corpus == "成功" || (corpus.hasSuffix("成功") && corpus.count <= 6) { return true }
        return false
    }

    private static func isDirectionExpression(_ corpus: String) -> Bool {
        ["创业", "考公", "移民", "自由职业", "电商", "自媒体"].contains { corpus.contains($0) }
    }

    private static func isVerificationReady(_ text: String) -> Bool {
        let corpus = stripped(text).lowercased()
        guard corpus.range(of: #"\d+"#, options: .regularExpression) != nil else { return false }
        let hasTime = ["天", "月", "年", "周", "内", "前"].contains { corpus.contains($0) }
        let hasMetric = ["万", "元", "用户", "客户", "粉丝", "付费", "kg", "公斤", "斤"].contains { corpus.contains($0) }
        return hasTime && hasMetric
    }

    // MARK: - Recovery

    private static func isRecoveryInput(_ corpus: String) -> Bool {
        ["不知道", "不清楚", "不确定", "都不是", "以上都不是", "帮我选", "不对", "不是这个"]
            .contains { corpus.contains($0) }
    }

    private static func inferOntologyFromRecoveryContext(_ corpus: String) -> Kind {
        _ = corpus
        return .vision
    }

    // MARK: - Helpers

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
