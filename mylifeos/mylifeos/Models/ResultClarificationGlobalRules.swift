//
//  ResultClarificationGlobalRules.swift
//  mylifeos
//
//  结果澄清全局对话规则：路径锁定、状态读取、污染检测、兜底与收敛。
//

import Foundation

enum ResultClarificationGlobalRules {

    static let correctionOptionLine = "E 都不是，我自己说"

    // MARK: - Prompt blocks（注入 AI system）

    static let globalPathLockRule = """
    # 全局路径锁定规则
    用户输入 → 识别领域 → 识别当前节点 → 生成候选项 → 用户选择 → 锁定 confirmedPath
    下一轮只能基于 confirmedPath 最后一个节点继续。
    禁止从全局案例库随机取候选。
    禁止使用其他领域的候选。
    禁止使用上一条案例残留候选。
    禁止跳到人生方向模板。
    禁止输出执行细节。
    """

    static let stateReadRule = """
    # 每轮生成前必须先检查状态
    必须读取：currentDomain、currentNode、confirmedPath、lastOptions、lastUserChoice、roundCount
    如果没有状态，不允许生成下一轮。
    """

    static let nextRoundGenerationRule = """
    # 下一轮生成规则
    下一轮候选只能来自：
    1. currentNode 的子节点
    2. confirmedPath 最后一个节点的合理细化
    3. 当前领域的兜底节点
    禁止来自：其他领域、其他案例、上一轮残留、通用人生方向模板。
    """

    static let pollutionDetectionRule = """
    # 全局污染检测
    生成候选后必须自检：
    1. 候选是否属于 currentDomain？
    2. 候选是否沿着 currentNode 继续？
    3. 候选是否比上一轮更具体？
    4. 是否出现其他领域词？
    5. 是否出现执行细节？
    6. 是否出现人生方向泛化模板？
    只要有一个不满足，必须重新生成。
    """

    static let globalFallbackRule = """
    # 全局兜底规则
    用户输入「不知道/不清楚/随便/都行/帮我选/以上都不是/不对/不是这个」时：
    不能跳人生方向。必须基于 currentNode 兜底。
    禁止输出空候选、A A/B B 占位符、执行动作候选。
    禁止输出系统操作菜单（我想重新描述目标/换一个同领域方向/返回上一步/进入自由输入）。
    应只问一个开放问题：请用一句话描述你最想获得的可验证结果是什么。
    详见 candidateLibraryFallbackPrompt。
    """

    /// 候选库兜底专用 Prompt（A A / 换方向无候选 / 以上都不是乱跳）
    static let candidateLibraryFallbackPrompt = """
    # RMP 结果澄清AI · 候选库兜底规则

    候选库只负责：根据 currentNode 生成更接近结果句的候选项。
    禁止：行动计划 · 执行步骤 · 验证目标 · 空占位符 · 与 currentNode 无关的候选

    ## 候选有效性（每条必须满足）
    1. 不是空值 2. 不是 A/B/C/D 占位符 3. 不是执行动作
    4. 不是时间/数量/周期 5. 与 currentNode 同领域
    6. 比 currentNode 更接近结果句 7. 选完后能合成新 currentNode

    ## 无效候选直接 FAIL
    A A / B B / C C / D D · 内容定位 · 稳定更新 · 背单词 · 刷题
    学习计划 · 行动方案 · 90天目标 · 补充时间 · 补充数量
    换一个同领域方向但不给具体方向

    ## 兜底触发（仅此五种）
    1. 用户选「以上都不是」 2. 候选库无法生成有效候选
    3. 输出审查器判定无效 4. 用户说不对/不喜欢/换一组 5. fallbackMode=true

    ## 兜底禁止输出系统操作菜单
    错误：A 我想重新描述目标 / B 换一个同领域方向 / C 返回上一步 / D 进入自由输入
    正确：请直接用一句话描述：你真正想要达成的具体结果是什么？

    ## 通用结果类型（无法精确生成时选最相关4个）
    收入 · 工作机会 · 客户用户 · 产品作品 · 身份进入 · 能力达成
    关系建立 · 关系修复 · 表达边界 · 身体状态 · 生活秩序 · 清晰方向

    ## 场景模板（均含 E 都不是，我自己说）
    赚钱：第一笔收入/副业收入/稳定月收入/适合赚钱方向
    职业：面试机会/目标Offer/进入行业/职业晋升
    自媒体：内容收入/个人品牌/内容获客/内容影响力
    创业：第一批客户/稳定收入/最小闭环/有人付费
    学习技能：可变现技能/工作机会/考试资格/独立完成项目
    关系：稳定亲密关系/长期伴侣/修复关系/表达真实需求
    情绪：表达需求/建立边界/减少拖延/稳定行动
    健康：改善体型/目标体重/提升体能/改善睡眠健康
    迷茫：确定赚钱/职业/学习技能/当前主线方向

    ## 「都不是，我自己说」后输出
    请直接用一句话描述：你真正想要达成的具体结果是什么？
    禁止：跳人生方向 · 系统操作菜单 · 进验证目标 · 空选项

    ## 输出格式
    candidateResults[A-D具体结果, E都不是我自己说] · candidateSource: specific|fallback
    validityCheck: noEmptyOptions · noExecutionActions · sameDomain · closerToResult

    最终原则：宁愿输出通用但有效的结果候选，也绝不能输出空/占位/执行动作候选。
    目标：保证用户永远有一组可继续澄清的有效选择。
    """

    static let globalConvergenceRule = """
    # 全局收敛规则
    最多3轮。只要最终结果已包含「对象 + 方向/结果 + 时间/范围/标准」，必须停止并进入验证目标。
    禁止继续追问到执行细节。
    """

    static let globalFailureRule = """
    # 全局失败判定（全部 FAIL）
    1. 自由职业路径出现英语考试候选
    2. 创业路径出现人生主线候选
    3. 考公路径出现恋爱/健康候选
    4. 用户说不知道就跳人生方向
    5. 选择 A/B/C/D 后没有沿该选项继续
    6. 输出学习计划/步骤/话术/预算/打卡/复盘
    7. 已经可以收敛却继续追问
    8. 未达到可验证结果就提前结束
    """

    static let outputRequirementRule = """
    # 输出要求
    每次输出前先内部判断：currentNode 是什么？用户刚选了什么？下一问是否沿该选择继续？
    如果不是，禁止输出，重新生成。
    """

    static let fullDialogueRulesPrompt =
        globalPathLockRule + "\n\n"
        + stateReadRule + "\n\n"
        + nextRoundGenerationRule + "\n\n"
        + pollutionDetectionRule + "\n\n"
        + globalFallbackRule + "\n\n"
        + candidateLibraryFallbackPrompt + "\n\n"
        + globalConvergenceRule + "\n\n"
        + globalFailureRule + "\n\n"
        + outputRequirementRule

    // MARK: - Standard fallback menu

    static let fallbackMenuOptions: [String] = [
        "我想重新描述目标",
        "换一个同领域方向",
        "返回上一步",
        "进入自由输入",
    ]

    static func buildFallbackReply(currentNode: String = "") -> String {
        ResultClarificationFallback.freeInputPrompt
    }

    // MARK: - Dialogue state

    struct DialogueState: Equatable {
        var currentDomain: String
        var currentNode: String
        var confirmedPath: [String]
        var lastOptions: [String]
        var lastUserChoice: String
        var roundCount: Int
        var initialWish: String

        init(
            currentDomain: String = "",
            currentNode: String = "",
            confirmedPath: [String] = [],
            lastOptions: [String] = [],
            lastUserChoice: String = "",
            roundCount: Int = 0,
            initialWish: String = ""
        ) {
            self.currentDomain = currentDomain
            self.currentNode = currentNode
            self.confirmedPath = confirmedPath
            self.lastOptions = lastOptions
            self.lastUserChoice = lastUserChoice
            self.roundCount = roundCount
            self.initialWish = initialWish
        }

        static func fromLocal(_ state: ResultClarificationLocalEngine.State, initialWish: String = "") -> DialogueState {
            DialogueState(
                currentDomain: state.currentCategory,
                currentNode: state.currentNode,
                confirmedPath: state.selectedPath,
                lastOptions: state.pendingOptions,
                lastUserChoice: state.lastUserChoice,
                roundCount: state.roundCount,
                initialWish: initialWish.isEmpty ? state.subtitle : initialWish
            )
        }

        static func fromSession(_ session: ResultClarificationStateMachine.SessionState, initialWish: String = "") -> DialogueState {
            DialogueState(
                currentDomain: session.domain,
                currentNode: session.currentNode,
                confirmedPath: session.path,
                lastOptions: session.lastOptions,
                lastUserChoice: session.lastUserChoice,
                roundCount: session.round,
                initialWish: initialWish
            )
        }

        var followUpContext: ResultClarificationNextStepMap.FollowUpContext {
            ResultClarificationNextStepMap.FollowUpContext(
                currentDomain: currentDomain,
                currentNode: currentNode,
                confirmedPath: confirmedPath,
                lastUserChoice: lastUserChoice,
                lastOptions: lastOptions,
                initialWish: initialWish,
                lastSelection: lastUserChoice
            )
        }
    }

    /// 多轮进行中是否具备继续生成下一问所需的状态
    static func hasRequiredState(_ state: DialogueState, activeFlow: Bool) -> Bool {
        guard activeFlow else { return true }
        let hasDomain = !state.currentDomain.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasNode = !state.currentNode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasPath = !state.confirmedPath.isEmpty
        let hasOptions = !state.lastOptions.isEmpty
        return hasDomain || hasNode || hasPath || hasOptions
    }

    static func hasRequiredState(
        from local: ResultClarificationLocalEngine.State,
        activeFlow: Bool,
        initialWish: String = ""
    ) -> Bool {
        hasRequiredState(DialogueState.fromLocal(local, initialWish: initialWish), activeFlow: activeFlow)
    }

    // MARK: - Pollution validation

    struct PollutionReport: Equatable {
        let isClean: Bool
        let failures: [String]
    }

    static func validateCandidates(
        _ options: [String],
        state: DialogueState,
        priorOptions: [String] = []
    ) -> PollutionReport {
        var failures: [String] = []
        let context = state.followUpContext
        let corpus = options.joined(separator: " ").lowercased()
        let path = context.pathCorpus

        if options.isEmpty {
            failures.append("候选项为空")
        }

        if !state.currentDomain.isEmpty {
            let resolvedDomain = ResultClarificationPrimaryDomainLibrary.resolveDomain(
                userInput: [state.initialWish, state.currentNode, state.lastUserChoice]
                    .joined(separator: " ")
            )
            let lockedDomain = (resolvedDomain.displayName == state.currentDomain
                || resolvedDomain.legacyEngineCategory == state.currentDomain)
                ? resolvedDomain
                : ResultClarificationPrimaryDomainLibrary.domains.first(where: {
                $0.displayName == state.currentDomain
                    || $0.legacyEngineCategory == state.currentDomain
            })
            if let locked = lockedDomain {
                for option in options where !ResultClarificationGoalSessionManager.belongsToDomain(
                    option,
                    domainId: locked.id
                ) {
                    failures.append("跨领域污染：\(option)")
                }
            } else {
                for option in options where crossDomainViolation(option: option, path: path, domain: state.currentDomain) {
                    failures.append("跨领域污染：\(option)")
                }
            }
        }

        if ResultClarificationNextStepMap.violatesDomain(options: options, context: context) {
            failures.append("路径领域不一致")
        }

        for option in options {
            if ResultClarificationNextStepMap.isPolluted(option, initialWish: state.initialWish) {
                failures.append("人生方向污染：\(option)")
            }
            if ResultClarificationGoalStructure.containsExecutionTerm(option) {
                failures.append("执行细节：\(option)")
            }
            if ResultClarificationNextStepMap.isLifeDirectionInput(option) {
                failures.append("人生方向模板：\(option)")
            }
        }

        if ResultClarificationConvergence.wouldAskExecutionDetail(options: options, reply: "") {
            failures.append("候选或回复含执行细节词")
        }

        if !priorOptions.isEmpty {
            let overlap = Set(options).intersection(Set(priorOptions))
            if overlap.count == options.count, options.count >= 2 {
                failures.append("与上一轮候选完全相同（残留）")
            }
        }

        if !state.lastUserChoice.isEmpty, !options.isEmpty {
            let allSameAsChoice = options.allSatisfy {
                $0.trimmingCharacters(in: .whitespacesAndNewlines)
                    == state.lastUserChoice.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            if allSameAsChoice {
                failures.append("候选未比上一轮更具体")
            }
        }

        if path.contains("考公") || path.contains("国考") || path.contains("省考") || path.contains("事业编") {
            let foreign = ["恋爱", "脱单", "结婚", "健康", "体检", "体重", "减肥", "血压"]
            if foreign.contains(where: { corpus.contains($0.lowercased()) }) {
                failures.append("考公路径出现恋爱/健康候选")
            }
        }

        return PollutionReport(isClean: failures.isEmpty, failures: failures)
    }

    /// 过滤候选；若全部被滤掉则返回 nil
    static func sanitizeCandidates(
        _ options: [String],
        state: DialogueState,
        priorOptions: [String] = []
    ) -> [String]? {
        let filtered = options.filter { option in
            validateCandidates([option], state: state, priorOptions: priorOptions).isClean
        }
        guard filtered.count >= 2 else { return nil }
        let report = validateCandidates(filtered, state: state, priorOptions: priorOptions)
        return report.isClean ? filtered : nil
    }

    /// 同领域方向（兜底 B）：来自领域追问树第一层，禁止案例库
    static func sameDomainDirections(domain: String, initialWish: String) -> [String] {
        let category = domain.trimmingCharacters(in: .whitespacesAndNewlines)
        let treeId = ResultClarificationDomainTree.resolveTreeId(
            engineCategory: category.isEmpty
                ? ResultClarificationClassifier.classify(userInput: initialWish).primaryCategory
                : category,
            userInput: initialWish
        )
        guard treeId != "life_direction" else { return [] }
        let options = ResultClarificationDomainTree.layer1Options(for: treeId)
        let state = DialogueState(currentDomain: category, initialWish: initialWish)
        return options.filter { option in
            validateCandidates([option], state: state).isClean
        }
    }

    static func isFallbackMenu(_ options: [String]) -> Bool {
        guard options.count == fallbackMenuOptions.count else { return false }
        return zip(options, fallbackMenuOptions).allSatisfy { actual, expected in
            actual.contains(expected.prefix(4)) || expected.contains(actual.prefix(4))
        }
    }

    static func shouldBlockLifeDirectionJump(
        message: String,
        activeFlow: Bool
    ) -> Bool {
        activeFlow && ResultClarificationFallback.isUncertainty(message)
    }

    /// A/B/C/D/E → 对应选项文案；E 固定进入自由输入兜底。
    static func resolveLetterSelection(message: String, options: [String]) -> String? {
        let normalized = message.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard let idx = ["A", "B", "C", "D", "E"].firstIndex(of: normalized) else { return nil }
        if normalized == "E" { return "以上都不是" }
        guard idx < options.count else { return nil }
        return options[idx]
    }

    static func optionsRepeatPrior(_ options: [String], prior: [String]) -> Bool {
        guard !options.isEmpty, !prior.isEmpty else { return false }
        return Set(options.prefix(4)) == Set(prior.prefix(4))
    }

    static func containsGenericLifeDirectionOptions(_ options: [String]) -> Bool {
        let generic = Set([
            "确定长期结果",
            "明确未来一年主线",
            "做出重要选择",
            "完成转型结果",
            "确定3个优先目标",
            "完成价值观排序",
            "确定职业结果",
            "确定生活结果",
            "确定关系结果",
            "完成阶段目标确认",
        ])
        let hits = options.prefix(4).filter { generic.contains($0.trimmingCharacters(in: .whitespacesAndNewlines)) }
        return hits.count >= 2
    }

    enum GoalConfirmChoice: Equatable {
        case affirm
        case adjust
    }

    /// 标准目标确认菜单（A 是 / B 调整）
    static func standardGoalConfirmMenu() -> [String] {
        ["是，这就是我的目标", "不是，我想调整"]
    }

    /// 「A 是 / B 调整」确认菜单（含 regenerateFromPipeline 生成的文案）
    static func isConfirmYesAdjustMenu(_ options: [String]) -> Bool {
        guard options.count == 2 else { return false }
        let normalized = options.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        let hasYes = normalized.contains {
            $0 == "是" || $0.contains("确认") || $0.contains("这就是我的目标")
        }
        let hasAdjust = normalized.contains {
            $0.contains("调整") || $0.contains("不是")
        }
        return hasYes && hasAdjust
    }

    /// 系统已展示目标确认 UI，等待用户选 A/B（含历史遗留：文案有确认但 pendingOptions 未写入）
    static func isAwaitingGoalConfirmation(
        stage: String,
        refinementStep: String,
        pendingOptions: [String]
    ) -> Bool {
        if isConfirmYesAdjustMenu(pendingOptions) { return true }
        if refinementStep == "awaiting_goal_confirm" { return true }
        if refinementStep == "converge.final", stage == "confirm" { return true }
        if refinementStep == "gap:result_selected",
           stage == "confirm",
           pendingOptions.isEmpty {
            return true
        }
        return false
    }

    /// 解析用户在目标确认轮的 A/B（或等价文案）选择
    static func resolveGoalConfirmChoice(
        message: String,
        pendingOptions: [String],
        refinementStep: String = ""
    ) -> GoalConfirmChoice? {
        let trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let lower = trimmed.lowercased()
        let letter = trimmed.uppercased()

        let legacyAwaiting = pendingOptions.isEmpty
            && (refinementStep == "gap:result_selected"
                || refinementStep == "awaiting_goal_confirm"
                || refinementStep == "converge.final")

        guard isConfirmYesAdjustMenu(pendingOptions) || legacyAwaiting else { return nil }

        if letter == "A" { return .affirm }
        if letter == "B" { return .adjust }

        if !pendingOptions.isEmpty {
            for (idx, option) in pendingOptions.enumerated() {
                let optLower = option.lowercased()
                if trimmed == option
                    || lower == optLower
                    || lower.contains(optLower)
                    || optLower.contains(lower) {
                    if optLower.contains("不是") || optLower.contains("调整") { return .adjust }
                    if optLower.contains("是") || optLower.contains("确认") || optLower.contains("这就是我的目标") {
                        return .affirm
                    }
                    return idx == 0 ? .affirm : .adjust
                }
            }
        }

        if lower.contains("不是") || lower.contains("我想调整") || lower == "调整" {
            return .adjust
        }
        if isAffirmativeYes(trimmed) { return .affirm }
        return nil
    }

    static func isAffirmativeYes(_ message: String) -> Bool {
        let m = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !m.isEmpty else { return false }
        if m == "是" || m.uppercased() == "A" { return true }
        let phrases = [
            "没问题", "就这个", "就是这个", "按你说的", "都可以", "尽快定",
            "是，这就是我的目标", "这就是我的目标", "好", "继续",
        ]
        if phrases.contains(where: { m.localizedCaseInsensitiveContains($0) }) { return true }
        return m == "确认" || (m.contains("确认") && !m.contains("不"))
    }

    // MARK: - Private

    private static func crossDomainViolation(option: String, path: String, domain: String) -> Bool {
        let lower = option.lowercased()
        let pathLower = path.lowercased()
        let domainLower = domain.lowercased()

        if pathLower.contains("自由职业") || domainLower.contains("自由职业") {
            let englishExam = ["英语四级", "英语六级", "雅思", "托福", "英语口语", "英语阅读", "英语考试", "英语写作"]
            if englishExam.contains(where: { lower.contains($0.lowercased()) }) { return true }
        }

        if pathLower.contains("创业") || domainLower.contains("创业") || domainLower.contains("事业") {
            if ResultClarificationNextStepMap.lifeDirectionPollutionTerms.contains(where: {
                lower.localizedCaseInsensitiveContains($0)
            }) { return true }
        }

        return false
    }
}
