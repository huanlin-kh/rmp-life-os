import SwiftUI

struct ActionMainlineTaskPage: View {
    enum RowState: Equatable { case completed, active, pending, locked }

    struct Milestone: Identifiable, Equatable {
        let id: String
        let number: Int
        let title: String
        let state: RowState
    }

    struct ActionStep: Identifiable, Equatable {
        let id: String
        let number: Int
        let title: String
        let minutes: Int
        let completionStandard: String?
        let state: RowState
    }

    struct Model: Equatable {
        let targetTitle: String
        let targetSubtitle: String
        let deadlineText: String
        let overallProgress: Double
        let currentStageNumber: Int
        let stageCount: Int
        let currentStageTitle: String
        let currentStageSubtitle: String
        let milestones: [Milestone]
        let actions: [ActionStep]
        let currentActionNumber: Int
        let rewardCoins: Int
        let rewardXP: Int
        let rewardChestProgress: Int
    }

    let model: Model
    let onBack: () -> Void
    let onOpenIslandMap: () -> Void
    let onStartCurrentAction: () -> Void

    @State private var showHelp = false

    private let ink = Color(red: 0.16, green: 0.12, blue: 0.08)
    private let blue = Color(red: 0.10, green: 0.57, blue: 0.90)
    private let green = Color(red: 0.14, green: 0.65, blue: 0.43)
    private let warmCard = Color(red: 1.0, green: 0.99, blue: 0.96).opacity(0.96)
    private let beachBackdrop = Color(red: 0.92, green: 0.85, blue: 0.69)

    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width / 430, 1.0)
            ZStack {
                beachBackdrop.ignoresSafeArea()

                Image("458")
                    .interpolation(.high)
                    .resizable()
                    .scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                    .ignoresSafeArea()

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 10 * s) {
                        topBar(scale: s, safeTop: geo.safeAreaInsets.top)
                        targetCard(scale: s)
                        phaseOverviewCard(scale: s)
                        currentStageCard(scale: s)
                        actionCard(scale: s)
                        bottomActions(scale: s)
                    }
                    .padding(.horizontal, 18 * s)
                    .padding(.bottom, max(28 * s, geo.safeAreaInsets.bottom + 12 * s))
                }
                .ignoresSafeArea(edges: .top)
            }
        }
        .alert("人生主线说明", isPresented: $showHelp) {
            Button("我知道了", role: .cancel) {}
        } message: {
            Text("主线目标会被拆成阶段里程碑与可执行动作。完成当前动作后才会解锁后续步骤。")
        }
    }

    private func topBar(scale s: CGFloat, safeTop: CGFloat) -> some View {
        ZStack {
            VStack(spacing: 3 * s) {
                HStack(spacing: 7 * s) {
                    Text("人生主线")
                    Image(systemName: "anchor").foregroundStyle(Color(red: 0.20, green: 0.52, blue: 0.70))
                }
                .font(.system(size: 25 * s, weight: .black, design: .rounded))
                Text("你的每一步，都在靠近目标岛屿")
                    .font(.system(size: 12 * s, weight: .medium)).foregroundStyle(ink.opacity(0.55))
            }
            HStack {
                roundButton(systemName: "chevron.left", scale: s, action: onBack).accessibilityLabel("返回")
                Spacer()
                Button(action: onOpenIslandMap) {
                    HStack(spacing: 5 * s) { Image(systemName: "book.closed"); Text("蓝图总览") }
                        .font(.system(size: 12 * s, weight: .bold)).foregroundStyle(ink)
                        .padding(.horizontal, 11 * s).frame(height: 39 * s)
                        .background(Capsule().fill(Color.white.opacity(0.88)))
                }.buttonStyle(.plain)
            }
        }
        .padding(.top, safeTop + 8 * s)
    }

    private func targetCard(scale s: CGFloat) -> some View {
        HStack(spacing: 12 * s) {
            Image("ac79")
                .interpolation(.high)
                .resizable()
                .scaledToFit()
                .padding(5 * s)
                .frame(width: 88 * s, height: 82 * s)
                .background(Circle().fill(Color(red: 0.88, green: 0.98, blue: 0.93).opacity(0.72)))

            VStack(alignment: .leading, spacing: 7 * s) {
                Text(model.targetTitle)
                    .font(.system(size: 18 * s, weight: .black))
                    .foregroundStyle(ink)
                    .lineLimit(2)
                Text("目标：\(model.targetSubtitle)")
                    .font(.system(size: 11 * s, weight: .medium))
                    .foregroundStyle(ink.opacity(0.58))
                    .lineLimit(1)
                Label(model.deadlineText, systemImage: "calendar")
                    .font(.system(size: 12 * s, weight: .medium))
                    .foregroundStyle(ink.opacity(0.64))
            }
            Spacer(minLength: 0)
            ZStack {
                Circle().stroke(Color.black.opacity(0.08), lineWidth: 6 * s)
                Circle().trim(from: 0, to: min(1, max(0, model.overallProgress)))
                    .stroke(blue, style: StrokeStyle(lineWidth: 6 * s, lineCap: .round)).rotationEffect(.degrees(-90))
                VStack(spacing: 1) {
                    Text("\(Int((model.overallProgress * 100).rounded()))%")
                        .font(.system(size: 19 * s, weight: .black)).foregroundStyle(Color.blue)
                    Text("整体进度").font(.system(size: 9 * s, weight: .bold)).foregroundStyle(Color.blue)
                }
            }.frame(width: 68 * s, height: 68 * s)
        }
        .padding(14 * s)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardBackground(radius: 20 * s))
    }

    private func phaseOverviewCard(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 13 * s) {
            HStack {
                sectionTitle("阶段总览", scale: s)
                Spacer()
                Text("共 \(max(model.stageCount, 1)) 个阶段 ⌄").font(.system(size: 11 * s)).foregroundStyle(ink.opacity(0.65))
            }
            ZStack(alignment: .top) {
                if model.stageCount > 1 {
                    HStack(spacing: 0) {
                        ForEach(0..<(model.stageCount - 1), id: \.self) { _ in
                            Rectangle()
                                .fill(Color.gray.opacity(0.28))
                                .frame(height: 1)
                                .overlay(Rectangle().stroke(style: StrokeStyle(lineWidth: 1, dash: [3 * s, 4 * s])).foregroundStyle(Color.gray.opacity(0.30)))
                        }
                    }
                    .padding(.horizontal, 38 * s)
                    .padding(.top, 14 * s)
                }
                HStack(spacing: 0) {
                    ForEach(0..<max(model.stageCount, 1), id: \.self) { index in
                        let number = index + 1
                        VStack(spacing: 5 * s) {
                        ZStack {
                            Circle().fill(number < model.currentStageNumber ? green : (number == model.currentStageNumber ? blue : Color.gray.opacity(0.25)))
                            if number < model.currentStageNumber {
                                Image(systemName: "checkmark").foregroundStyle(.white).font(.system(size: 11 * s, weight: .black))
                            } else {
                                Text("\(number)").font(.system(size: 11 * s, weight: .black)).foregroundStyle(number == model.currentStageNumber ? .white : ink.opacity(0.5))
                            }
                        }.frame(width: 27 * s, height: 27 * s)
                        Text(model.milestones.indices.contains(index) ? model.milestones[index].title : (number == model.currentStageNumber ? model.currentStageTitle : "阶段 \(number)"))
                            .font(.system(size: 9 * s, weight: number == model.currentStageNumber ? .black : .medium)).lineLimit(1)
                        Text(number < model.currentStageNumber ? "已完成" : (number == model.currentStageNumber ? "进行中" : "未开始"))
                            .font(.system(size: 9 * s)).foregroundStyle(number < model.currentStageNumber ? green : ink.opacity(0.5))
                        }
                        .padding(.vertical, 6 * s)
                        .frame(maxWidth: .infinity)
                        .background(number == model.currentStageNumber ? RoundedRectangle(cornerRadius: 12 * s).fill(blue.opacity(0.07)) : nil)
                    }
                }
            }
        }
        .padding(14 * s)
        .background(cardBackground(radius: 16 * s))
    }

    private func currentStageCard(scale s: CGFloat) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 10 * s) {
                VStack(alignment: .leading, spacing: 4 * s) {
                    sectionTitle("当前阶段：\(model.currentStageTitle)", scale: s, size: 18)
                    Text(model.currentStageSubtitle)
                        .font(.system(size: 11 * s, weight: .medium))
                        .foregroundStyle(ink.opacity(0.58))
                        .lineLimit(2)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 7 * s) {
                    Text("阶段进度  \(Int((model.overallProgress * 100).rounded()))%  ⌄")
                        .font(.system(size: 11 * s, weight: .bold)).foregroundStyle(ink.opacity(0.65))
                    ProgressView(value: min(1, max(0, model.overallProgress)))
                        .tint(blue)
                        .frame(width: 118 * s)
                }
            }
            .padding(14 * s)

            milestoneSection(scale: s)
                .padding(.horizontal, 11 * s)
                .padding(.bottom, 11 * s)
        }
        .background(cardBackground(radius: 20 * s))
    }

    private func actionCard(scale s: CGFloat) -> some View {
        actionSection(scale: s)
            .padding(.horizontal, 11 * s)
            .padding(.vertical, 8 * s)
            .background(cardBackground(radius: 20 * s))
    }

    private func bottomActions(scale s: CGFloat) -> some View {
        HStack(spacing: 10 * s) {
            Button(action: onStartCurrentAction) {
                HStack(spacing: 10 * s) {
                    Image(systemName: "calendar.badge.plus")
                    VStack(alignment: .leading, spacing: 1) {
                        Text("加入今日计划").font(.system(size: 16 * s, weight: .black))
                        Text("计划今天推进此任务").font(.system(size: 10 * s))
                    }
                }
                .foregroundStyle(.white).frame(maxWidth: .infinity).frame(height: 61 * s)
                .background(Capsule().fill(LinearGradient(colors: [Color(red: 0.26, green: 0.64, blue: 1), Color(red: 0.05, green: 0.38, blue: 0.93)], startPoint: .top, endPoint: .bottom)))
            }.buttonStyle(.plain)
            Button { showHelp = true } label: {
                HStack(spacing: 6 * s) { Image(systemName: "star"); Text("设为重点") }
                    .font(.system(size: 14 * s, weight: .bold)).foregroundStyle(ink.opacity(0.65))
                    .frame(width: 105 * s, height: 61 * s).background(Capsule().fill(Color.white.opacity(0.92)))
            }.buttonStyle(.plain)
        }
    }

    private func milestoneSection(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                sectionTitle("里程碑任务", scale: s, size: 14)
                Spacer()
                Text("完成 \(model.milestones.filter { $0.state == .completed }.count) / \(model.milestones.count)")
                    .font(.system(size: 11 * s, weight: .medium)).foregroundStyle(ink.opacity(0.55))
            }
            .padding(.horizontal, 10 * s)
            .padding(.vertical, 11 * s)
            Divider().opacity(0.45)
            if model.milestones.isEmpty {
                emptyRow("尚未生成里程碑", scale: s)
            } else {
                ForEach(Array(model.milestones.enumerated()), id: \.element.id) { index, row in
                    timelineRow(number: row.number, title: row.title, state: row.state, isLast: index == model.milestones.count - 1, scale: s)
                }
            }
        }
        .background(RoundedRectangle(cornerRadius: 13 * s).fill(Color.white.opacity(0.82)))
        .shadow(color: .black.opacity(0.06), radius: 5 * s, y: 2 * s)
    }

    private func actionSection(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                sectionTitle("执行动作", scale: s, size: 14)
                Spacer()
                Text("完成 \(model.actions.filter { $0.state == .completed }.count) / \(model.actions.count)")
                    .font(.system(size: 11 * s, weight: .medium)).foregroundStyle(ink.opacity(0.55))
            }
            .padding(.horizontal, 10 * s)
            .padding(.vertical, 11 * s)
            Divider().opacity(0.45)
            if model.actions.isEmpty {
                emptyRow("尚未生成执行动作", scale: s)
            } else {
                ForEach(Array(model.actions.enumerated()), id: \.element.id) { index, row in
                    actionRow(row, isLast: index == model.actions.count - 1, scale: s)
                }
            }
        }
    }

    private func timelineRow(number: Int, title: String, state: RowState, isLast: Bool, scale s: CGFloat) -> some View {
        HStack(spacing: 8 * s) {
            timelineMarker(number: number, state: state, isLast: isLast, scale: s)
            Text(title)
                .font(.system(size: 14 * s, weight: state == .active ? .black : .semibold))
                .foregroundStyle(state == .locked ? ink.opacity(0.45) : ink)
                .lineLimit(2)
            Spacer()
            stateLabel(state, scale: s)
        }
        .padding(.trailing, 10 * s)
        .frame(minHeight: 47 * s)
        .background(state == .active ? blue.opacity(0.08) : Color.clear)
        .overlay(state == .active ? RoundedRectangle(cornerRadius: 9 * s).stroke(blue.opacity(0.55), lineWidth: 1) : nil)
    }

    private func actionRow(_ row: ActionStep, isLast: Bool, scale s: CGFloat) -> some View {
        HStack(alignment: .top, spacing: 8 * s) {
            timelineMarker(number: row.number, state: row.state, isLast: isLast, scale: s)
            VStack(alignment: .leading, spacing: 3 * s) {
                Text("\(row.number). \(row.title)")
                    .font(.system(size: 14 * s, weight: row.state == .active ? .black : .semibold))
                    .foregroundStyle(row.state == .active ? Color(red: 0.06, green: 0.28, blue: 0.55) : ink)
                Text("预计时间：\(row.minutes) 分钟")
                    .font(.system(size: 11 * s, weight: .medium))
                    .foregroundStyle(ink.opacity(0.55))
                if let standard = row.completionStandard, !standard.isEmpty, row.state == .active {
                    Text("完成标准：\(standard)")
                        .font(.system(size: 10 * s, weight: .medium))
                        .foregroundStyle(ink.opacity(0.58))
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 4 * s)
            if row.state == .active {
                Button(action: onStartCurrentAction) {
                    Text("开始执行 ▶")
                        .font(.system(size: 12 * s, weight: .black))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10 * s)
                        .frame(height: 34 * s)
                        .background(RoundedRectangle(cornerRadius: 6 * s).fill(blue))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.trailing, 10 * s)
        .padding(.vertical, 5 * s)
        .frame(minHeight: row.state == .active ? 78 * s : 49 * s)
        .background(row.state == .active ? blue.opacity(0.08) : Color.clear)
        .overlay(row.state == .active ? RoundedRectangle(cornerRadius: 9 * s).stroke(blue.opacity(0.55), lineWidth: 1) : nil)
    }

    private func timelineMarker(number: Int, state: RowState, isLast: Bool, scale s: CGFloat) -> some View {
        VStack(spacing: 0) {
            ZStack {
                Circle().fill(markerColor(state)).frame(width: 25 * s, height: 25 * s)
                if state == .completed {
                    Image(systemName: "checkmark").font(.system(size: 12 * s, weight: .black)).foregroundStyle(.white)
                } else if state == .locked {
                    Image(systemName: "lock.fill").font(.system(size: 10 * s, weight: .bold)).foregroundStyle(.white)
                } else {
                    Text("\(number)").font(.system(size: 12 * s, weight: .black)).foregroundStyle(state == .pending ? ink : .white)
                }
            }
            if !isLast { Rectangle().fill(Color.gray.opacity(0.28)).frame(width: 1, height: 23 * s) }
        }
        .frame(width: 39 * s, alignment: .top)
    }

    @ViewBuilder
    private func stateLabel(_ state: RowState, scale s: CGFloat) -> some View {
        switch state {
        case .completed: Text("已完成").foregroundStyle(green)
        case .active: Text("进行中").foregroundStyle(blue).padding(6 * s).background(Capsule().fill(blue.opacity(0.10)))
        case .pending: Text("0%").foregroundStyle(ink.opacity(0.55))
        case .locked: Image(systemName: "lock.fill").foregroundStyle(Color.gray.opacity(0.45))
        }
    }

    private func emptyRow(_ text: String, scale s: CGFloat) -> some View {
        Text(text).font(.system(size: 13 * s, weight: .semibold)).foregroundStyle(ink.opacity(0.5)).frame(maxWidth: .infinity).padding(18 * s)
    }

    private func markerColor(_ state: RowState) -> Color {
        switch state {
        case .completed: green
        case .active: blue
        case .pending: Color.gray.opacity(0.18)
        case .locked: Color.gray.opacity(0.42)
        }
    }

    private func cardBackground(radius: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(warmCard)
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Color.white.opacity(0.75), lineWidth: 1))
            .shadow(color: Color.black.opacity(0.12), radius: 8, y: 4)
    }

    private func sectionTitle(_ title: String, scale s: CGFloat, size: CGFloat = 15) -> some View {
        HStack(spacing: 7 * s) {
            Capsule()
                .fill(blue)
                .frame(width: 4 * s, height: 18 * s)
            Text(title)
                .font(.system(size: size * s, weight: .black))
                .foregroundStyle(ink)
        }
    }

    private func roundButton(systemName: String, scale s: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 20 * s, weight: .black))
                .foregroundStyle(ink)
                .frame(width: 43 * s, height: 43 * s)
                .background(Circle().fill(Color.white.opacity(0.94)))
        }
        .buttonStyle(.plain)
    }
}
