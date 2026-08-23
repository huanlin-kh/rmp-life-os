import Combine
import Foundation

#if !canImport(Supabase)
/// Compatibility-only lifecycle seam for the inherited standalone MVP-T11
/// Swift compiler harness, which intentionally compiles this file without the
/// iOS app target or its pinned Supabase dependency. Production builds always
/// resolve the real ClientAuthLifecycleController from Infrastructure/Auth.
@MainActor
final class ClientAuthLifecycleController {
    static func live() -> ClientAuthLifecycleController { ClientAuthLifecycleController() }
    func restoreClientAuthSession() async {}
    func suspendClientAuthSession() async {}
    func destroyClientAuthSession() async {}
}
#endif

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

    let intentRouter: ApplicationIntentRouter
    let problemArchiveStore: ProblemArchiveWorkspaceStore
    let gameState: GameState
    let preferences: UserDefaults
    let clientAuthLifecycle: ClientAuthLifecycleController

    /// The single production-flow projection owned by the existing Composition Root.
    /// SwiftUI receives the router through the environment and never constructs a
    /// second Session, Store, or Coordinator for T14 flows.
    var productionFlowViewState: ProductionFlowApplicationViewState {
        intentRouter.productionFlowViewState
    }

    private let makePlanningContext: PlanningContextFactory
    private let recoverPlanningContext: PlanningRecovery
    private var startupTask: Task<(PlanningCompositionContext?, Bool), Never>?
    private var startupToken: UUID?

    init(
        makePlanningContext: @escaping PlanningContextFactory,
        recoverPlanningContext: @escaping PlanningRecovery = { context in
            _ = await context.existingFlow.resumeLatest()
            return true
        },
        intentRouter: ApplicationIntentRouter = ApplicationAIComposition.intentRouter,
        gameState: GameState? = nil,
        preferences: UserDefaults = .standard,
        clientAuthLifecycle: ClientAuthLifecycleController? = nil,
        problemArchiveStore: ProblemArchiveWorkspaceStore = ProblemArchiveWorkspaceStore(
            repository: UserDefaultsProblemArchiveRepository()
        )
    ) {
        self.makePlanningContext = makePlanningContext
        self.recoverPlanningContext = recoverPlanningContext
        self.intentRouter = intentRouter
        self.gameState = gameState ?? GameState()
        self.preferences = preferences
        self.clientAuthLifecycle = clientAuthLifecycle ?? .live()
        self.problemArchiveStore = problemArchiveStore
        intentRouter.attach(preferences: preferences)
        intentRouter.attach(gameState: self.gameState)
        intentRouter.attach(problemArchiveStore: problemArchiveStore)
    }

    static func live() -> ApplicationCompositionRoot {
        ApplicationCompositionRoot(
            makePlanningContext: {
                PlanningApplicationComposition.makeDefaultContext()
            },
            recoverPlanningContext: { context in
                await context.existingFlow.resumeLatest()
                return true
            },
            intentRouter: ApplicationAIComposition.intentRouter
        )
    }

    static func resetStaleActionTabChromeFlagsOnColdLaunch(preferences: UserDefaults = .standard) {
        preferences.set(false, forKey: "action_tab_suppress_tab_background_v1")
        preferences.set(false, forKey: "action_tab_suppress_global_chrome_v1")
        preferences.set(false, forKey: "action_tab_focus_step_immersive_v1")
        preferences.set(false, forKey: "action_tab_victory_settlement_v1")
    }

    static func shouldPresentStarterGuideOnLaunch(preferences: UserDefaults = .standard) -> Bool {
        !preferences.bool(forKey: "hasSeenStarterGuideV3")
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

    func restoreClientAuthSession() async {
        await clientAuthLifecycle.restoreClientAuthSession()
    }

    func suspendClientAuthSession() async {
        await clientAuthLifecycle.suspendClientAuthSession()
    }

    func destroyClientAuthSession() async {
        await clientAuthLifecycle.destroyClientAuthSession()
    }

    func destroy() {
        startupTask?.cancel()
        startupTask = nil
        startupToken = nil
        planningContext = nil
        failureReason = nil
        state = .destroyed
        Task { await destroyClientAuthSession() }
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
