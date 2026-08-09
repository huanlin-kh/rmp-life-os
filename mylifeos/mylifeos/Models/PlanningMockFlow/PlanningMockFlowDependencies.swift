import Foundation

nonisolated struct PlanningMockRequest: Equatable, Sendable {
    let metadata: PlanningMockRequestMetadata
    let payload: PlanningJSONValue
}

protocol PlanningMockGenerating: Sendable {
    func generate(_ request: PlanningMockRequest) async throws -> PlanningMockCandidateEnvelope
}

protocol PlanningClock: Sendable {
    func nowISO8601() -> String
    func wait(milliseconds: Int) async throws
}

protocol PlanningMockTodayActionLinking: Sendable {
    func createTaskItemID(stepId: String, requestId: String) async throws -> String
}

@MainActor
protocol PlanningAggregateProjectionPublishing {
    func publish(_ aggregate: PlanningContractAggregate)
}

@MainActor
struct PlanningNoOpAggregateProjectionPublisher: PlanningAggregateProjectionPublishing {
    func publish(_ aggregate: PlanningContractAggregate) {}
}

#if os(iOS) || PLANNING_SWIFTDATA_COORDINATOR_COMPOSITION_TESTING
@MainActor
struct PlanningCoordinatorAggregateProjectionAdapter: PlanningAggregateProjectionPublishing {
    private let publisher: any ExpeditionBlueprintAuthoritativeProjectionPublishing

    init(
        publisher: (any ExpeditionBlueprintAuthoritativeProjectionPublishing)? = nil
    ) {
        self.publisher = publisher ?? PlanningCoordinatorExpeditionProjectionCapability.publisher
    }

    func publish(_ aggregate: PlanningContractAggregate) {
        publisher.publish(Self.snapshot(from: aggregate))
    }

    private static func snapshot(
        from aggregate: PlanningContractAggregate
    ) -> ExpeditionTerritorySnapshot {
        var snapshot = ExpeditionTerritorySnapshot.empty()
        snapshot.customDisplayName = aggregate.goal.originalText
        snapshot.ultimateGoal = aggregate.goal.originalText

        guard let activeRoadmapVersionID = aggregate.goal.activeRoadmapVersionId,
              let activeRoadmapVersion = aggregate.roadmapVersions.first(where: {
                  $0.id == activeRoadmapVersionID
              }),
              let activeRoadmap = aggregate.roadmaps.first(where: {
                  $0.id == activeRoadmapVersion.roadmapId
                      && $0.versionId == activeRoadmapVersion.id
              }) else {
            return snapshot
        }

        let orderedStages = aggregate.stages.filter {
            $0.roadmapId == activeRoadmap.id
        }.sorted { lhs, rhs in
            lhs.order == rhs.order ? lhs.id < rhs.id : lhs.order < rhs.order
        }
        snapshot.pathMilestones = orderedStages.map(\.title)

        if let session = aggregate.positioningSessions.filter({
            $0.roadmapVersionId == activeRoadmapVersion.id && $0.status == .resolved
        }).max(by: { lhs, rhs in
            lhs.updatedAt == rhs.updatedAt ? lhs.id < rhs.id : lhs.updatedAt < rhs.updatedAt
        }),
           let currentStageID = session.currentStageId,
           let current = orderedStages.first(where: { $0.id == currentStageID }) {
            let completedStageIDs = Set(session.completedStageIds)
            let upcomingStageIDs = Set(session.upcomingStageIds)
            snapshot.startingPointPosition = StartingPointCurrentPosition(
                currentMilestone: current.title,
                completed: orderedStages.filter {
                    completedStageIDs.contains($0.id)
                }.map(\.title),
                uncompleted: orderedStages.filter {
                    upcomingStageIDs.contains($0.id)
                }.map(\.title),
                confidence: session.confidence ?? 0
            )
        }

        if let activeQuest = aggregate.quests.first(where: {
            $0.roadmapVersionId == activeRoadmapVersion.id && $0.status == .active
        }) {
            snapshot.generatedLevels = aggregate.milestones.filter {
                $0.questId == activeQuest.id
            }.sorted { lhs, rhs in
                lhs.order == rhs.order ? lhs.id < rhs.id : lhs.order < rhs.order
            }.map { milestone in
                let steps = aggregate.steps.filter {
                    $0.milestoneId == milestone.id
                }.sorted { lhs, rhs in
                    lhs.order == rhs.order ? lhs.id < rhs.id : lhs.order < rhs.order
                }
                return ExpeditionGeneratedLevel(
                    order: milestone.order,
                    title: milestone.title,
                    detail: milestone.objective,
                    estimatedMinutes: max(1, steps.reduce(0) { $0 + $1.estimatedMinutes }),
                    milestoneSteps: steps.isEmpty ? nil : steps.map(\.title)
                )
            }
        }

        return snapshot
    }
}
#else
@MainActor
struct PlanningCoordinatorAggregateProjectionAdapter: PlanningAggregateProjectionPublishing {
    func publish(_ aggregate: PlanningContractAggregate) {}
}

private nonisolated struct PlanningStandaloneUnavailableRepository: PlanningAggregateRepository {
    func save(_ request: PlanningSaveRequest) async throws -> PlanningCommitReceipt {
        throw error(goalId: request.aggregate.id)
    }

    func load(goalId: String) async throws -> PlanningLoadResult {
        throw error(goalId: goalId)
    }

    func list() async throws -> [PlanningStoredGoalSummary] {
        throw error(goalId: nil)
    }

    func recover(goalId: String) async throws -> PlanningRecoveryResult {
        throw error(goalId: goalId)
    }

    private func error(goalId: String?) -> PlanningPersistenceError {
        PlanningPersistenceError(
            code: .ioOperationFailed,
            context: PlanningPersistenceSafeContext(
                goalId: goalId, artifactId: nil, expectedVersion: nil,
                actualVersion: nil, recoveredFromVersion: nil
            )
        )
    }
}

@MainActor
enum PlanningPersistenceProductionComposition {
    static func makeRepository() -> any PlanningAggregateRepository {
        PlanningStandaloneUnavailableRepository()
    }
}
#endif

nonisolated enum PlanningMockRuntimeError: Error, Equatable, Sendable {
    case scenarioNotFound
    case emptyCandidate
    case malformedCandidate
    case timedOut
    case staleResponse
    case invalidPresentation
    case saveFailed
}

struct PlanningSystemClock: PlanningClock {
    func nowISO8601() -> String { ISO8601DateFormatter().string(from: Date()) }

    func wait(milliseconds: Int) async throws {
        try await Task.sleep(for: .milliseconds(milliseconds))
    }
}

nonisolated struct PlanningMockTodayActionLinker: PlanningMockTodayActionLinking {
    func createTaskItemID(stepId: String, requestId _: String) async throws -> String {
        "mock-task-\(stepId)"
    }
}
