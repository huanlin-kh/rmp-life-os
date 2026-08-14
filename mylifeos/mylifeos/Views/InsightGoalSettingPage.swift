//
//  InsightGoalSettingPage.swift
//  mylifeos
//
//  我有目标想做 · 目标输入页 — 设计稿 473pt 基准一比一（底图 0c9f）
//

import SwiftUI
import UIKit

// MARK: - Shared form model

struct GoalSettingFormData: Equatable {
    /// 1. 想实现什么目标
    var goalText: String
    /// 2. 为什么重要
    var whyWantToComplete: String
    /// 3. 当前做到哪一步（选择或输入）
    var currentLevel: String
    /// 4. 每天能投入多久
    var availableTime: String
    /// 5. 最大障碍
    var biggestObstacle: String
    /// 6. 期望完成标准
    var expectedGoalText: String
    /// 7. 行动偏好诊断 · 遇到任务最容易卡在哪里
    var taskStuckPoint: String
    /// 7. 行动偏好诊断 · 哪种方式最容易行动
    var actionTriggerStyle: String
    /// 7. 行动偏好诊断 · 是否曾成功坚持（「有」/「没有」）
    var hasPersistenceSuccess: String
    /// ChatGPT 调研摘要（生成计划前写入）
    var researchReport: String

    static let empty = GoalSettingFormData(
        goalText: "",
        whyWantToComplete: "",
        currentLevel: "",
        availableTime: "",
        biggestObstacle: "",
        expectedGoalText: "",
        taskStuckPoint: "",
        actionTriggerStyle: "",
        hasPersistenceSuccess: "",
        researchReport: ""
    )

    static let defaultSample = GoalSettingFormData(
        goalText: "做出 RMP App",
        whyWantToComplete: "想靠产品赚钱",
        currentLevel: "做了一点",
        availableTime: "1 小时",
        biggestObstacle: "技术不会",
        expectedGoalText: "App 能上架",
        taskStuckPoint: "不知道下一步",
        actionTriggerStyle: "清晰步骤",
        hasPersistenceSuccess: "有",
        researchReport: ""
    )

    var expectedGoalLabel: String {
        let trimmed = expectedGoalText.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "未设定完成标准" : trimmed
    }

    /// 供 AI / 路线策略推断的行动偏好标签（不在输入页展示）
    var inferredActionPreferenceTypes: [String] {
        var types = Set<String>()
        switch actionTriggerStyle {
        case "有人监督": types.insert("监督型")
        case "扣钱": types.insert("损失厌恶型")
        case "奖励": types.insert("损失厌恶型")
        case "清晰步骤": types.insert("步骤依赖型")
        case "情绪疏导": types.insert("情绪卡点型")
        default: break
        }
        switch taskStuckPoint {
        case "不知道下一步": types.insert("步骤依赖型")
        case "知道但不想做", "害怕失败": types.insert("情绪卡点型")
        case "开始了坚持不下去", "容易被手机吸走": types.insert("监督型")
        default: break
        }
        if hasPersistenceSuccess == "没有" {
            types.insert("步骤依赖型")
        }
        return types.sorted()
    }
}

// MARK: - Tokens

private typealias IOT = InsightPanelChrome.OverlayTypography

private enum IGS {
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
    static let green = Color(red: 0.24, green: 0.72, blue: 0.42)
    static let greenDeep = Color(red: 0.18, green: 0.62, blue: 0.34)
    static let greenFill = Color(red: 0.90, green: 0.97, blue: 0.91)
    static let greenBorder = Color(red: 0.62, green: 0.88, blue: 0.68)
    static let contentBg = Color(red: 0.98, green: 0.98, blue: 0.96)
    static let cardFill = Color.white

    static func haptic() {
        let g = UIImpactFeedbackGenerator(style: .heavy)
        g.prepare()
        g.impactOccurred(intensity: 1.0)
    }
}

private struct IGSPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.76), value: configuration.isPressed)
    }
}

// MARK: - Page

enum GoalSettingPageContext {
    case insightExplore
    case blueprintCreateTerritory

    var submitButtonTitle: String {
        switch self {
        case .insightExplore: return "生成我的目标计划"
        case .blueprintCreateTerritory: return "创建领地"
        }
    }
}

private struct LabeledChoice: Identifiable {
    let id: String
    let label: String
    var display: String { "\(id) \(label)" }
}

struct InsightGoalSettingPage: View {
    @Environment(\.applicationIntent) private var applicationIntent
    let scale: CGFloat
    @Binding var form: GoalSettingFormData
    var context: GoalSettingPageContext = .insightExplore
    let onBack: () -> Void
    let onGenerate: () -> Void

    @State private var isGenerating = false
    @State private var generateError: String?

    private let goalLimit = 80
    private let whyLimit = 80
    private let currentLimit = 60
    private let timeLimit = 60
    private let obstacleLimit = 60
    private let expectedLimit = 80

    private let goalExamples = ["学好英语口语", "做出 RMP App", "3 个月减脂 10 斤"]
    private let whyExamples = ["想出国交流", "想靠产品赚钱", "想变好看更自信"]
    private let currentOptions = ["刚开始", "做了一点", "已有基础", "卡住了"]
    private let timeOptions = ["15 分钟", "30 分钟", "1 小时", "2 小时+"]
    private let obstacleOptions = [
        "不知道怎么做", "坚持不下去", "时间不够", "容易分心",
        "害怕失败", "技术不会", "情绪内耗",
    ]
    private let successExamples = ["能和外国人日常交流", "App 能上架", "体重下降 10 斤"]

    private let stuckPointChoices: [LabeledChoice] = [
        .init(id: "A", label: "不知道下一步"),
        .init(id: "B", label: "知道但不想做"),
        .init(id: "C", label: "开始了坚持不下去"),
        .init(id: "D", label: "容易被手机吸走"),
        .init(id: "E", label: "害怕失败"),
    ]
    private let actionTriggerChoices: [LabeledChoice] = [
        .init(id: "A", label: "有人监督"),
        .init(id: "B", label: "扣钱"),
        .init(id: "C", label: "奖励"),
        .init(id: "D", label: "清晰步骤"),
        .init(id: "E", label: "情绪疏导"),
    ]
    private let persistenceChoices: [LabeledChoice] = [
        .init(id: "A", label: "有"),
        .init(id: "B", label: "没有"),
    ]

    var body: some View {
        let s = scale

        GeometryReader { geo in
            let topInset = AppSafeAreaInset.keyWindowTop()
            let bottomInset = AppSafeAreaInset.keyWindowBottom()
            let navH = topInset + IGS.pt(48, scale: s)
            let usableH = geo.size.height - navH - bottomInset - IGS.pt(8, scale: s)
            let tight = min(1.0, max(0.82, usableH / IGS.pt(980, scale: s)))

            ZStack(alignment: .top) {
                InsightPanelChrome.FullPageBackground(assetName: IGS.pageBg)
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    navigationChrome(scale: s)
                        .padding(.horizontal, IGS.pt(14, scale: s))
                        .padding(.top, max(topInset - IGS.pt(6, scale: s), IGS.pt(2, scale: s)))
                        .zIndex(10)

                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(spacing: IGS.pt(10, scale: s) * tight) {
                            textInputSection(
                                scale: s,
                                tight: tight,
                                number: 1,
                                emoji: "🎯",
                                question: "你想实现什么目标？",
                                examples: goalExamples,
                                text: $form.goalText,
                                limit: goalLimit,
                                placeholder: "输入你的目标"
                            )
                            textInputSection(
                                scale: s,
                                tight: tight,
                                number: 2,
                                emoji: "💡",
                                question: "为什么这个目标对你重要？",
                                examples: whyExamples,
                                text: $form.whyWantToComplete,
                                limit: whyLimit,
                                placeholder: "输入你的理由"
                            )
                            choiceWithInputSection(
                                scale: s,
                                tight: tight,
                                number: 3,
                                emoji: "📍",
                                question: "你现在做到哪一步了？",
                                options: currentOptions,
                                selection: $form.currentLevel,
                                inputLimit: currentLimit,
                                inputPlaceholder: "或用自己的话描述当前进度"
                            )
                            choiceWithInputSection(
                                scale: s,
                                tight: tight,
                                number: 4,
                                emoji: "⏱️",
                                question: "你每天能投入多久？",
                                options: timeOptions,
                                selection: $form.availableTime,
                                inputLimit: timeLimit,
                                inputPlaceholder: "或自定义每天可投入的时间"
                            )
                            choiceWithInputSection(
                                scale: s,
                                tight: tight,
                                number: 5,
                                emoji: "🚧",
                                question: "目前最阻碍你的是什么？",
                                options: obstacleOptions,
                                selection: $form.biggestObstacle,
                                inputLimit: obstacleLimit,
                                inputPlaceholder: "或用自己的话描述最大障碍"
                            )
                            textInputSection(
                                scale: s,
                                tight: tight,
                                number: 6,
                                emoji: "🏁",
                                question: "你希望做到什么程度才算成功？",
                                examples: successExamples,
                                text: $form.expectedGoalText,
                                limit: expectedLimit,
                                placeholder: "输入你的完成标准"
                            )
                            actionPreferenceSection(scale: s, tight: tight)
                            if isGenerating {
                                HStack(spacing: IGS.pt(8, scale: s)) {
                                    ProgressView()
                                    Text("ChatGPT 正在分析你的目标…")
                                        .font(IGS.font(IOT.bodySecondary, scale: s, weight: .semibold))
                                        .foregroundStyle(IGS.inkSoft)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(IGS.pt(12, scale: s))
                                .background(sectionPanel(scale: s))
                            }
                            if let generateError {
                                Text(generateError)
                                    .font(IGS.font(IOT.caption, scale: s, weight: .semibold))
                                    .foregroundStyle(Color.red.opacity(0.85))
                                    .padding(.horizontal, IGS.pt(4, scale: s))
                            }
                            generateButton(scale: s, tight: tight)
                        }
                        .padding(.top, IGS.pt(6, scale: s))
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .padding(.horizontal, IGS.pt(14, scale: s))
                    .padding(.bottom, bottomInset + IGS.pt(4, scale: s))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
        }
    }

    // MARK: - Chrome

    private func navigationChrome(scale s: CGFloat) -> some View {
        let side = IGS.pt(40, scale: s)
        return ZStack {
            HStack {
                Button {
                    IGS.haptic()
                    onBack()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(IGS.font(IOT.navIcon, scale: s, weight: .bold))
                        .foregroundStyle(IGS.ink)
                        .frame(width: side, height: side)
                        .background(Circle().fill(Color.white.opacity(0.96)))
                        .shadow(color: .black.opacity(0.10), radius: IGS.pt(4, scale: s), y: IGS.pt(2, scale: s))
                }
                .buttonStyle(IGSPressStyle())

                Spacer(minLength: 0)
                Color.clear.frame(width: side, height: side)
            }

            Text("我有目标想做")
                .font(IGS.font(26, scale: s, weight: .heavy))
                .foregroundStyle(IGS.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
        }
        .frame(height: IGS.pt(48, scale: s))
    }

    // MARK: - Section builders

    private func textInputSection(
        scale s: CGFloat,
        tight: CGFloat,
        number: Int,
        emoji: String,
        question: String,
        examples: [String],
        text: Binding<String>,
        limit: Int,
        placeholder: String
    ) -> some View {
        VStack(alignment: .leading, spacing: IGS.pt(8, scale: s) * tight) {
            sectionQuestion(scale: s, number: number, emoji: emoji, question: question)
            exampleRow(scale: s, examples: examples) { example in
                text.wrappedValue = example
            }
            textInputCard(scale: s, tight: tight, text: text, limit: limit, placeholder: placeholder)
        }
        .padding(IGS.pt(12, scale: s) * tight)
        .background(sectionPanel(scale: s))
    }

    private func choiceSection(
        scale s: CGFloat,
        tight: CGFloat,
        number: Int,
        emoji: String,
        question: String,
        options: [String],
        selection: Binding<String>,
        columns: Int
    ) -> some View {
        VStack(alignment: .leading, spacing: IGS.pt(8, scale: s) * tight) {
            sectionQuestion(scale: s, number: number, emoji: emoji, question: question)
            choiceGrid(scale: s, options: options, selection: selection, columns: columns)
        }
        .padding(IGS.pt(12, scale: s) * tight)
        .background(sectionPanel(scale: s))
    }

    private func choiceWithInputSection(
        scale s: CGFloat,
        tight: CGFloat,
        number: Int,
        emoji: String,
        question: String,
        options: [String],
        selection: Binding<String>,
        inputLimit: Int,
        inputPlaceholder: String
    ) -> some View {
        VStack(alignment: .leading, spacing: IGS.pt(8, scale: s) * tight) {
            sectionQuestion(scale: s, number: number, emoji: emoji, question: question)
            choiceGrid(scale: s, options: options, selection: selection, columns: 2)
            textInputCard(scale: s, tight: tight, text: selection, limit: inputLimit, placeholder: inputPlaceholder)
        }
        .padding(IGS.pt(12, scale: s) * tight)
        .background(sectionPanel(scale: s))
    }

    private func actionPreferenceSection(scale s: CGFloat, tight: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: IGS.pt(12, scale: s) * tight) {
            sectionQuestion(scale: s, number: 7, emoji: "🧭", question: "行动偏好诊断")

            preferenceSubBlock(
                scale: s,
                tight: tight,
                context: "遇到任务时",
                question: "你最容易卡在哪里？",
                choices: stuckPointChoices,
                selection: $form.taskStuckPoint
            )

            preferenceSubBlock(
                scale: s,
                tight: tight,
                context: nil,
                question: "以下哪种方式最容易让你行动？",
                choices: actionTriggerChoices,
                selection: $form.actionTriggerStyle
            )

            preferenceSubBlock(
                scale: s,
                tight: tight,
                context: nil,
                question: "以前成功坚持过一件事吗？",
                choices: persistenceChoices,
                selection: $form.hasPersistenceSuccess
            )
        }
        .padding(IGS.pt(12, scale: s) * tight)
        .background(sectionPanel(scale: s))
    }

    private func preferenceSubBlock(
        scale s: CGFloat,
        tight: CGFloat,
        context: String?,
        question: String,
        choices: [LabeledChoice],
        selection: Binding<String>
    ) -> some View {
        VStack(alignment: .leading, spacing: IGS.pt(8, scale: s) * tight) {
            if let context {
                Text(context)
                    .font(IGS.font(IOT.caption, scale: s, weight: .heavy))
                    .foregroundStyle(IGS.greenDeep)
            }
            Text(question)
                .font(IGS.font(IOT.bodySecondary, scale: s, weight: .heavy))
                .foregroundStyle(IGS.ink)
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: IGS.pt(8, scale: s)) {
                ForEach(choices) { choice in
                    labeledChoiceChip(
                        scale: s,
                        choice: choice,
                        selected: selection.wrappedValue == choice.label
                    ) {
                        IGS.haptic()
                        selection.wrappedValue = choice.label
                    }
                }
            }
        }
    }

    private func labeledChoiceChip(
        scale s: CGFloat,
        choice: LabeledChoice,
        selected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: IGS.pt(8, scale: s)) {
                Text(choice.id)
                    .font(IGS.font(13, scale: s, weight: .heavy))
                    .foregroundStyle(selected ? IGS.greenDeep : IGS.muted)
                    .frame(width: IGS.pt(22, scale: s), alignment: .leading)
                Text(choice.label)
                    .font(IGS.font(IOT.bodySecondary, scale: s, weight: .semibold))
                    .foregroundStyle(selected ? IGS.greenDeep : IGS.inkSoft)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, IGS.pt(12, scale: s))
            .padding(.vertical, IGS.pt(10, scale: s))
            .background(
                RoundedRectangle(cornerRadius: IGS.pt(12, scale: s), style: .continuous)
                    .fill(selected ? IGS.greenFill : IGS.cardFill)
                    .overlay(
                        RoundedRectangle(cornerRadius: IGS.pt(12, scale: s), style: .continuous)
                            .stroke(selected ? IGS.green : Color.black.opacity(0.08), lineWidth: selected ? 1.5 : 1)
                    )
            )
        }
        .buttonStyle(IGSPressStyle())
    }

    private func sectionQuestion(scale s: CGFloat, number: Int, emoji: String, question: String) -> some View {
        HStack(alignment: .top, spacing: IGS.pt(6, scale: s)) {
            Text(emoji)
                .font(IGS.font(IOT.sectionEmoji, scale: s))
            Text("\(number). \(question)")
                .font(IGS.font(IOT.sectionTitle, scale: s, weight: .heavy))
                .foregroundStyle(IGS.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func exampleRow(scale s: CGFloat, examples: [String], onTap: @escaping (String) -> Void) -> some View {
        VStack(alignment: .leading, spacing: IGS.pt(6, scale: s)) {
            Text("例：")
                .font(IGS.font(IOT.caption, scale: s, weight: .semibold))
                .foregroundStyle(IGS.muted)
            FlowLayout(spacing: IGS.pt(6, scale: s)) {
                ForEach(examples, id: \.self) { example in
                    exampleChip(scale: s, label: example) {
                        IGS.haptic()
                        onTap(example)
                    }
                }
            }
        }
    }

    private func exampleChip(scale s: CGFloat, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(IGS.font(IOT.caption, scale: s, weight: .semibold))
                .foregroundStyle(IGS.inkSoft)
                .padding(.horizontal, IGS.pt(10, scale: s))
                .padding(.vertical, IGS.pt(6, scale: s))
                .background(
                    Capsule(style: .continuous)
                        .fill(IGS.cardFill)
                        .overlay(Capsule(style: .continuous).stroke(IGS.greenBorder.opacity(0.5), lineWidth: 1))
                )
        }
        .buttonStyle(IGSPressStyle())
    }

    private func textInputCard(
        scale s: CGFloat,
        tight: CGFloat,
        text: Binding<String>,
        limit: Int,
        placeholder: String
    ) -> some View {
        VStack(alignment: .leading, spacing: IGS.pt(4, scale: s)) {
            TextField(
                "",
                text: text,
                prompt: Text(placeholder).foregroundStyle(IGS.muted),
                axis: .vertical
            )
            .font(IGS.font(IOT.bodySecondary, scale: s, weight: .semibold))
            .foregroundStyle(IGS.ink)
            .lineLimit(2...4)
            .onChange(of: text.wrappedValue) { _, new in
                if new.count > limit { text.wrappedValue = String(new.prefix(limit)) }
            }

            Text("\(text.wrappedValue.count)/\(limit)")
                .font(IGS.font(IOT.micro, scale: s))
                .foregroundStyle(IGS.muted)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(IGS.pt(10, scale: s) * tight)
        .background(
            RoundedRectangle(cornerRadius: IGS.pt(14, scale: s), style: .continuous)
                .fill(IGS.cardFill)
                .shadow(color: .black.opacity(0.05), radius: IGS.pt(4, scale: s), y: IGS.pt(2, scale: s))
        )
    }

    private func choiceGrid(
        scale s: CGFloat,
        options: [String],
        selection: Binding<String>,
        columns: Int
    ) -> some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: IGS.pt(8, scale: s)), count: columns),
            spacing: IGS.pt(8, scale: s)
        ) {
            ForEach(options, id: \.self) { option in
                choiceChip(scale: s, label: option, selected: selection.wrappedValue == option) {
                    IGS.haptic()
                    selection.wrappedValue = option
                }
            }
        }
    }

    private func choiceChip(scale s: CGFloat, label: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(IGS.font(12, scale: s, weight: .heavy))
                .foregroundStyle(selected ? IGS.greenDeep : IGS.inkSoft)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
                .multilineTextAlignment(.center)
                .padding(.horizontal, IGS.pt(8, scale: s))
                .padding(.vertical, IGS.pt(10, scale: s))
                .frame(maxWidth: .infinity, minHeight: IGS.pt(42, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: IGS.pt(12, scale: s), style: .continuous)
                        .fill(selected ? IGS.greenFill : IGS.cardFill)
                        .overlay(
                            RoundedRectangle(cornerRadius: IGS.pt(12, scale: s), style: .continuous)
                                .stroke(selected ? IGS.green : Color.black.opacity(0.08), lineWidth: selected ? 1.5 : 1)
                        )
                )
        }
        .buttonStyle(IGSPressStyle())
    }

    // MARK: - CTA

    private func generateButton(scale s: CGFloat, tight: CGFloat) -> some View {
        let ready = !form.goalText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isGenerating
        return Button {
            IGS.haptic()
            Task { await submitGoalPlan() }
        } label: {
            HStack(spacing: IGS.pt(8, scale: s)) {
                if isGenerating {
                    ProgressView()
                        .tint(.white)
                } else {
                    Image(systemName: "sparkles")
                        .font(IGS.font(16, scale: s, weight: .bold))
                }
                Text(isGenerating ? "生成中…" : context.submitButtonTitle)
                    .font(IGS.font(18, scale: s, weight: .heavy))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, IGS.pt(14, scale: s) * tight)
            .background(
                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [IGS.green, IGS.greenDeep],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: IGS.green.opacity(0.35), radius: IGS.pt(8, scale: s), y: IGS.pt(3, scale: s))
            )
        }
        .buttonStyle(IGSPressStyle())
        .padding(.top, IGS.pt(4, scale: s))
        .disabled(!ready)
        .opacity(ready ? 1 : 0.55)
    }

    private func submitGoalPlan() async {
        isGenerating = true
        generateError = nil
        defer { isGenerating = false }
        do {
            form.researchReport = try await applicationIntent.generateGoalSettingResearchSummary(
                form: form,
                source: "InsightGoalSettingPage"
            )
            onGenerate()
        } catch {
            generateError = applicationIntent.safeErrorMessage(for: error)
        }
    }

    // MARK: - Helpers

    private func sectionPanel(scale s: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: IGS.pt(18, scale: s), style: .continuous)
            .fill(IGS.contentBg.opacity(0.88))
    }
}

// MARK: - Flow layout for example chips

private struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = arrange(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(proposal: proposal, subviews: subviews)
        for (index, frame) in result.frames.enumerated() where index < subviews.count {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                proposal: ProposedViewSize(frame.size)
            )
        }
    }

    private func arrange(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, frames: [CGRect]) {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var frames: [CGRect] = []

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            frames.append(CGRect(origin: CGPoint(x: x, y: y), size: size))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
        }

        return (CGSize(width: maxWidth, height: y + rowHeight), frames)
    }
}

#if DEBUG
#Preview("Goal Setting") {
    InsightGoalSettingPage(
        scale: 1,
        form: .constant(.defaultSample),
        onBack: {},
        onGenerate: {}
    )
}
#endif
