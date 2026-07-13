import Foundation

private struct BridgeTestReport: Codable {
    let total: Int
    let passed: Int
    let failed: Int
    let failures: [String]
}

@main
enum RMPCoreBridgeTestMain {
    static func main() {
        var failures: [String] = []
        let allResults = ResultClarificationResultLibraryV1.allResults

        for item in allResults {
            let pipeline = RMPCorePipeline.runStandard(resultText: item.text, resultId: item.id)
            let expectedModules = [
                "result-clarification",
                "verification-goal",
                "position-engine",
                "blueprint-engine",
                "action-engine",
            ]
            if pipeline.completedModules != expectedModules {
                failures.append("\(item.id): modules=\(pipeline.completedModules.joined(separator: "→"))")
                continue
            }
            let state = pipeline.state
            if state.result != item.text {
                failures.append("\(item.id): result mismatch")
                continue
            }
            if state.verificationGoal?.isEmpty != false {
                failures.append("\(item.id): missing verificationGoal")
                continue
            }
            if state.blueprint?.firstFlag.isEmpty != false {
                failures.append("\(item.id): missing firstFlag")
                continue
            }
            if state.action?.title != state.blueprint?.firstFlag {
                failures.append("\(item.id): action mismatch")
            }
        }

        let report = BridgeTestReport(
            total: allResults.count,
            passed: allResults.count - failures.count,
            failed: failures.count,
            failures: failures
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? encoder.encode(report) {
            FileHandle.standardOutput.write(data)
            FileHandle.standardOutput.write(Data("\n".utf8))
        }

        if report.failed > 0 {
            exit(1)
        }
    }
}
