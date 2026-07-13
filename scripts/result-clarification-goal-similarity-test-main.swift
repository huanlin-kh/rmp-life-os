import Foundation

@main
enum ResultClarificationGoalSimilarityTests {
    static func main() {
        let refine = ResultClarificationGoalSimilarity.compute(
            input: "我要赚100万",
            anchors: ["我要赚钱"]
        )
        precondition(refine.band == .continueCurrent)
        precondition(refine.score >= GoalSimilarityBand.continueThreshold)

        let typo = ResultClarificationGoalSimilarity.compute(
            input: "想家庭合睦",
            anchors: ["家庭和睦"]
        )
        precondition(typo.band == .continueCurrent, "score=\(typo.score)")

        let prefix = ResultClarificationGoalSimilarity.compute(
            input: "想家庭和睦",
            anchors: ["家庭和睦"]
        )
        precondition(prefix.band == .continueCurrent)

        let cross = ResultClarificationGoalSimilarity.compute(
            input: "我想家庭和睦",
            anchors: ["我想考过教师资格证"]
        )
        precondition(cross.band == .switchGoal)

        print("PASS result clarification goal similarity")
    }
}
