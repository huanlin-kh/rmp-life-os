//
//  ResultClarificationCurrentNodeSynthesizer.swift
//  mylifeos
//
//  V1 多轮缺口递进：把 originalInput + confirmedPath 合成为语义 currentNode。
//

import Foundation

enum ResultClarificationCurrentNodeSynthesizer {

    /// 去掉「我想/我要」等前缀；「具体是…」类复合输入取有效尾句
    static func normalizeOriginalInput(_ text: String) -> String {
        let effective = ResultClarificationClassifier.extractEffectiveUserInput(text)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return stripped(effective.isEmpty ? text : effective)
    }

    /// 用户选择后追加 confirmedPath（不重复、不含「总类」）
    static func appendSelection(
        confirmedPath: [String],
        originalInput: String,
        selection: String
    ) -> [String] {
        var path = confirmedPath.filter { !$0.isEmpty && !$0.hasSuffix("总类") }
        let root = rootSegment(from: originalInput)
        let picked = stripped(selection)
        guard !picked.isEmpty else { return path }

        if path.isEmpty, !root.isEmpty {
            path.append(root)
        } else if !root.isEmpty, path.first != root, !path.contains(root) {
            path.insert(root, at: 0)
        }

        if path.last != picked {
            path.append(picked)
        }
        return path
    }

    /// 合成 currentNode（confirmedPath 末段 + 原始输入 → 新语义节点）
    static func synthesize(originalInput: String, confirmedPath: [String]) -> String {
        let original = normalizeOriginalInput(originalInput)
        let path = confirmedPath.filter { !$0.isEmpty && !$0.hasSuffix("总类") }
        guard !path.isEmpty else { return original }

        if let selected = path.last,
           GoalClarificationStopGate.passesResultSentenceGate(currentNode: selected) {
            return normalizeFinalResult(selected)
        }

        if let examNode = synthesizeExamPath(original: original, path: path) {
            return examNode
        }
        if let relationshipNode = synthesizeRelationshipPath(original: original, path: path) {
            return relationshipNode
        }
        if let identityNode = synthesizeIdentityPath(original: original, path: path) {
            return identityNode
        }
        if let repairNode = synthesizeRepairPath(original: original, path: path) {
            return repairNode
        }
        if let methodNode = synthesizeMethodPath(original: original, path: path) {
            return methodNode
        }
        if let visionNode = synthesizeVisionPath(original: original, path: path) {
            return visionNode
        }

        return composeFallback(original: original, path: path)
    }

    // MARK: - Patterns

    private static func synthesizeExamPath(original: String, path: [String]) -> String? {
        let corpus = (original + " " + path.joined(separator: " ")).lowercased()
        guard corpus.contains("四级") || corpus.contains("六级")
            || corpus.contains("雅思") || corpus.contains("托福")
        else { return nil }

        let examName: String
        if corpus.contains("四级") { examName = "英语四级" }
        else if corpus.contains("六级") { examName = "英语六级" }
        else if corpus.contains("雅思") { examName = "雅思" }
        else { examName = "托福" }

        let last = normalizeSelectionLabel(path.last ?? "")
        guard !last.isEmpty else { return examName }

        if last.range(of: #"425|500|550|600|\d"#, options: .regularExpression) != nil {
            let score = last.hasSuffix("+") ? last : (last.contains("分") ? last : "\(last)分")
            return score.hasPrefix("425") || score.hasPrefix("500") || score.hasPrefix("550") || score.hasPrefix("600")
                ? "\(examName)\(score)"
                : "\(examName)\(score)"
        }
        return examName
    }

    private static func synthesizeRelationshipPath(original: String, path: [String]) -> String? {
        let corpus = original + " " + path.joined(separator: " ")
        let last = normalizeSelectionLabel(path.last ?? "")
        guard corpus.contains("结婚"), corpus.contains("没有对象") || corpus.contains("没对象")
        else { return nil }

        if last.contains("长期伴侣") || last.contains("结婚对象") {
            return "找到长期伴侣并建立稳定关系"
        }
        return nil
    }

    private static func synthesizeMethodPath(original: String, path: [String]) -> String? {
        guard let method = methodKey(in: path, original: original) else { return nil }
        let methodShort = shortMethodName(method)
        let tail = path.dropFirst().map { normalizeSelectionLabel($0) }

        if tail.count >= 2,
           incomeIntent(tail[tail.count - 2]),
           isSpecificIncomeType(tail.last ?? "") {
            return "通过\(methodShort)获得\(tail.last!)"
        }

        if let last = tail.last {
            if incomeIntent(last) || last == "赚钱" {
                return "通过\(methodShort)获得收入"
            }
            if last.contains("工作") || last.contains("工作机会") {
                return "通过\(methodShort)获得工作机会"
            }
            if last.contains("品牌") {
                return "通过\(methodShort)打造个人品牌"
            }
            if last.contains("影响力") {
                return "通过\(methodShort)获得影响力"
            }
            if last.contains("引流") {
                return "通过\(methodShort)给产品/业务引流"
            }
            if !last.isEmpty, last != methodShort {
                return "通过\(methodShort)获得\(last)"
            }
        }

        return "通过\(methodShort)获得\(tail.last ?? "结果")"
    }

    private static func synthesizeVisionPath(original: String, path: [String]) -> String? {
        let corpus = (original + " " + path.joined(separator: " ")).lowercased()
        guard corpus.contains("成功") || corpus.contains("优秀") || corpus.contains("有底气")
            || corpus.contains("证明自己") || corpus.contains("发财") || corpus.contains("逆袭")
            || corpus.contains("改变命运") || corpus.contains("翻身")
            || corpus.contains("有钱") || corpus.contains("赚钱")
            || path.contains(where: { $0.contains("结果") })
        else { return nil }

        let last = normalizeSelectionLabel(path.last ?? "")
        if last.contains("赚钱") || last.contains("收入") || last.contains("有钱") {
            if last.contains("不知道") || last.contains("不清楚") || last.contains("什么好") {
                return "待澄清的收入结果"
            }
            return "获得收入"
        }
        if last == "实现某个具体目标" {
            return "待澄清的具体目标方向"
        }
        if last.contains("财富") || last == "收入" || last == "赚钱" {
            if last.contains("被动收入") || last.contains("覆盖生活费") {
                return normalizeFinalResult(last)
            }
            return "获得财富结果"
        }
        if last.contains("事业") {
            if path.count >= 2, incomeIntent(path[path.count - 2]) || last.contains("稳定收入") {
                return "通过事业获得稳定收入"
            }
            return "获得事业结果"
        }
        if last.contains("关系") { return "获得关系上的成功" }
        if last.contains("健康") { return "获得健康上的成功" }
        if last.contains("认可") { return "获得明确对象的认可" }
        if last.contains("能力") { return "形成可验证的具体能力" }
        if last.contains("机会") { return "获得明确类型的机会" }
        if last.contains("影响力") { return "形成可验证的影响力" }
        if last.contains("作品") { return "完成可验证的具体作品" }
        if last.contains("稳定收入") { return "通过事业获得稳定收入" }
        if last.contains("赚钱") || last.contains("收入") || last.contains("财富") {
            return last == "赚钱" ? "获得收入" : "获得\(last)"
        }
        return last.isEmpty ? "待澄清的具体结果方向" : "待澄清的\(last)方向"
    }

    private static func synthesizeIdentityPath(original: String, path: [String]) -> String? {
        let corpus = (original + " " + path.joined(separator: " ")).lowercased()
        guard corpus.contains("成为") || path.contains(where: { $0.contains("成为") }) else { return nil }

        let identity = path.first(where: { $0.contains("成为") })
            ?? (original.contains("成为") ? original : "")
        let last = normalizeSelectionLabel(path.last ?? "")

        if last.contains("私教") || last.contains("接单") {
            let role = identity.isEmpty ? "健身教练" : identity.replacingOccurrences(of: "成为", with: "")
            return "成为可接单的私教\(role.contains("教练") ? role : "\(role)教练")"
        }
        if last.contains("入职") || last.contains("offer") {
            return identity.isEmpty ? "获得第一份\(last)" : "\(identity)并获得\(last)"
        }
        if !identity.isEmpty, !last.isEmpty, last != identity {
            return "\(identity)并达成\(last)"
        }
        return identity.isEmpty ? last : identity
    }

    private static func synthesizeRepairPath(original: String, path: [String]) -> String? {
        let corpus = original + " " + path.joined(separator: " ")
        let last = normalizeSelectionLabel(path.last ?? "")
        if isMoneyIntent(corpus) {
            if last.contains("主业提收") {
                return "通过主业提收增加收入"
            }
            if last.contains("低风险副业") {
                return "通过低风险副业获得收入"
            }
            if last.contains("技能变现") {
                return "通过技能变现获得收入"
            }
            if last.contains("小生意") || last.contains("产品") {
                return "通过小生意或产品获得收入"
            }
        }
        if last.contains("赚钱方向") || last.contains("副业方向") || last.contains("工作方向") {
            return "待澄清的收入结果"
        }
        if last.contains("低门槛") && last.contains("接单") {
            return "待澄清的自由职业收入结果"
        }
        if last.contains("第一笔") && last.contains("收入") {
            return corpus.contains("自由职业")
                ? "获得第一笔自由职业收入"
                : "获得第一笔可验证收入"
        }
        if last.contains("适合") && last.contains("技能") {
            return "待澄清的可验证能力结果"
        }
        return nil
    }

    private static func isMoneyIntent(_ text: String) -> Bool {
        let c = text.lowercased()
        return c.contains("赚钱") || c.contains("搞钱") || c.contains("挣钱") || c.contains("赚到钱")
            || c.contains("副业") || c.contains("收入") || c.contains("提收") || c.contains("涨薪")
            || c.contains("月入") || c.contains("月薪") || c.contains("变现")
    }

    private static func composeFallback(original: String, path: [String]) -> String {
        if path.count == 1 {
            let only = path[0]
            if only == original || only.contains(original) || original.contains(only) {
                return original
            }
            return "\(original) · \(only)"
        }
        return path.joined(separator: " · ")
    }

    // MARK: - Helpers

    private static func rootSegment(from originalInput: String) -> String {
        let s = stripped(originalInput)
        if let method = ResultClarificationProgressRuleEngine.methodAnchorKey(from: s) {
            return method
        }
        if let vision = ResultClarificationProgressRuleEngine.visionAnchorKey(from: s) {
            return vision
        }
        return s
    }

    private static func methodKey(in path: [String], original: String) -> String? {
        for segment in path {
            if let key = ResultClarificationProgressRuleEngine.methodAnchorKey(from: segment) {
                return key
            }
        }
        if let key = ResultClarificationProgressRuleEngine.methodAnchorKey(from: original) {
            return key
        }
        let corpus = (original + " " + path.joined(separator: " ")).lowercased()
        if corpus.contains("自媒体") { return "做自媒体" }
        if corpus.contains("学英语") || corpus.contains("英语") { return "学英语" }
        if corpus.contains("编程") { return "学编程" }
        return nil
    }

    private static func shortMethodName(_ method: String) -> String {
        switch method {
        case "做自媒体", "自媒体": return "自媒体"
        case "学英语": return "英语"
        case "学编程": return "编程"
        case "做直播": return "直播"
        case "做咨询": return "咨询"
        default:
            var s = method
            if s.hasPrefix("做") { s = String(s.dropFirst()) }
            if s.hasPrefix("学") { s = String(s.dropFirst()) }
            return s.isEmpty ? method : s
        }
    }

    private static func normalizeSelectionLabel(_ raw: String) -> String {
        var s = stripped(raw)
        let prefixes = ["获得", "打造", "通过", "A ", "B ", "C ", "D ", "E "]
        for prefix in prefixes where s.hasPrefix(prefix) {
            s = String(s.dropFirst(prefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if s == "赚钱" { return "收入" }
        if s == "工作" { return "工作机会" }
        return s
    }

    private static func normalizeFinalResult(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("获得") || trimmed.hasPrefix("通过") {
            return trimmed
        }
        let normalized = normalizeSelectionLabel(raw)
        if normalized == "被动收入覆盖生活费" {
            return "获得足以覆盖生活费的被动收入"
        }
        return normalized
    }

    private static func incomeIntent(_ text: String) -> Bool {
        let lower = text.lowercased()
        return ["收入", "赚钱", "变现", "营收", "月入", "副业", "全职"].contains { lower.contains($0) }
    }

    static func isSpecificIncomeType(_ text: String) -> Bool {
        let lower = text.lowercased()
        let hasQuantifiedIncome = lower.contains("收入")
            && (lower.range(of: #"\d+"#, options: .regularExpression) != nil
                || lower.contains("万")
                || lower.contains("元"))
        let hasCoverageOutcome = lower.contains("收入")
            && lower.contains("覆盖")
            && ["生活费", "基本生活", "房租", "支出", "开销"].contains(where: lower.contains)
        return lower.contains("副业收入")
            || lower.contains("全职收入")
            || lower.contains("稳定收入")
            || lower.contains("知识付费") || lower.contains("带货")
            || lower.contains("广告收入") || lower.contains("第一笔")
            || hasQuantifiedIncome
            || hasCoverageOutcome
    }

    private static func stripped(_ text: String) -> String {
        var s = text.trimmingCharacters(in: .whitespacesAndNewlines)
        for prefix in ["我要", "我想", "想要", "希望", "目标是", "计划", "打算", "准备"] {
            if s.hasPrefix(prefix) {
                s = String(s.dropFirst(prefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
                break
            }
        }
        return s
    }
}
