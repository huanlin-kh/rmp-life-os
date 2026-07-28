//
//  InsightExecutionFeedbackPage.swift
//  mylifeos
//
//  执行反馈 — 设计稿 473pt 基准一比一（全页底图 7ffe）
//

import PhotosUI
import SwiftUI
import UIKit

// MARK: - Tokens

private enum EF {
    static let refW: CGFloat = 473
    static func s(_ width: CGFloat) -> CGFloat { max(width / refW, 0.82) }

    static let pageBg = "477"

    static let ink = Color(red: 0.12, green: 0.16, blue: 0.24)
    static let inkSoft = Color(red: 0.38, green: 0.44, blue: 0.52)
    static let muted = Color(red: 0.55, green: 0.58, blue: 0.64)
    static let primary = Color(red: 0.23, green: 0.47, blue: 0.96)
    static let primaryDeep = Color(red: 0.15, green: 0.36, blue: 0.86)
    static let success = Color(red: 0.18, green: 0.62, blue: 0.38)
    static let successBg = Color(red: 0.90, green: 0.98, blue: 0.92)
    static let successBorder = Color(red: 0.55, green: 0.86, blue: 0.62)
    static let warnBg = Color(red: 1.0, green: 0.98, blue: 0.90)
    static let warnBorder = Color(red: 0.98, green: 0.86, blue: 0.45)
    static let failBg = Color(red: 1.0, green: 0.94, blue: 0.94)
    static let failBorder = Color(red: 0.96, green: 0.68, blue: 0.68)
    static let panelFill = InsightPanelChrome.mainFill
    static let innerFill = InsightPanelChrome.innerFill
    static let innerStroke = InsightPanelChrome.innerStroke
    static let pillFill = InsightPanelChrome.pillFill
    static let titleWhite = Color.white

    /// 底栏白卡左右缝
    static let sheetHorizontalGutter: CGFloat = 16
    /// 白卡顶边：副标题下沿略偏上
    static let sheetTopRatio: CGFloat = 0.175

    /// 与认知首页「烦恼囚笼」条一致
    static let worryBarFill = Color.white.opacity(0.92)
    static let worryBarStroke = Color.white.opacity(0.78)

    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }
    static func font(_ design: CGFloat, scale: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: design * scale, weight: weight)
    }

    static func haptic() {
        let g = UIImpactFeedbackGenerator(style: .heavy)
        g.prepare()
        g.impactOccurred(intensity: 1.0)
    }
}

private struct EFPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.76), value: configuration.isPressed)
    }
}

// MARK: - Models

private enum ActionResultChoice: String, CaseIterable, Identifiable {
    case completed
    case partial
    case notCompleted

    var id: String { rawValue }

    var title: String {
        switch self {
        case .completed: return "完成"
        case .partial: return "部分完成"
        case .notCompleted: return "未完成"
        }
    }

    var subtitle: String {
        switch self {
        case .completed: return "按计划完成了全部内容"
        case .partial: return "完成了部分内容，但未全部完成"
        case .notCompleted: return "没有完成，需要重新调整"
        }
    }

    var icon: String {
        switch self {
        case .completed: return "checkmark.circle.fill"
        case .partial: return "clock.fill"
        case .notCompleted: return "xmark.circle.fill"
        }
    }

    var iconTint: Color {
        switch self {
        case .completed: return EF.success
        case .partial: return Color(red: 0.92, green: 0.72, blue: 0.18)
        case .notCompleted: return Color(red: 0.92, green: 0.28, blue: 0.24)
        }
    }

    var fill: Color {
        switch self {
        case .completed: return EF.successBg.opacity(0.88)
        case .partial: return EF.warnBg.opacity(0.88)
        case .notCompleted: return EF.failBg.opacity(0.88)
        }
    }

    var border: Color {
        switch self {
        case .completed: return EF.successBorder
        case .partial: return EF.warnBorder
        case .notCompleted: return EF.failBorder
        }
    }
}

private enum EvidenceKind: String, CaseIterable, Identifiable {
    case image, text, voice, file

    var id: String { rawValue }

    var title: String {
        switch self {
        case .image: return "上传图片"
        case .text: return "文字记录"
        case .voice: return "语音记录"
        case .file: return "上传文件"
        }
    }

    var subtitle: String {
        switch self {
        case .image: return "截图 / 照片"
        case .text: return "文字说明"
        case .voice: return "录音凭证"
        case .file: return "文档 / 其他"
        }
    }

    var icon: String {
        switch self {
        case .image: return "photo.fill"
        case .text: return "doc.text.fill"
        case .voice: return "mic.fill"
        case .file: return "folder.fill"
        }
    }

    var tint: Color {
        switch self {
        case .image: return EF.primary
        case .text: return Color(red: 0.55, green: 0.38, blue: 0.92)
        case .voice: return Color(red: 0.96, green: 0.55, blue: 0.18)
        case .file: return EF.success
        }
    }
}

private enum BlockageReason: String, CaseIterable, Identifiable {
    case tooHard, noTime, dontKnowHow, emotional, interrupted, other

    var id: String { rawValue }

    var label: String {
        switch self {
        case .tooHard: return "😫 太难了"
        case .noTime: return "⏰ 没时间"
        case .dontKnowHow: return "🤔 不知道怎么做"
        case .emotional: return "😒 情绪抗拒"
        case .interrupted: return "🌪️ 被打断 / 干扰"
        case .other: return "📝 其他原因"
        }
    }
}

private enum NextStepChoice: String, CaseIterable, Identifiable {
    case continueOriginal, lowerDifficulty, changeAction, review

    var id: String { rawValue }

    var title: String {
        switch self {
        case .continueOriginal: return "继续原行动"
        case .lowerDifficulty: return "降低难度"
        case .changeAction: return "换个动作"
        case .review: return "复盘调整"
        }
    }

    var subtitle: String {
        switch self {
        case .continueOriginal: return "保持当前计划"
        case .lowerDifficulty: return "简化目标"
        case .changeAction: return "调整行动方式"
        case .review: return "深入复盘"
        }
    }

    var icon: String {
        switch self {
        case .continueOriginal: return "scope"
        case .lowerDifficulty: return "arrow.down.circle.fill"
        case .changeAction: return "arrow.triangle.2.circlepath"
        case .review: return "arrow.clockwise.circle.fill"
        }
    }

    var tint: Color {
        switch self {
        case .continueOriginal: return EF.primary
        case .lowerDifficulty: return EF.success
        case .changeAction: return Color(red: 0.55, green: 0.38, blue: 0.92)
        case .review: return Color(red: 0.96, green: 0.55, blue: 0.18)
        }
    }
}

// MARK: - Page

struct InsightExecutionFeedbackPage: View {
    let scale: CGFloat
    let stepTitle: String
    let onBack: (ExecutionFeedbackResult) -> Void
    let onSave: (ExecutionFeedbackResult) -> Void
    let onNextStep: (ExecutionFeedbackResult) -> Void
    let onReviewAdjust: () -> Void

    @State private var resultChoice: ActionResultChoice = .completed
    @State private var selectedEvidence: Set<EvidenceKind> = []
    @State private var evidenceNote = ""
    @State private var selectedBlockage: BlockageReason?
    @State private var blockageNote = ""
    @State private var nextStepChoice: NextStepChoice = .lowerDifficulty
    @State private var photoItem: PhotosPickerItem?

    private var executionFeedbackResult: ExecutionFeedbackResult {
        switch resultChoice {
        case .completed: return .completed
        case .partial: return .partial
        case .notCompleted: return .notCompleted
        }
    }

    private let noteLimit = 200

    var body: some View {
        let s = scale
        GeometryReader { geo in
            let safeTop = AppSafeAreaInset.keyWindowTop()
            let safeBottom = AppSafeAreaInset.keyWindowBottom()
            let sheetTop = geo.size.height * EF.sheetTopRatio
            let sheetHeight = geo.size.height - sheetTop

            ZStack(alignment: .top) {
                pageBackground(width: geo.size.width, height: geo.size.height)

                topChrome(scale: s, width: geo.size.width)
                    .padding(.top, safeTop + EF.pt(2, scale: s))
                    .zIndex(2)

                HStack(spacing: 0) {
                    Spacer(minLength: 0)
                    bottomSheet(
                        scale: s,
                        sheetHeight: sheetHeight,
                        safeBottom: safeBottom
                    )
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, EF.pt(EF.sheetHorizontalGutter, scale: s))
                .padding(.top, sheetTop)
                .zIndex(1)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
    }

    // MARK: - Bottom sheet

    private func bottomSheet(scale s: CGFloat, sheetHeight: CGFloat, safeBottom: CGFloat) -> some View {
        let innerBottomPad = EF.pt(20, scale: s) + max(safeBottom, EF.pt(8, scale: s))

        return ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 0) {
                sheetDragHandle(scale: s)

                VStack(spacing: EF.pt(10, scale: s)) {
                    mainCardContent(scale: s)
                    saveButton(scale: s)
                        .padding(.top, EF.pt(18, scale: s))
                    nextStepButton(scale: s)
                }
                .padding(.horizontal, EF.pt(14, scale: s))
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.bottom, innerBottomPad)
            .background { worryBarSheetBackground(scale: s) }
        }
        .scrollContentBackground(.hidden)
        .frame(maxWidth: .infinity, maxHeight: sheetHeight, alignment: .top)
    }

    private func worryBarSheetBackground(scale s: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: EF.pt(22, scale: s), style: .continuous)
            .fill(EF.worryBarFill)
            .overlay(
                RoundedRectangle(cornerRadius: EF.pt(22, scale: s), style: .continuous)
                    .strokeBorder(EF.worryBarStroke, lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.10), radius: EF.pt(12, scale: s), y: EF.pt(4, scale: s))
    }

    private func sheetDragHandle(scale s: CGFloat) -> some View {
        Capsule()
            .fill(Color.black.opacity(0.14))
            .frame(width: EF.pt(44, scale: s), height: EF.pt(5, scale: s))
            .padding(.top, EF.pt(6, scale: s))
            .padding(.bottom, EF.pt(4, scale: s))
    }

    // MARK: - Background

    @ViewBuilder
    private func pageBackground(width: CGFloat, height: CGFloat) -> some View {
        if UIImage(named: EF.pageBg) != nil {
            Image(EF.pageBg)
                .resizable()
                .renderingMode(.original)
                .interpolation(.high)
                .scaledToFill()
                .frame(width: width, height: height, alignment: .top)
                .clipped()
        } else {
            LinearGradient(
                colors: [
                    Color(red: 0.45, green: 0.78, blue: 0.98),
                    Color(red: 0.22, green: 0.58, blue: 0.90),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }

    // MARK: - Chrome

    private func topChrome(scale s: CGFloat, width: CGFloat) -> some View {
        ZStack(alignment: .top) {
            HStack {
                Button {
                    EF.haptic()
                    onBack(executionFeedbackResult)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(EF.font(16, scale: s, weight: .bold))
                        .foregroundStyle(EF.inkSoft)
                        .frame(width: EF.pt(40, scale: s), height: EF.pt(40, scale: s))
                        .background(Circle().fill(Color.white.opacity(0.96)))
                        .shadow(color: .black.opacity(0.10), radius: EF.pt(4, scale: s), y: EF.pt(2, scale: s))
                }
                .buttonStyle(EFPressStyle())
                Spacer(minLength: 0)
            }
            .padding(.horizontal, EF.pt(14, scale: s))

            VStack(spacing: EF.pt(6, scale: s)) {
                HStack(spacing: EF.pt(8, scale: s)) {
                    Image(systemName: "leaf.fill")
                        .font(.system(size: EF.pt(14, scale: s), weight: .bold))
                        .foregroundStyle(Color(red: 0.42, green: 0.82, blue: 0.38))
                        .rotationEffect(.degrees(-28))
                    woodTitleSign(scale: s)
                    Image(systemName: "leaf.fill")
                        .font(.system(size: EF.pt(14, scale: s), weight: .bold))
                        .foregroundStyle(Color(red: 0.42, green: 0.82, blue: 0.38))
                        .rotationEffect(.degrees(28))
                        .scaleEffect(x: -1, y: 1)
                }

                Text("记录行动结果，优化下一步计划")
                    .font(EF.font(14, scale: s, weight: .heavy))
                    .foregroundStyle(EF.titleWhite.opacity(0.94))
                    .shadow(color: .black.opacity(0.22), radius: EF.pt(2, scale: s), y: EF.pt(1, scale: s))
            }
            .frame(maxWidth: .infinity)
            .padding(.top, EF.pt(8, scale: s))
        }
        .frame(width: width)
    }

    private func woodTitleSign(scale s: CGFloat) -> some View {
        Text("执行反馈")
            .font(EF.font(24, scale: s, weight: .heavy))
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.30), radius: EF.pt(4, scale: s), y: EF.pt(2, scale: s))
    }

    // MARK: - Main card content

    private func mainCardContent(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: EF.pt(5, scale: s)) {
            section1Result(scale: s)
            sectionDivider(s)
            section2Evidence(scale: s)
            sectionDivider(s)
            section3Blockage(scale: s)
            sectionDivider(s)
            section4NextStep(scale: s)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func innerPanelBackground(scale s: CGFloat, cornerRadius: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: EF.pt(cornerRadius, scale: s), style: .continuous)
            .fill(EF.worryBarFill)
            .overlay(
                RoundedRectangle(cornerRadius: EF.pt(cornerRadius, scale: s), style: .continuous)
                    .strokeBorder(EF.worryBarStroke, lineWidth: 1)
            )
    }

    private func sectionDivider(_ s: CGFloat) -> some View {
        Rectangle()
            .fill(
                LinearGradient(
                    colors: [Color.clear, Color.black.opacity(0.06), Color.clear],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .frame(height: 1)
    }

    private func sectionHeader(
        scale s: CGFloat,
        number: Int,
        title: String,
        subtitle: String,
        trailing: (() -> AnyView)? = nil
    ) -> some View {
        HStack(alignment: .top, spacing: EF.pt(8, scale: s)) {
            Text("\(number)")
                .font(EF.font(14, scale: s, weight: .heavy))
                .foregroundStyle(.white)
                .frame(width: EF.pt(26, scale: s), height: EF.pt(26, scale: s))
                .background(Circle().fill(EF.success))

            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(EF.font(18, scale: s, weight: .heavy))
                    .foregroundStyle(EF.ink)
                Text(subtitle)
                    .font(EF.font(13, scale: s, weight: .semibold))
                    .foregroundStyle(EF.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            Spacer(minLength: 0)
            if let trailing { trailing() }
        }
    }

    // MARK: - Section 1

    private func section1Result(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: EF.pt(5, scale: s)) {
            sectionHeader(
                scale: s,
                number: 1,
                title: "本次行动结果",
                subtitle: "请选择最符合的选项"
            )

            HStack(alignment: .top, spacing: EF.pt(8, scale: s)) {
                ForEach(ActionResultChoice.allCases) { choice in
                    resultCard(scale: s, choice: choice)
                }
            }
        }
    }

    private func resultCard(scale s: CGFloat, choice: ActionResultChoice) -> some View {
        let selected = resultChoice == choice
        return Button {
            EF.haptic()
            resultChoice = choice
            syncNextStepChoice(for: choice)
        } label: {
            VStack(spacing: EF.pt(4, scale: s)) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: choice.icon)
                        .font(.system(size: EF.pt(28, scale: s), weight: .semibold))
                        .foregroundStyle(choice.iconTint)
                        .frame(maxWidth: .infinity)
                        .padding(.top, EF.pt(4, scale: s))

                    if selected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: EF.pt(14, scale: s), weight: .bold))
                            .foregroundStyle(EF.success)
                            .offset(x: EF.pt(4, scale: s), y: EF.pt(-2, scale: s))
                    }
                }

                Text(choice.title)
                    .font(EF.font(17, scale: s, weight: .heavy))
                    .foregroundStyle(EF.ink)

                Text(choice.subtitle)
                    .font(EF.font(12, scale: s, weight: .semibold))
                    .foregroundStyle(EF.inkSoft)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            .padding(.horizontal, EF.pt(5, scale: s))
            .padding(.vertical, EF.pt(6, scale: s))
            .frame(maxWidth: .infinity, minHeight: EF.pt(82, scale: s))
            .background {
                Group {
                    if selected {
                        RoundedRectangle(cornerRadius: EF.pt(12, scale: s), style: .continuous)
                            .fill(choice.fill)
                            .overlay(
                                RoundedRectangle(cornerRadius: EF.pt(12, scale: s), style: .continuous)
                                    .stroke(choice.border, lineWidth: 1.5)
                            )
                    } else {
                        innerPanelBackground(scale: s, cornerRadius: 12)
                    }
                }
            }
        }
        .buttonStyle(EFPressStyle())
    }

    // MARK: - Section 2

    private func section2Evidence(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: EF.pt(5, scale: s)) {
            sectionHeader(
                scale: s,
                number: 2,
                title: "真实产出凭证",
                subtitle: "上传或记录你的实际产出（至少选择一种）"
            )

            HStack(spacing: EF.pt(8, scale: s)) {
                ForEach(EvidenceKind.allCases) { kind in
                    evidenceTile(scale: s, kind: kind)
                }
            }

            noteField(
                scale: s,
                text: $evidenceNote,
                placeholder: "你也可以补充说明（选填）…"
            )
        }
    }

    private func evidenceTile(scale s: CGFloat, kind: EvidenceKind) -> some View {
        let selected = selectedEvidence.contains(kind)
        let tile = VStack(spacing: EF.pt(4, scale: s)) {
            Image(systemName: kind.icon)
                .font(.system(size: EF.pt(18, scale: s), weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: EF.pt(36, scale: s), height: EF.pt(36, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: EF.pt(8, scale: s), style: .continuous)
                        .fill(kind.tint)
                )

            Text(kind.title)
                .font(EF.font(13, scale: s, weight: .heavy))
                .foregroundStyle(EF.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.75)

            Text(kind.subtitle)
                .font(EF.font(11, scale: s, weight: .semibold))
                .foregroundStyle(EF.muted)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.75)
        }
        .padding(.vertical, EF.pt(5, scale: s))
        .padding(.horizontal, EF.pt(4, scale: s))
        .frame(maxWidth: .infinity)
        .background {
            Group {
                if selected {
                    RoundedRectangle(cornerRadius: EF.pt(10, scale: s), style: .continuous)
                        .fill(kind.tint.opacity(0.10))
                        .overlay(
                            RoundedRectangle(cornerRadius: EF.pt(10, scale: s), style: .continuous)
                                .stroke(kind.tint.opacity(0.55), lineWidth: 1)
                        )
                } else {
                    innerPanelBackground(scale: s, cornerRadius: 10)
                }
            }
        }

        return Group {
            if kind == .image {
                PhotosPicker(selection: $photoItem, matching: .images) {
                    tile
                }
                .onChange(of: photoItem) { _, item in
                    if item != nil {
                        selectedEvidence.insert(.image)
                    }
                }
            } else {
                Button {
                    EF.haptic()
                    if selected {
                        selectedEvidence.remove(kind)
                    } else {
                        selectedEvidence.insert(kind)
                    }
                } label: {
                    tile
                }
                .buttonStyle(EFPressStyle())
            }
        }
    }

    // MARK: - Section 3

    private func section3Blockage(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: EF.pt(5, scale: s)) {
            sectionHeader(
                scale: s,
                number: 3,
                title: "卡点原因",
                subtitle: "（若未完成，请选择主要原因）",
                trailing: {
                    AnyView(
                        Button("跳过") {
                            EF.haptic()
                            selectedBlockage = nil
                            blockageNote = ""
                        }
                        .font(EF.font(14, scale: s, weight: .heavy))
                        .foregroundStyle(EF.primary)
                        .buttonStyle(EFPressStyle())
                    )
                }
            )

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: EF.pt(8, scale: s)),
                    GridItem(.flexible(), spacing: EF.pt(8, scale: s)),
                ],
                spacing: EF.pt(5, scale: s)
            ) {
                ForEach(BlockageReason.allCases) { reason in
                    blockagePill(scale: s, reason: reason)
                }
            }

            noteField(
                scale: s,
                text: $blockageNote,
                placeholder: "可以详细说说具体原因（选填）…"
            )
        }
    }

    private func blockagePill(scale s: CGFloat, reason: BlockageReason) -> some View {
        let selected = selectedBlockage == reason
        return Button {
            EF.haptic()
            selectedBlockage = selected ? nil : reason
        } label: {
            Text(reason.label)
                .font(EF.font(14, scale: s, weight: .semibold))
                .foregroundStyle(selected ? EF.primary : EF.ink)
                .frame(maxWidth: .infinity)
                .padding(.vertical, EF.pt(5, scale: s))
                .background {
                    Capsule(style: .continuous)
                        .fill(selected ? EF.primary.opacity(0.10) : EF.worryBarFill)
                        .overlay(
                            Capsule(style: .continuous)
                                .stroke(selected ? EF.primary.opacity(0.45) : EF.worryBarStroke, lineWidth: 1)
                        )
                }
        }
        .buttonStyle(EFPressStyle())
    }

    // MARK: - Section 4

    private func section4NextStep(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: EF.pt(5, scale: s)) {
            sectionHeader(
                scale: s,
                number: 4,
                title: "下一步",
                subtitle: "请选择接下来的方向"
            )

            HStack(alignment: .top, spacing: EF.pt(6, scale: s)) {
                ForEach(NextStepChoice.allCases) { choice in
                    nextStepTile(scale: s, choice: choice)
                }
            }
        }
    }

    private func nextStepTile(scale s: CGFloat, choice: NextStepChoice) -> some View {
        let selected = nextStepChoice == choice
        return Button {
            EF.haptic()
            nextStepChoice = choice
            if choice == .review {
                onReviewAdjust()
            }
        } label: {
            VStack(spacing: EF.pt(4, scale: s)) {
                Image(systemName: choice.icon)
                    .font(.system(size: EF.pt(18, scale: s), weight: .semibold))
                    .foregroundStyle(choice.tint)

                Text(choice.title)
                    .font(EF.font(13, scale: s, weight: .heavy))
                    .foregroundStyle(EF.ink)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.78)

                Text(choice.subtitle)
                    .font(EF.font(11, scale: s, weight: .semibold))
                    .foregroundStyle(EF.muted)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
            }
            .padding(.horizontal, EF.pt(4, scale: s))
            .padding(.vertical, EF.pt(5, scale: s))
            .frame(maxWidth: .infinity, minHeight: EF.pt(58, scale: s))
            .background {
                Group {
                    if selected {
                        RoundedRectangle(cornerRadius: EF.pt(10, scale: s), style: .continuous)
                            .fill(choice.tint.opacity(0.10))
                            .overlay(
                                RoundedRectangle(cornerRadius: EF.pt(10, scale: s), style: .continuous)
                                    .stroke(choice.tint.opacity(0.45), lineWidth: 1)
                            )
                    } else {
                        innerPanelBackground(scale: s, cornerRadius: 10)
                    }
                }
            }
        }
        .buttonStyle(EFPressStyle())
    }

    private func syncNextStepChoice(for result: ActionResultChoice) {
        switch result {
        case .completed: nextStepChoice = .continueOriginal
        case .partial: nextStepChoice = .changeAction
        case .notCompleted: nextStepChoice = .lowerDifficulty
        }
    }

    // MARK: - Shared fields

    private func noteField(scale s: CGFloat, text: Binding<String>, placeholder: String) -> some View {
        ZStack(alignment: .bottomTrailing) {
            TextField(placeholder, text: text, axis: .vertical)
                .font(EF.font(14, scale: s, weight: .semibold))
                .foregroundStyle(EF.ink)
                .lineLimit(1...2)
                .padding(.horizontal, EF.pt(8, scale: s))
                .padding(.top, EF.pt(5, scale: s))
                .padding(.bottom, EF.pt(15, scale: s))
                .onChange(of: text.wrappedValue) { _, newValue in
                    if newValue.count > noteLimit {
                        text.wrappedValue = String(newValue.prefix(noteLimit))
                    }
                }

            Text("\(text.wrappedValue.count)/\(noteLimit)")
                .font(EF.font(11, scale: s, weight: .semibold))
                .foregroundStyle(EF.muted)
                .padding(.trailing, EF.pt(8, scale: s))
                .padding(.bottom, EF.pt(5, scale: s))
        }
        .frame(height: EF.pt(40, scale: s))
        .background {
            innerPanelBackground(scale: s, cornerRadius: 8)
        }
    }

    // MARK: - Footer

    private func saveButton(scale s: CGFloat) -> some View {
        Button {
            EF.haptic()
            onSave(executionFeedbackResult)
        } label: {
            HStack(spacing: EF.pt(6, scale: s)) {
                Text("✨")
                    .font(EF.font(14, scale: s))
                Text("保存反馈，优化计划")
                    .font(EF.font(18, scale: s, weight: .heavy))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, EF.pt(10, scale: s))
            .background {
                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.35, green: 0.68, blue: 0.98), EF.primaryDeep],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: EF.primary.opacity(0.32), radius: EF.pt(7, scale: s), y: EF.pt(3, scale: s))
            }
        }
        .buttonStyle(EFPressStyle())
    }

    private func nextStepButton(scale s: CGFloat) -> some View {
        Button {
            EF.haptic()
            if nextStepChoice == .review {
                onReviewAdjust()
            } else {
                onNextStep(executionFeedbackResult)
            }
        } label: {
            HStack(spacing: EF.pt(6, scale: s)) {
                Text("进入下一步")
                    .font(EF.font(17, scale: s, weight: .heavy))
                Image(systemName: "arrow.right")
                    .font(EF.font(14, scale: s, weight: .bold))
            }
            .foregroundStyle(EF.primary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, EF.pt(10, scale: s))
            .background {
                Capsule(style: .continuous)
                    .fill(EF.worryBarFill)
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(EF.primary.opacity(0.42), lineWidth: 1.5)
                    )
            }
        }
        .buttonStyle(EFPressStyle())
        .padding(.top, EF.pt(4, scale: s))
    }
}

#if DEBUG
#Preview("Execution Feedback") {
    InsightExecutionFeedbackPage(
        scale: 1,
        stepTitle: "写下今天最小一步 (5min)",
        onBack: { _ in },
        onSave: { _ in },
        onNextStep: { _ in },
        onReviewAdjust: {}
    )
}
#endif
