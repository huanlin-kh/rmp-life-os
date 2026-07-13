import Foundation

struct OntologyCase {
    let input: String
    let expectedOntology: ResultClarificationGoalOntology.Kind
    let expectedGap: ResultClarificationGoalSchema.InformationGap?
    let minConfidence: Int
    let label: String
}

@discardableResult
func assertTrue(_ condition: Bool, _ message: String) -> Bool {
    if !condition {
        fputs("FAIL: \(message)\n", stderr)
        return false
    }
    fputs("PASS: \(message)\n", stderr)
    return true
}

func runOntologyTests() -> Bool {
    let cases: [OntologyCase] = [
        // Vision
        OntologyCase(input: "我想成功", expectedOntology: .vision, expectedGap: .definition, minConfidence: 70, label: "Vision·成功"),
        OntologyCase(input: "我想翻身", expectedOntology: .vision, expectedGap: .definition, minConfidence: 70, label: "Vision·翻身"),
        OntologyCase(input: "我想停止漂泊", expectedOntology: .vision, expectedGap: .definition, minConfidence: 70, label: "Vision·停止漂泊"),
        // Identity
        OntologyCase(input: "成为律师", expectedOntology: .identity, expectedGap: .components, minConfidence: 80, label: "Identity·律师"),
        OntologyCase(input: "我想成为健身教练", expectedOntology: .identity, expectedGap: .components, minConfidence: 80, label: "Identity·健身教练"),
        // State
        OntologyCase(input: "有底气", expectedOntology: .state, expectedGap: .definition, minConfidence: 75, label: "State·有底气"),
        OntologyCase(input: "更自信", expectedOntology: .state, expectedGap: .definition, minConfidence: 75, label: "State·更自信"),
        // Result
        OntologyCase(input: "100个付费用户", expectedOntology: .result, expectedGap: .verification, minConfidence: 85, label: "Result·付费用户"),
        OntologyCase(input: "月入2万", expectedOntology: .result, expectedGap: .verification, minConfidence: 85, label: "Result·月入2万"),
        OntologyCase(input: "减到60kg", expectedOntology: .result, expectedGap: .verification, minConfidence: 85, label: "Result·减到60kg"),
        // Method
        OntologyCase(input: "做自媒体", expectedOntology: .method, expectedGap: .purpose, minConfidence: 75, label: "Method·自媒体"),
        OntologyCase(input: "学英语", expectedOntology: .method, expectedGap: .purpose, minConfidence: 75, label: "Method·学英语"),
        OntologyCase(input: "我要考公", expectedOntology: .method, expectedGap: .direction, minConfidence: 75, label: "Method·考公→direction"),
        // Problem
        OntologyCase(input: "失业", expectedOntology: .problem, expectedGap: .repairGoal, minConfidence: 80, label: "Problem·失业"),
        OntologyCase(input: "迷茫", expectedOntology: .problem, expectedGap: .repairGoal, minConfidence: 80, label: "Problem·迷茫"),
        OntologyCase(input: "负债", expectedOntology: .problem, expectedGap: .repairGoal, minConfidence: 80, label: "Problem·负债"),
        // Relationship
        OntologyCase(input: "和父母关系变好", expectedOntology: .relationship, expectedGap: .result, minConfidence: 80, label: "Relationship·父母"),
        OntologyCase(input: "找到伴侣", expectedOntology: .relationship, expectedGap: .result, minConfidence: 80, label: "Relationship·伴侣"),
        // Value
        OntologyCase(input: "我想活得真实", expectedOntology: .value, expectedGap: .definition, minConfidence: 75, label: "Value·真实"),
        OntologyCase(input: "我想有意义", expectedOntology: .value, expectedGap: .definition, minConfidence: 75, label: "Value·有意义"),
    ]

    var ok = true
    for testCase in cases {
        let eval = ResultClarificationGoalUnderstandingEngine.evaluate(userInput: testCase.input)
        ok = assertTrue(
            eval.ontology.ontology == testCase.expectedOntology,
            "\(testCase.label) Ontology 应为 \(testCase.expectedOntology.rawValue)，实际 \(eval.ontology.ontology.rawValue)"
        ) && ok
        ok = assertTrue(
            eval.ontology.confidence >= testCase.minConfidence,
            "\(testCase.label) 置信度应 ≥ \(testCase.minConfidence)，实际 \(eval.ontology.confidence)"
        ) && ok
        if let expectedGap = testCase.expectedGap {
            ok = assertTrue(
                eval.primaryGap == expectedGap,
                "\(testCase.label) primaryGap 应为 \(expectedGap.rawValue)，实际 \(eval.primaryGap?.rawValue ?? "nil")"
            ) && ok
        }
        ok = assertTrue(!eval.canConverge, "\(testCase.label) 首轮不应收敛") && ok
    }

    // Fail 路径：Vision 不得直接带 result
    let visionEval = ResultClarificationGoalUnderstandingEngine.evaluate(userInput: "我想成功")
    let preflight = ResultClarificationGoalUnderstandingEngine.preflightCheck(evaluation: visionEval)
    ok = assertTrue(preflight.passed, "Vision·成功 preflight 应通过") && ok

    // Recovery
    let recoveryEval = ResultClarificationGoalUnderstandingEngine.evaluate(userInput: "不知道")
    ok = assertTrue(recoveryEval.primaryGap == .recovery, "Recovery·不知道 → recovery gap") && ok

    // Engine 路由
    ok = assertTrue(
        ResultClarificationGoalOntology.engineName(for: .identity) == "身份拆解引擎",
        "Identity 应对应身份拆解引擎"
    ) && ok

    return ok
}

@main
struct GoalOntologyTestMain {
    static func main() {
        let success = runOntologyTests()
        if success {
            fputs("ALL PASS: goal-ontology-engine (20 cases)\n", stderr)
        } else {
            fputs("SOME FAILED\n", stderr)
            exit(1)
        }
    }
}
