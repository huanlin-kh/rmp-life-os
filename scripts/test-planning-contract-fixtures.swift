import Foundation

@main
enum PlanningContractFixtureMain {
    static func main() throws {
        let fixtureRoot = CommandLine.arguments.dropFirst().first ?? "tests/fixtures/planning"
        let summary = PlanningContractFixtureValidator.validate(root: URL(fileURLWithPath: fixtureRoot))
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(summary)
        print(String(decoding: data, as: UTF8.self))
    }
}
