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
  private enum Backing: Sendable {
    case snapshot(PlanningContractAggregate?)
    case repository(any PlanningAggregateRepository)
  }

  private let backing: Backing

  init(mapping: PlanningLegacyUserDefaultsMapping) {
    guard case let .mapped(_, aggregate) = mapping else {
      backing = .snapshot(nil)
      return
    }
    backing = .snapshot(aggregate)
  }

  init(repository: any PlanningAggregateRepository) {
    backing = .repository(repository)
  }

  func save(_ request: PlanningSaveRequest) async throws -> PlanningCommitReceipt {
    throw PlanningLegacyReadOnlyRepositoryError(code: .readOnly, goalId: request.aggregate.id)
  }

  func load(goalId: String) async throws -> PlanningLoadResult {
    switch backing {
    case let .snapshot(aggregate):
      guard let aggregate else {
        throw PlanningLegacyReadOnlyRepositoryError(code: .unavailable, goalId: goalId)
      }
      guard aggregate.id == goalId else {
        throw PlanningLegacyReadOnlyRepositoryError(code: .goalNotFound, goalId: goalId)
      }
      return PlanningLoadResult(
        aggregate: aggregate, source: .primary, recoveredFromVersion: nil, warnings: [])
    case let .repository(repository):
      return try await repository.load(goalId: goalId)
    }
  }

  func list() async throws -> [PlanningStoredGoalSummary] {
    switch backing {
    case let .snapshot(aggregate):
      guard let aggregate else {
        throw PlanningLegacyReadOnlyRepositoryError(code: .unavailable, goalId: nil)
      }
      return [PlanningStoredGoalSummary(
        goalId: aggregate.id, aggregateVersion: aggregate.aggregateVersion,
        normalizedText: aggregate.goal.normalizedText, goalStatus: aggregate.goal.status,
        updatedAt: aggregate.goal.updatedAt)]
    case let .repository(repository):
      return try await repository.list()
    }
  }

  func recover(goalId: String) async throws -> PlanningRecoveryResult {
    throw PlanningLegacyReadOnlyRepositoryError(code: .readOnly, goalId: goalId)
  }
}
