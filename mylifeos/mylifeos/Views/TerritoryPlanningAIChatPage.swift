//
//  TerritoryPlanningAIChatPage.swift
//  mylifeos
//
//  Blueprint 2/7 result clarification. This file is intentionally small:
//  one SwiftUI surface, one submit path, no nested gesture containers.
//

import SwiftUI

private struct RCOChatPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
    }
}

struct TerritoryPlanningAIChatPage: View {
    let territoryName: String
    var initialMessages: [ExpeditionChatMessage] = []
    var currentStep: Int = 2
    var totalSteps: Int = 7
    let onBack: () -> Void
    let onComplete: ([ExpeditionChatMessage], [String]) -> Void
    var onRequestDeepAnalysis: (() -> Void)? = nil

    @Environment(\.applicationAI) private var applicationAI
    @State private var messages: [ExpeditionChatMessage] = []
    @State private var clarifiedResult = ResultClarificationAIService.ClarifiedResult()
    @State private var answeredQuestionIds: Set<String> = []
    @State private var draftText = ""
    @State private var isSending = false
    @State private var canConfirm = false
    @State private var errorText = ""
    @State private var turnSerial = 0
    @FocusState private var inputFocused: Bool
    private let chatBottomAnchorId = "resultClarificationChatBottom"

    private var trimmedDraft: String {
        draftText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSend: Bool {
        !trimmedDraft.isEmpty && !isSending
    }

    var body: some View {
        stableInteractionSurface
            .background(pageBackground)
            .onAppear(perform: bootstrap)
    }

    private var stableInteractionSurface: some View {
        VStack(spacing: 0) {
            header
            transcript
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            composer
        }
        .contentShape(Rectangle())
    }

    private var pageBackground: some View {
        ZStack {
            Color(red: 0.04, green: 0.30, blue: 0.58)
            Image("0Volu")
                .resizable()
                .scaledToFill()
                .allowsHitTesting(false)
        }
        .allowsHitTesting(false)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(Color.black.opacity(0.30), in: Circle())
                }
                .buttonStyle(RCOChatPressStyle())

                Spacer()

                Text("AI 对话澄清")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(Color.black.opacity(0.38), in: Capsule())
            }

            stepProgressBadge

            Text("先压成一个可行动方向")
                .font(.system(size: 22, weight: .heavy))
                .foregroundStyle(.white)

            Text("直接用一句话回答，系统会继续帮你压清楚")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.90))
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 8)
    }

    private var stepProgressBadge: some View {
        HStack(spacing: 8) {
            Text("\(currentStep)/\(totalSteps) 结果澄清")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
            progressDots
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .allowsHitTesting(false)
    }

    private var progressDots: some View {
        HStack(spacing: 6) {
            ForEach(1 ... max(totalSteps, 1), id: \.self) { index in
                Circle()
                    .fill(index == currentStep ? Color(red: 0.17, green: 0.70, blue: 0.40) : Color.white.opacity(0.42))
                    .frame(width: index == currentStep ? 8 : 6, height: index == currentStep ? 8 : 6)
            }
        }
        .allowsHitTesting(false)
    }

    private var transcript: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .bottom, spacing: 8) {
                        Image("50d1")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 38, height: 38)
                            .allowsHitTesting(false)

                        Text("直接输入一句真实判断，我会继续帮你压清楚。")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color(red: 0.12, green: 0.14, blue: 0.18))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(Color.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .allowsHitTesting(false)

                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 4) {
                            Text("AI 目标澄清")
                                .font(.system(size: 15, weight: .heavy))
                                .foregroundStyle(Color(red: 0.12, green: 0.14, blue: 0.18))
                            Text("（对话式）")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Color(red: 0.45, green: 0.48, blue: 0.52))
                            Spacer()
                        }

                        ForEach(messages) { message in
                            bubble(message)
                                .id(message.id)
                        }

                        if isSending {
                            typingBubble
                        }

                        Color.clear.frame(height: 1).id(chatBottomAnchorId)
                    }
                    .padding(10)
                    .background(Color.white.opacity(0.86), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
            }
            .scrollContentBackground(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .scrollBounceBehavior(.always, axes: .vertical)
            .onAppear { scrollToBottom(proxy: proxy) }
            .onChange(of: messages.count) { _, _ in scrollToBottom(proxy: proxy) }
            .onChange(of: isSending) { _, _ in scrollToBottom(proxy: proxy) }
        }
    }

    private func bubble(_ message: ExpeditionChatMessage) -> some View {
        let isUser = message.role == "user"
        return HStack(alignment: .bottom, spacing: 6) {
            if isUser {
                Spacer(minLength: 42)
            } else {
                Image("50d1")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 28, height: 28)
                    .allowsHitTesting(false)
            }

            Text(ResultClarificationAIService.displayContent(for: message.content))
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color(red: 0.12, green: 0.14, blue: 0.18))
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(
                    isUser ? Color(red: 0.87, green: 0.96, blue: 0.91) : Color.white.opacity(0.98),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                )
                .frame(maxWidth: 315, alignment: isUser ? .trailing : .leading)

            if !isUser {
                Spacer(minLength: 42)
            }
        }
        .allowsHitTesting(false)
    }

    private var typingBubble: some View {
        HStack(spacing: 8) {
            ProgressView()
                .tint(Color(red: 0.17, green: 0.70, blue: 0.40))
            Text("结果澄清师在思考...")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color(red: 0.45, green: 0.48, blue: 0.52))
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(Color.white.opacity(0.98), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            Spacer()
        }
        .allowsHitTesting(false)
    }

    private var composer: some View {
        VStack(spacing: 8) {
            if canConfirm {
                Button(action: confirmResult) {
                    Text("确认这个结果，进入验证目标")
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(Color(red: 0.17, green: 0.70, blue: 0.40), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(RCOChatPressStyle())
            }

            if !errorText.isEmpty {
                Text(errorText)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color(red: 1.0, green: 0.70, blue: 0.70))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .allowsHitTesting(false)
            }

            HStack(alignment: .bottom, spacing: 10) {
                inputEditor
                    .frame(maxWidth: .infinity)
                    .layoutPriority(1)
                    .clipped()
                    .zIndex(1)

                sendButton
                    .layoutPriority(2)
                    .zIndex(10)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 14)
        .background(Color.black.opacity(0.46))
    }

    private var inputEditor: some View {
        ZStack(alignment: .topLeading) {
            TextEditor(text: $draftText)
                .focused($inputFocused)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color(red: 0.12, green: 0.14, blue: 0.18))
                .scrollContentBackground(.hidden)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .frame(height: 36)
                .padding(.horizontal, 8)
                .padding(.vertical, 2)

            if draftText.isEmpty {
                Text("直接输入你的判断…")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color(red: 0.62, green: 0.67, blue: 0.74))
                    .padding(.horizontal, 13)
                    .padding(.vertical, 16)
                    .allowsHitTesting(false)
            }
        }
        .frame(height: 52)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .contentShape(Rectangle())
        .onTapGesture { inputFocused = true }
    }

    private var sendButton: some View {
        Button(action: sendDraft) {
            Text("发送")
                .font(.system(size: 15, weight: .heavy))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(
                    canSend
                        ? Color(red: 0.17, green: 0.70, blue: 0.40)
                        : Color(red: 0.73, green: 0.79, blue: 0.86),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                )
        }
        .buttonStyle(RCOChatPressStyle())
        .highPriorityGesture(TapGesture().onEnded { sendDraft() })
        .disabled(!canSend)
        .frame(width: 72, height: 52)
        .contentShape(Rectangle())
        .accessibilityIdentifier("resultClarificationSendButton")
    }

    private func bootstrap() {
        guard messages.isEmpty else { return }

        messages = initialMessages
        if let restored = ResultClarificationAIService.restoreRCOClarifiedState(from: messages) {
            clarifiedResult = restored
            canConfirm = restored.isUserConfirmed || restored.resultType == "结果" && !restored.isAbstract
        }

        if !messages.contains(where: { $0.role == "assistant" }) {
            let prefix = territoryName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? ""
                : "在「\(territoryName)」这个领地里，"
            messages.append(
                ExpeditionChatMessage(
                    role: "assistant",
                    content: "\(prefix)\(ResultClarificationAIService.openingMessage)"
                )
            )
        }
    }

    private func sendDraft() {
        submitMessage(trimmedDraft)
    }

    private func scrollToBottom(proxy: ScrollViewProxy) {
        Task { @MainActor in
            withAnimation(.easeOut(duration: 0.2)) {
                proxy.scrollTo(chatBottomAnchorId, anchor: .bottom)
            }
        }
    }

    private func submitMessage(_ rawLine: String) {
        let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !line.isEmpty, !isSending else { return }

        let priorMessages = messages
        let priorResult = clarifiedResult
        let priorAnsweredQuestionIds = answeredQuestionIds
        let userTurnCount = priorMessages.filter { $0.role == "user" }.count + 1
        let initialWish = initialWishForTurn(priorMessages: priorMessages, fallback: line, priorResult: priorResult)

        messages.append(ExpeditionChatMessage(role: "user", content: line))
        draftText = ""
        errorText = ""
        isSending = true

        if let immediate = ResultClarificationAIService.immediateRCOGate(
            userMessage: line,
            priorResult: priorResult,
            answeredQuestionIds: priorAnsweredQuestionIds,
            userTurnCount: userTurnCount
        ) {
            applyTurn(immediate, recoveryDepth: 0, fallbackPriorResult: priorResult)
            return
        }

        runRCOConversationAsync(
            line: line,
            priorResult: priorResult,
            answeredQuestionIds: priorAnsweredQuestionIds,
            initialWish: initialWish,
            userTurnCount: userTurnCount
        )
    }

    private func runRCOConversationAsync(
        line: String,
        priorResult: ResultClarificationAIService.ClarifiedResult,
        answeredQuestionIds: Set<String>,
        initialWish: String,
        userTurnCount: Int
    ) {
        turnSerial += 1
        let serial = turnSerial
        startTurnTimeoutGuard(
            serial: serial,
            line: line,
            priorResult: priorResult,
            answeredQuestionIds: answeredQuestionIds,
            userTurnCount: userTurnCount
        )

        Task {
            let result = await Task.detached(priority: .userInitiated) {
                await applicationAI.runResultClarificationConversationTurn(
                    userMessage: line,
                    priorResult: priorResult,
                    answeredQuestionIds: answeredQuestionIds,
                    initialWish: initialWish,
                    userTurnCount: userTurnCount,
                    source: "TerritoryPlanningAIChatPage"
                )
            }.value

            await MainActor.run {
                guard serial == turnSerial, isSending else { return }
                switch result {
                case .success(let turn):
                    applyTurn(turn, recoveryDepth: 0, fallbackPriorResult: priorResult)
                case .failure(let error):
                    isSending = false
                    errorText = error.userMessage
                }
            }
        }
    }

    private func startTurnTimeoutGuard(
        serial: Int,
        line: String,
        priorResult: ResultClarificationAIService.ClarifiedResult,
        answeredQuestionIds: Set<String>,
        userTurnCount: Int
    ) {
        Task {
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            await MainActor.run {
                guard serial == turnSerial, isSending else { return }
                let recovery = ResultClarificationAIService.hardTimeoutTurn(
                    userMessage: line,
                    priorResult: priorResult,
                    answeredQuestionIds: answeredQuestionIds,
                    userTurnCount: userTurnCount
                )
                applyTurn(recovery, recoveryDepth: 0, fallbackPriorResult: priorResult)
            }
        }
    }

    private func applyTurn(
        _ turn: ResultClarificationAIService.TurnResult,
        recoveryDepth: Int,
        fallbackPriorResult: ResultClarificationAIService.ClarifiedResult
    ) {
        isSending = false

        let reply = turn.reply.trimmingCharacters(in: .whitespacesAndNewlines)
        if reply.isEmpty {
            guard recoveryDepth < 1 else {
                errorText = "结果澄清暂时中断，请再发一次。"
                return
            }
            let recovery = ResultClarificationAIService.hardTimeoutTurn(
                userMessage: messages.last(where: { $0.role == "user" })?.content ?? "",
                priorResult: fallbackPriorResult,
                answeredQuestionIds: answeredQuestionIds,
                userTurnCount: messages.filter { $0.role == "user" }.count
            )
            applyTurn(recovery, recoveryDepth: recoveryDepth + 1, fallbackPriorResult: fallbackPriorResult)
            return
        }

        messages.append(ExpeditionChatMessage(role: "assistant", content: reply))
        clarifiedResult = turn.clarifiedResult
        clarifiedResult = ResultClarificationAIService.syncPresentationFields(
            clarifiedResult,
            history: messages
        )
        answeredQuestionIds.formUnion(turn.answeredQuestionIds)
        canConfirm = turn.canConfirm
            || clarifiedResult.isUserConfirmed
            || clarifiedResult.resultType == "结果" && !clarifiedResult.isAbstract
        errorText = ""

        if clarifiedResult.currentStep == "free_text_pending"
            || clarifiedResult.currentStep == "direct_free_text_pending" {
            draftText = ""
            inputFocused = true
        }
    }

    private func confirmResult() {
        let prepared = ResultClarificationAIService.prepareForReview(
            clarifiedResult,
            territoryName: territoryName,
            history: messages
        )
        clarifiedResult = prepared
        onComplete(
            ResultClarificationAIService.rcoCompletionMessages(
                history: messages,
                clarifiedResult: prepared
            ),
            []
        )
    }

    private func initialWishForTurn(
        priorMessages: [ExpeditionChatMessage],
        fallback: String,
        priorResult: ResultClarificationAIService.ClarifiedResult
    ) -> String {
        let currentWish = priorResult.subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        if !currentWish.isEmpty { return currentWish }
        return priorMessages
            .first(where: { $0.role == "user" })?
            .content
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? fallback
    }
}
