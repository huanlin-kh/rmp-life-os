import SwiftUI
import UIKit

struct ProblemSolverActionHomePage: View {
    @Binding var state: ProblemSolverActionHomeState
    let onSubmit: (ProblemSolverSubmission) -> Void
    let onStartVoice: () -> Void

    @FocusState private var inputFocused: Bool
    @State private var keyboardHeight: CGFloat = 0

    private let referenceWidth: CGFloat = 426.5
    private let referenceHeight: CGFloat = 922
    private let quickPrompts = [
        ("atom", "我心里很乱"),
        ("scale.3d", "难做选择"),
        ("lock", "卡住了"),
        ("flag.checkered", "就是开始不了"),
    ]

    var body: some View {
        GeometryReader { proxy in
            let scale = proxy.size.width / referenceWidth
            let cardWidth = 370 * scale
            let cardHeight = 228 * scale
            let normalCardY = 661 * scale
            let keyboardCardY = proxy.size.height - keyboardHeight - cardHeight / 2 - 14 * scale
            let cardY = keyboardHeight > 0 ? min(normalCardY, keyboardCardY) : normalCardY

            ZStack(alignment: .top) {
                Image("b6be")
                    .resizable()
                    .scaledToFill()
                    .frame(width: proxy.size.width, height: max(proxy.size.height, referenceHeight * scale))
                    .clipped()
                    .ignoresSafeArea()
                    .allowsHitTesting(false)

                keyboardDismissBackground

                heroCopy(scale: scale)
                    .position(x: proxy.size.width / 2, y: 442 * scale)

                inputCard(scale: scale, width: cardWidth, height: cardHeight)
                    .position(x: proxy.size.width / 2, y: cardY)
                    .animation(.easeOut(duration: 0.22), value: keyboardHeight)

                privacyBadge(scale: scale)
                    .position(x: proxy.size.width / 2, y: min(cardY + cardHeight / 2 + 35 * scale, proxy.size.height - 26 * scale))
                    .animation(.easeOut(duration: 0.22), value: keyboardHeight)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .ignoresSafeArea(.keyboard)
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { note in
            guard let frame = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
            keyboardHeight = max(0, UIScreen.main.bounds.height - frame.minY)
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            keyboardHeight = 0
        }
    }

    private var keyboardDismissBackground: some View {
        Color.clear
            .contentShape(Rectangle())
            .onTapGesture {
                inputFocused = false
            }
    }

    private func heroCopy(scale: CGFloat) -> some View {
        VStack(spacing: 10 * scale) {
            HStack(spacing: 9 * scale) {
                sparkle(scale: scale)
                Text("把这件事交给我")
                    .font(.system(size: 22 * scale, weight: .black, design: .rounded))
                    .foregroundStyle(Color(red: 0.03, green: 0.08, blue: 0.25))
                sparkle(scale: scale)
            }
            Text("说出你的困扰，我们一起找到解决办法~")
                .font(.system(size: 13 * scale, weight: .medium))
                .foregroundStyle(Color(red: 0.10, green: 0.17, blue: 0.32))
        }
        .shadow(color: .white.opacity(0.82), radius: 5 * scale)
    }

    private func sparkle(scale: CGFloat) -> some View {
        Text("✦")
            .font(.system(size: 15 * scale, weight: .bold))
            .foregroundStyle(Color(red: 0.91, green: 0.75, blue: 0.13))
    }

    private func inputCard(scale: CGFloat, width: CGFloat, height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            composerTextField(scale: scale)

            Spacer(minLength: 12 * scale)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6 * scale) {
                    ForEach(quickPrompts, id: \.1) { prompt in
                        quickPromptButton(symbol: prompt.0, text: prompt.1, scale: scale)
                    }
                }
                .padding(.horizontal, 17 * scale)
            }

            HStack {
                Button {
                    onStartVoice()
                } label: {
                    Image(systemName: "mic")
                        .font(.system(size: 25 * scale, weight: .medium))
                        .foregroundStyle(Color(red: 0.04, green: 0.43, blue: 0.88))
                        .frame(width: 50 * scale, height: 50 * scale)
                        .background(Circle().fill(Color.white.opacity(0.96)))
                        .shadow(color: Color.blue.opacity(0.16), radius: 7 * scale, y: 4 * scale)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("开始语音倾诉")

                Spacer()

                Button(action: submit) {
                    Image(systemName: "paperplane.fill")
                        .font(.system(size: 21 * scale, weight: .semibold))
                        .foregroundStyle(.white)
                        .rotationEffect(.degrees(-7))
                        .frame(width: 50 * scale, height: 50 * scale)
                        .background {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            Color(red: 0.39, green: 0.65, blue: 1.0),
                                            Color(red: 0.02, green: 0.31, blue: 0.91),
                                        ],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                        }
                        .shadow(color: Color.blue.opacity(0.32), radius: 8 * scale, y: 4 * scale)
                }
                .buttonStyle(.plain)
                .disabled(
                    state.isSubmitting ||
                    state.draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                )
                .opacity(state.isSubmitting ? 0.55 : 1)
                .accessibilityLabel("发送问题")
            }
            .padding(.horizontal, 23 * scale)
            .padding(.top, 17 * scale)
            .padding(.bottom, 15 * scale)
        }
        .frame(width: width, height: height)
        .background {
            RoundedRectangle(cornerRadius: 35 * scale, style: .continuous)
                .fill(Color(red: 0.96, green: 0.98, blue: 1.0).opacity(0.985))
                .overlay {
                    RoundedRectangle(cornerRadius: 35 * scale, style: .continuous)
                        .stroke(Color.white.opacity(0.96), lineWidth: 7 * scale)
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 35 * scale, style: .continuous)
                        .stroke(Color(red: 0.63, green: 0.90, blue: 1.0).opacity(0.70), lineWidth: 12 * scale)
                        .blur(radius: 4 * scale)
                }
                .shadow(color: Color(red: 0.08, green: 0.56, blue: 0.94).opacity(0.22), radius: 15 * scale, y: 5 * scale)
        }
    }

    private func composerTextField(scale: CGFloat) -> some View {
        let promptColor = Color(red: 0.32, green: 0.40, blue: 0.48)
        return TextField(
            "",
            text: $state.draft,
            prompt: Text("不用整理语言，想到什么就说什么……")
                .foregroundStyle(promptColor),
            axis: .vertical
        )
        .focused($inputFocused)
        .font(.system(size: 14 * scale, weight: .medium))
        .foregroundStyle(Color(red: 0.08, green: 0.17, blue: 0.32))
        .lineLimit(1...4)
        .submitLabel(.send)
        .onSubmit(submit)
        .padding(.horizontal, 20 * scale)
        .padding(.top, 20 * scale)
    }

    private func quickPromptButton(symbol: String, text: String, scale: CGFloat) -> some View {
        Button {
            state.selectQuickPrompt(text)
            inputFocused = true
        } label: {
            HStack(spacing: 5 * scale) {
                Image(systemName: symbol)
                    .font(.system(size: 13 * scale, weight: .medium))
                    .foregroundStyle(Color(red: 0.05, green: 0.43, blue: 0.88))
                Text(text)
                    .font(.system(size: 10.5 * scale, weight: .medium))
                    .foregroundStyle(Color(red: 0.08, green: 0.22, blue: 0.40))
                    .lineLimit(1)
            }
            .padding(.horizontal, 7 * scale)
            .frame(height: 29 * scale)
            .background(Color(red: 0.93, green: 0.97, blue: 1.0).opacity(0.94), in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private func privacyBadge(scale: CGFloat) -> some View {
        HStack(spacing: 8 * scale) {
            Image(systemName: "checkmark.shield")
                .font(.system(size: 15 * scale, weight: .semibold))
            Text("安全保密 · 仅你可见")
                .font(.system(size: 12 * scale, weight: .medium))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 13 * scale)
        .frame(height: 30 * scale)
        .background(Color(red: 0.02, green: 0.55, blue: 0.83).opacity(0.68), in: Capsule())
        .shadow(color: .white.opacity(0.48), radius: 5 * scale)
    }

    private func submit() {
        guard let submission = state.beginSubmission() else { return }
        inputFocused = false
        onSubmit(submission)
    }
}

/// Owns the small surface subtree that must redraw immediately when the
/// observable selection changes. Keeping this boundary outside the large
/// type-erased action-page tree prevents a persisted tap from waiting until
/// the next app launch before its matching page is mounted.
struct ActionHomeSurfaceHost<RouteContent: View>: View {
    @ObservedObject var surfaceStore: ActionHomeSurfaceStore
    @Binding var problemSolverState: ProblemSolverActionHomeState

    let scale: CGFloat
    let onSubmit: (ProblemSolverSubmission) -> Void
    let onStartVoice: () -> Void
    let onSelect: (ActionHomeSurface) -> Void
    let onSurfaceVisible: (ActionHomeSurface) -> Void
    @ViewBuilder let routeContent: () -> RouteContent

    var body: some View {
        ZStack(alignment: .top) {
            switch surfaceStore.surface {
            case .actionRoute:
                routeContent()
                    .zIndex(1)

            case .problemSolver:
                ProblemSolverActionHomePage(
                    state: $problemSolverState,
                    onSubmit: onSubmit,
                    onStartVoice: onStartVoice
                )
                .zIndex(1)

            case .problemArchive:
                ProblemArchiveWorkspacePage {
                    onSelect(.problemSolver)
                }
                .zIndex(1)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color.clear)
        .overlay(alignment: .top) {
            if surfaceStore.surface != .problemArchive {
                ZStack(alignment: .topTrailing) {
                    ActionHomeSurfaceSwitcher(
                        surface: surfaceStore.surface,
                        scale: scale,
                        onSelect: onSelect
                    )
                    .frame(maxWidth: .infinity, alignment: .leading)

                    if surfaceStore.surface == .problemSolver {
                        Button {
                            onSelect(.problemArchive)
                        } label: {
                            HStack(spacing: 4 * scale) {
                                Image(systemName: "doc.text.magnifyingglass")
                                    .font(.system(size: 12 * scale, weight: .semibold))
                                Text("问题档案")
                                    .font(.system(size: 13 * scale, weight: .bold))
                            }
                            .foregroundStyle(Color.white.opacity(0.96))
                            .frame(width: 88 * scale, height: 34 * scale)
                            .background(Color.white.opacity(0.16), in: Capsule())
                            .overlay {
                                Capsule()
                                    .stroke(Color.white.opacity(0.42), lineWidth: 0.8 * scale)
                            }
                        }
                        .buttonStyle(.plain)
                        .padding(.trailing, 10 * scale)
                        .padding(.top, 10 * scale)
                        .accessibilityLabel("打开问题档案")
                    }
                }
                .padding(.top, 54 * scale)
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
                .allowsHitTesting(true)
            }
        }
        .onAppear { onSurfaceVisible(surfaceStore.surface) }
        .onChange(of: surfaceStore.surface) { _, surface in
            onSurfaceVisible(surface)
        }
    }
}

struct ActionHomeSurfaceSwitcher: View {
    let surface: ActionHomeSurface
    let scale: CGFloat
    let onSelect: (ActionHomeSurface) -> Void

    var body: some View {
        HStack(spacing: 0) {
            tabButton(title: "问题解决AI", target: .problemSolver)
            Rectangle()
                .fill(Color.white.opacity(0.28))
                .frame(width: 1, height: 17 * scale)
                .padding(.horizontal, 16 * scale)
            tabButton(title: "行动路径", target: .actionRoute)
            Spacer(minLength: 8 * scale)
        }
        .padding(.horizontal, 27 * scale)
        .frame(maxWidth: .infinity, minHeight: 54 * scale, alignment: .leading)
        .contentShape(Rectangle())
    }

    private func tabButton(title: String, target: ActionHomeSurface) -> some View {
        let isSelected = surface == target

        return Button {
            onSelect(target)
        } label: {
            VStack(spacing: 7 * scale) {
                HStack(spacing: 2 * scale) {
                    Text(title)
                        .font(.system(size: 17 * scale, weight: isSelected ? .bold : .semibold))
                    if isSelected {
                        Text("✨")
                            .font(.system(size: 11 * scale))
                            .offset(y: -7 * scale)
                    }
                }
                .foregroundStyle(Color.white.opacity(isSelected ? 1 : 0.65))

                Capsule()
                    .fill(Color(red: 0.05, green: 0.34, blue: 0.94))
                    .frame(width: isSelected ? 34 * scale : 0, height: 2.5 * scale)
                    .shadow(color: .white.opacity(0.9), radius: 4 * scale)
            }
            .frame(minWidth: 118 * scale, minHeight: 54 * scale)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .highPriorityGesture(
            TapGesture().onEnded {
                onSelect(target)
            }
        )
        .accessibilityIdentifier("action-home-tab-\(target.rawValue)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    @Previewable @State var state = ProblemSolverActionHomeState()
    ZStack(alignment: .top) {
        ProblemSolverActionHomePage(state: $state, onSubmit: { _ in }, onStartVoice: {})
        ActionHomeSurfaceSwitcher(
            surface: .problemSolver,
            scale: UIScreen.main.bounds.width / 426.5,
            onSelect: { _ in }
        )
            .padding(.top, 54)
    }
}
