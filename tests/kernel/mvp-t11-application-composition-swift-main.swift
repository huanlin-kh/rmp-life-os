import Foundation

final class UserDefaultsProblemArchiveRepository {}

final class ProblemArchiveWorkspaceStore {
    init(repository: UserDefaultsProblemArchiveRepository) {}
}

final class ApplicationIntentRouter {
    func attach(problemArchiveStore: ProblemArchiveWorkspaceStore) {}
    func attach(gameState: GameState) {}
    func attach(preferences: UserDefaults) {}
}

final class GameState {}

enum ApplicationAIComposition {
    static let intentRouter = ApplicationIntentRouter()
}

actor PlanningApplicationSession {}

@MainActor
final class PlanningExistingFlowBridge {
    private(set) var resumeCount = 0
    var shouldFailRecovery = false

    func resumeLatest() async {
        resumeCount += 1
        _ = shouldFailRecovery
    }

    init(coordinator: PlanningCoordinator) {}
    init() {}
}

@MainActor
final class PlanningCoordinator {
    static func makeDefaultMockFlow() -> PlanningCoordinator { PlanningCoordinator() }
}

enum HarnessError: Error { case unavailable }

@main
struct MVPT11ApplicationCompositionHarness {
    @MainActor
    static func main() async {
        var creations = 0
        let root = ApplicationCompositionRoot {
            creations += 1
            return PlanningCompositionContext(
                entrySession: PlanningApplicationSession(),
                existingFlow: PlanningExistingFlowBridge()
            )
        }

        async let firstStart: Void = root.start()
        async let duplicateStart: Void = root.start()
        _ = await (firstStart, duplicateStart)
        precondition(root.state == ApplicationCompositionRoot.LifecycleState.active)
        precondition(root.generation == 1)
        precondition(creations == 1)
        precondition(root.planningContext?.existingFlow.resumeCount == 1)

        root.suspend()
        precondition(root.state == ApplicationCompositionRoot.LifecycleState.suspended)
        precondition(root.planningContext == nil)

        await root.restart()
        precondition(root.state == ApplicationCompositionRoot.LifecycleState.active)
        precondition(root.generation == 2)
        precondition(creations == 2)

        root.destroy()
        precondition(root.state == ApplicationCompositionRoot.LifecycleState.destroyed)
        precondition(root.planningContext == nil)

        let failed = ApplicationCompositionRoot { throw HarnessError.unavailable }
        await failed.start()
        precondition(failed.state == ApplicationCompositionRoot.LifecycleState.unavailable)
        precondition(failed.failureReason == "composition_unavailable")
        print("MVP-T11_SWIFT_LIFECYCLE_PASS")
    }
}
