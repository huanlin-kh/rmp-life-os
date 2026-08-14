//
//  TerritoryPlanningSetSpecificGoalPage.swift
//  mylifeos
//
//  蓝图 · 领地规划 3/7 验证目标（免费 AI 推荐 + 自填 / Pro AI 聚焦）
//

import SwiftUI
import UIKit

// MARK: - Tokens

private enum TSPLG {
    static let refW: CGFloat = 473
    static let pageBg = "0Volu"
    static let mascot = "50d1"

    static let progressActive = Color.white
    static let progressMuted = Color.white.opacity(0.38)
    static let heroTitle = Color.white
    static let heroSub = Color.white.opacity(0.88)
    static let cardInk = Color(red: 0.12, green: 0.14, blue: 0.18)
    static let cardSub = Color(red: 0.45, green: 0.48, blue: 0.52)
    static let primaryBlue = Color(red: 0.13, green: 0.45, blue: 0.92)
    static let primaryDisabled = Color(red: 0.72, green: 0.78, blue: 0.86)
    static let inputFill = Color(red: 0.96, green: 0.97, blue: 0.98)
    static let proGold = Color(red: 0.92, green: 0.68, blue: 0.18)
    static let proBadgeFill = Color(red: 0.82, green: 0.52, blue: 0.08)
    static let freeGreen = Color(red: 0.18, green: 0.72, blue: 0.42)
    static let tipFill = Color.black.opacity(0.42)
    static let statusFill = Color.black.opacity(0.38)
    static let selectGreen = Color(red: 0.12, green: 0.72, blue: 0.42)
    static let tierConservative = Color(red: 0.18, green: 0.72, blue: 0.42)
    static let tierConservativeSoft = Color(red: 0.90, green: 0.98, blue: 0.93)
    static let tierStandard = Color(red: 0.13, green: 0.45, blue: 0.92)
    static let tierStandardSoft = Color(red: 0.93, green: 0.97, blue: 1.0)
    static let tierAggressive = Color(red: 0.98, green: 0.58, blue: 0.12)
    static let tierAggressiveSoft = Color(red: 1.0, green: 0.97, blue: 0.92)
    static let recommendPanelFill = Color(red: 0.08, green: 0.22, blue: 0.48).opacity(0.82)
    static let floatingCardFill = Color.black.opacity(0.38)

    static let floatingCardsTopBelowSafe: CGFloat = 168
    static let floatingCardSpacing: CGFloat = 6

    static let topRowBelowSafe: CGFloat = 2
    static let progressBelowBackRow: CGFloat = 6
    static let heroTitleBelowProgress: CGFloat = 10
    static let heroTextBlockHeight: CGFloat = 72
    static let mainPanelRadius: CGFloat = 18
    static let tileRadius: CGFloat = 12
    static let gridTileMinH: CGFloat = 56
    static let fullTileMinH: CGFloat = 72
    static let mascotTopBelowSafe: CGFloat = 228
    static let mascotSize: CGFloat = 60
    static let mascotMaxWidthRatio: CGFloat = 0.58
    static let statusTopBelowSafe: CGFloat = 198
    /// 白卡片区从屏高 50% 起，上半屏留给山路背景
    static let cardsBandTopRatio: CGFloat = 0.50
    static let cardsBandSpacing: CGFloat = 4
    static let cardInnerPadding: CGFloat = 8
    static let pageBgOffsetY: CGFloat = -20

    static func s(_ width: CGFloat) -> CGFloat { max(width / refW, 0.82) }
    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }
}

private struct TSPLGPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.78), value: configuration.isPressed)
    }
}

private enum VerificationWizardStep: Int, Equatable {
    case loading = 0
    case clearResult = 1
    case evidence = 2
    case proposedGoal = 3
    case tierSelection = 4
    case accuracy = 5
    case followUp = 10
    case tweakInput = 11
    case redefineInput = 12

    var stepNumber: Int? {
        switch self {
        case .clearResult: return 1
        case .evidence: return 2
        case .proposedGoal: return 3
        case .tierSelection: return 4
        case .accuracy: return 5
        default: return nil
        }
    }

    var title: String {
        switch self {
        case .loading: return "验证目标设计师分析中"
        case .clearResult: return "第一步：确认清晰结果"
        case .evidence: return "第二步：确认验证证据"
        case .proposedGoal: return "第三步：确认验证目标"
        case .tierSelection: return "第四步：选择验证强度"
        case .accuracy: return "第五步：确认是否准确"
        case .followUp: return "需要补充信息"
        case .tweakInput: return "微调验证目标"
        case .redefineInput: return "重新设定验证目标"
        }
    }
}

private enum VerificationGoalTier: String, CaseIterable, Identifiable {
    case conservative
    case standard
    case aggressive

    var id: String { rawValue }

    var label: String {
        switch self {
        case .conservative: return "保守版"
        case .standard: return "标准版"
        case .aggressive: return "挑战版"
        }
    }

    var subtitle: String {
        switch self {
        case .conservative: return "最低可行验证，风险较低"
        case .standard: return "推荐目标，平衡挑战与可行性"
        case .aggressive: return "挑战更高回报，需要更多资源"
        }
    }

    var recommendTag: String {
        switch self {
        case .conservative: return "推荐新手"
        case .standard: return "推荐选择"
        case .aggressive: return "挑战高回报"
        }
    }

    var accentColor: Color {
        switch self {
        case .conservative: return TSPLG.tierConservative
        case .standard: return TSPLG.tierStandard
        case .aggressive: return TSPLG.tierAggressive
        }
    }

    var softFill: Color {
        switch self {
        case .conservative: return TSPLG.tierConservativeSoft
        case .standard: return TSPLG.tierStandardSoft
        case .aggressive: return TSPLG.tierAggressiveSoft
        }
    }

    func goalText(in result: VerificationGoalAIService.Result) -> String {
        switch self {
        case .conservative: return result.conservativeGoal
        case .standard: return result.standardGoal
        case .aggressive: return result.aggressiveGoal
        }
    }
}

// MARK: - Models

private struct SpecificGoalCategory: Identifiable, Equatable {
    let id: String
    let title: String
    let subtitle: String
    let goalText: String
    let sfSymbol: String
    let symbolColors: [Color]

    static func gridItems(
        vagueWish: String,
        territory: String,
        aiSuggestions: [String] = []
    ) -> [SpecificGoalCategory] {
        let goals = resolvedGoalTexts(vagueWish: vagueWish, territory: territory, aiSuggestions: aiSuggestions)
        let templates: [(id: String, title: String, symbol: String, colors: [Color])] = [
            ("conservative", "保守版", "flag.fill", [Color(red: 0.28, green: 0.72, blue: 0.42), Color(red: 0.18, green: 0.55, blue: 0.32)]),
            ("standard", "标准版", "scope", [Color(red: 0.58, green: 0.38, blue: 0.92), Color(red: 0.42, green: 0.28, blue: 0.78)]),
            ("aggressive", "挑战版", "checkmark.shield.fill", [Color(red: 0.98, green: 0.78, blue: 0.18), Color(red: 0.92, green: 0.58, blue: 0.10)]),
            ("stretch", "进取版", "crown.fill", [Color(red: 0.95, green: 0.38, blue: 0.48), Color(red: 0.82, green: 0.22, blue: 0.38)]),
        ]
        let subtitles = [
            "门槛更低，更容易在 90 天内完成验证",
            "推荐：能证明主线是否值得继续",
            "挑战更高，但能更快判断方向上限",
            "为下一阶段主线积累更强信号",
        ]

        return templates.enumerated().map { index, item in
            let goal = goals[min(index, goals.count - 1)]
            return SpecificGoalCategory(
                id: item.id,
                title: item.title,
                subtitle: goal.isEmpty ? subtitles[index] : goal,
                goalText: goal.isEmpty ? subtitles[index] : goal,
                sfSymbol: item.symbol,
                symbolColors: item.colors
            )
        }
    }

    private static func resolvedGoalTexts(
        vagueWish: String,
        territory: String,
        aiSuggestions: [String]
    ) -> [String] {
        let fromAI = aiSuggestions
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        if !fromAI.isEmpty {
            var result = Array(fromAI.prefix(4))
            while result.count < 4 {
                result.append(result.last ?? "")
            }
            return result
        }

        let local = ApplicationIntentRouter.localSpecificGoalCandidatesForPresentation(
            vagueWish: vagueWish,
            territory: territory
        )
        if fromAI.isEmpty {
            return local
        }

        var merged = fromAI
        var seen = Set(fromAI)
        for candidate in local where merged.count < 4 {
            guard !candidate.isEmpty, !seen.contains(candidate) else { continue }
            merged.append(candidate)
            seen.insert(candidate)
        }
        return merged
    }
}

// MARK: - Page

enum TerritoryPlanningSetSpecificGoalPageKind {
    case specificGoal
    case pathSelection
}

struct TerritoryPlanningSetSpecificGoalPage: View {
    @Environment(\.applicationIntent) private var applicationIntent
    let territoryName: String
    var pageKind: TerritoryPlanningSetSpecificGoalPageKind = .specificGoal
    /// 路径页展示已确认的验证目标
    var confirmedSpecificGoal: String = ""
    var vagueWish: String = ""
    /// 结果澄清确认的清晰主线（优先于 vagueWish）
    var clarifiedMainLine: String = ""
    /// 结果澄清识别的一级领域（如：考试 / 财富）
    var resultCategory: String = ""
    /// 来自定向分析的北极星结果
    var northStarResult: String = ""
    var supplementInfo: String = ""
    var initialSpecificGoal: String = ""
    var quickDirectionResult: QuickDirectionRecord? = nil
    var aiGoalSuggestions: [String] = []
    var aiPrimaryGoalRecommendation: String = ""
    var aiRecommendedGoalReason: String = ""
    /// RMP Core 本地三档验证目标（优先于远程 AI 生成）
    var rmpVerificationTiers: RMPVerificationTierSnapshot? = nil
    var currentStep: Int = 3
    var totalSteps: Int = 7
    var onRequestQuickDirection: (() -> Void)?
    let onBack: () -> Void
    let onConfirm: (String) -> Void

    private var isPathPage: Bool { pageKind == .pathSelection }

    private var stepLabel: String { isPathPage ? "路径选择" : "验证目标" }

    @State private var categories: [SpecificGoalCategory] = []
    @State private var selectedCategoryId: String?
    @State private var useAIPrimary: Bool = true
    @State private var useCustom: Bool = false
    @State private var customDraft: String = ""
    @State private var aiPrimaryText: String = ""
    @State private var verificationResult: VerificationGoalAIService.Result?
    @State private var reviewPhase: VerificationReviewPhase = .selecting
    @State private var showVerificationWizard = false
    @State private var wizardStep: VerificationWizardStep = .loading
    @State private var selectedTier: VerificationGoalTier = .standard
    @State private var conservativeGoalDraft: String = ""
    @State private var standardGoalDraft: String = ""
    @State private var aggressiveGoalDraft: String = ""
    @State private var isLoadingVerification = false
    @State private var loadedVerificationKey = ""
    @State private var followUpDraft: String = ""
    @State private var wizardClearResultDraft: String = ""
    @State private var wizardEvidenceDraft: String = ""
    @State private var wizardProposedGoalDraft: String = ""
    @State private var selectedTweakDimension: VerificationGoalAIService.TweakDimension?
    @State private var isProcessingAccuracy = false
    @State private var applicationAIErrorText = ""
    @FocusState private var customFocused: Bool
    @FocusState private var followUpFocused: Bool
    @FocusState private var wizardEditableFocused: Bool
    @FocusState private var focusedTierField: VerificationGoalTier?
    @State private var showCustomVerificationGoalSheet = false
    @State private var customVerificationDraft = ""
    @FocusState private var customVerificationFocused: Bool

    private enum VerificationReviewPhase: Equatable {
        case selecting
        case awaitingAccuracy
        case tweakInput
        case redefineInput
        case readyToProceed
    }

    private var accuracyConfirmed: Bool {
        reviewPhase == .readyToProceed
    }

    private var resolvedGoal: String? {
        if isPathPage {
            if useCustom {
                let t = customDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                return t.isEmpty ? nil : t
            }
            if useAIPrimary {
                let t = aiPrimaryText.trimmingCharacters(in: .whitespacesAndNewlines)
                return t.isEmpty ? nil : t
            }
            guard let id = selectedCategoryId,
                  let item = categories.first(where: { $0.id == id }) else { return nil }
            return item.goalText
        }

        let goal = selectedTierGoalDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        return goal.isEmpty ? nil : goal
    }

    private var selectedTierGoalDraft: String {
        tierGoalDraftBinding(for: selectedTier).wrappedValue
    }

    private var currentVerificationGoalLabel: String {
        let goal = selectedTierGoalDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        return goal.isEmpty ? "尚未设定" : goal
    }

    private var standardRecommendationReasons: [String] {
        let fromAI = verificationResult?.whyReasons
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty } ?? []
        if fromAI.count >= 3 {
            return Array(fromAI.prefix(3))
        }
        let defaults = [
            "在 90 天内有较大机会达成",
            "能够有效验证方向是否正确",
            "既有挑战性，又不会过于冒险",
        ]
        if fromAI.isEmpty { return defaults }
        var merged = fromAI
        for item in defaults where merged.count < 3 {
            merged.append(item)
        }
        return Array(merged.prefix(3))
    }

    private func tierGoalDraftBinding(for tier: VerificationGoalTier) -> Binding<String> {
        switch tier {
        case .conservative: return $conservativeGoalDraft
        case .standard: return $standardGoalDraft
        case .aggressive: return $aggressiveGoalDraft
        }
    }

    private func setTierGoalDraft(_ text: String, for tier: VerificationGoalTier) {
        switch tier {
        case .conservative:
            conservativeGoalDraft = text
        case .standard:
            standardGoalDraft = text
        case .aggressive:
            aggressiveGoalDraft = text
        }
    }

    private func openCustomVerificationGoalSheet() {
        customVerificationDraft = selectedTierGoalDraft
        showCustomVerificationGoalSheet = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            customVerificationFocused = true
        }
    }

    private func confirmCustomVerificationGoal() {
        let trimmed = customVerificationDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        setTierGoalDraft(trimmed, for: selectedTier)
        reviewPhase = .selecting
        showCustomVerificationGoalSheet = false
        UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.85)
    }

    var body: some View {
        let w = UIScreen.main.bounds.width
        let s = TSPLG.s(w)

        GeometryReader { geo in
            let safeTop = max(geo.safeAreaInsets.top, AppSafeAreaInset.keyWindowTop())
            let safeBottom = max(geo.safeAreaInsets.bottom, AppSafeAreaInset.keyWindowBottom())
            let headerH = safeTop
                + TSPLG.pt(TSPLG.topRowBelowSafe + 36 + TSPLG.progressBelowBackRow + 36 + TSPLG.heroTitleBelowProgress + TSPLG.heroTextBlockHeight, scale: s)
            let cardsTop = max(headerH + TSPLG.pt(8, scale: s), geo.size.height * TSPLG.cardsBandTopRatio)

            ZStack(alignment: .top) {
                fullPageBackground(width: geo.size.width, height: geo.size.height, scale: s)

                VStack(spacing: 0) {
                    topChromeColumn(scale: s, safeTop: safeTop, width: geo.size.width)
                    heroTitleBlock(scale: s, width: geo.size.width)
                    Spacer(minLength: 0)
                }

                if isPathPage {
                    mascotOverlay(scale: s, safeTop: safeTop, screenWidth: geo.size.width)
                    statusBadgeOverlay(scale: s, safeTop: safeTop, screenWidth: geo.size.width)
                } else {
                    mascotOverlay(scale: s, safeTop: safeTop, screenWidth: geo.size.width)
                    floatingStatusCardsOverlay(scale: s, safeTop: safeTop)
                }

                VStack(spacing: 0) {
                    Spacer(minLength: cardsTop)

                    if isPathPage {
                        ScrollView(.vertical, showsIndicators: false) {
                            VStack(spacing: TSPLG.pt(TSPLG.cardsBandSpacing, scale: s)) {
                                if let record = quickDirectionResult {
                                    aiFocusSummaryCard(record, scale: s)
                                }
                                vagueWishCard(scale: s)
                                aiRecommendCard(scale: s)
                                customGoalCard(scale: s)
                                proFocusCard(scale: s)
                                goalPreview(scale: s)
                            }
                            .padding(.horizontal, TSPLG.pt(14, scale: s))
                        }
                        .frame(maxHeight: geo.size.height - cardsTop - TSPLG.pt(120, scale: s))

                        VStack(spacing: TSPLG.pt(4, scale: s)) {
                            tipRow(scale: s)
                            verificationReviewFooter(scale: s)
                            confirmButton(scale: s)
                        }
                        .padding(.horizontal, TSPLG.pt(14, scale: s))
                        .padding(.bottom, max(safeBottom, TSPLG.pt(6, scale: s)))
                    } else {
                        ScrollView(.vertical, showsIndicators: false) {
                            VStack(spacing: TSPLG.pt(8, scale: s)) {
                                difficultySelectionPanel(scale: s)
                                standardRecommendationPanel(scale: s)
                            }
                            .padding(.horizontal, TSPLG.pt(14, scale: s))
                            .padding(.bottom, TSPLG.pt(8, scale: s))
                        }
                        .frame(maxHeight: geo.size.height - cardsTop - TSPLG.pt(58, scale: s) - max(safeBottom, TSPLG.pt(6, scale: s)))

                        verificationGoalConfirmButton(scale: s)
                            .padding(.horizontal, TSPLG.pt(14, scale: s))
                            .padding(.bottom, max(safeBottom, TSPLG.pt(6, scale: s)))
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .overlay {
                if isPathPage, showVerificationWizard {
                    verificationWizardOverlay(scale: s)
                }
            }
        }
        .ignoresSafeArea(.container, edges: [.top, .bottom])
        .onAppear(perform: bootstrapContent)
        .onChange(of: clarifiedMainLine) { _, _ in refreshCategoriesAndAI() }
        .onChange(of: vagueWish) { _, _ in refreshCategoriesAndAI() }
        .onChange(of: aiGoalSuggestions) { _, _ in
            refreshCategoriesAndAI()
        }
        .onChange(of: aiPrimaryGoalRecommendation) { _, _ in
            refreshAIPrimary()
        }
        .task(id: verificationTaskKey) {
            guard !isPathPage else { return }
            await loadVerificationResultIfNeeded()
        }
        .sheet(isPresented: $showCustomVerificationGoalSheet) {
            customVerificationGoalSheet()
        }
        .onChange(of: initialSpecificGoal) { _, newValue in
            let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return }
            if isPathPage {
                customDraft = trimmed
                useCustom = true
                useAIPrimary = false
                selectedCategoryId = nil
            } else {
                standardGoalDraft = trimmed
                selectedTier = .standard
            }
        }
        .onChange(of: quickDirectionResult) { _, record in
            guard let record else { return }
            let fromAI = record.recommendedDirection.trimmingCharacters(in: .whitespacesAndNewlines)
            if !fromAI.isEmpty {
                aiPrimaryText = fromAI
                if !useCustom, customDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    useAIPrimary = true
                    selectedCategoryId = nil
                }
            }
        }
    }

    // MARK: Bootstrap

    private var resolvedClarifiedMainLine: String {
        let fromClarified = clarifiedMainLine.trimmingCharacters(in: .whitespacesAndNewlines)
        if !fromClarified.isEmpty { return fromClarified }
        return vagueWish.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func categoryContextWish() -> String {
        if isPathPage {
            return firstNonEmpty(confirmedSpecificGoal, resolvedClarifiedMainLine)
        }
        return resolvedClarifiedMainLine
    }

    private var verificationMainLine: String {
        resolvedClarifiedMainLine
    }

    private func bootstrapContent() {
        categories = SpecificGoalCategory.gridItems(
            vagueWish: categoryContextWish(),
            territory: territoryName,
            aiSuggestions: aiGoalSuggestions
        )
        refreshAIPrimary()

        let initial = initialSpecificGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        if !initial.isEmpty {
            if isPathPage {
                customDraft = initial
                useCustom = true
                useAIPrimary = false
                selectedCategoryId = nil
            } else {
                standardGoalDraft = initial
                selectedTier = .standard
            }
            return
        }

        if aiPrimaryText.isEmpty, let first = categories.first {
            selectedCategoryId = first.id
            useAIPrimary = false
            useCustom = false
        } else {
            useAIPrimary = true
            selectedCategoryId = nil
            useCustom = false
        }

        if !isPathPage, verificationResult != nil {
            syncTierDraftsFromVerificationResult()
        }
    }

    private func syncTierDraftsFromVerificationResult() {
        guard let result = verificationResult else { return }
        if conservativeGoalDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            conservativeGoalDraft = result.conservativeGoal
        }
        if standardGoalDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            standardGoalDraft = result.standardGoal
        }
        if aggressiveGoalDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            aggressiveGoalDraft = result.aggressiveGoal
        }
        if conservativeGoalDraft.isEmpty, standardGoalDraft.isEmpty, aggressiveGoalDraft.isEmpty {
            conservativeGoalDraft = result.conservativeGoal
            standardGoalDraft = result.standardGoal
            aggressiveGoalDraft = result.aggressiveGoal
        }
    }

    private func presentVerificationWizard(for result: VerificationGoalAIService.Result?) {
        guard isPathPage else {
            syncTierDraftsFromVerificationResult()
            return
        }
        showVerificationWizard = true
        guard let result else {
            wizardStep = .loading
            return
        }
        if result.needsFollowUp, result.recommendedGoal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            wizardStep = .followUp
            followUpDraft = ""
            return
        }
        wizardStep = .clearResult
        selectedTier = .standard
        syncWizardDraftsForCurrentStep()
    }

    private func refreshCategoriesAndAI() {
        categories = SpecificGoalCategory.gridItems(
            vagueWish: categoryContextWish(),
            territory: territoryName,
            aiSuggestions: aiGoalSuggestions
        )
        refreshAIPrimary()
    }

    private var verificationTaskKey: String {
        [
            territoryName,
            verificationMainLine,
            northStarResult,
            resultCategory,
            supplementInfo,
        ]
        .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        .joined(separator: "§")
    }

    @MainActor
    private func loadVerificationResultIfNeeded() async {
        let mainLine = verificationMainLine
        guard !mainLine.isEmpty else { return }

        let key = verificationTaskKey
        if loadedVerificationKey == key, verificationResult != nil {
            syncTierDraftsFromVerificationResult()
            if isPathPage, !accuracyConfirmed {
                presentVerificationWizard(for: verificationResult)
            }
            return
        }

        if let tiers = rmpVerificationTiers {
            let trimmedNorthStar = northStarResult.trimmingCharacters(in: .whitespacesAndNewlines)
            let validated = trimmedNorthStar.isEmpty ? mainLine : trimmedNorthStar
            let result = RMPCoreBridge.makeVerificationAIServiceResult(
                from: tiers,
                validatedResult: validated
            )
            loadedVerificationKey = key
            applyVerificationResult(result)
            if isPathPage {
                presentVerificationWizard(for: result)
            } else {
                syncTierDraftsFromVerificationResult()
            }
            return
        }

        isLoadingVerification = true
        if isPathPage {
            showVerificationWizard = true
            wizardStep = .loading
        }

        let execution = await applicationIntent.verifyGoal(
            northStar: northStarResult,
            mainLine: mainLine,
            supplement: supplementInfo,
            territoryName: territoryName,
            resultCategory: resultCategory,
            source: "TerritoryPlanningSetSpecificGoalPage.loadVerification"
        )
        isLoadingVerification = false
        let result: VerificationGoalAIService.Result
        switch execution {
        case .success(let value):
            applicationAIErrorText = ""
            result = value
        case .failure(let error):
            applicationAIErrorText = applicationIntent.operationViewState.errorMessage ?? error.userMessage
            return
        }
        loadedVerificationKey = key
        applyVerificationResult(result)
        if isPathPage {
            presentVerificationWizard(for: result)
        } else {
            syncTierDraftsFromVerificationResult()
        }
    }

    private func applyVerificationResult(_ result: VerificationGoalAIService.Result) {
        verificationResult = result
        aiPrimaryText = result.recommendedGoal
        conservativeGoalDraft = result.conservativeGoal
        standardGoalDraft = result.standardGoal
        aggressiveGoalDraft = result.aggressiveGoal
        categories = SpecificGoalCategory.gridItems(
            vagueWish: vagueWish,
            territory: territoryName,
            aiSuggestions: [result.conservativeGoal, result.standardGoal, result.aggressiveGoal]
        )
        if !useCustom {
            useAIPrimary = true
            selectedCategoryId = nil
        }
    }

    private func markGoalSelected() {
        guard isPathPage, verificationResult != nil else { return }
        if reviewPhase == .readyToProceed { return }
        reviewPhase = .awaitingAccuracy
        wizardStep = .accuracy
        showVerificationWizard = true
    }

    // MARK: Verification Wizard

    private func verificationWizardOverlay(scale s: CGFloat) -> some View {
        ZStack {
            Color.black.opacity(0.55)
                .ignoresSafeArea()
                .onTapGesture { }

            VStack(spacing: TSPLG.pt(10, scale: s)) {
                wizardHeader(scale: s)
                wizardBody(scale: s)
            }
            .padding(.horizontal, TSPLG.pt(16, scale: s))
            .padding(.vertical, TSPLG.pt(14, scale: s))
            .frame(maxWidth: min(UIScreen.main.bounds.width - TSPLG.pt(28, scale: s), TSPLG.pt(420, scale: s)))
            .background {
                InsightPanelChrome.mainCardBackground(cornerRadius: TSPLG.pt(TSPLG.mainPanelRadius, scale: s), scale: s)
            }
            .shadow(color: Color.black.opacity(0.18), radius: TSPLG.pt(16, scale: s), y: TSPLG.pt(8, scale: s))
        }
        .transition(.opacity.combined(with: .scale(scale: 0.98)))
        .animation(.spring(response: 0.28, dampingFraction: 0.86), value: wizardStep)
        .onChange(of: wizardStep) { _, _ in
            syncWizardDraftsForCurrentStep()
        }
    }

    private func syncWizardDraftsForCurrentStep() {
        guard let result = verificationResult else { return }
        switch wizardStep {
        case .clearResult:
            let trimmed = result.validatedResult.trimmingCharacters(in: .whitespacesAndNewlines)
            wizardClearResultDraft = trimmed.isEmpty
                ? verificationMainLine
                : trimmed
        case .evidence:
            let trimmed = result.evidenceNeeded.trimmingCharacters(in: .whitespacesAndNewlines)
            wizardEvidenceDraft = trimmed.isEmpty
                ? "需要可观察、可量化的外部信号来证明结果方向成立"
                : trimmed
        case .proposedGoal:
            let standard = result.standardGoal.trimmingCharacters(in: .whitespacesAndNewlines)
            let recommended = result.recommendedGoal.trimmingCharacters(in: .whitespacesAndNewlines)
            wizardProposedGoalDraft = standard.isEmpty ? recommended : standard
        default:
            break
        }
    }

    private func patchedVerificationResult(
        validatedResult: String? = nil,
        evidenceNeeded: String? = nil,
        recommendedGoal: String? = nil,
        standardGoal: String? = nil,
        conservativeGoal: String? = nil,
        aggressiveGoal: String? = nil
    ) -> VerificationGoalAIService.Result? {
        guard let current = verificationResult else { return nil }
        return VerificationGoalAIService.Result(
            validatedResult: validatedResult ?? current.validatedResult,
            evidenceNeeded: evidenceNeeded ?? current.evidenceNeeded,
            goalType: current.goalType,
            recommendedGoal: recommendedGoal ?? current.recommendedGoal,
            whyReasons: current.whyReasons,
            conservativeGoal: conservativeGoal ?? current.conservativeGoal,
            standardGoal: standardGoal ?? current.standardGoal,
            aggressiveGoal: aggressiveGoal ?? current.aggressiveGoal,
            accuracyPrompt: current.accuracyPrompt,
            needsFollowUp: current.needsFollowUp,
            followUpQuestion: current.followUpQuestion,
            canProceed: current.canProceed
        )
    }

    private func commitWizardClearResult() {
        let trimmed = wizardClearResultDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let updated = patchedVerificationResult(validatedResult: trimmed) else { return }
        verificationResult = updated
    }

    private func commitWizardEvidence() {
        let trimmed = wizardEvidenceDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let updated = patchedVerificationResult(evidenceNeeded: trimmed) else { return }
        verificationResult = updated
    }

    private func commitWizardProposedGoal() {
        let trimmed = wizardProposedGoalDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let updated = patchedVerificationResult(
            recommendedGoal: trimmed,
            standardGoal: trimmed
        ) else { return }
        applyVerificationResult(updated)
    }

    private func wizardHeader(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TSPLG.pt(6, scale: s)) {
            HStack {
                Text("【验证目标】")
                    .font(.system(size: TSPLG.pt(10, scale: s), weight: .heavy))
                    .foregroundStyle(TSPLG.primaryBlue)
                Spacer(minLength: 0)
                if let step = wizardStep.stepNumber {
                    Text("第 \(step)/5 步")
                        .font(.system(size: TSPLG.pt(10, scale: s), weight: .heavy))
                        .foregroundStyle(TSPLG.cardSub)
                }
            }
            Text(wizardStep.title)
                .font(.system(size: TSPLG.pt(16, scale: s), weight: .heavy))
                .foregroundStyle(TSPLG.cardInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func wizardBody(scale s: CGFloat) -> some View {
        switch wizardStep {
        case .loading:
            wizardLoadingBody(scale: s)
        case .clearResult:
            wizardClearResultBody(scale: s)
        case .evidence:
            wizardEvidenceBody(scale: s)
        case .proposedGoal:
            wizardProposedGoalBody(scale: s)
        case .tierSelection:
            wizardTierSelectionBody(scale: s)
        case .accuracy:
            wizardAccuracyBody(scale: s)
        case .followUp:
            wizardFollowUpBody(scale: s)
        case .tweakInput:
            wizardTweakBody(scale: s)
        case .redefineInput:
            wizardRedefineBody(scale: s)
        }
    }

    private func wizardLoadingBody(scale s: CGFloat) -> some View {
        VStack(spacing: TSPLG.pt(12, scale: s)) {
            ProgressView()
                .scaleEffect(1.05)
            Text("正在读取清晰结果，并设定 90 天内可验证的目标…")
                .font(.system(size: TSPLG.pt(12, scale: s), weight: .medium))
                .foregroundStyle(TSPLG.cardSub)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, TSPLG.pt(18, scale: s))
    }

    private func wizardClearResultBody(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TSPLG.pt(10, scale: s)) {
            wizardEditableInfoBlock(title: "你已确认的清晰结果", text: $wizardClearResultDraft, scale: s)
            wizardPrimaryButton(title: "确认，继续", scale: s) {
                commitWizardClearResult()
                wizardStep = .evidence
                syncWizardDraftsForCurrentStep()
            }
            .disabled(wizardClearResultDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .onAppear { syncWizardDraftsForCurrentStep() }
    }

    private func wizardEvidenceBody(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TSPLG.pt(10, scale: s)) {
            wizardEditableInfoBlock(title: "这个结果需要被什么证据证明", text: $wizardEvidenceDraft, scale: s)
            wizardSecondaryButton(title: "上一步", scale: s) { wizardStep = .clearResult }
            wizardPrimaryButton(title: "确认，继续", scale: s) {
                commitWizardEvidence()
                wizardStep = .proposedGoal
                syncWizardDraftsForCurrentStep()
            }
            .disabled(wizardEvidenceDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .onAppear { syncWizardDraftsForCurrentStep() }
    }

    private func wizardProposedGoalBody(scale s: CGFloat) -> some View {
        let reasons = verificationResult?.whyReasons ?? []
        return VStack(alignment: .leading, spacing: TSPLG.pt(10, scale: s)) {
            wizardEditableInfoBlock(title: "90 天内验证目标（标准版）", text: $wizardProposedGoalDraft, scale: s)
            if !reasons.isEmpty {
                VStack(alignment: .leading, spacing: TSPLG.pt(4, scale: s)) {
                    Text("设定依据")
                        .font(.system(size: TSPLG.pt(10, scale: s), weight: .heavy))
                        .foregroundStyle(TSPLG.cardSub)
                    ForEach(Array(reasons.prefix(3).enumerated()), id: \.offset) { _, reason in
                        Text("· \(reason)")
                            .font(.system(size: TSPLG.pt(11, scale: s), weight: .medium))
                            .foregroundStyle(TSPLG.cardInk)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            wizardSecondaryButton(title: "上一步", scale: s) { wizardStep = .evidence }
            wizardPrimaryButton(title: "确认，继续", scale: s) {
                commitWizardProposedGoal()
                wizardStep = .tierSelection
            }
            .disabled(wizardProposedGoalDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .onAppear { syncWizardDraftsForCurrentStep() }
    }

    private func wizardTierSelectionBody(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TSPLG.pt(8, scale: s)) {
            Text("选择一版作为你的验证目标")
                .font(.system(size: TSPLG.pt(11, scale: s), weight: .semibold))
                .foregroundStyle(TSPLG.cardSub)
            if let result = verificationResult {
                ForEach(VerificationGoalTier.allCases) { tier in
                    wizardTierButton(tier: tier, result: result, scale: s)
                }
            }
            wizardSecondaryButton(title: "上一步", scale: s) { wizardStep = .proposedGoal }
            wizardPrimaryButton(title: "确认选择，继续", scale: s) {
                applySelectedVerificationTier()
                wizardStep = .accuracy
                reviewPhase = .awaitingAccuracy
            }
        }
    }

    private func wizardTierButton(
        tier: VerificationGoalTier,
        result: VerificationGoalAIService.Result,
        scale s: CGFloat
    ) -> some View {
        let selected = selectedTier == tier
        let goal = tier.goalText(in: result)
        return Button {
            selectedTier = tier
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            HStack(alignment: .top, spacing: TSPLG.pt(8, scale: s)) {
                VStack(alignment: .leading, spacing: TSPLG.pt(3, scale: s)) {
                    HStack(spacing: TSPLG.pt(6, scale: s)) {
                        Text(tier.label)
                            .font(.system(size: TSPLG.pt(12, scale: s), weight: .heavy))
                            .foregroundStyle(TSPLG.cardInk)
                        Text(tier.subtitle)
                            .font(.system(size: TSPLG.pt(10, scale: s), weight: .semibold))
                            .foregroundStyle(TSPLG.cardSub)
                    }
                    Text(goal)
                        .font(.system(size: TSPLG.pt(12, scale: s), weight: .medium))
                        .foregroundStyle(TSPLG.cardInk)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: TSPLG.pt(18, scale: s), weight: .bold))
                    .foregroundStyle(selected ? TSPLG.selectGreen : TSPLG.cardSub.opacity(0.35))
            }
            .padding(.horizontal, TSPLG.pt(10, scale: s))
            .padding(.vertical, TSPLG.pt(8, scale: s))
            .background(
                RoundedRectangle(cornerRadius: TSPLG.pt(10, scale: s), style: .continuous)
                    .fill(selected ? Color(red: 0.93, green: 0.98, blue: 0.95) : Color.white.opacity(0.92))
            )
            .overlay(
                RoundedRectangle(cornerRadius: TSPLG.pt(10, scale: s), style: .continuous)
                    .stroke(selected ? TSPLG.selectGreen : InsightPanelChrome.innerStroke, lineWidth: selected ? 2 : 1)
            )
        }
        .buttonStyle(TSPLGPressStyle())
    }

    private func wizardAccuracyBody(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TSPLG.pt(8, scale: s)) {
            if let goal = resolvedGoal {
                wizardInfoBlock(title: "待确认的验证目标", body: goal, scale: s)
            }
            Text("以上验证目标是否准确？")
                .font(.system(size: TSPLG.pt(11, scale: s), weight: .semibold))
                .foregroundStyle(TSPLG.cardSub)
            ForEach(VerificationGoalAIService.AccuracyChoice.allCases, id: \.self) { choice in
                verificationAccuracyButton(choice, scale: s)
            }
            wizardSecondaryButton(title: "上一步", scale: s) { wizardStep = .tierSelection }
        }
    }

    private func wizardFollowUpBody(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TSPLG.pt(8, scale: s)) {
            Text(verificationResult?.followUpQuestion ?? "你说的这个结果，最希望用什么现象证明它成立？")
                .font(.system(size: TSPLG.pt(12, scale: s), weight: .semibold))
                .foregroundStyle(TSPLG.cardInk)
                .fixedSize(horizontal: false, vertical: true)
            TextField("补充说明…", text: $followUpDraft, axis: .vertical)
                .font(.system(size: TSPLG.pt(13, scale: s), weight: .medium))
                .lineLimit(2 ... 4)
                .padding(.horizontal, TSPLG.pt(10, scale: s))
                .padding(.vertical, TSPLG.pt(8, scale: s))
                .background(RoundedRectangle(cornerRadius: TSPLG.pt(10, scale: s)).fill(TSPLG.inputFill))
                .focused($followUpFocused)
            wizardPrimaryButton(title: "提交并重新分析", scale: s) {
                Task { await submitWizardFollowUp() }
            }
            .disabled(followUpDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isProcessingAccuracy)
        }
    }

    private func wizardTweakBody(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TSPLG.pt(8, scale: s)) {
            tweakInputPanel(scale: s)
            wizardSecondaryButton(title: "返回准确度确认", scale: s) { wizardStep = .accuracy }
        }
    }

    private func wizardRedefineBody(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TSPLG.pt(8, scale: s)) {
            redefineInputPanel(scale: s)
            wizardSecondaryButton(title: "返回准确度确认", scale: s) { wizardStep = .accuracy }
        }
    }

    private func wizardInfoBlock(title: String, body: String, scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TSPLG.pt(4, scale: s)) {
            Text(title)
                .font(.system(size: TSPLG.pt(10, scale: s), weight: .heavy))
                .foregroundStyle(TSPLG.cardSub)
            Text(body)
                .font(.system(size: TSPLG.pt(14, scale: s), weight: .heavy))
                .foregroundStyle(TSPLG.cardInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, TSPLG.pt(10, scale: s))
        .padding(.vertical, TSPLG.pt(8, scale: s))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: TSPLG.pt(10, scale: s), style: .continuous)
                .fill(Color(red: 0.96, green: 0.98, blue: 1.0))
        )
    }

    private func wizardEditableInfoBlock(title: String, text: Binding<String>, scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TSPLG.pt(4, scale: s)) {
            Text(title)
                .font(.system(size: TSPLG.pt(10, scale: s), weight: .heavy))
                .foregroundStyle(TSPLG.cardSub)
            TextField("点击编辑内容…", text: text, axis: .vertical)
                .font(.system(size: TSPLG.pt(14, scale: s), weight: .heavy))
                .foregroundStyle(TSPLG.cardInk)
                .lineLimit(2 ... 6)
                .textFieldStyle(.plain)
                .focused($wizardEditableFocused)
        }
        .padding(.horizontal, TSPLG.pt(10, scale: s))
        .padding(.vertical, TSPLG.pt(8, scale: s))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: TSPLG.pt(10, scale: s), style: .continuous)
                .fill(Color(red: 0.96, green: 0.98, blue: 1.0))
        )
    }

    private func wizardPrimaryButton(title: String, scale s: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: TSPLG.pt(14, scale: s), weight: .heavy))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: TSPLG.pt(40, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: TSPLG.pt(12, scale: s), style: .continuous)
                        .fill(TSPLG.primaryBlue)
                )
        }
        .buttonStyle(TSPLGPressStyle())
    }

    private func wizardSecondaryButton(title: String, scale s: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: TSPLG.pt(12, scale: s), weight: .semibold))
                .foregroundStyle(TSPLG.cardSub)
                .frame(maxWidth: .infinity)
                .frame(height: TSPLG.pt(34, scale: s))
        }
        .buttonStyle(.plain)
    }

    private func applySelectedVerificationTier() {
        guard let result = verificationResult else { return }
        let goal = selectedTier.goalText(in: result)
        aiPrimaryText = goal
        useCustom = false
        useAIPrimary = true
        selectedCategoryId = nil
        categories = SpecificGoalCategory.gridItems(
            vagueWish: vagueWish,
            territory: territoryName,
            aiSuggestions: [result.conservativeGoal, result.standardGoal, result.aggressiveGoal]
        )
    }

    @MainActor
    private func submitWizardFollowUp() async {
        let reply = followUpDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !reply.isEmpty else { return }

        isProcessingAccuracy = true
        wizardStep = .loading
        defer { isProcessingAccuracy = false }

        let mergedSupplement = [
            supplementInfo.trimmingCharacters(in: .whitespacesAndNewlines),
            reply,
        ]
        .filter { !$0.isEmpty }
        .joined(separator: "\n")

        let execution = await applicationIntent.verifyGoal(
            northStar: northStarResult,
            mainLine: verificationMainLine,
            supplement: mergedSupplement,
            territoryName: territoryName,
            resultCategory: resultCategory,
            source: "TerritoryPlanningSetSpecificGoalPage.followUp"
        )
        let result: VerificationGoalAIService.Result
        switch execution {
        case .success(let value):
            applicationAIErrorText = ""
            result = value
        case .failure(let error):
            applicationAIErrorText = applicationIntent.operationViewState.errorMessage ?? error.userMessage
            return
        }
        applyVerificationResult(result)
        followUpDraft = ""
        presentVerificationWizard(for: result)
    }

    @ViewBuilder
    private func verificationReviewFooter(scale s: CGFloat) -> some View {
        if verificationResult != nil, reviewPhase == .readyToProceed, !showVerificationWizard {
            Text("已确认验证目标，可进入当前位置。")
                .font(.system(size: TSPLG.pt(11, scale: s), weight: .semibold))
                .foregroundStyle(.white.opacity(0.88))
        }
    }

    private func verificationAccuracyButton(
        _ choice: VerificationGoalAIService.AccuracyChoice,
        scale s: CGFloat
    ) -> some View {
        Button {
            handleAccuracyChoice(choice)
        } label: {
            HStack(spacing: TSPLG.pt(8, scale: s)) {
                Text(choice.rawValue)
                    .font(.system(size: TSPLG.pt(12, scale: s), weight: .heavy))
                    .foregroundStyle(TSPLG.selectGreen)
                    .frame(width: TSPLG.pt(22, scale: s))
                Text(choice.title)
                    .font(.system(size: TSPLG.pt(12, scale: s), weight: .semibold))
                    .foregroundStyle(.white)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, TSPLG.pt(12, scale: s))
            .padding(.vertical, TSPLG.pt(10, scale: s))
            .background(
                RoundedRectangle(cornerRadius: TSPLG.pt(12, scale: s), style: .continuous)
                    .fill(Color.black.opacity(0.32))
            )
        }
        .buttonStyle(TSPLGPressStyle())
        .disabled(isProcessingAccuracy)
    }

    private func tweakInputPanel(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TSPLG.pt(8, scale: s)) {
            Text("你想调整哪一项？")
                .font(.system(size: TSPLG.pt(11, scale: s), weight: .semibold))
                .foregroundStyle(.white.opacity(0.92))
            HStack(spacing: TSPLG.pt(6, scale: s)) {
                ForEach(VerificationGoalAIService.TweakDimension.allCases) { dimension in
                    Button {
                        selectedTweakDimension = dimension
                    } label: {
                        Text(dimension.rawValue)
                            .font(.system(size: TSPLG.pt(11, scale: s), weight: .semibold))
                            .foregroundStyle(selectedTweakDimension == dimension ? .white : .white.opacity(0.82))
                            .padding(.horizontal, TSPLG.pt(10, scale: s))
                            .padding(.vertical, TSPLG.pt(6, scale: s))
                            .background(
                                Capsule().fill(
                                    selectedTweakDimension == dimension
                                        ? TSPLG.primaryBlue
                                        : Color.black.opacity(0.28)
                                )
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            TextField("补充微调说明…", text: $followUpDraft, axis: .vertical)
                .font(.system(size: TSPLG.pt(13, scale: s), weight: .medium))
                .lineLimit(1 ... 3)
                .padding(.horizontal, TSPLG.pt(10, scale: s))
                .padding(.vertical, TSPLG.pt(8, scale: s))
                .background(RoundedRectangle(cornerRadius: TSPLG.pt(10, scale: s)).fill(Color.white.opacity(0.92)))
                .focused($followUpFocused)
            submitFollowUpButton(title: "应用微调", scale: s) {
                Task { await submitAccuracyFollowUp(choice: .tweak) }
            }
        }
    }

    private func redefineInputPanel(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TSPLG.pt(8, scale: s)) {
            Text("你认为怎样才算这个结果在当前阶段被验证成立？")
                .font(.system(size: TSPLG.pt(11, scale: s), weight: .semibold))
                .foregroundStyle(.white.opacity(0.92))
            TextField("用一句话描述验证成立标准…", text: $followUpDraft, axis: .vertical)
                .font(.system(size: TSPLG.pt(13, scale: s), weight: .medium))
                .lineLimit(2 ... 4)
                .padding(.horizontal, TSPLG.pt(10, scale: s))
                .padding(.vertical, TSPLG.pt(8, scale: s))
                .background(RoundedRectangle(cornerRadius: TSPLG.pt(10, scale: s)).fill(Color.white.opacity(0.92)))
                .focused($followUpFocused)
            submitFollowUpButton(title: "重新设定验证目标", scale: s) {
                Task { await submitAccuracyFollowUp(choice: .wrong) }
            }
        }
    }

    private func submitFollowUpButton(title: String, scale s: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: TSPLG.pt(13, scale: s), weight: .heavy))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: TSPLG.pt(38, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: TSPLG.pt(12, scale: s), style: .continuous)
                        .fill(TSPLG.primaryBlue)
                )
        }
        .buttonStyle(TSPLGPressStyle())
        .disabled(isProcessingAccuracy || followUpDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }

    private func handleAccuracyChoice(_ choice: VerificationGoalAIService.AccuracyChoice) {
        guard let current = verificationResult else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()

        switch choice {
        case .correct:
            applyVerificationResult(current)
            useAIPrimary = true
            useCustom = false
            selectedCategoryId = nil
            reviewPhase = .readyToProceed
            showVerificationWizard = false
        case .tweak:
            followUpDraft = ""
            selectedTweakDimension = nil
            reviewPhase = .tweakInput
            wizardStep = .tweakInput
            showVerificationWizard = true
            followUpFocused = true
        case .wrong:
            followUpDraft = ""
            reviewPhase = .redefineInput
            wizardStep = .redefineInput
            showVerificationWizard = true
            followUpFocused = true
        }
    }

    @MainActor
    private func submitAccuracyFollowUp(choice: VerificationGoalAIService.AccuracyChoice) async {
        guard let current = verificationResult else { return }
        var reply = followUpDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        if choice == .tweak, let dimension = selectedTweakDimension {
            reply = "调整\(dimension.rawValue)：\(reply)"
        }
        guard !reply.isEmpty else { return }

        isProcessingAccuracy = true
        defer { isProcessingAccuracy = false }

        let execution = await applicationIntent.handleGoalAccuracyChoice(
            choice: choice,
            northStar: northStarResult,
            mainLine: verificationMainLine,
            supplement: supplementInfo,
            current: current,
            userReply: reply,
            territoryName: territoryName,
            resultCategory: resultCategory,
            source: "TerritoryPlanningSetSpecificGoalPage.accuracyChoice"
        )
        let updated: VerificationGoalAIService.Result
        switch execution {
        case .success(let value):
            applicationAIErrorText = ""
            updated = value
        case .failure(let error):
            applicationAIErrorText = applicationIntent.operationViewState.errorMessage ?? error.userMessage
            return
        }
        applyVerificationResult(updated)
        followUpDraft = ""
        selectedTweakDimension = nil
        reviewPhase = .awaitingAccuracy
        wizardStep = .accuracy
        showVerificationWizard = true
        UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.85)
    }

    private func refreshAIPrimary() {
        if let quick = quickDirectionResult?.recommendedDirection.trimmingCharacters(in: .whitespacesAndNewlines),
           !quick.isEmpty {
            aiPrimaryText = quick
        } else {
            let primary = aiPrimaryGoalRecommendation.trimmingCharacters(in: .whitespacesAndNewlines)
            if !primary.isEmpty {
                aiPrimaryText = primary
            } else if let first = aiGoalSuggestions.first?.trimmingCharacters(in: .whitespacesAndNewlines),
                      !first.isEmpty {
                aiPrimaryText = first
            } else if aiPrimaryText.isEmpty, let first = categories.first {
                aiPrimaryText = first.goalText
            }
        }

        guard !useCustom,
              initialSpecificGoal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !aiPrimaryText.isEmpty else { return }
        useAIPrimary = true
        selectedCategoryId = nil
    }

    // MARK: Background

    private func fullPageBackground(width: CGFloat, height: CGFloat, scale s: CGFloat) -> some View {
        let offsetY = TSPLG.pt(TSPLG.pageBgOffsetY, scale: s)
        return Group {
            if UIImage(named: TSPLG.pageBg) != nil {
                Image(TSPLG.pageBg)
                    .renderingMode(.original)
                    .interpolation(.high)
                    .resizable()
                    .scaledToFill()
                    .frame(width: width, height: width * (1844.0 / 853.0))
                    .offset(y: offsetY)
            } else {
                LinearGradient(
                    colors: [
                        Color(red: 0.42, green: 0.76, blue: 0.98),
                        Color(red: 0.22, green: 0.58, blue: 0.42)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
        .frame(width: width, height: height)
        .clipped()
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    // MARK: Top

    private func topChromeColumn(scale s: CGFloat, safeTop: CGFloat, width: CGFloat) -> some View {
        VStack(spacing: TSPLG.pt(TSPLG.progressBelowBackRow, scale: s)) {
            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: TSPLG.pt(16, scale: s), weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: TSPLG.pt(36, scale: s), height: TSPLG.pt(36, scale: s))
                        .background(Circle().fill(Color.black.opacity(0.28)))
                }
                .buttonStyle(TSPLGPressStyle())
                .contentShape(Circle())
                .accessibilityLabel("返回")
                Spacer(minLength: 0)
            }

            VStack(spacing: TSPLG.pt(6, scale: s)) {
                Text("\(currentStep)/\(totalSteps) \(stepLabel)")
                    .font(.system(size: TSPLG.pt(15, scale: s), weight: .semibold))
                    .foregroundStyle(.white)
                HStack(spacing: TSPLG.pt(6, scale: s)) {
                    ForEach(1 ... totalSteps, id: \.self) { step in
                        Circle()
                            .fill(step == currentStep ? TSPLG.progressActive : TSPLG.progressMuted)
                            .frame(
                                width: TSPLG.pt(step == currentStep ? 8 : 6, scale: s),
                                height: TSPLG.pt(step == currentStep ? 8 : 6, scale: s)
                            )
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, TSPLG.pt(14, scale: s))
        .padding(.top, safeTop + TSPLG.pt(TSPLG.topRowBelowSafe, scale: s))
        .frame(width: width)
    }

    private func heroTitleBlock(scale s: CGFloat, width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TSPLG.pt(5, scale: s)) {
            Text("做到什么程度，才算主线验证成功？")
                .font(.system(size: TSPLG.pt(24, scale: s), weight: .heavy))
                .foregroundStyle(TSPLG.heroTitle)
            Text("验证目标 = 怎么证明这条主线有效")
                .font(.system(size: TSPLG.pt(13, scale: s), weight: .semibold))
                .foregroundStyle(TSPLG.heroSub)
            Text("可验证、可量化，90天内有机会完成")
                .font(.system(size: TSPLG.pt(13, scale: s), weight: .semibold))
                .foregroundStyle(TSPLG.heroSub)
        }
        .padding(.horizontal, TSPLG.pt(14, scale: s))
        .padding(.top, TSPLG.pt(TSPLG.heroTitleBelowProgress, scale: s))
        .frame(width: width, height: TSPLG.pt(TSPLG.heroTextBlockHeight, scale: s), alignment: .topLeading)
    }

    private func mascotOverlay(scale s: CGFloat, safeTop: CGFloat, screenWidth: CGFloat) -> some View {
        Group {
            if isPathPage {
                HStack(alignment: .bottom, spacing: TSPLG.pt(6, scale: s)) {
                    mascotBubble(scale: s, tailOnRight: false)
                    Spacer(minLength: 0)
                }
                .frame(width: screenWidth * TSPLG.mascotMaxWidthRatio, alignment: .leading)
                .padding(.leading, TSPLG.pt(14, scale: s))
            } else {
                HStack(alignment: .bottom, spacing: TSPLG.pt(6, scale: s)) {
                    Spacer(minLength: 0)
                    mascotBubble(scale: s, tailOnRight: true)
                }
                .frame(width: screenWidth * 0.72, alignment: .trailing)
                .padding(.trailing, TSPLG.pt(14, scale: s))
            }
        }
        .padding(.top, safeTop + TSPLG.pt(TSPLG.mascotTopBelowSafe, scale: s))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
        .allowsHitTesting(false)
    }

    private func statusBadgeOverlay(scale s: CGFloat, safeTop: CGFloat, screenWidth: CGFloat) -> some View {
        Text(resolvedGoal == nil ? "验证目标 / 尚未选择" : "验证目标 / 已选择")
            .font(.system(size: TSPLG.pt(11, scale: s), weight: .semibold))
            .foregroundStyle(.white.opacity(0.92))
            .padding(.horizontal, TSPLG.pt(10, scale: s))
            .padding(.vertical, TSPLG.pt(5, scale: s))
            .background(Capsule(style: .continuous).fill(TSPLG.statusFill))
            .padding(.trailing, TSPLG.pt(14, scale: s))
            .padding(.top, safeTop + TSPLG.pt(TSPLG.statusTopBelowSafe, scale: s))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            .allowsHitTesting(false)
    }

    private func mascotBubble(scale s: CGFloat, tailOnRight: Bool = false) -> some View {
        let mascotSide = TSPLG.pt(TSPLG.mascotSize, scale: s)
        let bubble = Text(isPathPage
            ? "指挥官，先定清楚「做到什么程度算验证成功」！"
            : "指挥官，终点已经确认！现在需要设定验证目标，证明这条路值得继续投入。")
            .font(.system(size: TSPLG.pt(11, scale: s), weight: .semibold))
            .foregroundStyle(TSPLG.cardInk)
            .lineLimit(3)
            .minimumScaleFactor(0.82)
            .padding(.horizontal, TSPLG.pt(9, scale: s))
            .padding(.vertical, TSPLG.pt(8, scale: s))
            .background(
                RoundedRectangle(cornerRadius: TSPLG.pt(12, scale: s), style: .continuous)
                    .fill(Color.white)
            )
            .fixedSize(horizontal: false, vertical: true)

        let mascot = Group {
            if UIImage(named: TSPLG.mascot) != nil {
                Image(TSPLG.mascot)
                    .resizable()
                    .scaledToFit()
            } else {
                Image(systemName: "cloud.fill")
                    .font(.system(size: TSPLG.pt(48, scale: s)))
                    .foregroundStyle(.white.opacity(0.9))
            }
        }
        .frame(width: mascotSide, height: mascotSide)

        return HStack(alignment: .bottom, spacing: TSPLG.pt(6, scale: s)) {
            if tailOnRight {
                bubble
                mascot
            } else {
                mascot
                bubble
            }
        }
    }

    // MARK: - Verification Goal (Design 3/7)

    private func floatingStatusCardsOverlay(scale s: CGFloat, safeTop: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TSPLG.pt(TSPLG.floatingCardSpacing, scale: s)) {
            floatingStatusCard(
                title: "当前验证目标",
                value: currentVerificationGoalLabel,
                showsCheckmark: false,
                isPending: currentVerificationGoalLabel == "尚未设定",
                scale: s
            )
        }
        .padding(.leading, TSPLG.pt(14, scale: s))
        .padding(.top, safeTop + TSPLG.pt(TSPLG.floatingCardsTopBelowSafe, scale: s))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .allowsHitTesting(false)
    }

    private func floatingStatusCard(
        title: String,
        value: String,
        showsCheckmark: Bool,
        isPending: Bool = false,
        scale s: CGFloat
    ) -> some View {
        HStack(spacing: TSPLG.pt(8, scale: s)) {
            Image(systemName: isPending ? "flag" : "mountain.2.fill")
                .font(.system(size: TSPLG.pt(14, scale: s), weight: .bold))
                .foregroundStyle(isPending ? .white.opacity(0.55) : TSPLG.selectGreen.opacity(0.9))

            VStack(alignment: .leading, spacing: TSPLG.pt(2, scale: s)) {
                Text(title)
                    .font(.system(size: TSPLG.pt(10, scale: s), weight: .semibold))
                    .foregroundStyle(.white.opacity(0.78))
                Text(value)
                    .font(.system(size: TSPLG.pt(13, scale: s), weight: .heavy))
                    .foregroundStyle(isPending ? .white.opacity(0.62) : .white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if showsCheckmark {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: TSPLG.pt(18, scale: s), weight: .bold))
                    .foregroundStyle(TSPLG.selectGreen)
            }
        }
        .padding(.horizontal, TSPLG.pt(10, scale: s))
        .padding(.vertical, TSPLG.pt(8, scale: s))
        .frame(maxWidth: TSPLG.pt(168, scale: s), alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: TSPLG.pt(12, scale: s), style: .continuous)
                .fill(TSPLG.floatingCardFill)
        )
        .overlay {
            if isPending {
                RoundedRectangle(cornerRadius: TSPLG.pt(12, scale: s), style: .continuous)
                    .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    .foregroundStyle(.white.opacity(0.35))
            }
        }
    }

    private func difficultySelectionPanel(scale s: CGFloat) -> some View {
        let panelR = TSPLG.pt(TSPLG.mainPanelRadius, scale: s)

        return VStack(alignment: .leading, spacing: TSPLG.pt(8, scale: s)) {
            HStack(spacing: TSPLG.pt(4, scale: s)) {
                Text("选择你的验证目标难度")
                    .font(.system(size: TSPLG.pt(15, scale: s), weight: .heavy))
                    .foregroundStyle(TSPLG.cardInk)
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    Image(systemName: "info.circle")
                        .font(.system(size: TSPLG.pt(13, scale: s), weight: .semibold))
                        .foregroundStyle(TSPLG.cardSub)
                }
                .buttonStyle(.plain)
                Spacer(minLength: 0)
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    openCustomVerificationGoalSheet()
                } label: {
                    HStack(spacing: TSPLG.pt(4, scale: s)) {
                        Image(systemName: "pencil.line")
                            .font(.system(size: TSPLG.pt(11, scale: s), weight: .bold))
                        Text("自定义")
                            .font(.system(size: TSPLG.pt(12, scale: s), weight: .heavy))
                    }
                    .foregroundStyle(TSPLG.primaryBlue)
                    .padding(.horizontal, TSPLG.pt(10, scale: s))
                    .padding(.vertical, TSPLG.pt(5, scale: s))
                    .background(
                        Capsule(style: .continuous)
                            .fill(TSPLG.tierStandardSoft)
                    )
                    .overlay(
                        Capsule(style: .continuous)
                            .stroke(TSPLG.primaryBlue.opacity(0.28), lineWidth: 1)
                    )
                }
                .buttonStyle(TSPLGPressStyle())
            }

            if isLoadingVerification {
                HStack(spacing: TSPLG.pt(8, scale: s)) {
                    ProgressView()
                        .tint(TSPLG.tierStandard)
                    Text("正在生成验证目标建议…")
                        .font(.system(size: TSPLG.pt(12, scale: s), weight: .medium))
                        .foregroundStyle(TSPLG.cardSub)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, TSPLG.pt(18, scale: s))
            } else {
                VStack(spacing: TSPLG.pt(6, scale: s)) {
                    ForEach(VerificationGoalTier.allCases) { tier in
                        difficultyTierCard(tier: tier, scale: s)
                    }
                }
            }
        }
        .padding(.horizontal, TSPLG.pt(TSPLG.cardInnerPadding + 2, scale: s))
        .padding(.vertical, TSPLG.pt(TSPLG.cardInnerPadding + 4, scale: s))
        .background {
            InsightPanelChrome.mainCardBackground(cornerRadius: panelR, scale: s)
        }
    }

    private func difficultyTierCard(tier: VerificationGoalTier, scale s: CGFloat) -> some View {
        let selected = selectedTier == tier
        let accent = tier.accentColor
        let tileR = TSPLG.pt(12, scale: s)

        return HStack(alignment: .top, spacing: TSPLG.pt(8, scale: s)) {
            tierMountainIcon(tier: tier, scale: s)

            VStack(alignment: .leading, spacing: TSPLG.pt(4, scale: s)) {
                HStack(spacing: TSPLG.pt(6, scale: s)) {
                    Text(tier.label)
                        .font(.system(size: TSPLG.pt(10, scale: s), weight: .heavy))
                        .foregroundStyle(accent)
                        .padding(.horizontal, TSPLG.pt(6, scale: s))
                        .padding(.vertical, TSPLG.pt(2, scale: s))
                        .background(
                            Capsule(style: .continuous)
                                .fill(tier.softFill)
                        )
                    Spacer(minLength: 0)
                    Text(tier.recommendTag)
                        .font(.system(size: TSPLG.pt(9, scale: s), weight: .semibold))
                        .foregroundStyle(accent.opacity(0.88))
                }

                TextField("输入验证目标…", text: tierGoalDraftBinding(for: tier), axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(.system(size: TSPLG.pt(14, scale: s), weight: .heavy))
                    .foregroundStyle(TSPLG.cardInk)
                    .lineLimit(1 ... 3)
                    .textInputAutocapitalization(.never)
                    .focused($focusedTierField, equals: tier)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        selectedTier = tier
                    }

                Text(tier.subtitle)
                    .font(.system(size: TSPLG.pt(10, scale: s), weight: .medium))
                    .foregroundStyle(TSPLG.cardSub)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button {
                selectedTier = tier
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            } label: {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: TSPLG.pt(20, scale: s), weight: .bold))
                    .foregroundStyle(selected ? accent : TSPLG.cardSub.opacity(0.35))
            }
            .buttonStyle(.plain)
            .padding(.top, TSPLG.pt(2, scale: s))
        }
        .padding(.horizontal, TSPLG.pt(10, scale: s))
        .padding(.vertical, TSPLG.pt(8, scale: s))
        .background(
            RoundedRectangle(cornerRadius: tileR, style: .continuous)
                .fill(selected ? tier.softFill.opacity(0.55) : Color.white.opacity(0.96))
        )
        .overlay(
            RoundedRectangle(cornerRadius: tileR, style: .continuous)
                .stroke(selected ? accent : InsightPanelChrome.innerStroke, lineWidth: selected ? 2 : 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: tileR, style: .continuous))
        .onTapGesture {
            selectedTier = tier
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }

    private func tierMountainIcon(tier: VerificationGoalTier, scale s: CGFloat) -> some View {
        let accent = tier.accentColor
        return ZStack(alignment: .bottom) {
            Image(systemName: "mountain.2.fill")
                .font(.system(size: TSPLG.pt(18, scale: s), weight: .bold))
                .foregroundStyle(
                    LinearGradient(
                        colors: [accent.opacity(0.92), accent],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            Image(systemName: "flag.fill")
                .font(.system(size: TSPLG.pt(7, scale: s), weight: .bold))
                .foregroundStyle(accent)
                .offset(y: -TSPLG.pt(10, scale: s))
        }
        .frame(width: TSPLG.pt(28, scale: s), height: TSPLG.pt(28, scale: s))
    }

    private func standardRecommendationPanel(scale s: CGFloat) -> some View {
        let panelR = TSPLG.pt(14, scale: s)
        let reasons = standardRecommendationReasons

        return VStack(alignment: .leading, spacing: TSPLG.pt(8, scale: s)) {
            HStack(spacing: TSPLG.pt(6, scale: s)) {
                Image(systemName: "lightbulb.fill")
                    .font(.system(size: TSPLG.pt(12, scale: s), weight: .bold))
                    .foregroundStyle(Color(red: 0.98, green: 0.82, blue: 0.22))
                Text("为什么推荐标准版？")
                    .font(.system(size: TSPLG.pt(12, scale: s), weight: .heavy))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: TSPLG.pt(6, scale: s)) {
                ForEach(Array(reasons.enumerated()), id: \.offset) { _, reason in
                    HStack(alignment: .top, spacing: TSPLG.pt(6, scale: s)) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: TSPLG.pt(11, scale: s), weight: .bold))
                            .foregroundStyle(TSPLG.tierStandard)
                            .padding(.top, TSPLG.pt(1, scale: s))
                        Text(reason)
                            .font(.system(size: TSPLG.pt(11, scale: s), weight: .medium))
                            .foregroundStyle(.white.opacity(0.92))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .padding(.horizontal, TSPLG.pt(12, scale: s))
        .padding(.vertical, TSPLG.pt(10, scale: s))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: panelR, style: .continuous)
                .fill(TSPLG.recommendPanelFill)
        )
    }

    @ViewBuilder
    private func customVerificationGoalSheet() -> some View {
        let w = UIScreen.main.bounds.width
        let s = TSPLG.s(w)
        let trimmed = customVerificationDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let tier = selectedTier
        let accent = tier.accentColor
        let innerR = TSPLG.pt(14, scale: s)
        let sheetHeight = TSPLG.pt(430, scale: s) + max(AppSafeAreaInset.keyWindowBottom(), TSPLG.pt(8, scale: s))

        VStack(spacing: 0) {
            Capsule()
                .fill(Color(red: 0.78, green: 0.84, blue: 0.92))
                .frame(width: TSPLG.pt(40, scale: s), height: TSPLG.pt(5, scale: s))
                .padding(.top, TSPLG.pt(10, scale: s))
                .padding(.bottom, TSPLG.pt(16, scale: s))

            VStack(alignment: .leading, spacing: TSPLG.pt(14, scale: s)) {
                HStack(alignment: .center, spacing: TSPLG.pt(10, scale: s)) {
                    ZStack {
                        RoundedRectangle(cornerRadius: TSPLG.pt(12, scale: s), style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [tier.softFill, Color.white.opacity(0.96)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: TSPLG.pt(46, scale: s), height: TSPLG.pt(46, scale: s))
                        Image(systemName: "flag.checkered")
                            .font(.system(size: TSPLG.pt(20, scale: s), weight: .bold))
                            .foregroundStyle(accent)
                    }

                    VStack(alignment: .leading, spacing: TSPLG.pt(4, scale: s)) {
                        Text("自定义验证目标")
                            .font(.system(size: TSPLG.pt(18, scale: s), weight: .heavy))
                            .foregroundStyle(TSPLG.cardInk)
                        HStack(spacing: TSPLG.pt(6, scale: s)) {
                            Text(tier.label)
                                .font(.system(size: TSPLG.pt(10, scale: s), weight: .heavy))
                                .foregroundStyle(accent)
                                .padding(.horizontal, TSPLG.pt(7, scale: s))
                                .padding(.vertical, TSPLG.pt(2, scale: s))
                                .background(Capsule(style: .continuous).fill(tier.softFill))
                            Text(tier.subtitle)
                                .font(.system(size: TSPLG.pt(10, scale: s), weight: .medium))
                                .foregroundStyle(TSPLG.cardSub)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                        }
                    }

                    Spacer(minLength: 0)

                    Button {
                        showCustomVerificationGoalSheet = false
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: TSPLG.pt(11, scale: s), weight: .bold))
                            .foregroundStyle(TSPLG.cardSub)
                            .frame(width: TSPLG.pt(30, scale: s), height: TSPLG.pt(30, scale: s))
                            .background(Circle().fill(Color(red: 0.94, green: 0.96, blue: 0.98)))
                    }
                    .buttonStyle(.plain)
                }

                ZStack(alignment: .topLeading) {
                    if trimmed.isEmpty {
                        Text("例如：在 30 天内获得 3 笔真实付款，总金额超过 500 元")
                            .font(.system(size: TSPLG.pt(14, scale: s), weight: .medium))
                            .foregroundStyle(TSPLG.cardSub.opacity(0.55))
                            .padding(.horizontal, TSPLG.pt(14, scale: s))
                            .padding(.vertical, TSPLG.pt(14, scale: s))
                            .allowsHitTesting(false)
                    }

                    TextEditor(text: $customVerificationDraft)
                        .font(.system(size: TSPLG.pt(15, scale: s), weight: .semibold))
                        .foregroundStyle(TSPLG.cardInk)
                        .scrollContentBackground(.hidden)
                        .padding(.horizontal, TSPLG.pt(10, scale: s))
                        .padding(.vertical, TSPLG.pt(8, scale: s))
                        .frame(minHeight: TSPLG.pt(108, scale: s), maxHeight: TSPLG.pt(132, scale: s))
                        .focused($customVerificationFocused)
                }
                .background {
                    InsightPanelChrome.innerPanelBackground(cornerRadius: innerR)
                }
                .overlay(
                    RoundedRectangle(cornerRadius: innerR, style: .continuous)
                        .stroke(accent.opacity(customVerificationFocused ? 0.55 : 0.22), lineWidth: customVerificationFocused ? 2 : 1)
                )

                HStack(alignment: .top, spacing: TSPLG.pt(8, scale: s)) {
                    Image(systemName: "lightbulb.fill")
                        .font(.system(size: TSPLG.pt(12, scale: s), weight: .bold))
                        .foregroundStyle(Color(red: 0.98, green: 0.82, blue: 0.22))
                        .padding(.top, TSPLG.pt(1, scale: s))
                    Text("写清楚时间、数量和可观察结果，AI 才能准确判断你是否在靠近目标。")
                        .font(.system(size: TSPLG.pt(11, scale: s), weight: .semibold))
                        .foregroundStyle(TSPLG.cardSub)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, TSPLG.pt(12, scale: s))
                .padding(.vertical, TSPLG.pt(10, scale: s))
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: TSPLG.pt(12, scale: s), style: .continuous)
                        .fill(Color(red: 0.94, green: 0.97, blue: 1.0))
                )

                HStack(spacing: TSPLG.pt(10, scale: s)) {
                    Button {
                        showCustomVerificationGoalSheet = false
                    } label: {
                        Text("取消")
                            .font(.system(size: TSPLG.pt(15, scale: s), weight: .heavy))
                            .foregroundStyle(TSPLG.cardSub)
                            .frame(maxWidth: .infinity)
                            .frame(height: TSPLG.pt(44, scale: s))
                            .background(
                                RoundedRectangle(cornerRadius: TSPLG.pt(14, scale: s), style: .continuous)
                                    .fill(Color.white)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: TSPLG.pt(14, scale: s), style: .continuous)
                                    .stroke(Color(red: 0.86, green: 0.90, blue: 0.94), lineWidth: 1)
                            )
                    }
                    .buttonStyle(TSPLGPressStyle())

                    Button {
                        confirmCustomVerificationGoal()
                    } label: {
                        Text("确认使用")
                            .font(.system(size: TSPLG.pt(15, scale: s), weight: .heavy))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: TSPLG.pt(44, scale: s))
                            .background(
                                RoundedRectangle(cornerRadius: TSPLG.pt(14, scale: s), style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: trimmed.isEmpty
                                                ? [TSPLG.primaryDisabled, TSPLG.primaryDisabled]
                                                : [Color(red: 0.30, green: 0.57, blue: 0.97), TSPLG.primaryBlue],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                            )
                            .shadow(color: trimmed.isEmpty ? .clear : TSPLG.primaryBlue.opacity(0.28), radius: TSPLG.pt(8, scale: s), y: TSPLG.pt(4, scale: s))
                    }
                    .buttonStyle(TSPLGPressStyle())
                    .disabled(trimmed.isEmpty)
                }
            }
            .padding(.horizontal, TSPLG.pt(18, scale: s))
            .padding(.bottom, max(AppSafeAreaInset.keyWindowBottom(), TSPLG.pt(12, scale: s)))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.98, green: 0.99, blue: 1.0),
                    Color(red: 0.94, green: 0.97, blue: 1.0),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .presentationDetents([.height(sheetHeight)])
        .presentationDragIndicator(.hidden)
        .presentationCornerRadius(TSPLG.pt(22, scale: s))
        .presentationBackground {
            LinearGradient(
                colors: [
                    Color(red: 0.98, green: 0.99, blue: 1.0),
                    Color(red: 0.94, green: 0.97, blue: 1.0),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }

    private func verificationGoalConfirmButton(scale s: CGFloat) -> some View {
        let enabled = resolvedGoal != nil && !isLoadingVerification
        return Button {
            guard let goal = resolvedGoal else { return }
            UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.9)
            commitSelectedVerificationGoal(goal)
            onConfirm(goal)
        } label: {
            Text("确认验证目标，继续下一步 →")
                .font(.system(size: TSPLG.pt(17, scale: s), weight: .heavy))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: TSPLG.pt(42, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: TSPLG.pt(16, scale: s), style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: enabled
                                    ? [Color(red: 0.30, green: 0.57, blue: 0.97), TSPLG.primaryBlue]
                                    : [TSPLG.primaryDisabled, TSPLG.primaryDisabled],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                )
                .shadow(color: enabled ? TSPLG.primaryBlue.opacity(0.3) : .clear, radius: TSPLG.pt(8, scale: s), y: TSPLG.pt(4, scale: s))
        }
        .buttonStyle(TSPLGPressStyle())
        .disabled(!enabled)
    }

    private func commitSelectedVerificationGoal(_ goal: String) {
        aiPrimaryText = goal
        useCustom = false
        useAIPrimary = true
        selectedCategoryId = nil
        reviewPhase = .readyToProceed

        if var current = verificationResult {
            let conservative = conservativeGoalDraft.trimmingCharacters(in: .whitespacesAndNewlines)
            let standard = standardGoalDraft.trimmingCharacters(in: .whitespacesAndNewlines)
            let aggressive = aggressiveGoalDraft.trimmingCharacters(in: .whitespacesAndNewlines)
            let patched = VerificationGoalAIService.Result(
                validatedResult: current.validatedResult,
                evidenceNeeded: current.evidenceNeeded,
                goalType: current.goalType,
                recommendedGoal: goal,
                whyReasons: current.whyReasons,
                conservativeGoal: conservative.isEmpty ? current.conservativeGoal : conservative,
                standardGoal: standard.isEmpty ? current.standardGoal : standard,
                aggressiveGoal: aggressive.isEmpty ? current.aggressiveGoal : aggressive,
                accuracyPrompt: current.accuracyPrompt,
                needsFollowUp: current.needsFollowUp,
                followUpQuestion: current.followUpQuestion,
                canProceed: true
            )
            verificationResult = patched
        }
    }

    // MARK: AI Card

    private func aiRecommendCard(scale s: CGFloat) -> some View {
        let panelR = TSPLG.pt(TSPLG.mainPanelRadius, scale: s)
        let gridSpacing = TSPLG.pt(5, scale: s)

        return VStack(alignment: .leading, spacing: TSPLG.pt(6, scale: s)) {
            HStack(alignment: .firstTextBaseline, spacing: TSPLG.pt(4, scale: s)) {
                Text("AI 推荐验证目标")
                    .font(.system(size: TSPLG.pt(16, scale: s), weight: .heavy))
                    .foregroundStyle(TSPLG.cardInk)
                Text("免费版")
                    .font(.system(size: TSPLG.pt(9, scale: s), weight: .heavy))
                    .foregroundStyle(TSPLG.freeGreen)
                    .padding(.horizontal, TSPLG.pt(5, scale: s))
                    .padding(.vertical, TSPLG.pt(1, scale: s))
                    .background(Capsule().fill(Color(red: 0.90, green: 0.98, blue: 0.93)))
                Text("（基于刚才对话）")
                    .font(.system(size: TSPLG.pt(11, scale: s), weight: .medium))
                    .foregroundStyle(TSPLG.cardSub)
            }

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: gridSpacing),
                    GridItem(.flexible(), spacing: gridSpacing),
                ],
                spacing: gridSpacing
            ) {
                ForEach(categories) { item in
                    categoryGridTile(item, scale: s)
                }
            }

            aiPrimaryTile(scale: s)
        }
        .padding(.horizontal, TSPLG.pt(TSPLG.cardInnerPadding, scale: s))
        .padding(.vertical, TSPLG.pt(TSPLG.cardInnerPadding, scale: s))
        .background {
            InsightPanelChrome.mainCardBackground(cornerRadius: panelR, scale: s)
        }
    }

    @ViewBuilder
    private func vagueWishCard(scale s: CGFloat) -> some View {
        let wish = vagueWish.trimmingCharacters(in: .whitespacesAndNewlines)
        if !wish.isEmpty {
            VStack(alignment: .leading, spacing: TSPLG.pt(4, scale: s)) {
                Text("想达到的结果")
                    .font(.system(size: TSPLG.pt(11, scale: s), weight: .semibold))
                    .foregroundStyle(TSPLG.cardSub)
                Text(wish)
                    .font(.system(size: TSPLG.pt(14, scale: s), weight: .heavy))
                    .foregroundStyle(TSPLG.cardInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, TSPLG.pt(TSPLG.cardInnerPadding, scale: s))
            .padding(.vertical, TSPLG.pt(TSPLG.cardInnerPadding, scale: s))
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                InsightPanelChrome.mainCardBackground(cornerRadius: TSPLG.pt(TSPLG.mainPanelRadius, scale: s), scale: s)
            }
        }
    }

    private func aiFocusSummaryCard(_ record: QuickDirectionRecord, scale s: CGFloat) -> some View {
        let vague = firstNonEmpty(vagueWish, record.currentState)
        let specific = record.recommendedDirection.trimmingCharacters(in: .whitespacesAndNewlines)
        let panelR = TSPLG.pt(TSPLG.mainPanelRadius, scale: s)

        return VStack(alignment: .leading, spacing: TSPLG.pt(6, scale: s)) {
            HStack(spacing: TSPLG.pt(6, scale: s)) {
                Image(systemName: "scope")
                    .font(.system(size: TSPLG.pt(12, scale: s), weight: .bold))
                    .foregroundStyle(TSPLG.proGold)
                Text("AI 目标聚焦结果")
                    .font(.system(size: TSPLG.pt(13, scale: s), weight: .heavy))
                    .foregroundStyle(TSPLG.cardInk)
                Spacer(minLength: 0)
                Text("Pro")
                    .font(.system(size: TSPLG.pt(9, scale: s), weight: .heavy))
                    .foregroundStyle(.white)
                    .padding(.horizontal, TSPLG.pt(5, scale: s))
                    .padding(.vertical, TSPLG.pt(1, scale: s))
                    .background(Capsule().fill(TSPLG.proBadgeFill))
            }

            if !vague.isEmpty, !specific.isEmpty {
                HStack(alignment: .firstTextBaseline, spacing: TSPLG.pt(4, scale: s)) {
                    Text(vague)
                        .font(.system(size: TSPLG.pt(12, scale: s), weight: .semibold))
                        .foregroundStyle(TSPLG.cardSub)
                    Image(systemName: "arrow.right")
                        .font(.system(size: TSPLG.pt(10, scale: s), weight: .bold))
                        .foregroundStyle(TSPLG.primaryBlue)
                    Text(specific)
                        .font(.system(size: TSPLG.pt(12, scale: s), weight: .heavy))
                        .foregroundStyle(TSPLG.cardInk)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if !record.firstFlag.isEmpty {
                HStack(alignment: .top, spacing: TSPLG.pt(6, scale: s)) {
                    Image(systemName: "flag.checkered")
                        .font(.system(size: TSPLG.pt(11, scale: s), weight: .bold))
                        .foregroundStyle(TSPLG.selectGreen)
                    Text("今日第一旗：\(record.firstFlag)")
                        .font(.system(size: TSPLG.pt(11, scale: s), weight: .medium))
                        .foregroundStyle(TSPLG.cardSub)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(.horizontal, TSPLG.pt(TSPLG.cardInnerPadding, scale: s))
        .padding(.vertical, TSPLG.pt(TSPLG.cardInnerPadding, scale: s))
        .background {
            InsightPanelChrome.mainCardBackground(cornerRadius: panelR, scale: s)
        }
    }

    @ViewBuilder
    private func proFocusCard(scale s: CGFloat) -> some View {
        if onRequestQuickDirection != nil {
            let innerR = TSPLG.pt(TSPLG.tileRadius, scale: s)
            let panelR = TSPLG.pt(TSPLG.mainPanelRadius, scale: s)

            VStack(alignment: .leading, spacing: TSPLG.pt(6, scale: s)) {
                HStack(spacing: TSPLG.pt(6, scale: s)) {
                    Text("Pro 版")
                        .font(.system(size: TSPLG.pt(10, scale: s), weight: .heavy))
                        .foregroundStyle(.white)
                        .padding(.horizontal, TSPLG.pt(6, scale: s))
                        .padding(.vertical, TSPLG.pt(2, scale: s))
                        .background(Capsule().fill(TSPLG.proBadgeFill))
                    Text("AI 帮你聚焦")
                        .font(.system(size: TSPLG.pt(14, scale: s), weight: .heavy))
                        .foregroundStyle(TSPLG.cardInk)
                }

                Text(isPathPage
                    ? "最多 2 轮问答，把具体目标收成可执行的路径。"
                    : "最多 2 轮问答，把模糊结果收成 90 天内可验证的具体目标。")
                    .font(.system(size: TSPLG.pt(11, scale: s), weight: .medium))
                    .foregroundStyle(TSPLG.cardSub)
                    .fixedSize(horizontal: false, vertical: true)

                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    onRequestQuickDirection?()
                } label: {
                    HStack(spacing: TSPLG.pt(6, scale: s)) {
                        Image(systemName: "scope")
                            .font(.system(size: TSPLG.pt(12, scale: s), weight: .bold))
                            .foregroundStyle(TSPLG.proGold)
                        Text("AI 目标聚焦")
                            .font(.system(size: TSPLG.pt(13, scale: s), weight: .heavy))
                            .foregroundStyle(TSPLG.cardInk)
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(.system(size: TSPLG.pt(11, scale: s), weight: .bold))
                            .foregroundStyle(TSPLG.cardSub)
                    }
                    .padding(.horizontal, TSPLG.pt(10, scale: s))
                    .padding(.vertical, TSPLG.pt(10, scale: s))
                    .background(
                        RoundedRectangle(cornerRadius: innerR, style: .continuous)
                            .fill(Color(red: 1.0, green: 0.98, blue: 0.92))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: innerR, style: .continuous)
                            .stroke(Color(red: 0.92, green: 0.78, blue: 0.42).opacity(0.55), lineWidth: 1)
                    )
                }
                .buttonStyle(TSPLGPressStyle())
            }
            .padding(.horizontal, TSPLG.pt(TSPLG.cardInnerPadding, scale: s))
            .padding(.vertical, TSPLG.pt(TSPLG.cardInnerPadding, scale: s))
            .background {
                InsightPanelChrome.mainCardBackground(cornerRadius: panelR, scale: s)
            }
        }
    }

    private func goalPreview(scale s: CGFloat) -> some View {
        let goal = resolvedGoal ?? (isPathPage ? "（选择路径后显示）" : "（选择推荐、填写或 AI 聚焦后显示）")
        return VStack(alignment: .leading, spacing: TSPLG.pt(5, scale: s)) {
            Text(isPathPage ? "已选择路径：" : "已选择具体目标：")
                .font(.system(size: TSPLG.pt(11, scale: s), weight: .semibold))
                .foregroundStyle(.white.opacity(0.76))
            Text(goal)
                .font(.system(size: TSPLG.pt(14, scale: s), weight: .heavy))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, TSPLG.pt(TSPLG.cardInnerPadding, scale: s))
        .padding(.vertical, TSPLG.pt(6, scale: s))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: TSPLG.pt(10, scale: s), style: .continuous)
                .fill(TSPLG.tipFill)
        )
    }

    private func firstNonEmpty(_ values: String...) -> String {
        values
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty } ?? ""
    }

    private func categoryGridTile(_ item: SpecificGoalCategory, scale s: CGFloat) -> some View {
        let selected = !useCustom && !useAIPrimary && selectedCategoryId == item.id
        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            useCustom = false
            useAIPrimary = false
            selectedCategoryId = item.id
            customFocused = false
            markGoalSelected()
        } label: {
            let tileR = TSPLG.pt(TSPLG.tileRadius, scale: s)
            VStack(alignment: .leading, spacing: TSPLG.pt(5, scale: s)) {
                HStack(alignment: .top, spacing: TSPLG.pt(5, scale: s)) {
                    Image(systemName: item.sfSymbol)
                        .font(.system(size: TSPLG.pt(13, scale: s), weight: .bold))
                        .foregroundStyle(item.symbolColors.first ?? TSPLG.primaryBlue)
                    Spacer(minLength: 0)
                    if selected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: TSPLG.pt(15, scale: s), weight: .bold))
                            .foregroundStyle(TSPLG.selectGreen)
                    }
                }

                Text(item.title)
                    .font(.system(size: TSPLG.pt(12, scale: s), weight: .heavy))
                    .foregroundStyle(TSPLG.cardInk)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Text(item.subtitle)
                    .font(.system(size: TSPLG.pt(11, scale: s), weight: .medium))
                    .foregroundStyle(TSPLG.cardSub)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, TSPLG.pt(7, scale: s))
            .padding(.vertical, TSPLG.pt(6, scale: s))
            .frame(maxWidth: .infinity, minHeight: TSPLG.pt(TSPLG.gridTileMinH, scale: s), alignment: .topLeading)
            .background {
                RoundedRectangle(cornerRadius: tileR, style: .continuous)
                    .fill(Color.white.opacity(selected ? 1 : 0.76))
            }
            .overlay(
                RoundedRectangle(cornerRadius: tileR, style: .continuous)
                    .stroke(selected ? TSPLG.selectGreen : InsightPanelChrome.innerStroke.opacity(0.7), lineWidth: selected ? TSPLG.pt(2, scale: s) : 1)
            )
        }
        .buttonStyle(TSPLGPressStyle())
    }

    private func aiPrimaryTile(scale s: CGFloat) -> some View {
        let selected = !useCustom && useAIPrimary
        let goal = aiPrimaryText.trimmingCharacters(in: .whitespacesAndNewlines)
        let displayGoal = goal.isEmpty ? "（等待 AI 整理推荐…）" : goal

        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            useCustom = false
            useAIPrimary = true
            selectedCategoryId = nil
            customFocused = false
            markGoalSelected()
        } label: {
            let tileR = TSPLG.pt(TSPLG.tileRadius, scale: s)
            HStack(alignment: .center, spacing: TSPLG.pt(10, scale: s)) {
                VStack(alignment: .leading, spacing: TSPLG.pt(5, scale: s)) {
                    HStack(spacing: TSPLG.pt(6, scale: s)) {
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [Color(red: 0.30, green: 0.57, blue: 0.97), TSPLG.primaryBlue],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: TSPLG.pt(24, scale: s), height: TSPLG.pt(24, scale: s))
                            Text("AI")
                                .font(.system(size: TSPLG.pt(10, scale: s), weight: .heavy))
                                .foregroundStyle(.white)
                        }
                        Text("AI 推荐")
                            .font(.system(size: TSPLG.pt(12, scale: s), weight: .heavy))
                            .foregroundStyle(TSPLG.primaryBlue)
                    }

                    Text(displayGoal)
                        .font(.system(size: TSPLG.pt(15, scale: s), weight: .heavy))
                        .foregroundStyle(TSPLG.cardInk)
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)
                        .minimumScaleFactor(0.82)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Text(aiPrimaryCaption)
                        .font(.system(size: TSPLG.pt(11, scale: s), weight: .medium))
                        .foregroundStyle(TSPLG.cardSub)
                        .lineLimit(1)
                        .minimumScaleFactor(0.86)
                }

                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: TSPLG.pt(23, scale: s), weight: .bold))
                    .foregroundStyle(selected ? TSPLG.selectGreen : TSPLG.cardSub.opacity(0.36))
            }
            .padding(.horizontal, TSPLG.pt(10, scale: s))
            .padding(.vertical, TSPLG.pt(8, scale: s))
            .frame(maxWidth: .infinity, minHeight: TSPLG.pt(TSPLG.fullTileMinH, scale: s), alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: tileR, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white,
                                Color(red: 0.93, green: 0.97, blue: 1.0)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
            .overlay(
                RoundedRectangle(cornerRadius: tileR, style: .continuous)
                    .stroke(selected ? TSPLG.selectGreen : Color(red: 0.74, green: 0.86, blue: 0.98), lineWidth: TSPLG.pt(selected ? 2 : 1, scale: s))
            )
            .shadow(color: selected ? TSPLG.selectGreen.opacity(0.12) : .clear, radius: TSPLG.pt(8, scale: s), y: TSPLG.pt(4, scale: s))
        }
        .buttonStyle(TSPLGPressStyle())
        .disabled(goal.isEmpty)
    }

    private var aiPrimaryCaption: String {
        let reason = aiRecommendedGoalReason.trimmingCharacters(in: .whitespacesAndNewlines)
        if !reason.isEmpty {
            return reason
        }
        if isPathPage {
            return "根据验证目标与当前主线整理阶段路径"
        }
        if quickDirectionResult != nil {
            return "根据 AI 目标聚焦整理"
        }
        if !aiGoalSuggestions.isEmpty || !aiPrimaryGoalRecommendation.isEmpty {
            return "验证目标设计师推荐"
        }
        let wish = vagueWish.trimmingCharacters(in: .whitespacesAndNewlines)
        return wish.isEmpty ? "根据领地与当前主线整理" : "根据当前主线整理验证标准"
    }

    // MARK: Custom

    private func customGoalCard(scale s: CGFloat) -> some View {
        let panelR = TSPLG.pt(TSPLG.mainPanelRadius, scale: s)
        let innerR = TSPLG.pt(TSPLG.tileRadius, scale: s)

        return VStack(alignment: .leading, spacing: TSPLG.pt(8, scale: s)) {
            HStack(spacing: TSPLG.pt(6, scale: s)) {
                Text("免费版")
                    .font(.system(size: TSPLG.pt(10, scale: s), weight: .heavy))
                    .foregroundStyle(TSPLG.freeGreen)
                    .padding(.horizontal, TSPLG.pt(6, scale: s))
                    .padding(.vertical, TSPLG.pt(2, scale: s))
                    .background(Capsule().fill(Color(red: 0.90, green: 0.98, blue: 0.93)))
                Text(isPathPage ? "我想自定义路径" : "我想自己填写验证目标")
                    .font(.system(size: TSPLG.pt(14, scale: s), weight: .heavy))
                    .foregroundStyle(TSPLG.cardInk)
            }

            HStack(spacing: TSPLG.pt(8, scale: s)) {
                Image(systemName: "pencil")
                    .font(.system(size: TSPLG.pt(13, scale: s), weight: .semibold))
                    .foregroundStyle(TSPLG.cardSub)

                TextField("例如：完成 RMP 最小闭环，并让 10 位真实用户试用", text: $customDraft)
                    .font(.system(size: TSPLG.pt(13, scale: s), weight: .medium))
                    .foregroundStyle(TSPLG.cardInk)
                    .focused($customFocused)
                    .onTapGesture {
                        useCustom = true
                        useAIPrimary = false
                        selectedCategoryId = nil
                        markGoalSelected()
                    }
                    .onChange(of: customDraft) { _, _ in
                        useCustom = true
                        useAIPrimary = false
                        selectedCategoryId = nil
                        markGoalSelected()
                    }

                Button {
                    useCustom = true
                    useAIPrimary = false
                    selectedCategoryId = nil
                    customFocused = true
                    markGoalSelected()
                } label: {
                    Image(systemName: "arrow.right")
                        .font(.system(size: TSPLG.pt(13, scale: s), weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: TSPLG.pt(30, scale: s), height: TSPLG.pt(30, scale: s))
                        .background(Circle().fill(TSPLG.primaryBlue))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, TSPLG.pt(10, scale: s))
            .padding(.vertical, TSPLG.pt(8, scale: s))
            .background {
                InsightPanelChrome.innerPanelBackground(cornerRadius: innerR)
            }
            .overlay(
                RoundedRectangle(cornerRadius: innerR, style: .continuous)
                    .stroke(useCustom ? TSPLG.primaryBlue.opacity(0.45) : InsightPanelChrome.innerStroke, lineWidth: 1)
            )
        }
        .padding(.horizontal, TSPLG.pt(TSPLG.cardInnerPadding, scale: s))
        .padding(.vertical, TSPLG.pt(TSPLG.cardInnerPadding, scale: s))
        .background {
            InsightPanelChrome.mainCardBackground(cornerRadius: panelR, scale: s)
        }
    }

    private func tipRow(scale s: CGFloat) -> some View {
        HStack(alignment: .top, spacing: TSPLG.pt(6, scale: s)) {
            Image(systemName: "lightbulb.fill")
                .font(.system(size: TSPLG.pt(12, scale: s), weight: .bold))
                .foregroundStyle(Color(red: 0.98, green: 0.82, blue: 0.22))
            Text(isPathPage
                ? "小贴士：路径越具体，AI 越能为你规划更清晰的关卡哦！"
                : "小贴士：验证标准越清晰，AI 越能准确判断你当前的位置！")
                .font(.system(size: TSPLG.pt(11, scale: s), weight: .semibold))
                .foregroundStyle(.white.opacity(0.88))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, TSPLG.pt(4, scale: s))
        .padding(.vertical, TSPLG.pt(2, scale: s))
    }

    // MARK: Footer

    private func confirmButton(scale s: CGFloat) -> some View {
        let enabled = isPathPage
            ? (resolvedGoal != nil)
            : (resolvedGoal != nil && accuracyConfirmed)
        return Button {
            guard let goal = resolvedGoal else { return }
            guard isPathPage || accuracyConfirmed else { return }
            UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.9)
            onConfirm(goal)
        } label: {
            HStack(spacing: TSPLG.pt(8, scale: s)) {
                Image(systemName: "wand.and.stars")
                    .font(.system(size: TSPLG.pt(16, scale: s), weight: .bold))
                Text(isPathPage ? "确定路径，继续" : "确定验证目标，继续")
                    .font(.system(size: TSPLG.pt(17, scale: s), weight: .heavy))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: TSPLG.pt(42, scale: s))
            .background(
                RoundedRectangle(cornerRadius: TSPLG.pt(16, scale: s), style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: enabled
                                ? [Color(red: 0.30, green: 0.57, blue: 0.97), TSPLG.primaryBlue]
                                : [TSPLG.primaryDisabled, TSPLG.primaryDisabled],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .shadow(color: enabled ? TSPLG.primaryBlue.opacity(0.3) : .clear, radius: TSPLG.pt(8, scale: s), y: TSPLG.pt(4, scale: s))
        }
        .buttonStyle(TSPLGPressStyle())
        .disabled(!enabled)
    }
}

#if DEBUG
#Preview("验证目标 3/7") {
    TerritoryPlanningSetSpecificGoalPage(
        territoryName: "财富事业",
        pageKind: .specificGoal,
        vagueWish: "赚到一百万",
        northStarResult: "赚到一百万",
        aiGoalSuggestions: [
            "存款达到 5 万元",
            "存款达到 10 万元",
            "存款达到 20 万元",
        ],
        aiPrimaryGoalRecommendation: "存款达到 10 万元",
        aiRecommendedGoalReason: "在 90 天内有较大机会达成；能够有效验证方向是否正确；既有挑战性，又不会过于冒险",
        onRequestQuickDirection: {},
        onBack: {},
        onConfirm: { _ in }
    )
}

#Preview("路径页 4/7") {
    TerritoryPlanningSetSpecificGoalPage(
        territoryName: "财富事业",
        pageKind: .pathSelection,
        confirmedSpecificGoal: "180 天内存够 3 个月生活费现金储备",
        aiGoalSuggestions: [
            "稳妥路径：30-90 天内完成最小可验收版本",
            "进阶路径：产出可量化、可展示的阶段成果",
            "验证路径：用 3-5 个真实反馈验证方向",
        ],
        aiPrimaryGoalRecommendation: "稳妥路径：30-90 天内完成最小可验收版本",
        currentStep: 4,
        onBack: {},
        onConfirm: { _ in }
    )
}
#endif
