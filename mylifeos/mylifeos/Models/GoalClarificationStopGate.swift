//
//  GoalClarificationStopGate.swift
//  mylifeos
//
//  结果句门槛：所有输入必须先过此检测。
//  不是结果句 → 禁止停止、禁止补充时间/数量、禁止进入验证目标。
//

import Foundation

enum GoalClarificationStopGate {

    enum NodeLayer: String, Codable, Equatable {
        case means = "手段层"
        case direction = "方向层"
        case vision = "愿景层"
        case execution = "执行层"
        case verificationTarget = "验证目标层"
        case psychologicalMotivation = "心理动机层"
        case emotion = "情绪层"
        case dilemma = "困境层"
        case outcome = "成果层"
    }

    struct Verdict: Equatable {
        /// 当前内容是否已是可交接的结果句
        let isFinalResult: Bool
        let layer: NodeLayer
        let reason: String
        var continueDigging: Bool { !isFinalResult }
        var shouldStop: Bool { isFinalResult }
    }

    /// 结果句门槛：是否可交给验证目标 AI（V1 严格模式 · 仅 20 个标准结果）
    static func passesResultSentenceGate(currentNode: String) -> Bool {
        let text = stripped(currentNode)
        guard !text.isEmpty else { return false }
        if ResultClarificationResultLibraryV1.isForbiddenNonResult(text) { return false }
        let corpus = text.lowercased()
        if isExplicitExamPassOutcome(text: text, corpus: corpus) { return true }
        if isBehavioralOrRelationshipOutcome(corpus) { return true }
        if isSpecificIncomeOutcome(corpus) { return true }
        return ResultClarificationResultLibraryV1.isStandardResult(text)
    }

    static func canHandOffToVerificationModule(currentNode: String) -> Bool {
        passesResultSentenceGate(currentNode: currentNode)
    }

    /// 未过门槛 → 禁止问时间/数量/范围/验证标准
    static func mustBlockVerificationQuantification(currentNode: String) -> Bool {
        !passesResultSentenceGate(currentNode: currentNode)
    }

    /// 检测过早量化 / 过早完成类 Prompt
    static func isPrematureVerificationPrompt(options: [String], reply: String) -> Bool {
        if options.contains(where: {
            $0.contains("是，这就是我的目标") || $0.contains("不是，我想调整")
        }) {
            return false
        }
        if ResultClarificationGoalLadder.isSupplementQuantityTimePrompt(options) { return true }
        let joined = (options + [reply]).joined(separator: " ")
        let markers = [
            "进入验证目标", "交给验证目标", "补充验证", "可量化的验证目标",
            "补充数量或范围", "补充时间周期", "补充结果类型", "补充统计口径",
            "补充数量", "补充时间", "补充范围", "补充验证标准",
            "结果澄清完成",
        ]
        return markers.contains { joined.localizedCaseInsensitiveContains($0) }
    }

    // MARK: - Public

    /// 判停主入口：每次输出前必须调用
    static func evaluate(currentNode: String) -> Verdict {
        let text = stripped(currentNode)
        let corpus = text.lowercased()
        guard !corpus.isEmpty else {
            return Verdict(isFinalResult: false, layer: .vision, reason: "空输入不是结果句")
        }

        if isMetaConfirmationShell(corpus) {
            return Verdict(
                isFinalResult: false,
                layer: .direction,
                reason: "确认/方向确认类模板不是用户结果，须改成具体成果候选"
            )
        }

        if ResultClarificationResultLibraryV1.isForbiddenNonResult(text) {
            let layer: NodeLayer = isVision(corpus) ? .vision : (isPureMeans(corpus, original: text) ? .means : .direction)
            return Verdict(isFinalResult: false, layer: layer, reason: "命中 V1 禁止收敛词，须从 20 个标准结果中选择")
        }

        if ResultClarificationResultLibraryV1.isStandardResult(text) {
            return Verdict(isFinalResult: true, layer: .outcome, reason: "已命中 V1 标准结果库，可交给验证目标 AI")
        }

        if isPartialSynthesizedNodeNeedingSubGap(text: text, corpus: corpus) {
            return Verdict(
                isFinalResult: false,
                layer: .direction,
                reason: "合成节点仍缺子缺口（如收入类型/事业结果类型），不是结果句"
            )
        }

        if isBareAdmissionRequest(text: text, corpus: corpus) {
            return Verdict(
                isFinalResult: false,
                layer: .direction,
                reason: "只说录取但未说明录取对象，须继续澄清"
            )
        }

        if isExplicitExamPassOutcome(text: text, corpus: corpus) {
            return Verdict(isFinalResult: true, layer: .outcome, reason: "已明确考试达标结果，可交给验证目标 AI")
        }

        if isExamMissingScoreDetail(original: currentNode, text: text, corpus: corpus) {
            return Verdict(
                isFinalResult: false,
                layer: .direction,
                reason: "考试/证书缺具体分数档或标准，须继续澄清"
            )
        }

        if isExamBranchMissingDetail(text: text, corpus: corpus) {
            return Verdict(
                isFinalResult: false,
                layer: .direction,
                reason: "考公/上岸缺具体路径（国考/省考/事业编/选调），须继续澄清"
            )
        }

        if hasBlockingObstacleSuffix(corpus) || hasMixedIndependentGoals(corpus) {
            return Verdict(
                isFinalResult: false,
                layer: .dilemma,
                reason: "结果词后仍带阻碍或多个独立目标，须继续澄清"
            )
        }

        if isExplicitAcceptedOutcome(text: text, corpus: corpus) {
            return Verdict(isFinalResult: true, layer: .outcome, reason: "已命中验收级结果句")
        }

        if isVagueOutcomeNeedingClarification(text: text, corpus: corpus) {
            return Verdict(
                isFinalResult: false,
                layer: .direction,
                reason: "结果方向已出现但仍缺关键细节，不是完整结果句"
            )
        }

        if isExecutionStep(corpus) {
            return Verdict(isFinalResult: false, layer: .execution, reason: "执行动作不是结果句，须继续澄清")
        }

        if isMethodPathExpression(corpus) {
            return Verdict(isFinalResult: false, layer: .means, reason: "路径/手段不是结果句，须澄清用户想获得的结果")
        }

        if isWeakUnqualifiedResult(text: text, corpus: corpus) {
            return Verdict(isFinalResult: false, layer: .direction, reason: "结果方向已出现但缺对象/指标/可验证标准，不是完整结果句")
        }

        if isVerificationTarget(text: text, corpus: corpus) {
            return Verdict(isFinalResult: false, layer: .verificationTarget, reason: "验证目标属于下一模块，不是结果澄清输出")
        }

        if isPriorityDirection(corpus) {
            return Verdict(isFinalResult: false, layer: .direction, reason: "优先目标/主线选择仍是方向层，须继续澄清")
        }

        if isResultSentence(text: text, corpus: corpus) {
            return Verdict(isFinalResult: true, layer: .outcome, reason: "已过结果句门槛，可交给验证目标 AI")
        }

        if isPureMeans(corpus, original: text) {
            return Verdict(isFinalResult: false, layer: .means, reason: "手段不是结果句")
        }

        if isDirection(corpus) {
            return Verdict(isFinalResult: false, layer: .direction, reason: "方向不是结果句")
        }

        if isVision(corpus) {
            return Verdict(isFinalResult: false, layer: .vision, reason: "空泛愿景不是结果句")
        }

        if isPsychologicalMotivation(corpus) {
            return Verdict(isFinalResult: false, layer: .psychologicalMotivation, reason: "纯心理感受不是结果句，须澄清到可验证成果")
        }

        if isEmotion(corpus) {
            return Verdict(isFinalResult: false, layer: .emotion, reason: "情绪不是结果句，须转为可观察的状态/关系结果")
        }

        if isDilemma(corpus) {
            return Verdict(isFinalResult: false, layer: .dilemma, reason: "困境不是结果句，须澄清要先解决的现实成果")
        }

        if isIdentityWithoutOutcome(corpus) {
            return Verdict(isFinalResult: false, layer: .direction, reason: "身份/目标尚未落到具体结果句")
        }

        return Verdict(isFinalResult: false, layer: .direction, reason: "尚未达到结果句门槛")
    }

    static func mustBlockStop(currentNode: String) -> Bool {
        !passesResultSentenceGate(currentNode: currentNode)
    }

    static func digQuestion(for layer: NodeLayer, label: String) -> String {
        let subject = label.isEmpty ? "这个" : "「\(label)」"
        switch layer {
        case .means:
            return "你想通过\(subject)获得什么结果？"
        case .execution:
            return "你做\(subject)是为了得到什么结果？"
        case .verificationTarget:
            return "这更像验证目标。结果澄清阶段，你真正想获得的目标结果是什么？"
        case .direction:
            return "你更想达到哪种结果？"
        case .vision:
            return "你希望通过哪类现实结果体现？"
        case .psychologicalMotivation:
            return "这在现实世界里，对你而言具体是什么可验证成果？"
        case .emotion:
            return "你希望变成什么可观察的状态或关系结果？"
        case .dilemma:
            return "你最想先解决哪个现实结果？"
        case .outcome:
            return ""
        }
    }

    // MARK: - Result sentence detection

    private static func isResultSentence(text: String, corpus: String) -> Bool {
        if hasBlockingObstacleSuffix(corpus) || hasMixedIndependentGoals(corpus) {
            return false
        }
        if hasEmbeddedOutcomePath(corpus) { return true }
        if isBehavioralOrRelationshipOutcome(corpus) { return true }

        let hasNumber = corpus.range(of: #"\d+"#, options: .regularExpression) != nil

        if corpus.contains("奖学金") || corpus.contains("论文发表") || corpus.contains("论文录用") {
            return true
        }

        if corpus.contains("覆盖"),
           (corpus.contains("收入") || corpus.contains("现金流")),
           ["生活费", "基本生活", "房租", "支出", "开销"].contains(where: corpus.contains) {
            return true
        }

        if corpus.contains("攒够"),
           ["结婚的钱", "婚礼的钱", "结婚资金", "婚礼资金"].contains(where: corpus.contains) {
            return true
        }

        if corpus.contains("月入") || corpus.contains("年入") || corpus.contains("每月")
            || corpus.contains("每个月") {
            return hasNumber || corpus.contains("万") || corpus.contains("元")
        }

        if corpus.contains("减到") || corpus.contains("降到") || corpus.contains("瘦到")
            || corpus.contains("减重到") || corpus.contains("减至") || corpus.contains("降至") {
            return hasNumber || corpus.contains("kg") || corpus.contains("公斤") || corpus.contains("斤")
        }

        if (corpus.contains("用户") || corpus.contains("客户") || corpus.contains("粉丝"))
            && (hasNumber || corpus.contains("付费")) {
            return true
        }

        if corpus.contains("录取") || corpus.contains("上岸")
            || (corpus.contains("资格") && !corpus.contains("考证")) {
            if !isExamBranchMissingDetail(text: text, corpus: corpus) {
                return true
            }
        }

        if corpus.contains("offer") || corpus.contains("录用") {
            return true
        }

        if (corpus.contains("雅思") || corpus.contains("托福") || corpus.contains("四级") || corpus.contains("六级"))
            && (hasNumber || corpus.contains("分") || corpus.contains("过")) {
            return true
        }

        if corpus.contains("获得") || corpus.contains("拿到") || corpus.contains("考到") || corpus.contains("考过") {
            return hasSpecificObtainable(corpus)
        }

        if (corpus.contains("存款") || corpus.contains("资产") || corpus.contains("收入"))
            && (hasNumber || corpus.contains("万") || corpus.contains("元") || corpus.contains("笔")) {
            return true
        }

        if corpus.contains("通过") && (corpus.contains("获得") || corpus.contains("收入") || corpus.contains("面试")) {
            if corpus.contains("工作机会") && !corpus.contains("offer") && !corpus.contains("面试") {
                return false
            }
            return true
        }

        if corpus.contains("考取") && corpus.contains("用于") {
            return true
        }

        if (corpus.contains("可入职") || corpus.contains("可上岗") || corpus.contains("可就业")) {
            return true
        }

        let dims = ResultClarificationRefinement.assessVerifiability(text)
        if dims.objectClear && dims.metricClear && dims.caliberClear {
            if isExamMissingScoreDetail(original: text, text: text, corpus: corpus) {
                return false
            }
            return true
        }

        return false
    }

    private static func isBareAdmissionRequest(text: String, corpus: String) -> Bool {
        let normalized = corpus
            .replacingOccurrences(of: "我想要", with: "")
            .replacingOccurrences(of: "我想", with: "")
            .replacingOccurrences(of: "我要", with: "")
            .replacingOccurrences(of: "希望", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return normalized == "录取" || text.trimmingCharacters(in: .whitespacesAndNewlines) == "录取"
    }

    /// 仅考试名称、无分数/标准 → 不能判为结果句（须走缺口递进）
    private static func isExamMissingScoreDetail(original: String, text: String, corpus: String) -> Bool {
        let examMarkers = [
            "四级", "六级", "雅思", "托福", "教资", "教师资格证", "法考",
            "考研", "考公", "省考", "国考", "事业编", "证书",
        ]
        guard examMarkers.contains(where: { corpus.contains($0) }) else { return false }
        if isExplicitExamPassOutcome(text: text, corpus: corpus) { return false }

        for probe in [original, text, "我要\(text)"].filter({ !$0.isEmpty }) {
            if let detection = ResultClarificationSpecificGoalEngine.detect(userInput: probe),
               detection.isSpecificGoal, !detection.isClearEnough {
                return true
            }
        }
        if (corpus.contains("四级") || corpus.contains("六级"))
            && corpus.range(of: #"425|500|550|600"#, options: .regularExpression) == nil {
            return true
        }
        if corpus.contains("雅思"),
           corpus.range(of: #"雅思\s*[4567](?:\.\d)?"#, options: .regularExpression) == nil {
            return true
        }
        if corpus.contains("托福"),
           corpus.range(of: #"托福\s*\d{2,3}"#, options: .regularExpression) == nil {
            return true
        }
        return false
    }

    private static func isExplicitExamPassOutcome(text: String, corpus: String) -> Bool {
        let examMarkers = [
            "四级", "六级", "英语四级", "英语六级", "cet4", "cet-4", "cet6", "cet-6",
            "教资", "教师资格证", "法考", "cpa",
        ]
        guard examMarkers.contains(where: { corpus.contains($0.lowercased()) }) else { return false }
        let passMarkers = [
            "考过", "通过", "过线", "过级", "合格", "达标", "拿到", "取得", "获得",
        ]
        return passMarkers.contains { corpus.contains($0.lowercased()) }
    }

    private static func isSpecificIncomeOutcome(_ corpus: String) -> Bool {
        guard corpus.contains("收入") || corpus.contains("月入") || corpus.contains("年入") else { return false }
        guard ["获得", "达到", "增加", "通过", "月入", "年入"].contains(where: corpus.contains) else { return false }
        let hasAmount = corpus.range(of: #"\d+"#, options: .regularExpression) != nil
            || corpus.contains("万")
            || corpus.contains("元")
        return hasAmount
    }

    private static func isExamBranchMissingDetail(text: String, corpus: String) -> Bool {
        let branchMarkers = ["国考", "省考", "事业编", "选调", "深圳市考", "广东省考"]
        if branchMarkers.contains(where: { corpus.contains($0.lowercased()) }) {
            return false
        }
        if corpus.contains("考公") || corpus.contains("公务员") {
            return true
        }
        if corpus.contains("上岸") && !corpus.contains("考研") {
            return true
        }
        if corpus.contains("考研") && corpus.contains("上岸") {
            return true
        }
        return false
    }

    private static func isExplicitAcceptedOutcome(text: String, corpus: String) -> Bool {
        if hasBlockingObstacleSuffix(corpus) || hasMixedIndependentGoals(corpus) {
            return false
        }
        let accepted = [
            "通过考试", "进入大厂", "完成项目交付", "获得稳定客户", "脱单成功",
        ]
        if accepted.contains(where: { corpus == $0 || corpus.contains($0) }) {
            return true
        }
        if corpus.contains("持续30天") && (corpus.contains("早起") || corpus.contains("习惯")) {
            return true
        }
        if corpus.contains("养成") && corpus.contains("早起") && corpus.contains("30天") {
            return true
        }
        return false
    }

    /// 看起来像结果，但仍缺关键细节（人生方向/客户/交付/愿景外壳等）
    private static func isVagueOutcomeNeedingClarification(text: String, corpus: String) -> Bool {
        let visionShell = ["翻身", "逆袭", "改变命运", "有底气", "证明自己", "掌控人生"]
        if visionShell.contains(where: { corpus.contains($0.lowercased()) }) {
            return true
        }
        if corpus.contains("适合") && (corpus.contains("的路") || corpus.contains("条路") || corpus.hasSuffix("路")) {
            let specific = ["副业", "职业", "行业", "技能", "工作", "岗位"]
            if !specific.contains(where: { corpus.contains($0.lowercased()) }) {
                return true
            }
        }
        if (corpus.contains("更多") || corpus.contains("获得更多")) && corpus.contains("客户") {
            return corpus.range(of: #"\d+"#, options: .regularExpression) == nil
        }
        if corpus.contains("客户") && corpus.contains("信任") {
            return true
        }
        if corpus.contains("完成") {
            let deliverableMarkers = [
                "作品集", "网页", "短视频", "电子书", "excel", "数据表",
                "注册流程", "客户交付", "用户注册",
            ]
            if deliverableMarkers.contains(where: { corpus.contains($0.lowercased()) }) {
                return true
            }
        }
        if corpus.contains("完成") && corpus.contains("认知转念") {
            return true
        }
        if corpus.contains("产品上线") && !corpus.contains("发布") && !corpus.contains("上线成功") {
            return true
        }
        return false
    }

    private static func isBehavioralOrRelationshipOutcome(_ corpus: String) -> Bool {
        if hasBlockingObstacleSuffix(corpus) || hasMixedIndependentGoals(corpus) {
            return false
        }
        if corpus.contains("戒掉") || corpus.contains("不再熬夜") || corpus == "不熬夜" {
            return true
        }
        if corpus.contains("不再分期") && (corpus.contains("买") || corpus.contains("消费")) {
            return true
        }
        if corpus.contains("表达") && (corpus.contains("需求") || corpus.contains("真实")) {
            return true
        }
        if corpus.contains("稳定") && corpus.contains("关系") {
            return true
        }
        if corpus.contains("拥有") && corpus.contains("关系") {
            return true
        }
        if corpus.contains("脱单") || corpus.contains("找到对象") || corpus.contains("找到伴侣") {
            return true
        }
        if corpus.contains("找到") && corpus.contains("方向") {
            return false
        }
        if corpus.contains("找到") && corpus.contains("适合") {
            if corpus.contains("副业") || corpus.contains("职业") || corpus.contains("行业") {
                return false
            }
            return false
        }
        if corpus.contains("第一笔") && (corpus.contains("收入") || corpus.contains("钱") || corpus.contains("元")) {
            return true
        }
        return false
    }

    private static func isVerificationTarget(text: String, corpus: String) -> Bool {
        if corpus.contains("验证目标") || corpus.contains("里程碑") {
            return true
        }
        let timeBoxPattern = #"(?:(?:\d+|[一二三四五六七八九十百]+)\s*(?:天|日|周|个月|月|年))"#
        guard corpus.range(of: timeBoxPattern, options: .regularExpression) != nil else {
            return false
        }
        let outcomeHints = [
            "赚", "收入", "盈利", "利润", "营业额", "存款", "备用金", "资产",
            "用户", "客户", "粉丝", "录取", "offer", "资格", "体重", "减到",
        ]
        if outcomeHints.contains(where: corpus.contains) {
            return false
        }
        return true
    }

    private static func hasEmbeddedOutcomePath(_ corpus: String) -> Bool {
        guard corpus.contains("通过") else { return false }
        let outcomeHints = ["获得", "收入", "赚", "挣", "万", "元", "用户", "客户", "录取", "资格", "面试", "offer"]
        return outcomeHints.contains { corpus.contains($0) }
    }

    private static func hasSpecificObtainable(_ corpus: String) -> Bool {
        if isBareIncomeOutcome(corpus) { return false }
        let specifics = [
            "录取", "资格", "offer", "证书", "用户", "客户", "粉丝", "单",
            "万", "元", "kg", "分", "岗位", "编制", "面试", "录用", "脱单",
        ]
        if specifics.contains(where: corpus.contains) { return true }
        if corpus.contains("收入") {
            return ResultClarificationCurrentNodeSynthesizer.isSpecificIncomeType(corpus)
        }
        return corpus.range(of: #"\d+"#, options: .regularExpression) != nil
    }

    /// V4 审查器：路径/手段/自我优化类表达一律 NOT_RESULT
    private static func isMethodPathExpression(_ corpus: String) -> Bool {
        for marker in notResultPathMarkers where matchesNotResultMarker(marker, in: corpus) {
            return true
        }
        if corpus.contains("找到") && corpus.contains("方向") { return true }
        if corpus.contains("找到") && (corpus.contains("技能") || corpus.contains("副业") || corpus.contains("接单")) {
            return true
        }
        if corpus.hasPrefix("学") && corpus.count <= 12 && !corpus.contains("获得") && !corpus.contains("分") {
            return true
        }
        if corpus.contains("提升能力") || corpus.contains("提升自己") || corpus.contains("改善自己")
            || corpus.contains("优化自己") {
            return true
        }
        return false
    }

    private static func matchesNotResultMarker(_ marker: String, in corpus: String) -> Bool {
        if corpus == marker { return true }
        let ambiguousSubstrings = ["创业", "学习", "写作", "考研", "成功", "自由", "优秀", "幸福"]
        if ambiguousSubstrings.contains(marker) {
            return corpus == marker
        }
        return corpus.contains(marker)
    }

    /// V4：看起来像结果，但缺指标/对象/可验证标准
    private static func isWeakUnqualifiedResult(text: String, corpus: String) -> Bool {
        if isMetaConfirmationShell(corpus) { return true }
        if isBareIncomeOutcome(corpus) { return true }
        if corpus == "减肥" || corpus == "减重" || (corpus.contains("减肥") && !corpus.contains("kg")
            && !corpus.contains("公斤") && !corpus.contains("斤")
            && corpus.range(of: #"\d+"#, options: .regularExpression) == nil) {
            return true
        }
        if corpus.contains("变美") || corpus == "变好看" || corpus == "形象提升" {
            return true
        }
        if corpus.contains("成功") && corpus.contains("收入") && !ResultClarificationCurrentNodeSynthesizer.isSpecificIncomeType(text) {
            return true
        }
        if isVagueWeightOutcome(corpus) {
            return true
        }
        if corpus.contains("幸福") || (corpus.contains("自由") && !corpus.contains("自由职业")) {
            return true
        }
        return false
    }

    private static func isVagueWeightOutcome(_ corpus: String) -> Bool {
        let hasQuantity = corpus.range(of: #"\d+"#, options: .regularExpression) != nil
            || corpus.contains("kg") || corpus.contains("公斤") || corpus.contains("斤")
            || corpus.contains("%")
        guard !hasQuantity else { return false }
        let vagueWeightPhrases = [
            "达到目标体重", "减到目标体重", "瘦到目标体重", "降到目标体重",
            "改善体型", "体型改善", "体重下降", "体脂下降",
        ]
        if vagueWeightPhrases.contains(where: { corpus.contains($0.lowercased()) }) {
            return true
        }
        if corpus.contains("目标体重") || (corpus.contains("体重") && corpus.contains("达到")) {
            return true
        }
        return false
    }

    private static func isBareIncomeOutcome(_ corpus: String) -> Bool {
        let bare = [
            "赚钱", "获得收入", "增加收入", "提高收入", "收入增加", "收入更高",
            "获得副业收入", "副业收入", "获得稳定收入", "稳定收入",
            "获得全职收入", "全职收入", "存款增加", "资产增加",
            "获得财富结果", "获得事业结果",
        ]
        if ResultClarificationCurrentNodeSynthesizer.isSpecificIncomeType(corpus) {
            return false
        }
        if bare.contains(where: { corpus == $0 || corpus.hasSuffix($0) }) { return true }
        if corpus.contains("获得收入") && !ResultClarificationCurrentNodeSynthesizer.isSpecificIncomeType(corpus) {
            return true
        }
        return false
    }

    private static func isMetaConfirmationShell(_ corpus: String) -> Bool {
        if corpus.contains("方向确认结果") { return true }
        if corpus.contains("目标结果是否") { return true }
        if corpus.contains("确认目标") && corpus.contains("结果") { return true }
        if corpus.contains("确认") && corpus.contains("结果") {
            let allowed = ["确认恋爱关系", "确认关系", "确认录用", "确认offer"]
            return !allowed.contains { corpus.contains($0.lowercased()) }
        }
        return false
    }

    private static let notResultPathMarkers = [
        "找到方向", "找到赚钱方向", "赚钱方向", "找到适合自己的赚钱方向",
        "找到适合自己的副业方向", "找到副业方向", "找到工作方向", "找到学习方向",
        "找到可持续接单方向", "找到低门槛接单方向", "找到适合学习的技能",
        "找到适合学习的自由职业技能", "找到第一种可尝试副业",
        "创业", "做自媒体", "考研", "学习编程", "学习", "写作", "考证",
        "提升能力", "提升自己", "改善自己", "优化自己",
        "成功", "变好", "优秀", "幸福", "自由", "证明自己", "改变命运", "被认可",
    ]

    // MARK: - Non-result layers

    private static let pureMeansAnchors = [
        "做自媒体", "做短视频", "做直播", "做内容", "写内容",
        "学英语", "学编程", "学日语", "学法语", "读书", "阅读",
        "考证", "健身", "练瑜伽", "跑步", "游泳",
        "学直播", "做直播", "考研", "写作", "学习", "创业",
        "做副业", "做电商", "投资", "做项目", "换行业", "转行",
        "提升能力", "学习技能", "搞钱",
    ]

    private static let directionAnchors = [
        "创业", "考公", "考研", "考编", "移民", "副业", "自由职业",
        "财富成功", "事业成功", "家庭成功", "健康成功", "影响力成功",
        "国考", "省考", "事业编", "选调", "选调生",
        "电商", "自媒体", "咨询", "实体店", "内容创业",
        "设计接单", "编程接单", "写作接单", "咨询接单",
        "结婚", "买房", "赚钱", "健康", "学习", "恋爱",
        "副业", "投资", "项目", "行业",
    ]

    private static let visionAnchors = [
        "成功", "翻身", "逆袭", "改变命运", "改变人生", "掌控人生",
        "拥有选择权", "停止漂泊", "有底气", "财务自由", "人生赢家",
        "优秀的人", "很优秀的人", "更优秀的人", "变优秀", "优秀",
        "证明自己", "被认可", "变好", "幸福", "自由", "有价值", "活得精彩",
        "变美", "变好看",
    ]

    private static let psychologicalMotivationAnchors = [
        "安全感", "被爱", "被尊重", "被看见", "被需要",
        "生活安全感", "经济安全感", "关系安全感", "情绪安全感", "健康安全感",
        "不再焦虑", "不再为钱焦虑", "值得被爱", "有尊严", "体面",
    ]

    private static let emotionAnchors = [
        "焦虑", "自卑", "害怕失败", "怕让人失望", "怕别人失望",
        "没有安全感", "没安全感", "委屈自己", "内耗", "迷茫",
        "害怕", "委屈", "讨好",
    ]

    private static let dilemmaAnchors = [
        "不知道做什么", "不知道干什么", "不知道做啥", "没方向", "没有方向",
        "没有技能", "没技能", "失业", "负债", "欠债", "想辞职", "辞职没方向",
        "赚钱不知道", "不知道做什么好",
    ]

    private static let executionMarkers = ResultClarificationProgressRuleEngine.executionForbiddenInProgress + [
        "服务定位", "学习计划", "话术", "执行路径", "行动步骤", "训练计划",
        "内容定位", "稳定更新", "背单词", "刷题", "获客", "打卡", "复盘",
    ]

    private static func isPureMeans(_ corpus: String, original: String) -> Bool {
        if pureMeansAnchors.contains(where: { corpus == $0 || corpus.contains($0) }) {
            return !isResultSentence(text: original, corpus: corpus)
        }
        if corpus.hasPrefix("做") && corpus.count <= 10 && !corpus.contains("获得") {
            return true
        }
        if corpus.hasPrefix("学") && corpus.count <= 10 && !corpus.contains("分") && !corpus.contains("过") && !corpus.contains("获得") {
            return true
        }
        return false
    }

    private static func isDirection(_ corpus: String) -> Bool {
        if directionAnchors.contains(where: { corpus == $0 || corpus.contains($0) }) {
            if corpus.contains("获得") || corpus.contains("收入") || corpus.contains("录取") {
                return false
            }
            return true
        }
        if ResultClarificationGoalLadder.isDirectionExpression(corpus) { return true }
        if corpus.contains("创业") && !corpus.contains("创业成功") && !corpus.contains("获得") {
            return true
        }
        return false
    }

    private static func isPriorityDirection(_ corpus: String) -> Bool {
        (corpus.contains("确定") || corpus.contains("明确"))
            && (corpus.contains("优先目标") || corpus.contains("主线") || corpus.contains("方向"))
    }

    private static func isVision(_ corpus: String) -> Bool {
        if visionAnchors.contains(where: { corpus == $0 || corpus.contains($0) }) {
            if corpus.contains("财富成功") || corpus.contains("事业成功") { return false }
            return true
        }
        return ResultClarificationGoalLadder.isPureVisionExpression(corpus)
    }

    private static func isPsychologicalMotivation(_ corpus: String) -> Bool {
        psychologicalMotivationAnchors.contains { corpus == $0 || corpus.contains($0) }
    }

    private static func isEmotion(_ corpus: String) -> Bool {
        emotionAnchors.contains { corpus == $0 || corpus.contains($0) }
    }

    private static func isDilemma(_ corpus: String) -> Bool {
        dilemmaAnchors.contains { corpus == $0 || corpus.contains($0) }
    }

    private static func isExecutionStep(_ corpus: String) -> Bool {
        executionMarkers.contains { corpus.contains($0.lowercased()) }
    }

    private static func isIdentityWithoutOutcome(_ corpus: String) -> Bool {
        guard corpus.contains("成为") else { return false }
        if corpus.contains("可入职") || corpus.contains("可上岗") || corpus.contains("可就业") {
            return false
        }
        return !corpus.contains("获得") && !corpus.contains("拿到")
            && corpus.range(of: #"\d+"#, options: .regularExpression) == nil
    }

    private static func isPartialSynthesizedNodeNeedingSubGap(text: String, corpus: String) -> Bool {
        let lower = corpus
        if (lower.contains("获得收入") || (lower.contains("通过") && lower.contains("收入")))
            && !ResultClarificationCurrentNodeSynthesizer.isSpecificIncomeType(text) {
            return true
        }
        if lower.contains("事业") && (lower.contains("成功") || lower.contains("事业结果")),
           !lower.contains("稳定收入"), !lower.contains("产品"), !lower.contains("客户"),
           !lower.contains("晋升") {
            return true
        }
        if lower.contains("找到适合") && lower.contains("技能") {
            return true
        }
        if lower.contains("判断") && lower.contains("适不适合") {
            return true
        }
        if lower.contains("待澄清") {
            return true
        }
        if lower.contains("获得认可") && !lower.contains("通过") {
            return true
        }
        if lower == "获得能力" || (lower.contains("获得能力") && !lower.contains("可变现")) {
            return true
        }
        if lower == "获得机会" || (lower.contains("获得机会") && !lower.contains("工作")) {
            return true
        }
        if lower.contains("英语") && lower.contains("工作")
            && !lower.contains("offer") && !lower.contains("面试") && !lower.contains("远程") {
            return true
        }
        return false
    }

    private static func hasBlockingObstacleSuffix(_ corpus: String) -> Bool {
        let connectors = ["但", "但是", "可是", "不过"]
        let obstacles = [
            "不会", "没有机会", "没机会", "坚持不下来", "做不到", "不确定",
            "怕失败", "怕风险", "没动力", "没有动力", "拖延", "混乱",
            "不知道", "没思路", "没有方法", "没路径", "没有计划",
        ]
        return connectors.contains(where: corpus.contains) && obstacles.contains(where: corpus.contains)
    }

    private static func hasMixedIndependentGoals(_ corpus: String) -> Bool {
        let connectors = ["同时", "顺便", "然后", "也想", "但也"]
        guard connectors.contains(where: corpus.contains) else { return false }
        let groups = [
            ["赚钱", "搞钱", "收入", "事业", "创业", "副业"],
            ["脱单", "恋爱", "找对象"],
            ["减肥", "减重", "体脂"],
            ["变美", "变好看"],
            ["换工作", "转行", "进大厂"],
            ["成功", "逆袭", "自由", "成长", "变强"],
        ]
        let matched = groups.filter { group in group.contains(where: corpus.contains) }
        return matched.count >= 2
    }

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
