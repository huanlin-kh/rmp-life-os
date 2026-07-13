//
//  ResultClarificationDomainClassifierV2.swift
//  mylifeos
//
//  确定性领域分类 + revision 绑定的 AI 分类契约。
//

import Foundation

enum DomainConfidence: String, Codable, Equatable {
    case high
    case medium
    case low
}

struct DomainClassification: Equatable, Codable {
    let primary: ResultDomain?
    let confidence: DomainConfidence
    let alternatives: [ResultDomain]
    let normalizedText: String
    let reasons: [String]
}

struct DomainAIClassificationRequest: Equatable, Codable {
    let text: String
    let revision: Int
    let allowedDomains: [ResultDomain]
}

struct DomainAIClassificationResponse: Equatable, Codable {
    let domain: ResultDomain
    let confidence: Double
    let reason: String
    let revision: Int

    func matches(currentRevision: Int) -> Bool {
        revision == currentRevision
    }
}

enum ResultClarificationDomainClassifierV2 {

  private static let keywordTable: [ResultDomain: [String]] = [
        .wealthIncome: ["赚钱", "发财", "有钱", "收入", "工资", "月薪", "存款", "攒钱", "副业", "现金流", "负债", "摆脱负债", "投资", "暴富", "别墅", "房子", "房产", "买车", "资产"],
        .startupCareer: ["创业", "事业", "业务", "公司", "产品上线", "客户", "营收", "品牌", "团队", "开店", "咖啡店"],
        .examCertification: ["英语六级", "英语四级", "六级", "四级", "雅思", "托福", "证书", "考证", "考试", "教师资格证", "教资", "425", "550"],
        .learningGrowth: ["学习", "读书", "成长", "提升能力", "掌握技能", "知识体系", "成绩", "升学"],
        .jobHunting: ["求职", "面试", "offer", "跳槽", "转行", "晋升", "实习", "找工作", "就业", "涨薪"],
        .healthManagement: ["健康", "减肥", "减重", "增肌", "体能", "睡眠", "饮食", "运动", "亚健康", "精力"],
        .appearance: ["变美", "变好看", "形象", "穿搭", "护肤", "皮肤", "发型", "气质", "颜值", "体态", "医美", "吸脂", "减脂", "塑形"],
        .dating: ["脱单", "恋爱", "找对象", "伴侣", "相亲", "约会", "单身", "异性"],
        .marriageFamily: ["结婚", "婚姻", "家庭", "夫妻", "亲子", "孩子", "父母", "婆媳", "和睦", "合睦", "家庭和睦"],
        .social: ["社交", "人脉", "朋友", "沟通", "归属", "影响力", "人际"],
        .emotionPsychology: ["焦虑", "内耗", "自信", "抑郁", "幸福", "安全感", "情绪", "低谷", "压力", "平静"],
        .discipline: ["自律", "拖延", "执行力", "专注", "早起", "坚持", "完成率", "行动"],
        .timeManagement: ["时间", "效率", "日程", "复盘", "节奏", "平衡", "浪费", "规划"],
        .contentCreation: ["创作", "写作", "视频", "作品", "ip", "爆款", "发布", "粉丝"],
        .selfMedia: ["自媒体", "短视频", "直播", "公众号", "起号", "播放量", "私域", "变现"],
        .hobby: ["兴趣", "爱好", "热爱", "比赛", "圈层"],
        .lifeDirection: ["迷茫", "没方向", "不知道做什么", "人生方向", "意义", "价值观", "转型", "人生不一样"],
        .wealthFreedom: ["财务自由", "财富自由", "时间自由", "退休", "被动收入", "资产系统"],
        .spirituality: ["修行", "冥想", "信仰", "灵性", "觉察", "慈悲", "心灵"],
        .livingEnvironment: ["居住", "搬家", "装修", "环境", "住房", "租房"],
        .dreamAchievement: ["梦想", "逆袭", "翻身", "成功", "改变命运", "掌控人生", "实现梦想"],
    ]

    static func classifyLocally(_ text: String) -> DomainClassification {
        let normalized = normalize(text)
        guard !normalized.isEmpty else {
            return DomainClassification(
                primary: nil,
                confidence: .low,
                alternatives: [.lifeDirection],
                normalizedText: normalized,
                reasons: ["empty_input"]
            )
        }

        let corpus = normalized.lowercased()

        if let priority = priorityDomain(in: corpus) {
            return DomainClassification(
                primary: priority,
                confidence: .high,
                alternatives: scoredAlternatives(excluding: priority, corpus: corpus),
                normalizedText: normalized,
                reasons: ["priority:\(priority.rawValue)"]
            )
        }

        var scored: [(ResultDomain, Int, [String])] = []

        for (domain, keywords) in keywordTable {
            var score = 0
            var hits: [String] = []
            for keyword in keywords {
                let key = keyword.lowercased()
                if corpus.contains(key) {
                    let points = max(3, key.count)
                    score += points
                    hits.append(keyword)
                }
            }
            if score > 0 {
                scored.append((domain, score, hits))
            }
        }

        scored.sort { $0.1 > $1.1 }
        let reasons = scored.prefix(3).map { "\($0.0.rawValue):\($0.1)" }

        guard let best = scored.first else {
            return DomainClassification(
                primary: nil,
                confidence: .low,
                alternatives: [.lifeDirection, .wealthIncome, .jobHunting, .learningGrowth],
                normalizedText: normalized,
                reasons: ["no_keyword_match"]
            )
        }

        let secondScore = scored.count > 1 ? scored[1].1 : 0
        let confidence: DomainConfidence
        let primary: ResultDomain?
        var alternatives: [ResultDomain] = []

        if best.1 >= 3 && best.1 - secondScore >= 2 {
            confidence = .high
            primary = best.0
            alternatives = scored.dropFirst().prefix(4).map(\.0)
        } else if best.1 >= 2 {
            confidence = .medium
            primary = best.0
            alternatives = scored.prefix(4).map(\.0)
        } else {
            confidence = .low
            primary = best.0
            alternatives = scored.prefix(4).map(\.0)
            if alternatives.isEmpty {
                alternatives = [.lifeDirection, .wealthIncome, .marriageFamily, .learningGrowth]
            }
        }

        return DomainClassification(
            primary: primary,
            confidence: confidence,
            alternatives: Array(alternatives.prefix(4)),
            normalizedText: normalized,
            reasons: reasons
        )
    }

    static func normalize(_ text: String) -> String {
        var s = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let prefixes = ["我想", "我要", "想要", "希望", "目标是", "计划", "打算", "准备"]
        for prefix in prefixes where s.hasPrefix(prefix) {
            s = String(s.dropFirst(prefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
            break
        }
        return s
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "，", with: "")
            .replacingOccurrences(of: ",", with: "")
    }

    /// 显式领域锚点优先于「不知道做什么」等泛化表达。
    private static func priorityDomain(in corpus: String) -> ResultDomain? {
        if corpus.contains("变美") || corpus.contains("变好看") || corpus.contains("颜值")
            || corpus.contains("医美") || corpus.contains("吸脂") {
            return .appearance
        }
        if corpus.contains("减肥") || corpus.contains("减重") || corpus.contains("增肌") {
            return .healthManagement
        }
        if corpus.contains("赚钱") || corpus.contains("搞钱") || corpus.contains("发财")
            || corpus.contains("摆脱负债") || corpus.contains("财富自由") {
            return corpus.contains("财富自由") ? .wealthFreedom : .wealthIncome
        }
        if corpus.contains("教师资格证") || corpus.contains("教资") {
            return .examCertification
        }
        if corpus.contains("家庭和睦") || corpus.contains("家庭合睦")
            || (corpus.contains("家庭") && corpus.contains("和睦")) {
            return .marriageFamily
        }
        return nil
    }

    private static func scoredAlternatives(excluding primary: ResultDomain, corpus: String) -> [ResultDomain] {
        var scored: [(ResultDomain, Int)] = []
        for (domain, keywords) in keywordTable where domain != primary {
            let score = keywords.reduce(0) { partial, keyword in
                corpus.contains(keyword.lowercased()) ? partial + max(3, keyword.count) : partial
            }
            if score > 0 { scored.append((domain, score)) }
        }
        scored.sort { $0.1 > $1.1 }
        return Array(scored.prefix(3).map(\.0))
    }
}
