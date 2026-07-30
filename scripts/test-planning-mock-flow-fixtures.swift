import Foundation

@main
enum PlanningMockFlowFixtureMain {
    static func main() throws {
        let arguments = Array(CommandLine.arguments.dropFirst())
        guard arguments.count == 2 else {
            throw NSError(domain: "PlanningMockFlowFixtureMain", code: 2)
        }

        let summary = PlanningMockFlowFixtureValidator.validate(
            validRoot: URL(fileURLWithPath: arguments[0]),
            invalidRoot: URL(fileURLWithPath: arguments[1])
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        print(String(decoding: try encoder.encode(summary), as: UTF8.self))
    }
}
