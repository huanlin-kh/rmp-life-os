import Foundation

actor PlanningApplicationSession {}

@MainActor
final class PlanningExistingFlowBridge {}

@main
struct EF0A4ACompositionHarness {
    @MainActor
    static func main() {
        var sessionCreations = 0
        var flowCreations = 0
        let session = PlanningApplicationSession()
        let existingFlow = PlanningExistingFlowBridge()

        let assembly = PlanningApplicationAssembly(
            dependencies: PlanningCompositionDependencies(
                makeEntrySession: {
                    sessionCreations += 1
                    return session
                },
                makeExistingFlow: {
                    flowCreations += 1
                    return existingFlow
                }
            )
        )
        let context = assembly.makeContext()

        precondition(sessionCreations == 1)
        precondition(flowCreations == 1)
        precondition(context.entrySession === session)
        precondition(context.existingFlow === existingFlow)
        print("EF0-A4-A_SWIFT_COMPOSITION_PASS")
    }
}
