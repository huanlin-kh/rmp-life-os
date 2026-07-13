import Foundation

struct GoalDecomposition: Codable, Equatable, Sendable {
    let goalDomain: String
    let goalType: String
    let capabilityTree: [GoalCapabilityNode]
    let milestones: [GoalMilestone]
    let positionSeeds: [String]
}
struct GoalCapabilityNode: Codable, Equatable, Identifiable, Sendable {
    let id: String
    let title: String
    let description: String
    let dependsOn: String?
}

struct GoalMilestone: Codable, Equatable, Identifiable, Sendable {
    let id: String
    let title: String
    let completionCriteria: String
    let evidence: [String]
}

enum GoalDecompositionValidationError: Error, Equatable, LocalizedError {
    case invalidJSON
    case emptyField(String)
    case milestoneCount(Int)
    case duplicateID(String)
    case emptyEvidence(String)
    case danglingDependency(String)
    case cyclicDependency
    case emptyPositionSeeds

    var errorDescription: String? {
        switch self {
        case .invalidJSON:
            return "AI 返回的数据格式不正确，请重新生成。"
        case .emptyField:
            return "AI 返回的目标拆解不完整，请重新生成。"
        case .milestoneCount:
            return "AI 返回的里程碑数量不正确，请重新生成。"
        case .duplicateID, .danglingDependency, .cyclicDependency:
            return "AI 返回的能力路径关系不正确，请重新生成。"
        case .emptyEvidence:
            return "AI 未提供完整的里程碑证据，请重新生成。"
        case .emptyPositionSeeds:
            return "AI 未提供定位问题种子，请重新生成。"
        }
    }
}

enum GoalDecompositionParser {
    static func parse(_ raw: String) throws -> GoalDecomposition {
        let cleaned = stripMarkdownFence(raw)
        guard let data = cleaned.data(using: .utf8),
              let decoded = try? JSONDecoder().decode(GoalDecomposition.self, from: data)
        else {
            throw GoalDecompositionValidationError.invalidJSON
        }

        let decomposition = GoalDecomposition(
            goalDomain: decoded.goalDomain.trimmed,
            goalType: decoded.goalType.trimmed,
            capabilityTree: decoded.capabilityTree.map {
                GoalCapabilityNode(
                    id: $0.id.trimmed,
                    title: $0.title.trimmed,
                    description: $0.description.trimmed,
                    dependsOn: $0.dependsOn?.trimmed.nilIfEmpty
                )
            },
            milestones: decoded.milestones.map {
                GoalMilestone(
                    id: $0.id.trimmed,
                    title: $0.title.trimmed,
                    completionCriteria: $0.completionCriteria.trimmed,
                    evidence: $0.evidence.map(\.trimmed).filter { !$0.isEmpty }
                )
            },
            positionSeeds: decoded.positionSeeds.map(\.trimmed).filter { !$0.isEmpty }
        )

        try validate(decomposition)
        return decomposition
    }

    static func validate(_ decomposition: GoalDecomposition) throws {
        try require(decomposition.goalDomain, field: "goalDomain")
        try require(decomposition.goalType, field: "goalType")

        guard !decomposition.capabilityTree.isEmpty else {
            throw GoalDecompositionValidationError.emptyField("capabilityTree")
        }

        var capabilityIDs = Set<String>()
        for node in decomposition.capabilityTree {
            try require(node.id, field: "capabilityTree.id")
            try require(node.title, field: "capabilityTree.title")
            try require(node.description, field: "capabilityTree.description")
            guard capabilityIDs.insert(node.id).inserted else {
                throw GoalDecompositionValidationError.duplicateID(node.id)
            }
        }

        guard (5 ... 10).contains(decomposition.milestones.count) else {
            throw GoalDecompositionValidationError.milestoneCount(decomposition.milestones.count)
        }

        var milestoneIDs = Set<String>()
        for milestone in decomposition.milestones {
            try require(milestone.id, field: "milestones.id")
            try require(milestone.title, field: "milestones.title")
            try require(milestone.completionCriteria, field: "milestones.completionCriteria")
            guard milestoneIDs.insert(milestone.id).inserted else {
                throw GoalDecompositionValidationError.duplicateID(milestone.id)
            }
            guard !milestone.evidence.isEmpty else {
                throw GoalDecompositionValidationError.emptyEvidence(milestone.id)
            }
        }

        guard !decomposition.positionSeeds.isEmpty else {
            throw GoalDecompositionValidationError.emptyPositionSeeds
        }

        let dependencies = Dictionary(
            uniqueKeysWithValues: decomposition.capabilityTree.map { ($0.id, $0.dependsOn) }
        )
        for node in decomposition.capabilityTree {
            if let dependency = node.dependsOn, dependencies[dependency] == nil {
                throw GoalDecompositionValidationError.danglingDependency(dependency)
            }
        }
        guard !containsCycle(dependencies) else {
            throw GoalDecompositionValidationError.cyclicDependency
        }
    }

    private static func require(_ value: String, field: String) throws {
        guard !value.isEmpty else {
            throw GoalDecompositionValidationError.emptyField(field)
        }
    }

    private static func containsCycle(_ dependencies: [String: String?]) -> Bool {
        enum VisitState {
            case visiting
            case visited
        }

        var states: [String: VisitState] = [:]

        func visit(_ id: String) -> Bool {
            if states[id] == .visiting { return true }
            if states[id] == .visited { return false }

            states[id] = .visiting
            if let dependency = dependencies[id] ?? nil, visit(dependency) {
                return true
            }
            states[id] = .visited
            return false
        }

        return dependencies.keys.contains(where: visit)
    }

    private static func stripMarkdownFence(_ raw: String) -> String {
        var text = raw.trimmed
        guard text.hasPrefix("```") else { return text }

        if let firstLineBreak = text.firstIndex(of: "\n") {
            text = String(text[text.index(after: firstLineBreak)...])
        }
        if text.hasSuffix("```") {
            text.removeLast(3)
        }
        return text.trimmed
    }
}

private extension String {
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var nilIfEmpty: String? {
        isEmpty ? nil : self
    }
}
