import SwiftUI

struct DeepFocusFlowView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var viewModel: DeepFocusFlowViewModel
    let onCrystalDelta: (Int) -> Void
    let onSessionSettled: (Bool) -> Void
    /// 深渊屏蔽启动成功后，交给行动「沙滩专注页」承接计时 UI。
    let onFocusStarted: () -> Void
    let onClose: () -> Void
    @State private var didApplyCrystalDelta = false
    @State private var didEmitSessionSettled = false
    @State private var didEmitFocusStarted = false

    @MainActor
    init(
        taskTitle: String,
        durationMinutes: Int,
        crystalMode: FocusCrystalMode = .abyss,
        crystalStake: Int? = nil,
        onCrystalDelta: @escaping (Int) -> Void = { _ in },
        onSessionSettled: @escaping (Bool) -> Void = { _ in },
        onFocusStarted: @escaping () -> Void = {},
        onClose: @escaping () -> Void
    ) {
        _viewModel = StateObject(
            wrappedValue: DeepFocusFlowViewModel(
                taskTitle: taskTitle,
                durationMinutes: durationMinutes,
                crystalMode: crystalMode,
                crystalStakeOverride: crystalStake
            )
        )
        self.onCrystalDelta = onCrystalDelta
        self.onSessionSettled = onSessionSettled
        self.onFocusStarted = onFocusStarted
        self.onClose = onClose
    }

    @MainActor
    init(
        taskTitle: String,
        duration: DeepFocusDuration,
        crystalMode: FocusCrystalMode = .abyss,
        crystalStake: Int? = nil,
        onCrystalDelta: @escaping (Int) -> Void = { _ in },
        onSessionSettled: @escaping (Bool) -> Void = { _ in },
        onFocusStarted: @escaping () -> Void = {},
        onClose: @escaping () -> Void
    ) {
        self.init(
            taskTitle: taskTitle,
            durationMinutes: duration.rawValue,
            crystalMode: crystalMode,
            crystalStake: crystalStake,
            onCrystalDelta: onCrystalDelta,
            onSessionSettled: onSessionSettled,
            onFocusStarted: onFocusStarted,
            onClose: onClose
        )
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.01, green: 0.10, blue: 0.17), Color(red: 0.02, green: 0.27, blue: 0.35)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            Group {
                switch viewModel.phase {
                case .launchCountdown: launchPage
                case .authorization: authorizationPage
                case .appSelection: selectionPage
                case .focusing: focusingPage
                case .settlement: settlementPage
                }
            }
            .padding(24)
        }
        .interactiveDismissDisabled()
        .statusBarHidden(true)
        .task { viewModel.startLaunchCountdown() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { viewModel.recordInterruption() }
            if phase == .active { viewModel.reconcile() }
        }
        .onChange(of: viewModel.phase) { _, phase in
            if phase == .focusing, !didEmitFocusStarted {
                didEmitFocusStarted = true
                onFocusStarted()
            }
            guard phase == .settlement else { return }
            if !didApplyCrystalDelta, let delta = viewModel.crystalSettlement?.crystalDelta {
                onCrystalDelta(delta)
                didApplyCrystalDelta = true
            }
            if !didEmitSessionSettled {
                let completed = viewModel.crystalSettlement?.completed
                    ?? (viewModel.session?.completed == true)
                onSessionSettled(completed)
                didEmitSessionSettled = true
            }
        }
    }

    private var launchPage: some View {
        GeometryReader { proxy in
            // 相对原先略上移一点点，不贴顶。
            let topGap = proxy.size.height * 0.16
            let boxHeight = proxy.size.height * 0.64
            let countdownSize = min(96, max(64, boxHeight * 0.28))

            VStack(spacing: 0) {
                Color.clear.frame(height: topGap)
                VStack(spacing: min(28, boxHeight * 0.08)) {
                    Text("深渊模式即将开启")
                        .font(.title.bold())
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.75)
                        .lineLimit(2)
                    Text("\(viewModel.launchCountdown)")
                        .font(.system(size: countdownSize, weight: .black, design: .rounded))
                        .foregroundStyle(.yellow)
                        .contentTransition(.numericText())
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                    taskCard
                }
                .frame(maxWidth: .infinity, maxHeight: boxHeight, alignment: .center)
                .clipped()
                Spacer(minLength: 0)
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .top)
        }
        .foregroundStyle(.white)
    }

    private var authorizationPage: some View {
        VStack(spacing: 22) {
            Image(systemName: "shield.lefthalf.filled")
                .font(.system(size: 64))
                .foregroundStyle(.yellow)
            Text("需要屏幕使用时间授权")
                .font(.title.bold())
            Text("为了保护你的专注时间，\nRMP需要你的授权，\n帮助你屏蔽干扰应用。")
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.82))
            errorText
            Button("继续授权") {
                Task { await viewModel.requestScreenTimeAuthorization() }
            }
            .deepFocusPrimaryButton()
            Button("暂不授权，返回普通模式", action: onClose)
                .foregroundStyle(.white.opacity(0.7))
        }
        .foregroundStyle(.white)
    }

    private var selectionPage: some View {
        VStack(spacing: 16) {
            errorText
            DeepFocusAppSelectionView(onSaved: viewModel.selectionSaved)
                .clipShape(RoundedRectangle(cornerRadius: 24))
            Button("返回", action: onClose)
                .foregroundStyle(.white.opacity(0.7))
        }
        .foregroundStyle(.white)
    }

    private var focusingPage: some View {
        VStack(spacing: 30) {
            ProgressView()
                .tint(.yellow)
                .scaleEffect(1.4)
            Text("正在进入专注…")
                .font(.title.bold())
            Text(viewModel.taskTitle)
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.82))
        }
        .foregroundStyle(.white)
    }

    private var settlementPage: some View {
        let settlement = viewModel.crystalSettlement
            ?? FocusCrystalRewardRules.settle(
                mode: viewModel.crystalMode,
                minutes: viewModel.durationMinutes,
                completed: viewModel.session?.completed == true,
                abyssStakeOverride: viewModel.crystalMode == .abyss ? viewModel.crystalStakeOverride : nil
            )
        let completed = settlement.completed
        return VStack(spacing: 22) {
            Image(systemName: completed ? "flag.checkered.circle.fill" : "xmark.octagon.fill")
                .font(.system(size: 72))
                .foregroundStyle(.yellow)
            Text(completed ? "恭喜完成深渊挑战！" : "深渊挑战未完成")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
            VStack(spacing: 12) {
                Text(crystalDeltaLabel(settlement.crystalDelta))
                if completed {
                    Text("世界推进 +1")
                    Text("经验值 +50")
                } else if settlement.mode == .abyss {
                    Text("已按契约扣除押注晶石")
                }
            }
            .font(.title2.bold())
            Text("行动战报")
                .font(.headline)
                .padding(.top, 8)
            Text(viewModel.actionReport.isEmpty ? settlementSummary(settlement) : viewModel.actionReport)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.76))
            if let message = viewModel.errorMessage {
                Text(message).font(.footnote).foregroundStyle(.orange)
            }
            Button(completed ? "收下奖励" : "离开深渊", action: onClose)
                .deepFocusPrimaryButton()
        }
        .foregroundStyle(.white)
    }

    private var taskCard: some View {
        VStack(spacing: 14) {
            Text("本局任务")
                .foregroundStyle(.secondary)
            Text(viewModel.taskTitle)
                .font(.title2.bold())
                .multilineTextAlignment(.center)
            Divider()
            Text("预计时间")
                .foregroundStyle(.secondary)
            Text("\(viewModel.durationMinutes)分钟")
                .font(.title3.bold())
        }
        .foregroundStyle(Color(red: 0.08, green: 0.18, blue: 0.22))
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(.white.opacity(0.94), in: RoundedRectangle(cornerRadius: 24))
    }

    private func crystalDeltaLabel(_ delta: Int) -> String {
        if delta > 0 { return "行动晶石 +\(delta)" }
        if delta < 0 { return "行动晶石 \(delta)" }
        return "行动晶石 +0"
    }

    private func settlementSummary(_ settlement: FocusCrystalSettlement) -> String {
        "\(settlement.minutes) 分钟 · \(settlement.mode == .abyss ? "深渊契约" : "普通模式") · \(crystalDeltaLabel(settlement.crystalDelta))"
    }

    @ViewBuilder
    private var errorText: some View {
        if let message = viewModel.errorMessage {
            Text(message)
                .font(.footnote)
                .foregroundStyle(.orange)
                .multilineTextAlignment(.center)
        }
    }
}

private extension View {
    func deepFocusPrimaryButton() -> some View {
        self
            .font(.headline.bold())
            .foregroundStyle(Color(red: 0.05, green: 0.18, blue: 0.22))
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(.yellow, in: Capsule())
    }
}
