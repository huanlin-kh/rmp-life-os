import Foundation

nonisolated enum PlanningLegacyReadOnlyRepositoryErrorCode: String, Equatable, Sendable {
  case readOnly = "READ_ONLY"
  case unavailable = "UNAVAILABLE"
  case goalNotFound = "GOAL_NOT_FOUND"
}

nonisolated struct PlanningLegacyReadOnlyRepositoryError: Error, Equatable, Sendable {
  let code: PlanningLegacyReadOnlyRepositoryErrorCode
  let goalId: String?
}

nonisolated struct PlanningLegacyReadOnlyRepository: PlanningAggregateRepository {
  private let aggregate: PlanningContractAggregate?

  init(mapping: PlanningLegacyUserDefaultsMapping) {
    guard case let .mapped(_, aggregate) = mapping else {
      self.aggregate = nil
      return
    }
    self.aggregate = aggregate
  }

  func save(_ request: PlanningSaveRequest) async throws -> PlanningCommitReceipt {
    throw PlanningLegacyReadOnlyRepositoryError(code: .readOnly, goalId: request.aggregate.id)
  }

  func load(goalId: String) async throws -> PlanningLoadResult {
    guard let aggregate else {
      throw PlanningLegacyReadOnlyRepositoryError(code: .unavailable, goalId: goalId)
    }
    guard aggregate.id == goalId else {
      throw PlanningLegacyReadOnlyRepositoryError(code: .goalNotFound, goalId: goalId)
    }
    return PlanningLoadResult(
      aggregate: aggregate, source: .primary, recoveredFromVersion: nil, warnings: [])
  }

  func list() async throws -> [PlanningGoalSummary] {
    guard let aggregate else {
      throw PlanningLegacyReadOnlyRepositoryError(code: .unavailable, goalId: nil)
    }
    return [PlanningGoalSummary(
      goalId: aggregate.id, aggregateVersion: aggregate.aggregateVersion,
      normalizedText: aggregate.goal.normalizedText, goalStatus: aggregate.goal.status,
      updatedAt: aggregate.goal.updatedAt)]
  }

  func recover(goalId: String) async throws -> PlanningRecoveryResult {
    throw PlanningLegacyReadOnlyRepositoryError(code: .readOnly, goalId: goalId)
  }
}
