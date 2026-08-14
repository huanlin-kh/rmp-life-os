import SwiftUI
import AVFoundation

private struct StarterGuideDirection: Identifiable {
    let id: String
    let title: String
    let symbol: String
    let tint: Color
}

private struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

private struct Diamond: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
        path.closeSubpath()
        return path
    }
}

private enum GoalDecompositionViewState: Equatable {
    case idle
    case loading
    case succeeded(GoalDecomposition)
    case failed(message: String)
    case generatingRoute(GoalDecomposition)
    case routeFailed(decomposition: GoalDecomposition, message: String)
}

private enum StarterGuideGoalReadinessFlowState: Equatable {
    case idle
    case analyzing
    case clarifying(GoalReadinessProfile, GoalClarificationQuestion)
    case readyForArchitecture(GoalReadinessProfile)
    case generatingArchitecture(GoalReadinessProfile)
    case reviewingArchitecture(GoalReadinessProfile)
    case clarificationLimitReached(GoalReadinessProfile)
    case failed(String)
    case accepted(GoalReadinessProfile)
}

struct StarterGuidePage: View {
    let onRouteGenerated: () -> Void

    init(
        initialStep: Int = 0,
        onRouteGenerated: @escaping () -> Void,
        onBeginnerExpedition: @escaping () -> Void = {},
        onBeginnerExpeditionDeferredRoute: @escaping () -> Void = {}
    ) {
        _ = initialStep
        _ = onBeginnerExpedition
        _ = onBeginnerExpeditionDeferredRoute
        self.onRouteGenerated = onRouteGenerated
    }

    var body: some View {
        PlanningMockFlowContainer(onTodayActionConfirmed: onRouteGenerated)
    }
}

struct LegacyStarterGuidePage: View {
    let onRouteGenerated: () -> Void
    let onBeginnerExpedition: () -> Void
    let onBeginnerExpeditionDeferredRoute: () -> Void

    @State private var selectedDirectionID = "project"
    @State private var currentStep = 0
    @State private var currentGoal = ""
    @State private var selectedPeriod = "30 天"
    @State private var customPeriodDays = 45
    @State private var customPeriodDaysText = "45"
    @State private var routeGenerationProgress: CGFloat = 0
    @State private var routeGenerationCompletedStageCount = 0
    @State private var routeGenerationTask: Task<Void, Never>?
    @State private var goalDecompositionTask: Task<Void, Never>?
    @State private var routePlanningTask: Task<Void, Never>?
    @State private var primaryRoutePrefetchTask: Task<[ExpeditionGeneratedLevel], Never>?
    @State private var primaryRoutePrefetchRequestID: UUID?
    @State private var primaryRoutePrefetchFinished = false
    @State private var primaryRoutePrefetchedLevels: [ExpeditionGeneratedLevel] = []
    @State private var compressedGrowthPath: SummaryGrowthPath?
    @State private var routePublishRequestID: UUID?
    @State private var goalDecompositionRequestID: UUID?
    @State private var goalUnderstandingStartedAt: UInt64?
    @State private var goalDecompositionState: GoalDecompositionViewState = .idle
    @State private var goalReadinessState: StarterGuideGoalReadinessFlowState = .idle
    @State private var growthPathGoal = ""
    @State private var growthPathCompletionPeriod = ""
    @State private var growthPathSummary = SummaryGrowthPath(summaryPath: [])
    @State private var isStartingPositioning = false
    @State private var welcomeAudioPlayer: AVAudioPlayer?
    @State private var hasPlayedWelcomeVoice = false
    @State private var beginnerExpeditionActionStarted = false
    @State private var beginnerRouteCharacterAtCrystal = false
    @State private var beginnerRouteCharacterProgress: CGFloat = 0
    @State private var beginnerRewardCrystalCollected = false
    @State private var showBeginnerRewardConfetti = false
    @State private var showBeginnerExpeditionCompletionDialog = false

    private let directions: [StarterGuideDirection] = [
        .init(id: "project", title: "事业 / 项目", symbol: "briefcase.fill", tint: Color(red: 0.08, green: 0.45, blue: 0.93)),
        .init(id: "study", title: "学习 / 考试", symbol: "book.fill", tint: Color(red: 0.98, green: 0.75, blue: 0.34)),
        .init(id: "wealth", title: "财富 / 副业", symbol: "dollarsign.circle.fill", tint: Color(red: 1.0, green: 0.72, blue: 0.14)),
        .init(id: "health", title: "健康 / 习惯", symbol: "leaf.fill", tint: Color(red: 0.28, green: 0.78, blue: 0.34)),
        .init(id: "relationship", title: "关系 / 情绪", symbol: "heart.fill", tint: Color(red: 1.0, green: 0.36, blue: 0.48)),
        .init(id: "unknown", title: "我还不确定", symbol: "questionmark", tint: Color(red: 0.58, green: 0.43, blue: 0.88)),
    ]

    private var canGenerateRoute: Bool {
        !currentGoal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var goalUnderstandingIsBusy: Bool {
        switch goalReadinessState {
        case .analyzing, .generatingArchitecture, .reviewingArchitecture:
            return true
        case .idle, .clarifying, .readyForArchitecture, .clarificationLimitReached, .failed, .accepted:
            return false
        }
    }

    private var goalUnderstandingButtonTitle: String {
        switch goalReadinessState {
        case .analyzing:
            return "AI正在分析目标..."
        case .generatingArchitecture:
            return "AI正在构建成长路径..."
        case .reviewingArchitecture:
            return "AI正在检查路径质量..."
        case .clarifying:
            return "请先回答上方问题"
        case .clarificationLimitReached:
            return "重新填写目标"
        case .failed:
            return "重新理解目标"
        case .idle, .readyForArchitecture, .accepted:
            break
        }
        switch goalDecompositionState {
        case .loading, .generatingRoute:
            return "AI正在理解目标..."
        case .failed, .routeFailed:
            return "重新理解目标"
        case .idle, .succeeded:
            return "AI理解目标"
        }
    }

    private var goalUnderstandingFailureMessage: String? {
        if case .failed(let message) = goalReadinessState { return message }
        if case .clarificationLimitReached = goalReadinessState {
            return "目标仍不够明确，请补充具体成果、使用场景和验收标准。"
        }
        switch goalDecompositionState {
        case .failed(let message), .routeFailed(_, let message):
            return message
        case .idle, .loading, .succeeded, .generatingRoute:
            return nil
        }
    }

    private var isGoalClarifying: Bool {
        if case .clarifying = goalReadinessState { return true }
        return false
    }

    private var selectedPeriodLabel: String {
        selectedPeriod == "自定义" ? "\(customPeriodDays) 天" : selectedPeriod
    }

    private var customPeriodDaysTextBinding: Binding<String> {
        Binding(
            get: { customPeriodDaysText },
            set: { newValue in
                let digits = newValue.filter(\.isNumber)
                guard !digits.isEmpty else {
                    customPeriodDaysText = ""
                    return
                }

                let parsedDays = Int(digits) ?? customPeriodDays
                let clampedDays = min(365, max(1, parsedDays))
                customPeriodDays = clampedDays
                customPeriodDaysText = "\(clampedDays)"
            }
        )
    }

    private var selectedDirection: StarterGuideDirection {
        directions.first(where: { $0.id == selectedDirectionID }) ?? directions[0]
    }

    init(
        initialStep: Int = 0,
        onRouteGenerated: @escaping () -> Void,
        onBeginnerExpedition: @escaping () -> Void = {},
        onBeginnerExpeditionDeferredRoute: @escaping () -> Void = {}
    ) {
        self.onRouteGenerated = onRouteGenerated
        self.onBeginnerExpedition = onBeginnerExpedition
        self.onBeginnerExpeditionDeferredRoute = onBeginnerExpeditionDeferredRoute
        _currentStep = State(initialValue: initialStep)
    }

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            let s = min(width / 393, height / 852)
            let topInset = proxy.safeAreaInsets.top
            let bottomInset = proxy.safeAreaInsets.bottom
            let fullHeight = proxy.size.height + topInset + bottomInset
            let effectiveTopInset = max(topInset, 47 * s)

            if currentStep == 0 {
                welcomeStepPage(width: width, height: fullHeight, scale: s, bottomInset: bottomInset)
            } else if currentStep == 2 {
                goalStepPage(width: width, height: fullHeight, scale: s, topInset: effectiveTopInset, bottomInset: bottomInset)
            } else if currentStep == 3 {
                generatingStepPage(width: width, height: fullHeight, scale: s, topInset: effectiveTopInset, bottomInset: bottomInset)
            } else if currentStep == 4 {
                beginnerExpeditionPage(width: width, height: fullHeight, scale: s, bottomInset: bottomInset)
            } else if currentStep == 5 {
                StarterGuideGrowthPathConfirmationView(
                    goal: growthPathGoal,
                    completionPeriod: growthPathCompletionPeriod,
                    summaryPath: growthPathSummary,
                    isStartingPositioning: isStartingPositioning,
                    onStartPositioning: startPositioningFromGrowthPath
                )
            } else {
                directionStepPage(width: width, height: fullHeight, scale: s, topInset: effectiveTopInset, bottomInset: bottomInset)
            }
        }
        .ignoresSafeArea()
        .onReceive(NotificationCenter.default.publisher(for: .starterGuideBeginnerExpeditionRewardRequested)) { notification in
            let debugSkip = (notification.object as? [String: Any])?["debugSkip"] as? Bool == true
            triggerBeginnerExpeditionRewardCelebration(showDialogImmediately: debugSkip)
        }
    }

    private func welcomeStepPage(width: CGFloat, height: CGFloat, scale s: CGFloat, bottomInset: CGFloat) -> some View {
        ZStack(alignment: .bottom) {
            Image("65c0")
                .resizable()
                .scaledToFill()
                .frame(width: width, height: height)
                .clipped()

            LinearGradient(
                colors: [
                    Color.clear,
                    Color.clear,
                    Color(red: 0.0, green: 0.06, blue: 0.22).opacity(0.18),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .allowsHitTesting(false)

            Button(action: goToBeginnerExpeditionStep) {
                Color.clear
                    .frame(maxWidth: .infinity)
                    .frame(height: 78 * s)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("开始我的远征之旅")
            .buttonStyle(.plain)
            .padding(.horizontal, 46 * s)
            .padding(.bottom, max(bottomInset + 74 * s, 96 * s))
        }
        .frame(width: width, height: height)
        .background(Color(red: 0.02, green: 0.20, blue: 0.54).ignoresSafeArea())
        .ignoresSafeArea()
        .onAppear(perform: playWelcomeVoiceIfNeeded)
    }

    private func playWelcomeVoiceIfNeeded() {
        guard !hasPlayedWelcomeVoice else { return }
        hasPlayedWelcomeVoice = true

        let audioURL = Bundle.main.url(
            forResource: "kikivoice-cloned-file-2026-07-04-21-28-35-7908",
            withExtension: "mp3"
        )

        guard let audioURL else {
            print("[StarterGuidePage] welcome voice file not found")
            return
        }

        do {
            let player = try AVAudioPlayer(contentsOf: audioURL)
            player.prepareToPlay()
            player.play()
            welcomeAudioPlayer = player
        } catch {
            print("[StarterGuidePage] failed to play welcome voice: \(error)")
        }
    }

    private func directionStepPage(width: CGFloat, height: CGFloat, scale s: CGFloat, topInset: CGFloat, bottomInset: CGFloat) -> some View {
        ZStack(alignment: .top) {
            background(width: width, height: height, scale: s)

            VStack(alignment: .leading, spacing: 0) {
                Spacer().frame(height: topInset + 14 * s)

                HStack {
                    stepPill(scale: s)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 23 * s)

                titleBlock(scale: s)
                    .padding(.top, 12 * s)
                    .padding(.horizontal, 24 * s)

                Spacer(minLength: 0)
            }

            expeditionConstellation(scale: s, width: width, height: height)

            VStack(spacing: 13 * s) {
                directionGrid(scale: s)

                hintLine(scale: s)
                    .padding(.top, 15 * s)

                Button(action: goToGoalStep) {
                    Text("下一步 ✦")
                        .font(.system(size: 20 * s, weight: .black))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 53 * s)
                        .background(nextButtonBackground(scale: s))
                }
                .buttonStyle(.plain)
                .padding(.top, 29 * s)

                Button(action: goToGoalStep) {
                    Text("跳过，先随便看看")
                        .font(.system(size: 14 * s, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.62))
                        .frame(maxWidth: .infinity)
                        .frame(height: 32 * s)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 24 * s)
            .padding(.bottom, max(bottomInset, 8 * s))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .offset(y: directionControlsYOffset(scale: s))
        }
        .frame(width: width, height: height)
        .background(directionSkyColor.ignoresSafeArea())
        .ignoresSafeArea()
    }

    private func goToBeginnerExpeditionStep() {
        withAnimation(.easeInOut(duration: 0.24)) {
            currentStep = 4
        }
    }

    private func goToDirectionStep() {
        withAnimation(.easeInOut(duration: 0.24)) {
            currentStep = 1
        }
    }

    private func goToGoalStep() {
        withAnimation(.easeInOut(duration: 0.24)) {
            currentStep = 2
        }
    }

    private func goBackToDirectionStep() {
        cancelGoalGenerationRequests()
        goalDecompositionState = .idle
        goalReadinessState = .idle
        withAnimation(.easeInOut(duration: 0.22)) {
            currentStep = 1
        }
    }

    private func understandGoal() {
        guard canGenerateRoute, !goalUnderstandingIsBusy else { return }
        if case .clarifying = goalReadinessState { return }
        switch goalDecompositionState {
        case .succeeded, .routeFailed:
            generatePathPlanningMap()
        case .idle, .failed:
            startGoalDecomposition()
        case .loading, .generatingRoute:
            break
        }
    }

    private func invalidateGoalUnderstandingAfterInputChange() {
        guard goalDecompositionState != .idle || goalReadinessState != .idle else { return }
        cancelGoalGenerationRequests()
        goalDecompositionState = .idle
        goalReadinessState = .idle
    }

    private func skipGoalToBeginnerExpedition() {
        cancelGoalGenerationRequests()
        routeGenerationProgress = 0
        routeGenerationCompletedStageCount = 0
        withAnimation(.easeInOut(duration: 0.24)) {
            currentStep = 4
        }
    }

    private func startGoalDecomposition() {
        let goal = currentGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !goal.isEmpty else {
            goalDecompositionState = .failed(message: "请先填写你的目标，再重新生成。")
            return
        }

        cancelGoalGenerationRequests()
        let requestID = UUID()
        goalDecompositionRequestID = requestID
        goalUnderstandingStartedAt = DispatchTime.now().uptimeNanoseconds
        goalDecompositionState = .loading
        goalReadinessState = .analyzing
        startRouteGenerationAnimation()

        let completionTime = selectedPeriodLabel
        goalDecompositionTask = Task {
            await analyzeGoalReadiness(
                goal: goal,
                completionTime: completionTime,
                requestID: requestID
            )
        }
    }

    @MainActor
    private func analyzeGoalReadiness(
        goal: String,
        completionTime: String,
        requestID: UUID
    ) async {
        do {
            var profile = GoalReadinessProfile.seed(goal: goal, deadline: completionTime)
            let patch = try await GoalProfileAnalysisAIService().analyze(
                goal: goal,
                deadline: completionTime
            )
            guard goalDecompositionRequestID == requestID, !Task.isCancelled else { return }
            if !patch.changedDimensions.isEmpty {
                profile = try GoalReadinessEngine.merge(patch, into: profile)
            }
            await continueGoalReadinessFlow(profile: profile, requestID: requestID)
        } catch is CancellationError {
            return
        } catch {
            failGoalReadiness(ApplicationSafeErrorMapper.message(for: error), requestID: requestID)
        }
    }

    @MainActor
    private func continueGoalReadinessFlow(
        profile: GoalReadinessProfile,
        requestID: UUID
    ) async {
        guard goalDecompositionRequestID == requestID, !Task.isCancelled else { return }
        let decision = GoalReadinessEngine.evaluate(profile)
        switch decision.status {
        case .needsClarification:
            guard let dimension = decision.nextDimension else {
                failGoalReadiness("目标信息状态异常，请重试。", requestID: requestID)
                return
            }
            do {
                let question = try await GoalClarificationAIService().generateQuestion(
                    profile: profile,
                    dimension: dimension
                )
                guard goalDecompositionRequestID == requestID, !Task.isCancelled else { return }
                stopRouteGenerationAnimation()
                goalDecompositionState = .idle
                goalReadinessState = .clarifying(profile, question)
            } catch is CancellationError {
                return
            } catch {
                failGoalReadiness(ApplicationSafeErrorMapper.message(for: error), requestID: requestID)
            }
        case .readyForArchitecture:
            goalReadinessState = .readyForArchitecture(profile)
            await generateAndReviewGoalPath(profile: profile, requestID: requestID)
        case .clarificationLimitReached:
            stopRouteGenerationAnimation()
            goalDecompositionState = .failed(message: "目标仍不够明确，请重新填写。")
            goalReadinessState = .clarificationLimitReached(profile)
        }
    }

    private func selectClarificationOption(_ option: GoalClarificationOption) {
        guard case .clarifying(let profile, _) = goalReadinessState,
              let requestID = goalDecompositionRequestID
        else { return }
        applyClarificationPatch(option.profilePatch, to: profile, requestID: requestID)
    }

    private func submitCustomClarificationAnswer(_ answer: String) {
        guard case .clarifying(let profile, let question) = goalReadinessState,
              let requestID = goalDecompositionRequestID
        else { return }
        let patch = GoalProfilePatch.userAnswer(
            dimension: question.targetDimension,
            values: [answer]
        )
        applyClarificationPatch(patch, to: profile, requestID: requestID)
    }

    private func applyClarificationPatch(
        _ patch: GoalProfilePatch,
        to profile: GoalReadinessProfile,
        requestID: UUID
    ) {
        do {
            let updated = try GoalReadinessEngine.merge(patch, into: profile)
            goalDecompositionState = .loading
            goalReadinessState = .analyzing
            startRouteGenerationAnimation()
            goalDecompositionTask = Task {
                await continueGoalReadinessFlow(profile: updated, requestID: requestID)
            }
        } catch {
            failGoalReadiness(ApplicationSafeErrorMapper.message(for: error), requestID: requestID)
        }
    }

    @MainActor
    private func generateAndReviewGoalPath(
        profile: GoalReadinessProfile,
        requestID: UUID
    ) async {
        do {
            goalReadinessState = .generatingArchitecture(profile)
            let candidate = try await GoalPathArchitectAIService().generate(profile: profile)
            guard goalDecompositionRequestID == requestID, !Task.isCancelled else { return }

            goalReadinessState = .reviewingArchitecture(profile)
            let result = try await GoalPathQualityGate().evaluate(
                profile: profile,
                candidate: candidate
            )
            guard goalDecompositionRequestID == requestID, !Task.isCancelled else { return }

            switch result {
            case .accepted(let acceptedArchitecture):
                acceptGoalPath(
                    acceptedArchitecture,
                    profile: profile,
                    requestID: requestID
                )
            case .needsClarification(let review):
                await requestCriticClarification(
                    profile: profile,
                    review: review,
                    requestID: requestID
                )
            case .rejected:
                failGoalReadiness("成长路径未通过质量检查，请重新生成。", requestID: requestID)
            }
        } catch is CancellationError {
            return
        } catch {
            failGoalReadiness(ApplicationSafeErrorMapper.message(for: error), requestID: requestID)
        }
    }

    @MainActor
    private func requestCriticClarification(
        profile: GoalReadinessProfile,
        review: GoalPathCriticReview,
        requestID: UUID
    ) async {
        guard profile.questionCount < 5 else {
            stopRouteGenerationAnimation()
            goalDecompositionState = .failed(message: "目标仍缺少可验证信息，请重新填写。")
            goalReadinessState = .clarificationLimitReached(profile)
            return
        }
        let dimension = clarificationDimension(for: review)
        do {
            let question = try await GoalClarificationAIService().generateQuestion(
                profile: profile,
                dimension: dimension
            )
            guard goalDecompositionRequestID == requestID, !Task.isCancelled else { return }
            stopRouteGenerationAnimation()
            goalDecompositionState = .idle
            goalReadinessState = .clarifying(profile, question)
        } catch is CancellationError {
            return
        } catch {
            failGoalReadiness(ApplicationSafeErrorMapper.message(for: error), requestID: requestID)
        }
    }

    private func clarificationDimension(for review: GoalPathCriticReview) -> GoalReadinessDimension {
        if !review.missingSuccessEvidence.isEmpty ||
            review.issues.contains(where: { $0.type == .evidenceGap || $0.type == .goalClosure }) {
            return .successEvidence
        }
        if review.issues.contains(where: { $0.type == .inventedFact }) {
            return .applicationContext
        }
        return .intendedOutcome
    }

    @MainActor
    private func acceptGoalPath(
        _ architecture: GoalPathArchitecture,
        profile: GoalReadinessProfile,
        requestID: UUID
    ) {
        guard goalDecompositionRequestID == requestID, !Task.isCancelled else { return }
        let decomposition = LegacyGoalDecompositionAdapter.make(from: architecture)
        let summaryPath = LegacyGoalDecompositionAdapter.makeSummary(from: architecture)
        let directionTitle = selectedDirection.title

        ExpeditionBlueprintStore.shared.updateDisplayName(directionTitle, for: .expedition)
        ExpeditionBlueprintStore.shared.updateAcceptedGoalPathArchitecture(
            architecture,
            profile: profile,
            goalFingerprint: makeGoalFingerprint(profile: profile, direction: directionTitle),
            for: .expedition
        )
        compressedGrowthPath = summaryPath
        startPrimaryRoutePrefetch(decomposition: decomposition, goal: profile.originalGoal)
        completeRouteGenerationAnimation()
        goalReadinessState = .accepted(profile)
        goalDecompositionState = .succeeded(decomposition)
        generatePathPlanningMap(summaryPath: summaryPath)
    }

    private func makeGoalFingerprint(profile: GoalReadinessProfile, direction: String) -> String {
        [profile.originalGoal, profile.deadline, direction]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
            .joined(separator: "|")
    }

    @MainActor
    private func failGoalReadiness(_ message: String, requestID: UUID) {
        guard goalDecompositionRequestID == requestID else { return }
        stopRouteGenerationAnimation()
        let visibleMessage = message.trimmingCharacters(in: .whitespacesAndNewlines)
        let fallbackMessage = "AI 暂时无法生成可靠路径，请稍后重试。"
        goalReadinessState = .failed(visibleMessage.isEmpty ? fallbackMessage : visibleMessage)
        goalDecompositionState = .failed(message: visibleMessage.isEmpty ? fallbackMessage : visibleMessage)
    }

    private func retryGoalDecomposition() {
        startGoalDecomposition()
    }

    private func cancelGoalGenerationRequests() {
        routeGenerationTask?.cancel()
        routeGenerationTask = nil
        goalDecompositionTask?.cancel()
        goalDecompositionTask = nil
        routePlanningTask?.cancel()
        routePlanningTask = nil
        primaryRoutePrefetchTask?.cancel()
        primaryRoutePrefetchTask = nil
        primaryRoutePrefetchRequestID = nil
        primaryRoutePrefetchFinished = false
        primaryRoutePrefetchedLevels = []
        compressedGrowthPath = nil
        routePublishRequestID = nil
        goalDecompositionRequestID = nil
        goalUnderstandingStartedAt = nil
        goalReadinessState = .idle
    }

    private func generatePathPlanningMap(summaryPath: SummaryGrowthPath? = nil) {
        switch goalDecompositionState {
        case .succeeded, .routeFailed:
            routePlanningTask?.cancel()
            routePlanningTask = Task {
                await generatePathPlanningMapWithAI(precomputedSummaryPath: summaryPath)
            }
        case .idle, .loading, .failed, .generatingRoute:
            return
        }
    }

    @MainActor
    private func generatePathPlanningMapWithAI(
        precomputedSummaryPath: SummaryGrowthPath? = nil
    ) async {
        let decomposition: GoalDecomposition
        if case .succeeded(let decompositionValue) = goalDecompositionState {
            decomposition = decompositionValue
        } else if case .routeFailed(let decompositionValue, _) = goalDecompositionState {
            decomposition = decompositionValue
        } else { return }

        let goal = currentGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !goal.isEmpty else {
            goalDecompositionState = .routeFailed(
                decomposition: decomposition,
                message: "目标内容为空，请返回修改后重新生成。"
            )
            return
        }

        guard routePublishRequestID == nil else { return }
        let requestID = UUID()
        routePublishRequestID = requestID
        goalDecompositionState = .generatingRoute(decomposition)
        let clickStartedAt = goalUnderstandingStartedAt ?? DispatchTime.now().uptimeNanoseconds

        if primaryRoutePrefetchTask == nil {
            startPrimaryRoutePrefetch(decomposition: decomposition, goal: goal)
        }
        let storedSnapshot = ExpeditionBlueprintStore.shared.snapshot(for: .expedition)
        var resolvedSummaryPath = precomputedSummaryPath ?? compressedGrowthPath
        if resolvedSummaryPath == nil {
            resolvedSummaryPath = storedSnapshot.summaryGrowthPath
                ?? storedSnapshot.goalPathArchitecture.map(LegacyGoalDecompositionAdapter.makeSummary)
        }
        if let resolvedSummaryPath {
            compressedGrowthPath = resolvedSummaryPath
        }

        let primaryLevels = await waitForPrimaryRouteWithinBudget(startedAt: clickStartedAt)
        let summaryPath: SummaryGrowthPath?
        if let resolvedSummaryPath {
            summaryPath = resolvedSummaryPath
        } else {
            summaryPath = await waitForSummaryGrowthPathWithinBudget(startedAt: clickStartedAt)
        }
        guard !Task.isCancelled else { return }
        guard let summaryPath else {
            routePublishRequestID = nil
            goalDecompositionState = .routeFailed(
                decomposition: decomposition,
                message: "成长路径压缩失败，请重新生成。"
            )
            return
        }
        let levels = primaryLevels
            ?? StarterGuideRouteGenerationPolicy.fallbackLevels(from: decomposition)
        let source = primaryLevels == nil ? "milestone_fallback" : "primary_ai"
        publishStarterGuideRoute(
            levels: levels,
            decomposition: decomposition,
            goal: goal,
            requestID: requestID,
            source: source,
            clickStartedAt: clickStartedAt,
            summaryPath: summaryPath
        )
    }

    @MainActor
    private func startPrimaryRoutePrefetch(
        decomposition: GoalDecomposition,
        goal: String
    ) {
        primaryRoutePrefetchTask?.cancel()
        let requestID = UUID()
        primaryRoutePrefetchRequestID = requestID
        primaryRoutePrefetchFinished = false
        primaryRoutePrefetchedLevels = []

        let territoryTheme = selectedDirection.title
        let period = selectedPeriodLabel
        let milestones = decomposition.milestones.map(\.title)
        let chatHistory = starterGuideRouteChatHistory(goal: goal)
        let contextJSON = starterGuideRouteContextJSON(goal: goal)
        primaryRoutePrefetchTask = Task {
            let levels = await SOPAIService().expeditionGeneratePrimaryLevels(
                territoryTheme: territoryTheme,
                ultimateGoal: goal,
                pathMilestones: milestones,
                userFeedbackSignals: ["周期：\(period)"],
                chatHistory: chatHistory,
                quickDirectionJSON: contextJSON
            )
            guard !Task.isCancelled, primaryRoutePrefetchRequestID == requestID else {
                return []
            }
            primaryRoutePrefetchedLevels = levels
            primaryRoutePrefetchFinished = true
            return levels
        }
    }

    @MainActor
    private func waitForPrimaryRouteWithinBudget(
        startedAt: UInt64
    ) async -> [ExpeditionGeneratedLevel]? {
        let now = DispatchTime.now().uptimeNanoseconds
        let elapsedBeforeWaiting = now > startedAt ? now - startedAt : 0
        let totalBudget = StarterGuideRouteGenerationPolicy.goalUnderstandingBudgetNanoseconds
        guard elapsedBeforeWaiting < totalBudget else { return nil }
        let budget = min(
            StarterGuideRouteGenerationPolicy.aiWaitBudgetNanoseconds,
            totalBudget - elapsedBeforeWaiting
        )
        let waitStartedAt = now

        while !primaryRoutePrefetchFinished {
            guard !Task.isCancelled else { return nil }
            let elapsed = DispatchTime.now().uptimeNanoseconds - waitStartedAt
            guard elapsed < budget else { break }
            let remaining = budget - elapsed
            do {
                try await Task.sleep(nanoseconds: min(50_000_000, remaining))
            } catch {
                return nil
            }
        }

        return primaryRoutePrefetchedLevels.isEmpty ? nil : primaryRoutePrefetchedLevels
    }

    @MainActor
    private func waitForSummaryGrowthPathWithinBudget(
        startedAt: UInt64
    ) async -> SummaryGrowthPath? {
        _ = startedAt
        return compressedGrowthPath
    }

    @MainActor
    private func publishStarterGuideRoute(
        levels: [ExpeditionGeneratedLevel],
        decomposition: GoalDecomposition,
        goal: String,
        requestID: UUID,
        source: String,
        clickStartedAt: UInt64,
        summaryPath: SummaryGrowthPath
    ) {
        guard routePublishRequestID == requestID, !levels.isEmpty else { return }
        let requestFingerprint = starterGuideRouteContextJSON(goal: goal, requestID: requestID)
        let territoryTheme = selectedDirection.title
        let period = selectedPeriodLabel
        let milestones = decomposition.milestones.map(\.title)
        let chatHistory = starterGuideRouteChatHistory(goal: goal)

        ExpeditionBlueprintStore.shared.updateDisplayName(territoryTheme, for: .expedition)
        ExpeditionBlueprintStore.shared.updateGoalResearchContext(
            dailyTimeInvestment: selectedPeriodLabel,
            biggestObstacle: nil,
            whyWantToComplete: "新手引导中填写的目标",
            ultimateGoal: goal,
            for: .expedition
        )
        ExpeditionBlueprintStore.shared.updateQuickDirectionJSON(
            requestFingerprint,
            for: .expedition
        )
        ExpeditionBlueprintStore.shared.setGeneratedLevels(levels, for: .expedition)
        startRouteEnrichment(
            territoryTheme: territoryTheme,
            goal: goal,
            period: period,
            milestones: milestones,
            chatHistory: chatHistory,
            requestFingerprint: requestFingerprint
        )

        let elapsedMilliseconds = (DispatchTime.now().uptimeNanoseconds - clickStartedAt) / 1_000_000
        print("[StarterGuideRouteLatency] source=\(source), elapsedMs=\(elapsedMilliseconds)")
        presentGrowthPathConfirmation(
            goal: goal,
            completionPeriod: period,
            summaryPath: summaryPath
        )
    }

    private func presentGrowthPathConfirmation(
        goal: String,
        completionPeriod: String,
        summaryPath: SummaryGrowthPath
    ) {
        guard !summaryPath.summaryPath.isEmpty else { return }
        growthPathGoal = goal
        growthPathCompletionPeriod = completionPeriod
        growthPathSummary = summaryPath
        isStartingPositioning = false
        withAnimation(.easeInOut(duration: 0.28)) {
            currentStep = 5
        }
    }

    private func startPositioningFromGrowthPath() {
        guard currentStep == 5,
              !isStartingPositioning,
              !growthPathSummary.summaryPath.isEmpty
        else { return }
        isStartingPositioning = true
        onRouteGenerated()
    }

    private func startRouteEnrichment(
        territoryTheme: String,
        goal: String,
        period: String,
        milestones: [String],
        chatHistory: [ExpeditionChatMessage],
        requestFingerprint: String
    ) {
        Task {
            let enrichedLevels = await SOPAIService().expeditionGenerateLevels(
                territoryTheme: territoryTheme,
                ultimateGoal: goal,
                pathMilestones: milestones,
                userFeedbackSignals: ["周期：\(period)"],
                chatHistory: chatHistory,
                quickDirectionJSON: requestFingerprint
            )
            guard !enrichedLevels.isEmpty else { return }
            guard enrichedLevels.count >= milestones.count else { return }

            await MainActor.run {
                let store = ExpeditionBlueprintStore.shared
                let snapshot = store.snapshot(for: .expedition)
                guard snapshot.quickDirectionJSON == requestFingerprint else { return }
                store.setGeneratedLevels(enrichedLevels, for: .expedition)
            }
        }
    }

    private func starterGuideRouteChatHistory(goal: String) -> [ExpeditionChatMessage] {
        [
            ExpeditionChatMessage(role: "assistant", content: "你选择的远征方向是：\(selectedDirection.title)。"),
            ExpeditionChatMessage(role: "user", content: "我的目标是：\(goal)。希望在 \(selectedPeriodLabel) 内推进。"),
        ]
    }

    private func starterGuideRouteContextJSON(goal: String, requestID: UUID? = nil) -> String {
        var payload: [String: String] = [
            "source": "starter_guide",
            "direction": selectedDirection.title,
            "goal": goal,
            "period": selectedPeriodLabel,
        ]
        if let requestID {
            payload["routeRequestID"] = requestID.uuidString
        }
        guard let data = try? JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys]),
              let json = String(data: data, encoding: .utf8)
        else {
            return "{}"
        }
        return json
    }

    private func startBeginnerExpeditionAction() {
        beginnerExpeditionActionStarted = true
        onBeginnerExpedition()
    }

#if DEBUG
    private func skipBeginnerFocusForTesting() {
        guard !showBeginnerExpeditionCompletionDialog,
              !showBeginnerRewardConfetti,
              !beginnerRewardCrystalCollected
        else { return }

        NotificationCenter.default.post(
            name: .starterGuideBeginnerExpeditionRewardRequested,
            object: ["crystals": 1, "debugSkip": true] as [String: Any]
        )
    }
#endif

    private func generateDedicatedRouteAfterBeginnerExpedition() {
        withAnimation(.easeOut(duration: 0.18)) {
            showBeginnerExpeditionCompletionDialog = false
            currentStep = 1
        }
    }

    private func dismissBeginnerExpeditionCompletionDialog() {
        withAnimation(.easeOut(duration: 0.20)) {
            showBeginnerExpeditionCompletionDialog = false
        }
        onBeginnerExpeditionDeferredRoute()
    }

    private func triggerBeginnerExpeditionRewardCelebration(showDialogImmediately: Bool = false) {
        guard currentStep == 4 else { return }
        beginnerExpeditionActionStarted = false
        beginnerRewardCrystalCollected = false
        showBeginnerRewardConfetti = false
        showBeginnerExpeditionCompletionDialog = false
        beginnerRouteCharacterProgress = 0

        if showDialogImmediately {
            ActionCrystalRewardSFX.playConfettiCelebration()
            withAnimation(.spring(response: 0.48, dampingFraction: 0.78)) {
                beginnerRouteCharacterAtCrystal = true
                beginnerRouteCharacterProgress = 1
                beginnerRewardCrystalCollected = true
                showBeginnerRewardConfetti = true
                showBeginnerExpeditionCompletionDialog = true
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 9.6) {
                withAnimation(.easeOut(duration: 0.55)) {
                    showBeginnerRewardConfetti = false
                }
            }
            return
        }

        withAnimation(.easeInOut(duration: 1.85)) {
            beginnerRouteCharacterAtCrystal = true
            beginnerRouteCharacterProgress = 1
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.05) {
            ActionCrystalRewardSFX.playConfettiCelebration()
            withAnimation(.spring(response: 0.55, dampingFraction: 0.76)) {
                beginnerRewardCrystalCollected = true
            }
            showBeginnerRewardConfetti = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 3.1) {
            withAnimation(.spring(response: 0.48, dampingFraction: 0.78)) {
                showBeginnerExpeditionCompletionDialog = true
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 9.6) {
            withAnimation(.easeOut(duration: 0.55)) {
                showBeginnerRewardConfetti = false
            }
        }
    }

    private func startRouteGenerationAnimation() {
        routeGenerationTask?.cancel()
        routeGenerationProgress = 0
        routeGenerationCompletedStageCount = 0

        routeGenerationTask = Task {
            let tickCount = 36
            for tick in 1...tickCount {
                if Task.isCancelled { return }
                try? await Task.sleep(nanoseconds: 50_000_000)
                if Task.isCancelled { return }

                await MainActor.run {
                    let nextProgress = 0.72 * CGFloat(tick) / CGFloat(tickCount)
                    let completedStageCount = min(2, Int(nextProgress * 4.0))
                    withAnimation(.easeOut(duration: 0.12)) {
                        routeGenerationProgress = nextProgress
                        routeGenerationCompletedStageCount = completedStageCount
                    }
                }
            }
        }
    }

    private func completeRouteGenerationAnimation() {
        routeGenerationTask?.cancel()
        routeGenerationTask = nil
        withAnimation(.easeOut(duration: 0.24)) {
            routeGenerationProgress = 1
            routeGenerationCompletedStageCount = 4
        }
    }

    private func stopRouteGenerationAnimation() {
        routeGenerationTask?.cancel()
        routeGenerationTask = nil
    }

    private func generationStageState(index: Int) -> GenerationStageState {
        if index < routeGenerationCompletedStageCount {
            return .done
        }
        if index == routeGenerationCompletedStageCount && routeGenerationCompletedStageCount < 4 {
            return .active
        }
        return .pending
    }

    private func generatingStepPage(width: CGFloat, height: CGFloat, scale s: CGFloat, topInset: CGFloat, bottomInset: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            generatingBackground(width: width, height: height)

            VStack(alignment: .leading, spacing: 0) {
                Spacer().frame(height: topInset + 76 * s)

                VStack(alignment: .leading, spacing: 11 * s) {
                    HStack(alignment: .lastTextBaseline, spacing: 7 * s) {
                        Text("正在生成你的\n远征路线")
                            .font(.system(size: 26 * s, weight: .black))
                            .foregroundStyle(.white)
                            .lineSpacing(4 * s)
                            .shadow(color: Color(red: 0.0, green: 0.13, blue: 0.34).opacity(0.34), radius: 4 * s, y: 2 * s)

                        Text("✦")
                            .font(.system(size: 14 * s, weight: .bold))
                            .foregroundStyle(Color(red: 1.0, green: 0.95, blue: 0.58))
                            .offset(y: -4 * s)
                    }

                    Text("系统正在根据你的目标\n拆解关键步骤，请稍候几秒")
                        .font(.system(size: 13 * s, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.82))
                        .lineSpacing(5 * s)
                }
                .padding(.horizontal, 22 * s)

                Spacer(minLength: 0)
            }

            VStack(spacing: 0) {
                generationProgressCard(scale: s)
                    .padding(.horizontal, 31 * s)

                HStack(spacing: 8 * s) {
                    Image(systemName: "hourglass")
                        .font(.system(size: 13 * s, weight: .semibold))
                    Text(generationStatusText)
                        .font(.system(size: 12 * s, weight: .semibold))
                }
                .foregroundStyle(Color.white.opacity(0.62))
                .padding(.top, 14 * s)

                if let errorMessage = generationErrorMessage {
                    Text(errorMessage)
                        .font(.system(size: 11 * s, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.86))
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .padding(.horizontal, 34 * s)
                        .padding(.top, 8 * s)
                }

                generationPathPlanButton(scale: s)
                    .padding(.horizontal, 31 * s)
                    .padding(.top, 14 * s)
            }
            .padding(.bottom, bottomInset + 44 * s)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .offset(y: -54 * s)
        }
        .frame(width: width, height: height)
        .ignoresSafeArea()
        .onAppear {
            if case .idle = goalDecompositionState {
                startGoalDecomposition()
            }
        }
        .onDisappear {
            cancelGoalGenerationRequests()
        }
    }

    private func generatingBackground(width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            Image("7f11")
                .resizable()
                .scaledToFill()
                .frame(width: width, height: height)
                .clipped()

            LinearGradient(
                colors: [
                    Color(red: 0.0, green: 0.10, blue: 0.34).opacity(0.16),
                    Color.clear,
                    Color(red: 0.0, green: 0.08, blue: 0.25).opacity(0.84),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }

    private var generationStatusText: String {
        switch goalDecompositionState {
        case .idle:
            return "准备拆解目标"
        case .loading:
            return "AI 正在拆解目标..."
        case .succeeded:
            return "目标路线已拆解"
        case .failed:
            return "目标拆解失败"
        case .generatingRoute:
            return "AI 正在生成路径规划图..."
        case .routeFailed:
            return "路径规划图生成失败"
        }
    }

    private var generationErrorMessage: String? {
        switch goalDecompositionState {
        case .failed(let message), .routeFailed(_, let message):
            return message
        case .idle, .loading, .succeeded, .generatingRoute:
            return nil
        }
    }

    private var generationButtonTitle: String {
        switch goalDecompositionState {
        case .idle:
            return "准备生成"
        case .loading:
            return "AI 正在拆解目标..."
        case .succeeded:
            return "生成路径规划图"
        case .failed:
            return "重新生成"
        case .generatingRoute:
            return "AI 正在生成路径图..."
        case .routeFailed:
            return "重新生成路径"
        }
    }

    private var generationButtonIsBusy: Bool {
        switch goalDecompositionState {
        case .loading, .generatingRoute:
            return true
        case .idle, .succeeded, .failed, .routeFailed:
            return false
        }
    }

    private var generationButtonIsDisabled: Bool {
        switch goalDecompositionState {
        case .idle, .loading, .generatingRoute:
            return true
        case .succeeded, .failed, .routeFailed:
            return false
        }
    }

    private func generationPathPlanButton(scale s: CGFloat) -> some View {
        Button {
            switch goalDecompositionState {
            case .failed:
                retryGoalDecomposition()
            case .succeeded, .routeFailed:
                generatePathPlanningMap()
            case .idle, .loading, .generatingRoute:
                break
            }
        } label: {
            HStack(spacing: 9 * s) {
                if generationButtonIsBusy {
                    ProgressView()
                        .tint(.white)
                } else {
                    Image(systemName: "map.fill")
                        .font(.system(size: 18 * s, weight: .black))
                }
                Text(generationButtonTitle)
                    .font(.system(size: 17 * s, weight: .black))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 48 * s)
            .background(
                RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.20, green: 0.79, blue: 1.0),
                                Color(red: 0.05, green: 0.40, blue: 0.93),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.42), lineWidth: 1.2 * s)
                    )
                    .shadow(color: Color(red: 0.10, green: 0.60, blue: 1.0).opacity(0.48), radius: 11 * s, y: 4 * s)
            )
        }
        .buttonStyle(.plain)
        .disabled(generationButtonIsDisabled)
        .opacity(generationButtonIsDisabled ? 0.74 : 1)
    }

    private func generationProgressCard(scale s: CGFloat) -> some View {
        let progress = min(1, routeGenerationProgress)
        let barWidth = 278 * s

        return VStack(spacing: 0) {
            generationStageRow(
                icon: "scope",
                title: "已确认远征方向",
                subtitle: "方向已锁定，请备启程",
                state: generationStageState(index: 0),
                scale: s
            )

            generationStageRow(
                icon: "viewfinder",
                title: "已理解当前目标",
                subtitle: "目标已清晰，开始规划",
                state: generationStageState(index: 1),
                scale: s
            )

            generationStageRow(
                icon: "puzzlepiece.extension.fill",
                title: "正在拆解关键步骤",
                subtitle: "智能拆解中，请稍候",
                state: generationStageState(index: 2),
                scale: s
            )

            generationStageRow(
                icon: "flag.fill",
                title: "正在生成里程碑证据",
                subtitle: "形成可验证成果标准",
                state: generationStageState(index: 3),
                scale: s
            )

            VStack(spacing: 8 * s) {
                HStack {
                    Text("路线生成进度")
                        .font(.system(size: 12 * s, weight: .semibold))
                    Spacer(minLength: 0)
                    Text("\(Int(routeGenerationProgress * 100))%")
                        .font(.system(size: 13 * s, weight: .black))
                }
                .foregroundStyle(Color.white.opacity(0.88))

                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(Color.white.opacity(0.18))
                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.13, green: 0.43, blue: 1.0),
                                    Color(red: 0.20, green: 0.70, blue: 1.0),
                                    Color.white.opacity(0.95),
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                         )
                        .frame(width: max(8 * s, barWidth * progress))
                    Text("✦")
                        .font(.system(size: 21 * s, weight: .black))
                        .foregroundStyle(.white)
                        .shadow(color: Color(red: 0.35, green: 0.92, blue: 1.0), radius: 10 * s)
                        .offset(x: max(0, barWidth * progress - 10 * s), y: -1 * s)
                }
                .frame(width: barWidth, height: 7 * s)
                .frame(maxWidth: .infinity, alignment: .leading)

                HStack(spacing: 9 * s) {
                    Text("✦")
                        .font(.system(size: 12 * s, weight: .black))
                    Text("生成完成后，将进入你的人生路线")
                        .font(.system(size: 12 * s, weight: .semibold))
                }
                .foregroundStyle(Color.white.opacity(0.72))
                .padding(.top, 8 * s)
            }
            .padding(.top, 14 * s)
            .padding(.horizontal, 17 * s)
        }
        .padding(.vertical, 14 * s)
        .background(
            RoundedRectangle(cornerRadius: 18 * s, style: .continuous)
                .fill(Color(red: 0.02, green: 0.18, blue: 0.36).opacity(0.72))
                .overlay(
                    RoundedRectangle(cornerRadius: 18 * s, style: .continuous)
                        .strokeBorder(Color(red: 0.63, green: 0.93, blue: 1.0).opacity(0.55), lineWidth: 1.2 * s)
                )
                .shadow(color: Color(red: 0.18, green: 0.76, blue: 1.0).opacity(0.40), radius: 12 * s)
        )
    }

    private enum GenerationStageState {
        case done
        case active
        case pending
    }

    private func generationStageRow(icon: String, title: String, subtitle: String, state: GenerationStageState, scale s: CGFloat) -> some View {
        HStack(spacing: 11 * s) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.white.opacity(state == .pending ? 0.20 : 0.55),
                                Color(red: 0.18, green: 0.75, blue: 1.0).opacity(state == .active ? 0.62 : 0.24),
                                Color(red: 0.03, green: 0.16, blue: 0.30).opacity(0.58),
                            ],
                            center: .topLeading,
                            startRadius: 2 * s,
                            endRadius: 39 * s
                        )
                    )
                    .overlay(Circle().strokeBorder(Color.white.opacity(state == .pending ? 0.12 : 0.28), lineWidth: 1))

                Image(systemName: icon)
                    .font(.system(size: 18 * s, weight: .black))
                    .foregroundStyle(state == .pending ? Color.white.opacity(0.42) : Color(red: 0.71, green: 0.94, blue: 1.0))
            }
            .frame(width: 48 * s, height: 48 * s)

            VStack(alignment: .leading, spacing: 4 * s) {
                Text(title)
                    .font(.system(size: 15 * s, weight: .black))
                    .foregroundStyle(state == .pending ? Color.white.opacity(0.70) : .white)
                Text(subtitle)
                    .font(.system(size: 11 * s, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(state == .pending ? 0.48 : 0.62))
            }

            Spacer(minLength: 0)

            generationStatusGlyph(state: state, scale: s)
        }
        .padding(.horizontal, 17 * s)
        .frame(height: 66 * s)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color.white.opacity(0.12))
                .frame(height: 1)
                .padding(.leading, 76 * s)
                .padding(.trailing, 17 * s)
        }
    }

    @ViewBuilder
    private func generationStatusGlyph(state: GenerationStageState, scale s: CGFloat) -> some View {
        switch state {
        case .done:
            Image(systemName: "checkmark")
                .font(.system(size: 17 * s, weight: .black))
                .foregroundStyle(.white)
                .frame(width: 34 * s, height: 34 * s)
                .background(Circle().fill(Color(red: 0.18, green: 0.74, blue: 0.38)))
        case .active:
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.88), lineWidth: 4 * s)
                Circle()
                    .trim(from: 0, to: 0.72)
                    .stroke(Color(red: 0.10, green: 0.58, blue: 1.0), style: StrokeStyle(lineWidth: 4 * s, lineCap: .round))
                    .rotationEffect(.degrees(Double(routeGenerationProgress * 720) - 80))
            }
            .frame(width: 34 * s, height: 34 * s)
        case .pending:
            Circle()
                .stroke(Color.white.opacity(0.32), lineWidth: 2 * s)
                .frame(width: 34 * s, height: 34 * s)
        }
    }

    private func beginnerExpeditionPage(width: CGFloat, height: CGFloat, scale s: CGFloat, bottomInset: CGFloat) -> some View {
        ZStack(alignment: .top) {
            Image("7e14")
                .resizable()
                .scaledToFill()
                .frame(width: width, height: height)
                .clipped()

            LinearGradient(
                colors: [
                    Color(red: 0.0, green: 0.10, blue: 0.30).opacity(0.08),
                    Color.clear,
                    Color(red: 0.0, green: 0.10, blue: 0.30).opacity(0.24),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                beginnerExpeditionHeader(scale: s)
                    .padding(.top, 72 * s)

                Spacer(minLength: 0)
            }
            .frame(width: width, height: height, alignment: .top)

            beginnerExpeditionRouteMarkers(scale: s, width: width)
                .offset(y: 258 * s)

            beginnerExpeditionTodayCard(scale: s, width: width)
                .offset(y: 390 * s)

            beginnerExpeditionRewards(scale: s, width: width)
                .offset(y: 538 * s)

            VStack(spacing: 13 * s) {
                Button(action: startBeginnerExpeditionAction) {
                    ZStack {
                        VStack(spacing: 4 * s) {
                            Text(beginnerExpeditionActionStarted ? "专注进行中" : "开始第一局")
                                .font(.system(size: beginnerFontSize(27, scale: s), weight: .black))
                            Text(beginnerExpeditionActionStarted ? "完成后即可领取奖励" : "只需1分钟，前进一步")
                                .font(.system(size: beginnerFontSize(16, scale: s), weight: .bold))
                        }
                        .foregroundStyle(Color(red: 0.42, green: 0.22, blue: 0.03))
                        .offset(y: -4 * s)

                        HStack {
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 25 * s, weight: .black))
                                .foregroundStyle(Color(red: 0.42, green: 0.22, blue: 0.03))
                        }
                        .padding(.trailing, 31 * s)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 60 * s)
                    .background(beginnerGoldButtonBackground(scale: s))
                }
                .buttonStyle(.plain)
                .disabled(beginnerExpeditionActionStarted)
                .padding(.horizontal, 22 * s)

                Button(action: goToGoalStep) {
                    HStack(spacing: 8 * s) {
                        Text("我已想好目标，生成专属路线")
                            .font(.system(size: beginnerFontSize(16, scale: s), weight: .bold))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 15 * s, weight: .heavy))
                    }
                    .foregroundStyle(Color.white.opacity(0.80))
                    .frame(height: 27 * s)
                }
                .buttonStyle(.plain)

#if DEBUG
                Button(action: skipBeginnerFocusForTesting) {
                    Text("测试：跳过专注")
                        .font(.system(size: beginnerFontSize(13, scale: s), weight: .bold))
                        .foregroundStyle(Color.white.opacity(0.78))
                        .padding(.horizontal, 14 * s)
                        .frame(height: 28 * s)
                        .background(
                            Capsule(style: .continuous)
                                .fill(Color.black.opacity(0.24))
                                .overlay(
                                    Capsule(style: .continuous)
                                        .strokeBorder(Color.white.opacity(0.34), lineWidth: 1)
                                )
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("测试：跳过专注")
#endif
            }
            .padding(.bottom, max(bottomInset + 4 * s, 18 * s))
            .frame(width: width, height: height, alignment: .bottom)

            if showBeginnerRewardConfetti {
                SlowBeginnerExpeditionConfettiOverlay(width: width, height: height, scale: s)
                    .transition(.opacity)
                    .zIndex(30)
            }

            if showBeginnerExpeditionCompletionDialog {
                beginnerExpeditionCompletionDialog(scale: s, width: width, height: height)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    .zIndex(60)
            }
        }
        .frame(width: width, height: height)
        .background(Color(red: 0.0, green: 0.18, blue: 0.42).ignoresSafeArea())
        .ignoresSafeArea()
    }

    private func beginnerFontSize(_ size: CGFloat, scale s: CGFloat) -> CGFloat {
        size * s * 0.68
    }

    private func beginnerExpeditionHeader(scale s: CGFloat) -> some View {
        VStack(spacing: 10 * s) {
            Text("✦ 新手远征模式 ✦")
                .font(.system(size: beginnerFontSize(35, scale: s), weight: .black))
                .foregroundStyle(.white)
                .shadow(color: Color(red: 0.0, green: 0.12, blue: 0.30).opacity(0.34), radius: 5 * s, y: 2 * s)

            Text("还没想好目标？没关系，先体验一次新手远征。")
                .font(.system(size: beginnerFontSize(16, scale: s), weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.86))
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
    }

    private func beginnerExpeditionRouteMarkers(scale s: CGFloat, width: CGFloat) -> some View {
        ZStack {
            Image("d7e3")
                .resizable()
                .scaledToFit()
                .frame(width: 78 * s, height: 90 * s)
                .shadow(color: Color.white.opacity(0.74), radius: 8 * s)
                .shadow(color: Color(red: 1.0, green: 0.77, blue: 0.15).opacity(0.86), radius: 18 * s)
                .offset(x: -84 * s, y: -74 * s)

            beginnerRouteLabel(title: "开始第一局", subtitle: "专注1分钟，完成一次行动", scale: s)
                .offset(x: -83 * s, y: -18 * s)

            beginnerCrystalNode(scale: s)
                .offset(x: 37 * s, y: -137 * s)

            beginnerRouteLabel(title: "点亮小岛", subtitle: "获得晶石，小人前进一格", scale: s)
                .offset(x: 37 * s, y: -92 * s)

            beginnerRouteCharacter(scale: s)
        }
        .frame(width: width, height: 205 * s)
    }

    private func beginnerCrystalNode(scale s: CGFloat) -> some View {
        Image("b63")
            .resizable()
            .scaledToFit()
            .frame(width: 62 * s, height: 74 * s)
            .scaleEffect(beginnerRewardCrystalCollected ? 0.42 : 1)
            .opacity(beginnerRewardCrystalCollected ? 0.25 : 1)
            .shadow(color: Color(red: 1.0, green: 0.82, blue: 0.24).opacity(0.78), radius: 9 * s)
    }

    private func beginnerRouteCharacter(scale s: CGFloat) -> some View {
        Image("d04b")
            .resizable()
            .scaledToFit()
            .frame(width: 44 * s, height: 54 * s)
            .shadow(color: Color.black.opacity(0.26), radius: 4 * s, y: 2 * s)
            .shadow(color: Color(red: 1.0, green: 0.78, blue: 0.24).opacity(beginnerRouteCharacterAtCrystal ? 0.72 : 0.18), radius: beginnerRouteCharacterAtCrystal ? 10 * s : 3 * s)
            .offset(beginnerRouteCharacterOffset(scale: s))
            .animation(.easeInOut(duration: 1.85), value: beginnerRouteCharacterProgress)
    }

    private func beginnerRouteCharacterOffset(scale s: CGFloat) -> CGSize {
        let routePoints: [CGPoint] = [
            CGPoint(x: -53, y: -63),
            CGPoint(x: -34, y: -76),
            CGPoint(x: -7, y: -92),
            CGPoint(x: 30, y: -116),
        ]
        let progress = min(1, max(0, beginnerRouteCharacterProgress))
        let segmentProgress = progress * CGFloat(routePoints.count - 1)
        let index = min(routePoints.count - 2, max(0, Int(segmentProgress)))
        let local = segmentProgress - CGFloat(index)
        let start = routePoints[index]
        let end = routePoints[index + 1]
        let x = start.x + (end.x - start.x) * local
        let y = start.y + (end.y - start.y) * local
        return CGSize(width: x * s, height: y * s)
    }

    private func beginnerRouteLabel(title: String, subtitle: String, scale s: CGFloat) -> some View {
        VStack(spacing: 2 * s) {
            Text(title)
                .font(.system(size: beginnerFontSize(17, scale: s), weight: .black))
            Text(subtitle)
                .font(.system(size: beginnerFontSize(12, scale: s), weight: .bold))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 10 * s)
        .frame(height: 38 * s)
        .background(
            RoundedRectangle(cornerRadius: 8 * s, style: .continuous)
                .fill(Color(red: 0.08, green: 0.18, blue: 0.20).opacity(0.54))
                .overlay(
                    RoundedRectangle(cornerRadius: 8 * s, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.24), lineWidth: 1)
                )
        )
    }

    private func beginnerExpeditionTodayCard(scale s: CGFloat, width: CGFloat) -> some View {
        HStack(spacing: 18 * s) {
            Image("fff0")
                .resizable()
                .scaledToFit()
                .frame(width: 92 * s, height: 108 * s)
                .shadow(color: Color(red: 0.23, green: 0.59, blue: 0.95).opacity(0.28), radius: 8 * s, y: 4 * s)

            VStack(alignment: .leading, spacing: 7 * s) {
                HStack(spacing: 7 * s) {
                    Text("✦")
                        .font(.system(size: beginnerFontSize(14, scale: s), weight: .black))
                        .foregroundStyle(Color(red: 0.08, green: 0.27, blue: 0.50))
                    Text("今日第一步")
                        .font(.system(size: beginnerFontSize(15, scale: s), weight: .black))
                        .foregroundStyle(Color(red: 0.05, green: 0.18, blue: 0.35))
                }

                Text("完成一次一分钟喝水行动")
                    .font(.system(size: beginnerFontSize(24, scale: s), weight: .black))
                    .foregroundStyle(Color(red: 0.04, green: 0.15, blue: 0.30))
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                Text("先体验从开始到完成的完整流程")
                    .font(.system(size: beginnerFontSize(15, scale: s), weight: .semibold))
                    .foregroundStyle(Color(red: 0.22, green: 0.34, blue: 0.48))

                Rectangle()
                    .fill(Color(red: 0.61, green: 0.72, blue: 0.82).opacity(0.35))
                    .frame(height: 1)
                    .padding(.top, 3 * s)

                HStack(spacing: 8 * s) {
                    Image(systemName: "target")
                        .font(.system(size: 18 * s, weight: .black))
                        .foregroundStyle(Color(red: 0.05, green: 0.36, blue: 0.68))
                    Text("完成标准：完成1分钟专注并领取奖励")
                        .font(.system(size: beginnerFontSize(14, scale: s), weight: .bold))
                        .foregroundStyle(Color(red: 0.13, green: 0.22, blue: 0.34))
                        .lineLimit(1)
                        .minimumScaleFactor(0.70)
                }
            }
        }
        .padding(.horizontal, 18 * s)
        .frame(width: width - 44 * s, height: 133 * s)
        .background(
            RoundedRectangle(cornerRadius: 24 * s, style: .continuous)
                .fill(Color(red: 0.91, green: 0.97, blue: 1.0).opacity(0.92))
                .overlay(
                    RoundedRectangle(cornerRadius: 24 * s, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.90), lineWidth: 2 * s)
                )
                .shadow(color: Color(red: 0.0, green: 0.16, blue: 0.42).opacity(0.32), radius: 12 * s, y: 5 * s)
        )
    }

    private func beginnerExpeditionRewards(scale s: CGFloat, width: CGFloat) -> some View {
        VStack(spacing: 13 * s) {
            Text("✦ · 完成后你将获得 · ✦")
                .font(.system(size: beginnerFontSize(18, scale: s), weight: .black))
                .foregroundStyle(.white)
                .shadow(color: Color(red: 0.0, green: 0.10, blue: 0.28).opacity(0.36), radius: 4 * s, y: 2 * s)

            HStack(spacing: 5 * s) {
                beginnerRewardCard(title: "行动晶石\n+1", imageName: "97e8", systemName: nil, scale: s)
                beginnerRewardCard(title: "小人前进\n1 格", imageName: "d04b", systemName: nil, scale: s)
                beginnerRewardCard(title: "点亮第一座\n小岛", imageName: "a612", systemName: nil, scale: s)
                beginnerRewardCard(title: "解锁\n专属路线", imageName: "0bf5", systemName: nil, scale: s)
            }
        }
        .padding(.horizontal, 10 * s)
        .padding(.top, 14 * s)
        .padding(.bottom, 16 * s)
        .frame(width: width - 44 * s)
        .background(
            RoundedRectangle(cornerRadius: 19 * s, style: .continuous)
                .fill(Color(red: 0.02, green: 0.22, blue: 0.42).opacity(0.50))
                .overlay(
                    RoundedRectangle(cornerRadius: 19 * s, style: .continuous)
                        .strokeBorder(Color(red: 0.60, green: 0.87, blue: 1.0).opacity(0.40), lineWidth: 1.2 * s)
                )
        )
    }

    @ViewBuilder
    private func beginnerRewardIcon(imageName: String?, systemName: String?, scale s: CGFloat) -> some View {
        if let imageName {
            Image(imageName)
                .resizable()
                .scaledToFit()
                .frame(
                    width: beginnerRewardIconWidth(imageName: imageName, scale: s),
                    height: beginnerRewardIconHeight(imageName: imageName, scale: s)
                )
        } else if let systemName {
            Image(systemName: systemName)
                .font(.system(size: 42 * s, weight: .black))
                .foregroundStyle(
                    LinearGradient(
                        colors: [
                            Color(red: 0.62, green: 0.96, blue: 1.0),
                            Color(red: 0.08, green: 0.45, blue: 1.0),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        }
    }

    private func beginnerRewardIconWidth(imageName: String, scale s: CGFloat) -> CGFloat {
        if imageName == "97e8" { return 46 * s }
        if imageName == "d04b" { return 64 * s }
        if imageName == "a612" { return 66 * s }
        return 58 * s
    }

    private func beginnerRewardIconHeight(imageName: String, scale s: CGFloat) -> CGFloat {
        if imageName == "97e8" { return 52 * s }
        if imageName == "d04b" { return 64 * s }
        if imageName == "a612" { return 62 * s }
        return 58 * s
    }

    private func beginnerRewardCard(title: String, imageName: String?, systemName: String?, scale s: CGFloat) -> some View {
        VStack(spacing: 8 * s) {
            beginnerRewardIcon(imageName: imageName, systemName: systemName, scale: s)
                .frame(height: 62 * s)

            Text(title)
                .font(.system(size: beginnerFontSize(14, scale: s), weight: .black))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .lineSpacing(2 * s)
                .minimumScaleFactor(0.72)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 103 * s)
        .background(
            RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                .fill(Color(red: 0.12, green: 0.37, blue: 0.61).opacity(0.64))
                .overlay(
                    RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
                )
        )
    }

    private func beginnerGoldButtonBackground(scale s: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 30 * s, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [
                        Color(red: 1.0, green: 0.88, blue: 0.34),
                        Color(red: 1.0, green: 0.70, blue: 0.16),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 30 * s, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.88), lineWidth: 2 * s)
            )
            .shadow(color: Color(red: 0.58, green: 0.30, blue: 0.02).opacity(0.40), radius: 10 * s, y: 5 * s)
    }

    private func beginnerExpeditionCompletionDialog(scale s: CGFloat, width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 28 * s, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.04, green: 0.11, blue: 0.20).opacity(0.94),
                                Color(red: 0.07, green: 0.18, blue: 0.31).opacity(0.92),
                                Color(red: 0.09, green: 0.24, blue: 0.37).opacity(0.90),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 28 * s, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        Color(red: 1.0, green: 0.86, blue: 0.45).opacity(0.96),
                                        Color.white.opacity(0.34),
                                        Color(red: 0.95, green: 0.62, blue: 0.22).opacity(0.82),
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.3 * s
                            )
                    )
                    .shadow(color: Color.black.opacity(0.42), radius: 22 * s, y: 12 * s)

                beginnerCompletionCrest(scale: s)
                    .offset(y: -18 * s)

                VStack(spacing: 0) {
                    Spacer().frame(height: 43 * s)

                    Text("新手远征完成！")
                        .font(.system(size: beginnerFontSize(45, scale: s), weight: .black))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [
                                    Color(red: 1.0, green: 0.96, blue: 0.64),
                                    Color(red: 1.0, green: 0.76, blue: 0.27),
                                    Color(red: 0.98, green: 0.55, blue: 0.16),
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .shadow(color: Color(red: 0.92, green: 0.55, blue: 0.14).opacity(0.50), radius: 6 * s, y: 2 * s)

                    Rectangle()
                        .fill(beginnerCompletionDividerGradient)
                        .frame(width: 190 * s, height: 1 * s)
                    .padding(.top, 8 * s)

                    HStack(spacing: 7 * s) {
                        beginnerCompletionRewardCard(title: "行动晶石\n+10", imageName: "97e8", scale: s)
                        beginnerCompletionRewardCard(title: "能量\n+1", imageName: "3c70", scale: s)
                        beginnerCompletionRewardCard(title: "新手宝箱\nx1", imageName: "6d1", scale: s)
                        beginnerCompletionRewardCard(title: "解锁远征之路", imageName: "0bf5", scale: s)
                    }
                    .padding(.top, 27 * s)
                    .padding(.horizontal, 17 * s)

                    Text("你已完成新手远征，真正的冒险现在开始。")
                        .font(.system(size: beginnerFontSize(19, scale: s), weight: .bold))
                        .foregroundStyle(Color.white.opacity(0.90))
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                        .padding(.top, 23 * s)

                    Button(action: generateDedicatedRouteAfterBeginnerExpedition) {
                        Text("是否生成专属路线？")
                            .font(.system(size: beginnerFontSize(27, scale: s), weight: .black))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)
                            .frame(width: 252 * s, height: 58 * s)
                            .background(beginnerCompletionPrimaryButtonBackground(scale: s))
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 21 * s)

                    Button(action: dismissBeginnerExpeditionCompletionDialog) {
                        Text("稍后查看")
                            .font(.system(size: beginnerFontSize(19, scale: s), weight: .black))
                            .foregroundStyle(Color(red: 0.64, green: 0.75, blue: 0.91))
                            .frame(height: 34 * s)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 8 * s)
                }
                .padding(.horizontal, 12 * s)
                .padding(.bottom, 25 * s)
            }
            .frame(width: width - 44 * s, height: 376 * s)
            .position(x: width / 2, y: height * 0.53)
        }
        .frame(width: width, height: height)
    }

    private var beginnerCompletionDividerGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color.clear,
                Color(red: 1.0, green: 0.82, blue: 0.38).opacity(0.86),
                Color.clear,
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    private func beginnerCompletionCrest(scale s: CGFloat) -> some View {
        ZStack {
            Diamond()
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 1.0, green: 0.92, blue: 0.48),
                            Color(red: 0.96, green: 0.57, blue: 0.12),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 42 * s, height: 42 * s)
                .shadow(color: Color(red: 1.0, green: 0.74, blue: 0.22).opacity(0.78), radius: 12 * s)

            Diamond()
                .stroke(Color.white.opacity(0.62), lineWidth: 1 * s)
                .frame(width: 28 * s, height: 28 * s)
        }
    }

    private func beginnerCompletionRewardCard(title: String, imageName: String, scale s: CGFloat) -> some View {
        VStack(spacing: 8 * s) {
            Image(imageName)
                .resizable()
                .scaledToFit()
                .frame(
                    width: beginnerCompletionRewardIconSize(imageName: imageName, scale: s),
                    height: beginnerCompletionRewardIconSize(imageName: imageName, scale: s)
                )
                .shadow(color: Color(red: 0.97, green: 0.76, blue: 0.28).opacity(imageName == "6d1" ? 0.36 : 0.0), radius: 8 * s)

            Text(title)
                .font(.system(size: beginnerFontSize(16, scale: s), weight: .black))
                .foregroundStyle(
                    LinearGradient(
                        colors: [
                            Color.white,
                            Color(red: 1.0, green: 0.83, blue: 0.44),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .multilineTextAlignment(.center)
                .lineSpacing(3 * s)
                .minimumScaleFactor(0.66)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 102 * s)
        .background(
            RoundedRectangle(cornerRadius: 9 * s, style: .continuous)
                .fill(Color(red: 0.05, green: 0.13, blue: 0.22).opacity(0.68))
                .overlay(
                    RoundedRectangle(cornerRadius: 9 * s, style: .continuous)
                        .strokeBorder(Color(red: 1.0, green: 0.82, blue: 0.46).opacity(0.76), lineWidth: 1 * s)
                )
        )
    }

    private func beginnerCompletionRewardIconSize(imageName: String, scale s: CGFloat) -> CGFloat {
        if imageName == "6d1" { return 50 * s }
        if imageName == "0bf5" { return 48 * s }
        return 46 * s
    }

    private func beginnerCompletionPrimaryButtonBackground(scale s: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 21 * s, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [
                        Color(red: 1.0, green: 0.90, blue: 0.38),
                        Color(red: 0.96, green: 0.57, blue: 0.12),
                        Color(red: 0.72, green: 0.36, blue: 0.07),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 21 * s, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.68), lineWidth: 1.5 * s)
            )
            .shadow(color: Color(red: 1.0, green: 0.66, blue: 0.15).opacity(0.58), radius: 12 * s, y: 4 * s)
    }


    private func goalStepPage(width: CGFloat, height: CGFloat, scale s: CGFloat, topInset: CGFloat, bottomInset: CGFloat) -> some View {
        ZStack(alignment: .top) {
            goalBackground(width: width, height: height)

            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Button(action: goBackToDirectionStep) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 26 * s, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 56 * s, height: 56 * s)
                            .background(
                                Circle()
                                    .fill(Color(red: 0.04, green: 0.24, blue: 0.52).opacity(0.52))
                                    .overlay(Circle().strokeBorder(Color.white.opacity(0.38), lineWidth: 1.2 * s))
                            )
                    }
                    .buttonStyle(.plain)

                    Spacer(minLength: 0)
                    goalStepPill(scale: s)
                }
                .padding(.horizontal, 19 * s)
                .padding(.top, max(topInset + 18 * s, 58 * s))

                goalTitleBlock(scale: s)
                    .padding(.horizontal, 22 * s)
                    .padding(.top, 24 * s)
            }
            .frame(width: width, height: height, alignment: .top)

            goalInputCard(scale: s, width: width)
                .offset(y: 312 * s)

            if case .clarifying(_, let question) = goalReadinessState {
                StarterGuideGoalClarificationView(
                    question: question,
                    scale: s,
                    isSubmitting: goalUnderstandingIsBusy,
                    onSelect: selectClarificationOption,
                    onCustomAnswer: submitCustomClarificationAnswer
                )
                .padding(.horizontal, 22 * s)
                .offset(y: 520 * s)
                .zIndex(4)
            } else {
                examplesSection(scale: s, width: width)
                    .offset(y: 532 * s)
                    .zIndex(3)

                periodCard(scale: s)
                    .padding(.horizontal, 22 * s)
                    .offset(y: 642 * s)
            }

            if !isGoalClarifying {
                VStack(spacing: 8 * s) {
                    if let failureMessage = goalUnderstandingFailureMessage {
                        Text(failureMessage)
                            .font(.system(size: 10 * s, weight: .semibold))
                            .foregroundStyle(Color.white.opacity(0.88))
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                            .padding(.horizontal, 22 * s)
                    }

                    goalNextButton(scale: s)
                        .padding(.horizontal, 22 * s)

                    goalSkipButton(scale: s)
                }
                .offset(y: goalUnderstandingFailureMessage == nil ? 756 * s : 740 * s)
                .zIndex(1)
            }
        }
        .frame(width: width, height: height)
        .ignoresSafeArea()
        .onChange(of: currentGoal) { _, _ in
            invalidateGoalUnderstandingAfterInputChange()
        }
        .onChange(of: selectedPeriod) { _, _ in
            invalidateGoalUnderstandingAfterInputChange()
        }
        .onChange(of: customPeriodDays) { _, _ in
            invalidateGoalUnderstandingAfterInputChange()
        }
    }

    private func goalBackground(width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            Image("f42e")
                .resizable()
                .scaledToFill()
                .frame(width: width, height: height)
                .clipped()

            LinearGradient(
                colors: [
                    Color(red: 0.02, green: 0.19, blue: 0.58).opacity(0.10),
                    Color.clear,
                    Color(red: 0.0, green: 0.08, blue: 0.27).opacity(0.86),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }

    private func goalStepPill(scale s: CGFloat) -> some View {
        HStack(spacing: 8 * s) {
            ZStack {
                Circle().fill(Color.white.opacity(0.88))
                Image(systemName: "safari.fill")
                    .font(.system(size: 13 * s, weight: .bold))
                    .foregroundStyle(Color(red: 0.42, green: 0.61, blue: 0.80))
            }
            .frame(width: 22 * s, height: 22 * s)

            Text("第 2 步 / 共 4 步")
                .font(.system(size: 15 * s, weight: .black))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 12 * s)
        .frame(height: 38 * s)
        .background(
            Capsule(style: .continuous)
                .fill(Color(red: 0.18, green: 0.44, blue: 0.74).opacity(0.58))
                .overlay(Capsule(style: .continuous).strokeBorder(Color.white.opacity(0.22), lineWidth: 1))
        )
    }

    private func goalTitleBlock(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 13 * s) {
            HStack(alignment: .top, spacing: 8 * s) {
                Text("写下当前目标")
                    .font(.system(size: 27 * s, weight: .black))
                    .foregroundStyle(.white)
                    .shadow(color: Color(red: 0.0, green: 0.15, blue: 0.34).opacity(0.30), radius: 4 * s, y: 2 * s)

                Text("✦")
                    .font(.system(size: 18 * s, weight: .bold))
                    .foregroundStyle(Color(red: 1.0, green: 0.95, blue: 0.60))
                    .offset(y: -6 * s)
            }

            Text("先说清你现在最想完成什么，\n系统才能为你生成远征路线")
                .font(.system(size: 13 * s, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.88))
                .lineSpacing(5 * s)
        }
    }

    private func goalInputCard(scale s: CGFloat, width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 10 * s) {
            HStack(spacing: 8 * s) {
                Image(systemName: "target")
                    .font(.system(size: 21 * s, weight: .black))
                    .foregroundStyle(Color(red: 0.04, green: 0.21, blue: 0.40))
                Text("当前目标")
                    .font(.system(size: 18 * s, weight: .black))
                    .foregroundStyle(Color(red: 0.04, green: 0.17, blue: 0.32))
            }

            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                    .fill(Color.white.opacity(0.97))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                            .strokeBorder(Color(red: 0.72, green: 0.78, blue: 0.86).opacity(0.75), lineWidth: 1)
                    )

                TextEditor(text: $currentGoal)
                    .font(.system(size: 13 * s, weight: .semibold))
                    .foregroundStyle(Color(red: 0.06, green: 0.12, blue: 0.22))
                    .scrollContentBackground(.hidden)
                    .padding(.horizontal, 10 * s)
                    .padding(.top, 6 * s)
                    .frame(height: 96 * s)

                if currentGoal.isEmpty {
                    Text("例如：30 天内打通产品闭环")
                        .font(.system(size: 13 * s, weight: .semibold))
                        .foregroundStyle(Color(red: 0.58, green: 0.61, blue: 0.66))
                        .padding(.leading, 15 * s)
                        .padding(.top, 15 * s)
                        .allowsHitTesting(false)
                }

                Text(currentGoal.isEmpty ? "0 / 100" : "\(min(currentGoal.count, 100)) / 100")
                    .font(.system(size: 11 * s, weight: .bold))
                    .foregroundStyle(Color(red: 0.55, green: 0.58, blue: 0.64))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(.trailing, 14 * s)
                    .padding(.bottom, 8 * s)
                    .allowsHitTesting(false)
            }
            .frame(height: 96 * s)

            HStack(spacing: 6 * s) {
                Text("✦")
                    .font(.system(size: 10 * s, weight: .black))
                Text("越具体越好，后续会帮你拆成可执行步骤")
                    .font(.system(size: 10 * s, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .foregroundStyle(Color(red: 0.19, green: 0.32, blue: 0.48).opacity(0.86))
        }
        .padding(.horizontal, 15 * s)
        .padding(.vertical, 10 * s)
        .frame(width: width - 44 * s)
        .background(frostedPanel(cornerRadius: 18 * s, scale: s))
    }

    private func examplesSection(scale s: CGFloat, width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 8 * s) {
            Text("试试这些示例")
                .font(.system(size: 11 * s, weight: .semibold))
                .foregroundStyle(.white.opacity(0.86))

            HStack(spacing: 8 * s) {
                exampleButton(title: "完成闭环\nMVP", value: "完成闭环 MVP", symbol: "paperplane.fill", tint: Color(red: 0.15, green: 0.46, blue: 0.96), scale: s)
                exampleButton(title: "有一笔\n副业收入", value: "有一笔副业收入", symbol: "cube.fill", tint: Color(red: 0.25, green: 0.78, blue: 0.42), scale: s)
                exampleButton(title: "减重\n5 公斤", value: "减重 5 公斤", symbol: "heart.fill", tint: Color(red: 1.0, green: 0.38, blue: 0.48), scale: s)
                exampleButton(title: "通过一门\n考试", value: "通过一门考试", symbol: "graduationcap.fill", tint: Color(red: 0.50, green: 0.31, blue: 0.88), scale: s)
            }
        }
        .frame(width: width - 44 * s, alignment: .leading)
    }

    private func exampleButton(title: String, value: String, symbol: String, tint: Color, scale s: CGFloat) -> some View {
        Button {
            currentGoal = value
        } label: {
            VStack(alignment: .leading, spacing: 4 * s) {
                ZStack {
                    Circle()
                        .fill(tint.opacity(0.16))
                    Circle()
                        .fill(LinearGradient(colors: [Color.white.opacity(0.74), tint.opacity(0.28)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .padding(2 * s)
                    Image(systemName: symbol)
                        .font(.system(size: 15 * s, weight: .black))
                        .foregroundStyle(tint)
                }
                .frame(width: 28 * s, height: 28 * s)

                Text(title)
                    .font(.system(size: 11 * s, weight: .black))
                    .foregroundStyle(Color(red: 0.04, green: 0.11, blue: 0.23))
                    .lineSpacing(1 * s)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .minimumScaleFactor(0.72)
                    .allowsTightening(true)
            }
            .padding(.horizontal, 6 * s)
            .padding(.vertical, 6 * s)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: 72 * s)
            .background(frostedPanel(cornerRadius: 12 * s, scale: s))
        }
        .buttonStyle(.plain)
    }

    private func goalNextButton(scale s: CGFloat) -> some View {
        Button(action: understandGoal) {
            HStack(spacing: 8 * s) {
                if goalUnderstandingIsBusy {
                    ProgressView()
                        .tint(.white)
                }

                Text(goalUnderstandingButtonTitle)
                    .font(.system(size: 17 * s, weight: .black))
            }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 46 * s)
                .background(
                    RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.20, green: 0.75, blue: 1.0),
                                    Color(red: 0.03, green: 0.38, blue: 0.98),
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.76), lineWidth: 1.6 * s)
                        )
                        .shadow(color: Color(red: 0.02, green: 0.30, blue: 0.82).opacity(0.44), radius: 14 * s, y: 5 * s)
                )
        }
        .buttonStyle(.plain)
        .disabled(!canGenerateRoute || goalUnderstandingIsBusy)
        .opacity(canGenerateRoute && !goalUnderstandingIsBusy ? 1 : 0.86)
    }

    private func goalSkipButton(scale s: CGFloat) -> some View {
        Button(action: skipGoalToBeginnerExpedition) {
            Text("先跳过，稍后再写")
                .font(.system(size: 13 * s, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.66))
                .frame(height: 28 * s)
        }
        .buttonStyle(.plain)
    }

    private func periodCard(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 9 * s) {
            HStack(spacing: 8 * s) {
                Image(systemName: "clock")
                    .font(.system(size: 18 * s, weight: .bold))
                    .foregroundStyle(Color(red: 0.04, green: 0.20, blue: 0.35))
                Text("预计周期")
                    .font(.system(size: 14 * s, weight: .black))
                    .foregroundStyle(Color(red: 0.04, green: 0.17, blue: 0.32))
                Text("选择一个时间范围，帮助系统更好规划路线")
                    .font(.system(size: 8 * s, weight: .semibold))
                    .foregroundStyle(Color(red: 0.35, green: 0.43, blue: 0.54).opacity(0.78))
                    .lineLimit(1)
                    .minimumScaleFactor(0.70)
            }

            HStack(spacing: 0) {
                ForEach(["7 天", "30 天", "90 天", "自定义"], id: \.self) { period in
                    periodButton(period, scale: s)
                }
            }
            .frame(height: 34 * s)
            .background(
                RoundedRectangle(cornerRadius: 11 * s, style: .continuous)
                    .fill(Color.white.opacity(0.44))
                    .overlay(
                        RoundedRectangle(cornerRadius: 11 * s, style: .continuous)
                            .strokeBorder(Color(red: 0.71, green: 0.78, blue: 0.86).opacity(0.62), lineWidth: 1)
                    )
            )

            if selectedPeriod == "自定义" {
                Stepper(value: $customPeriodDays, in: 1...365, step: 1) {
                    HStack(spacing: 6 * s) {
                        Text("自定义天数")
                            .font(.system(size: 10 * s, weight: .black))
                            .foregroundStyle(Color(red: 0.04, green: 0.17, blue: 0.32))
                        Spacer(minLength: 0)
                        TextField("85", text: customPeriodDaysTextBinding)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .font(.system(size: 13 * s, weight: .black))
                            .foregroundStyle(Color(red: 0.06, green: 0.40, blue: 0.78))
                            .frame(width: 56 * s)
                            .textFieldStyle(.plain)
                        Text("天")
                            .font(.system(size: 11 * s, weight: .black))
                            .foregroundStyle(Color(red: 0.06, green: 0.40, blue: 0.78).opacity(0.86))
                    }
                }
                .tint(Color(red: 0.06, green: 0.40, blue: 0.78))
                .onChange(of: customPeriodDays) { _, newValue in
                    customPeriodDaysText = "\(newValue)"
                }
                .padding(.horizontal, 10 * s)
                .frame(height: 30 * s)
                .background(
                    RoundedRectangle(cornerRadius: 10 * s, style: .continuous)
                        .fill(Color.white.opacity(0.48))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10 * s, style: .continuous)
                                .strokeBorder(Color(red: 0.71, green: 0.78, blue: 0.86).opacity(0.56), lineWidth: 1)
                        )
                )
            }
        }
        .padding(.horizontal, 14 * s)
        .padding(.vertical, 11 * s)
        .background(frostedPanel(cornerRadius: 18 * s, scale: s))
    }

    private func periodButton(_ period: String, scale s: CGFloat) -> some View {
        Button {
            selectedPeriod = period
            if period == "自定义", customPeriodDaysText.isEmpty {
                customPeriodDaysText = "\(customPeriodDays)"
            }
        } label: {
            HStack(spacing: 4 * s) {
                Text(period)
                    .font(.system(size: 12 * s, weight: .black))
                if selectedPeriod == period {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 16 * s, weight: .black))
                }
            }
            .foregroundStyle(selectedPeriod == period ? Color(red: 0.06, green: 0.40, blue: 0.78) : Color(red: 0.28, green: 0.34, blue: 0.44))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 10 * s, style: .continuous)
                    .fill(selectedPeriod == period ? Color.white.opacity(0.22) : Color.clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10 * s, style: .continuous)
                            .strokeBorder(selectedPeriod == period ? Color(red: 0.10, green: 0.45, blue: 0.80) : Color.clear, lineWidth: 1.3 * s)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private func frostedPanel(cornerRadius: CGFloat, scale s: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(Color(red: 0.91, green: 0.96, blue: 1.0).opacity(0.92))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.72), lineWidth: 1.2 * s)
            )
            .shadow(color: Color(red: 0.0, green: 0.26, blue: 0.62).opacity(0.34), radius: 10 * s, y: 4 * s)
    }

    private func background(width: CGFloat, height: CGFloat, scale s: CGFloat) -> some View {
        ZStack {
            Image("86b")
                .resizable()
                .scaledToFill()
                .frame(width: width, height: height)
                .scaleEffect(1.08)
                .offset(y: directionBackgroundImageYOffset(scale: s))
                .frame(width: width, height: height)
                .clipped()

            LinearGradient(
                colors: [
                    Color(red: 0.02, green: 0.20, blue: 0.62).opacity(0.06),
                    Color.clear,
                    Color(red: 0.0, green: 0.10, blue: 0.30).opacity(0.38),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }

    private func directionBackgroundImageYOffset(scale s: CGFloat) -> CGFloat {
        92 * s
    }

    private var directionSkyColor: Color {
        Color(red: 0.02, green: 0.36, blue: 0.82)
    }

    private func stepPill(scale s: CGFloat) -> some View {
        HStack(spacing: 8 * s) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.86))
                Image(systemName: "safari.fill")
                    .font(.system(size: 13 * s, weight: .bold))
                    .foregroundStyle(Color(red: 0.38, green: 0.62, blue: 0.84))
            }
            .frame(width: 22 * s, height: 22 * s)

            Text("步骤  1 / 3")
                .font(.system(size: 13 * s, weight: .black))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 11 * s)
        .frame(height: 38 * s)
        .background(
            Capsule(style: .continuous)
                .fill(Color(red: 0.18, green: 0.46, blue: 0.78).opacity(0.54))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(Color.white.opacity(0.22), lineWidth: 1)
                )
        )
    }

    private func titleBlock(scale s: CGFloat) -> some View {
        VStack(alignment: .center, spacing: 10 * s) {
            HStack(alignment: .top, spacing: 7 * s) {
                Text("选择远征方向")
                    .font(.system(size: directionTitleSize(scale: s), weight: .black))
                    .foregroundStyle(.white)
                    .shadow(color: Color(red: 0.0, green: 0.14, blue: 0.34).opacity(0.28), radius: 4 * s, y: 2 * s)

                Text("✦")
                    .font(.system(size: 16 * s, weight: .bold))
                    .foregroundStyle(Color(red: 1.0, green: 0.95, blue: 0.58))
                    .offset(y: -6 * s)
            }

            Text("先确定你现在最想攻克的方向，\n系统会为你生成专属行动路线")
                .font(.system(size: 13 * s, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.86))
                .lineSpacing(7 * s)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    private func directionTitleSize(scale s: CGFloat) -> CGFloat {
        25 * s
    }

    private func expeditionConstellation(scale s: CGFloat, width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            dashedRoute(scale: s)

            floatingBubble(symbol: "book.fill", tint: Color(red: 0.93, green: 0.80, blue: 0.45), scale: s)
                .position(x: width * 0.31, y: height * 0.292)
            floatingBubble(symbol: "dollarsign.circle.fill", tint: Color(red: 0.99, green: 0.72, blue: 0.16), scale: s)
                .position(x: width * 0.69, y: height * 0.291)
            floatingBubble(symbol: "heart.fill", tint: Color(red: 1.0, green: 0.39, blue: 0.55), scale: s)
                .position(x: width * 0.18, y: height * 0.402)
            floatingBubble(symbol: "figure.run", tint: Color(red: 0.21, green: 0.76, blue: 0.67), scale: s)
                .position(x: width * 0.86, y: height * 0.414)
            floatingBubble(symbol: "briefcase.fill", tint: Color(red: 0.22, green: 0.65, blue: 0.95), scale: s)
                .position(x: width * 0.43, y: height * 0.504)
        }
        .frame(width: width, height: height)
        .allowsHitTesting(false)
    }

    private func dashedRoute(scale s: CGFloat) -> some View {
        Color.clear
            .frame(width: 393 * s, height: 430 * s)
            .offset(y: 228 * s)
    }

    private func lowerRouteArc(scale s: CGFloat) -> some View {
        Color.clear
            .frame(width: 322 * s, height: 112 * s)
    }

    private func floatingBubble(symbol: String, tint: Color, scale s: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.white.opacity(0.96),
                            tint.opacity(0.38),
                            Color(red: 0.36, green: 0.92, blue: 1.0).opacity(0.30),
                        ],
                        center: .topLeading,
                        startRadius: 2 * s,
                        endRadius: 35 * s
                    )
                )
                .overlay(Circle().strokeBorder(Color.white.opacity(0.70), lineWidth: 1.2 * s))
                .shadow(color: Color(red: 0.44, green: 0.92, blue: 1.0).opacity(0.58), radius: 10 * s)

            Image(systemName: symbol)
                .font(.system(size: 25 * s, weight: .black))
                .foregroundStyle(tint)
                .shadow(color: .white.opacity(0.82), radius: 2 * s)
        }
        .frame(width: 54 * s, height: 54 * s)
    }

    private func directionGrid(scale s: CGFloat) -> some View {
        LazyVGrid(
            columns: [
                GridItem(.flexible(), spacing: 10 * s),
                GridItem(.flexible(), spacing: 10 * s),
            ],
            spacing: 10 * s
        ) {
            ForEach(directions) { direction in
                directionButton(
                    direction,
                    scale: s,
                    isSelected: direction.id == selectedDirectionID
                )
            }
        }
    }

    private func directionButton(_ direction: StarterGuideDirection, scale s: CGFloat, isSelected: Bool) -> some View {
        Button {
            selectedDirectionID = direction.id
        } label: {
            HStack(spacing: 12 * s) {
                directionIcon(direction, scale: s)

                Text(direction.title)
                    .font(.system(size: directionOptionTitleSize(scale: s), weight: .black))
                    .foregroundStyle(Color(red: 0.04, green: 0.11, blue: 0.24))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                    .allowsTightening(true)
                    .layoutPriority(1)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10 * s)
            .frame(height: 58 * s)
            .background(directionCardBackground(scale: s, isSelected: isSelected))
            .overlay(alignment: .bottomTrailing) {
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 14 * s, weight: .black))
                        .foregroundStyle(.white)
                        .frame(width: 26 * s, height: 26 * s)
                        .background(Circle().fill(Color(red: 0.18, green: 0.61, blue: 0.95)))
                        .shadow(color: Color(red: 0.15, green: 0.62, blue: 1.0).opacity(0.42), radius: 4 * s)
                        .padding(.trailing, 8 * s)
                        .padding(.bottom, 8 * s)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func directionIcon(_ direction: StarterGuideDirection, scale s: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(direction.tint.opacity(0.17))
            Circle()
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.72), direction.tint.opacity(0.28)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .padding(2 * s)
            Image(systemName: direction.symbol)
                .font(.system(size: 25 * s, weight: .black))
                .foregroundStyle(direction.tint)
                .shadow(color: .white.opacity(0.82), radius: 1.5 * s)
        }
        .frame(width: 42 * s, height: 42 * s)
    }

    private func directionOptionTitleSize(scale s: CGFloat) -> CGFloat {
        12 * s
    }

    private func directionControlsYOffset(scale s: CGFloat) -> CGFloat {
        14 * s
    }

    private func directionCardBackground(scale s: CGFloat, isSelected: Bool) -> some View {
        RoundedRectangle(cornerRadius: 18 * s, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [
                        Color.white.opacity(isSelected ? 0.93 : 0.86),
                        Color(red: 0.84, green: 0.92, blue: 0.98).opacity(isSelected ? 0.92 : 0.82),
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18 * s, style: .continuous)
                    .strokeBorder(
                        isSelected ? Color(red: 0.48, green: 0.86, blue: 1.0) : Color.white.opacity(0.70),
                        lineWidth: isSelected ? 2 * s : 1 * s
                    )
            )
            .shadow(color: isSelected ? Color(red: 0.22, green: 0.74, blue: 1.0).opacity(0.65) : Color.black.opacity(0.22), radius: isSelected ? 8 * s : 4 * s, y: 2 * s)
    }

    private func hintLine(scale s: CGFloat) -> some View {
        HStack(spacing: 6 * s) {
            Image(systemName: "info.circle")
                .font(.system(size: 12 * s, weight: .semibold))
            Text("选好方向后，下一步将写下你当前最想完成的目标")
                .font(.system(size: 12 * s, weight: .semibold))
        }
        .foregroundStyle(Color.white.opacity(0.62))
        .frame(maxWidth: .infinity)
    }

    private func nextButtonBackground(scale s: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 17 * s, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [
                        Color(red: 0.21, green: 0.80, blue: 1.0),
                        Color(red: 0.06, green: 0.45, blue: 0.96),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 17 * s, style: .continuous)
                    .strokeBorder(Color.clear, lineWidth: 0)
            )
            .shadow(color: Color(red: 0.1, green: 0.63, blue: 1.0).opacity(0.70), radius: 12 * s)
    }
}

private struct SlowBeginnerExpeditionConfettiOverlay: View {
    let width: CGFloat
    let height: CGFloat
    let scale: CGFloat

    @State private var falling = false

    private let colors: [Color] = [
        Color(red: 1.0, green: 0.83, blue: 0.25),
        Color(red: 0.25, green: 0.76, blue: 1.0),
        Color(red: 0.38, green: 0.94, blue: 0.62),
        Color(red: 1.0, green: 0.46, blue: 0.56),
        Color.white.opacity(0.96),
    ]

    var body: some View {
        ZStack {
            ForEach(0..<38, id: \.self) { index in
                RoundedRectangle(cornerRadius: 1.4 * scale, style: .continuous)
                    .fill(colors[index % colors.count])
                    .frame(
                        width: CGFloat(4 + (index % 4) * 2) * scale,
                        height: CGFloat(9 + (index % 5) * 2) * scale
                    )
                    .rotationEffect(.degrees(falling ? Double((index * 31) % 360) : Double((index * 11) % 160)))
                    .position(
                        x: width * (0.10 + CGFloat((index * 29) % 81) / 100),
                        y: falling
                            ? height * (0.22 + CGFloat((index * 19) % 68) / 100)
                            : height * (-0.10 - CGFloat(index % 10) / 100)
                    )
                    .opacity(falling ? 0.08 : 1)
                    .animation(
                        .easeOut(duration: 7.2 + Double(index % 6) * 0.36)
                            .delay(Double(index % 10) * 0.16),
                        value: falling
                    )
            }
        }
        .frame(width: width, height: height)
        .allowsHitTesting(false)
        .onAppear {
            falling = false
            DispatchQueue.main.async {
                falling = true
            }
        }
    }
}
