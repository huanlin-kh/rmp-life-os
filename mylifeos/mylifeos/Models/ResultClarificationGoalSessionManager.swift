//
//  ResultClarificationGoalSessionManager.swift
//  mylifeos
//
//  Goal Session Manager：一个会话 · 一个目标 · 一个领域 · 一个结果。
//  负责领域锁定、目标切换检测、上下文重置、候选/会话审计、收敛前置检查。
//

import Foundation

enum ResultClarificationGoalSessionManager {

    // MARK: - Goal Session

    enum Status: String, Equatable, Codable {
        case exploring
        case confirming
        case verified
    }

    struct GoalIdentity: Equatable, Codable {
        var goalId: String
        var normalizedGoal: String
        var domain: String
    }

    struct GoalSession: Equatable, Codable {
        var goalId: String = ""
        var currentGoal: String = ""
        var currentDomainId: String = ""
        var currentDomain: String = ""
        var currentResult: String?
        var currentStage: String = ""
        var status: Status = .exploring
        var createdAt: TimeInterval = 0
        var updatedAt: TimeInterval = 0
        var pendingSwitch: PendingSwitch?
        var goalIdentity: GoalIdentity?

        var isDomainLocked: Bool {
            !currentDomainId.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    struct PendingSwitch: Equatable, Codable {
        var newInput: String
        var newDomainId: String
        var newDomainDisplay: String
        var preserved: PreservedSnapshot
        /// 切换确认态下用户连续更新新目标的次数（含首次检测）
        var updateCount: Int = 1
        var goalIdentity: GoalIdentity?

        static func make(
            message: String,
            preserved: PreservedSnapshot
        ) -> PendingSwitch {
            let normalized = stripped(message)
            let domain = ResultClarificationPrimaryDomainLibrary.resolveDomain(userInput: normalized)
            return PendingSwitch(
                newInput: normalized,
                newDomainId: domain.id,
                newDomainDisplay: domain.displayName,
                preserved: preserved,
                updateCount: 1,
                goalIdentity: identity(for: normalized)
            )
        }
    }

    /// 切换提示前保存的路径快照（选 A 继续当前目标时恢复）
    struct PreservedSnapshot: Equatable, Codable {
        var currentGoal: String
        var domainId: String
        var domainDisplay: String
        var currentResult: String?
        var currentNode: String
        var selectedPath: [String]
        var pendingOptions: [String]
        var currentCategory: String
        var currentStage: String
        var draftGoal: String
        var roundCount: Int
        var lastUserChoice: String
        var goalType: String
        var currentTree: String
        var refinementStep: String

        static let empty = PreservedSnapshot(
            currentGoal: "",
            domainId: "",
            domainDisplay: "",
            currentResult: nil,
            currentNode: "",
            selectedPath: [],
            pendingOptions: [],
            currentCategory: "",
            currentStage: "",
            draftGoal: "",
            roundCount: 0,
            lastUserChoice: "",
            goalType: "",
            currentTree: "",
            refinementStep: ""
        )
    }

    struct GoalSwitchDetection: Equatable {
        enum Kind: Equatable {
            case none
            case detected(PendingSwitch)
            case awaitingUserChoice
        }

        let kind: Kind
    }

    struct AuditReport: Equatable {
        let isClean: Bool
        let failures: [String]
        let code: String

        static let pass = AuditReport(isClean: true, failures: [], code: "OK")
    }

    static let goalSwitchMenuOptions = [
        "继续当前目标",
        "切换目标",
        "新建目标",
    ]

    static let goalSwitchUpdatedMenuOptions = [
        "继续当前目标",
        "切换目标",
        "新建目标",
    ]

    private static let autoSuggestSwitchThreshold = 3

    static let goalSessionManagerPrompt = """
    # RMP Goal Session Manager V1

    系统任何时刻必须知道：正在处理哪个目标、属于哪个领域、收敛到哪里。
    禁止：目标A + 候选B + 领域C + 结果D 同时出现。

    ## 领域锁定
    识别 currentDomain 后立即锁定。候选必须属于锁定领域，跨领域 → FAIL 重新生成。

    ## 目标切换
    用户输入与当前锁定领域/目标冲突 → 弹出切换确认（继续 / 放弃切换 / 创建新目标）。
    放弃切换 → 清空旧上下文，禁止保留污染。

    ## 结果锁定
    进入 confirming 后，候选必须围绕 currentResult 展开。

    ## 审计
    Candidate Auditor · Session Auditor · 收敛前置领域检查。
  """

    static func normalizeGoal(_ input: String) -> String {
        let text = stripped(input)
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "，", with: "")
            .replacingOccurrences(of: ",", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return "" }

        let wealthSignals = [
            "赚钱", "赚很多钱", "赚大钱", "有钱", "变有钱", "财富自由", "财务自由",
            "发财", "暴富", "收入", "存款", "攒钱", "现金流", "被动收入", "第一桶金",
            "很多钱", "不缺钱", "别墅", "豪宅", "房子", "房产", "买房", "住宅",
            "轿车", "车子", "豪车", "汽车", "跑车", "资产",
        ]
        if wealthSignals.contains(where: { text.localizedCaseInsensitiveContains($0) }) {
            return "赚钱"
        }

        let beautySignals = [
            "变美", "变漂亮", "漂亮", "变好看", "好看", "颜值", "形象提升",
            "外貌", "穿搭", "护肤", "气质", "医美", "吸脂", "抽脂",
            "瘦身", "塑形", "体态", "轮廓",
        ]
        if beautySignals.contains(where: { text.localizedCaseInsensitiveContains($0) }) {
            return "变美"
        }

        let lifeDirectionSignals = [
            "改变命运", "掌控命运", "改命", "翻身", "逆袭", "成功",
        ]
        if lifeDirectionSignals.contains(where: { text.localizedCaseInsensitiveContains($0) }) {
            return "改变命运"
        }

        let normalized = ResultClarificationCurrentNodeSynthesizer.normalizeOriginalInput(text)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return normalized.isEmpty ? text : normalized
    }

    static func identity(for input: String) -> GoalIdentity {
        let normalized = normalizeGoal(input)
        let domain = ResultClarificationPrimaryDomainLibrary.resolveDomain(
            userInput: normalized.isEmpty ? input : normalized
        )
        let idBasis = normalized.isEmpty ? stripped(input) : normalized
        return GoalIdentity(
            goalId: "\(domain.id):\(idBasis)",
            normalizedGoal: idBasis,
            domain: domain.id
        )
    }

    static func representsSameGoal(_ input: String, as anchor: String) -> Bool {
        let left = identity(for: input)
        let right = identity(for: anchor)
        if !left.normalizedGoal.isEmpty,
           left.normalizedGoal == right.normalizedGoal {
            return true
        }
        return isSameGoalIdentity(input, as: anchor)
    }

    enum UserIntent: String, Equatable {
        case goal = "Goal"
        case emotion = "Emotion"
        case explanation = "Explanation"
        case adjustment = "Adjustment"
        case question = "Question"
        case noise = "Noise"
    }

    static func classifyUserIntent(_ input: String) -> UserIntent {
        let normalized = stripped(input)
        guard !normalized.isEmpty else { return .noise }
        if isGoalSwitchMenuToken(normalized) || isClarificationAnswerToken(normalized) {
            return .adjustment
        }
        if normalized.contains("?") || normalized.contains("？") || normalized.hasPrefix("为什么") || normalized.hasPrefix("怎么") {
            return .question
        }
        let correctionMarkers = ["不是", "改成", "改为", "换成", "调整", "具体是"]
        if correctionMarkers.contains(where: { normalized.localizedCaseInsensitiveContains($0) }) {
            return .adjustment
        }
        let emotionOnlyMarkers = ["我有梦想", "我要实现", "想实现梦想", "我很想", "我害怕", "我焦虑", "我迷茫", "我有点", "我只是", "加油"]
        let concreteResultMarkers = ["收入", "存款", "工作", "offer", "证书", "六级", "四级", "体重", "用户", "客户", "结婚", "脱单", "通过", "达到", "获得", "完成"]
        if emotionOnlyMarkers.contains(where: { normalized.localizedCaseInsensitiveContains($0) }),
           !concreteResultMarkers.contains(where: { normalized.localizedCaseInsensitiveContains($0) }) {
            return .emotion
        }
        if isGoalLikeInput(normalized) || isExplicitNewGoalExpression(normalized) {
            return .goal
        }
        let explanationMarkers = ["因为", "所以", "但是", "其实", "只是", "目前", "现在"]
        if explanationMarkers.contains(where: { normalized.localizedCaseInsensitiveContains($0) }) {
            return .explanation
        }
        return .noise
    }

    // MARK: - Session lifecycle

    static func freshSession(for userInput: String) -> GoalSession {
        let input = stripped(userInput)
        let domain = ResultClarificationPrimaryDomainLibrary.resolveDomain(userInput: input)
        let now = Date().timeIntervalSince1970
        let identity = identity(for: input)
        return GoalSession(
            goalId: UUID().uuidString,
            currentGoal: input,
            currentDomainId: domain.id,
            currentDomain: domain.displayName,
            currentResult: nil,
            currentStage: "exploring",
            status: .exploring,
            createdAt: now,
            updatedAt: now,
            pendingSwitch: nil,
            goalIdentity: identity
        )
    }

    static func lockDomain(session: inout GoalSession, userInput: String) {
        guard !session.isDomainLocked else { return }
        let domain = ResultClarificationPrimaryDomainLibrary.resolveDomain(userInput: userInput)
        session.currentDomainId = domain.id
        session.currentDomain = domain.displayName
        session.updatedAt = Date().timeIntervalSince1970
    }

    static func syncFromLocalState(_ state: ResultClarificationLocalEngine.State) -> GoalSession {
        var session = state.goalSession
        if session.goalId.isEmpty {
            session = freshSession(for: state.subtitle.isEmpty ? state.currentNode : state.subtitle)
        }
        if !state.subtitle.isEmpty, session.currentGoal.isEmpty {
            session.currentGoal = state.subtitle
        }
        if session.goalIdentity == nil, !session.currentGoal.isEmpty {
            session.goalIdentity = identity(for: session.currentGoal)
        }
        if !state.lockedDomainId.isEmpty, session.currentDomainId != state.lockedDomainId {
            session.currentDomainId = state.lockedDomainId
            session.currentDomain = state.lockedDomainDisplay
        } else if session.currentDomainId.isEmpty, !state.currentCategory.isEmpty {
            let corpus = state.subtitle.isEmpty ? state.currentNode : state.subtitle
            lockDomain(session: &session, userInput: corpus)
        }
        session.currentStage = state.currentStage
        if !state.currentNode.isEmpty {
            if GoalClarificationStopGate.passesResultSentenceGate(currentNode: state.currentNode) {
                session.currentResult = state.currentNode
                session.status = state.currentStage == "confirm" ? .confirming : .exploring
            }
        }
        if state.currentStage == "confirm", session.status != .verified {
            session.status = .confirming
        }
        session.updatedAt = Date().timeIntervalSince1970
        return session
    }

    static func applyToLocalState(_ session: GoalSession, state: inout ResultClarificationLocalEngine.State) {
        state.goalSession = session
        state.lockedDomainId = session.currentDomainId
        state.lockedDomainDisplay = session.currentDomain
        if let result = session.currentResult, !result.isEmpty {
            state.currentResultSentence = result
        }
        state.pendingGoalSwitch = session.pendingSwitch != nil
    }

    // MARK: - Goal switch

    static func detectGoalSwitch(
        message: String,
        session: GoalSession,
        hasActiveFlow: Bool,
        currentStage: String = ""
    ) -> GoalSwitchDetection {
        let normalized = stripped(message)
        guard hasActiveFlow, session.isDomainLocked, !normalized.isEmpty else {
            return GoalSwitchDetection(kind: .none)
        }
        if session.pendingSwitch != nil {
            return GoalSwitchDetection(kind: .none)
        }
        if isGoalSwitchMenuToken(normalized) { return GoalSwitchDetection(kind: .none) }
        if ResultClarificationFallback.isUncertainty(normalized) { return GoalSwitchDetection(kind: .none) }
        if classifyUserIntent(normalized) != .goal {
            return GoalSwitchDetection(kind: .none)
        }
        let stage = currentStage.trimmingCharacters(in: .whitespacesAndNewlines)
        if stage != "goal_switch", isClarificationAnswerToken(normalized) {
            return GoalSwitchDetection(kind: .none)
        }

        if isSameGoalIdentity(normalized, as: session.currentGoal)
            || isSameGoalIdentity(normalized, as: session.currentResult ?? "") {
            return GoalSwitchDetection(kind: .none)
        }

        let inputDomain = ResultClarificationPrimaryDomainLibrary.resolveDomain(userInput: normalized)
        let domainChanged = inputDomain.id != session.currentDomainId
        let explicitNewGoal = isExplicitNewGoalExpression(normalized)
        let confirming = session.status == .confirming || stage == "confirm"
        let incomingIdentity = identity(for: normalized)
        let currentNormalizedGoal = session.goalIdentity?.normalizedGoal
            ?? normalizeGoal(session.currentGoal)
        if !currentNormalizedGoal.isEmpty,
           incomingIdentity.normalizedGoal == currentNormalizedGoal {
            return GoalSwitchDetection(kind: .none)
        }
        if isResultRefinementOfVisionGoal(
            normalized,
            currentDomainId: session.currentDomainId
        ) {
            return GoalSwitchDetection(kind: .none)
        }

        if confirming, explicitNewGoal || domainChanged {
            return GoalSwitchDetection(kind: .detected(PendingSwitch(
                newInput: normalized,
                newDomainId: inputDomain.id,
                newDomainDisplay: inputDomain.displayName,
                preserved: PreservedSnapshot.empty,
                updateCount: 1,
                goalIdentity: incomingIdentity
            )))
        }

        guard domainChanged || explicitNewGoal else {
            return GoalSwitchDetection(kind: .none)
        }

        if domainChanged {
            return GoalSwitchDetection(kind: .detected(PendingSwitch(
                newInput: normalized,
                newDomainId: inputDomain.id,
                newDomainDisplay: inputDomain.displayName,
                preserved: PreservedSnapshot.empty,
                updateCount: 1,
                goalIdentity: incomingIdentity
            )))
        }

        if explicitNewGoal,
           !normalized.localizedCaseInsensitiveContains(session.currentGoal),
           session.currentGoal.count >= 2 {
            return GoalSwitchDetection(kind: .detected(PendingSwitch(
                newInput: normalized,
                newDomainId: inputDomain.id,
                newDomainDisplay: inputDomain.displayName,
                preserved: PreservedSnapshot.empty,
                updateCount: 1,
                goalIdentity: incomingIdentity
            )))
        }

        return GoalSwitchDetection(kind: .none)
    }

    enum GoalSwitchPromptMode: Equatable {
        case initial
        case confirming
        case updated
        case repeatedUpdates
    }

    static func buildGoalSwitchPrompt(
        session: GoalSession,
        pending: PendingSwitch,
        mode: GoalSwitchPromptMode = .initial
    ) -> (reply: String, options: [String]) {
        let goalAnchor = session.currentGoal.isEmpty ? "当前目标" : session.currentGoal
        let resultAnchor = session.currentResult?.isEmpty == false ? session.currentResult! : goalAnchor
        let anchor = mode == .confirming ? resultAnchor : goalAnchor
        let options: [String]
        let lead: String
        switch mode {
        case .confirming:
            options = goalSwitchMenuOptions
            lead = """
            你正在确认旧目标：\(anchor)。
            检测到你输入了新目标：\(pending.newInput)。
            请选择：
            """
        case .updated, .repeatedUpdates:
            options = goalSwitchUpdatedMenuOptions
            var body = """
            检测到你更新了新目标：
            当前目标：\(anchor)
            最新目标：\(pending.newInput)
            """
            if mode == .repeatedUpdates {
                body += "\n你已多次更新新目标，建议切换到最新目标。"
            }
            lead = "\(body)\n请选择："
        case .initial:
            options = goalSwitchMenuOptions
            lead = """
            你似乎正在切换目标。
            当前目标：\(anchor)
            新输入：\(pending.newInput)
            请选择：
            """
        }
        let letters = ["A", "B", "C"]
        let block = options.enumerated()
            .map { "\(letters[$0.offset]) \($0.element)" }
            .joined(separator: "\n")
        return (reply: "\(lead)\n\(block)", options: options)
    }

    static func preservedSnapshot(from state: ResultClarificationLocalEngine.State) -> PreservedSnapshot {
        let session = syncFromLocalState(state)
        return PreservedSnapshot(
            currentGoal: session.currentGoal,
            domainId: session.currentDomainId,
            domainDisplay: session.currentDomain,
            currentResult: session.currentResult,
            currentNode: state.currentNode,
            selectedPath: state.selectedPath,
            pendingOptions: state.pendingOptions,
            currentCategory: state.currentCategory,
            currentStage: state.currentStage,
            draftGoal: state.draftGoal,
            roundCount: state.roundCount,
            lastUserChoice: state.lastUserChoice,
            goalType: state.goalType,
            currentTree: state.currentTree,
            refinementStep: state.refinementStep
        )
    }

    static func restoreSnapshot(
        _ snapshot: PreservedSnapshot,
        into state: inout ResultClarificationLocalEngine.State
    ) {
        state.subtitle = snapshot.currentGoal
        state.currentNode = snapshot.currentNode
        state.selectedPath = snapshot.selectedPath
        state.pendingOptions = snapshot.pendingOptions
        state.currentCategory = snapshot.currentCategory
        state.currentStage = snapshot.currentStage
        state.draftGoal = snapshot.draftGoal
        state.roundCount = snapshot.roundCount
        state.lastUserChoice = snapshot.lastUserChoice
        state.goalType = snapshot.goalType
        state.currentTree = snapshot.currentTree
        state.refinementStep = snapshot.refinementStep
        state.lockedDomainId = snapshot.domainId
        state.lockedDomainDisplay = snapshot.domainDisplay
        state.pendingGoalSwitch = false
        var session = state.goalSession
        session.currentGoal = snapshot.currentGoal
        session.currentDomainId = snapshot.domainId
        session.currentDomain = snapshot.domainDisplay
        session.currentResult = snapshot.currentResult
        session.pendingSwitch = nil
        session.updatedAt = Date().timeIntervalSince1970
        state.goalSession = session
    }

    enum GoalSwitchChoice: Equatable {
        case continueCurrent
        case abandonAndSwitch
        case createNew
        case notMenuChoice
    }

    static func parseGoalSwitchChoice(_ message: String) -> GoalSwitchChoice {
        let normalized = stripped(message).uppercased()
        switch normalized {
        case "A", "继续当前目标", "继续":
            return .continueCurrent
        case "B", "切换目标", "放弃当前目标并切换", "放弃并切换", "放弃", "切换到最新目标", "切换":
            return .abandonAndSwitch
        case "C", "新建目标", "创建新目标", "新目标", "新建为另一个目标", "新建":
            return .createNew
        default:
            return .notMenuChoice
        }
    }

    // MARK: - Context reset

    static func resetSession(
        session: inout GoalSession,
        newInput: String,
        reason: String = "goal_switch"
    ) {
        let input = stripped(newInput)
        let domain = ResultClarificationPrimaryDomainLibrary.resolveDomain(userInput: input)
        let now = Date().timeIntervalSince1970
        session.goalId = UUID().uuidString
        session.currentGoal = input
        session.currentDomainId = domain.id
        session.currentDomain = domain.displayName
        session.currentResult = nil
        session.currentStage = "exploring"
        session.status = .exploring
        session.createdAt = now
        session.updatedAt = now
        session.pendingSwitch = nil
        session.goalIdentity = identity(for: input)
        _ = reason
    }

    static func resetLocalState(
        for newInput: String,
        prior: ResultClarificationLocalEngine.State
    ) -> ResultClarificationLocalEngine.State {
        var state = ResultClarificationLocalEngine.State()
        var session = freshSession(for: newInput)
        session.pendingSwitch = nil
        applyToLocalState(session, state: &state)
        let normalized = ResultClarificationCurrentNodeSynthesizer.normalizeOriginalInput(newInput)
        let displayNode = normalized.isEmpty ? newInput : normalized
        state.subtitle = newInput
        state.currentNode = displayNode
        state.draftGoal = displayNode
        state.selectedPath = []
        state.pendingOptions = []
        state.currentStage = "clarify"
        state.refinementStep = "goal_switch:fresh"
        state.roundCount = 0
        state.lastUserChoice = ""
        state.inFallback = false
        state.pendingGoalSwitch = false
        state.currentResultSentence = ""
        state.currentCategory = ResultClarificationPrimaryDomainLibrary
            .domain(byId: session.currentDomainId)?
            .legacyEngineCategory ?? prior.currentCategory
        state.currentTree = ResultClarificationDomainTree.resolveTreeId(
            engineCategory: state.currentCategory,
            userInput: newInput
        )
        return state
    }

    /// 目标切换确认后，围绕新目标生成本轮澄清追问（禁止落入兜底菜单）。
    static func buildFirstRoundClarificationAfterSwitch(
        newInput: String,
        state: inout ResultClarificationLocalEngine.State,
        session: inout GoalSession
    ) -> (reply: String, options: [String])? {
        let input = stripped(newInput)
        guard !input.isEmpty,
              let plan = ResultClarificationPrimaryDomainLibrary.firstRoundPlan(userInput: input),
              plan.options.count >= 2
        else { return nil }

        let normalized = ResultClarificationCurrentNodeSynthesizer.normalizeOriginalInput(input)
        let displayNode = normalized.isEmpty ? input : normalized

        state.subtitle = input
        state.currentNode = displayNode
        state.draftGoal = displayNode
        state.selectedPath = []
        state.pendingOptions = Array(plan.options.prefix(4))
        state.currentCategory = plan.domain.legacyEngineCategory
        state.currentStage = "clarify"
        state.refinementStep = "goal_switch:first_round"
        state.isAbstract = true
        state.resultType = "愿望"
        state.roundCount = 0
        state.lastUserChoice = ""
        state.inFallback = false
        state.pendingGoalSwitch = false
        state.lockedDomainId = plan.domain.id
        state.lockedDomainDisplay = plan.domain.displayName
        state.currentTree = ResultClarificationDomainTree.resolveTreeId(
            engineCategory: plan.domain.legacyEngineCategory,
            userInput: input
        )

        session.currentDomainId = plan.domain.id
        session.currentDomain = plan.domain.displayName
        session.currentGoal = input
        session.currentResult = nil
        session.currentStage = "clarify"
        session.status = .exploring

        let letters = ["A", "B", "C", "D"]
        let block = state.pendingOptions.enumerated()
            .map { "\(letters[$0.offset]) \($0.element)" }
            .joined(separator: "\n")
        let reply = """
        好的，我们转为围绕「\(displayNode)」继续澄清。
        \(plan.questionLead)
        \(block)
        E 以上都不是
        """
        return (reply, state.pendingOptions)
    }

    // MARK: - Domain / candidate audit

    static func belongsToDomain(_ text: String, domainId: String) -> Bool {
        let trimmed = stripped(text)
        guard !trimmed.isEmpty else { return false }
        guard let locked = ResultClarificationPrimaryDomainLibrary.domain(byId: domainId) else {
            return true
        }

        if domainId == "appearance", isAppearanceResult(trimmed) {
            return true
        }

        let lockedScore = domainAffinityScore(text: trimmed, domain: locked)
        if lockedScore >= 3 { return true }

        var bestForeign: (domain: ResultClarificationPrimaryDomainLibrary.Domain, score: Int)?
        for domain in ResultClarificationPrimaryDomainLibrary.domains where domain.id != domainId {
            let score = domainAffinityScore(text: trimmed, domain: domain)
            if score > (bestForeign?.score ?? 0) {
                bestForeign = (domain, score)
            }
        }

        if let foreign = bestForeign, foreign.score >= 4, foreign.score > lockedScore {
            return false
        }

        if lockedScore == 0, let foreign = bestForeign, foreign.score >= 6 {
            return false
        }

        return true
    }

    static func auditCandidates(
        _ options: [String],
        session: GoalSession
    ) -> AuditReport {
        guard session.isDomainLocked else { return .pass }
        guard !options.isEmpty else {
            return AuditReport(isClean: false, failures: ["候选项为空"], code: "EMPTY_CANDIDATES")
        }

        var failures: [String] = []
        for option in options {
            if !belongsToDomain(option, domainId: session.currentDomainId) {
                failures.append("跨领域候选[\(session.currentDomain)]：\(option)")
            }
        }

        if let lockedResult = session.currentResult,
           session.status == .confirming,
           !lockedResult.isEmpty {
            for option in options where !option.localizedCaseInsensitiveContains(lockedResult)
                && !lockedResult.localizedCaseInsensitiveContains(option)
                && !sharesResultTheme(option, anchor: lockedResult, domainId: session.currentDomainId) {
                failures.append("结果锁定违规：\(option)")
            }
        }

        return AuditReport(
            isClean: failures.isEmpty,
            failures: failures,
            code: failures.isEmpty ? "OK" : "CANDIDATE_DOMAIN_FAIL"
        )
    }

    static func auditSession(
        question: String,
        options: [String],
        session: GoalSession,
        currentNode: String
    ) -> AuditReport {
        let candidateReport = auditCandidates(options, session: session)
        guard candidateReport.isClean else { return candidateReport }

        guard session.isDomainLocked else { return .pass }

        let nodeCorpus = [currentNode, question, session.currentGoal].joined(separator: " ")
        if !belongsToDomain(nodeCorpus, domainId: session.currentDomainId),
           !currentNode.isEmpty {
            return AuditReport(
                isClean: false,
                failures: ["当前节点与锁定领域[\(session.currentDomain)]不一致：\(currentNode)"],
                code: "SESSION_BROKEN"
            )
        }

        if !options.isEmpty {
            let foreignCount = options.filter { !belongsToDomain($0, domainId: session.currentDomainId) }.count
            if foreignCount > 0 {
                return AuditReport(
                    isClean: false,
                    failures: ["SESSION_BROKEN：\(foreignCount) 个候选不属于 \(session.currentDomain)"],
                    code: "SESSION_BROKEN"
                )
            }
        }

        return .pass
    }

    /// 收敛前：结果句必须属于锁定领域
    static func canConverge(
        resultSentence: String,
        session: GoalSession
    ) -> AuditReport {
        let trimmed = stripped(resultSentence)
        guard !trimmed.isEmpty else {
            return AuditReport(isClean: false, failures: ["结果句为空"], code: "EMPTY_RESULT")
        }
        guard session.isDomainLocked else { return .pass }
        if belongsToDomain(trimmed, domainId: session.currentDomainId) {
            return .pass
        }
        return AuditReport(
            isClean: false,
            failures: ["领域[\(session.currentDomain)]禁止收敛到：\(trimmed)"],
            code: "CONVERGE_DOMAIN_FAIL"
        )
    }

    static func filterCandidates(
        _ options: [String],
        session: GoalSession
    ) -> [String]? {
        let filtered = options.filter { belongsToDomain($0, domainId: session.currentDomainId) }
        guard filtered.count >= 2 else { return nil }
        let report = auditCandidates(filtered, session: session)
        return report.isClean ? filtered : nil
    }

    // MARK: - Pre / post turn hooks

    struct PreTurnResult: Equatable {
        let prior: ResultClarificationLocalEngine.State
        let skipCoreTurn: Bool
        let reply: String
        let resetOldPath: Bool
        let effectiveUserMessage: String
    }

    /// 进入结果确认弹窗前必须二次过收敛器；弱结果句禁止确认
    static func passesConfirmConvergenceCheck(resultSentence: String) -> AuditReport {
        let trimmed = stripped(resultSentence)
        guard !trimmed.isEmpty else {
            return AuditReport(isClean: false, failures: ["结果句为空"], code: "WEAK_RESULT")
        }
        guard GoalClarificationStopGate.passesResultSentenceGate(currentNode: trimmed) else {
            return AuditReport(
                isClean: false,
                failures: ["弱结果句禁止确认：\(trimmed)"],
                code: "WEAK_RESULT"
            )
        }
        let decision = ResultClarificationConvergence.evaluateConvergence(
            currentNode: trimmed,
            roundCount: 0
        )
        guard decision.status == .converged || decision.status == .partialResult else {
            return AuditReport(
                isClean: false,
                failures: ["收敛器否决确认：\(decision.reason)"],
                code: "WEAK_RESULT"
            )
        }
        return .pass
    }

    private static func promptMode(
        for pending: PendingSwitch,
        wasConfirming: Bool
    ) -> GoalSwitchPromptMode {
        if pending.updateCount >= autoSuggestSwitchThreshold {
            return .repeatedUpdates
        }
        if pending.updateCount > 1 {
            return .updated
        }
        if wasConfirming {
            return .confirming
        }
        return .initial
    }

    private static func applyPendingSwitchPrompt(
        session: inout GoalSession,
        state: inout ResultClarificationLocalEngine.State,
        pending: PendingSwitch,
        wasConfirming: Bool
    ) -> (reply: String, options: [String]) {
        session.pendingSwitch = pending
        session.status = .exploring
        session.updatedAt = Date().timeIntervalSince1970
        applyToLocalState(session, state: &state)
        state.currentStage = "goal_switch"
        state.pendingGoalSwitch = true
        state.inFallback = false
        let prompt = buildGoalSwitchPrompt(
            session: session,
            pending: pending,
            mode: promptMode(for: pending, wasConfirming: wasConfirming)
        )
        state.pendingOptions = prompt.options
        return prompt
    }

    private static func executePendingSwitch(
        pending: PendingSwitch,
        prior: ResultClarificationLocalEngine.State
    ) -> PreTurnResult {
        let newInput = pending.newInput
        var session = syncFromLocalState(prior)
        resetSession(session: &session, newInput: newInput, reason: "goal_switch_confirmed")
        var state = resetLocalState(for: newInput, prior: prior)
        if let clarification = buildFirstRoundClarificationAfterSwitch(
            newInput: newInput,
            state: &state,
            session: &session
        ) {
            applyToLocalState(session, state: &state)
            state.pendingOptions = clarification.options
            return PreTurnResult(
                prior: state,
                skipCoreTurn: true,
                reply: clarification.reply,
                resetOldPath: true,
                effectiveUserMessage: newInput
            )
        }
        applyToLocalState(session, state: &state)
        return PreTurnResult(
            prior: state,
            skipCoreTurn: false,
            reply: "",
            resetOldPath: true,
            effectiveUserMessage: newInput
        )
    }

    static func processPreTurn(
        userMessage: String,
        prior: ResultClarificationLocalEngine.State
    ) -> PreTurnResult {
        var state = prior
        var session = syncFromLocalState(state)
        if shouldStartFreshSessionAfterTerminalHandoff(userMessage, session: session) {
            let newInput = stripped(userMessage)
            resetSession(session: &session, newInput: newInput, reason: "terminal_session_new_goal")
            state = resetLocalState(for: newInput, prior: state)
            if let clarification = buildFirstRoundClarificationAfterSwitch(
                newInput: newInput,
                state: &state,
                session: &session
            ) {
                applyToLocalState(session, state: &state)
                state.pendingOptions = clarification.options
                return PreTurnResult(
                    prior: state,
                    skipCoreTurn: true,
                    reply: clarification.reply,
                    resetOldPath: true,
                    effectiveUserMessage: newInput
                )
            }
            applyToLocalState(session, state: &state)
            return PreTurnResult(
                prior: state,
                skipCoreTurn: false,
                reply: "",
                resetOldPath: true,
                effectiveUserMessage: newInput
            )
        }
        let activeFlow = ResultClarificationRefinement.hasActiveFlow(
            stage: state.currentStage,
            pendingOptions: state.pendingOptions,
            selectedPath: state.selectedPath
        )

        if var pending = session.pendingSwitch {
            let wasConfirming = pending.preserved.currentStage == "confirm"
                || session.status == .confirming
                || session.currentResult?.isEmpty == false

            switch parseGoalSwitchChoice(userMessage) {
            case .continueCurrent:
                restoreSnapshot(pending.preserved, into: &state)
                session.pendingSwitch = nil
                applyToLocalState(session, state: &state)
                let anchor = session.currentResult ?? session.currentGoal
                return PreTurnResult(
                    prior: state,
                    skipCoreTurn: true,
                    reply: "好的，我们继续当前目标：\(anchor)\n请从当前选项继续选择。",
                    resetOldPath: false,
                    effectiveUserMessage: userMessage
                )
            case .abandonAndSwitch, .createNew:
                return executePendingSwitch(pending: pending, prior: prior)
            case .notMenuChoice:
                if isPendingSwitchDirectCommit(userMessage, pending: pending) {
                    return executePendingSwitch(pending: pending, prior: prior)
                }

                if isExplicitSwitchCommitExpression(userMessage) {
                    refreshPendingSwitch(&pending, message: userMessage)
                    return executePendingSwitch(pending: pending, prior: prior)
                }

                if classifyUserIntent(userMessage) != .goal {
                    restoreSnapshot(pending.preserved, into: &state)
                    session.pendingSwitch = nil
                    applyToLocalState(session, state: &state)
                    return PreTurnResult(
                        prior: state,
                        skipCoreTurn: false,
                        reply: "",
                        resetOldPath: false,
                        effectiveUserMessage: userMessage
                    )
                }

                if shouldRefreshPendingGoal(userMessage, pending: pending) {
                    refreshPendingSwitch(&pending, message: userMessage)
                    let prompt = applyPendingSwitchPrompt(
                        session: &session,
                        state: &state,
                        pending: pending,
                        wasConfirming: wasConfirming
                    )
                    return PreTurnResult(
                        prior: state,
                        skipCoreTurn: true,
                        reply: prompt.reply,
                        resetOldPath: false,
                        effectiveUserMessage: userMessage
                    )
                }

                let prompt = applyPendingSwitchPrompt(
                    session: &session,
                    state: &state,
                    pending: pending,
                    wasConfirming: wasConfirming
                )
                return PreTurnResult(
                    prior: state,
                    skipCoreTurn: true,
                    reply: prompt.reply,
                    resetOldPath: false,
                    effectiveUserMessage: userMessage
                )
            }
        }

        if shouldRestartConfirmedGoalInput(
            userMessage,
            session: session,
            currentStage: state.currentStage
        ) {
            let newInput = stripped(userMessage)
            resetSession(session: &session, newInput: newInput, reason: "confirmed_goal_restarted")
            state = resetLocalState(for: newInput, prior: state)
            if let clarification = buildFirstRoundClarificationAfterSwitch(
                newInput: newInput,
                state: &state,
                session: &session
            ) {
                applyToLocalState(session, state: &state)
                state.pendingOptions = clarification.options
                return PreTurnResult(
                    prior: state,
                    skipCoreTurn: true,
                    reply: clarification.reply,
                    resetOldPath: true,
                    effectiveUserMessage: newInput
                )
            }
            applyToLocalState(session, state: &state)
            return PreTurnResult(
                prior: state,
                skipCoreTurn: false,
                reply: "",
                resetOldPath: true,
                effectiveUserMessage: newInput
            )
        }

        let detection = detectGoalSwitch(
            message: userMessage,
            session: session,
            hasActiveFlow: activeFlow,
            currentStage: state.currentStage
        )
        if case .detected(var pending) = detection.kind {
            pending.preserved = preservedSnapshot(from: state)
            if isExplicitSwitchCommitExpression(userMessage) || containsRawSwitchCommitMarker(userMessage) {
                return executePendingSwitch(pending: pending, prior: state)
            }
            let wasConfirming = session.status == .confirming || state.currentStage == "confirm"
            if pending.preserved.currentStage.isEmpty, wasConfirming {
                pending.preserved.currentStage = "confirm"
            }
            let prompt = applyPendingSwitchPrompt(
                session: &session,
                state: &state,
                pending: pending,
                wasConfirming: wasConfirming
            )
            return PreTurnResult(
                prior: state,
                skipCoreTurn: true,
                reply: prompt.reply,
                resetOldPath: false,
                effectiveUserMessage: userMessage
            )
        }

        if activeFlow {
            lockDomain(session: &session, userInput: state.subtitle.isEmpty ? userMessage : state.subtitle)
        } else if session.goalId.isEmpty {
            session = freshSession(for: userMessage)
        }
        applyToLocalState(session, state: &state)
        return PreTurnResult(
            prior: state,
            skipCoreTurn: false,
            reply: "",
            resetOldPath: false,
            effectiveUserMessage: userMessage
        )
    }

    static func auditTurnOutcome(
        reply: String,
        options: [String],
        currentNode: String,
        session: GoalSession,
        canProceedToValidation: Bool
    ) -> AuditReport {
        let sessionReport = auditSession(
            question: reply,
            options: options,
            session: session,
            currentNode: currentNode
        )
        guard sessionReport.isClean else { return sessionReport }

        if canProceedToValidation {
            let node = currentNode.isEmpty ? (session.currentResult ?? "") : currentNode
            let domainAudit = canConverge(resultSentence: node, session: session)
            if !domainAudit.isClean { return domainAudit }
            return passesConfirmConvergenceCheck(resultSentence: node)
        }
        return .pass
    }

    // MARK: - Private

    private static func stripped(_ text: String) -> String {
        ResultClarificationClassifier.extractEffectiveUserInput(text)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func domainAffinityScore(
        text: String,
        domain: ResultClarificationPrimaryDomainLibrary.Domain
    ) -> Int {
        let corpus = text.lowercased()
        var score = 0
        for keyword in domain.keywords {
            let key = keyword.lowercased()
            if corpus.contains(key) { score += max(2, key.count) }
        }
        for candidate in domain.candidates {
            let cand = candidate.lowercased()
            if corpus.contains(cand) || cand.contains(corpus) { score += 12 }
        }
        if corpus == domain.displayName.lowercased() { score += 15 }
        return score
    }

    private static func isAppearanceResult(_ text: String) -> Bool {
        let corpus = text.lowercased()
        let terms = [
            "变美", "好看", "形象", "颜值", "穿搭", "护肤", "皮肤", "肤质",
            "气色", "发型", "妆容", "衣橱", "风格", "体态", "仪态", "气质",
            "减脂", "塑形", "减重", "体脂", "腰围", "公斤", "kg", "斤",
            "医美", "吸脂", "抽脂", "瘦身", "轮廓",
        ]
        return terms.contains { corpus.localizedCaseInsensitiveContains($0) }
    }

    private static func sharesResultTheme(
        _ option: String,
        anchor: String,
        domainId: String
    ) -> Bool {
        let themes = ["收入", "副业", "月薪", "资产", "现金流", "减脂", "皮肤", "穿搭", "形象", "offer", "伴侣", "客户"]
        let optionLower = option.lowercased()
        let anchorLower = anchor.lowercased()
        return themes.contains { theme in
            optionLower.contains(theme) && anchorLower.contains(theme)
        } || belongsToDomain(option, domainId: domainId)
    }

    private static func isExplicitNewGoalExpression(_ text: String) -> Bool {
        let normalized = stripped(text)
        guard normalized.count > 3 else { return false }
        if ResultClarificationClassifier.isCorrectionInput(normalized) { return false }

        let goalMarkers = ["我要", "我想", "想要", "希望", "目标是", "计划", "打算", "准备"]
        let hasMarker = goalMarkers.contains { normalized.localizedCaseInsensitiveContains($0) }
        guard hasMarker else { return false }

        if ResultClarificationSpecificGoalEngine.detect(userInput: normalized) != nil {
            return true
        }
        return !ResultClarificationClassifier.classify(userInput: normalized).primaryCategory.isEmpty
    }

    private static func refreshPendingSwitch(
        _ pending: inout PendingSwitch,
        message: String
    ) {
        let normalized = stripped(message)
        guard !normalized.isEmpty else { return }
        let domain = ResultClarificationPrimaryDomainLibrary.resolveDomain(userInput: normalized)
        let newIdentity = identity(for: normalized)
        let oldNormalizedGoal = pending.goalIdentity?.normalizedGoal
            ?? normalizeGoal(pending.newInput)
        if newIdentity.normalizedGoal != oldNormalizedGoal {
            pending.updateCount += 1
        }
        pending.newInput = normalized
        pending.newDomainId = domain.id
        pending.newDomainDisplay = domain.displayName
        pending.goalIdentity = newIdentity
    }

    private static func shouldRefreshPendingGoal(
        _ message: String,
        pending: PendingSwitch
    ) -> Bool {
        let normalized = stripped(message)
        guard !normalized.isEmpty else { return false }
        if isGoalSwitchMenuToken(normalized) { return false }
        if normalized == pending.newInput { return false }
        if isSameGoalIdentity(normalized, as: pending.newInput) { return false }

        let goalLike = isGoalLikeInput(normalized) || isExplicitNewGoalExpression(normalized)
        if ResultClarificationFallback.isUncertainty(normalized), !goalLike {
            return false
        }
        if goalLike {
            return true
        }

        let inputDomain = ResultClarificationPrimaryDomainLibrary.resolveDomain(userInput: normalized)
        return inputDomain.id != pending.newDomainId
    }

    private static func isPendingSwitchDirectCommit(
        _ message: String,
        pending: PendingSwitch
    ) -> Bool {
        let normalized = stripped(message)
        guard !normalized.isEmpty else { return false }
        guard isGoalLikeInput(normalized) || isExplicitNewGoalExpression(normalized) else { return false }
        return normalized == pending.newInput
    }

    private static func shouldRestartConfirmedGoalInput(
        _ message: String,
        session: GoalSession,
        currentStage: String
    ) -> Bool {
        let normalized = stripped(message)
        guard !normalized.isEmpty else { return false }
        if isGoalSwitchMenuToken(normalized) || isClarificationAnswerToken(normalized) {
            return false
        }

        let confirming = currentStage == "confirm"
            || session.status == .confirming
            || session.currentResult?.isEmpty == false
        guard confirming else { return false }
        guard isGoalLikeInput(normalized) || isExplicitNewGoalExpression(normalized) else {
            return false
        }
        if ResultClarificationSpecificGoalEngine.detect(userInput: normalized) != nil {
            return false
        }
        if hasConcreteMetricSignal(normalized) {
            return false
        }
        if isResultRefinementOfVisionGoal(
            normalized,
            currentDomainId: session.currentDomainId
        ) {
            return false
        }

        let inputDomain = ResultClarificationPrimaryDomainLibrary.resolveDomain(userInput: normalized)
        return inputDomain.id == session.currentDomainId
            || isSameGoalIdentity(normalized, as: session.currentGoal)
            || isSameGoalIdentity(normalized, as: session.currentResult ?? "")
    }

    private static func shouldStartFreshSessionAfterTerminalHandoff(
        _ message: String,
        session: GoalSession
    ) -> Bool {
        let normalized = stripped(message)
        guard !normalized.isEmpty else { return false }
        guard session.status == .verified else { return false }
        if isGoalSwitchMenuToken(normalized) || isClarificationAnswerToken(normalized) {
            return false
        }
        return isGoalLikeInput(normalized) || isExplicitNewGoalExpression(normalized)
    }

    private static func hasConcreteMetricSignal(_ text: String) -> Bool {
        text.range(of: #"\d+"#, options: .regularExpression) != nil
            || ["万", "元", "斤", "公斤", "kg", "KG", "%", "分", "个", "位", "次", "天", "月"].contains {
                text.localizedCaseInsensitiveContains($0)
            }
    }

    private static func isGoalLikeInput(_ text: String) -> Bool {
        let normalized = stripped(text)
        guard normalized.count >= 4 else { return false }
        if isExplicitNewGoalExpression(normalized) { return true }
        if ResultClarificationClassifier.isCorrectionInput(normalized) { return true }
        let classification = ResultClarificationClassifier.classify(userInput: normalized)
        if !classification.primaryCategory.isEmpty { return true }
        let goalMarkers = ["我要", "我想", "想要", "希望", "目标是", "计划", "打算", "准备", "变成", "成为"]
        return goalMarkers.contains { normalized.localizedCaseInsensitiveContains($0) }
    }

    private static func isSameGoalIdentity(_ lhs: String, as rhs: String) -> Bool {
        let left = identity(for: lhs)
        let right = identity(for: rhs)
        if left.normalizedGoal == right.normalizedGoal { return true }
        return left.domain == right.domain
            && (left.normalizedGoal.contains(right.normalizedGoal)
                || right.normalizedGoal.contains(left.normalizedGoal))
    }

    private static func isResultRefinementOfVisionGoal(
        _ text: String,
        currentDomainId: String
    ) -> Bool {
        let visionDomainIds = ["life_direction", "dream_achievement"]
        guard visionDomainIds.contains(currentDomainId) else { return false }
        let normalized = stripped(text)
        guard !normalized.isEmpty else { return false }
        if GoalClarificationStopGate.passesResultSentenceGate(currentNode: normalized) {
            return true
        }

        let incomingDomainId = ResultClarificationPrimaryDomainLibrary
            .resolveDomain(userInput: normalized)
            .id
        if !visionDomainIds.contains(incomingDomainId) {
            let wealthAnchors = ["钱", "有钱", "赚", "收入", "资产", "存款", "现金流", "负债", "攒", "别墅", "豪宅", "房子", "房产", "买房", "轿车", "车子", "豪车", "汽车", "跑车"]
            return wealthAnchors.contains { normalized.localizedCaseInsensitiveContains($0) }
        }

        let hasMetric = normalized.range(of: #"\d+"#, options: .regularExpression) != nil
            || ["万", "元", "斤", "公斤", "%", "分", "个", "位", "次"].contains {
                normalized.localizedCaseInsensitiveContains($0)
            }
        guard hasMetric else { return false }

        let resultAnchors = [
            "钱", "有钱", "赚", "收入", "资产", "存款", "现金流", "负债", "攒",
            "别墅", "豪宅", "房子", "房产", "买房", "轿车", "车子", "豪车", "汽车", "跑车",
            "减重", "增肌", "体脂", "睡眠", "通过", "获得", "完成", "达到",
            "用户", "客户", "offer", "粉丝",
        ]
        return resultAnchors.contains { normalized.localizedCaseInsensitiveContains($0) }
    }

    private static func isExplicitSwitchCommitExpression(_ text: String) -> Bool {
        let normalized = stripped(text)
        guard !normalized.isEmpty else { return false }
        let commitMarkers = [
            "换成", "改成", "改为", "切换成", "切换到", "就换", "就要这个", "我要这个",
            "就这个", "改为这个", "用这个", "确定切换", "确认切换",
        ]
        return commitMarkers.contains { normalized.localizedCaseInsensitiveContains($0) }
    }

    private static func containsRawSwitchCommitMarker(_ text: String) -> Bool {
        let raw = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let commitMarkers = ["换成", "改成", "改为", "切换成", "切换到"]
        return commitMarkers.contains { raw.localizedCaseInsensitiveContains($0) }
    }

    private static func isClarificationAnswerToken(_ text: String) -> Bool {
        let normalized = text.uppercased()
        return ["A", "B", "C", "D", "E", "确认", "调整", "继续", "返回"].contains(normalized)
    }

    private static func isGoalSwitchMenuToken(_ text: String) -> Bool {
        parseGoalSwitchChoice(text) != .notMenuChoice
    }
}
