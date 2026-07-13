//
//  ResultClarificationDeepRecord.swift
//  mylifeos
//
//  Pro · AI 结果澄清深度分析：表层目标 → 深层动机 → 真正想实现的结果。
//

import Foundation

struct ResultClarificationDeepRecord: Codable, Equatable {
    var surfaceGoal: String = ""
    var deepMotivation: String = ""
    var trueResult: String = ""
    var judgmentBasis: [String] = []
    var confidence: String = ""
    var chatMessages: [ExpeditionChatMessage] = []
    var createdAt: Date = Date()

    enum CodingKeys: String, CodingKey {
        case surfaceGoal, deepMotivation, trueResult, judgmentBasis, confidence
        case chatMessages, createdAt
    }

    func encodedJSON() -> String? {
        guard let data = try? JSONEncoder().encode(self) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func decoded(from json: String?) -> ResultClarificationDeepRecord? {
        guard let json,
              let data = json.data(using: .utf8),
              let record = try? JSONDecoder().decode(ResultClarificationDeepRecord.self, from: data)
        else { return nil }
        return record
    }
}
