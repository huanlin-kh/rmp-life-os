import Combine
import Foundation

struct BlueprintApplicationViewState: Equatable {
    let totalFocusMinutes: Int
    let todayFocusSeconds: Int
    let tasksStore: String
    let createdSourcesStore: String
    let didBootstrapZeroTerritory: Bool
    let didApplyUnlockEmptyMigration: Bool
    let monthlyRenameCount: Int
    let monthlyRenameMonthTag: String
    let stagnationSnoozeJSON: String

    static let empty = BlueprintApplicationViewState(
        totalFocusMinutes: 0,
        todayFocusSeconds: 0,
        tasksStore: "",
        createdSourcesStore: "",
        didBootstrapZeroTerritory: false,
        didApplyUnlockEmptyMigration: false,
        monthlyRenameCount: 0,
        monthlyRenameMonthTag: "",
        stagnationSnoozeJSON: "{}"
    )
}

nonisolated enum ApplicationIntentFailure: Error, Equatable, Sendable {
    case invalidIntent
    case auditUnavailable
    case duplicateRequest
    case cancelled
    case operationFailed

    var userMessage: String {
        ApplicationSafeErrorMapper.map(self).message
    }
}

nonisolated enum ApplicationIntentExecutionResult<Output: Sendable>: Sendable {
    case success(Output)
    case failure(ApplicationIntentFailure)
}

@MainActor
final class ApplicationIntentViewState: ObservableObject {
    @Published private(set) var state = ApplicationViewState.idle

    var isWorking: Bool { state.status == .loading || state.status == .retrying }
    var errorMessage: String? { state.error?.message }

    func begin(requestID: String, correlationID: String) {
        transition(.loading, requestID: requestID, correlationID: correlationID)
    }

    func beginRetry(requestID: String, correlationID: String) {
        transition(.retrying, requestID: requestID, correlationID: correlationID)
    }

    func succeed(outputReference: String? = nil) {
        transition(.success, outputReference: outputReference)
    }

    func finishEmpty() { transition(.empty) }

    func fail(_ failure: ApplicationIntentFailure) {
        let mapped = ApplicationSafeErrorMapper.map(failure)
        let status: ApplicationViewStateStatus = mapped.recoveryActions.contains(.retry)
            ? .recoverableFailure : .blockingFailure
        transition(status, error: mapped)
    }

    func fail(_ error: Error) {
        let mapped = ApplicationSafeErrorMapper.map(error)
        let status: ApplicationViewStateStatus = mapped.recoveryActions.contains(.retry)
            ? .recoverableFailure : .blockingFailure
        transition(status, error: mapped)
    }

    func cancel(requestID: String, correlationID: String) {
        transition(.cancelled, requestID: requestID, correlationID: correlationID)
    }

    func acknowledge() { transition(.idle, requestID: nil, correlationID: nil) }

    private func transition(
        _ status: ApplicationViewStateStatus,
        requestID: String? = nil,
        correlationID: String? = nil,
        outputReference: String? = nil,
        error: ApplicationSafeError? = nil
    ) {
        guard ApplicationViewStateTransition.permits(state.status, status) else { return }
        state = ApplicationViewState(
            schemaVersion: ApplicationViewState.schemaVersion,
            status: status,
            requestId: requestID ?? state.requestId,
            correlationId: correlationID ?? state.correlationId,
            outputReference: outputReference,
            error: error
        )
    }
}

/// Read-only projection of Problem Archive state exposed by the Application boundary.
/// SwiftUI can render this value but cannot reach the writable store behind it.
struct ProblemArchiveApplicationViewState: Equatable {
    let selectedWorkspaceID: String
    let expandedGroupIDs: Set<String>
    let selectedLayout: ProblemArchiveLayout
    let modules: [ProblemArchiveModule]
    let saveFailed: Bool

    static let empty = ProblemArchiveApplicationViewState(
        selectedWorkspaceID: "personal",
        expandedGroupIDs: [],
        selectedLayout: .freeform,
        modules: [],
        saveFailed: false
    )

    init(
        selectedWorkspaceID: String,
        expandedGroupIDs: Set<String>,
        selectedLayout: ProblemArchiveLayout,
        modules: [ProblemArchiveModule],
        saveFailed: Bool
    ) {
        self.selectedWorkspaceID = selectedWorkspaceID
        self.expandedGroupIDs = expandedGroupIDs
        self.selectedLayout = selectedLayout
        self.modules = modules
        self.saveFailed = saveFailed
    }

    init(store: ProblemArchiveWorkspaceStore) {
        self.init(
            selectedWorkspaceID: store.state.selectedWorkspaceID,
            expandedGroupIDs: store.state.expandedGroupIDs,
            selectedLayout: store.selectedLayout,
            modules: store.modules,
            saveFailed: store.saveFailed
        )
    }
}

struct ApplicationLifecycleViewState: Equatable {
    let rankIndex: Int
    let rankIcon: String
    let rankName: String
    let accumulatedActiveDays: Int
    let promotionGuidancePresented: Bool
    let promotionGuidanceTitle: String
    let promotionGuidanceMessage: String
    let hasSeenStarterGuide: Bool
    let pendingExpeditionRoadWelcome: Bool
    let pendingStarterGuidePositionEntry: Bool
    let actionTabSuppressGlobalChrome: Bool
    let actionTabSuppressTabBackground: Bool
    let actionTabVictorySettlement: Bool
    let actionTabFocusStepImmersive: Bool

    static let empty = ApplicationLifecycleViewState(
        rankIndex: 0, rankIcon: "", rankName: "", accumulatedActiveDays: 0,
        promotionGuidancePresented: false,
        promotionGuidanceTitle: "", promotionGuidanceMessage: "",
        hasSeenStarterGuide: false,
        pendingExpeditionRoadWelcome: false,
        pendingStarterGuidePositionEntry: false,
        actionTabSuppressGlobalChrome: false,
        actionTabSuppressTabBackground: false,
        actionTabVictorySettlement: false,
        actionTabFocusStepImmersive: false
    )
}

/// Read-only companion projection. The View can rank and display tasks without
/// retaining either the Legacy task store or the writable blueprint store.
struct CompanionApplicationViewState: Equatable {
    let revision: String
    let hasRecommendedSource: Bool
    let recommendedDomainName: String
    let recommendedTaskName: String
    let recommendedMinutes: Int
    let completedCount: Int
    let scopedTaskCount: Int
    let territoryProgress: Double
    let stagnationDaysCount: Int
    let mainExpeditionTaskID: String?
    let hasPendingTask: Bool

    static let empty = CompanionApplicationViewState(
        revision: "empty", hasRecommendedSource: false,
        recommendedDomainName: "未创建领地", recommendedTaskName: "先创建你的第一个领地",
        recommendedMinutes: 5, completedCount: 0, scopedTaskCount: 0,
        territoryProgress: 0, stagnationDaysCount: 0,
        mainExpeditionTaskID: nil, hasPendingTask: false
    )
}

/// Minimal immutable cognition projection used by the tactics-adjustment surface.
/// It deliberately excludes the writable Cognition authority and persistence APIs.
struct TacticsAdjustmentApplicationViewState: Equatable {
    struct ProcessLog: Equatable {
        let title: String
        let detail: String
        let isCompleted: Bool
    }

    let monsterID: String
    let troubleName: String
    let statusLine: String
    let progress: Double
    let oldBelief: String
    let newBelief: String
    let insight: String
    let sopSteps: [String]
    let processLogs: [ProcessLog]

    static let empty = TacticsAdjustmentApplicationViewState(
        monsterID: "",
        troubleName: "",
        statusLine: "",
        progress: 0,
        oldBelief: "",
        newBelief: "",
        insight: "",
        sopSteps: [],
        processLogs: []
    )
}
