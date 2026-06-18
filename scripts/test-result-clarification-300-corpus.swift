import Foundation

struct RegressionCase: Decodable {
    let id: Int
    let input: String
    let expectedCategories: [String]
    let expectation: String
    let mode: String
    let requiredTerms: [String]
    let forbiddenTerms: [String]
    let mustClarify: Bool
    let mayProceedToValidation: Bool
    let priorTurns: [String]
}

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("FAIL \(message)\n".utf8))
    exit(1)
}

let scriptURL = URL(fileURLWithPath: #filePath)
let corpusURL = scriptURL
    .deletingLastPathComponent()
    .appendingPathComponent("result-clarification-300-cases.json")

guard FileManager.default.fileExists(atPath: corpusURL.path) else {
    fail("missing corpus: \(corpusURL.path)")
}

let cases: [RegressionCase]
do {
    let data = try Data(contentsOf: corpusURL)
    cases = try JSONDecoder().decode([RegressionCase].self, from: data)
} catch {
    fail("cannot decode corpus: \(error)")
}

guard cases.count == 300 else {
    fail("expected 300 cases, got \(cases.count)")
}

let expectedIDs = Set(1...300)
let actualIDs = Set(cases.map(\.id))
guard actualIDs == expectedIDs else {
    let missing = expectedIDs.subtracting(actualIDs).sorted()
    let unexpected = actualIDs.subtracting(expectedIDs).sorted()
    fail("IDs must be exactly 1...300; missing=\(missing), unexpected=\(unexpected)")
}

guard cases.allSatisfy({ !$0.input.isEmpty && !$0.expectedCategories.isEmpty }) else {
    let invalidIDs = cases
        .filter { $0.input.isEmpty || $0.expectedCategories.isEmpty }
        .map(\.id)
    fail("input and expectedCategories must be non-empty for IDs \(invalidIDs)")
}

let newGoalResetIDs = cases
    .filter { $0.mode == "newGoalReset" }
    .map(\.id)
    .sorted()
guard newGoalResetIDs == [298, 299, 300] else {
    fail("newGoalReset IDs must be [298, 299, 300], got \(newGoalResetIDs)")
}

print("PASS 300 result clarification cases")
