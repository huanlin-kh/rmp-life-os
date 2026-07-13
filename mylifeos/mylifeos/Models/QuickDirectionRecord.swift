//
//  QuickDirectionRecord.swift
//  mylifeos
//
//  Pro · AI 目标聚焦：首轮结构化收集 + 最多 1 次补缺追问。
//

import Foundation

enum QuickDirectionPhase: Int, Codable, CaseIterable {
    case goalWish = 1
    case strongestResource = 2
    case biggestObstacle = 3
    case clarify = 4

    var label: String {
        switch self {
        case .goalWish: return "最想解决的问题"
        case .strongestResource: return "当前资源"
        case .biggestObstacle: return "最大障碍"
        case .clarify: return "补充确认"
        }
    }
}

struct QuickDirectionRecord: Codable, Equatable {
    var goalWish: String = ""
    var currentState: String = ""
    var strongestResource: String = ""
    var biggestObstacle: String = ""
    /// 【具体目标】从「想达到的结果」收束而来，如：完成 RMP 最小闭环。
    var recommendedDirection: String = ""
    /// 【为什么是它】最多 3 条。
    var recommendedReasons: [String] = []
    /// 【暂不优先】1~3 条。
    var deprioritizedGoals: [String] = []
    /// 【90天验证标准 / 终点参考】量化验收指标，如：获得 10 个真实用户反馈。
    var ninetyDayGoal: String = ""
    /// 【第一旗】
    var firstFlag: String = ""
    var chatMessages: [ExpeditionChatMessage] = []
    var createdAt: Date = Date()

    enum CodingKeys: String, CodingKey {
        case goalWish, currentState, strongestResource, biggestObstacle
        case recommendedDirection, recommendedReasons, deprioritizedGoals
        case ninetyDayGoal, firstFlag, chatMessages, createdAt
    }

    init(
        goalWish: String = "",
        currentState: String = "",
        strongestResource: String = "",
        biggestObstacle: String = "",
        recommendedDirection: String = "",
        recommendedReasons: [String] = [],
        deprioritizedGoals: [String] = [],
        ninetyDayGoal: String = "",
        firstFlag: String = "",
        chatMessages: [ExpeditionChatMessage] = [],
        createdAt: Date = Date()
    ) {
        self.goalWish = goalWish
        self.currentState = currentState
        self.strongestResource = strongestResource
        self.biggestObstacle = biggestObstacle
        self.recommendedDirection = recommendedDirection
        self.recommendedReasons = recommendedReasons
        self.deprioritizedGoals = deprioritizedGoals
        self.ninetyDayGoal = ninetyDayGoal
        self.firstFlag = firstFlag
        self.chatMessages = chatMessages
        self.createdAt = createdAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        goalWish = try c.decodeIfPresent(String.self, forKey: .goalWish) ?? ""
        currentState = try c.decodeIfPresent(String.self, forKey: .currentState) ?? ""
        strongestResource = try c.decodeIfPresent(String.self, forKey: .strongestResource) ?? ""
        biggestObstacle = try c.decodeIfPresent(String.self, forKey: .biggestObstacle) ?? ""
        recommendedDirection = try c.decodeIfPresent(String.self, forKey: .recommendedDirection) ?? ""
        recommendedReasons = try c.decodeIfPresent([String].self, forKey: .recommendedReasons) ?? []
        deprioritizedGoals = try c.decodeIfPresent([String].self, forKey: .deprioritizedGoals) ?? []
        ninetyDayGoal = try c.decodeIfPresent(String.self, forKey: .ninetyDayGoal) ?? ""
        firstFlag = try c.decodeIfPresent(String.self, forKey: .firstFlag) ?? ""
        chatMessages = try c.decodeIfPresent([ExpeditionChatMessage].self, forKey: .chatMessages) ?? []
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
    }

    func encodedJSON() -> String? {
        guard let data = try? JSONEncoder().encode(self) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func decoded(from json: String?) -> QuickDirectionRecord? {
        guard let json,
              let data = json.data(using: .utf8),
              let record = try? JSONDecoder().decode(QuickDirectionRecord.self, from: data)
        else { return nil }
        return record
    }
}
