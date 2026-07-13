import Foundation

private func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
    guard condition() else {
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    }
}

private func expectThrows(_ message: String, _ operation: () throws -> Void) {
    do {
        try operation()
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    } catch {}
}

@main
enum GoalReadinessTests {
    static func main() throws {
        let vague = GoalReadinessProfile.seed(goal: "学会编程", deadline: "30天")
        let vagueDecision = GoalReadinessEngine.evaluate(vague)
        expect(vagueDecision.status == .needsClarification, "vague learning goal must clarify")
        expect(vagueDecision.nextDimension == .intendedOutcome, "ask intended outcome first")

        expectThrows("model inference cannot satisfy readiness") {
            _ = try GoalReadinessEngine.merge(
                GoalProfilePatch(
                    intendedOutcome: "独立发布一个 App",
                    applicationContext: nil,
                    successEvidence: [],
                    source: .modelInference
                ),
                into: vague
            )
        }

        var ready = try GoalReadinessEngine.merge(
            .userAnswer(dimension: .intendedOutcome, values: ["独立完成一个可运行的记账 App"]),
            into: vague
        )
        ready = try GoalReadinessEngine.merge(
            .userAnswer(dimension: .applicationContext, values: ["iPhone 个人记账"]),
            into: ready
        )
        ready = try GoalReadinessEngine.merge(
            .userAnswer(dimension: .successEvidence, values: ["真机可以完成一次记账和查询"]),
            into: ready
        )
        expect(GoalReadinessEngine.evaluate(ready).status == .readyForArchitecture, "explicit evidence makes goal ready")
        expect(GoalReadinessEngine.evaluate(ready).nextDimension == nil, "ready goal has no next question")

        var exhausted = ready
        exhausted.successEvidence = []
        exhausted.resolvedDimensions.removeAll { $0 == .successEvidence }
        exhausted.questionCount = 5
        expect(GoalReadinessEngine.evaluate(exhausted).status == .clarificationLimitReached, "stop after five questions")

        expect(GoalProfileAnalysisPrompt.system.contains("只提取用户明确表达"), "analysis cannot invent facts")
        expect(GoalProfileAnalysisPrompt.system.contains("不得生成成长路径"), "analysis cannot generate a path")
        expect(GoalClarificationPrompt.system.contains("只询问一个缺口"), "one dimension per question")

        let relayWrappedAnalysis = #"""
        I'll return the requested structure now.```json
        {"normalizedGoal":"学会编程","goalDomain":null,"intendedOutcome":null,"applicationContext":null,"successEvidence":[],"source":"explicitGoal"}
        ```
        """#
        let relayPatch = try GoalProfileAnalysisParser.parse(relayWrappedAnalysis)
        expect(relayPatch.normalizedGoal == "学会编程", "extract JSON from relay prose")

        let questionJSON = #"""
        {
          "questionId": "programming_purpose",
          "targetDimension": "applicationContext",
          "question": "你最希望用编程完成什么？",
          "options": [
            {
              "id": "build_app",
              "title": "开发一个 App",
              "profilePatch": {
                "normalizedGoal": null,
                "goalDomain": null,
                "intendedOutcome": null,
                "applicationContext": "独立开发可运行的 App",
                "successEvidence": [],
                "source": "userAnswer"
              }
            },
            {
              "id": "career",
              "title": "找到开发工作",
              "profilePatch": {
                "normalizedGoal": null,
                "goalDomain": null,
                "intendedOutcome": null,
                "applicationContext": "达到初级开发岗位要求",
                "successEvidence": [],
                "source": "userAnswer"
              }
            },
            {
              "id": "automation",
              "title": "自动处理工作",
              "profilePatch": {
                "normalizedGoal": null,
                "goalDomain": null,
                "intendedOutcome": null,
                "applicationContext": "用程序自动处理重复工作",
                "successEvidence": [],
                "source": "userAnswer"
              }
            }
          ],
          "customAnswerAllowed": true
        }
        """#
        let question = try GoalClarificationQuestionParser.parse(
            questionJSON,
            expectedDimension: .applicationContext
        )
        let wrappedQuestion = "下面是问题。```json\n\(questionJSON)\n```"
        let relayQuestion = try GoalClarificationQuestionParser.parse(
            wrappedQuestion,
            expectedDimension: .applicationContext
        )
        expect(relayQuestion.options.count == 3, "extract relay-wrapped question JSON")
        expect(question.options.count == 3, "three options accepted")
        expect(question.customAnswerAllowed, "custom answer is required")
        expectThrows("reject wrong target dimension") {
            _ = try GoalClarificationQuestionParser.parse(
                questionJSON,
                expectedDimension: .successEvidence
            )
        }

        print("goal readiness assertions passed")
    }
}
