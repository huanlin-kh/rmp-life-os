import Foundation

enum GoalPathType: String, Codable, CaseIterable, Sendable {
    case linear
    case parallel
    case iterative
    case exploratory
    case maintenance
    case hybrid
}

struct GoalPathUnderstanding: Codable, Equatable, Sendable {
    let originalGoal: String
    let normalizedGoal: String
    let successDefinition: String
    let deadline: String
}

struct GoalPathArchitectureDecision: Codable, Equatable, Sendable {
    let pathType: GoalPathType
    let reason: String
    let confidence: Double
}

struct GoalPathEvidence: Codable, Equatable, Identifiable, Sendable {
    let id: String
    let text: String
}

struct GoalPathStage: Codable, Equatable, Identifiable, Sendable {
    let id: String
    let title: String
    let summary: String
    let stateBefore: String
    let stateAfter: String
    let goalContribution: String
    let entryEvidence: [GoalPathEvidence]
    let completionEvidence: [GoalPathEvidence]
    let coveredSuccessEvidence: [String]
    let dependsOn: [String]
    let canRunInParallelWith: [String]
}

struct GoalPathTrack: Codable, Equatable, Identifiable, Sendable {
    let id: String
    let title: String
    let stageIds: [String]
}

struct GoalPathLoopRules: Codable, Equatable, Sendable {
    let enabled: Bool
    let loopStartStageId: String
    let feedbackStageId: String
    let replanCondition: String
}

struct GoalPathSummaryNode: Codable, Equatable, Identifiable, Sendable {
    let id: String
    let title: String
    let summary: String
    let sourceStageIds: [String]
    let evidenceIds: [String]
}

struct GoalPathPositioningSeed: Codable, Equatable, Sendable {
    let stageId: String
    let questionIntent: String
    let evidenceDimensions: [String]
}

struct GoalPathArchitecture: Codable, Equatable, Sendable {
    let goalUnderstanding: GoalPathUnderstanding
    let pathArchitecture: GoalPathArchitectureDecision
    let stages: [GoalPathStage]
    let tracks: [GoalPathTrack]
    let loopRules: GoalPathLoopRules
    let summaryPath: [GoalPathSummaryNode]
    let positioningSeeds: [GoalPathPositioningSeed]
    let warnings: [String]
}

enum GoalPathArchitectureValidationError: Error, Equatable, LocalizedError {
    case invalidJSON
    case invalidField(String)
    case stageCount(Int)
    case summaryCount(Int)
    case duplicateID(String)
    case invalidReference(String)
    case cyclicDependency
    case invalidPathStructure(GoalPathType)
    case vagueEvidence(String)
    case lowConfidenceWithoutWarning

    var errorDescription: String? {
        "AI 返回的目标路径骨架不完整或结构无效，请重新生成。"
    }
}

enum GoalPathArchitectureParser {
    private static let vagueEvidence = ["基本完成", "差不多", "有一定进展", "已经比较成熟"]
    private static let genericSummaryTitles: Set<String> = [
        "边界确认", "路径成形", "首果验证", "核心达成", "最终验收",
        "明确边界", "产出成果", "验收稳定", "持续优化",
    ]

    static func parse(_ raw: String) throws -> GoalPathArchitecture {
        for candidate in jsonCandidates(in: raw) {
            guard let data = candidate.data(using: .utf8),
                  let decoded = try? JSONDecoder().decode(GoalPathArchitecture.self, from: data)
            else { continue }
            let value = normalized(decoded)
            try validate(value)
            return value
        }
        throw GoalPathArchitectureValidationError.invalidJSON
    }

    static func validate(_ value: GoalPathArchitecture) throws {
        try require(value.goalUnderstanding.originalGoal, "originalGoal")
        try require(value.goalUnderstanding.normalizedGoal, "normalizedGoal")
        try require(value.goalUnderstanding.successDefinition, "successDefinition")
        try require(value.pathArchitecture.reason, "pathArchitecture.reason")
        guard (0 ... 1).contains(value.pathArchitecture.confidence) else {
            throw GoalPathArchitectureValidationError.invalidField("confidence")
        }
        if value.pathArchitecture.confidence < 0.6, value.warnings.isEmpty {
            throw GoalPathArchitectureValidationError.lowConfidenceWithoutWarning
        }

        guard (3 ... 8).contains(value.stages.count) else {
            throw GoalPathArchitectureValidationError.stageCount(value.stages.count)
        }
        var stageIDs = Set<String>()
        var evidenceOwners: [String: String] = [:]
        for stage in value.stages {
            try require(stage.id, "stage.id")
            try require(stage.title, "stage.title")
            try require(stage.summary, "stage.summary")
            try require(stage.stateBefore, "stage.stateBefore")
            try require(stage.stateAfter, "stage.stateAfter")
            try require(stage.goalContribution, "stage.goalContribution")
            guard normalizedForComparison(stage.stateBefore) != normalizedForComparison(stage.stateAfter) else {
                throw GoalPathArchitectureValidationError.invalidField("stage.stateTransition")
            }
            guard stageIDs.insert(stage.id).inserted else {
                throw GoalPathArchitectureValidationError.duplicateID(stage.id)
            }
            try validateEvidence(stage.entryEvidence, field: "entryEvidence", owner: stage.id, owners: &evidenceOwners)
            try validateEvidence(stage.completionEvidence, field: "completionEvidence", owner: stage.id, owners: &evidenceOwners)
        }
        for stage in value.stages {
            for reference in stage.dependsOn + stage.canRunInParallelWith {
                guard reference != stage.id, stageIDs.contains(reference) else {
                    throw GoalPathArchitectureValidationError.invalidReference(reference)
                }
            }
        }
        guard !containsDependencyCycle(value.stages) else {
            throw GoalPathArchitectureValidationError.cyclicDependency
        }

        var trackIDs = Set<String>()
        for track in value.tracks {
            try require(track.id, "track.id")
            try require(track.title, "track.title")
            guard trackIDs.insert(track.id).inserted else {
                throw GoalPathArchitectureValidationError.duplicateID(track.id)
            }
            guard !track.stageIds.isEmpty, track.stageIds.allSatisfy(stageIDs.contains) else {
                throw GoalPathArchitectureValidationError.invalidReference(track.id)
            }
        }
        if value.pathArchitecture.pathType == .parallel, value.tracks.count < 2 {
            throw GoalPathArchitectureValidationError.invalidPathStructure(.parallel)
        }

        let requiresLoop = value.pathArchitecture.pathType == .iterative
            || value.pathArchitecture.pathType == .maintenance
        if requiresLoop, !value.loopRules.enabled {
            throw GoalPathArchitectureValidationError.invalidPathStructure(value.pathArchitecture.pathType)
        }
        if value.loopRules.enabled {
            guard stageIDs.contains(value.loopRules.loopStartStageId),
                  stageIDs.contains(value.loopRules.feedbackStageId),
                  !value.loopRules.replanCondition.isEmpty
            else {
                throw GoalPathArchitectureValidationError.invalidPathStructure(value.pathArchitecture.pathType)
            }
        }

        guard (3 ... 6).contains(value.summaryPath.count) else {
            throw GoalPathArchitectureValidationError.summaryCount(value.summaryPath.count)
        }
        var summaryIDs = Set<String>()
        var summaryTitles = Set<String>()
        for node in value.summaryPath {
            try require(node.id, "summary.id")
            guard summaryIDs.insert(node.id).inserted else {
                throw GoalPathArchitectureValidationError.duplicateID(node.id)
            }
            guard (2 ... 6).contains(node.title.count), isHanText(node.title) else {
                throw GoalPathArchitectureValidationError.invalidField("summary.title")
            }
            guard (4 ... 18).contains(node.summary.count) else {
                throw GoalPathArchitectureValidationError.invalidField("summary.summary")
            }
            guard !genericSummaryTitles.contains(node.title) else {
                throw GoalPathArchitectureValidationError.invalidField("summary.genericTitle")
            }
            guard summaryTitles.insert(node.title).inserted else {
                throw GoalPathArchitectureValidationError.duplicateID(node.title)
            }
            guard !node.sourceStageIds.isEmpty, node.sourceStageIds.allSatisfy(stageIDs.contains) else {
                throw GoalPathArchitectureValidationError.invalidReference(node.id)
            }
            guard !node.evidenceIds.isEmpty else {
                throw GoalPathArchitectureValidationError.invalidField("summary.evidenceIds")
            }
            for evidenceID in node.evidenceIds {
                guard let owner = evidenceOwners[evidenceID], node.sourceStageIds.contains(owner) else {
                    throw GoalPathArchitectureValidationError.invalidReference(evidenceID)
                }
            }
        }

        guard !value.positioningSeeds.isEmpty else {
            throw GoalPathArchitectureValidationError.invalidField("positioningSeeds")
        }
        for seed in value.positioningSeeds {
            guard stageIDs.contains(seed.stageId) else {
                throw GoalPathArchitectureValidationError.invalidReference(seed.stageId)
            }
            try require(seed.questionIntent, "positioningSeed.questionIntent")
            try validateStrings(seed.evidenceDimensions, field: "evidenceDimensions")
        }
    }

    static func validate(
        _ value: GoalPathArchitecture,
        against profile: GoalReadinessProfile
    ) throws {
        try validate(value)
        let covered = Set(value.stages.flatMap(\.coveredSuccessEvidence).map(\.trimmed))
        for evidence in profile.successEvidence.map(\.trimmed) where !evidence.isEmpty {
            guard covered.contains(evidence) else {
                throw GoalPathArchitectureValidationError.invalidField("successEvidence.coverage")
            }
        }
    }

    private static func normalized(_ value: GoalPathArchitecture) -> GoalPathArchitecture {
        func strings(_ values: [String]) -> [String] {
            values.map(\.trimmed).filter { !$0.isEmpty }
        }
        return GoalPathArchitecture(
            goalUnderstanding: GoalPathUnderstanding(
                originalGoal: value.goalUnderstanding.originalGoal.trimmed,
                normalizedGoal: value.goalUnderstanding.normalizedGoal.trimmed,
                successDefinition: value.goalUnderstanding.successDefinition.trimmed,
                deadline: value.goalUnderstanding.deadline.trimmed
            ),
            pathArchitecture: GoalPathArchitectureDecision(
                pathType: value.pathArchitecture.pathType,
                reason: value.pathArchitecture.reason.trimmed,
                confidence: value.pathArchitecture.confidence
            ),
            stages: value.stages.map {
                GoalPathStage(
                    id: $0.id.trimmed, title: $0.title.trimmed, summary: $0.summary.trimmed,
                    stateBefore: $0.stateBefore.trimmed,
                    stateAfter: $0.stateAfter.trimmed,
                    goalContribution: $0.goalContribution.trimmed,
                    entryEvidence: $0.entryEvidence.map { GoalPathEvidence(id: $0.id.trimmed, text: $0.text.trimmed) },
                    completionEvidence: $0.completionEvidence.map { GoalPathEvidence(id: $0.id.trimmed, text: $0.text.trimmed) },
                    coveredSuccessEvidence: strings($0.coveredSuccessEvidence),
                    dependsOn: strings($0.dependsOn), canRunInParallelWith: strings($0.canRunInParallelWith)
                )
            },
            tracks: value.tracks.map {
                GoalPathTrack(id: $0.id.trimmed, title: $0.title.trimmed, stageIds: strings($0.stageIds))
            },
            loopRules: GoalPathLoopRules(
                enabled: value.loopRules.enabled,
                loopStartStageId: value.loopRules.loopStartStageId.trimmed,
                feedbackStageId: value.loopRules.feedbackStageId.trimmed,
                replanCondition: value.loopRules.replanCondition.trimmed
            ),
            summaryPath: value.summaryPath.map {
                GoalPathSummaryNode(
                    id: $0.id.trimmed,
                    title: $0.title.trimmed,
                    summary: $0.summary.trimmed,
                    sourceStageIds: strings($0.sourceStageIds),
                    evidenceIds: strings($0.evidenceIds)
                )
            },
            positioningSeeds: value.positioningSeeds.map {
                GoalPathPositioningSeed(stageId: $0.stageId.trimmed, questionIntent: $0.questionIntent.trimmed, evidenceDimensions: strings($0.evidenceDimensions))
            },
            warnings: strings(value.warnings)
        )
    }

    private static func validateEvidence(
        _ values: [GoalPathEvidence],
        field: String,
        owner: String,
        owners: inout [String: String]
    ) throws {
        guard !values.isEmpty else {
            throw GoalPathArchitectureValidationError.invalidField(field)
        }
        for value in values {
            guard !value.id.isEmpty, !value.text.isEmpty else {
                throw GoalPathArchitectureValidationError.invalidField(field)
            }
            guard owners[value.id] == nil else {
                throw GoalPathArchitectureValidationError.duplicateID(value.id)
            }
            owners[value.id] = owner
            if let phrase = vagueEvidence.first(where: value.text.contains) {
                throw GoalPathArchitectureValidationError.vagueEvidence(phrase)
            }
        }
    }

    private static func normalizedForComparison(_ value: String) -> String {
        value.lowercased().filter { !$0.isWhitespace && !$0.isPunctuation }
    }

    private static func validateStrings(_ values: [String], field: String) throws {
        guard !values.isEmpty, values.allSatisfy({ !$0.isEmpty }) else {
            throw GoalPathArchitectureValidationError.invalidField(field)
        }
    }

    private static func containsDependencyCycle(_ stages: [GoalPathStage]) -> Bool {
        enum State { case visiting, visited }
        let dependencies = Dictionary(uniqueKeysWithValues: stages.map { ($0.id, $0.dependsOn) })
        var states: [String: State] = [:]
        func visit(_ id: String) -> Bool {
            if states[id] == .visiting { return true }
            if states[id] == .visited { return false }
            states[id] = .visiting
            if dependencies[id, default: []].contains(where: visit) { return true }
            states[id] = .visited
            return false
        }
        return dependencies.keys.contains(where: visit)
    }

    private static func require(_ value: String, _ field: String) throws {
        guard !value.isEmpty else {
            throw GoalPathArchitectureValidationError.invalidField(field)
        }
    }

    private static func stripMarkdownFence(_ raw: String) -> String {
        var text = raw.trimmed
        guard text.hasPrefix("```") else { return text }
        if let breakIndex = text.firstIndex(of: "\n") {
            text = String(text[text.index(after: breakIndex)...])
        }
        if text.hasSuffix("```") { text.removeLast(3) }
        return text.trimmed
    }

    private static func jsonCandidates(in raw: String) -> [String] {
        let text = stripMarkdownFence(raw)
        var candidates = [text]
        guard let closingBrace = text.lastIndex(of: "}") else { return candidates }
        var cursor = text.startIndex
        while cursor < closingBrace,
              let openingBrace = text[cursor...].firstIndex(of: "{") {
            candidates.append(String(text[openingBrace ... closingBrace]))
            cursor = text.index(after: openingBrace)
        }
        return Array(candidates.reversed())
    }

    private static func isHanText(_ value: String) -> Bool {
        !value.isEmpty && value.unicodeScalars.allSatisfy {
            (0x3400 ... 0x4DBF).contains($0.value) || (0x4E00 ... 0x9FFF).contains($0.value)
        }
    }
}

private extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
