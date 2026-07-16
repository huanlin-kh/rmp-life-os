import Foundation

private struct FixtureFile: Decodable {
    let cases: [PlanningJSONValue]
}

private struct RunnerFailure: Error, CustomStringConvertible {
    let description: String
}

private func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else { throw RunnerFailure(description: message) }
}

private func object(_ value: PlanningJSONValue?) -> [String: PlanningJSONValue] {
    guard case let .object(result)? = value else { return [:] }
    return result
}

private func string(_ value: PlanningJSONValue?) -> String? {
    guard case let .string(result)? = value else { return nil }
    return result
}

private func int(_ value: PlanningJSONValue?) -> Int? {
    guard case let .number(result)? = value else { return nil }
    return Int(result)
}

private func bool(_ value: PlanningJSONValue?) -> Bool? {
    guard case let .boolean(result)? = value else { return nil }
    return result
}

private func strings(_ value: PlanningJSONValue?) -> [String] {
    guard case let .array(values)? = value else { return [] }
    return values.compactMap(string)
}

private func facts(_ values: [String: PlanningJSONValue]) -> PlanningMockFlowFacts {
    PlanningMockFlowFacts(
        hasGoal: bool(values["hasGoal"]),
        hasGoalUnderstanding: bool(values["hasGoalUnderstanding"]),
        goalUnderstandingConfirmed: bool(values["goalUnderstandingConfirmed"]),
        hasStageSkeleton: bool(values["hasStageSkeleton"]),
        selectedStageId: string(values["selectedStageId"]),
        positioningStatus: string(values["positioningStatus"]),
        questGenerationStatus: string(values["questGenerationStatus"]),
        hasCurrentQuest: bool(values["hasCurrentQuest"]),
        hasMilestones: bool(values["hasMilestones"]),
        openedMilestoneId: string(values["openedMilestoneId"]),
        hasOpenedMilestoneSteps: bool(values["hasOpenedMilestoneSteps"]),
        hasTodayActionLink: bool(values["hasTodayActionLink"])
    )
}

private func state(_ values: [String: PlanningJSONValue]) throws -> PlanningMockFlowState {
    guard let routeName = string(values["route"]),
          let route = PlanningMockFlowRoute(rawValue: routeName),
          let statusName = string(values["status"]),
          let status = PlanningMockFlowStatus(rawValue: statusName) else {
        throw RunnerFailure(description: "invalid initial state")
    }
    let requestValues = object(values["activeRequest"])
    let responsibility = string(requestValues["responsibility"])
        .flatMap(PlanningMockResponsibility.init(rawValue:))
    let activeRequest = responsibility.map { responsibility in
        PlanningMockRequestMetadata(
            requestId: string(requestValues["requestId"]) ?? "request-old:\(responsibility.rawValue)",
            requestFingerprint: string(requestValues["requestFingerprint"])
                ?? "fingerprint-old:\(responsibility.rawValue)",
            responsibility: responsibility,
            goalId: string(requestValues["goalId"]) ?? "goal-1",
            targetId: string(requestValues["targetId"]) ?? defaultTarget(responsibility),
            issuedAt: string(requestValues["issuedAt"]) ?? "2026-07-15T04:00:00Z"
        )
    }
    return PlanningMockFlowState(
        schemaVersion: "1.0.0",
        route: route,
        status: status,
        aggregateVersion: int(values["aggregateVersion"]),
        presentationBackStack: [],
        activeRequest: activeRequest,
        processedCommandIds: strings(values["processedCommandIds"]),
        facts: facts(object(values["facts"])),
        error: nil
    )
}

private func defaultTarget(_ responsibility: PlanningMockResponsibility) -> String? {
    switch responsibility {
    case .goalAnalysis, .positioning: nil
    case .currentQuest: "stage-2"
    case .milestones: "quest-1"
    case .steps: "milestone-1"
    }
}

private func command(_ values: [String: PlanningJSONValue]) throws -> PlanningMockFlowCommand {
    guard let typeName = string(values["type"]),
          let type = PlanningMockFlowCommandType(rawValue: typeName) else {
        throw RunnerFailure(description: "invalid command")
    }
    let goalId: String? = values["goalId"] == nil ? "goal-1" : string(values["goalId"])
    let expectedVersion: Int? = values["expectedAggregateVersion"] == nil
        ? 4
        : int(values["expectedAggregateVersion"])
    return PlanningMockFlowCommand(
        schemaVersion: "1.0.0",
        commandId: string(values["commandId"]) ?? "fixture-command",
        goalId: goalId,
        expectedAggregateVersion: expectedVersion,
        occurredAt: "2026-07-15T04:00:00Z",
        type: type,
        payload: values["payload"] ?? .object([:])
    )
}

private func event(
    _ values: [String: PlanningJSONValue],
    state: PlanningMockFlowState
) throws -> PlanningMockFlowEngineEvent {
    let requestId = string(values["requestId"]) ?? state.activeRequest?.requestId ?? "missing-request"
    let fingerprint = string(values["requestFingerprint"])
        ?? state.activeRequest?.requestFingerprint
        ?? "missing-fingerprint"
    switch string(values["type"]) {
    case "goal_analysis_ready": return .goalAnalysisReady(requestId: requestId, requestFingerprint: fingerprint)
    case "position_follow_up_required": return .positionFollowUpRequired(requestId: requestId, requestFingerprint: fingerprint)
    case "position_confirmed":
        return .positionConfirmed(
            requestId: requestId,
            requestFingerprint: fingerprint,
            currentStageId: string(values["currentStageId"]) ?? ""
        )
    case "current_quest_confirmed": return .currentQuestConfirmed(requestId: requestId, requestFingerprint: fingerprint)
    case "milestones_confirmed": return .milestonesConfirmed(requestId: requestId, requestFingerprint: fingerprint)
    case "steps_confirmed":
        return .stepsConfirmed(
            requestId: requestId,
            requestFingerprint: fingerprint,
            milestoneId: string(values["milestoneId"]) ?? ""
        )
    case "today_link_confirmed":
        return .todayLinkConfirmed(requestId: requestId, stepId: string(values["stepId"]) ?? "")
    case "request_failed":
        let errorValues = object(values["error"])
        guard let codeName = string(errorValues["code"]),
              let code = PlanningMockFlowErrorCode(rawValue: codeName) else {
            throw RunnerFailure(description: "invalid request error")
        }
        return .requestFailed(
            requestId: requestId,
            requestFingerprint: fingerprint,
            error: PlanningMockFlowError(
                code: code,
                message: string(errorValues["message"]) ?? "",
                retryable: bool(errorValues["retryable"]) ?? false
            )
        )
    case "response_stale": return .responseStale(requestId: requestId, requestFingerprint: fingerprint)
    default: throw RunnerFailure(description: "invalid event")
    }
}

private func effectType(_ effect: PlanningMockFlowEffect) -> String {
    switch effect {
    case .createGoal: "create_goal"
    case .requestGoalAnalysis: "request_goal_analysis"
    case .startPositioning: "start_positioning"
    case .requestPositionResolution: "request_position_resolution"
    case .requestCurrentQuest: "request_current_quest"
    case .waitForMinimumTransition: "wait_for_minimum_transition"
    case .requestMilestones: "request_milestones"
    case .requestSteps: "request_steps"
    case .linkMockTodayAction: "link_mock_today_action"
    case .persistConfirmedAggregate: "persist_confirmed_aggregate"
    }
}

private func actualFact(_ key: String, _ facts: PlanningMockFlowFacts) -> PlanningJSONValue {
    switch key {
    case "hasGoal": facts.hasGoal.map(PlanningJSONValue.boolean) ?? .null
    case "hasGoalUnderstanding": facts.hasGoalUnderstanding.map(PlanningJSONValue.boolean) ?? .null
    case "goalUnderstandingConfirmed": facts.goalUnderstandingConfirmed.map(PlanningJSONValue.boolean) ?? .null
    case "hasStageSkeleton": facts.hasStageSkeleton.map(PlanningJSONValue.boolean) ?? .null
    case "selectedStageId": facts.selectedStageId.map(PlanningJSONValue.string) ?? .null
    case "positioningStatus": facts.positioningStatus.map(PlanningJSONValue.string) ?? .null
    case "questGenerationStatus": facts.questGenerationStatus.map(PlanningJSONValue.string) ?? .null
    case "hasCurrentQuest": facts.hasCurrentQuest.map(PlanningJSONValue.boolean) ?? .null
    case "hasMilestones": facts.hasMilestones.map(PlanningJSONValue.boolean) ?? .null
    case "openedMilestoneId": facts.openedMilestoneId.map(PlanningJSONValue.string) ?? .null
    case "hasOpenedMilestoneSteps": facts.hasOpenedMilestoneSteps.map(PlanningJSONValue.boolean) ?? .null
    case "hasTodayActionLink": facts.hasTodayActionLink.map(PlanningJSONValue.boolean) ?? .null
    default: .null
    }
}

private func verify(_ fixture: PlanningJSONValue) throws {
    let root = object(fixture)
    let id = string(root["id"]) ?? "unknown"
    let initial = try state(object(root["initial"]))
    let input = object(root["input"])
    let result: PlanningMockFlowTransitionResult
    if string(input["kind"]) == "command" {
        result = PlanningMockFlowEngine.transition(state: initial, command: try command(input))
    } else {
        result = PlanningMockFlowEngine.apply(state: initial, event: try event(input, state: initial))
    }

    let expected = object(root["expected"])
    try require(result.accepted == bool(expected["accepted"]), "\(id): accepted")
    try require(result.code == string(expected["code"]), "\(id): code")
    try require(result.state.route.rawValue == string(expected["route"]), "\(id): route")
    try require(result.state.status.rawValue == string(expected["status"]), "\(id): status")
    try require(result.state.aggregateVersion == int(expected["aggregateVersion"]), "\(id): version")
    try require(result.effects.map(effectType) == strings(expected["effectTypes"]), "\(id): effects")
    for (key, value) in object(expected["facts"]) {
        try require(actualFact(key, result.state.facts) == value, "\(id): fact \(key)")
    }
}

private func baseAggregate(status: PlanningGoalStatus = .readyForPositioning) -> PlanningContractAggregate {
    let timestamp = "2026-07-15T04:00:00Z"
    let goal = PlanningContractGoal(
        id: "goal-1", schemaVersion: "1.0.0", entityVersion: 1,
        createdAt: timestamp, updatedAt: timestamp, originalText: "目标",
        normalizedText: "目标", successDefinition: "完成", deadline: "2027-01-01",
        optionalContext: nil, status: status, activeRoadmapVersionId: nil
    )
    return PlanningContractAggregate(
        id: "goal-1", schemaVersion: "1.0.0", aggregateVersion: 4, goal: goal,
        roadmapVersions: [], roadmaps: [], stages: [], quests: [], milestones: [], steps: [],
        positioningSessions: [], aiGenerations: [], userCorrections: [], events: [],
        todayActionLinks: [], processedCommandIds: []
    )
}

private func verifyReducerGuards() throws {
    let timestamp = "2026-07-15T04:00:00Z"
    let accepted = PlanningMockDomainReducer.reduce(
        aggregate: baseAggregate(), commandId: "confirm", expectedAggregateVersion: 4,
        occurredAt: timestamp, mutation: .confirmGoalUnderstanding
    )
    try require(accepted.accepted, "reducer accepts legal edge")
    try require(accepted.transition?.aggregate.aggregateVersion == 5, "reducer increments version")
    try require(accepted.transition?.newEvents.count == 1, "reducer emits event")

    let stale = PlanningMockDomainReducer.reduce(
        aggregate: baseAggregate(), commandId: "stale", expectedAggregateVersion: 3,
        occurredAt: timestamp, mutation: .confirmGoalUnderstanding
    )
    try require(stale.code == "STALE_AGGREGATE_VERSION", "reducer rejects stale version")

    let duplicate = PlanningMockDomainReducer.reduce(
        aggregate: accepted.transition!.aggregate, commandId: "confirm", expectedAggregateVersion: 5,
        occurredAt: timestamp, mutation: .confirmGoalUnderstanding
    )
    try require(duplicate.code == "DUPLICATE_COMMAND", "reducer rejects duplicate")

    let fingerprint = PlanningMockDomainReducer.reduce(
        aggregate: baseAggregate(), commandId: "fingerprint", expectedAggregateVersion: 4,
        occurredAt: timestamp,
        request: PlanningMockDomainRequestIdentity(
            requestId: "request-1", requestFingerprint: "wrong", expectedFingerprint: "expected"
        ),
        mutation: .confirmGoalUnderstanding
    )
    try require(fingerprint.code == "INVALID_FINGERPRINT", "reducer rejects fingerprint")

    let unknown = PlanningMockDomainReducer.reduce(
        aggregate: baseAggregate(), commandId: "unknown", expectedAggregateVersion: 4,
        occurredAt: timestamp, mutation: .linkToday(stepId: "missing", taskItemId: "task-1")
    )
    try require(unknown.code == "UNKNOWN_ID", "reducer rejects unknown id")

    let illegal = PlanningMockDomainReducer.reduce(
        aggregate: baseAggregate(status: .active), commandId: "illegal", expectedAggregateVersion: 4,
        occurredAt: timestamp, mutation: .confirmGoalUnderstanding
    )
    try require(illegal.code == "ILLEGAL_EDGE", "reducer rejects illegal edge")
}

@main
private enum PlanningMockFlowEngineTestMain {
    static func main() throws {
        var failures: [String] = []
        var passed = 0
        do {
            guard CommandLine.arguments.count == 3 else {
                throw RunnerFailure(description: "expected valid and invalid fixture paths")
            }
            for path in CommandLine.arguments.dropFirst() {
                let fixtures = try JSONDecoder().decode(
                    FixtureFile.self,
                    from: Data(contentsOf: URL(fileURLWithPath: path))
                )
                for fixture in fixtures.cases {
                    do {
                        try verify(fixture)
                        passed += 1
                    } catch {
                        failures.append(String(describing: error))
                    }
                }
            }
            try verifyReducerGuards()
        } catch {
            failures.append(String(describing: error))
        }

        let output: [String: Any] = ["failures": failures, "passed": passed]
        let data = try JSONSerialization.data(withJSONObject: output, options: [.sortedKeys])
        print(String(decoding: data, as: UTF8.self))
        if !failures.isEmpty { exit(1) }
    }
}
