//
//  TerritoryPlanningSetEndpointPage.swift
//  mylifeos
//
//  蓝图 · 领地规划 5/7 设定终点 = 完成证明（设计稿 473pt；全屏底图 0a34）
//

import SwiftUI
import UIKit

// MARK: - Tokens

private enum TSEP {
    static let refW: CGFloat = 473
    static let pageBg = "0a34"
    static let mascot = "50d1"

    static let progressGreen = Color(red: 0.24, green: 0.88, blue: 0.42)
    static let progressMuted = Color.white.opacity(0.38)
    static let heroTitle = Color.white
    static let heroSub = Color.white.opacity(0.88)
    static let cardInk = Color(red: 0.12, green: 0.14, blue: 0.18)
    static let cardSub = Color(red: 0.45, green: 0.48, blue: 0.52)
    static let primaryBlue = Color(red: 0.13, green: 0.45, blue: 0.92)
    static let primaryDisabled = Color(red: 0.72, green: 0.78, blue: 0.86)
    static let inputFill = Color(red: 0.96, green: 0.97, blue: 0.98)
    static let tipFill = Color.black.opacity(0.42)
    static let statusFill = Color.black.opacity(0.38)
    static let selectGreen = Color(red: 0.12, green: 0.72, blue: 0.42)

    /// 返回键行距刘海下缘
    static let topRowBelowSafe: CGFloat = 2
    /// 进度条在返回键下方（避开灵动岛）
    static let progressBelowBackRow: CGFloat = 6
    /// 进度与主标题间距
    static let heroTitleBelowProgress: CGFloat = 10
    /// 主标题区固定高度（仅文案，不含宠物）
    static let heroTextBlockHeight: CGFloat = 72
    static let mainPanelRadius: CGFloat = 18
    static let tileRadius: CGFloat = 12
    static let gridTileMinH: CGFloat = 70
    static let fullTileMinH: CGFloat = 120
    /// 宠物叠在山路左下，不挡右侧旗帜
    static let mascotTopBelowSafe: CGFloat = 228
    static let mascotSize: CGFloat = 60
    static let mascotMaxWidthRatio: CGFloat = 0.58
    /// 状态角标：右上，避开峰顶旗帜
    static let statusTopBelowSafe: CGFloat = 198
    /// 白卡片区从屏高比例起（一屏展示全部内容）
    static let cardsBandTopRatio: CGFloat = 0.30
    /// 0a34 微调：略下移底图，峰顶旗帜露在右侧
    static let pageBgOffsetY: CGFloat = -20

    static func s(_ width: CGFloat) -> CGFloat { max(width / refW, 0.82) }
    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }
}

private struct TSEPPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.78), value: configuration.isPressed)
    }
}

// MARK: - Models

private struct EndpointRecommendation: Identifiable, Equatable {
    let id: String
    let title: String
    let subtitle: String
    let successStandard: String
    let tags: [String]
    let tagColor: Color
    let tagBg: Color
    let sfSymbol: String
    let symbolColors: [Color]

    static let defaults: [EndpointRecommendation] = [
        .init(
            id: "product-proof",
            title: "10位真实用户完成一次完整体验并给出反馈",
            subtitle: "适合：产品最小闭环验证",
            successStandard: "至少10位非熟人用户走通核心流程并留下有效反馈",
            tags: ["可验收", "真实用户", "有效反馈"],
            tagColor: Color(red: 0.15, green: 0.42, blue: 0.82),
            tagBg: Color(red: 0.91, green: 0.96, blue: 1.0),
            sfSymbol: "person.2.fill",
            symbolColors: [Color(red: 0.30, green: 0.57, blue: 0.97), Color(red: 0.13, green: 0.38, blue: 0.92)]
        ),
        .init(
            id: "weight-proof",
            title: "90天内减重5kg",
            subtitle: "适合：可量化的身体目标",
            successStandard: "体重达到目标数值并有前后对比记录",
            tags: ["量化指标"],
            tagColor: Color(red: 0.12, green: 0.62, blue: 0.34),
            tagBg: Color(red: 0.90, green: 0.98, blue: 0.92),
            sfSymbol: "figure.run",
            symbolColors: [Color(red: 0.28, green: 0.72, blue: 0.42), Color(red: 0.18, green: 0.55, blue: 0.32)]
        ),
        .init(
            id: "english-proof",
            title: "完成100小时英语训练并完成一次10分钟英文表达",
            subtitle: "适合：技能型目标验收",
            successStandard: "累计100小时训练记录 + 一次10分钟英文表达录像或现场完成",
            tags: ["训练时长", "表达验收"],
            tagColor: Color(red: 0.82, green: 0.48, blue: 0.12),
            tagBg: Color(red: 1.0, green: 0.96, blue: 0.90),
            sfSymbol: "text.bubble.fill",
            symbolColors: [Color(red: 0.98, green: 0.78, blue: 0.18), Color(red: 0.92, green: 0.58, blue: 0.10)]
        ),
    ]

    static func aiRecommendations(from rawItems: [String]) -> [EndpointRecommendation] {
        let cleaned = rawItems
            .map(parseStructuredSuggestion)
            .filter { !$0.title.isEmpty }
            .reduce(into: [ParsedSuggestion]()) { result, item in
                guard !result.contains(where: { $0.title == item.title }) else { return }
                result.append(item)
            }

        guard !cleaned.isEmpty else { return [] }

        return cleaned.prefix(3).enumerated().map { index, item in
            let base = defaults[min(index, defaults.count - 1)]
            return EndpointRecommendation(
                id: "ai-\(index)-\(abs(item.title.hashValue))",
                title: item.title,
                subtitle: item.subtitle,
                successStandard: item.successStandard.isEmpty ? base.successStandard : item.successStandard,
                tags: index == 0 ? ["AI首推"] : base.tags,
                tagColor: base.tagColor,
                tagBg: base.tagBg,
                sfSymbol: base.sfSymbol,
                symbolColors: base.symbolColors
            )
        }
    }

    nonisolated private struct ParsedSuggestion {
        let title: String
        let subtitle: String
        let successStandard: String
    }

    nonisolated private static func parseStructuredSuggestion(_ raw: String) -> ParsedSuggestion {
        let parts = raw
            .split(separator: "｜")
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard let title = parts.first else {
            return ParsedSuggestion(title: "", subtitle: "", successStandard: "")
        }

        var subtitleParts: [String] = []
        var successStandard = ""
        for part in parts.dropFirst() {
            if let extracted = extractLabeledValue(part, labels: ["成功标准：", "成功标准:"]) {
                if successStandard.isEmpty { successStandard = extracted }
            } else if let extracted = extractLabeledValue(part, labels: ["适合：", "适合:"]) {
                subtitleParts.append("适合：\(extracted)")
            } else {
                subtitleParts.append(part)
            }
        }

        return ParsedSuggestion(
            title: title,
            subtitle: subtitleParts.joined(separator: "｜"),
            successStandard: successStandard
        )
    }

    nonisolated private static func extractLabeledValue(_ raw: String, labels: [String]) -> String? {
        for label in labels where raw.hasPrefix(label) {
            let value = String(raw.dropFirst(label.count))
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return value.isEmpty ? nil : value
        }
        return nil
    }
}

// MARK: - Page

struct TerritoryPlanningSetEndpointPage: View {
    let territoryName: String
    var currentStep: Int = 5
    var totalSteps: Int = 7
    var specificGoal: String = ""
    var aiSuggestedEndpointTitles: [String] = []
    let onBack: () -> Void
    let onConfirm: (String) -> Void

    @State private var recommendations: [EndpointRecommendation] = EndpointRecommendation.defaults
    @State private var selectedId: String? = EndpointRecommendation.defaults.first?.id
    @State private var customDraft: String = ""
    @State private var useCustom: Bool = false
    @FocusState private var customFocused: Bool

    private var resolvedEndpoint: String? {
        if useCustom {
            let t = customDraft.trimmingCharacters(in: .whitespacesAndNewlines)
            return t.isEmpty ? nil : t
        }
        guard let id = selectedId,
              let item = recommendations.first(where: { $0.id == id }) else { return nil }
        return item.title
    }

    private var primaryRecommendation: EndpointRecommendation {
        recommendations.first ?? EndpointRecommendation.defaults[0]
    }

    private var alternativeRecommendations: [EndpointRecommendation] {
        Array(recommendations.dropFirst().prefix(2))
    }

    private var selectedRecommendation: EndpointRecommendation? {
        guard !useCustom, let id = selectedId else { return nil }
        return recommendations.first { $0.id == id }
    }

    private var resolvedSuccessStandards: [String] {
        let endpoint = resolvedEndpoint?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !endpoint.isEmpty else { return [] }

        if let rec = selectedRecommendation {
            let standard = rec.successStandard.trimmingCharacters(in: .whitespacesAndNewlines)
            if !standard.isEmpty {
                return Array(successStandardLines(from: standard).prefix(3))
            }
        }

        return inferredSuccessStandards(from: endpoint)
    }

    var body: some View {
        let w = UIScreen.main.bounds.width
        let s = TSEP.s(w)

        GeometryReader { geo in
            let safeTop = max(geo.safeAreaInsets.top, AppSafeAreaInset.keyWindowTop())
            let safeBottom = max(geo.safeAreaInsets.bottom, AppSafeAreaInset.keyWindowBottom())
            let headerH = safeTop
                + TSEP.pt(TSEP.topRowBelowSafe + 36 + TSEP.progressBelowBackRow + 36 + TSEP.heroTitleBelowProgress + TSEP.heroTextBlockHeight, scale: s)
            let cardsTop = max(headerH + TSEP.pt(12, scale: s), geo.size.height * TSEP.cardsBandTopRatio)
            ZStack(alignment: .top) {
                fullPageBackground(width: geo.size.width, height: geo.size.height, scale: s)

                VStack(spacing: 0) {
                    topChromeColumn(scale: s, safeTop: safeTop, width: geo.size.width)
                    heroTitleBlock(scale: s, width: geo.size.width)
                    Spacer(minLength: 0)
                }

                mascotOverlay(scale: s, safeTop: safeTop, screenWidth: geo.size.width)
                statusBadgeOverlay(scale: s, safeTop: safeTop, screenWidth: geo.size.width)

                VStack(spacing: TSEP.pt(6, scale: s)) {
                    Spacer(minLength: max(0, cardsTop - headerH))

                    aiRecommendCard(scale: s)

                    endpointPreview(scale: s)
                    confirmButton(scale: s)
                }
                .padding(.horizontal, TSEP.pt(14, scale: s))
                .padding(.bottom, max(safeBottom, TSEP.pt(8, scale: s)))
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea(.container, edges: [.top, .bottom])
        .onAppear(perform: applyAISuggestionsIfNeeded)
        .onChange(of: aiSuggestedEndpointTitles) { _, _ in
            applyAISuggestionsIfNeeded()
        }
    }

    // MARK: Background

    private func fullPageBackground(width: CGFloat, height: CGFloat, scale s: CGFloat) -> some View {
        let offsetY = TSEP.pt(TSEP.pageBgOffsetY, scale: s)
        return Group {
            if UIImage(named: TSEP.pageBg) != nil {
                Image(TSEP.pageBg)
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

    // MARK: Top

    private func topChromeColumn(scale s: CGFloat, safeTop: CGFloat, width: CGFloat) -> some View {
        VStack(spacing: TSEP.pt(TSEP.progressBelowBackRow, scale: s)) {
            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: TSEP.pt(16, scale: s), weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: TSEP.pt(36, scale: s), height: TSEP.pt(36, scale: s))
                        .background(Circle().fill(Color.black.opacity(0.28)))
                }
                .buttonStyle(.plain)
                Spacer(minLength: 0)
            }

            VStack(spacing: TSEP.pt(6, scale: s)) {
                Text("\(currentStep)/\(totalSteps) 设定终点")
                    .font(.system(size: TSEP.pt(15, scale: s), weight: .semibold))
                    .foregroundStyle(.white)
                HStack(spacing: TSEP.pt(6, scale: s)) {
                    ForEach(1 ... totalSteps, id: \.self) { step in
                        Circle()
                            .fill(step == currentStep ? TSEP.progressGreen : TSEP.progressMuted)
                            .frame(
                                width: TSEP.pt(step == currentStep ? 8 : 6, scale: s),
                                height: TSEP.pt(step == currentStep ? 8 : 6, scale: s)
                            )
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, TSEP.pt(14, scale: s))
        .padding(.top, safeTop + TSEP.pt(TSEP.topRowBelowSafe, scale: s))
        .frame(width: width)
    }

    private func heroTitleBlock(scale s: CGFloat, width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: TSEP.pt(5, scale: s)) {
            Text("怎么证明目标完成了？")
                .font(.system(size: TSEP.pt(24, scale: s), weight: .heavy))
                .foregroundStyle(TSEP.heroTitle)
            Text("终点不是目标本身")
                .font(.system(size: TSEP.pt(13, scale: s), weight: .semibold))
                .foregroundStyle(TSEP.heroSub)
            Text("终点是：可验收的完成证明")
                .font(.system(size: TSEP.pt(13, scale: s), weight: .semibold))
                .foregroundStyle(TSEP.heroSub)
        }
        .padding(.horizontal, TSEP.pt(14, scale: s))
        .padding(.top, TSEP.pt(TSEP.heroTitleBelowProgress, scale: s))
        .frame(width: width, height: TSEP.pt(TSEP.heroTextBlockHeight, scale: s), alignment: .topLeading)
    }

    private func mascotOverlay(scale s: CGFloat, safeTop: CGFloat, screenWidth: CGFloat) -> some View {
        HStack(alignment: .bottom, spacing: TSEP.pt(6, scale: s)) {
            mascotBubble(scale: s)
            Spacer(minLength: 0)
        }
        .frame(width: screenWidth * TSEP.mascotMaxWidthRatio, alignment: .leading)
        .padding(.leading, TSEP.pt(14, scale: s))
        .padding(.top, safeTop + TSEP.pt(TSEP.mascotTopBelowSafe, scale: s))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .allowsHitTesting(false)
    }

    private func statusBadgeOverlay(scale s: CGFloat, safeTop: CGFloat, screenWidth: CGFloat) -> some View {
        Text(resolvedEndpoint == nil ? "完成证明 / 尚未设定" : "完成证明 / 已设定")
            .font(.system(size: TSEP.pt(11, scale: s), weight: .semibold))
            .foregroundStyle(.white.opacity(0.92))
            .padding(.horizontal, TSEP.pt(10, scale: s))
            .padding(.vertical, TSEP.pt(5, scale: s))
            .background(Capsule(style: .continuous).fill(TSEP.statusFill))
            .padding(.trailing, TSEP.pt(14, scale: s))
            .padding(.top, safeTop + TSEP.pt(TSEP.statusTopBelowSafe, scale: s))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            .allowsHitTesting(false)
    }

    private func mascotBubble(scale s: CGFloat) -> some View {
        let mascotSide = TSEP.pt(TSEP.mascotSize, scale: s)
        return HStack(alignment: .bottom, spacing: TSEP.pt(6, scale: s)) {
            Group {
                if UIImage(named: TSEP.mascot) != nil {
                    Image(TSEP.mascot)
                        .resizable()
                        .scaledToFit()
                } else {
                    Image(systemName: "cloud.fill")
                        .font(.system(size: TSEP.pt(48, scale: s)))
                        .foregroundStyle(.white.opacity(0.9))
                }
            }
            .frame(width: mascotSide, height: mascotSide)

            VStack(alignment: .leading, spacing: TSEP.pt(2, scale: s)) {
                Text("终点不是目标本身~")
                Text("要写怎么证明完成了")
                Text("例如：10位用户完整体验")
            }
            .font(.system(size: TSEP.pt(11, scale: s), weight: .semibold))
            .foregroundStyle(TSEP.cardInk)
            .lineLimit(1)
            .minimumScaleFactor(0.82)
            .padding(.horizontal, TSEP.pt(9, scale: s))
            .padding(.vertical, TSEP.pt(8, scale: s))
            .background(
                RoundedRectangle(cornerRadius: TSEP.pt(12, scale: s), style: .continuous)
                    .fill(Color.white)
            )
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: AI Card

    private func aiRecommendCard(scale s: CGFloat) -> some View {
        let panelR = TSEP.pt(TSEP.mainPanelRadius, scale: s)
        return VStack(alignment: .leading, spacing: TSEP.pt(8, scale: s)) {
            Text("AI 推荐完成证明")
                .font(.system(size: TSEP.pt(16, scale: s), weight: .heavy))
                .foregroundStyle(TSEP.cardInk)

            Text("基于你选择的路径，推荐可验收的终点")
                .font(.system(size: TSEP.pt(11, scale: s), weight: .medium))
                .foregroundStyle(TSEP.cardSub)

            primaryRecommendTile(primaryRecommendation, scale: s)

            HStack(spacing: TSEP.pt(7, scale: s)) {
                ForEach(alternativeRecommendations) { item in
                    alternativeRecommendTile(item, scale: s)
                }
            }

            customEndpointEntry(scale: s)
        }
        .padding(.horizontal, TSEP.pt(10, scale: s))
        .padding(.vertical, TSEP.pt(10, scale: s))
        .background {
            InsightPanelChrome.mainCardBackground(cornerRadius: panelR, scale: s)
        }
    }

    private func primaryRecommendTile(_ item: EndpointRecommendation, scale s: CGFloat) -> some View {
        let selected = !useCustom && selectedId == item.id
        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            useCustom = false
            selectedId = item.id
            customFocused = false
        } label: {
            let tileR = TSEP.pt(TSEP.tileRadius, scale: s)
            HStack(alignment: .center, spacing: TSEP.pt(10, scale: s)) {
                VStack(alignment: .leading, spacing: TSEP.pt(6, scale: s)) {
                    Text("AI首推完成证明")
                        .font(.system(size: TSEP.pt(12, scale: s), weight: .heavy))
                        .foregroundStyle(TSEP.primaryBlue)

                    Text(item.title)
                        .font(.system(size: TSEP.pt(18, scale: s), weight: .heavy))
                        .foregroundStyle(TSEP.cardInk)
                        .lineLimit(2)
                        .minimumScaleFactor(0.82)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Text(recommendationCaption(item))
                        .font(.system(size: TSEP.pt(12, scale: s), weight: .semibold))
                        .foregroundStyle(TSEP.cardSub)
                        .lineLimit(2)
                        .minimumScaleFactor(0.86)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    HStack(spacing: TSEP.pt(5, scale: s)) {
                        ForEach(item.tags, id: \.self) { tag in
                            Text(tag)
                                .font(.system(size: TSEP.pt(10, scale: s), weight: .bold))
                                .foregroundStyle(item.tagColor)
                                .padding(.horizontal, TSEP.pt(6, scale: s))
                                .padding(.vertical, TSEP.pt(3, scale: s))
                                .background(Capsule().fill(item.tagBg))
                        }
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                }

                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: TSEP.pt(23, scale: s), weight: .bold))
                    .foregroundStyle(selected ? TSEP.selectGreen : TSEP.cardSub.opacity(0.36))
            }
            .padding(.horizontal, TSEP.pt(12, scale: s))
            .padding(.vertical, TSEP.pt(11, scale: s))
            .frame(maxWidth: .infinity, minHeight: TSEP.pt(TSEP.fullTileMinH, scale: s), alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: tileR, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white,
                                Color(red: 0.93, green: 0.99, blue: 0.95)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
            .overlay(
                RoundedRectangle(cornerRadius: tileR, style: .continuous)
                    .stroke(selected ? TSEP.selectGreen : Color(red: 0.74, green: 0.90, blue: 0.78), lineWidth: TSEP.pt(selected ? 2 : 1, scale: s))
            )
            .shadow(color: selected ? TSEP.selectGreen.opacity(0.12) : .clear, radius: TSEP.pt(8, scale: s), y: TSEP.pt(4, scale: s))
        }
        .buttonStyle(TSEPPressStyle())
    }

    private func alternativeRecommendTile(_ item: EndpointRecommendation, scale s: CGFloat) -> some View {
        let selected = !useCustom && selectedId == item.id
        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            useCustom = false
            selectedId = item.id
            customFocused = false
        } label: {
            let tileR = TSEP.pt(TSEP.tileRadius, scale: s)
            VStack(alignment: .leading, spacing: TSEP.pt(5, scale: s)) {
                HStack(alignment: .top, spacing: TSEP.pt(5, scale: s)) {
                    Image(systemName: item.sfSymbol)
                        .font(.system(size: TSEP.pt(13, scale: s), weight: .bold))
                        .foregroundStyle(item.symbolColors.first ?? TSEP.primaryBlue)
                    Spacer(minLength: 0)
                    if selected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: TSEP.pt(15, scale: s), weight: .bold))
                            .foregroundStyle(TSEP.selectGreen)
                    }
                }

                Text(item.title)
                    .font(.system(size: TSEP.pt(13, scale: s), weight: .heavy))
                    .foregroundStyle(TSEP.cardInk)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Text(recommendationCaption(item))
                    .font(.system(size: TSEP.pt(11, scale: s), weight: .medium))
                    .foregroundStyle(TSEP.cardSub)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, TSEP.pt(9, scale: s))
            .padding(.vertical, TSEP.pt(8, scale: s))
            .frame(
                maxWidth: .infinity,
                minHeight: TSEP.pt(TSEP.gridTileMinH, scale: s),
                alignment: .topLeading
            )
            .background {
                RoundedRectangle(cornerRadius: tileR, style: .continuous)
                    .fill(Color.white.opacity(selected ? 1 : 0.76))
            }
            .overlay(
                RoundedRectangle(cornerRadius: tileR, style: .continuous)
                    .stroke(selected ? TSEP.selectGreen : InsightPanelChrome.innerStroke.opacity(0.7), lineWidth: selected ? TSEP.pt(2, scale: s) : 1)
            )
        }
        .buttonStyle(TSEPPressStyle())
    }

    // MARK: Custom

    private func customEndpointEntry(scale s: CGFloat) -> some View {
        let innerR = TSEP.pt(TSEP.tileRadius, scale: s)
        return VStack(alignment: .leading, spacing: TSEP.pt(6, scale: s)) {
            Button {
                useCustom = true
                selectedId = nil
                customFocused = true
            } label: {
                HStack(spacing: TSEP.pt(6, scale: s)) {
                    Image(systemName: "pencil")
                        .font(.system(size: TSEP.pt(12, scale: s), weight: .semibold))
                    Text("我有更具体的完成证明，自己输入")
                        .font(.system(size: TSEP.pt(12, scale: s), weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.86)
                    Spacer(minLength: 0)
                    Image(systemName: useCustom ? "chevron.down" : "chevron.right")
                        .font(.system(size: TSEP.pt(11, scale: s), weight: .bold))
                }
                .foregroundStyle(useCustom ? TSEP.primaryBlue : TSEP.cardSub)
                .padding(.horizontal, TSEP.pt(10, scale: s))
                .padding(.vertical, TSEP.pt(8, scale: s))
                .background(
                    RoundedRectangle(cornerRadius: innerR, style: .continuous)
                        .fill(Color.white.opacity(useCustom ? 0.94 : 0.46))
                )
            }
            .buttonStyle(.plain)

            if useCustom {
                HStack(spacing: TSEP.pt(8, scale: s)) {
                    TextField("例如：10位真实用户完成一次完整体验并给出反馈", text: $customDraft)
                        .font(.system(size: TSEP.pt(13, scale: s), weight: .medium))
                        .foregroundStyle(TSEP.cardInk)
                        .focused($customFocused)
                        .onChange(of: customDraft) { _, _ in
                            useCustom = true
                            selectedId = nil
                        }
                    Button {
                        useCustom = true
                        selectedId = nil
                        customFocused = true
                    } label: {
                        Image(systemName: "arrow.right")
                            .font(.system(size: TSEP.pt(13, scale: s), weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: TSEP.pt(30, scale: s), height: TSEP.pt(30, scale: s))
                            .background(Circle().fill(TSEP.primaryBlue))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, TSEP.pt(10, scale: s))
                .padding(.vertical, TSEP.pt(8, scale: s))
                .background {
                    InsightPanelChrome.innerPanelBackground(cornerRadius: innerR)
                }
                .overlay(
                    RoundedRectangle(cornerRadius: innerR, style: .continuous)
                        .stroke(TSEP.primaryBlue.opacity(0.45), lineWidth: 1)
                )
            }
        }
    }

    // MARK: Footer

    private func recommendationCaption(_ item: EndpointRecommendation) -> String {
        var parts: [String] = []
        let subtitle = item.subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let standard = item.successStandard.trimmingCharacters(in: .whitespacesAndNewlines)
        if !subtitle.isEmpty { parts.append(subtitle) }
        if !standard.isEmpty { parts.append("成功标准：\(standard)") }
        return parts.joined(separator: "｜")
    }

    private func endpointPreview(scale s: CGFloat) -> some View {
        let endpoint = resolvedEndpoint ?? EndpointRecommendation.defaults[0].title
        let standards = resolvedSuccessStandards
        return VStack(alignment: .leading, spacing: TSEP.pt(5, scale: s)) {
            VStack(alignment: .leading, spacing: TSEP.pt(2, scale: s)) {
                Text("完成证明（终点）：")
                    .font(.system(size: TSEP.pt(11, scale: s), weight: .semibold))
                    .foregroundStyle(.white.opacity(0.76))
                Text(endpoint)
                    .font(.system(size: TSEP.pt(14, scale: s), weight: .heavy))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }

            if !standards.isEmpty {
                VStack(alignment: .leading, spacing: TSEP.pt(2, scale: s)) {
                    Text("验收标准：")
                        .font(.system(size: TSEP.pt(11, scale: s), weight: .semibold))
                        .foregroundStyle(.white.opacity(0.78))
                    ForEach(standards, id: \.self) { standard in
                        HStack(spacing: TSEP.pt(5, scale: s)) {
                            Circle()
                                .fill(Color.white.opacity(0.86))
                                .frame(width: TSEP.pt(4, scale: s), height: TSEP.pt(4, scale: s))
                            Text(standard)
                                .font(.system(size: TSEP.pt(11, scale: s), weight: .semibold))
                                .foregroundStyle(.white.opacity(0.92))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, TSEP.pt(10, scale: s))
        .padding(.vertical, TSEP.pt(8, scale: s))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: TSEP.pt(10, scale: s), style: .continuous)
                .fill(TSEP.tipFill)
        )
    }

    private func successStandardLines(from raw: String) -> [String] {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        let normalized = trimmed
            .replacingOccurrences(of: "并且", with: "、")
            .replacingOccurrences(of: "且", with: "、")

        let segments = normalized
            .split(separator: "、")
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        return segments.isEmpty ? [trimmed] : segments
    }

    private func inferredSuccessStandards(from goal: String) -> [String] {
        let text = goal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return [] }

        if text.contains("减") || text.contains("斤") || text.contains("体重") || text.contains("脂") {
            return [
                text.contains("斤") || text.contains("kg") ? "体重达到目标数值" : "完成既定减脂/塑形目标",
                text.contains("对比") || text.contains("照片") ? "完成前后对比照留档" : "有可核对的身体数据记录",
                "30-90 天内保持可执行节奏"
            ]
        }
        if text.contains("考") || text.contains("证") || text.contains("CET") || text.contains("六级") || text.contains("四级") {
            return [
                "完成备考计划中的核心模块",
                "模拟/真题成绩达到目标分数",
                "获得官方可查的通过或成绩凭证"
            ]
        }
        if text.contains("收入") || text.contains("副业") || text.contains("付款") || text.contains("销售") {
            return [
                "收到第一笔与目标相关的真实付款",
                "能复述成交路径并再次复制",
                "30-90 天内形成可重复动作"
            ]
        }
        if text.contains("产品") || text.contains("上线") || text.contains("App") {
            return [
                "产出可被真实用户访问的版本",
                "至少 1 位真实用户完成核心操作",
                "记录上线时间与访问入口"
            ]
        }
        if text.contains("护肤") || text.contains("打卡") {
            return [
                "按目标周期完成护理打卡记录",
                "皮肤状态有可对比的改善证据",
                "形成可持续的护理节奏"
            ]
        }
        if text.contains("生活费") || text.contains("储蓄") || text.contains("存款") {
            return [
                "账户可动用现金达到目标金额",
                "每月有固定储蓄动作",
                "可导出余额或流水作为凭证"
            ]
        }

        if text.contains("拆") || text.contains("规划") || text.contains("梳理") || text.contains("盘点") || text.contains("计划") {
            return [
                "产出含里程碑的可交付文档",
                "文档中每项有量化指标与日期",
                "可被他人或未来的自己复查核对"
            ]
        }
        if text.contains("财富") || text.contains("自由") || text.contains("收入") || text.contains("副业") || text.contains("储蓄") {
            return [
                "账户余额或收入达到目标数值",
                "有可导出的流水或余额凭证",
                "书面记录验证路径与截止日期"
            ]
        }

        return [
            "产出1个可展示的阶段成果",
            "成果附完成日期或可核对记录",
            "30-90 天内可客观验收"
        ]
    }

    private func confirmButton(scale s: CGFloat) -> some View {
        let enabled = resolvedEndpoint != nil
        return Button {
            guard let endpoint = resolvedEndpoint else { return }
            UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.9)
            onConfirm(endpoint)
        } label: {
            HStack(spacing: TSEP.pt(8, scale: s)) {
                Image(systemName: "wand.and.stars")
                    .font(.system(size: TSEP.pt(16, scale: s), weight: .bold))
                Text("确定终点，点亮旗帜")
                    .font(.system(size: TSEP.pt(17, scale: s), weight: .heavy))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: TSEP.pt(46, scale: s))
            .background(
                RoundedRectangle(cornerRadius: TSEP.pt(16, scale: s), style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: enabled
                                ? [Color(red: 0.30, green: 0.57, blue: 0.97), TSEP.primaryBlue]
                                : [TSEP.primaryDisabled, TSEP.primaryDisabled],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .shadow(color: enabled ? TSEP.primaryBlue.opacity(0.3) : .clear, radius: TSEP.pt(8, scale: s), y: TSEP.pt(4, scale: s))
        }
        .buttonStyle(TSEPPressStyle())
        .disabled(!enabled)
    }

    private func applyAISuggestionsIfNeeded() {
        let aiItems = EndpointRecommendation.aiRecommendations(from: aiSuggestedEndpointTitles)
        guard !aiItems.isEmpty else { return }
        recommendations = aiItems
        selectedId = aiItems.first?.id
        useCustom = false
    }

}

#if DEBUG
#Preview("设定终点 2/5") {
    TerritoryPlanningSetEndpointPage(
        territoryName: "财富事业",
        onBack: {},
        onConfirm: { _ in }
    )
}
#endif
