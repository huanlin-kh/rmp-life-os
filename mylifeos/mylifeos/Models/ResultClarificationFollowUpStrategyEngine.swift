//
//  ResultClarificationFollowUpStrategyEngine.swift
//  mylifeos
//
//  追问策略引擎：运行时根据语义层级生成追问，不依赖案例库匹配。
//  案例库仅用于训练与回归；线上路径 = 分类器 → 规则评估 → 本引擎 → 状态机 → 收敛器。
//

import Foundation

enum ResultClarificationFollowUpStrategyEngine {

  struct FirstRoundPlan: Equatable {
    let engineCategory: String
    let productDomain: String
    let goalLevel: ResultClarificationRuleEngine.GoalLevel
    let goalType: String
    let options: [String]
    let questionLead: String
    let reason: String
  }

  /// 是否应由规则/策略引擎驱动首轮（而非案例库候选）
  static func shouldUseRuleEngineFirst(
    userInput: String,
    evaluation: ResultClarificationRuleEngine.Evaluation
  ) -> Bool {
    guard evaluation.followUpOptions.count >= 2 else { return false }
    switch evaluation.goalLevel {
    case .emotion, .vision, .means, .dilemma, .direction:
      return true
    case .target:
      return evaluation.productDomain == .exam
        || ResultClarificationRuleEngine.containsAbstractExpression(userInput)
    default:
      return ResultClarificationRuleEngine.containsAbstractExpression(userInput)
        || ResultClarificationRuleEngine.containsVagueResult(userInput)
    }
  }

  /// 规则引擎兜底：当 planFirstRound 未命中时，用 evaluate 非人生方向结果生成首轮追问。
  static func planFromEvaluation(userInput: String) -> FirstRoundPlan? {
    let evaluation = ResultClarificationRuleEngine.evaluate(userInput: userInput)
    guard evaluation.engineCategory != "人生方向", evaluation.followUpOptions.count >= 2 else { return nil }
    let label = ResultClarificationRuleEngine.strippedLabel(from: userInput)
    let lead = questionLead(for: evaluation.goalLevel, label: label, userInput: userInput)
    return FirstRoundPlan(
      engineCategory: evaluation.engineCategory,
      productDomain: evaluation.productDomain.rawValue,
      goalLevel: evaluation.goalLevel,
      goalType: evaluation.interactionNode?.rawValue ?? evaluation.goalType.rawValue,
      options: userFacingOptions(from: Array(evaluation.followUpOptions.prefix(4))),
      questionLead: lead,
      reason: evaluation.reason
    )
  }

  /// 用户可见选项：去掉执行级禁词（规则引擎 evaluate 仍保留完整选项供回归校验）
  static func userFacingOptions(from options: [String]) -> [String] {
    options.map { option in
      switch option {
      case "选品": return "商品验证"
      default: return option
      }
    }
  }

  static func planFirstRound(userInput: String) -> FirstRoundPlan? {
    if let library = ResultClarificationPrimaryDomainLibrary.firstRoundPlan(userInput: userInput) {
      return firstRoundPlan(from: library)
    }

    let decision = ResultClarificationLocalDecisionEngine.decide(userInput: userInput)
    guard decision.nature != .execution, decision.options.count >= 2 else {
      return planFirstRoundLegacy(userInput: userInput)
    }

    let evaluation = ResultClarificationRuleEngine.evaluate(userInput: userInput)
    let goalLevel = decision.plan.map {
      mapProgressNodeType($0.nodeType, fallback: evaluation.goalLevel)
    } ?? evaluation.goalLevel

    return FirstRoundPlan(
      engineCategory: evaluation.engineCategory,
      productDomain: evaluation.productDomain.rawValue,
      goalLevel: goalLevel,
      goalType: decision.nature.rawValue,
      options: userFacingOptions(from: Array(decision.options.prefix(4))),
      questionLead: decision.questionLead,
      reason: "DecisionEngine：\(decision.action.rawValue) · \(decision.reason)"
    )
  }

  private static func firstRoundPlan(
    from library: ResultClarificationPrimaryDomainLibrary.CandidatePlan
  ) -> FirstRoundPlan {
    let goalLevel: ResultClarificationRuleEngine.GoalLevel
    switch library.interceptor {
    case .vision: goalLevel = .vision
    case .method: goalLevel = .means
    case .domain: goalLevel = .result
    }
    return FirstRoundPlan(
      engineCategory: library.domain.legacyEngineCategory,
      productDomain: library.domain.displayName,
      goalLevel: goalLevel,
      goalType: library.patternId,
      options: userFacingOptions(from: library.options),
      questionLead: library.questionLead,
      reason: "结果候选库：\(library.domain.displayName) · \(library.gapLabel)"
    )
  }

  private static func planFirstRoundLegacy(userInput: String) -> FirstRoundPlan? {
    if let progress = ResultClarificationProgressRuleEngine.planFirstRound(userInput: userInput),
       progress.options.count >= 2 {
      let evaluation = ResultClarificationRuleEngine.evaluate(userInput: userInput)
      let goalLevel = mapProgressNodeType(progress.nodeType, fallback: evaluation.goalLevel)
      return FirstRoundPlan(
        engineCategory: evaluation.engineCategory,
        productDomain: evaluation.productDomain.rawValue,
        goalLevel: goalLevel,
        goalType: evaluation.interactionNode?.rawValue ?? evaluation.goalType.rawValue,
        options: userFacingOptions(from: Array(progress.options.prefix(4))),
        questionLead: progress.questionLead,
        reason: "ProgressRuleEngine：\(progress.outputMode.rawValue)"
      )
    }

    let evaluation = ResultClarificationRuleEngine.evaluate(userInput: userInput)
    guard evaluation.followUpOptions.count >= 2 else { return nil }

    let corpus = userInput.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    let useRule: Bool
    if evaluation.engineCategory == "人生方向" {
      useRule = shouldUseRuleEngineFirst(userInput: userInput, evaluation: evaluation)
            || ResultClarificationRuleEngine.containsAbstractExpression(userInput)
            || ResultClarificationClassifier.isVagueAbstractGoal(corpus)
    } else {
      useRule = true
    }
    guard useRule else { return nil }

    let label = ResultClarificationRuleEngine.strippedLabel(from: userInput)
    let lead = questionLead(for: evaluation.goalLevel, label: label, userInput: userInput)

    return FirstRoundPlan(
      engineCategory: evaluation.engineCategory,
      productDomain: evaluation.productDomain.rawValue,
      goalLevel: evaluation.goalLevel,
      goalType: evaluation.interactionNode?.rawValue ?? evaluation.goalType.rawValue,
      options: userFacingOptions(from: Array(evaluation.followUpOptions.prefix(4))),
      questionLead: lead,
      reason: evaluation.reason
    )
  }

  static func buildReply(plan: FirstRoundPlan) -> String {
    let letters = ["A", "B", "C", "D"]
    let block = plan.options.prefix(letters.count).enumerated()
      .map { "\(letters[$0.offset]) \($0.element)" }
      .joined(separator: "\n")
    return """
    \(plan.questionLead)
    \(block)
    E 以上都不是
    """
  }

  private static func mapProgressNodeType(
    _ type: ResultClarificationProgressRuleEngine.NodeType,
    fallback: ResultClarificationRuleEngine.GoalLevel
  ) -> ResultClarificationRuleEngine.GoalLevel {
    switch type {
    case .vision: return .vision
    case .direction, .target: return .direction
    case .result, .verification, .desiredResult, .repairGoal: return .result
    case .method: return .means
    case .emotion, .desiredState: return .emotion
    case .problem: return .dilemma
    case .component: return .target
    }
  }

  private static func questionLead(
    for level: ResultClarificationRuleEngine.GoalLevel,
    label: String,
    userInput: String
  ) -> String {
    switch level {
    case .emotion:
      if userInput.contains("底气") {
        return "当你说「有底气」时，你更接近哪一种底气？"
      }
      return "当你说「\(label)」时，你更接近哪一种结果状态？"
    case .vision:
      return "当你说「\(label)」时，你更接近哪一种可验证方向？"
    case .means:
      return "你更想通过这件事获得哪种结果？"
    case .dilemma:
      return "你当前更接近哪一种取舍？"
    default:
      return "当你说「\(label)」时，你更接近："
    }
  }
}
