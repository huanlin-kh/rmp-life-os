import Combine
import FamilyControls
import Foundation

@MainActor
final class DeepFocusFlowViewModel: ObservableObject {
    enum Phase: Equatable {
        case launchCountdown
        case authorization
        case appSelection
        case focusing
        case settlement
    }

    @Published private(set) var phase: Phase = .launchCountdown
    @Published private(set) var launchCountdown = 5
    @Published private(set) var remainingSeconds: Int
    @Published private(set) var errorMessage: String?
    @Published private(set) var session: DeepFocusSession?

    let taskTitle: String
    let durationMinutes: Int
    let crystalMode: FocusCrystalMode
    /// 深渊契约手动押注；`nil` 时按时长单位推算。
    let crystalStakeOverride: Int?

    @Published private(set) var crystalSettlement: FocusCrystalSettlement?

    private let authorizationService: ScreenTimeAuthorizationService
    private let selectionStore: DeepFocusSelectionStore
    private let restrictionManager: DeepFocusRestrictionManager
    private let sessionStore: DeepFocusSessionStore
    private var selection = FamilyActivitySelection()
    private var countdownTask: Task<Void, Never>?
    private var focusTask: Task<Void, Never>?

    init(
        taskTitle: String,
        durationMinutes: Int,
        crystalMode: FocusCrystalMode = .abyss,
        crystalStakeOverride: Int? = nil,
        authorizationService: ScreenTimeAuthorizationService? = nil,
        selectionStore: DeepFocusSelectionStore? = nil,
        restrictionManager: DeepFocusRestrictionManager? = nil,
        sessionStore: DeepFocusSessionStore? = nil
    ) {
        self.taskTitle = taskTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "修复1条AI测试案例"
            : taskTitle
        self.durationMinutes = max(1, durationMinutes)
        self.crystalMode = crystalMode
        self.crystalStakeOverride = crystalStakeOverride.map { max(0, $0) }
        self.remainingSeconds = self.durationMinutes * 60
        self.authorizationService = authorizationService ?? ScreenTimeAuthorizationService()
        self.selectionStore = selectionStore ?? DeepFocusSelectionStore()
        self.restrictionManager = restrictionManager ?? DeepFocusRestrictionManager()
        self.sessionStore = sessionStore ?? DeepFocusSessionStore()
    }

    deinit {
        countdownTask?.cancel()
        focusTask?.cancel()
    }

    func startLaunchCountdown() {
        guard countdownTask == nil, phase == .launchCountdown else { return }
        countdownTask = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled, launchCountdown > 0 {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { return }
                launchCountdown -= 1
            }
            if !Task.isCancelled { resolvePrerequisites() }
        }
    }

    func requestScreenTimeAuthorization() async {
        errorMessage = nil
        do {
            try await authorizationService.requestAuthorization()
            try loadSelectionAndAdvance()
        } catch {
            errorMessage = error.localizedDescription
            phase = .authorization
        }
    }

    func selectionSaved() {
        do {
            try loadSelectionAndAdvance()
        } catch {
            errorMessage = error.localizedDescription
            phase = .appSelection
        }
    }

    func confirmAndStart(now: Date = Date()) {
        errorMessage = nil
        do {
            try DeepFocusRules.validateStart(
                authorization: authorizationService.state,
                hasSelection: selection.hasDeepFocusItems
            ).get()
            let endDate = try restrictionManager.start(
                selection: selection,
                durationMinutes: durationMinutes,
                now: now
            )
            let blocked = DeepFocusBlockedApps(
                applicationCount: selection.applicationTokens.count,
                categoryCount: selection.categoryTokens.count,
                webDomainCount: selection.webDomainTokens.count
            )
            let draft = DeepFocusSession(
                startTime: now,
                endTime: endDate,
                duration: durationMinutes,
                blockedApps: blocked,
                taskTitle: taskTitle
            )
            session = draft
            try sessionStore.retireIncompleteSessions(except: draft.id, now: now)
            try sessionStore.save(draft)
            remainingSeconds = durationMinutes * 60
            phase = .focusing
            startFocusTicker()
        } catch {
            restrictionManager.stop()
            errorMessage = error.localizedDescription
            phase = authorizationService.state == .approved ? .appSelection : .authorization
        }
    }

    func recordInterruption() {
        guard phase == .focusing, var active = session else { return }
        active.interruptCount += 1
        session = active
        try? sessionStore.save(active)
    }

    func reconcile(now: Date = Date()) {
        authorizationService.refresh()
        if authorizationService.state != .approved, phase == .focusing {
            errorMessage = "屏幕使用时间权限已被关闭，限制已解除，本局未计为完成。"
            finish(completed: false, now: now)
            phase = .authorization
            return
        }
        guard phase == .focusing, let session, now >= session.endTime else { return }
        _ = restrictionManager.reconcileExpiredSession(now: now)
        finish(completed: true, now: now)
    }

    func finishForTesting(now: Date = Date()) {
        finish(completed: true, now: now)
    }

    var formattedRemaining: String {
        String(format: "%02d:%02d", remainingSeconds / 60, remainingSeconds % 60)
    }

    var actionReport: String {
        guard let session else { return "" }
        return "完成 \(session.duration) 分钟深渊专注 · 中断 \(session.interruptCount) 次 · 推进任务：\(session.taskTitle)"
    }

    private func resolvePrerequisites() {
        authorizationService.refresh()
        guard authorizationService.state == .approved else {
            phase = .authorization
            return
        }
        do {
            try loadSelectionAndAdvance()
        } catch {
            errorMessage = error.localizedDescription
            phase = .appSelection
        }
    }

    private func loadSelectionAndAdvance() throws {
        selection = try selectionStore.load()
        guard selection.hasDeepFocusItems else {
            phase = .appSelection
            return
        }
        // 已有屏蔽名单则跳过二次确认，直接启动深渊。
        confirmAndStart()
    }

    private func startFocusTicker() {
        focusTask?.cancel()
        focusTask = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled, phase == .focusing {
                reconcile()
                guard phase == .focusing, let endDate = session?.endTime else { return }
                remainingSeconds = max(0, Int(ceil(endDate.timeIntervalSinceNow)))
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    private func finish(completed: Bool, now: Date) {
        focusTask?.cancel()
        restrictionManager.stop()
        guard var final = session else { return }
        final.completed = completed
        if completed { final.endTime = now }
        session = final
        try? sessionStore.save(final)
        remainingSeconds = 0
        crystalSettlement = FocusCrystalRewardRules.settle(
            mode: crystalMode,
            minutes: durationMinutes,
            completed: completed,
            abyssStakeOverride: crystalMode == .abyss ? crystalStakeOverride : nil
        )
        phase = .settlement
    }
}
