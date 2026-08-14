//
//  TerritoryPlanningDeepDiagnosisPage.swift
//  mylifeos
//
//  Pro · AI 深度定向分析：聊天式战略顾问访谈 + 方向诊断报告。
//

import SwiftUI
import UIKit

// MARK: - Tokens

private enum TPDD {
    static let refW: CGFloat = 473
    static let pageBg = "0a34"
    static let mascot = "50d1"

    static let heroTitle = Color.white
    static let heroSub = Color.white.opacity(0.88)
    static let cardInk = Color(red: 0.12, green: 0.14, blue: 0.18)
    static let cardSub = Color(red: 0.45, green: 0.48, blue: 0.52)
    static let scoutGold = Color(red: 0.92, green: 0.68, blue: 0.18)
    static let scoutGoldDark = Color(red: 0.82, green: 0.52, blue: 0.08)
    static let primaryBlue = Color(red: 0.13, green: 0.45, blue: 0.92)
    static let islandGreen = Color(red: 0.48, green: 0.79, blue: 0.30)
    static let bubbleUser = Color(red: 0.88, green: 0.94, blue: 1.0)
    static let bubbleAssistant = Color.white.opacity(0.96)
    static let pageBgOffsetY: CGFloat = -20

    static func s(_ width: CGFloat) -> CGFloat { max(width / refW, 0.82) }
    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }
}

private struct TPDDPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.78), value: configuration.isPressed)
    }
}

private enum DiagnosisPhase: Equatable {
    case chatting
    case generating
    case report(DeepDiagnosisRecord)
}

// MARK: - Page

struct TerritoryPlanningDeepDiagnosisPage: View {
    @Environment(\.applicationIntent) private var applicationIntent
    let territoryName: String
    let vagueWish: String
    let onBack: () -> Void
    let onAdoptDirection: (DeepDiagnosisRecord) -> Void
    var onResultArchived: ((DeepDiagnosisRecord) -> Void)? = nil

    @State private var phase: DiagnosisPhase = .chatting
    @State private var messages: [ExpeditionChatMessage] = []
    @State private var input = ""
    @State private var isSending = false
    @State private var errorText = ""
    @State private var extractedInsights = ApplicationDeepDiagnosisInsights()
    @State private var canGenerateReport = false
    @State private var showVoiceSheet = false
    @StateObject private var speechRecognizer = ChatSpeechRecognizer()
    @FocusState private var inputFocused: Bool

    private var trimmedInput: String {
        input.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSend: Bool {
        !isSending && !trimmedInput.isEmpty
    }

    var body: some View {
        let w = UIScreen.main.bounds.width
        let s = TPDD.s(w)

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

    // MARK: - Chrome

    private func fullPageBackground(width: CGFloat, height: CGFloat, scale s: CGFloat) -> some View {
        let offsetY = TPDD.pt(TPDD.pageBgOffsetY, scale: s)
        return Group {
            if UIImage(named: TPDD.pageBg) != nil {
                Image(TPDD.pageBg)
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
        VStack(alignment: .leading, spacing: TPDD.pt(5, scale: s)) {
            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: TPDD.pt(16, scale: s), weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: TPDD.pt(36, scale: s), height: TPDD.pt(36, scale: s))
                        .background(Circle().fill(Color.black.opacity(0.28)))
                }
                .buttonStyle(.plain)
                Spacer(minLength: 0)
            }

            HStack(spacing: TPDD.pt(6, scale: s)) {
                Image(systemName: "binoculars.fill")
                    .font(.system(size: TPDD.pt(14, scale: s), weight: .bold))
                    .foregroundStyle(TPDD.scoutGold)
                Text("Pro")
                    .font(.system(size: TPDD.pt(10, scale: s), weight: .heavy))
                    .foregroundStyle(.white)
                    .padding(.horizontal, TPDD.pt(6, scale: s))
                    .padding(.vertical, TPDD.pt(2, scale: s))
                    .background(Capsule().fill(TPDD.scoutGoldDark))
            }

            Text("AI 深度定向分析")
                .font(.system(size: TPDD.pt(22, scale: s), weight: .heavy))
                .foregroundStyle(TPDD.heroTitle)

            if case .chatting = phase {
                Text("帮你找到最值得投入的方向。")
                    .font(.system(size: TPDD.pt(13, scale: s), weight: .semibold))
                    .foregroundStyle(TPDD.heroSub)
            }
        }
        .padding(.horizontal, TPDD.pt(14, scale: s))
        .padding(.top, safeTop + TPDD.pt(2, scale: s))
        .frame(width: width, alignment: .topLeading)
    }

    // MARK: - Chat

    private func chatBody(scale s: CGFloat, safeBottom: CGFloat) -> some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    LazyVStack(alignment: .leading, spacing: TPDD.pt(12, scale: s)) {
                        ForEach(messages) { message in
                            chatBubble(message, scale: s)
                                .id(message.id)
                        }
                        if isSending {
                            typingIndicator(scale: s)
                        }
                    }
                    .padding(.horizontal, TPDD.pt(14, scale: s))
                    .padding(.vertical, TPDD.pt(10, scale: s))
                }
                .onChange(of: messages.count) { _, _ in
                    scrollToBottom(proxy: proxy)
                }
                .onChange(of: isSending) { _, _ in
                    scrollToBottom(proxy: proxy)
                }
            }

            if canGenerateReport {
                generateReportBar(scale: s)
            }

            if !errorText.isEmpty {
                Text(errorText)
                    .font(.system(size: TPDD.pt(11, scale: s), weight: .semibold))
                    .foregroundStyle(Color.red.opacity(0.85))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, TPDD.pt(14, scale: s))
                    .padding(.bottom, TPDD.pt(4, scale: s))
            }

            inputBar(scale: s, safeBottom: safeBottom)
        }
        .padding(.top, TPDD.pt(6, scale: s))
    }

    private func chatBubble(_ message: ExpeditionChatMessage, scale s: CGFloat) -> some View {
        HStack(alignment: .top, spacing: TPDD.pt(8, scale: s)) {
            if message.role == "user" { Spacer(minLength: TPDD.pt(28, scale: s)) }

            if message.role != "user" {
                mascotAvatar(scale: s)
            }

            Text(message.content)
                .font(.system(size: TPDD.pt(14, scale: s), weight: .medium))
                .foregroundStyle(TPDD.cardInk)
                .padding(.horizontal, TPDD.pt(12, scale: s))
                .padding(.vertical, TPDD.pt(10, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: TPDD.pt(16, scale: s), style: .continuous)
                        .fill(message.role == "user" ? TPDD.bubbleUser : TPDD.bubbleAssistant)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: TPDD.pt(16, scale: s), style: .continuous)
                        .stroke(Color.black.opacity(message.role == "user" ? 0.04 : 0.06), lineWidth: 1)
                )

            if message.role != "user" { Spacer(minLength: TPDD.pt(28, scale: s)) }
        }
    }

    private func mascotAvatar(scale s: CGFloat) -> some View {
        Group {
            if UIImage(named: TPDD.mascot) != nil {
                Image(TPDD.mascot)
                    .resizable()
                    .scaledToFit()
            } else {
                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: TPDD.pt(28, scale: s)))
                    .foregroundStyle(TPDD.primaryBlue)
            }
        }
        .frame(width: TPDD.pt(34, scale: s), height: TPDD.pt(34, scale: s))
        .background(Circle().fill(Color.white.opacity(0.95)))
        .overlay(Circle().stroke(Color.black.opacity(0.06), lineWidth: 1))
    }

    private func typingIndicator(scale s: CGFloat) -> some View {
        HStack(alignment: .top, spacing: TPDD.pt(8, scale: s)) {
            mascotAvatar(scale: s)
            HStack(spacing: TPDD.pt(6, scale: s)) {
                ProgressView()
                    .scaleEffect(0.85)
                Text("方向分析师正在分析…")
                    .font(.system(size: TPDD.pt(12, scale: s), weight: .semibold))
                    .foregroundStyle(TPDD.cardSub)
            }
            .padding(.horizontal, TPDD.pt(12, scale: s))
            .padding(.vertical, TPDD.pt(10, scale: s))
            .background(
                RoundedRectangle(cornerRadius: TPDD.pt(16, scale: s), style: .continuous)
                    .fill(TPDD.bubbleAssistant)
            )
            Spacer(minLength: 0)
        }
    }

    private func inputBar(scale s: CGFloat, safeBottom: CGFloat) -> some View {
        HStack(alignment: .bottom, spacing: TPDD.pt(8, scale: s)) {
            Button {
                showVoiceSheet = true
            } label: {
                Image(systemName: "mic.fill")
                    .font(.system(size: TPDD.pt(16, scale: s), weight: .bold))
                    .foregroundStyle(TPDD.primaryBlue)
                    .frame(width: TPDD.pt(40, scale: s), height: TPDD.pt(40, scale: s))
                    .background(Circle().fill(Color.white.opacity(0.94)))
            }
            .buttonStyle(.plain)
            .disabled(isSending)

            TextField(
                "",
                text: $input,
                prompt: Text("和我聊聊你的困惑…")
                    .foregroundStyle(TPDD.cardSub.opacity(0.65)),
                axis: .vertical
            )
            .font(.system(size: TPDD.pt(14, scale: s), weight: .medium))
            .foregroundStyle(TPDD.cardInk)
            .tint(TPDD.primaryBlue)
            .lineLimit(1 ... 5)
            .padding(.horizontal, TPDD.pt(12, scale: s))
            .padding(.vertical, TPDD.pt(10, scale: s))
            .background(
                RoundedRectangle(cornerRadius: TPDD.pt(14, scale: s), style: .continuous)
                    .fill(Color.white.opacity(0.94))
            )
            .overlay(
                RoundedRectangle(cornerRadius: TPDD.pt(14, scale: s), style: .continuous)
                    .stroke(inputFocused ? TPDD.primaryBlue.opacity(0.4) : Color.black.opacity(0.06), lineWidth: 1)
            )
            .focused($inputFocused)

            Button {
                Task { await sendMessage() }
            } label: {
                Image(systemName: "paperplane.fill")
                    .font(.system(size: TPDD.pt(15, scale: s), weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: TPDD.pt(42, scale: s), height: TPDD.pt(42, scale: s))
                    .background(Circle().fill(canSend ? TPDD.islandGreen : Color.gray.opacity(0.45)))
            }
            .buttonStyle(TPDDPressStyle())
            .disabled(!canSend)
        }
        .padding(.horizontal, TPDD.pt(14, scale: s))
        .padding(.top, TPDD.pt(8, scale: s))
        .padding(.bottom, max(safeBottom, TPDD.pt(10, scale: s)))
        .background(
            Color.white.opacity(0.88)
                .background(.ultraThinMaterial)
        )
    }

    private func generateReportBar(scale s: CGFloat) -> some View {
        Button {
            Task { await generateReport() }
        } label: {
            HStack(spacing: TPDD.pt(8, scale: s)) {
                Image(systemName: "sparkles")
                    .font(.system(size: TPDD.pt(14, scale: s), weight: .bold))
                Text("生成方向分析报告")
                    .font(.system(size: TPDD.pt(15, scale: s), weight: .heavy))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: TPDD.pt(44, scale: s))
            .background(
                RoundedRectangle(cornerRadius: TPDD.pt(14, scale: s), style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [TPDD.scoutGold, TPDD.scoutGoldDark],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
        }
        .buttonStyle(TPDDPressStyle())
        .disabled(isSending)
        .padding(.horizontal, TPDD.pt(14, scale: s))
        .padding(.bottom, TPDD.pt(6, scale: s))
    }

    // MARK: - Generating

    private func generatingBody(scale s: CGFloat, safeBottom: CGFloat) -> some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            VStack(spacing: TPDD.pt(16, scale: s)) {
                ProgressView()
                    .scaleEffect(1.2)
                Text("AI 正在整理你的方向分析…")
                    .font(.system(size: TPDD.pt(16, scale: s), weight: .heavy))
                    .foregroundStyle(TPDD.cardInk)
                Text("综合渴望、现实、资源与风险，生成专属报告")
                    .font(.system(size: TPDD.pt(13, scale: s), weight: .medium))
                    .foregroundStyle(TPDD.cardSub)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, TPDD.pt(20, scale: s))
            .padding(.vertical, TPDD.pt(32, scale: s))
            .frame(maxWidth: .infinity)
            .background {
                InsightPanelChrome.mainCardBackground(cornerRadius: TPDD.pt(18, scale: s), scale: s)
            }
            .padding(.horizontal, TPDD.pt(14, scale: s))
            .padding(.bottom, max(safeBottom, TPDD.pt(10, scale: s)))
        }
    }

    // MARK: - Report

    private func reportBody(record: DeepDiagnosisRecord, scale s: CGFloat, safeBottom: CGFloat) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: TPDD.pt(12, scale: s)) {
                reportSection(title: "用户核心渴望", body: record.coreDesire, icon: "heart.fill", scale: s)
                reportSection(title: "当前现实画像", body: record.currentSituation, icon: "person.fill.viewfinder", scale: s)

                if !record.advantages.isEmpty {
                    reportListSection(title: "优势资源", items: record.advantages, icon: "star.fill", scale: s)
                }

                if !record.riskPoints.isEmpty {
                    reportListSection(title: "风险点", items: record.riskPoints, icon: "exclamationmark.triangle.fill", scale: s)
                }

                reportSection(title: "最推荐方向", body: record.recommendedDirection, icon: "flag.fill", highlight: true, scale: s)

                if !record.recommendedReasons.isEmpty {
                    VStack(alignment: .leading, spacing: TPDD.pt(8, scale: s)) {
                        reportSectionHeader(title: "推荐原因", icon: "lightbulb.fill", scale: s)
                        ForEach(Array(record.recommendedReasons.enumerated()), id: \.offset) { idx, reason in
                            HStack(alignment: .top, spacing: TPDD.pt(8, scale: s)) {
                                Text("\(idx + 1)")
                                    .font(.system(size: TPDD.pt(11, scale: s), weight: .heavy))
                                    .foregroundStyle(.white)
                                    .frame(width: TPDD.pt(20, scale: s), height: TPDD.pt(20, scale: s))
                                    .background(Circle().fill(TPDD.primaryBlue))
                                Text(reason)
                                    .font(.system(size: TPDD.pt(13, scale: s), weight: .medium))
                                    .foregroundStyle(TPDD.cardInk)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .padding(.horizontal, TPDD.pt(12, scale: s))
                    .padding(.vertical, TPDD.pt(12, scale: s))
                    .background(reportCardBackground(scale: s))
                }

                reportSection(title: "不建议优先投入方向", body: record.notRecommendedDirections, icon: "hand.raised.fill", scale: s)
                reportSection(title: "90天试验目标", body: record.ninetyDayGoal, icon: "calendar", scale: s)
                reportSection(title: "今日第一旗", body: record.firstFlag, icon: "flag.checkered", scale: s)

                reportFooter(record: record, scale: s)
            }
            .padding(.horizontal, TPDD.pt(14, scale: s))
            .padding(.top, TPDD.pt(8, scale: s))
            .padding(.bottom, max(safeBottom, TPDD.pt(10, scale: s)))
        }
    }

    private func reportSection(
        title: String,
        body: String,
        icon: String,
        highlight: Bool = false,
        scale s: CGFloat
    ) -> some View {
        VStack(alignment: .leading, spacing: TPDD.pt(6, scale: s)) {
            reportSectionHeader(title: title, icon: icon, scale: s)
            Text(body)
                .font(.system(size: TPDD.pt(highlight ? 16 : 13, scale: s), weight: highlight ? .heavy : .medium))
                .foregroundStyle(highlight ? TPDD.primaryBlue : TPDD.cardInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, TPDD.pt(12, scale: s))
        .padding(.vertical, TPDD.pt(12, scale: s))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(reportCardBackground(scale: s, highlight: highlight))
    }

    private func reportListSection(title: String, items: [String], icon: String, scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TPDD.pt(8, scale: s)) {
            reportSectionHeader(title: title, icon: icon, scale: s)
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                HStack(alignment: .top, spacing: TPDD.pt(8, scale: s)) {
                    Circle()
                        .fill(TPDD.scoutGold)
                        .frame(width: TPDD.pt(6, scale: s), height: TPDD.pt(6, scale: s))
                        .padding(.top, TPDD.pt(6, scale: s))
                    Text(item)
                        .font(.system(size: TPDD.pt(13, scale: s), weight: .medium))
                        .foregroundStyle(TPDD.cardInk)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(.horizontal, TPDD.pt(12, scale: s))
        .padding(.vertical, TPDD.pt(12, scale: s))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(reportCardBackground(scale: s))
    }

    private func reportSectionHeader(title: String, icon: String, scale s: CGFloat) -> some View {
        HStack(spacing: TPDD.pt(6, scale: s)) {
            Image(systemName: icon)
                .font(.system(size: TPDD.pt(12, scale: s), weight: .bold))
                .foregroundStyle(TPDD.scoutGoldDark)
            Text(title)
                .font(.system(size: TPDD.pt(13, scale: s), weight: .heavy))
                .foregroundStyle(TPDD.cardSub)
        }
    }

    private func reportCardBackground(scale s: CGFloat, highlight: Bool = false) -> some View {
        RoundedRectangle(cornerRadius: TPDD.pt(14, scale: s), style: .continuous)
            .fill(highlight ? Color(red: 0.93, green: 0.97, blue: 1.0) : Color.white.opacity(0.94))
            .overlay(
                RoundedRectangle(cornerRadius: TPDD.pt(14, scale: s), style: .continuous)
                    .stroke(highlight ? TPDD.primaryBlue.opacity(0.35) : Color.black.opacity(0.06), lineWidth: 1)
            )
    }

    private func reportFooter(record: DeepDiagnosisRecord, scale s: CGFloat) -> some View {
        VStack(spacing: TPDD.pt(10, scale: s)) {
            Button {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.9)
                onAdoptDirection(record)
            } label: {
                HStack(spacing: TPDD.pt(8, scale: s)) {
                    Image(systemName: "map.fill")
                        .font(.system(size: TPDD.pt(16, scale: s), weight: .bold))
                    Text("采用这个方向，生成蓝图")
                        .font(.system(size: TPDD.pt(17, scale: s), weight: .heavy))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: TPDD.pt(48, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: TPDD.pt(16, scale: s), style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.30, green: 0.57, blue: 0.97), TPDD.primaryBlue],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                )
            }
            .buttonStyle(TPDDPressStyle())

            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                resetChat()
            } label: {
                Text("重新分析")
                    .font(.system(size: TPDD.pt(15, scale: s), weight: .semibold))
                    .foregroundStyle(TPDD.cardSub)
                    .frame(maxWidth: .infinity)
                    .frame(height: TPDD.pt(42, scale: s))
            }
            .buttonStyle(.plain)
        }
        .padding(.top, TPDD.pt(4, scale: s))
    }

    // MARK: - Actions

    private func ensureOpeningMessage() {
        guard messages.isEmpty else { return }
        messages = [
            ExpeditionChatMessage(
                role: "assistant",
                content: applicationIntent.deepDiagnosisOpeningMessage(vagueWish: vagueWish)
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
            let turn = try await applicationIntent.deepDiagnosisTurn(
                territoryName: territoryName,
                vagueWish: vagueWish,
                history: messages,
                userMessage: line,
                priorInsights: extractedInsights,
                source: "TerritoryPlanningDeepDiagnosisPage.interview"
            )
            messages.append(ExpeditionChatMessage(role: "assistant", content: turn.reply))
            extractedInsights = turn.extractedInsights
            canGenerateReport = turn.canGenerateReport
        } catch {
            errorText = applicationIntent.safeErrorMessage(for: error)
            input = line
            inputFocused = true
        }

        isSending = false
    }

    @MainActor
    private func generateReport() async {
        isSending = true
        errorText = ""
        phase = .generating

        do {
            let record = try await applicationIntent.generateDeepDiagnosisReport(
                territoryName: territoryName,
                vagueWish: vagueWish,
                history: messages,
                insights: extractedInsights,
                source: "TerritoryPlanningDeepDiagnosisPage.report"
            )
            withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                phase = .report(record)
            }
            onResultArchived?(record)
        } catch {
            let fallback = applicationIntent.localDeepDiagnosisFallback(
                territoryName: territoryName,
                vagueWish: vagueWish,
                history: messages,
                insights: extractedInsights
            )
            withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                phase = .report(fallback)
            }
            onResultArchived?(fallback)
            errorText = (error as? LocalizedError)?.errorDescription ?? "网络不稳，已用本地分析结果"
        }

        isSending = false
    }

    private func resetChat() {
        messages = []
        input = ""
        errorText = ""
        extractedInsights = ApplicationDeepDiagnosisInsights()
        canGenerateReport = false
        phase = .chatting
        ensureOpeningMessage()
    }
}

#if DEBUG
#Preview("深度定向分析") {
    TerritoryPlanningDeepDiagnosisPage(
        territoryName: "财富事业",
        vagueWish: "财富自由",
        onBack: {},
        onAdoptDirection: { _ in }
    )
}
#endif
