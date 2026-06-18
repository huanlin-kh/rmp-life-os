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

let allowedModes: Set<String> = ["singleTurn", "convergence", "newGoalReset"]
let invalidModeCases = cases.filter { !allowedModes.contains($0.mode) }
guard invalidModeCases.isEmpty else {
    let details = invalidModeCases.map { "\($0.id):\($0.mode)" }
    fail("mode must be one of \(allowedModes.sorted()); invalid cases \(details)")
}

func isBlank(_ value: String) -> Bool {
    value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
}

var blankFieldErrors: [String] = []
for item in cases {
    if isBlank(item.input) {
        blankFieldErrors.append("\(item.id)/input")
    }
    if isBlank(item.expectation) {
        blankFieldErrors.append("\(item.id)/expectation")
    }

    let arrayFields: [(String, [String])] = [
        ("expectedCategories", item.expectedCategories),
        ("requiredTerms", item.requiredTerms),
        ("forbiddenTerms", item.forbiddenTerms),
        ("priorTurns", item.priorTurns),
    ]
    for (field, values) in arrayFields {
        for (index, value) in values.enumerated() where isBlank(value) {
            blankFieldErrors.append("\(item.id)/\(field)[\(index)]")
        }
    }
}

guard blankFieldErrors.isEmpty else {
    fail("trimmed string values must be non-empty: \(blankFieldErrors)")
}

let emptyCategoryCases = cases.filter(\.expectedCategories.isEmpty).map(\.id)
guard emptyCategoryCases.isEmpty else {
    fail("expectedCategories arrays must be non-empty for IDs \(emptyCategoryCases)")
}

let newGoalResetIDs = cases
    .filter { $0.mode == "newGoalReset" }
    .map(\.id)
    .sorted()
guard newGoalResetIDs == [298, 299, 300] else {
    fail("newGoalReset IDs must be [298, 299, 300], got \(newGoalResetIDs)")
}

let expectedPriorTurnsByID: [Int: [String]] = [
    298: ["我要考公"],
    299: ["我想有钱", "A"],
    300: ["我要考公"],
]
for (id, expectedPriorTurns) in expectedPriorTurnsByID {
    guard let item = cases.first(where: { $0.id == id }) else {
        fail("missing case \(id) while checking priorTurns")
    }
    guard item.priorTurns == expectedPriorTurns else {
        fail("case \(id) priorTurns must be \(expectedPriorTurns), got \(item.priorTurns)")
    }
}

print("PASS 300 result clarification cases")
