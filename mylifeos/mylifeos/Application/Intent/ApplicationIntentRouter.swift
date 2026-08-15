import Combine
import Foundation
import SwiftUI

typealias ApplicationClarifiedResult = ResultClarificationAIService.ClarifiedResult
typealias ApplicationClarificationTurn = ResultClarificationAIService.TurnResult
typealias ApplicationDeepDiagnosisInsights = DeepDiagnosisAIService.ExtractedInsights
typealias ApplicationQuickDirectionInsights = QuickDirectionAIService.ExtractedInsights
typealias ApplicationGoalConfirmationResult = TerritoryPlanningStepAIService.GoalConfirmationResult
typealias ApplicationObstacleRecommendation = TerritoryPlanningStepAIService.ObstacleRecommendation
typealias ApplicationActionResourcesRecommendation = TerritoryPlanningStepAIService.ActionResourcesRecommendation

struct SOPApplicationViewState {
    let currentSOP: TaskSOP?
    let activeTaskID: String

    static let empty = SOPApplicationViewState(currentSOP: nil, activeTaskID: "")
}

@dynamicMemberLookup
@MainActor
final class ApplicationCognitionIntentBoundary: ObservableObject {
    let objectWillChange = ObservableObjectPublisher()
    @Published var draftInput = ""

    private let authority: CognitionViewModel
    private let session: ApplicationIntentSession
    private var observer: AnyCancellable?

    init(authority: CognitionViewModel, session: ApplicationIntentSession) {
        self.authority = authority
        self.session = session
        self.draftInput = authority.draftInput
        observer = authority.objectWillChange.sink { [weak self] _ in
            Task { @MainActor in self?.objectWillChange.send() }
        }
    }

    subscript<Value>(dynamicMember keyPath: KeyPath<CognitionViewModel, Value>) -> Value {
        authority[keyPath: keyPath]
    }

    private func request(
        operation: ApplicationIntentOperation = .submit,
        source: String
    ) -> ApplicationIntent {
        ApplicationIntent(
            schemaVersion: ApplicationIntent.schemaVersion,
            requestId: UUID().uuidString,
            operation: operation,
            target: .evidence,
            actorReference: "current-human",
            correlationId: UUID().uuidString,
            subjectId: nil,
            expectedVersion: nil,
            humanConfirmed: operation == .confirm || operation == .delete,
            payload: ["action": operation.rawValue, "source": source]
        )
    }

    private func perform<Output: Sendable>(
        operation: ApplicationIntentOperation = .submit,
        source: String,
        action: @MainActor () async throws -> Output
    ) async -> Output? {
        switch await session.dispatch(request(operation: operation, source: source), operation: action) {
        case .success(let output): return output
        case .failure: return nil
        }
    }

    // Read-only projections.
    func defaultVentBindingMonsterId() -> String? { authority.defaultVentBindingMonsterId() }
    func liveOverallProgress(monsterId: String) -> Double { authority.liveOverallProgress(monsterId: monsterId) }
    func transcriptMessages(forMonsterStorageId id: String) -> [CognitionChatMessage] { authority.transcriptMessages(forMonsterStorageId: id) }
    func processLogProjection(for id: String) -> [InsightProcessLogEntry] { authority.processLogs(for: id) }
    func authoritativeSOPStepStrings(forMonsterId id: String) -> [String] { authority.authoritativeSOPStepStrings(forMonsterId: id) }
    func isModuleStepCompleted(monsterId: String, moduleName: String, stepText: String) -> Bool { authority.isModuleStepCompleted(monsterId: monsterId, moduleName: moduleName, stepText: stepText) }
    func insightLibraryCategoryChips() -> [String] { authority.insightLibraryCategoryChips() }
    func insightLibraryDisplayedItems() -> [InsightLibraryCardDTO] { authority.insightLibraryDisplayedItems() }
    func insightLibraryDetailContext(for card: InsightLibraryCardDTO) -> InsightLibraryDetailContext { authority.insightLibraryDetailContext(for: card) }
    func canOpenBlessingCardDetail(for card: InsightLibraryCardDTO) -> Bool { authority.canOpenBlessingCardDetail(for: card) }
    func canPromoteTamingMonsterToHome(id: String) -> Bool { authority.canPromoteTamingMonsterToHome(id: id) }

    /// Compatibility projection for existing, separately frozen Insight child views.
    /// New and migrated surfaces must use this boundary's read projections and commands.
    var legacyChildViewProjection: ApplicationCognitionIntentBoundary { self }

    // Commands. No writable authority escapes this Application boundary.
    func addCustomTamingMonster(name: String) async -> Bool { await void("addMonster") { self.authority.addCustomTamingMonster(name: name) } }
    func renameTamingMonster(id: String, newName: String) async -> Bool { await void("renameMonster") { self.authority.renameTamingMonster(id: id, newName: newName) } }
    func removeTamingMonster(id: String) async -> Bool { await void(.delete, "removeMonster") { self.authority.removeTamingMonster(id: id) } }
    func bindVentSessionToMonster(_ id: String?) async -> Bool { await void("bindVent") { self.authority.bindVentSessionToMonster(id) } }
    func startVoiceFlow(userSummary: String = "") async -> Bool { await void("startVoice") { self.authority.startVoiceFlow(userSummary: userSummary) } }
    func startTextFlow(opening: String) async -> Bool { await void("startText") { self.authority.startTextFlow(opening: opening) } }
    func openMainChatThread() async -> Bool { await void("openMainChat") { self.authority.openMainChatThread() } }
    func resumeMonsterChat(monsterId: String) async -> Bool { await void(.resume, "openMonsterChat") { self.authority.openMonsterChatThread(monsterId: monsterId) } }
    func beginFreshConversationForMonster(monsterId: String, initialDescription: String? = nil) async -> Bool { await void("freshConversation") { self.authority.beginFreshConversationForMonster(monsterId: monsterId, initialDescription: initialDescription) } }
    func consumeStrategicNavigationIntent() async -> Bool { await void("consumeNavigation") { self.authority.consumeStrategicNavigationIntent() } }
    func resetCurrentChatViewOnly() async -> Bool { await void("resetChat") { self.authority.resetCurrentChatViewOnly() } }
    func reloadTamingMonstersFromStorage() {
        Task { _ = await void(.retry, "reloadTamingMonsters") { self.authority.reloadTamingMonstersFromStorage() } }
    }
    func dismissTacticalBreakoutPresentation() async -> Bool { await void("dismissBreakout") { self.authority.dismissTacticalBreakoutPresentation() } }
    func dismissFirstFlagDraft() async -> Bool { await void("dismissFlag") { self.authority.dismissFirstFlagDraft() } }
    func refreshFirstFlagDraftIfReady() async -> Bool { await void("refreshFlag") { self.authority.refreshFirstFlagDraftIfReady() } }
    func fetchOpeningAssistantReply() async { _ = await perform(source: "fetchOpening") { await self.authority.fetchOpeningAssistantReply(); return true } }
    func uploadUserChatImage(jpegData: Data, caption: String?) async { _ = await perform(source: "uploadImage") { await self.authority.uploadUserChatImage(jpegData: jpegData, caption: caption); return true } }
    func sendUserText() async { _ = await perform(source: "sendText") { self.authority.draftInput = self.draftInput; await self.authority.sendUserText(); self.draftInput = self.authority.draftInput; return true } }
    func requestQuickBattleCard() async -> Bool { await perform(source: "quickBattle") { await self.authority.requestQuickBattleCard() } ?? false }
    func requestAlternateQuickBattleCard() async -> Bool { await perform(source: "alternateBattle") { await self.authority.requestAlternateQuickBattleCard() } ?? false }
    func fileCurrentChatToRosterAndGenerateSOP() async -> Bool { await perform(operation: .confirm, source: "fileChat") { await self.authority.fileCurrentChatToRosterAndGenerateSOP() } ?? false }
    func convertCurrentDiscussionToSOPAndStore() async -> Bool { await perform(operation: .confirm, source: "convertSOP") { await self.authority.convertCurrentDiscussionToSOPAndStore() } ?? false }
    func confirmPendingBreakdownDraftFromUI() async -> Bool { await void(.confirm, "confirmBreakdown") { self.authority.confirmPendingBreakdownDraftFromUI() } }
    func commitPendingMonsterFromBreakdown() async -> Bool {
        await void(.confirm, "commitPendingMonster") { self.authority.commitPendingMonsterFromBreakdown() }
    }
    func cancelPendingBreakdownDraft() async -> Bool { await void(.cancel, "cancelBreakdown") { self.authority.cancelPendingBreakdownDraft() } }
    func commitPendingFiveStageSOPToHome() async -> Bool { await void(.confirm, "commitFiveStage") { self.authority.commitPendingFiveStageSOPToHome() } }
    func syncSOPToAction(monsterId: String) async -> Bool { await void(.confirm, "syncSOP") { self.authority.syncMonsterSOPToActionTab(monsterId: monsterId) } }
    func syncMonsterSOPToActionTab(monsterId: String) {
        Task { _ = await syncSOPToAction(monsterId: monsterId) }
    }
    func duplicateCurrentBattleCardToTamingRoster() async -> Bool {
        await perform(operation: .confirm, source: "duplicateBattleCard") {
            self.authority.duplicateCurrentBattleCardToTamingRoster()
        } ?? false
    }
    func isBattleArchiveQuickActionDone(monsterId: String, actionLine: String) -> Bool {
        authority.isBattleArchiveQuickActionDone(monsterId: monsterId, actionLine: actionLine)
    }
    func markBattleArchiveQuickActionDone(
        monsterId: String,
        actionTitle: String,
        actionLine: String,
        durationSeconds: Int
    ) {
        Task {
            _ = await void(.confirm, "battleArchiveQuickAction") {
                self.authority.markBattleArchiveQuickActionDone(
                    monsterId: monsterId,
                    actionTitle: actionTitle,
                    actionLine: actionLine,
                    durationSeconds: durationSeconds
                )
            }
        }
    }
    func presentFirstFlagForGeneratedActionCard(monsterId: String) async -> Bool { await void("presentFlag") { self.authority.presentFirstFlagForGeneratedActionCard(monsterId: monsterId) } }
    func replaceSOPSummaries(id: String, steps: [String]) async -> Bool { await void(.confirm, "replaceSummaries") { self.authority.replaceMonsterSOPSummaries(id: id, steps: steps) } }
    func appendEvidenceLog(monsterId: String, source: InsightProcessLogEntry.Source, title: String, detail: String, isCompleted: Bool) async -> Bool { await void(.confirm, "appendLog") { self.authority.appendProcessLog(monsterId: monsterId, source: source, title: title, detail: detail, isCompleted: isCompleted) } }
    func replaceMonsterSOPSteps(monsterId: String, steps: [String], append: Bool = false, strategicBlueprint: CognitionStrategicBlueprintPayload? = nil) async -> Bool { await perform(operation: .confirm, source: "replaceSteps") { self.authority.replaceMonsterSOPSteps(monsterId: monsterId, steps: steps, append: append, strategicBlueprint: strategicBlueprint) } ?? false }
    func markInsightSOPStepTimerFinished(monsterId: String, stepId: UUID, stepTitle: String, durationMinutes: Int) async -> Bool { await void(.confirm, "finishTimer") { self.authority.markInsightSOPStepTimerFinished(monsterId: monsterId, stepId: stepId, stepTitle: stepTitle, durationMinutes: durationMinutes) } }
    func removeInsightSOPStepTimerCompletion(monsterId: String, stepId: UUID) async -> Bool { await void(.delete, "removeTimer") { self.authority.removeInsightSOPStepTimerCompletion(monsterId: monsterId, stepId: stepId) } }
    func saveProcessLogReviewNote(monsterId: String, logId: UUID, note: String) async -> Bool { await void(.confirm, "reviewLog") { self.authority.saveProcessLogReviewNote(monsterId: monsterId, logId: logId, note: note) } }
    func promoteTamingMonsterToHome(id: String) async -> Bool { await perform(operation: .confirm, source: "promoteMonster") { self.authority.promoteTamingMonsterToHome(id: id) } ?? false }
    func hideInsightLibraryCard(id: String) async -> Bool { await void(.delete, "hideCard") { self.authority.hideInsightLibraryCard(id: id) } }
    func saveInsightLibraryCardEdits(_ card: InsightLibraryCardDTO) async -> Bool { await void(.confirm, "saveCard") { self.authority.saveInsightLibraryCardEdits(card) } }
    func addInsightLibraryCustomCategory(_ raw: String) async -> Bool { await perform(operation: .confirm, source: "addCategory") { self.authority.addInsightLibraryCustomCategory(raw) } ?? false }

    private func void(_ operation: ApplicationIntentOperation = .submit, _ source: String, action: @MainActor @escaping () -> Void) async -> Bool {
        await perform(operation: operation, source: source) { action(); return true } ?? false
    }

    private func void(_ source: String, action: @MainActor @escaping () -> Void) async -> Bool {
        await void(.submit, source, action: action)
    }
}

struct ActionApplicationViewState: Equatable {
    var blueprintCreatedSourcesStore: String
    var tasksStore: String
    var preferredMainTaskID: String
    var totalXP: Int
    var totalCoins: Int
    var milestoneCertificatesStore: String
    var inventoryStore: String
    var chestOpenedToday: Bool
    var totalFocusSeconds: Int
    var calendarFocusSecondsToday: Int
    var calendarFocusDayAnchor: Double
    var userMonstersTamed: Int
    var userGatesAttacked: Int
    var levelRewardMilestone: Int
    var levelMilestoneClaimedStore: String
    var focusPrefStoresCountdown: Bool
    var focusDailyTargetMinutes: Int
    var focusDailyTargetTaskID: String
    var focusCovenantPlannedStartTimestamp: Double
    var focusPhoneLockEnabled: Bool
    var expeditionTemplateMigrated: Bool
    var completionStandardSanitized: Bool

    static let empty = Self(
        blueprintCreatedSourcesStore: "",
        tasksStore: "",
        preferredMainTaskID: "",
        totalXP: 0,
        totalCoins: 0,
        milestoneCertificatesStore: "",
        inventoryStore: "",
        chestOpenedToday: false,
        totalFocusSeconds: 0,
        calendarFocusSecondsToday: 0,
        calendarFocusDayAnchor: 0,
        userMonstersTamed: 0,
        userGatesAttacked: 0,
        levelRewardMilestone: 0,
        levelMilestoneClaimedStore: "",
        focusPrefStoresCountdown: true,
        focusDailyTargetMinutes: 15,
        focusDailyTargetTaskID: "",
        focusCovenantPlannedStartTimestamp: 0,
        focusPhoneLockEnabled: false,
        expeditionTemplateMigrated: false,
        completionStandardSanitized: false
    )

    static func load(from defaults: UserDefaults) -> Self {
        Self(
            blueprintCreatedSourcesStore: defaults.string(forKey: "blueprint_created_sources_v1") ?? "",
            tasksStore: defaults.string(forKey: "action_tasks_v2") ?? "",
            preferredMainTaskID: defaults.string(forKey: "action_preferred_main_task_id_v1") ?? "",
            totalXP: defaults.integer(forKey: "game_total_xp_v1"),
            totalCoins: defaults.integer(forKey: "game_total_coins_v1"),
            milestoneCertificatesStore: defaults.string(forKey: "game_milestone_certificates_v2") ?? "",
            inventoryStore: defaults.string(forKey: "game_inventory_v1") ?? "",
            chestOpenedToday: defaults.bool(forKey: "game_chest_opened_v1"),
            totalFocusSeconds: defaults.integer(forKey: "user_total_focus_seconds_v1"),
            calendarFocusSecondsToday: defaults.integer(forKey: "user_calendar_focus_seconds_today_v1"),
            calendarFocusDayAnchor: defaults.double(forKey: "user_calendar_focus_day_anchor_v1"),
            userMonstersTamed: defaults.integer(forKey: "user_monsters_tamed_v1"),
            userGatesAttacked: defaults.integer(forKey: "user_gates_attacked_v1"),
            levelRewardMilestone: defaults.integer(forKey: "user_level_reward_milestone_v1"),
            levelMilestoneClaimedStore: defaults.string(forKey: "user_level_milestone_claimed_v2") ?? "",
            focusPrefStoresCountdown: defaults.object(forKey: "action_focus_pref_countdown_v1") as? Bool ?? true,
            focusDailyTargetMinutes: max(1, defaults.object(forKey: "action_focus_daily_target_minutes_v1") as? Int ?? 15),
            focusDailyTargetTaskID: defaults.string(forKey: "action_focus_daily_target_task_id_v1") ?? "",
            focusCovenantPlannedStartTimestamp: defaults.double(forKey: "action_focus_covenant_planned_start_v1"),
            focusPhoneLockEnabled: defaults.bool(forKey: "action_focus_phone_lock_enabled_v1"),
            expeditionTemplateMigrated: defaults.bool(forKey: "action_expedition_home_template_migration_v6"),
            completionStandardSanitized: defaults.bool(forKey: "action_completion_standard_strip_dead_data_phrase_v1")
        )
    }
}

struct ActionFocusRoundViewState {
    let totalRounds: Int
    let consecutiveRounds: Int
    let highestConsecutiveRounds: Int
    let consecutiveStreakRanks: [FocusConsecutiveStreakRank]
    let roundHistory: [FocusRoundHistoryItem]
    let daysWithRounds: Set<String>
}

struct ActionGameViewState {
    let level: Int
    let xp: Int
    let competitiveScore: Int
    let assetReward: Int
    let rankIndex: Int
    let promotionPending: Bool
    let milestoneCount: Int
    let accumulatedActiveDays: Int
    let promotionGuidancePresented: Bool
    let currentEnergy: Int
    let currentTaskSOP: TaskSOP?
    let abyssModeEnabled: Bool
    let currentActiveTask: ActiveFocusTaskSnapshot?
    let activeStepPointer: (monsterID: String, stepID: UUID)?
    let promotionEligibleForChallenge: Bool
    let userStats: UserStats
    let currentRank: CurrentRankState
    let currentRankConfig: RankConfig
    let nextRankConfig: RankConfig?
    let isDailyRankProgressCreditFullyConsumed: Bool
    let scoreWealthModule: ScoreWealthModule
    let focusStreakConsecutiveCalendarDays: Int

    func calculateWealth() -> Int { userStats.wealth }
}

/// The only execution surface exposed to SwiftUI. It owns request construction and
/// delegates to existing Application boundaries without exposing their concrete types.
@MainActor
final class ApplicationIntentRouter: ObservableObject {
    let operationViewState: ApplicationIntentViewState
    @Published private(set) var streamingText = ""
    @Published private(set) var isStreaming = false
    @Published private(set) var problemArchiveViewState = ProblemArchiveApplicationViewState.empty
    @Published private(set) var lifecycleViewState = ApplicationLifecycleViewState.empty
    @Published private(set) var companionViewState = CompanionApplicationViewState.empty
    @Published private(set) var expeditionSemanticState = ActionExpeditionSemanticStateSnapshot.empty
    @Published private(set) var actionViewState = ActionApplicationViewState.empty
    @Published private(set) var cognitionTacticsRevision = 0
    @Published private(set) var sopViewState = SOPApplicationViewState.empty
    @Published private(set) var expeditionRevision = 0
    @Published private(set) var blueprintViewState = BlueprintApplicationViewState.empty
    @Published private(set) var productionFlowViewState = ProductionFlowApplicationViewState.empty

    private let session: ApplicationIntentSession
    private let applicationAI: ApplicationAICapability
    private var preferences: UserDefaults?
    private weak var problemArchiveStore: ProblemArchiveWorkspaceStore?
    private weak var gameState: GameState?
    private let cognitionAuthority: CognitionViewModel
    let cognitionBoundary: ApplicationCognitionIntentBoundary
    private let expeditionSemanticAuthority = ActionExpeditionApplicationComposition.makeSemanticStateAuthority()
    private var authorityObservers = Set<AnyCancellable>()

    private enum LifecycleKey {
        static let starterGuideSeen = "hasSeenStarterGuideV3"
        static let pendingExpeditionWelcome = "pendingExpeditionRoadWelcomeDialogV1"
        static let pendingPositionEntry = "pendingStarterGuidePositionEntryDialogV1"
        static let suppressGlobalChrome = "action_tab_suppress_global_chrome_v1"
        static let suppressTabBackground = "action_tab_suppress_tab_background_v1"
        static let victorySettlement = "action_tab_victory_settlement_v1"
        static let focusStepImmersive = "action_tab_focus_step_immersive_v1"
        static let pendingCompanionInsightFlow = "pending_companion_insight_flow_v1"
        static let pendingCompanionReviewMonsterId = "pending_companion_review_monster_id_v1"
        static let pendingBlueprintResumeSource = "pending_blueprint_territory_resume_source_raw_v1"
    }

    init(
        session: ApplicationIntentSession,
        applicationAI: ApplicationAICapability
    ) {
        self.session = session
        self.operationViewState = session.viewState
        self.applicationAI = applicationAI
        let cognitionAuthority = CognitionViewModel()
        self.cognitionAuthority = cognitionAuthority
        self.cognitionBoundary = ApplicationCognitionIntentBoundary(
            authority: cognitionAuthority,
            session: session
        )
        applicationAI.$streamingText.assign(to: &$streamingText)
        applicationAI.$isStreaming.assign(to: &$isStreaming)
        expeditionSemanticAuthority.$snapshot.assign(to: &$expeditionSemanticState)
        operationViewState.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &authorityObservers)
        cognitionAuthority.objectWillChange
            .sink { [weak self] _ in
                Task { @MainActor in self?.cognitionTacticsRevision &+= 1 }
            }
            .store(in: &authorityObservers)
    }

    /// Converts an internal failure to the single safe Application presentation surface.
    /// Views may render this copy but never receive infrastructure diagnostics.
    func safeErrorMessage(for error: Error) -> String {
        operationViewState.fail(error)
        return operationViewState.errorMessage ?? ApplicationSafeErrorMapper.message(for: error)
    }

    func refreshApplicationProjections() {
        refreshLifecycleViewState()
        refreshCompanionViewState()
        refreshActionViewState()
        refreshBlueprintViewState()
        refreshProductionFlowViewState()
    }

    func attach(problemArchiveStore: ProblemArchiveWorkspaceStore) {
        self.problemArchiveStore = problemArchiveStore
        refreshProblemArchiveViewState()
    }

    func attach(preferences: UserDefaults) {
        self.preferences = preferences
        refreshLifecycleViewState()
        refreshCompanionViewState()
        refreshActionViewState()
        refreshBlueprintViewState()
        refreshProductionFlowViewState()
    }

    func attach(gameState: GameState) {
        self.gameState = gameState
        gameState.objectWillChange
            .sink { [weak self] _ in
                Task { @MainActor in
                    await Task.yield()
                    self?.refreshLifecycleViewState()
                    self?.refreshSOPViewState()
                }
            }
            .store(in: &authorityObservers)
        NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)
            .sink { [weak self] _ in
                Task { @MainActor in
                    self?.refreshLifecycleViewState()
                    self?.refreshCompanionViewState()
                    self?.refreshActionViewState()
                    self?.refreshBlueprintViewState()
                    self?.refreshProductionFlowViewState()
                }
            }
            .store(in: &authorityObservers)
        NotificationCenter.default.publisher(for: .actionTasksStoreDidMutateExternally)
            .sink { [weak self] _ in
                Task { @MainActor in self?.refreshCompanionViewState() }
            }
            .store(in: &authorityObservers)
        ExpeditionBlueprintStore.shared.objectWillChange
            .sink { [weak self] _ in
                Task { @MainActor in
                    await Task.yield()
                    self?.refreshCompanionViewState()
                    self?.expeditionRevision &+= 1
                }
            }
            .store(in: &authorityObservers)
        refreshLifecycleViewState()
        refreshCompanionViewState()
        refreshSOPViewState()
        refreshBlueprintViewState()
        refreshProductionFlowViewState()
    }

    private func refreshProductionFlowViewState() {
        guard let defaults = preferences else {
            productionFlowViewState = .empty
            return
        }
        productionFlowViewState = ProductionFlowApplicationViewState(
            totalCoins: defaults.object(forKey: "game_total_coins_v1") as? Int ?? 12_860,
            totalGems: defaults.object(forKey: "game_gems_v1") as? Int ?? 1_240,
            seaBreezePoints: defaults.object(forKey: "sea_breeze_points_v1") as? Int ?? 450,
            baseDisplayName: defaults.string(forKey: "base_display_name_v1") ?? "海风的约定",
            tasksStore: defaults.string(forKey: "action_tasks_v2") ?? "",
            cottageDecorationLayout: defaults.string(forKey: "cottage_decoration_layout_v1") ?? "",
            cottageLevel: defaults.object(forKey: "cottage_level_v1") as? Int ?? 3,
            cottageUpgradeProgress: defaults.object(forKey: "cottage_upgrade_progress_v1") as? Int ?? 320,
            cottageFocusRoundsToday: defaults.object(forKey: "cottage_focus_rounds_today_v1") as? Int ?? 2,
            cottageFocusRoundGoal: defaults.object(forKey: "cottage_focus_round_goal_v1") as? Int ?? 4,
            cottageFocusRewardCoins: defaults.object(forKey: "cottage_focus_reward_coins_v1") as? Int ?? 600,
            partnerHungerValue: defaults.object(forKey: "partner_hunger_value_v1") as? Double ?? 0.58,
            partnerHungerLastUpdate: defaults.double(forKey: "partner_hunger_last_update_ts_v1"),
            partnerLastFeed: defaults.double(forKey: "partner_last_feed_ts_v1"),
            partnerConfideCountToday: defaults.integer(forKey: "partner_confide_count_today_v1"),
            tamingMonstersData: defaults.data(forKey: "insightTamingMonsters.v1") ?? Data(),
            totalFocusSeconds: defaults.integer(forKey: "user_total_focus_seconds_v1"),
            totalFocusMinutes: defaults.integer(forKey: "user_total_focus_minutes_v1"),
            monstersTamed: defaults.integer(forKey: "user_monsters_tamed_v1"),
            gatesAttacked: defaults.integer(forKey: "user_gates_attacked_v1"),
            guardianRapport: defaults.integer(forKey: "user_guardian_rapport_v1"),
            milestoneCertificatesStore: defaults.string(forKey: "game_milestone_certificates_v2") ?? "",
            todayFocusSeconds: defaults.integer(forKey: "user_calendar_focus_seconds_today_v1"),
            careerTotalXP: defaults.integer(forKey: "game_total_xp_v1"),
            honorFocusTrendTestHours: defaults.string(forKey: "honor_focus_trend_test_hours_v1") ?? "{}",
            chestOpenedToday: defaults.bool(forKey: "game_chest_opened_v1"),
            cornerCompanionEnabled: defaults.object(forKey: "ui_show_corner_companion_v1") as? Bool ?? true,
            honorOpenRankDetail: defaults.bool(forKey: "honor_open_rank_detail_v1"),
            isProMember: defaults.bool(forKey: ProMembershipStore.activeStorageKey),
            appSkinRawValue: defaults.string(forKey: "app_skin_v1") ?? AppSkin.defaultSkin.rawValue,
            persistedTotalRounds: defaults.integer(forKey: FocusRoundStatsStore.totalStartedKey),
            persistedGrowthValue: defaults.integer(forKey: GrowthValueStore.totalKey),
            persistedFocusRoundEventsData: defaults.data(forKey: FocusRoundStatsStore.eventsKey) ?? Data(),
            persistedSettlementOutcomesData: defaults.data(forKey: FocusRoundStatsStore.settlementOutcomesKey) ?? Data(),
            persistedCommittedActionsData: defaults.data(forKey: CommittedActionStore.storageKey) ?? Data()
        )
    }

    private func mutateProductionPreferences(
        operation: ApplicationIntentOperation = .submit,
        target: ApplicationIntentTarget,
        source: String,
        humanConfirmed: Bool = false,
        mutation: @MainActor (UserDefaults) -> Void
    ) async -> Bool {
        guard let preferences else { return false }
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: operation, target: target, source: source, humanConfirmed: humanConfirmed)
        ) {
            mutation(preferences)
            return true
        }
        refreshProductionFlowViewState()
        if case .success = result { return true }
        return false
    }

    func saveCottageDecorationLayout(_ value: String) async -> Bool {
        await mutateProductionPreferences(target: .base, source: "Cottage.decoration") {
            $0.set(value, forKey: "cottage_decoration_layout_v1")
        }
    }

    func feedCompanion(hungerValue: Double, at timestamp: Double) async -> Bool {
        await mutateProductionPreferences(operation: .confirm, target: .companion, source: "Companion.feed", humanConfirmed: true) {
            $0.set(hungerValue, forKey: "partner_hunger_value_v1")
            $0.set(timestamp, forKey: "partner_hunger_last_update_ts_v1")
            $0.set(timestamp, forKey: "partner_last_feed_ts_v1")
        }
    }

    func recordCompanionConfide(count: Int) async -> Bool {
        await mutateProductionPreferences(target: .companion, source: "Companion.confide") {
            $0.set(count, forKey: "partner_confide_count_today_v1")
        }
    }

    func saveHonorTasks(_ value: String) async -> Bool {
        await mutateProductionPreferences(target: .honor, source: "Honor.tasks") {
            $0.set(value, forKey: "action_tasks_v2")
        }
    }

    func saveHonorCertificates(_ value: String) async -> Bool {
        await mutateProductionPreferences(target: .honor, source: "Honor.certificates") {
            $0.set(value, forKey: "game_milestone_certificates_v2")
        }
    }

    func saveHonorFocusTrendHours(_ value: String) async -> Bool {
        await mutateProductionPreferences(target: .honor, source: "Honor.focusTrend") {
            $0.set(value, forKey: "honor_focus_trend_test_hours_v1")
        }
    }

    func setHonorRankDetailPresented(_ value: Bool) async -> Bool {
        await mutateProductionPreferences(target: .honor, source: "Honor.rankDetail") {
            $0.set(value, forKey: "honor_open_rank_detail_v1")
        }
    }

    func setCornerCompanionEnabled(_ value: Bool) async -> Bool {
        await mutateProductionPreferences(target: .honor, source: "Honor.cornerCompanion") {
            $0.set(value, forKey: "ui_show_corner_companion_v1")
        }
    }

    func deactivateProMembership() async -> Bool {
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .confirm, target: .membership, source: "Honor.deactivatePro", humanConfirmed: true)
        ) {
            ProMembershipStore.deactivatePro()
            return true
        }
        refreshProductionFlowViewState()
        if case .success = result { return true }
        return false
    }

    func markHonorChestOpened() async -> Bool {
        await mutateProductionPreferences(operation: .confirm, target: .honor, source: "Honor.openChest", humanConfirmed: true) {
            $0.set(true, forKey: "game_chest_opened_v1")
        }
    }

    func setHonorAppSkin(_ rawValue: String) async -> Bool {
        await mutateProductionPreferences(target: .honor, source: "Honor.appSkin") {
            $0.set(rawValue, forKey: "app_skin_v1")
        }
    }

    private func refreshBlueprintViewState() {
        guard let defaults = preferences else {
            blueprintViewState = .empty
            return
        }
        blueprintViewState = BlueprintApplicationViewState(
            totalFocusMinutes: defaults.integer(forKey: "user_total_focus_minutes_v1"),
            todayFocusSeconds: defaults.integer(forKey: "user_calendar_focus_seconds_today_v1"),
            tasksStore: defaults.string(forKey: TaskViewModel.storageKey) ?? "",
            createdSourcesStore: defaults.string(forKey: "blueprint_created_sources_v1") ?? "",
            didBootstrapZeroTerritory: defaults.bool(forKey: "blueprint_zero_territory_bootstrap_v2"),
            didApplyUnlockEmptyMigration: defaults.bool(forKey: "blueprint_unlock_empty_territory_migrated_v1"),
            monthlyRenameCount: defaults.integer(forKey: "blueprint_territory_rename_monthly_count_v1"),
            monthlyRenameMonthTag: defaults.string(forKey: "blueprint_territory_rename_month_tag_v1") ?? "",
            stagnationSnoozeJSON: defaults.string(forKey: "blueprint_stagnation_alert_snooze_v1") ?? "{}"
        )
    }

    private func mutateBlueprintDefaults(source: String, mutation: @MainActor (UserDefaults) -> Void) async -> Bool {
        guard let preferences else { return false }
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .confirm, target: .planning, source: source, humanConfirmed: true)
        ) {
            mutation(preferences)
            return true
        }
        refreshBlueprintViewState()
        refreshCompanionViewState()
        if case .success = result { return true }
        return false
    }

    func setBlueprintTasksStore(_ value: String) async -> Bool {
        await mutateBlueprintDefaults(source: "Blueprint.tasks") { $0.set(value, forKey: TaskViewModel.storageKey) }
    }

    func setBlueprintCreatedSources(_ value: String) async -> Bool {
        await mutateBlueprintDefaults(source: "Blueprint.sources") { $0.set(value, forKey: "blueprint_created_sources_v1") }
    }

    func setBlueprintBootstrapCompleted(_ value: Bool) async -> Bool {
        await mutateBlueprintDefaults(source: "Blueprint.bootstrap") { $0.set(value, forKey: "blueprint_zero_territory_bootstrap_v2") }
    }

    func setBlueprintUnlockMigrationCompleted(_ value: Bool) async -> Bool {
        await mutateBlueprintDefaults(source: "Blueprint.unlockMigration") { $0.set(value, forKey: "blueprint_unlock_empty_territory_migrated_v1") }
    }

    func setBlueprintRenameQuota(monthTag: String, count: Int) async -> Bool {
        await mutateBlueprintDefaults(source: "Blueprint.renameQuota") {
            $0.set(monthTag, forKey: "blueprint_territory_rename_month_tag_v1")
            $0.set(count, forKey: "blueprint_territory_rename_monthly_count_v1")
        }
    }

    func setBlueprintStagnationSnooze(_ value: String) async -> Bool {
        await mutateBlueprintDefaults(source: "Blueprint.stagnation") {
            $0.set(value, forKey: "blueprint_stagnation_alert_snooze_v1")
        }
    }

    func addBlueprintFocusForTesting(seconds: Int, minutes: Int) async -> Bool {
        await mutateBlueprintDefaults(source: "Blueprint.testFocus") {
            $0.set($0.integer(forKey: "user_calendar_focus_seconds_today_v1") + seconds, forKey: "user_calendar_focus_seconds_today_v1")
            $0.set($0.integer(forKey: "user_total_focus_minutes_v1") + minutes, forKey: "user_total_focus_minutes_v1")
        }
    }

    func insightStoredString(forKey key: String) -> String? {
        preferences?.string(forKey: key)
    }

    func insightStoredData(forKey key: String) -> Data? {
        preferences?.data(forKey: key)
    }

    func consumeInsightStoredString(forKey key: String) async -> String? {
        guard let preferences,
              let value = preferences.string(forKey: key) else { return nil }
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .resume, target: .evidence, source: "Insight.consumeStoredString")
        ) {
            preferences.removeObject(forKey: key)
            return true
        }
        if case .success = result { return value }
        return nil
    }

    func scheduleInsightStoredString(_ value: String, forKey key: String) {
        guard let preferences else { return }
        Task {
            let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
                intent(operation: .confirm, target: .evidence, source: "Insight.storeString")
            ) {
                preferences.set(value, forKey: key)
                return true
            }
            if case .failure = result { return }
        }
    }

    func scheduleInsightStoredData(_ value: Data, forKey key: String) {
        guard let preferences else { return }
        Task {
            let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
                intent(operation: .confirm, target: .evidence, source: "Insight.storeData")
            ) {
                preferences.set(value, forKey: key)
                return true
            }
            if case .failure = result { return }
        }
    }

    private func refreshSOPViewState() {
        sopViewState = SOPApplicationViewState(
            currentSOP: gameState?.currentTaskSOP,
            activeTaskID: gameState?.currentActiveTask?.id.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        )
    }

    private func mutateSOP(
        operation: ApplicationIntentOperation = .confirm,
        source: String,
        mutation: @MainActor (GameState) -> Void
    ) async -> Bool {
        guard let gameState else { return false }
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: operation, target: .sop, source: source, humanConfirmed: true)
        ) {
            mutation(gameState)
            return true
        }
        refreshSOPViewState()
        if case .success = result { return true }
        return false
    }

    func installGeneratedSOP(_ sop: TaskSOP) async -> Bool {
        await mutateSOP(source: "SOPDetailView.generated") { $0.currentTaskSOP = sop }
    }

    func resolveSOPStep(stepID: UUID?) async -> Bool {
        guard let stepID else { return false }
        return await mutateSOP(source: "SOPDetailView.resolve") { state in
            guard var sop = state.currentTaskSOP else { return }
            let stageIndex = sop.currentStageIndex
            let source = sop.stages.flatMap(\.steps).first(where: { $0.id == stepID })?.source
            if source == .aiCoaching { _ = state.awardCompetitiveScoreForCoachPatch(desiredGain: 2) }
            sop.markStepDone(stageIndex: stageIndex, stepId: stepID)
            state.currentTaskSOP = sop
        }
    }

    func completeSOPStep(stepID: UUID, stageIndex: Int, source: SOPStepSource?) async -> Bool {
        await mutateSOP(source: "SOPDetailView.completeStep") { state in
            if source == .aiCoaching { _ = state.awardCompetitiveScoreForCoachPatch(desiredGain: 2) }
            guard var sop = state.currentTaskSOP else { return }
            sop.markStepDone(stageIndex: stageIndex, stepId: stepID)
            state.currentTaskSOP = sop
        }
    }

    func moveSOPSteps(stageIndex: Int, fromOffsets: IndexSet, toOffset: Int) async -> Bool {
        await mutateSOP(source: "SOPDetailView.moveSteps") { state in
            guard var sop = state.currentTaskSOP else { return }
            sop.moveSteps(inStage: stageIndex, fromOffsets: fromOffsets, toOffset: toOffset)
            state.currentTaskSOP = sop
        }
    }

    func startSOPStepFocus(taskName: String, step: SOPStep, stageIndex: Int, taskID: String) async -> Bool {
        await mutateSOP(operation: .start, source: "SOPDetailView.startFocus") { state in
            state.activeStepPointer = (monsterID: taskName, stepID: step.id)
            state.initiateSOPStepFocus(
                stepID: step.id,
                stageIndex: stageIndex,
                title: step.content,
                minutes: step.estimatedMinutes,
                taskID: taskID
            )
        }
    }

    func insertSOPCoachPatch(_ description: String) async -> Bool {
        await mutateSOP(source: "SOPDetailView.insertCoachPatch") {
            $0.insertPatchStepIntoCurrentTaskSOP(description: description)
        }
    }

    func localSOPFallback(taskName: String) -> TaskSOP {
        SOPAIService.localFallback(taskName: taskName)
    }

    private func refreshLifecycleViewState() {
        guard let defaults = preferences else {
            lifecycleViewState = .empty
            return
        }
        lifecycleViewState = ApplicationLifecycleViewState(
            rankIndex: gameState?.rankIndex ?? 0,
            rankIcon: gameState?.currentRank.icon ?? "",
            rankName: gameState?.currentRank.name ?? "",
            accumulatedActiveDays: gameState?.accumulatedActiveDays ?? 0,
            promotionGuidancePresented: gameState?.promotionGuidancePresented ?? false,
            promotionGuidanceTitle: gameState?.promotionGuidanceAlertTitle ?? "",
            promotionGuidanceMessage: gameState?.promotionGuidanceAlertMessage ?? "",
            hasSeenStarterGuide: defaults.bool(forKey: LifecycleKey.starterGuideSeen),
            pendingExpeditionRoadWelcome: defaults.bool(forKey: LifecycleKey.pendingExpeditionWelcome),
            pendingStarterGuidePositionEntry: defaults.bool(forKey: LifecycleKey.pendingPositionEntry),
            actionTabSuppressGlobalChrome: defaults.bool(forKey: LifecycleKey.suppressGlobalChrome),
            actionTabSuppressTabBackground: defaults.bool(forKey: LifecycleKey.suppressTabBackground),
            actionTabVictorySettlement: defaults.bool(forKey: LifecycleKey.victorySettlement),
            actionTabFocusStepImmersive: defaults.bool(forKey: LifecycleKey.focusStepImmersive)
        )
    }

    private func refreshCompanionViewState() {
        let rawTasks = LegacyRuntimeBoundary.string(for: .actionTasksV2)
        let tasks: [TaskItem] = {
            guard let data = rawTasks.data(using: .utf8),
                  let decoded = try? JSONDecoder().decode([TaskItem].self, from: data)
            else { return [] }
            return decoded
        }()
        let rawSources = preferences?.string(forKey: "blueprint_created_sources_v1") ?? ""
        let sources = BlueprintStrategyAdvisor.createdSources(from: rawSources)
        let recommended = BlueprintStrategyAdvisor.recommendedSource(createdSources: sources, allTasks: tasks)
        let scopedTasks = recommended.map { source in tasks.filter { $0.source == source } } ?? []
        let completedCount = scopedTasks.filter { $0.status == .completed }.count
        let pending = scopedTasks.first { $0.status != .completed }
        let rawName = recommended
            .map { ExpeditionBlueprintStore.shared.displayName(for: $0) }
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) } ?? ""
        let domainName = recommended.map { rawName.isEmpty ? $0.rawValue : rawName } ?? "未创建领地"
        let taskName: String = {
            guard recommended != nil else { return "先创建你的第一个领地" }
            let value = pending?.name.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return value.isEmpty ? "拆分一个最小下一步" : value
        }()
        let minutes = max(1, pending?.estimatedMinutes ?? 5)
        let latest = scopedTasks.compactMap(\.completedAtTimeInterval).max()
        let stagnationDays = recommended == nil ? 0 : latest.map {
            max(1, Int((Date().timeIntervalSince1970 - $0) / 86_400))
        } ?? 5
        companionViewState = CompanionApplicationViewState(
            revision: rawTasks + "|" + rawSources,
            hasRecommendedSource: recommended != nil,
            recommendedDomainName: domainName,
            recommendedTaskName: taskName,
            recommendedMinutes: minutes,
            completedCount: completedCount,
            scopedTaskCount: scopedTasks.count,
            territoryProgress: scopedTasks.isEmpty ? 0 : min(1, max(0, Double(completedCount) / Double(scopedTasks.count))),
            stagnationDaysCount: stagnationDays,
            mainExpeditionTaskID: tasks.first { $0.type == .mainLine && $0.status != .completed }?.id,
            hasPendingTask: pending != nil
        )
    }

    func dismissPromotionGuidance() async -> Bool {
        guard let gameState else { return false }
        gameState.dismissPromotionRequirementsGuidanceAlert()
        refreshLifecycleViewState()
        return true
    }

    func applyHighRankIdleDecay() async -> Bool {
        guard let gameState else { return false }
        gameState.applyHighRankIdleCompetitiveDecayIfNeeded()
        refreshLifecycleViewState()
        return true
    }

    func updateLifecycleFlag(_ flag: ApplicationLifecycleFlag, value: Bool) async -> Bool {
        guard let preferences else { return false }
        let key: String = switch flag {
        case .starterGuideSeen: LifecycleKey.starterGuideSeen
        case .pendingExpeditionRoadWelcome: LifecycleKey.pendingExpeditionWelcome
        case .pendingStarterGuidePositionEntry: LifecycleKey.pendingPositionEntry
        case .actionTabSuppressGlobalChrome: LifecycleKey.suppressGlobalChrome
        case .actionTabSuppressTabBackground: LifecycleKey.suppressTabBackground
        case .actionTabVictorySettlement: LifecycleKey.victorySettlement
        case .actionTabFocusStepImmersive: LifecycleKey.focusStepImmersive
        }
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .confirm, target: .uiRecovery, source: "ApplicationIntentRouter.updateLifecycleFlag", humanConfirmed: true)
        ) {
            preferences.set(value, forKey: key)
            return true
        }
        refreshLifecycleViewState()
        if case .success = result { return true }
        return false
    }

    func updateActionChrome(
        suppressGlobalChrome: Bool,
        suppressTabBackground: Bool,
        victorySettlement: Bool,
        focusStepImmersive: Bool
    ) async -> Bool {
        let values: [(ApplicationLifecycleFlag, Bool)] = [
            (.actionTabSuppressGlobalChrome, suppressGlobalChrome),
            (.actionTabSuppressTabBackground, suppressTabBackground),
            (.actionTabVictorySettlement, victorySettlement),
            (.actionTabFocusStepImmersive, focusStepImmersive),
        ]
        for (flag, value) in values {
            if !(await updateLifecycleFlag(flag, value: value)) { return false }
        }
        return true
    }

    func persistActionViewState(_ state: ActionApplicationViewState) async -> Bool {
        guard let preferences else { return false }
        actionViewState = state
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .submit, target: .action, source: "ActionPage.persistViewState")
        ) {
            let defaults = preferences
            defaults.set(state.blueprintCreatedSourcesStore, forKey: "blueprint_created_sources_v1")
            defaults.set(state.tasksStore, forKey: "action_tasks_v2")
            defaults.set(state.preferredMainTaskID, forKey: "action_preferred_main_task_id_v1")
            defaults.set(state.totalXP, forKey: "game_total_xp_v1")
            defaults.set(state.totalCoins, forKey: "game_total_coins_v1")
            defaults.set(state.milestoneCertificatesStore, forKey: "game_milestone_certificates_v2")
            defaults.set(state.inventoryStore, forKey: "game_inventory_v1")
            defaults.set(state.chestOpenedToday, forKey: "game_chest_opened_v1")
            defaults.set(state.totalFocusSeconds, forKey: "user_total_focus_seconds_v1")
            defaults.set(state.calendarFocusSecondsToday, forKey: "user_calendar_focus_seconds_today_v1")
            defaults.set(state.calendarFocusDayAnchor, forKey: "user_calendar_focus_day_anchor_v1")
            defaults.set(state.userMonstersTamed, forKey: "user_monsters_tamed_v1")
            defaults.set(state.userGatesAttacked, forKey: "user_gates_attacked_v1")
            defaults.set(state.levelRewardMilestone, forKey: "user_level_reward_milestone_v1")
            defaults.set(state.levelMilestoneClaimedStore, forKey: "user_level_milestone_claimed_v2")
            defaults.set(state.focusPrefStoresCountdown, forKey: "action_focus_pref_countdown_v1")
            defaults.set(state.focusDailyTargetMinutes, forKey: "action_focus_daily_target_minutes_v1")
            defaults.set(state.focusDailyTargetTaskID, forKey: "action_focus_daily_target_task_id_v1")
            defaults.set(state.focusCovenantPlannedStartTimestamp, forKey: "action_focus_covenant_planned_start_v1")
            defaults.set(state.focusPhoneLockEnabled, forKey: "action_focus_phone_lock_enabled_v1")
            defaults.set(state.expeditionTemplateMigrated, forKey: "action_expedition_home_template_migration_v6")
            defaults.set(state.completionStandardSanitized, forKey: "action_completion_standard_strip_dead_data_phrase_v1")
            return true
        }
        if case .success = result { return true }
        refreshActionViewState()
        return false
    }

    private func refreshActionViewState() {
        actionViewState = preferences.map(ActionApplicationViewState.load) ?? .empty
    }

    func focusStepCreditedIndices(taskID: String) -> Set<Int> {
        let key = "focus_step_coins_credited_v1_\(taskID)"
        return Set(preferences?.array(forKey: key) as? [Int] ?? [])
    }

    func markFocusStepCoinCredited(taskID: String, indices: Set<Int>) async -> Bool {
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .confirm, target: .action, source: "ActionPage.creditFocusStep", humanConfirmed: true)
        ) {
            try LegacyRuntimeBoundary.send(
                .setIntegerArray(Array(indices).sorted(), key: "focus_step_coins_credited_v1_\(taskID)")
            )
            return true
        }
        if case .success = result { return true }
        return false
    }

    func persistPromotionCelebrationDeltas(focus: Int, monster: Int, gate: Int) async -> Bool {
        guard let preferences else { return false }
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .confirm, target: .action, source: "ActionPage.promotionCelebration", humanConfirmed: true)
        ) {
            let defaults = preferences
            defaults.set(focus, forKey: "promotion_celebrate_last_focus_delta_v1")
            defaults.set(monster, forKey: "promotion_celebrate_last_monster_delta_v1")
            defaults.set(gate, forKey: "promotion_celebrate_last_gate_delta_v1")
            return true
        }
        if case .success = result { return true }
        return false
    }

    func loadActionSOP(taskID: String) -> ActionSOPAssistPersistedPayload? {
        ActionSOPAssistPersistence.load(taskId: taskID)
    }

    func loadCompletedActionSOP(taskID: String) -> ActionSOPAssistPersistedPayload? {
        ActionCompletedTaskSOPSnapshot.load(taskId: taskID)
    }

    func saveActionSOP(taskID: String, payload: ActionSOPAssistPersistedPayload) async -> Bool {
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .submit, target: .sop, source: "ActionPage.saveSOP")
        ) {
            ActionSOPAssistPersistence.save(taskId: taskID, payload)
            return true
        }
        if case .success = result { return true }
        return false
    }

    func saveCompletedActionSOP(taskID: String, payload: ActionSOPAssistPersistedPayload) async -> Bool {
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .confirm, target: .sop, source: "ActionPage.saveCompletedSOP", humanConfirmed: true)
        ) {
            ActionCompletedTaskSOPSnapshot.save(taskId: taskID, payload)
            return true
        }
        if case .success = result { return true }
        return false
    }

    func removeCompletedActionSOP(taskID: String) async -> Bool {
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .delete, target: .sop, source: "ActionPage.removeCompletedSOP", humanConfirmed: true)
        ) {
            ActionCompletedTaskSOPSnapshot.remove(taskId: taskID)
            return true
        }
        if case .success = result { return true }
        return false
    }

    func markActiveActionSOPAtomDone(taskID: String) async -> Bool {
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .confirm, target: .sop, source: "ActionPage.markSOPAtomDone", humanConfirmed: true)
        ) {
            ActionSOPAssistPersistence.markActiveAtomDoneAfterFocusTimer(taskId: taskID)
            return true
        }
        if case .success = result { return true }
        return false
    }

    func mainLineFocusPreferences(taskID: String, source: TaskItemSource) -> MainLineTaskFocusPrefs? {
        MainLineTaskFocusPrefsStore.load(taskId: taskID, source: source)
    }

    func saveMainLineFocusPreferences(
        taskID: String,
        source: TaskItemSource,
        preferences: MainLineTaskFocusPrefs
    ) async -> Bool {
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .submit, target: .action, source: "ActionPage.focusPreferences")
        ) {
            MainLineTaskFocusPrefsStore.save(taskId: taskID, source: source, prefs: preferences)
            return true
        }
        if case .success = result { return true }
        return false
    }

    func registerCommittedAction(taskID: String, completionStandard: String?) async -> String? {
        let result: ApplicationIntentExecutionResult<String> = await session.dispatch(
            intent(operation: .confirm, target: .action, source: "ActionPage.registerCommitment", humanConfirmed: true)
        ) {
            CommittedActionStore.registerConfirmedForToday(
                taskId: taskID, completionStandard: completionStandard
            )
        }
        if case let .success(recordID) = result { return recordID }
        return nil
    }

    func markCommittedActionStarted(recordID: String) async -> Bool {
        await committedAction(source: "ActionPage.commitmentStarted") {
            CommittedActionStore.markFormallyStarted(recordId: recordID)
        }
    }

    func cancelCommittedActionBeforeStart(recordID: String?, taskID: String?) async -> Bool {
        await committedAction(source: "ActionPage.commitmentCancelled") {
            if let recordID { _ = CommittedActionStore.markCanceledBeforeStart(recordId: recordID) }
            else if let taskID { _ = CommittedActionStore.markCanceledBeforeStart(taskId: taskID) }
        }
    }

    func failCommittedAction(taskID: String, reason: CommittedActionFailureReason) async -> Bool {
        await committedAction(source: "ActionPage.commitmentFailed") {
            CommittedActionStore.markFailed(taskId: taskID, reason: reason)
        }
    }

    func succeedCommittedAction(taskID: String) async -> Bool {
        await committedAction(source: "ActionPage.commitmentSucceeded") {
            CommittedActionStore.markSucceeded(taskId: taskID, method: .focusTimerCompleted)
        }
    }

    private func committedAction(source: String, operation: @MainActor () -> Void) async -> Bool {
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .confirm, target: .action, source: source, humanConfirmed: true)
        ) {
            operation()
            return true
        }
        if case .success = result { return true }
        return false
    }

    func focusRoundViewState() -> ActionFocusRoundViewState {
        ActionFocusRoundViewState(
            totalRounds: FocusRoundStatsStore.totalStartedCount(),
            consecutiveRounds: FocusRoundStatsStore.consecutiveSuccessfulCountForDisplay(),
            highestConsecutiveRounds: FocusRoundStatsStore.highestConsecutiveSuccessfulCountForDisplay(),
            consecutiveStreakRanks: FocusRoundStatsStore.rankedConsecutiveStreaksForDisplay(),
            roundHistory: FocusRoundStatsStore.roundHistoryForDisplay(),
            daysWithRounds: FocusRoundStatsStore.daysWithRoundsForDisplay()
        )
    }

    func requiredExpeditionFocusSeconds(source: TaskItemSource, order: Int, fallbackMinutes: Int) -> Int {
        ExpeditionLevelFocusTargetStore.requiredSeconds(
            source: source, order: order, fallbackMinutes: fallbackMinutes
        )
    }

    var rankConfigs: [RankConfig] { GameState.rankConfigs }

    var actionGameState: ActionGameViewState {
        guard let gameState else {
            let fallback = GameState()
            return makeActionGameViewState(fallback)
        }
        return makeActionGameViewState(gameState)
    }

    private func makeActionGameViewState(_ state: GameState) -> ActionGameViewState {
        ActionGameViewState(
            level: state.level,
            xp: state.xp,
            competitiveScore: state.competitiveScore,
            assetReward: state.assetReward,
            rankIndex: state.rankIndex,
            promotionPending: state.promotionPending,
            milestoneCount: state.milestoneCount,
            accumulatedActiveDays: state.accumulatedActiveDays,
            promotionGuidancePresented: state.promotionGuidancePresented,
            currentEnergy: state.currentEnergy,
            currentTaskSOP: state.currentTaskSOP,
            abyssModeEnabled: state.abyssModeEnabled,
            currentActiveTask: state.currentActiveTask,
            activeStepPointer: state.activeStepPointer,
            promotionEligibleForChallenge: state.promotionEligibleForChallenge,
            userStats: state.userStats,
            currentRank: state.currentRank,
            currentRankConfig: state.currentRankConfig,
            nextRankConfig: state.nextRankConfig,
            isDailyRankProgressCreditFullyConsumed: state.isDailyRankProgressCreditFullyConsumed,
            scoreWealthModule: state.scoreWealthModule,
            focusStreakConsecutiveCalendarDays: state.focusStreakConsecutiveCalendarDays
        )
    }

    private func mutateActionGame<Result>(
        source: String,
        humanConfirmed: Bool = false,
        operation: @MainActor @escaping (GameState) -> Result
    ) async -> Result? {
        guard let gameState else { return nil }
        let result: ApplicationIntentExecutionResult<Result> = await session.dispatch(
            intent(
                operation: humanConfirmed ? .confirm : .submit,
                target: .action,
                source: source,
                humanConfirmed: humanConfirmed
            )
        ) {
            operation(gameState)
        }
        guard case let .success(value) = result else { return nil }
        refreshLifecycleViewState()
        return value
    }

    func startActionFocusTask(snapshot: ActiveFocusTaskSnapshot, monsterID: String? = nil, stepID: UUID? = nil) async -> Bool {
        await mutateActionGame(source: "ActionPage.startFocus") { state in
            if let monsterID, let stepID {
                state.activeStepPointer = (monsterID: monsterID, stepID: stepID)
            }
            state.startFocusTask(snapshot: snapshot)
            return true
        } ?? false
    }

    func recordActionVersionUpdate(troubleName: String, trigger: String, reason: String) async -> Bool {
        await mutateActionGame(source: "ActionPage.versionUpdate") { state in
            state.recordVersionUpdateSignal(troubleName: troubleName, trigger: trigger, reason: reason)
            return true
        } ?? false
    }

    func recordActionAbyssRupture(troubleName: String, reason: String) async -> Bool {
        await mutateActionGame(source: "ActionPage.abyssRupture") { state in
            state.recordAbyssDepthRuptureEvent()
            state.recordVersionUpdateSignal(troubleName: troubleName, trigger: "abyss_rupture", reason: reason)
            return true
        } ?? false
    }

    func applyActionFocusXP(level: Int, xp: Int, gainedXP: Int) async -> Bool {
        await mutateActionGame(source: "ActionPage.focusXP") { state in
            state.level = level
            state.xp = xp
            state.noteExperienceGainedWhileCompetitiveSoftCapped(gainedXP)
            return true
        } ?? false
    }

    func finalizeActionSOPStep() async -> Bool {
        await mutateActionGame(source: "ActionPage.finalizeSOPStep", humanConfirmed: true) { state in
            state.finalizeSOPStepCompletion()
            return true
        } ?? false
    }

    func refreshActionEnergy() async -> Bool {
        await mutateActionGame(source: "ActionPage.refreshEnergy") { state in
            state.refreshCurrentEnergyIfNewCalendarDay()
            return true
        } ?? false
    }

    func setActionAbyssMode(_ enabled: Bool) async -> Bool {
        await mutateActionGame(source: "ActionPage.setAbyssMode") { state in
            state.abyssModeEnabled = enabled
            return true
        } ?? false
    }

    func debugSetActionFocusDays(_ days: Int) async -> Bool {
        await mutateActionGame(source: "ActionPage.debugFocusDays", humanConfirmed: true) { state in
            state.debugSetFocusDaysForPromotionCheck(days)
            return true
        } ?? false
    }

    func settleActionTask(
        taskType: GameTaskType,
        elapsedSeconds: Int,
        taskDifficulty: Int,
        suppressCompetitivePointsForBackgroundAway: Bool,
        abyssCumulativeDepthForfeit: Bool
    ) async -> CompetitiveTaskSettlementResult? {
        await mutateActionGame(source: "ActionPage.settleTask", humanConfirmed: true) { state in
            state.settleCompetitiveScoreFromTaskCompletion(
                taskType: taskType,
                elapsedSeconds: elapsedSeconds,
                taskDifficulty: taskDifficulty,
                suppressCompetitivePointsForBackgroundAway: suppressCompetitivePointsForBackgroundAway,
                abyssCumulativeDepthForfeit: abyssCumulativeDepthForfeit
            )
        }
    }

    func recordActionEngagement() async -> Bool {
        await mutateActionGame(source: "ActionPage.recordEngagement") { state in
            state.recordEngagementForHighRankDecayWatch()
            return true
        } ?? false
    }

    func resumeCognitionMonsterChat(
        monsterID: String,
        source: String
    ) async -> ApplicationIntentExecutionResult<Bool> {
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .resume, target: .evidence, source: source)
        ) {
            self.cognitionAuthority.openMonsterChatThread(monsterId: monsterID)
            return true
        }
        return result
    }

    func openActionMonsterChat(monsterID: String) async -> Bool {
        let result = await resumeCognitionMonsterChat(
            monsterID: monsterID,
            source: "ActionPage.openMonsterChat"
        )
        if case .success = result { return true }
        return false
    }

    func tacticsAdjustmentViewState(monsterID: String) -> TacticsAdjustmentApplicationViewState {
        guard let monster = cognitionAuthority.tamingMonsters.first(where: { $0.id == monsterID }) else {
            return .empty
        }
        let card = monster.strategicBlueprint?.cognitionCard
        return TacticsAdjustmentApplicationViewState(
            monsterID: monster.id,
            troubleName: monster.name,
            statusLine: monster.statusLine,
            progress: monster.progress,
            oldBelief: card?.oldBelief ?? "",
            newBelief: card?.newBelief ?? "",
            insight: card?.insight ?? "",
            sopSteps: monster.sopSteps.map(\.content),
            processLogs: cognitionAuthority.processLogs(for: monsterID).map {
                .init(title: $0.title, detail: $0.detail, isCompleted: $0.isCompleted)
            }
        )
    }

    func confirmCognitionTactics(
        monsterID: String,
        steps: [String],
        highlight: String,
        source: String
    ) async -> ApplicationIntentExecutionResult<Bool> {
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .confirm, target: .sop, source: source, humanConfirmed: true)
        ) {
            self.cognitionAuthority.replaceMonsterSOPSummaries(id: monsterID, steps: steps)
            self.cognitionAuthority.appendProcessLog(
                monsterId: monsterID,
                source: .user,
                title: "采用新打法",
                detail: highlight,
                isCompleted: true
            )
            self.cognitionAuthority.syncMonsterSOPToActionTab(monsterId: monsterID)
            return true
        }
        if case .success = result {
            cognitionTacticsRevision &+= 1
        }
        return result
    }

    func recordActionModuleCompletion(monsterID: String, moduleName: String, stepTitle: String) async -> Bool {
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .confirm, target: .evidence, source: "ActionPage.moduleCompletion", humanConfirmed: true)
        ) {
            var dictionary = CognitionViewModel.loadModuleCompletionsDict()
            let key = CognitionViewModel.moduleCompletionKey(moduleName: moduleName, stepText: stepTitle)
            var steps = Set(dictionary[monsterID] ?? [])
            steps.insert(key)
            dictionary[monsterID] = Array(steps)
            CognitionViewModel.saveModuleCompletionsDict(dictionary)
            return true
        }
        if case .success = result { return true }
        return false
    }

    func addActionAssetReward(_ delta: Int) async -> Bool {
        await mutateActionGame(source: "ActionPage.addAssetReward") { state in
            state.assetReward += delta
            return true
        } ?? false
    }

    func setActionLevel(_ level: Int, xp: Int) async -> Bool {
        await mutateActionGame(source: "ActionPage.setLevel", humanConfirmed: true) { state in
            state.level = level
            state.xp = xp
            return true
        } ?? false
    }

    func completeActionPromotion(targetRankIndex: Int, assetReward: Int) async -> Int? {
        await mutateActionGame(source: "ActionPage.completePromotion", humanConfirmed: true) { state in
            state.rankIndex = targetRankIndex
            state.assetReward += assetReward
            state.refreshMilestoneCountIfPossible()
            state.refreshPromotionEligibleFlag()
            return state.flushCompetitiveCompensationFromSoftCapOverflowXP()
        }
    }

    func debugPromoteAction(targetRankIndex: Int, targetScore: Int, assetReward: Int) async -> Int? {
        await mutateActionGame(source: "ActionPage.debugPromotion", humanConfirmed: true) { state in
            state.dismissPromotionRequirementsGuidanceAlert()
            var compensation = 0
            state.runMutedPromotionGuidanceEmittingForBatchWrites {
                state.competitiveScore = targetScore
                state.assetReward += assetReward
                state.refreshPromotionEligibleFlag()
                compensation = state.flushCompetitiveCompensationFromSoftCapOverflowXP()
                state.rankIndex = targetRankIndex
            }
            return compensation
        }
    }

    func resetActionRankProgress() async -> Bool {
        await mutateActionGame(source: "ActionPage.resetRank", humanConfirmed: true) { state in
            state.clearCompetitiveSoftCapOverflowXPBankOnly()
            state.rankIndex = 0
            state.refreshPromotionEligibleFlag()
            return true
        } ?? false
    }

    func resetAllActionProgress() async -> Bool {
        await mutateActionGame(source: "ActionPage.resetAll", humanConfirmed: true) { state in
            state.resetAllProgress()
            return true
        } ?? false
    }

    func fillActionPromotionDebugState(milestoneCertificatesStore: String) async -> Bool {
        guard let preferences else { return false }
        return await mutateActionGame(source: "ActionPage.fillPromotionDebug", humanConfirmed: true) { state in
            state.runMutedPromotionGuidanceEmittingForBatchWrites {
                let peakThreshold = GameState.rankConfigs.map(\.threshold).max() ?? 32_000
                state.competitiveScore = max(state.competitiveScore, peakThreshold + 5_000)
                preferences.set(milestoneCertificatesStore, forKey: "game_milestone_certificates_v2")
                state.refreshMilestoneCountIfPossible()
            }
            state.presentPromotionGuidanceAfterDebugToolbarTap()
            return true
        } ?? false
    }

    func recordFocusRoundStarted(taskTitle: String, plannedMinutes: Int, isAbyssContract: Bool) async -> Bool {
        await focusRoundMutation(source: "ActionPage.focusRoundStarted") {
            FocusRoundStatsStore.recordSessionStarted(
                taskTitle: taskTitle, plannedMinutes: plannedMinutes, isAbyssContract: isAbyssContract
            )
        }
    }

    func patchFocusRoundTaskTitle(_ title: String, plannedMinutes: Int) async -> Bool {
        await focusRoundMutation(source: "ActionPage.focusRoundTaskTitle") {
            FocusRoundStatsStore.patchLatestSessionTaskTitle(title, plannedMinutes: plannedMinutes)
        }
    }

    func recordFocusRoundSettlement(succeeded: Bool, taskTitle: String?, plannedMinutes: Int) async -> Bool {
        await focusRoundMutation(source: "ActionPage.focusRoundSettlement") {
            FocusRoundStatsStore.recordSessionSettlement(
                succeeded: succeeded, taskTitle: taskTitle, plannedMinutes: plannedMinutes
            )
        }
    }

    private func focusRoundMutation(source: String, operation: @MainActor () -> Void) async -> Bool {
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .submit, target: .action, source: source)
        ) {
            operation()
            return true
        }
        if case .success = result { return true }
        return false
    }

    func persistPendingCompanionInsightFlow(_ rawValue: String, reviewMonsterId: String? = nil) async -> Bool {
        guard let preferences else { return false }
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .resume, target: .uiRecovery, source: "GamePageContainer.companionRoute")
        ) {
            preferences.set(rawValue, forKey: LifecycleKey.pendingCompanionInsightFlow)
            if let reviewMonsterId {
                preferences.set(reviewMonsterId, forKey: LifecycleKey.pendingCompanionReviewMonsterId)
            }
            return true
        }
        if case .success = result { return true }
        return false
    }

    func persistPendingBlueprintResumeSource(_ rawValue: String) async -> Bool {
        guard let preferences else { return false }
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .resume, target: .uiRecovery, source: "HomeView.blueprintResume")
        ) {
            preferences.set(rawValue, forKey: LifecycleKey.pendingBlueprintResumeSource)
            return true
        }
        if case .success = result { return true }
        return false
    }

    func persistGoalBlueprintOpen(_ payload: [String: Any]) async -> Bool {
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .resume, target: .planning, source: "HomeView.goalBlueprintOpen")
        ) {
            InsightGoalBlueprintBridge.persistPendingOpen(from: payload)
            return true
        }
        if case .success = result { return true }
        return false
    }

    func expeditionDisplayName(for source: TaskItemSource) -> String {
        ExpeditionBlueprintStore.shared.displayName(for: source)
    }

    func expeditionMainLineContext(task: TaskItem, allTasks: [TaskItem]) -> ExpeditionBlueprintMainLineContext? {
        resolveExpeditionBlueprintMainLineContext(
            task: task, allTasks: allTasks, blueprintStore: ExpeditionBlueprintStore.shared
        )
    }

    var userDisplayName: String {
        let value = preferences?.string(forKey: "user_display_name_v1")?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return value.isEmpty ? "Life OS 用户" : value
    }

    func resolveMainLineContext(task: TaskItem, allTasks: [TaskItem]) -> ExpeditionBlueprintMainLineContext? {
        resolveExpeditionBlueprintMainLineContext(
            task: task, allTasks: allTasks, blueprintStore: ExpeditionBlueprintStore.shared
        )
    }

    func resolveMainLineDetail(task: TaskItem, allTasks: [TaskItem]) -> ExpeditionBlueprintMainLineDetail? {
        resolveExpeditionBlueprintMainLineDetail(
            task: task, allTasks: allTasks, blueprintStore: ExpeditionBlueprintStore.shared
        )
    }

    func expeditionSnapshot(for source: TaskItemSource) -> ExpeditionTerritorySnapshot {
        ExpeditionBlueprintStore.shared.snapshot(for: source)
    }

    private func mutateExpedition(
        operation: ApplicationIntentOperation = .confirm,
        sourceName: String,
        mutation: @MainActor () -> Void
    ) async -> Bool {
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: operation, target: .expedition, source: sourceName, humanConfirmed: true)
        ) {
            mutation()
            return true
        }
        expeditionRevision &+= 1
        if case .success = result { return true }
        return false
    }

    func expeditionReadiness(
        for source: TaskItemSource,
        messages: [ExpeditionChatMessage]? = nil
    ) -> (ready: Bool, hint: String) {
        let snapshot = expeditionSnapshot(for: source)
        return SOPAIService.expeditionReadinessForLevelGeneration(
            ultimateGoal: snapshot.ultimateGoal,
            pathMilestones: snapshot.pathMilestones,
            chatHistory: messages ?? snapshot.chatMessages,
            quickDirectionJSON: snapshot.quickDirectionJSON,
            strategicDiagnosisJSON: snapshot.strategicDiagnosisJSON
        )
    }

    func localExpeditionMilestones(
        source: TaskItemSource,
        level: ExpeditionGeneratedLevel
    ) -> [String] {
        let snapshot = expeditionSnapshot(for: source)
        return SOPAIService.localExpeditionLevelMilestones(
            territoryTheme: expeditionDisplayName(for: source),
            ultimateGoal: snapshot.ultimateGoal,
            pathMilestones: snapshot.pathMilestones,
            levelTitle: level.title,
            levelDetail: level.detail
        )
    }

    func setExpeditionLevels(_ levels: [ExpeditionGeneratedLevel], for source: TaskItemSource) async -> Bool {
        await mutateExpedition(sourceName: "DragonLair.setLevels") {
            ExpeditionBlueprintStore.shared.setGeneratedLevels(levels, for: source)
        }
    }

    func scheduleSetExpeditionLevels(_ levels: [ExpeditionGeneratedLevel], for source: TaskItemSource) {
        Task { _ = await setExpeditionLevels(levels, for: source) }
    }

    func updateExpeditionRawPlan(_ rawJSON: String, for source: TaskItemSource) async -> Bool {
        await mutateExpedition(sourceName: "DragonLair.updateRawPlan") {
            ExpeditionBlueprintStore.shared.updateRawBlueprintPlanJSON(rawJSON, for: source)
        }
    }

    func scheduleUpdateExpeditionRawPlan(_ rawJSON: String, for source: TaskItemSource) {
        Task { _ = await updateExpeditionRawPlan(rawJSON, for: source) }
    }

    func scheduleApplyExpeditionPreview(
        _ preview: TerritoryPlanningBlueprintPreview,
        ultimateGoal: String,
        for source: TaskItemSource
    ) {
        Task {
            _ = await mutateExpedition(sourceName: "DragonLair.applyPreview") {
                TerritoryPlanningBlueprintBridge.applyPreview(
                    preview,
                    ultimateGoal: ultimateGoal,
                    to: ExpeditionBlueprintStore.shared,
                    for: source
                )
            }
        }
    }

    func setExpeditionFocusMinutes(_ minutes: Int, source: TaskItemSource, order: Int) async -> Bool {
        await mutateExpedition(sourceName: "DragonLair.setFocusMinutes") {
            ExpeditionLevelFocusTargetStore.setRequiredMinutes(minutes, source: source, order: order)
        }
    }

    func clearExpeditionLevelFocusData(source: TaskItemSource, order: Int) async -> Bool {
        await mutateExpedition(operation: .delete, sourceName: "DragonLair.clearLevelFocus") {
            ExpeditionStepFocusBridge.clearLevelData(source: source, order: order)
            ExpeditionLevelFocusTargetStore.clearRequiredSeconds(source: source, order: order)
        }
    }

    func appendExpeditionChat(_ message: ExpeditionChatMessage, for source: TaskItemSource) async -> Bool {
        await mutateExpedition(operation: .submit, sourceName: "DragonLair.appendChat") {
            ExpeditionBlueprintStore.shared.appendChat(message, for: source)
        }
    }

    func updateExpeditionDiagnosis(_ json: String, for source: TaskItemSource) async -> Bool {
        await mutateExpedition(sourceName: "DragonLair.updateDiagnosis") {
            ExpeditionBlueprintStore.shared.updateStrategicDiagnosisJSON(json, for: source)
        }
    }

    func recentExpeditionFeedback(for source: TaskItemSource) -> [String] {
        ExpeditionBlueprintStore.shared.recentAdaptiveFeedbackSignals(for: source)
    }

    func updateExpeditionPlan(ultimateGoal: String, milestones: [String], for source: TaskItemSource) async -> Bool {
        await mutateExpedition(sourceName: "DragonLair.updatePlan") {
            ExpeditionBlueprintStore.shared.updatePlan(
                ultimateGoal: ultimateGoal,
                pathMilestones: milestones,
                for: source
            )
        }
    }

    func scheduleExpeditionDisplayName(_ name: String?, for source: TaskItemSource) {
        Task {
            _ = await mutateExpedition(sourceName: "Blueprint.displayName") {
                ExpeditionBlueprintStore.shared.updateDisplayName(name, for: source)
            }
        }
    }

    func scheduleRemoveExpeditionTerritory(_ source: TaskItemSource) {
        Task {
            _ = await mutateExpedition(operation: .delete, sourceName: "Blueprint.removeTerritory") {
                ExpeditionBlueprintStore.shared.removeTerritory(for: source)
            }
        }
    }

    func scheduleReplaceExpeditionChat(_ messages: [ExpeditionChatMessage], for source: TaskItemSource) {
        Task {
            _ = await mutateExpedition(sourceName: "Blueprint.replaceChat") {
                ExpeditionBlueprintStore.shared.replaceChat(messages, for: source)
            }
        }
    }

    func scheduleUpdateExpeditionQuickDirection(_ json: String?, for source: TaskItemSource) {
        Task {
            _ = await mutateExpedition(sourceName: "Blueprint.quickDirection") {
                ExpeditionBlueprintStore.shared.updateQuickDirectionJSON(json, for: source)
            }
        }
    }

    func scheduleUpdateExpeditionDiagnosis(_ json: String?, for source: TaskItemSource) {
        guard let json else { return }
        Task { _ = await updateExpeditionDiagnosis(json, for: source) }
    }

    func scheduleUpdateExpeditionPlan(ultimateGoal: String, milestones: [String], for source: TaskItemSource) {
        Task { _ = await updateExpeditionPlan(ultimateGoal: ultimateGoal, milestones: milestones, for: source) }
    }

    func scheduleUpdateGoalResearchContext(
        dailyTimeInvestment: String,
        biggestObstacle: String,
        whyWantToComplete: String,
        ultimateGoal: String,
        for source: TaskItemSource
    ) {
        Task {
            _ = await mutateExpedition(sourceName: "Blueprint.goalResearch") {
                ExpeditionBlueprintStore.shared.updateGoalResearchContext(
                    dailyTimeInvestment: dailyTimeInvestment,
                    biggestObstacle: biggestObstacle,
                    whyWantToComplete: whyWantToComplete,
                    ultimateGoal: ultimateGoal,
                    for: source
                )
            }
        }
    }

    func scheduleAppendExpeditionAudit(_ log: ExpeditionRouteGenerationAuditLog, for source: TaskItemSource) {
        Task {
            _ = await mutateExpedition(sourceName: "Blueprint.routeAudit") {
                ExpeditionBlueprintStore.shared.appendRouteGenerationAuditLog(log, for: source)
            }
        }
    }

    func scheduleAppendExpeditionFeedback(_ signal: String, for source: TaskItemSource) {
        Task {
            _ = await mutateExpedition(sourceName: "Blueprint.adaptiveFeedback") {
                ExpeditionBlueprintStore.shared.appendAdaptiveFeedback(signal, for: source)
            }
        }
    }

    var allBlueprintTerritorySources: [TaskItemSource] { ProMembershipStore.allBlueprintTerritorySources }
    var maxBlueprintTerritories: Int { ProMembershipStore.maxBlueprintTerritories }
    var freeBlueprintTerritoryLimit: Int { ProMembershipStore.freeBlueprintTerritoryLimit }
    var proBlueprintTerritoryLimit: Int { ProMembershipStore.proBlueprintTerritoryLimit }

    func canCreateBlueprintTerritory(existingCount: Int) -> Bool {
        ProMembershipStore.canCreateMoreTerritories(existingCount: existingCount)
    }

    func persistPendingExpeditionLevelResume(order: Int) async -> Bool {
        guard let preferences else { return false }
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .resume, target: .expedition, source: "DragonLair.persistResume")
        ) {
            preferences.set(order, forKey: "pending_blueprint_territory_resume_level_order_v1")
            return true
        }
        if case .success = result { return true }
        return false
    }

    func consumePendingExpeditionLevelResume() async -> (order: Int, tab: Int)? {
        guard let preferences else { return nil }
        let orderKey = "pending_blueprint_territory_resume_level_order_v1"
        guard let order = preferences.object(forKey: orderKey) as? Int else { return nil }
        let tabKey = InsightGoalBlueprintBridge.pendingLevelRouteTabKey
        let tab = preferences.object(forKey: tabKey) as? Int ?? 1
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .resume, target: .expedition, source: "DragonLair.consumeResume")
        ) {
            preferences.removeObject(forKey: orderKey)
            preferences.removeObject(forKey: tabKey)
            return true
        }
        if case .success = result { return (order, tab) }
        return nil
    }

    func consumePendingBlueprintTerritoryResume() async -> TaskItemSource? {
        guard let preferences else { return nil }
        let key = "pending_blueprint_territory_resume_source_raw_v1"
        let raw = preferences.string(forKey: key)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard let source = TaskItemSource(rawValue: raw) else { return nil }
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .resume, target: .planning, source: "Blueprint.consumeTerritoryResume")
        ) {
            preferences.removeObject(forKey: key)
            return true
        }
        if case .success = result { return source }
        return nil
    }

    func consumePendingGoalBlueprintTerritory() async -> TaskItemSource? {
        guard let raw = InsightGoalBlueprintBridge.consumePendingTerritorySourceRaw(),
              let source = TaskItemSource(rawValue: raw) else { return nil }
        return source
    }

    func prepareGoalBlueprintNavigation(
        destination: GoalBlueprintNavigation,
        goalText: String,
        expectedGoal: String
    ) async -> [String: Any]? {
        let result: ApplicationIntentExecutionResult<[String: String]> = await session.dispatch(
            intent(operation: .confirm, target: .planning, source: "Insight.goalBlueprint", humanConfirmed: true)
        ) {
            let raw = InsightGoalBlueprintBridge.openNavigationPayload(
                for: destination,
                goalText: goalText,
                expectedGoal: expectedGoal
            )
            return raw.reduce(into: [String: String]()) { output, entry in
                output[entry.key] = String(describing: entry.value)
            }
        }
        guard case .success(let encoded) = result else { return nil }
        var payload: [String: Any] = encoded
        if let order = encoded["levelOrder"].flatMap(Int.init) { payload["levelOrder"] = order }
        if let tab = encoded["routeTab"].flatMap(Int.init) { payload["routeTab"] = tab }
        return payload
    }

    func selectFirstExpeditionStep(taskID: String?) async -> Bool {
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .confirm, target: .expedition, source: "ActionPage.selectFirstStep", humanConfirmed: true)
        ) {
            self.expeditionSemanticAuthority.selectFirstStepTask(id: taskID)
            return true
        }
        if case .success = result { return true }
        return false
    }

    func markCurrentExpeditionNodeFailed(expectedProgress: Int, pathNodeCount: Int) async -> Bool {
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .submit, target: .expedition, source: "ActionPage.nodeFailed")
        ) {
            self.expeditionSemanticAuthority.markCurrentNodeFailed(
                expectedProgress: expectedProgress,
                pathNodeCount: pathNodeCount
            )
        }
        if case let .success(changed) = result { return changed }
        return false
    }

    func advanceCurrentExpeditionNode(expectedProgress: Int, pathNodeCount: Int) async -> Bool {
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .confirm, target: .expedition, source: "ActionPage.nodeSucceeded", humanConfirmed: true)
        ) {
            self.expeditionSemanticAuthority.advanceCurrentNodeSuccessfully(
                expectedProgress: expectedProgress,
                pathNodeCount: pathNodeCount
            )
        }
        if case let .success(changed) = result { return changed }
        return false
    }

    func persistCompanionDailyTarget(minutes: Int?, taskId: String?) async -> Bool {
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .confirm, target: .action, source: "GamePageContainer.todaySession", humanConfirmed: true)
        ) {
            if let minutes {
                try LegacyRuntimeBoundary.send(
                    .setInteger(max(1, minutes), key: LegacyRuntimeKey.actionFocusDailyTargetMinutesV1.rawValue)
                )
            }
            try LegacyRuntimeBoundary.send(
                .setString(taskId ?? "", key: LegacyRuntimeKey.actionFocusDailyTargetTaskIdV1.rawValue)
            )
            return true
        }
        if case .success = result { return true }
        return false
    }

    func prepareBeginnerExpedition() async -> TaskItem? {
        let beginnerTask = TaskItem(
            type: .mainLine,
            source: .expedition,
            sourceTitle: "新手远征",
            sourceInsight: "没关系，先体验一次完整行动闭环。",
            mainLineGoalTitle: "新手远征",
            completionStandard: "完成1分钟专注并领取奖励",
            name: "喝一杯水",
            estimatedMinutes: 1,
            actualSeconds: nil,
            illustration: "fff0",
            status: .pending,
            difficulty: 1,
            attachedModuleTag: "新手远征"
        )
        let result: ApplicationIntentExecutionResult<TaskItem> = await session.dispatch(
            intent(operation: .start, target: .expedition, source: "HomeView.beginnerExpedition")
        ) {
            guard let data = try? JSONEncoder().encode([beginnerTask]),
                  let raw = String(data: data, encoding: .utf8)
            else { throw ApplicationIntentFailure.operationFailed }
            try LegacyRuntimeBoundary.send(.setString(raw, key: LegacyRuntimeKey.actionTasksV2.rawValue))
            try LegacyRuntimeBoundary.send(
                .setString(beginnerTask.id, key: LegacyRuntimeKey.actionPreferredMainTaskIdV1.rawValue)
            )
            NotificationCenter.default.post(name: .actionTasksStoreDidMutateExternally, object: nil)
            return beginnerTask
        }
        if case let .success(task) = result { return task }
        return nil
    }

    func startingPointContext() -> (GoalDecomposition, String, String)? {
        let snapshot = ExpeditionBlueprintStore.shared.snapshot(for: .expedition)
        guard let decomposition = snapshot.goalDecomposition else { return nil }
        return (decomposition, snapshot.ultimateGoal, snapshot.dailyTimeInvestment ?? "")
    }

    func localStartingPointFallback(
        decomposition: GoalDecomposition,
        answers: [StartingPointAnswer]
    ) -> StartingPointTurn {
        StartingPointAIService.localFallbackTurn(decomposition: decomposition, answers: answers)
    }

    func commitStartingPointPosition(_ position: StartingPointCurrentPosition) async -> Bool {
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .confirm, target: .position, source: "HomeView.commitStartingPoint", humanConfirmed: true)
        ) {
            ExpeditionBlueprintStore.shared.updateStartingPointPosition(position, for: .expedition)
            return true
        }
        if case .success = result { return true }
        return false
    }

    func appendCognitionSOPTasks(
        title: String,
        steps: [String],
        insight: String,
        monsterId: String?
    ) async -> Bool {
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(operation: .submit, target: .action, source: "HomeView.appendCognitionSOPTasks")
        ) {
            let raw = LegacyRuntimeBoundary.string(for: .actionTasksV2)
            var existing: [TaskItem] = {
                guard !raw.isEmpty, let data = raw.data(using: .utf8),
                      let decoded = try? JSONDecoder().decode([TaskItem].self, from: data)
                else { return [] }
                return decoded
            }()
            let cleanedSteps = steps.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
            guard !cleanedSteps.isEmpty else { return false }
            let normalizedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
            let found = existing.firstIndex {
                $0.source == .cognitionBreakdown &&
                    ($0.sourceTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "") == normalizedTitle
            }
            let estimated = max(1, cleanedSteps.map { self.parseSOPTask($0, fallbackTitle: title).1 }.reduce(0, +))
            let taskId: String
            if let found {
                taskId = existing[found].id
                existing[found].sourceInsight = insight.isEmpty ? existing[found].sourceInsight : insight
                existing[found].estimatedMinutes = max(existing[found].estimatedMinutes, estimated)
                existing[found].attachedMonsterId = (monsterId?.isEmpty == false) ? monsterId : existing[found].attachedMonsterId
            } else {
                let item = TaskItem(
                    type: .mainLine, source: .cognitionBreakdown, sourceTitle: title,
                    sourceInsight: insight.isEmpty ? nil : insight,
                    name: normalizedTitle.isEmpty ? "认知拆解任务" : normalizedTitle,
                    estimatedMinutes: estimated, actualSeconds: nil, illustration: "80bcb",
                    status: .pending, difficulty: 2, completedAtTimeInterval: nil,
                    attachedMonsterId: monsterId
                )
                taskId = item.id
                existing.insert(item, at: 0)
            }
            let stageNames = ["认知拆解"]
            let stageIDs = ["cognition-stage-main"]
            var payload = ActionSOPAssistPersistence.load(taskId: taskId) ?? ActionSOPAssistPersistedPayload(
                stages: stageNames, stageIDs: stageIDs, steps: [], selectedStageFilterIndex: 0,
                detailedSOPWorkspaceUnlocked: true, editablePlanMinutes: estimated,
                coachMessages: [], remainingStageRenameAdjustments: 3
            )
            var seen = Set(payload.steps.map { $0.title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() })
            for rawStep in cleanedSteps where !seen.contains(rawStep.lowercased()) {
                seen.insert(rawStep.lowercased())
                payload.steps.append(SOPAssistAtomStep(
                    title: rawStep,
                    durationMinutes: self.parseSOPTask(rawStep, fallbackTitle: title).1,
                    status: .todo, isFromDialogue: false,
                    belongsToStageName: stageNames[0], belongsToStageID: stageIDs[0]
                ))
            }
            if payload.steps.first(where: { $0.status == .active }) == nil,
               let index = payload.steps.firstIndex(where: { $0.status != .done }) {
                payload.steps[index].status = .active
            }
            ActionSOPAssistPersistence.save(taskId: taskId, payload)
            guard let data = try? JSONEncoder().encode(existing),
                  let encoded = String(data: data, encoding: .utf8)
            else { throw ApplicationIntentFailure.operationFailed }
            try LegacyRuntimeBoundary.send(.setString(encoded, key: LegacyRuntimeKey.actionTasksV2.rawValue))
            NotificationCenter.default.post(name: .actionTasksStoreDidMutateExternally, object: nil)
            return true
        }
        if case let .success(changed) = result { return changed }
        return false
    }

    private func parseSOPTask(_ raw: String, fallbackTitle: String) -> (String, Int) {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let digits = text.compactMap { $0.isNumber ? String($0) : nil }.joined()
        let minutes = max(1, Int(digits) ?? 10)
        var name = text
        for token in ["（", "(", "，", ","] {
            if let range = name.range(of: token) {
                name = String(name[..<range.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
                break
            }
        }
        return (name.isEmpty ? fallbackTitle : name, minutes)
    }

    private func refreshProblemArchiveViewState() {
        guard let problemArchiveStore else {
            problemArchiveViewState = .empty
            return
        }
        problemArchiveViewState = ProblemArchiveApplicationViewState(store: problemArchiveStore)
    }

    private func intent(
        operation: ApplicationIntentOperation = .submit,
        target: ApplicationIntentTarget,
        source: String,
        humanConfirmed: Bool = false
    ) -> ApplicationIntent {
        let correlation = UUID().uuidString
        return ApplicationIntent(
            schemaVersion: ApplicationIntent.schemaVersion,
            requestId: UUID().uuidString,
            operation: operation,
            target: target,
            actorReference: "current-human",
            correlationId: correlation,
            subjectId: nil,
            expectedVersion: nil,
            humanConfirmed: humanConfirmed,
            payload: ["action": operation.rawValue, "source": source]
        )
    }

    private func throwing<Output: Sendable>(
        target: ApplicationIntentTarget,
        source: String,
        operation: @MainActor () async throws -> Output
    ) async throws -> Output {
        switch await session.dispatch(intent(target: target, source: source), operation: operation) {
        case .success(let output): return output
        case .failure(.cancelled): throw CancellationError()
        case .failure(.auditUnavailable): throw ApplicationAISafeError.auditUnavailable
        case .failure: throw ApplicationIntentFailure.operationFailed
        }
    }

    private func nonThrowing<Output: Sendable>(
        target: ApplicationIntentTarget,
        source: String,
        operation: @MainActor () async -> ApplicationAIExecutionResult<Output>
    ) async -> ApplicationAIExecutionResult<Output> {
        let result: ApplicationIntentExecutionResult<Output> = await session.dispatch(
            intent(target: target, source: source)
        ) {
            switch await operation() {
            case .success(let output): return output
            case .failure(let error): throw error
            }
        }
        switch result {
        case .success(let output): return .success(output)
        case .failure: return .failure(.auditUnavailable)
        }
    }

    func deleteProblemArchiveModule(id: UUID) async -> Bool {
        guard let problemArchiveStore else { return false }
        let request = intent(
            operation: .delete,
            target: .problemArchive,
            source: "ProblemArchiveWorkspacePage.delete",
            humanConfirmed: true
        )
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(request) {
            problemArchiveStore.deleteModule(id: id)
        }
        refreshProblemArchiveViewState()
        if case let .success(deleted) = result { return deleted }
        return false
    }

    private func mutateProblemArchive(
        source: String,
        mutation: @MainActor (ProblemArchiveWorkspaceStore) -> Bool
    ) async -> Bool {
        guard let problemArchiveStore else { return false }
        let request = intent(
            target: .problemArchive,
            source: source
        )
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(request) {
            let changed = mutation(problemArchiveStore)
            guard !problemArchiveStore.saveFailed else {
                throw ApplicationIntentFailure.operationFailed
            }
            return changed
        }
        refreshProblemArchiveViewState()
        if case let .success(changed) = result { return changed }
        return false
    }

    func toggleProblemArchiveGroup(_ id: String) async -> Bool {
        await mutateProblemArchive(source: "ProblemArchiveWorkspacePage.toggleGroup") { store in
            store.toggleGroup(id)
            return true
        }
    }

    func selectProblemArchiveWorkspace(_ id: String) async -> Bool {
        await mutateProblemArchive(source: "ProblemArchiveWorkspacePage.selectWorkspace") { store in
            store.selectWorkspace(id)
            return true
        }
    }

    func selectProblemArchiveLayout(_ layout: ProblemArchiveLayout) async -> Bool {
        await mutateProblemArchive(source: "ProblemArchiveWorkspacePage.selectLayout") { store in
            store.selectLayout(layout)
            return true
        }
    }

    func createProblemArchiveModule(title: String, summary: String) async -> Bool {
        await mutateProblemArchive(source: "ProblemArchiveWorkspacePage.createModule") { store in
            store.createModule(title: title, summary: summary) != nil
        }
    }

    func updateProblemArchiveModule(id: UUID, title: String, summary: String) async -> Bool {
        await mutateProblemArchive(source: "ProblemArchiveWorkspacePage.updateModule") { store in
            store.updateModule(id: id, title: title, summary: summary)
        }
    }

    func duplicateProblemArchiveModule(id: UUID) async -> Bool {
        await mutateProblemArchive(source: "ProblemArchiveWorkspacePage.duplicateModule") { store in
            store.duplicateModule(id: id) != nil
        }
    }

    func moveProblemArchiveModules(fromOffsets offsets: IndexSet, toOffset: Int) async -> Bool {
        await mutateProblemArchive(source: "ProblemArchiveWorkspacePage.moveModules") { store in
            store.moveModules(fromOffsets: offsets, toOffset: toOffset)
            return true
        }
    }

    func moveProblemArchiveModule(id: UUID, before targetID: UUID) async -> Bool {
        await mutateProblemArchive(source: "ProblemArchiveWorkspacePage.moveModuleBefore") { store in
            store.moveModule(id: id, before: targetID)
            return true
        }
    }

    func moveProblemArchiveModule(id: UUID, after targetID: UUID) async -> Bool {
        await mutateProblemArchive(source: "ProblemArchiveWorkspacePage.moveModuleAfter") { store in
            store.moveModule(id: id, after: targetID)
            return true
        }
    }

    func generateBlueprintResearchReport(form: BlueprintGoalResearchFormData, source: String) async throws -> String {
        try await throwing(target: .goalResearch, source: source) {
            try await self.applicationAI.generateBlueprintResearchReport(form: form, source: source)
        }
    }

    func generateGoalSettingResearchSummary(form: GoalSettingFormData, source: String) async throws -> String {
        try await throwing(target: .goalResearch, source: source) {
            try await self.applicationAI.generateGoalSettingResearchSummary(form: form, source: source)
        }
    }

    func startPositioning(decomposition: GoalDecomposition, goal: String, completionTime: String, answers: [StartingPointAnswer], source: String) async throws -> StartingPointTurn {
        try await throwing(target: .position, source: source) {
            try await self.applicationAI.startPositioning(decomposition: decomposition, goal: goal, completionTime: completionTime, answers: answers, source: source)
        }
    }

    func analyzePositionTurn(territoryName: String, specificGoal: String, endpoint: String, stages: [TerritoryPlanningPersonalizedStage], history: [ExpeditionChatMessage], userMessage: String, stageMap: PositionStageMap? = nil, existingEvidence: [PositionEvidence] = [], source: String) async throws -> TerritoryPlanningPositionAnalysisAIService.AnalysisTurn {
        try await throwing(target: .position, source: source) {
            try await self.applicationAI.analyzePositionTurn(territoryName: territoryName, specificGoal: specificGoal, endpoint: endpoint, stages: stages, history: history, userMessage: userMessage, stageMap: stageMap, existingEvidence: existingEvidence, source: source)
        }
    }

    func clarifyResultTurn(territoryName: String, initialWish: String, history: [ExpeditionChatMessage], userMessage: String, source: String) async throws -> ResultClarificationDeepAIService.InterviewTurn {
        try await throwing(target: .resultClarification, source: source) {
            try await self.applicationAI.clarifyResultTurn(territoryName: territoryName, initialWish: initialWish, history: history, userMessage: userMessage, source: source)
        }
    }

    func runResultClarificationConversationTurn(userMessage: String, priorResult: ResultClarificationAIService.ClarifiedResult, answeredQuestionIds: Set<String>, initialWish: String, userTurnCount: Int, source: String) async -> ApplicationAIExecutionResult<ResultClarificationAIService.TurnResult> {
        await nonThrowing(target: .resultClarification, source: source) {
            await self.applicationAI.runResultClarificationConversationTurn(userMessage: userMessage, priorResult: priorResult, answeredQuestionIds: answeredQuestionIds, initialWish: initialWish, userTurnCount: userTurnCount, source: source)
        }
    }

    func generateResultClarificationReport(territoryName: String, initialWish: String, history: [ExpeditionChatMessage], source: String) async throws -> ResultClarificationDeepRecord {
        try await throwing(target: .resultClarification, source: source) {
            try await self.applicationAI.generateResultClarificationReport(territoryName: territoryName, initialWish: initialWish, history: history, source: source)
        }
    }

    func deepDiagnosisTurn(territoryName: String, vagueWish: String, history: [ExpeditionChatMessage], userMessage: String, priorInsights: DeepDiagnosisAIService.ExtractedInsights, source: String) async throws -> DeepDiagnosisAIService.InterviewTurn {
        try await throwing(target: .diagnosis, source: source) {
            try await self.applicationAI.deepDiagnosisTurn(territoryName: territoryName, vagueWish: vagueWish, history: history, userMessage: userMessage, priorInsights: priorInsights, source: source)
        }
    }

    func generateDeepDiagnosisReport(territoryName: String, vagueWish: String, history: [ExpeditionChatMessage], insights: DeepDiagnosisAIService.ExtractedInsights, source: String) async throws -> DeepDiagnosisRecord {
        try await throwing(target: .diagnosis, source: source) {
            try await self.applicationAI.generateDeepDiagnosisReport(territoryName: territoryName, vagueWish: vagueWish, history: history, insights: insights, source: source)
        }
    }

    func quickDirectionTurn(territoryName: String, endpointWish: String = "", history: [ExpeditionChatMessage], userMessage: String, priorInsights: QuickDirectionAIService.ExtractedInsights, source: String) async throws -> QuickDirectionAIService.InterviewTurn {
        try await throwing(target: .planning, source: source) {
            try await self.applicationAI.quickDirectionTurn(territoryName: territoryName, endpointWish: endpointWish, history: history, userMessage: userMessage, priorInsights: priorInsights, source: source)
        }
    }

    func generateQuickDirectionResult(territoryName: String, endpointWish: String = "", history: [ExpeditionChatMessage], insights: QuickDirectionAIService.ExtractedInsights, source: String) async throws -> QuickDirectionRecord {
        try await throwing(target: .planning, source: source) {
            try await self.applicationAI.generateQuickDirectionResult(territoryName: territoryName, endpointWish: endpointWish, history: history, insights: insights, source: source)
        }
    }

    func verifyGoal(northStar: String, mainLine: String, supplement: String = "", territoryName: String = "", resultCategory: String = "", source: String) async -> ApplicationAIExecutionResult<VerificationGoalAIService.Result> {
        await nonThrowing(target: .planning, source: source) {
            await self.applicationAI.verifyGoal(northStar: northStar, mainLine: mainLine, supplement: supplement, territoryName: territoryName, resultCategory: resultCategory, source: source)
        }
    }

    func handleGoalAccuracyChoice(choice: VerificationGoalAIService.AccuracyChoice, northStar: String, mainLine: String, supplement: String = "", current: VerificationGoalAIService.Result, userReply: String = "", territoryName: String = "", resultCategory: String = "", source: String) async -> ApplicationAIExecutionResult<VerificationGoalAIService.Result> {
        await nonThrowing(target: .planning, source: source) {
            await self.applicationAI.handleGoalAccuracyChoice(choice: choice, northStar: northStar, mainLine: mainLine, supplement: supplement, current: current, userReply: userReply, territoryName: territoryName, resultCategory: resultCategory, source: source)
        }
    }

    func generateCompletionProofs(territoryName: String, specificGoal: String, vagueWish: String = "", planningContext: String = "", source: String) async throws -> [String] {
        try await throwing(target: .evidence, source: source) {
            try await self.applicationAI.generateCompletionProofs(territoryName: territoryName, specificGoal: specificGoal, vagueWish: vagueWish, planningContext: planningContext, source: source)
        }
    }

    func generateBlueprintPlan(input: BlueprintPlanInput, requiresAI: Bool = false, source: String) async throws -> BlueprintPlanGenerationResult {
        try await throwing(target: .planning, source: source) {
            try await self.applicationAI.generateBlueprintPlan(input: input, requiresAI: requiresAI, source: source)
        }
    }

    func suggestGoalConfirmation(planningContext: String, territoryName: String, vagueWish: String, northStar: String = "", supplement: String = "", resultCategory: String = "", source: String) async -> ApplicationAIExecutionResult<TerritoryPlanningStepAIService.GoalConfirmationResult> {
        await nonThrowing(target: .planning, source: source) {
            await self.applicationAI.suggestGoalConfirmation(planningContext: planningContext, territoryName: territoryName, vagueWish: vagueWish, northStar: northStar, supplement: supplement, resultCategory: resultCategory, source: source)
        }
    }

    func recommendObstacle(planningContext: String, candidateOptions: [TerritoryPlanningObstacleSuggestion], source: String) async -> ApplicationAIExecutionResult<TerritoryPlanningStepAIService.ObstacleRecommendation> {
        await nonThrowing(target: .planning, source: source) {
            await self.applicationAI.recommendObstacle(planningContext: planningContext, candidateOptions: candidateOptions, source: source)
        }
    }

    func explainObstacleChoice(planningContext: String, candidateOptions: [TerritoryPlanningObstacleSuggestion], source: String) async -> ApplicationAIExecutionResult<String> {
        await nonThrowing(target: .planning, source: source) {
            await self.applicationAI.explainObstacleChoice(planningContext: planningContext, candidateOptions: candidateOptions, source: source)
        }
    }

    func recommendActionResources(planningContext: String, source: String) async -> ApplicationAIExecutionResult<TerritoryPlanningStepAIService.ActionResourcesRecommendation> {
        await nonThrowing(target: .planning, source: source) {
            await self.applicationAI.recommendActionResources(planningContext: planningContext, source: source)
        }
    }

    func generateSOP(taskName: String, source: String) async throws -> TaskSOP {
        try await throwing(target: .sop, source: source) {
            try await self.applicationAI.generateSOP(taskName: taskName, source: source)
        }
    }

    // MARK: - Presentation-safe planning helpers

    var resultClarificationMaximumQuestionRounds: Int { ResultClarificationAIService.maximumQuestionRounds }
    var quickDirectionMaximumQuestionRounds: Int { QuickDirectionAIService.maximumQuestionRounds }
    var deepResultMaximumQuestionRounds: Int { ResultClarificationDeepAIService.maximumQuestionRounds }
    var isProMember: Bool { ProMembershipStore.isPro }

    func activateProMembership() async -> Bool {
        let result: ApplicationIntentExecutionResult<Bool> = await session.dispatch(
            intent(
                operation: .confirm,
                target: .membership,
                source: "ApplicationIntentRouter.activateProMembership",
                humanConfirmed: true
            )
        ) {
            ProMembershipStore.activatePro()
            return true
        }
        if case .success = result { return true }
        return false
    }

    func resultClarificationDisplayContent(_ content: String) -> String {
        ResultClarificationAIService.displayContent(for: content)
    }

    func restoredClarifiedResult(from messages: [ExpeditionChatMessage]) -> ApplicationClarifiedResult? {
        ResultClarificationAIService.restoreRCOClarifiedState(from: messages)
    }

    func extractedClarifiedResult(from messages: [ExpeditionChatMessage]) -> ApplicationClarifiedResult? {
        ResultClarificationAIService.extractClarifiedResult(from: messages)
    }

    func extractedVagueWish(from messages: [ExpeditionChatMessage]) -> String {
        ResultClarificationAIService.extractVagueWish(from: messages)
    }

    func clarificationCompletionMessages(
        history: [ExpeditionChatMessage],
        clarifiedResult: ApplicationClarifiedResult
    ) -> [ExpeditionChatMessage] {
        ResultClarificationAIService.completionMessages(history: history, clarifiedResult: clarifiedResult)
    }

    func resultClarificationOpeningMessage(territoryName: String) -> String {
        let prefix = territoryName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? ""
            : "在「\(territoryName)」这个领地里，"
        return prefix + ResultClarificationAIService.openingMessage
    }

    func immediateResultClarificationTurn(
        userMessage: String,
        priorResult: ApplicationClarifiedResult,
        answeredQuestionIds: Set<String>,
        userTurnCount: Int
    ) -> ApplicationClarificationTurn? {
        ResultClarificationAIService.immediateRCOGate(
            userMessage: userMessage,
            priorResult: priorResult,
            answeredQuestionIds: answeredQuestionIds,
            userTurnCount: userTurnCount
        )
    }

    func resultClarificationTimeoutTurn(
        userMessage: String,
        priorResult: ApplicationClarifiedResult,
        answeredQuestionIds: Set<String>,
        userTurnCount: Int
    ) -> ApplicationClarificationTurn {
        ResultClarificationAIService.hardTimeoutTurn(
            userMessage: userMessage,
            priorResult: priorResult,
            answeredQuestionIds: answeredQuestionIds,
            userTurnCount: userTurnCount
        )
    }

    func synchronizedClarifiedResult(
        _ result: ApplicationClarifiedResult,
        history: [ExpeditionChatMessage]
    ) -> ApplicationClarifiedResult {
        ResultClarificationAIService.syncPresentationFields(result, history: history)
    }

    func preparedClarifiedResult(
        _ result: ApplicationClarifiedResult,
        territoryName: String,
        history: [ExpeditionChatMessage]
    ) -> ApplicationClarifiedResult {
        ResultClarificationAIService.prepareForReview(result, territoryName: territoryName, history: history)
    }

    func completedClarificationMessages(
        history: [ExpeditionChatMessage],
        clarifiedResult: ApplicationClarifiedResult
    ) -> [ExpeditionChatMessage] {
        ResultClarificationAIService.rcoCompletionMessages(history: history, clarifiedResult: clarifiedResult)
    }

    func deepDiagnosisOpeningMessage(vagueWish: String) -> String {
        DeepDiagnosisAIService.openingMessage(vagueWish: vagueWish)
    }

    func localDeepDiagnosisFallback(
        territoryName: String,
        vagueWish: String,
        history: [ExpeditionChatMessage],
        insights: ApplicationDeepDiagnosisInsights
    ) -> DeepDiagnosisRecord {
        DeepDiagnosisAIService.localFallbackReport(
            territoryName: territoryName,
            vagueWish: vagueWish,
            history: history,
            insights: insights
        )
    }

    func quickDirectionOpeningMessage(territoryName: String, endpointWish: String) -> String {
        QuickDirectionAIService.openingMessage(territoryName: territoryName, endpointWish: endpointWish)
    }

    func localQuickDirectionFallback(
        territoryName: String,
        endpointWish: String,
        history: [ExpeditionChatMessage],
        insights: ApplicationQuickDirectionInsights
    ) -> QuickDirectionRecord {
        QuickDirectionAIService.localFallbackResult(
            territoryName: territoryName,
            endpointWish: endpointWish,
            history: history,
            insights: insights
        )
    }

    func positionAnalysisOpeningMessage(
        specificGoal: String,
        endpoint: String,
        stages: [TerritoryPlanningPersonalizedStage]
    ) -> String {
        TerritoryPlanningPositionAnalysisAIService.openingMessage(
            specificGoal: specificGoal,
            endpoint: endpoint,
            stages: stages
        )
    }

    func deepResultOpeningMessage(initialWish: String) -> String {
        ResultClarificationDeepAIService.openingMessage(initialWish: initialWish)
    }

    func localSpecificGoalCandidates(vagueWish: String, territory: String) -> [String] {
        TerritoryPlanningStepAIService.localSpecificGoalCandidates(vagueWish: vagueWish, territory: territory)
    }

    func isInvalidCompletionProof(_ raw: String, specificGoal: String) -> Bool {
        EndpointRecommendationAIService.isInvalidCompletionProof(raw, specificGoal: specificGoal)
    }

    func localCompletionProofSuggestions(
        specificGoal: String,
        vagueWish: String,
        territoryName: String
    ) -> [String] {
        EndpointRecommendationAIService.localCompletionProofSuggestions(
            specificGoal: specificGoal,
            vagueWish: vagueWish,
            territoryName: territoryName
        )
    }

    func localPlanningStages(
        territoryName: String,
        endpoint: String,
        specificGoal: String
    ) -> [TerritoryPlanningPersonalizedStage] {
        TerritoryPlanningStageAIService.localGoalStages(
            territoryName: territoryName,
            endpoint: endpoint,
            specificGoal: specificGoal
        )
    }

    static func localSpecificGoalCandidatesForPresentation(vagueWish: String, territory: String) -> [String] {
        TerritoryPlanningStepAIService.localSpecificGoalCandidates(vagueWish: vagueWish, territory: territory)
    }

    func streamSolution(taskName: String, stageName: String, stepContent: String, problemInput: String, source: String) async -> ApplicationAIExecutionResult<String> {
        await nonThrowing(target: .sop, source: source) {
            await self.applicationAI.streamSolution(taskName: taskName, stageName: stageName, stepContent: stepContent, problemInput: problemInput, source: source)
        }
    }

    func expeditionPlanningReply(userLine: String, history: [ExpeditionChatMessage], source: String) async -> ApplicationAIExecutionResult<String> {
        await nonThrowing(target: .expedition, source: source) {
            await self.applicationAI.expeditionPlanningReply(userLine: userLine, history: history, source: source)
        }
    }

    func summarizeStrategicDiagnosisIfNeeded(_ assistantReply: String) -> (displayText: String, diagnosisJSON: String?) {
        applicationAI.summarizeStrategicDiagnosisIfNeeded(assistantReply)
    }

    func expeditionExtractPlan(history: [ExpeditionChatMessage], source: String) async -> ApplicationAIExecutionResult<(ultimate: String, milestones: [String])> {
        await nonThrowing(target: .expedition, source: source) {
            await self.applicationAI.expeditionExtractPlan(history: history, source: source)
        }
    }

    func expeditionGenerateLevels(territoryTheme: String, ultimateGoal: String, pathMilestones: [String], userFeedbackSignals: [String] = [], chatHistory: [ExpeditionChatMessage] = [], quickDirectionJSON: String? = nil, strategicDiagnosisJSON: String? = nil, onAuditLog: ((ExpeditionRouteGenerationAuditLog) -> Void)? = nil, source: String) async -> ApplicationAIExecutionResult<[ExpeditionGeneratedLevel]> {
        await nonThrowing(target: .expedition, source: source) {
            await self.applicationAI.expeditionGenerateLevels(territoryTheme: territoryTheme, ultimateGoal: ultimateGoal, pathMilestones: pathMilestones, userFeedbackSignals: userFeedbackSignals, chatHistory: chatHistory, quickDirectionJSON: quickDirectionJSON, strategicDiagnosisJSON: strategicDiagnosisJSON, onAuditLog: onAuditLog, source: source)
        }
    }

    func expeditionGenerateLevelMilestones(territoryTheme: String, ultimateGoal: String, pathMilestones: [String], levelTitle: String, levelDetail: String, estimatedMinutes: Int, source: String) async -> ApplicationAIExecutionResult<[String]> {
        await nonThrowing(target: .expedition, source: source) {
            await self.applicationAI.expeditionGenerateLevelMilestones(territoryTheme: territoryTheme, ultimateGoal: ultimateGoal, pathMilestones: pathMilestones, levelTitle: levelTitle, levelDetail: levelDetail, estimatedMinutes: estimatedMinutes, source: source)
        }
    }
}

private struct ApplicationIntentEnvironmentKey: EnvironmentKey {
    @MainActor static let defaultValue = ApplicationAIComposition.intentRouter
}

extension EnvironmentValues {
    var applicationIntent: ApplicationIntentRouter {
        get { self[ApplicationIntentEnvironmentKey.self] }
        set { self[ApplicationIntentEnvironmentKey.self] = newValue }
    }
}
