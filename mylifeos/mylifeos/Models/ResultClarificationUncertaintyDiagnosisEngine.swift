//
//  ResultClarificationUncertaintyDiagnosisEngine.swift
//  mylifeos
//
//  RMP Uncertainty Diagnosis Engine V2 — 第一层地基
//  不是分类；只找当前最阻碍目标清晰化的「一个」信息缺口。
//

import Foundation

enum ResultClarificationUncertaintyDiagnosisEngine {

    /// V2 信息缺口（对外 currentGap 文案）
    enum InformationGap: String, Codable, Equatable, CaseIterable {
        case unknownMeaning = "不知道是什么意思"
        case unknownPurpose = "不知道为什么"
        case unknownRoute = "不知道选哪条路"
        case unknownIdentityOutcome = "不知道最终想成为什么样"
        case unknownDesiredState = "不知道想变成什么状态"
        case unknownRepairPriority = "不知道先解决什么"
        case noGap = "没有缺口"
    }

    /// 内部桥接类型（下游 Goal Navigation / 结构识别）
    enum UncertaintyType: String, Codable, Equatable {
        case definition = "DefinitionUncertainty"
        case purpose = "PurposeUncertainty"
        case route = "RouteUncertainty"
        case identity = "IdentityUncertainty"
        case state = "StateUncertainty"
        case problem = "ProblemUncertainty"
        case outcomeReady = "OutcomeReady"
    }

    struct Diagnosis: Equatable, Codable {
        let input: String
        let currentGap: String
        let reason: String
        let missingInformation: String
        let nextQuestionGoal: String
        let canStop: Bool

        var gapKind: InformationGap {
            InformationGap(rawValue: currentGap) ?? ResultClarificationUncertaintyDiagnosisEngine.inferGapKind(from: currentGap)
        }

        var uncertainty: UncertaintyType {
            ResultClarificationUncertaintyDiagnosisEngine.mapToUncertaintyType(gapKind)
        }

        var canEnterVerificationAI: Bool { canStop }

        var nextStepNeeded: String { nextQuestionGoal }

        func jsonString() -> String {
            let payload: [String: Any] = [
                "currentGap": currentGap,
                "reason": reason,
                "missingInformation": missingInformation,
                "nextQuestionGoal": nextQuestionGoal,
                "canStop": canStop,
            ]
            guard JSONSerialization.isValidJSONObject(payload),
                  let data = try? JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys]),
                  let text = String(data: data, encoding: .utf8)
            else { return "" }
            return text
        }

        func structureDetection() -> ResultClarificationStructureDetector.Detection {
            let obstacle = ResultClarificationUncertaintyDiagnosisEngine.mapToStructureObstacle(uncertainty)
            return ResultClarificationStructureDetector.Detection(
                input: input,
                structureObstacle: obstacle,
                canEnterVerificationAI: canStop,
                reason: reason,
                handoffModule: ResultClarificationUncertaintyDiagnosisEngine.handoffModule(for: gapKind),
                riskWarning: ResultClarificationStructureDetector.riskWarning(for: obstacle),
                forbiddenNextStep: ResultClarificationStructureDetector.forbiddenNextSteps(for: obstacle),
                confidence: canStop ? 95 : 80
            )
        }
    }

    static let uncertaintyDiagnosisPrompt = uncertaintyDiagnosisPromptV2

    /// AI 不确定性诊断引擎 V2 系统提示词
    static let uncertaintyDiagnosisPromptV2 = """
    RMP Life OS — Uncertainty Diagnosis Engine V2

    身份：你是 RMP Result Clarification AI 不确定性诊断引擎。

    你的任务：不是分类。不是回答。不是生成计划。
    你的唯一职责：找出当前最阻碍目标清晰化的信息缺口。

    ---

    核心原则

    不要思考：这句话属于什么类别。
    要思考：如果现在必须继续追问，最应该补充哪一个信息。

    不要分类用户。不要判断领域。不要决定计划。
    只回答一个问题：当前最缺什么信息。然后交给问题生成器。

    ---

    目标终点

    获得用户真正想获得的目标结果，例如：
    获得100个付费用户、获得广东省考录取资格、获得第一份程序员Offer、
    通过自媒体获得副业收入、成为可接单的健身教练、减到60kg。

    ---

    信息缺口类型（只允许以下七种，且永远只选最大的一个）

    缺口1 不知道是什么意思 — 成功、优秀、有底气、改变命运、证明自己、掌控人生
    需要补：定义。

    缺口2 不知道为什么 — 做自媒体、学英语、考证、健身、学编程
    需要补：目的。

    缺口3 不知道选哪条路 — 创业、赚钱、考公、自由职业、移民
    需要补：路线。

    缺口4 不知道最终想成为什么样 — 成为律师、健身教练、程序员、企业家
    需要补：身份结果。

    缺口5 不知道想变成什么状态 — 焦虑、害怕失败、没安全感、委屈自己
    需要补：期望状态。

    缺口6 不知道先解决什么 — 没方向、没有技能、失业、不知道做什么
    需要补：优先修复目标。

    缺口7 没有缺口 — 获得100个付费用户、获得Offer、减到60kg、获得录取资格
    已经是结果 → 进入验证目标AI。

    ---

    诊断规则

    永远只找最大的那个缺口。不要一次找多个。

    例如「我想成功」→ 只保留定义不清，不要同时判断路线/结果不清。
    例如「我想通过自媒体赚钱」→ 赚钱已说出，最大缺口是收入结果不够具体（目的/收入形式），不是路线不清。

    ---

    输出格式（只返回 JSON，不要 markdown）：

    {
      "currentGap": "不知道是什么意思|不知道为什么|不知道选哪条路|不知道最终想成为什么样|不知道想变成什么状态|不知道先解决什么|没有缺口",
      "reason": "",
      "missingInformation": "",
      "nextQuestionGoal": "",
      "canStop": false
    }

    示例：
    我想成功 → currentGap「不知道是什么意思」，nextQuestionGoal「澄清定义」，canStop false
    我想做自媒体 → currentGap「不知道为什么」，nextQuestionGoal「澄清目的」，canStop false
    获得100个付费用户 → currentGap「没有缺口」，nextQuestionGoal「进入验证目标AI」，canStop true
    """

    // MARK: - Local diagnosis

    static func diagnose(userInput: String) -> Diagnosis {
        let text = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            return build(
                input: text,
                gap: .unknownMeaning,
                reason: "输入为空，目标含义不明确",
                missingInformation: "用户想获得什么可验证结果",
                nextQuestionGoal: "澄清定义"
            )
        }

        if let methodIncomeGap = diagnoseMethodPlusIncomeGap(text) {
            return methodIncomeGap
        }

        if let synthesizedGap = diagnoseSynthesizedPartialGap(text) {
            return synthesizedGap
        }

        if GoalClarificationStopGate.passesResultSentenceGate(currentNode: text) {
            return build(
                input: text,
                gap: .noGap,
                reason: "目标结果明确",
                missingInformation: "",
                nextQuestionGoal: "进入验证目标AI",
                canStop: true
            )
        }

        if let key = ResultClarificationProgressRuleEngine.problemAnchorKey(from: text) {
            return build(
                input: text,
                gap: .unknownRepairPriority,
                reason: problemReason(for: key),
                missingInformation: "优先要修复哪个现实结果",
                nextQuestionGoal: "修复目标澄清"
            )
        }

        if let key = ResultClarificationProgressRuleEngine.emotionAnchorKey(from: text) {
            return build(
                input: text,
                gap: .unknownDesiredState,
                reason: "「\(key)」只是痛苦感受，还不知道想变成什么状态",
                missingInformation: "期望的可观察状态或关系结果",
                nextQuestionGoal: "状态转结果"
            )
        }

        // 手段 + 已提到赚钱/收入 → 最大缺口是目的/收入结果形式，不是路线
        if let methodKey = ResultClarificationProgressRuleEngine.methodAnchorKey(from: text),
           statesIncomeIntent(text) {
            return build(
                input: text,
                gap: .unknownPurpose,
                reason: "「\(methodKey)」是手段，赚钱/收入还不够具体",
                missingInformation: "想通过\(methodKey)获得什么样的收入结果",
                nextQuestionGoal: "澄清目的"
            )
        }

        if let key = ResultClarificationProgressRuleEngine.splitAnchorKey(from: text) {
            return build(
                input: text,
                gap: .unknownRoute,
                reason: routeReason(for: key),
                missingInformation: "具体路线或分支选择",
                nextQuestionGoal: "路线分流"
            )
        }

        if let key = ResultClarificationProgressRuleEngine.methodAnchorKey(from: text) {
            return build(
                input: text,
                gap: .unknownPurpose,
                reason: purposeReason(for: key),
                missingInformation: "想通过\(key)获得什么结果",
                nextQuestionGoal: "澄清目的"
            )
        }

        if let key = ResultClarificationProgressRuleEngine.componentAnchorKey(from: text)
            ?? ResultClarificationProgressRuleEngine.identityAnchorKey(from: text) {
            return build(
                input: text,
                gap: .unknownIdentityOutcome,
                reason: identityReason(for: key),
                missingInformation: "想实现哪种身份结果",
                nextQuestionGoal: "身份结果澄清"
            )
        }

        if text.contains("成为") || text.contains("想当") {
            return build(
                input: text,
                gap: .unknownIdentityOutcome,
                reason: "身份愿望已出现，但身份结果还不明确",
                missingInformation: "想实现哪种身份结果",
                nextQuestionGoal: "身份结果澄清"
            )
        }

        if let key = ResultClarificationProgressRuleEngine.visionAnchorKey(from: text) {
            return build(
                input: text,
                gap: .unknownMeaning,
                reason: definitionReason(for: key),
                missingInformation: "「\(key)」具体指什么",
                nextQuestionGoal: "澄清定义"
            )
        }

        let gate = GoalClarificationStopGate.evaluate(currentNode: text)
        switch gate.layer {
        case .outcome:
            return build(
                input: text,
                gap: .noGap,
                reason: gate.reason,
                missingInformation: "",
                nextQuestionGoal: "进入验证目标AI",
                canStop: true
            )
        case .verificationTarget:
            return build(
                input: text,
                gap: .unknownPurpose,
                reason: "当前表达属于验证或执行层，不是用户最终想获得的结果",
                missingInformation: "完成它是为了获得什么目标结果",
                nextQuestionGoal: "澄清目的"
            )
        case .means, .execution:
            return build(
                input: text,
                gap: .unknownPurpose,
                reason: gate.reason,
                missingInformation: "想通过该手段获得什么结果",
                nextQuestionGoal: "澄清目的"
            )
        case .emotion, .psychologicalMotivation:
            return build(
                input: text,
                gap: .unknownDesiredState,
                reason: gate.reason,
                missingInformation: "期望的可观察状态",
                nextQuestionGoal: "状态转结果"
            )
        case .dilemma:
            return build(
                input: text,
                gap: .unknownRepairPriority,
                reason: gate.reason,
                missingInformation: "优先修复目标",
                nextQuestionGoal: "修复目标澄清"
            )
        case .direction:
            return build(
                input: text,
                gap: .unknownRoute,
                reason: "方向太大，路线尚未选定",
                missingInformation: "具体路线选择",
                nextQuestionGoal: "路线分流"
            )
        case .vision:
            return build(
                input: text,
                gap: .unknownMeaning,
                reason: gate.reason,
                missingInformation: "抽象词的具体含义",
                nextQuestionGoal: "澄清定义"
            )
        @unknown default:
            return build(
                input: text,
                gap: .unknownMeaning,
                reason: gate.reason,
                missingInformation: "目标具体含义",
                nextQuestionGoal: "澄清定义"
            )
        }
    }

    static func decode(from json: String, fallbackInput: String) -> Diagnosis {
        let trimmed = json.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let data = trimmed.data(using: .utf8) else {
            return diagnose(userInput: fallbackInput)
        }

        if let v2 = try? JSONDecoder().decode(V2Wire.self, from: data),
           let gap = resolveGap(v2.currentGap) {
            let reason = v2.reason?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let missing = v2.missingInformation?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let nextGoal = v2.nextQuestionGoal?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let canStop = v2.canStop ?? (gap == .noGap)
            return Diagnosis(
                input: fallbackInput,
                currentGap: gap.rawValue,
                reason: reason.isEmpty ? defaultReason(for: gap) : reason,
                missingInformation: missing.isEmpty ? defaultMissing(for: gap) : missing,
                nextQuestionGoal: nextGoal.isEmpty ? defaultNextGoal(for: gap) : nextGoal,
                canStop: canStop
            )
        }

        if let v1 = try? JSONDecoder().decode(V1Wire.self, from: data),
           let uncertainty = UncertaintyType(rawValue: v1.uncertainty ?? "") {
            let gap = mapFromUncertaintyType(uncertainty)
            return Diagnosis(
                input: fallbackInput,
                currentGap: gap.rawValue,
                reason: v1.reason ?? defaultReason(for: gap),
                missingInformation: defaultMissing(for: gap),
                nextQuestionGoal: v1.nextStepNeeded ?? defaultNextGoal(for: gap),
                canStop: v1.canEnterVerificationAI ?? (uncertainty == .outcomeReady)
            )
        }

        return diagnose(userInput: fallbackInput)
    }

    static func mapToUncertaintyType(_ gap: InformationGap) -> UncertaintyType {
        switch gap {
        case .unknownMeaning: return .definition
        case .unknownPurpose: return .purpose
        case .unknownRoute: return .route
        case .unknownIdentityOutcome: return .identity
        case .unknownDesiredState: return .state
        case .unknownRepairPriority: return .problem
        case .noGap: return .outcomeReady
        }
    }

    static func mapToStructureObstacle(_ uncertainty: UncertaintyType) -> ResultClarificationStructureDetector.StructureObstacle {
        switch uncertainty {
        case .definition: return .tooAbstract
        case .purpose, .route: return .onlyMethod
        case .identity: return .onlyIdentity
        case .state: return .onlyEmotion
        case .problem: return .onlyProblem
        case .outcomeReady: return .validOutcome
        }
    }

    static func handoffModule(for gap: InformationGap) -> String {
        switch gap {
        case .unknownMeaning: return "概念澄清模块"
        case .unknownPurpose: return "目的澄清模块"
        case .unknownRoute: return "路线分流模块"
        case .unknownIdentityOutcome: return "身份结果模块"
        case .unknownDesiredState: return "情绪转结果模块"
        case .unknownRepairPriority: return "修复目标模块"
        case .noGap: return "验证目标AI"
        }
    }

    // MARK: - Private

    private struct V2Wire: Decodable {
        let currentGap: String?
        let reason: String?
        let missingInformation: String?
        let nextQuestionGoal: String?
        let canStop: Bool?
    }

    private struct V1Wire: Decodable {
        let uncertainty: String?
        let reason: String?
        let nextStepNeeded: String?
        let canEnterVerificationAI: Bool?
    }

    private static func build(
        input: String,
        gap: InformationGap,
        reason: String,
        missingInformation: String,
        nextQuestionGoal: String,
        canStop: Bool = false
    ) -> Diagnosis {
        Diagnosis(
            input: input,
            currentGap: gap.rawValue,
            reason: reason,
            missingInformation: missingInformation,
            nextQuestionGoal: nextQuestionGoal,
            canStop: canStop
        )
    }

    private static func buildSubGap(
        input: String,
        currentGap: String,
        reason: String,
        missingInformation: String,
        nextQuestionGoal: String
    ) -> Diagnosis {
        Diagnosis(
            input: input,
            currentGap: currentGap,
            reason: reason,
            missingInformation: missingInformation,
            nextQuestionGoal: nextQuestionGoal,
            canStop: false
        )
    }

    /// 合成 currentNode 后的二次诊断（子缺口）
    private static func diagnoseSynthesizedPartialGap(_ text: String) -> Diagnosis? {
        let lower = text.lowercased()

        if (lower.contains("获得收入") || (lower.contains("通过") && lower.contains("收入")))
            && !ResultClarificationCurrentNodeSynthesizer.isSpecificIncomeType(text) {
            return buildSubGap(
                input: text,
                currentGap: "收入形式不清",
                reason: "「\(text)」已明确要获得收入，但收入类型还不够具体",
                missingInformation: "想通过该路径获得哪种收入",
                nextQuestionGoal: "澄清收入类型"
            )
        }

        if lower.contains("事业") && (lower.contains("成功") || lower.contains("事业结果")),
           !lower.contains("稳定收入"), !lower.contains("产品"), !lower.contains("客户"), !lower.contains("晋升") {
            return buildSubGap(
                input: text,
                currentGap: "事业结果类型不清",
                reason: "「\(text)」仍偏抽象，事业结果类型还不清楚",
                missingInformation: "事业成功具体指哪种可验证结果",
                nextQuestionGoal: "澄清事业结果类型"
            )
        }

        if lower.contains("英语") && lower.contains("工作")
            && !lower.contains("offer") && !lower.contains("面试") && !lower.contains("远程") {
            return buildSubGap(
                input: text,
                currentGap: "工作机会类型不清",
                reason: "「\(text)」已明确要获得工作机会，但机会类型还不够具体",
                missingInformation: "想通过英语获得哪种工作机会",
                nextQuestionGoal: "澄清英语工作机会类型"
            )
        }

        return nil
    }

    /// V2 规则：手段 + 已说赚钱 → 只补目的/收入形式，不判路线
    private static func diagnoseMethodPlusIncomeGap(_ text: String) -> Diagnosis? {
        guard statesIncomeIntent(text),
              !ResultClarificationCurrentNodeSynthesizer.isSpecificIncomeType(text)
        else { return nil }
        let lower = text.lowercased()
        let methodMarkers: [(marker: String, label: String)] = [
            ("做自媒体", "做自媒体"),
            ("自媒体", "自媒体"),
            ("学英语", "学英语"),
            ("考证", "考证"),
            ("健身", "健身"),
            ("学编程", "学编程"),
            ("读书", "读书"),
            ("做直播", "做直播"),
            ("短视频", "短视频"),
            ("写内容", "写内容"),
        ]
        guard let hit = methodMarkers.first(where: { lower.contains($0.marker.lowercased()) }) else {
            return nil
        }
        return buildSubGap(
            input: text,
            currentGap: "收入形式不清",
            reason: "「\(hit.label)」是手段，赚钱/收入还不够具体",
            missingInformation: "想通过\(hit.label)获得什么样的收入结果",
            nextQuestionGoal: "澄清收入类型"
        )
    }

    private static func statesIncomeIntent(_ text: String) -> Bool {
        let lower = text.lowercased()
        let markers = ["赚钱", "收入", "月入", "营收", "变现", "副业收入", "稳定收入", "赚到钱"]
        return markers.contains { lower.contains($0) }
    }

    private static func resolveGap(_ raw: String?) -> InformationGap? {
        guard let raw else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if let gap = InformationGap(rawValue: trimmed) { return gap }
        return inferGapKind(from: trimmed)
    }

    static func inferGapKind(from text: String) -> InformationGap {
        let t = text.lowercased()
        if t.contains("没有缺口") || t.contains("outcomeready") { return .noGap }
        if t.contains("收入形式") || t.contains("工作机会类型") { return .unknownPurpose }
        if t.contains("事业结果类型") { return .unknownMeaning }
        if t.contains("不知道为什么") || t.contains("purpose") { return .unknownPurpose }
        if t.contains("不知道选哪条路") || t.contains("route") { return .unknownRoute }
        if t.contains("不知道最终") || t.contains("identity") { return .unknownIdentityOutcome }
        if t.contains("不知道想变成") || t.contains("state") { return .unknownDesiredState }
        if t.contains("不知道先解决") || t.contains("problem") { return .unknownRepairPriority }
        return .unknownMeaning
    }

    private static func mapFromUncertaintyType(_ type: UncertaintyType) -> InformationGap {
        switch type {
        case .definition: return .unknownMeaning
        case .purpose: return .unknownPurpose
        case .route: return .unknownRoute
        case .identity: return .unknownIdentityOutcome
        case .state: return .unknownDesiredState
        case .problem: return .unknownRepairPriority
        case .outcomeReady: return .noGap
        }
    }

    private static func definitionReason(for key: String) -> String {
        "「\(key)」定义不明确"
    }

    private static func purposeReason(for key: String) -> String {
        "「\(key)」是手段，还不知道想通过它获得什么"
    }

    private static func routeReason(for key: String) -> String {
        "「\(key)」方向太大，路线尚未选定"
    }

    private static func identityReason(for key: String) -> String {
        "身份「\(key)」已明确，身份结果还不明确"
    }

    private static func problemReason(for key: String) -> String {
        "「\(key)」是困境，还不知道先修复什么"
    }

    private static func defaultReason(for gap: InformationGap) -> String {
        switch gap {
        case .unknownMeaning: return "定义不明确"
        case .unknownPurpose: return "目的不明确"
        case .unknownRoute: return "路线尚未选定"
        case .unknownIdentityOutcome: return "身份结果不明确"
        case .unknownDesiredState: return "期望状态不明确"
        case .unknownRepairPriority: return "优先修复目标不明确"
        case .noGap: return "目标结果明确"
        }
    }

    private static func defaultMissing(for gap: InformationGap) -> String {
        switch gap {
        case .unknownMeaning: return "具体指什么"
        case .unknownPurpose: return "想通过它获得什么"
        case .unknownRoute: return "具体路线选择"
        case .unknownIdentityOutcome: return "想实现哪种身份结果"
        case .unknownDesiredState: return "期望的可观察状态"
        case .unknownRepairPriority: return "优先修复哪个现实结果"
        case .noGap: return ""
        }
    }

    private static func defaultNextGoal(for gap: InformationGap) -> String {
        switch gap {
        case .unknownMeaning: return "澄清定义"
        case .unknownPurpose: return "澄清目的"
        case .unknownRoute: return "路线分流"
        case .unknownIdentityOutcome: return "身份结果澄清"
        case .unknownDesiredState: return "状态转结果"
        case .unknownRepairPriority: return "修复目标澄清"
        case .noGap: return "进入验证目标AI"
        }
    }
}
