import Foundation

struct UnifiedCase: Decodable {
    let id: Int
    let input: String
    let expectedCategories: [String]
    let mode: String
    let priorTurns: [String]?
    let goalType: String?
}

struct FirstOptionExport: Encodable {
    let caseId: Int
    let input: String
    let domain: String
    let goalType: String
    let firstOptions: [String: String]
    let rawPendingOptions: [String]
    let outputPreview: String
}

@main
enum ExportFirstOptions {
    static func main() throws {
        let root = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? FileManager.default.currentDirectoryPath)
        let casesURL = root.appendingPathComponent("scripts/result-clarification-1000-cases.json")
        let outURL = root.appendingPathComponent("artifacts/result-clarification-1000-regression/first-options-export.json")
        let cases = try JSONDecoder().decode([UnifiedCase].self, from: Data(contentsOf: casesURL))
        ResultClarificationCaseLibrary.configureDataDirectory(root.appendingPathComponent("mylifeos/mylifeos/Data"))

        let labels = ["A", "B", "C", "D", "E"]
        var exports: [FirstOptionExport] = []

        for testCase in cases.sorted(by: { $0.id < $1.id }) {
            var state = ResultClarificationLocalEngine.State()
            var initialWish = testCase.input
            for prior in testCase.priorTurns ?? [] {
                let turn = ResultClarificationLocalEngine.turn(userMessage: prior, initialWish: initialWish, prior: state)
                state = turn.state
                if prior == testCase.priorTurns?.first { initialWish = prior }
            }
            let turn = ResultClarificationLocalEngine.turn(userMessage: testCase.input, initialWish: initialWish, prior: state)
            let pending = turn.state.pendingOptions
            var mapped: [String: String] = [:]

            if pending.count >= 2 {
                for (idx, opt) in pending.prefix(4).enumerated() {
                    mapped[labels[idx]] = opt
                }
                mapped["E"] = "以上都不是"
            } else if turn.outputText.contains("A ") && turn.outputText.contains("B ") {
                // target/detail structured reply
                let lines = turn.outputText.split(separator: "\n").map(String.init)
                for line in lines {
                    for label in labels.prefix(4) {
                        if line.hasPrefix("\(label) ") || line.hasPrefix("\(label)　") {
                            mapped[label] = line.dropFirst(2).trimmingCharacters(in: .whitespaces)
                        }
                    }
                }
                mapped["E"] = mapped["E"] ?? "以上都不是"
            }

            if mapped.isEmpty, let structured = ResultClarificationGoalStructure.buildReply(
                classification: ResultClarificationClassifier.classify(userInput: testCase.input)
            ) {
                for line in structured.split(separator: "\n").map(String.init) {
                    for label in labels.prefix(4) {
                        if line.hasPrefix("\(label) ") {
                            mapped[label] = line.dropFirst(2).trimmingCharacters(in: .whitespaces)
                        }
                    }
                }
                mapped["E"] = "以上都不是"
            }

            let gt = testCase.goalType ?? ResultClarificationGoalStructure.detect(userInput: testCase.input).rawValue
            exports.append(FirstOptionExport(
                caseId: testCase.id,
                input: testCase.input,
                domain: turn.state.currentCategory,
                goalType: gt,
                firstOptions: mapped,
                rawPendingOptions: pending,
                outputPreview: turn.outputText.replacingOccurrences(of: "\n", with: " | ")
            ))
        }

        try FileManager.default.createDirectory(at: outURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        try encoder.encode(exports).write(to: outURL)
        print("exported \(exports.count) cases -> \(outURL.path)")
    }
}
