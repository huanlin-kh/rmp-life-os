import Foundation

nonisolated struct PlanningMockScenarioDataLoader: Sendable {
    let load: @Sendable (_ scenarioId: String) throws -> Data

    static func directory(_ rootURL: URL) -> PlanningMockScenarioDataLoader {
        PlanningMockScenarioDataLoader { scenarioId in
            try Data(contentsOf: rootURL.appendingPathComponent("\(scenarioId).json"))
        }
    }

    static func mainBundle() -> PlanningMockScenarioDataLoader {
        PlanningMockScenarioDataLoader { scenarioId in
            let nestedURL = Bundle.main.url(
                forResource: scenarioId,
                withExtension: "json",
                subdirectory: "PlanningMockFlow"
            )
            guard let url = nestedURL ?? Bundle.main.url(
                forResource: scenarioId,
                withExtension: "json"
            ) else { throw PlanningMockRuntimeError.scenarioNotFound }
            return try Data(contentsOf: url)
        }
    }
}

nonisolated struct PlanningMockScenarioCatalog: Sendable {
    private struct Envelope: Decodable {
        let fixtureVersion: String
        let schema: String
        let expected: String
        let value: PlanningMockScenario
    }

    private let loader: PlanningMockScenarioDataLoader

    init(loader: PlanningMockScenarioDataLoader) {
        self.loader = loader
    }

    func scenario(id: String) throws -> PlanningMockScenario {
        let envelope: Envelope
        do {
            envelope = try JSONDecoder().decode(Envelope.self, from: loader.load(id))
        } catch let error as PlanningMockRuntimeError {
            throw error
        } catch {
            throw PlanningMockRuntimeError.malformedCandidate
        }
        guard envelope.fixtureVersion == "1.0.0",
              envelope.schema == "planning-mock-scenario",
              envelope.expected == "valid",
              envelope.value.scenarioVersion == "1.0.0" else {
            throw PlanningMockRuntimeError.malformedCandidate
        }
        return envelope.value
    }
}
