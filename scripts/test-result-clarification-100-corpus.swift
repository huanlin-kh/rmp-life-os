import Foundation

struct AcceptanceCase: Decodable {
    let id: Int
    let input: String
    let expectedCategories: [String]
    let requiredGroups: [[String]]
    let forbiddenTerms: [String]
    let mode: String
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let url = root.appendingPathComponent("scripts/result-clarification-100-cases.json")

guard let data = try? Data(contentsOf: url) else {
    fputs("FAIL missing scripts/result-clarification-100-cases.json\n", stderr)
    exit(1)
}

let cases = try JSONDecoder().decode([AcceptanceCase].self, from: data)
guard cases.count == 100 else {
    fputs("FAIL expected 100 cases, got \(cases.count)\n", stderr)
    exit(1)
}
guard Set(cases.map(\.id)) == Set(1...100) else {
    fputs("FAIL case ids must be exactly 1...100\n", stderr)
    exit(1)
}
guard cases.allSatisfy({
    !$0.input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        && !$0.expectedCategories.isEmpty
        && !$0.requiredGroups.isEmpty
}) else {
    fputs("FAIL every case needs input, expected category, and expected answer groups\n", stderr)
    exit(1)
}
guard cases.filter({ $0.mode == "newGoalReset" }).map(\.id) == [99, 100] else {
    fputs("FAIL cases 99 and 100 must be newGoalReset cases\n", stderr)
    exit(1)
}

print("PASS 100 result clarification acceptance cases")
