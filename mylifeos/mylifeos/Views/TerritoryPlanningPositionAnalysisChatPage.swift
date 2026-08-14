//
//  TerritoryPlanningPositionAnalysisChatPage.swift
//  mylifeos
//
//  定位当前位置 · AI 分析聊天（不确定时进入）
//

import SwiftUI

private enum TPPAC {
    static let ink = Color(red: 0.10, green: 0.18, blue: 0.32)
    static let subInk = Color(red: 0.42, green: 0.50, blue: 0.62)
    static let blue = Color(red: 0.13, green: 0.45, blue: 0.92)
    static let green = Color(red: 0.18, green: 0.72, blue: 0.42)
    static let bubbleUser = Color(red: 0.88, green: 0.94, blue: 1.0)
    static let bubbleAssistant = Color(red: 0.96, green: 0.97, blue: 0.99)
}

struct TerritoryPlanningPositionAnalysisChatPage: View {
    @Environment(\.applicationIntent) private var applicationIntent
    let territoryName: String
    let specificGoal: String
    let endpoint: String
    let stages: [TerritoryPlanningPersonalizedStage]
    @Binding var messages: [ExpeditionChatMessage]
    let onBack: () -> Void
    let onConfirmStage: (Int, String, String, String) -> Void

    @State private var input = ""
    @State private var isSending = false
    @State private var errorText = ""
    @State private var recommendedStageId: Int?
    @State private var recommendedStageTitle = ""
    @State private var recommendedEvidencePhase = ""
    @State private var recommendedEvidenceNote = ""
    @FocusState private var inputFocused: Bool

    private var trimmedInput: String {
        input.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSend: Bool {
        !isSending && !trimmedInput.isEmpty
    }

    private var confirmButtonTitle: String {
        if !recommendedEvidencePhase.isEmpty {
            let note = recommendedEvidenceNote.trimmingCharacters(in: .whitespacesAndNewlines)
            let label = note.isEmpty ? recommendedEvidencePhase : "\(recommendedEvidencePhase)，\(note)"
            return "确认：\(label)"
        }
        if let id = recommendedStageId, !recommendedStageTitle.isEmpty {
            return "确认路线阶段\(id) · \(recommendedStageTitle)"
        }
        return "确认当前位置"
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.36)
                .ignoresSafeArea()
                .onTapGesture {
                    if !isSending { onBack() }
                }

            VStack(spacing: 0) {
                header
                messageList
                if !errorText.isEmpty {
                    Text(errorText)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color(red: 0.78, green: 0.20, blue: 0.20))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 6)
                }
                inputBar
                confirmBar
            }
            .frame(maxWidth: 420, maxHeight: min(UIScreen.main.bounds.height * 0.82, 640))
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color.white)
                    .shadow(color: Color.black.opacity(0.18), radius: 28, y: 12)
            )
            .padding(.horizontal, 18)
        }
        .onAppear { ensureOpeningMessage() }
    }

    private var header: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(TPPAC.blue.opacity(0.12))
                    .frame(width: 38, height: 38)
                Image(systemName: "map.fill")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(TPPAC.blue)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("根据证据判断位置")
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundStyle(TPPAC.ink)
                Text("路径：\(specificGoal.trimmingCharacters(in: .whitespacesAndNewlines).ifEmpty("未选择"))")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(TPPAC.subInk)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)

            Button(action: onBack) {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(TPPAC.subInk)
                    .frame(width: 30, height: 30)
                    .background(Circle().fill(Color.black.opacity(0.05)))
            }
            .buttonStyle(.plain)
            .disabled(isSending)
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 10)
    }

    private var messageList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    ForEach(messages) { message in
                        messageBubble(message)
                            .id(message.id)
                    }
                    if isSending {
                        HStack(spacing: 8) {
                            ProgressView()
                                .scaleEffect(0.85)
                            Text("AI 正在分析…")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(TPPAC.subInk)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
            }
            .onChange(of: messages.count) { _, _ in
                if let last = messages.last {
                    withAnimation(.easeOut(duration: 0.2)) {
                        proxy.scrollTo(last.id, anchor: .bottom)
                    }
                }
            }
        }
    }

    private func messageBubble(_ message: ExpeditionChatMessage) -> some View {
        HStack {
            if message.role == "user" { Spacer(minLength: 36) }
            Text(message.content)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(TPPAC.ink)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(message.role == "user" ? TPPAC.bubbleUser : TPPAC.bubbleAssistant)
                )
            if message.role != "user" { Spacer(minLength: 36) }
        }
    }

    private var inputBar: some View {
        HStack(alignment: .bottom, spacing: 8) {
            TextField(
                "",
                text: $input,
                prompt: Text("说说你已经完成了什么证据…")
                    .foregroundStyle(TPPAC.subInk.opacity(0.65)),
                axis: .vertical
            )
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(TPPAC.ink)
                .tint(TPPAC.blue)
                .lineLimit(1 ... 4)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color(red: 0.96, green: 0.98, blue: 1.0))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(inputFocused ? TPPAC.blue.opacity(0.45) : Color.black.opacity(0.06), lineWidth: 1)
                )
                .focused($inputFocused)

            Button {
                Task { await sendMessage() }
            } label: {
                Image(systemName: "paperplane.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(canSend ? TPPAC.blue : Color.gray.opacity(0.45)))
            }
            .buttonStyle(.plain)
            .disabled(!canSend)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.white)
    }

    private var confirmBar: some View {
        VStack(spacing: 8) {
            Divider()
            Button {
                guard let stageId = recommendedStageId else { return }
                let stage = stages.first(where: { $0.id == stageId })
                let summary: String
                if let stage {
                    summary = "\(stage.cardTitle) · \(stage.subtitle)"
                } else {
                    summary = "阶段\(stageId) · \(recommendedStageTitle)"
                }
                UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.9)
                onConfirmStage(
                    stageId,
                    summary,
                    recommendedEvidencePhase,
                    recommendedEvidenceNote
                )
            } label: {
                Text(confirmButtonTitle)
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(recommendedStageId != nil ? TPPAC.blue : Color.gray.opacity(0.42))
                    )
            }
            .buttonStyle(.plain)
            .disabled(recommendedStageId == nil || isSending)

            if recommendedStageId == nil {
                Text("补充已完成证据后，这里会出现确认按钮")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(TPPAC.subInk)
            }
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 14)
        .background(Color.white)
    }

    private func ensureOpeningMessage() {
        guard messages.isEmpty else { return }
        messages = [
            ExpeditionChatMessage(
                role: "assistant",
                content: applicationIntent.positionAnalysisOpeningMessage(
                    specificGoal: specificGoal,
                    endpoint: endpoint,
                    stages: stages
                )
            )
        ]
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
            let turn = try await applicationIntent.analyzePositionTurn(
                territoryName: territoryName,
                specificGoal: specificGoal,
                endpoint: endpoint,
                stages: stages,
                history: messages,
                userMessage: line,
                source: "TerritoryPlanningPositionAnalysisChatPage"
            )
            messages.append(ExpeditionChatMessage(role: "assistant", content: turn.reply))
            if turn.canConfirm, let stageId = turn.recommendedStageId {
                recommendedStageId = stageId
                recommendedStageTitle = turn.recommendedStageTitle ?? "阶段\(stageId)"
                recommendedEvidencePhase = turn.evidencePhase ?? ""
                recommendedEvidenceNote = turn.evidencePhaseNote ?? ""
            }
        } catch {
            errorText = applicationIntent.safeErrorMessage(for: error)
            input = line
            inputFocused = true
        }

        isSending = false
    }
}

#if DEBUG
#Preview("证据判断聊天") {
    TerritoryPlanningPositionAnalysisChatPage(
        territoryName: "事业",
        specificGoal: "完成 RMP 最小闭环",
        endpoint: "10位真实用户完成一次完整体验并给出反馈",
        stages: TerritoryPlanningPathPersonalizer.stages(
            territoryName: "财富事业",
            endpoint: "App被收购或融资，套现500万以上"
        ),
        messages: .constant([]),
        onBack: {},
        onConfirmStage: { _, _, _, _ in }
    )
}
#endif

private extension String {
    func ifEmpty(_ fallback: String) -> String {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? fallback : trimmed
    }
}
