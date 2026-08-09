import Foundation

actor BlockingEntryHandler: PlanningIntentHandling {
    private var callCount = 0
    private var releaseContinuation: CheckedContinuation<Void, Never>?

    func handle(_ intent: PlanningIntent) async -> PlanningEntryAuthorizationResult {
        callCount += 1
        if callCount == 1 {
            await withCheckedContinuation { continuation in
                releaseContinuation = continuation
            }
        }
        return .authorized(requestId: intent.requestId)
    }

    func waitUntilFirstCall() async {
        while callCount == 0 {
            await Task.yield()
        }
    }

    func releaseFirstCall() {
        releaseContinuation?.resume()
        releaseContinuation = nil
    }

    func calls() -> Int { callCount }
}

@main
struct EF0A3SwiftBoundaryMain {
    static func main() async throws {
        let decoder = JSONDecoder()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]

        let start = try decoder.decode(
            PlanningIntent.self,
            from: Data(#"{"version":"1.0.0","requestId":"start-1","kind":"startPlanning"}"#.utf8)
        )
        let submit = try decoder.decode(
            PlanningIntent.self,
            from: Data(#"{"version":"1.0.0","requestId":"submit-1","kind":"submitGoal","goalText":"Be healthier"}"#.utf8)
        )
        let resume = try decoder.decode(
            PlanningIntent.self,
            from: Data(#"{"version":"1.0.0","requestId":"resume-1","kind":"resumePlanning","goalId":"goal-1"}"#.utf8)
        )

        let entryHandler = PlanningEntryHandler()
        let directResults = [
            await entryHandler.handle(start),
            await entryHandler.handle(submit),
            await entryHandler.handle(resume),
        ]

        let blockingHandler = BlockingEntryHandler()
        let session = PlanningApplicationSession(intentHandler: blockingHandler)
        let firstTask = Task { await session.submit(start) }
        await blockingHandler.waitUntilFirstCall()
        let duplicate = await session.submit(start)
        await blockingHandler.releaseFirstCall()
        let first = await firstTask.value
        let retry = await session.submit(start)

        let output = SwiftBoundaryEvidence(
            directResults: directResults,
            sessionResults: [duplicate, first, retry],
            handlerCalls: await blockingHandler.calls()
        )
        FileHandle.standardOutput.write(try encoder.encode(output))
    }
}

private struct SwiftBoundaryEvidence: Encodable {
    let directResults: [PlanningEntryAuthorizationResult]
    let sessionResults: [PlanningEntryAuthorizationResult]
    let handlerCalls: Int
}
