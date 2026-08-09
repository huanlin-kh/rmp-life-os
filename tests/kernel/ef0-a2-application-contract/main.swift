import Foundation

struct PlanningApplicationContractFixtureBundle: Codable, Equatable {
    let intents: [PlanningIntent]
    let queries: [PlanningQuery]
    let results: [PlanningQueryResult]
}

guard CommandLine.arguments.count == 2 else {
    fatalError("Expected one fixture path")
}

let input = try Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1]))
let fixture = try JSONDecoder().decode(PlanningApplicationContractFixtureBundle.self, from: input)
let encoder = JSONEncoder()
encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
let output = try encoder.encode(fixture)
FileHandle.standardOutput.write(output)
