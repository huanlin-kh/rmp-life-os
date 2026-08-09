import CryptoKit
import Foundation

nonisolated struct PlanningLegacyFilePersistedSelection: Equatable, Sendable {
  let selectedGoalId: String
  let candidateSetFingerprint: String
}

nonisolated enum PlanningLegacyFileSelection: Equatable, Sendable {
  case noEligible(completedGoalIds: [String])
  case selected(
    descriptor: PlanningSwiftDataSourceDescriptor,
    aggregate: PlanningContractAggregate,
    completedGoalIds: [String]
  )
  case selectionConflict(
    candidateSourceIds: [String],
    candidateSetFingerprint: String,
    completedGoalIds: [String]
  )
  case candidateSetDrift(
    persistedSelectedGoalId: String,
    persistedCandidateSetFingerprint: String,
    observedCandidateSetFingerprint: String?,
    candidateSourceIds: [String]
  )
}

nonisolated enum PlanningLegacyFileSourceError: Error, Equatable, Sendable {
  case duplicateGoalSummary(goalId: String)
  case loadListMismatch(goalId: String)
  case corruptGoal(goalId: String)
}

nonisolated struct PlanningLegacyFileSource: Sendable {
  private struct Candidate: Sendable {
    let aggregate: PlanningContractAggregate
    let sourceId: String
    let sourceFingerprint: String
    let eventHistoryFingerprint: String
    let semanticIdentity: PlanningSwiftDataSemanticIdentity
  }

  private struct CandidateFingerprintSeed: Encodable {
    let sourceId: String
    let goalId: String
    let goalStatus: String
    let aggregateVersion: Int
    let sourceFingerprint: String
  }

  private let repository: any PlanningAggregateRepository

  init(repository: any PlanningAggregateRepository) {
    self.repository = repository
  }

  func fallbackRepository() async -> any PlanningAggregateRepository {
    repository
  }

  func scan(
    legacySemanticIdentity: PlanningSwiftDataSemanticIdentity? = nil,
    persistedSelection: PlanningLegacyFilePersistedSelection? = nil
  ) async throws -> PlanningLegacyFileSelection {
    let summaries = try await repository.list()
    try rejectDuplicateSummaries(summaries)

    var candidates: [Candidate] = []
    var completedGoalIds: [String] = []
    for summary in summaries {
      let loaded = try await repository.load(goalId: summary.goalId)
      let aggregate = loaded.aggregate
      guard summaryMatchesAggregate(summary, aggregate: aggregate) else {
        throw PlanningLegacyFileSourceError.loadListMismatch(goalId: summary.goalId)
      }
      do {
        try PlanningSwiftDataCodec.validateAggregateBoundary(aggregate)
      } catch {
        throw PlanningLegacyFileSourceError.corruptGoal(goalId: summary.goalId)
      }
      guard eventHistoryIsContiguous(aggregate) else {
        throw PlanningLegacyFileSourceError.corruptGoal(goalId: summary.goalId)
      }
      if aggregate.goal.status == .completed {
        completedGoalIds.append(aggregate.id)
      } else {
        candidates.append(try makeCandidate(aggregate))
      }
    }

    completedGoalIds.sort(by: unicodeScalarLess)
    guard !candidates.isEmpty else {
      if let persistedSelection {
        return .candidateSetDrift(
          persistedSelectedGoalId: persistedSelection.selectedGoalId,
          persistedCandidateSetFingerprint: persistedSelection.candidateSetFingerprint,
          observedCandidateSetFingerprint: nil,
          candidateSourceIds: [])
      }
      return .noEligible(completedGoalIds: completedGoalIds)
    }
    candidates.sort { unicodeScalarLess($0.sourceId, $1.sourceId) }
    let candidateSetFingerprint = try fingerprintCandidateSet(candidates)
    let descriptors = try candidates.map {
      try makeDescriptor($0, candidateSetFingerprint: candidateSetFingerprint)
    }
    let candidateSourceIds = descriptors.map(\.sourceId)

    if let persistedSelection,
       persistedSelection.candidateSetFingerprint != candidateSetFingerprint {
      return .candidateSetDrift(
        persistedSelectedGoalId: persistedSelection.selectedGoalId,
        persistedCandidateSetFingerprint: persistedSelection.candidateSetFingerprint,
        observedCandidateSetFingerprint: candidateSetFingerprint,
        candidateSourceIds: candidateSourceIds)
    }

    let bestRank = descriptors.map { statusRank($0.goalStatus) }.min()!
    let tied = descriptors.filter { statusRank($0.goalStatus) == bestRank }
    let selectedDescriptor: PlanningSwiftDataSourceDescriptor?
    if tied.count == 1 {
      selectedDescriptor = tied[0]
    } else if let legacySemanticIdentity {
      let matches = tied.filter { $0.semanticIdentity == legacySemanticIdentity }
      selectedDescriptor = matches.count == 1 ? matches[0] : nil
    } else {
      selectedDescriptor = nil
    }

    guard let selectedDescriptor else {
      return .selectionConflict(
        candidateSourceIds: tied.map(\.sourceId),
        candidateSetFingerprint: candidateSetFingerprint,
        completedGoalIds: completedGoalIds)
    }
    if let persistedSelection,
       persistedSelection.selectedGoalId != selectedDescriptor.goalId {
      return .candidateSetDrift(
        persistedSelectedGoalId: persistedSelection.selectedGoalId,
        persistedCandidateSetFingerprint: persistedSelection.candidateSetFingerprint,
        observedCandidateSetFingerprint: candidateSetFingerprint,
        candidateSourceIds: candidateSourceIds)
    }
    guard let selected = candidates.first(where: { $0.sourceId == selectedDescriptor.sourceId }) else {
      throw PlanningLegacyFileSourceError.corruptGoal(goalId: selectedDescriptor.goalId)
    }
    return .selected(
      descriptor: selectedDescriptor,
      aggregate: selected.aggregate,
      completedGoalIds: completedGoalIds)
  }

  static func semanticIdentity(
    for aggregate: PlanningContractAggregate
  ) throws -> PlanningSwiftDataSemanticIdentity {
    do {
      try PlanningSwiftDataCodec.validateAggregateBoundary(aggregate)
      let encoded = try JSONEncoder().encode(aggregate)
      guard let object = try JSONSerialization.jsonObject(with: encoded) as? [String: Any] else {
        throw PlanningLegacyFileSourceError.corruptGoal(goalId: aggregate.id)
      }
      return PlanningSwiftDataSemanticIdentity(
        normalizedGoalText: aggregate.goal.normalizedText,
        goalFingerprint: sha256(Data(aggregate.goal.normalizedText.utf8)),
        architectureAndStageIdentity:
          PlanningSwiftDataMigrationContractValidator.deriveArchitectureAndStageIdentity(
            aggregate: object))
    } catch let error as PlanningLegacyFileSourceError {
      throw error
    } catch {
      throw PlanningLegacyFileSourceError.corruptGoal(goalId: aggregate.id)
    }
  }

  private func makeCandidate(_ aggregate: PlanningContractAggregate) throws -> Candidate {
    do {
      return Candidate(
        aggregate: aggregate,
        sourceId: "file_repository:\(aggregate.id)",
        sourceFingerprint: Self.sha256(
          try PlanningSwiftDataCodec.canonicalAggregateData(aggregate)),
        eventHistoryFingerprint: Self.sha256(try canonicalEventData(aggregate.events)),
        semanticIdentity: try Self.semanticIdentity(for: aggregate))
    } catch let error as PlanningLegacyFileSourceError {
      throw error
    } catch {
      throw PlanningLegacyFileSourceError.corruptGoal(goalId: aggregate.id)
    }
  }

  private func makeDescriptor(
    _ candidate: Candidate,
    candidateSetFingerprint: String
  ) throws -> PlanningSwiftDataSourceDescriptor {
    let aggregate = candidate.aggregate
    let descriptor = PlanningSwiftDataSourceDescriptor(
      schemaVersion: "1.0.0",
      sourceKind: .fileRepository,
      sourceId: candidate.sourceId,
      sourceFingerprint: candidate.sourceFingerprint,
      candidateSetFingerprint: candidateSetFingerprint,
      eventHistoryFingerprint: candidate.eventHistoryFingerprint,
      eventCount: aggregate.events.count,
      lastEventAggregateVersion: aggregate.aggregateVersion,
      goalId: aggregate.id,
      goalStatus: aggregate.goal.status,
      aggregateVersion: aggregate.aggregateVersion,
      validity: "valid",
      semanticIdentity: candidate.semanticIdentity)
    guard try descriptorIsValid(descriptor, aggregate: aggregate) else {
      throw PlanningLegacyFileSourceError.corruptGoal(goalId: aggregate.id)
    }
    return descriptor
  }

  private func descriptorIsValid(
    _ descriptor: PlanningSwiftDataSourceDescriptor,
    aggregate: PlanningContractAggregate
  ) throws -> Bool {
    let request = PlanningSwiftDataImportRequest(
      schemaVersion: "1.0.0",
      migrationId: "legacy-file-source-validation:\(aggregate.id)",
      source: descriptor,
      aggregate: aggregate,
      expectedDestinationFingerprint: descriptor.sourceFingerprint,
      rowOwnershipField: "migrationId")
    return PlanningSwiftDataMigrationContractValidator.validateImportRequest(request).ok
  }

  private func fingerprintCandidateSet(_ candidates: [Candidate]) throws -> String {
    let seeds = candidates.map {
      CandidateFingerprintSeed(
        sourceId: $0.sourceId,
        goalId: $0.aggregate.id,
        goalStatus: $0.aggregate.goal.status.rawValue,
        aggregateVersion: $0.aggregate.aggregateVersion,
        sourceFingerprint: $0.sourceFingerprint)
    }
    return Self.sha256(try canonicalEncoder.encode(seeds))
  }

  private func canonicalEventData(_ events: [PlanningJSONValue]) throws -> Data {
    let sorted = events.sorted {
      unicodeScalarLess(jsonID($0), jsonID($1))
    }
    return try canonicalEncoder.encode(sorted)
  }

  private func rejectDuplicateSummaries(_ summaries: [PlanningStoredGoalSummary]) throws {
    var seen = Set<String>()
    for summary in summaries where !seen.insert(summary.goalId).inserted {
      throw PlanningLegacyFileSourceError.duplicateGoalSummary(goalId: summary.goalId)
    }
  }

  private func summaryMatchesAggregate(
    _ summary: PlanningStoredGoalSummary,
    aggregate: PlanningContractAggregate
  ) -> Bool {
    summary.goalId == aggregate.id
      && summary.aggregateVersion == aggregate.aggregateVersion
      && summary.normalizedText == aggregate.goal.normalizedText
      && summary.goalStatus == aggregate.goal.status
      && summary.updatedAt == aggregate.goal.updatedAt
  }

  private func statusRank(_ status: PlanningGoalStatus) -> Int {
    switch status {
    case .active: return 0
    case .readyForPositioning: return 1
    case .analyzing: return 2
    case .draft: return 3
    case .paused: return 4
    case .completed: return Int.max
    }
  }

  private func eventAggregateVersion(_ event: PlanningJSONValue) -> Int? {
    guard case let .object(object) = event,
          case let .number(raw)? = object["aggregateVersion"],
          raw.isFinite,
          raw.rounded() == raw else { return nil }
    return Int(raw)
  }

  private func eventHistoryIsContiguous(_ aggregate: PlanningContractAggregate) -> Bool {
    guard aggregate.events.count == aggregate.aggregateVersion else { return false }
    return aggregate.events.enumerated().allSatisfy { offset, event in
      guard case let .object(object) = event,
            case let .string(aggregateId)? = object["aggregateId"] else { return false }
      return aggregateId == aggregate.id && eventAggregateVersion(event) == offset + 1
    }
  }

  private func jsonID(_ value: PlanningJSONValue) -> String {
    guard case let .object(object) = value,
          case let .string(id)? = object["id"] else { return "" }
    return id
  }

  private var canonicalEncoder: JSONEncoder {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    return encoder
  }

  private func unicodeScalarLess(_ left: String, _ right: String) -> Bool {
    left.unicodeScalars.lexicographicallyPrecedes(right.unicodeScalars) { $0.value < $1.value }
  }

  private static func sha256(_ data: Data) -> String {
    SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
  }
}
