import SwiftUI

struct DeepFocusFlowView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var viewModel: DeepFocusFlowViewModel
    let onClose: () -> Void

    @MainActor
    init(taskTitle: String, duration: DeepFocusDuration, onClose: @escaping () -> Void) {
        _viewModel = StateObject(wrappedValue: DeepFocusFlowViewModel(taskTitle: taskTitle, duration: duration))
        self.onClose = onClose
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
                case .confirmation: confirmationPage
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
    }

    private var launchPage: some View {
        VStack(spacing: 26) {
            Text("\(viewModel.launchCountdown)")
                .font(.system(size: 96, weight: .black, design: .rounded))
                .foregroundStyle(.yellow)
                .contentTransition(.numericText())
            Text("深渊模式即将开启")
                .font(.largeTitle.bold())
            taskCard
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
        DeepFocusAppSelectionView(onSaved: viewModel.selectionSaved)
            .clipShape(RoundedRectangle(cornerRadius: 24))
    }

    private var confirmationPage: some View {
        VStack(spacing: 24) {
            Text("深渊模式即将开启")
                .font(.largeTitle.bold())
            taskCard
            errorText
            Button("确认进入深渊") { viewModel.confirmAndStart() }
                .deepFocusPrimaryButton()
            Button("返回", action: onClose)
                .foregroundStyle(.white.opacity(0.7))
        }
        .foregroundStyle(.white)
    }

    private var focusingPage: some View {
        VStack(spacing: 30) {
            Text("🔥 深渊模式进行中")
                .font(.title.bold())
            Text(viewModel.formattedRemaining)
                .font(.system(size: 72, weight: .black, design: .monospaced))
                .foregroundStyle(.yellow)
            VStack(spacing: 8) {
                Text("当前任务")
                    .foregroundStyle(.white.opacity(0.62))
                Text(viewModel.taskTitle)
                    .font(.title2.bold())
                    .multilineTextAlignment(.center)
            }
            Text("系统仅限制你选择的 App；RMP 无法也不会锁死整部手机。")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.55))
                .multilineTextAlignment(.center)
        }
        .foregroundStyle(.white)
    }

    private var settlementPage: some View {
        VStack(spacing: 22) {
            Image(systemName: "flag.checkered.circle.fill")
                .font(.system(size: 72))
                .foregroundStyle(.yellow)
            Text("恭喜完成深渊挑战！")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
            VStack(spacing: 12) {
                Text("行动晶石 +30")
                Text("世界推进 +1")
                Text("经验值 +50")
            }
            .font(.title2.bold())
            Text("行动战报")
                .font(.headline)
                .padding(.top, 8)
            Text(viewModel.actionReport)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.76))
            if let message = viewModel.safeErrorMessage {
                Text(message).font(.footnote).foregroundStyle(.orange)
            }
            Button("收下奖励", action: onClose)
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
            Text("\(viewModel.duration.rawValue)分钟")
                .font(.title3.bold())
        }
        .foregroundStyle(Color(red: 0.08, green: 0.18, blue: 0.22))
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(.white.opacity(0.94), in: RoundedRectangle(cornerRadius: 24))
    }

    @ViewBuilder
    private var errorText: some View {
        if let message = viewModel.safeErrorMessage {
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
