//
//  ActionFocusStepChecklistPage.swift
//  mylifeos
//
//  沙滩专注「清单」页：今日战果步骤列表（设计稿 473×1024，与 ActionFocusStepPage 同系）。
//

import SwiftUI
import UIKit

// MARK: - Design tokens

private enum FSCL {
    static let refW: CGFloat = 473
    static let refH: CGFloat = 1024

    static let bg = "be12"
    static let mapBtn = "31f9"
    static let listBtn = "986"
    static let coinIcon = "628"
    static let summaryFlag = "b72"
    static let titleSign = "51ba"
    static let mascot = "50d1"
    static let stepIconAssets = ["ed1", "4c7", "b6ad", "3b9"]

    static let navRowOrigin = CGPoint(x: 28, y: 66)
    static let navButtonSpacingH: CGFloat = 12
    /// 含 chromeScale 下图标 +「地图/清单」标签的完整顶栏高度（原 128 会压住标签）。
    static let navReservedDesignHeight: CGFloat = 178
    static let cardTopGapDesign: CGFloat = 8
    static let mapSize = CGSize(width: 61, height: 58)
    static let listSize = CGSize(width: 64, height: 56)

    static let coinTop: CGFloat = 74
    static let coinTrailing: CGFloat = 22
    static let chromeScale: CGFloat = 1.38

    static let cardSideInset: CGFloat = 14
    static let cardCorner: CGFloat = 26
    static let cardInnerPadH: CGFloat = 12
    static let cardInnerPadV: CGFloat = 10
    static let stepGapDesign: CGFloat = 12

    static let titleSignSize = CGSize(width: 149, height: 56)
    static let mascotSize = CGSize(width: 118, height: 86)
    static let stepIconSize = CGSize(width: 54, height: 54)
    static let statusCircle: CGFloat = 26

    static let rowTitleFont: CGFloat = 16
    static let rowSubtitleFont: CGFloat = 12
    static let rowFlagFont: CGFloat = 10
    static let rowCorner: CGFloat = 14

    static let summaryBottomDesignInset: CGFloat = 22

    static let deepInk = Color(red: 0.16, green: 0.17, blue: 0.20)
    static let subtitleInk = Color(red: 0.52, green: 0.55, blue: 0.60)
    static let cardSky = Color(red: 0.90, green: 0.96, blue: 1.0)
    static let cardWhite = Color.white
    static let doneGreen = Color(red: 0.22, green: 0.72, blue: 0.42)
    static let pendingRing = Color(red: 0.78, green: 0.82, blue: 0.86)
    static let flagGreen = Color(red: 0.34, green: 0.74, blue: 0.46)
    static let flagGray = Color(red: 0.72, green: 0.76, blue: 0.80)
    static let summaryBlue = Color(red: 0.86, green: 0.94, blue: 0.99)
    static let focusBlue = Color(red: 0.22, green: 0.52, blue: 0.92)

    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }
    static func font(_ design: CGFloat, scale: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: design * scale, weight: weight)
    }

    static func cardTitle(_ raw: String) -> String {
        let lines = raw
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let filtered = lines.filter { !isMinuteOnlyLine($0) }
        let source = filtered.isEmpty ? lines : filtered
        let cleaned = source.map { stripTrailingMinuteSuffix($0) }.filter { !$0.isEmpty }
        return cleaned.joined(separator: " ")
    }

    private static func isMinuteOnlyLine(_ line: String) -> Bool {
        let t = line
            .replacingOccurrences(of: " ", with: "")
            .lowercased()
        let patterns = [
            #"^\(?\d+min\)?$"#,
            #"^（\d+min）$"#,
            #"^\(?\d+分钟\)?$"#,
            #"^（\d+分钟）$"#
        ]
        return patterns.contains { p in
            (try? NSRegularExpression(pattern: p)).flatMap {
                $0.firstMatch(in: t, range: NSRange(t.startIndex..., in: t)) != nil
            } ?? false
        }
    }

    private static func stripTrailingMinuteSuffix(_ text: String) -> String {
        var t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let patterns = [
            #"\s*[\(（]\s*\d+\s*min\s*[\)）]\s*$"#,
            #"\s*[\(（]\s*\d+\s*分钟\s*[\)）]\s*$"#,
            #"\s*·\s*\d+\s*分钟\s*$"#
        ]
        for p in patterns {
            guard let regex = try? NSRegularExpression(pattern: p, options: .caseInsensitive) else { continue }
            let range = NSRange(t.startIndex..., in: t)
            t = regex.stringByReplacingMatches(in: t, range: range, withTemplate: "")
        }
        return t.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func stepIconAsset(at index: Int) -> String {
        guard !stepIconAssets.isEmpty else { return "ed1" }
        return stepIconAssets[index % stepIconAssets.count]
    }
}

struct ActionFocusStepChecklistPage: View {
    @Environment(\.applicationIntent) private var applicationIntent
    let scale: CGFloat
    let context: ActionFocusStepDisplayContext
    let onOpenMap: () -> Void
    let onDismiss: () -> Void

    private var liveCoinBalance: Int {
        applicationIntent.productionFlowViewState.totalCoins
    }

    private var fillScale: CGFloat { scale }

    private var steps: [FocusChecklistStepRowModel] {
        let count = max(1, context.totalSteps)
        return (0 ..< count).map { idx in
            let status: SOPAssistAtomStatus = {
                guard idx < context.stepStatuses.count else {
                    return idx + 1 == context.stepIndex ? .active : .todo
                }
                return context.stepStatuses[idx]
            }()
            let rawTitle: String = {
                if idx < context.stepTitles.count {
                    let t = context.stepTitles[idx].trimmingCharacters(in: .whitespacesAndNewlines)
                    if !t.isEmpty { return t }
                }
                return "第 \(idx + 1) 步"
            }()
            let reward: Int = {
                if idx < context.stepCoinRewards.count { return context.stepCoinRewards[idx] }
                return 10
            }()
            return FocusChecklistStepRowModel(
                index: idx,
                title: FSCL.cardTitle(rawTitle),
                islandLabel: context.islandLabel,
                taskScopeLabel: context.taskScopeLabel,
                status: status,
                coinReward: reward,
                iconAsset: FSCL.stepIconAsset(at: idx)
            )
        }
    }

    private var completedCount: Int {
        steps.filter { $0.status == .done }.count
    }

    private var earnedCoins: Int {
        steps.filter { $0.status == .done }.reduce(0) { $0 + $1.coinReward }
    }

    private var islandProgressText: String {
        completedCount > 0 ? "+1" : "+0"
    }

    var body: some View {
        GeometryReader { geo in
            let fs = max(geo.size.width / FSCL.refW, geo.size.height / FSCL.refH)
            let canvasW = FSCL.refW * fs
            let canvasH = FSCL.refH * fs
            let offsetX = (geo.size.width - canvasW) / 2
            let offsetY = (geo.size.height - canvasH) / 2
            let sidePad = FSCL.pt(FSCL.cardSideInset, scale: fs)
            let bottomPad = AppSafeAreaInset.keyWindowBottom() + FSCL.pt(FSCL.summaryBottomDesignInset, scale: fs)

            ZStack {
                backgroundLayer(width: geo.size.width, height: geo.size.height)

                VStack(spacing: 0) {
                    topNav(fillScale: fs)
                        .frame(height: FSCL.pt(FSCL.navReservedDesignHeight, scale: fs), alignment: .top)
                        .zIndex(1)

                    stepsCard(fillScale: fs, width: canvasW - sidePad * 2)
                        .padding(.horizontal, sidePad)
                        .padding(.top, FSCL.pt(FSCL.cardTopGapDesign, scale: fs))
                        .frame(maxHeight: .infinity)

                    summaryFooter(fillScale: fs)
                        .padding(.horizontal, sidePad)
                        .padding(.top, FSCL.pt(8, scale: fs))
                        .padding(.bottom, bottomPad)
                }
                .frame(width: canvasW, height: canvasH, alignment: .top)
                .offset(x: offsetX, y: offsetY)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
    }

    // MARK: - Background

    private func backgroundLayer(width: CGFloat, height: CGFloat) -> some View {
        Group {
            if UIImage(named: FSCL.bg) != nil {
                Image(FSCL.bg)
                    .resizable()
                    .renderingMode(.original)
                    .interpolation(.high)
                    .scaledToFill()
            } else {
                LinearGradient(
                    colors: [
                        Color(red: 0.45, green: 0.78, blue: 0.98),
                        Color(red: 0.18, green: 0.62, blue: 0.88)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
        .frame(width: width, height: height, alignment: .top)
        .clipped()
    }

    // MARK: - Top nav

    private func topNav(fillScale fs: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            HStack(spacing: FSCL.pt(FSCL.navButtonSpacingH * FSCL.chromeScale, scale: fs)) {
                navWoodButton(
                    asset: FSCL.mapBtn,
                    fallbackSize: FSCL.mapSize,
                    label: "地图",
                    fillScale: fs,
                    action: onOpenMap
                )

                navWoodButton(
                    asset: FSCL.listBtn,
                    fallbackSize: FSCL.listSize,
                    label: "清单",
                    fillScale: fs,
                    action: onDismiss
                )
            }
            .padding(.leading, FSCL.pt(FSCL.navRowOrigin.x, scale: fs))
            .padding(.top, FSCL.pt(FSCL.navRowOrigin.y, scale: fs))

            coinBadge(fillScale: fs)
        }
    }

    private func navWoodButton(
        asset: String,
        fallbackSize: CGSize,
        label: String,
        fillScale fs: CGFloat,
        action: @escaping () -> Void
    ) -> some View {
        let scaleMul = FSCL.chromeScale
        let iconW = FSCL.pt(fallbackSize.width * scaleMul, scale: fs)
        let iconH = FSCL.pt(fallbackSize.height * scaleMul, scale: fs)

        return Button(action: action) {
            VStack(spacing: FSCL.pt(4 * scaleMul, scale: fs)) {
                Image(asset)
                    .resizable()
                    .renderingMode(.original)
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(width: iconW, height: iconH)

                Text(label)
                    .font(FSCL.font(11 * scaleMul, scale: fs, weight: .heavy))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.45), radius: FSCL.pt(2, scale: fs), y: FSCL.pt(1, scale: fs))
            }
            .frame(width: iconW, alignment: .center)
        }
        .buttonStyle(.plain)
    }

    private func coinBadge(fillScale fs: CGFloat) -> some View {
        let scaleMul = FSCL.chromeScale
        let iconSide = FSCL.pt(18 * scaleMul, scale: fs)
        return HStack(spacing: FSCL.pt(5 * scaleMul, scale: fs)) {
            Group {
                if UIImage(named: FSCL.coinIcon) != nil {
                    Image(FSCL.coinIcon)
                        .resizable()
                        .renderingMode(.original)
                        .interpolation(.high)
                        .scaledToFit()
                } else {
                    Image(systemName: "bitcoinsign.circle.fill")
                        .foregroundStyle(Color(red: 0.98, green: 0.82, blue: 0.22))
                }
            }
            .frame(width: iconSide, height: iconSide)

            Text(formattedCoins(liveCoinBalance))
                .font(FSCL.font(14 * scaleMul, scale: fs, weight: .bold))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, FSCL.pt(12 * scaleMul, scale: fs))
        .padding(.vertical, FSCL.pt(7 * scaleMul, scale: fs))
        .background(
            Capsule(style: .continuous)
                .fill(Color.black.opacity(0.42))
        )
        .overlay(
            Capsule(style: .continuous)
                .stroke(Color.white.opacity(0.18), lineWidth: 1)
        )
        .position(
            x: FSCL.refW * fs - FSCL.pt(FSCL.coinTrailing, scale: fs) - FSCL.pt(54 * scaleMul, scale: fs),
            y: FSCL.pt(FSCL.coinTop, scale: fs) + FSCL.pt(16 * scaleMul, scale: fs)
        )
    }

    // MARK: - Steps card（横幅 + 可滚动任务列表）

    private func stepsCard(fillScale fs: CGFloat, width: CGFloat) -> some View {
        VStack(spacing: FSCL.pt(10, scale: fs)) {
            bannerHeader(fillScale: fs)
            scrollableStepsPanel(fillScale: fs)
        }
        .padding(.horizontal, FSCL.pt(FSCL.cardInnerPadH, scale: fs))
        .padding(.vertical, FSCL.pt(FSCL.cardInnerPadV, scale: fs))
        .frame(width: width, alignment: .top)
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private func bannerHeader(fillScale fs: CGFloat) -> some View {
        VStack(spacing: FSCL.pt(6, scale: fs)) {
            HStack(alignment: .bottom, spacing: FSCL.pt(4, scale: fs)) {
                Image(FSCL.titleSign)
                    .resizable()
                    .renderingMode(.original)
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(
                        width: FSCL.pt(FSCL.titleSignSize.width, scale: fs),
                        height: FSCL.pt(FSCL.titleSignSize.height, scale: fs)
                    )
                Spacer(minLength: 0)
                Image(FSCL.mascot)
                    .resizable()
                    .renderingMode(.original)
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(
                        width: FSCL.pt(FSCL.mascotSize.width, scale: fs),
                        height: FSCL.pt(FSCL.mascotSize.height, scale: fs)
                    )
            }

            Text("每一步行动，都是岛屿成长的力量！")
                .font(FSCL.font(13, scale: fs, weight: .semibold))
                .foregroundStyle(Color(red: 0.38, green: 0.44, blue: 0.52))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
    }

    private func scrollableStepsPanel(fillScale fs: CGFloat) -> some View {
        let gap = FSCL.pt(FSCL.stepGapDesign, scale: fs)
        let rowH = FSCL.pt(76, scale: fs)

        return ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: gap) {
                ForEach(Array(steps.enumerated()), id: \.element.id) { pair in
                    let idx = pair.offset
                    let row = pair.element
                    stepRow(
                        row: row,
                        fillScale: fs,
                        rowHeight: rowH,
                        showConnector: idx < steps.count - 1
                    )
                }
            }
            .padding(.vertical, FSCL.pt(2, scale: fs))
        }
        .frame(maxHeight: .infinity)
    }

    private func stepRow(
        row: FocusChecklistStepRowModel,
        fillScale fs: CGFloat,
        rowHeight: CGFloat,
        showConnector: Bool
    ) -> some View {
        let dimmed = row.status != .done
        return HStack(alignment: .center, spacing: FSCL.pt(10, scale: fs)) {
            stepStatusColumn(row: row, fillScale: fs, rowHeight: rowHeight, showConnector: showConnector)
            stepIconTile(row: row, fillScale: fs, dimmed: dimmed)
            stepTextColumn(row: row, fillScale: fs, dimmed: dimmed)
            Spacer(minLength: 0)
            stepTrailingBadge(row: row, fillScale: fs)
        }
        .padding(.horizontal, FSCL.pt(12, scale: fs))
        .frame(height: rowHeight)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: FSCL.pt(FSCL.rowCorner, scale: fs), style: .continuous)
                .fill(Color.white.opacity(0.96))
                .shadow(color: .black.opacity(0.04), radius: FSCL.pt(3, scale: fs), y: FSCL.pt(1, scale: fs))
        )
        .overlay(
            RoundedRectangle(cornerRadius: FSCL.pt(FSCL.rowCorner, scale: fs), style: .continuous)
                .stroke(Color(red: 0.90, green: 0.93, blue: 0.96), lineWidth: FSCL.pt(1, scale: fs))
        )
    }

    private func stepStatusColumn(
        row: FocusChecklistStepRowModel,
        fillScale fs: CGFloat,
        rowHeight: CGFloat,
        showConnector: Bool
    ) -> some View {
        let circle = FSCL.pt(FSCL.statusCircle, scale: fs)
        return VStack(spacing: 0) {
            ZStack {
                if row.status == .done {
                    Circle()
                        .fill(FSCL.doneGreen)
                        .frame(width: circle, height: circle)
                    Image(systemName: "checkmark")
                        .font(.system(size: FSCL.pt(12, scale: fs), weight: .bold))
                        .foregroundStyle(.white)
                } else {
                    Circle()
                        .stroke(FSCL.pendingRing, lineWidth: FSCL.pt(2, scale: fs))
                        .background(Circle().fill(Color.white))
                        .frame(width: circle, height: circle)
                    Text("\(row.index + 1)")
                        .font(FSCL.font(12, scale: fs, weight: .bold))
                        .foregroundStyle(FSCL.subtitleInk)
                }
            }

            if showConnector {
                dashedConnector(fillScale: fs, done: row.status == .done)
                    .frame(maxWidth: FSCL.pt(2, scale: fs), maxHeight: .infinity)
                    .padding(.top, FSCL.pt(4, scale: fs))
            }
        }
        .frame(width: circle, height: rowHeight, alignment: .top)
    }

    private func dashedConnector(fillScale fs: CGFloat, done: Bool) -> some View {
        GeometryReader { geo in
            Path { path in
                let dash: CGFloat = FSCL.pt(4, scale: fs)
                let gap: CGFloat = FSCL.pt(3, scale: fs)
                var y: CGFloat = 0
                while y < geo.size.height {
                    path.move(to: CGPoint(x: geo.size.width / 2, y: y))
                    path.addLine(to: CGPoint(x: geo.size.width / 2, y: min(y + dash, geo.size.height)))
                    y += dash + gap
                }
            }
            .stroke(
                done ? FSCL.doneGreen.opacity(0.45) : FSCL.pendingRing.opacity(0.65),
                style: StrokeStyle(lineWidth: FSCL.pt(2, scale: fs), lineCap: .round)
            )
        }
    }

    private func stepIconTile(row: FocusChecklistStepRowModel, fillScale fs: CGFloat, dimmed: Bool) -> some View {
        Group {
            if UIImage(named: row.iconAsset) != nil {
                Image(row.iconAsset)
                    .resizable()
                    .renderingMode(.original)
                    .interpolation(.high)
                    .scaledToFit()
            } else {
                RoundedRectangle(cornerRadius: FSCL.pt(12, scale: fs), style: .continuous)
                    .fill(FSCL.pendingRing.opacity(0.35))
            }
        }
        .frame(
            width: FSCL.pt(FSCL.stepIconSize.width, scale: fs),
            height: FSCL.pt(FSCL.stepIconSize.height, scale: fs)
        )
        .saturation(dimmed ? 0.15 : 1)
        .opacity(dimmed ? 0.72 : 1)
    }

    private func stepTextColumn(row: FocusChecklistStepRowModel, fillScale fs: CGFloat, dimmed: Bool) -> some View {
        VStack(alignment: .leading, spacing: FSCL.pt(4, scale: fs)) {
            Text(row.title)
                .font(FSCL.font(FSCL.rowTitleFont, scale: fs, weight: .bold))
                .foregroundStyle(dimmed ? FSCL.subtitleInk : FSCL.deepInk)
                .lineLimit(2)
                .minimumScaleFactor(0.88)

            Text("\(row.islandLabel) · \(row.taskScopeLabel)")
                .font(FSCL.font(FSCL.rowSubtitleFont, scale: fs, weight: .medium))
                .foregroundStyle(FSCL.subtitleInk)
                .lineLimit(1)

            HStack(spacing: FSCL.pt(4, scale: fs)) {
                Image(systemName: "flag.fill")
                    .font(.system(size: FSCL.pt(9, scale: fs)))
                    .foregroundStyle(row.status == .done ? FSCL.flagGreen : FSCL.flagGray)
                Text("第\(row.index + 1)旗")
                    .font(FSCL.font(FSCL.rowFlagFont, scale: fs, weight: .semibold))
                    .foregroundStyle(row.status == .done ? FSCL.flagGreen : FSCL.flagGray)
            }
            .padding(.horizontal, FSCL.pt(8, scale: fs))
            .padding(.vertical, FSCL.pt(3, scale: fs))
            .background(
                Capsule(style: .continuous)
                    .fill((row.status == .done ? FSCL.flagGreen : FSCL.flagGray).opacity(0.14))
            )
        }
    }

    @ViewBuilder
    private func stepTrailingBadge(row: FocusChecklistStepRowModel, fillScale fs: CGFloat) -> some View {
        switch row.status {
        case .done:
            HStack(spacing: FSCL.pt(4, scale: fs)) {
                Group {
                    if UIImage(named: FSCL.coinIcon) != nil {
                        Image(FSCL.coinIcon)
                            .resizable()
                            .scaledToFit()
                    } else {
                        Image(systemName: "bitcoinsign.circle.fill")
                            .foregroundStyle(Color(red: 0.98, green: 0.82, blue: 0.22))
                    }
                }
                .frame(width: FSCL.pt(18, scale: fs), height: FSCL.pt(18, scale: fs))
                Text("+\(row.coinReward)")
                    .font(FSCL.font(15, scale: fs, weight: .heavy))
                    .foregroundStyle(Color(red: 0.18, green: 0.20, blue: 0.24))
            }
        case .active:
            HStack(spacing: FSCL.pt(4, scale: fs)) {
                Image(systemName: "lock.fill")
                    .font(.system(size: FSCL.pt(13, scale: fs)))
                    .foregroundStyle(FSCL.subtitleInk.opacity(0.65))
                Text("进行中")
                    .font(FSCL.font(13, scale: fs, weight: .semibold))
                    .foregroundStyle(FSCL.subtitleInk)
            }
        case .todo:
            EmptyView()
        }
    }

    // MARK: - Summary footer（贴底，在底栏上方）

    private func summaryFooter(fillScale fs: CGFloat) -> some View {
        VStack(spacing: FSCL.pt(8, scale: fs)) {
            HStack(alignment: .center, spacing: FSCL.pt(10, scale: fs)) {
                summaryFlagIllustration(fillScale: fs)
                HStack(spacing: FSCL.pt(8, scale: fs)) {
                    summaryFlagStatColumn(fillScale: fs)
                    summaryProgressStatColumn(fillScale: fs)
                    summaryCoinStatColumn(fillScale: fs)
                }
            }

            Text("继续加油，岛屿因你而繁荣！🌟")
                .font(FSCL.font(12, scale: fs, weight: .semibold))
                .foregroundStyle(Color(red: 0.40, green: 0.48, blue: 0.56))
                .frame(maxWidth: .infinity, alignment: .center)
        }
        .padding(.horizontal, FSCL.pt(12, scale: fs))
        .padding(.vertical, FSCL.pt(12, scale: fs))
        .background(
            RoundedRectangle(cornerRadius: FSCL.pt(16, scale: fs), style: .continuous)
                .fill(FSCL.summaryBlue)
        )
        .overlay(
            RoundedRectangle(cornerRadius: FSCL.pt(16, scale: fs), style: .continuous)
                .stroke(Color.white.opacity(0.65), lineWidth: FSCL.pt(1, scale: fs))
        )
    }

    private func summaryFlagIllustration(fillScale fs: CGFloat) -> some View {
        ZStack(alignment: .bottom) {
            Ellipse()
                .fill(Color(red: 0.38, green: 0.68, blue: 0.36).opacity(0.5))
                .frame(width: FSCL.pt(52, scale: fs), height: FSCL.pt(14, scale: fs))
            Group {
                if UIImage(named: FSCL.summaryFlag) != nil {
                    Image(FSCL.summaryFlag)
                        .resizable()
                        .renderingMode(.original)
                        .interpolation(.high)
                        .scaledToFit()
                } else {
                    Text("🚩")
                        .font(.system(size: FSCL.pt(32, scale: fs)))
                }
            }
            .frame(width: FSCL.pt(46, scale: fs), height: FSCL.pt(54, scale: fs))
        }
        .frame(width: FSCL.pt(56, scale: fs))
    }

    private func summaryFlagStatColumn(fillScale fs: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: FSCL.pt(4, scale: fs)) {
            Text("今日已点亮")
                .font(FSCL.font(11, scale: fs, weight: .medium))
                .foregroundStyle(FSCL.subtitleInk)
                .lineLimit(1)
            HStack(alignment: .lastTextBaseline, spacing: FSCL.pt(2, scale: fs)) {
                Text("\(completedCount)")
                    .font(FSCL.font(24, scale: fs, weight: .heavy))
                    .foregroundStyle(FSCL.focusBlue)
                Text("面旗")
                    .font(FSCL.font(12, scale: fs, weight: .semibold))
                    .foregroundStyle(FSCL.deepInk)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func summaryProgressStatColumn(fillScale fs: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: FSCL.pt(4, scale: fs)) {
            Text("\(context.islandLabel)推进")
                .font(FSCL.font(11, scale: fs, weight: .medium))
                .foregroundStyle(FSCL.subtitleInk)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            HStack(spacing: FSCL.pt(3, scale: fs)) {
                Text(islandProgressText)
                    .font(FSCL.font(24, scale: fs, weight: .heavy))
                    .foregroundStyle(FSCL.focusBlue)
                Image(systemName: "map.fill")
                    .font(.system(size: FSCL.pt(12, scale: fs)))
                    .foregroundStyle(FSCL.focusBlue.opacity(0.75))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func summaryCoinStatColumn(fillScale fs: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: FSCL.pt(4, scale: fs)) {
            Text("获得金币")
                .font(FSCL.font(11, scale: fs, weight: .medium))
                .foregroundStyle(FSCL.subtitleInk)
                .lineLimit(1)
            HStack(spacing: FSCL.pt(3, scale: fs)) {
                Group {
                    if UIImage(named: FSCL.coinIcon) != nil {
                        Image(FSCL.coinIcon)
                            .resizable()
                            .scaledToFit()
                    } else {
                        Image(systemName: "bitcoinsign.circle.fill")
                            .foregroundStyle(Color(red: 0.98, green: 0.82, blue: 0.22))
                    }
                }
                .frame(width: FSCL.pt(18, scale: fs), height: FSCL.pt(18, scale: fs))
                Text("+\(earnedCoins)")
                    .font(FSCL.font(24, scale: fs, weight: .heavy))
                    .foregroundStyle(FSCL.deepInk)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func formattedCoins(_ value: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.groupingSeparator = ","
        return f.string(from: NSNumber(value: max(0, value))) ?? "\(max(0, value))"
    }
}

private struct FocusChecklistStepRowModel: Identifiable {
    let id: Int
    let index: Int
    let title: String
    let islandLabel: String
    let taskScopeLabel: String
    let status: SOPAssistAtomStatus
    let coinReward: Int
    let iconAsset: String

    init(
        index: Int,
        title: String,
        islandLabel: String,
        taskScopeLabel: String,
        status: SOPAssistAtomStatus,
        coinReward: Int,
        iconAsset: String
    ) {
        self.id = index
        self.index = index
        self.title = title
        self.islandLabel = islandLabel
        self.taskScopeLabel = taskScopeLabel
        self.status = status
        self.coinReward = coinReward
        self.iconAsset = iconAsset
    }
}

#if DEBUG
struct ActionFocusStepChecklistPage_Previews: PreviewProvider {
    private static func previewContext(totalSteps: Int) -> ActionFocusStepDisplayContext {
        let titles = (1 ... totalSteps).map { "步骤 \($0)" }
        var statuses = Array(repeating: SOPAssistAtomStatus.todo, count: totalSteps)
        for i in 0 ..< min(3, totalSteps) { statuses[i] = .done }
        if totalSteps > 3 { statuses[3] = .active }
        return ActionFocusStepDisplayContext(
            stepTitle: titles.last ?? "步骤",
            stepIndex: min(4, totalSteps),
            totalSteps: totalSteps,
            stepMinutes: 15,
            stepStatuses: statuses,
            stepTitles: titles,
            hasDetailedSteps: true,
            islandLabel: "产品岛",
            taskScopeLabel: "命核首页",
            stepCoinRewards: Array(repeating: 20, count: totalSteps),
            routeStages: ActionFocusStepDisplayContext.buildRouteStages(
                stages: SOPGenerator.defaultProfessionalStagesForAssist,
                stageIDs: [],
                steps: (0 ..< totalSteps).map { idx in
                    SOPAssistAtomStep(
                        title: titles[idx],
                        durationMinutes: 5,
                        status: statuses[idx]
                    )
                },
                fallbackMinutes: 15
            )
        )
    }

    static var previews: some View {
        Group {
            ActionFocusStepChecklistPage(
                scale: 1,
                context: previewContext(totalSteps: 4),
                onOpenMap: {},
                onDismiss: {}
            )
            .previewDisplayName("4 步")

            ActionFocusStepChecklistPage(
                scale: 1,
                context: previewContext(totalSteps: 16),
                onOpenMap: {},
                onDismiss: {}
            )
            .previewDisplayName("16 步 · 可滚动")
        }
    }
}
#endif
