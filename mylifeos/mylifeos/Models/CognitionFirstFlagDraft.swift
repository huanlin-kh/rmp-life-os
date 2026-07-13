//
//  CognitionFirstFlagDraft.swift
//  mylifeos
//

import Foundation

enum FirstFlagChatRole: Equatable {
    case user
    case assistant
}

struct FirstFlagChatMessage: Equatable {
    let role: FirstFlagChatRole
    let text: String
    var hasImage: Bool

    init(role: FirstFlagChatRole, text: String, hasImage: Bool = false) {
        self.role = role
        self.text = text
        self.hasImage = hasImage
    }
}

struct CognitionFirstFlagDraft: Identifiable, Equatable {
    let id = UUID()
    let action: String
    let durationMinutes: Int
    let completionStandard: String

    static let requiredUserTurns = 3
    static let defaultDurationMinutes = 15

    static func make(from messages: [FirstFlagChatMessage]) -> CognitionFirstFlagDraft? {
        let userLines = realUserLines(from: messages)
        guard userLines.count >= requiredUserTurns else { return nil }

        let anchor = troubleAnchor(from: userLines)
        return CognitionFirstFlagDraft(
            action: "把「\(anchor)」写成一个能马上动手的小步骤",
            durationMinutes: defaultDurationMinutes,
            completionStandard: "留下 3 行：卡点是什么、下一步做什么、完成后留下什么证据"
        )
    }

    static func makeFromActionCard(title: String, steps: [String]) -> CognitionFirstFlagDraft? {
        let cleanSteps = steps
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let firstStep = cleanSteps.first ?? fallbackAction(from: cleanTitle) else { return nil }

        return CognitionFirstFlagDraft(
            action: firstStep,
            durationMinutes: defaultDurationMinutes,
            completionStandard: "完成后留下一个可检查证据：截图、草稿、清单勾选或 3 行记录"
        )
    }

    private static func realUserLines(from messages: [FirstFlagChatMessage]) -> [String] {
        messages.compactMap { message in
            guard message.role == .user else { return nil }
            let text = message.text.trimmingCharacters(in: .whitespacesAndNewlines)
            if message.hasImage, text.isEmpty { return "上传的图片" }
            guard !text.isEmpty, !isSyntheticUserMessage(text) else { return nil }
            return text
        }
    }

    private static func troubleAnchor(from userLines: [String]) -> String {
        let candidate = (userLines.first { $0.count >= 6 } ?? userLines.last ?? "当前烦恼")
        var line = candidate
            .split(separator: "\n", omittingEmptySubsequences: true)
            .first
            .map(String.init) ?? candidate
        for mark in ["怎么办", "咋办", "，", ",", "。", "？", "?", "！", "!"] {
            if let range = line.range(of: mark) {
                line = String(line[..<range.lowerBound])
            }
        }
        line = line.trimmingCharacters(in: .whitespacesAndNewlines)
        if line.isEmpty { line = "当前烦恼" }
        return line.count > 18 ? String(line.prefix(18)) + "…" : line
    }

    private static func fallbackAction(from title: String) -> String? {
        guard !title.isEmpty else { return nil }
        let short = title.count > 18 ? String(title.prefix(18)) + "…" : title
        return "把「\(short)」写成一个能马上动手的小步骤"
    }

    private static func isSyntheticUserMessage(_ text: String) -> Bool {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.hasPrefix("（我点击了") { return true }
        if t.hasPrefix("（我刚用语音") { return true }
        if t.hasPrefix("（系统：") { return true }
        let compact = t.replacingOccurrences(of: " ", with: "")
        if compact == "一键转换SOP" || t == "生成解决方案" { return true }
        if t == "深度方案" { return true }
        return false
    }
}
