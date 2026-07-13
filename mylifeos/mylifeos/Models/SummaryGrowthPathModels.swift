import Foundation

struct SummaryGrowthPath: Codable, Equatable, Sendable {
    let summaryPath: [SummaryGrowthPathNode]
}

struct SummaryGrowthPathNode: Codable, Equatable, Identifiable, Sendable {
    let title: String
    let description: String

    var id: String { title }
}

enum SummaryGrowthPathValidationError: Error, Equatable, LocalizedError {
    case invalidJSON
    case nodeCount(Int)
    case invalidTitle(String)
    case invalidDescription(String)
    case duplicateTitle(String)
    case forbiddenContent(String)

    var errorDescription: String? {
        "AI 返回的成长路径不符合压缩规则，请重新生成。"
    }
}

enum SummaryGrowthPathParser {
    private static let genericTitles: Set<String> = [
        "明确边界", "产出成果", "验收稳定", "持续优化",
        "稳步推进", "达成目标", "建立能力", "验证成果",
    ]

    private static let genericDescriptions = [
        "清晰定义目标范围",
        "持续形成可验证成果",
        "确认结果并关闭问题",
        "建立达成目标的核心能力",
        "让阶段成果稳定出现",
        "让目标成果持续成立",
    ]

    private static let forbiddenTerms = [
        "prompt", "api", "cursor", "flutter", "react", "claude",
        "todo", "bug", "数据库", "接口", "代码", "登录", "首页", "ui",
        "开发", "编写", "实现", "修复", "创建", "搭建", "写出", "任务",
        "金币", "奖励", "经验值", "积分", "宝箱",
        "依赖", "前置", "解锁后", "下一项",
    ]

    static func parse(_ raw: String) throws -> SummaryGrowthPath {
        let cleaned = stripMarkdownFence(raw)
        guard let data = cleaned.data(using: .utf8),
              let decoded = try? JSONDecoder().decode(SummaryGrowthPath.self, from: data)
        else {
            throw SummaryGrowthPathValidationError.invalidJSON
        }

        let path = SummaryGrowthPath(
            summaryPath: decoded.summaryPath.map {
                SummaryGrowthPathNode(
                    title: $0.title.trimmingCharacters(in: .whitespacesAndNewlines),
                    description: $0.description.trimmingCharacters(in: .whitespacesAndNewlines)
                )
            }
        )
        try validate(path)
        return path
    }

    static func validate(_ path: SummaryGrowthPath) throws {
        guard (3 ... 6).contains(path.summaryPath.count) else {
            throw SummaryGrowthPathValidationError.nodeCount(path.summaryPath.count)
        }

        var titles = Set<String>()
        for node in path.summaryPath {
            guard (2 ... 6).contains(node.title.count), isHanText(node.title) else {
                throw SummaryGrowthPathValidationError.invalidTitle(node.title)
            }
            guard (4 ... 18).contains(node.description.count) else {
                throw SummaryGrowthPathValidationError.invalidDescription(node.description)
            }
            guard titles.insert(node.title).inserted else {
                throw SummaryGrowthPathValidationError.duplicateTitle(node.title)
            }

            let combined = "\(node.title)\(node.description)".lowercased()
            if genericTitles.contains(node.title)
                || genericDescriptions.contains(where: node.description.contains)
                || forbiddenTerms.contains(where: combined.contains)
                || containsPercentage(combined)
                || containsSchedule(combined) {
                throw SummaryGrowthPathValidationError.forbiddenContent(combined)
            }
        }
    }

    private static func stripMarkdownFence(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("```") else { return trimmed }
        var lines = trimmed.components(separatedBy: .newlines)
        guard lines.count >= 3, lines.last?.trimmingCharacters(in: .whitespacesAndNewlines) == "```" else {
            return trimmed
        }
        lines.removeFirst()
        lines.removeLast()
        return lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func isHanText(_ value: String) -> Bool {
        !value.isEmpty && value.unicodeScalars.allSatisfy { scalar in
            (0x3400 ... 0x4DBF).contains(scalar.value)
                || (0x4E00 ... 0x9FFF).contains(scalar.value)
        }
    }

    private static func containsPercentage(_ value: String) -> Bool {
        value.contains("%") || value.contains("％") || value.contains("百分之")
    }

    private static func containsSchedule(_ value: String) -> Bool {
        let scheduleTerms = ["预计", "分钟", "小时", "天内", "日内", "周内", "月内", "年内"]
        return scheduleTerms.contains(where: value.contains)
            || value.range(of: #"\d+\s*(天|日|周|月|年)"#, options: .regularExpression) != nil
    }
}
