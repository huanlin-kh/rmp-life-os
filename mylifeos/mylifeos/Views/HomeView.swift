//
//  HomeView.swift
//  mylifeos
//

import SwiftUI
import UIKit

struct HomeView: View {
    @Environment(\.applicationIntent) private var applicationIntent
    private enum WorldPresentation: Identifiable, Equatable {
        case overview
        case secondary(MainTab)

        var id: String {
            switch self {
            case .overview:
                return "overview"
            case .secondary(let page):
                return "secondary-\(page.rawValue)"
            }
        }
    }

    private enum HomeModalPresentation: Identifiable, Equatable {
        case secondary(MainTab)
        case world(WorldPresentation)

        var id: String {
            switch self {
            case .secondary(let page):
                return "secondary-\(page.rawValue)"
            case .world(let presentation):
                return "world-\(presentation.id)"
            }
        }
    }

    @Environment(\.scenePhase) private var scenePhase
    @State private var rootPageIdentity: MainTab = .action
    @State private var presentedSecondaryPage: MainTab?
    @State private var worldPresentation: WorldPresentation?
    @State private var honorRoute: HonorReviewPageContent.Route = .home
    @State private var suppressBlueprintGlobalChrome = false
    @State private var showingStarterGuide: Bool
    @State private var starterGuideInitialStep = 0
    @State private var beginnerExpeditionFocusActive = false
    @State private var beginnerExpeditionFocusPresented = false
    @State private var showExpeditionRoadWelcomeDialog = false
    @State private var starterGuidePositionEntryID: UUID?
    @State private var startingPointTurn: StartingPointTurn?
    @State private var startingPointAnswers: [StartingPointAnswer] = []
    @State private var isStartingPointLoading = false
    @State private var startingPointErrorText = ""
    @State private var pendingInsightInitialEntry: InsightInitialEntry?
    @State private var consumedProblemSubmissionID: UUID?

    init() {
        _showingStarterGuide = State(initialValue: ApplicationCompositionRoot.shouldPresentStarterGuideOnLaunch())
    }

    @ViewBuilder
    var body: some View {
        if showingStarterGuide {
            ZStack {
                StarterGuidePage(
                    initialStep: starterGuideInitialStep,
                    onRouteGenerated: completeStarterGuideRouteGeneration,
                    onBeginnerExpedition: enterBeginnerExpeditionHome,
                    onBeginnerExpeditionDeferredRoute: deferBeginnerExpeditionRouteGeneration
                )
                .opacity(beginnerExpeditionFocusPresented ? 0 : 1)
                .allowsHitTesting(!beginnerExpeditionFocusActive || !beginnerExpeditionFocusPresented)
                .zIndex(1)

                if beginnerExpeditionFocusActive {
                    homeShell
                        .opacity(beginnerExpeditionFocusPresented ? 1 : 0)
                        .allowsHitTesting(beginnerExpeditionFocusPresented)
                        .zIndex(2)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .starterGuideBeginnerExpeditionFocusPresented)) { _ in
                beginnerExpeditionFocusPresented = true
            }
            .onReceive(NotificationCenter.default.publisher(for: .starterGuideBeginnerExpeditionRewardRequested)) { _ in
                beginnerExpeditionFocusActive = false
                beginnerExpeditionFocusPresented = false
            }
        } else {
            ZStack {
                homeShell

                if showExpeditionRoadWelcomeDialog || applicationIntent.lifecycleViewState.pendingExpeditionRoadWelcome {
                    GeometryReader { proxy in
                        expeditionRoadWelcomeDialog(width: proxy.size.width, height: proxy.size.height)
                    }
                    .ignoresSafeArea()
                    .transition(.opacity.combined(with: .scale(scale: 0.97)))
                    .zIndex(80)
                }

                if startingPointTurn != nil || isStartingPointLoading {
                    GeometryReader { proxy in
                        startingPointQuestionDialog(width: proxy.size.width, height: proxy.size.height)
                    }
                    .ignoresSafeArea()
                    .transition(.opacity.combined(with: .scale(scale: 0.97)))
                    .zIndex(95)
                }
            }
            .onAppear {
                consumePendingStarterGuidePositionEntryIfNeeded()
            }
        }
    }

    private var homeShell: some View {
        homeRoutingLayerC
            .fullScreenCover(item: activeHomeModalPresentation) { presentation in
                switch presentation {
                case .secondary(let page):
                    worldSecondaryPageShell(for: page)
                case .world(let worldPresentation):
                    worldPresentationContent(for: worldPresentation)
                }
            }
    }

    private var activeHomeModalPresentation: Binding<HomeModalPresentation?> {
        Binding(
            get: {
                if let worldPresentation {
                    return .world(worldPresentation)
                }
                if let presentedSecondaryPage {
                    return .secondary(presentedSecondaryPage)
                }
                return nil
            },
            set: { newValue in
                switch newValue {
                case .secondary(let page):
                    worldPresentation = nil
                    presentedSecondaryPage = page
                case .world(let presentation):
                    presentedSecondaryPage = nil
                    worldPresentation = presentation
                case .none:
                    presentedSecondaryPage = nil
                    worldPresentation = nil
                }
            }
        )
    }

    private var homeBaseLayer: some View {
        actionRootPage
            .alert(
                applicationIntent.lifecycleViewState.promotionGuidanceTitle,
                isPresented: Binding(
                    get: { applicationIntent.lifecycleViewState.promotionGuidancePresented },
                    set: { newValue in
                        if !newValue { Task { _ = await applicationIntent.dismissPromotionGuidance() } }
                    }
                )
            ) {
                Button("我知道了", role: .cancel) {
                    Task { _ = await applicationIntent.dismissPromotionGuidance() }
                }
            } message: {
                Text(applicationIntent.lifecycleViewState.promotionGuidanceMessage)
            }
    }

    private var homeRoutingLayerA: some View {
        homeBaseLayer
            .onReceive(NotificationCenter.default.publisher(for: .insightRequestOpenActionFocus)) { note in
                let payload = (note.object as? [String: Any]) ?? [:]
                let forceAbyss = payload["forceAbyss"] as? Bool ?? false
                presentedSecondaryPage = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    var forwarded = payload
                    forwarded["forceAbyss"] = forceAbyss
                    NotificationCenter.default.post(name: .insightRequestAutoStartActionFocus, object: forwarded)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .actionRequestOpenInsightAdjustSOP)) { note in
                let payload = (note.object as? [String: Any]) ?? [:]
                let monsterId = (payload["monsterId"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                guard !monsterId.isEmpty else { return }
                presentedSecondaryPage = .insight
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    NotificationCenter.default.post(
                        name: .actionRequestOpenInsightAdjustSOP,
                        object: ["monsterId": monsterId]
                    )
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .insightRequestOpenActionCovenant)) { note in
                presentedSecondaryPage = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    NotificationCenter.default.post(name: .insightShowActionCovenant, object: note.object)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .insightAppendCognitionSOPTasks)) { note in
                guard let payload = note.object as? [String: Any] else { return }
                presentedSecondaryPage = nil
                let title = (payload["title"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "认知拆解"
                let steps = (payload["steps"] as? [String]) ?? []
                let insight = (payload["insight"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let monsterId = (payload["monsterId"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
                Task {
                    _ = await applicationIntent.appendCognitionSOPTasks(
                        title: title, steps: steps, insight: insight, monsterId: monsterId
                    )
                }
            }
    }

    private var homeRoutingLayerB: some View {
        homeRoutingLayerA
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    Task { _ = await applicationIntent.applyHighRankIdleDecay() }
                    TelemetryTracker.shared.trackAppOpened(openSource: "scene_active")
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .blueprintRequestOpenExpeditionMainTask)) { note in
                presentedSecondaryPage = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    NotificationCenter.default.post(name: .insightRequestAutoStartActionFocus, object: note.object)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .blueprintResumeTerritoryDetailAfterActionFocus)) { note in
                let raw = ((note.object as? [String: Any])?["sourceRaw"] as? String)?
                    .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                guard !raw.isEmpty else { return }
                Task {
                    if await applicationIntent.persistPendingBlueprintResumeSource(raw) {
                        openSecondaryPage(.blueprint, source: "blueprint_resume")
                    }
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .blueprintRequestOpenCognitionStagnation)) { note in
                openSecondaryPage(.insight, source: "blueprint_stagnation")
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    NotificationCenter.default.post(name: .insightRequestBlueprintStagnationContinue, object: note.object)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .insightRequestOpenGoalBlueprintMap)) { note in
                guard let payload = note.object as? [String: Any] else { return }
                Task {
                    if await applicationIntent.persistGoalBlueprintOpen(payload) {
                        openSecondaryPage(.blueprint, source: "insight_goal_blueprint")
                    }
                }
            }
    }

    private var homeRoutingLayerC: some View {
        homeRoutingLayerB
            .onAppear {
                Task { _ = await applicationIntent.applyHighRankIdleDecay() }
                trackPageViewed(.action, source: "home_on_appear")
            }
            .onReceive(NotificationCenter.default.publisher(for: .navigateToHonorRankDetail)) { _ in
                honorRoute = .rankDetail
                openSecondaryPage(.honor, source: "rank_detail")
            }
            .onReceive(NotificationCenter.default.publisher(for: .honorRequestOpenCognitionCards)) { _ in
                openSecondaryPage(.insight, source: "honor_cognition_cards")
            }
            .onReceive(NotificationCenter.default.publisher(for: .honorRequestContinueTomorrowChallenge)) { _ in
                presentedSecondaryPage = nil
            }
            .onReceive(NotificationCenter.default.publisher(for: .baseRequestSelectMainTab)) { note in
                guard let raw = note.object as? Int, let tab = MainTab(rawValue: raw) else { return }
                openSecondaryPage(tab, source: "legacy_base_request")
            }
            .onReceive(NotificationCenter.default.publisher(for: .baseRequestOpenHonorRoute)) { note in
                if let route = note.object as? HonorReviewPageContent.Route {
                    honorRoute = route
                } else {
                    honorRoute = .home
                }
                openSecondaryPage(.honor, source: "base_honor_route")
            }
            .onReceive(NotificationCenter.default.publisher(for: .actionRequestOpenMyWorldOverview)) { _ in
                openWorldOverview(source: "notification")
            }
    }

    private func openSecondaryPage(_ page: MainTab, source: String) {
        guard page != .action else {
            presentedSecondaryPage = nil
            trackPageViewed(.action, source: source)
            return
        }
        if page == .honor, presentedSecondaryPage != .honor {
            honorRoute = .home
            NotificationCenter.default.post(name: .insightSuppressTabBackground, object: false)
        }
        presentedSecondaryPage = page
        trackPageViewed(page, source: source)
    }

    private func openWorldOverview(source: String) {
        presentedSecondaryPage = nil
        worldPresentation = .overview
        trackPageViewed(.action, source: source)
    }

    private func trackPageViewed(_ page: MainTab, source: String) {
        switch page {
        case .insight:
            TelemetryTracker.shared.track(
                "cognition_page_viewed",
                properties: ["page_source": source]
            )
        case .action:
            TelemetryTracker.shared.track(
                "action_page_viewed",
                properties: ["page_source": source]
            )
        case .honor:
            TelemetryTracker.shared.track(
                "victory_page_viewed",
                properties: ["page_source": source]
            )
        default:
            break
        }
    }

    private var actionRootPage: some View {
        GamePageContainer(
            fullBackgroundName: MainTab.action.fullScreenBackgroundAssetName,
            selectedTab: $rootPageIdentity
        ) {
            ActionPageContent(
                initialApplicationState: applicationIntent.actionViewState,
                onOpenRankDetail: {
                    honorRoute = .rankDetail
                    openSecondaryPage(.honor, source: "action_rank_detail")
                },
                onOpenDailyReview: {
                    honorRoute = .dailyChestReport
                    openSecondaryPage(.honor, source: "action_daily_review")
                },
                onSelectTab: { page in
                    openSecondaryPage(page, source: "action_page")
                },
                onOpenWorldOverview: {
                    openWorldOverview(source: "action_page")
                },
                onSubmitProblem: { submission in
                    pendingInsightInitialEntry = .text(id: submission.id, text: submission.text)
                    openSecondaryPage(.insight, source: "problem_solver_home")
                },
                onStartProblemVoice: {
                    pendingInsightInitialEntry = .voice(id: UUID())
                    openSecondaryPage(.insight, source: "problem_solver_home_voice")
                },
                consumedProblemSubmissionID: consumedProblemSubmissionID
            )
        }
    }

    @ViewBuilder
    private func worldPresentationContent(for presentation: WorldPresentation) -> some View {
        switch presentation {
        case .overview:
            MyWorldOverviewPage(
                onBack: dismissWorldPresentationToHome,
                onOpenSecondaryPage: { tab in
                    presentedSecondaryPage = nil
                    worldPresentation = .secondary(tab)
                },
                onOpenBackpack: {
                    presentedSecondaryPage = nil
                    worldPresentation = .secondary(.base)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        NotificationCenter.default.post(name: .baseRequestOpenBackpack, object: nil)
                    }
                },
                onStartAction: dismissWorldPresentationToHome,
                onOpenShop: {
                    presentedSecondaryPage = nil
                    worldPresentation = .secondary(.base)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        NotificationCenter.default.post(name: .baseRequestOpenSeaBreezeShop, object: nil)
                    }
                }
            )
        case .secondary(let page):
            worldSecondaryPageShell(for: page)
        }
    }

    @ViewBuilder
    private func secondaryPage(for page: MainTab) -> some View {
        switch page {
        case .blueprint:
            blueprintSecondaryPage
        case .insight:
            insightSecondaryPage
        case .honor:
            honorSecondaryPage
        case .base:
            baseSecondaryPage
        case .alliance:
            allianceSecondaryPage
        case .action:
            actionRootPage
        }
    }

    private func shouldShowWorldSecondaryBackButton(for page: MainTab) -> Bool {
        switch page {
        case .blueprint, .insight, .honor, .base:
            return true
        default:
            return false
        }
    }

    @ViewBuilder
    private func worldSecondaryPageShell(for page: MainTab) -> some View {
        ZStack(alignment: .topLeading) {
            secondaryPage(for: page)

            if shouldShowWorldSecondaryBackButton(for: page) {
                worldSecondaryBackButton
                    .padding(.top, AppSafeAreaInset.keyWindowTop() + 12)
                    .padding(.leading, 16)
                    .zIndex(10_000)
            }
        }
    }

    private var worldSecondaryBackButton: some View {
        Button(action: returnToMyWorldOverview) {
            Image(systemName: "chevron.left")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(Circle().fill(Color.black.opacity(0.30)))
                .shadow(color: .black.opacity(0.16), radius: 8, y: 3)
        }
        .buttonStyle(.plain)
        .contentShape(Circle())
        .accessibilityLabel("返回我的世界")
    }

    private func returnToMyWorldOverview() {
        // Clear any leftover direct secondary cover (e.g. blueprint opened from home),
        // otherwise dismissing My World later re-shows that page instead of home.
        presentedSecondaryPage = nil
        worldPresentation = .overview
    }

    private func dismissWorldPresentationToHome() {
        presentedSecondaryPage = nil
        worldPresentation = nil
    }

    private func secondaryPageBinding(_ page: MainTab) -> Binding<MainTab> {
        Binding(
            get: { presentedSecondaryPage ?? page },
            set: { newPage in
                openSecondaryPage(newPage, source: "secondary_page_binding")
            }
        )
    }

    private var blueprintSecondaryPage: some View {
        GamePageContainer(
            fullBackgroundName: MainTab.blueprint.fullScreenBackgroundAssetName,
            selectedTab: secondaryPageBinding(.blueprint),
            forceHideGlobalChrome: suppressBlueprintGlobalChrome
        ) {
            BlueprintPageOverlayContent(
                selectedTab: secondaryPageBinding(.blueprint),
                starterGuidePositionEntryID: starterGuidePositionEntryID,
                onStarterGuidePositionEntryConsumed: { starterGuidePositionEntryID = nil },
                onPlanningFlowVisibilityChanged: { hidden in
                    suppressBlueprintGlobalChrome = hidden
                }
            )
        }
    }

    private var insightSecondaryPage: some View {
        GamePageContainer(
            fullBackgroundName: MainTab.insight.fullScreenBackgroundAssetName,
            selectedTab: secondaryPageBinding(.insight)
        ) {
            InsightPageContent(
                initialEntry: $pendingInsightInitialEntry,
                consumedProblemSubmissionID: $consumedProblemSubmissionID
            )
        }
    }

    private var honorSecondaryPage: some View {
        GamePageContainer(
            fullBackgroundName: MainTab.honor.fullScreenBackgroundAssetName,
            selectedTab: secondaryPageBinding(.honor)
        ) {
            HonorReviewPageContent(route: $honorRoute)
        }
    }

    private var allianceSecondaryPage: some View {
        GamePageContainer(
            fullBackgroundName: MainTab.alliance.fullScreenBackgroundAssetName,
            selectedTab: secondaryPageBinding(.alliance)
        ) {
            AlliancePageContent()
        }
    }

    private var baseSecondaryPage: some View {
        GamePageContainer(
            fullBackgroundName: MainTab.base.fullScreenBackgroundAssetName,
            selectedTab: secondaryPageBinding(.base)
        ) {
            BasePageContent(
                onSelectTab: { page in
                    openSecondaryPage(page, source: "base_page")
                },
                onOpenHonorRoute: { route in
                    honorRoute = route
                    openSecondaryPage(.honor, source: "base_honor_route")
                }
            )
        }
    }

    private func enterBeginnerExpeditionHome() {
        Task {
            guard let beginnerTask = await applicationIntent.prepareBeginnerExpedition() else { return }
            beginnerExpeditionFocusActive = true
            beginnerExpeditionFocusPresented = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                NotificationCenter.default.post(
                    name: .insightRequestAutoStartActionFocus,
                    object: [
                        "taskId": beginnerTask.id,
                        "stepTitle": beginnerTask.name,
                        "stepMinutes": beginnerTask.estimatedMinutes,
                        "source": "beginner_expedition",
                        "forceAbyss": true,
                    ] as [String: Any]
                )
            }
        }
    }

    private func completeStarterGuideRouteGeneration() {
        Task { _ = await applicationIntent.updateLifecycleFlag(.pendingExpeditionRoadWelcome, value: false) }
        showExpeditionRoadWelcomeDialog = false
        Task {
            _ = await applicationIntent.updateLifecycleFlag(.pendingStarterGuidePositionEntry, value: false)
            _ = await applicationIntent.updateLifecycleFlag(.starterGuideSeen, value: true)
        }
        starterGuideInitialStep = 0
        beginnerExpeditionFocusActive = false
        beginnerExpeditionFocusPresented = false

        withAnimation(.spring(response: 0.46, dampingFraction: 0.84)) {
            showingStarterGuide = false
        }
        startStarterGuideStartingPointAI()
    }

    private func consumePendingStarterGuidePositionEntryIfNeeded() {
        guard applicationIntent.lifecycleViewState.pendingStarterGuidePositionEntry else { return }
        Task {
            guard await applicationIntent.updateLifecycleFlag(.pendingStarterGuidePositionEntry, value: false) else { return }
            startStarterGuideStartingPointAI()
        }
    }

    private func startStarterGuideStartingPointAI() {
        guard let context = applicationIntent.startingPointContext() else {
            starterGuidePositionEntryID = UUID()
            openSecondaryPage(.blueprint, source: "starter_guide_position_entry")
            return
        }
        let (decomposition, goal, completionTime) = context

        startingPointAnswers = []
        startingPointTurn = nil
        startingPointErrorText = ""
        isStartingPointLoading = true

        Task {
            do {
                let turn = try await applicationIntent.startPositioning(
                    decomposition: decomposition,
                    goal: goal,
                    completionTime: completionTime,
                    answers: startingPointAnswers,
                    source: "HomeView.startStarterGuideStartingPointAI"
                )
                await MainActor.run {
                    isStartingPointLoading = false
                    if let position = turn.currentPosition {
                        finishStartingPointPositioning(position)
                    } else {
                        startingPointTurn = turn
                    }
                }
            } catch {
                await MainActor.run {
                    isStartingPointLoading = false
                    startingPointErrorText = applicationIntent.safeErrorMessage(for: error)
                    startingPointTurn = applicationIntent.localStartingPointFallback(
                        decomposition: decomposition,
                        answers: startingPointAnswers
                    )
                }
            }
        }
    }

    private func answerStartingPointQuestion(_ option: StartingPointOption) {
        guard !isStartingPointLoading else { return }
        guard let context = applicationIntent.startingPointContext() else { return }
        let (decomposition, goal, completionTime) = context

        startingPointAnswers.append(StartingPointAnswer(title: option.title, evidence: option.evidence))
        startingPointErrorText = ""
        isStartingPointLoading = true

        Task {
            do {
                let turn = try await applicationIntent.startPositioning(
                    decomposition: decomposition,
                    goal: goal,
                    completionTime: completionTime,
                    answers: startingPointAnswers,
                    source: "HomeView.submitStartingPointAnswer"
                )
                await MainActor.run {
                    isStartingPointLoading = false
                    if let position = turn.currentPosition {
                        finishStartingPointPositioning(position)
                    } else {
                        startingPointTurn = turn
                    }
                }
            } catch {
                await MainActor.run {
                    isStartingPointLoading = false
                    startingPointErrorText = applicationIntent.safeErrorMessage(for: error)
                    startingPointTurn = applicationIntent.localStartingPointFallback(
                        decomposition: decomposition,
                        answers: startingPointAnswers
                    )
                }
            }
        }
    }

    private func finishStartingPointPositioning(_ position: StartingPointCurrentPosition) {
        Task {
            guard await applicationIntent.commitStartingPointPosition(position) else {
                startingPointErrorText = ApplicationIntentFailure.operationFailed.userMessage
                return
            }
            startingPointTurn = nil
            startingPointAnswers = []
            startingPointErrorText = ""
            isStartingPointLoading = false
            starterGuidePositionEntryID = UUID()
            openSecondaryPage(.blueprint, source: "starter_guide_position_entry_ai_located")
        }
    }

    private func deferBeginnerExpeditionRouteGeneration() {
        Task {
            _ = await applicationIntent.updateLifecycleFlag(.pendingExpeditionRoadWelcome, value: true)
            _ = await applicationIntent.updateLifecycleFlag(.starterGuideSeen, value: true)
        }
        showingStarterGuide = false
        beginnerExpeditionFocusActive = false
        beginnerExpeditionFocusPresented = false

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
            withAnimation(.spring(response: 0.46, dampingFraction: 0.82)) {
                showExpeditionRoadWelcomeDialog = true
            }
        }
    }

    private func startingPointQuestionDialog(width: CGFloat, height: CGFloat) -> some View {
        let s = min(width / 393, height / 852)

        return ZStack {
            Color(red: 0.00, green: 0.04, blue: 0.10)
                .opacity(0.56)
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 14 * s) {
                HStack(spacing: 10 * s) {
                    ZStack {
                        Circle()
                            .fill(Color(red: 0.12, green: 0.50, blue: 0.94).opacity(0.14))
                        Image(systemName: "location.north.line.fill")
                            .font(.system(size: 19 * s, weight: .black))
                            .foregroundStyle(Color(red: 0.08, green: 0.42, blue: 0.78))
                    }
                    .frame(width: 38 * s, height: 38 * s)

                    VStack(alignment: .leading, spacing: 3 * s) {
                        Text("起点定位 AI")
                            .font(.system(size: 19 * s, weight: .black))
                            .foregroundStyle(Color(red: 0.05, green: 0.15, blue: 0.25))
                        Text("一次只问一个问题，像 GPS 一样缩小范围")
                            .font(.system(size: 11 * s, weight: .bold))
                            .foregroundStyle(Color(red: 0.23, green: 0.48, blue: 0.68))
                    }

                    Spacer(minLength: 0)
                }

                if isStartingPointLoading {
                    HStack(spacing: 10 * s) {
                        ProgressView()
                            .scaleEffect(0.9)
                        Text("正在生成起点问题…")
                            .font(.system(size: 14 * s, weight: .bold))
                            .foregroundStyle(Color(red: 0.18, green: 0.23, blue: 0.29))
                    }
                    .frame(maxWidth: .infinity, minHeight: 118 * s)
                } else if let turn = startingPointTurn {
                    Text(turn.question)
                        .font(.system(size: 17 * s, weight: .black))
                        .foregroundStyle(Color(red: 0.06, green: 0.16, blue: 0.28))
                        .fixedSize(horizontal: false, vertical: true)

                    VStack(spacing: 9 * s) {
                        ForEach(Array(turn.options.enumerated()), id: \.offset) { _, option in
                            Button {
                                answerStartingPointQuestion(option)
                            } label: {
                                VStack(alignment: .leading, spacing: 4 * s) {
                                    Text(option.title)
                                        .font(.system(size: 15 * s, weight: .black))
                                        .foregroundStyle(Color(red: 0.05, green: 0.18, blue: 0.34))
                                        .fixedSize(horizontal: false, vertical: true)
                                    Text(option.evidence)
                                        .font(.system(size: 12 * s, weight: .semibold))
                                        .foregroundStyle(Color(red: 0.35, green: 0.43, blue: 0.52))
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 14 * s)
                                .padding(.vertical, 11 * s)
                                .background(
                                    RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                                        .fill(Color(red: 0.95, green: 0.98, blue: 1.0))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                                                .strokeBorder(Color(red: 0.13, green: 0.45, blue: 0.92).opacity(0.16), lineWidth: 1)
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                            .disabled(isStartingPointLoading)
                        }
                    }
                }

                if !startingPointErrorText.isEmpty {
                    Text(startingPointErrorText)
                        .font(.system(size: 11 * s, weight: .semibold))
                        .foregroundStyle(Color(red: 0.73, green: 0.18, blue: 0.16))
                }
            }
            .padding(.horizontal, 18 * s)
            .padding(.vertical, 17 * s)
            .frame(width: 326 * s)
            .background(
                RoundedRectangle(cornerRadius: 19 * s, style: .continuous)
                    .fill(Color.white.opacity(0.94))
                    .background(
                        .ultraThinMaterial,
                        in: RoundedRectangle(cornerRadius: 19 * s, style: .continuous)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 19 * s, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.84), lineWidth: 1.1 * s)
                    )
                    .shadow(color: Color.black.opacity(0.24), radius: 18 * s, y: 9 * s)
            )
            .position(x: width / 2, y: height * 0.50)
        }
    }

    private func dismissExpeditionRoadWelcomeDialog() {
        Task { _ = await applicationIntent.updateLifecycleFlag(.pendingExpeditionRoadWelcome, value: false) }
        withAnimation(.easeOut(duration: 0.18)) {
            showExpeditionRoadWelcomeDialog = false
        }
    }

    private func beginDedicatedRouteGenerationFromHome() {
        Task { _ = await applicationIntent.updateLifecycleFlag(.pendingExpeditionRoadWelcome, value: false) }
        withAnimation(.easeOut(duration: 0.18)) {
            showExpeditionRoadWelcomeDialog = false
        }
        starterGuideInitialStep = 1
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            showingStarterGuide = true
        }
    }

    private func expeditionRoadWelcomeDialog(width: CGFloat, height: CGFloat) -> some View {
        let s = min(width / 393, height / 852)

        return ZStack {
            Color(red: 0.00, green: 0.04, blue: 0.10)
                .opacity(0.46)
                .ignoresSafeArea()

            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 28 * s, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.10, green: 0.45, blue: 0.76).opacity(0.78),
                                Color(red: 0.04, green: 0.22, blue: 0.40).opacity(0.88),
                                Color(red: 0.03, green: 0.16, blue: 0.28).opacity(0.92),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28 * s, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 28 * s, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.78),
                                        Color(red: 0.42, green: 0.87, blue: 1.0).opacity(0.52),
                                        Color.white.opacity(0.32),
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.2 * s
                            )
                    )
                    .shadow(color: Color(red: 0.12, green: 0.68, blue: 1.0).opacity(0.22), radius: 18 * s, y: 0)
                    .shadow(color: Color.black.opacity(0.36), radius: 20 * s, y: 12 * s)

                Image("fae1")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 306 * s, height: 94 * s)
                    .padding(.top, 3 * s)

                VStack(spacing: 0) {
                    Spacer().frame(height: 108 * s)

                    HStack(spacing: 8 * s) {
                        Rectangle()
                            .fill(expeditionRoadWelcomeDivider)
                            .frame(width: 38 * s, height: 1 * s)
                        Text("欢迎进入远征之路")
                            .font(.system(size: 22 * s, weight: .black))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                            .fixedSize(horizontal: false, vertical: true)
                        Rectangle()
                            .fill(expeditionRoadWelcomeDivider)
                            .frame(width: 38 * s, height: 1 * s)
                    }
                    .overlay(alignment: .leading) {
                        Text("✦")
                            .font(.system(size: 19 * s, weight: .black))
                            .foregroundStyle(.white)
                            .offset(x: 43 * s)
                    }
                    .overlay(alignment: .trailing) {
                        Text("✦")
                            .font(.system(size: 19 * s, weight: .black))
                            .foregroundStyle(.white)
                            .offset(x: -43 * s)
                    }

                    Text("你已完成新手远征，第一座小岛已点亮。\n接下来，你可以继续探索，也可以生成\n属于自己的目标路线。")
                        .font(.system(size: 12 * s, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.88))
                        .multilineTextAlignment(.center)
                        .lineSpacing(5 * s)
                        .lineLimit(3)
                        .minimumScaleFactor(0.86)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 20 * s)

                    Button(action: beginDedicatedRouteGenerationFromHome) {
                        HStack(spacing: 8 * s) {
                            Text("生成我的专属路线")
                                .font(.system(size: 17 * s, weight: .black))
                                .lineLimit(1)
                                .minimumScaleFactor(0.82)
                            Image(systemName: "sparkle")
                                .font(.system(size: 19 * s, weight: .black))
                        }
                        .foregroundStyle(.white)
                        .frame(width: 226 * s, height: 50 * s)
                        .background(expeditionRoadWelcomeButtonBackground(scale: s))
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 20 * s)

                    Button(action: dismissExpeditionRoadWelcomeDialog) {
                        Text("稍后再说")
                            .font(.system(size: 15 * s, weight: .semibold))
                            .foregroundStyle(Color.white.opacity(0.46))
                            .frame(height: 34 * s)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 8 * s)
                }
                .padding(.horizontal, 22 * s)
            }
            .frame(width: 283 * s, height: 294 * s)
            .position(x: width / 2, y: height * 0.49)
        }
    }

    private var expeditionRoadWelcomeDivider: LinearGradient {
        LinearGradient(
            colors: [
                Color.clear,
                Color.white.opacity(0.78),
                Color.clear,
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    private func expeditionRoadWelcomeButtonBackground(scale s: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [
                        Color(red: 0.22, green: 0.82, blue: 1.0),
                        Color(red: 0.04, green: 0.48, blue: 0.96),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.78), lineWidth: 1.4 * s)
            )
            .shadow(color: Color(red: 0.06, green: 0.72, blue: 1.0).opacity(0.54), radius: 10 * s, y: 0)
    }

}

// MARK: - Preview（蓝图交互层单独预览时请自行包一层指定底图的 GamePageContainer）

#Preview {
    let root = ApplicationCompositionRoot.live()
    HomeView()
        .environmentObject(root.gameState)
}
