import Combine
import Foundation

@MainActor
final class ApplicationCompositionRoot: ObservableObject {
    enum LifecycleState: String, Equatable {
        case idle
        case starting
        case active
        case suspended
        case unavailable
        case destroyed
    }

    typealias PlanningContextFactory = @MainActor () throws -> PlanningCompositionContext
    typealias PlanningRecovery = @MainActor (PlanningCompositionContext) async -> Bool

    @Published private(set) var state: LifecycleState = .idle
    @Published private(set) var planningContext: PlanningCompositionContext?
    @Published private(set) var generation = 0
    @Published private(set) var failureReason: String?

    private let makePlanningContext: PlanningContextFactory
    private let recoverPlanningContext: PlanningRecovery
    private var startupTask: Task<(PlanningCompositionContext?, Bool), Never>?
    private var startupToken: UUID?

    init(
        makePlanningContext: @escaping PlanningContextFactory,
        recoverPlanningContext: @escaping PlanningRecovery = { context in
            _ = await context.existingFlow.resumeLatest()
            return true
        }
    ) {
        self.makePlanningContext = makePlanningContext
        self.recoverPlanningContext = recoverPlanningContext
    }

    static func live() -> ApplicationCompositionRoot {
        ApplicationCompositionRoot(
            makePlanningContext: {
                PlanningApplicationComposition.makeDefaultContext()
            },
            recoverPlanningContext: { context in
                await context.existingFlow.resumeLatest()
                return true
            }
        )
    }

    func start() async {
        if state == .active { return }
        if let startupTask, let startupToken {
            let outcome = await startupTask.value
            guard self.startupToken == startupToken, state == .starting else { return }
            self.startupTask = nil
            self.startupToken = nil
            apply(outcome)
            return
        }

        state = .starting
        failureReason = nil
        generation += 1
        let token = UUID()
        startupToken = token
        let task: Task<(PlanningCompositionContext?, Bool), Never> = Task {
            @MainActor [makePlanningContext, recoverPlanningContext] in
            do {
                let context = try makePlanningContext()
                return (
                    context as PlanningCompositionContext?,
                    await recoverPlanningContext(context)
                )
            } catch {
                return (nil, false)
            }
        }
        startupTask = task
        let outcome = await task.value
        guard startupToken == token else { return }
        startupTask = nil
        startupToken = nil
        apply(outcome)
    }

    func suspend() {
        startupTask?.cancel()
        startupTask = nil
        startupToken = nil
        planningContext = nil
        failureReason = nil
        state = .suspended
    }

    func restart() async {
        suspend()
        await start()
    }

    func destroy() {
        startupTask?.cancel()
        startupTask = nil
        startupToken = nil
        planningContext = nil
        failureReason = nil
        state = .destroyed
    }

    private func apply(_ outcome: (PlanningCompositionContext?, Bool)) {
        guard let context = outcome.0, outcome.1 else {
            planningContext = nil
            failureReason = "composition_unavailable"
            state = .unavailable
            return
        }
        planningContext = context
        failureReason = nil
        state = .active
    }
}
