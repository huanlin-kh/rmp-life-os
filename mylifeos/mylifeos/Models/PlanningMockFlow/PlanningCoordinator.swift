import Combine
import Foundation

enum PlanningCoordinatorEntryResumeResult: Equatable {
    case noMainline
    case resumed
    case unavailable
}

@MainActor
final class PlanningCoordinator: ObservableObject {
    @Published private(set) var viewState: PlanningMockFlowViewState
    private(set) var flowState: PlanningMockFlowState
    private(set) var aggregate: PlanningContractAggregate?

    private let repository: any PlanningAggregateRepository
    private let generator: any PlanningMockGenerating
    private let clock: any PlanningClock
    private let todayLinker: any PlanningMockTodayActionLinking
    private let projectionPublisher: any PlanningAggregateProjectionPublishing
    private var goalInput: PlanningMockScenarioGoalInput

    init(
        repository: any PlanningAggregateRepository,
        generator: any PlanningMockGenerating,
        clock: any PlanningClock,
        todayLinker: any PlanningMockTodayActionLinking,
        projectionPublisher: (any PlanningAggregateProjectionPublishing)? = nil,
        goalInput: PlanningMockScenarioGoalInput = PlanningMockScenarioGoalInput(
            goal: "", deadline: "", optionalContext: nil
        )
    ) {
        self.repository = repository
        self.generator = generator
        self.clock = clock
        self.todayLinker = todayLinker
        self.projectionPublisher = projectionPublisher ?? PlanningNoOpAggregateProjectionPublisher()
        self.goalInput = goalInput
        flowState = Self.initialFlowState()
        viewState = PlanningMockFlowViewState(
            schemaVersion: "1.0.0", route: .goalInput, status: .content,
            aggregateVersion: nil,
            presentation: .goalInput(PlanningMockGoalInputPresentation(
                route: .goalInput, initialGoal: goalInput.goal,
                initialDeadline: goalInput.deadline,
                optionalContext: goalInput.optionalContext, canSubmit: true
            )),
            error: nil
        )
    }

    static func makeDefaultMockFlow() -> PlanningCoordinator {
        let catalog = PlanningMockScenarioCatalog(loader: .mainBundle())
        guard let scenario = try? catalog.scenario(id: "happy-path") else {
            preconditionFailure("Planning Mock Flow fixture is missing or invalid")
        }
        let mockGenerator = PlanningMockAdapter(scenario: scenario)
        #if os(iOS)
        let generator: any PlanningMockGenerating = try! PlanningGrowthPathAIGenerator(
            downstream: mockGenerator,
            canonicalDomain: "personal_goal",
            generateArchitecture: { profile in
                let generation = try await GoalPathArchitectAIService().generateWithAudit(profile: profile)
                return PlanningGrowthPathAIGeneration(
                    architecture: generation.architecture,
                    generationAudit: PlanningMockGenerationAudit(
                        knowledgeVersion: generation.audit.knowledgeVersion,
                        promptVersion: generation.audit.promptVersion,
                        outputSchemaVersion: generation.audit.outputSchemaVersion,
                        modelIdentifier: generation.audit.modelIdentifier,
                        providerRequestId: generation.audit.providerRequestId,
                        startedAt: generation.audit.startedAt,
                        completedAt: generation.audit.completedAt,
                        latencyMilliseconds: generation.audit.latencyMilliseconds,
                        rawResponse: generation.audit.rawResponse,
                        validationSucceeded: generation.audit.validationSucceeded,
                        validationErrors: generation.audit.validationErrors
                    )
                )
            }
        )
        #else
        let generator: any PlanningMockGenerating = mockGenerator
        #endif
        return PlanningCoordinator(
            repository: PlanningPersistenceProductionComposition.makeRepository(),
            generator: generator,
            clock: PlanningSystemClock(),
            todayLinker: PlanningMockTodayActionLinker(),
            projectionPublisher: PlanningCoordinatorAggregateProjectionAdapter(),
            goalInput: scenario.goalInput
        )
    }

    func send(_ command: PlanningMockFlowCommand) async {
        let confirmedFlow = flowState
        let confirmedAggregate = aggregate
        let confirmedView = viewState
        let transition = PlanningMockFlowEngine.transition(state: flowState, command: command)
        guard transition.accepted else { return }

        do {
            var workingFlow = transition.state
            var workingAggregate = aggregate
            try await execute(
                transition.effects,
                command: command,
                flow: &workingFlow,
                aggregate: &workingAggregate
            )
            flowState = workingFlow
            aggregate = workingAggregate
            viewState = try PlanningMockFlowPresenter.present(
                state: workingFlow, aggregate: workingAggregate, goalInput: goalInput
            )
        } catch {
            flowState = confirmedFlow
            aggregate = confirmedAggregate
            viewState = confirmedView
        }
    }

    func resume(goalId: String?) async {
        guard let goalId else {
            flowState = Self.initialFlowState()
            aggregate = nil
            viewState = try! PlanningMockFlowPresenter.present(
                state: flowState, aggregate: nil, goalInput: goalInput
            )
            return
        }
        do {
            let loaded = try await repository.load(goalId: goalId).aggregate
            _ = installResumedAggregate(loaded)
        } catch {
            return
        }
    }

    @discardableResult
    func resumeLatest() async -> PlanningCoordinatorEntryResumeResult {
        do {
            guard let latest = try await repository.list().max(by: {
                $0.updatedAt < $1.updatedAt
            }) else {
                await resume(goalId: nil)
                return .noMainline
            }
            let loaded = try await repository.load(goalId: latest.goalId).aggregate
            return installResumedAggregate(loaded) ? .resumed : .unavailable
        } catch {
            return .unavailable
        }
    }

    private func installResumedAggregate(_ loaded: PlanningContractAggregate) -> Bool {
        let nextGoalInput = PlanningMockScenarioGoalInput(
            goal: loaded.goal.originalText,
            deadline: loaded.goal.deadline,
            optionalContext: loaded.goal.optionalContext
        )
        let resumable = Self.resumableFlowState(loaded)
        let command = PlanningMockFlowCommand(
            schemaVersion: "1.0.0", commandId: "resume:\(UUID().uuidString)",
            goalId: loaded.id, expectedAggregateVersion: loaded.aggregateVersion,
            occurredAt: clock.nowISO8601(), type: .resume,
            payload: .object(["goalId": .string(loaded.id)])
        )
        let result = PlanningMockFlowEngine.transition(state: resumable, command: command)
        guard result.accepted,
              let presentation = try? PlanningMockFlowPresenter.present(
                  state: result.state, aggregate: loaded, goalInput: nextGoalInput
              ) else {
            return false
        }
        aggregate = loaded
        goalInput = nextGoalInput
        flowState = result.state
        viewState = presentation
        projectionPublisher.publish(loaded)
        return true
    }

    private func execute(
        _ effects: [PlanningMockFlowEffect],
        command: PlanningMockFlowCommand,
        flow: inout PlanningMockFlowState,
        aggregate: inout PlanningContractAggregate?
    ) async throws {
        for effect in effects {
            switch effect {
            case .createGoal:
                guard case let .object(payload) = command.payload,
                      case let .string(goalText)? = payload["goal"],
                      case let .string(deadline)? = payload["deadline"] else {
                    throw PlanningMockRuntimeError.malformedCandidate
                }
                let context: String?
                if case let .string(value)? = payload["optionalContext"] { context = value }
                else { context = nil }
                goalInput = PlanningMockScenarioGoalInput(
                    goal: goalText, deadline: deadline, optionalContext: context
                )
                let created = Self.makeInitialAggregate(
                    id: command.goalId ?? "goal:\(command.commandId)",
                    input: goalInput,
                    commandId: command.commandId,
                    occurredAt: command.occurredAt
                )
                _ = try await repository.save(PlanningSaveRequest(
                    aggregate: created, expectedStoredVersion: 0, savedAt: clock.nowISO8601()
                ))
                projectionPublisher.publish(created)
                aggregate = created
                flow = Self.withVersion(flow, created.aggregateVersion)

            case .requestGoalAnalysis, .requestPositionResolution,
                 .requestCurrentQuest, .requestMilestones, .requestSteps:
                guard let request = flow.activeRequest else {
                    throw PlanningMockRuntimeError.malformedCandidate
                }
                do {
                    let envelope = try await generator.generate(PlanningMockRequest(
                        metadata: request, payload: command.payload
                    ))
                    guard envelope.requestId == request.requestId,
                          envelope.requestFingerprint == request.requestFingerprint,
                          envelope.responsibility == request.responsibility else {
                        let stale = PlanningMockFlowEngine.apply(
                            state: flow,
                            event: .responseStale(
                                requestId: request.requestId,
                                requestFingerprint: request.requestFingerprint
                            )
                        )
                        if stale.accepted { flow = stale.state }
                        continue
                    }
                    try await accept(
                        envelope, request: request, command: command,
                        flow: &flow, aggregate: &aggregate
                    )
                } catch let runtimeError as PlanningMockRuntimeError
                    where runtimeError == .saveFailed {
                    throw runtimeError
                } catch {
                    let failure = PlanningMockFlowEngine.apply(
                        state: flow,
                        event: .requestFailed(
                            requestId: request.requestId,
                            requestFingerprint: request.requestFingerprint,
                            error: Self.flowError(error)
                        )
                    )
                    if failure.accepted { flow = failure.state }
                }

            case .startPositioning:
                break

            case let .waitForMinimumTransition(milliseconds):
                try await clock.wait(milliseconds: milliseconds)

            case let .linkMockTodayAction(requestId, stepId):
                guard let current = aggregate else { throw PlanningMockRuntimeError.malformedCandidate }
                if current.todayActionLinks.contains(where: { Self.jsonString($0, "stepId") == stepId }) {
                    let linked = PlanningMockFlowEngine.apply(
                        state: flow, event: .todayLinkConfirmed(requestId: requestId, stepId: stepId)
                    )
                    if linked.accepted { flow = linked.state }
                    continue
                }
                let taskItemId = try await todayLinker.createTaskItemID(
                    stepId: stepId, requestId: requestId
                )
                let reduction = PlanningMockDomainReducer.reduce(
                    aggregate: current, commandId: requestId,
                    expectedAggregateVersion: current.aggregateVersion,
                    occurredAt: clock.nowISO8601(),
                    mutation: .linkToday(stepId: stepId, taskItemId: taskItemId)
                )
                let saved = try await save(reduction, stored: current.aggregateVersion)
                aggregate = saved
                flow = Self.withVersion(flow, saved.aggregateVersion)
                let linked = PlanningMockFlowEngine.apply(
                    state: flow, event: .todayLinkConfirmed(requestId: requestId, stepId: stepId)
                )
                guard linked.accepted else { throw PlanningMockRuntimeError.malformedCandidate }
                flow = linked.state

            case .persistConfirmedAggregate:
                guard let current = aggregate else { throw PlanningMockRuntimeError.malformedCandidate }
                let reduction = PlanningMockDomainReducer.reduce(
                    aggregate: current, commandId: command.commandId,
                    expectedAggregateVersion: current.aggregateVersion,
                    occurredAt: command.occurredAt,
                    mutation: .confirmGoalUnderstanding
                )
                let saved = try await save(reduction, stored: current.aggregateVersion)
                aggregate = saved
                flow = Self.withVersion(flow, saved.aggregateVersion)
            }
        }
    }

    private func accept(
        _ envelope: PlanningMockCandidateEnvelope,
        request: PlanningMockRequestMetadata,
        command: PlanningMockFlowCommand,
        flow: inout PlanningMockFlowState,
        aggregate: inout PlanningContractAggregate?
    ) async throws {
        guard let current = aggregate else { throw PlanningMockRuntimeError.malformedCandidate }
        let identity = PlanningMockDomainRequestIdentity(
            requestId: request.requestId,
            requestFingerprint: envelope.requestFingerprint,
            expectedFingerprint: request.requestFingerprint
        )
        let occurredAt = clock.nowISO8601()
        let reduction: PlanningMockDomainReductionResult
        let event: PlanningMockFlowEngineEvent

        switch envelope.candidate {
        case let .goalAnalysis(candidate):
            guard request.responsibility == .goalAnalysis,
                  let generationAudit = envelope.generationAudit,
                  Self.isCompleteSuccessfulGoalAnalysisAudit(generationAudit),
                  (3...8).contains(candidate.stages.count) else {
                throw PlanningMockRuntimeError.malformedCandidate
            }
            reduction = PlanningMockDomainReducer.reduce(
                aggregate: current, commandId: request.requestId,
                expectedAggregateVersion: current.aggregateVersion,
                occurredAt: occurredAt, request: identity,
                mutation: Self.roadmapMutation(
                    candidate,
                    generationAudit: generationAudit,
                    request: request,
                    aggregate: current,
                    occurredAt: occurredAt
                )
            )
            event = .goalAnalysisReady(
                requestId: request.requestId, requestFingerprint: request.requestFingerprint
            )

        case let .positioning(candidate):
            guard request.responsibility == .positioning else {
                throw PlanningMockRuntimeError.malformedCandidate
            }
            if let question = candidate.questions.first, candidate.confidence < 0.7 {
                let session = Self.positioningSession(
                    candidate, aggregate: current, status: .needsFollowUp, occurredAt: occurredAt
                )
                reduction = PlanningMockDomainReducer.reduce(
                    aggregate: current, commandId: request.requestId,
                    expectedAggregateVersion: current.aggregateVersion,
                    occurredAt: occurredAt, request: identity,
                    mutation: .requestPositionFollowUp(
                        session: session, question: Self.questionJSON(question)
                    )
                )
                event = .positionFollowUpRequired(
                    requestId: request.requestId, requestFingerprint: request.requestFingerprint
                )
            } else {
                let session = Self.positioningSession(
                    candidate, aggregate: current, status: .resolved, occurredAt: occurredAt
                )
                reduction = PlanningMockDomainReducer.reduce(
                    aggregate: current, commandId: request.requestId,
                    expectedAggregateVersion: current.aggregateVersion,
                    occurredAt: occurredAt, request: identity,
                    mutation: .resolvePositioning(session: session)
                )
                event = .positionConfirmed(
                    requestId: request.requestId,
                    requestFingerprint: request.requestFingerprint,
                    currentStageId: candidate.currentStageId
                )
            }

        case let .currentQuest(candidate):
            guard request.responsibility == .currentQuest else {
                throw PlanningMockRuntimeError.malformedCandidate
            }
            reduction = PlanningMockDomainReducer.reduce(
                aggregate: current, commandId: request.requestId,
                expectedAggregateVersion: current.aggregateVersion,
                occurredAt: occurredAt, request: identity,
                mutation: .activateCurrentQuest(Self.quest(candidate.quest, current, occurredAt))
            )
            event = .currentQuestConfirmed(
                requestId: request.requestId, requestFingerprint: request.requestFingerprint
            )

        case let .milestones(candidate):
            guard request.responsibility == .milestones,
                  (3...6).contains(candidate.milestones.count) else {
                throw PlanningMockRuntimeError.malformedCandidate
            }
            reduction = PlanningMockDomainReducer.reduce(
                aggregate: current, commandId: request.requestId,
                expectedAggregateVersion: current.aggregateVersion,
                occurredAt: occurredAt, request: identity,
                mutation: .activateMilestones(candidate.milestones.map {
                    Self.milestone($0, occurredAt)
                })
            )
            event = .milestonesConfirmed(
                requestId: request.requestId, requestFingerprint: request.requestFingerprint
            )

        case let .steps(candidate):
            guard request.responsibility == .steps,
                  !candidate.steps.isEmpty,
                  candidate.steps.allSatisfy({ $0.milestoneId == request.targetId }) else {
                throw PlanningMockRuntimeError.malformedCandidate
            }
            reduction = PlanningMockDomainReducer.reduce(
                aggregate: current, commandId: request.requestId,
                expectedAggregateVersion: current.aggregateVersion,
                occurredAt: occurredAt, request: identity,
                mutation: .activateSteps(candidate.steps.map { Self.step($0, occurredAt) })
            )
            event = .stepsConfirmed(
                requestId: request.requestId,
                requestFingerprint: request.requestFingerprint,
                milestoneId: request.targetId ?? ""
            )
        }

        let saved = try await save(reduction, stored: current.aggregateVersion)
        aggregate = saved
        flow = Self.withVersion(flow, saved.aggregateVersion)
        let applied = PlanningMockFlowEngine.apply(state: flow, event: event)
        guard applied.accepted else { throw PlanningMockRuntimeError.malformedCandidate }
        flow = applied.state
        if applied.state.route == .questGeneration {
            flowState = applied.state
            aggregate = saved
            viewState = try PlanningMockFlowPresenter.present(
                state: applied.state, aggregate: saved, goalInput: goalInput
            )
        }
        try await execute(
            applied.effects, command: command, flow: &flow, aggregate: &aggregate
        )
    }

    private func save(
        _ result: PlanningMockDomainReductionResult,
        stored: Int
    ) async throws -> PlanningContractAggregate {
        guard result.accepted, let next = result.transition?.aggregate else {
            throw PlanningMockRuntimeError.malformedCandidate
        }
        do {
            _ = try await repository.save(PlanningSaveRequest(
                aggregate: next, expectedStoredVersion: stored, savedAt: clock.nowISO8601()
            ))
        } catch {
            throw PlanningMockRuntimeError.saveFailed
        }
        projectionPublisher.publish(next)
        return next
    }

    private static func roadmapMutation(
        _ candidate: PlanningMockGoalAnalysisCandidate,
        generationAudit: PlanningMockGenerationAudit,
        request: PlanningMockRequestMetadata,
        aggregate: PlanningContractAggregate,
        occurredAt: String
    ) -> PlanningMockDomainMutation {
        let versionId = "roadmap-version:\(aggregate.id):1"
        let roadmapId = "roadmap:\(aggregate.id)"
        let summaries: [PlanningJSONValue] = candidate.summaryPath.map {
            .object([
                "id": .string($0.id), "title": .string($0.title),
                "summary": .string($0.summary),
                "sourceStageIds": .array($0.sourceStageIds.map(PlanningJSONValue.string)),
                "order": .number(Double($0.order)),
            ])
        }
        let goal = PlanningContractGoal(
            id: aggregate.goal.id, schemaVersion: aggregate.goal.schemaVersion,
            entityVersion: aggregate.goal.entityVersion,
            createdAt: aggregate.goal.createdAt, updatedAt: occurredAt,
            originalText: candidate.originalText, normalizedText: candidate.normalizedText,
            successDefinition: candidate.successDefinition, deadline: aggregate.goal.deadline,
            optionalContext: aggregate.goal.optionalContext, status: .analyzing,
            activeRoadmapVersionId: nil
        )
        let version = PlanningContractRoadmapVersion(
            id: versionId, schemaVersion: "1.0.0", entityVersion: 1,
            createdAt: occurredAt, updatedAt: occurredAt, goalId: aggregate.id,
            roadmapId: roadmapId, parentVersionId: nil,
            changeReason: "initial_mock_generation", creationSource: "mock_fixture",
            confirmedAt: nil, isActive: true,
            snapshot: ["summaryPath": .array(summaries), "domain": .string(candidate.domain)]
        )
        let roadmap = PlanningContractRoadmap(
            id: roadmapId, schemaVersion: "1.0.0", entityVersion: 1,
            createdAt: occurredAt, updatedAt: occurredAt, goalId: aggregate.id,
            versionId: versionId, pathType: candidate.pathType, status: .ready,
            confidence: candidate.confidence, warnings: candidate.warnings,
            tracks: [], loop: nil, activeStageId: nil
        )
        let stages = candidate.stages.map {
            PlanningContractStage(
                id: $0.id, schemaVersion: "1.0.0", entityVersion: 1,
                createdAt: occurredAt, updatedAt: occurredAt, roadmapId: roadmapId,
                title: $0.title, summary: $0.summary, stateBefore: $0.stateBefore,
                stateAfter: $0.stateAfter, goalContribution: $0.goalContribution,
                entryEvidence: $0.entryEvidence, completionEvidence: $0.completionEvidence,
                dependencyIds: $0.dependencyIds, parallelStageIds: $0.parallelStageIds,
                status: .upcoming, order: $0.order
            )
        }
        return .installRoadmap(
            goal: goal,
            roadmapVersion: version,
            roadmap: roadmap,
            stages: stages,
            generationAudit: generationAuditJSON(
                generationAudit,
                candidate: candidate,
                request: request,
                goalId: aggregate.id,
                targetId: versionId,
                occurredAt: occurredAt
            )
        )
    }

    private static func isCompleteSuccessfulGoalAnalysisAudit(
        _ audit: PlanningMockGenerationAudit
    ) -> Bool {
        [
            audit.knowledgeVersion,
            audit.promptVersion,
            audit.outputSchemaVersion,
            audit.modelIdentifier,
            audit.startedAt,
            audit.completedAt,
            audit.rawResponse,
        ].allSatisfy({ Self.hasVisibleText($0) })
            && (audit.providerRequestId == nil || Self.hasVisibleText(audit.providerRequestId!))
            && audit.latencyMilliseconds >= 0
            && audit.validationSucceeded
            && audit.validationErrors.isEmpty
    }

    private static func hasVisibleText(_ value: String) -> Bool {
        let scalars = value.unicodeScalars
        return scalars.contains { scalar in
            !CharacterSet.whitespacesAndNewlines.contains(scalar)
                && !CharacterSet.controlCharacters.contains(scalar)
                && !isDefaultIgnorable(scalar)
        } && scalars.allSatisfy { !CharacterSet.controlCharacters.contains($0) }
    }

    private static func isDefaultIgnorable(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x00AD, 0x034F, 0x061C, 0x115F...0x1160, 0x17B4...0x17B5,
             0x180B...0x180F, 0x200B...0x200F, 0x202A...0x202E, 0x2060...0x206F,
             0x3164, 0xFE00...0xFE0F, 0xFEFF, 0xFFA0, 0xFFF0...0xFFF8,
             0x1BCA0...0x1BCA3, 0x1D173...0x1D17A, 0xE0000...0xE0FFF:
            return true
        default:
            return false
        }
    }

    private static func generationAuditJSON(
        _ audit: PlanningMockGenerationAudit,
        candidate: PlanningMockGoalAnalysisCandidate,
        request: PlanningMockRequestMetadata,
        goalId: String,
        targetId: String,
        occurredAt: String
    ) -> PlanningJSONValue {
        .object([
            "id": .string("ai-generation:\(request.requestId)"),
            "schemaVersion": .string("1.0.0"),
            "entityVersion": .number(1),
            "createdAt": .string(occurredAt),
            "updatedAt": .string(occurredAt),
            "goalId": .string(goalId),
            "targetId": .string(targetId),
            "status": .string("succeeded"),
            "responsibility": .string(PlanningMockResponsibility.goalAnalysis.rawValue),
            "requestFingerprint": .string(request.requestFingerprint),
            "promptVersion": .string(audit.promptVersion),
            "outputSchemaVersion": .string(audit.outputSchemaVersion),
            "model": .string(audit.modelIdentifier),
            "providerRequestId": audit.providerRequestId.map(PlanningJSONValue.string) ?? .null,
            "startedAt": .string(audit.startedAt),
            "completedAt": .string(audit.completedAt),
            "latencyMs": .number(Double(audit.latencyMilliseconds)),
            "rawResponse": .string(audit.rawResponse),
            "parsedCandidate": goalAnalysisCandidateJSON(candidate),
            "validationResult": .object([
                "knowledgeVersion": .string(audit.knowledgeVersion),
                "generationId": .string(request.requestId),
                "ok": .boolean(audit.validationSucceeded),
                "errors": .array(audit.validationErrors.map(PlanningJSONValue.string)),
            ]),
            "retryCount": .number(0),
        ])
    }

    private static func goalAnalysisCandidateJSON(
        _ candidate: PlanningMockGoalAnalysisCandidate
    ) -> PlanningJSONValue {
        .object([
            "responsibility": .string(PlanningMockResponsibility.goalAnalysis.rawValue),
            "originalText": .string(candidate.originalText),
            "normalizedText": .string(candidate.normalizedText),
            "successDefinition": .string(candidate.successDefinition),
            "domain": .string(candidate.domain),
            "pathType": .string(candidate.pathType.rawValue),
            "confidence": .number(candidate.confidence),
            "warnings": .array(candidate.warnings.map(PlanningJSONValue.string)),
            "stages": .array(candidate.stages.map { stage in
                .object([
                    "id": .string(stage.id),
                    "title": .string(stage.title),
                    "summary": .string(stage.summary),
                    "stateBefore": .string(stage.stateBefore),
                    "stateAfter": .string(stage.stateAfter),
                    "goalContribution": .string(stage.goalContribution),
                    "entryEvidence": .array(stage.entryEvidence.map(PlanningJSONValue.string)),
                    "completionEvidence": .array(stage.completionEvidence.map(PlanningJSONValue.string)),
                    "dependencyIds": .array(stage.dependencyIds.map(PlanningJSONValue.string)),
                    "parallelStageIds": .array(stage.parallelStageIds.map(PlanningJSONValue.string)),
                    "order": .number(Double(stage.order)),
                ])
            }),
            "summaryPath": .array(candidate.summaryPath.map { summary in
                .object([
                    "id": .string(summary.id),
                    "title": .string(summary.title),
                    "summary": .string(summary.summary),
                    "sourceStageIds": .array(summary.sourceStageIds.map(PlanningJSONValue.string)),
                    "order": .number(Double(summary.order)),
                ])
            }),
        ])
    }

    private static func positioningSession(
        _ candidate: PlanningMockPositioningCandidate,
        aggregate: PlanningContractAggregate,
        status: PlanningPositioningSessionStatus,
        occurredAt: String
    ) -> PlanningContractPositioningSession {
        PlanningContractPositioningSession(
            id: "positioning:\(aggregate.id):\(aggregate.aggregateVersion + 1)",
            schemaVersion: "1.0.0", entityVersion: 1,
            createdAt: occurredAt, updatedAt: occurredAt, goalId: aggregate.id,
            roadmapVersionId: aggregate.roadmapVersions.last?.id ?? "",
            primarySelectionStageId: candidate.currentStageId, answers: [],
            currentQuestionIndex: candidate.questions.isEmpty ? 0 : 1,
            completedStageIds: candidate.completedStageIds,
            currentStageId: candidate.currentStageId,
            upcomingStageIds: candidate.upcomingStageIds,
            confidence: candidate.confidence, followUpReason: candidate.followUpReason,
            status: status
        )
    }

    private static func questionJSON(_ question: PlanningMockPositionQuestion) -> PlanningJSONValue {
        let timestamp = "2026-07-15T08:00:00Z"
        return .object([
            "id": .string("ai-generation:\(question.id)"),
            "schemaVersion": .string("1.0.0"), "entityVersion": .number(1),
            "createdAt": .string(timestamp), "updatedAt": .string(timestamp),
            "questionId": .string(question.id), "prompt": .string(question.prompt),
            "options": .array(question.options.map {
                .object(["id": .string($0.id), "label": .string($0.label), "evidence": .string($0.evidence)])
            }),
        ])
    }

    private static func quest(
        _ value: PlanningMockQuestCandidateValue,
        _ aggregate: PlanningContractAggregate,
        _ occurredAt: String
    ) -> PlanningContractQuest {
        PlanningContractQuest(
            id: value.id, schemaVersion: "1.0.0", entityVersion: 1,
            createdAt: occurredAt, updatedAt: occurredAt, goalId: aggregate.id,
            roadmapVersionId: aggregate.roadmapVersions.last?.id ?? "",
            stageId: value.stageId, title: value.title, objective: value.objective,
            whyNow: value.whyNow, estimatedEffort: value.estimatedEffort,
            completionCriteria: value.completionCriteria, status: .active,
            generationId: "generation:\(value.id)"
        )
    }

    private static func milestone(
        _ value: PlanningMockMilestoneCandidateValue,
        _ occurredAt: String
    ) -> PlanningContractMilestone {
        PlanningContractMilestone(
            id: value.id, schemaVersion: "1.0.0", entityVersion: 1,
            createdAt: occurredAt, updatedAt: occurredAt, questId: value.questId,
            title: value.title, objective: value.objective,
            completionEvidence: value.completionEvidence, dependencyIds: value.dependencyIds,
            status: value.order == 1 ? .active : .locked, order: value.order,
            generationId: "generation:\(value.id)"
        )
    }

    private static func step(
        _ value: PlanningMockStepCandidateValue,
        _ occurredAt: String
    ) -> PlanningContractStep {
        PlanningContractStep(
            id: value.id, schemaVersion: "1.0.0", entityVersion: 1,
            createdAt: occurredAt, updatedAt: occurredAt, milestoneId: value.milestoneId,
            title: value.title, instruction: value.instruction,
            completionCriterion: value.completionCriterion,
            estimatedMinutes: value.estimatedMinutes, order: value.order, status: .pending,
            isRecommended: value.isRecommended, generationId: "generation:\(value.id)"
        )
    }

    private static func makeInitialAggregate(
        id: String,
        input: PlanningMockScenarioGoalInput,
        commandId: String,
        occurredAt: String
    ) -> PlanningContractAggregate {
        let event: PlanningJSONValue = .object([
            "id": .string("event:\(commandId)"),
            "schemaVersion": .string("1.0.0"), "entityVersion": .number(1),
            "createdAt": .string(occurredAt), "updatedAt": .string(occurredAt),
            "aggregateId": .string(id), "aggregateVersion": .number(1),
            "commandId": .string(commandId), "eventType": .string("goal_created"),
            "actor": .string("user"),
            "entityType": .string("goal"), "entityId": .string(id),
            "fromStatus": .null, "toStatus": .string("analyzing"),
            "payload": .object([:]),
            "occurredAt": .string(occurredAt),
        ])
        let goal = PlanningContractGoal(
            id: id, schemaVersion: "1.0.0", entityVersion: 1,
            createdAt: occurredAt, updatedAt: occurredAt,
            originalText: input.goal, normalizedText: input.goal,
            successDefinition: "待理解", deadline: input.deadline,
            optionalContext: input.optionalContext, status: .analyzing,
            activeRoadmapVersionId: nil
        )
        return PlanningContractAggregate(
            id: id, schemaVersion: "1.0.0", aggregateVersion: 1, goal: goal,
            roadmapVersions: [], roadmaps: [], stages: [], quests: [], milestones: [],
            steps: [], positioningSessions: [], aiGenerations: [], userCorrections: [],
            events: [event], todayActionLinks: [], processedCommandIds: [commandId]
        )
    }

    private static func initialFlowState() -> PlanningMockFlowState {
        PlanningMockFlowState(
            schemaVersion: "1.0.0", route: .goalInput, status: .content,
            aggregateVersion: nil, presentationBackStack: [], activeRequest: nil,
            processedCommandIds: [], facts: PlanningMockFlowFacts(
                hasGoal: nil, hasGoalUnderstanding: nil, goalUnderstandingConfirmed: nil,
                hasStageSkeleton: nil, selectedStageId: nil, positioningStatus: nil,
                questGenerationStatus: nil, hasCurrentQuest: nil, hasMilestones: nil,
                openedMilestoneId: nil, hasOpenedMilestoneSteps: nil,
                hasTodayActionLink: nil
            ),
            error: nil
        )
    }

    private static func resumableFlowState(_ aggregate: PlanningContractAggregate) -> PlanningMockFlowState {
        let currentStage = aggregate.stages.first(where: { $0.status == .current })?.id
        let currentQuest = aggregate.quests.contains(where: { $0.status == .active })
        let openedMilestone = aggregate.steps.last?.milestoneId
        return PlanningMockFlowState(
            schemaVersion: "1.0.0", route: .goalInput, status: .idle,
            aggregateVersion: aggregate.aggregateVersion, presentationBackStack: [],
            activeRequest: nil, processedCommandIds: aggregate.processedCommandIds,
            facts: PlanningMockFlowFacts(
                hasGoal: true,
                hasGoalUnderstanding: !aggregate.roadmapVersions.isEmpty,
                goalUnderstandingConfirmed: aggregate.goal.status == .active,
                hasStageSkeleton: !aggregate.stages.isEmpty,
                selectedStageId: currentStage,
                positioningStatus: currentStage == nil ? nil : "confirmed",
                questGenerationStatus: currentQuest ? "confirmed" : nil,
                hasCurrentQuest: currentQuest,
                hasMilestones: !aggregate.milestones.isEmpty,
                openedMilestoneId: openedMilestone,
                hasOpenedMilestoneSteps: openedMilestone == nil ? nil : true,
                hasTodayActionLink: !aggregate.todayActionLinks.isEmpty
            ),
            error: nil
        )
    }

    private static func withVersion(
        _ state: PlanningMockFlowState,
        _ version: Int
    ) -> PlanningMockFlowState {
        PlanningMockFlowState(
            schemaVersion: state.schemaVersion, route: state.route, status: state.status,
            aggregateVersion: version, presentationBackStack: state.presentationBackStack,
            activeRequest: state.activeRequest, processedCommandIds: state.processedCommandIds,
            facts: state.facts, error: state.error
        )
    }

    private static func flowError(_ error: Error) -> PlanningMockFlowError {
        let code: PlanningMockFlowErrorCode
        switch error as? PlanningMockRuntimeError {
        case .emptyCandidate: code = .emptyResult
        case .timedOut: code = .timedOut
        case .staleResponse: code = .staleResponse
        default: code = .invalidCandidate
        }
        return PlanningMockFlowError(
            code: code, message: "生成失败，请重试。", retryable: true
        )
    }

    private static func jsonString(_ value: PlanningJSONValue, _ key: String) -> String? {
        guard case let .object(values) = value,
              case let .string(result)? = values[key] else { return nil }
        return result
    }
}
