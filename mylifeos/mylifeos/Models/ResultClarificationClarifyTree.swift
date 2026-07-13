//
//  ResultClarificationClarifyTree.swift
//  mylifeos
//
//  领域歧义树 v2 · 用户交互树：用户说一句话 → AI 知道接下来问什么。
//

import Foundation

enum ResultClarificationClarifyTree {

    struct ClarifyStep {
        let nodeId: String
        let primaryCategory: String
        let question: String
        let options: [(id: String, text: String)]
    }

    // MARK: - JSON models

    private struct TreeFile: Decodable {
        let version: Int
        let domains: [Domain]
    }

    private struct Domain: Decodable {
        let primaryCategory: String
        let entries: [EntryNode]
        let refinements: [RefinementNode]
    }

    private struct EntryNode: Decodable {
        let id: String
        let triggers: [String]
        let requiresAmount: Bool?
        let question: String
        let options: [OptionItem]
    }

    private struct RefinementNode: Decodable {
        let id: String
        let priority: Int
        let question: String
        let showWhen: ShowWhen
        let options: [OptionItem]
    }

    private struct OptionItem: Decodable {
        let label: String
        let nextNodeId: String?
    }

    private struct ShowWhen: Decodable {
        let containsAny: [String]?
        let missingAll: [String]?

        func matches(_ goal: String) -> Bool {
            if let required = containsAny, !required.isEmpty {
                guard required.contains(where: { goal.localizedCaseInsensitiveContains($0) }) else { return false }
            }
            if let markers = missingAll, !markers.isEmpty {
                guard !markers.contains(where: { goal.localizedCaseInsensitiveContains($0) }) else { return false }
            }
            return true
        }
    }

    private static let domains: [Domain] = loadDomains()

    // MARK: - Public

    static func detectCategory(for goal: String) -> String? {
        if let entry = bestEntry(for: goal) { return entry.domain.primaryCategory }
        if let ref = bestRefinement(for: goal) {
            return domains.first(where: { $0.refinements.contains(where: { $0.id == ref.id }) })?.primaryCategory
        }
        let classified = ResultClarificationClassifier.classify(userInput: goal).primaryCategory
        return classified.isEmpty ? nil : classified
    }

    static func needsClarification(_ goal: String, afterNodeId: String? = nil) -> Bool {
        nextStep(for: goal, afterNodeId: afterNodeId) != nil
    }

    static func isFullyClarified(_ goal: String) -> Bool {
        !needsClarification(goal)
    }

    static func nextStep(for goal: String, afterNodeId: String? = nil) -> ClarifyStep? {
        let text = goal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }

        if let afterNodeId, let forced = step(forNodeId: afterNodeId, goal: text) {
            return forced
        }

        if let refinement = bestRefinement(for: text, afterNodeId: afterNodeId) {
            return buildStep(from: refinement, domain: refinement.domain, goal: text)
        }

        if afterNodeId == nil, let entry = bestEntry(for: text) {
            return buildStep(from: entry.node, domain: entry.domain, goal: text)
        }

        return nil
    }

    static func step(forNodeId nodeId: String, goal: String) -> ClarifyStep? {
        let text = goal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        for domain in domains {
            if let entry = domain.entries.first(where: { $0.id == nodeId }) {
                return buildStep(from: entry, domain: domain, goal: text)
            }
            if let ref = domain.refinements.first(where: { $0.id == nodeId }),
               ref.showWhen.matches(text) {
                return buildStep(from: ref, domain: domain, goal: text)
            }
        }
        return nil
    }

    static func resolveOption(
        goal: String,
        nodeId: String,
        choiceIndex: Int,
        choiceText: String
    ) -> (refinedGoal: String, nextNodeId: String?) {
        let picked = choiceText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !picked.isEmpty else { return (goal, nil) }

        for domain in domains {
            if let entry = domain.entries.first(where: { $0.id == nodeId }),
               choiceIndex < entry.options.count {
                return (picked, entry.options[choiceIndex].nextNodeId)
            }
            if let ref = domain.refinements.first(where: { $0.id == nodeId }),
               choiceIndex < ref.options.count {
                return (picked, ref.options[choiceIndex].nextNodeId)
            }
        }
        return (picked, nil)
    }

    static func entryNodeId(forInput input: String) -> String? {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        if let entry = bestEntry(for: text) {
            return entry.node.id
        }
        let lower = text.lowercased()
        for domain in domains {
            for entry in domain.entries {
                guard entry.triggers.contains(where: { lower.contains($0.lowercased()) }) else { continue }
                return entry.id
            }
        }
        return nil
    }

    static func buildPromptAddon(goal: String, primaryCategory: String?) -> String {
        guard let step = nextStep(for: goal) else { return "" }
        let options = step.options.map { $0.text }.joined(separator: " / ")
        return """
        【用户交互歧义树 · \(step.primaryCategory)】
        当前工作结果：\(goal)
        下一问（通俗话）：\(step.question)
        可选：\(options) / E 以上都不是
        规则：用上面这一问和 A/B/C/D/E 选项回复；禁止数据库式分类名（收入归属/统计口径等程序员视角）。
        \(ResultClarificationRefinement.pathInheritanceRule)
        \(ResultClarificationRefinement.noEarlyFinishRule)
        """
    }

    static let totalNodeCount: Int = domains.reduce(0) { $0 + $1.entries.count + $1.refinements.count }

    // MARK: - Matching

    private struct EntryMatch {
        let domain: Domain
        let node: EntryNode
        let score: Int
    }

    private struct RefinementMatch {
        let domain: Domain
        let id: String
        let node: RefinementNode
    }

    private static func bestEntry(for goal: String) -> EntryMatch? {
        let lower = goal.lowercased()
        var best: EntryMatch?

        for domain in domains {
            for entry in domain.entries {
                if entry.requiresAmount == true, !hasAmount(in: goal) { continue }
                let score = triggerScore(corpus: lower, triggers: entry.triggers)
                guard score > 0 else { continue }
                guard entryStillNeeded(entry: entry, goal: goal) else { continue }
                if score > (best?.score ?? 0) {
                    best = EntryMatch(domain: domain, node: entry, score: score)
                }
            }
        }
        return best
    }

    /// 选项已落地则不再重复问同一入口
    private static func entryStillNeeded(entry: EntryNode, goal: String) -> Bool {
        let lower = goal.lowercased()
        let resolvedLabels = entry.options.map { expandTemplate($0.label, goal: goal).lowercased() }
        if resolvedLabels.contains(where: { lower == $0 || lower.contains($0) }) { return false }
        return true
    }

    private static func bestRefinement(for goal: String, afterNodeId: String? = nil) -> RefinementMatch? {
        let text = goal.trimmingCharacters(in: .whitespacesAndNewlines)
        let afterPriority = afterNodeId.flatMap { id in
            domains.flatMap(\.refinements).first(where: { $0.id == id })?.priority
        }

        for domain in domains {
            let sorted = domain.refinements.sorted { $0.priority < $1.priority }
            for ref in sorted {
                if let afterPriority, ref.priority <= afterPriority { continue }
                guard ref.showWhen.matches(text) else { continue }
                return RefinementMatch(domain: domain, id: ref.id, node: ref)
            }
        }
        return nil
    }

    private static func triggerScore(corpus: String, triggers: [String]) -> Int {
        var score = 0
        for trigger in triggers {
            let t = trigger.lowercased()
            if corpus.contains(t) {
                score += max(2, t.count)
            }
        }
        return score
    }

    private static func hasAmount(in text: String) -> Bool {
        text.contains("万") || text.contains("亿")
            || text.range(of: #"\d+"#, options: .regularExpression) != nil
    }

    // MARK: - Step building

    private static func buildStep(from entry: EntryNode, domain: Domain, goal: String) -> ClarifyStep {
        buildStep(nodeId: entry.id, primaryCategory: domain.primaryCategory, question: entry.question, options: entry.options, goal: goal)
    }

    private static func buildStep(from ref: RefinementNode, domain: Domain, goal: String) -> ClarifyStep {
        buildStep(nodeId: ref.id, primaryCategory: domain.primaryCategory, question: ref.question, options: ref.options, goal: goal)
    }

    private static func buildStep(from match: RefinementMatch, domain: Domain, goal: String) -> ClarifyStep {
        buildStep(from: match.node, domain: domain, goal: goal)
    }

    private static func buildStep(
        nodeId: String,
        primaryCategory: String,
        question: String,
        options: [OptionItem],
        goal: String
    ) -> ClarifyStep {
        let q = expandTemplate(question, goal: goal)
        let letters = ["A", "B", "C", "D", "E"]
        let opts = options.prefix(letters.count).enumerated().map { i, o in
            (letters[i], expandTemplate(o.label, goal: goal))
        }
        return ClarifyStep(nodeId: nodeId, primaryCategory: primaryCategory, question: q, options: opts)
    }

    private static func expandTemplate(_ template: String, goal: String) -> String {
        var result = template
        result = result.replacingOccurrences(of: "{goal}", with: goal)
        result = result.replacingOccurrences(of: "{amount}", with: extractAmount(from: goal) ?? "100万")
        return result
    }

    private static func extractAmount(from text: String) -> String? {
        if let range = text.range(of: #"\d+\.?\d*[万亿]"#, options: .regularExpression) {
            return String(text[range])
        }
        if text.contains("100万") { return "100万" }
        if text.contains("万") { return "100万" }
        return nil
    }

    // MARK: - Load

    private static func loadDomains() -> [Domain] {
        if let url = Bundle.main.url(forResource: "ResultClarificationClarifyTree", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let file = try? JSONDecoder().decode(TreeFile.self, from: data),
           file.version >= 2,
           !file.domains.isEmpty {
            return file.domains
        }
        return fallbackDomains()
    }

    private static func fallbackDomains() -> [Domain] {
        let json = """
        {"primaryCategory":"财富","entries":[{"id":"wealth.earn_amount","triggers":["赚","万"],"requiresAmount":true,"question":"这里的{amount}是：","options":[{"label":"营业额{amount}"},{"label":"利润{amount}","nextNodeId":"wealth.profit_meaning"},{"label":"到手{amount}"},{"label":"存款{amount}"}]}],"refinements":[{"id":"wealth.profit_meaning","priority":10,"question":"这{amount}利润更接近：","showWhen":{"containsAny":["利润"],"missingAll":["税前","税后","到手"]},"options":[{"label":"税前利润{amount}"},{"label":"税后利润{amount}"},{"label":"到手现金利润{amount}"}]}]}
        """
        guard let data = json.data(using: .utf8),
              let domain = try? JSONDecoder().decode(Domain.self, from: data)
        else { return [] }
        return [domain]
    }
}

