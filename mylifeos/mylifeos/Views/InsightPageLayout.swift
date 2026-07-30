//
//  InsightPageLayout.swift
//  mylifeos
//
//  认知 tab：倾诉聊天、转念战报等；底图来自 MainTab(.insight) -> img_bg_main。
//  保留全局 BottomNavigationView，不在页面内复刻底栏。
//

import Combine
import PhotosUI
import SwiftUI
import UIKit

private enum InsightPic {
    static let worryPet = "bc69"
    static let salaryBeast = "83d9"
    static let socialBeast = "46269"
    static let listeningPet = "1a64b"
    static let reframePet = "111"
    static let continuePet = "e025d"
    static let continueDragon = "tmp_ 2"
    static let continueScene = "20c47"
    static let caseBreakMonster = "83d9"
    static let caseRewardHouse = "tmp2"
}

private enum IP {
    static func s(_ width: CGFloat) -> CGFloat { GamePageTypography.scale(for: width) }

    static let greenTitle = Color(red: 0.13, green: 0.43, blue: 0.28)
    static let textDark = Color(red: 0.16, green: 0.21, blue: 0.22)
    static let muted = Color(red: 0.34, green: 0.40, blue: 0.42)
    static let blue = Color(red: 0.24, green: 0.56, blue: 0.93)

    /// 倾诉聊天浅色主题。
    enum Chat {
        static let page = Color.white
        static let messageArea = Color(red: 0.97, green: 0.98, blue: 0.99)
        static let border = Color(red: 0.86, green: 0.89, blue: 0.91)
        static let botBubble = Color(red: 0.94, green: 0.96, blue: 0.98)
        static let userBubble = Color(red: 0.90, green: 0.97, blue: 0.88)
        static let toolbarBg = Color(red: 0.92, green: 0.97, blue: 0.93)
        static let toolbarText = Color(red: 0.12, green: 0.38, blue: 0.28)
    }

    /// 认知页交互反馈：使用中强碰撞 + 满强度，比 `.light` 更容易感知。
    static func insightTapHaptic() {
        let generator = UIImpactFeedbackGenerator(style: .heavy)
        generator.prepare()
        generator.impactOccurred(intensity: 1.0)
    }
}

/// 认知页控件：缩放反馈 + 触感马达（`IP.insightTapHaptic()`）
private struct InsightPressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.76), value: configuration.isPressed)
    }
}

private func insightImage(_ name: String, height: CGFloat) -> some View {
    Image(name)
        .renderingMode(.original)
        .resizable()
        .scaledToFit()
        .frame(height: height)
}

struct InsightPageContent: View {
    private enum FlowState {
        case main
        case listening
        case chat
        case reframeCognition
        case continueTaming
        case viewSOP
        case feedbackAdjust
        case todayExecution
        case library
        case allMonsters
        case blockageHub
        case battleArchive
        case growthRecord
        case generateActionCard
        case goalSetting
        case goalPlanResult
        case planningGoalEntry
    }

    @StateObject private var cognition = CognitionViewModel()
    @State private var flowState: FlowState = .main
    @State private var renameMonsterId: String?
    @State private var renameDraft: String = ""
    @State private var showAddMonsterAlert: Bool = false
    @State private var addMonsterDraft: String = ""
    @State private var continueMonsterId: String?
    @State private var viewSOPMonsterId: String?
    @State private var feedbackAdjustMonsterId: String?
    @State private var feedbackAdjustReturnFlow: FlowState = .main
    @State private var todayExecutionMonsterId: String?
    @State private var todayExecutionReturnFlow: FlowState = .main
    /// `true`：卡点工作台「经典调整 SOP」；`false`：认知页「调整打法」设计稿。
    @State private var useClassicAdjustSOP: Bool = false
    @State private var blockageHubMonsterId: String?
    @State private var blockageHubInitialTab: Int = 1
    /// 「快速转念」成功后，从聊天全屏跳转到转念页时需要此 flag 防止 fullScreenCover binding 的 setter 将 flowState 重置为 .main。
    @State private var pendingReframeNavigationFromChat = false
    /// 聊天结束后进入烦恼工作台（左右栏转念）时使用。
    @State private var pendingBlockageHubAfterChat = false
    /// 记录转念页返回目的地：若由聊天页进入，则返回时回到聊天页而非认知主页。
    @State private var returnToChatAfterReframe = false
    @State private var battleArchiveMonsterId: String?
    @State private var battleArchiveReturnFlow: FlowState = .main
    @State private var generateActionCardMonsterId: String?
    @State private var goalSettingForm: GoalSettingFormData = .empty
    @State private var planningGoalCoordinator: PlanningCoordinator?
    @State private var planningGoalEntryRequestState = InsightPlanningGoalEntryRequestState()
    @State private var planningGoalHasExistingMainline = false
    @State private var planningGoalRecoveryUnavailable = false
    /// 三步转念页绑定的烦恼 id（认知首页「一键转念」或聊天跳转）
    @State private var reframeMonsterId: String?

    var body: some View {
        let s = IP.s(UIScreen.main.bounds.width)
        flowRootLifecycle(scale: s)
    }

    @ViewBuilder
    private func flowRootLifecycle(scale s: CGFloat) -> some View {
        flowRootDialogs(scale: s)
            .onChange(of: cognition.navigateToStrategicAdjustMonsterId) { _, raw in
                guard let mid = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !mid.isEmpty else { return }
                useClassicAdjustSOP = false
                continueMonsterId = mid
                flowState = .continueTaming
                cognition.consumeStrategicNavigationIntent()
            }
            .onReceive(NotificationCenter.default.publisher(for: .actionRequestOpenInsightAdjustSOP)) { note in
                let payload = (note.object as? [String: Any]) ?? [:]
                let mid = (payload["monsterId"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                guard !mid.isEmpty else { return }
                blockageHubMonsterId = mid
                blockageHubInitialTab = 1
                flowState = .blockageHub
            }
            .onReceive(NotificationCenter.default.publisher(for: .companionHelpRouteInsightFlow)) { note in
                let flow = (note.object as? [String: Any])?["flow"] as? String ?? ""
                routeCompanionHelpFlow(flow)
            }
            .onReceive(NotificationCenter.default.publisher(for: .insightRequestBlueprintStagnationContinue)) { note in
                let payload = (note.object as? [String: Any]) ?? [:]
                let raw = (payload["monsterName"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                guard !raw.isEmpty else { return }
                if cognition.tamingMonsters.contains(where: { $0.name == raw }) { return }
                cognition.addCustomTamingMonster(name: raw)
                flowState = .main
            }
            .onAppear {
                postInsightOverlayChrome(for: flowState)
                consumePendingCompanionInsightFlowIfNeeded()
            }
            .onChange(of: flowState) { _, newValue in
                postInsightOverlayChrome(for: newValue)
                DispatchQueue.main.async {
                    postInsightOverlayChrome(for: newValue)
                }
            }
            .onDisappear {
                NotificationCenter.default.post(name: .insightOverlayModeChanged, object: false)
                NotificationCenter.default.post(name: .insightSuppressTabBackground, object: false)
                NotificationCenter.default.post(name: .gameContainerHideCompanionOrb, object: false)
            }
    }

    @ViewBuilder
    private func flowRootDialogs(scale s: CGFloat) -> some View {
        ZStack {
            flowScreenContent(scale: s)
        }
        .background(Color.clear)
        .alert("修改名称", isPresented: renameAlertPresented) {
            TextField("列表中显示的名称", text: $renameDraft)
            Button("保存") {
                if let id = renameMonsterId {
                    cognition.renameTamingMonster(id: id, newName: renameDraft)
                }
                renameMonsterId = nil
            }
            Button("取消", role: .cancel) {
                renameMonsterId = nil
            }
        } message: {
            Text("右滑「修改」可调名称；对话正文在点卡片后的归档里查看。")
        }
        .alert("新增烦恼", isPresented: $showAddMonsterAlert) {
            TextField("例如：周报拖延 / 面试准备", text: $addMonsterDraft)
            Button("添加") {
                cognition.addCustomTamingMonster(name: addMonsterDraft)
                addMonsterDraft = ""
            }
            Button("取消", role: .cancel) {
                addMonsterDraft = ""
            }
        } message: {
            Text("输入一个你现在想处理的烦恼名称。")
        }
        .fullScreenCover(isPresented: chatCoverPresented) {
            InsightCompanionChatPage(
                scale: s,
                cognition: cognition,
                onBack: { flowState = .main },
                onStartVoice: { flowState = .listening },
                onNavigateReframe: {
                    let mid = cognition.chatThreadId.trimmingCharacters(in: .whitespacesAndNewlines)
                    if mid != "main", !mid.isEmpty { reframeMonsterId = mid }
                    returnToChatAfterReframe = true
                    pendingReframeNavigationFromChat = true
                    flowState = .main
                },
                onOpenReframeWorkbench: { monsterId in
                    reframeMonsterId = monsterId
                    pendingReframeNavigationFromChat = true
                    flowState = .main
                }
            )
            .preferredColorScheme(.light)
        }
    }

    private var renameAlertPresented: Binding<Bool> {
        Binding(
            get: { renameMonsterId != nil },
            set: { if !$0 { renameMonsterId = nil } }
        )
    }

    private var chatCoverPresented: Binding<Bool> {
        Binding(
            get: { flowState == .chat },
            set: { if !$0 {
                if pendingBlockageHubAfterChat {
                    pendingBlockageHubAfterChat = false
                    flowState = .blockageHub
                } else if pendingReframeNavigationFromChat {
                    pendingReframeNavigationFromChat = false
                    flowState = .reframeCognition
                } else {
                    flowState = .main
                }
            }}
        )
    }

    @ViewBuilder
    private func flowScreenContent(scale s: CGFloat) -> some View {
        switch flowState {
        case .listening:
            listeningScreen(scale: s)
        case .reframeCognition:
            reframeScreen(scale: s)
        case .continueTaming:
            continueTamingScreen(scale: s)
        case .viewSOP:
            viewSOPScreen(scale: s)
        case .feedbackAdjust:
            feedbackAdjustScreen(scale: s)
        case .todayExecution:
            todayExecutionScreen(scale: s)
        case .library:
            libraryScreen(scale: s)
        case .allMonsters:
            allMonstersScreen(scale: s)
        case .battleArchive:
            battleArchiveScreen(scale: s)
        case .growthRecord:
            growthRecordScreen(scale: s)
        case .generateActionCard:
            generateActionCardScreen(scale: s)
        case .goalSetting:
            goalSettingScreen(scale: s)
        case .goalPlanResult:
            goalPlanResultScreen(scale: s)
        case .planningGoalEntry:
            planningGoalEntryScreen(scale: s)
        case .blockageHub:
            blockageHubScreen(scale: s)
        case .main, .chat:
            mainHomeScreen(scale: s)
        }
    }

    @ViewBuilder
    private func listeningScreen(scale s: CGFloat) -> some View {
        InsightListeningPage(
            scale: s,
            onBack: { flowState = .main },
            onFinish: { summary in
                cognition.bindVentSessionToMonster(nil)
                cognition.startVoiceFlow(userSummary: summary)
                flowState = .chat
                Task { await cognition.fetchOpeningAssistantReply() }
            },
            onCancel: { flowState = .main }
        )
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func reframeScreen(scale s: CGFloat) -> some View {
        InsightReframeCognitionPage(
            scale: s,
            cognition: cognition,
            monsterId: reframeMonsterId,
            onBack: {
                reframeMonsterId = nil
                if returnToChatAfterReframe {
                    returnToChatAfterReframe = false
                    flowState = .chat
                } else {
                    flowState = .main
                }
            }
        )
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func viewSOPScreen(scale s: CGFloat) -> some View {
        if let sopMid = viewSOPMonsterId, !sopMid.isEmpty {
            InsightBeautyPlanSOPView(
                scale: s,
                cognition: cognition,
                monsterId: sopMid,
                onBack: {
                    viewSOPMonsterId = nil
                    flowState = .main
                },
                onFeedbackAdjust: {
                    openFeedbackAdjust(monsterId: sopMid, returnFlow: .viewSOP)
                },
                onStartToday: {
                    openTodayExecution(monsterId: sopMid, returnFlow: .viewSOP)
                }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            Color.clear
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .onAppear { flowState = .main }
        }
    }

    @ViewBuilder
    private func todayExecutionScreen(scale s: CGFloat) -> some View {
        if let mid = todayExecutionMonsterId, !mid.isEmpty {
            InsightTodayExecutionPage(
                scale: s,
                cognition: cognition,
                monsterId: mid,
                onBack: {
                    let back = todayExecutionReturnFlow
                    todayExecutionMonsterId = nil
                    flowState = back
                },
                onFeedbackAdjust: {
                    openFeedbackAdjust(monsterId: mid, returnFlow: .todayExecution)
                }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            Color.clear
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .onAppear { flowState = .main }
        }
    }

    @ViewBuilder
    private func feedbackAdjustScreen(scale s: CGFloat) -> some View {
        if let mid = feedbackAdjustMonsterId, !mid.isEmpty {
            InsightFeedbackAdjustPage(
                scale: s,
                cognition: cognition,
                monsterId: mid,
                onBack: {
                    let back = feedbackAdjustReturnFlow
                    let mid = feedbackAdjustMonsterId
                    feedbackAdjustMonsterId = nil
                    if back == .viewSOP, let mid {
                        viewSOPMonsterId = mid
                    } else if back == .todayExecution, let mid {
                        todayExecutionMonsterId = mid
                    } else if back == .blockageHub, let mid {
                        blockageHubMonsterId = mid
                    }
                    flowState = back
                },
                onSaveFeedback: {
                    let back = feedbackAdjustReturnFlow
                    let mid = feedbackAdjustMonsterId
                    feedbackAdjustMonsterId = nil
                    if back == .viewSOP, let mid {
                        viewSOPMonsterId = mid
                    } else if back == .blockageHub, let mid {
                        blockageHubMonsterId = mid
                    }
                    flowState = back
                },
                onApplyNewVersion: {
                    feedbackAdjustMonsterId = nil
                    viewSOPMonsterId = mid
                    flowState = .viewSOP
                }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            Color.clear
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .onAppear { flowState = .main }
        }
    }

    @ViewBuilder
    private func continueTamingScreen(scale s: CGFloat) -> some View {
        if let adjustMid = continueMonsterId, !adjustMid.isEmpty {
            Group {
                if useClassicAdjustSOP {
                    InsightSOPAdjustPage(
                        scale: s,
                        cognition: cognition,
                        sourceMonster: cognition.tamingMonsters.first(where: { $0.id == adjustMid }),
                        onBack: {
                            useClassicAdjustSOP = false
                            continueMonsterId = nil
                            flowState = .main
                        }
                    )
                } else {
                    InsightSOPTacticsAdjustView(
                        scale: s,
                        cognition: cognition,
                        monsterId: adjustMid,
                        onBack: {
                            continueMonsterId = nil
                            flowState = .main
                        },
                        onAdoptNewTactics: {
                            continueMonsterId = nil
                            flowState = .main
                        },
                        onReadjust: {
                            cognition.openMonsterChatThread(monsterId: adjustMid)
                            continueMonsterId = nil
                            flowState = .chat
                        }
                    )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            Color.clear
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .onAppear { flowState = .main }
        }
    }

    private func libraryScreen(scale s: CGFloat) -> some View {
        InsightLibraryPage(
            scale: s,
            cognition: cognition,
            onBack: { flowState = .main }
        )
        .frame(maxWidth: .infinity)
    }

    private func allMonstersScreen(scale s: CGFloat) -> some View {
        InsightAllMonstersPage(
            scale: s,
            cognition: cognition,
            renameMonsterId: $renameMonsterId,
            renameDraft: $renameDraft,
            onBack: { flowState = .main },
            onAddMonster: {
                addMonsterDraft = ""
                showAddMonsterAlert = true
            },
            onOpenCaseBreakdown: { monster in
                TelemetryTracker.shared.track(
                    "blocker_entry_clicked",
                    properties: ["entry_channel": "case_breakdown", "page_source": "insight_all_monsters", "blocker_id": monster.id]
                )
                cognition.beginFreshConversationForMonster(
                    monsterId: monster.id,
                    initialDescription: "我想立案拆解这个烦恼：\(monster.name)"
                )
                flowState = .chat
            },
            onViewSOP: { monster in
                TelemetryTracker.shared.track(
                    "blocker_entry_clicked",
                    properties: ["entry_channel": "view_sop", "page_source": "insight_all_monsters", "blocker_id": monster.id]
                )
                viewSOPMonsterId = monster.id
                flowState = .viewSOP
            },
            onGenerateActionCard: { monster in
                openGenerateActionCard(monsterId: monster.id)
            },
            onFeedbackAdjust: { monster in
                TelemetryTracker.shared.track(
                    "blocker_entry_clicked",
                    properties: ["entry_channel": "feedback_adjust", "page_source": "insight_all_monsters", "blocker_id": monster.id]
                )
                openFeedbackAdjust(monsterId: monster.id, returnFlow: .main)
            },
            onOpenArchive: { monster in
                openBattleArchive(monsterId: monster.id)
            },
            onOpenChat: { monster in
                openMonsterChat(monsterId: monster.id, pageSource: "insight_all_monsters")
            }
        )
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func battleArchiveScreen(scale s: CGFloat) -> some View {
        if let archiveId = battleArchiveMonsterId {
            InsightTroubleDetailView(
                scale: s,
                cognition: cognition,
                monsterId: archiveId,
                onBack: {
                    battleArchiveMonsterId = nil
                    flowState = battleArchiveReturnFlow
                },
                onAdjustAction: {
                    useClassicAdjustSOP = false
                    continueMonsterId = archiveId
                    battleArchiveMonsterId = nil
                    flowState = .continueTaming
                },
                onViewGrowthRecord: {
                    flowState = .growthRecord
                }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            Color.clear
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .onAppear { flowState = .main }
        }
    }

    @ViewBuilder
    private func growthRecordScreen(scale s: CGFloat) -> some View {
        if let recordId = battleArchiveMonsterId {
            InsightGrowthRecordView(
                scale: s,
                cognition: cognition,
                monsterId: recordId,
                onBack: { flowState = .battleArchive },
                onContinueCurrentAction: {
                    cognition.syncMonsterSOPToActionTab(monsterId: recordId)
                },
                onReturnToArchive: { flowState = .battleArchive }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            Color.clear
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .onAppear { flowState = .main }
        }
    }

    @ViewBuilder
    private func generateActionCardScreen(scale s: CGFloat) -> some View {
        if let cardId = generateActionCardMonsterId {
            InsightTodayExecutionPage(
                scale: s,
                cognition: cognition,
                monsterId: cardId,
                onBack: {
                    generateActionCardMonsterId = nil
                    flowState = .main
                },
                onFeedbackAdjust: {
                    blockageHubMonsterId = cardId
                    blockageHubInitialTab = 1
                    generateActionCardMonsterId = nil
                    flowState = .blockageHub
                }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            Color.clear
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .onAppear { flowState = .main }
        }
    }

    @ViewBuilder
    private func goalSettingScreen(scale s: CGFloat) -> some View {
        InsightGoalSettingPage(
            scale: s,
            form: $goalSettingForm,
            onBack: { flowState = .main },
            onGenerate: { flowState = .goalPlanResult }
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func goalPlanResultScreen(scale s: CGFloat) -> some View {
        InsightGoalPlanResultPage(
            scale: s,
            form: goalSettingForm,
            onBack: { flowState = .main },
            onReEdit: { flowState = .goalSetting },
            onSave: { flowState = .main },
            onStartToday: {
                NotificationCenter.default.post(
                    name: .insightRequestOpenActionFocus,
                    object: [
                        "forceAbyss": false,
                        "stepTitle": "梳理现状与核心差距",
                        "stepMinutes": 15,
                    ] as [String: Any]
                )
                flowState = .main
            },
            onOpenBlueprintMap: { destination in
                let decision = InsightGoalBlueprintBridge.openDecision(
                    for: destination,
                    goalText: goalSettingForm.goalText,
                    expectedGoal: goalSettingForm.expectedGoalText
                )
                switch decision {
                case .openCoordinator:
                    openPlanningGoalEntry()
                case .openLegacyBlueprint(let payload):
                    NotificationCenter.default.post(
                        name: .insightRequestOpenGoalBlueprintMap,
                        object: payload
                    )
                    flowState = .main
                }
            }
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            postInsightOverlayChrome(for: .goalPlanResult)
        }
    }

    @ViewBuilder
    private func planningGoalEntryScreen(scale s: CGFloat) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 12 * s) {
                Button {
                    planningGoalCoordinator = nil
                    planningGoalEntryRequestState.clear()
                    planningGoalHasExistingMainline = false
                    planningGoalRecoveryUnavailable = false
                    flowState = .goalPlanResult
                } label: {
                    Image(systemName: "chevron.left")
                        .foregroundStyle(IP.textDark)
                        .frame(width: 36 * s, height: 36 * s)
                }
                .buttonStyle(InsightPressButtonStyle())

                VStack(alignment: .leading, spacing: 2 * s) {
                    Text("继续你的成长主线")
                        .gameFont(.section, scale: s)
                        .foregroundStyle(IP.textDark)
                    Text("没有主线时从目标输入开始；已有主线时继续当前进度。")
                        .gameFont(.caption, scale: s)
                        .foregroundStyle(IP.muted)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16 * s)
            .padding(.vertical, 10 * s)
            .background(Color.white.opacity(0.96))

            if planningGoalRecoveryUnavailable {
                VStack(spacing: 12 * s) {
                    Image(systemName: "exclamationmark.shield")
                        .font(.system(size: 34 * s, weight: .semibold))
                        .foregroundStyle(Color.orange)
                    Text("暂时无法确认当前成长主线")
                        .gameFont(.section, scale: s)
                        .foregroundStyle(IP.textDark)
                    Text("为保护已经确认的目标，这里不会开放新目标提交。请稍后返回重试。")
                        .gameFont(.body, scale: s)
                        .foregroundStyle(IP.muted)
                        .multilineTextAlignment(.center)
                }
                .padding(28 * s)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if planningGoalHasExistingMainline {
                VStack(spacing: 12 * s) {
                    Image(systemName: "lock.shield")
                        .font(.system(size: 34 * s, weight: .semibold))
                        .foregroundStyle(IP.blue)
                    Text("当前成长主线由规划系统管理")
                        .gameFont(.section, scale: s)
                        .foregroundStyle(IP.textDark)
                    Text("认知页不会替换已经确认的目标。请返回并从当前主线继续查看或推进。")
                        .gameFont(.body, scale: s)
                        .foregroundStyle(IP.muted)
                        .multilineTextAlignment(.center)
                }
                .padding(28 * s)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let planningGoalCoordinator {
                PlanningMockFlowContainer(
                    coordinator: planningGoalCoordinator,
                    resumeLatestOnAppear: false,
                    onTodayActionConfirmed: { flowState = .main }
                )
            } else {
                ProgressView("正在检查当前成长主线…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .allowsHitTesting(false)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func openPlanningGoalEntry() {
        planningGoalCoordinator = nil
        planningGoalHasExistingMainline = false
        planningGoalRecoveryUnavailable = false
        flowState = .planningGoalEntry
        let requestID = UUID()
        let coordinator = PlanningCoordinator.makeDefaultMockFlow()
        planningGoalEntryRequestState.open(requestID: requestID, coordinator: coordinator)
        Task {
            let resolution = await coordinator.resumeLatest()
            guard case .planningGoalEntry = flowState,
                  planningGoalEntryRequestState.accepts(
                      requestID: requestID,
                      coordinator: coordinator
                  )
            else { return }
            planningGoalEntryRequestState.clear()
            switch resolution {
            case .noMainline:
                planningGoalCoordinator = coordinator
            case .resumed:
                planningGoalHasExistingMainline = true
            case .unavailable:
                planningGoalRecoveryUnavailable = true
            }
        }
    }

    @ViewBuilder
    private func blockageHubScreen(scale s: CGFloat) -> some View {
        if let hubMid = blockageHubMonsterId, !hubMid.isEmpty {
            InsightBlockageWorkbenchView(
                scale: s,
                cognition: cognition,
                monsterId: hubMid,
                initialTab: blockageHubInitialTab,
                onBack: {
                    blockageHubMonsterId = nil
                    flowState = .main
                },
                onOpenChat: {
                    cognition.openMonsterChatThread(monsterId: hubMid)
                    blockageHubMonsterId = nil
                    flowState = .chat
                },
                onOpenClassicAdjustSOP: {
                    useClassicAdjustSOP = true
                    continueMonsterId = hubMid
                    blockageHubMonsterId = nil
                    flowState = .continueTaming
                },
                onOpenTacticsAdjustPage: {
                    useClassicAdjustSOP = false
                    continueMonsterId = hubMid
                    blockageHubMonsterId = nil
                    flowState = .continueTaming
                },
                onOpenFeedbackAdjustPage: {
                    openFeedbackAdjust(monsterId: hubMid, returnFlow: .blockageHub)
                },
                onOneClickReframe: {
                    reframeMonsterId = hubMid
                    Task {
                        if cognition.canRequestQuickBattleCard {
                            _ = await cognition.requestQuickBattleCard()
                        }
                        await MainActor.run {
                            flowState = .reframeCognition
                        }
                    }
                    if !cognition.canRequestQuickBattleCard {
                        flowState = .reframeCognition
                    }
                },
                onGenerateActionCard: {
                    openGenerateActionCard(monsterId: hubMid)
                }
            )
            .frame(maxWidth: .infinity)
        } else {
            Color.clear
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .onAppear { flowState = .main }
        }
    }

    private func openFeedbackAdjust(monsterId: String, returnFlow: FlowState) {
        IP.insightTapHaptic()
        feedbackAdjustReturnFlow = returnFlow
        feedbackAdjustMonsterId = monsterId
        if returnFlow == .viewSOP {
            viewSOPMonsterId = nil
        } else if returnFlow == .todayExecution {
            todayExecutionMonsterId = nil
        } else if returnFlow == .blockageHub {
            blockageHubMonsterId = nil
        }
        flowState = .feedbackAdjust
    }

    private func openTodayExecution(monsterId: String, returnFlow: FlowState) {
        IP.insightTapHaptic()
        todayExecutionReturnFlow = returnFlow
        todayExecutionMonsterId = monsterId
        if returnFlow == .viewSOP {
            viewSOPMonsterId = nil
        }
        flowState = .todayExecution
    }

    private func mainHomeScreen(scale s: CGFloat) -> some View {
        ZStack {
            List {
                mainHomeHeaderRows(scale: s)
                mainHomeMonsterSection(scale: s)
                Color.clear
                    .frame(height: max(120, 72 * s))
                    .listRowInsets(EdgeInsets())
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Color.clear)
            .frame(maxWidth: .infinity)
        }
    }

    @ViewBuilder
    private func mainHomeHeaderRows(scale s: CGFloat) -> some View {
        Group {
            Spacer()
                .frame(height: (AppSafeAreaInset.keyWindowTop() + 16 * s))
                .listRowInsets(EdgeInsets())
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)

            InsightTitle(scale: s)
                .padding(.top, 2 * s)
                .listRowInsets(EdgeInsets(top: 0, leading: 16 * s, bottom: 0, trailing: 16 * s))
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)

            InsightWorryCard(
                scale: s,
                onOpenListening: {
                    TelemetryTracker.shared.track(
                        "blocker_entry_clicked",
                        properties: ["entry_channel": "voice", "page_source": "insight_home"]
                    )
                    flowState = .listening
                },
                onOpenTextChat: {
                    TelemetryTracker.shared.track(
                        "blocker_entry_clicked",
                        properties: ["entry_channel": "text", "page_source": "insight_home"]
                    )
                    cognition.resetCurrentChatViewOnly()
                    flowState = .chat
                }
            )
            .padding(.top, 6 * s)
            .listRowInsets(EdgeInsets(top: 0, leading: 12 * s, bottom: 0, trailing: 12 * s))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
        }

        HStack(alignment: .center, spacing: 8 * s) {
            InsightSectionTitle(scale: s, text: "正在处理的烦恼")
            Spacer(minLength: 0)
            Button {
                IP.insightTapHaptic()
                addMonsterDraft = ""
                showAddMonsterAlert = true
            } label: {
                Image(systemName: "plus.circle.fill")
                    .gameFont(.statValue, scale: s)
                    .foregroundStyle(IP.blue)
                    .padding(4 * s)
                    .background(Color.white.opacity(0.85), in: Circle())
            }
            .buttonStyle(InsightPressButtonStyle())
            Button {
                IP.insightTapHaptic()
                flowState = .allMonsters
            } label: {
                Text("查看所有烦恼")
                    .gameFont(.bodyBold, scale: s)
                    .foregroundStyle(IP.blue)
                    .padding(.horizontal, 10 * s)
                    .padding(.vertical, 6 * s)
                    .background(Color.white.opacity(0.85), in: Capsule())
            }
            .buttonStyle(InsightPressButtonStyle())
            Button {
                IP.insightTapHaptic()
                flowState = .library
            } label: {
                Text("我的认知库")
                    .gameFont(.bodyBold, scale: s)
                    .foregroundStyle(IP.blue)
                    .padding(.horizontal, 10 * s)
                    .padding(.vertical, 6 * s)
                    .background(Color.white.opacity(0.85), in: Capsule())
            }
            .buttonStyle(InsightPressButtonStyle())
        }
        .padding(.horizontal, 14 * s)
        .listRowInsets(EdgeInsets(top: 8 * s, leading: 0, bottom: 0, trailing: 0))
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
    }

    @ViewBuilder
    private func mainHomeMonsterSection(scale s: CGFloat) -> some View {
        if cognition.homeTamingMonsters.isEmpty {
            Text("暂无正在处理的烦恼，点右上角「查看所有烦恼」或 + 新增")
                .gameFont(.body, scale: s)
                .foregroundStyle(IP.muted)
                .padding(.horizontal, 14 * s)
                .padding(.vertical, 8 * s)
                .listRowInsets(EdgeInsets(top: 0, leading: 12 * s, bottom: 4 * s, trailing: 12 * s))
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
        }
        ForEach(cognition.homeTamingMonsters) { monster in
            homeMonsterRow(scale: s, monster: monster)
        }
    }

    private func homeMonsterRow(scale s: CGFloat, monster: InsightTamingMonster) -> some View {
        InsightDynamicMonsterCard(
            scale: s,
            monster: monster,
            liveProgress: cognition.liveOverallProgress(monsterId: monster.id),
            onOpenArchive: { openBattleArchive(monsterId: monster.id) },
            onOpenCaseBreakdown: {
                TelemetryTracker.shared.track(
                    "blocker_entry_clicked",
                    properties: ["entry_channel": "case_breakdown", "page_source": "insight_roster", "blocker_id": monster.id]
                )
                cognition.beginFreshConversationForMonster(
                    monsterId: monster.id,
                    initialDescription: "我想立案拆解这个烦恼：\(monster.name)"
                )
                flowState = .chat
            },
            onViewSOP: {
                TelemetryTracker.shared.track(
                    "blocker_entry_clicked",
                    properties: ["entry_channel": "view_sop", "page_source": "insight_roster", "blocker_id": monster.id]
                )
                viewSOPMonsterId = monster.id
                flowState = .viewSOP
            },
            onGenerateActionCard: {
                openGenerateActionCard(monsterId: monster.id)
            },
            onFeedbackAdjust: {
                TelemetryTracker.shared.track(
                    "blocker_entry_clicked",
                    properties: ["entry_channel": "feedback_adjust", "page_source": "insight_roster", "blocker_id": monster.id]
                )
                openFeedbackAdjust(monsterId: monster.id, returnFlow: .main)
            },
            onOpenChat: {
                openMonsterChat(monsterId: monster.id, pageSource: "insight_roster")
            },
            showsBattleArchiveButton: true
        )
        .listRowInsets(EdgeInsets(top: 4, leading: 12 * s, bottom: 4, trailing: 12 * s))
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                IP.insightTapHaptic()
                cognition.removeTamingMonster(id: monster.id)
            } label: {
                Label("删除", systemImage: "trash.fill")
            }
        }
        .swipeActions(edge: .leading) {
            Button {
                IP.insightTapHaptic()
                renameMonsterId = monster.id
                renameDraft = monster.name
            } label: {
                Label("修改", systemImage: "pencil")
            }
            .tint(Color(red: 0.22, green: 0.52, blue: 0.88))
        }
    }

    private func postInsightOverlayChrome(for state: FlowState) {
        let hideBar = shouldHideBottomBar(for: state)
        NotificationCenter.default.post(name: .insightOverlayModeChanged, object: hideBar)
        NotificationCenter.default.post(name: .insightSuppressTabBackground, object: shouldSuppressTabBackground(for: state))
        NotificationCenter.default.post(name: .gameContainerHideCompanionOrb, object: shouldHideCompanionOrb(for: state))
    }

    private func shouldHideBottomBar(for state: FlowState) -> Bool {
        state == .listening || state == .continueTaming || state == .viewSOP || state == .feedbackAdjust || state == .todayExecution || state == .generateActionCard || state == .goalSetting || state == .goalPlanResult
    }

    /// 今日执行 / 反馈与调整 / 目标蓝图结果页保留全局可拖动宠物；其余全屏 overlay 仍隐藏。
    private func shouldHideCompanionOrb(for state: FlowState) -> Bool {
        switch state {
        case .feedbackAdjust, .todayExecution, .generateActionCard, .goalPlanResult:
            return false
        default:
            return shouldHideBottomBar(for: state)
        }
    }

    private func shouldSuppressTabBackground(for state: FlowState) -> Bool {
        state == .battleArchive || state == .growthRecord || state == .viewSOP || state == .feedbackAdjust || state == .todayExecution || state == .generateActionCard || state == .goalSetting || state == .goalPlanResult
    }

    private func openGenerateActionCard(monsterId: String) {
        openTodayExecution(monsterId: monsterId, returnFlow: .main)
    }

    /// 宠物帮助菜单跨 Tab 写入的待处理路由（`GamePageContainer` 切 Tab 前写入）。
    private func consumePendingCompanionInsightFlowIfNeeded() {
        let key = GamePageLayout.pendingCompanionInsightFlowKey
        guard let raw = UserDefaults.standard.string(forKey: key)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
            !raw.isEmpty else { return }
        UserDefaults.standard.removeObject(forKey: key)
        routeCompanionHelpFlow(raw)
    }

    private func routeCompanionHelpFlow(_ flow: String) {
        let trimmed = flow.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        IP.insightTapHaptic()
        let defaultMonsterId = cognition.defaultVentBindingMonsterId()
        switch trimmed {
        case CompanionHelpAction.worry.rawValue:
            flowState = .listening
        case CompanionHelpAction.goal.rawValue:
            goalSettingForm = .empty
            flowState = .goalSetting
        case CompanionHelpAction.taskTooHard.rawValue:
            if let mid = defaultMonsterId {
                blockageHubMonsterId = mid
                blockageHubInitialTab = 0
                flowState = .blockageHub
            } else {
                flowState = .listening
            }
        case CompanionHelpAction.reviewAdjust.rawValue:
            let pendingMid = UserDefaults.standard
                .string(forKey: GamePageLayout.pendingCompanionReviewMonsterIdKey)?
                .trimmingCharacters(in: .whitespacesAndNewlines)
            UserDefaults.standard.removeObject(forKey: GamePageLayout.pendingCompanionReviewMonsterIdKey)
            if let mid = pendingMid ?? defaultMonsterId {
                openFeedbackAdjust(monsterId: mid, returnFlow: .main)
            } else {
                flowState = .main
            }
        case CompanionHelpAction.freeChat.rawValue:
            cognition.openMainChatThread()
            cognition.startTextFlow(opening: "")
            flowState = .chat
        default:
            break
        }
    }

    private func openMonsterChat(monsterId: String, pageSource: String) {
        IP.insightTapHaptic()
        TelemetryTracker.shared.track(
            "blocker_entry_clicked",
            properties: ["entry_channel": "monster_card", "page_source": pageSource, "blocker_id": monsterId]
        )
        cognition.openMonsterChatThread(monsterId: monsterId)
        flowState = .chat
    }

    private func openBattleArchive(monsterId: String) {
        IP.insightTapHaptic()
        battleArchiveReturnFlow = flowState
        battleArchiveMonsterId = monsterId
        flowState = .battleArchive
    }
}

private struct InsightTitle: View {
    let scale: CGFloat
    @EnvironmentObject private var gameState: GameState

    var body: some View {
        HStack(spacing: 0) {
            Spacer(minLength: 0)
            cognitionTopBanner
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
        /// 标牌横向居中；段位入口叠在右上，不参与标题的水平排版，避免「我的认知」被挤到一侧。
        .overlay(alignment: .trailing) {
            Button {
                NotificationCenter.default.post(name: .navigateToHonorRankDetail, object: nil)
            } label: {
                HStack(spacing: 4 * scale) {
                    Text(gameState.currentRank.icon)
                    Text(gameState.currentRank.name)
                }
                .gameFont(.chip, scale: scale)
                .foregroundStyle(Color(red: 0.36, green: 0.27, blue: 0.12))
                .padding(.horizontal, 10 * scale)
                .padding(.vertical, 6 * scale)
                .background(Color.white.opacity(0.86), in: Capsule())
                .overlay(
                    Capsule().stroke(Color(red: 0.86, green: 0.74, blue: 0.43).opacity(0.85), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("打开段位详情")
        }
    }

    /// 与行动页「今日行动」顶栏条幅一致：`dcee` 木质标牌（无素材时降级为文案）。
    @ViewBuilder
    private var cognitionTopBanner: some View {
        let s = scale
        Group {
            if UIImage(named: "dcee") != nil {
                Image("dcee")
                    .renderingMode(.original)
                    .interpolation(.high)
                    .antialiased(true)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 60 * s)
                    .shadow(color: .black.opacity(0.14), radius: 5 * s, y: 2 * s)
            } else {
                Text("我的认知")
                    .gameFont(.statValue, scale: s)
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.45), radius: 0, y: 2 * s)
                    .padding(.horizontal, 22 * s)
                    .padding(.vertical, 11 * s)
            }
        }
    }
}

private struct InsightWorryCard: View {
    let scale: CGFloat
    let onOpenListening: () -> Void
    let onOpenTextChat: () -> Void

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                .fill(Color.white.opacity(0.92))
                .overlay {
                    RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.78), lineWidth: 1)
                }

            VStack(spacing: 10 * scale) {
                Text("烦恼囚笼")
                    .gameFont(.statValue, scale: scale)
                    .foregroundStyle(IP.textDark)

                HStack(spacing: 8 * scale) {
                    Button {
                        IP.insightTapHaptic()
                        onOpenListening()
                    } label: {
                        Text("［  🎤  按住说话  ］")
                            .font(.system(size: 30 / 473 * 16 * scale / (30 / 473), weight: .bold))
                            .foregroundStyle(IP.greenTitle)
                            .padding(.horizontal, 16 * scale)
                            .padding(.vertical, 8 * scale)
                            .background(Color(red: 0.94, green: 0.97, blue: 0.89), in: Capsule())
                    }
                    .buttonStyle(InsightPressButtonStyle())

                    Button {
                        IP.insightTapHaptic()
                        onOpenTextChat()
                    } label: {
                        Text("［  ⌨️  文字输入  ］")
                            .font(.system(size: 30 / 473 * 16 * scale / (30 / 473), weight: .bold))
                            .foregroundStyle(IP.greenTitle)
                            .padding(.horizontal, 16 * scale)
                            .padding(.vertical, 8 * scale)
                            .background(Color(red: 0.94, green: 0.97, blue: 0.89), in: Capsule())
                    }
                    .buttonStyle(InsightPressButtonStyle())

                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text("“试试说：我 PPT 一直拖着不想写”")
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(IP.greenTitle.opacity(0.9))
                    .padding(.horizontal, 14 * scale)
                    .padding(.vertical, 8 * scale)
                    .background(Color(red: 0.95, green: 0.98, blue: 0.91), in: Capsule())
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 14 * scale)
            .padding(.top, 14 * scale)
            .padding(.bottom, 22 * scale)
            .frame(maxWidth: .infinity)

            insightImage(InsightPic.worryPet, height: 142 * scale)
                .frame(width: 132 * scale, alignment: .bottomTrailing)
                .padding(.trailing, 8 * scale)
                .padding(.bottom, 6 * scale)
                .allowsHitTesting(false)
        }
    }
}

// MARK: - 囚笼倾诉页（按住说话 / 文字输入入口）

private struct InsightListeningPage: View {
    let scale: CGFloat
    let onBack: () -> Void
    /// 用户在「说出你的烦恼」框里编辑的文案，随「松开结束」带入聊天首条用户消息。
    let onFinish: (String) -> Void
    let onCancel: () -> Void

    @State private var listeningPromptDraft: String = "说出你的烦恼，我会认真听..."

    var body: some View {
        GeometryReader { _ in
            ZStack(alignment: .top) {
                VStack(spacing: 0) {
                    Spacer().frame(height: AppSafeAreaInset.keyWindowTop() + 10 * scale)

                    HStack {
                        roundBtn("chevron.left", action: onBack)

                        Button(action: {}) {
                            Image(systemName: "map")
                                .gameFont(.section, scale: scale)
                                .foregroundStyle(IP.blue)
                                .frame(width: 40 * scale, height: 40 * scale)
                                .background {
                                    RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                                        .fill(Color.white.opacity(0.95))
                                        .shadow(color: .black.opacity(0.08), radius: 6 * scale, y: 2 * scale)
                                }
                        }
                        .buttonStyle(InsightPressButtonStyle())

                        Spacer(minLength: 0)

                        HStack(spacing: 8 * scale) {
                            roundBtn("forward.end.alt.fill", action: {})
                            roundBtn("square.and.arrow.up", action: {})
                        }
                    }
                    .padding(.horizontal, 12 * scale)
                    .padding(.top, 8 * scale)

                    VStack(spacing: 16 * scale) {
                        listeningWaveform
                            .padding(.top, 26 * scale)

                        Button {
                            IP.insightTapHaptic()
                            onFinish(listeningPromptDraft)
                        } label: {
                            Image(InsightPic.listeningPet)
                                .renderingMode(.original)
                                .resizable()
                                .scaledToFit()
                                .frame(height: 300 / 473 * 180 * scale / (300 / 473))
                                .padding(.top, 4 * scale)
                        }
                        .buttonStyle(InsightPressButtonStyle())

                        VStack(spacing: 4 * scale) {
                            Text("🐶 宠物竖起耳朵")
                                .font(.system(size: 40 / 473 * 20 * scale / (40 / 473), weight: .bold))
                                .foregroundStyle(IP.textDark)
                            Text("（点击宠物开始语音输入）")
                                .font(.system(size: 34 / 473 * 16 * scale / (34 / 473), weight: .semibold))
                                .foregroundStyle(IP.muted)
                        }

                        TextField("说出你的烦恼，我会认真听...", text: $listeningPromptDraft)
                            .font(.system(size: 38 / 473 * 18 * scale / (38 / 473), weight: .bold))
                            .foregroundStyle(IP.textDark)
                            .textInputAutocapitalization(.never)
                            .submitLabel(.done)
                            .onSubmit {
                                let t = listeningPromptDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                                guard !t.isEmpty else { return }
                                IP.insightTapHaptic()
                                onFinish(t)
                            }
                            .padding(.horizontal, 16 * scale)
                            .padding(.vertical, 14 * scale)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background {
                                RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                                    .fill(Color.white.opacity(0.76))
                                    .shadow(color: .black.opacity(0.05), radius: 8 * scale, y: 2 * scale)
                            }
                            .padding(.horizontal, 36 * scale)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var listeningWaveform: some View {
        ZStack {
            HStack(spacing: 4 * scale) {
                ForEach(0..<34, id: \.self) { i in
                    Capsule()
                        .fill(Color(red: 0.82, green: 0.89, blue: 0.96))
                        .frame(width: 2.2 * scale, height: CGFloat((i % 6) + 3) * 4 * scale)
                }
            }
            .opacity(0.9)

            ZStack {
                Circle()
                    .fill(Color(red: 0.86, green: 0.92, blue: 0.99))
                    .frame(width: 86 * scale, height: 86 * scale)
                Circle()
                    .fill(Color(red: 0.75, green: 0.86, blue: 0.98))
                    .frame(width: 64 * scale, height: 64 * scale)
                Circle()
                    .fill(Color(red: 0.40, green: 0.64, blue: 0.93))
                    .frame(width: 46 * scale, height: 46 * scale)
                Image(systemName: "ear")
                    .gameFont(.statValue, scale: scale)
                    .foregroundStyle(Color.white)
            }
        }
    }

    private func roundBtn(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .gameFont(.subtitle, scale: scale)
                .foregroundStyle(IP.textDark)
                .frame(width: 40 * scale, height: 40 * scale)
                .background {
                    RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                        .fill(Color.white.opacity(0.95))
                        .shadow(color: .black.opacity(0.08), radius: 6 * scale, y: 2 * scale)
                }
        }
        .buttonStyle(InsightPressButtonStyle())
    }

}

// MARK: - 倾诉聊天：相机（UIImagePicker）

private struct InsightChatCameraPicker: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    let onImage: (UIImage) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let p = UIImagePickerController()
        p.sourceType = .camera
        p.delegate = context.coordinator
        p.modalPresentationStyle = .fullScreen
        return p
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: InsightChatCameraPicker
        init(_ parent: InsightChatCameraPicker) { self.parent = parent }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.isPresented = false
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            parent.isPresented = false
            if let img = (info[.editedImage] ?? info[.originalImage]) as? UIImage {
                parent.onImage(img)
            }
        }
    }
}

// MARK: - 战术转念弹层（分流 · TACTICAL_BREAKOUT）

private struct InsightTacticalBreakoutSheet: View {
    let scale: CGFloat
    let payload: CognitionTacticalBreakoutPayload
    let onDismiss: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16 * scale) {
                    Text(payload.troubleSummary)
                        .gameFont(.section, scale: scale)
                        .foregroundStyle(IP.textDark)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    HStack(alignment: .top, spacing: 10 * scale) {
                        VStack(alignment: .leading, spacing: 8 * scale) {
                            Text("旧念头")
                                .gameFont(.chip, scale: scale)
                                .foregroundStyle(IP.muted)
                            Text(payload.oldBelief)
                                .gameFont(.chip, scale: scale)
                                .foregroundStyle(Color(red: 0.45, green: 0.22, blue: 0.18))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12 * scale)
                        .background(RoundedRectangle(cornerRadius: 16 * scale, style: .continuous).fill(Color(red: 1.0, green: 0.94, blue: 0.94)))

                        VStack(alignment: .leading, spacing: 8 * scale) {
                            Text("新念头")
                                .gameFont(.chip, scale: scale)
                                .foregroundStyle(IP.muted)
                            Text(payload.newBelief)
                                .gameFont(.chip, scale: scale)
                                .foregroundStyle(Color(red: 0.12, green: 0.48, blue: 0.36))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12 * scale)
                        .background(RoundedRectangle(cornerRadius: 16 * scale, style: .continuous).fill(Color(red: 0.90, green: 0.98, blue: 0.93)))
                    }

                    Text(payload.insight)
                        .gameFont(.rowTitle, scale: scale)
                        .foregroundStyle(IP.blue)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(alignment: .leading, spacing: 10 * scale) {
                        Text("三连微动作（今天就能动）")
                            .gameFont(.captionHeavy, scale: scale)
                            .foregroundStyle(IP.textDark)
                        ForEach(Array(payload.microTasks.prefix(3).enumerated()), id: \.offset) { i, t in
                            HStack(alignment: .top, spacing: 10 * scale) {
                                Text("\(i + 1)")
                                    .gameFont(.body, scale: scale)
                                    .foregroundStyle(.white)
                                    .frame(width: 26 * scale, height: 26 * scale)
                                    .background(Circle().fill(Color(red: 0.22, green: 0.55, blue: 0.96)))
                                Text(t)
                                    .gameFont(.chip, scale: scale)
                                    .foregroundStyle(IP.textDark)
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 0)
                            }
                            .padding(.vertical, 4 * scale)
                        }
                    }
                    .padding(14 * scale)
                    .background(RoundedRectangle(cornerRadius: 18 * scale, style: .continuous).fill(Color(red: 0.97, green: 0.98, blue: 1.0)))
                    .overlay(RoundedRectangle(cornerRadius: 18 * scale, style: .continuous).stroke(Color.black.opacity(0.06), lineWidth: 1))
                }
                .padding(16 * scale)
                .padding(.bottom, 28 * scale)
            }
            .navigationTitle("战术转念")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") {
                        IP.insightTapHaptic()
                        onDismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("收下") {
                        IP.insightTapHaptic()
                        onDismiss()
                    }
                    .gameFont(.subtitle, scale: scale)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

// MARK: - 松开结束后：陪伴聊天页

private struct InsightCompanionChatPage: View {
    @Environment(\.dismiss) private var dismiss
    let scale: CGFloat
    @ObservedObject var cognition: CognitionViewModel
    let onBack: () -> Void
    let onStartVoice: () -> Void
    let onNavigateReframe: () -> Void
    let onOpenReframeWorkbench: (String) -> Void

    @State private var photoPickerItem: PhotosPickerItem?
    @State private var showCameraPicker = false
    @State private var keyboardHeight: CGFloat = 0
    @State private var chatTopToast: String?
    @FocusState private var isInputFocused: Bool

    /// fullScreenCover 自带 safe area，顶部/底部由系统控制，这里只加少量视觉缓冲。
    private var chatTopOffset: CGFloat { 6 * scale }
    private var chatBottomOffset: CGFloat { 8 * scale }

    private func showChatTopToast(_ text: String) {
        chatTopToast = text
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            if chatTopToast == text {
                withAnimation(.easeOut(duration: 0.2)) {
                    chatTopToast = nil
                }
            }
        }
    }

    var body: some View {
        ZStack {
            IP.Chat.page
                .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer().frame(height: chatTopOffset)

                HStack(spacing: 10 * scale) {
                    Button {
                        IP.insightTapHaptic()
                        dismiss()
                        onBack()
                    } label: {
                        Image(systemName: "chevron.left")
                            .gameFont(.section, scale: scale)
                            .foregroundStyle(Color(red: 0.28, green: 0.44, blue: 0.31))
                            .frame(width: 40 * scale, height: 40 * scale)
                            .background(RoundedRectangle(cornerRadius: 12 * scale, style: .continuous).fill(Color.white.opacity(0.95)))
                        .overlay {
                            RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                                .stroke(Color(red: 0.70, green: 0.79, blue: 0.70).opacity(0.65), lineWidth: 1)
                        }
                        .shadow(color: IP.Chat.border.opacity(0.55), radius: 3 * scale, y: 1 * scale)
                    }
                    .buttonStyle(InsightPressButtonStyle())
                    .accessibilityLabel("返回上一页")

                    Spacer(minLength: 0)

                    Button {
                        IP.insightTapHaptic()
                        dismiss()
                        onBack()
                    } label: {
                        Text("退出")
                            .gameFont(.rowTitle, scale: scale)
                            .foregroundStyle(Color(red: 0.17, green: 0.31, blue: 0.24))
                            .padding(.horizontal, 14 * scale)
                            .padding(.vertical, 9 * scale)
                            .background(RoundedRectangle(cornerRadius: 12 * scale, style: .continuous).fill(Color.white.opacity(0.9)))
                            .overlay {
                                RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                                    .stroke(IP.Chat.border, lineWidth: 1)
                            }
                            .shadow(color: IP.Chat.border.opacity(0.45), radius: 4 * scale, y: 1 * scale)
                    }
                    .buttonStyle(InsightPressButtonStyle())
                }
                .padding(.horizontal, 12 * scale)
                .background(IP.Chat.page)

                Text("倾诉聊天")
                    .gameFont(.statValue, scale: scale)
                    .foregroundStyle(IP.greenTitle)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 0)
                    .background(IP.Chat.page)

                if cognition.fiveStageProtocolActive {
                    CognitionFiveStageProgressBar(scale: scale, stage: cognition.conversationStage)
                        .padding(.top, 8 * scale)
                }

                VStack(spacing: 7 * scale) {
                    if let toast = chatTopToast {
                        Text(toast)
                            .gameFont(.chip, scale: scale)
                            .foregroundStyle(Color.white)
                            .padding(.horizontal, 12 * scale)
                            .padding(.vertical, 6 * scale)
                            .background(Capsule().fill(Color(red: 0.16, green: 0.56, blue: 0.34)))
                            .transition(.opacity)
                    }
                    HStack(spacing: 8 * scale) {
                        Button {
                            IP.insightTapHaptic()
                            Task {
                                let ok = await cognition.fileCurrentChatToRosterAndGenerateSOP()
                                if ok {
                                    showChatTopToast("立案成功")
                                } else if let err = cognition.lastError, !err.isEmpty {
                                    showChatTopToast(err)
                                }
                            }
                        } label: {
                            HStack(spacing: 6 * scale) {
                                Image(systemName: "archivebox.fill")
                                    .gameFont(.bodyBold, scale: scale)
                                Text("一键收录到烦恼列表")
                                    .gameFont(.chip, scale: scale)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10 * scale)
                        }
                        .buttonStyle(InsightPressButtonStyle())
                        .disabled(cognition.isBusy || cognition.messages.isEmpty)
                        .opacity((cognition.isBusy || cognition.messages.isEmpty) ? 0.5 : 1)

                        Button {
                            IP.insightTapHaptic()
                            cognition.resetCurrentChatViewOnly()
                            showChatTopToast("已开启新聊天")
                        } label: {
                            HStack(spacing: 6 * scale) {
                                Image(systemName: "eraser.fill")
                                    .gameFont(.bodyBold, scale: scale)
                                Text("清空此页对话")
                                    .gameFont(.chip, scale: scale)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10 * scale)
                        }
                        .buttonStyle(InsightPressButtonStyle())
                        .disabled(cognition.isBusy)
                        .opacity(cognition.isBusy ? 0.5 : 1)
                    }
                    .foregroundStyle(IP.Chat.toolbarText)
                    .padding(.horizontal, 10 * scale)
                    .padding(.vertical, 8 * scale)
                    .background(
                        RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                            .fill(IP.Chat.toolbarBg)
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                            .stroke(IP.Chat.border, lineWidth: 1)
                    }
                }
                .padding(.horizontal, 14 * scale)
                .padding(.top, 4 * scale)
                .background(IP.Chat.page)

                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 9 * scale) {
                            ForEach(companionVisibleMessages) { m in
                                if m.role == .assistant {
                                    botBubble(m.text)
                                } else {
                                    userBubble(m)
                                }
                            }
                            if cognition.isBusy {
                                HStack(spacing: 8 * scale) {
                                    ProgressView()
                                        .scaleEffect(0.9)
                                    Text("对方正在输入…")
                                        .gameFont(.body, scale: scale)
                                        .foregroundStyle(IP.muted)
                                    Spacer(minLength: 0)
                                }
                                .padding(.horizontal, 6 * scale)
                            }
                            Color.clear.frame(height: 1).id("chatBottom")
                        }
                        .padding(.horizontal, 14 * scale)
                        .padding(.top, 10 * scale)
                        .padding(.bottom, max(8 * scale, keyboardHeight > 0 ? 14 * scale : 8 * scale))
                    }
                    .background(IP.Chat.messageArea)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        isInputFocused = true
                    }
                    .onChange(of: cognition.messages.count) { _, _ in
                        withAnimation(.easeOut(duration: 0.2)) {
                            proxy.scrollTo("chatBottom", anchor: .bottom)
                        }
                    }
                    .onChange(of: keyboardHeight) { _, _ in
                        withAnimation(.easeOut(duration: 0.2)) {
                            proxy.scrollTo("chatBottom", anchor: .bottom)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                if let err = cognition.lastError {
                    Text(err)
                        .gameFont(.hint, scale: scale)
                        .foregroundStyle(Color.red.opacity(0.85))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20 * scale)
                        .padding(.top, 4 * scale)
                }

                VStack(spacing: 10 * scale) {
                    inputBar
                    battleCardActions
                }
                .padding(.horizontal, 14 * scale)
                .padding(.top, 10 * scale)
                .padding(.bottom, max(chatBottomOffset, keyboardHeight + 10 * scale))
                .background(IP.Chat.page)
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(IP.Chat.border)
                        .frame(height: 1)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(IP.Chat.page)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(IP.Chat.page)
        .preferredColorScheme(.light)
        .sheet(isPresented: $showCameraPicker) {
            InsightChatCameraPicker(isPresented: $showCameraPicker) { img in
                let data = img.jpegData(compressionQuality: 0.88) ?? Data()
                Task { await cognition.uploadUserChatImage(jpegData: data, caption: nil) }
            }
            .ignoresSafeArea()
        }
        .sheet(item: Binding(
            get: { cognition.tacticalBreakoutPresentation },
            set: { if $0 == nil { cognition.dismissTacticalBreakoutPresentation() } }
        )) { payload in
            InsightTacticalBreakoutSheet(scale: scale, payload: payload) {
                cognition.dismissTacticalBreakoutPresentation()
            }
        }
        .alert(
            "🚩 第一旗",
            isPresented: Binding(
                get: { cognition.firstFlagDraft != nil },
                set: { if !$0 { cognition.dismissFirstFlagDraft() } }
            )
        ) {
            Button("开始第一旗") {
                cognition.dismissFirstFlagDraft()
            }
        } message: {
            if let draft = cognition.firstFlagDraft {
                Text(
                    """
                    现在只做：\(draft.action)
                    时间：\(draft.durationMinutes)分钟
                    完成标准：\(draft.completionStandard)
                    """
                )
            }
        }
        .onChange(of: photoPickerItem) { _, item in
            guard let item else { return }
            Task {
                let data = try? await item.loadTransferable(type: Data.self)
                await MainActor.run { photoPickerItem = nil }
                guard let data else { return }
                await cognition.uploadUserChatImage(jpegData: data, caption: nil)
            }
        }
        .onAppear {
            NotificationCenter.default.post(name: .insightOverlayModeChanged, object: true)
            cognition.refreshFirstFlagDraftIfReady()
        }
        .onDisappear {
            NotificationCenter.default.post(name: .insightOverlayModeChanged, object: false)
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { note in
            guard
                let frame = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect
            else { return }
            let screenHeight = UIScreen.main.bounds.height
            let overlap = max(0, screenHeight - frame.minY)
            withAnimation(.easeOut(duration: 0.2)) {
                keyboardHeight = overlap
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            withAnimation(.easeOut(duration: 0.2)) {
                keyboardHeight = 0
            }
        }
    }

    /// 隐藏五阶导引注入的系统占位句，避免聊天窗出现「（系统：…）」。
    private var companionVisibleMessages: [CognitionChatMessage] {
        cognition.messages.filter { m in
            if m.role == .user, m.text.contains("用户已进入「深度五阶导引」") { return false }
            return true
        }
    }

    private var chatMonsterId: String? {
        let id = cognition.chatThreadId.trimmingCharacters(in: .whitespacesAndNewlines)
        return id == "main" || id.isEmpty ? nil : id
    }

    private var showPostChatBreakdownActions: Bool {
        chatMonsterId != nil && cognition.canRequestQuickBattleCard
    }

    private var battleCardActions: some View {
        VStack(spacing: 10 * scale) {
            if showPostChatBreakdownActions, let mid = chatMonsterId {
                postChatBreakdownActionRow(monsterId: mid)
            }
            if cognition.awaitingSOPCommitConfirmation, cognition.hasPendingBreakdown {
                VStack(spacing: 8 * scale) {
                    Text("已生成 SOP 草案，确认后才会写入「调整 SOP」列表")
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(IP.muted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    pendingSOPDraftPreviewCard
                    HStack(spacing: 10 * scale) {
                        Button {
                            IP.insightTapHaptic()
                            cognition.confirmPendingBreakdownDraftFromUI()
                        } label: {
                            Text("确认生成 SOP")
                                .gameFont(.chip, scale: scale)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11 * scale)
                                .background(
                                    RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                                        .fill(Color(red: 0.18, green: 0.56, blue: 0.34))
                                )
                        }
                        .buttonStyle(InsightPressButtonStyle())
                        .disabled(cognition.isBusy)
                        .opacity(cognition.isBusy ? 0.5 : 1)

                        Button {
                            IP.insightTapHaptic()
                            cognition.cancelPendingBreakdownDraft()
                        } label: {
                            Text("取消")
                                .gameFont(.chip, scale: scale)
                                .foregroundStyle(Color(red: 0.30, green: 0.31, blue: 0.34))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11 * scale)
                                .background(
                                    RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                                        .fill(Color.white)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                                        .stroke(IP.Chat.border, lineWidth: 1)
                                )
                        }
                        .buttonStyle(InsightPressButtonStyle())
                        .disabled(cognition.isBusy)
                        .opacity(cognition.isBusy ? 0.6 : 1)
                    }
                }
            }

            if cognition.fiveStageProtocolActive {
                if cognition.hasPendingFiveStageSOP {
                    Button {
                        IP.insightTapHaptic()
                        cognition.commitPendingFiveStageSOPToHome()
                    } label: {
                        HStack(spacing: 6 * scale) {
                            Image(systemName: "tray.and.arrow.down.fill")
                            Text("立案并同步到认知首页")
                        }
                        .gameFont(.rowTitle, scale: scale)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12 * scale)
                        .background(
                            RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                                .fill(Color(red: 0.16, green: 0.50, blue: 0.42))
                        )
                        .overlay {
                            RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                                .stroke(Color(red: 0.08, green: 0.34, blue: 0.28), lineWidth: 1.5)
                        }
                    }
                    .buttonStyle(InsightPressButtonStyle())
                    .disabled(cognition.isBusy)
                    .opacity(cognition.isBusy ? 0.5 : 1)
                }
                Text("五阶导引进行中：按战报官节奏对话；收到 SOP 后可「立案」同步到正在驯服的怪兽。")
                    .gameFont(.caption, scale: scale)
                    .foregroundStyle(IP.muted)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
            }

            Button {
                Task { _ = await cognition.convertCurrentDiscussionToSOPAndStore() }
            } label: {
                HStack(spacing: 6 * scale) {
                    Image(systemName: "wand.and.stars")
                    Text("生成解决方案")
                }
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12 * scale)
                .background(
                    RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                        .fill(Color(red: 0.63, green: 0.45, blue: 0.88))
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                        .stroke(Color(red: 0.48, green: 0.31, blue: 0.72), lineWidth: 1.5)
                }
            }
            .buttonStyle(InsightPressButtonStyle())
            .disabled(cognition.isBusy || cognition.awaitingSOPCommitConfirmation)
            .opacity((cognition.isBusy || cognition.awaitingSOPCommitConfirmation) ? 0.5 : 1)
        }
    }

    private func postChatBreakdownActionRow(monsterId: String) -> some View {
        VStack(alignment: .leading, spacing: 8 * scale) {
            Text("对话已够深入，可生成转念与行动卡")
                .gameFont(.chip, scale: scale)
                .foregroundStyle(IP.muted)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 8 * scale) {
                Button {
                    IP.insightTapHaptic()
                    Task {
                        let ok = await cognition.requestQuickBattleCard()
                        await MainActor.run {
                            if ok {
                                onOpenReframeWorkbench(monsterId)
                            } else if let err = cognition.lastError, !err.isEmpty {
                                showChatTopToast(err)
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 5 * scale) {
                        Image(systemName: "arrow.left.arrow.right")
                        Text("一键转念")
                    }
                    .gameFont(.captionHeavy, scale: scale)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11 * scale)
                }
                .buttonStyle(InsightPressButtonStyle())
                .disabled(cognition.isBusy)
                .opacity(cognition.isBusy ? 0.5 : 1)

                Button {
                    IP.insightTapHaptic()
                    Task {
                        if cognition.tamingMonsters.first(where: { $0.id == monsterId })?.isPendingCase == true {
                            let filed = await cognition.fileCurrentChatToRosterAndGenerateSOP()
                            await MainActor.run {
                                if filed {
                                    cognition.syncMonsterSOPToActionTab(monsterId: monsterId)
                                    showChatTopToast("已生成行动卡")
                                } else if let err = cognition.lastError, !err.isEmpty {
                                    showChatTopToast(err)
                                }
                            }
                        } else {
                            cognition.syncMonsterSOPToActionTab(monsterId: monsterId)
                            cognition.presentFirstFlagForGeneratedActionCard(monsterId: monsterId)
                            showChatTopToast("已同步行动卡")
                        }
                    }
                } label: {
                    HStack(spacing: 5 * scale) {
                        Image(systemName: "rectangle.stack.fill.badge.plus")
                        Text("生成行动卡")
                    }
                    .gameFont(.captionHeavy, scale: scale)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11 * scale)
                }
                .buttonStyle(InsightPressButtonStyle())
                .disabled(cognition.isBusy)
                .opacity(cognition.isBusy ? 0.5 : 1)
            }
            .foregroundStyle(IP.Chat.toolbarText)
            .padding(.horizontal, 8 * scale)
            .padding(.vertical, 4 * scale)
            .background(
                RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                    .fill(IP.Chat.toolbarBg)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                    .stroke(IP.Chat.border, lineWidth: 1)
            }
        }
    }

    private var pendingSOPDraftPreviewCard: some View {
        VStack(alignment: .leading, spacing: 7 * scale) {
            if let bp = cognition.pendingStrategicBlueprint, !bp.solveModules.isEmpty {
                let modules = Array(bp.solveModules.prefix(3))
                ForEach(0 ..< modules.count, id: \.self) { index in
                    pendingDraftModuleView(modules[index])
                }
            } else {
                let fallback = Array(cognition.pendingBreakdownSteps.prefix(8))
                ForEach(0 ..< fallback.count, id: \.self) { idx in
                    pendingDraftFallbackRow(index: idx, step: fallback[idx])
                }
            }
        }
        .padding(.horizontal, 10 * scale)
        .padding(.vertical, 9 * scale)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 11 * scale, style: .continuous)
                .fill(Color(red: 0.90, green: 0.97, blue: 0.92).opacity(0.42))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 11 * scale, style: .continuous)
                .stroke(Color(red: 0.12, green: 0.42, blue: 0.28).opacity(0.22), lineWidth: 1)
        )
    }

    private func pendingDraftModuleView(_ module: CognitionSolveModuleDTO) -> some View {
        let moduleNameRaw = module.moduleName.trimmingCharacters(in: .whitespacesAndNewlines)
        let moduleName = moduleNameRaw.isEmpty ? "作战模块" : moduleNameRaw
        let targetRaw = module.target.trimmingCharacters(in: .whitespacesAndNewlines)
        let target = (targetRaw.isEmpty ? "推进模块目标" : targetRaw).displayCompressedGoal()
        let steps = Array(module.steps.prefix(3))
        return VStack(alignment: .leading, spacing: 4 * scale) {
            Text("• \(moduleName)：\(target)")
                .gameFont(.captionBold, scale: scale)
                .foregroundStyle(Color(red: 0.16, green: 0.21, blue: 0.30))
                .lineLimit(2)
            ForEach(0 ..< steps.count, id: \.self) { idx in
                pendingDraftStepRow(index: idx, step: steps[idx])
            }
        }
    }

    private func pendingDraftStepRow(index: Int, step: CognitionModuleStepDTO) -> some View {
        let textRaw = step.text.trimmingCharacters(in: .whitespacesAndNewlines)
        let text = textRaw.isEmpty ? "执行一步" : textRaw
        let mins = max(2, step.minutes)
        return Text("  \(index + 1)) \(text)（\(mins) 分钟）")
            .gameFont(.caption, scale: scale)
            .foregroundStyle(Color(red: 0.28, green: 0.31, blue: 0.36))
            .lineLimit(1)
    }

    private func pendingDraftFallbackRow(index: Int, step: String) -> some View {
        Text("\(index + 1). \(step)")
            .gameFont(.caption, scale: scale)
            .foregroundStyle(Color(red: 0.20, green: 0.23, blue: 0.30))
            .lineLimit(1)
    }

    private var inputBar: some View {
        HStack(spacing: 10 * scale) {
            TextField("输入你想说的话...", text: $cognition.draftInput)
                .focused($isInputFocused)
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(IP.textDark)
                .textInputAutocapitalization(.never)
                .submitLabel(.send)
                .onSubmit {
                    Task { await cognition.sendUserText() }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16 * scale)
                .padding(.vertical, 12 * scale)
                .background {
                    RoundedRectangle(cornerRadius: 22 * scale, style: .continuous)
                        .stroke(Color(red: 0.35, green: 0.66, blue: 0.26), lineWidth: 1.5)
                        .background(
                            RoundedRectangle(cornerRadius: 22 * scale, style: .continuous)
                                .fill(Color.white.opacity(0.92))
                        )
                }

            PhotosPicker(selection: $photoPickerItem, matching: .images) {
                Image(systemName: "photo.on.rectangle.angled")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(IP.textDark)
                    .frame(width: 40 * scale, height: 40 * scale)
                    .background(Color.white.opacity(0.95), in: Circle())
                    .overlay { Circle().stroke(IP.Chat.border, lineWidth: 1) }
            }
            .buttonStyle(InsightPressButtonStyle())
            .disabled(cognition.isBusy)

            Button {
                IP.insightTapHaptic()
                guard UIImagePickerController.isSourceTypeAvailable(.camera) else { return }
                showCameraPicker = true
            } label: {
                Image(systemName: "camera.fill")
                    .gameFont(.subtitle, scale: scale)
                    .foregroundStyle(IP.textDark)
                    .frame(width: 40 * scale, height: 40 * scale)
                    .background(Color.white.opacity(0.95), in: Circle())
                    .overlay { Circle().stroke(IP.Chat.border, lineWidth: 1) }
            }
            .buttonStyle(InsightPressButtonStyle())
            .disabled(cognition.isBusy)
            .opacity(UIImagePickerController.isSourceTypeAvailable(.camera) ? 1 : 0.4)

            iconBtn("mic.fill", { onStartVoice() })
                .frame(width: 42 * scale, height: 42 * scale)

            Button {
                Task { await cognition.sendUserText() }
            } label: {
                Image(systemName: "paperplane.fill")
                    .gameFont(.section, scale: scale)
                .foregroundStyle(.white)
                .frame(width: 96 * scale, height: 44 * scale)
                .background(
                    Color(red: 0.48, green: 0.79, blue: 0.30),
                    in: RoundedRectangle(cornerRadius: 22 * scale, style: .continuous)
                )
            }
            .buttonStyle(InsightPressButtonStyle())
            .disabled(cognition.isBusy || cognition.draftInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .opacity(cognition.isBusy ? 0.55 : 1)
        }
        .background(IP.Chat.page)
    }

    private func iconBtn(_ symbol: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .gameFont(.subtitle, scale: scale)
                .foregroundStyle(IP.textDark)
                .frame(width: 40 * scale, height: 40 * scale)
                .background(Color.white.opacity(0.95), in: Circle())
                .overlay {
                    Circle().stroke(IP.Chat.border, lineWidth: 1)
                }
        }
        .buttonStyle(InsightPressButtonStyle())
    }

    private func botBubble(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8 * scale) {
            Image(InsightPic.listeningPet)
                .renderingMode(.original)
                .resizable()
                .scaledToFit()
                .frame(width: 34 * scale, height: 34 * scale)
                .background(Color.white.opacity(0.9), in: Circle())
                .overlay {
                    Circle().stroke(IP.Chat.border, lineWidth: 1)
                }

            Text(text)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(IP.textDark)
                .lineSpacing(3 * scale)
                .padding(.horizontal, 14 * scale)
                .padding(.vertical, 10 * scale)
                .background(IP.Chat.botBubble, in: RoundedRectangle(cornerRadius: 16 * scale, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 16 * scale)
                        .stroke(IP.Chat.border, lineWidth: 0.8)
                }

            Spacer(minLength: 0)
        }
    }

    private func userBubble(_ m: CognitionChatMessage) -> some View {
        let trimmedText = m.text.trimmingCharacters(in: .whitespacesAndNewlines)
        let b64 = m.imageBase64JPEG?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let imgData = Data(base64Encoded: b64)
        let uiImage = imgData.flatMap { UIImage(data: $0) }

        return HStack(alignment: .top, spacing: 8 * scale) {
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 6 * scale) {
                if let uiImage {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: min(240 * scale, UIScreen.main.bounds.width * 0.55))
                        .clipShape(RoundedRectangle(cornerRadius: 12 * scale, style: .continuous))
                }
                if !trimmedText.isEmpty {
                    Text(displayUserText(trimmedText))
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(IP.textDark)
                        .multilineTextAlignment(.trailing)
                }
            }
            .padding(.horizontal, 14 * scale)
            .padding(.vertical, 10 * scale)
            .background(IP.Chat.userBubble, in: RoundedRectangle(cornerRadius: 16 * scale, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                    .stroke(IP.Chat.border, lineWidth: 0.9)
            }
            Image(systemName: "person.crop.circle.fill")
                .gameFont(.heroLarge, scale: scale)
                .foregroundStyle(Color(red: 0.55, green: 0.77, blue: 0.42))
        }
    }

    private func displayUserText(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.contains("请求快速转念战报卡 JSON") { return "快速转念" }
        let compact = trimmed.replacingOccurrences(of: " ", with: "")
        if compact == "一键转换SOP" { return "生成解决方案" }
        return raw
    }
}

/// 五阶导引顶部进度（调研 → 方案）。
private struct CognitionFiveStageProgressBar: View {
    let scale: CGFloat
    let stage: CognitionConversationStage

    var body: some View {
        HStack(spacing: 6 * scale) {
            ForEach(CognitionConversationStage.allCases, id: \.self) { s in
                let reached = s.index <= stage.index
                VStack(spacing: 4 * scale) {
                    Capsule()
                        .fill(reached ? Color(red: 0.42, green: 0.74, blue: 0.45) : Color.white.opacity(0.32))
                        .frame(height: 6 * scale)
                    Text(s.displayTitle)
                        .font(.system(size: 9 * scale, weight: .semibold))
                        .foregroundStyle(s == stage ? Color(red: 0.16, green: 0.42, blue: 0.20) : Color(red: 0.35, green: 0.44, blue: 0.34))
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 11 * scale)
        .padding(.vertical, 9 * scale)
        .background(
            RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                .fill(Color.white.opacity(0.92))
                .overlay(
                    RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                        .stroke(IP.Chat.border, lineWidth: 0.8)
                )
        )
        .padding(.horizontal, 14 * scale)
        .animation(.spring(response: 0.42, dampingFraction: 0.72), value: stage)
    }
}

/// 转念页：当战报 JSON 未带 `solve_modules` 时，用路径/第一步合成占位模块卡（与 VM 兜底一致）。
private enum InsightParallelModuleHelpers {
    static func modules(for s: CognitionSolutionCardPayload) -> [CognitionSolveModuleDTO] {
        if !s.solveModules.isEmpty { return s.solveModules }
        let paths = s.paths.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        let fs = String(s.firstStep.prefix(15))
        if paths.isEmpty {
            return [
                CognitionSolveModuleDTO(
                    moduleName: "开步模块",
                    target: s.problem,
                    milestone: "完成首条验证",
                    steps: [CognitionModuleStepDTO(text: fs.isEmpty ? "立即开做第一步" : fs, minutes: 10)],
                    status: "未开始",
                    illustrationHint: "start"
                ),
            ]
        }
        let names = ["模块一", "模块二", "模块三", "模块四"]
        return paths.prefix(4).enumerated().map { i, p in
            CognitionSolveModuleDTO(
                moduleName: names[i],
                target: String(p.prefix(32)),
                milestone: "完成本模块最小验证",
                steps: [
                    CognitionModuleStepDTO(text: i == 0 ? (fs.isEmpty ? "推进一小步" : fs) : "推进一小步", minutes: 8),
                ],
                status: "未开始",
                illustrationHint: "route"
            )
        }
    }
}

// MARK: - 转念认知页（三步修正念头 · 设计稿一比一）
private struct InsightReframeCognitionPage: View {
    let scale: CGFloat
    @ObservedObject var cognition: CognitionViewModel
    var monsterId: String?
    let onBack: () -> Void

    var body: some View {
        InsightThreeStepReframeView(
            scale: scale,
            cognition: cognition,
            monsterId: monsterId,
            onBack: onBack,
            onGenerateActionCard: nil,
            onReReframe: {
                Task { @MainActor in
                    _ = await cognition.requestAlternateQuickBattleCard()
                }
            }
        )
    }
}

// MARK: - 继续驯服详情（深渊契约）
private struct InsightContinueTamingPage: View {
    private struct SOPRowItem: Identifiable, Equatable {
        let id: UUID
        var title: String
        var durationMinutes: Int
    }

    let scale: CGFloat
    @ObservedObject var cognition: CognitionViewModel
    let sourceMonster: InsightTamingMonster?
    let onBack: () -> Void
    let onBeginFocus: (_ stake: Int, _ forceAbyss: Bool) -> Void

    @State private var stake: Int = 50
    @State private var customStakeText: String = ""
    @State private var showCustomStakeEditor: Bool = false
    @State private var showStartTimePicker: Bool = false
    @State private var plannedStartTime: Date = (Calendar.current.date(bySettingHour: 21, minute: 0, second: 0, of: Date()) ?? Date())
    @State private var sopRows: [SOPRowItem] = []
    @State private var showSOPEditorSheet: Bool = false
    @State private var editingSOPIndex: Int?
    @State private var sopTitleDraft: String = ""
    @State private var sopMinutesDraft: Int = 5
    @State private var sopMinutesText: String = "5"

    private var ivory: Color { Color(red: 0.99, green: 0.98, blue: 0.95) }
    private var heroMonsterSize: CGFloat { max(120 * scale, UIScreen.main.bounds.width * 0.28) }
    private var sourceMessages: [CognitionChatMessage] {
        if let id = sourceMonster?.id {
            return cognition.transcriptMessages(forMonsterStorageId: id)
        }
        return cognition.messages
    }
    private var currentTroubleName: String {
        if let n = sourceMonster?.name.trimmingCharacters(in: .whitespacesAndNewlines), !n.isEmpty {
            return n
        }
        switch cognition.lastBattleCard {
        case .quick(let q): return q.troubleName
        case .deep(let d): return d.troubleName
        case .solution(let s): return s.problem
        case .ambient(let a): return a.headline
        case .none:
            let latestUser = sourceMessages.last(where: { $0.role == .user && !isSyntheticInput($0.text) })?.text ?? ""
            return latestUser.isEmpty ? "当前困扰" : String(latestUser.prefix(12))
        }
    }
    private var currentActionName: String {
        if let n = sourceMonster?.currentStageLabel.trimmingCharacters(in: .whitespacesAndNewlines), !n.isEmpty {
            return "\(currentTroubleName)"
        }
        switch cognition.lastBattleCard {
        case .quick(let q): return q.actionName
        case .deep(let d): return d.actionName
        case .solution(let s): return s.problem
        case .ambient(let a): return a.headline
        case .none: return "继续驯服"
        }
    }
    private var battleSteps: [String] {
        if let m = sourceMonster {
            let summaries = m.sopSteps.map(\.content)
            if !summaries.isEmpty { return Array(summaries.prefix(3)) }
        }
        if cognition.pendingBreakdownSteps.count >= 3 {
            return Array(cognition.pendingBreakdownSteps.prefix(3))
        }
        switch cognition.lastBattleCard {
        case .quick(let q):
            return [
                "写下触发场景：\(currentTroubleName)（不超过30字）",
                "改写旧想法：\(String(q.newPerspective.prefix(22)))",
                "执行微动作：5分钟完成一个可见动作",
            ]
        case .deep(let d):
            var lines = d.solutions.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            if lines.count < 3 {
                lines.append(contentsOf: ["把第一步拆成今天就能完成的小动作", "完成后复盘一句“下一步是什么”"])
            }
            return Array(lines.prefix(3))
        case .solution(let s):
            var lines = [s.firstStep] + s.paths
            lines = lines.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            if lines.count < 3 {
                lines.append(contentsOf: ["补齐缺失信息后立刻执行一个动作", "设置15分钟专注并完成第一轮"])
            }
            return Array(lines.prefix(3))
        case .ambient:
            return [
                "先写下现在最具体的一个事实",
                "把情绪命名成一句短语，避免泛化",
                "执行一个5分钟的可见动作",
            ]
        case .none:
            let dynamic = buildSOPFromConversation()
            if dynamic.count >= 3 { return Array(dynamic.prefix(3)) }
            return ["写下触发场景与事实", "拆出一个5分钟微动作", "执行后记录一句复盘"]
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            Spacer().frame(height: 60 * scale)

            topChrome
                .padding(.horizontal, 12 * scale)
                .padding(.top, 8 * scale)

            toast
                .padding(.horizontal, 14 * scale)
                .padding(.top, 10 * scale)

            VStack(spacing: 12 * scale) {
                instructionCard
                deepCovenantCard
                directStartRow
            }
            .padding(.horizontal, 14 * scale)
            .padding(.top, 14 * scale)

            Spacer(minLength: 18 * scale)
        }
        .frame(maxWidth: .infinity)
        .gameFont(.chip, scale: scale)
        .sheet(isPresented: $showStartTimePicker) {
            VStack(spacing: 12 * scale) {
                Text("设定开始时间")
                    .gameFont(.subtitle, scale: scale)
                DatePicker(
                    "",
                    selection: $plannedStartTime,
                    displayedComponents: .hourAndMinute
                )
                .datePickerStyle(.wheel)
                .labelsHidden()
                .frame(maxHeight: 180 * scale)
                Button("确认") { showStartTimePicker = false }
                    .gameFont(.rowTitle, scale: scale)
            }
            .padding(16 * scale)
            .presentationDetents([.height(300 * scale)])
        }
        .sheet(isPresented: $showSOPEditorSheet) {
            VStack(spacing: 12 * scale) {
                Text(editingSOPIndex == nil ? "添加作战任务" : "修改作战任务")
                    .gameFont(.subtitle, scale: scale)
                TextField("任务名称", text: $sopTitleDraft)
                    .textFieldStyle(.roundedBorder)
                VStack(alignment: .leading, spacing: 8 * scale) {
                    Text("时长（分钟）")
                        .gameFont(.chip, scale: scale)
                    TextField("请输入时长，如 135", text: $sopMinutesText)
                        .keyboardType(.numberPad)
                        .textFieldStyle(.roundedBorder)
                }
                HStack(spacing: 12 * scale) {
                    Button("取消") { showSOPEditorSheet = false }
                    Button("确认") {
                        let title = sopTitleDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !title.isEmpty else { return }
                        let raw = Int(sopMinutesText.trimmingCharacters(in: .whitespacesAndNewlines)) ?? sopMinutesDraft
                        sopMinutesDraft = max(1, raw)
                        sopMinutesText = "\(sopMinutesDraft)"
                        let item = SOPRowItem(id: UUID(), title: title, durationMinutes: sopMinutesDraft)
                        if let idx = editingSOPIndex, idx >= 0, idx < sopRows.count {
                            sopRows[idx] = item
                        } else {
                            sopRows.append(item)
                        }
                        syncSOPRowsToModel()
                        showSOPEditorSheet = false
                    }
                    .gameFont(.rowTitle, scale: scale)
                }
            }
            .padding(16 * scale)
            .presentationDetents([.height(280 * scale)])
        }
        .onAppear {
            guard sopRows.isEmpty else { return }
            sopRows = buildInitialSOPRows()
        }
    }

    private var topChrome: some View {
        ZStack(alignment: .center) {
            HStack(spacing: 0) {
                backCircle
                Spacer(minLength: 0)
            }

            rankPill

            HStack(spacing: 10 * scale) {
                Spacer(minLength: 0)
                roundIcon("speaker.wave.2.fill")
                roundIcon("paperplane.fill")
            }
        }
    }

    private var backCircle: some View {
        Button(action: onBack) {
            Image(systemName: "chevron.left")
                .gameFont(.section, scale: scale)
                .foregroundStyle(Color(red: 0.25, green: 0.52, blue: 0.95))
                .frame(width: 40 * scale, height: 40 * scale)
                .background(
                    Circle()
                        .fill(Color.white.opacity(0.95))
                        .shadow(color: .black.opacity(0.10), radius: 8 * scale, y: 2 * scale)
                )
        }
        .buttonStyle(InsightPressButtonStyle())
    }

    private var rankPill: some View {
        HStack(spacing: 8 * scale) {
            Image(systemName: "trophy.fill")
                .gameFont(.section, scale: scale)
                .foregroundStyle(Color(red: 0.97, green: 0.72, blue: 0.16))
            Text("白银Ⅱ")
                .gameFont(.chip, scale: scale)
                .foregroundStyle(Color(red: 0.35, green: 0.35, blue: 0.35))
            Image(systemName: "chevron.right")
                .gameFont(.chip, scale: scale)
                .foregroundStyle(Color(red: 0.35, green: 0.35, blue: 0.35))
        }
        .padding(.horizontal, 18 * scale)
        .padding(.vertical, 8 * scale)
        .background(
            RoundedRectangle(cornerRadius: 20 * scale, style: .continuous)
                .fill(Color.white.opacity(0.95))
        )
        .shadow(color: .black.opacity(0.04), radius: 8 * scale, y: 2 * scale)
    }

    private func roundIcon(_ systemName: String) -> some View {
        Button(action: {}) {
            Image(systemName: systemName)
                .gameFont(.subtitle, scale: scale)
                .foregroundStyle(Color(red: 0.25, green: 0.52, blue: 0.95))
                .frame(width: 40 * scale, height: 40 * scale)
                .background(
                    Circle().fill(Color.white.opacity(0.95))
                )
        }
        .buttonStyle(InsightPressButtonStyle())
    }

    private var toast: some View {
        HStack(spacing: 10 * scale) {
            Image(InsightPic.continueDragon)
                .resizable()
                .scaledToFit()
                .frame(width: 42 * scale, height: 42 * scale)
                .clipShape(Circle())
                .background(Circle().fill(Color.white.opacity(0.95)))

            HStack(alignment: .firstTextBaseline, spacing: 8 * scale) {
                Text("提升恐惧兽：\(currentActionName)")
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(Color(red: 0.13, green: 0.43, blue: 0.28))
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16 * scale)
        .padding(.vertical, 12 * scale)
        .background(
            RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                .fill(Color.white.opacity(0.90))
        )
    }

    private var instructionCard: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10 * scale) {
                Image(InsightPic.continueScene)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 28 * scale, height: 28 * scale)

                Text("作战指令（钻终SOP）")
                    .gameFont(.subtitle, scale: scale)
                    .foregroundStyle(Color(red: 0.25, green: 0.25, blue: 0.25))
                Spacer(minLength: 0)
                Button {
                    editingSOPIndex = nil
                    sopTitleDraft = ""
                    sopMinutesDraft = 5
                    sopMinutesText = "5"
                    showSOPEditorSheet = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .gameFont(.statValue, scale: scale)
                        .foregroundStyle(Color(red: 0.22, green: 0.52, blue: 0.94))
                }
                .buttonStyle(InsightPressButtonStyle())
            }
            .padding(.horizontal, 16 * scale)
            .padding(.top, 14 * scale)
            .padding(.bottom, 10 * scale)

            VStack(spacing: 10 * scale) {
                ForEach(Array(sopRows.enumerated()), id: \.element.id) { idx, row in
                    stepRow(num: idx + 1, item: row)
                        .swipeActions(edge: .leading, allowsFullSwipe: false) {
                            Button("修改") {
                                editingSOPIndex = idx
                                sopTitleDraft = row.title
                                sopMinutesDraft = row.durationMinutes
                                sopMinutesText = "\(row.durationMinutes)"
                                showSOPEditorSheet = true
                            }
                            .tint(Color(red: 0.22, green: 0.52, blue: 0.88))
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                sopRows.remove(at: idx)
                                syncSOPRowsToModel()
                            } label: {
                                Text("删除")
                            }
                        }
                }
            }
            .padding(.horizontal, 16 * scale)
            .padding(.bottom, 14 * scale)
        }
        .background(
            RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                .fill(ivory)
        )
    }

    private func stepRow(num: Int, item: SOPRowItem) -> some View {
        HStack(spacing: 12 * scale) {
            ZStack {
                Circle().fill(Color(red: 0.86, green: 0.89, blue: 0.98))
                Text("\(num)")
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(Color(red: 0.45, green: 0.55, blue: 0.95))
            }
            .frame(width: 22 * scale, height: 22 * scale)

            Text(item.title)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(Color(red: 0.35, green: 0.38, blue: 0.42))

            Spacer(minLength: 0)

            HStack(spacing: 8 * scale) {
                Button {
                    moveSOPStepUp(num - 1)
                } label: {
                    Image(systemName: "arrow.up.circle")
                        .gameFont(.rowTitle, scale: scale)
                        .foregroundStyle(Color(red: 0.45, green: 0.55, blue: 0.95))
                }
                .buttonStyle(InsightPressButtonStyle())

                Button {
                    moveSOPStepDown(num - 1)
                } label: {
                    Image(systemName: "arrow.down.circle")
                        .gameFont(.rowTitle, scale: scale)
                        .foregroundStyle(Color(red: 0.45, green: 0.55, blue: 0.95))
                }
                .buttonStyle(InsightPressButtonStyle())
            }

            Text("\(item.durationMinutes)min")
                .gameFont(.chip, scale: scale)
                .foregroundStyle(Color(red: 0.45, green: 0.45, blue: 0.45))
        }
    }

    private var deepCovenantCard: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10 * scale) {
                Image(systemName: "fork.knife")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(Color.gray.opacity(0.45))
                Text("深渊契约（可选激励）")
                    .gameFont(.subtitle, scale: scale)
                    .foregroundStyle(Color(red: 0.30, green: 0.35, blue: 0.35))
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16 * scale)
            .padding(.top, 14 * scale)

            VStack(spacing: 12 * scale) {
                quoteBlock

                HStack(alignment: .top, spacing: 12 * scale) {
                    Image(InsightPic.continuePet)
                        .resizable()
                        .scaledToFit()
                        .frame(width: heroMonsterSize, height: heroMonsterSize)

                    VStack(alignment: .leading, spacing: 10 * scale) {
                        timeRow

                        stakeRow

                        infoRow1
                        infoRow2
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button(action: { onBeginFocus(stake, true) }) {
                    HStack(spacing: 8 * scale) {
                        Image(systemName: "pencil")
                            .gameFont(.subtitle, scale: scale)
                        Text("签订深渊契约")
                            .gameFont(.subtitle, scale: scale)
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14 * scale)
                    .background(
                        RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                            .fill(Color(red: 0.23, green: 0.35, blue: 0.90))
                    )
                }
                .buttonStyle(InsightPressButtonStyle())
                .padding(.horizontal, 8 * scale)
                .padding(.bottom, 14 * scale)
            }
            .padding(.horizontal, 16 * scale)
            .padding(.top, 12 * scale)
        }
        .background(
            RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                .fill(ivory)
        )
    }

    private var quoteBlock: some View {
        VStack(spacing: 8 * scale) {
            Text("戴上一副意志力外骨骼")
                .gameFont(.section, scale: scale)
                .foregroundStyle(Color(red: 0.35, green: 0.40, blue: 0.45))
                .lineSpacing(5 * scale)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 16 * scale)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                .fill(Color.white.opacity(0.65))
        )
    }

    private var timeRow: some View {
        Button {
            showStartTimePicker = true
        } label: {
            HStack(spacing: 8 * scale) {
                Image(systemName: "clock")
                    .gameFont(.subtitle, scale: scale)
                    .foregroundStyle(Color(red: 0.40, green: 0.45, blue: 0.55))
                Text("设定晚上开始时间：\(timeText(plannedStartTime))")
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(Color(red: 0.30, green: 0.35, blue: 0.40))
            }
        }
        .buttonStyle(InsightPressButtonStyle())
    }

    private var stakeRow: some View {
        VStack(alignment: .leading, spacing: 8 * scale) {
            Text("押注金额")
                .gameFont(.chip, scale: scale)
                .foregroundStyle(Color(red: 0.30, green: 0.35, blue: 0.40))

            HStack(spacing: 22 * scale) {
                radioOption(amount: 30, selected: stake == 30) { stake = 30 }
                radioOption(amount: 50, selected: stake == 50) { stake = 50 }
                radioOption(amount: 100, selected: stake == 100) { stake = 100 }
                customStakeOption
            }
        }
    }

    private func radioOption(amount: Int, selected: Bool, onTap: @escaping () -> Void) -> some View {
        Button(action: onTap) {
            HStack(spacing: 8 * scale) {
                Circle()
                    .stroke(Color(red: 0.35, green: 0.40, blue: 0.45), lineWidth: 2)
                    .background(Circle().fill(selected ? Color(red: 0.23, green: 0.55, blue: 0.94) : Color.clear).frame(width: 12 * scale, height: 12 * scale))
                    .frame(width: 18 * scale, height: 18 * scale)
                Text("\(amount)")
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(Color(red: 0.30, green: 0.35, blue: 0.40))
            }
        }
        .buttonStyle(InsightPressButtonStyle())
    }

    private var customStakeOption: some View {
        Button {
            customStakeText = stake > 0 ? "\(stake)" : ""
            showCustomStakeEditor = true
        } label: {
            HStack(spacing: 8 * scale) {
                Circle()
                    .stroke(Color(red: 0.35, green: 0.40, blue: 0.45), lineWidth: 2)
                    .background(
                        Circle()
                            .fill((stake != 30 && stake != 50 && stake != 100) ? Color(red: 0.23, green: 0.55, blue: 0.94) : Color.clear)
                            .frame(width: 12 * scale, height: 12 * scale)
                    )
                    .frame(width: 18 * scale, height: 18 * scale)
                Text(stake != 30 && stake != 50 && stake != 100 ? "自定义\(stake)" : "自定义金额")
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(Color(red: 0.30, green: 0.35, blue: 0.40))
            }
        }
        .buttonStyle(InsightPressButtonStyle())
    }

    private var infoRow1: some View {
        HStack(spacing: 10 * scale) {
            Image(systemName: "lightbulb.fill")
                .gameFont(.subtitle, scale: scale)
                .foregroundStyle(Color(red: 0.60, green: 0.60, blue: 0.60))
            Text("按时完成 → 返还押注 + 奖励 50%")
                .gameFont(.bodyBold, scale: scale)
                .foregroundStyle(Color(red: 0.35, green: 0.38, blue: 0.42))
        }
    }

    private var infoRow2: some View {
        HStack(spacing: 10 * scale) {
            Image(systemName: "exclamationmark.triangle.fill")
                .gameFont(.subtitle, scale: scale)
                .foregroundStyle(Color(red: 1.0, green: 0.58, blue: 0.23))
            Text("超时未动 → 押注被深渊吞噬")
                .gameFont(.bodyBold, scale: scale)
                .foregroundStyle(Color(red: 0.35, green: 0.38, blue: 0.42))
        }
    }

    private var directStartRow: some View {
        Button(action: { onBeginFocus(stake, false) }) {
            HStack(spacing: 12 * scale) {
                Image(systemName: "play.fill")
                    .gameFont(.subtitle, scale: scale)
                    .foregroundStyle(Color(red: 0.25, green: 0.35, blue: 0.65))
                Text("直接开始，不签订契约")
                    .gameFont(.subtitle, scale: scale)
                    .foregroundStyle(Color(red: 0.30, green: 0.35, blue: 0.40))
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .gameFont(.subtitle, scale: scale)
                    .foregroundStyle(Color(red: 0.30, green: 0.35, blue: 0.40))
            }
            .padding(.vertical, 14 * scale)
            .padding(.horizontal, 16 * scale)
            .background(
                RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                    .fill(ivory)
                    .overlay {
                        RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.9), lineWidth: 1)
                    }
            )
        }
        .buttonStyle(InsightPressButtonStyle())
        .sheet(isPresented: $showCustomStakeEditor) {
            VStack(spacing: 14 * scale) {
                Text("输入自定义押注金额")
                    .gameFont(.subtitle, scale: scale)
                TextField("例如 66", text: $customStakeText)
                    .keyboardType(.numberPad)
                    .textFieldStyle(.roundedBorder)
                HStack(spacing: 12 * scale) {
                    Button("取消") { showCustomStakeEditor = false }
                    Button("确认") {
                        let raw = Int(customStakeText.trimmingCharacters(in: .whitespacesAndNewlines)) ?? stake
                        stake = min(9999, max(1, raw))
                        showCustomStakeEditor = false
                    }
                }
            }
            .padding(18 * scale)
            .presentationDetents([.height(180 * scale)])
        }
    }

    private func buildInitialSOPRows() -> [SOPRowItem] {
        let seed = battleSteps
        if seed.isEmpty { return [] }
        return seed.enumerated().map { idx, raw in
            let (name, mins) = parseStep(raw, fallbackIndex: idx)
            return SOPRowItem(id: UUID(), title: name, durationMinutes: mins)
        }
    }

    private func parseStep(_ raw: String, fallbackIndex: Int) -> (String, Int) {
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let patterns = ["（", "(", " "]
        for p in patterns {
            if let r = t.range(of: p), t.contains("min") || t.contains("分钟") {
                let left = String(t[..<r.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
                let digits = t.compactMap { $0.isNumber ? String($0) : nil }.joined()
                if let m = Int(digits), !left.isEmpty { return (left, max(1, m)) }
            }
        }
        let fallback = min(20, max(2, Int(Double(max(1, t.count)) / 8.0) + (fallbackIndex == 0 ? 2 : 0)))
        return (t, fallback)
    }

    private func moveSOPStepUp(_ idx: Int) {
        guard idx > 0, idx < sopRows.count else { return }
        sopRows.swapAt(idx, idx - 1)
        syncSOPRowsToModel()
    }

    private func moveSOPStepDown(_ idx: Int) {
        guard idx >= 0, idx < sopRows.count - 1 else { return }
        sopRows.swapAt(idx, idx + 1)
        syncSOPRowsToModel()
    }

    private func syncSOPRowsToModel() {
        guard let id = sourceMonster?.id else { return }
        let payload = sopRows.map { row in
            "\(row.title)（\(row.durationMinutes)min）"
        }
        cognition.replaceMonsterSOPSummaries(id: id, steps: payload)
    }

    private func timeText(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }

    private func isSyntheticInput(_ text: String) -> Bool {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let compact = t.replacingOccurrences(of: " ", with: "")
        return t.hasPrefix("（系统：") || t.hasPrefix("（我点击了")
            || compact == "一键转换SOP" || t == "生成解决方案"
            || t == "深度方案"
    }

    private func buildSOPFromConversation() -> [String] {
        let userTexts = sourceMessages
            .filter { $0.role == .user && !isSyntheticInput($0.text) }
            .map { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !userTexts.isEmpty else { return [] }
        let latest = userTexts.suffix(2).map { String($0.prefix(20)) }
        var result: [String] = []
        result.append("复盘触发点：围绕「\(currentTroubleName)」写下一个事实")
        if let a = latest.first { result.append("澄清卡点：把“\(a)”改写成可执行动作") }
        if let b = latest.dropFirst().first { result.append("立即行动：针对“\(b)”执行5分钟微动作") }
        while result.count < 3 {
            result.append("执行后复盘一句：下一步做什么")
        }
        return result
    }
}

// MARK: - 调整 SOP · 专注倒计时（跑满设定时长才算完成一步）
private struct InsightSOPFocusCountdownView: View {
    let scale: CGFloat
    let stepTitle: String
    let totalSeconds: Int
    let onClose: () -> Void
    let onTimerFinished: () -> Void

    @State private var remaining: Int
    @State private var firedFinish = false

    init(scale: CGFloat, stepTitle: String, totalSeconds: Int, onClose: @escaping () -> Void, onTimerFinished: @escaping () -> Void) {
        self.scale = scale
        self.stepTitle = stepTitle
        self.totalSeconds = totalSeconds
        self.onClose = onClose
        self.onTimerFinished = onTimerFinished
        _remaining = State(initialValue: max(1, totalSeconds))
    }

    var body: some View {
        ZStack {
            Color(red: 0.95, green: 0.96, blue: 0.98).ignoresSafeArea()
            VStack(spacing: 18 * scale) {
                HStack {
                    Button {
                        IP.insightTapHaptic()
                        onClose()
                    } label: {
                        Image(systemName: "chevron.left")
                            .gameFont(.section, scale: scale)
                            .foregroundStyle(IP.blue)
                            .frame(width: 40 * scale, height: 40 * scale)
                            .background(Circle().fill(Color.white.opacity(0.95)))
                    }
                    .buttonStyle(InsightPressButtonStyle())
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 16 * scale)
                .padding(.top, AppSafeAreaInset.keyWindowTop() + 6 * scale)

                Text("专注作战")
                    .gameFont(.statValue, scale: scale)
                    .foregroundStyle(IP.textDark)

                Text(stepTitle)
                    .gameFont(.subtitle, scale: scale)
                    .foregroundStyle(IP.muted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20 * scale)

                Text(formatMMSS(remaining))
                    .font(.system(size: 44 * scale, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color(red: 0.22, green: 0.48, blue: 0.94))
                    .monospacedDigit()

                Text("倒计时结束前离开将不会记录本步完成")
                    .gameFont(.body, scale: scale)
                    .foregroundStyle(IP.muted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24 * scale)

                Spacer(minLength: 0)
            }
        }
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in
            guard !firedFinish else { return }
            if remaining <= 1 {
                firedFinish = true
                remaining = 0
                IP.insightTapHaptic()
                onTimerFinished()
                return
            }
            remaining -= 1
        }
    }

    private func formatMMSS(_ sec: Int) -> String {
        let s = max(0, sec)
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
}

// MARK: - 调整 SOP 详情页
private struct InsightSOPAdjustPage: View {
    private struct SOPRowItem: Identifiable, Equatable {
        let id: UUID
        var title: String
        var durationMinutes: Int
    }

    private struct SOPFocusPayload: Identifiable {
        let stepId: UUID
        let title: String
        let minutes: Int
        var id: UUID { stepId }
    }

    private struct ModuleEditorPayload: Identifiable {
        struct StepDraft: Identifiable {
            var id: UUID
            var text: String
            var minutes: Int
        }

        let id = UUID()
        let moduleIndex: Int
        var moduleName: String
        var target: String
        var milestone: String
        var status: String
        var steps: [StepDraft]
    }

    private struct DeletedModuleSnapshot {
        var index: Int
        var module: CognitionSolveModuleDTO
    }

    private struct ModuleDetailPayload: Identifiable {
        let id = UUID()
        let moduleIndex: Int
        let module: CognitionSolveModuleDTO
    }

    private struct ModuleExecutionDetailPage: View {
        let scale: CGFloat
        let title: String
        let category: String
        let filedDate: String
        let module: CognitionSolveModuleDTO
        let monsterId: String
        let moduleName: String
        @ObservedObject var cognition: CognitionViewModel
        let reviewNoteForStep: (CognitionModuleStepDTO) -> String
        @State private var selectedStepIndex: Int?
        let onStartNow: (CognitionModuleStepDTO) -> Void
        let onBack: () -> Void

        init(
            scale: CGFloat,
            title: String,
            category: String,
            filedDate: String,
            module: CognitionSolveModuleDTO,
            monsterId: String,
            moduleName: String,
            cognition: CognitionViewModel,
            reviewNoteForStep: @escaping (CognitionModuleStepDTO) -> String,
            onStartNow: @escaping (CognitionModuleStepDTO) -> Void,
            onBack: @escaping () -> Void
        ) {
            self.scale = scale
            self.title = title
            self.category = category
            self.filedDate = filedDate
            self.module = module
            self.monsterId = monsterId
            self.moduleName = moduleName
            self.cognition = cognition
            self.reviewNoteForStep = reviewNoteForStep
            self.onStartNow = onStartNow
            self.onBack = onBack
            let mid = monsterId
            let modName = moduleName
            let firstUndone = module.steps.firstIndex(where: { step in
                let text = step.text.trimmingCharacters(in: .whitespacesAndNewlines)
                return !cognition.isModuleStepCompleted(monsterId: mid, moduleName: modName, stepText: text)
            })
            _selectedStepIndex = State(initialValue: firstUndone ?? (module.steps.isEmpty ? nil : 0))
        }

        private func isStepDone(_ step: CognitionModuleStepDTO) -> Bool {
            let text = step.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { return false }
            return cognition.isModuleStepCompleted(monsterId: monsterId, moduleName: moduleName, stepText: text)
        }

        private var doneCount: Int { module.steps.filter { isStepDone($0) }.count }
        private var totalCount: Int { max(1, module.steps.count) }
        private var completionPercent: Int { Int(Double(doneCount) / Double(totalCount) * 100) }

        var body: some View {
            ZStack(alignment: .top) {
                LinearGradient(
                    colors: [
                        Color(red: 0.74, green: 0.89, blue: 0.98),
                        Color(red: 0.95, green: 0.98, blue: 0.92),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                VStack(spacing: 0) {
                    topBar
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 14 * scale) {
                            headerMeta
                            targetSection
                            sopSection
                            Color.clear.frame(height: 24 * scale)
                        }
                        .padding(.horizontal, 14 * scale)
                        .padding(.top, 8 * scale)
                    }
                    startNowBar
                }
            }
        }

        private var topBar: some View {
            HStack(spacing: 10 * scale) {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .gameFont(.section, scale: scale)
                        .foregroundStyle(Color(red: 0.25, green: 0.42, blue: 0.26))
                        .frame(width: 40 * scale, height: 40 * scale)
                        .background(Circle().fill(Color.white.opacity(0.94)))
                        .overlay(Circle().stroke(Color.black.opacity(0.08), lineWidth: 1))
                }
                .buttonStyle(InsightPressButtonStyle())

                Spacer(minLength: 0)

                Circle()
                    .fill(Color.white.opacity(0.88))
                    .frame(width: 36 * scale, height: 36 * scale)
                    .overlay(Image(systemName: "pause.rectangle").gameFont(.subtitle, scale: scale).foregroundStyle(Color(red: 0.30, green: 0.53, blue: 0.34)))
                Circle()
                    .fill(Color.white.opacity(0.88))
                    .frame(width: 36 * scale, height: 36 * scale)
                    .overlay(Image(systemName: "arrowshape.turn.up.right").gameFont(.subtitle, scale: scale).foregroundStyle(Color(red: 0.30, green: 0.53, blue: 0.34)))
            }
            .padding(.horizontal, 14 * scale)
            .padding(.top, 60)
        }

        private var headerMeta: some View {
            VStack(alignment: .leading, spacing: 12 * scale) {
                Text(title)
                    .gameFont(.hero, scale: scale)
                    .foregroundStyle(Color(red: 0.18, green: 0.16, blue: 0.14))
                    .lineLimit(2)
                HStack(spacing: 8 * scale) {
                    Label("立案：\(filedDate)", systemImage: "calendar")
                        .gameFont(.chip, scale: scale)
                    Divider().frame(height: 12 * scale)
                    Label("类别：\(category)", systemImage: "tag")
                        .gameFont(.chip, scale: scale)
                }
                .foregroundStyle(Color(red: 0.25, green: 0.33, blue: 0.24))
                .padding(.horizontal, 12 * scale)
                .padding(.vertical, 10 * scale)
                .background(RoundedRectangle(cornerRadius: 12 * scale, style: .continuous).fill(Color.white.opacity(0.82)))
                .overlay(RoundedRectangle(cornerRadius: 12 * scale, style: .continuous).stroke(Color.black.opacity(0.08), lineWidth: 1))
            }
        }

        private var targetSection: some View {
            VStack(alignment: .leading, spacing: 10 * scale) {
                Text("🌱 模块目标")
                    .font(.system(size: 19 * scale, weight: .black, design: .rounded))
                    .foregroundStyle(Color(red: 0.23, green: 0.28, blue: 0.16))
                VStack(alignment: .leading, spacing: 8 * scale) {
                    Text(
                        module.target.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                            ? "推进该模块核心目标".displayCompressedGoal()
                            : module.target.displayCompressedGoal()
                    )
                        .gameFont(.rowTitle, scale: scale)
                        .foregroundStyle(Color(red: 0.23, green: 0.21, blue: 0.17))
                    Text("里程碑：\(module.milestone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "完成本模块关键验证" : module.milestone)")
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(Color(red: 0.36, green: 0.40, blue: 0.19))
                    HStack(spacing: 8 * scale) {
                        Text("模块进度")
                            .gameFont(.bodyBold, scale: scale)
                            .foregroundStyle(Color(red: 0.28, green: 0.30, blue: 0.22))
                        GeometryReader { g in
                            let ratio = max(0, min(1, CGFloat(doneCount) / CGFloat(max(1, totalCount))))
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color(red: 0.93, green: 0.90, blue: 0.83))
                                Capsule()
                                    .fill(Color(red: 0.46, green: 0.73, blue: 0.17))
                                    .frame(width: g.size.width * ratio)
                                    .animation(.spring(response: 0.5, dampingFraction: 0.7), value: ratio)
                            }
                        }
                        .frame(height: 14 * scale)
                        Text("\(completionPercent)%")
                            .animation(.easeInOut(duration: 0.3), value: completionPercent)
                            .gameFont(.hero, scale: scale)
                            .foregroundStyle(Color(red: 0.42, green: 0.63, blue: 0.17))
                    }
                }
                .padding(14 * scale)
                .background(RoundedRectangle(cornerRadius: 18 * scale, style: .continuous).fill(Color.white.opacity(0.9)))
                .overlay(RoundedRectangle(cornerRadius: 18 * scale, style: .continuous).stroke(Color(red: 0.86, green: 0.88, blue: 0.78), lineWidth: 1))
            }
        }

        private var sopSection: some View {
            VStack(alignment: .leading, spacing: 10 * scale) {
                Text("🖊️ 落地 SOP")
                    .font(.system(size: 19 * scale, weight: .black, design: .rounded))
                    .foregroundStyle(Color(red: 0.23, green: 0.28, blue: 0.16))
                ForEach(Array(module.steps.enumerated()), id: \.offset) { idx, step in
                    let done = isStepDone(step)
                    VStack(alignment: .leading, spacing: 8 * scale) {
                        HStack(alignment: .center, spacing: 10 * scale) {
                            // 模块步骤仅能通过行动页专注计时跑满后自动完成，不可点击切换
                            Circle()
                                .fill(done ? Color(red: 0.23, green: 0.76, blue: 0.21) : Color.clear)
                                .frame(width: 28 * scale, height: 28 * scale)
                                .overlay(Circle().stroke(done ? Color(red: 0.16, green: 0.65, blue: 0.18) : Color(red: 0.60, green: 0.53, blue: 0.40), lineWidth: 2))
                                .overlay(
                                    Group {
                                        if done {
                                            Image(systemName: "checkmark")
                                                .gameFont(.captionHeavy, scale: scale)
                                                .foregroundStyle(.white)
                                        } else {
                                            Image(systemName: "circle")
                                                .gameFont(.micro, scale: scale)
                                                .foregroundStyle(Color.clear)
                                        }
                                    }
                                )
                                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: done)
                            Text("\(cnOrdinal(idx + 1))步：\(step.text) · \(max(2, step.minutes))分钟")
                                .gameFont(.subtitle, scale: scale)
                                .foregroundStyle(done ? Color(red: 0.23, green: 0.76, blue: 0.21) : Color(red: 0.19, green: 0.18, blue: 0.16))
                                .strikethrough(done, color: Color(red: 0.23, green: 0.76, blue: 0.21))
                        }

                        HStack(alignment: .top, spacing: 8 * scale) {
                            RoundedRectangle(cornerRadius: 7 * scale, style: .continuous)
                                .fill(done ? Color(red: 0.90, green: 0.98, blue: 0.91) : Color.white)
                                .frame(width: 30 * scale, height: 30 * scale)
                                .overlay(Image(systemName: done ? "checkmark.seal.fill" : "note.text").gameFont(.rowTitle, scale: scale).foregroundStyle(done ? Color(red: 0.23, green: 0.76, blue: 0.21) : Color(red: 0.84, green: 0.66, blue: 0.20)))
                                .overlay(RoundedRectangle(cornerRadius: 7 * scale, style: .continuous).stroke(done ? Color(red: 0.23, green: 0.76, blue: 0.21).opacity(0.4) : Color.black.opacity(0.1), lineWidth: 1))
                            VStack(alignment: .leading, spacing: 3 * scale) {
                                Text(done ? "✅ 已完成 · 复盘笔记" : "内嵌复盘笔记栏")
                                    .gameFont(.hint, scale: scale)
                                    .foregroundStyle(done ? Color(red: 0.23, green: 0.76, blue: 0.21) : Color(red: 0.54, green: 0.55, blue: 0.53))
                                Text(done ? reviewNoteForStep(step).isEmpty ? "专注完成后可在此记录复盘…" : reviewNoteForStep(step) : "复盘：\(reviewNoteForStep(step))")
                                    .gameFont(.bodyBold, scale: scale)
                                    .foregroundStyle(Color(red: 0.38, green: 0.39, blue: 0.37))
                                    .lineLimit(2)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 10 * scale)
                        .padding(.vertical, 9 * scale)
                        .background(RoundedRectangle(cornerRadius: 10 * scale, style: .continuous).fill(done ? Color(red: 0.92, green: 0.99, blue: 0.93) : Color(red: 0.98, green: 0.95, blue: 0.93)))
                        .overlay(RoundedRectangle(cornerRadius: 10 * scale, style: .continuous).stroke(done ? Color(red: 0.23, green: 0.76, blue: 0.21).opacity(0.3) : Color.black.opacity(0.06), lineWidth: done ? 1.5 : 1))
                        .animation(.easeInOut(duration: 0.3), value: done)
                    }
                    .padding(12 * scale)
                    .background(RoundedRectangle(cornerRadius: 16 * scale, style: .continuous).fill(Color.white.opacity(0.88)))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                            .stroke(
                                selectedStepIndex == idx
                                    ? Color(red: 0.28, green: 0.58, blue: 0.94)
                                    : Color(red: 0.86, green: 0.88, blue: 0.82),
                                lineWidth: selectedStepIndex == idx ? 2 : 1
                            )
                    )
                    .onTapGesture {
                        selectedStepIndex = idx
                    }
                }
            }
        }

        /// 拆分子视图，避免 `if / else + 同一组修饰符` 导致编译器类型推断超时。
        private var focusStepCompletedBanner: some View {
            HStack(spacing: 10 * scale) {
                Image(systemName: "checkmark.seal.fill")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(Color(red: 0.18, green: 0.65, blue: 0.35))
                VStack(alignment: .leading, spacing: 3 * scale) {
                    Text("本步已通过专注计时完成")
                        .gameFont(.subtitle, scale: scale)
                        .foregroundStyle(Color(red: 0.16, green: 0.48, blue: 0.28))
                    Text("仅能由行动页计时跑满后自动勾选，无法在此点击完成")
                        .gameFont(.caption, scale: scale)
                        .foregroundStyle(IP.muted)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16 * scale)
            .frame(height: 52 * scale)
            .background(
                RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                    .fill(Color(red: 0.92, green: 0.98, blue: 0.93))
            )
        }

        private func focusStepStartButton(selectedStep: CognitionModuleStepDTO?) -> some View {
            Button {
                IP.insightTapHaptic()
                guard let selectedStep else { return }
                onStartNow(selectedStep)
            } label: {
                HStack {
                    Image(systemName: "bolt.fill")
                        .gameFont(.chip, scale: scale)
                    Text("一键开始")
                        .gameFont(.section, scale: scale)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .gameFont(.chip, scale: scale)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 16 * scale)
                .frame(height: 52 * scale)
                .background(
                    RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                        .fill(Color(red: 0.47, green: 0.33, blue: 0.84))
                )
            }
            .buttonStyle(InsightPressButtonStyle())
            .disabled(selectedStep == nil)
        }

        private var startNowBar: AnyView {
            let selectedStep: CognitionModuleStepDTO? = {
                guard let idx = selectedStepIndex, module.steps.indices.contains(idx) else { return nil }
                return module.steps[idx]
            }()
            let stepDone = selectedStep.map { isStepDone($0) } ?? false
            let noSelection = selectedStep == nil
            let horizontalPad = 14 * scale
            let topPad = 10 * scale
            let bottomPad = max(10 * scale, AppSafeAreaInset.keyWindowBottom() + 6 * scale)
            let main: AnyView = stepDone
                ? AnyView(focusStepCompletedBanner.opacity(noSelection ? 0.45 : 1))
                : AnyView(focusStepStartButton(selectedStep: selectedStep).opacity(noSelection ? 0.45 : 1))
            return AnyView(
                VStack(spacing: 0) {
                    main
                        .padding(.horizontal, horizontalPad)
                        .padding(.top, topPad)
                        .padding(.bottom, bottomPad)
                }
                .background(
                    LinearGradient(
                        colors: [Color.white.opacity(0.02), Color.white.opacity(0.55)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            )
        }

        private func cnOrdinal(_ n: Int) -> String {
            let units = ["零", "一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]
            if n >= 0, n < units.count { return "第\(units[n])" }
            return "第\(n)"
        }
    }

    private struct ModuleEditorPanel: View {
        @State var draft: ModuleEditorPayload
        let onCancel: () -> Void
        let onSave: (ModuleEditorPayload) -> Void

        var body: some View {
            NavigationStack {
                List {
                    Section("模块信息") {
                        TextField("模块名称", text: $draft.moduleName)
                        TextField("模块目标", text: $draft.target)
                        TextField("模块里程碑", text: $draft.milestone)
                    }
                    Section("模块 SOP 步骤") {
                        ForEach($draft.steps) { $step in
                            VStack(alignment: .leading, spacing: 8) {
                                TextField("步骤名称", text: $step.text)
                                HStack {
                                    Text("时长")
                                    Spacer()
                                    Stepper(value: $step.minutes, in: 2 ... 90) {
                                        Text("\(step.minutes) 分钟")
                                    }
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .onDelete { idx in
                            draft.steps.remove(atOffsets: idx)
                        }
                        Button {
                            draft.steps.append(.init(id: UUID(), text: "新增步骤", minutes: 8))
                        } label: {
                            Label("新增步骤", systemImage: "plus.circle.fill")
                        }
                    }
                }
                .navigationTitle("调整模块SOP")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("取消") { onCancel() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("保存") { onSave(draft) }
                    }
                }
            }
        }
    }

    private struct SwipeableModuleCard<Content: View>: View {
        let onEdit: () -> Void
        let onDelete: () -> Void
        let content: Content

        @State private var offsetX: CGFloat = 0
        @State private var settled: CGFloat = 0
        /// nil = 方向未锁定；true = 横向滑动（接管手势）；false = 纵向滑动（让给 ScrollView）
        @State private var horizontalLock: Bool? = nil

        init(onEdit: @escaping () -> Void, onDelete: @escaping () -> Void, @ViewBuilder content: () -> Content) {
            self.onEdit = onEdit
            self.onDelete = onDelete
            self.content = content()
        }

        var body: some View {
            ZStack {
                HStack(spacing: 0) {
                    Spacer(minLength: 0)
                    Button(action: onEdit) {
                        Label("修改", systemImage: "slider.horizontal.3")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 80)
                            .frame(maxHeight: .infinity)
                            .background(Color(red: 0.18, green: 0.55, blue: 0.95))
                    }
                    Button(action: onDelete) {
                        Label("删除", systemImage: "trash.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 80)
                            .frame(maxHeight: .infinity)
                            .background(Color.red)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                content
                    .offset(x: offsetX)
                    .gesture(
                        DragGesture(minimumDistance: 12)
                            .onChanged { value in
                                // 首次触发时根据运动方向锁定轴向
                                if horizontalLock == nil {
                                    horizontalLock = abs(value.translation.width) > abs(value.translation.height)
                                }
                                // 纵向手势：直接忽略，将控制权交给外层 ScrollView
                                guard horizontalLock == true else { return }
                                let next = settled + value.translation.width
                                offsetX = min(0, max(-160, next))
                            }
                            .onEnded { _ in
                                defer { horizontalLock = nil }
                                guard horizontalLock == true else { return }
                                withAnimation(.spring(response: 0.22, dampingFraction: 0.9)) {
                                    if offsetX < -80 {
                                        settled = -160
                                        offsetX = -160
                                    } else {
                                        settled = 0
                                        offsetX = 0
                                    }
                                }
                            }
                    )
            }
            .frame(height: nil)
            .contentShape(Rectangle())
            .onTapGesture {
                guard settled != 0 else { return }
                withAnimation(.spring(response: 0.22, dampingFraction: 0.9)) {
                    settled = 0
                    offsetX = 0
                }
            }
        }
    }

    private struct SOPRowPersist: Codable {
        let id: UUID
        var title: String
        var durationMinutes: Int
    }

    let scale: CGFloat
    @ObservedObject var cognition: CognitionViewModel
    let sourceMonster: InsightTamingMonster?
    let onBack: () -> Void

    @State private var sopRows: [SOPRowItem] = []
    @State private var sopReorderMode: EditMode = .inactive
    @State private var selectedLogForReview: InsightProcessLogEntry?
    @State private var reviewDraft: String = ""
    @State private var showSOPEditorSheet = false
    @State private var editingSOPIndex: Int?
    @State private var sopTitleDraft: String = ""
    @State private var sopMinutesText: String = "8"
    @State private var focusPayload: SOPFocusPayload?
    @State private var moduleEditorPayload: ModuleEditorPayload?
    @State private var moduleDetailPayload: ModuleDetailPayload?
    @State private var recentlyDeletedModule: DeletedModuleSnapshot?
    @State private var showAddReviewSheet = false
    @State private var standaloneReviewDraft: String = ""
    /// 当前选中的 SOP 步骤（点击列表行切换）；「开始专注」仅针对选中且尚未完成计时的步骤。
    @State private var selectedSOPStepId: UUID?

    private var cardBg: Color { Color(red: 0.98, green: 0.98, blue: 0.98) }
    private var panelBorder: Color { Color.black.opacity(0.08) }
    private var sourceMessages: [CognitionChatMessage] {
        if let id = sourceMonster?.id { return cognition.transcriptMessages(forMonsterStorageId: id) }
        return cognition.messages
    }
    private var monsterId: String? { sourceMonster?.id }

    private var troubleName: String {
        let name = (liveMonster?.name ?? sourceMonster?.name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "当前烦恼" : name
    }
    private var troubleCategory: String {
        if troubleName.contains("编程") || troubleName.contains("程序") { return "技能·编程入门" }
        if troubleName.contains("社交") { return "重业·社交沟通" }
        if troubleName.contains("薪") || troubleName.contains("职") { return "重业·职场沟通" }
        return "重业·问题拆解"
    }

    /// 与列表同步后的怪兽（含 `strategicBlueprint`）
    private var liveMonster: InsightTamingMonster? {
        guard let id = monsterId else { return nil }
        return cognition.tamingMonsters.first(where: { $0.id == id })
    }

    private var liveBlueprint: CognitionStrategicBlueprintPayload? {
        if let bp = liveMonster?.strategicBlueprint { return bp }
        // 调整 SOP 必须强绑定当前怪兽，禁止读取主线程悬挂蓝图，避免跨烦恼串台。
        return nil
    }

    private func stepDone(_ row: SOPRowItem) -> Bool {
        guard let mid = monsterId,
              let monster = cognition.tamingMonsters.first(where: { $0.id == mid })
        else { return false }
        return monster.sopSteps.first(where: { $0.id == row.id })?.status == .done
    }

    private func moduleStepDone(moduleName: String, stepText: String) -> Bool {
        guard let mid = monsterId else { return false }
        return cognition.isModuleStepCompleted(monsterId: mid, moduleName: moduleName, stepText: stepText)
    }

    private func normalizeCompletionText(_ text: String) -> String {
        let folded = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "（", with: "(")
            .replacingOccurrences(of: "）", with: ")")
        let removable = CharacterSet.whitespacesAndNewlines
            .union(.punctuationCharacters)
            .union(.symbols)
        let scalars = folded.unicodeScalars.filter { !removable.contains($0) }
        return String(String.UnicodeScalarView(scalars)).lowercased()
    }

    private func moduleCompletionStatus(_ mod: CognitionSolveModuleDTO) -> (done: Int, total: Int, status: String) {
        let moduleName = mod.moduleName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "作战模块" : mod.moduleName
        let steps = mod.steps
            .map { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !steps.isEmpty else { return (0, 0, "未开始") }
        let done = steps.filter { moduleStepDone(moduleName: moduleName, stepText: $0) }.count
        if done == 0 { return (0, steps.count, "未开始") }
        if done >= steps.count { return (steps.count, steps.count, "已完成") }
        return (done, steps.count, "进行中")
    }

    private var remainingCount: Int {
        sopRows.filter { !stepDone($0) }.count
    }

    private var persistedLogs: [InsightProcessLogEntry] {
        guard let id = monsterId else { return [] }
        return cognition.processLogs(for: id)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 10 * scale) {
                overviewCard
                modulesPanel
                if !displayMilestones.isEmpty {
                    adjustSOPMilestonesSection(displayMilestones)
                }
                cognitionCard
                Color.clear.frame(height: max(100, AppSafeAreaInset.keyWindowBottom() + 56 * scale))
            }
            .padding(.horizontal, 14 * scale)
            .padding(.top, 8 * scale)
            .padding(.bottom, 20 * scale)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Color.clear)
        .environment(\.editMode, $sopReorderMode)
        .safeAreaInset(edge: .top, spacing: 0) { adjustSOPTopBar }
        .sheet(isPresented: $showSOPEditorSheet) { sopEditorSheet }
        .sheet(item: $moduleEditorPayload) { payload in
            moduleEditorSheet(payload)
        }
        .fullScreenCover(item: $moduleDetailPayload) { payload in
            let module = resolvedModuleFromPayload(payload)
            let moduleName = moduleDisplayName(module)
            let mid = monsterId ?? ""
            ModuleExecutionDetailPage(
                scale: scale,
                title: "\(troubleName) · \(moduleName)",
                category: displayBlueprint?.category ?? troubleCategory,
                filedDate: fullDateText(),
                module: module,
                monsterId: mid,
                moduleName: moduleName,
                cognition: cognition,
                reviewNoteForStep: { step in
                    stepReviewNote(moduleName: moduleName, step: step)
                },
                onStartNow: { step in
                    let stepTitle = step.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "推进模块一步" : step.text.trimmingCharacters(in: .whitespacesAndNewlines)
                    let stepMinutes = max(2, step.minutes)
                    moduleDetailPayload = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                        NotificationCenter.default.post(
                            name: .insightRequestOpenActionFocus,
                            object: [
                                "forceAbyss": false,
                                "stepTitle": stepTitle,
                                "stepMinutes": stepMinutes,
                                "monsterId": mid,
                                "moduleName": moduleName,
                            ] as [String: Any]
                        )
                    }
                },
                onBack: { moduleDetailPayload = nil }
            )
        }
        .sheet(item: $selectedLogForReview) { row in logReviewSheet(row) }
        .sheet(isPresented: $showAddReviewSheet) { addReviewSheet }
        .fullScreenCover(item: $focusPayload) { payload in
            InsightSOPFocusCountdownView(
                scale: scale,
                stepTitle: payload.title,
                totalSeconds: max(60, payload.minutes * 60),
                onClose: { focusPayload = nil },
                onTimerFinished: {
                    guard let mid = monsterId else {
                        focusPayload = nil
                        return
                    }
                    cognition.markInsightSOPStepTimerFinished(
                        monsterId: mid,
                        stepId: payload.stepId,
                        stepTitle: payload.title,
                        durationMinutes: payload.minutes
                    )
                    focusPayload = nil
                    advanceSelectionAfterCompletingStep(completedId: payload.stepId)
                }
            )
        }
        .onAppear {
            refreshSOPRowsFromDialogueAndStore()
            NotificationCenter.default.post(name: .insightOverlayModeChanged, object: true)
        }
        .onReceive(NotificationCenter.default.publisher(for: .insightTamingMonstersDidPersist)) { _ in
            refreshSOPRowsFromDialogueAndStore()
        }
        // moduleStepCompletions 变化时（由 CognitionViewModel.reloadModuleStepCompletions 触发 objectWillChange）
        // SwiftUI 自动重绘，无需在此手动处理。
        .onChange(of: cognition.pendingFiveStageSOP) { _, _ in
            refreshSOPRowsFromDialogueAndStore()
        }
        .onChange(of: cognition.pendingBreakdownSteps) { _, _ in
            refreshSOPRowsFromDialogueAndStore()
        }
        .onChange(of: cognition.tamingMonsters) { _, _ in
            guard let mid = monsterId else { return }
            // 仅当怪兽 summaries 发生变化时才强制刷新，避免不相关变化打断用户编辑。
            let latestSummaries = cognition.tamingMonsters.first(where: { $0.id == mid })?.sopSteps.map(\.content) ?? []
            let fp = latestSummaries.enumerated().map { idx, raw in
                let (t, m) = parseStep(raw, fallbackIndex: idx)
                return "\(t)|\(m)"
            }.joined(separator: "\u{1e}")
            let fpKey = "insightSOPAdjustCanon.fp.v2.semantic." + mid
            let stored = UserDefaults.standard.string(forKey: fpKey) ?? ""
            if fp != stored {
                refreshSOPRowsFromDialogueAndStore()
            }
        }
        .onDisappear {
            NotificationCenter.default.post(name: .insightOverlayModeChanged, object: false)
        }
    }

    private var displayBlueprint: CognitionStrategicBlueprintPayload? {
        if let bp = liveBlueprint, !bp.solveModules.isEmpty { return bp }
        return nil
    }

    private var displayMilestones: [CognitionMilestoneTimelineDTO] {
        var out: [CognitionMilestoneTimelineDTO] = []
        for log in persistedLogs.sorted(by: { $0.createdAtTimeInterval > $1.createdAtTimeInterval }).prefix(5) {
            out.append(
                CognitionMilestoneTimelineDTO(
                    date: shortDate(log.createdAtTimeInterval),
                    event: String(log.title.prefix(20)),
                    iconType: log.isCompleted ? "trophy" : "flag"
                )
            )
        }
        if out.isEmpty, !sopRows.isEmpty {
            let done = sopRows.filter(stepDone).count
            let total = sopRows.count
            if done > 0 {
                out.append(CognitionMilestoneTimelineDTO(date: mmdd(Date()), event: "已完成\(done)/\(total)步", iconType: done == total ? "trophy" : "checkmark.seal"))
            } else {
                out.append(CognitionMilestoneTimelineDTO(date: mmdd(Date()), event: "已创建\(total)步执行项", iconType: "book"))
            }
        }
        return Array(out.prefix(5))
    }

    private func mmdd(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "MM.dd"
        return f.string(from: date)
    }

    private var modulesPanel: some View {
        VStack(alignment: .leading, spacing: 8 * scale) {
            HStack(alignment: .center, spacing: 8 * scale) {
                adjustSOPParallelHeader
                Spacer(minLength: 0)
                Button {
                    IP.insightTapHaptic()
                    openNewModuleEditor()
                } label: {
                    Text("➕")
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(Color(red: 0.18, green: 0.52, blue: 0.90))
                        .padding(.horizontal, 10 * scale)
                        .padding(.vertical, 6 * scale)
                        .background(Capsule().fill(Color.white.opacity(0.96)))
                        .overlay(Capsule().stroke(Color(red: 0.56, green: 0.73, blue: 0.90), lineWidth: 1))
                }
                .buttonStyle(InsightPressButtonStyle())
                .disabled(displayBlueprint == nil)
                .opacity(displayBlueprint == nil ? 0.5 : 1)
                if recentlyDeletedModule != nil {
                    Button {
                        IP.insightTapHaptic()
                        restoreLastDeletedModule()
                    } label: {
                        Text("恢复误删")
                            .gameFont(.chip, scale: scale)
                            .foregroundStyle(Color(red: 0.18, green: 0.52, blue: 0.90))
                            .padding(.horizontal, 10 * scale)
                            .padding(.vertical, 6 * scale)
                            .background(Capsule().fill(Color.white.opacity(0.96)))
                            .overlay(Capsule().stroke(Color(red: 0.56, green: 0.73, blue: 0.90), lineWidth: 1))
                    }
                    .buttonStyle(InsightPressButtonStyle())
                }
            }
            if let bp = displayBlueprint, !bp.solveModules.isEmpty {
                ForEach(Array(bp.solveModules.enumerated()), id: \.offset) { idx, mod in
                    SwipeableModuleCard(
                        onEdit: { openModuleEditor(moduleIndex: idx, module: mod) },
                        onDelete: { removeModule(moduleIndex: idx) }
                    ) {
                        adjustSOPStrategicModuleCard(mod)
                    }
                }
            } else {
                Text("尚未生成方案。请在聊天页点击「生成解决方案」。")
                    .gameFont(.body, scale: scale)
                    .foregroundStyle(IP.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14 * scale)
                    .background(RoundedRectangle(cornerRadius: 16 * scale, style: .continuous).fill(cardBg))
                    .overlay(RoundedRectangle(cornerRadius: 16 * scale, style: .continuous).stroke(panelBorder, lineWidth: 1))
            }
        }
    }

    /// 与对话产出的 SOP（五阶导出 / 待确认一键 SOP / 怪兽已入库摘要）对齐；语义一致时复用本地持久化行以保留步骤 UUID。
    private func refreshSOPRowsFromDialogueAndStore() {
        guard let mid = monsterId else { return }
        let stringsToUse: [String] = {
            let auth = cognition.authoritativeSOPStepStrings(forMonsterId: mid)
            if !auth.isEmpty { return auth }
            return buildSOPFromConversation()
        }()
        let targetFp = semanticFingerprint(rows: stringsToUse)
        let fpKey = "insightSOPAdjustCanon.fp.v2.semantic." + mid

        if let loaded = loadPersistedSOPRows(), !loaded.isEmpty,
           semanticFingerprint(items: loaded) == targetFp
        {
            sopRows = loaded
            UserDefaults.standard.set(targetFp, forKey: fpKey)
            syncSelectionWithRows()
            return
        }

        let previousFp = UserDefaults.standard.string(forKey: fpKey)
        let rowsOut = stringsToUse.enumerated().map { idx, raw in
            let (title, mins) = parseStep(raw, fallbackIndex: idx)
            return SOPRowItem(id: UUID(), title: title, durationMinutes: mins)
        }
        if previousFp != targetFp || sopRows.isEmpty {
            sopRows = rowsOut
            UserDefaults.standard.set(targetFp, forKey: fpKey)
            savePersistedSOPRows()
        }
        syncSelectionWithRows()
    }

    /// 列表刷新或删除后：保留仍存在的选中 id；否则默认选第一条未完成，其次第一条。
    private func syncSelectionWithRows() {
        guard !sopRows.isEmpty else {
            selectedSOPStepId = nil
            return
        }
        if let id = selectedSOPStepId,
           sopRows.contains(where: { $0.id == id }) {
            return
        }
        selectedSOPStepId = sopRows.first(where: { !stepDone($0) })?.id ?? sopRows.first?.id
    }

    /// 专注计时跑满后：自动选中下一条未完成步骤，便于连续开战。
    private func advanceSelectionAfterCompletingStep(completedId: UUID) {
        guard let fromIdx = sopRows.firstIndex(where: { $0.id == completedId }) else {
            syncSelectionWithRows()
            return
        }
        let after = sopRows.suffix(from: sopRows.index(after: fromIdx))
        if let next = after.first(where: { !stepDone($0) }) {
            selectedSOPStepId = next.id
            return
        }
        selectedSOPStepId = sopRows.first(where: { !stepDone($0) })?.id ?? sopRows.first?.id
    }

    private func semanticFingerprint(items rows: [SOPRowItem]) -> String {
        rows.map { "\($0.title)|\($0.durationMinutes)" }.joined(separator: "\u{1e}")
    }

    private func semanticFingerprint(rows strings: [String]) -> String {
        strings.enumerated().map { idx, raw in
            let (t, m) = parseStep(raw, fallbackIndex: idx)
            return "\(t)|\(m)"
        }.joined(separator: "\u{1e}")
    }

    private func sopRowsStorageKey() -> String? {
        guard let mid = monsterId else { return nil }
        return "insightSOPAdjustRows.v1." + mid
    }

    private func loadPersistedSOPRows() -> [SOPRowItem]? {
        guard let key = sopRowsStorageKey(),
              let data = UserDefaults.standard.data(forKey: key),
              let rows = try? JSONDecoder().decode([SOPRowPersist].self, from: data),
              !rows.isEmpty
        else { return nil }
        return rows.map { SOPRowItem(id: $0.id, title: $0.title, durationMinutes: $0.durationMinutes) }
    }

    private func savePersistedSOPRows() {
        guard let key = sopRowsStorageKey() else { return }
        let payload = sopRows.map { SOPRowPersist(id: $0.id, title: $0.title, durationMinutes: $0.durationMinutes) }
        if let data = try? JSONEncoder().encode(payload) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    /// 顶栏：`List` 在全屏插画下有时拿不到正确 safeArea，额外用 keyWindow 顶距把标题与按钮整体下移到刘海/灵动岛下方。
    private var adjustSOPTopBar: AnyView {
        let topGap = AppSafeAreaInset.keyWindowTop() + 8 * scale
        return AnyView(
            HStack(alignment: .center, spacing: 10 * scale) {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(IP.blue)
                    .frame(width: 40 * scale, height: 40 * scale)
                    .background(Circle().fill(Color.white))
                    .overlay(Circle().stroke(Color.black.opacity(0.08), lineWidth: 1))
            }
            .buttonStyle(InsightPressButtonStyle())
            VStack(alignment: .leading, spacing: 3 * scale) {
                Text("\(troubleName) · 调整 SOP")
                    .font(.system(size: 23 * scale, weight: .heavy))
                    .foregroundStyle(Color.white)
                    .lineLimit(1)
                Text("立案：\(fullDateText())  ｜  类别：\(displayBlueprint?.category ?? troubleCategory)")
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(Color.white.opacity(0.95))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14 * scale)
        .padding(.top, topGap)
        .padding(.bottom, 12 * scale)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.17, green: 0.56, blue: 0.92),
                    Color(red: 0.39, green: 0.73, blue: 0.93),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .overlay(Color.white.opacity(0.08))
            .ignoresSafeArea(edges: .top)
        )
        )
    }

    private var adjustSOPParallelHeader: some View {
        VStack(alignment: .leading, spacing: 4 * scale) {
            Text("📦 解决模块【并行模式 · 无解锁依赖】")
                .font(.system(size: 19 * scale, weight: .heavy))
                .foregroundStyle(IP.textDark)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10 * scale)
        .padding(.top, 6 * scale)
    }

    private func adjustSOPStrategicModuleCard(_ mod: CognitionSolveModuleDTO) -> some View {
        let moduleName = mod.moduleName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "作战模块" : mod.moduleName
        let completion = moduleCompletionStatus(mod)
        let statusText = completion.status
        let statusColor: Color = {
            switch statusText {
            case "已完成": return Color(red: 0.18, green: 0.72, blue: 0.34)
            case "进行中": return Color(red: 0.95, green: 0.61, blue: 0.14)
            default: return Color(red: 0.20, green: 0.54, blue: 0.95)
            }
        }()
        let actionable = mod.steps.first(where: { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) ?? mod.steps.first
        let firstStep = actionable?.text.trimmingCharacters(in: .whitespacesAndNewlines) ?? "推进模块一步"
        return VStack(alignment: .leading, spacing: 9 * scale) {
            HStack {
                Circle()
                    .fill(statusColor.opacity(0.18))
                    .frame(width: 26 * scale, height: 26 * scale)
                    .overlay(
                        Image(systemName: statusText == "已完成" ? "checkmark.circle.fill" : "circle")
                            .gameFont(.rowTitle, scale: scale)
                            .foregroundStyle(statusColor)
                    )
                Button {
                    IP.insightTapHaptic()
                    openModuleDetail(module: mod)
                } label: {
                    Text(moduleName)
                        .font(.system(size: 32 * scale, weight: .black, design: .rounded))
                        .foregroundStyle(statusColor)
                }
                .buttonStyle(.plain)
                Spacer(minLength: 0)
                Text("\(statusText) \(completion.done)/\(max(1, completion.total))")
                    .gameFont(.captionBold, scale: scale)
                    .foregroundStyle(statusColor)
                    .padding(.horizontal, 8 * scale)
                    .padding(.vertical, 4 * scale)
                    .background(Capsule().fill(statusColor.opacity(0.12)))
                    .animation(.easeInOut(duration: 0.3), value: completion.done)
            }
            // 模块进度条
            let progressFraction = max(0, min(1, Double(completion.done) / Double(max(1, completion.total))))
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4 * scale, style: .continuous)
                        .fill(statusColor.opacity(0.15))
                        .frame(height: 6 * scale)
                    RoundedRectangle(cornerRadius: 4 * scale, style: .continuous)
                        .fill(statusColor)
                        .frame(width: geo.size.width * progressFraction, height: 6 * scale)
                        .animation(.spring(response: 0.5, dampingFraction: 0.7), value: progressFraction)
                }
            }
            .frame(height: 6 * scale)
            Text("目标：\(mod.target)")
                .gameFont(.chip, scale: scale)
                .foregroundStyle(IP.textDark)
            Text("里程碑：\(mod.milestone)")
                .gameFont(.body, scale: scale)
                .foregroundStyle(IP.muted)
            Text("以下步骤仅能通过「去执行下一步」专注计时跑满后自动完成，不可点击勾选")
                .gameFont(.micro, scale: scale)
                .foregroundStyle(IP.muted)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8 * scale) {
                    ForEach(Array(mod.steps.prefix(3).enumerated()), id: \.offset) { si, st in
                        let stepText = st.text.trimmingCharacters(in: .whitespacesAndNewlines)
                        let done = moduleStepDone(moduleName: moduleName, stepText: stepText)
                        HStack(spacing: 4 * scale) {
                            Image(systemName: done ? "checkmark.circle.fill" : "circle")
                                .gameFont(.microBold, scale: scale)
                                .foregroundStyle(done ? Color(red: 0.18, green: 0.72, blue: 0.34) : Color(red: 0.60, green: 0.60, blue: 0.60))
                            Text("\(si + 1). \(st.text) \(st.minutes)分")
                                .gameFont(.captionBold, scale: scale)
                                .foregroundStyle(done ? Color(red: 0.20, green: 0.62, blue: 0.30) : IP.textDark)
                                .strikethrough(done, color: Color(red: 0.20, green: 0.62, blue: 0.30))
                        }
                        .padding(.horizontal, 8 * scale)
                        .padding(.vertical, 6 * scale)
                        .background(Capsule().fill(done ? Color(red: 0.90, green: 0.98, blue: 0.91) : Color.white))
                        .animation(.easeInOut(duration: 0.2), value: done)
                    }
                }
            }
            HStack(spacing: 8 * scale) {
                Button {
                    IP.insightTapHaptic()
                    if let idx = displayBlueprint?.solveModules.firstIndex(where: { $0.moduleName == mod.moduleName && $0.target == mod.target }) {
                        openModuleEditor(moduleIndex: idx, module: mod)
                    }
                } label: {
                    Text("调整模块SOP")
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10 * scale)
                        .padding(.vertical, 7 * scale)
                        .background(Capsule().fill(Color(red: 0.24, green: 0.56, blue: 0.93)))
                }
                .buttonStyle(InsightPressButtonStyle())

                Button {
                    IP.insightTapHaptic()
                    let mins = max(2, actionable?.minutes ?? 8)
                    NotificationCenter.default.post(
                        name: .insightRequestOpenActionFocus,
                        object: [
                            "forceAbyss": false,
                            "stepTitle": firstStep,
                            "stepMinutes": mins,
                            "monsterId": monsterId ?? "",
                            "moduleName": moduleName,
                        ] as [String: Any]
                    )
                } label: {
                    Text("去执行下一步")
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10 * scale)
                        .padding(.vertical, 7 * scale)
                        .background(Capsule().fill(Color(red: 0.95, green: 0.62, blue: 0.18)))
                }
                .buttonStyle(InsightPressButtonStyle())
            }
        }
        .padding(14 * scale)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18 * scale, style: .continuous).fill(Color(red: 0.90, green: 0.95, blue: 1.00)))
        .overlay(RoundedRectangle(cornerRadius: 18 * scale, style: .continuous).stroke(Color(red: 0.28, green: 0.59, blue: 0.96).opacity(0.55), lineWidth: 1.2))
    }

    private func openModuleEditor(moduleIndex: Int, module: CognitionSolveModuleDTO) {
        let drafts = (module.steps.isEmpty ? [CognitionModuleStepDTO(text: "推进一小步", minutes: 8)] : module.steps).map {
            ModuleEditorPayload.StepDraft(id: UUID(), text: $0.text, minutes: max(2, $0.minutes))
        }
        moduleEditorPayload = ModuleEditorPayload(
            moduleIndex: moduleIndex,
            moduleName: module.moduleName,
            target: module.target,
            milestone: module.milestone,
            status: module.status,
            steps: drafts
        )
    }

    private func openNewModuleEditor() {
        guard let bp = displayBlueprint else { return }
        moduleEditorPayload = ModuleEditorPayload(
            moduleIndex: bp.solveModules.count,
            moduleName: "新模块",
            target: "定义这个模块的可验证目标",
            milestone: "上传完成凭证",
            status: "未开始",
            steps: [
                .init(id: UUID(), text: "执行第一个动作", minutes: 8),
            ]
        )
    }

    private func removeModule(moduleIndex: Int) {
        guard let bp = displayBlueprint else { return }
        var modules = bp.solveModules
        guard modules.indices.contains(moduleIndex) else { return }
        recentlyDeletedModule = DeletedModuleSnapshot(index: moduleIndex, module: modules[moduleIndex])
        modules.remove(at: moduleIndex)
        let updated = CognitionStrategicBlueprintPayload(
            mainGoal: bp.mainGoal,
            category: bp.category,
            overallProgress: bp.overallProgress,
            solveModules: modules,
            milestonesTimeline: bp.milestonesTimeline,
            cognitionCard: bp.cognitionCard
        )
        saveEditedBlueprint(updated)
    }

    private func saveEditedBlueprint(_ edited: CognitionStrategicBlueprintPayload) {
        guard let mid = monsterId else { return }
        let modules = edited.solveModules.filter {
            !$0.moduleName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                !$0.target.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        let bp = CognitionStrategicBlueprintPayload(
            mainGoal: edited.mainGoal,
            category: edited.category,
            overallProgress: edited.overallProgress,
            solveModules: modules,
            milestonesTimeline: edited.milestonesTimeline,
            cognitionCard: edited.cognitionCard
        )
        let steps = CognitionLifeArchitectSupport.sopStepStrings(from: bp)
        guard !steps.isEmpty else { return }
        _ = cognition.replaceMonsterSOPSteps(monsterId: mid, steps: steps, append: false, strategicBlueprint: bp)
        refreshSOPRowsFromDialogueAndStore()
    }

    private func restoreLastDeletedModule() {
        guard let snap = recentlyDeletedModule, let bp = displayBlueprint else { return }
        var modules = bp.solveModules
        let insertAt = min(max(0, snap.index), modules.count)
        modules.insert(snap.module, at: insertAt)
        let restored = CognitionStrategicBlueprintPayload(
            mainGoal: bp.mainGoal,
            category: bp.category,
            overallProgress: bp.overallProgress,
            solveModules: modules,
            milestonesTimeline: bp.milestonesTimeline,
            cognitionCard: bp.cognitionCard
        )
        saveEditedBlueprint(restored)
        recentlyDeletedModule = nil
    }

    private func moduleDisplayName(_ module: CognitionSolveModuleDTO) -> String {
        let name = module.moduleName.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "作战模块" : name
    }

    private func resolvedModuleFromPayload(_ payload: ModuleDetailPayload) -> CognitionSolveModuleDTO {
        if let modules = displayBlueprint?.solveModules, modules.indices.contains(payload.moduleIndex) {
            return modules[payload.moduleIndex]
        }
        return payload.module
    }

    private func openModuleDetail(module: CognitionSolveModuleDTO) {
        let idx = displayBlueprint?.solveModules.firstIndex(where: {
            $0.moduleName == module.moduleName && $0.target == module.target && $0.milestone == module.milestone
        }) ?? 0
        moduleDetailPayload = ModuleDetailPayload(moduleIndex: idx, module: module)
    }

    private func stepReviewNote(moduleName: String, step: CognitionModuleStepDTO) -> String {
        let stepText = step.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !stepText.isEmpty else { return "待完成后激活" }
        guard let mid = monsterId else {
            return moduleStepDone(moduleName: moduleName, stepText: stepText) ? "已完成，可补充你的复盘。" : "待完成后激活"
        }
        let logs = cognition.processLogs(for: mid)
        if let row = logs.first(where: { $0.detail.contains(stepText) || $0.title.contains(stepText) }) {
            let note = (row.reviewNote ?? row.detail).trimmingCharacters(in: .whitespacesAndNewlines)
            if !note.isEmpty { return note }
        }
        if moduleStepDone(moduleName: moduleName, stepText: stepText) {
            return "已完成本步，记录一下你的关键感受。"
        }
        return "待完成后激活"
    }

    // 专注完成的处理已移到 CognitionViewModel.init() 的 addObserver（insightSOPModuleStepCompleted）。
    // ActionPageLayout 在专注结束时直接写 UserDefaults 并发通知，CognitionViewModel 重载后
    // 触发 objectWillChange，所有观察它的 SwiftUI 视图（含此页）自动重绘。

    private func moduleEditorSheet(_ payload: ModuleEditorPayload) -> some View {
        ModuleEditorPanel(
            draft: payload,
            onCancel: { moduleEditorPayload = nil },
            onSave: { draft in
                guard let bp = displayBlueprint else {
                    moduleEditorPayload = nil
                    return
                }
                var modules = bp.solveModules
                let insertAt = min(max(0, draft.moduleIndex), modules.count)
                let outSteps = draft.steps
                    .map { CognitionModuleStepDTO(text: $0.text.trimmingCharacters(in: .whitespacesAndNewlines), minutes: max(2, $0.minutes)) }
                    .filter { !$0.text.isEmpty }
                let edited = CognitionSolveModuleDTO(
                    moduleName: draft.moduleName.trimmingCharacters(in: .whitespacesAndNewlines),
                    target: draft.target.trimmingCharacters(in: .whitespacesAndNewlines),
                    milestone: draft.milestone.trimmingCharacters(in: .whitespacesAndNewlines),
                    steps: outSteps,
                    status: draft.status,
                    illustrationHint: modules.indices.contains(draft.moduleIndex) ? bp.solveModules[draft.moduleIndex].illustrationHint : ""
                )
                if modules.indices.contains(draft.moduleIndex) {
                    modules[draft.moduleIndex] = edited
                } else {
                    modules.insert(edited, at: insertAt)
                }
                if modules.isEmpty {
                    moduleEditorPayload = nil
                    return
                }
                let updated = CognitionStrategicBlueprintPayload(
                    mainGoal: bp.mainGoal,
                    category: bp.category,
                    overallProgress: bp.overallProgress,
                    solveModules: modules,
                    milestonesTimeline: bp.milestonesTimeline,
                    cognitionCard: bp.cognitionCard
                )
                saveEditedBlueprint(updated)
                moduleEditorPayload = nil
            }
        )
    }

    private func adjustSOPMilestonesSection(_ items: [CognitionMilestoneTimelineDTO]) -> some View {
        VStack(alignment: .leading, spacing: 10 * scale) {
            Text("📜 关键行为【实时记录区】")
                .gameFont(.subtitle, scale: scale)
                .foregroundStyle(IP.textDark)
            ForEach(Array(items.enumerated()), id: \.offset) { _, row in
                HStack(alignment: .top, spacing: 10 * scale) {
                    Image(systemName: "circle.fill")
                        .font(.system(size: 8 * scale))
                        .foregroundStyle(IP.blue)
                        .padding(.top, 5 * scale)
                    VStack(alignment: .leading, spacing: 4 * scale) {
                        Text(row.date)
                            .gameFont(.captionHeavy, scale: scale)
                            .foregroundStyle(IP.blue)
                        Text(row.event)
                            .gameFont(.chip, scale: scale)
                            .foregroundStyle(IP.textDark)
                    }
                }
            }
        }
        .padding(14 * scale)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18 * scale, style: .continuous).fill(Color(red: 0.99, green: 0.98, blue: 0.92)))
        .overlay(RoundedRectangle(cornerRadius: 18 * scale, style: .continuous).stroke(panelBorder, lineWidth: 1))
    }

    private var overviewCard: some View {
        VStack(alignment: .leading, spacing: 10 * scale) {
            HStack(alignment: .top, spacing: 10 * scale) {
                Image(InsightPic.continueDragon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 46 * scale, height: 46 * scale)
                VStack(alignment: .leading, spacing: 6 * scale) {
                    Text("烦恼概况")
                        .font(.system(size: 19 * scale, weight: .heavy))
                        .foregroundStyle(IP.textDark)
                    Text("类别：\(displayBlueprint?.category ?? troubleCategory)")
                        .gameFont(.hint, scale: scale)
                        .foregroundStyle(IP.muted)
                }
            }
            HStack(spacing: 8 * scale) {
                Text("整体进度")
                    .gameFont(.bodyBold, scale: scale)
                    .foregroundStyle(IP.textDark)
                let liveRatio = min(1, max(0, cognition.liveOverallProgress(monsterId: monsterId ?? "")))
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color(red: 0.93, green: 0.91, blue: 0.82))
                        Capsule().fill(Color(red: 0.59, green: 0.83, blue: 0.27))
                            .frame(width: g.size.width * liveRatio)
                            .animation(.easeInOut(duration: 0.35), value: liveRatio)
                    }
                }
                .frame(height: 10 * scale)
                Text("\(Int(liveRatio * 100))%")
                    .gameFont(.captionHeavy, scale: scale)
                    .foregroundStyle(Color(red: 0.32, green: 0.62, blue: 0.20))
                    .animation(.easeInOut(duration: 0.35), value: liveRatio)
            }
            Text("状态：驯服中  ｜  \(remainingCount == 0 ? "已完成" : "还剩\(remainingCount)步")")
                .gameFont(.body, scale: scale)
                .foregroundStyle(IP.textDark)
        }
        .padding(14 * scale)
        .background(RoundedRectangle(cornerRadius: 18 * scale, style: .continuous).fill(Color(red: 0.99, green: 0.98, blue: 0.92)))
        .overlay(RoundedRectangle(cornerRadius: 18 * scale, style: .continuous).stroke(panelBorder, lineWidth: 1))
    }

    private var sopSectionHeader: some View {
        VStack(alignment: .leading, spacing: 4 * scale) {
            HStack {
                Text("🧾 当前 SOP（还剩 \(remainingCount) 步）")
                    .font(.system(size: 19 * scale, weight: .heavy))
                Spacer(minLength: 0)
                Button {
                    IP.insightTapHaptic()
                    withAnimation(.easeInOut(duration: 0.2)) {
                        sopReorderMode = sopReorderMode == .active ? .inactive : .active
                    }
                } label: {
                    Text(sopReorderMode == .active ? "完成排序" : "拖动排序")
                        .gameFont(.bodyBold, scale: scale)
                        .foregroundStyle(IP.blue)
                        .padding(.horizontal, 10 * scale)
                        .padding(.vertical, 6 * scale)
                        .background(Color.white.opacity(0.9), in: Capsule())
                }
                .buttonStyle(InsightPressButtonStyle())
                Button {
                    IP.insightTapHaptic()
                    editingSOPIndex = nil
                    sopTitleDraft = ""
                    sopMinutesText = "8"
                    showSOPEditorSheet = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .gameFont(.statValue, scale: scale)
                        .foregroundStyle(IP.blue)
                }
                .buttonStyle(InsightPressButtonStyle())
            }
            Text("轻点一行选中步骤 · 向左滑删除 · 向右滑编辑")
                .gameFont(.caption, scale: scale)
                .foregroundStyle(IP.muted)
        }
        .padding(.vertical, 4 * scale)
    }

    private func sopRowView(_ row: SOPRowItem) -> some View {
        let idx = sopRows.firstIndex(where: { $0.id == row.id }) ?? 0
        let selected = row.id == selectedSOPStepId
        return Button {
            IP.insightTapHaptic()
            selectedSOPStepId = row.id
        } label: {
            HStack(spacing: 10 * scale) {
                RoundedRectangle(cornerRadius: 5 * scale)
                    .fill(Color.white)
                    .frame(width: 22 * scale, height: 22 * scale)
                    .overlay {
                        RoundedRectangle(cornerRadius: 5 * scale).stroke(Color.black.opacity(0.12), lineWidth: 1)
                        if stepDone(row) {
                            Image(systemName: "checkmark")
                                .gameFont(.chip, scale: scale)
                                .foregroundStyle(Color(red: 0.20, green: 0.64, blue: 0.30))
                        }
                    }
                VStack(alignment: .leading, spacing: 2 * scale) {
                    Text("第\(idx + 1)步：\(row.title) · \(row.durationMinutes) 分钟")
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(IP.textDark)
                    if !stepDone(row) {
                        Text("需完成 \(row.durationMinutes) 分钟专注后才可勾选完成")
                            .gameFont(.caption, scale: scale)
                            .foregroundStyle(IP.muted)
                    } else {
                        Text("本步专注已完成")
                            .gameFont(.caption, scale: scale)
                            .foregroundStyle(Color(red: 0.20, green: 0.64, blue: 0.30))
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10 * scale)
            .padding(.vertical, 9 * scale)
            .background(
                RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                    .fill(selected ? Color(red: 0.90, green: 0.94, blue: 1.0) : Color(red: 0.95, green: 0.96, blue: 0.98))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                    .strokeBorder(selected ? IP.blue.opacity(0.95) : Color.clear, lineWidth: selected ? 2.5 : 0)
            )
        }
        .buttonStyle(.plain)
    }

    /// 选中且未完成计时的步骤，用于打开专注页（跑满时长后由 VM 标记完成）。
    private func selectedRowReadyForFocus() -> SOPRowItem? {
        guard let id = selectedSOPStepId,
              let row = sopRows.first(where: { $0.id == id }),
              !stepDone(row)
        else { return nil }
        return row
    }

    private var executeNextButton: AnyView {
        let target = selectedRowReadyForFocus()
        let hint: String? = {
            guard !sopRows.isEmpty else { return nil }
            if target != nil { return nil }
            if let id = selectedSOPStepId,
               let r = sopRows.first(where: { $0.id == id }),
               stepDone(r) {
                return "所选步骤已完成，请另选未完成步骤"
            }
            return "请先轻点列表选中一条未完成步骤"
        }()
        return AnyView(
            Button {
            IP.insightTapHaptic()
            guard let row = selectedRowReadyForFocus() else { return }
            NotificationCenter.default.post(
                name: .insightRequestOpenActionFocus,
                object: [
                    "forceAbyss": false,
                    "stepTitle": row.title,
                    "stepMinutes": row.durationMinutes,
                    "monsterId": monsterId ?? "",
                    "moduleName": "",
                    "sopRowId": row.id.uuidString,
                ] as [String: Any]
            )
        } label: {
            VStack(alignment: .leading, spacing: 5 * scale) {
                HStack {
                    Text("🚀 开始专注（所选步骤）")
                        .gameFont(.section, scale: scale)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                }
                if let hint {
                    Text(hint)
                        .gameFont(.hint, scale: scale)
                        .foregroundStyle(.white.opacity(0.88))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .foregroundStyle(.white)
            .padding(.vertical, 12 * scale)
            .padding(.horizontal, 14 * scale)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12 * scale, style: .continuous).fill(Color(red: 0.24, green: 0.49, blue: 0.96)))
        }
        .buttonStyle(InsightPressButtonStyle())
        .disabled(target == nil)
        .opacity(target == nil ? 0.5 : 1)
        )
    }

    private var cognitionCard: some View {
        let insight = displayBlueprint?.cognitionCard?.insight.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let oldBelief = displayBlueprint?.cognitionCard?.oldBelief.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let newBelief = displayBlueprint?.cognitionCard?.newBelief.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return VStack(alignment: .leading, spacing: 10 * scale) {
            Text("🧠 认知卡牌【经验沉淀区】")
                .font(.system(size: 19 * scale, weight: .heavy))
            if !insight.isEmpty || !oldBelief.isEmpty || !newBelief.isEmpty {
                VStack(alignment: .leading, spacing: 6 * scale) {
                    Text(insight.isEmpty ? "把模块执行沉淀成一句洞察。" : insight)
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(IP.textDark)
                    if !oldBelief.isEmpty {
                        Text("旧念头：\(oldBelief)")
                            .gameFont(.hint, scale: scale)
                            .foregroundStyle(IP.muted)
                    }
                    if !newBelief.isEmpty {
                        Text("新念头：\(newBelief)")
                            .gameFont(.hint, scale: scale)
                            .foregroundStyle(IP.greenTitle)
                    }
                }
            }
            Button {
                IP.insightTapHaptic()
                generateCognitionCard()
            } label: {
                HStack(spacing: 6 * scale) {
                    Image(systemName: "sparkles")
                    Text("一键生成认知卡牌")
                }
                .gameFont(.rowTitle, scale: scale)
                .padding(.horizontal, 14 * scale)
                .padding(.vertical, 10 * scale)
                .frame(maxWidth: .infinity)
                .background(Capsule().fill(Color.white))
                .overlay(Capsule().stroke(Color(red: 0.72, green: 0.79, blue: 0.96), lineWidth: 1.2))
            }
            .buttonStyle(InsightPressButtonStyle())
        }
        .padding(14 * scale)
        .background(RoundedRectangle(cornerRadius: 18 * scale, style: .continuous).fill(Color(red: 0.99, green: 0.98, blue: 0.92)))
        .overlay(RoundedRectangle(cornerRadius: 18 * scale, style: .continuous).stroke(panelBorder, lineWidth: 1))
    }

    private var logSectionHeader: some View {
        HStack {
            Text("📜 处理日志（成长时间轴）")
                .font(.system(size: 19 * scale, weight: .heavy))
            Spacer(minLength: 0)
            Button {
                IP.insightTapHaptic()
                standaloneReviewDraft = ""
                showAddReviewSheet = true
            } label: {
                Text("＋ 复盘笔记")
                    .gameFont(.bodyBold, scale: scale)
                    .foregroundStyle(IP.blue)
                    .padding(.horizontal, 10 * scale)
                    .padding(.vertical, 6 * scale)
                    .background(Color.white.opacity(0.9), in: Capsule())
            }
            .buttonStyle(InsightPressButtonStyle())
        }
        .padding(.vertical, 4 * scale)
    }

    private func logRowView(_ row: InsightProcessLogEntry) -> some View {
        Button {
            IP.insightTapHaptic()
            selectedLogForReview = row
        } label: {
            HStack(alignment: .top, spacing: 12 * scale) {
                Image(systemName: row.isCompleted ? "checkmark.circle.fill" : "ellipsis.bubble.fill")
                    .gameFont(.subtitle, scale: scale)
                    .foregroundStyle(row.isCompleted ? Color(red: 0.23, green: 0.67, blue: 0.31) : Color(red: 0.56, green: 0.52, blue: 0.90))
                VStack(alignment: .leading, spacing: 6 * scale) {
                    Text("\(shortDate(row.createdAtTimeInterval))  \(row.source == .user ? "用户" : "系统")：\(row.title)")
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(IP.textDark)
                    Text(row.detail + ((row.reviewNote?.isEmpty == false) ? "｜复盘：\(row.reviewNote!)" : ""))
                        .gameFont(.body, scale: scale)
                        .foregroundStyle(IP.textDark.opacity(0.78))
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
            }
            .padding(14 * scale)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 18 * scale, style: .continuous).fill(cardBg))
            .overlay(RoundedRectangle(cornerRadius: 18 * scale, style: .continuous).stroke(panelBorder, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var sopEditorSheet: some View {
        VStack(spacing: 12 * scale) {
            Text(editingSOPIndex == nil ? "添加作战任务" : "修改作战任务")
                .gameFont(.subtitle, scale: scale)
            TextField("任务名称", text: $sopTitleDraft)
                .textFieldStyle(.roundedBorder)
            TextField("时长（分钟）", text: $sopMinutesText)
                .keyboardType(.numberPad)
                .textFieldStyle(.roundedBorder)
            HStack(spacing: 12 * scale) {
                Button("取消") { showSOPEditorSheet = false }
                Button("确认") {
                    let title = sopTitleDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !title.isEmpty else { return }
                    let mins = max(1, Int(sopMinutesText.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 8)
                    if let idx = editingSOPIndex, idx >= 0, idx < sopRows.count {
                        let oldId = sopRows[idx].id
                        sopRows[idx] = SOPRowItem(id: oldId, title: title, durationMinutes: mins)
                    } else {
                        let nid = UUID()
                        sopRows.append(SOPRowItem(id: nid, title: title, durationMinutes: mins))
                        selectedSOPStepId = nid
                    }
                    syncSOPRowsToModel()
                    showSOPEditorSheet = false
                }
                .gameFont(.rowTitle, scale: scale)
            }
        }
        .padding(16 * scale)
        .presentationDetents([.height(280 * scale)])
    }

    private func logReviewSheet(_ row: InsightProcessLogEntry) -> some View {
        VStack(alignment: .leading, spacing: 12 * scale) {
            Text("复盘记录")
                .gameFont(.section, scale: scale)
            Text(row.detail)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(IP.textDark)
            TextField("记录这一步的复盘结论", text: $reviewDraft, axis: .vertical)
                .lineLimit(3...6)
                .textFieldStyle(.roundedBorder)
            HStack(spacing: 12 * scale) {
                Button("取消", role: .cancel) { selectedLogForReview = nil }
                Button("保存") {
                    guard let mid = monsterId else {
                        selectedLogForReview = nil
                        return
                    }
                    cognition.saveProcessLogReviewNote(monsterId: mid, logId: row.id, note: reviewDraft)
                    selectedLogForReview = nil
                }
                .gameFont(.rowTitle, scale: scale)
            }
        }
        .padding(16 * scale)
        .onAppear { reviewDraft = row.reviewNote ?? "" }
        .presentationDetents([.height(320 * scale)])
    }

    private var addReviewSheet: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("写下复盘笔记", text: $standaloneReviewDraft, axis: .vertical)
                        .lineLimit(4...8)
                }
            }
            .navigationTitle("添加复盘笔记")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { showAddReviewSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let t = standaloneReviewDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard let mid = monsterId, !t.isEmpty else {
                            showAddReviewSheet = false
                            return
                        }
                        cognition.appendProcessLog(monsterId: mid, source: .user, title: "复盘笔记", detail: t, isCompleted: true)
                        showAddReviewSheet = false
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }

    private func moveRows(from source: IndexSet, to destination: Int) {
        sopRows.move(fromOffsets: source, toOffset: destination)
        syncSOPRowsToModel()
    }

    private func deleteRow(id: UUID) {
        guard let idx = sopRows.firstIndex(where: { $0.id == id }) else { return }
        if let mid = monsterId {
            cognition.removeInsightSOPStepTimerCompletion(monsterId: mid, stepId: id)
        }
        sopRows.remove(at: idx)
        syncSOPRowsToModel()
        syncSelectionWithRows()
    }

    private func openEditor(at index: Int?) {
        guard let index, index >= 0, index < sopRows.count else { return }
        editingSOPIndex = index
        sopTitleDraft = sopRows[index].title
        sopMinutesText = "\(sopRows[index].durationMinutes)"
        showSOPEditorSheet = true
    }

    private func syncSOPRowsToModel() {
        guard let id = monsterId else { return }
        let payload = sopRows.map { row in
            "\(row.title)（\(row.durationMinutes)min）"
        }
        cognition.replaceMonsterSOPSummaries(id: id, steps: payload)
        UserDefaults.standard.set(semanticFingerprint(items: sopRows), forKey: "insightSOPAdjustCanon.fp.v2.semantic." + id)
        savePersistedSOPRows()
    }

    private func generateCognitionCard() {
        guard let mid = monsterId else { return }
        let userSnips = sourceMessages
            .filter { $0.role == .user && !isSyntheticInput($0.text) }
            .map { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let tail = userSnips.suffix(2).joined(separator: " ")
        let sopLine = sopRows.prefix(4).map { "\($0.title)（\($0.durationMinutes) 分钟）" }.joined(separator: "；")
        let body: String
        if sopLine.isEmpty {
            body = "「\(troubleName)」：\(tail.isEmpty ? "继续用对话与行动推进一小步。" : String(tail.prefix(120)))"
        } else {
            body = "「\(troubleName)」当前路线：\(sopLine)。倾诉里我抓住的一句是：\(tail.isEmpty ? "（暂无摘要）" : String(tail.prefix(80)))"
        }
        cognition.appendProcessLog(monsterId: mid, source: .user, title: "认知卡牌", detail: String(body.prefix(200)), isCompleted: true)
        BlueprintAdvancedUnlock.recordCognitionCardGenerated()
    }

    private func shortDate(_ ts: TimeInterval) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "MM.dd"
        return f.string(from: Date(timeIntervalSince1970: ts))
    }

    private func fullDateText() -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "yyyy.MM.dd"
        return f.string(from: Date())
    }

    private func parseStep(_ raw: String, fallbackIndex: Int) -> (String, Int) {
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let digits = t.compactMap { $0.isNumber ? String($0) : nil }.joined()
        let mins = max(1, Int(digits) ?? (fallbackIndex == 0 ? 8 : 5))
        var name = t
        for token in ["（", "(", "·", "，", ","] {
            if let r = name.range(of: token) {
                name = String(name[..<r.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
                break
            }
        }
        return (name.isEmpty ? "执行一步行动" : name, mins)
    }

    private func isSyntheticInput(_ text: String) -> Bool {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let compact = t.replacingOccurrences(of: " ", with: "")
        return t.hasPrefix("（系统：") || t.hasPrefix("（我点击了")
            || compact == "一键转换SOP" || t == "生成解决方案"
            || t == "深度方案"
    }

    private func buildSOPFromConversation() -> [String] {
        let userTexts = sourceMessages
            .filter { $0.role == .user && !isSyntheticInput($0.text) }
            .map { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !userTexts.isEmpty else { return ["写下触发场景与事实", "拆出一个5分钟微动作", "执行后记录一句复盘"] }
        let latest = userTexts.suffix(2).map { String($0.prefix(20)) }
        var result: [String] = ["复盘触发点：围绕「\(troubleName)」写下一个事实"]
        if let a = latest.first { result.append("澄清卡点：把“\(a)”改写成可执行动作") }
        if let b = latest.dropFirst().first { result.append("立即行动：针对“\(b)”执行5分钟微动作") }
        while result.count < 3 { result.append("执行后复盘一句：下一步做什么") }
        return result
    }
}

private struct InsightDynamicMonsterCard: View {
    let scale: CGFloat
    let monster: InsightTamingMonster
    let liveProgress: Double
    let onOpenArchive: () -> Void
    let onOpenCaseBreakdown: () -> Void
    let onViewSOP: () -> Void
    let onGenerateActionCard: () -> Void
    let onFeedbackAdjust: () -> Void
    let onOpenChat: () -> Void
    var showsBattleArchiveButton: Bool = false

    @ViewBuilder
    private var rightArt: some View {
        let h: CGFloat = 122 * scale
        insightImage(monster.illustration, height: monster.name.contains("提薪") ? 126 * scale : h)
            .frame(width: monster.name.contains("社交") ? 124 * scale : 118 * scale, alignment: .bottomTrailing)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8 * scale) {
            Button {
                onOpenChat()
            } label: {
                HStack(spacing: 10 * scale) {
                    VStack(alignment: .leading, spacing: 8 * scale) {
                        HStack(spacing: 8 * scale) {
                            Text(monster.emoji)
                                .gameFont(.hero, scale: scale)
                                .padding(4 * scale)
                                .background(Color.white, in: Circle())
                            Text(monster.name)
                                .font(.system(size: 29 / 473 * 19 * scale / (29 / 473), weight: .heavy))
                                .foregroundStyle(IP.textDark)
                                .lineLimit(1)
                                .truncationMode(.tail)
                        }

                        if monster.isPendingCase {
                            Text(monster.statusLine)
                                .gameFont(.rowTitle, scale: scale)
                                .foregroundStyle(IP.textDark)
                        } else {
                            let liveMonsterRatio = min(1, max(0, liveProgress))
                            HStack(spacing: 10 * scale) {
                                Text("驯服进度")
                                    .gameFont(.chip, scale: scale)
                                    .foregroundStyle(IP.textDark)
                                GeometryReader { g in
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(Color.gray.opacity(0.22))
                                        Capsule()
                                            .fill(Color(red: 0.96, green: 0.32, blue: 0.28))
                                            .frame(width: max(8 * scale, g.size.width * liveMonsterRatio))
                                            .animation(.easeInOut(duration: 0.35), value: liveMonsterRatio)
                                    }
                                }
                                .frame(height: 10 * scale)
                                Text("\(Int(liveMonsterRatio * 100))%")
                                    .font(.system(size: 24 / 473 * 16 * scale / (24 / 473), weight: .bold))
                                    .foregroundStyle(Color(red: 0.83, green: 0.28, blue: 0.22))
                                    .animation(.easeInOut(duration: 0.35), value: liveMonsterRatio)
                            }

                            Text(monster.statusLine)
                                .gameFont(.rowTitle, scale: scale)
                                .foregroundStyle(IP.textDark)

                            Text("当前阶段： \(monster.currentStageLabel)")
                                .gameFont(.rowTitle, scale: scale)
                                .foregroundStyle(IP.textDark)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    rightArt
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if monster.isPendingCase {
                HStack(spacing: 5 * scale) {
                    GhostCapsuleButton(
                        title: "立案拆解  →",
                        tint: Color(red: 0.84, green: 0.62, blue: 0.12),
                        scale: scale,
                        compact: true,
                        onTap: onOpenCaseBreakdown
                    )
                    .frame(maxWidth: .infinity)
                    if showsBattleArchiveButton {
                        GhostCapsuleButton(
                            title: "作战档案",
                            tint: Color(red: 0.42, green: 0.36, blue: 0.72),
                            scale: scale,
                            compact: true,
                            onTap: onOpenArchive
                        )
                        .frame(maxWidth: .infinity)
                    }
                }
            } else {
                    let canSyncAction = monster.sopSteps.contains {
                        !$0.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    }
                    HStack(spacing: 4 * scale) {
                        GhostCapsuleButton(
                            title: "查看SOP",
                            tint: Color(red: 0.20, green: 0.48, blue: 0.82),
                            scale: scale,
                            compact: true,
                            onTap: onViewSOP
                        )
                        .frame(maxWidth: .infinity)
                        GhostCapsuleButton(
                            title: "今日执行",
                            tint: Color(red: 0.28, green: 0.52, blue: 0.36),
                            scale: scale,
                            compact: true,
                            onTap: canSyncAction ? onGenerateActionCard : nil
                        )
                        .frame(maxWidth: .infinity)
                        .opacity(canSyncAction ? 1 : 0.45)
                        GhostCapsuleButton(
                            title: "调整反馈",
                            tint: Color(red: 0.92, green: 0.55, blue: 0.18),
                            scale: scale,
                            compact: true,
                            onTap: onFeedbackAdjust
                        )
                        .frame(maxWidth: .infinity)
                        GhostCapsuleButton(
                            title: "作战档案",
                            tint: Color(red: 0.42, green: 0.36, blue: 0.72),
                            scale: scale,
                            compact: true,
                            onTap: onOpenArchive
                        )
                        .frame(maxWidth: .infinity)
                    }
                    .padding(.top, 2 * scale)
                }
        }
        .padding(12 * scale)
        .background(cardBg(scale: scale))
    }
}

private extension InsightTamingMonster {
    var illustration: String {
        if name.contains("提薪") { return InsightPic.salaryBeast }
        if name.contains("社交") { return InsightPic.socialBeast }
        if isPendingCase { return InsightPic.caseBreakMonster }
        switch emoji {
        case "😡", "⚡":
            return InsightPic.salaryBeast
        case "😐", "💭":
            return InsightPic.socialBeast
        default:
            return InsightPic.caseBreakMonster
        }
    }
}

private struct InsightSectionTitle: View {
    let scale: CGFloat
    let text: String

    var body: some View {
        HStack(spacing: 6 * scale) {
            Text("🦎")
                .gameFont(.statValue, scale: scale)
            Text(text)
                .font(.system(size: 19 * scale, weight: .heavy))
                .foregroundStyle(IP.greenTitle)
            Spacer(minLength: 0)
        }
    }
}

private struct InsightLibraryCardEditSheet: View {
    let scale: CGFloat
    @State private var draft: InsightLibraryCardDTO
    let onSave: (InsightLibraryCardDTO) -> Void
    let onDismiss: () -> Void

    init(scale: CGFloat, card: InsightLibraryCardDTO, onSave: @escaping (InsightLibraryCardDTO) -> Void, onDismiss: @escaping () -> Void) {
        self.scale = scale
        _draft = State(initialValue: card)
        self.onSave = onSave
        self.onDismiss = onDismiss
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("分类") {
                    TextField("用于筛选的分类名", text: $draft.tag)
                        .gameFont(.subtitle, scale: scale)
                }
                Section("列表摘要") {
                    TextField("标题（列表上显示）", text: $draft.title)
                        .gameFont(.rowTitle, scale: scale)
                }
                Section("溯源") {
                    TextField("来源烦恼", text: $draft.source)
                    TextField("日期", text: $draft.date)
                }
                Section("核心等式") {
                    TextField("抓手 / 句式", text: $draft.formula, axis: .vertical)
                        .lineLimit(3...8)
                }
                Section("洞察全文") {
                    TextField("完整洞察内容", text: $draft.insight, axis: .vertical)
                        .lineLimit(5...14)
                }
            }
            .navigationTitle("修改卡牌")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        IP.insightTapHaptic()
                        onDismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        IP.insightTapHaptic()
                        onSave(draft)
                        onDismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

// MARK: - 全部烦恼列表

private struct InsightAllMonstersPage: View {
    let scale: CGFloat
    @ObservedObject var cognition: CognitionViewModel
    @Binding var renameMonsterId: String?
    @Binding var renameDraft: String
    let onBack: () -> Void
    let onAddMonster: () -> Void
    let onOpenCaseBreakdown: (InsightTamingMonster) -> Void
    let onViewSOP: (InsightTamingMonster) -> Void
    let onGenerateActionCard: (InsightTamingMonster) -> Void
    let onFeedbackAdjust: (InsightTamingMonster) -> Void
    let onOpenArchive: (InsightTamingMonster) -> Void
    let onOpenChat: (InsightTamingMonster) -> Void

    @State private var promoteToast: String?

    private var monsters: [InsightTamingMonster] {
        cognition.overflowTamingMonsters
    }

    private var hasAnyMonsters: Bool {
        !cognition.tamingMonsters.isEmpty
    }

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                HStack {
                    Button {
                        IP.insightTapHaptic()
                        onBack()
                    } label: {
                        Image(systemName: "chevron.left")
                            .gameFont(.statValue, scale: scale)
                            .foregroundStyle(IP.blue)
                            .padding(10 * scale)
                            .background(Color.white.opacity(0.9), in: Circle())
                    }
                    .buttonStyle(InsightPressButtonStyle())
                    Spacer(minLength: 0)
                    Button {
                        IP.insightTapHaptic()
                        onAddMonster()
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .gameFont(.statValue, scale: scale)
                            .foregroundStyle(IP.blue)
                            .padding(4 * scale)
                            .background(Color.white.opacity(0.85), in: Circle())
                    }
                    .buttonStyle(InsightPressButtonStyle())
                }
                Text("所有烦恼")
                    .font(.system(size: 28 / 473 * 22 * scale / (28 / 473), weight: .heavy, design: .rounded))
                    .foregroundStyle(IP.greenTitle)
            }
            .padding(.horizontal, 12 * scale)
            .padding(.top, AppSafeAreaInset.keyWindowTop() + 4 * scale)
            .padding(.bottom, 8 * scale)

            List {
                if monsters.isEmpty {
                    Text(hasAnyMonsters
                        ? "首页最多展示 3 条烦恼，其余烦恼会出现在这里"
                        : "暂无烦恼，点右上角 + 新增")
                        .gameFont(.body, scale: scale)
                        .foregroundStyle(IP.muted)
                        .listRowBackground(Color.clear)
                } else {
                    ForEach(monsters) { monster in
                        InsightDynamicMonsterCard(
                            scale: scale,
                            monster: monster,
                            liveProgress: cognition.liveOverallProgress(monsterId: monster.id),
                            onOpenArchive: { onOpenArchive(monster) },
                            onOpenCaseBreakdown: { onOpenCaseBreakdown(monster) },
                            onViewSOP: { onViewSOP(monster) },
                            onGenerateActionCard: { onGenerateActionCard(monster) },
                            onFeedbackAdjust: { onFeedbackAdjust(monster) },
                            onOpenChat: { onOpenChat(monster) },
                            showsBattleArchiveButton: true
                        )
                        .listRowInsets(EdgeInsets(top: 4, leading: 12 * scale, bottom: 4, trailing: 12 * scale))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                IP.insightTapHaptic()
                                cognition.removeTamingMonster(id: monster.id)
                            } label: {
                                Label("删除", systemImage: "trash.fill")
                            }
                        }
                        .swipeActions(edge: .leading) {
                            if cognition.canPromoteTamingMonsterToHome(id: monster.id) {
                                Button {
                                    IP.insightTapHaptic()
                                    promoteMonster(monster)
                                } label: {
                                    Label("升级为主要烦恼", systemImage: "arrow.up.circle.fill")
                                }
                                .tint(Color(red: 0.22, green: 0.52, blue: 0.88))
                            }
                            Button {
                                IP.insightTapHaptic()
                                renameMonsterId = monster.id
                                renameDraft = monster.name
                            } label: {
                                Label("修改", systemImage: "pencil")
                            }
                            .tint(Color(red: 0.22, green: 0.52, blue: 0.88))
                        }
                    }
                }

                Color.clear
                    .frame(height: max(80, 48 * scale))
                    .listRowInsets(EdgeInsets())
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
        }
        .overlay(alignment: .top) {
            if let promoteToast {
                Text(promoteToast)
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14 * scale)
                    .padding(.vertical, 8 * scale)
                    .background(Color.black.opacity(0.72), in: Capsule())
                    .padding(.top, AppSafeAreaInset.keyWindowTop() + 52 * scale)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: promoteToast)
    }

    private func promoteMonster(_ monster: InsightTamingMonster) {
        if cognition.promoteTamingMonsterToHome(id: monster.id) {
            promoteToast = "已升级为主要烦恼"
        } else {
            promoteToast = "已是主要烦恼"
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            promoteToast = nil
        }
    }
}

private struct InsightLibraryCard: View {
    let scale: CGFloat
    @ObservedObject var cognition: CognitionViewModel
    let onTap: () -> Void

    var body: some View {
        Button {
            IP.insightTapHaptic()
            onTap()
        } label: {
            HStack(spacing: 10 * scale) {
                Text("📚")
                    .font(.system(size: 25 * scale))
                VStack(alignment: .leading, spacing: 3 * scale) {
                    Text("我的认知库")
                        .font(.system(size: 18 / 473 * 15 * scale / (18 / 473), weight: .semibold))
                        .foregroundStyle(IP.textDark)
                    Text("烦恼 \(cognition.tamingMonsters.count) 条 · 卡牌 \(cognition.insightLibraryDisplayedItems().count) 张")
                        .gameFont(.caption, scale: scale)
                        .foregroundStyle(IP.muted)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .gameFont(.subtitle, scale: scale)
                    .foregroundStyle(IP.textDark.opacity(0.72))
            }
            .padding(.horizontal, 14 * scale)
            .padding(.vertical, 14 * scale)
            .background(cardBg(scale: scale))
        }
        .buttonStyle(InsightPressButtonStyle())
    }
}

private struct InsightLibraryPage: View {
    let scale: CGFloat
    @ObservedObject var cognition: CognitionViewModel
    let onBack: () -> Void

    @State private var keyword = ""
    @State private var selectedCategory = "全部"
    @State private var showCustomCategorySheet = false
    @State private var customCategoryDraft = ""
    @State private var detailItem: InsightLibraryCardDTO?
    @State private var editItem: InsightLibraryCardDTO?
    @State private var blockedDetailAlert = false

    private var categoryChips: [String] {
        cognition.insightLibraryCategoryChips()
    }

    private var filteredItems: [InsightLibraryCardDTO] {
        let k = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        return cognition.insightLibraryDisplayedItems().filter { item in
            let hitKeyword = k.isEmpty
                || item.title.localizedStandardContains(k)
                || item.source.localizedStandardContains(k)
                || item.insight.localizedStandardContains(k)
                || item.formula.localizedStandardContains(k)
                || item.tag.localizedStandardContains(k)
            let hitCategory = selectedCategory == "全部"
                || item.tag == selectedCategory
                || item.source.localizedStandardContains(selectedCategory)
            return hitKeyword && hitCategory
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
                .padding(.horizontal, 12 * scale)
                .padding(.top, AppSafeAreaInset.keyWindowTop() + 4 * scale)
            List {
                Section {
                    searchPanel
                }
                .listRowInsets(EdgeInsets(top: 4, leading: 12 * scale, bottom: 4, trailing: 12 * scale))
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)

                Section {
                    categoryPanel
                }
                .listRowInsets(EdgeInsets(top: 4, leading: 12 * scale, bottom: 4, trailing: 12 * scale))
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)

                Section {
                    Text("📜 认知卡牌列表（左滑修改 · 右滑删除）")
                        .gameFont(.subtitle, scale: scale)
                        .foregroundStyle(Color(red: 0.20, green: 0.48, blue: 0.78))
                        .listRowInsets(EdgeInsets(top: 12, leading: 12 * scale, bottom: 6, trailing: 12 * scale))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                    if filteredItems.isEmpty {
                        Text("暂无匹配的卡牌")
                            .gameFont(.chip, scale: scale)
                            .foregroundStyle(IP.muted)
                            .listRowBackground(Color.clear)
                    }
                    ForEach(filteredItems) { item in
                        libraryCell(item)
                            .listRowInsets(EdgeInsets(top: 6, leading: 12 * scale, bottom: 8, trailing: 12 * scale))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .swipeActions(edge: .leading, allowsFullSwipe: false) {
                                Button {
                                    IP.insightTapHaptic()
                                    editItem = item
                                } label: {
                                    Label("修改", systemImage: "pencil")
                                }
                                .tint(Color(red: 0.22, green: 0.52, blue: 0.88))
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    IP.insightTapHaptic()
                                    cognition.hideInsightLibraryCard(id: item.id)
                                } label: {
                                    Label("删除", systemImage: "trash")
                                }
                            }
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
        }
        .onAppear {
            if !categoryChips.contains(selectedCategory) {
                selectedCategory = "全部"
            }
        }
        .fullScreenCover(item: $detailItem) { card in
            CognitiveCardDetailView(
                scale: scale,
                cognition: cognition,
                card: card,
                detail: cognition.insightLibraryDetailContext(for: card)
            ) {
                detailItem = nil
            }
        }
        .sheet(item: $editItem) { card in
            InsightLibraryCardEditSheet(
                scale: scale,
                card: card,
                onSave: { cognition.saveInsightLibraryCardEdits($0) },
                onDismiss: { editItem = nil }
            )
            .presentationDetents([.large])
        }
        .sheet(isPresented: $showCustomCategorySheet) {
            NavigationStack {
                Form {
                    Section {
                        TextField("输入自定义分类名称", text: $customCategoryDraft)
                            .gameFont(.subtitle, scale: scale)
                    } footer: {
                        Text("与预设分类同名则不会重复添加。「全部」为保留词。")
                            .gameFont(.hint, scale: scale)
                    }
                }
                .navigationTitle("自定义分类")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("取消") {
                            showCustomCategorySheet = false
                            customCategoryDraft = ""
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("添加") {
                            if cognition.addInsightLibraryCustomCategory(customCategoryDraft) {
                                selectedCategory = customCategoryDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                            }
                            showCustomCategorySheet = false
                            customCategoryDraft = ""
                        }
                    }
                }
            }
            .presentationDetents([.medium])
        }
        .alert("暂不可查看战术卡", isPresented: $blockedDetailAlert) {
            Button("我知道了", role: .cancel) {}
        } message: {
            Text("请先在聊天页点击并成功生成「生成解决方案」，再打开战术卡详情。")
        }
    }

    private var topBar: AnyView {
        let title = Text("认知库")
            .font(.system(size: 34 / 473 * 28 * scale / (34 / 473), weight: .heavy, design: .rounded))
            .foregroundStyle(Color(red: 0.18, green: 0.37, blue: 0.74))
        let left = HStack {
            circleIcon("chevron.left", onTap: onBack)
            Spacer()
        }
        let right = HStack(spacing: 8 * scale) {
            Spacer()
            circleIcon("arrow.triangle.2.circlepath", onTap: {})
            circleIcon("square.and.arrow.up", onTap: {})
        }
        return AnyView(
            ZStack {
                left
                title
                right
            }
            .padding(.horizontal, 6 * scale)
        )
    }

    private var searchPanel: some View {
        VStack(alignment: .leading, spacing: 10 * scale) {
            Text("🔎 搜索认知卡牌")
                .gameFont(.subtitle, scale: scale)
                .foregroundStyle(Color(red: 0.20, green: 0.48, blue: 0.78))
            TextField("输入关键词搜索...", text: $keyword)
                .gameFont(.chip, scale: scale)
                .padding(.horizontal, 16 * scale)
                .padding(.vertical, 14 * scale)
                .background(
                    RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                        .fill(Color.white.opacity(0.96))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                                .stroke(Color(red: 0.72, green: 0.85, blue: 0.95), lineWidth: 1.6)
                        )
                )
        }
        .padding(14 * scale)
        .background(
            RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                .fill(Color.white.opacity(0.92))
                .overlay(RoundedRectangle(cornerRadius: 18 * scale, style: .continuous).stroke(Color(red: 0.84, green: 0.88, blue: 0.82), lineWidth: 1))
        )
    }

    private var categoryPanel: some View {
        VStack(alignment: .leading, spacing: 10 * scale) {
            HStack {
                Text("📂 分类筛选")
                    .gameFont(.subtitle, scale: scale)
                    .foregroundStyle(Color(red: 0.20, green: 0.48, blue: 0.78))
                Spacer(minLength: 0)
                Button {
                    IP.insightTapHaptic()
                    customCategoryDraft = ""
                    showCustomCategorySheet = true
                } label: {
                    Text("+ 自定义")
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(Color(red: 0.28, green: 0.55, blue: 0.82))
                        .padding(.horizontal, 10 * scale)
                        .padding(.vertical, 6 * scale)
                        .background(Capsule().fill(Color(red: 0.90, green: 0.95, blue: 1.0)))
                }
                .buttonStyle(InsightPressButtonStyle())
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8 * scale) {
                    ForEach(categoryChips, id: \.self) { c in
                        Button {
                            IP.insightTapHaptic()
                            selectedCategory = c
                        } label: {
                            Text(c)
                                .gameFont(.chip, scale: scale)
                                .foregroundStyle(selectedCategory == c ? .white : Color(red: 0.25, green: 0.30, blue: 0.35))
                                .padding(.horizontal, 12 * scale)
                                .padding(.vertical, 8 * scale)
                                .background(
                                    Capsule().fill(selectedCategory == c
                                        ? Color(red: 0.38, green: 0.73, blue: 0.96)
                                        : Color.white.opacity(0.94))
                                )
                                .overlay(Capsule().stroke(Color.black.opacity(selectedCategory == c ? 0 : 0.08), lineWidth: 1))
                        }
                        .buttonStyle(InsightPressButtonStyle())
                    }
                }
            }
        }
        .padding(14 * scale)
        .background(
            RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                .fill(Color.white.opacity(0.92))
                .overlay(RoundedRectangle(cornerRadius: 18 * scale, style: .continuous).stroke(Color(red: 0.84, green: 0.88, blue: 0.82), lineWidth: 1))
        )
    }

    /// 认知库列表「已验证」：优先完成类战报条数；否则已完成的 SOP 步数；再无记录时用驯服进度兜底为 1（与设计稿「至少 1 次」一致）。
    private func libraryVerifiedCount(for item: InsightLibraryCardDTO) -> Int {
        let fromLogs = cognition.processLogs(for: item.id).filter(\.isCompleted).count
        if fromLogs > 0 { return fromLogs }
        if let m = cognition.tamingMonsters.first(where: { $0.id == item.id }) {
            let doneSteps = m.sopSteps.filter { $0.status == .done }.count
            if doneSteps > 0 { return doneSteps }
            if m.progress > 0.001 { return 1 }
        }
        return 0
    }

    /// 「核心等式」里箭头左侧：常为下一步微动作（如「写出 3 条贡献证据 → …」）。
    private func libraryFormulaLeadingActionFragment(_ formula: String) -> String? {
        let t = formula.trimmingCharacters(in: .whitespacesAndNewlines)
        for sep in ["→", "->", "=>", "⇒"] {
            guard let range = t.range(of: sep) else { continue }
            let lhs = t[..<range.lowerBound].trimmingCharacters(in: .whitespacesAndNewlines)
            if !lhs.isEmpty { return String(lhs) }
        }
        return nil
    }

    /// 优先：未完成的首个 SOP；否则取公式箭头左段；再否则整段公式 / 标题 / 洞察兜底。
    private func libraryNextActionLine(for item: InsightLibraryCardDTO) -> String {
        if let monster = cognition.tamingMonsters.first(where: { $0.id == item.id }),
           let next = monster.sopSteps.first(where: { $0.status != .done })?.content
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !next.isEmpty {
            return next
        }
        let formula = item.formula.trimmingCharacters(in: .whitespacesAndNewlines)
        if !formula.isEmpty {
            if let frag = libraryFormulaLeadingActionFragment(formula) { return frag }
            return formula
        }
        let titleLine = item.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !titleLine.isEmpty { return titleLine }
        let insight = item.insight.trimmingCharacters(in: .whitespacesAndNewlines)
        if let first = insight.split(separator: "\n", omittingEmptySubsequences: true).first.map(String.init), !first.isEmpty {
            return first.count > 80 ? String(first.prefix(80)) + "…" : first
        }
        return "写出一条今天就能验证的下一步"
    }

    private func libraryCardHeadline(for item: InsightLibraryCardDTO) -> String {
        let raw = item.source.trimmingCharacters(in: .whitespacesAndNewlines)
        return raw.isEmpty ? "当前卡点" : raw
    }

    private func libraryCategoryLine(for item: InsightLibraryCardDTO) -> String {
        let t = item.tag.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? "未分类" : t
    }

    private func libraryCell(_ item: InsightLibraryCardDTO) -> some View {
        let verified = libraryVerifiedCount(for: item)
        let categoryText = libraryCategoryLine(for: item)
        let nextAction = libraryNextActionLine(for: item)
        let canOpen = cognition.canOpenBlessingCardDetail(for: item)
        return VStack(alignment: .leading, spacing: 12 * scale) {
            Text(libraryCardHeadline(for: item))
                .gameFont(.section, scale: scale)
                .foregroundStyle(IP.textDark)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, 2 * scale)

            VStack(alignment: .leading, spacing: 6 * scale) {
                Text("卡点类型：\(categoryText)")
                    .gameFont(.body, scale: scale)
                    .foregroundStyle(IP.textDark)
                Text("已验证：\(verified) 次")
                    .gameFont(.body, scale: scale)
                    .foregroundStyle(IP.textDark)
                Text("下次行动：\(nextAction)")
                    .gameFont(.body, scale: scale)
                    .foregroundStyle(IP.textDark)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button {
                IP.insightTapHaptic()
                if canOpen {
                    detailItem = item
                } else {
                    blockedDetailAlert = true
                }
            } label: {
                Text("[ 查看战术卡 ]")
                    .gameFont(.bodyBold, scale: scale)
                    .foregroundStyle(Color(red: 0.27, green: 0.49, blue: 0.76))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9 * scale)
                    .background(Capsule().fill(canOpen ? Color.white : Color(red: 0.96, green: 0.96, blue: 0.96)))
                    .overlay(Capsule().stroke(Color(red: 0.63, green: 0.72, blue: 0.84), lineWidth: 1))
            }
            .buttonStyle(InsightPressButtonStyle())
        }
        .padding(12 * scale)
        .background(
            RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                .fill(Color(red: 1.0, green: 0.99, blue: 0.93))
                .overlay(RoundedRectangle(cornerRadius: 16 * scale, style: .continuous).stroke(Color(red: 0.90, green: 0.86, blue: 0.66), lineWidth: 1))
        )
    }

    private func circleIcon(_ symbol: String, onTap: @escaping () -> Void) -> some View {
        Button {
            IP.insightTapHaptic()
            onTap()
        } label: {
            Image(systemName: symbol)
                .gameFont(.subtitle, scale: scale)
                .foregroundStyle(Color(red: 0.30, green: 0.40, blue: 0.50))
                .frame(width: 40 * scale, height: 40 * scale)
                .background(Circle().fill(Color.white.opacity(0.96)))
        }
        .buttonStyle(InsightPressButtonStyle())
    }
}

private struct GhostCapsuleButton: View {
    let title: String
    let tint: Color
    let scale: CGFloat
    let compact: Bool
    let onTap: (() -> Void)?

    init(
        title: String,
        tint: Color,
        scale: CGFloat,
        compact: Bool = false,
        onTap: (() -> Void)? = nil
    ) {
        self.title = title
        self.tint = tint
        self.scale = scale
        self.compact = compact
        self.onTap = onTap
    }

    /// 与设计稿一致的胶囊字号缩放
    private var labelFontSize: CGFloat {
        let base = 28 / 473 * 14 * scale / (28 / 473)
        return compact ? base * 0.82 : base
    }

    var body: some View {
        Button {
            IP.insightTapHaptic()
            onTap?()
        } label: {
            Text(title)
                .font(.system(size: labelFontSize, weight: .bold))
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
                .padding(.horizontal, compact ? 6 * scale : 14 * scale)
                .padding(.vertical, compact ? 6 * scale : 8 * scale)
                .background(Color.white.opacity(0.88), in: Capsule())
                .overlay {
                    Capsule()
                        .strokeBorder(tint.opacity(0.26), lineWidth: 1)
                }
        }
        .buttonStyle(InsightPressButtonStyle())
    }
}

private func cardBg(scale: CGFloat) -> some View {
    InsightPanelChrome.mainCardBackground(cornerRadius: 18 * scale, scale: scale)
}

#if DEBUG
#Preview("Insight") {
    struct H: View {
        @State private var tab = MainTab.insight
        var body: some View {
            GamePageContainer(fullBackgroundName: MainTab.insight.fullScreenBackgroundAssetName, selectedTab: $tab) {
                InsightPageContent()
            }
        }
    }
    return H()
}
#endif
