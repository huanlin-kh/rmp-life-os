//
//  TerritoryPlanningQuickDirectionPage.swift
//  mylifeos
//
//  Pro · AI 目标聚焦：首轮结构化收集 + 最多 1 次补缺追问。
//

import SwiftUI
import UIKit

// MARK: - Tokens

private enum TPQD {
    static let refW: CGFloat = 473
    static let pageBg = "0a34"
    static let mascot = "50d1"

    static let heroTitle = Color.white
    static let heroSub = Color.white.opacity(0.88)
    static let cardInk = Color(red: 0.12, green: 0.14, blue: 0.18)
    static let cardSub = Color(red: 0.45, green: 0.48, blue: 0.52)
    static let freeGreen = Color(red: 0.18, green: 0.72, blue: 0.42)
    static let freeGreenDark = Color(red: 0.12, green: 0.58, blue: 0.34)
    static let primaryBlue = Color(red: 0.13, green: 0.45, blue: 0.92)
    static let proGold = Color(red: 0.92, green: 0.68, blue: 0.18)
    static let bubbleUser = Color(red: 0.88, green: 0.94, blue: 1.0)
    static let bubbleAssistant = Color.white.opacity(0.96)
    static let pageBgOffsetY: CGFloat = -20

    static func s(_ width: CGFloat) -> CGFloat { max(width / refW, 0.82) }
    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }
}

private struct TPQDPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.78), value: configuration.isPressed)
    }
}

private enum QuickDirectionPhaseUI: Equatable {
    case chatting
    case generating
    case result(QuickDirectionRecord)
    case reportPaywall(QuickDirectionRecord)
}

// MARK: - Page

struct TerritoryPlanningQuickDirectionPage: View {
    @Environment(\.applicationIntent) private var applicationIntent
    let territoryName: String
    var endpointWish: String = ""
    let onBack: () -> Void
    let onAdoptDirection: (QuickDirectionRecord) -> Void
    var onResultArchived: ((QuickDirectionRecord) -> Void)? = nil

    @State private var phase: QuickDirectionPhaseUI = .chatting
    @State private var messages: [ExpeditionChatMessage] = []
    @State private var input = ""
    @State private var isSending = false
    @State private var errorText = ""
    @State private var extractedInsights = ApplicationQuickDirectionInsights()
    @State private var canGenerateResult = false
    @State private var showVoiceSheet = false
    @StateObject private var speechRecognizer = ChatSpeechRecognizer()
    @FocusState private var inputFocused: Bool

    private var trimmedInput: String {
        input.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var userAnswerCount: Int {
        messages.filter { $0.role == "user" }.count
    }

    private var canSend: Bool {
        !isSending && !trimmedInput.isEmpty
    }

    var body: some View {
        let w = UIScreen.main.bounds.width
        let s = TPQD.s(w)

        Group {
            if case .result(let record) = phase {
                TerritoryPlanningQuickDirectionReportPage(
                    record: record,
                    onBack: onBack,
                    onAdopt: { onAdoptDirection(record) },
                    onReanalyze: { resetChat() }
                )
            } else if case .reportPaywall = phase {
                reportPaywallLayer(width: w, scale: s)
            } else {
                geometryContent(width: w, scale: s)
            }
        }
        .ignoresSafeArea(.container, edges: [.top, .bottom])
        .onAppear { ensureOpeningMessage() }
        .onReceive(NotificationCenter.default.publisher(for: .proMembershipStatusChanged)) { _ in
            unlockReportIfProActivated()
        }
        .sheet(isPresented: $showVoiceSheet) {
            ChatVoiceInputSheet(
                recognizer: speechRecognizer,
                onConfirm: { text in
                    input = text
                    showVoiceSheet = false
                    inputFocused = true
                },
                onDismiss: { showVoiceSheet = false }
            )
        }
    }

    private func geometryContent(width w: CGFloat, scale s: CGFloat) -> some View {
        GeometryReader { geo in
            let safeTop = max(geo.safeAreaInsets.top, AppSafeAreaInset.keyWindowTop())
            let safeBottom = max(geo.safeAreaInsets.bottom, AppSafeAreaInset.keyWindowBottom())

            ZStack(alignment: .top) {
                fullPageBackground(width: geo.size.width, height: geo.size.height, scale: s)

                VStack(spacing: 0) {
                    topChrome(scale: s, safeTop: safeTop, width: geo.size.width)

                    switch phase {
                    case .chatting:
                        chatBody(scale: s, safeBottom: safeBottom)
                    case .generating:
                        generatingBody(scale: s, safeBottom: safeBottom)
                    case .result, .reportPaywall:
                        EmptyView()
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    // MARK: - Chrome

    private func fullPageBackground(width: CGFloat, height: CGFloat, scale s: CGFloat) -> some View {
        let offsetY = TPQD.pt(TPQD.pageBgOffsetY, scale: s)
        return Group {
            if UIImage(named: TPQD.pageBg) != nil {
                Image(TPQD.pageBg)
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

    private func topChrome(scale s: CGFloat, safeTop: CGFloat, width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TPQD.pt(5, scale: s)) {
            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: TPQD.pt(16, scale: s), weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: TPQD.pt(36, scale: s), height: TPQD.pt(36, scale: s))
                        .background(Circle().fill(Color.black.opacity(0.28)))
                }
                .buttonStyle(.plain)
                Spacer(minLength: 0)
                if case .chatting = phase {
                    Text("\(userAnswerCount)/\(applicationIntent.quickDirectionMaximumQuestionRounds)")
                        .font(.system(size: TPQD.pt(11, scale: s), weight: .heavy))
                        .foregroundStyle(.white.opacity(0.88))
                        .padding(.horizontal, TPQD.pt(8, scale: s))
                        .padding(.vertical, TPQD.pt(4, scale: s))
                        .background(Capsule().fill(Color.black.opacity(0.28)))
                }
            }

            HStack(spacing: TPQD.pt(6, scale: s)) {
                Image(systemName: "scope")
                    .font(.system(size: TPQD.pt(14, scale: s), weight: .bold))
                    .foregroundStyle(TPQD.proGold)
                Text("Pro")
                    .font(.system(size: TPQD.pt(10, scale: s), weight: .heavy))
                    .foregroundStyle(.white)
                    .padding(.horizontal, TPQD.pt(6, scale: s))
                    .padding(.vertical, TPQD.pt(2, scale: s))
                    .background(
                        Capsule().fill(Color(red: 0.82, green: 0.52, blue: 0.08))
                    )
            }

            Text("AI 目标聚焦")
                .font(.system(size: TPQD.pt(22, scale: s), weight: .heavy))
                .foregroundStyle(TPQD.heroTitle)

            if case .chatting = phase {
                Text("首轮一次说清，最多再补 1 个问题，收成 90 天内可验证的目标。")
                    .font(.system(size: TPQD.pt(13, scale: s), weight: .semibold))
                    .foregroundStyle(TPQD.heroSub)
            }
        }
        .padding(.horizontal, TPQD.pt(14, scale: s))
        .padding(.top, safeTop + TPQD.pt(2, scale: s))
        .frame(width: width, alignment: .topLeading)
    }

    private func reportPaywallLayer(width w: CGFloat, scale s: CGFloat) -> some View {
        ZStack {
            fullPageBackground(width: w, height: UIScreen.main.bounds.height, scale: s)

            VStack(spacing: TPQD.pt(12, scale: s)) {
                HStack {
                    Button {
                        onBack()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: TPQD.pt(16, scale: s), weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: TPQD.pt(36, scale: s), height: TPQD.pt(36, scale: s))
                            .background(Circle().fill(Color.black.opacity(0.28)))
                    }
                    .buttonStyle(.plain)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, TPQD.pt(14, scale: s))
                .padding(.top, AppSafeAreaInset.keyWindowTop() + TPQD.pt(4, scale: s))

                Spacer(minLength: 0)
            }

            ProQuickDirectionReportUnlockSheet(
                onActivate: {
                    Task {
                        if await applicationIntent.activateProMembership() {
                            await MainActor.run { unlockReportIfProActivated() }
                        }
                    }
                },
                onDismiss: {
                    phase = .chatting
                }
            )
        }
    }

    private func unlockReportIfProActivated() {
        guard applicationIntent.isProMember else { return }
        if case .reportPaywall(let record) = phase {
            phase = .result(record)
        }
    }

    private func presentGeneratedReport(_ record: QuickDirectionRecord) {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        onResultArchived?(record)
        if applicationIntent.isProMember {
            phase = .result(record)
        } else {
            phase = .reportPaywall(record)
        }
    }

    // MARK: - Chat

    private func chatBody(scale s: CGFloat, safeBottom: CGFloat) -> some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    LazyVStack(alignment: .leading, spacing: TPQD.pt(12, scale: s)) {
                        ForEach(messages) { message in
                            chatBubble(message, scale: s)
                                .id(message.id)
                        }
                        if isSending {
                            typingIndicator(scale: s)
                        }
                    }
                    .padding(.horizontal, TPQD.pt(14, scale: s))
                    .padding(.top, TPQD.pt(10, scale: s))
                    .padding(.bottom, TPQD.pt(8, scale: s))
                }
                .onChange(of: messages.count) { _, _ in
                    scrollToBottom(proxy: proxy)
                }
            }

            if !errorText.isEmpty {
                Text(errorText)
                    .font(.system(size: TPQD.pt(11, scale: s), weight: .semibold))
                    .foregroundStyle(Color(red: 0.92, green: 0.28, blue: 0.28))
                    .padding(.horizontal, TPQD.pt(14, scale: s))
                    .padding(.bottom, TPQD.pt(4, scale: s))
            }

            if canGenerateResult {
                generateResultBar(scale: s, safeBottom: safeBottom)
            } else {
                inputBar(scale: s, safeBottom: safeBottom)
            }
        }
    }

    private func chatBubble(_ message: ExpeditionChatMessage, scale s: CGFloat) -> some View {
        let isUser = message.role == "user"
        return HStack {
            if isUser { Spacer(minLength: TPQD.pt(40, scale: s)) }
            Text(message.content)
                .font(.system(size: TPQD.pt(14, scale: s), weight: .medium))
                .foregroundStyle(TPQD.cardInk)
                .padding(.horizontal, TPQD.pt(12, scale: s))
                .padding(.vertical, TPQD.pt(10, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: TPQD.pt(14, scale: s), style: .continuous)
                        .fill(isUser ? TPQD.bubbleUser : TPQD.bubbleAssistant)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: TPQD.pt(14, scale: s), style: .continuous)
                        .stroke(Color.black.opacity(0.05), lineWidth: 1)
                )
            if !isUser { Spacer(minLength: TPQD.pt(40, scale: s)) }
        }
    }

    private func typingIndicator(scale s: CGFloat) -> some View {
        HStack(spacing: TPQD.pt(6, scale: s)) {
            ProgressView()
                .scaleEffect(0.85)
                .tint(TPQD.cardInk)
            Text("分析师在思考…")
                .font(.system(size: TPQD.pt(12, scale: s), weight: .bold))
                .foregroundStyle(TPQD.cardInk)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, TPQD.pt(12, scale: s))
        .padding(.vertical, TPQD.pt(10, scale: s))
        .background(
            RoundedRectangle(cornerRadius: TPQD.pt(14, scale: s), style: .continuous)
                .fill(Color.white.opacity(0.96))
        )
        .padding(.horizontal, TPQD.pt(4, scale: s))
    }

    private func inputBar(scale s: CGFloat, safeBottom: CGFloat) -> some View {
        HStack(spacing: TPQD.pt(8, scale: s)) {
            Button {
                showVoiceSheet = true
            } label: {
                Image(systemName: "mic.fill")
                    .font(.system(size: TPQD.pt(16, scale: s), weight: .bold))
                    .foregroundStyle(TPQD.primaryBlue)
                    .frame(width: TPQD.pt(40, scale: s), height: TPQD.pt(40, scale: s))
                    .background(Circle().fill(Color.white.opacity(0.94)))
            }
            .buttonStyle(.plain)
            .disabled(isSending)

            TextField(
                "",
                text: $input,
                prompt: Text("说说 90 天问题、资源、障碍…")
                    .foregroundStyle(TPQD.cardSub),
                axis: .vertical
            )
                .font(.system(size: TPQD.pt(14, scale: s), weight: .medium))
                .foregroundStyle(TPQD.cardInk)
                .tint(TPQD.primaryBlue)
                .lineLimit(1 ... 4)
                .padding(.horizontal, TPQD.pt(12, scale: s))
                .padding(.vertical, TPQD.pt(10, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: TPQD.pt(14, scale: s), style: .continuous)
                        .fill(Color.white.opacity(0.94))
                )
                .focused($inputFocused)

            Button {
                Task { await sendMessage() }
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: TPQD.pt(32, scale: s), weight: .bold))
                    .foregroundStyle(canSend ? TPQD.primaryBlue : Color.gray.opacity(0.45))
            }
            .buttonStyle(.plain)
            .disabled(!canSend)
        }
        .colorScheme(.light)
        .padding(.horizontal, TPQD.pt(14, scale: s))
        .padding(.top, TPQD.pt(8, scale: s))
        .padding(.bottom, max(safeBottom, TPQD.pt(10, scale: s)))
        .background(Color.white.opacity(0.08))
    }

    private func generateResultBar(scale s: CGFloat, safeBottom: CGFloat) -> some View {
        VStack(spacing: TPQD.pt(8, scale: s)) {
            Button {
                Task { await generateResult() }
            } label: {
                HStack(spacing: TPQD.pt(8, scale: s)) {
                    Image(systemName: "sparkles")
                        .font(.system(size: TPQD.pt(15, scale: s), weight: .bold))
                    Text("生成聚焦目标")
                        .font(.system(size: TPQD.pt(16, scale: s), weight: .heavy))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: TPQD.pt(48, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: TPQD.pt(16, scale: s), style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [TPQD.freeGreen, TPQD.freeGreenDark],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                )
            }
            .buttonStyle(TPQDPressStyle())

            if userAnswerCount < applicationIntent.quickDirectionMaximumQuestionRounds {
                Button {
                    canGenerateResult = false
                    inputFocused = true
                } label: {
                    Text("继续补充")
                        .font(.system(size: TPQD.pt(14, scale: s), weight: .semibold))
                        .foregroundStyle(TPQD.cardSub)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, TPQD.pt(14, scale: s))
        .padding(.top, TPQD.pt(8, scale: s))
        .padding(.bottom, max(safeBottom, TPQD.pt(10, scale: s)))
        .background(Color.white.opacity(0.08))
    }

    // MARK: - Generating

    private func generatingBody(scale s: CGFloat, safeBottom: CGFloat) -> some View {
        VStack(spacing: TPQD.pt(16, scale: s)) {
            Spacer(minLength: 0)
            ProgressView()
                .scaleEffect(1.2)
            Text("正在生成聚焦目标…")
                .font(.system(size: TPQD.pt(16, scale: s), weight: .heavy))
                .foregroundStyle(.white)
            Text("收成具体、可验证、可生成蓝图的目标")
                .font(.system(size: TPQD.pt(13, scale: s), weight: .medium))
                .foregroundStyle(TPQD.heroSub)
            Spacer(minLength: 0)
        }
        .padding(.bottom, max(safeBottom, TPQD.pt(10, scale: s)))
    }

    // MARK: - Actions

    private func ensureOpeningMessage() {
        guard messages.isEmpty else { return }
        messages = [
            ExpeditionChatMessage(
                role: "assistant",
                content: applicationIntent.quickDirectionOpeningMessage(
                    territoryName: territoryName,
                    endpointWish: endpointWish
                )
            )
        ]
    }

    private func scrollToBottom(proxy: ScrollViewProxy) {
        if let last = messages.last {
            withAnimation(.easeOut(duration: 0.2)) {
                proxy.scrollTo(last.id, anchor: .bottom)
            }
        }
    }

    @MainActor
    private func sendMessage() async {
        let line = trimmedInput
        guard !line.isEmpty, !isSending else { return }

        isSending = true
        errorText = ""
        input = ""
        inputFocused = false

        messages.append(ExpeditionChatMessage(role: "user", content: line))

        do {
            let turn = try await applicationIntent.quickDirectionTurn(
                territoryName: territoryName,
                endpointWish: endpointWish,
                history: messages,
                userMessage: line,
                priorInsights: extractedInsights,
                source: "TerritoryPlanningQuickDirectionPage.interview"
            )
            extractedInsights = turn.extractedInsights
            canGenerateResult = turn.canGenerateResult
            messages.append(ExpeditionChatMessage(role: "assistant", content: turn.reply))
            if turn.canGenerateResult && userAnswerCount >= 1 {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            }
        } catch {
            errorText = applicationIntent.safeErrorMessage(for: error)
            inputFocused = true
        }

        isSending = false
    }

    @MainActor
    private func generateResult() async {
        phase = .generating

        do {
            let record = try await applicationIntent.generateQuickDirectionResult(
                territoryName: territoryName,
                endpointWish: endpointWish,
                history: messages,
                insights: extractedInsights,
                source: "TerritoryPlanningQuickDirectionPage.result"
            )
            presentGeneratedReport(record)
        } catch {
            let fallback = applicationIntent.localQuickDirectionFallback(
                territoryName: territoryName,
                endpointWish: endpointWish,
                history: messages,
                insights: extractedInsights
            )
            presentGeneratedReport(fallback)
        }
    }

    private func resetChat() {
        phase = .chatting
        messages = []
        input = ""
        errorText = ""
        extractedInsights = ApplicationQuickDirectionInsights()
        canGenerateResult = false
        ensureOpeningMessage()
    }
}

#Preview("AI 目标聚焦") {
    TerritoryPlanningQuickDirectionPage(
        territoryName: "财富事业",
        endpointWish: "财富自由",
        onBack: {},
        onAdoptDirection: { _ in }
    )
}
