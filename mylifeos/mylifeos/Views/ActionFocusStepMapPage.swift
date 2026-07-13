//
//  ActionFocusStepMapPage.swift
//  mylifeos
//
//  沙滩专注「地图」页：岛屿关卡路线（设计稿 853×1844，底图 6d4）。
//

import SwiftUI
import UIKit
import Combine
import AVFoundation
import AudioToolbox

// MARK: - Design tokens

private enum FSM {
    static let refW: CGFloat = 853
    static let refH: CGFloat = 1844

    static let bg = "6d4"
    static let mascot = "50d1"
    static let mapIcon = "31f9"
    static let flagIcon = "b72"
    static let treasureChest = "4027"

    static let routeHeaderTop: CGFloat = 44
    static let routeHeaderSide: CGFloat = 61
    static let statsTop: CGFloat = 181
    static let statsHeight: CGFloat = 151
    static let tipTop: CGFloat = 1506
    static let tipSide: CGFloat = 39
    static let tipHeight: CGFloat = 121
    static let bottomSheetTop: CGFloat = 1662
    static let bottomSheetHeight: CGFloat = 182
    static let bottomChromeSide: CGFloat = 36
    static let bottomBarBottom: CGFloat = 26
    static let tipGapAboveBar: CGFloat = 14
    static let exitDialogWidth: CGFloat = 560
    static let exitDialogHeight: CGFloat = 760
    static let mascotSize = CGSize(width: 136, height: 112)

    static let deepInk = Color(red: 0.12, green: 0.14, blue: 0.18)
    static let subtitleInk = Color(red: 0.42, green: 0.46, blue: 0.52)
    static let focusBlue = Color(red: 0.22, green: 0.52, blue: 0.92)
    static let goldActive = Color(red: 0.98, green: 0.82, blue: 0.18)
    static let goldDone = Color(red: 0.96, green: 0.74, blue: 0.12)
    static let progressYellow = Color(red: 0.98, green: 0.82, blue: 0.22)
    static let stoneTop = Color(red: 0.78, green: 0.82, blue: 0.86)
    static let stoneBottom = Color(red: 0.58, green: 0.62, blue: 0.68)
    static let hintOrange = Color(red: 0.98, green: 0.58, blue: 0.18)
    static let woodTop = Color(red: 0.82, green: 0.62, blue: 0.38)
    static let woodBottom = Color(red: 0.62, green: 0.44, blue: 0.26)
    static let signInk = Color(red: 0.48, green: 0.32, blue: 0.18)
    static let activeGold = Color(red: 1.00, green: 0.78, blue: 0.06)
    static let lockedSilver = Color(red: 0.80, green: 0.80, blue: 0.80)

    /// 效果图二固定展示 3 个关键阶段（每阶段含若干清单项）
    static let mapStageCount = 3

    /// 岛屿关卡锚点（853×1844 像素基准，自下而上沿 6d4 沙径）。
    static let islandAnchors: [(marker: CGPoint, callout: CGPoint)] = [
        (CGPoint(x: 350, y: 1164), CGPoint(x: 646, y: 1152)),
        (CGPoint(x: 350, y: 824), CGPoint(x: 644, y: 826)),
        (CGPoint(x: 350, y: 466), CGPoint(x: 644, y: 477)),
    ]

    static func pt(_ design: CGFloat, scale: CGFloat) -> CGFloat { design * scale }
    static func font(_ design: CGFloat, scale: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: design * scale, weight: weight)
    }

    static func cardTitle(_ raw: String) -> String {
        let lines = raw
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return lines.first ?? raw.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func cardSubtitle(_ raw: String, fallback: String) -> String {
        let lines = raw
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        if lines.count >= 2 { return lines[1] }
        let fb = fallback.trimmingCharacters(in: .whitespacesAndNewlines)
        return fb.isEmpty ? "继续推进当前任务" : fb
    }
}

private enum RouteStageVisualState {
    case completed
    case active
    case locked
}

private struct RouteStageModel: Identifiable {
    let id: Int
    let order: Int
    let name: String
    let title: String
    let subtitle: String
    let itemCount: Int
    let completedItemCount: Int
    let minutes: Int
    let state: RouteStageVisualState
}

private struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

struct ActionFocusStepMapPage: View {
    let scale: CGFloat
    let context: ActionFocusStepDisplayContext
    let mapContext: ActionFocusStepMapDisplayContext
    let elapsedSeconds: Int
    let onOpenList: () -> Void
    let onDismiss: () -> Void
    let onContinueExpedition: () -> Void

    @State private var liveElapsedSeconds: Int = 0
    @State private var showExitConfirmation = false
    @State private var localCompletedFlagCount: Int = 0
    @State private var flagLightSFXPlayer: AVAudioPlayer?
    private let sessionTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var completedStepCount: Int {
        context.stepStatuses.filter { $0 == .done }.count
    }

    private var completedStageCount: Int {
        context.routeStages.filter { $0.status == .done }.count
    }

    private var roundProgress: CGFloat {
        CGFloat(illuminatedFlagCount) / CGFloat(FSM.mapStageCount)
    }

    private var estimatedMinutesLabel: String {
        "\(perFlagMinutes * FSM.mapStageCount) 分钟"
    }

    private var displayFlagCount: Int {
        min(FSM.mapStageCount, max(0, completedStageCount))
    }

    private var roundDisplayProgressCount: Int {
        min(FSM.mapStageCount, max(0, displayFlagCount - 1))
    }

    private var illuminatedFlagCount: Int {
        min(FSM.mapStageCount, max(roundDisplayProgressCount, localCompletedFlagCount))
    }

    private var nextPlayableFlagOrder: Int {
        min(FSM.mapStageCount, illuminatedFlagCount + 1)
    }

    private var perFlagMinutes: Int {
        max(1, min(5, context.stepMinutes))
    }

    private var focusTipText: String {
        if let active = routeStages.first(where: { $0.state == .active }) {
            return "先推进「\(active.name)」阶段，共 \(active.itemCount) 项清单！"
        }
        if completedStageCount >= FSM.mapStageCount {
            return "三面关键旗帜已全部插下，本局清单完成！"
        }
        return "先打开文件，一切就已经开始了！"
    }

    private var routeStages: [RouteStageModel] {
        let source = context.routeStages.isEmpty
            ? ActionFocusStepDisplayContext.buildRouteStages(
                stages: [],
                stageIDs: [],
                steps: [],
                fallbackMinutes: max(1, context.stepMinutes)
            )
            : context.routeStages

        return source.prefix(FSM.mapStageCount).enumerated().map { idx, stage in
            let visual: RouteStageVisualState = {
                if stage.order <= illuminatedFlagCount { return .completed }
                return stage.order == nextPlayableFlagOrder ? .active : .locked
            }()
            return RouteStageModel(
                id: idx,
                order: stage.order,
                name: stage.name,
                title: displayTitle(for: idx, stage: stage),
                subtitle: displaySubtitle(for: idx),
                itemCount: stage.itemCount,
                completedItemCount: stage.completedCount,
                minutes: perFlagMinutes,
                state: visual
            )
        }
    }

    private func displayTitle(for index: Int, stage: ActionFocusRouteStage) -> String {
        if index < context.stepTitles.count {
            let title = context.stepTitles[index].trimmingCharacters(in: .whitespacesAndNewlines)
            if !title.isEmpty { return title }
        }
        let defaults = ["打开设计文件", "完成一个修改", "输出并保存"]
        if index < defaults.count { return defaults[index] }
        return stage.name
    }

    private func displaySubtitle(for index: Int) -> String {
        let defaults = ["找到并打开项目文件", "修改一个按钮样式", "保存设计截图"]
        if index < defaults.count { return defaults[index] }
        return "继续推进当前任务"
    }

    var body: some View {
        GeometryReader { geo in
            let fs = max(geo.size.width / FSM.refW, geo.size.height / FSM.refH)
            let canvasW = FSM.refW * fs
            let canvasH = FSM.refH * fs
            let offsetX = (geo.size.width - canvasW) / 2
            let offsetY = (geo.size.height - canvasH) / 2
            let safeTop = max(geo.safeAreaInsets.top, AppSafeAreaInset.keyWindowTop())

            ZStack {
                backgroundLayer(width: geo.size.width, height: geo.size.height)

                ZStack(alignment: .topLeading) {
                    islandRouteOverlay(fillScale: fs, canvasWidth: canvasW, canvasHeight: canvasH)
                        .zIndex(1)

                    routeHeaderSection(fillScale: fs, canvasWidth: canvasW, safeTop: safeTop)
                        .zIndex(2)

                    routeBottomChrome(fillScale: fs, canvasWidth: canvasW)
                        .zIndex(3)

                    if showExitConfirmation {
                        unfinishedWeekExitDialog(fillScale: fs, canvasWidth: canvasW, canvasHeight: canvasH)
                            .zIndex(10)
                            .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    }
                }
                .frame(width: canvasW, height: canvasH, alignment: .topLeading)
                .offset(x: offsetX, y: offsetY)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
        .onAppear {
            liveElapsedSeconds = max(0, elapsedSeconds)
        }
        .onChange(of: elapsedSeconds) { _, v in
            liveElapsedSeconds = max(liveElapsedSeconds, max(0, v))
        }
        .onReceive(sessionTimer) { _ in
            liveElapsedSeconds += 1
        }
    }

    // MARK: - Background

    private func backgroundLayer(width: CGFloat, height: CGFloat) -> some View {
        Group {
            if UIImage(named: FSM.bg) != nil {
                Image(FSM.bg)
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

    // MARK: - 本局路线顶栏

    private func routeHeaderSection(fillScale fs: CGFloat, canvasWidth: CGFloat, safeTop: CGFloat) -> some View {
        let side = FSM.pt(FSM.routeHeaderSide, scale: fs)
        let cardW = canvasWidth - side * 2

        return ZStack(alignment: .topLeading) {
            routeBackButton(fillScale: fs)
                .position(x: FSM.pt(56, scale: fs), y: FSM.pt(74, scale: fs))

            Button(action: onDismiss) {
                HStack(spacing: FSM.pt(10, scale: fs)) {
                    Image(systemName: "arrow.up.right.square")
                        .font(.system(size: FSM.pt(26, scale: fs), weight: .heavy))
                    Text("重新规划")
                        .font(FSM.font(26, scale: fs, weight: .heavy))
                }
                .foregroundStyle(Color(red: 0.14, green: 0.43, blue: 0.66))
                .frame(width: FSM.pt(160, scale: fs), height: FSM.pt(58, scale: fs))
                .background(
                    RoundedRectangle(cornerRadius: FSM.pt(16, scale: fs), style: .continuous)
                        .fill(Color.white.opacity(0.86))
                        .shadow(color: .black.opacity(0.16), radius: FSM.pt(5, scale: fs), y: FSM.pt(3, scale: fs))
                )
            }
            .buttonStyle(.plain)
            .position(x: FSM.pt(748, scale: fs), y: FSM.pt(74, scale: fs))

            VStack(spacing: FSM.pt(14, scale: fs)) {
                HStack(spacing: FSM.pt(12, scale: fs)) {
                    Text("本周路线")
                        .font(FSM.font(42, scale: fs, weight: .heavy))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.20), radius: FSM.pt(2, scale: fs), y: FSM.pt(2, scale: fs))
                    Image(systemName: "info.circle")
                        .font(.system(size: FSM.pt(29, scale: fs), weight: .bold))
                        .foregroundStyle(.white.opacity(0.92))
                }
                Text("完成这 3 步，插下本周所有旗帜")
                    .font(FSM.font(24, scale: fs, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.95))
                    .shadow(color: .black.opacity(0.16), radius: FSM.pt(2, scale: fs), y: FSM.pt(1, scale: fs))
            }
            .frame(width: canvasWidth)
            .position(x: canvasWidth / 2, y: FSM.pt(94, scale: fs))

            routeStatsCard(fillScale: fs, width: cardW)
                .position(x: canvasWidth / 2, y: FSM.pt(FSM.statsTop + FSM.statsHeight / 2, scale: fs))
        }
        .frame(width: canvasWidth, height: FSM.pt(350, scale: fs), alignment: .topLeading)
        .offset(y: FSM.pt(FSM.routeHeaderTop, scale: fs) - FSM.pt(44, scale: fs))
    }

    private func routeBackButton(fillScale fs: CGFloat) -> some View {
        Button(action: onDismiss) {
            Image(systemName: "chevron.left")
                .font(.system(size: FSM.pt(35, scale: fs), weight: .heavy))
                .foregroundStyle(Color(red: 0.10, green: 0.46, blue: 0.72))
                .frame(width: FSM.pt(61, scale: fs), height: FSM.pt(61, scale: fs))
                .background(
                    RoundedRectangle(cornerRadius: FSM.pt(18, scale: fs), style: .continuous)
                        .fill(Color.white.opacity(0.82))
                        .shadow(color: .black.opacity(0.16), radius: FSM.pt(5, scale: fs), y: FSM.pt(3, scale: fs))
                )
        }
        .buttonStyle(.plain)
    }

    private func routeStatsCard(fillScale fs: CGFloat, width: CGFloat) -> some View {
        HStack(spacing: 0) {
            routeStatCell(
                fillScale: fs,
                title: "本局进度",
                value: "\(illuminatedFlagCount)/\(FSM.mapStageCount)",
                progress: roundProgress,
                showProgressBar: true,
                suffixIconSystem: "flag.fill",
                suffixIconTint: Color(red: 0.74, green: 0.86, blue: 0.92)
            )
            routeStatDivider(fillScale: fs)
            routeStatCell(
                fillScale: fs,
                title: "已插旗",
                value: "\(displayFlagCount)",
                iconTint: Color(red: 0.92, green: 0.28, blue: 0.22),
                suffixIconSystem: "flag.fill"
            )
            routeStatDivider(fillScale: fs)
            routeStatCell(
                fillScale: fs,
                title: "预计用时",
                value: estimatedMinutesLabel
            )
            routeStatDivider(fillScale: fs)
            routeStatCell(
                fillScale: fs,
                title: "专注时长",
                value: formattedFocusElapsed(liveElapsedSeconds)
            )
        }
        .padding(.horizontal, FSM.pt(18, scale: fs))
        .padding(.vertical, FSM.pt(24, scale: fs))
        .frame(width: width)
        .frame(height: FSM.pt(FSM.statsHeight, scale: fs))
        .fixedSize(horizontal: false, vertical: true)
        .background(
            RoundedRectangle(cornerRadius: FSM.pt(24, scale: fs), style: .continuous)
                .fill(Color.white.opacity(0.88))
                .shadow(color: .black.opacity(0.14), radius: FSM.pt(12, scale: fs), y: FSM.pt(5, scale: fs))
        )
    }

    private func routeStatDivider(fillScale fs: CGFloat) -> some View {
        Rectangle()
            .fill(Color(red: 0.90, green: 0.92, blue: 0.94))
            .frame(width: FSM.pt(1, scale: fs))
            .padding(.vertical, FSM.pt(4, scale: fs))
    }

    private func routeStatCell(
        fillScale fs: CGFloat,
        title: String,
        value: String,
        progress: CGFloat = 0,
        showProgressBar: Bool = false,
        iconAsset: String? = nil,
        iconSystem: String? = nil,
        iconTint: Color = FSM.focusBlue,
        suffixIconSystem: String? = nil,
        suffixIconTint: Color = FSM.focusBlue
    ) -> some View {
        VStack(alignment: .center, spacing: FSM.pt(12, scale: fs)) {
            Text(title)
                .font(FSM.font(20, scale: fs, weight: .semibold))
                .foregroundStyle(FSM.subtitleInk)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            HStack(alignment: .firstTextBaseline, spacing: FSM.pt(8, scale: fs)) {
                if let iconAsset, UIImage(named: iconAsset) != nil {
                    Image(iconAsset)
                        .resizable()
                        .scaledToFit()
                        .frame(width: FSM.pt(28, scale: fs), height: FSM.pt(28, scale: fs))
                } else if let iconSystem {
                    Image(systemName: iconSystem)
                        .font(.system(size: FSM.pt(22, scale: fs), weight: .bold))
                        .foregroundStyle(iconTint)
                }
                Text(value)
                    .font(FSM.font(40, scale: fs, weight: .heavy))
                    .foregroundStyle(FSM.deepInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                if let suffixIconSystem {
                    Image(systemName: suffixIconSystem)
                        .font(.system(size: FSM.pt(25, scale: fs), weight: .bold))
                        .foregroundStyle(suffixIconTint)
                }
            }

            if showProgressBar {
                Capsule()
                    .fill(Color(red: 0.79, green: 0.84, blue: 0.86).opacity(0.78))
                    .overlay(alignment: .leading) {
                        Capsule()
                            .fill(FSM.progressYellow)
                            .scaleEffect(x: max(0.001, min(1, progress)), y: 1, anchor: .leading)
                    }
                    .frame(height: FSM.pt(13, scale: fs))
                    .padding(.horizontal, FSM.pt(10, scale: fs))
            } else {
                Color.clear.frame(height: FSM.pt(13, scale: fs))
            }
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: - 岛屿路线（效果图二）

    private func islandRouteOverlay(fillScale fs: CGFloat, canvasWidth: CGFloat, canvasHeight: CGFloat) -> some View {
        let stages = routeStages

        return ZStack {
            ForEach(Array(stages.enumerated()), id: \.element.id) { pair in
                let posIdx = min(pair.offset, FSM.islandAnchors.count - 1)
                let anchor = FSM.islandAnchors[posIdx]

                islandMarker(stage: pair.element, fillScale: fs)
                    .position(
                        x: FSM.pt(anchor.marker.x, scale: fs),
                        y: FSM.pt(anchor.marker.y, scale: fs)
                    )

                stageCalloutCard(stage: pair.element, fillScale: fs)
                    .position(
                        x: FSM.pt(anchor.callout.x, scale: fs),
                        y: FSM.pt(anchor.callout.y, scale: fs)
                    )
            }
        }
        .frame(width: canvasWidth, height: canvasHeight, alignment: .topLeading)
        .allowsHitTesting(false)
    }

    private func islandMarker(stage: RouteStageModel, fillScale fs: CGFloat) -> some View {
        VStack(spacing: FSM.pt(13, scale: fs)) {
            routeMedal(stage: stage, fillScale: fs)
            stageSignLabel(stage: stage, fillScale: fs)
        }
    }

    private func routeMedal(stage: RouteStageModel, fillScale fs: CGFloat) -> some View {
        let active = stage.state == .completed
        let base = active ? FSM.activeGold : FSM.lockedSilver
        return ZStack {
            Circle()
                .fill(active ? FSM.activeGold : FSM.lockedSilver)
                .overlay(
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color.white.opacity(active ? 0.74 : 0.68),
                                    base.opacity(0.95),
                                    Color.black.opacity(active ? 0.18 : 0.26)
                                ],
                                center: .topLeading,
                                startRadius: FSM.pt(6, scale: fs),
                                endRadius: FSM.pt(58, scale: fs)
                            )
                        )
                )
                .overlay(
                    Circle()
                        .stroke(Color.white.opacity(active ? 0.72 : 0.62), lineWidth: FSM.pt(5, scale: fs))
                )
                .overlay(
                    Circle()
                        .stroke(Color.black.opacity(0.16), lineWidth: FSM.pt(2, scale: fs))
                )
                .shadow(color: Color.white.opacity(active ? 0.90 : 0.48), radius: FSM.pt(active ? 18 : 10, scale: fs))
                .shadow(color: .black.opacity(0.25), radius: FSM.pt(7, scale: fs), y: FSM.pt(8, scale: fs))

            Text("\(stage.order)")
                .font(.system(size: FSM.pt(70, scale: fs), weight: .heavy, design: .rounded))
                .foregroundStyle(active ? Color.white : Color(red: 0.30, green: 0.30, blue: 0.32))
                .shadow(color: .black.opacity(active ? 0.40 : 0.18), radius: FSM.pt(1, scale: fs), y: FSM.pt(3, scale: fs))
        }
        .frame(width: FSM.pt(111, scale: fs), height: FSM.pt(111, scale: fs))
    }

    private func stageSignLabel(stage: RouteStageModel, fillScale fs: CGFloat) -> some View {
        Text("第\(stage.order)旗")
            .font(FSM.font(31, scale: fs, weight: .heavy))
            .foregroundStyle(Color.white)
            .shadow(color: Color(red: 0.36, green: 0.20, blue: 0.08), radius: FSM.pt(1, scale: fs), y: FSM.pt(2, scale: fs))
            .padding(.horizontal, FSM.pt(18, scale: fs))
            .padding(.vertical, FSM.pt(6, scale: fs))
            .background(
                RoundedRectangle(cornerRadius: FSM.pt(6, scale: fs), style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.71, green: 0.45, blue: 0.17),
                                Color(red: 0.48, green: 0.27, blue: 0.09)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: FSM.pt(6, scale: fs), style: .continuous)
                            .stroke(Color.white.opacity(0.35), lineWidth: FSM.pt(1, scale: fs))
                    )
                    .shadow(color: .black.opacity(0.24), radius: FSM.pt(4, scale: fs), y: FSM.pt(3, scale: fs))
            )
    }

    private func stageCalloutCard(stage: RouteStageModel, fillScale fs: CGFloat) -> some View {
        let isActive = stage.state == .active
        let cardW = FSM.pt(isActive ? 282 : 270, scale: fs)
        let cardH = FSM.pt(isActive ? 160 : 144, scale: fs)

        return HStack(spacing: 0) {
            stageCalloutPointer(fillScale: fs, isActive: stage.state == .active)
                .offset(x: FSM.pt(1, scale: fs))

            HStack(alignment: .center, spacing: FSM.pt(16, scale: fs)) {
                Group {
                    if isActive {
                        Image(systemName: "flag.fill")
                            .font(.system(size: FSM.pt(43, scale: fs), weight: .bold))
                            .foregroundStyle(Color(red: 0.94, green: 0.12, blue: 0.08))
                    } else {
                        ZStack {
                            RoundedRectangle(cornerRadius: FSM.pt(7, scale: fs), style: .continuous)
                                .fill(Color(red: 0.41, green: 0.54, blue: 0.60))
                                .frame(width: FSM.pt(34, scale: fs), height: FSM.pt(35, scale: fs))
                            Image(systemName: "lock.fill")
                                .font(.system(size: FSM.pt(25, scale: fs), weight: .bold))
                                .foregroundStyle(Color.white.opacity(0.88))
                        }
                    }
                }
                .frame(width: FSM.pt(48, scale: fs))

                VStack(alignment: .leading, spacing: FSM.pt(5, scale: fs)) {
                    Text(stage.title)
                        .font(FSM.font(isActive ? 25 : 24, scale: fs, weight: .heavy))
                        .foregroundStyle(FSM.deepInk)
                        .lineLimit(2)
                        .minimumScaleFactor(0.70)
                        .allowsTightening(true)

                    Text(stage.subtitle)
                        .font(FSM.font(21, scale: fs, weight: .medium))
                        .foregroundStyle(Color(red: 0.22, green: 0.27, blue: 0.30))
                        .lineLimit(2)
                        .minimumScaleFactor(0.72)
                        .allowsTightening(true)

                    Text("预计 \(stage.minutes) 分钟")
                        .font(FSM.font(20, scale: fs, weight: .medium))
                        .foregroundStyle(FSM.subtitleInk)
                        .lineLimit(1)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, FSM.pt(22, scale: fs))
            .frame(width: cardW, height: cardH)
            .background(
                RoundedRectangle(cornerRadius: FSM.pt(22, scale: fs), style: .continuous)
                    .fill(Color.white.opacity(isActive ? 0.94 : 0.78))
                    .shadow(color: isActive ? FSM.activeGold.opacity(0.76) : .black.opacity(0.08), radius: FSM.pt(isActive ? 13 : 6, scale: fs))
                    .shadow(color: .black.opacity(0.10), radius: FSM.pt(8, scale: fs), y: FSM.pt(4, scale: fs))
            )
            .overlay(
                RoundedRectangle(cornerRadius: FSM.pt(22, scale: fs), style: .continuous)
                    .stroke(isActive ? FSM.activeGold.opacity(0.75) : Color.white.opacity(0.65), lineWidth: FSM.pt(isActive ? 3 : 1, scale: fs))
            )
        }
    }

    private func stageCalloutPointer(fillScale fs: CGFloat, isActive: Bool) -> some View {
        Triangle()
            .fill(Color.white.opacity(isActive ? 0.94 : 0.78))
            .frame(width: FSM.pt(25, scale: fs), height: FSM.pt(46, scale: fs))
    }

    // MARK: - 底部小贴士 + 操作栏

    private func routeBottomChrome(fillScale fs: CGFloat, canvasWidth: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            focusTipBar(fillScale: fs, width: canvasWidth - FSM.pt(FSM.tipSide * 2, scale: fs))
                .position(
                    x: canvasWidth / 2,
                    y: FSM.pt(FSM.tipTop + FSM.tipHeight / 2, scale: fs)
                )

            routeActionBar(fillScale: fs, width: canvasWidth)
                .position(
                    x: canvasWidth / 2,
                    y: FSM.pt(FSM.bottomSheetTop + FSM.bottomSheetHeight / 2, scale: fs)
                )
        }
        .frame(width: canvasWidth, height: FSM.refH * fs, alignment: .topLeading)
    }

    private func focusTipBar(fillScale fs: CGFloat, width: CGFloat) -> some View {
        HStack(spacing: FSM.pt(22, scale: fs)) {
            Group {
                if UIImage(named: FSM.mascot) != nil {
                    Image(FSM.mascot)
                        .resizable()
                        .renderingMode(.original)
                        .interpolation(.high)
                        .scaledToFit()
                } else {
                    Text("🐱")
                        .font(.system(size: FSM.pt(28, scale: fs)))
                }
            }
            .frame(
                width: FSM.pt(FSM.mascotSize.width, scale: fs),
                height: FSM.pt(FSM.mascotSize.height, scale: fs)
            )

            VStack(alignment: .leading, spacing: FSM.pt(9, scale: fs)) {
                Text("专注小贴士")
                    .font(FSM.font(27, scale: fs, weight: .heavy))
                    .foregroundStyle(FSM.focusBlue)
                Text(focusTipText)
                    .font(FSM.font(25, scale: fs, weight: .medium))
                    .foregroundStyle(FSM.deepInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }

            Spacer(minLength: 0)

            Image(systemName: "pawprint.fill")
                .font(.system(size: FSM.pt(58, scale: fs), weight: .bold))
                .foregroundStyle(Color(red: 0.45, green: 0.78, blue: 0.92).opacity(0.50))
                .padding(.trailing, FSM.pt(21, scale: fs))
        }
        .padding(.leading, FSM.pt(28, scale: fs))
        .padding(.trailing, FSM.pt(8, scale: fs))
        .frame(width: width, alignment: .leading)
        .frame(height: FSM.pt(FSM.tipHeight, scale: fs))
        .background(
            RoundedRectangle(cornerRadius: FSM.pt(18, scale: fs), style: .continuous)
                .fill(Color(red: 0.86, green: 0.97, blue: 1.0).opacity(0.93))
                .shadow(color: Color(red: 0.15, green: 0.55, blue: 0.72).opacity(0.20), radius: FSM.pt(6, scale: fs), y: FSM.pt(4, scale: fs))
        )
        .overlay(
            RoundedRectangle(cornerRadius: FSM.pt(18, scale: fs), style: .continuous)
                .stroke(Color.white.opacity(0.82), lineWidth: FSM.pt(2, scale: fs))
        )
    }

    private func routeActionBar(fillScale fs: CGFloat, width: CGFloat) -> some View {
        HStack(alignment: .center, spacing: 0) {
            Button(action: onOpenList) {
                bottomSideAction(
                    fillScale: fs,
                    asset: FSM.mapIcon,
                    fallbackSystem: "map.fill",
                    title: "查看大地图",
                    subtitle: "蓝图总进度"
                )
            }
            .buttonStyle(.plain)

            Button(action: advanceOrSettleCurrentRound) {
                VStack(spacing: FSM.pt(8, scale: fs)) {
                    Text(illuminatedFlagCount >= FSM.mapStageCount ? "结算本局" : "完成旗帜")
                        .font(FSM.font(31, scale: fs, weight: .heavy))
                        .foregroundStyle(.white)
                    Text("继续当前任务")
                        .font(FSM.font(20, scale: fs, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.92))
                }
                .frame(width: FSM.pt(273, scale: fs), height: FSM.pt(105, scale: fs))
                .background(
                    RoundedRectangle(cornerRadius: FSM.pt(18, scale: fs), style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 1.00, green: 0.86, blue: 0.14),
                                    Color(red: 1.00, green: 0.74, blue: 0.05)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .shadow(color: Color(red: 0.68, green: 0.44, blue: 0.04).opacity(0.38), radius: FSM.pt(8, scale: fs), y: FSM.pt(6, scale: fs))
                )
            }
            .buttonStyle(.plain)

            Button {
                withAnimation(.spring(response: 0.25, dampingFraction: 0.9)) {
                    showExitConfirmation = true
                }
            } label: {
                bottomSideAction(
                    fillScale: fs,
                    asset: FSM.treasureChest,
                    fallbackSystem: "rectangle.portrait.and.arrow.right",
                    title: "退出",
                    subtitle: "放弃本局"
                )
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, FSM.pt(40, scale: fs))
        .padding(.top, FSM.pt(28, scale: fs))
        .frame(height: FSM.pt(FSM.bottomSheetHeight, scale: fs), alignment: .top)
        .frame(width: width)
        .background(
            UnevenRoundedRectangle(
                topLeadingRadius: FSM.pt(42, scale: fs),
                bottomLeadingRadius: 0,
                bottomTrailingRadius: 0,
                topTrailingRadius: FSM.pt(42, scale: fs),
                style: .continuous
            )
            .fill(Color.white.opacity(0.98))
            .shadow(color: .black.opacity(0.12), radius: FSM.pt(11, scale: fs), y: FSM.pt(-4, scale: fs))
        )
    }

    private func bottomSideAction(
        fillScale fs: CGFloat,
        asset: String,
        fallbackSystem: String,
        title: String,
        subtitle: String
    ) -> some View {
        VStack(spacing: FSM.pt(8, scale: fs)) {
            Group {
                if UIImage(named: asset) != nil {
                    Image(asset)
                        .resizable()
                        .renderingMode(.original)
                        .interpolation(.high)
                        .scaledToFit()
                } else {
                    Image(systemName: fallbackSystem)
                        .font(.system(size: FSM.pt(38, scale: fs)))
                        .foregroundStyle(FSM.focusBlue)
                }
            }
            .frame(width: FSM.pt(59, scale: fs), height: FSM.pt(50, scale: fs))

            Text(title)
                .font(FSM.font(25, scale: fs, weight: .heavy))
                .foregroundStyle(FSM.deepInk)
                .lineLimit(1)
            Text(subtitle)
                .font(FSM.font(18, scale: fs, weight: .medium))
                .foregroundStyle(FSM.subtitleInk)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(width: FSM.pt(238, scale: fs))
    }

    private func formattedFocusElapsed(_ totalSeconds: Int) -> String {
        let m = totalSeconds / 60
        let s = totalSeconds % 60
        return String(format: "%02d:%02d", m, s)
    }

    private func advanceOrSettleCurrentRound() {
        guard illuminatedFlagCount < FSM.mapStageCount else {
            onContinueExpedition()
            return
        }

        withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
            localCompletedFlagCount += 1
        }
        playFlagLightSFX()
    }

    private func playFlagLightSFX() {
        guard let audioURL = Bundle.main.url(forResource: "sx", withExtension: "mp3") else {
            AudioServicesPlaySystemSound(1104)
            return
        }

        do {
            let player = try AVAudioPlayer(contentsOf: audioURL)
            player.volume = 0.95
            player.prepareToPlay()
            flagLightSFXPlayer = player
            player.play()
        } catch {
            AudioServicesPlaySystemSound(1104)
        }
    }

    // MARK: - 退出确认弹窗

    private func unfinishedWeekExitDialog(fillScale fs: CGFloat, canvasWidth: CGFloat, canvasHeight: CGFloat) -> some View {
        ZStack {
            Color.black.opacity(0.52)
                .ignoresSafeArea()

            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: FSM.pt(48, scale: fs), style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.87, green: 0.98, blue: 1.0),
                                Color(red: 0.97, green: 1.0, blue: 1.0)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: FSM.pt(48, scale: fs), style: .continuous)
                            .stroke(Color.white.opacity(0.96), lineWidth: FSM.pt(6, scale: fs))
                    )
                    .shadow(color: Color(red: 0.42, green: 0.91, blue: 1.0).opacity(0.62), radius: FSM.pt(16, scale: fs), y: 0)
                    .shadow(color: .black.opacity(0.22), radius: FSM.pt(18, scale: fs), y: FSM.pt(9, scale: fs))

                VStack(spacing: 0) {
                    exitWarningBadge(fillScale: fs)
                        .offset(y: FSM.pt(-60, scale: fs))

                    Text("本周还未完成")
                        .font(FSM.font(44, scale: fs, weight: .heavy))
                        .foregroundStyle(Color(red: 0.08, green: 0.24, blue: 0.46))
                        .padding(.top, FSM.pt(30, scale: fs))

                    exitDivider(fillScale: fs)
                        .padding(.top, FSM.pt(20, scale: fs))

                    VStack(alignment: .leading, spacing: FSM.pt(22, scale: fs)) {
                        Text("如果现在放弃：")
                            .font(FSM.font(26, scale: fs, weight: .bold))
                            .foregroundStyle(Color(red: 0.13, green: 0.19, blue: 0.30))

                        exitConsequenceRow(fillScale: fs, systemName: "doc.text", normal: "本周将记为", accent: "未闭合")
                        exitConsequenceRow(fillScale: fs, systemName: "chart.xyaxis.line", normal: "本周胜率：83% → ", accent: "75%")
                        exitConsequenceRow(fillScale: fs, systemName: "link", normal: "今日连胜", accent: "中断")
                        exitConsequenceRow(fillScale: fs, systemName: "shippingbox.fill", normal: "本周宝箱", accent: "无法领取")
                    }
                    .padding(.top, FSM.pt(24, scale: fs))
                    .frame(width: FSM.pt(420, scale: fs), alignment: .leading)

                    Button {
                        withAnimation(.spring(response: 0.24, dampingFraction: 0.9)) {
                            showExitConfirmation = false
                        }
                    } label: {
                        Text("继续完成本局任务")
                            .font(FSM.font(28, scale: fs, weight: .heavy))
                            .foregroundStyle(.white)
                            .frame(width: FSM.pt(460, scale: fs), height: FSM.pt(84, scale: fs))
                            .background(
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [
                                                Color(red: 0.14, green: 0.54, blue: 1.0),
                                                Color(red: 0.23, green: 0.82, blue: 0.96)
                                            ],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .overlay(Capsule().stroke(Color.white.opacity(0.45), lineWidth: FSM.pt(2, scale: fs)))
                                    .shadow(color: Color(red: 0.12, green: 0.54, blue: 1.0).opacity(0.45), radius: FSM.pt(6, scale: fs), y: FSM.pt(3, scale: fs))
                            )
                    }
                    .buttonStyle(.plain)
                    .padding(.top, FSM.pt(28, scale: fs))

                    Button {
                        onDismiss()
                    } label: {
                        Text("确认放弃")
                            .font(FSM.font(26, scale: fs, weight: .heavy))
                            .foregroundStyle(Color(red: 0.31, green: 0.22, blue: 0.11))
                            .frame(width: FSM.pt(460, scale: fs), height: FSM.pt(72, scale: fs))
                            .background(
                                Capsule()
                                    .fill(Color.white.opacity(0.92))
                                    .overlay(Capsule().stroke(Color(red: 0.86, green: 0.78, blue: 0.66), lineWidth: FSM.pt(2, scale: fs)))
                            )
                    }
                    .buttonStyle(.plain)
                    .padding(.top, FSM.pt(18, scale: fs))
                }
                .frame(width: FSM.pt(FSM.exitDialogWidth, scale: fs), height: FSM.pt(FSM.exitDialogHeight, scale: fs), alignment: .top)
            }
            .frame(width: FSM.pt(FSM.exitDialogWidth, scale: fs), height: FSM.pt(FSM.exitDialogHeight, scale: fs))
            .position(x: canvasWidth / 2, y: FSM.pt(900, scale: fs))
        }
        .frame(width: canvasWidth, height: canvasHeight)
    }

    private func exitWarningBadge(fillScale fs: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(Color(red: 0.82, green: 0.96, blue: 1.0))
                .frame(width: FSM.pt(136, scale: fs), height: FSM.pt(136, scale: fs))
                .overlay(Circle().stroke(Color.white.opacity(0.96), lineWidth: FSM.pt(6, scale: fs)))
                .shadow(color: Color(red: 0.42, green: 0.91, blue: 1.0).opacity(0.44), radius: FSM.pt(14, scale: fs))

            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: FSM.pt(72, scale: fs), weight: .black))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color(red: 1.0, green: 0.84, blue: 0.25), Color(red: 0.98, green: 0.50, blue: 0.10)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .shadow(color: .white.opacity(0.8), radius: FSM.pt(1, scale: fs))
        }
    }

    private func exitDivider(fillScale fs: CGFloat) -> some View {
        HStack(spacing: FSM.pt(16, scale: fs)) {
            Circle().fill(Color(red: 0.53, green: 0.78, blue: 0.92)).frame(width: FSM.pt(5, scale: fs), height: FSM.pt(5, scale: fs))
            Rectangle().fill(Color(red: 0.58, green: 0.80, blue: 0.91).opacity(0.7)).frame(width: FSM.pt(144, scale: fs), height: FSM.pt(1, scale: fs))
            Diamond()
                .fill(Color(red: 0.46, green: 0.74, blue: 0.90))
                .frame(width: FSM.pt(16, scale: fs), height: FSM.pt(16, scale: fs))
            Rectangle().fill(Color(red: 0.58, green: 0.80, blue: 0.91).opacity(0.7)).frame(width: FSM.pt(144, scale: fs), height: FSM.pt(1, scale: fs))
            Circle().fill(Color(red: 0.53, green: 0.78, blue: 0.92)).frame(width: FSM.pt(5, scale: fs), height: FSM.pt(5, scale: fs))
        }
    }

    private func exitConsequenceRow(fillScale fs: CGFloat, systemName: String, normal: String, accent: String) -> some View {
        HStack(spacing: FSM.pt(18, scale: fs)) {
            Image(systemName: systemName)
                .font(.system(size: FSM.pt(28, scale: fs), weight: .bold))
                .foregroundStyle(Color(red: 0.28, green: 0.33, blue: 0.39))
                .frame(width: FSM.pt(32, scale: fs))
            HStack(spacing: 0) {
                Text(normal)
                    .foregroundStyle(FSM.deepInk)
                Text(accent)
                    .foregroundStyle(FSM.hintOrange)
            }
            .font(FSM.font(25, scale: fs, weight: .bold))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.82)
    }
}

private struct Diamond: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
        path.closeSubpath()
        return path
    }
}

#if DEBUG
struct ActionFocusStepMapPage_Previews: PreviewProvider {
    static var previews: some View {
        ActionFocusStepMapPage(
            scale: 1,
            context: ActionFocusStepDisplayContext(
                stepTitle: "打开设计文件",
                stepIndex: 2,
                totalSteps: 16,
                stepMinutes: 5,
                stepStatuses: Array(repeating: SOPAssistAtomStatus.done, count: 5)
                    + [.active] + Array(repeating: SOPAssistAtomStatus.todo, count: 10),
                stepTitles: (1 ... 16).map { "清单项 \($0)" },
                hasDetailedSteps: true,
                islandLabel: "产品岛",
                taskScopeLabel: "命核首页设计",
                stepCoinRewards: Array(repeating: 20, count: 16),
                routeStages: ActionFocusStepDisplayContext.buildRouteStages(
                    stages: ["需求澄清", "方案设计", "执行落地"],
                    stageIDs: ["s1", "s2", "s3"],
                    steps: (1 ... 16).map { idx in
                        SOPAssistAtomStep(
                            title: "清单项 \(idx)",
                            durationMinutes: 5,
                            status: idx <= 5 ? .done : (idx == 6 ? .active : .todo),
                            belongsToStageName: idx <= 6 ? "需求澄清" : (idx <= 11 ? "方案设计" : "执行落地")
                        )
                    },
                    fallbackMinutes: 5
                )
            ),
            mapContext: ActionFocusStepMapDisplayContext(
                chapterSubtitle: "打造你的第一款产品",
                chapterCompleted: 1,
                chapterTotal: 8,
                levelNodes: [],
                expeditionRemainingSeconds: 8132
            ),
            elapsedSeconds: 208,
            onOpenList: {},
            onDismiss: {},
            onContinueExpedition: {}
        )
        .previewDisplayName("效果图二 · 3 阶段 16 项")
    }
}
#endif
