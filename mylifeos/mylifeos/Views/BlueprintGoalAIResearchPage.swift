//
//  BlueprintGoalAIResearchPage.swift
//  mylifeos
//
//  蓝图 · 创建目标 · AI 调研页（四个开放式输入框）
//

import SwiftUI
import UIKit

private typealias IOT = InsightPanelChrome.OverlayTypography

private enum BGAR {
    static let refW: CGFloat = 473
    static func s(_ width: CGFloat) -> CGFloat { max(width / refW, 0.82) }
    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }
    static func font(_ size: CGFloat, scale: CGFloat, weight: Font.Weight = .regular) -> Font {
        IOT.font(size, scale: scale, weight: weight)
    }

    static let pageBg = "0c9f"
    static let ink = Color(red: 0.10, green: 0.12, blue: 0.16)
    static let inkSoft = Color(red: 0.42, green: 0.46, blue: 0.52)
    static let muted = Color(red: 0.58, green: 0.62, blue: 0.66)
    static let accent = Color(red: 0.17, green: 0.45, blue: 0.78)
    static let accentDeep = Color(red: 0.13, green: 0.38, blue: 0.72)
    static let cardFill = Color.white
    static let panelFill = Color(red: 0.98, green: 0.98, blue: 0.96)
    static let speechFill = Color(red: 0.88, green: 0.95, blue: 1.0)

    static func haptic() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.9)
    }
}

private struct BGARPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.76), value: configuration.isPressed)
    }
}

struct BlueprintGoalAIResearchPage: View {
    @Environment(\.applicationIntent) private var applicationIntent
    let scale: CGFloat
    @Binding var form: BlueprintGoalResearchFormData
    let onBack: () -> Void
    var onSubmit: (() -> Void)? = nil

    @State private var draft = BlueprintGoalResearchFormData.empty
    @FocusState private var focusedField: Field?
    @State private var isGenerating = false
    @State private var generateError: String?

    private enum Field: Hashable {
        case goalText, currentStep, biggestObstacle, dailyTimeInvestment
    }

    private let fieldLimit = 200

    var body: some View {
        let s = scale

        GeometryReader { geo in
            let topInset = AppSafeAreaInset.keyWindowTop()
            let bottomInset = AppSafeAreaInset.keyWindowBottom()

            ZStack(alignment: .bottom) {
                InsightPanelChrome.FullPageBackground(assetName: BGAR.pageBg)
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    navigationChrome(scale: s, topInset: topInset)
                        .padding(.horizontal, BGAR.pt(14, scale: s))
                        .padding(.top, topInset + BGAR.pt(4, scale: s))
                        .zIndex(10)

                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(alignment: .leading, spacing: BGAR.pt(14, scale: s)) {
                            headerSection(scale: s)
                            inputCard(
                                scale: s,
                                index: 1,
                                prompt: "你想实现什么目标？",
                                placeholder: "例如：三个月内能流利进行日常英语对话",
                                text: $draft.goalText,
                                field: .goalText
                            )
                            inputCard(
                                scale: s,
                                index: 2,
                                prompt: "你现在做到哪一步了？",
                                placeholder: "例如：能读简单文章，但口语还说不出口",
                                text: $draft.currentStep,
                                field: .currentStep
                            )
                            inputCard(
                                scale: s,
                                index: 3,
                                prompt: "你最大的障碍是什么？",
                                placeholder: "例如：缺少练习对象，一开口就紧张",
                                text: $draft.biggestObstacle,
                                field: .biggestObstacle
                            )
                            inputCard(
                                scale: s,
                                index: 4,
                                prompt: "你每天能投入多久？",
                                placeholder: "例如：工作日 30 分钟，周末 1 小时",
                                text: $draft.dailyTimeInvestment,
                                field: .dailyTimeInvestment
                            )

                            if isGenerating {
                                HStack(spacing: BGAR.pt(8, scale: s)) {
                                    ProgressView()
                                    Text("ChatGPT 正在生成调研报告…")
                                        .font(BGAR.font(IOT.bodySecondary, scale: s, weight: .semibold))
                                        .foregroundStyle(BGAR.inkSoft)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(BGAR.pt(12, scale: s))
                                .background(
                                    RoundedRectangle(cornerRadius: BGAR.pt(14, scale: s), style: .continuous)
                                        .fill(BGAR.panelFill)
                                )
                            }

                            if let report = displayedReport {
                                researchReportCard(scale: s, report: report)
                            }

                            if let generateError {
                                Text(generateError)
                                    .font(BGAR.font(IOT.caption, scale: s, weight: .semibold))
                                    .foregroundStyle(Color.red.opacity(0.85))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .padding(.horizontal, BGAR.pt(14, scale: s))
                        .padding(.top, BGAR.pt(8, scale: s))
                        .padding(.bottom, BGAR.pt(88, scale: s) + bottomInset)
                    }
                    .scrollDismissesKeyboard(.interactively)
                }

                submitBar(scale: s, bottomInset: bottomInset)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .onAppear {
            draft = form
        }
    }

    private var displayedReport: String? {
        let trimmed = draft.researchReport.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private func researchReportCard(scale s: CGFloat, report: String) -> some View {
        VStack(alignment: .leading, spacing: BGAR.pt(8, scale: s)) {
            Text("调研报告")
                .font(BGAR.font(IOT.sectionTitle, scale: s, weight: .heavy))
                .foregroundStyle(BGAR.ink)
            Text(report)
                .font(BGAR.font(IOT.bodySecondary, scale: s, weight: .semibold))
                .foregroundStyle(BGAR.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(BGAR.pt(12, scale: s))
        .background(
            RoundedRectangle(cornerRadius: BGAR.pt(18, scale: s), style: .continuous)
                .fill(BGAR.panelFill)
                .shadow(color: .black.opacity(0.05), radius: BGAR.pt(6, scale: s), y: BGAR.pt(2, scale: s))
        )
    }

    private func clampField(_ text: inout String) {
        if text.count > fieldLimit {
            text = String(text.prefix(fieldLimit))
        }
    }

    private func navigationChrome(scale s: CGFloat, topInset: CGFloat) -> some View {
        HStack {
            Button {
                BGAR.haptic()
                onBack()
            } label: {
                Image(systemName: "chevron.left")
                    .font(BGAR.font(IOT.navIcon, scale: s, weight: .bold))
                    .foregroundStyle(BGAR.ink)
                    .frame(width: BGAR.pt(40, scale: s), height: BGAR.pt(40, scale: s))
                    .background(Circle().fill(Color.white.opacity(0.96)))
                    .shadow(color: .black.opacity(0.10), radius: BGAR.pt(4, scale: s), y: BGAR.pt(2, scale: s))
            }
            .buttonStyle(BGARPressStyle())
            Spacer(minLength: 0)
        }
    }

    private func headerSection(scale s: CGFloat) -> some View {
        HStack(alignment: .top, spacing: BGAR.pt(8, scale: s)) {
            VStack(alignment: .leading, spacing: BGAR.pt(4, scale: s)) {
                Text("AI 调研")
                    .font(BGAR.font(26, scale: s, weight: .heavy))
                    .foregroundStyle(BGAR.ink)
                Text("先告诉我你的目标与现状，我来帮你规划蓝图路线～")
                    .font(BGAR.font(IOT.bodySecondary, scale: s, weight: .semibold))
                    .foregroundStyle(BGAR.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text("越具体，规划越准！🎯")
                .font(BGAR.font(10, scale: s, weight: .heavy))
                .foregroundStyle(BGAR.ink)
                .multilineTextAlignment(.trailing)
                .lineLimit(3)
                .padding(.horizontal, BGAR.pt(10, scale: s))
                .padding(.vertical, BGAR.pt(7, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: BGAR.pt(12, scale: s), style: .continuous)
                        .fill(BGAR.speechFill)
                        .shadow(color: .black.opacity(0.06), radius: BGAR.pt(4, scale: s), y: BGAR.pt(2, scale: s))
                )
                .frame(maxWidth: BGAR.pt(120, scale: s), alignment: .trailing)
        }
    }

    private func inputCard(
        scale s: CGFloat,
        index: Int,
        prompt: String,
        placeholder: String,
        text: Binding<String>,
        field: Field
    ) -> some View {
        VStack(alignment: .leading, spacing: BGAR.pt(8, scale: s)) {
            HStack(spacing: BGAR.pt(6, scale: s)) {
                Text("\(index)")
                    .font(BGAR.font(12, scale: s, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(width: BGAR.pt(22, scale: s), height: BGAR.pt(22, scale: s))
                    .background(Circle().fill(BGAR.accent))
                Text(prompt)
                    .font(BGAR.font(IOT.body, scale: s, weight: .heavy))
                    .foregroundStyle(BGAR.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }

            TextField(
                "",
                text: text,
                prompt: Text(placeholder).foregroundStyle(BGAR.muted.opacity(0.85)),
                axis: .vertical
            )
            .focused($focusedField, equals: field)
            .font(BGAR.font(IOT.body, scale: s, weight: .semibold))
            .foregroundStyle(BGAR.ink)
            .lineLimit(2...5)
            .keyboardType(.default)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled(false)
            .textContentType(.none)
            .onChange(of: text.wrappedValue) { _, newValue in
                var trimmed = newValue
                clampField(&trimmed)
                if trimmed != newValue {
                    text.wrappedValue = trimmed
                }
            }
            .padding(BGAR.pt(12, scale: s))
            .background(
                RoundedRectangle(cornerRadius: BGAR.pt(14, scale: s), style: .continuous)
                    .fill(BGAR.cardFill)
                    .overlay(
                        RoundedRectangle(cornerRadius: BGAR.pt(14, scale: s), style: .continuous)
                            .stroke(BGAR.accent.opacity(0.22), lineWidth: 1.2)
                    )
            )

            Text("\(text.wrappedValue.count)/\(fieldLimit)")
                .font(BGAR.font(IOT.micro, scale: s))
                .foregroundStyle(BGAR.muted)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(BGAR.pt(12, scale: s))
        .background(
            RoundedRectangle(cornerRadius: BGAR.pt(18, scale: s), style: .continuous)
                .fill(BGAR.panelFill)
                .shadow(color: .black.opacity(0.05), radius: BGAR.pt(6, scale: s), y: BGAR.pt(2, scale: s))
        )
    }

    private func submitBar(scale s: CGFloat, bottomInset: CGFloat) -> some View {
        let ready = !draft.goalText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isGenerating
        return Button {
            guard ready else { return }
            BGAR.haptic()
            Task { await submitResearch() }
        } label: {
            Text(isGenerating ? "生成中…" : "生成调研报告")
                .font(BGAR.font(IOT.body, scale: s, weight: .heavy))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, BGAR.pt(14, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: BGAR.pt(16, scale: s), style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: ready
                                    ? [Color(red: 0.30, green: 0.57, blue: 0.97), BGAR.accentDeep]
                                    : [Color.gray.opacity(0.45), Color.gray.opacity(0.38)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                )
                .shadow(color: BGAR.accent.opacity(ready ? 0.28 : 0), radius: BGAR.pt(8, scale: s), y: BGAR.pt(3, scale: s))
        }
        .disabled(!ready)
        .buttonStyle(BGARPressStyle())
        .padding(.horizontal, BGAR.pt(14, scale: s))
        .padding(.bottom, bottomInset + BGAR.pt(10, scale: s))
    }

    private func submitResearch() async {
        isGenerating = true
        generateError = nil
        defer { isGenerating = false }
        do {
            let report = try await applicationIntent.generateBlueprintResearchReport(
                form: draft,
                source: "BlueprintGoalAIResearchPage"
            )
            draft.researchReport = report
            form = draft
            onSubmit?()
        } catch {
            generateError = applicationIntent.safeErrorMessage(for: error)
        }
    }
}

#Preview {
    struct Wrap: View {
        @State private var form = BlueprintGoalResearchFormData.empty
        var body: some View {
            BlueprintGoalAIResearchPage(
                scale: BGAR.s(473),
                form: $form,
                onBack: {}
            )
        }
    }
    return Wrap()
}
