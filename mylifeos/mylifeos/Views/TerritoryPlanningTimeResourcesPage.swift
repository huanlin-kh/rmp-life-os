//
//  TerritoryPlanningTimeResourcesPage.swift
//  mylifeos
//
//  蓝图 · 领地规划 7/7 设置时间资源（判断蓝图能不能落地；设计稿 473pt；底图 5aa）
//

import SwiftUI
import UIKit

// MARK: - Tokens

private enum TPTR {
    static let refW: CGFloat = 473
    static let pageBg = "5aa"
    static let sectionClock = "83a7"
    static let tipMascot = "981"

    static let progressGreen = Color(red: 0.24, green: 0.88, blue: 0.42)
    static let progressMuted = Color.white.opacity(0.38)
    static let progressLineMuted = Color.white.opacity(0.28)
    static let heroTitle = Color.white
    static let heroSub = Color.white.opacity(0.88)
    static let cardInk = Color(red: 0.12, green: 0.14, blue: 0.18)
    static let cardSub = Color(red: 0.45, green: 0.48, blue: 0.52)
    static let accent = Color(red: 0.13, green: 0.45, blue: 0.92)
    static let accentLight = Color(red: 0.30, green: 0.57, blue: 0.97)
    static let recommendInk = Color(red: 0.18, green: 0.48, blue: 0.92)
    static let selectFill = Color(red: 0.93, green: 0.97, blue: 1.0)
    static let tileFill = Color.white
    static let tileStroke = Color(red: 0.90, green: 0.91, blue: 0.94)
    static let tipInk = Color(red: 0.22, green: 0.48, blue: 0.88)
    static let tipSubInk = Color(red: 0.45, green: 0.52, blue: 0.58)
    static let tipFill = Color(red: 0.94, green: 0.97, blue: 1.0)
    static let backCircle = Color.black.opacity(0.28)

    static let topRowBelowSafe: CGFloat = 2
    static let progressBelowBackRow: CGFloat = 6
    static let heroTitleBelowProgress: CGFloat = 10
    static let heroTitleFont: CGFloat = 28
    static let heroSubFont: CGFloat = 13
    static let heroTextBlockHeight: CGFloat = 96
    static let pageBgOffsetY: CGFloat = -20
    /// 白面板略靠下，露出底图时钟塔建筑
    static let cardTopScreenRatio: CGFloat = 0.38
    static let cardTopFineTune: CGFloat = 0
    static let mainPanelRadius: CGFloat = 22
    static let tileRadius: CGFloat = 12
    static let tileIconSize: CGFloat = 52
    static let tileTitleFont: CGFloat = 14
    static let tileSubFont: CGFloat = 11
    static let tileCompactHeight: CGFloat = 100
    static let sectionClockSize: CGFloat = 44
    static let sectionTitleFont: CGFloat = 17
    static let sectionSubFont: CGFloat = 13
    static let tipMascotSize: CGFloat = 48
    static let tipFont: CGFloat = 13

    static func s(_ width: CGFloat) -> CGFloat { max(width / refW, 0.82) }
    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }
}

private struct TPTRPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.78), value: configuration.isPressed)
    }
}

private struct DailyTimeTileOption: Identifiable, Equatable {
    let id: String
    let title: String
    let subtitle: String
    let imageAsset: String

    static let catalog: [DailyTimeTileOption] = TerritoryPlanningActionResources.dailyTimeCatalog.map {
        DailyTimeTileOption(
            id: $0.id,
            title: $0.title,
            subtitle: $0.subtitle,
            imageAsset: imageAsset(for: $0.id)
        )
    }

    private static func imageAsset(for id: String) -> String {
        switch id {
        case "under30": return "14e"
        case "30to60": return "511"
        case "1to2": return "556"
        case "2plus": return "b05"
        default: return "14e"
        }
    }
}

// MARK: - Page

struct TerritoryPlanningTimeResourcesPage: View {
    @Binding var selectedOptionId: String
    @Binding var customTimeDraft: String
    @Binding var actionResources: TerritoryPlanningActionResources
    var currentStep: Int = 7
    var totalSteps: Int = 7
    let onBack: () -> Void
    let onConfirm: () -> Void

    @State private var useCustomDaily = false
    @FocusState private var focusedField: ResourceField?

    private enum ResourceField: Hashable {
        case dailyCustom
        case weeklyCustom
        case budgetCustom
        case helpCustom
        case assetsCustom
        case deadline
    }

    private static let dailyCustomPlaceholder = "例如：每天 2 小时"
    private static let weeklyCustomPlaceholder = "例如：工作日每天，周末休息"
    private static let budgetCustomPlaceholder = "例如：每月最多 500 元工具费"
    private static let helpCustomPlaceholder = "例如：设计朋友偶尔帮忙"
    private static let assetsCustomPlaceholder = "例如：已有 UI 稿；开发靠 Cursor/Codex"
    private static let deadlinePlaceholder = "例如：6 月 30 日前完成内测"

    private var resolvedDailyTimeLabel: String? {
        if useCustomDaily || selectedOptionId == "custom" {
            let t = customTimeDraft.trimmingCharacters(in: .whitespacesAndNewlines)
            return t.isEmpty ? nil : t
        }
        return DailyTimeTileOption.catalog.first(where: { $0.id == selectedOptionId })?.title
    }

    var body: some View {
        let w = UIScreen.main.bounds.width
        let s = TPTR.s(w)

        GeometryReader { geo in
            let safeTop = max(geo.safeAreaInsets.top, AppSafeAreaInset.keyWindowTop())
            let safeBottom = max(geo.safeAreaInsets.bottom, AppSafeAreaInset.keyWindowBottom())
            let cardsTop = geo.size.height * TPTR.cardTopScreenRatio + TPTR.pt(TPTR.cardTopFineTune, scale: s)
            let footerH = TPTR.pt(50 + 8 + 28 + 8, scale: s) + max(safeBottom, TPTR.pt(8, scale: s))
            let panelMaxH = max(TPTR.pt(280, scale: s), geo.size.height - cardsTop - footerH)

            ZStack(alignment: .top) {
                fullPageBackground(width: geo.size.width, height: geo.size.height, scale: s)

                VStack(spacing: 0) {
                    topChromeColumn(scale: s, safeTop: safeTop, width: geo.size.width)
                    heroTitleBlock(scale: s, width: geo.size.width)
                    Spacer(minLength: 0)
                }

                VStack(spacing: TPTR.pt(10, scale: s)) {
                    Spacer(minLength: cardsTop)

                    resourcesPanel(scale: s, width: geo.size.width, maxHeight: panelMaxH)

                    confirmButton(scale: s)

                    Button(action: onBack) {
                        Text("上一步：识别障碍")
                            .font(.system(size: TPTR.pt(13, scale: s), weight: .semibold))
                            .foregroundStyle(TPTR.accent)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, TPTR.pt(2, scale: s))
                }
                .padding(.horizontal, TPTR.pt(14, scale: s))
                .padding(.bottom, max(safeBottom, TPTR.pt(8, scale: s)))
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea(.container, edges: [.top, .bottom])
        .onAppear {
            if selectedOptionId == "custom" {
                useCustomDaily = true
            }
        }
    }

    // MARK: Background

    private func fullPageBackground(width: CGFloat, height: CGFloat, scale s: CGFloat) -> some View {
        let offsetY = TPTR.pt(TPTR.pageBgOffsetY, scale: s)
        return Group {
            if UIImage(named: TPTR.pageBg) != nil {
                Image(TPTR.pageBg)
                    .renderingMode(.original)
                    .interpolation(.high)
                    .resizable()
                    .scaledToFill()
                    .frame(width: width, height: width * (1844.0 / 853.0))
                    .offset(y: offsetY)
            } else {
                LinearGradient(
                    colors: [
                        Color(red: 0.38, green: 0.78, blue: 0.98),
                        Color(red: 0.96, green: 0.88, blue: 0.62),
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

    // MARK: Chrome

    private func topChromeColumn(scale s: CGFloat, safeTop: CGFloat, width: CGFloat) -> some View {
        VStack(spacing: TPTR.pt(TPTR.progressBelowBackRow, scale: s)) {
            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: TPTR.pt(16, scale: s), weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: TPTR.pt(36, scale: s), height: TPTR.pt(36, scale: s))
                        .background(Circle().fill(TPTR.backCircle))
                }
                .buttonStyle(.plain)
                Spacer(minLength: 0)
            }

            VStack(spacing: TPTR.pt(6, scale: s)) {
                Text("\(currentStep)/\(totalSteps) 设置时间资源")
                    .font(.system(size: TPTR.pt(15, scale: s), weight: .semibold))
                    .foregroundStyle(.white)
                segmentedProgress(scale: s)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, TPTR.pt(14, scale: s))
        .padding(.top, safeTop + TPTR.pt(TPTR.topRowBelowSafe, scale: s))
        .frame(width: width)
    }

    private func segmentedProgress(scale s: CGFloat) -> some View {
        HStack(spacing: 0) {
            ForEach(1 ... totalSteps, id: \.self) { step in
                HStack(spacing: 0) {
                    Circle()
                        .fill(step <= currentStep ? TPTR.progressGreen : TPTR.progressMuted)
                        .frame(
                            width: TPTR.pt(step == currentStep ? 8 : 6, scale: s),
                            height: TPTR.pt(step == currentStep ? 8 : 6, scale: s)
                        )
                    if step < totalSteps {
                        Rectangle()
                            .fill(step < currentStep ? TPTR.progressGreen : TPTR.progressLineMuted)
                            .frame(width: TPTR.pt(14, scale: s), height: TPTR.pt(2, scale: s))
                    }
                }
            }
        }
    }

    private func heroTitleBlock(scale s: CGFloat, width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TPTR.pt(5, scale: s)) {
            Text("设置时间资源")
                .font(.system(size: TPTR.pt(TPTR.heroTitleFont, scale: s), weight: .heavy))
                .foregroundStyle(TPTR.heroTitle)
                .fixedSize(horizontal: false, vertical: true)
            Text("这一步判断蓝图能不能落地。按你真实能投入的时间、预算和素材来排程。")
                .font(.system(size: TPTR.pt(TPTR.heroSubFont, scale: s), weight: .semibold))
                .foregroundStyle(TPTR.heroSub)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, TPTR.pt(14, scale: s))
        .padding(.top, TPTR.pt(TPTR.heroTitleBelowProgress, scale: s))
        .frame(width: width, height: TPTR.pt(TPTR.heroTextBlockHeight, scale: s), alignment: .topLeading)
    }

    // MARK: Panel

    private func resourcesPanel(scale s: CGFloat, width: CGFloat, maxHeight: CGFloat) -> some View {
        let panelR = TPTR.pt(TPTR.mainPanelRadius, scale: s)
        let innerW = width - TPTR.pt(28, scale: s) - TPTR.pt(24, scale: s)
        let tileGap = TPTR.pt(6, scale: s)
        let tileW = max(TPTR.pt(68, scale: s), (innerW - tileGap * 3) / 4)

        return ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: TPTR.pt(14, scale: s)) {
                dailyTimeSection(scale: s, tileWidth: tileW, tileGap: tileGap)
                chipSection(
                    title: "每周能投入几天？",
                    subtitle: "决定每周推进节奏",
                    catalog: TerritoryPlanningActionResources.weeklyDaysCatalog,
                    selectedId: $actionResources.weeklyDaysOptionId,
                    customNote: $actionResources.weeklyDaysNote,
                    customField: .weeklyCustom,
                    placeholder: Self.weeklyCustomPlaceholder,
                    scale: s
                )
                chipSection(
                    title: "是否有预算？",
                    subtitle: "工具、外包、推广等可花多少",
                    catalog: TerritoryPlanningActionResources.budgetCatalog,
                    selectedId: $actionResources.budgetOptionId,
                    customNote: $actionResources.budgetNote,
                    customField: .budgetCustom,
                    placeholder: Self.budgetCustomPlaceholder,
                    scale: s
                )
                chipSection(
                    title: "是否有人帮忙？",
                    subtitle: "设计、运营、测试等协作支持",
                    catalog: TerritoryPlanningActionResources.helpCatalog,
                    selectedId: $actionResources.helpOptionId,
                    customNote: $actionResources.helpNote,
                    customField: .helpCustom,
                    placeholder: Self.helpCustomPlaceholder,
                    scale: s
                )
                chipSection(
                    title: "是否有现成素材？",
                    subtitle: "UI、代码、内容、工具等已有积累",
                    catalog: TerritoryPlanningActionResources.assetsCatalog,
                    selectedId: $actionResources.assetsOptionId,
                    customNote: $actionResources.assetsNote,
                    customField: .assetsCustom,
                    placeholder: Self.assetsCustomPlaceholder,
                    scale: s
                )
                deadlineSection(scale: s)
                tipRow(scale: s)
            }
            .padding(.horizontal, TPTR.pt(12, scale: s))
            .padding(.vertical, TPTR.pt(14, scale: s))
        }
        .frame(maxWidth: width - TPTR.pt(28, scale: s))
        .frame(maxHeight: maxHeight)
        .background(
            RoundedRectangle(cornerRadius: panelR, style: .continuous)
                .fill(Color.white)
                .shadow(color: .black.opacity(0.08), radius: TPTR.pt(10, scale: s), y: TPTR.pt(4, scale: s))
        )
    }

    private func dailyTimeSection(scale s: CGFloat, tileWidth: CGFloat, tileGap: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TPTR.pt(10, scale: s)) {
            sectionHeader(
                scale: s,
                title: "每天能投入多久？",
                subtitle: "必填 · 蓝图会按这个时长排关键动作",
                badge: "建议 1-3 小时/天"
            )

            HStack(alignment: .top, spacing: tileGap) {
                ForEach(DailyTimeTileOption.catalog) { option in
                    dailyTimeTile(option, scale: s, tileWidth: tileWidth)
                }
            }

            customDailyRow(scale: s)
        }
    }

    private func sectionHeader(scale s: CGFloat, title: String, subtitle: String, badge: String? = nil) -> some View {
        HStack(alignment: .top, spacing: TPTR.pt(8, scale: s)) {
            Group {
                if UIImage(named: TPTR.sectionClock) != nil {
                    Image(TPTR.sectionClock)
                        .resizable()
                        .scaledToFit()
                } else {
                    Image(systemName: "clock.fill")
                        .font(.system(size: TPTR.pt(16, scale: s), weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: TPTR.pt(32, scale: s), height: TPTR.pt(32, scale: s))
                        .background(Circle().fill(LinearGradient(colors: [TPTR.accentLight, TPTR.accent], startPoint: .topLeading, endPoint: .bottomTrailing)))
                }
            }
            .frame(width: TPTR.pt(TPTR.sectionClockSize, scale: s), height: TPTR.pt(TPTR.sectionClockSize, scale: s))

            VStack(alignment: .leading, spacing: TPTR.pt(2, scale: s)) {
                Text(title)
                    .font(.system(size: TPTR.pt(TPTR.sectionTitleFont, scale: s), weight: .heavy))
                    .foregroundStyle(TPTR.cardInk)
                Text(subtitle)
                    .font(.system(size: TPTR.pt(TPTR.sectionSubFont, scale: s), weight: .medium))
                    .foregroundStyle(TPTR.cardSub)
            }

            Spacer(minLength: TPTR.pt(4, scale: s))

            if let badge {
                Text(badge)
                    .font(.system(size: TPTR.pt(12, scale: s), weight: .semibold))
                    .foregroundStyle(TPTR.recommendInk)
                    .multilineTextAlignment(.trailing)
            }
        }
    }

    private func dailyTimeTile(_ option: DailyTimeTileOption, scale s: CGFloat, tileWidth: CGFloat) -> some View {
        let selected = !useCustomDaily && selectedOptionId == option.id
        let tileR = TPTR.pt(TPTR.tileRadius, scale: s)

        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            useCustomDaily = false
            selectedOptionId = option.id
            focusedField = nil
        } label: {
            ZStack(alignment: .topTrailing) {
                VStack(spacing: TPTR.pt(2, scale: s)) {
                    Group {
                        if UIImage(named: option.imageAsset) != nil {
                            Image(option.imageAsset)
                                .resizable()
                                .scaledToFit()
                        } else {
                            Image(systemName: "clock")
                                .font(.system(size: TPTR.pt(24, scale: s)))
                                .foregroundStyle(TPTR.accent)
                        }
                    }
                    .frame(width: TPTR.pt(TPTR.tileIconSize, scale: s), height: TPTR.pt(TPTR.tileIconSize, scale: s))

                    Text(option.title)
                        .font(.system(size: TPTR.pt(TPTR.tileTitleFont, scale: s), weight: .heavy))
                        .foregroundStyle(TPTR.cardInk)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.72)
                        .frame(maxWidth: .infinity)

                    Text(option.subtitle)
                        .font(.system(size: TPTR.pt(TPTR.tileSubFont, scale: s), weight: .semibold))
                        .foregroundStyle(TPTR.cardSub)
                        .multilineTextAlignment(.center)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                }
                .padding(.horizontal, TPTR.pt(3, scale: s))
                .padding(.vertical, TPTR.pt(5, scale: s))
                .frame(width: tileWidth, height: TPTR.pt(TPTR.tileCompactHeight, scale: s))
                .background(RoundedRectangle(cornerRadius: tileR, style: .continuous).fill(selected ? TPTR.selectFill : TPTR.tileFill))
                .overlay(RoundedRectangle(cornerRadius: tileR, style: .continuous).stroke(selected ? TPTR.accent : TPTR.tileStroke, lineWidth: TPTR.pt(selected ? 2 : 1, scale: s)))

                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: TPTR.pt(14, scale: s), weight: .bold))
                        .foregroundStyle(TPTR.accent)
                        .background(Circle().fill(Color.white).padding(TPTR.pt(1, scale: s)))
                        .offset(x: TPTR.pt(3, scale: s), y: TPTR.pt(-3, scale: s))
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func customDailyRow(scale s: CGFloat) -> some View {
        let rowR = TPTR.pt(TPTR.tileRadius, scale: s)
        let customSelected = useCustomDaily || selectedOptionId == "custom"

        return VStack(spacing: TPTR.pt(8, scale: s)) {
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                useCustomDaily = true
                selectedOptionId = "custom"
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                    focusedField = .dailyCustom
                }
            } label: {
                HStack(spacing: TPTR.pt(8, scale: s)) {
                    Image(systemName: "pencil")
                        .font(.system(size: TPTR.pt(14, scale: s), weight: .semibold))
                        .foregroundStyle(TPTR.accent)
                    Text("自定义每日时长")
                        .font(.system(size: TPTR.pt(14, scale: s), weight: .heavy))
                        .foregroundStyle(TPTR.cardInk)
                    Spacer(minLength: 0)
                    if customSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: TPTR.pt(16, scale: s), weight: .bold))
                            .foregroundStyle(TPTR.accent)
                    }
                }
                .padding(.horizontal, TPTR.pt(12, scale: s))
                .padding(.vertical, TPTR.pt(10, scale: s))
                .background(RoundedRectangle(cornerRadius: rowR, style: .continuous).fill(customSelected ? TPTR.selectFill : Color(red: 0.97, green: 0.98, blue: 1.0)))
                .overlay(RoundedRectangle(cornerRadius: rowR, style: .continuous).stroke(customSelected ? TPTR.accent : TPTR.tileStroke, lineWidth: TPTR.pt(customSelected ? 2 : 1, scale: s)))
            }
            .buttonStyle(.plain)

            if customSelected {
                resourceTextField(
                    text: $customTimeDraft,
                    placeholder: Self.dailyCustomPlaceholder,
                    field: .dailyCustom,
                    scale: s
                )
                .onChange(of: customTimeDraft) { _, newValue in
                    let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    useCustomDaily = true
                    selectedOptionId = "custom"
                }
            }
        }
    }

    private func chipSection(
        title: String,
        subtitle: String,
        catalog: [TerritoryPlanningResourceChoice],
        selectedId: Binding<String>,
        customNote: Binding<String>,
        customField: ResourceField,
        placeholder: String,
        scale s: CGFloat
    ) -> some View {
        let chipOptions = catalog.filter { $0.id != "custom" }
        let isCustom = selectedId.wrappedValue == "custom"

        return VStack(alignment: .leading, spacing: TPTR.pt(8, scale: s)) {
            VStack(alignment: .leading, spacing: TPTR.pt(2, scale: s)) {
                Text(title)
                    .font(.system(size: TPTR.pt(TPTR.sectionTitleFont, scale: s), weight: .heavy))
                    .foregroundStyle(TPTR.cardInk)
                Text(subtitle)
                    .font(.system(size: TPTR.pt(TPTR.sectionSubFont, scale: s), weight: .medium))
                    .foregroundStyle(TPTR.cardSub)
            }

            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: TPTR.pt(6, scale: s)), GridItem(.flexible(), spacing: TPTR.pt(6, scale: s))],
                spacing: TPTR.pt(6, scale: s)
            ) {
                ForEach(chipOptions) { option in
                    chipButton(option: option, selectedId: selectedId, scale: s)
                }
                chipButton(
                    option: .init(id: "custom", title: "自定义", subtitle: ""),
                    selectedId: selectedId,
                    scale: s,
                    onSelect: {
                        selectedId.wrappedValue = "custom"
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                            focusedField = customField
                        }
                    }
                )
            }

            if isCustom {
                resourceTextField(text: customNote, placeholder: placeholder, field: customField, scale: s)
            }
        }
    }

    private func chipButton(
        option: TerritoryPlanningResourceChoice,
        selectedId: Binding<String>,
        scale s: CGFloat,
        onSelect: (() -> Void)? = nil
    ) -> some View {
        let selected = selectedId.wrappedValue == option.id
        let chipR = TPTR.pt(10, scale: s)

        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            if let onSelect {
                onSelect()
            } else {
                selectedId.wrappedValue = option.id
                focusedField = nil
            }
        } label: {
            Text(option.title)
                .font(.system(size: TPTR.pt(13, scale: s), weight: .semibold))
                .foregroundStyle(selected ? TPTR.accent : TPTR.cardInk)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
                .padding(.horizontal, TPTR.pt(8, scale: s))
                .padding(.vertical, TPTR.pt(10, scale: s))
                .frame(maxWidth: .infinity, minHeight: TPTR.pt(40, scale: s))
                .background(RoundedRectangle(cornerRadius: chipR, style: .continuous).fill(selected ? TPTR.selectFill : Color(red: 0.97, green: 0.98, blue: 1.0)))
                .overlay(RoundedRectangle(cornerRadius: chipR, style: .continuous).stroke(selected ? TPTR.accent : TPTR.tileStroke, lineWidth: TPTR.pt(selected ? 2 : 1, scale: s)))
        }
        .buttonStyle(.plain)
    }

    private func deadlineSection(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TPTR.pt(8, scale: s)) {
            VStack(alignment: .leading, spacing: TPTR.pt(2, scale: s)) {
                Text("截止日期是什么？")
                    .font(.system(size: TPTR.pt(TPTR.sectionTitleFont, scale: s), weight: .heavy))
                    .foregroundStyle(TPTR.cardInk)
                Text("选填 · 有明确节点时填写")
                    .font(.system(size: TPTR.pt(TPTR.sectionSubFont, scale: s), weight: .medium))
                    .foregroundStyle(TPTR.cardSub)
            }
            resourceTextField(
                text: $actionResources.deadlineNote,
                placeholder: Self.deadlinePlaceholder,
                field: .deadline,
                scale: s
            )
        }
    }

    private func resourceTextField(
        text: Binding<String>,
        placeholder: String,
        field: ResourceField,
        scale s: CGFloat
    ) -> some View {
        TextField(
            "",
            text: text,
            prompt: Text(placeholder).foregroundStyle(TPTR.cardSub.opacity(0.85))
        )
        .font(.system(size: TPTR.pt(14, scale: s), weight: .medium))
        .foregroundStyle(TPTR.cardInk)
        .padding(.horizontal, TPTR.pt(12, scale: s))
        .padding(.vertical, TPTR.pt(10, scale: s))
        .background(RoundedRectangle(cornerRadius: TPTR.pt(10, scale: s), style: .continuous).fill(Color(red: 0.96, green: 0.97, blue: 0.99)))
        .overlay(RoundedRectangle(cornerRadius: TPTR.pt(10, scale: s), style: .continuous).stroke(TPTR.accent.opacity(focusedField == field ? 0.35 : 0.18), lineWidth: 1))
        .focused($focusedField, equals: field)
    }

    private func tipRow(scale s: CGFloat) -> some View {
        HStack(alignment: .center, spacing: TPTR.pt(8, scale: s)) {
            Group {
                if UIImage(named: TPTR.tipMascot) != nil {
                    Image(TPTR.tipMascot)
                        .resizable()
                        .scaledToFit()
                } else {
                    Image(systemName: "cloud.fill")
                        .font(.system(size: TPTR.pt(24, scale: s)))
                        .foregroundStyle(TPTR.accent.opacity(0.8))
                }
            }
            .frame(width: TPTR.pt(TPTR.tipMascotSize, scale: s), height: TPTR.pt(TPTR.tipMascotSize, scale: s))

            Text("蓝图会按你真实能投入的资源来排程，宁可用力少也不画大饼。")
                .font(.system(size: TPTR.pt(TPTR.tipFont, scale: s), weight: .semibold))
                .foregroundStyle(TPTR.tipInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, TPTR.pt(12, scale: s))
        .padding(.vertical, TPTR.pt(12, scale: s))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: TPTR.pt(14, scale: s), style: .continuous).fill(TPTR.tipFill))
    }

    // MARK: Footer

    private func confirmButton(scale s: CGFloat) -> some View {
        let enabled = resolvedDailyTimeLabel != nil
        return Button {
            guard resolvedDailyTimeLabel != nil else { return }
            UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.9)
            onConfirm()
        } label: {
            HStack(spacing: TPTR.pt(8, scale: s)) {
                Text("确认资源，生成蓝图")
                    .font(.system(size: TPTR.pt(16, scale: s), weight: .heavy))
                Image(systemName: "arrow.right")
                    .font(.system(size: TPTR.pt(14, scale: s), weight: .bold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: TPTR.pt(50, scale: s))
            .background(
                RoundedRectangle(cornerRadius: TPTR.pt(14, scale: s), style: .continuous)
                    .fill(LinearGradient(colors: [TPTR.accentLight, TPTR.accent], startPoint: .top, endPoint: .bottom))
            )
            .shadow(color: TPTR.accent.opacity(enabled ? 0.28 : 0), radius: TPTR.pt(8, scale: s), y: TPTR.pt(4, scale: s))
        }
        .buttonStyle(TPTRPressStyle())
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.55)
    }
}

#if DEBUG
#Preview("设置时间资源 7/7") {
    TerritoryPlanningTimeResourcesPage(
        selectedOptionId: .constant("1to2"),
        customTimeDraft: .constant(""),
        actionResources: .constant(
            TerritoryPlanningActionResources(
                weeklyDaysOptionId: "4to5",
                budgetOptionId: "limited",
                assetsOptionId: "rich_ui",
                assetsNote: "开发靠 Cursor/Codex 辅助"
            )
        ),
        onBack: {},
        onConfirm: {}
    )
}
#endif
