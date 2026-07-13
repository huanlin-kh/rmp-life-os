import Foundation

@main
enum StageFastLocalTest {
    static func main() {
        let start = Date()
        let stages = TerritoryPlanningStageAIService.localGoalStages(
            territoryName: "财富事业",
            endpoint: "赚到100万"
        )
        let elapsed = Date().timeIntervalSince(start)

        guard stages.count == 4 else {
            fail("expected exactly 4 stages, got \(stages.count)")
        }

        guard elapsed < 0.25 else {
            fail("local goal stages should be immediate, took \(elapsed)s")
        }

        let joined = stages
            .map { stage in
                "\(stage.phaseLabel) \(stage.cardTitle) \(stage.subtitle) \(stage.goals.joined(separator: " ")) \(stage.activities.map(\.text).joined(separator: " "))"
            }
            .joined(separator: "\n")

        guard joined.contains("100万") else {
            fail("stages should reference the user's concrete endpoint")
        }

        let staleTemplatePhrases = ["现金流盘点阶段", "财务自由稳态阶段"]
        for phrase in staleTemplatePhrases where joined.contains(phrase) {
            fail("stages should not use stale wealth template phrase: \(phrase)")
        }

        print("PASS territory planning stage fast local fallback in \(String(format: "%.4f", elapsed))s")
    }

    private static func fail(_ message: String) -> Never {
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    }
}
