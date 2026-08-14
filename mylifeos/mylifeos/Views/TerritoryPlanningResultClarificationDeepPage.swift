//
//  TerritoryPlanningResultClarificationDeepPage.swift
//  mylifeos
//
//  Pro · AI 结果澄清深度分析：最多 5 轮访谈 → 深层动机报告。
//

import SwiftUI
import UIKit

private enum TPRCD {
    static let refW: CGFloat = 473
    static let pageBg = "0a34"
    static let mascot = "50d1"

    static let heroTitle = Color.white
    static let heroSub = Color.white.opacity(0.88)
    static let cardInk = Color(red: 0.12, green: 0.14, blue: 0.18)
    static let cardSub = Color(red: 0.45, green: 0.48, blue: 0.52)
    static let proGold = Color(red: 0.92, green: 0.68, blue: 0.18)
    static let proGoldDark = Color(red: 0.82, green: 0.52, blue: 0.08)
    static let primaryBlue = Color(red: 0.13, green: 0.45, blue: 0.92)
    static let bubbleUser = Color(red: 0.88, green: 0.94, blue: 1.0)
    static let bubbleAssistant = Color.white.opacity(0.96)
    static let pageBgOffsetY: CGFloat = -20

    static func s(_ width: CGFloat) -> CGFloat { max(width / refW, 0.82) }
    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }
}

private struct TPRCDPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
    }
}

private enum DeepClarifyPhase: Equatable {
    case chatting
    case generating
    case report(ResultClarificationDeepRecord)
}

struct TerritoryPlanningResultClarificationDeepPage: View {
    @Environment(\.applicationIntent) private var applicationIntent
    let territoryName: String
    var initialWish: String = ""
    let onBack: () -> Void
    let onConfirmResult: (ResultClarificationDeepRecord) -> Void

    @State private var phase: DeepClarifyPhase = .chatting
    @State private var messages: [ExpeditionChatMessage] = []
    @State private var input = ""
    @State private var isSending = false
    @State private var errorText = ""
    @State private var canGenerateReport = false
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
        let s = TPRCD.s(w)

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
                    case .report(let record):
                        reportBody(record: record, scale: s, safeBottom: safeBottom)
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea(.container, edges: [.top, .bottom])
        .onAppear { ensureOpeningMessage() }
    }

    // MARK: Chrome

    private func fullPageBackground(width: CGFloat, height: CGFloat, scale s: CGFloat) -> some View {
        let offsetY = TPRCD.pt(TPRCD.pageBgOffsetY, scale: s)
        return Group {
            if UIImage(named: TPRCD.pageBg) != nil {
                Image(TPRCD.pageBg)
                    .resizable()
                    .scaledToFill()
                    .frame(width: width, height: width * (1844.0 / 853.0))
                    .offset(y: offsetY)
            } else {
                LinearGradient(
                    colors: [Color(red: 0.42, green: 0.76, blue: 0.98), Color(red: 0.22, green: 0.58, blue: 0.42)],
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
        VStack(alignment: .leading, spacing: TPRCD.pt(5, scale: s)) {
            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: TPRCD.pt(16, scale: s), weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: TPRCD.pt(36, scale: s), height: TPRCD.pt(36, scale: s))
                        .background(Circle().fill(Color.black.opacity(0.28)))
                }
                .buttonStyle(.plain)
                Spacer(minLength: 0)
                if case .chatting = phase {
                    Text("\(userAnswerCount)/\(applicationIntent.deepResultMaximumQuestionRounds)")
                        .font(.system(size: TPRCD.pt(11, scale: s), weight: .heavy))
                        .foregroundStyle(.white.opacity(0.88))
                        .padding(.horizontal, TPRCD.pt(8, scale: s))
                        .padding(.vertical, TPRCD.pt(4, scale: s))
                        .background(Capsule().fill(Color.black.opacity(0.28)))
                }
            }

            HStack(spacing: TPRCD.pt(6, scale: s)) {
                Image(systemName: "sparkle.magnifyingglass")
                    .font(.system(size: TPRCD.pt(14, scale: s), weight: .bold))
                    .foregroundStyle(TPRCD.proGold)
                Text("Pro")
                    .font(.system(size: TPRCD.pt(10, scale: s), weight: .heavy))
                    .foregroundStyle(.white)
                    .padding(.horizontal, TPRCD.pt(6, scale: s))
                    .padding(.vertical, TPRCD.pt(2, scale: s))
                    .background(Capsule().fill(TPRCD.proGoldDark))
            }

            Text("AI 结果深度分析")
                .font(.system(size: TPRCD.pt(22, scale: s), weight: .heavy))
                .foregroundStyle(TPRCD.heroTitle)

            if case .chatting = phase {
                Text("最多 5 轮，帮你看清真正想实现的结果。")
                    .font(.system(size: TPRCD.pt(13, scale: s), weight: .semibold))
                    .foregroundStyle(TPRCD.heroSub)
            }
        }
        .padding(.horizontal, TPRCD.pt(14, scale: s))
        .padding(.top, safeTop + TPRCD.pt(2, scale: s))
        .frame(width: width, alignment: .topLeading)
    }

    // MARK: Chat

    private func chatBody(scale s: CGFloat, safeBottom: CGFloat) -> some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    LazyVStack(alignment: .leading, spacing: TPRCD.pt(12, scale: s)) {
                        ForEach(messages) { message in
                            chatBubble(message, scale: s).id(message.id)
                        }
                        if isSending {
                            typingIndicator(scale: s)
                        }
                    }
                    .padding(.horizontal, TPRCD.pt(14, scale: s))
                    .padding(.vertical, TPRCD.pt(10, scale: s))
                }
                .onChange(of: messages.count) { _, _ in scrollToBottom(proxy: proxy) }
                .onChange(of: isSending) { _, _ in scrollToBottom(proxy: proxy) }
            }

            if canGenerateReport {
                generateReportBar(scale: s)
            }

            if !errorText.isEmpty {
                Text(errorText)
                    .font(.system(size: TPRCD.pt(11, scale: s), weight: .semibold))
                    .foregroundStyle(Color.red.opacity(0.85))
                    .padding(.horizontal, TPRCD.pt(14, scale: s))
                    .padding(.bottom, TPRCD.pt(4, scale: s))
            }

            inputBar(scale: s, safeBottom: safeBottom)
        }
        .padding(.top, TPRCD.pt(6, scale: s))
    }

    private func chatBubble(_ message: ExpeditionChatMessage, scale s: CGFloat) -> some View {
        HStack {
            if message.role == "user" { Spacer(minLength: TPRCD.pt(40, scale: s)) }
            Text(message.content)
                .font(.system(size: TPRCD.pt(14, scale: s), weight: .medium))
                .foregroundStyle(TPRCD.cardInk)
                .padding(.horizontal, TPRCD.pt(12, scale: s))
                .padding(.vertical, TPRCD.pt(10, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: TPRCD.pt(14, scale: s), style: .continuous)
                        .fill(message.role == "user" ? TPRCD.bubbleUser : TPRCD.bubbleAssistant)
                )
            if message.role != "user" { Spacer(minLength: TPRCD.pt(40, scale: s)) }
        }
    }

    private func typingIndicator(scale s: CGFloat) -> some View {
        HStack(spacing: TPRCD.pt(6, scale: s)) {
            ProgressView().scaleEffect(0.85)
            Text("澄清官在思考…")
                .font(.system(size: TPRCD.pt(12, scale: s), weight: .bold))
                .foregroundStyle(TPRCD.cardInk)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, TPRCD.pt(12, scale: s))
        .padding(.vertical, TPRCD.pt(10, scale: s))
        .background(RoundedRectangle(cornerRadius: TPRCD.pt(14, scale: s)).fill(Color.white.opacity(0.96)))
    }

    private func inputBar(scale s: CGFloat, safeBottom: CGFloat) -> some View {
        HStack(spacing: TPRCD.pt(8, scale: s)) {
            TextField("", text: $input, prompt: Text("说说你的真实想法…"), axis: .vertical)
                .font(.system(size: TPRCD.pt(14, scale: s), weight: .medium))
                .lineLimit(1 ... 4)
                .focused($inputFocused)

            Button { Task { await submitRCOMessage() } } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: TPRCD.pt(32, scale: s), weight: .bold))
                    .foregroundStyle(canSend ? TPRCD.primaryBlue : Color.gray.opacity(0.45))
            }
            .buttonStyle(.plain)
            .disabled(!canSend)
        }
        .padding(.horizontal, TPRCD.pt(14, scale: s))
        .padding(.top, TPRCD.pt(8, scale: s))
        .padding(.bottom, max(safeBottom, TPRCD.pt(10, scale: s)))
        .background(Color.white.opacity(0.08))
    }

    private func generateReportBar(scale s: CGFloat) -> some View {
        Button { Task { await generateReport() } } label: {
            HStack(spacing: TPRCD.pt(8, scale: s)) {
                Image(systemName: "sparkles")
                Text("生成深度澄清报告")
                    .font(.system(size: TPRCD.pt(15, scale: s), weight: .heavy))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: TPRCD.pt(44, scale: s))
            .background(
                RoundedRectangle(cornerRadius: TPRCD.pt(14, scale: s), style: .continuous)
                    .fill(LinearGradient(colors: [Color(red: 0.98, green: 0.78, blue: 0.18), TPRCD.proGoldDark], startPoint: .top, endPoint: .bottom))
            )
        }
        .buttonStyle(TPRCDPressStyle())
        .padding(.horizontal, TPRCD.pt(14, scale: s))
        .padding(.bottom, TPRCD.pt(6, scale: s))
    }

    private func generatingBody(scale s: CGFloat, safeBottom: CGFloat) -> some View {
        VStack(spacing: TPRCD.pt(16, scale: s)) {
            Spacer(minLength: 0)
            ProgressView().scaleEffect(1.2)
            Text("正在生成深度澄清报告…")
                .font(.system(size: TPRCD.pt(16, scale: s), weight: .heavy))
                .foregroundStyle(.white)
            Spacer(minLength: 0)
        }
        .padding(.bottom, max(safeBottom, TPRCD.pt(10, scale: s)))
    }

    // MARK: Report

    private func reportBody(record: ResultClarificationDeepRecord, scale s: CGFloat, safeBottom: CGFloat) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: TPRCD.pt(12, scale: s)) {
                reportSection(title: "表层目标", body: record.surfaceGoal, scale: s)
                reportSection(title: "深层动机", body: record.deepMotivation, scale: s)
                reportSection(title: "真正想实现的结果", body: record.trueResult, highlight: true, scale: s)

                if !record.judgmentBasis.isEmpty {
                    VStack(alignment: .leading, spacing: TPRCD.pt(8, scale: s)) {
                        Text("判断依据")
                            .font(.system(size: TPRCD.pt(13, scale: s), weight: .heavy))
                            .foregroundStyle(TPRCD.cardSub)
                        ForEach(Array(record.judgmentBasis.enumerated()), id: \.offset) { idx, item in
                            HStack(alignment: .top, spacing: TPRCD.pt(8, scale: s)) {
                                Text("\(idx + 1)")
                                    .font(.system(size: TPRCD.pt(11, scale: s), weight: .heavy))
                                    .foregroundStyle(.white)
                                    .frame(width: TPRCD.pt(20, scale: s), height: TPRCD.pt(20, scale: s))
                                    .background(Circle().fill(TPRCD.primaryBlue))
                                Text(item)
                                    .font(.system(size: TPRCD.pt(13, scale: s), weight: .medium))
                                    .foregroundStyle(TPRCD.cardInk)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .padding(TPRCD.pt(12, scale: s))
                    .background(reportCard(scale: s))
                }

                HStack {
                    Text("置信度")
                        .font(.system(size: TPRCD.pt(13, scale: s), weight: .heavy))
                        .foregroundStyle(TPRCD.cardSub)
                    Spacer(minLength: 0)
                    Text(record.confidence.isEmpty ? "中" : record.confidence)
                        .font(.system(size: TPRCD.pt(13, scale: s), weight: .heavy))
                        .foregroundStyle(TPRCD.proGoldDark)
                }
                .padding(TPRCD.pt(12, scale: s))
                .background(reportCard(scale: s))

                if record.confidence == "低" {
                    Text("当前信息不足，建议继续探索后再确认。")
                        .font(.system(size: TPRCD.pt(12, scale: s), weight: .semibold))
                        .foregroundStyle(TPRCD.cardSub)
                        .padding(TPRCD.pt(12, scale: s))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(reportCard(scale: s))
                }

                Text("这是否是你真正想实现的结果？")
                    .font(.system(size: TPRCD.pt(14, scale: s), weight: .heavy))
                    .foregroundStyle(TPRCD.cardInk)
                    .padding(.top, TPRCD.pt(4, scale: s))

                Button {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.9)
                    onConfirmResult(record)
                } label: {
                    Text("确认结果，进入路径页")
                        .font(.system(size: TPRCD.pt(17, scale: s), weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: TPRCD.pt(48, scale: s))
                        .background(
                            RoundedRectangle(cornerRadius: TPRCD.pt(16, scale: s), style: .continuous)
                                .fill(LinearGradient(colors: [Color(red: 0.30, green: 0.57, blue: 0.97), TPRCD.primaryBlue], startPoint: .top, endPoint: .bottom))
                        )
                }
                .buttonStyle(TPRCDPressStyle())

                Button { resetChat() } label: {
                    Text("重新分析")
                        .font(.system(size: TPRCD.pt(15, scale: s), weight: .semibold))
                        .foregroundStyle(TPRCD.cardSub)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, TPRCD.pt(14, scale: s))
            .padding(.top, TPRCD.pt(8, scale: s))
            .padding(.bottom, max(safeBottom, TPRCD.pt(10, scale: s)))
        }
    }

    private func reportSection(title: String, body: String, highlight: Bool = false, scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TPRCD.pt(6, scale: s)) {
            Text(title)
                .font(.system(size: TPRCD.pt(13, scale: s), weight: .heavy))
                .foregroundStyle(TPRCD.cardSub)
            Text(body.isEmpty ? "（待生成）" : body)
                .font(.system(size: TPRCD.pt(highlight ? 16 : 13, scale: s), weight: highlight ? .heavy : .medium))
                .foregroundStyle(highlight ? TPRCD.primaryBlue : TPRCD.cardInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(TPRCD.pt(12, scale: s))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(reportCard(scale: s, highlight: highlight))
    }

    private func reportCard(scale s: CGFloat, highlight: Bool = false) -> some View {
        RoundedRectangle(cornerRadius: TPRCD.pt(14, scale: s), style: .continuous)
            .fill(highlight ? Color(red: 0.93, green: 0.97, blue: 1.0) : Color.white.opacity(0.94))
            .overlay(
                RoundedRectangle(cornerRadius: TPRCD.pt(14, scale: s), style: .continuous)
                    .stroke(highlight ? TPRCD.primaryBlue.opacity(0.35) : Color.black.opacity(0.06), lineWidth: 1)
            )
    }

    // MARK: Actions

    private func ensureOpeningMessage() {
        guard messages.isEmpty else { return }
        messages = [
            ExpeditionChatMessage(
                role: "assistant",
                content: applicationIntent.deepResultOpeningMessage(initialWish: initialWish)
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
    private func submitRCOMessage() async {
        let line = trimmedInput
        guard !line.isEmpty, !isSending else { return }

        isSending = true
        errorText = ""
        input = ""
        inputFocused = false
        messages.append(ExpeditionChatMessage(role: "user", content: line))

        do {
            let turn = try await applicationIntent.clarifyResultTurn(
                territoryName: territoryName,
                initialWish: initialWish,
                history: messages,
                userMessage: line,
                source: "TerritoryPlanningResultClarificationDeepPage.interview"
            )
            canGenerateReport = turn.canGenerateReport
            messages.append(ExpeditionChatMessage(role: "assistant", content: turn.reply))
            if turn.canGenerateReport && userAnswerCount >= 1 {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            }
        } catch {
            errorText = applicationIntent.safeErrorMessage(for: error)
            inputFocused = true
        }

        isSending = false
    }

    @MainActor
    private func generateReport() async {
        phase = .generating
        do {
            var record = try await applicationIntent.generateResultClarificationReport(
                territoryName: territoryName,
                initialWish: initialWish,
                history: messages,
                source: "TerritoryPlanningResultClarificationDeepPage.report"
            )
            record.chatMessages = messages
            phase = .report(record)
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        } catch {
            phase = .chatting
            errorText = applicationIntent.safeErrorMessage(for: error)
        }
    }

    private func resetChat() {
        phase = .chatting
        messages = []
        input = ""
        errorText = ""
        canGenerateReport = false
        ensureOpeningMessage()
    }
}

#if DEBUG
#Preview("结果深度分析") {
    TerritoryPlanningResultClarificationDeepPage(
        territoryName: "财富事业",
        initialWish: "财富自由",
        onBack: {},
        onConfirmResult: { _ in }
    )
}
#endif
