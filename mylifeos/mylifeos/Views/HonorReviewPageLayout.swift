//
//  HonorReviewPageLayout.swift
//  mylifeos
//
//  荣耀 tab — 主页「荣耀殿堂」见 HonorHallPageLayout；子页（复盘/段位/设置）仍在本文件。全屏底图见 MainTab.honor（0c9f）。
//

import Charts
import SwiftUI
import UIKit

private enum HonorReview {
    static func scale(_ width: CGFloat) -> CGFloat { GamePageTypography.scale(for: width) }

    static let titleGreen = Color(red: 0.10, green: 0.32, blue: 0.18)
    static let bodyText = Color(red: 45 / 255, green: 75 / 255, blue: 68 / 255)
    static let mutedText = Color(red: 0.38, green: 0.42, blue: 0.44)
    static let accentGreen = Color(red: 0.18, green: 0.62, blue: 0.32)
    static let upliftGreen = Color(red: 0.12, green: 0.55, blue: 0.28)
    /// 高清去底宝箱（蓝图页同款）
    static let hdTreasureChestAsset = "已移除背景的9feebb75-c80e-478d-aaa0-489f5ebb56c7"
    static let treasureChestAsset = hdTreasureChestAsset
    static let incomeChestAsset = hdTreasureChestAsset
    // 段位徽章不再使用硬编码常量；统一调用 `rankBadgeAsset(forRankIndex:)`，按当前段位返回 98fc/5005/d337/223f/505f2/c715/88b8。
    static let dailyReportHeroAsset = "64f5c94e"
    /// 今日宝箱已开启页：晃动前关闭态宝箱
    static let dailyChestClosedHeroAsset = "6d1"
    /// 今日宝箱已开启页：晃动后打开态宝箱
    static let dailyChestOpenedHeroAsset = "11f4"

    /// 子页在系统安全顶（刘海/灵动岛）之下的额外留白（乘以 scale）
    static let extraBelowSafeTopScale: CGFloat = 18
    /// 荣耀殿堂主页：木牌标题紧贴刘海下沿（乘以 scale）
    static let hallBelowSafeTopScale: CGFloat = 4
    /// 战报主页：标题区尽量贴近刘海下沿（乘以 scale）
    static let homeBelowSafeTopScale: CGFloat = 0
    /// 战报主页横向边距（略大则白卡相对更窄、更接近参考留白）
    static let homeContentSideInsetScale: CGFloat = 24
    /// 宝箱结算页横向边距（与主页同系，略收一点以迁就顶栏按钮）
    static let dailyChestSideInsetScale: CGFloat = 21
}

private struct HonorDayDatum: Identifiable {
    let id: String
    let shortLabel: String
    let hours: Double
}

private struct HonorMonthCell: Identifiable {
    let id: String
    let day: Int?
    let coins: Int
    let isPastOrToday: Bool
    let muted: Bool
    let highlight: Bool
}

private func honorDecodedTasks(from store: String) -> [TaskItem] {
    guard let data = store.data(using: .utf8),
          let rows = try? JSONDecoder().decode([TaskItem].self, from: data) else { return [] }
    return rows
}

private func honorFocusMinutesByDay(from tasks: [TaskItem]) -> [Date: Int] {
    let cal = Calendar.current
    var out: [Date: Int] = [:]
    for task in tasks where task.status == .completed {
        guard let ts = task.completedAtTimeInterval else { continue }
        let day = cal.startOfDay(for: Date(timeIntervalSince1970: ts))
        let seconds = task.actualSeconds ?? max(60, task.estimatedMinutes * 60)
        out[day, default: 0] += max(0, Int((Double(seconds) / 60.0).rounded()))
    }
    return out
}

/// 段位详情等子页全屏铺底（与行动页 `bce6bbf1` 一致，避免荣耀 Tab 底图 `0c9f` 从 ScrollView 下方透出造成「上下两张图」）。
private struct HonorRankDetailBackdrop: View {
    var body: some View {
        let bounds = UIScreen.main.bounds
        Image("bce6bbf1")
            .interpolation(.high)
            .antialiased(true)
            .resizable()
            .scaledToFill()
            .frame(width: bounds.width, height: bounds.height)
            .clipped()
            .ignoresSafeArea()
    }
}

private extension View {
    func honorCardBackdrop(scale: CGFloat) -> some View {
        background {
            RoundedRectangle(cornerRadius: 19 * scale, style: .continuous)
                .fill(Color.white.opacity(0.96))
                .shadow(color: .black.opacity(0.065), radius: 9 * scale, y: 3 * scale)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 19 * scale, style: .continuous)
                .strokeBorder(Color.white.opacity(0.85), lineWidth: 1)
        }
    }
}

@ViewBuilder
private func honorTreasureChestImage(width: CGFloat, height: CGFloat) -> some View {
    Image(HonorReview.treasureChestAsset)
        .resizable()
        .renderingMode(.original)
        .interpolation(.high)
        .antialiased(true)
        .scaledToFit()
        .frame(width: width, height: height)
        .shadow(color: Color(red: 0.55, green: 0.32, blue: 0.08).opacity(0.22), radius: max(4, width * 0.06), y: max(2, width * 0.03))
}

struct HonorReviewPageContent: View {
    enum Route {
        case home
        case settings
        case dailyChestReport
        case focusTrend
        case rankDetail
    }

    @Binding var route: Route

    var body: some View {
        GeometryReader { geo in
            HonorReviewPageInner(
                route: $route,
                width: geo.size.width
            )
            .frame(width: geo.size.width, height: max(geo.size.height, 1), alignment: .top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct HonorReviewPageInner: View {
    @Environment(\.applicationIntent) private var applicationIntent
    @Binding var route: HonorReviewPageContent.Route
    let width: CGFloat
    @State private var shouldOpenRankDetail = false

    private func openDailyReport() {
        TelemetryTracker.shared.track(
            "victory_report_generated",
            properties: [
                "report_id": "daily-" + todayDateKey(),
                "report_type": "daily_chest_report",
            ]
        )
        withAnimation(.easeInOut(duration: 0.2)) {
            route = .dailyChestReport
        }
    }

    private func openSettings() {
        withAnimation(.easeInOut(duration: 0.2)) {
            route = .settings
        }
    }

    private func openFocusTrend() {
        withAnimation(.easeInOut(duration: 0.2)) {
            route = .focusTrend
        }
    }

    private func openRankDetail() {
        withAnimation(.easeInOut(duration: 0.2)) {
            route = .rankDetail
        }
    }

    var body: some View {
        let s = HonorReview.scale(width)
        let honorTopInset = AppSafeAreaInset.keyWindowTop() + HonorReview.extraBelowSafeTopScale * s
        let honorHallTopInset = AppSafeAreaInset.keyWindowTop() + HonorReview.hallBelowSafeTopScale * s
        VStack(spacing: 0) {
            if route == .settings {
                HonorSettingsReplicaPage(
                    scale: s,
                    topInset: honorTopInset,
                    onBack: { route = .home }
                )
            } else if route == .dailyChestReport {
                HonorDailyChestReportPage(
                    scale: s,
                    topInset: honorTopInset,
                    onBack: { route = .home }
                )
            } else if route == .focusTrend {
                HonorFocusTrendPage(
                    scale: s,
                    topInset: honorTopInset,
                    onBack: { route = .home },
                    onOpenRank: openRankDetail
                )
            } else if route == .rankDetail {
                HonorRankDetailPage(
                    scale: s,
                    topInset: honorTopInset,
                    onBack: { route = .home }
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                HonorHallPageContent(
                    scale: s,
                    topInset: honorHallTopInset,
                    onOpenLoot: openDailyReport,
                    onOpenSettings: openSettings,
                    onOpenRankDetail: openRankDetail
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(.bottom, 4)
        .onReceive(NotificationCenter.default.publisher(for: .openHonorRankDetail)) { _ in
            route = .rankDetail
        }
        .onAppear {
            shouldOpenRankDetail = applicationIntent.productionFlowViewState.honorOpenRankDetail
            if shouldOpenRankDetail {
                route = .rankDetail
                shouldOpenRankDetail = false
                Task { _ = await applicationIntent.setHonorRankDetailPresented(false) }
            }
            NotificationCenter.default.post(
                name: .insightSuppressTabBackground,
                object: route == .rankDetail
            )
        }
        .onDisappear {
            NotificationCenter.default.post(name: .insightSuppressTabBackground, object: false)
        }
        .onChange(of: route) { _, newRoute in
            NotificationCenter.default.post(
                name: .insightSuppressTabBackground,
                object: newRoute == .rankDetail
            )
            if newRoute == .dailyChestReport {
                TelemetryTracker.shared.track(
                    "victory_report_viewed",
                    properties: [
                        "report_id": "daily-" + todayDateKey(),
                        "report_type": "daily_chest_report",
                    ]
                )
            }
        }
    }

    private func todayDateKey() -> String {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "en_US_POSIX")
        fmt.dateFormat = "yyyy-MM-dd"
        return fmt.string(from: Date())
    }
}

// MARK: - 今日战报主页

private struct HonorBattleReportHomePage: View {
    @Environment(\.applicationIntent) private var applicationIntent
    private var gameState: ActionGameViewState { applicationIntent.actionGameState }
    private var tasksStore: String { applicationIntent.productionFlowViewState.tasksStore }
    private var todayFocusSeconds: Int { applicationIntent.productionFlowViewState.todayFocusSeconds }
    @State private var didSetTomorrowMainLine = false

    let scale: CGFloat
    let topInset: CGFloat
    let onOpenLoot: () -> Void
    let onOpenSettings: () -> Void

    private var decodedTasks: [TaskItem] { honorDecodedTasks(from: tasksStore) }

    private var todayCompletedTasks: [TaskItem] {
        let start = Calendar.current.startOfDay(for: Date()).timeIntervalSince1970
        return decodedTasks
            .filter { $0.status == .completed && ($0.completedAtTimeInterval ?? 0) >= start }
            .sorted { ($0.completedAtTimeInterval ?? 0) > ($1.completedAtTimeInterval ?? 0) }
    }

    private var primaryCompletedTask: TaskItem? { todayCompletedTasks.first }

    private var mainTaskTitle: String {
        let raw = primaryCompletedTask?.name.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return raw.isEmpty ? "写出 3 条提薪证据" : raw
    }

    private var primaryDomainTitle: String {
        guard let task = primaryCompletedTask else { return "财富自由" }
        let sourceTitle = task.sourceTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !sourceTitle.isEmpty { return sourceTitle }
        let goal = task.mainLineGoalTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !goal.isEmpty { return goal }
        return applicationIntent.expeditionDisplayName(for: task.source)
    }

    private var todayFocusMinutes: Int {
        let fromTasks = todayCompletedTasks.reduce(0) { partial, task in
            partial + max(1, Int((Double(task.actualSeconds ?? task.estimatedMinutes * 60) / 60.0).rounded()))
        }
        return max(fromTasks, Int((Double(todayFocusSeconds) / 60.0).rounded()))
    }

    private var cognitionCardTitle: String {
        if let card = todayCompletedTasks.compactMap({ $0.attachedCardName?.trimmingCharacters(in: .whitespacesAndNewlines) }).first(where: { !$0.isEmpty }) {
            return card
        }
        return "提薪谈判卡点"
    }

    private var blueprintTiles: [(asset: String, title: String, subtitle: String)] {
        let completed = Set(todayCompletedTasks.map { task -> String in
            let raw = task.sourceTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return raw.isEmpty ? applicationIntent.expeditionDisplayName(for: task.source) : raw
        })
        let second = primaryDomainTitle == "财富自由" ? "自媒体运营" : "财富自由"
        return [
            ("79eb", primaryDomainTitle, todayCompletedTasks.isEmpty ? "待推进" : "今日已推进"),
            ("cfbf", second, "待恢复"),
            ("4b23", completed.contains("健康管理") ? "健康管理" : "健康管理", "待恢复"),
        ]
    }

    private var weekCompletedTasks: [TaskItem] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let weekStart = cal.date(byAdding: .day, value: -6, to: today) ?? today
        let stamp = weekStart.timeIntervalSince1970
        return decodedTasks.filter { $0.status == .completed && ($0.completedAtTimeInterval ?? 0) >= stamp }
    }

    private var weeklyFocusMinutes: Int {
        weekCompletedTasks.reduce(0) { partial, task in
            partial + max(1, Int((Double(task.actualSeconds ?? task.estimatedMinutes * 60) / 60.0).rounded()))
        }
    }

    private var actionStreakDays: Int {
        let cal = Calendar.current
        let completedDays = Set(decodedTasks.compactMap { task -> Date? in
            guard task.status == .completed, let ts = task.completedAtTimeInterval else { return nil }
            return cal.startOfDay(for: Date(timeIntervalSince1970: ts))
        })
        var streak = 0
        var day = cal.startOfDay(for: Date())
        while completedDays.contains(day) {
            streak += 1
            guard let previous = cal.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return streak
    }

    private var tomorrowTaskTitle: String {
        let raw = decodedTasks.first(where: { $0.status != .completed })?.name.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return raw.isEmpty ? "继续推进\(primaryDomainTitle)" : raw
    }

    private var shareSummaryText: String {
        "今日荣耀：完成 \(todayCompletedTasks.count) 项任务 · \(gameState.currentRank.name)段位 · 专注 \(max(15, todayFocusMinutes)) 分钟"
    }

    private var milestoneSteps: [String] {
        if let steps = primaryCompletedTask?.attachedCardSteps?.filter({ !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }), !steps.isEmpty {
            return Array(steps.prefix(5))
        }
        return ["梳理事实", "整理证据", "演练表达", "正式开口", "完成更新"]
    }

    private var milestoneCurrentIndex: Int {
        let completed = min(todayCompletedTasks.count, milestoneSteps.count)
        if completed == 0 { return 0 }
        return min(milestoneSteps.count - 1, max(0, completed - 1))
    }

    private var breakthroughPointCount: Int {
        max(1, todayCompletedTasks.count + (todayCompletedTasks.isEmpty ? 2 : 1))
    }

    private var territoryAdvancePercent: String {
        todayCompletedTasks.isEmpty ? "+0%" : "+8%"
    }

    private var battleReportEntries: [(time: String, icon: String, text: String)] {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "zh_CN")
        fmt.dateFormat = "HH:mm"
        var rows: [(String, String, String)] = []
        for task in todayCompletedTasks.prefix(3) {
            let ts = task.completedAtTimeInterval.map { fmt.string(from: Date(timeIntervalSince1970: $0)) } ?? "--:--"
            let name = task.name.trimmingCharacters(in: .whitespacesAndNewlines)
            rows.append((ts, "checkmark.seal.fill", "你完成了 \(name.isEmpty ? mainTaskTitle : name)"))
        }
        if rows.isEmpty {
            rows = [
                ("09:22", "checkmark.seal.fill", "你完成了 \(mainTaskTitle)"),
                ("11:05", "bolt.fill", "你突破了 害怕被否定的阻碍"),
                ("14:40", "flag.fill", "你推进了 \(cognitionCardTitle)·演练表达阶段"),
            ]
        }
        return rows
    }

    private var tomorrowSuggestionTitle: String {
        let raw = tomorrowTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        if raw.contains("开场") || raw.contains("提薪") || raw.contains("提新") {
            return raw
        }
        return "准备1句提薪开场白"
    }

    private var tomorrowSuggestionDetail: String {
        "清晰表达目的，降低沟通门槛"
    }

    private var tomorrowSuggestionMinutes: Int {
        decodedTasks.first(where: { $0.status != .completed })?.estimatedMinutes ?? 10
    }

    private func setTomorrowAsMainLine() {
        guard let data = tasksStore.data(using: .utf8),
              var tasks = try? JSONDecoder().decode([TaskItem].self, from: data),
              !tasks.isEmpty else { return }
        let targetName = tomorrowTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let targetIndex = tasks.firstIndex {
            $0.status != .completed && $0.name.trimmingCharacters(in: .whitespacesAndNewlines) == targetName
        } ?? tasks.firstIndex { $0.status != .completed }
        guard let targetIndex else { return }

        let targetID = tasks[targetIndex].id
        for idx in tasks.indices {
            if tasks[idx].id == targetID {
                tasks[idx].type = .mainLine
            } else if tasks[idx].status != .completed, tasks[idx].type == .mainLine {
                tasks[idx].type = .sideLine
            }
        }
        guard let encoded = try? JSONEncoder().encode(tasks),
              let store = String(data: encoded, encoding: .utf8) else { return }
        Task { _ = await applicationIntent.saveHonorTasks(store) }
        didSetTomorrowMainLine = true
        NotificationCenter.default.post(name: .actionTasksStoreDidMutateExternally, object: nil)
        TelemetryTracker.shared.track(
            "next_action_generated",
            properties: [
                "report_id": "daily-" + todayDateKey(),
                "action_id": targetID,
                "clicked_next_action": true,
            ]
        )
    }

    private var homeHeroTopInset: CGFloat {
        AppSafeAreaInset.keyWindowTop() + HonorReview.homeBelowSafeTopScale * scale
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 12 * scale) {
                gloryHomeHeader

                VStack(spacing: 0) {
                    rankBadgeSection
                        .padding(.top, -4 * scale)

                    todayBreakthroughCard
                        .padding(.top, -24 * scale)
                }

                milestoneProgressCard
                todayLootCard
                gloryBattleReportCard
                tomorrowSuggestionBanner
                gloryBottomDualButtons
            }
            .padding(.horizontal, HonorReview.homeContentSideInsetScale * scale)
            .padding(.bottom, AppSafeAreaInset.keyWindowBottom() + 26 * scale)
            .frame(maxWidth: .infinity, minHeight: UIScreen.main.bounds.height, alignment: .top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .onAppear {
            TelemetryTracker.shared.track(
                "victory_report_viewed",
                properties: [
                    "report_id": "daily-" + todayDateKey(),
                    "report_type": "honor_home_report",
                    "viewed_duration": 0,
                ]
            )
        }
    }

    private func todayDateKey() -> String {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "en_US_POSIX")
        fmt.dateFormat = "yyyy-MM-dd"
        return fmt.string(from: Date())
    }

    /// 顶部：`79e1` 与行动页「今日行动」顶栏同高（48×scale），水平居中；左右为资料与分享。
    private var gloryHomeHeader: some View {
        ZStack(alignment: .top) {
            Image("79e1")
                .resizable()
                .renderingMode(.original)
                .interpolation(.high)
                .antialiased(true)
                .scaledToFit()
                .frame(maxWidth: .infinity)
                .frame(maxHeight: 48 * scale)
                .shadow(color: .black.opacity(0.12), radius: 4 * scale, y: 2 * scale)
                .padding(.top, homeHeroTopInset)

            HStack(alignment: .top, spacing: 0) {
                Button(action: onOpenSettings) {
                    HStack(spacing: 6 * scale) {
                        Image("bc69")
                            .resizable()
                            .renderingMode(.original)
                            .scaledToFit()
                            .frame(width: 34 * scale, height: 34 * scale)
                            .background(Color.white.opacity(0.92), in: Circle())
                            .overlay(Circle().stroke(Color.white, lineWidth: 1))
                        VStack(alignment: .leading, spacing: 1 * scale) {
                            Text("RMP Life OS")
                                .gameFont(.captionHeavy, scale: scale)
                                .foregroundStyle(Color(red: 0.12, green: 0.20, blue: 0.34))
                                .lineLimit(1)
                            Text("远征新手")
                                .gameFont(.micro, scale: scale)
                                .foregroundStyle(Color(red: 0.42, green: 0.50, blue: 0.58))
                                .lineLimit(1)
                        }
                    }
                }
                .buttonStyle(.plain)

                Spacer(minLength: 0)

                ShareLink(item: shareSummaryText) {
                    HStack(spacing: 4 * scale) {
                        Image(systemName: "square.and.arrow.up")
                            .gameFont(.chip, scale: scale)
                        Text("分享")
                            .gameFont(.chip, scale: scale)
                    }
                    .foregroundStyle(Color(red: 0.16, green: 0.36, blue: 0.66))
                    .padding(.horizontal, 11 * scale)
                    .padding(.vertical, 7 * scale)
                    .background(Color.white.opacity(0.94), in: Capsule(style: .continuous))
                    .overlay(Capsule(style: .continuous).stroke(Color.white, lineWidth: 1))
                    .shadow(color: .black.opacity(0.10), radius: 4 * scale, y: 2 * scale)
                }
                .buttonStyle(.plain)
            }
            .padding(.top, homeHeroTopInset + 6 * scale)
        }
        .frame(height: homeHeroTopInset + 54 * scale)
    }

    /// 段位徽章叠在 Tab 全屏底图 `tmp_filec` 中央石台上，尺寸对齐设计稿主视觉。
    private var rankBadgeSection: some View {
        let litStars = rankSubTierLitStarCount(forRankIndex: gameState.rankIndex)
        let privileges = privileges(
            forRankIndex: gameState.rankIndex,
            accumulatedActiveDays: gameState.accumulatedActiveDays
        )
        let badgeSide = 196 * scale
        let isBronzeTier = rankMajorTierIndex(forRankIndex: gameState.rankIndex) == 0

        return VStack(spacing: 6 * scale) {
            ZStack {
                if isBronzeTier {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color(red: 0.72, green: 0.52, blue: 0.28).opacity(0.42),
                                    Color(red: 0.38, green: 0.26, blue: 0.14).opacity(0.12),
                                    Color.clear,
                                ],
                                center: .center,
                                startRadius: 8 * scale,
                                endRadius: badgeSide * 0.62
                            )
                        )
                        .frame(width: badgeSide * 1.15, height: badgeSide * 1.15)
                        .blur(radius: 2 * scale)

                    HStack(spacing: badgeSide * 0.92) {
                        honorBronzeLaurel(side: .leading)
                        honorBronzeLaurel(side: .trailing)
                    }
                    .offset(y: badgeSide * 0.08)

                    HStack(spacing: badgeSide * 0.78) {
                        honorBronzeSparkle
                        honorBronzeSparkle
                    }
                    .offset(y: -badgeSide * 0.42)
                }

                Image(rankBadgeAsset(forRankIndex: gameState.rankIndex))
                    .resizable()
                    .renderingMode(.original)
                    .interpolation(.high)
                    .antialiased(true)
                    .scaledToFit()
                    .frame(width: badgeSide, height: badgeSide)
                    .kingBreathingEffect(enabled: privileges.hasKingBreathingEffect)
                    .shadow(color: .black.opacity(0.22), radius: 14 * scale, y: 7 * scale)
            }

            Text("\(gameState.currentRank.name)段位")
                .gameFont(.subtitle, scale: scale)
                .foregroundStyle(.white)
                .padding(.horizontal, 22 * scale)
                .padding(.vertical, 6 * scale)
                .background(
                    Capsule(style: .continuous)
                        .fill(
                            isBronzeTier
                                ? LinearGradient(
                                    colors: [
                                        Color(red: 0.42, green: 0.28, blue: 0.12).opacity(0.88),
                                        Color(red: 0.24, green: 0.14, blue: 0.06).opacity(0.82),
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                                : LinearGradient(
                                    colors: [
                                        Color(red: 0.20, green: 0.12, blue: 0.06).opacity(0.68),
                                        Color(red: 0.20, green: 0.12, blue: 0.06).opacity(0.68),
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                        )
                )
                .overlay {
                    if isBronzeTier {
                        Capsule(style: .continuous)
                            .stroke(Color(red: 0.92, green: 0.74, blue: 0.38).opacity(0.55), lineWidth: 1)
                    }
                }

            HStack(spacing: 8 * scale) {
                ForEach(0..<3, id: \.self) { idx in
                    Image(systemName: idx < litStars ? "star.fill" : "star")
                        .gameFont(.statValue, scale: scale)
                        .foregroundStyle(
                            idx < litStars
                                ? Color(red: 1.0, green: 0.72, blue: 0.08)
                                : Color.white.opacity(0.42)
                        )
                        .shadow(color: .black.opacity(0.12), radius: 1, y: 1)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .offset(y: -12 * scale)
        .padding(.bottom, 0)
    }

    private enum HonorBronzeLaurelSide { case leading, trailing }

    private func honorBronzeLaurel(side: HonorBronzeLaurelSide) -> some View {
        Image(systemName: side == .leading ? "laurel.leading" : "laurel.trailing")
            .gameFont(.heroLarge, scale: scale)
            .foregroundStyle(
                LinearGradient(
                    colors: [
                        Color(red: 0.96, green: 0.82, blue: 0.42),
                        Color(red: 0.62, green: 0.44, blue: 0.18),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .shadow(color: Color(red: 0.35, green: 0.22, blue: 0.08).opacity(0.35), radius: 3 * scale, y: 1 * scale)
            .opacity(0.92)
    }

    private var honorBronzeSparkle: some View {
        Image(systemName: "sparkle")
            .gameFont(.chip, scale: scale)
            .foregroundStyle(Color(red: 1.0, green: 0.88, blue: 0.52).opacity(0.85))
            .shadow(color: .black.opacity(0.15), radius: 2 * scale, y: 1 * scale)
    }

    private var todayBreakthroughCard: some View {
        softReportCard {
            VStack(alignment: .leading, spacing: 14 * scale) {
                plainSectionTitle("今日突破")
                HStack(alignment: .top, spacing: 0) {
                    breakthroughMetricColumn(
                        asset: "ff05",
                        title: "击破卡点",
                        value: "\(breakthroughPointCount)",
                        subtitle: "害怕被否定等"
                    )
                    breakthroughMetricColumn(
                        system: "checklist",
                        tint: HonorReview.accentGreen,
                        title: "完成任务",
                        value: "\(todayCompletedTasks.isEmpty ? 2 : todayCompletedTasks.count)项",
                        subtitle: "演练表达等"
                    )
                    breakthroughMetricColumn(
                        system: "flag.fill",
                        tint: Color(red: 0.90, green: 0.68, blue: 0.14),
                        title: "领地推进",
                        value: territoryAdvancePercent,
                        subtitle: "自由岛进度"
                    )
                }
            }
        }
    }

    private var milestoneProgressCard: some View {
        softReportCard {
            VStack(alignment: .leading, spacing: 14 * scale) {
                HStack {
                    plainSectionTitle("里程碑推进")
                    Spacer(minLength: 0)
                    Text("查看完整轨迹 >")
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(Color(red: 0.22, green: 0.47, blue: 0.96))
                }
                HStack(alignment: .top, spacing: 0) {
                    ForEach(Array(milestoneSteps.enumerated()), id: \.offset) { idx, step in
                        milestoneStepNode(index: idx, title: step, isLast: idx == milestoneSteps.count - 1)
                    }
                }
            }
        }
    }

    private var todayLootCard: some View {
        softReportCard {
            VStack(alignment: .leading, spacing: 14 * scale) {
                plainSectionTitle("今日战利品")
                HStack(spacing: 0) {
                    lootRewardTile(asset: "dea", title: "+50", subtitle: "EXP")
                    lootRewardTile(asset: "401", title: "+1", subtitle: "认知卡")
                    lootRewardTile(asset: "809d", title: "+20", subtitle: "宠物能量")
                    lootRewardTile(asset: "fc1c", title: "+1", subtitle: "宝箱券")
                }
                Button(action: onOpenLoot) {
                    Text("开启今日战利品")
                        .gameFont(.section, scale: scale)
                        .foregroundStyle(Color(red: 0.42, green: 0.24, blue: 0.06))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14 * scale)
                        .background(
                            LinearGradient(
                                colors: [
                                    Color(red: 1.0, green: 0.86, blue: 0.42),
                                    Color(red: 0.96, green: 0.68, blue: 0.22),
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            in: Capsule(style: .continuous)
                        )
                        .overlay(
                            Capsule(style: .continuous)
                                .stroke(Color.white.opacity(0.65), lineWidth: 1)
                        )
                        .shadow(color: Color(red: 0.72, green: 0.42, blue: 0.08).opacity(0.28), radius: 6 * scale, y: 3 * scale)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var gloryBattleReportCard: some View {
        softReportCard {
            HStack(alignment: .top, spacing: 10 * scale) {
                VStack(alignment: .leading, spacing: 12 * scale) {
                    plainSectionTitle("荣耀战报")
                    ForEach(Array(battleReportEntries.enumerated()), id: \.offset) { _, row in
                        HStack(alignment: .top, spacing: 8 * scale) {
                            Text(row.time)
                                .font(.system(size: 12 * scale, weight: .bold, design: .monospaced))
                                .foregroundStyle(HonorReview.mutedText)
                                .frame(width: 42 * scale, alignment: .leading)
                            Image(systemName: row.icon)
                                .gameFont(.bodyBold, scale: scale)
                                .foregroundStyle(Color(red: 0.32, green: 0.56, blue: 0.92))
                                .frame(width: 18 * scale)
                            Text(row.text)
                                .gameFont(.body, scale: scale)
                                .foregroundStyle(HonorReview.bodyText)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                Spacer(minLength: 0)
                Image("1a64b")
                    .resizable()
                    .renderingMode(.original)
                    .scaledToFit()
                    .frame(width: 78 * scale, height: 72 * scale)
            }
        }
    }

    private var tomorrowSuggestionBanner: some View {
        HStack(alignment: .center, spacing: 10 * scale) {
            VStack(alignment: .leading, spacing: 6 * scale) {
                Text("明日建议")
                    .gameFont(.captionHeavy, scale: scale)
                    .foregroundStyle(Color(red: 0.20, green: 0.38, blue: 0.62))
                Text(tomorrowSuggestionTitle)
                    .gameFont(.rowTitle, scale: scale)
                    .foregroundStyle(HonorReview.bodyText)
                Text(tomorrowSuggestionDetail)
                    .gameFont(.hint, scale: scale)
                    .foregroundStyle(HonorReview.mutedText)
                Text("预计 \(tomorrowSuggestionMinutes) 分钟")
                    .gameFont(.captionBold, scale: scale)
                    .foregroundStyle(HonorReview.mutedText.opacity(0.85))
            }
            Spacer(minLength: 0)
            Button(action: setTomorrowAsMainLine) {
                Text(didSetTomorrowMainLine ? "已准备" : "去准备")
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16 * scale)
                    .padding(.vertical, 10 * scale)
                    .background(Color(red: 0.22, green: 0.47, blue: 0.96), in: Capsule(style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(14 * scale)
        .background(
            RoundedRectangle(cornerRadius: 19 * scale, style: .continuous)
                .fill(Color(red: 0.90, green: 0.96, blue: 1.0).opacity(0.96))
                .shadow(color: .black.opacity(0.06), radius: 8 * scale, y: 3 * scale)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 19 * scale, style: .continuous)
                .stroke(Color.white.opacity(0.85), lineWidth: 1)
        )
    }

    private var gloryBottomDualButtons: some View {
        HStack(spacing: 10 * scale) {
            Button {
                setTomorrowAsMainLine()
                NotificationCenter.default.post(name: .honorRequestContinueTomorrowChallenge, object: nil)
            } label: {
                VStack(spacing: 4 * scale) {
                    Text("明日继续挑战")
                        .gameFont(.rowTitle, scale: scale)
                        .foregroundStyle(Color(red: 0.42, green: 0.24, blue: 0.06))
                    Text("开启新的小胜利")
                        .gameFont(.caption, scale: scale)
                        .foregroundStyle(Color(red: 0.52, green: 0.34, blue: 0.14))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14 * scale)
                .background(
                    LinearGradient(
                        colors: [
                            Color(red: 1.0, green: 0.88, blue: 0.48),
                            Color(red: 0.95, green: 0.70, blue: 0.24),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    in: RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                )
            }
            .buttonStyle(.plain)

            Button {
                NotificationCenter.default.post(name: .honorRequestOpenCognitionCards, object: nil)
            } label: {
                VStack(spacing: 4 * scale) {
                    Text("回顾认知卡")
                        .gameFont(.rowTitle, scale: scale)
                        .foregroundStyle(.white)
                    Text("沉淀今天的成长")
                        .gameFont(.caption, scale: scale)
                        .foregroundStyle(.white.opacity(0.82))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14 * scale)
                .background(
                    Color(red: 0.12, green: 0.28, blue: 0.52),
                    in: RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                )
            }
            .buttonStyle(.plain)
        }
    }

    private func breakthroughMetricColumn(asset: String, title: String, value: String, subtitle: String) -> some View {
        VStack(spacing: 6 * scale) {
            Image(asset)
                .resizable()
                .renderingMode(.original)
                .scaledToFit()
                .frame(width: 36 * scale, height: 36 * scale)
            Text(title)
                .gameFont(.caption, scale: scale)
                .foregroundStyle(HonorReview.mutedText)
            Text(value)
                .gameFont(.hero, scale: scale)
                .foregroundStyle(Color(red: 0.18, green: 0.40, blue: 0.78))
            Text(subtitle)
                .gameFont(.micro, scale: scale)
                .foregroundStyle(HonorReview.mutedText.opacity(0.85))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
    }

    private func breakthroughMetricColumn(system: String, tint: Color, title: String, value: String, subtitle: String) -> some View {
        VStack(spacing: 6 * scale) {
            Image(systemName: system)
                .gameFont(.heroLarge, scale: scale)
                .foregroundStyle(tint)
                .frame(height: 36 * scale)
            Text(title)
                .gameFont(.caption, scale: scale)
                .foregroundStyle(HonorReview.mutedText)
            Text(value)
                .gameFont(.hero, scale: scale)
                .foregroundStyle(Color(red: 0.18, green: 0.40, blue: 0.78))
            Text(subtitle)
                .gameFont(.micro, scale: scale)
                .foregroundStyle(HonorReview.mutedText.opacity(0.85))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
    }

    private func lootRewardTile(asset: String, title: String, subtitle: String) -> some View {
        VStack(spacing: 5 * scale) {
            Image(asset)
                .resizable()
                .renderingMode(.original)
                .scaledToFit()
                .frame(width: 40 * scale, height: 40 * scale)
            Text(title)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(Color(red: 0.20, green: 0.42, blue: 0.78))
            Text(subtitle)
                .gameFont(.micro, scale: scale)
                .foregroundStyle(HonorReview.mutedText)
        }
        .frame(maxWidth: .infinity)
    }

    private func milestoneStepNode(index: Int, title: String, isLast: Bool) -> some View {
        let done = index < milestoneCurrentIndex
        let current = index == milestoneCurrentIndex
        return HStack(spacing: 0) {
            VStack(spacing: 6 * scale) {
                ZStack {
                    if done {
                        Circle()
                            .fill(Color(red: 0.22, green: 0.72, blue: 0.38))
                            .frame(width: 26 * scale, height: 26 * scale)
                        Image(systemName: "checkmark")
                            .gameFont(.caption, scale: scale)
                            .foregroundStyle(.white)
                    } else if current {
                        Circle()
                            .fill(Color(red: 0.22, green: 0.47, blue: 0.96))
                            .frame(width: 28 * scale, height: 28 * scale)
                            .shadow(color: Color(red: 0.22, green: 0.47, blue: 0.96).opacity(0.45), radius: 6 * scale)
                        Text("\(index + 1)")
                            .gameFont(.body, scale: scale)
                            .foregroundStyle(.white)
                    } else {
                        Circle()
                            .fill(Color(red: 0.90, green: 0.92, blue: 0.94))
                            .frame(width: 26 * scale, height: 26 * scale)
                        Text("\(index + 1)")
                            .gameFont(.chip, scale: scale)
                            .foregroundStyle(HonorReview.mutedText)
                    }
                }
                Text(title)
                    .font(.system(size: 9.5 * scale, weight: current ? .heavy : .semibold))
                    .foregroundStyle(current ? Color(red: 0.22, green: 0.47, blue: 0.96) : HonorReview.mutedText)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.65)
                    .frame(maxWidth: .infinity)
            }
            if !isLast {
                Rectangle()
                    .fill(done ? Color(red: 0.22, green: 0.72, blue: 0.38) : Color(red: 0.86, green: 0.88, blue: 0.90))
                    .frame(height: 3 * scale)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 12 * scale)
                    .padding(.horizontal, -2 * scale)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var compactVictoryCard: some View {
        softReportCard {
            VStack(alignment: .leading, spacing: 12 * scale) {
                centeredSectionTitle("今日小胜利", leaf: true)
                compactVictoryLine(asset: "ff05", label: "完成任务：", value: mainTaskTitle)
                compactVictoryLine(system: "target", tint: Color(red: 0.45, green: 0.32, blue: 0.86), label: "突破卡点：", value: "启动困难")
                compactVictoryLine(system: "chart.line.uptrend.xyaxis", tint: HonorReview.accentGreen, label: "领域推进：", value: "\(primaryDomainTitle)  +2.4%")
            }
        }
    }

    private var reportSummaryCard: some View {
        HStack(alignment: .center, spacing: 10 * scale) {
            VStack(alignment: .leading, spacing: 8 * scale) {
                Label("战报官总结", systemImage: "shield.lefthalf.filled")
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(Color(red: 0.28, green: 0.42, blue: 0.70))
                Text("你今天赢的不是 \(max(15, todayFocusMinutes)) 分钟，\n而是把“拖着不动”变成了“已经开始”。")
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(HonorReview.bodyText)
                    .lineSpacing(4 * scale)
            }
            Spacer(minLength: 0)
            Image("1a64b")
                .resizable()
                .renderingMode(.original)
                .scaledToFit()
                .frame(width: 82 * scale, height: 76 * scale)
        }
        .padding(15 * scale)
        // 与今日小胜利的 softReportCard 同款配色：暖米填充 + 白描边 + 同强度阴影。
        .background(
            RoundedRectangle(cornerRadius: 19 * scale, style: .continuous)
                .fill(Color.white.opacity(0.96))
                .shadow(color: .black.opacity(0.08), radius: 9 * scale, y: 3 * scale)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 19 * scale, style: .continuous)
                .stroke(Color.white.opacity(0.85), lineWidth: 1)
        )
    }

    private var todayGrowthStrip: some View {
        softReportCard {
            VStack(alignment: .leading, spacing: 12 * scale) {
                plainSectionTitle("今日成长")
                HStack(spacing: 0) {
                    metricColumn(system: "clock.fill", tint: Color(red: 0.32, green: 0.56, blue: 0.92), title: "专注时长", value: "\(max(15, todayFocusMinutes))", suffix: "分钟")
                    dividerLine
                    metricColumn(system: "leaf.fill", tint: HonorReview.accentGreen, title: "能力成长", value: "+0.9", suffix: "%")
                    dividerLine
                    metricColumn(system: "star.square.fill", tint: Color(red: 0.84, green: 0.58, blue: 0.20), title: "认知卡", value: "+\(todayCompletedTasks.isEmpty ? 0 : 1)", suffix: "")
                }
            }
        }
    }

    private var weeklyGrowthStrip: some View {
        softReportCard {
            VStack(alignment: .leading, spacing: 12 * scale) {
                plainSectionTitle("本周成长")
                HStack(spacing: 0) {
                    metricColumn(system: "stopwatch.fill", tint: Color(red: 0.32, green: 0.56, blue: 0.92), title: "累计专注", value: "\(max(todayFocusMinutes, weeklyFocusMinutes))", suffix: "分钟")
                    dividerLine
                    metricColumn(system: "checklist.checked", tint: Color(red: 0.36, green: 0.65, blue: 0.36), title: "完成任务", value: "\(weekCompletedTasks.count)", suffix: "次")
                    dividerLine
                    metricColumn(system: "flame.fill", tint: Color(red: 0.48, green: 0.32, blue: 0.82), title: "连续行动", value: "\(actionStreakDays)", suffix: "天")
                    dividerLine
                    metricColumn(asset: rankBadgeAsset(forRankIndex: gameState.rankIndex), title: "当前段位", value: gameState.currentRank.name, suffix: "")
                }
            }
        }
    }

    private var blueprintListCard: some View {
        softReportCard {
            VStack(alignment: .leading, spacing: 10 * scale) {
                plainSectionTitle("蓝图推进")
                ForEach(Array(blueprintTiles.enumerated()), id: \.offset) { _, tile in
                    HStack(spacing: 10 * scale) {
                        Image(tile.asset)
                            .resizable()
                            .renderingMode(.original)
                            .scaledToFit()
                            .frame(width: 28 * scale, height: 28 * scale)
                        Text(tile.title)
                            .gameFont(.chip, scale: scale)
                            .foregroundStyle(HonorReview.bodyText)
                        Spacer(minLength: 0)
                        Text(tile.subtitle)
                            .gameFont(.captionHeavy, scale: scale)
                            .foregroundStyle(tile.subtitle == "今日已推进" ? HonorReview.accentGreen : Color(red: 0.70, green: 0.35, blue: 0.35))
                            .padding(.horizontal, 10 * scale)
                            .padding(.vertical, 5 * scale)
                            .background((tile.subtitle == "今日已推进" ? Color.green : Color.red).opacity(0.10), in: Capsule(style: .continuous))
                        Image(systemName: "chevron.right")
                            .gameFont(.captionBold, scale: scale)
                            .foregroundStyle(HonorReview.mutedText.opacity(0.55))
                    }
                    if tile.title != blueprintTiles.last?.title {
                        Divider().opacity(0.35)
                    }
                }
            }
        }
    }

    private var bottomActionCards: some View {
        // Grid + GridRow 让两张卡片同步行高；卡片外层加 maxHeight: .infinity 让 softReportCard 的背景一起拉满，避免明日建议下方出现空白。
        Grid(horizontalSpacing: 10 * scale, verticalSpacing: 0) {
            GridRow {
                softReportCard {
                    VStack(alignment: .leading, spacing: 9 * scale) {
                        plainSectionTitle("复盘宝箱")
                        Text("完成今日远征后已开启")
                            .gameFont(.hint, scale: scale)
                            .foregroundStyle(HonorReview.bodyText)
                        HStack {
                            Button(action: onOpenLoot) {
                                Text("查看战利品")
                                    .gameFont(.captionHeavy, scale: scale)
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 14 * scale)
                                    .padding(.vertical, 9 * scale)
                                    .background(Color(red: 0.22, green: 0.47, blue: 0.96), in: Capsule(style: .continuous))
                            }
                            .buttonStyle(.plain)
                            Spacer(minLength: 0)
                            honorTreasureChestImage(width: 72 * scale, height: 60 * scale)
                        }
                        Spacer(minLength: 0)
                    }
                }
                .frame(maxHeight: .infinity)

                softReportCard {
                    VStack(alignment: .leading, spacing: 9 * scale) {
                        Spacer(minLength: 0)
                        plainSectionTitle("明日建议")
                        Text("继续推进\(primaryDomainTitle)：\n\(tomorrowTaskTitle)\n（预计15分钟）")
                            .gameFont(.hint, scale: scale)
                            .foregroundStyle(HonorReview.bodyText)
                            .lineSpacing(3 * scale)
                        Button(action: setTomorrowAsMainLine) {
                            Text(didSetTomorrowMainLine ? "已设为明日主线" : "设为明日主线")
                                .gameFont(.chip, scale: scale)
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10 * scale)
                                .padding(.vertical, 6 * scale)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(didSetTomorrowMainLine ? Color(red: 0.22, green: 0.62, blue: 0.40) : Color(red: 0.22, green: 0.47, blue: 0.96))
                                )
                        }
                        .buttonStyle(.plain)
                        Image(systemName: "chevron.right")
                            .gameFont(.rowTitle, scale: scale)
                            .foregroundStyle(HonorReview.mutedText.opacity(0.7))
                            .frame(maxWidth: .infinity, alignment: .trailing)
                        Spacer(minLength: 0)
                    }
                }
                .frame(maxHeight: .infinity)
            }
        }
    }

    private func softReportCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            content()
        }
        .padding(13 * scale)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 19 * scale, style: .continuous)
                .fill(Color.white.opacity(0.96))
                .shadow(color: .black.opacity(0.08), radius: 9 * scale, y: 3 * scale)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 19 * scale, style: .continuous)
                .stroke(Color.white.opacity(0.9), lineWidth: 1)
        )
    }

    private func centeredSectionTitle(_ title: String, leaf: Bool = false) -> some View {
        HStack(spacing: 8 * scale) {
            if leaf { Text("⌁").foregroundStyle(Color(red: 0.82, green: 0.62, blue: 0.25)) }
            Text(title)
                .gameFont(.section, scale: scale)
                .foregroundStyle(Color(red: 0.22, green: 0.28, blue: 0.42))
            if leaf { Text("⌁").foregroundStyle(Color(red: 0.82, green: 0.62, blue: 0.25)) }
        }
        .frame(maxWidth: .infinity)
    }

    private func plainSectionTitle(_ title: String) -> some View {
        HStack(spacing: 5 * scale) {
            Text("⌘")
                .gameFont(.captionHeavy, scale: scale)
                .foregroundStyle(HonorReview.accentGreen.opacity(0.65))
            Text(title)
                .gameFont(.subtitle, scale: scale)
                .foregroundStyle(Color(red: 0.24, green: 0.30, blue: 0.43))
        }
    }

    private func compactVictoryLine(system: String, tint: Color, label: String, value: String) -> some View {
        compactVictoryLineLayout(label: label, value: value) {
            Image(systemName: system)
                .gameFont(.hero, scale: scale)
                .foregroundStyle(tint)
                .frame(width: 30 * scale, height: 30 * scale)
        }
    }

    private func compactVictoryLine(asset: String, label: String, value: String) -> some View {
        compactVictoryLineLayout(label: label, value: value) {
            // 素材图自带留白，外框需略大于 SF Symbol 才能看起来一样大；保留水平槽位 30 防止行错位。
            Image(asset)
                .resizable()
                .renderingMode(.original)
                .scaledToFit()
                .frame(width: 40 * scale, height: 40 * scale)
                .frame(width: 30 * scale, alignment: .center)
        }
    }

    private func compactVictoryLineLayout<Icon: View>(
        label: String,
        value: String,
        @ViewBuilder icon: () -> Icon
    ) -> some View {
        HStack(spacing: 12 * scale) {
            icon()
            Text(label)
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(Color(red: 0.58, green: 0.38, blue: 0.20))
            Text(value)
                .gameFont(.subtitle, scale: scale)
                .foregroundStyle(HonorReview.bodyText)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
            Spacer(minLength: 0)
        }
    }

    private var dividerLine: some View {
        Rectangle()
            .fill(Color.gray.opacity(0.18))
            .frame(width: 1)
            .padding(.vertical, 6 * scale)
    }

    private func metricColumn(system: String, tint: Color, title: String, value: String, suffix: String) -> some View {
        VStack(spacing: 5 * scale) {
            Image(systemName: system)
                .gameFont(.statValue, scale: scale)
                .foregroundStyle(tint)
            metricText(title: title, value: value, suffix: suffix)
        }
        .frame(maxWidth: .infinity)
    }

    private func metricColumn(asset: String, title: String, value: String, suffix: String) -> some View {
        VStack(spacing: 5 * scale) {
            Image(asset)
                .resizable()
                .renderingMode(.original)
                .scaledToFit()
                .frame(width: 28 * scale, height: 28 * scale)
            metricText(title: title, value: value, suffix: suffix)
        }
        .frame(maxWidth: .infinity)
    }

    private func metricText(title: String, value: String, suffix: String) -> some View {
        VStack(spacing: 2 * scale) {
            Text(title)
                .gameFont(.caption, scale: scale)
                .foregroundStyle(HonorReview.mutedText)
                .lineLimit(1)
                .minimumScaleFactor(0.68)
            HStack(alignment: .firstTextBaseline, spacing: 2 * scale) {
                Text(value)
                    .gameFont(.hero, scale: scale)
                    .foregroundStyle(Color(red: 0.20, green: 0.43, blue: 0.84))
                    .lineLimit(1)
                    .minimumScaleFactor(0.54)
                if !suffix.isEmpty {
                    Text(suffix)
                        .gameFont(.captionHeavy, scale: scale)
                        .foregroundStyle(HonorReview.bodyText)
                }
            }
        }
    }

    private var victoryCard: some View {
        reportCard(title: "今日小胜利", ribbonColor: Color(red: 0.38, green: 0.56, blue: 0.92)) {
            VStack(alignment: .leading, spacing: 12 * scale) {
                reportIconLine(asset: "3a2", text: "你完成了 \(max(1, todayCompletedTasks.count)) 次今日远征", highlight: "\(max(1, todayCompletedTasks.count))")
                reportIconLine(asset: "4ea0", text: "主线任务：\(mainTaskTitle)", highlight: mainTaskTitle)
                reportIconLine(system: "mountain.2.fill", tint: Color(red: 0.13, green: 0.62, blue: 0.74), text: "突破卡点：启动困难", highlight: "启动困难")
            }
        }
    }

    private var growthCard: some View {
        reportCard(title: "真实成长", ribbonColor: Color(red: 0.45, green: 0.70, blue: 0.31)) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10 * scale), count: 2), spacing: 10 * scale) {
                growthTile(asset: "3a2", title: "\(primaryDomainTitle)领域", value: "+2.4%")
                growthTile(system: "ellipsis.message.fill", tint: Color(red: 0.30, green: 0.62, blue: 0.93), title: "职场沟通能力", value: "+0.9%")
                growthTile(asset: "401", title: "认知碎片", value: "+1")
                growthTile(system: "hourglass", tint: Color(red: 0.77, green: 0.48, blue: 0.14), title: "累计专注", value: "+\(max(15, todayFocusMinutes)) 分钟")
            }
        }
    }

    private var blueprintProgressCard: some View {
        reportCard(title: "蓝图推进", ribbonColor: Color(red: 0.61, green: 0.35, blue: 0.76)) {
            HStack(spacing: 10 * scale) {
                ForEach(Array(blueprintTiles.enumerated()), id: \.offset) { _, tile in
                    VStack(spacing: 6 * scale) {
                        Image(tile.asset)
                            .resizable()
                            .renderingMode(.original)
                            .scaledToFit()
                            .frame(height: 58 * scale)
                        Text(tile.title)
                            .gameFont(.chip, scale: scale)
                            .foregroundStyle(HonorReview.bodyText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                        Text(tile.subtitle)
                            .gameFont(.captionBold, scale: scale)
                            .foregroundStyle(tile.subtitle == "今日已推进" ? HonorReview.accentGreen : HonorReview.mutedText)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8 * scale)
                    .background(Color.white.opacity(0.58), in: RoundedRectangle(cornerRadius: 12 * scale, style: .continuous))
                }
            }
        }
    }

    private var cognitionCard: some View {
        reportCard(title: "认知沉淀", ribbonColor: Color(red: 0.38, green: 0.67, blue: 0.90)) {
            HStack(spacing: 12 * scale) {
                Image("99dac63c")
                    .resizable()
                    .renderingMode(.original)
                    .scaledToFit()
                    .frame(width: 78 * scale, height: 54 * scale)
                Text("已生成：\(cognitionCardTitle)")
                    .gameFont(.body, scale: scale)
                    .foregroundStyle(HonorReview.bodyText)
                Spacer(minLength: 0)
                Button(action: {}) {
                    HStack(spacing: 4 * scale) {
                        Text("查看认知卡")
                        Image(systemName: "chevron.right")
                    }
                    .gameFont(.captionHeavy, scale: scale)
                    .foregroundStyle(Color(red: 0.16, green: 0.44, blue: 0.68))
                    .padding(.horizontal, 13 * scale)
                    .padding(.vertical, 8 * scale)
                    .background(Color.white.opacity(0.72), in: Capsule(style: .continuous))
                    .overlay(Capsule().stroke(Color(red: 0.16, green: 0.44, blue: 0.68).opacity(0.35), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var lootCard: some View {
        reportCard(title: "复盘宝箱", ribbonColor: Color(red: 0.90, green: 0.58, blue: 0.20)) {
            HStack(spacing: 12 * scale) {
                VStack(alignment: .leading, spacing: 12 * scale) {
                    Text("完成 \(max(1, todayCompletedTasks.count)) 次今日远征后开启")
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(HonorReview.bodyText)
                    Button(action: onOpenLoot) {
                        Label("领取宝箱", systemImage: "shippingbox.fill")
                            .gameFont(.subtitle, scale: scale)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 22 * scale)
                            .padding(.vertical, 11 * scale)
                            .background(
                                LinearGradient(
                                    colors: [Color(red: 0.98, green: 0.70, blue: 0.18), Color(red: 0.90, green: 0.48, blue: 0.12)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                ),
                                in: Capsule(style: .continuous)
                            )
                    }
                    .buttonStyle(.plain)
                }
                Spacer(minLength: 0)
                honorTreasureChestImage(width: 126 * scale, height: 94 * scale)
            }
        }
    }

    private func reportCard<Content: View>(
        title: String,
        ribbonColor: Color,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 12 * scale) {
            Text("✦  \(title)  ✦")
                .gameFont(.subtitle, scale: scale)
                .foregroundStyle(.white)
                .padding(.horizontal, 18 * scale)
                .padding(.vertical, 6 * scale)
                .background(ribbonColor, in: Capsule(style: .continuous))
                .shadow(color: ribbonColor.opacity(0.30), radius: 6 * scale, y: 2 * scale)
                .offset(x: 10 * scale, y: -17 * scale)
                .padding(.bottom, -18 * scale)

            content()
        }
        .padding(.horizontal, 16 * scale)
        .padding(.top, 18 * scale)
        .padding(.bottom, 16 * scale)
        .background(
            RoundedRectangle(cornerRadius: 24 * scale, style: .continuous)
                .fill(Color.white.opacity(0.96))
                .shadow(color: .black.opacity(0.10), radius: 12 * scale, y: 5 * scale)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24 * scale, style: .continuous)
                .stroke(Color.white.opacity(0.85), lineWidth: 1)
        )
    }

    private func reportIconLine(asset: String, text: String, highlight: String) -> some View {
        HStack(spacing: 12 * scale) {
            Image(asset)
                .resizable()
                .renderingMode(.original)
                .scaledToFit()
                .frame(width: 27 * scale, height: 27 * scale)
            highlightedText(text, highlight: highlight)
        }
    }

    private func reportIconLine(system: String, tint: Color, text: String, highlight: String) -> some View {
        HStack(spacing: 12 * scale) {
            Image(systemName: system)
                .gameFont(.statValue, scale: scale)
                .foregroundStyle(tint)
                .frame(width: 27 * scale, height: 27 * scale)
            highlightedText(text, highlight: highlight)
        }
    }

    private func highlightedText(_ text: String, highlight: String) -> some View {
        Text(text.replacingOccurrences(of: highlight, with: ""))
            .gameFont(.rowTitle, scale: scale)
            .foregroundStyle(HonorReview.bodyText)
        + Text(highlight)
            .gameFont(.section, scale: scale)
            .foregroundStyle(Color(red: 0.84, green: 0.42, blue: 0.10))
    }

    private func growthTile(asset: String, title: String, value: String) -> some View {
        growthTileContent(title: title, value: value) {
            Image(asset)
                .resizable()
                .renderingMode(.original)
                .scaledToFit()
        }
    }

    private func growthTile(system: String, tint: Color, title: String, value: String) -> some View {
        growthTileContent(title: title, value: value) {
            Image(systemName: system)
                .font(.system(size: 25 * scale, weight: .heavy))
                .foregroundStyle(tint)
        }
    }

    private func growthTileContent<Icon: View>(
        title: String,
        value: String,
        @ViewBuilder icon: () -> Icon
    ) -> some View {
        HStack(spacing: 8 * scale) {
            icon()
                .frame(width: 36 * scale, height: 36 * scale)
            VStack(alignment: .leading, spacing: 2 * scale) {
                Text(title)
                    .gameFont(.hint, scale: scale)
                    .foregroundStyle(HonorReview.bodyText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                Text(value)
                    .gameFont(.statValue, scale: scale)
                    .foregroundStyle(HonorReview.accentGreen)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
            Spacer(minLength: 0)
        }
        .padding(10 * scale)
        .frame(maxWidth: .infinity)
        .background(Color.white.opacity(0.58), in: RoundedRectangle(cornerRadius: 13 * scale, style: .continuous))
    }

    private func reportCircleButton(system: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: system)
                .font(.system(size: 19 * scale, weight: .bold))
                .foregroundStyle(Color(red: 0.44, green: 0.31, blue: 0.14))
                .frame(width: 44 * scale, height: 44 * scale)
                .background(Color(red: 1.0, green: 0.95, blue: 0.78), in: Circle())
                .overlay(Circle().stroke(Color.white.opacity(0.85), lineWidth: 1))
                .shadow(color: .black.opacity(0.12), radius: 5 * scale, y: 2 * scale)
        }
        .buttonStyle(.plain)
    }
}

private struct HonorSettingsReplicaPage: View {
    @Environment(\.applicationIntent) private var applicationIntent
    let scale: CGFloat
    let topInset: CGFloat
    let onBack: () -> Void
    @State private var cornerCompanionOrbUserEnabled = true
    private var isProMember: Bool { applicationIntent.productionFlowViewState.isProMember }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14 * scale) {
                Color.clear.frame(height: topInset - 2 * scale)

                HStack {
                    roundTopBtn("chevron.left", action: onBack)
                    Spacer()
                }
                .padding(.horizontal, HonorReview.homeContentSideInsetScale * scale)

                Text("设置")
                    .font(.system(size: 40 / 473 * 30 * scale / (40 / 473), weight: .heavy, design: .rounded))
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 34 * scale)
                    .padding(.vertical, 9 * scale)
                    .background(
                        RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                            .fill(Color(red: 0.52, green: 0.34, blue: 0.18).opacity(0.90))
                    )
                    .shadow(color: .black.opacity(0.22), radius: 6 * scale, y: 2 * scale)

                proMembershipCard
                accountCard
                logoutCard
            }
            .padding(.horizontal, HonorReview.homeContentSideInsetScale * scale)
            .padding(.bottom, AppSafeAreaInset.keyWindowBottom() + 24 * scale)
            .frame(maxWidth: .infinity, alignment: .top)
        }
        .onAppear {
            NotificationCenter.default.post(name: .gameContainerHideCompanionOrb, object: true)
        }
        .onDisappear {
            NotificationCenter.default.post(name: .gameContainerHideCompanionOrb, object: false)
        }
    }

    private var proMembershipCard: some View {
        VStack(spacing: 0) {
            sectionBanner(title: "Pro 会员")
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12 * scale)
                .padding(.top, 12 * scale)

            VStack(spacing: 0) {
                HStack(spacing: 10 * scale) {
                    Image(systemName: "crown.fill")
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(Color(red: 0.92, green: 0.62, blue: 0.10))
                        .frame(width: 20 * scale, height: 20 * scale)
                    VStack(alignment: .leading, spacing: 4 * scale) {
                        Text(isProMember ? "Pro 会员已开通" : "免费版")
                            .gameFont(.rowTitle, scale: scale)
                            .foregroundStyle(Color(red: 0.20, green: 0.26, blue: 0.34))
                        Text(isProMember
                             ? "蓝图可创建 \(ProMembershipStore.proBlueprintTerritoryLimit) 个领地"
                             : "蓝图可创建 \(ProMembershipStore.freeBlueprintTerritoryLimit) 个领地，开通 Pro 解锁 \(ProMembershipStore.proBlueprintTerritoryLimit) 个")
                            .gameFont(.hint, scale: scale)
                            .foregroundStyle(Color(red: 0.56, green: 0.62, blue: 0.72))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 12 * scale)

                Divider().opacity(0.35)

                proBenefitRow(symbol: "map.fill", title: "蓝图领地", detail: "\(ProMembershipStore.proBlueprintTerritoryLimit) 个（免费 \(ProMembershipStore.freeBlueprintTerritoryLimit) 个）")
                Divider().opacity(0.35)
                proBenefitRow(symbol: "scope", title: "AI 目标聚焦报告", detail: "完整报告与蓝图生成")
                Divider().opacity(0.35)
                proBenefitRow(symbol: "sparkle.magnifyingglass", title: "AI 结果深度分析", detail: "最多 5 轮深度访谈")

                if !isProMember {
                    Divider().opacity(0.35)
                    Button {
                        Task { _ = await applicationIntent.activateProMembership() }
                    } label: {
                        Text("开通 Pro")
                            .gameFont(.rowTitle, scale: scale)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12 * scale)
                            .background(
                                RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [
                                                Color(red: 0.98, green: 0.78, blue: 0.18),
                                                Color(red: 0.88, green: 0.52, blue: 0.08),
                                            ],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                    .padding(.vertical, 10 * scale)
                }

                #if DEBUG
                Divider().opacity(0.35)
                settingsCompanionToggle(
                    symbol: "crown.fill",
                    title: "Pro 会员（测试开关）",
                    isOn: Binding(
                        get: { isProMember },
                        set: { newValue in
                            Task {
                                _ = newValue
                                    ? await applicationIntent.activateProMembership()
                                    : await applicationIntent.deactivateProMembership()
                            }
                        }
                    )
                )
                #endif
            }
            .padding(.top, 6 * scale)
            .padding(.horizontal, 14 * scale)
            .padding(.bottom, 8 * scale)
        }
        .background(
            RoundedRectangle(cornerRadius: 22 * scale, style: .continuous)
                .fill(Color.white.opacity(0.95))
                .shadow(color: .black.opacity(0.10), radius: 12 * scale, y: 5 * scale)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22 * scale, style: .continuous)
                .stroke(Color.white.opacity(0.92), lineWidth: 1)
        )
    }

    private func proBenefitRow(symbol: String, title: String, detail: String) -> some View {
        HStack(spacing: 10 * scale) {
            Image(systemName: symbol)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(Color(red: 0.29, green: 0.54, blue: 0.90))
                .frame(width: 20 * scale, height: 20 * scale)
            VStack(alignment: .leading, spacing: 2 * scale) {
                Text(title)
                    .gameFont(.rowTitle, scale: scale)
                    .foregroundStyle(Color(red: 0.20, green: 0.26, blue: 0.34))
                Text(detail)
                    .gameFont(.hint, scale: scale)
                    .foregroundStyle(Color(red: 0.56, green: 0.62, blue: 0.72))
            }
            Spacer(minLength: 0)
            if isProMember {
                Image(systemName: "checkmark.circle.fill")
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(Color(red: 0.22, green: 0.72, blue: 0.42))
            }
        }
        .padding(.vertical, 9 * scale)
    }

    private var accountCard: some View {
        VStack(spacing: 0) {
            sectionBanner(title: "账号设置")
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12 * scale)
                .padding(.top, 12 * scale)

            VStack(spacing: 0) {
                settingsUserRow
                Divider().opacity(0.35)
                settingsItem(symbol: "bell.fill", title: "通知设置")
                Divider().opacity(0.35)
                settingsItem(symbol: "alarm.fill", title: "专注提醒")
                Divider().opacity(0.35)
                settingsItem(symbol: "paintpalette.fill", title: "主题风格", trailing: "海岛蓝")
                Divider().opacity(0.35)
                settingsItem(symbol: "lock.fill", title: "隐私设置")
                Divider().opacity(0.35)
                settingsItem(symbol: "chart.bar.fill", title: "数据统计")
                Divider().opacity(0.35)
                settingsCompanionToggle(
                    symbol: "pawprint.fill",
                    title: "显示右下角伙伴",
                    isOn: Binding(
                        get: { cornerCompanionOrbUserEnabled },
                        set: { newValue in
                            cornerCompanionOrbUserEnabled = newValue
                            Task { _ = await applicationIntent.setCornerCompanionEnabled(newValue) }
                        }
                    )
                )
                Divider().opacity(0.35)
                settingsItem(symbol: "questionmark.circle.fill", title: "帮助与反馈")
                Divider().opacity(0.35)
                settingsItem(symbol: "info.circle.fill", title: "关于我们")
            }
            .padding(.top, 6 * scale)
            .padding(.horizontal, 14 * scale)
            .onAppear {
                cornerCompanionOrbUserEnabled = applicationIntent.productionFlowViewState.cornerCompanionEnabled
            }
            .padding(.bottom, 8 * scale)
        }
        .background(
            RoundedRectangle(cornerRadius: 22 * scale, style: .continuous)
                .fill(Color.white.opacity(0.95))
                .shadow(color: .black.opacity(0.10), radius: 12 * scale, y: 5 * scale)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22 * scale, style: .continuous)
                .stroke(Color.white.opacity(0.92), lineWidth: 1)
        )
    }

    private var settingsUserRow: some View {
        HStack(spacing: 10 * scale) {
            Circle()
                .fill(Color(red: 0.76, green: 0.92, blue: 0.98))
                .frame(width: 44 * scale, height: 44 * scale)
                .overlay(
                    Text("🧭")
                        .gameFont(.statValue, scale: scale)
                )
            VStack(alignment: .leading, spacing: 4 * scale) {
                Text("远征者#9527")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(Color(red: 0.18, green: 0.24, blue: 0.33))
                Text("点击修改个人资料")
                    .gameFont(.hint, scale: scale)
                    .foregroundStyle(Color(red: 0.56, green: 0.62, blue: 0.72))
            }
            Spacer()
            Image(systemName: "chevron.right")
                .gameFont(.bodyBold, scale: scale)
                .foregroundStyle(Color(red: 0.66, green: 0.71, blue: 0.77))
        }
        .padding(.vertical, 12 * scale)
    }

    private var logoutCard: some View {
        HStack(spacing: 10 * scale) {
            Image(systemName: "rectangle.portrait.and.arrow.right")
                .gameFont(.section, scale: scale)
                .foregroundStyle(Color(red: 0.84, green: 0.47, blue: 0.47))
            Text("退出登录")
                .font(.system(size: 20 / 473 * 16 * scale / (20 / 473), weight: .bold))
                .foregroundStyle(Color(red: 0.60, green: 0.33, blue: 0.33))
            Spacer()
            Image(systemName: "chevron.right")
                .gameFont(.bodyBold, scale: scale)
                .foregroundStyle(Color(red: 0.66, green: 0.71, blue: 0.77))
        }
        .padding(.horizontal, 16 * scale)
        .padding(.vertical, 14 * scale)
        .background(
            RoundedRectangle(cornerRadius: 22 * scale, style: .continuous)
                .fill(Color.white.opacity(0.95))
                .shadow(color: .black.opacity(0.09), radius: 10 * scale, y: 4 * scale)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22 * scale, style: .continuous)
                .stroke(Color.white.opacity(0.9), lineWidth: 1)
        )
    }

    private func settingsStatRow(icon: String, iconColor: Color, title: String, value: String) -> some View {
        HStack(spacing: 8 * scale) {
            Image(systemName: icon)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(iconColor)
            Text(title)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(.white.opacity(0.92))
            Spacer()
            Text(value)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(.white)
        }
    }

    private func sectionBanner(title: String) -> some View {
        Text("  \(title)  ")
            .gameFont(.section, scale: scale)
            .foregroundStyle(.white)
            .padding(.horizontal, 14 * scale)
            .padding(.vertical, 7 * scale)
            .background(
                RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.19, green: 0.44, blue: 0.90), Color(red: 0.36, green: 0.60, blue: 0.97)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            )
            .shadow(color: Color(red: 0.16, green: 0.40, blue: 0.84).opacity(0.35), radius: 7 * scale, y: 2 * scale)
    }

    private func roundTopBtn(_ system: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: system)
                .gameFont(.subtitle, scale: scale)
                .foregroundStyle(Color(red: 0.32, green: 0.43, blue: 0.56))
                .frame(width: 42 * scale, height: 42 * scale)
                .background(
                    Circle()
                        .fill(.white.opacity(0.95))
                        .shadow(color: .black.opacity(0.14), radius: 6 * scale, y: 2 * scale)
                )
        }
        .buttonStyle(.plain)
    }

    private func settingsItem(symbol: String, title: String, trailing: String? = nil) -> some View {
        HStack(spacing: 10 * scale) {
            Image(systemName: symbol)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(Color(red: 0.29, green: 0.54, blue: 0.90))
                .frame(width: 20 * scale, height: 20 * scale)
            Text(title)
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(Color(red: 0.20, green: 0.26, blue: 0.34))
            Spacer()
            if let trailing {
                Text(trailing)
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(Color(red: 0.52, green: 0.58, blue: 0.66))
            }
            Image(systemName: "chevron.right")
                .gameFont(.chip, scale: scale)
                .foregroundStyle(Color(red: 0.66, green: 0.71, blue: 0.77))
        }
        .padding(.vertical, 11 * scale)
    }

    private func settingsCompanionToggle(symbol: String, title: String, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 10 * scale) {
            Image(systemName: symbol)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(Color(red: 0.29, green: 0.54, blue: 0.90))
                .frame(width: 20 * scale, height: 20 * scale)
            Text(title)
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(Color(red: 0.20, green: 0.26, blue: 0.34))
            Spacer()
            Toggle("", isOn: isOn)
                .labelsHidden()
                .tint(Color(red: 0.29, green: 0.54, blue: 0.90))
        }
        .padding(.vertical, 9 * scale)
    }
}

// MARK: - 本周蓝图推进（承接行动结算）

private struct HonorBlueprintWeeklyDomainsCard: View {
    @Environment(\.applicationIntent) private var applicationIntent
    private var gameState: ActionGameViewState { applicationIntent.actionGameState }
    private var tasksStore: String { applicationIntent.productionFlowViewState.tasksStore }
    let scale: CGFloat
    let onStartTodayAction: () -> Void
    let onViewLoot: () -> Void

    private var decodedTasks: [TaskItem] { honorDecodedTasks(from: tasksStore) }

    private var todayCompletedTask: TaskItem? {
        let cal = Calendar.current
        let start = cal.startOfDay(for: Date()).timeIntervalSince1970
        return decodedTasks
            .filter { $0.status == .completed && ($0.completedAtTimeInterval ?? 0) >= start }
            .sorted { ($0.completedAtTimeInterval ?? 0) > ($1.completedAtTimeInterval ?? 0) }
            .first
    }

    private var completedToday: Bool {
        todayCompletedTask != nil
    }

    private var completedTaskTitle: String {
        let raw = todayCompletedTask?.name.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return raw.isEmpty ? "写出 3 条提薪证据" : raw
    }

    private var completedDomainTitle: String {
        guard let task = todayCompletedTask else { return "财富自由" }
        let sourceTitle = task.sourceTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !sourceTitle.isEmpty { return sourceTitle }
        let goal = task.mainLineGoalTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !goal.isEmpty { return goal }
        return applicationIntent.expeditionDisplayName(for: task.source)
    }

    private var weekCompletedTasks: [TaskItem] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let weekStart = cal.date(byAdding: .day, value: -6, to: today) ?? today
        let stamp = weekStart.timeIntervalSince1970
        return decodedTasks.filter { $0.status == .completed && ($0.completedAtTimeInterval ?? 0) >= stamp }
    }

    private var weeklyFocusMinutes: Int {
        weekCompletedTasks.reduce(0) { partial, task in
            partial + max(1, Int((Double(task.actualSeconds ?? task.estimatedMinutes * 60) / 60.0).rounded()))
        }
    }

    private var weeklyDomainCount: Int {
        Set(weekCompletedTasks.map { task in
            let sourceTitle = task.sourceTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !sourceTitle.isEmpty { return sourceTitle }
            return applicationIntent.expeditionDisplayName(for: task.source)
        }).count
    }

    private var weeklyCognitionCardCount: Int {
        let explicit = weekCompletedTasks.filter { task in
            let card = task.attachedCardName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return !card.isEmpty || task.source == .cognitionBreakdown || task.source == .cognitionBreakdownP2
        }.count
        return completedToday ? max(1, explicit) : explicit
    }

    private var actionStreakDays: Int {
        let cal = Calendar.current
        let completedDays = Set(decodedTasks.compactMap { task -> Date? in
            guard task.status == .completed, let ts = task.completedAtTimeInterval else { return nil }
            return cal.startOfDay(for: Date(timeIntervalSince1970: ts))
        })
        var streak = 0
        var day = cal.startOfDay(for: Date())
        while completedDays.contains(day) {
            streak += 1
            guard let previous = cal.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return streak
    }

    private var weekTrend: [HonorDayDatum] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let focusByDay = honorFocusMinutesByDay(from: decodedTasks)
        return (0..<7).compactMap { offset in
            guard let day = cal.date(byAdding: .day, value: offset - 6, to: today) else { return nil }
            let dayStart = cal.startOfDay(for: day)
            let weekday = cal.component(.weekday, from: dayStart)
            let labels = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]
            let shortLabel = offset == 6 ? "今日" : labels[max(1, min(7, weekday)) - 1]
            let hours = Double(focusByDay[dayStart] ?? 0) / 60.0
            return HonorDayDatum(id: ISO8601DateFormatter().string(from: dayStart), shortLabel: shortLabel, hours: max(0, hours))
        }
    }

    private var trendYAxisUpperBound: Double {
        max(1, ceil((weekTrend.map(\.hours).max() ?? 0) + 0.5))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12 * scale) {
            HStack(spacing: 8 * scale) {
                Image(systemName: "map.fill")
                    .gameFont(.rowTitle, scale: scale)
                    .foregroundStyle(HonorReview.accentGreen)
                Text("今日战报")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(HonorReview.titleGreen)
            }

            honorTodayReportRankBadge

            if completedToday {
                completedReport
            } else {
                pendingReport
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16 * scale)
        .honorCardBackdrop(scale: scale)
    }

    private var honorTodayReportRankBadge: some View {
        let litStars = rankSubTierLitStarCount(forRankIndex: gameState.rankIndex)
        let privileges = privileges(
            forRankIndex: gameState.rankIndex,
            accumulatedActiveDays: gameState.accumulatedActiveDays
        )

        return VStack(spacing: 8 * scale) {
            Image(rankBadgeAsset(forRankIndex: gameState.rankIndex))
                .resizable()
                .renderingMode(.original)
                .scaledToFit()
                .frame(width: 88 * scale, height: 88 * scale)
                .kingBreathingEffect(enabled: privileges.hasKingBreathingEffect)

            Text("\(gameState.currentRank.name)段位")
                .gameFont(.chip, scale: scale)
                .foregroundStyle(Color(red: 0.34, green: 0.22, blue: 0.12))

            HStack(spacing: 5 * scale) {
                ForEach(0..<3, id: \.self) { idx in
                    Image(systemName: idx < litStars ? "star.fill" : "star")
                        .gameFont(.subtitle, scale: scale)
                        .foregroundStyle(
                            idx < litStars
                                ? Color(red: 1.0, green: 0.70, blue: 0.05)
                                : Color.gray.opacity(0.32)
                        )
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6 * scale)
    }

    private var completedReport: some View {
        VStack(alignment: .leading, spacing: 12 * scale) {
            reportSection(title: "今日小胜利") {
                VStack(alignment: .leading, spacing: 4 * scale) {
                    reportLine("完成：\(completedTaskTitle)")
                    reportLine("突破：启动困难")
                    reportLine("推进：\(completedDomainTitle) +2.4%")
                }
            }

            reportSection(title: "战报官总结") {
                Text("你今天赢的不是 15 分钟，\n而是把“想做但拖着不动”变成了“已经开始”。")
                    .gameFont(.body, scale: scale)
                    .foregroundStyle(HonorReview.bodyText)
                    .fixedSize(horizontal: false, vertical: true)
            }

            reportSection(title: "本周成长") {
                VStack(alignment: .leading, spacing: 4 * scale) {
                    reportLine("累计专注：\(max(45, weeklyFocusMinutes)) 分钟")
                    reportLine("推进领域：\(completedDomainTitle) \(max(1, weeklyDomainCount)) 次")
                    reportLine("认知卡：\(weeklyCognitionCardCount) 张")
                    reportLine("连续行动：\(max(1, actionStreakDays)) 天")
                }
            }

            reportSection(title: "复盘宝箱") {
                VStack(alignment: .leading, spacing: 8 * scale) {
                    reportLine("今日宝箱已开启")
                    Button(action: onViewLoot) {
                        Text("查看战利品")
                            .gameFont(.captionHeavy, scale: scale)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16 * scale)
                            .padding(.vertical, 8 * scale)
                            .background(Capsule(style: .continuous).fill(HonorReview.accentGreen))
                    }
                    .buttonStyle(.plain)
                }
            }

            trendSection(title: "折线图")
        }
    }

    private var pendingReport: some View {
        VStack(alignment: .leading, spacing: 12 * scale) {
            reportSection(title: "战报官总结") {
                Text("今天还未完成远征。\n建议先完成一个 5 分钟轻行动，生成今日战报。")
                    .gameFont(.body, scale: scale)
                    .foregroundStyle(HonorReview.bodyText)
                    .fixedSize(horizontal: false, vertical: true)
            }

            reportSection(title: "今日进度") {
                VStack(alignment: .leading, spacing: 4 * scale) {
                    reportLine("今日远征：0/1")
                    reportLine("累计专注：0 分钟")
                    reportLine("认知卡：0 张")
                }
            }

            reportSection(title: "本周成长") {
                VStack(alignment: .leading, spacing: 4 * scale) {
                    reportLine("本周推进：0 个领域")
                    reportLine("最长连续行动：0 天")
                    reportLine("当前段位：\(gameState.currentRank.name)｜子段 \(rankDisplay(forRankIndex: gameState.rankIndex).title)")
                }
            }

            reportSection(title: "复盘宝箱") {
                VStack(alignment: .leading, spacing: 8 * scale) {
                    reportLine("完成今日远征后开启")
                    Button(action: onStartTodayAction) {
                        Text("去完成今日行动")
                            .gameFont(.captionHeavy, scale: scale)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16 * scale)
                            .padding(.vertical, 8 * scale)
                            .background(Capsule(style: .continuous).fill(HonorReview.accentGreen))
                    }
                    .buttonStyle(.plain)
                }
            }

            trendSection(title: "专注时长折线图")
        }
    }

    private func trendSection(title: String) -> some View {
        reportSection(title: "近 7 天趋势") {
            VStack(alignment: .leading, spacing: 6 * scale) {
                Text(title)
                    .gameFont(.hint, scale: scale)
                    .foregroundStyle(HonorReview.mutedText)
                Chart(weekTrend) { d in
                    LineMark(x: .value("日", d.shortLabel), y: .value("时长", d.hours))
                        .interpolationMethod(.catmullRom)
                        .lineStyle(.init(lineWidth: 2 * scale))
                        .foregroundStyle(HonorReview.accentGreen)

                    PointMark(x: .value("日", d.shortLabel), y: .value("时长", d.hours))
                        .foregroundStyle(HonorReview.accentGreen)
                        .symbolSize(24 * scale)
                }
                .chartYScale(domain: 0 ... trendYAxisUpperBound)
                .chartYAxis(.hidden)
                .chartXAxis {
                    AxisMarks { _ in
                        AxisValueLabel(centered: true)
                            .font(.system(size: 9 * scale, weight: .semibold))
                            .foregroundStyle(HonorReview.mutedText)
                    }
                }
                .frame(height: 74 * scale)
                .padding(.horizontal, 8 * scale)
                .padding(.vertical, 6 * scale)
                .background(Color(red: 0.97, green: 0.99, blue: 0.96))
                .clipShape(RoundedRectangle(cornerRadius: 12 * scale, style: .continuous))
            }
        }
    }

    private func reportLine(_ text: String) -> some View {
        Text(text)
            .gameFont(.body, scale: scale)
            .foregroundStyle(HonorReview.bodyText)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func reportSection<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 6 * scale) {
            Text(title)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(HonorReview.titleGreen)
            content()
        }
    }
}

// MARK: - 标题「今日复盘」

private struct HonorTitleUnderlineRow: View {
    let scale: CGFloat

    var body: some View {
        HStack(spacing: 8 * scale) {
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [HonorReview.accentGreen.opacity(0), HonorReview.accentGreen.opacity(0.45)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 3 * scale)
                .frame(maxWidth: .infinity)

            Text("今日复盘")
                .font(.system(size: 32 * scale, weight: .heavy, design: .rounded))
                .foregroundStyle(HonorReview.titleGreen)
                .minimumScaleFactor(0.82)
                .layoutPriority(1)

            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [HonorReview.accentGreen.opacity(0.45), HonorReview.accentGreen.opacity(0)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 3 * scale)
                .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 2)
    }
}

// MARK: - 双迷你卡

private struct HonorTwinSummaryRow: View {
    let scale: CGFloat
    let onOpenFocusTrend: () -> Void

    var body: some View {
        HonorSummaryMiniCard(
            systemIcon: "chart.line.uptrend.xyaxis",
            iconTint: Color(red: 0.9, green: 0.28, blue: 0.28),
            title: "专注趋势",
            scale: scale
        ) {
            onOpenFocusTrend()
        }
    }
}

private struct HonorSummaryMiniCard: View {
    let systemIcon: String
    let iconTint: Color
    let title: String
    let scale: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8 * scale) {
                Image(systemName: systemIcon)
                    .gameFont(.statValue, scale: scale)
                    .foregroundStyle(iconTint)
                    .frame(width: 28 * scale, height: 28 * scale, alignment: .center)
                Text(title)
                    .gameFont(.subtitle, scale: scale)
                    .foregroundStyle(HonorReview.bodyText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .gameFont(.bodyBold, scale: scale)
                    .foregroundStyle(HonorReview.mutedText.opacity(0.75))
            }
            .padding(.horizontal, 14 * scale)
            .padding(.vertical, 14 * scale)
            .honorCardBackdrop(scale: scale)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 金币收益页（由「金币收益」进入）

private struct HonorCoinIncomePage: View {
    @Environment(\.applicationIntent) private var applicationIntent
    private var gameState: ActionGameViewState { applicationIntent.actionGameState }
    private var tasksStore: String { applicationIntent.productionFlowViewState.tasksStore }
    private var todayFocusSeconds: Int { applicationIntent.productionFlowViewState.todayFocusSeconds }
    private var careerTotalXP: Int { applicationIntent.productionFlowViewState.careerTotalXP }
    let scale: CGFloat
    let topInset: CGFloat
    let onBack: () -> Void
    let onOpenFocusTrend: () -> Void
    let onOpenRank: () -> Void
    @State private var showingResetConfirm = false
    private let days = ["日", "一", "二", "三", "四", "五", "六"]

    private var decodedTasks: [TaskItem] { honorDecodedTasks(from: tasksStore) }
    private var focusMinutesByDay: [Date: Int] {
        var base = honorFocusMinutesByDay(from: decodedTasks)
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let todayMinutes = max(0, Int((Double(todayFocusSeconds) / 60.0).rounded()))
        base[today] = max(base[today, default: 0], todayMinutes)
        return base
    }
    private var coinByDay: [Date: Int] {
        var out: [Date: Int] = [:]
        for (day, minutes) in focusMinutesByDay {
            // 与行动页计时收益保持同口径：基础 0.5 金币 / 秒（未含连击加成）。
            out[day] = max(0, Int((Double(minutes) * 60.0 * 0.5).rounded()))
        }
        return out
    }
    private var monthCells: [HonorMonthCell] {
        let cal = Calendar.current
        let now = Date()
        guard let monthInterval = cal.dateInterval(of: .month, for: now),
              let daysRange = cal.range(of: .day, in: .month, for: now)
        else { return [] }
        let firstDay = monthInterval.start
        let weekdayOffset = cal.component(.weekday, from: firstDay) - 1
        let today = cal.startOfDay(for: now)
        let dayCount = daysRange.count
        var cells: [HonorMonthCell] = []
        for idx in 0..<(42) {
            let dayNumber = idx - weekdayOffset + 1
            if dayNumber < 1 || dayNumber > dayCount {
                cells.append(HonorMonthCell(id: "pad-\(idx)", day: nil, coins: 0, isPastOrToday: false, muted: true, highlight: false))
                continue
            }
            guard let date = cal.date(byAdding: .day, value: dayNumber - 1, to: firstDay) else { continue }
            let dayStart = cal.startOfDay(for: date)
            cells.append(
                HonorMonthCell(
                    id: "day-\(dayNumber)",
                    day: dayNumber,
                    coins: coinByDay[dayStart, default: 0],
                    isPastOrToday: dayStart <= today,
                    muted: false,
                    highlight: dayStart == today
                )
            )
        }
        return cells
    }

    var body: some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: topInset - 2 * scale)

            topBar
                .padding(.horizontal, 14 * scale)

            titleRow
                .padding(.horizontal, 16 * scale)
                .padding(.top, 8 * scale)

            twinBtns
                .padding(.horizontal, 12 * scale)
                .padding(.top, 12 * scale)

            calendarCard
                .padding(.horizontal, 12 * scale)
                .padding(.top, 10 * scale)

            statsCard
                .padding(.horizontal, 12 * scale)
                .padding(.top, 10 * scale)

            chestCard
                .padding(.horizontal, 12 * scale)
                .padding(.top, 10 * scale)

            Spacer(minLength: 14 * scale)
        }
    }

    private var topBar: some View {
        HStack {
            roundTopBtn("chevron.left", action: onBack)
            Spacer()
            HStack(spacing: 8 * scale) {
                roundTopBtn("arrow.counterclockwise", action: { showingResetConfirm = true })
                roundTopBtn("square.and.arrow.up", action: {})
            }
        }
    }

    private var titleRow: some View {
        HStack(spacing: 8 * scale) {
            Image(systemName: "sparkles.rectangle.stack.fill")
                .font(.system(size: 19 * scale, weight: .bold))
                .foregroundStyle(Color(red: 0.33, green: 0.62, blue: 0.95))
            Text("今日复盘")
                .font(.system(size: 43 / 473 * 30 * scale / (43 / 473), weight: .heavy))
                .foregroundStyle(HonorReview.titleGreen)
                .shadow(color: .white.opacity(0.72), radius: 1, y: 1)
            Spacer(minLength: 0)
        }
    }

    private var twinBtns: some View {
        HStack(spacing: 10 * scale) {
            entryCard(icon: "chart.line.uptrend.xyaxis", title: "专注趋势", action: onOpenFocusTrend)
            entryCard(icon: "dollarsign.circle.fill", title: "金币收益")
        }
    }

    private func entryCard(icon: String, title: String, action: (() -> Void)? = nil) -> some View {
        Group {
            if let action {
                Button(action: action) { entryCardBody(icon: icon, title: title) }
                    .buttonStyle(.plain)
            } else {
                entryCardBody(icon: icon, title: title)
            }
        }
    }

    private func entryCardBody(icon: String, title: String) -> some View {
        HStack(spacing: 8 * scale) {
            Image(systemName: icon)
                .gameFont(.section, scale: scale)
                .foregroundStyle(Color(red: 0.28, green: 0.55, blue: 0.35))
            Text(title)
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(HonorReview.bodyText)
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .gameFont(.chip, scale: scale)
                .foregroundStyle(HonorReview.mutedText.opacity(0.75))
        }
        .padding(.horizontal, 12 * scale)
        .padding(.vertical, 13 * scale)
        .honorCardBackdrop(scale: scale)
    }

    private var calendarCard: some View {
        VStack(alignment: .leading, spacing: 12 * scale) {
            HStack(spacing: 8 * scale) {
                Image(systemName: "dollarsign.square.fill")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(Color(red: 0.56, green: 0.43, blue: 0.16))
                Text("本月专注记录日历")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(HonorReview.titleGreen)
            }
            HStack {
                ForEach(days, id: \.self) { day in
                    Text(day)
                        .gameFont(.body, scale: scale)
                        .foregroundStyle(HonorReview.mutedText)
                        .frame(maxWidth: .infinity)
                }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2 * scale), count: 7), spacing: 8 * scale) {
                ForEach(monthCells) { c in
                    VStack(spacing: 2 * scale) {
                        Text(c.day.map(String.init) ?? "")
                            .gameFont(.body, scale: scale)
                            .foregroundStyle(c.muted ? HonorReview.mutedText.opacity(0.45) : HonorReview.bodyText)
                        Text((!c.muted && c.isPastOrToday) ? "\(c.coins)币" : "")
                            .gameFont(.micro, scale: scale)
                            .foregroundStyle(c.muted ? .clear : HonorReview.bodyText)
                    }
                    .frame(height: 41 * scale)
                    .frame(maxWidth: .infinity)
                    .background(
                        RoundedRectangle(cornerRadius: 8 * scale, style: .continuous)
                            .fill(c.highlight ? Color(red: 0.87, green: 0.94, blue: 0.84) : .clear)
                    )
                }
            }
        }
        .padding(14 * scale)
        .honorCardBackdrop(scale: scale)
    }

    private var statsCard: some View {
        let nextTarget = gameState.nextRankConfig?.name ?? "王者"
        let currentCompetitive = gameState.competitiveScore
        let currentWealth = gameState.calculateWealth()
        let remain = max(0, (gameState.currentRank.nextThreshold ?? currentCompetitive) - currentCompetitive)
        let progress = min(1, max(0, gameState.currentRank.progress))
        let progressText = "\(Int((progress * 100).rounded()))%"
        return VStack(alignment: .leading, spacing: 10 * scale) {
            infoRow(
                icon: "dollarsign.circle.fill",
                tint: Color(red: 0.56, green: 0.43, blue: 0.16),
                text: "当前身价：\(formattedNumber(currentWealth))"
            )
            infoRow(
                icon: "chart.bar.fill",
                tint: Color(red: 0.20, green: 0.57, blue: 0.90),
                text: "竞技分：\(formattedNumber(currentCompetitive)) · 经验值：\(formattedNumber(careerTotalXP))"
            )
            Button(action: onOpenRank) {
                infoRow(icon: "medal.fill", tint: Color(red: 0.86, green: 0.66, blue: 0.16), text: "段位：\(gameState.currentRank.name) · 距离\(nextTarget)还需 \(remain) 分")
            }
            .buttonStyle(.plain)
            VStack(alignment: .leading, spacing: 4 * scale) {
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4 * scale).fill(Color.gray.opacity(0.18))
                        RoundedRectangle(cornerRadius: 4 * scale).fill(Color(red: 0.26, green: 0.68, blue: 0.32)).frame(width: g.size.width * progress)
                    }
                }
                .frame(height: 12 * scale)
                Text(progressText)
                    .gameFont(.bodyBold, scale: scale)
                    .foregroundStyle(HonorReview.bodyText)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            .padding(.leading, 26 * scale)
            .padding(.trailing, 12 * scale)
        }
        .padding(14 * scale)
        .honorCardBackdrop(scale: scale)
        .alert("清零成长数据？", isPresented: $showingResetConfirm) {
            Button("取消", role: .cancel) {}
            Button("确认清零", role: .destructive) {
                Task { _ = await applicationIntent.resetAllActionProgress() }
            }
        } message: {
            Text("会清空身价、竞技分、经验值、任务与里程碑等进度。")
        }
    }

    private func infoRow(icon: String, tint: Color, text: String) -> some View {
        HStack(spacing: 8 * scale) {
            Image(systemName: icon)
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(tint)
            Text(text)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(HonorReview.bodyText)
        }
    }

    private func formattedNumber(_ value: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    private var chestCard: some View {
        HStack(spacing: 12 * scale) {
            chestInfoBlock
            Spacer(minLength: 0)
            chestImage
        }
        .padding(14 * scale)
        .honorCardBackdrop(scale: scale)
    }

    private var chestInfoBlock: some View {
        VStack(alignment: .leading, spacing: 8 * scale) {
            chestTitleRow
            chestSubtitle
            chestClaimButton
        }
    }

    private var chestTitleRow: some View {
        HStack(spacing: 8 * scale) {
            Text("🎁")
            Text("今日宝箱")
                .gameFont(.section, scale: scale)
                .foregroundStyle(HonorReview.titleGreen)
        }
    }

    private var chestSubtitle: some View {
        Text("今日努力已达标，宝箱已准备好")
            .gameFont(.body, scale: scale)
            .foregroundStyle(HonorReview.mutedText)
    }

    private var chestClaimButton: some View {
        Button(action: {}) {
            HStack(spacing: 4 * scale) {
                Text("一键领取")
                    .gameFont(.subtitle, scale: scale)
                Image(systemName: "arrow.right")
                    .gameFont(.chip, scale: scale)
            }
            .foregroundStyle(HonorReview.upliftGreen)
        }
        .buttonStyle(.plain)
    }

    private var chestImage: some View {
        honorTreasureChestImage(width: 142 * scale, height: 108 * scale)
    }

    private func roundTopBtn(_ system: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: system)
                .gameFont(.subtitle, scale: scale)
                .foregroundStyle(Color(red: 0.20, green: 0.28, blue: 0.30))
                .frame(width: 42 * scale, height: 42 * scale)
                .background {
                    RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                        .fill(Color.white.opacity(0.96))
                        .shadow(color: .black.opacity(0.10), radius: 6 * scale, y: 2 * scale)
                }
        }
        .buttonStyle(.plain)
    }
}

private struct HonorFocusTrendPage: View {
    let scale: CGFloat
    let topInset: CGFloat
    let onBack: () -> Void
    let onOpenRank: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: topInset - 2 * scale)
            HStack {
                roundTopBtn("chevron.left", action: onBack)
                Spacer()
            }
            .padding(.horizontal, HonorReview.homeContentSideInsetScale * scale)

            HStack(spacing: 8 * scale) {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(Color(red: 0.24, green: 0.58, blue: 0.38))
                Text("专注趋势")
                    .font(.system(size: 31 * scale, weight: .heavy))
                    .foregroundStyle(HonorReview.titleGreen)
                Spacer()
            }
            .padding(.horizontal, HonorReview.homeContentSideInsetScale * scale)
            .padding(.top, 8 * scale)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 0) {
                    HonorWeeklyFocusChartCard(scale: scale, showTestPanel: true)
                        .padding(.top, 12 * scale)

                    HonorReviewRankStatsCard(scale: scale, onOpenRank: onOpenRank)
                        .padding(.top, 10 * scale)
                        .padding(.bottom, 14 * scale)
                }
                .padding(.horizontal, HonorReview.homeContentSideInsetScale * scale)
            }
        }
    }

    private func roundTopBtn(_ system: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: system)
                .gameFont(.subtitle, scale: scale)
                .foregroundStyle(Color(red: 0.20, green: 0.28, blue: 0.30))
                .frame(width: 42 * scale, height: 42 * scale)
                .background {
                    RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                        .fill(Color.white.opacity(0.96))
                        .shadow(color: .black.opacity(0.10), radius: 6 * scale, y: 2 * scale)
                }
        }
        .buttonStyle(.plain)
    }
}

private struct HonorReviewRankStatsCard: View {
    @Environment(\.applicationIntent) private var applicationIntent
    private var gameState: ActionGameViewState { applicationIntent.actionGameState }
    private var careerTotalXP: Int { applicationIntent.productionFlowViewState.careerTotalXP }
    let scale: CGFloat
    let onOpenRank: () -> Void

    var body: some View {
        let nextTarget = gameState.nextRankConfig?.name ?? "王者"
        let currentCompetitive = gameState.competitiveScore
        let currentWealth = gameState.calculateWealth()
        let remain = max(0, (gameState.currentRank.nextThreshold ?? currentCompetitive) - currentCompetitive)
        let progress = min(1, max(0, gameState.currentRank.progress))
        let progressText = "\(Int((progress * 100).rounded()))%"
        return VStack(alignment: .leading, spacing: 10 * scale) {
            infoRow(
                icon: "dollarsign.circle.fill",
                tint: Color(red: 0.56, green: 0.43, blue: 0.16),
                text: "当前身价：\(formattedNumber(currentWealth))"
            )
            infoRow(
                icon: "chart.bar.fill",
                tint: Color(red: 0.20, green: 0.57, blue: 0.90),
                text: "竞技分：\(formattedNumber(currentCompetitive)) · 经验值：\(formattedNumber(careerTotalXP))"
            )
            Button(action: onOpenRank) {
                infoRow(icon: "medal.fill", tint: Color(red: 0.86, green: 0.66, blue: 0.16), text: "段位：\(gameState.currentRank.name) · 距离\(nextTarget)还需 \(remain) 分")
            }
            .buttonStyle(.plain)
            VStack(alignment: .leading, spacing: 4 * scale) {
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4 * scale).fill(Color.gray.opacity(0.18))
                        RoundedRectangle(cornerRadius: 4 * scale).fill(Color(red: 0.26, green: 0.68, blue: 0.32)).frame(width: g.size.width * progress)
                    }
                }
                .frame(height: 12 * scale)
                Text(progressText)
                    .gameFont(.bodyBold, scale: scale)
                    .foregroundStyle(HonorReview.bodyText)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            .padding(.leading, 26 * scale)
            .padding(.trailing, 12 * scale)
        }
        .padding(14 * scale)
        .honorCardBackdrop(scale: scale)
    }

    private func infoRow(icon: String, tint: Color, text: String) -> some View {
        HStack(spacing: 8 * scale) {
            Image(systemName: icon)
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(tint)
            Text(text)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(HonorReview.bodyText)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
            Spacer(minLength: 0)
        }
    }

    private func formattedNumber(_ value: Int) -> String {
        let fmt = NumberFormatter()
        fmt.numberStyle = .decimal
        return fmt.string(from: NSNumber(value: value)) ?? "\(value)"
    }
}

private struct HonorRankDetailPage: View {
    @Environment(\.applicationIntent) private var applicationIntent
    private var gameState: ActionGameViewState { applicationIntent.actionGameState }
    let scale: CGFloat
    let topInset: CGFloat
    let onBack: () -> Void
    private var milestoneCertificatesStore: String { applicationIntent.productionFlowViewState.milestoneCertificatesStore }
    private var totalFocusMinutes: Int { applicationIntent.productionFlowViewState.totalFocusMinutes }
    private var monstersTamed: Int { applicationIntent.productionFlowViewState.monstersTamed }
    private var gatesAttacked: Int { applicationIntent.productionFlowViewState.gatesAttacked }
    private var guardianRapport: Int { applicationIntent.productionFlowViewState.guardianRapport }
    @State private var appSkinRawValue: String = AppSkin.defaultSkin.rawValue
    @State private var showPromotionSheet = false
    @State private var selectedMilestone = ""
    @State private var honorPromotionProofCaptured = false
    @State private var proofToken = ""

    private var rankTitleSize: CGFloat { 28 * scale }
    private var sectionTitleSize: CGFloat { 17 * scale }
    private var closeButtonFontSize: CGFloat { 17 * scale }
    /// 与行动页段位详情一致：未满级为下一大段门槛；已满级（王者）展示当前大段 `RankConfig`（15000 / 365 / 12）。
    private var promotionTierGateConfig: RankConfig {
        gameState.nextRankConfig ?? gameState.currentRankConfig
    }
    private var requiredMilestoneForCurrentPromotion: Int { promotionTierGateConfig.requiredMilestones }
    private var requiredPointsForCurrentPromotion: Int { promotionTierGateConfig.threshold }
    private var remainingPointsForPromotion: Int { max(0, requiredPointsForCurrentPromotion - gameState.competitiveScore) }
    private var remainingMilestonesForPromotion: Int { max(0, requiredMilestoneForCurrentPromotion - milestoneCount) }
    private var requiredPromotionAccumulatedDays: Int? {
        promotionAccumulatedDaysRequirement(rankConfigs: applicationIntent.rankConfigs, forRankIndex: gameState.rankIndex)
    }
    private var remainingActiveDaysForPromotion: Int {
        max(0, promotionTierGateConfig.requiredDays - gameState.accumulatedActiveDays)
    }
    private var honorPromotionScoreAndMilestoneReady: Bool {
        isPromotionScoreAndMilestoneReady(
            rankIndex: gameState.rankIndex,
            competitiveScore: gameState.competitiveScore,
            milestoneCount: milestoneCount
        )
    }
    private var promotionRequirementHint: String {
        if promotionPointsRequirement(forRankIndex: gameState.rankIndex) == nil {
            return "当前已是最高段位"
        }
        let pointsOk = remainingPointsForPromotion == 0
        let milesOk = remainingMilestonesForPromotion == 0
        if pointsOk && milesOk {
            if gameState.promotionEligibleForChallenge {
                return "条件已满足，可立即发起晋级挑战"
            }
            let need = remainingActiveDaysForPromotion
            if need > 0 {
                return "修行时间尚短，距离晋升还需活跃 \(need) 天（累计活跃专注日：\(gameState.accumulatedActiveDays)）"
            }
            return "条件核对中——请退回行动页或大段卡点再试"
        }
        let tail = requiredPromotionAccumulatedDays.map { "；大段卡点另需累计 ≥ \($0) 天活跃专注" } ?? ""
        return "还需积分 \(remainingPointsForPromotion) 分，里程碑 \(remainingMilestonesForPromotion) 个" + tail
    }

    private var currentRankDisplay: RankDisplay { rankDisplay(forRankIndex: gameState.rankIndex) }
    private var currentRankState: CurrentRankState { gameState.currentRank }
    private var currentPrivileges: RankPrivileges {
        privileges(forRankIndex: gameState.rankIndex, accumulatedActiveDays: gameState.accumulatedActiveDays)
    }
    private var milestoneCount: Int { gameState.milestoneCount }
    private var profileWorth: Int { gameState.userStats.wealth }
    private var profileWorthText: String { formattedNumber(profileWorth) }
    private var nextTierName: String { gameState.nextRankConfig?.name ?? "已达最高段位" }
    private var pointsToNextTier: Int {
        guard let requirement = promotionPointsRequirement(forRankIndex: gameState.rankIndex) else { return 0 }
        return max(0, requirement - gameState.competitiveScore)
    }
    private var distanceToGold: Int { max(0, 1_000 - gameState.competitiveScore) }
    private var canStartPromotionChallenge: Bool { gameState.promotionEligibleForChallenge }
    /// 大段卡点 + 竞技分/里程碑已满：可查看晋级面板（未满活跃日时仍可打开阅读说明）。
    private var canOpenPromotionSheet: Bool { gameState.promotionPending || canStartPromotionChallenge }
    private var promotionButtonTitle: String {
        if promotionPointsRequirement(forRankIndex: gameState.rankIndex) == nil { return "已达最高段位" }
        if canStartPromotionChallenge { return "发起晋级挑战" }
        if let milestoneRequirement = promotionMilestoneRequirement(forRankIndex: gameState.rankIndex),
           milestoneCount < milestoneRequirement {
            return "里程碑未达成"
        }
        if honorPromotionScoreAndMilestoneReady && remainingActiveDaysForPromotion > 0 {
            return "查看晋级进度（天数未达标）"
        }
        return "积分布阵中..."
    }
    private var ruleRows: [String] {
        [
            "💰 \(gameState.scoreWealthModule.wealthFormula)；当前身价 \(formattedNumber(profileWorth))（联盟榜比身价）",
            "⏱ 专注 0–120 分钟：\(RankPointConstants.focusPointsPerHourFirstBand) 分/小时；121–300 分钟：\(RankPointConstants.focusPointsPerHourSecondBand) 分/小时；301 分钟以上：\(RankPointConstants.focusPointsPerHourThirdBand) 分/小时",
            "⚔️ 主线任务 +\(RankPointConstants.mainLineTaskCompetitivePoints) 分；支线任务 +\(RankPointConstants.sideLineTaskCompetitivePoints) 分",
            "🧢 每日段位进度上限 \(RankPointConstants.dailyCompetitiveProgressCap) 分",
            "📋 晋升三条件缺一不可：竞技分、累计活跃天数、里程碑数"
        ]
    }
    private let milestoneOptions = ["完成一个梦想墙里程碑", "提交一次作品并复盘", "完成一次关键沟通"]
    private var progressToNextTier: Double { currentRankState.progress }
    private var progressPercentageText: String { "\(Int((progressToNextTier * 100).rounded()))%" }
    private var remainingFocusHoursToNextTier: Int {
        guard pointsToNextTier > 0 else { return 0 }
        return Int(ceil(Double(pointsToNextTier) / Double(RankPointConstants.focusPointsPerHour)))
    }
    private var remainingGatesToNextTier: Int {
        guard pointsToNextTier > 0 else { return 0 }
        return Int(ceil(Double(pointsToNextTier) / Double(RankPointConstants.pointsPerGateAttacked)))
    }
    private var rankShareText: String {
        "我在 Life OS 当前段位 \(currentRankDisplay.title)，竞技分 \(gameState.competitiveScore)，距离\(nextTierName)还差 \(pointsToNextTier) 分。"
    }
    private var hardConditions: [PromotionConditionStatus] {
        let configs = applicationIntent.rankConfigs
        var rows: [PromotionConditionStatus] = []
        for index in 0..<(configs.count - 1) {
            let current = configs[index]
            let next = configs[index + 1]
            rows.append(
                PromotionConditionStatus(
                    title: "\(current.name) → \(next.name)",
                    isMet: gameState.competitiveScore >= next.threshold
                        && milestoneCount >= next.requiredMilestones
                        && gameState.accumulatedActiveDays >= next.requiredDays,
                    progressText: "积分 \(gameState.competitiveScore)/\(next.threshold) · 里程碑 \(milestoneCount)/\(next.requiredMilestones) · 活跃日 \(gameState.accumulatedActiveDays)/\(next.requiredDays)"
                )
            )
        }
        return rows
    }

    var body: some View {
        let s = scale
        let topGap = max(32 * s, topInset - 8 * s)

        ZStack(alignment: .top) {
            HonorRankDetailBackdrop()

            VStack(spacing: 0) {
                Color.clear.frame(height: topGap)
                honorRankTopBar(s: s)
                    .padding(.horizontal, 22 * s)
                    .frame(height: 48 * s)

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 10 * s) {
                        honorRankHeroCard(s: s)
                        honorPromotionRequirementCard(s: s)
                        honorPointRuleCard(s: s)
                        honorRankLadderCard(s: s)
                    }
                    .padding(.horizontal, 24 * s)
                    .padding(.top, 14 * s)
                    .padding(.bottom, 24 * s)
                }
                .scrollContentBackground(.hidden)
                .background(Color.clear)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
        .onAppear { applicationIntent.refreshApplicationProjections() }
        .sheet(isPresented: $showPromotionSheet) {
            promotionChallengeSheet
                .presentationDetents([.height(480 * scale)])
                .onAppear {
                    honorPromotionProofCaptured = false
                    proofToken = ""
                }
        }
    }

    private func honorRankTopBar(s: CGFloat) -> some View {
        HStack {
            roundTopBtn("chevron.left", action: onBack)
            Spacer()
            HStack(spacing: 8 * s) {
                Image(systemName: "laurel.leading")
                Text("段位详情")
                    .gameFont(.heroLarge, scale: s)
                Image(systemName: "laurel.trailing")
            }
            .foregroundStyle(.white)
            .shadow(color: Color(red: 0.05, green: 0.34, blue: 0.72).opacity(0.55), radius: 2 * s, y: 1 * s)
            Spacer()
            ShareLink(item: rankShareText) {
                Image(systemName: "square.and.arrow.up")
                    .gameFont(.subtitle, scale: scale)
                    .foregroundStyle(Color(red: 0.20, green: 0.28, blue: 0.30))
                    .frame(width: 42 * scale, height: 42 * scale)
                    .background(RoundedRectangle(cornerRadius: 14 * scale, style: .continuous).fill(Color.white.opacity(0.96)))
            }
            .buttonStyle(.plain)
        }
    }

    private func honorRankHeroCard(s: CGFloat) -> some View {
        HStack(spacing: 10 * s) {
            VStack(spacing: 4 * s) {
                Image(rankBadgeAsset(forRankIndex: gameState.rankIndex))
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 145 * s, height: 145 * s)
                    .kingBreathingEffect(enabled: currentPrivileges.hasKingBreathingEffect)
                Text(currentRankDisplay.title)
                    .gameFont(.hero, scale: s)
                    .foregroundStyle(Color(red: 0.08, green: 0.16, blue: 0.30))
                honorStarRow(count: rankSubTierLitStarCount(forRankIndex: gameState.rankIndex), s: s)
            }
            .frame(width: 164 * s)

            VStack(alignment: .leading, spacing: 9 * s) {
                honorRequirementLine(icon: "trophy.fill", color: .orange, text: "距离\(nextTierName)还需：\(pointsToNextTier) 竞技分", s: s)
                honorRequirementLine(icon: "clock.badge.checkmark.fill", color: Color(red: 0.08, green: 0.55, blue: 0.85), text: "累计活跃天数：\(gameState.accumulatedActiveDays) 天", s: s)
                honorRequirementLine(icon: "rosette", color: Color(red: 0.95, green: 0.68, blue: 0.10), text: "里程碑还需：\(remainingMilestonesForPromotion) 个", s: s)

                HStack {
                    Text("竞技分进度")
                    Text("\(gameState.competitiveScore) / \(requiredPointsForCurrentPromotion)")
                    Spacer()
                    Text(progressPercentageText)
                }
                .gameFont(.captionHeavy, scale: s)
                .foregroundStyle(Color(red: 0.04, green: 0.22, blue: 0.48))
                honorProgressBar(value: progressToNextTier, s: s)

                HStack(spacing: 8 * s) {
                    Text("下一段位:")
                        .gameFont(.chip, scale: s)
                    Image(rankBadgeAsset(forRankIndex: min(gameState.rankIndex + rankSubTierCount(), totalRankLevels() - 1)))
                        .renderingMode(.original)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 54 * s, height: 44 * s)
                    Text(nextTierName)
                        .gameFont(.rowTitle, scale: s)
                        .foregroundStyle(Color(red: 0.74, green: 0.44, blue: 0.04))
                }

                Text("身价分：\(profileWorthText)")
                    .gameFont(.bodyBold, scale: s)
                    .foregroundStyle(Color(red: 0.20, green: 0.30, blue: 0.45))
            }
        }
        .padding(.horizontal, 16 * s)
        .padding(.vertical, 13 * s)
        .honorCardBackdrop(scale: s)
    }

    private func honorPromotionRequirementCard(s: CGFloat) -> some View {
        VStack(spacing: 10 * s) {
            HStack {
                Label("晋升必备条件", systemImage: "list.clipboard.fill")
                    .gameFont(.section, scale: s)
                    .foregroundStyle(Color(red: 0.06, green: 0.36, blue: 0.78))
                Spacer()
                Text("共 3 项条件，全部满足后方可晋升")
                    .gameFont(.microBold, scale: s)
                    .foregroundStyle(Color(red: 0.10, green: 0.34, blue: 0.64))
            }
            VStack(spacing: 0) {
                honorRequirementGridRow(title: "竞技分", required: "\(requiredPointsForCurrentPromotion)", current: "\(gameState.competitiveScore)", met: gameState.competitiveScore >= requiredPointsForCurrentPromotion, s: s)
                honorRequirementGridRow(
                    title: "累积活跃天数",
                    required: "\(promotionTierGateConfig.requiredDays) 天",
                    current: "\(gameState.accumulatedActiveDays) 天",
                    met: gameState.accumulatedActiveDays >= promotionTierGateConfig.requiredDays,
                    s: s
                )
                honorRequirementGridRow(title: "里程碑数量", required: "\(requiredMilestoneForCurrentPromotion) 个", current: "\(milestoneCount) 个", met: milestoneCount >= requiredMilestoneForCurrentPromotion, s: s)
            }
            .padding(.vertical, 8 * s)
            .background(RoundedRectangle(cornerRadius: 10 * s).fill(Color.white.opacity(0.70)))
            Text("三个条件缺一不可，全部满足后方可晋升")
                .gameFont(.chip, scale: s)
                .foregroundStyle(Color(red: 0.16, green: 0.44, blue: 0.72))
        }
        .padding(14 * s)
        .honorCardBackdrop(scale: s)
    }

    private func honorPointRuleCard(s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 8 * s) {
            Label("竞技分获取规则（心流密度档位）", systemImage: "chart.bar.fill")
                .gameFont(.section, scale: s)
                .foregroundStyle(Color(red: 0.06, green: 0.36, blue: 0.78))
            honorRuleLine(icon: "clock", title: "专注 0–120 分钟", value: "\(RankPointConstants.focusPointsPerHourFirstBand) 分/小时", s: s)
            honorRuleLine(icon: "clock.badge", title: "专注 121–300 分钟", value: "\(RankPointConstants.focusPointsPerHourSecondBand) 分/小时", s: s)
            honorRuleLine(icon: "bolt.fill", title: "专注 301 分钟以上", value: "\(RankPointConstants.focusPointsPerHourThirdBand) 分/小时", s: s)
            honorRuleLine(icon: "target", title: "主线任务", value: "+\(RankPointConstants.mainLineTaskCompetitivePoints) 分", s: s)
            honorRuleLine(icon: "flag.fill", title: "支线任务", value: "+\(RankPointConstants.sideLineTaskCompetitivePoints) 分", s: s)
            honorRuleLine(icon: "star.fill", title: "每日段位进度上限", value: "\(RankPointConstants.dailyCompetitiveProgressCap) 分", s: s)
        }
        .padding(14 * s)
        .honorCardBackdrop(scale: s)
    }

    private func honorRankLadderCard(s: CGFloat) -> some View {
        VStack(spacing: 8 * s) {
            HStack {
                Label("段位梯度", systemImage: "crown.fill")
                    .gameFont(.section, scale: s)
                    .foregroundStyle(Color(red: 0.06, green: 0.36, blue: 0.78))
                Spacer()
            }
            VStack(spacing: 0) {
                honorLadderHeader(s: s)
                ForEach(Array(applicationIntent.rankConfigs.dropFirst().enumerated()), id: \.element.id) { idx, cfg in
                    honorLadderRow(cfg: cfg, rankIndex: min((idx + 1) * rankSubTierCount(), totalRankLevels() - 1), s: s)
                }
            }
            .background(RoundedRectangle(cornerRadius: 9 * s).fill(Color.white.opacity(0.72)))
        }
        .padding(14 * s)
        .honorCardBackdrop(scale: s)
    }

    private var topBar: some View {
        HStack {
            roundTopBtn("chevron.left", action: onBack)
            Text("🗺️")
                .gameFont(.statValue, scale: scale)
                .padding(.leading, 8 * scale)
            Spacer()
            HStack(spacing: 8 * scale) {
                roundTopBtn("arrow.clockwise", action: {})
                roundTopBtn("arrowshape.turn.up.right", action: {})
            }
        }
    }

    private var titleRow: some View {
        HStack(spacing: 8 * scale) {
            Text("🛡️")
            Text("段位查看")
                .font(.system(size: rankTitleSize, weight: .heavy))
                .foregroundStyle(HonorReview.titleGreen)
            Text("🛡️")
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20 * scale)
    }

    private var rankHeroCard: some View {
        HStack(spacing: 10 * scale) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.9))
                    .frame(width: 104 * scale, height: 104 * scale)
                Image(rankBadgeAsset(forRankIndex: gameState.rankIndex))
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 180 * scale, height: 180 * scale)
            }
            .kingBreathingEffect(enabled: currentPrivileges.hasKingBreathingEffect)
            VStack(alignment: .leading, spacing: 6 * scale) {
                HStack(spacing: 6 * scale) {
                    Image(rankBadgeAsset(forRankIndex: gameState.rankIndex))
                        .renderingMode(.original)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 56 * scale, height: 56 * scale)
                    Text("\(currentRankDisplay.title)")
                        .font(.system(size: 30 / 473 * 20 * scale / (30 / 473), weight: .heavy))
                        .foregroundStyle(HonorReview.bodyText)
                }
                Text("段位专属质感图标")
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(HonorReview.mutedText)
                Text(distanceToGold == 0 ? "已达到黄金门槛" : "距离黄金还需 \(distanceToGold) 分")
                    .gameFont(.rowTitle, scale: scale)
                    .foregroundStyle(HonorReview.bodyText)
                HStack(spacing: 8 * scale) {
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 4 * scale).fill(Color.gray.opacity(0.2))
                            RoundedRectangle(cornerRadius: 4 * scale)
                                .fill(Color(red: 0.20, green: 0.25, blue: 0.36))
                                .frame(width: g.size.width * progressToNextTier)
                        }
                    }
                    .frame(height: 12 * scale)
                    Text("\(progressPercentageText) 进度")
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(HonorReview.mutedText)
                }
                Text("下一段位： 🏆 \(nextTierName)")
                    .gameFont(.subtitle, scale: scale)
                    .foregroundStyle(HonorReview.bodyText)
                VStack(alignment: .leading, spacing: 3 * scale) {
                    Text("预计达标路径：")
                    Text("✦  ⏱ 还需专注 \(remainingFocusHoursToNextTier) 小时")
                    Text("✦  ⚔️ 还需攻占 \(remainingGatesToNextTier) 个关卡")
                    Text("✦  🛡️ 当前驯服 \(monstersTamed) 只怪兽，攻占 \(gatesAttacked) 个关卡")
                }
                .gameFont(.chip, scale: scale)
                .foregroundStyle(HonorReview.mutedText)
            }
            Spacer(minLength: 0)
        }
        .padding(14 * scale)
        .honorCardBackdrop(scale: scale)
    }

    private var promotionActionCard: some View {
        Button {
            if canOpenPromotionSheet {
                showPromotionSheet = true
            }
        } label: {
            Text(promotionButtonTitle)
                .gameFont(.subtitle, scale: scale)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12 * scale)
                .background(
                    RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                        .fill(
                            canOpenPromotionSheet
                                ? (canStartPromotionChallenge
                                    ? Color(red: 0.95, green: 0.75, blue: 0.24)
                                    : Color(red: 0.88, green: 0.52, blue: 0.22))
                                : Color.gray.opacity(0.55)
                        )
                )
        }
        .buttonStyle(.plain)
        .disabled(!canOpenPromotionSheet)
    }

    private var pointSummaryCard: some View {
        VStack(spacing: 10 * scale) {
            HStack {
                Text("🏆  身价 \(formattedNumber(profileWorth))")
                Spacer()
                Text("⚔️  竞技分 \(formattedNumber(gameState.competitiveScore))")
                Spacer()
                Text("📊  Lv.\(gameState.level)")
            }
            HStack {
                Text("📅  累计活跃专注日 \(formattedNumber(gameState.accumulatedActiveDays))")
                    .gameFont(.captionHeavy, scale: scale)
                    .foregroundStyle(HonorReview.bodyText)
                Spacer()
            }
        }
        .font(.system(size: 18 / 473 * 17 * scale / (18 / 473), weight: .bold))
        .foregroundStyle(HonorReview.bodyText)
        .padding(.horizontal, 18 * scale)
        .padding(.vertical, 12 * scale)
        .honorCardBackdrop(scale: scale)
    }

    private var hardRuleCard: some View {
        VStack(alignment: .leading, spacing: 8 * scale) {
            Text("📋 晋升硬性条件")
                .font(.system(size: sectionTitleSize, weight: .heavy))
                .foregroundStyle(HonorReview.bodyText)

            ForEach(hardConditions) { condition in
                HStack(alignment: .top, spacing: 8 * scale) {
                    Image(systemName: condition.isMet ? "checkmark.circle.fill" : "clock.fill")
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(condition.isMet ? Color.green : Color.orange)
                        .padding(.top, 2 * scale)
                    VStack(alignment: .leading, spacing: 2 * scale) {
                        Text(condition.title)
                            .gameFont(.chip, scale: scale)
                            .foregroundStyle(HonorReview.bodyText)
                        Text(condition.progressText)
                            .gameFont(.body, scale: scale)
                            .foregroundStyle(HonorReview.mutedText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14 * scale)
        .honorCardBackdrop(scale: scale)
    }

    private var pointRuleCard: some View {
        RankInfoCard(scale: scale, title: "📊 段位积分获取规则", rows: ruleRows)
    }

    private var privilegeCard: some View {
        VStack(alignment: .leading, spacing: 8 * scale) {
            Text("🏅 段位专属特权")
                .font(.system(size: sectionTitleSize, weight: .heavy))
                .foregroundStyle(HonorReview.bodyText)
            Text("⏱ 青铜： 解锁基础全部核心功能")
                .gameFont(.chip, scale: scale)
                .foregroundStyle(HonorReview.bodyText)
            Text("🥈 白银： 自动解锁「联盟」Tab 入口")
                .gameFont(.chip, scale: scale)
                .foregroundStyle(HonorReview.bodyText)
            Text("🦅 黄金： 每日专注收益 +5%经验加成")
                .gameFont(.chip, scale: scale)
                .foregroundStyle(HonorReview.bodyText)

            VStack(alignment: .leading, spacing: 6 * scale) {
                Text("❄️ 钻石： 全局专属段位皮肤")
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(HonorReview.bodyText)

                if currentPrivileges.canSwitchSkin {
                    Picker("皮肤", selection: $appSkinRawValue) {
                        Text("默认").tag(AppSkin.defaultSkin.rawValue)
                        Text("钻石光辉").tag(AppSkin.diamondGlow.rawValue)
                        Text("王者光环").tag(AppSkin.kingAura.rawValue)
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: appSkinRawValue) { _, value in
                        Task { _ = await applicationIntent.setHonorAppSkin(value) }
                    }
                    .onAppear {
                        appSkinRawValue = applicationIntent.productionFlowViewState.appSkinRawValue
                    }
                } else {
                    Text("当前段位未达到钻石，暂不可切换皮肤")
                        .gameFont(.body, scale: scale)
                        .foregroundStyle(HonorReview.mutedText)
                }
            }

            Text("🛡️ 王者：「会呼吸的段位」在累计活跃专注日 ≥ \(RankPointConstants.kingBreathingMinAccumulatedActiveDays) 天时激活（且需王者段位展示）")
                .gameFont(.chip, scale: scale)
                .foregroundStyle(HonorReview.bodyText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14 * scale)
        .honorCardBackdrop(scale: scale)
    }

    private var closeBtn: some View {
        Button(action: onBack) {
            Text("关闭")
                .font(.system(size: closeButtonFontSize, weight: .heavy))
                .foregroundStyle(Color(red: 0.14, green: 0.20, blue: 0.18))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14 * scale)
                .background(
                    RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                        .fill(Color.white.opacity(0.96))
                )
        }
        .buttonStyle(.plain)
    }

    private func roundTopBtn(_ system: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: system)
                .gameFont(.subtitle, scale: scale)
                .foregroundStyle(Color(red: 0.20, green: 0.28, blue: 0.30))
                .frame(width: 42 * scale, height: 42 * scale)
                .background {
                    RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                        .fill(Color.white.opacity(0.96))
                        .shadow(color: .black.opacity(0.10), radius: 6 * scale, y: 2 * scale)
                }
        }
        .buttonStyle(.plain)
    }

    private func formattedNumber(_ value: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    private func honorRequirementLine(icon: String, color: Color, text: String, s: CGFloat) -> some View {
        HStack(spacing: 8 * s) {
            Image(systemName: icon)
                .gameFont(.rowTitle, scale: s)
                .foregroundStyle(color)
                .frame(width: 20 * s)
            Text(text)
                .gameFont(.chip, scale: s)
                .foregroundStyle(Color(red: 0.07, green: 0.20, blue: 0.44))
        }
    }

    private func honorProgressBar(value: Double, s: CGFloat) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color(red: 0.86, green: 0.88, blue: 0.90))
                Capsule()
                    .fill(LinearGradient(colors: [Color(red: 0.04, green: 0.47, blue: 0.95), Color(red: 0.16, green: 0.63, blue: 1.0)], startPoint: .leading, endPoint: .trailing))
                    .frame(width: geo.size.width * CGFloat(min(1, max(0, value))))
            }
        }
        .frame(height: 11 * s)
    }

    private func honorStarRow(count: Int, s: CGFloat) -> some View {
        HStack(spacing: 3 * s) {
            ForEach(0..<3, id: \.self) { idx in
                Image(systemName: "star.fill")
                    .gameFont(.section, scale: s)
                    .foregroundStyle(idx < count ? Color(red: 1.0, green: 0.70, blue: 0.05) : Color.gray.opacity(0.32))
            }
        }
    }

    private func honorRequirementGridRow(title: String, required: String, current: String, met: Bool, s: CGFloat) -> some View {
        HStack(spacing: 12 * s) {
            Image(systemName: met ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(.system(size: 19 * s, weight: .black))
                .foregroundStyle(met ? Color.green : Color.orange)
            Text(title)
                .gameFont(.chip, scale: s)
                .foregroundStyle(Color(red: 0.08, green: 0.18, blue: 0.32))
                .frame(width: 96 * s, alignment: .leading)
                .fixedSize(horizontal: true, vertical: false)
            Text(required)
                .gameFont(.chip, scale: s)
                .foregroundStyle(Color(red: 0.05, green: 0.34, blue: 0.72))
                .frame(width: 74 * s, alignment: .leading)
            Rectangle()
                .fill(Color.gray.opacity(0.35))
                .frame(width: 1, height: 20 * s)
            Text("当前已达")
                .gameFont(.body, scale: s)
                .foregroundStyle(Color(red: 0.36, green: 0.38, blue: 0.43))
            Text(current)
                .gameFont(.chip, scale: s)
                .foregroundStyle(Color(red: 0.05, green: 0.34, blue: 0.72))
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10 * s)
        .frame(height: 31 * s)
    }

    private func honorRuleLine(icon: String, title: String, value: String, s: CGFloat) -> some View {
        HStack(spacing: 9 * s) {
            Image(systemName: icon)
                .gameFont(.rowTitle, scale: s)
                .foregroundStyle(Color(red: 0.08, green: 0.45, blue: 0.85))
                .frame(width: 20 * s)
            Text(title)
                .gameFont(.chip, scale: s)
                .foregroundStyle(Color(red: 0.16, green: 0.22, blue: 0.32))
            Spacer()
            Text(value)
                .gameFont(.chip, scale: s)
                .foregroundStyle(Color(red: 0.05, green: 0.20, blue: 0.42))
        }
        .padding(.vertical, 2 * s)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color.gray.opacity(0.10)).frame(height: 1)
        }
    }

    private func honorLadderHeader(s: CGFloat) -> some View {
        HStack {
            Text("段位").frame(maxWidth: .infinity)
            Text("竞技分需求").frame(maxWidth: .infinity)
            Text("累计活跃天数").frame(maxWidth: .infinity)
            Text("里程碑数量").frame(maxWidth: .infinity)
        }
        .gameFont(.caption, scale: s)
        .foregroundStyle(Color(red: 0.25, green: 0.30, blue: 0.42))
        .frame(height: 26 * s)
        .background(Color(red: 0.93, green: 0.95, blue: 0.98))
    }

    private func honorLadderRow(cfg: RankConfig, rankIndex: Int, s: CGFloat) -> some View {
        HStack {
            HStack(spacing: 4 * s) {
                Image(rankBadgeAsset(forRankIndex: rankIndex))
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 24 * s, height: 24 * s)
                Text(cfg.name)
            }
            .frame(maxWidth: .infinity)
            Text("\(cfg.threshold) 分").frame(maxWidth: .infinity)
            Text("\(cfg.requiredDays) 天").frame(maxWidth: .infinity)
            Text("\(cfg.requiredMilestones) 个").frame(maxWidth: .infinity)
        }
        .gameFont(.hint, scale: s)
        .foregroundStyle(Color(red: 0.10, green: 0.16, blue: 0.28))
        .frame(height: 29 * s)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color.gray.opacity(0.12)).frame(height: 1)
        }
    }

    private var promotionChallengeSheet: some View {
        VStack(alignment: .leading, spacing: 12 * scale) {
            Text("需完成 \(max(1, requiredMilestoneForCurrentPromotion)) 个里程碑并上传凭证")
                .gameFont(.statValue, scale: scale)
                .foregroundStyle(HonorReview.bodyText)
            Text(promotionRequirementHint)
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(HonorReview.mutedText)

            VStack(alignment: .leading, spacing: 8 * scale) {
                Text("里程碑")
                    .gameFont(.subtitle, scale: scale)
                Picker("里程碑", selection: $selectedMilestone) {
                    Text("请选择").tag("")
                    ForEach(milestoneOptions, id: \.self) { item in
                        Text(item).tag(item)
                    }
                }
                .pickerStyle(.menu)
            }

            VStack(alignment: .leading, spacing: 8 * scale) {
                Text("防伪凭证（仅相机·实况优先）")
                    .gameFont(.subtitle, scale: scale)
                AntiCheatProofCaptureControls(
                    scale: scale,
                    proofUploaded: $honorPromotionProofCaptured,
                    proofToken: $proofToken,
                    competitiveScore: gameState.competitiveScore,
                    idleTitle: "打开防伪相机取景",
                    doneTitle: "已采集晋级防伪凭证"
                )
            }

            Button("确认晋级") {
                confirmPromotionFromHonor()
            }
            .gameFont(.section, scale: scale)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12 * scale)
            .background(Color(red: 0.22, green: 0.65, blue: 0.35), in: RoundedRectangle(cornerRadius: 12 * scale, style: .continuous))
            .disabled(selectedMilestone.isEmpty || !honorPromotionProofCaptured || !gameState.promotionEligibleForChallenge)

            Spacer(minLength: 0)
        }
        .padding(16 * scale)
    }

    private func confirmPromotionFromHonor() {
        guard gameState.promotionEligibleForChallenge,
              isMajorPromotionGate(rankIndex: gameState.rankIndex),
              !selectedMilestone.isEmpty,
              honorPromotionProofCaptured,
              !proofToken.isEmpty else { return }
        let targetRankIndex = min(gameState.rankIndex + 1, totalRankLevels() - 1)
        let reward = promotionReward(forTargetRankIndex: targetRankIndex)

        var certs = (try? JSONDecoder().decode([HonorMilestoneVoucher].self, from: Data(milestoneCertificatesStore.utf8))) ?? []
        certs.append(
            HonorMilestoneVoucher(
                id: UUID().uuidString,
                milestone: selectedMilestone,
                proofToken: proofToken,
                dateISO: ISO8601DateFormatter().string(from: Date())
            )
        )
        if let data = try? JSONEncoder().encode(certs),
           let encoded = String(data: data, encoding: .utf8) {
            Task {
                guard await applicationIntent.saveHonorCertificates(encoded) else { return }
                _ = await applicationIntent.completeActionPromotion(
                    targetRankIndex: targetRankIndex,
                    assetReward: reward.assetValue
                )
            }
        }

        selectedMilestone = ""
        honorPromotionProofCaptured = false
        proofToken = ""
        showPromotionSheet = false
    }
}

private struct PromotionConditionStatus: Identifiable {
    let id = UUID()
    let title: String
    let isMet: Bool
    let progressText: String
}

private struct HonorMilestoneVoucher: Codable {
    let id: String
    let milestone: String
    let proofToken: String
    let dateISO: String
}

private struct RankInfoCard: View {
    let scale: CGFloat
    let title: String
    let rows: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 8 * scale) {
            Text(title)
                .gameFont(.section, scale: scale)
                .foregroundStyle(HonorReview.bodyText)
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                Text(row)
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(HonorReview.bodyText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14 * scale)
        .honorCardBackdrop(scale: scale)
    }
}

// MARK: - 7 天柱图

private struct HonorWeeklyFocusChartCard: View {
    @Environment(\.applicationIntent) private var applicationIntent
    private var tasksStore: String { applicationIntent.productionFlowViewState.tasksStore }
    private var todayFocusSeconds: Int { applicationIntent.productionFlowViewState.todayFocusSeconds }
    private var testHoursStore: String { applicationIntent.productionFlowViewState.honorFocusTrendTestHours }
    let scale: CGFloat
    var showTestPanel: Bool = false
    @State private var selectedTestDate: Date = Date()
    private var decodedTasks: [TaskItem] { honorDecodedTasks(from: tasksStore) }
    private var testHoursByDay: [Date: Int] {
        guard let data = testHoursStore.data(using: .utf8),
              let raw = try? JSONDecoder().decode([String: Int].self, from: data) else { return [:] }
        let parser = ISO8601DateFormatter()
        let cal = Calendar.current
        var out: [Date: Int] = [:]
        for (k, v) in raw {
            guard let date = parser.date(from: k) else { continue }
            out[cal.startOfDay(for: date)] = max(0, min(10, v))
        }
        return out
    }
    private var weekHours: [HonorDayDatum] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let focusByDay = honorFocusMinutesByDay(from: decodedTasks)
        return (0..<7).compactMap { offset in
            guard let day = cal.date(byAdding: .day, value: offset - 6, to: today) else { return nil }
            let dayStart = cal.startOfDay(for: day)
            let weekday = cal.component(.weekday, from: dayStart)
            let shortLabel = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"][max(1, min(7, weekday)) - 1]
            let minutes = (focusByDay[dayStart] ?? 0)
            let mergedMinutes = (dayStart == today) ? max(minutes, Int((Double(todayFocusSeconds) / 60.0).rounded())) : minutes
            let realHours = Double(mergedMinutes) / 60.0
            let finalHours = testHoursByDay[dayStart].map(Double.init) ?? realHours
            return HonorDayDatum(id: ISO8601DateFormatter().string(from: dayStart), shortLabel: shortLabel, hours: max(0, min(10, finalHours)))
        }
    }
    private var yAxisUpperBound: Double {
        let peak = weekHours.map(\.hours).max() ?? 0
        return max(2, ceil(peak + 1))
    }
    private var yAxisTicks: [Double] {
        Array(0...Int(yAxisUpperBound)).map(Double.init)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12 * scale) {
            Label {
                Text("近 7 天专注时长")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(HonorReview.titleGreen)
            } icon: {
                Image(systemName: "stopwatch")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(HonorReview.accentGreen)
            }

            Chart(weekHours) { d in
                AreaMark(
                    x: .value("日", d.shortLabel),
                    y: .value("时长", d.hours)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(
                    LinearGradient(
                        colors: [
                            HonorReview.accentGreen.opacity(0.38),
                            HonorReview.accentGreen.opacity(0.04),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                LineMark(x: .value("日", d.shortLabel), y: .value("时长", d.hours))
                    .interpolationMethod(.catmullRom)
                    .lineStyle(.init(lineWidth: 2.2 * scale))
                    .foregroundStyle(HonorReview.accentGreen)

                PointMark(x: .value("日", d.shortLabel), y: .value("时长", d.hours))
                    .foregroundStyle(HonorReview.accentGreen)
                    .symbolSize(36 * scale)
            }
            .chartYScale(domain: 0 ... yAxisUpperBound)
            .chartYAxis {
                AxisMarks(position: .leading, values: yAxisTicks) { v in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                        .foregroundStyle(Color.gray.opacity(0.12))
                    AxisValueLabel {
                        if let kg = v.as(Double.self) {
                            Text(hourTickLabel(kg))
                                .font(.system(size: 9 * scale, weight: .medium))
                                .foregroundStyle(HonorReview.mutedText)
                        }
                    }
                }
            }
            .chartXAxis {
                AxisMarks { _ in
                    AxisValueLabel(centered: true)
                        .font(GamePageTypography.font(.micro, scale: scale))
                        .foregroundStyle(HonorReview.mutedText)
                }
            }
            .chartPlotStyle { chart in
                chart.background(Color(red: 0.97, green: 0.99, blue: 0.96))
            }
            .frame(height: 196 * scale)
            .clipShape(RoundedRectangle(cornerRadius: 14 * scale, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                    .strokeBorder(Color.gray.opacity(0.16), lineWidth: 1)
            }

            if showTestPanel {
                testPanel
            }
        }
        .padding(14 * scale)
        .honorCardBackdrop(scale: scale)
    }

    /// 「0h、1h、2h…」依次为整点小时刻度
    private func hourTickLabel(_ kg: Double) -> String {
        let h = Int(kg.rounded())
        return "\(max(0, h))h"
    }

    private var testPanel: some View {
        VStack(alignment: .leading, spacing: 10 * scale) {
            Text("测试：选择日期并注入专注时长（1~10 小时）")
                .gameFont(.hint, scale: scale)
                .foregroundStyle(HonorReview.mutedText)

            DatePicker(
                "测试日期",
                selection: $selectedTestDate,
                in: ...Date(),
                displayedComponents: [.date]
            )
            .datePickerStyle(.compact)
            .gameFont(.body, scale: scale)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6 * scale), count: 5), spacing: 6 * scale) {
                ForEach(1...10, id: \.self) { h in
                    Button("\(h)h") {
                        upsertTestHour(hours: h)
                    }
                    .gameFont(.captionBold, scale: scale)
                    .padding(.vertical, 8 * scale)
                    .frame(maxWidth: .infinity)
                    .background(Color(red: 0.89, green: 0.96, blue: 0.88))
                    .clipShape(RoundedRectangle(cornerRadius: 8 * scale, style: .continuous))
                }
            }

            Button("清除所选日期测试值") {
                upsertTestHour(hours: nil)
            }
            .gameFont(.hint, scale: scale)
            .foregroundStyle(Color.red.opacity(0.85))
        }
    }

    private func upsertTestHour(hours: Int?) {
        let cal = Calendar.current
        let keyDate = cal.startOfDay(for: selectedTestDate)
        let parser = ISO8601DateFormatter()
        var raw: [String: Int] = [:]
        if let data = testHoursStore.data(using: .utf8),
           let decoded = try? JSONDecoder().decode([String: Int].self, from: data) {
            raw = decoded
        }
        let key = parser.string(from: keyDate)
        if let hours {
            raw[key] = max(1, min(10, hours))
        } else {
            raw.removeValue(forKey: key)
        }
        if let data = try? JSONEncoder().encode(raw),
           let encoded = String(data: data, encoding: .utf8) {
            Task { _ = await applicationIntent.saveHonorFocusTrendHours(encoded) }
        }
    }
}

// MARK: - 统计文案

private struct HonorStatsFactsCard: View {
    @Environment(\.applicationIntent) private var applicationIntent
    private var gameState: ActionGameViewState { applicationIntent.actionGameState }
    private var tasksStore: String { applicationIntent.productionFlowViewState.tasksStore }
    private var todayFocusSeconds: Int { applicationIntent.productionFlowViewState.todayFocusSeconds }
    let scale: CGFloat
    private var decodedTasks: [TaskItem] { honorDecodedTasks(from: tasksStore) }
    private var weekMinutes: Int {
        rollingWeekMinutes(dayOffsetStart: -6, dayOffsetEnd: 0)
    }
    private var prevWeekMinutes: Int {
        rollingWeekMinutes(dayOffsetStart: -13, dayOffsetEnd: -7)
    }
    private var weekChangeText: String {
        guard prevWeekMinutes > 0 else {
            return weekMinutes > 0 ? "新增专注记录" : "暂无变化"
        }
        let diff = Double(weekMinutes - prevWeekMinutes) / Double(prevWeekMinutes) * 100
        let sign = diff >= 0 ? "+" : ""
        return "\(sign)\(Int(diff.rounded()))%"
    }
    private var bestWeekdayText: String {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        var bestLabel = "暂无"
        var bestMinutes = 0
        let focusByDay = honorFocusMinutesByDay(from: decodedTasks)
        for offset in -6...0 {
            guard let day = cal.date(byAdding: .day, value: offset, to: today) else { continue }
            let dayStart = cal.startOfDay(for: day)
            let weekday = cal.component(.weekday, from: dayStart)
            let label = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"][max(1, min(7, weekday)) - 1]
            var minutes = focusByDay[dayStart, default: 0]
            if offset == 0 {
                minutes = max(minutes, Int((Double(todayFocusSeconds) / 60.0).rounded()))
            }
            if minutes > bestMinutes {
                bestMinutes = minutes
                bestLabel = label
            }
        }
        return bestMinutes > 0 ? "\(bestLabel)是你的高效日，专注 \(bestMinutes) 分钟" : "本周暂无有效专注记录"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12 * scale) {
            HonorStatInlineRow(icon: "flame.fill", iconHue: Color(red: 0.94, green: 0.38, blue: 0.18), scale: scale) {
                Text("本周总计：\(weekMinutes) 分钟")
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(HonorReview.bodyText)
            }

            HonorStatInlineRow(icon: "chart.bar.fill", iconHue: Color(red: 0.22, green: 0.55, blue: 0.94), scale: scale) {
                HStack(spacing: 4 * scale) {
                    Text("较上周")
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(HonorReview.bodyText)
                    Text(weekChangeText)
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(HonorReview.upliftGreen)
                    if weekChangeText.hasPrefix("+") {
                        Image(systemName: "arrowtriangle.up.fill")
                            .gameFont(.microBold, scale: scale)
                            .foregroundStyle(HonorReview.upliftGreen)
                    } else if weekChangeText.hasPrefix("-") {
                        Image(systemName: "arrowtriangle.down.fill")
                            .gameFont(.microBold, scale: scale)
                            .foregroundStyle(Color.red.opacity(0.85))
                    }
                }
            }

            HonorStatInlineRow(icon: "medal.fill", iconHue: Color(red: 0.85, green: 0.65, blue: 0.12), scale: scale) {
                Text("最长连续专注：\(gameState.focusStreakConsecutiveCalendarDays) 天")
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(HonorReview.bodyText)
            }

            HonorStatInlineRow(icon: "lightbulb.fill", iconHue: Color(red: 0.98, green: 0.76, blue: 0.16), scale: scale) {
                Text(bestWeekdayText)
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(HonorReview.bodyText)
            }
        }
        .padding(16 * scale)
        .honorCardBackdrop(scale: scale)
    }

    private func rollingWeekMinutes(dayOffsetStart: Int, dayOffsetEnd: Int) -> Int {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let focusByDay = honorFocusMinutesByDay(from: decodedTasks)
        var total = 0
        for offset in dayOffsetStart...dayOffsetEnd {
            guard let day = cal.date(byAdding: .day, value: offset, to: today) else { continue }
            let dayStart = cal.startOfDay(for: day)
            var minutes = focusByDay[dayStart, default: 0]
            if offset == 0 {
                minutes = max(minutes, Int((Double(todayFocusSeconds) / 60.0).rounded()))
            }
            total += max(0, minutes)
        }
        return total
    }
}

private struct HonorStatInlineRow<Content: View>: View {
    let icon: String
    let iconHue: Color
    let scale: CGFloat
    @ViewBuilder var label: () -> Content

    var body: some View {
        HStack(alignment: .center, spacing: 8 * scale) {
            Image(systemName: icon)
                .gameFont(.subtitle, scale: scale)
                .foregroundStyle(iconHue)

            label()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - 每日复盘宝箱

private struct HonorTreasureChestCard: View {
    let scale: CGFloat
    let onGenerateReport: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 12 * scale) {
            VStack(alignment: .leading, spacing: 10 * scale) {
                Label {
                    Text("每日复盘宝箱")
                        .gameFont(.subtitle, scale: scale)
                        .foregroundStyle(HonorReview.titleGreen)
                } icon: {
                    Image(systemName: "gift.fill")
                        .gameFont(.section, scale: scale)
                        .foregroundStyle(Color(red: 0.92, green: 0.35, blue: 0.45))
                }

                Text("点击任意节点，查看当日复盘，连续复盘 5 天 · 再坚持 2 天得双倍宝箱")
                    .gameFont(.hint, scale: scale)
                    .foregroundStyle(HonorReview.mutedText)
                    .fixedSize(horizontal: false, vertical: true)

                Button(action: onGenerateReport) {
                    Text("[ 领取宝箱 · 查看战报官 ]")
                        .gameFont(.captionHeavy, scale: scale)
                        .foregroundStyle(HonorReview.accentGreen)
                }
                .buttonStyle(.plain)
            }

            honorTreasureChestImage(width: 108 * scale, height: 108 * scale)
        }
        .padding(14 * scale)
        .honorCardBackdrop(scale: scale)
        .contentShape(Rectangle())
        .onTapGesture(perform: onGenerateReport)
    }
}

// MARK: - 今日宝箱已开启 · 主插画（晃动 → 打开）

private struct HonorDailyChestOpenBurstOverlay: View {
    let scale: CGFloat
    let startDate: Date?

    var body: some View {
        TimelineView(.animation) { timeline in
            GeometryReader { geo in
                let duration = 1.1
                let elapsed = startDate.map { timeline.date.timeIntervalSince($0) } ?? duration
                let phase = min(1, max(0, elapsed / duration))
                let cx = geo.size.width * 0.5
                let cy = geo.size.height * 0.58
                ZStack {
                    ForEach(0..<28, id: \.self) { idx in
                        let localPhase = min(1, max(0, phase - Double(idx % 6) * 0.03))
                        let angle = Double(idx) * (.pi * 2 / 28)
                        let distance = (18 + 120 * localPhase) * scale
                        Image(systemName: idx % 3 == 0 ? "sparkle" : "star.fill")
                            .font(.system(size: (idx % 2 == 0 ? 9 : 12) * scale, weight: .bold))
                            .foregroundStyle(
                                idx % 2 == 0
                                    ? Color(red: 1.0, green: 0.88, blue: 0.35)
                                    : Color(red: 1.0, green: 0.55, blue: 0.18)
                            )
                            .position(
                                x: cx + CGFloat(cos(angle)) * distance,
                                y: cy + CGFloat(sin(angle)) * distance - CGFloat(localPhase) * 28 * scale
                            )
                            .opacity(max(0, 1 - localPhase * 1.15))
                            .scaleEffect(0.6 + localPhase * 0.5)
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }
}

private struct HonorDailyChestOpenHeroView: View {
    let scale: CGFloat
    let width: CGFloat
    let height: CGFloat

    @State private var isOpened = false
    @State private var shakeAngle: Double = 0
    @State private var chestLift: CGFloat = 0
    @State private var openPopScale: CGFloat = 1
    @State private var burstStart: Date?
    @State private var didStartSequence = false

    private var closedChest: some View {
        Image(HonorReview.dailyChestClosedHeroAsset)
            .resizable()
            .renderingMode(.original)
            .interpolation(.high)
            .antialiased(true)
            .scaledToFit()
    }

    private var openedChest: some View {
        Image(HonorReview.dailyChestOpenedHeroAsset)
            .resizable()
            .renderingMode(.original)
            .interpolation(.high)
            .antialiased(true)
            .scaledToFit()
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            if let burstStart {
                HonorDailyChestOpenBurstOverlay(scale: scale, startDate: burstStart)
                    .frame(width: width * 1.35, height: height * 1.2)
            }

            Group {
                if isOpened {
                    openedChest
                } else {
                    closedChest
                }
            }
            .frame(width: width, height: height, alignment: .bottom)
            .rotationEffect(.degrees(shakeAngle), anchor: .bottom)
            .offset(y: chestLift)
            .scaleEffect(openPopScale)
            .shadow(
                color: Color(red: 0.55, green: 0.32, blue: 0.08).opacity(isOpened ? 0.28 : 0.22),
                radius: max(4, width * (isOpened ? 0.08 : 0.06)),
                y: max(2, width * 0.03)
            )
        }
        .frame(width: width, height: height)
        .onAppear { startOpenSequenceIfNeeded() }
    }

    private func startOpenSequenceIfNeeded() {
        guard !didStartSequence else { return }
        didStartSequence = true
        runShakePhase()
    }

    private func runShakePhase() {
        let shakePattern: [(angle: Double, lift: CGFloat, delay: Double)] = [
            (-7, -1.5, 0),
            (7, -2, 0.09),
            (-6, -1, 0.18),
            (6, -2.5, 0.27),
            (-5, -1, 0.36),
            (5, -2, 0.45),
            (-3, 0, 0.54),
            (3, -1, 0.63),
            (0, 0, 0.72),
        ]
        for step in shakePattern {
            DispatchQueue.main.asyncAfter(deadline: .now() + step.delay) {
                withAnimation(.easeInOut(duration: 0.085)) {
                    shakeAngle = step.angle
                    chestLift = step.lift * scale
                }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.82) {
            playOpenPhase()
        }
    }

    private func playOpenPhase() {
        burstStart = Date()
        withAnimation(.spring(response: 0.34, dampingFraction: 0.55)) {
            isOpened = true
            shakeAngle = 0
            chestLift = -6 * scale
            openPopScale = 1.10
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
            withAnimation(.spring(response: 0.42, dampingFraction: 0.72)) {
                chestLift = 0
                openPopScale = 1
            }
        }
    }
}

// MARK: - 今日宝箱已开启页（一比一还原 UI 稿：宝箱主插画 + 远征摘要 + 本次获得 + 奖励结算依据 + 明日宝箱状态/下一步建议 + 继续前进/返回荣耀页）

private struct HonorDailyChestReportPage: View {
    @Environment(\.applicationIntent) private var applicationIntent
    private var gameState: ActionGameViewState { applicationIntent.actionGameState }
    private var tasksStore: String { applicationIntent.productionFlowViewState.tasksStore }
    private var todayFocusSeconds: Int { applicationIntent.productionFlowViewState.todayFocusSeconds }
    private var chestOpenedToday: Bool { applicationIntent.productionFlowViewState.chestOpenedToday }
    @State private var reportViewStart = Date()
    @State private var didTrackReward = false

    let scale: CGFloat
    let topInset: CGFloat
    let onBack: () -> Void

    // MARK: 数据
    private var decodedTasks: [TaskItem] { honorDecodedTasks(from: tasksStore) }
    private var todayCompletedTasks: [TaskItem] {
        let start = Calendar.current.startOfDay(for: Date()).timeIntervalSince1970
        return decodedTasks
            .filter { $0.status == .completed && ($0.completedAtTimeInterval ?? 0) >= start }
            .sorted { ($0.completedAtTimeInterval ?? 0) > ($1.completedAtTimeInterval ?? 0) }
    }
    private var primaryCompletedTask: TaskItem? { todayCompletedTasks.first }
    private var todayCompletedCount: Int { max(1, todayCompletedTasks.count) }
    private var mainTaskTitle: String {
        let raw = primaryCompletedTask?.name.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return raw.isEmpty ? "写出 3 条提薪证据" : raw
    }
    private var primaryDomainTitle: String {
        guard let task = primaryCompletedTask else { return "财富自由" }
        let sourceTitle = task.sourceTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !sourceTitle.isEmpty { return sourceTitle }
        let goal = task.mainLineGoalTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !goal.isEmpty { return goal }
        return applicationIntent.expeditionDisplayName(for: task.source)
    }
    private var primaryFocusMinutes: Int {
        let secs = primaryCompletedTask?.actualSeconds ?? (primaryCompletedTask?.estimatedMinutes ?? 15) * 60
        return max(1, Int((Double(secs) / 60.0).rounded()))
    }
    private var todayFocusMinutesRounded: Int {
        Int((Double(todayFocusSeconds) / 60.0).rounded())
    }
    private var goldReward: Int { max(30, todayCompletedCount * 30) }
    private var xpReward: Int { max(15, primaryFocusMinutes) }
    private var cognitionShardReward: Int { max(1, todayCompletedCount) }
    private var nextSuggestion: (title: String, minutes: Int) {
        if let task = decodedTasks.first(where: { $0.status != .completed }) {
            let name = task.name.trimmingCharacters(in: .whitespacesAndNewlines)
            if !name.isEmpty {
                return (name, max(5, task.estimatedMinutes))
            }
        }
        return ("整理第 2 版提薪证据", 15)
    }
    private var victoryPopupLines: [String] {
        [
            "完成「财富自由｜最小产品验证」第1步",
            "目标进度 0/5 → 1/5",
            "财富自由 +1.2%"
        ]
    }
    private var shareSummaryText: String {
        "今日宝箱已开启：完成 \(todayCompletedCount) 次远征 · 累计专注 \(todayFocusMinutesRounded) 分钟。"
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 6 * scale) {
                topBar
                    .padding(.top, max(0, topInset - 8 * scale))
                titleBlock
                heroChest
                expeditionPillCard
                rewardCard
                settlementCard
                bottomMiniRow
                continueButton
                returnButton
            }
            .padding(.horizontal, HonorReview.dailyChestSideInsetScale * scale)
            .padding(.bottom, 8 * scale)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .onAppear {
            reportViewStart = Date()
            Task { _ = await applicationIntent.markHonorChestOpened() }
            NotificationCenter.default.post(name: .gameContainerHideCompanionOrb, object: true)
            TelemetryTracker.shared.track(
                "victory_report_viewed",
                properties: [
                    "report_id": "daily-" + todayDateKey(),
                    "action_id": primaryCompletedTask?.id ?? "unknown",
                    "report_type": "daily_chest_report",
                    "viewed_duration": 0,
                ]
            )
            if !didTrackReward {
                didTrackReward = true
                TelemetryTracker.shared.track(
                    "reward_claimed",
                    properties: [
                        "report_id": "daily-" + todayDateKey(),
                        "reward_type": "daily_chest",
                        "reward_amount": goldReward + xpReward + cognitionShardReward,
                    ]
                )
            }
        }
        .onDisappear {
            NotificationCenter.default.post(name: .gameContainerHideCompanionOrb, object: false)
            let viewedSeconds = max(0, Int(Date().timeIntervalSince(reportViewStart)))
            TelemetryTracker.shared.track(
                "victory_report_feedback_clicked",
                properties: [
                    "report_id": "daily-" + todayDateKey(),
                    "user_feedback": viewedSeconds >= 8 ? "很有成就感" : "有一点感觉",
                    "viewed_duration": viewedSeconds,
                ]
            )
        }
    }

    // MARK: - 顶部导航
    private var topBar: some View {
        HStack {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(Color(red: 0.32, green: 0.43, blue: 0.56))
                    .frame(width: 42 * scale, height: 42 * scale)
                    .background(
                        Circle()
                            .fill(.white.opacity(0.95))
                            .shadow(color: .black.opacity(0.14), radius: 6 * scale, y: 2 * scale)
                    )
            }
            .buttonStyle(.plain)

            Spacer(minLength: 0)

            ShareLink(item: shareSummaryText) {
                Image(systemName: "square.and.arrow.up")
                    .gameFont(.subtitle, scale: scale)
                    .foregroundStyle(Color(red: 0.18, green: 0.36, blue: 0.66))
                    .frame(width: 42 * scale, height: 42 * scale)
                    .background(
                        Circle()
                            .fill(.white)
                            .shadow(color: .black.opacity(0.14), radius: 6 * scale, y: 2 * scale)
                    )
            }
            .buttonStyle(.plain)
            .simultaneousGesture(
                TapGesture().onEnded {
                    TelemetryTracker.shared.track(
                        "share_clicked",
                        properties: [
                            "report_id": "daily-" + todayDateKey(),
                            "clicked_share": true,
                        ]
                    )
                }
            )
        }
    }

    private var titleBlock: some View {
        let titleFontSize = 22 * scale
        return VStack(spacing: 2 * scale) {
            HStack(spacing: 10 * scale) {
                Text("今日宝箱已开启")
                    .font(.system(size: titleFontSize, weight: .black))
                    .foregroundStyle(.white)
                    .shadow(color: Color(red: 0.05, green: 0.18, blue: 0.40).opacity(0.55), radius: 2, y: 1)
            }
            Text("这些战利品，来自你刚刚完成的真实行动")
                .gameFont(.hint, scale: scale)
                .foregroundStyle(.white.opacity(0.94))
                .shadow(color: .black.opacity(0.30), radius: 1, y: 1)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, -8 * scale)
    }

    // MARK: - 宝箱主插画（柔光底 + 6d1，入场晃动后切换 11f4）
    private var heroChest: some View {
        ZStack(alignment: .bottom) {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(red: 1.0, green: 0.95, blue: 0.72).opacity(0.45),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 6 * scale,
                        endRadius: 105 * scale
                    )
                )
                .frame(width: 220 * scale, height: 175 * scale)

            HonorDailyChestOpenHeroView(
                scale: scale,
                width: 198 * scale,
                height: 152 * scale
            )
            .offset(y: -18 * scale)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, -16 * scale)
        .padding(.bottom, -22 * scale)
    }

    // MARK: - 远征/任务摘要
    private var expeditionPillCard: some View {
        VStack(alignment: .leading, spacing: 6 * scale) {
            HStack(spacing: 8 * scale) {
                Image(systemName: "sparkles.rectangle.stack.fill")
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(Color(red: 0.22, green: 0.48, blue: 0.95))
                Text("今日小胜利")
                    .gameFont(.captionHeavy, scale: scale)
                    .foregroundStyle(Color(red: 0.22, green: 0.30, blue: 0.44))
            }
            ForEach(victoryPopupLines, id: \.self) { line in
                Text(line)
                    .gameFont(.hint, scale: scale)
                    .foregroundStyle(HonorReview.bodyText)
            }
        }
        .padding(.horizontal, 12 * scale)
        .padding(.vertical, 8 * scale)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                .fill(Color.white.opacity(0.97))
                .shadow(color: .black.opacity(0.08), radius: 6 * scale, y: 3 * scale)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                .stroke(Color.white.opacity(0.88), lineWidth: 1)
        )
    }

    private func pillRow(system: String, tint: Color, plainPrefix: String, highlight: String?, plainSuffix: String) -> some View {
        HStack(spacing: 10 * scale) {
            Image(systemName: system)
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(tint)
                .frame(width: 22 * scale, height: 22 * scale)
            Group {
                if let h = highlight {
                    Text(plainPrefix)
                        .gameFont(.body, scale: scale)
                        .foregroundStyle(HonorReview.bodyText)
                    + Text(h)
                        .gameFont(.rowTitle, scale: scale)
                        .foregroundStyle(Color(red: 0.86, green: 0.45, blue: 0.10))
                    + Text(plainSuffix)
                        .gameFont(.body, scale: scale)
                        .foregroundStyle(HonorReview.bodyText)
                } else {
                    Text(plainPrefix)
                        .gameFont(.body, scale: scale)
                        .foregroundStyle(HonorReview.mutedText)
                    + Text(plainSuffix)
                        .gameFont(.captionHeavy, scale: scale)
                        .foregroundStyle(HonorReview.bodyText)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.74)
            Spacer(minLength: 0)
        }
    }

    // MARK: - 本次获得（金币 3a2 / 经验值 b910 / 认知碎片 dcfc）
    private var rewardCard: some View {
        VStack(alignment: .leading, spacing: 8 * scale) {
            sectionHeader("本次获得")
            HStack(spacing: 0) {
                rewardColumn(asset: "3a2", title: "金币", value: "+\(goldReward)", suffix: "", valueColor: Color(red: 0.92, green: 0.50, blue: 0.10))
                Divider().opacity(0.22)
                rewardColumn(asset: "b910", title: "经验值", value: "+\(xpReward)", suffix: "XP", valueColor: Color(red: 0.30, green: 0.65, blue: 0.32))
                Divider().opacity(0.22)
                rewardColumn(asset: "dcfc", title: "认知碎片", value: "×\(cognitionShardReward)", suffix: "", valueColor: Color(red: 0.55, green: 0.32, blue: 0.86))
            }
            .frame(height: 88 * scale)
        }
        .padding(.horizontal, 10 * scale)
        .padding(.vertical, 10 * scale)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                .fill(Color.white.opacity(0.97))
                .shadow(color: .black.opacity(0.06), radius: 6 * scale, y: 3 * scale)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                .stroke(Color.white.opacity(0.9), lineWidth: 1)
        )
    }

    private func rewardColumn(asset: String, title: String, value: String, suffix: String, valueColor: Color) -> some View {
        VStack(spacing: 3 * scale) {
            Image(asset)
                .resizable()
                .renderingMode(.original)
                .scaledToFit()
                .frame(width: 40 * scale, height: 40 * scale)
            Text(title)
                .gameFont(.hint, scale: scale)
                .foregroundStyle(HonorReview.mutedText)
            HStack(alignment: .firstTextBaseline, spacing: 2 * scale) {
                Text(value)
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(valueColor)
                if !suffix.isEmpty {
                    Text(suffix)
                        .gameFont(.microHeavy, scale: scale)
                        .foregroundStyle(valueColor)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - 奖励结算依据
    private var settlementCard: some View {
        VStack(alignment: .leading, spacing: 8 * scale) {
            sectionHeader("奖励结算依据")
            settlementRow(
                leftSystem: "list.bullet.clipboard.fill",
                leftTint: Color(red: 0.86, green: 0.66, blue: 0.18),
                leftText: "主线任务完成",
                rightAsset: "dcfc",
                rightText: "认知碎片",
                rightValue: "×\(cognitionShardReward)",
                rightValueColor: Color(red: 0.55, green: 0.32, blue: 0.86)
            )
            settlementRow(
                leftSystem: "clock.fill",
                leftTint: Color(red: 0.36, green: 0.58, blue: 0.88),
                leftText: "专注 \(primaryFocusMinutes) 分钟",
                rightAsset: "b910",
                rightText: "经验值",
                rightValue: "+\(xpReward) XP",
                rightValueColor: Color(red: 0.30, green: 0.65, blue: 0.32)
            )
            settlementRow(
                leftSystem: "flag.fill",
                leftTint: Color(red: 0.30, green: 0.62, blue: 0.96),
                leftText: "完成 \(todayCompletedCount) 次今日远征",
                rightAsset: "3a2",
                rightText: "金币",
                rightValue: "+\(goldReward)",
                rightValueColor: Color(red: 0.92, green: 0.50, blue: 0.10)
            )
        }
        .padding(.horizontal, 10 * scale)
        .padding(.vertical, 10 * scale)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                .fill(Color.white.opacity(0.97))
                .shadow(color: .black.opacity(0.06), radius: 6 * scale, y: 3 * scale)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                .stroke(Color.white.opacity(0.9), lineWidth: 1)
        )
    }

    private func settlementRow(
        leftSystem: String,
        leftTint: Color,
        leftText: String,
        rightAsset: String,
        rightText: String,
        rightValue: String,
        rightValueColor: Color
    ) -> some View {
        HStack(spacing: 6 * scale) {
            Image(systemName: leftSystem)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(leftTint)
                .frame(width: 20 * scale, height: 20 * scale)
            Text(leftText)
                .gameFont(.hint, scale: scale)
                .foregroundStyle(HonorReview.bodyText)
                .lineLimit(1)
                .minimumScaleFactor(0.74)
            Spacer(minLength: 4 * scale)
            Image(systemName: "arrow.right")
                .gameFont(.microBold, scale: scale)
                .foregroundStyle(HonorReview.mutedText.opacity(0.65))
            Image(rightAsset)
                .resizable()
                .renderingMode(.original)
                .scaledToFit()
                .frame(width: 22 * scale, height: 22 * scale)
            Text(rightText)
                .gameFont(.hint, scale: scale)
                .foregroundStyle(HonorReview.bodyText)
            Text(rightValue)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(rightValueColor)
        }
    }

    // MARK: - 底部双卡（明日宝箱状态 + 下一步建议）
    private var bottomMiniRow: some View {
        HStack(alignment: .top, spacing: 8 * scale) {
            miniCard {
                VStack(alignment: .leading, spacing: 4 * scale) {
                    miniSectionTitle(system: "shippingbox.fill",
                                      tint: Color(red: 0.78, green: 0.55, blue: 0.18),
                                      text: "明日宝箱状态")
                    HStack(spacing: 4 * scale) {
                        Text("今日宝箱：")
                            .gameFont(.caption, scale: scale)
                            .foregroundStyle(HonorReview.mutedText)
                        Text(chestOpenedToday ? "已开启" : "未开启")
                            .gameFont(.chip, scale: scale)
                            .foregroundStyle(HonorReview.upliftGreen)
                    }
                    Text("明天完成 1 次远征后\n可再次开启")
                        .gameFont(.micro, scale: scale)
                        .foregroundStyle(HonorReview.mutedText)
                        .lineSpacing(1 * scale)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            miniCard {
                VStack(alignment: .leading, spacing: 4 * scale) {
                    miniSectionTitle(system: "star.fill",
                                      tint: Color(red: 0.92, green: 0.65, blue: 0.20),
                                      text: "下一步建议")
                    Text("继续推进【\(primaryDomainTitle)】")
                        .gameFont(.chip, scale: scale)
                        .foregroundStyle(Color(red: 0.20, green: 0.42, blue: 0.84))
                        .lineLimit(1)
                        .minimumScaleFactor(0.74)
                    Text(nextSuggestion.title)
                        .gameFont(.caption, scale: scale)
                        .foregroundStyle(HonorReview.bodyText)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    Text("（预计 \(nextSuggestion.minutes) 分钟）")
                        .gameFont(.micro, scale: scale)
                        .foregroundStyle(HonorReview.mutedText)
                    Image(systemName: "chevron.right")
                        .gameFont(.captionBold, scale: scale)
                        .foregroundStyle(HonorReview.mutedText.opacity(0.65))
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
        }
    }

    private func miniCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            content()
        }
        .padding(.horizontal, 9 * scale)
        .padding(.vertical, 8 * scale)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                .fill(Color.white.opacity(0.97))
                .shadow(color: .black.opacity(0.06), radius: 5 * scale, y: 2 * scale)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                .stroke(Color.white.opacity(0.9), lineWidth: 1)
        )
    }

    private func miniSectionTitle(system: String, tint: Color, text: String) -> some View {
        HStack(spacing: 4 * scale) {
            Image(systemName: system)
                .gameFont(.microHeavy, scale: scale)
                .foregroundStyle(tint)
            Text(text)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(Color(red: 0.24, green: 0.30, blue: 0.43))
        }
    }

    // MARK: - 主按钮：继续前进 / 返回荣耀页
    private var continueButton: some View {
        Button(action: onBack) {
            HStack(spacing: 8 * scale) {
                Image(systemName: "location.north.circle.fill")
                    .gameFont(.rowTitle, scale: scale)
                Text("继续前进")
                    .gameFont(.subtitle, scale: scale)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 11 * scale)
            .background(
                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.36, green: 0.62, blue: 0.98), Color(red: 0.20, green: 0.46, blue: 0.92)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .shadow(color: Color(red: 0.20, green: 0.42, blue: 0.86).opacity(0.45), radius: 8 * scale, y: 3 * scale)
            )
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            TapGesture().onEnded {
                TelemetryTracker.shared.track(
                    "next_action_generated",
                    properties: [
                        "report_id": "daily-" + todayDateKey(),
                        "clicked_next_action": true,
                    ]
                )
            }
        )
    }

    private var returnButton: some View {
        Button(action: onBack) {
            Text("返回荣耀页")
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(Color(red: 0.20, green: 0.32, blue: 0.55))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10 * scale)
                .background(
                    Capsule(style: .continuous)
                        .fill(.white)
                        .shadow(color: .black.opacity(0.10), radius: 6 * scale, y: 2 * scale)
                )
        }
        .buttonStyle(.plain)
    }

    private func todayDateKey() -> String {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "en_US_POSIX")
        fmt.dateFormat = "yyyy-MM-dd"
        return fmt.string(from: Date())
    }

    private func sectionHeader(_ text: String) -> some View {
        HStack(spacing: 5 * scale) {
            Image(systemName: "leaf.fill")
                .gameFont(.microHeavy, scale: scale)
                .foregroundStyle(HonorReview.accentGreen.opacity(0.78))
            Text(text)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(Color(red: 0.24, green: 0.30, blue: 0.43))
        }
    }
}

// MARK: - 底部提示条

private struct HonorFootHintStrip: View {
    let scale: CGFloat
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 10 * scale) {
                Image(systemName: "hand.point.up.left.fill")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(HonorReview.mutedText)
                Text("点击任意节点，查看当日复盘")
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(HonorReview.bodyText)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .gameFont(.bodyBold, scale: scale)
                    .foregroundStyle(HonorReview.mutedText)
            }
            .padding(.horizontal, 16 * scale)
            .padding(.vertical, 14 * scale)
            .honorCardBackdrop(scale: scale)
        }
        .buttonStyle(.plain)
    }
}

#if DEBUG
#Preview("Honor 今日复盘") {
    struct Wrap: View {
        @State private var tab = MainTab.honor
        @State private var route: HonorReviewPageContent.Route = .home
        var body: some View {
            GamePageContainer(
                fullBackgroundName: MainTab.honor.fullScreenBackgroundAssetName,
                selectedTab: $tab
            ) {
                HonorReviewPageContent(route: $route)
            }
        }
    }
    return Wrap()
        .environmentObject(GameState())
}
#endif
