//
//  ResultClarificationOutputReviewEngine.swift
//  mylifeos
//
//  输出审查器（V1 架构 · 第 6 层）：每轮输出前的本地硬门禁。
//  不合格 → 禁止输出，回退到流水线重新生成。
//

import Foundation

enum ResultClarificationOutputReviewEngine {

    enum CheckId: String, Codable, Equatable, CaseIterable {
        case errorTaxonomy = "error_taxonomy"
        case singleQuestion = "single_question"
        case addressesUncertainty = "addresses_uncertainty"
        case noExecutionLayer = "no_execution_layer"
        case noPrematureVerification = "no_premature_verification"
        case noDomainJump = "no_domain_jump"
        case stateMachineContinuity = "state_machine_continuity"
        case notMeansAsResult = "not_means_as_result"
        case notVisionAsResult = "not_vision_as_result"
        case componentNotAsRoute = "component_not_as_route"
        case routeNotAsComponent = "route_not_as_component"
        case noContinueAfterOutcome = "no_continue_after_outcome"
        case validCurrentNode = "valid_current_node"
        case noIllegalFallback = "no_illegal_fallback"
        case noAbstractTemplateLeakage = "no_abstract_template_leakage"
        case sessionIntegrity = "session_integrity"
    }

    struct Context: Equatable {
        let currentInput: String
        let uncertainty: ResultClarificationUncertaintyDiagnosisEngine.UncertaintyType
        let reply: String
        let question: String
        let options: [String]
        let canProceedToValidation: Bool
        let draftGoal: String
        let dialogueState: ResultClarificationGlobalRules.DialogueState
        let navigationNodeType: ResultClarificationDecisionModeEngine.NavigationNodeType
        let priorOptions: [String]
        let goalSession: ResultClarificationGoalSessionManager.GoalSession
    }

    struct CheckResult: Equatable {
        let id: CheckId
        let passed: Bool
        let reason: String
    }

    struct Report: Equatable {
        let passed: Bool
        let checks: [CheckResult]
        var failures: [String] { checks.filter { !$0.passed }.map(\.reason) }

        func jsonString() -> String {
            let payload: [String: Any] = [
                "passed": passed,
                "failures": failures,
                "checks": checks.map { [
                    "id": $0.id.rawValue,
                    "passed": $0.passed,
                    "reason": $0.reason,
                ] },
            ]
            guard JSONSerialization.isValidJSONObject(payload),
                  let data = try? JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys]),
                  let text = String(data: data, encoding: .utf8)
            else { return "" }
            return text
        }
    }

    /// AI 输出拦截器系统提示词（与本地 `review` 对齐）
    static let outputReviewPrompt = """
    # RMP 结果澄清AI · 输出拦截器

    你是 RMP 结果澄清AI的输出拦截器。
    唯一任务：在最终内容展示给用户之前，判断这次输出是否必须拦截。
    禁止：生成问题 · 生成候选 · 判断目标

    ## 一、必须拦截的错误（任意一条即拦截）

    1. 空候选：A A/B B/C C/D D、选项为空/重复/无意义
       → regenerateFrom: ResultCandidateLibrary
       → 重新生成4个与currentNode相关、非执行层、非空占位符的结果候选

    2. 进入执行层：内容定位·稳定更新·背单词·刷题·学习计划·打卡·复盘·获客步骤·行动方案
       → regenerateFrom: GoalNavigationEngine
       → 不要生成执行动作，重新围绕用户想获得的结果生成候选

    3. 过早验证：成功/有底气/做自媒体/学英语 → 补充时间·数量·90天目标·验证标准
       → regenerateFrom: ConvergenceChecker

    4. 愿景当结果：成功·优秀·有底气·证明自己·改变命运 → 结果澄清完成

    5. 手段当结果：做自媒体·学英语·健身·考证 → 这就是你的目标

    6. 跳领域：做自媒体→收入 → 下一轮问考公/英语/恋爱/健康

    7. 状态机丢路径：confirmedPath已有路径，正常选择后却输出重新描述/换方向/返回上一步
       → regenerateFrom: StateMachine
       → 根据confirmedPath重新合成currentNode，再沿currentNode继续

    8. 组成项当路线：成为健身教练 → 资格证/训练能力/带课经验/客户案例四选一

    9. 路线当组成：考公 → 国考/省考/事业编/选调生全部打勾确认

    ## 二、允许通过
    一个清晰问题 · 4个有效候选+E以上都不是 · 结果澄清完成+合格结果句 · partial_result兜底

    ## 三、通过标准（同时满足）
    只问一个问题 · 只解决一个缺口 · 候选项有效 · 无执行动作 · 无跳领域
    沿currentNode继续 · 无过早验证 · 无愿景/手段/动作当结果

    ## 四、输出格式
    {
      "allowOutput": true/false,
      "blocked": true/false,
      "blockReason": "",
      "blockType": "",
      "regenerateFrom": "",
      "regenerationInstruction": ""
    }

    blockType: EmptyCandidates · EnteredActionLayer · PrematureVerification · VisionAsResult
    · MeansAsResult · DomainJump · StateMachineBreak · ComponentAsRoute · RouteAsComponent
    · MultipleQuestions · GapMismatch · ContinueAfterOutcome

    ## 五、最终原则
    宁愿拦截一次重新生成，也不要把错误问题展示给用户。
    输出拦截器是最后一道门。不合格内容，一律不准进入界面。
    """

    // MARK: - Public

    static func review(_ context: Context) -> Report {
        let checks: [CheckResult] = [
            checkErrorTaxonomy(context),
            checkValidCurrentNode(context),
            checkNoIllegalFallback(context),
            checkNoAbstractTemplateLeakage(context),
            checkSingleQuestion(context),
            checkAddressesUncertainty(context),
            checkNoExecutionLayer(context),
            checkNoPrematureVerification(context),
            checkNoDomainJump(context),
            checkStateMachineContinuity(context),
            checkNotMeansAsResult(context),
            checkNotVisionAsResult(context),
            checkComponentNotAsRoute(context),
            checkRouteNotAsComponent(context),
            checkNoContinueAfterOutcome(context),
            checkSessionIntegrity(context),
        ]
        return Report(passed: checks.allSatisfy(\.passed), checks: checks)
    }

    static func quickAudit(
        currentInput: String,
        reply: String,
        options: [String],
        canProceedToValidation: Bool,
        draftGoal: String,
        localState: ResultClarificationLocalEngine.State,
        initialWish: String,
        priorPendingOptions: [String] = []
    ) -> Report {
        let ctx = Context(
            currentInput: currentInput.trimmingCharacters(in: .whitespacesAndNewlines),
            uncertainty: .outcomeReady,
            reply: reply,
            question: reply,
            options: options,
            canProceedToValidation: canProceedToValidation,
            draftGoal: draftGoal,
            dialogueState: ResultClarificationGlobalRules.DialogueState.fromLocal(
                localState,
                initialWish: initialWish
            ),
            navigationNodeType: .outcome,
            priorOptions: priorPendingOptions,
            goalSession: ResultClarificationGoalSessionManager.syncFromLocalState(localState)
        )
        return review(ctx)
    }

    static func context(
        userMessage: String,
        pipeline: ResultClarificationTurnPlanner.TurnPlan,
        reply: String,
        options: [String],
        canProceedToValidation: Bool,
        draftGoal: String,
        localState: ResultClarificationLocalEngine.State,
        initialWish: String,
        priorPendingOptions: [String] = []
    ) -> Context {
        Context(
            currentInput: userMessage.trimmingCharacters(in: .whitespacesAndNewlines),
            uncertainty: pipeline.diagnosis.uncertainty,
            reply: reply,
            question: pipeline.navigation.question,
            options: options,
            canProceedToValidation: canProceedToValidation,
            draftGoal: draftGoal,
            dialogueState: ResultClarificationGlobalRules.DialogueState.fromLocal(
                localState,
                initialWish: initialWish
            ),
            navigationNodeType: pipeline.navigation.nodeType,
            priorOptions: priorPendingOptions,
            goalSession: ResultClarificationGoalSessionManager.syncFromLocalState(localState)
        )
    }

    private static func checkSessionIntegrity(_ ctx: Context) -> CheckResult {
        if ctx.goalSession.pendingSwitch != nil {
            return pass(.sessionIntegrity, "等待目标切换确认")
        }
        let audit = ResultClarificationGoalSessionManager.auditSession(
            question: ctx.reply,
            options: ctx.options,
            session: ctx.goalSession,
            currentNode: ctx.dialogueState.currentNode
        )
        if audit.isClean {
            return pass(.sessionIntegrity, "Goal Session 一致")
        }
        return fail(.sessionIntegrity, audit.failures.joined(separator: "；"))
    }

    // MARK: - Checks

    private static func checkErrorTaxonomy(_ ctx: Context) -> CheckResult {
        let failures = errorTaxonomyFailures(ctx)
        if failures.isEmpty {
            return pass(.errorTaxonomy, "错误类型快速审查通过")
        }
        return fail(.errorTaxonomy, failures.joined(separator: "；"))
    }

    private static func checkValidCurrentNode(_ ctx: Context) -> CheckResult {
        if ctx.canProceedToValidation {
            return pass(.validCurrentNode, "已收敛，跳过 currentNode 检查")
        }
        let node = ctx.dialogueState.currentNode.trimmingCharacters(in: .whitespacesAndNewlines)
        let hasActivePath = !ctx.dialogueState.confirmedPath.isEmpty
            || !ctx.dialogueState.lastUserChoice.isEmpty
        if hasActivePath, node.isEmpty, !ctx.options.isEmpty {
            return fail(.validCurrentNode, "未知 currentNode：多轮进行中节点为空")
        }
        if node.contains("获得实现") || node.contains("实现某个具体目标") && node.hasPrefix("获得") {
            return fail(.validCurrentNode, "currentNode 是病句：\(node)")
        }
        if isPlaceholderOption(node) {
            return fail(.validCurrentNode, "currentNode 仍是占位符：\(node)")
        }
        if isMetaConfirmationTemplate(node) {
            return fail(.validCurrentNode, "currentNode 是确认类模板，不是用户结果：\(node)")
        }
        return pass(.validCurrentNode, "currentNode 有效")
    }

    private static func checkNoIllegalFallback(_ ctx: Context) -> CheckResult {
        guard ResultClarificationGlobalRules.isFallbackMenu(ctx.options) else {
            return pass(.noIllegalFallback, "非兜底菜单")
        }
        let choice = ctx.currentInput.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let lastChoice = ctx.dialogueState.lastUserChoice.trimmingCharacters(in: .whitespacesAndNewlines)
        let allowed = ["E", "以上都不是", "不对", "不是", "不喜欢", "换一组"]
        if ["A", "B", "C", "D"].contains(choice)
            || ["A", "B", "C", "D"].contains(lastChoice.uppercased()) {
            return fail(.noIllegalFallback, "正常 A-D 选择后禁止进入兜底菜单")
        }
        if allowed.contains(where: { choice.localizedCaseInsensitiveContains($0) || lastChoice.localizedCaseInsensitiveContains($0) }) {
            return pass(.noIllegalFallback, "用户主动触发兜底")
        }
        return fail(.noIllegalFallback, "非法兜底菜单")
    }

    private static func isPlaceholderOption(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let placeholders = ["A", "B", "C", "D", "赚钱", "做成事业", "实现某个具体目标"]
        return placeholders.contains(trimmed)
    }

    private static func checkNoAbstractTemplateLeakage(_ ctx: Context) -> CheckResult {
        guard !ctx.options.isEmpty else {
            return pass(.noAbstractTemplateLeakage, "无候选项，跳过抽象模板检查")
        }
        guard isConcreteDomainContext(ctx) else {
            return pass(.noAbstractTemplateLeakage, "非具体领域上下文，允许抽象方向候选")
        }

        let corpus = ([ctx.reply] + ctx.options).joined(separator: "\n")
        let banned = abstractTemplatePhrases().filter { corpus.localizedCaseInsensitiveContains($0) }
        if !banned.isEmpty || ResultClarificationGlobalRules.containsGenericLifeDirectionOptions(ctx.options) {
            return fail(
                .noAbstractTemplateLeakage,
                "具体目标禁止输出抽象模板：\(banned.joined(separator: "、"))"
            )
        }
        if ctx.reply.localizedCaseInsensitiveContains("你更接近以下哪个结果") {
            return fail(.noAbstractTemplateLeakage, "具体目标禁止使用通用抽象提问模板")
        }
        return pass(.noAbstractTemplateLeakage, "未出现抽象模板污染")
    }

    private static func checkSingleQuestion(_ ctx: Context) -> CheckResult {
        let lead = questionLead(from: ctx.reply, options: ctx.options)
        let questionMarks = lead.filter { $0 == "?" || $0 == "？" }.count
        if questionMarks > 1 {
            return fail(.singleQuestion, "同轮出现多个问题（\(questionMarks) 个问号）")
        }

        let compoundMarkers = ["另外", "同时", "顺便", "其次", "第一", "第二", "以及"]
        let hit = compoundMarkers.filter { lead.localizedCaseInsensitiveContains($0) }
        if hit.count >= 2 {
            return fail(.singleQuestion, "同轮复合追问：\(hit.joined(separator: "、"))")
        }

        let multiTopicMarkers = [
            ("时间", "数量"), ("周期", "范围"), ("计划", "预算"), ("方向", "时间"),
        ]
        for (a, b) in multiTopicMarkers where lead.contains(a) && lead.contains(b) {
            return fail(.singleQuestion, "同轮混合追问：\(a) + \(b)")
        }

        return pass(.singleQuestion, "只问一个关键问题")
    }

    private static func checkAddressesUncertainty(_ ctx: Context) -> CheckResult {
        let candidate = stoppingCandidate(from: ctx)
        if ctx.canProceedToValidation,
           GoalClarificationStopGate.passesResultSentenceGate(currentNode: candidate) {
            return pass(.addressesUncertainty, "currentNode 已是结果句，当前缺口已解决")
        }
        if ctx.uncertainty == .outcomeReady {
            if ctx.canProceedToValidation {
                return pass(.addressesUncertainty, "已是结果句，允许收敛")
            }
            if GoalClarificationStopGate.isPrematureVerificationPrompt(options: ctx.options, reply: ctx.reply) {
                return fail(.addressesUncertainty, "OutcomeReady 但未收敛，禁止验证/量化 Prompt")
            }
            let candidate = stoppingCandidate(from: ctx)
            if GoalClarificationStopGate.passesResultSentenceGate(currentNode: candidate)
                || ResultClarificationGlobalRules.isFallbackMenu(ctx.options)
                || isOutcomeConfirmOption(ctx.options.first ?? "")
                || !ctx.options.isEmpty {
                return pass(.addressesUncertainty, "OutcomeReady，允许结果确认/继续澄清")
            }
            return fail(.addressesUncertainty, "结构层 OutcomeReady 但未通过收敛链")
        }

        let expected = expectedNodeTypes(for: ctx.uncertainty)
        if expected.contains(ctx.navigationNodeType) {
            return pass(.addressesUncertainty, "导航节点 \(ctx.navigationNodeType.rawValue) 对齐 \(ctx.uncertainty.rawValue)")
        }

        if !ctx.options.isEmpty,
           !GoalClarificationStopGate.isPrematureVerificationPrompt(options: ctx.options, reply: ctx.reply) {
            return pass(.addressesUncertainty, "本地输出已补位，允许继续")
        }

        return fail(
            .addressesUncertainty,
            "未对齐当前不确定性 \(ctx.uncertainty.rawValue)，导航为 \(ctx.navigationNodeType.rawValue)"
        )
    }

    private static func checkNoExecutionLayer(_ ctx: Context) -> CheckResult {
        if ctx.options.contains(where: isOutcomeConfirmOption) {
            return pass(.noExecutionLayer, "组成确认轮，允许目标标签引用用户表述")
        }
        let optionCorpus = ctx.options.joined(separator: " ")
        if ResultClarificationConvergence.wouldAskExecutionDetail(options: ctx.options, reply: "") {
            return fail(.noExecutionLayer, "输出含执行层细节")
        }
        for option in ctx.options where ResultClarificationGoalStructure.containsExecutionTerm(option) {
            return fail(.noExecutionLayer, "候选项含执行细节：\(option)")
        }
        let executionMarkers = ResultClarificationProgressRuleEngine.executionForbiddenInProgress + [
            "行动计划", "学习计划", "时间安排", "预算", "打卡", "复盘", "执行清单", "获客步骤",
        ]
        if executionMarkers.contains(where: { optionCorpus.localizedCaseInsensitiveContains($0) }) {
            return fail(.noExecutionLayer, "输出含禁止的执行/计划词")
        }
        let replyPlanningMarkers = [
            "怎么做", "行动计划", "制定学习计划", "安排学习计划",
            "时间安排", "预算安排", "制定预算", "执行清单", "获客步骤",
        ]
        if replyPlanningMarkers.contains(where: { ctx.reply.localizedCaseInsensitiveContains($0) }) {
            return fail(.noExecutionLayer, "问题进入执行或计划层")
        }
        return pass(.noExecutionLayer, "未进入执行层")
    }

    private static func checkNoPrematureVerification(_ ctx: Context) -> CheckResult {
        let candidate = stoppingCandidate(from: ctx)
        if ctx.canProceedToValidation,
           GoalClarificationStopGate.passesResultSentenceGate(currentNode: candidate) {
            return pass(.noPrematureVerification, "结果句已过收敛器，允许进入验证目标")
        }
        if GoalClarificationStopGate.isPrematureVerificationPrompt(options: ctx.options, reply: ctx.reply) {
            return fail(.noPrematureVerification, "过早验证/量化 Prompt")
        }
        if !ctx.canProceedToValidation,
           ctx.reply.localizedCaseInsensitiveContains("结果澄清完成") {
            return fail(.noPrematureVerification, "未过门槛却输出结果澄清完成")
        }
        return pass(.noPrematureVerification, "未过早进入验证目标")
    }

    private static func checkNoDomainJump(_ ctx: Context) -> CheckResult {
        guard !ctx.options.isEmpty else {
            return pass(.noDomainJump, "无候选项，跳过领域检查")
        }
        let report = ResultClarificationGlobalRules.validateCandidates(
            ctx.options,
            state: ctx.dialogueState,
            priorOptions: ctx.priorOptions
        )
        if report.isClean {
            return pass(.noDomainJump, "候选未跨领域污染")
        }
        return fail(.noDomainJump, report.failures.joined(separator: "；"))
    }

    private static func checkStateMachineContinuity(_ ctx: Context) -> CheckResult {
        let state = ctx.dialogueState
        if ctx.canProceedToValidation,
           GoalClarificationStopGate.passesResultSentenceGate(currentNode: state.currentNode) {
            return pass(.stateMachineContinuity, "已沿 confirmedPath 合成结果句并收敛")
        }
        let activeFlow = ResultClarificationRefinement.hasActiveFlow(
            stage: state.roundCount > 0 ? "clarify" : "",
            pendingOptions: state.lastOptions,
            selectedPath: state.confirmedPath
        )
        if !activeFlow || state.lastUserChoice.isEmpty {
            return pass(.stateMachineContinuity, "无活跃路径，跳过连续性检查")
        }

        if !ResultClarificationGlobalRules.hasRequiredState(state, activeFlow: true) {
            return fail(.stateMachineContinuity, "多轮进行中缺少状态机字段")
        }

        let currentNode = state.currentNode.trimmingCharacters(in: .whitespacesAndNewlines)
        let pathTail = state.confirmedPath.last?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let anchor = currentNode.isEmpty ? pathTail : currentNode
        if !anchor.isEmpty {
            let optionCorpus = ctx.options.joined(separator: " ")
            let replyCorpus = ctx.reply
            let relates = optionCorpus.contains(anchor)
                || replyCorpus.contains(anchor)
                || ctx.question.contains(anchor)
                || sharesDomainToken(path: anchor, options: ctx.options)
            if !relates, !ResultClarificationGlobalRules.isFallbackMenu(ctx.options) {
                return fail(.stateMachineContinuity, "未沿 currentNode「\(anchor)」继续")
            }
        }

        return pass(.stateMachineContinuity, "可沿状态机路径继续")
    }

    private static func checkNotMeansAsResult(_ ctx: Context) -> CheckResult {
        let candidate = stoppingCandidate(from: ctx)
        guard !candidate.isEmpty else {
            return pass(.notMeansAsResult, "尚无停止候选")
        }
        let verdict = GoalClarificationStopGate.evaluate(currentNode: candidate)
        if ctx.canProceedToValidation {
            if verdict.layer == .means || verdict.layer == .execution || verdict.layer == .direction {
                return fail(.notMeansAsResult, verdict.reason)
            }
            if !verdict.isFinalResult {
                return fail(.notMeansAsResult, "停止点未过结果句门槛：\(verdict.reason)")
            }
        }
        return pass(.notMeansAsResult, "未把手段当结果")
    }

    private static func checkNotVisionAsResult(_ ctx: Context) -> CheckResult {
        let candidate = stoppingCandidate(from: ctx)
        guard !candidate.isEmpty else {
            return pass(.notVisionAsResult, "尚无停止候选")
        }
        let verdict = GoalClarificationStopGate.evaluate(currentNode: candidate)
        if ctx.canProceedToValidation {
            if !verdict.isFinalResult {
                return fail(.notVisionAsResult, "停止点未过结果句门槛：\(verdict.reason)")
            }
            return pass(.notVisionAsResult, "停止点已过结果句门槛")
        }
        if verdict.layer == .vision || verdict.layer == .direction {
            if GoalClarificationStopGate.passesResultSentenceGate(currentNode: candidate) {
                return pass(.notVisionAsResult, "表面像愿景/方向，但已过结果句门槛")
            }
        }
        return pass(.notVisionAsResult, "未把愿景/方向当停止点")
    }

    private static func checkComponentNotAsRoute(_ ctx: Context) -> CheckResult {
        let anchor = componentAnchorText(from: ctx)
        guard ResultClarificationProgressRuleEngine.isComponentTarget(anchor) else {
            return pass(.componentNotAsRoute, "非组成目标，跳过")
        }
        let options = ctx.options.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        if options.contains(where: isComponentConfirmOption) {
            return pass(.componentNotAsRoute, "组成确认格式正确（是/调整）")
        }
        let componentMarkers = [
            "证书", "训练能力", "带课经验", "客户案例",
            "法律职业资格", "执业经验", "专业领域",
            "咨询师证书", "督导经验", "个案经验", "执业渠道",
            "选址与证照", "产品与定价", "运营现金流", "稳定客源",
            "注册与合规", "产品或服务", "获客与收入", "团队与运营",
        ]
        let hits = options.filter { option in
            componentMarkers.contains(where: { option.localizedCaseInsensitiveContains($0) })
        }
        if hits.count >= 2 {
            return fail(
                .componentNotAsRoute,
                "组成目标却让用户在多组成项中四选一：\(hits.joined(separator: "、"))"
            )
        }
        return pass(.componentNotAsRoute, "未把组成项当互斥路线")
    }

    private static func checkRouteNotAsComponent(_ ctx: Context) -> CheckResult {
        let anchor = ctx.currentInput
        guard ResultClarificationProgressRuleEngine.splitAnchorKey(from: anchor) != nil else {
            return pass(.routeNotAsComponent, "非路线分流锚点，跳过")
        }
        let routeMarkers = [
            "国考", "省考", "事业编", "选调生",
            "电商", "自媒体", "咨询服务", "实体店",
        ]
        let hits = ctx.options.filter { option in
            routeMarkers.contains(where: { option.localizedCaseInsensitiveContains($0) })
        }
        let reply = ctx.reply
        if hits.count >= 2,
           reply.contains("✓") || reply.localizedCaseInsensitiveContains("全部") || reply.localizedCaseInsensitiveContains("都包含") {
            return fail(.routeNotAsComponent, "路线分流却让用户全部打勾确认")
        }
        if hits.count >= 2, ctx.options.contains(where: isComponentConfirmOption) {
            return fail(.routeNotAsComponent, "路线分流误用组成确认格式")
        }
        return pass(.routeNotAsComponent, "未把路线当组成项")
    }

    private static func checkNoContinueAfterOutcome(_ ctx: Context) -> CheckResult {
        let node = ctx.dialogueState.currentNode.trimmingCharacters(in: .whitespacesAndNewlines)
        let candidate = node.isEmpty ? stoppingCandidate(from: ctx) : node
        let convergence = ResultClarificationConvergence.evaluateConvergence(
            currentNode: candidate,
            roundCount: ctx.dialogueState.roundCount
        )
        let mustStop = convergence.status == .converged || convergence.status == .partialResult
        guard mustStop else {
            return pass(.noContinueAfterOutcome, "currentNode 尚未达到终点，允许继续追问")
        }
        guard !ctx.options.isEmpty else {
            return pass(.noContinueAfterOutcome, "已到终点且无候选项")
        }
        let confirmOnly = ctx.options.allSatisfy(isOutcomeConfirmOption)
        if !confirmOnly {
            let label = convergence.status == .partialResult ? "partial_result" : "结果句"
            return fail(.noContinueAfterOutcome, "\(label) 后仍继续追问")
        }
        return pass(.noContinueAfterOutcome, "收敛后仅保留确认项")
    }

    // MARK: - Helpers

    private static func componentAnchorText(from ctx: Context) -> String {
        let candidates = [
            ctx.currentInput,
            ctx.dialogueState.initialWish,
            ctx.dialogueState.currentNode,
        ]
        for candidate in candidates {
            let trimmed = candidate.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty, ResultClarificationProgressRuleEngine.isComponentTarget(trimmed) {
                return trimmed
            }
        }
        return ctx.currentInput
    }

    private static func errorTaxonomyFailures(_ ctx: Context) -> [String] {
        var failures: [String] = []
        let options = ctx.options.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        let optionCorpus = options.joined(separator: " ")
        let inputCorpus = [ctx.currentInput, ctx.dialogueState.initialWish, ctx.dialogueState.currentNode, ctx.draftGoal]
            .joined(separator: " ")
            .lowercased()

        if isConcreteDomainContext(ctx) {
            let abstractHits = abstractTemplatePhrases().filter {
                optionCorpus.localizedCaseInsensitiveContains($0) || ctx.reply.localizedCaseInsensitiveContains($0)
            }
            if !abstractHits.isEmpty {
                failures.append("AbstractTemplateLeakage: 具体目标混入抽象模板：\(abstractHits.joined(separator: "、"))")
            }
            if ResultClarificationGlobalRules.containsGenericLifeDirectionOptions(options) {
                failures.append("AbstractTemplateLeakage: 具体目标混入人生方向通用候选")
            }
            if ctx.reply.localizedCaseInsensitiveContains("你更接近以下哪个结果") {
                failures.append("AbstractTemplateLeakage: 具体目标使用通用抽象提问模板")
            }
        }

        if options.isEmpty, !ctx.canProceedToValidation {
            failures.append("InvalidOrDuplicateCandidates: 候选为空")
        }

        let normalizedOptions = options.filter { !$0.isEmpty }
        if normalizedOptions.count != Set(normalizedOptions).count {
            failures.append("InvalidOrDuplicateCandidates: 候选重复")
        }
        let placeholderSet = Set(["A", "B", "C", "D", "A A", "B B", "C C", "D D", "获得能力", "获得认可", "获得机会", "实现目标", "变好"])
        if normalizedOptions.contains(where: { placeholderSet.contains($0) }) {
            failures.append("InvalidOrDuplicateCandidates: 候选占位或抽象无效")
        }
        let metaTemplateHits = normalizedOptions.filter(isMetaConfirmationTemplate)
        if !metaTemplateHits.isEmpty || isMetaConfirmationTemplate(ctx.dialogueState.currentNode) {
            let nodeHit = isMetaConfirmationTemplate(ctx.dialogueState.currentNode)
                ? [ctx.dialogueState.currentNode]
                : []
            failures.append("MetaConfirmationTemplate: 候选/currentNode 仍是确认类模板：\((metaTemplateHits + nodeHit).joined(separator: "、"))")
        }
        if !ctx.priorOptions.isEmpty,
           Set(normalizedOptions.prefix(4)) == Set(ctx.priorOptions.prefix(4)) {
            failures.append("StateNotAdvancing: 重复上一组选项")
        }

        if isEnglishExamContext(inputCorpus) {
            let leakageTerms = ["竞赛奖项", "理想学校", "作品集", "论文", "导师认可"]
            if leakageTerms.contains(where: { optionCorpus.localizedCaseInsensitiveContains($0) }) {
                failures.append("CandidateLibraryLeakage: 英语六级/学英语串到升学论文作品集候选")
            }
            let expectedTerms = ["六级", "四级", "425", "550", "证书", "英语"]
            if !options.isEmpty,
               !options.contains(where: { option in
                   expectedTerms.contains { option.localizedCaseInsensitiveContains($0) }
               }) {
                failures.append("DomainMisclassification: 英语考试未进入考试认证结果库")
            }
        }

        if !ctx.dialogueState.currentDomain.isEmpty,
           !options.isEmpty {
            let report = ResultClarificationGlobalRules.validateCandidates(
                options,
                state: ctx.dialogueState,
                priorOptions: ctx.priorOptions
            )
            if !report.isClean {
                failures.append("DomainLockFailure: \(report.failures.joined(separator: "、"))")
            }
        }

        let candidate = stoppingCandidate(from: ctx)
        if ctx.canProceedToValidation {
            if ResultClarificationPrimaryDomainLibrary.isForbiddenNonResult(candidate) {
                let label = ResultClarificationPrimaryDomainLibrary.classifyIntent(candidate) == .method
                    ? "MeansAsResult"
                    : "VisionAsResult"
                failures.append("\(label): 非 RESULT 过早收敛：\(candidate)")
            }
            if !GoalClarificationStopGate.passesResultSentenceGate(currentNode: candidate) {
                failures.append("PrematureResultConfirmation: 确认项未达到合格结果句：\(candidate)")
            }
        }

        if !ctx.canProceedToValidation,
           ctx.reply.localizedCaseInsensitiveContains("我理解你的目标结果是") {
            failures.append("PrematureResultConfirmation: 未达标结果进入确认文案")
        }
        if ctx.canProceedToValidation,
           !ctx.reply.localizedCaseInsensitiveContains("验证目标AI") {
            failures.append("ConfirmDidNotAdvance: 结果确认后未跳转验证目标")
        }

        if ctx.dialogueState.currentNode.contains("获得实现")
            || ctx.dialogueState.currentNode.contains("获得达到") {
            failures.append("MalformedCurrentNode: currentNode 病句拼接")
        }

        return failures
    }

    private static func isEnglishExamContext(_ text: String) -> Bool {
        ["英语六级", "英语四级", "学英语", "六级", "四级", "cet6", "cet-6", "cet4", "cet-4"]
            .contains { text.localizedCaseInsensitiveContains($0) }
    }

    private static func abstractTemplatePhrases() -> [String] {
        [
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
            "实现长期梦想",
            "获得公开演讲机会",
            "完成个人突破结果",
        ]
    }

    private static func isMetaConfirmationTemplate(_ text: String) -> Bool {
        let lower = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !lower.isEmpty else { return false }
        if lower.contains("方向确认结果") { return true }
        if lower.contains("目标结果是否") { return true }
        if lower.contains("确认目标") && lower.contains("结果") { return true }
        if lower.contains("确认") && lower.contains("结果") {
            let allowed = ["确认恋爱关系", "确认关系", "确认录用", "确认offer"]
            return !allowed.contains { lower.contains($0.lowercased()) }
        }
        return false
    }

    private static func isConcreteDomainContext(_ ctx: Context) -> Bool {
        let domainId = ctx.goalSession.currentDomainId.trimmingCharacters(in: .whitespacesAndNewlines)
        if isConcreteDomainId(domainId) { return true }

        let corpus = [
            ctx.currentInput,
            ctx.dialogueState.initialWish,
            ctx.dialogueState.currentNode,
            ctx.draftGoal,
        ].joined(separator: " ")
        let resolved = ResultClarificationPrimaryDomainLibrary.resolveDomain(userInput: corpus)
        return isConcreteDomainId(resolved.id)
    }

    private static func isConcreteDomainId(_ domainId: String) -> Bool {
        !domainId.isEmpty
            && domainId != "life_direction"
            && domainId != "dream_achievement"
    }

    private static func isComponentConfirmOption(_ option: String) -> Bool {
        let trimmed = option.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed == "是"
            || trimmed.hasPrefix("是 ")
            || trimmed.hasPrefix("A 是")
            || trimmed.localizedCaseInsensitiveContains("调整")
    }

    private static func isOutcomeConfirmOption(_ option: String) -> Bool {
        let trimmed = option.trimmingCharacters(in: .whitespacesAndNewlines)
        return isComponentConfirmOption(trimmed)
            || trimmed.localizedCaseInsensitiveContains("确认")
            || trimmed.localizedCaseInsensitiveContains("进入验证")
    }

    private static func expectedNodeTypes(
        for uncertainty: ResultClarificationUncertaintyDiagnosisEngine.UncertaintyType
    ) -> Set<ResultClarificationDecisionModeEngine.NavigationNodeType> {
        switch uncertainty {
        case .definition: return [.vision]
        case .purpose: return [.method]
        case .route: return [.direction]
        case .identity: return [.identity]
        case .state: return [.emotion]
        case .problem: return [.problem]
        case .outcomeReady: return [.outcome]
        }
    }

    private static func stoppingCandidate(from ctx: Context) -> String {
        if !ctx.draftGoal.isEmpty { return ctx.draftGoal }
        if ctx.canProceedToValidation { return ctx.currentInput }
        return ""
    }

    private static func questionLead(from reply: String, options: [String]) -> String {
        var lead = reply.trimmingCharacters(in: .whitespacesAndNewlines)
        if options.isEmpty { return lead }
        for option in options {
            let trimmed = option.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            if let range = lead.range(of: trimmed) {
                lead = String(lead[..<range.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        return lead
    }

    private static func sharesDomainToken(path: String, options: [String]) -> Bool {
        var tokens = path
            .replacingOccurrences(of: "总类", with: "")
            .split(whereSeparator: { $0.isWhitespace || $0 == "→" })
            .map(String.init)
            .filter { $0.count >= 2 }
        let semanticTokens = [
            "收入", "存款", "资产", "自媒体", "英语", "工作", "机会",
            "事业", "产品", "项目", "客户", "职业", "关系", "健康",
            "考试", "录取", "用户", "自由职业", "接单", "变美", "形象",
            "减脂", "塑形", "体态", "皮肤", "穿搭", "发型", "妆容",
        ]
        tokens.append(contentsOf: semanticTokens.filter { path.contains($0) })
        guard !tokens.isEmpty else { return false }
        let corpus = options.joined(separator: " ")
        if (path.contains("减脂") || path.contains("塑形") || path.contains("体态")),
           ["减重", "体脂", "腰围", "公斤", "斤", "塑形"].contains(where: { corpus.contains($0) }) {
            return true
        }
        return tokens.contains { corpus.contains($0) }
    }

    private static func pass(_ id: CheckId, _ reason: String) -> CheckResult {
        CheckResult(id: id, passed: true, reason: reason)
    }

    private static func fail(_ id: CheckId, _ reason: String) -> CheckResult {
        CheckResult(id: id, passed: false, reason: reason)
    }
}
