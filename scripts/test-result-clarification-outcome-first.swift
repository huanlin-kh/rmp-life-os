import Foundation

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() {
        fail(message)
    }
}

@main
struct OutcomeFirstTest {
    static func main() throws {
        let vagueInputs = ["我想赚钱", "我想变优秀", "我想财富自由"]
        for input in vagueInputs {
            let profile = ResultClarificationOutcomeProfiler.profile(
                surfaceExpression: input,
                history: []
            )
            let gate = ResultClarificationOutcomeGate.review(profile.outcomeSentence)
            expect(!profile.canRecommend, "\(input) should not be immediately recommendable")
            expect(!gate.passed, "\(input) should not pass outcome gate")
            expect(profile.missingSlot != .none, "\(input) should expose the missing slot")
            expect(profile.reply.contains("我目前判断你最想要的是"), "\(input) should use active diagnostic wording")
            expect(profile.reply.contains("依据是"), "\(input) should show evidence")
        }

        let paidUsers = ResultClarificationOutcomeProfiler.profile(
            surfaceExpression: "我想获得100个付费用户",
            history: []
        )
        expect(paidUsers.canRecommend, "paid-user result should be recommendable")
        expect(ResultClarificationOutcomeGate.review(paidUsers.outcomeSentence).passed, "paid-user result should pass gate")
        expect(paidUsers.outcomeSentence.contains("100个付费用户"), "paid-user result should preserve the concrete outcome")

        let provincialExam = ResultClarificationOutcomeProfiler.profile(
            surfaceExpression: "我想通过省考上岸",
            history: []
        )
        expect(provincialExam.canRecommend, "provincial exam result should be recommendable")
        expect(provincialExam.outcomeSentence.contains("省考"), "provincial exam result should preserve the object")

        let mediaMethod = ResultClarificationOutcomeProfiler.profile(
            surfaceExpression: "我想做自媒体",
            history: []
        )
        expect(!mediaMethod.canRecommend, "method input should not be directly recommendable")
        expect(mediaMethod.missingSlot == .desiredChange, "method input should ask for the desired real-world change")
        expect(mediaMethod.reply.contains("通过它获得什么现实成果"), "method input should ask for the real-world result, not execution details")

        let badAbstracts = ["财富自由", "变优秀", "核心诉求", "建立健康生活方式"]
        for text in badAbstracts {
            expect(!ResultClarificationOutcomeGate.review(text).passed, "\(text) should be blocked as abstract")
        }

        let aiServicePath = "mylifeos/mylifeos/Models/ResultClarificationAIService.swift"
        let chatPath = "mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift"
        let deepPath = "mylifeos/mylifeos/Models/ResultClarificationDeepAIService.swift"

        let aiService = try String(contentsOfFile: aiServicePath, encoding: .utf8)
        let chat = try String(contentsOfFile: chatPath, encoding: .utf8)
        let deep = try String(contentsOfFile: deepPath, encoding: .utf8)

        expect(aiService.contains("static func outcomeFirstTurn("), "AI service should expose outcome-first turn entry")
        expect(chat.contains("ResultClarificationAIService.outcomeFirstTurn("), "normal chat should use outcome-first turn")
        expect(deep.contains("ResultClarificationOutcomeProfiler.profile("), "Pro deep service should use outcome profiler")
        expect(deep.contains("ResultClarificationOutcomeGate.review("), "Pro deep service should gate trueResult")

        print("PASS result clarification outcome-first checks")
    }
}
