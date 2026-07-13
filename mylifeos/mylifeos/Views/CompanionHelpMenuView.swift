//
//  CompanionHelpMenuView.swift
//  mylifeos
//
//  点击右下角宠物弹出的「我可以帮你」菜单（设计稿 473pt 基准一比一）。
//

import SwiftUI
import UIKit

enum CompanionHelpAction: String, CaseIterable, Identifiable {
    case worry
    case goal
    case todaySession
    case taskTooHard
    case reviewAdjust
    case freeChat

    var id: String { rawValue }

    var title: String {
        switch self {
        case .worry: return "1. 我现在很烦"
        case .goal: return "2. 我有目标想做"
        case .todaySession: return "3. 开始今天一局"
        case .taskTooHard: return "4. 任务太难了"
        case .reviewAdjust: return "5. 复盘调整"
        case .freeChat: return "随便聊聊"
        }
    }

    var subtitle: String? {
        switch self {
        case .worry: return "倾诉烦恼 -> 识别需求 -> 立案 -> 生成 SOP"
        case .goal: return "输入目标 -> AI 拆解 -> 生成阶段计划/今日任务"
        case .todaySession: return "选领地/烦恼/达标内容 → 开始专注"
        case .taskTooHard: return "把当前任务拆小 -> 降低启动阻力 -> 生成第一步"
        case .reviewAdjust: return "今天没做好 -> 找不适合点 -> 更新 SOP v2"
        case .freeChat: return nil
        }
    }

    var rowFill: Color {
        switch self {
        case .worry: return Color(red: 0.93, green: 0.90, blue: 0.99)
        case .goal: return Color(red: 0.89, green: 0.97, blue: 0.91)
        case .todaySession: return Color(red: 1.0, green: 0.94, blue: 0.88)
        case .taskTooHard: return Color(red: 0.90, green: 0.95, blue: 1.0)
        case .reviewAdjust: return Color(red: 1.0, green: 0.91, blue: 0.95)
        case .freeChat: return .clear
        }
    }

    var iconAsset: String? {
        switch self {
        case .worry: return "a7c08"
        case .goal: return "1fdf3"
        case .todaySession: return "7a314"
        case .taskTooHard: return "50d1"
        case .reviewAdjust: return "4027"
        case .freeChat: return nil
        }
    }

    var fallbackSFSymbol: String {
        switch self {
        case .worry: return "cloud.rain.fill"
        case .goal: return "scope"
        case .todaySession: return "play.circle.fill"
        case .taskTooHard: return "puzzlepiece.extension.fill"
        case .reviewAdjust: return "checklist"
        case .freeChat: return "bubble.left.and.bubble.right.fill"
        }
    }

    var fallbackTint: Color {
        switch self {
        case .worry: return Color(red: 0.58, green: 0.42, blue: 0.92)
        case .goal: return Color(red: 0.24, green: 0.72, blue: 0.42)
        case .todaySession: return Color(red: 0.98, green: 0.58, blue: 0.18)
        case .taskTooHard: return Color(red: 0.28, green: 0.56, blue: 0.96)
        case .reviewAdjust: return Color(red: 0.94, green: 0.42, blue: 0.62)
        case .freeChat: return Color(red: 0.98, green: 0.58, blue: 0.18)
        }
    }

    var isMenuRow: Bool { self != .freeChat }
}

private enum CHM {
    static let refW: CGFloat = 473
    static func s(_ width: CGFloat) -> CGFloat { max(width / refW, 0.82) }

    static let petAsset = "bc69"
    static let petFallbackAsset = "bc69d2"
    static let ink = Color(red: 0.12, green: 0.14, blue: 0.18)
    static let inkSoft = Color(red: 0.45, green: 0.48, blue: 0.54)
    static let footerFill = Color(red: 1.0, green: 0.97, blue: 0.88)
    static let speechFill = Color(red: 1.0, green: 0.98, blue: 0.92)
    static let chatOrange = Color(red: 1.0, green: 0.58, blue: 0.22)

    static func haptic() {
        let g = UIImpactFeedbackGenerator(style: .medium)
        g.prepare()
        g.impactOccurred(intensity: 0.92)
    }
}

private struct CHMPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .opacity(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.78), value: configuration.isPressed)
    }
}

/// 右下角宠物待机提示气泡
struct CompanionPetHintBubble: View {
    let scale: CGFloat

    var body: some View {
        Text("点我找我呀~")
            .gameFont(.hint, scale: scale)
            .foregroundStyle(Color(red: 0.20, green: 0.26, blue: 0.34))
            .padding(.horizontal, 10 * scale)
            .padding(.vertical, 7 * scale)
            .background(
                ZStack(alignment: .bottomTrailing) {
                    RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                        .fill(Color.white.opacity(0.95))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                                .stroke(Color.white.opacity(0.9), lineWidth: 1)
                        )
                        .shadow(color: .black.opacity(0.12), radius: 6 * scale, y: 2 * scale)
                    CompanionBubbleTail()
                        .fill(Color.white.opacity(0.95))
                        .frame(width: 14 * scale, height: 10 * scale)
                        .offset(x: 6 * scale, y: 6 * scale)
                }
            )
            .padding(.trailing, 4 * scale)
    }
}

struct CompanionHelpMenuOverlay: View {
    @Binding var isPresented: Bool
    let onSelect: (CompanionHelpAction) -> Void

    var body: some View {
        let w = UIScreen.main.bounds.width
        let s = CHM.s(w)

        ZStack {
            Color.black.opacity(0.28)
                .background(.ultraThinMaterial.opacity(0.35))
                .ignoresSafeArea()
                .onTapGesture { dismiss() }

            VStack(spacing: 0) {
                petHeader(scale: s, cardWidth: min(w - 34 * s, 404 * s))
                    .padding(.bottom, -34 * s)
                    .zIndex(1)

                cardBody(scale: s, cardWidth: min(w - 34 * s, 404 * s))
            }
            .padding(.horizontal, 17 * s)
            .scaleEffect(isPresented ? 1 : 0.94)
            .opacity(isPresented ? 1 : 0)
            .animation(.spring(response: 0.34, dampingFraction: 0.84), value: isPresented)
        }
        .transition(.opacity)
    }

    private func dismiss() {
        CHM.haptic()
        withAnimation(.spring(response: 0.28, dampingFraction: 0.88)) {
            isPresented = false
        }
    }

    @ViewBuilder
    private func petHeader(scale s: CGFloat, cardWidth: CGFloat) -> some View {
        ZStack(alignment: .bottom) {
            HStack(alignment: .bottom, spacing: 0) {
                speechBubble(scale: s)
                    .offset(x: 8 * s, y: -8 * s)

                Spacer(minLength: 0)

                Group {
                    if let pet = UIImage(named: CHM.petAsset) {
                        Image(uiImage: pet)
                            .renderingMode(.original)
                            .resizable()
                            .scaledToFit()
                    } else if let fallback = UIImage(named: CHM.petFallbackAsset) {
                        Image(uiImage: fallback)
                            .renderingMode(.original)
                            .resizable()
                            .scaledToFit()
                    } else {
                        Image("111")
                            .resizable()
                            .scaledToFit()
                    }
                }
                .frame(width: 118 * s, height: 118 * s)
                .shadow(color: .black.opacity(0.16), radius: 10 * s, y: 4 * s)
                .offset(x: -18 * s, y: 10 * s)
            }
            .frame(width: cardWidth)
        }
    }

    private func speechBubble(scale s: CGFloat) -> some View {
        Text("嗨，我在呢～\n你现在想让我帮你做什么？")
            .gameFont(.hint, scale: s)
            .foregroundStyle(Color(red: 0.22, green: 0.28, blue: 0.36))
            .multilineTextAlignment(.leading)
            .lineSpacing(2 * s)
            .padding(.horizontal, 12 * s)
            .padding(.vertical, 10 * s)
            .background(
                RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                    .fill(CHM.speechFill)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                            .stroke(Color.white.opacity(0.85), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.08), radius: 8 * s, y: 3 * s)
            )
            .frame(maxWidth: 168 * s, alignment: .leading)
    }

    private func cardBody(scale s: CGFloat, cardWidth: CGFloat) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 6 * s) {
                Image(systemName: "sparkle")
                    .font(.system(size: 13 * s, weight: .bold))
                    .foregroundStyle(Color(red: 1.0, green: 0.78, blue: 0.18))
                Text("我可以帮你")
                    .gameFont(.section, scale: s)
                    .foregroundStyle(CHM.ink)
                Image(systemName: "sparkle")
                    .font(.system(size: 13 * s, weight: .bold))
                    .foregroundStyle(Color(red: 1.0, green: 0.78, blue: 0.18))
                Spacer(minLength: 0)
                Button(action: dismiss) {
                    Image(systemName: "xmark")
                        .font(.system(size: 12 * s, weight: .bold))
                        .foregroundStyle(Color(red: 0.55, green: 0.58, blue: 0.62))
                        .frame(width: 28 * s, height: 28 * s)
                        .background(
                            Circle()
                                .fill(Color(red: 0.94, green: 0.95, blue: 0.97))
                        )
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 18 * s)
            .padding(.top, 42 * s)
            .padding(.bottom, 12 * s)

            VStack(spacing: 10 * s) {
                ForEach(CompanionHelpAction.allCases.filter(\.isMenuRow)) { action in
                    menuRow(action, scale: s)
                }
            }
            .padding(.horizontal, 14 * s)

            footerBar(scale: s)
                .padding(.top, 12 * s)
        }
        .frame(width: cardWidth)
        .background(
            RoundedRectangle(cornerRadius: 28 * s, style: .continuous)
                .fill(Color.white)
                .shadow(color: .black.opacity(0.14), radius: 22 * s, y: 10 * s)
        )
    }

    private func menuRow(_ action: CompanionHelpAction, scale s: CGFloat) -> some View {
        Button {
            CHM.haptic()
            isPresented = false
            onSelect(action)
        } label: {
            HStack(spacing: 12 * s) {
                rowIcon(action, scale: s)
                VStack(alignment: .leading, spacing: 3 * s) {
                    Text(action.title)
                        .gameFont(.bodyBold, scale: s)
                        .foregroundStyle(CHM.ink)
                    if let subtitle = action.subtitle {
                        Text(subtitle)
                            .gameFont(.caption, scale: s)
                            .foregroundStyle(CHM.inkSoft)
                            .lineLimit(2)
                            .minimumScaleFactor(0.88)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 12 * s, weight: .bold))
                    .foregroundStyle(Color(red: 0.72, green: 0.75, blue: 0.78))
            }
            .padding(.horizontal, 12 * s)
            .padding(.vertical, 11 * s)
            .background(
                RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                    .fill(action.rowFill)
                    .shadow(color: .black.opacity(0.04), radius: 5 * s, y: 2 * s)
            )
        }
        .buttonStyle(CHMPressStyle())
    }

    @ViewBuilder
    private func rowIcon(_ action: CompanionHelpAction, scale s: CGFloat) -> some View {
        if let asset = action.iconAsset, UIImage(named: asset) != nil {
            Image(asset)
                .resizable()
                .scaledToFit()
                .frame(width: 42 * s, height: 42 * s)
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                    .fill(Color.white.opacity(0.72))
                Image(systemName: action.fallbackSFSymbol)
                    .font(.system(size: 20 * s, weight: .semibold))
                    .foregroundStyle(action.fallbackTint)
            }
            .frame(width: 42 * s, height: 42 * s)
        }
    }

    private func footerBar(scale s: CGFloat) -> some View {
        HStack(alignment: .center, spacing: 10 * s) {
            HStack(alignment: .top, spacing: 6 * s) {
                Image(systemName: "lightbulb.fill")
                    .font(.system(size: 15 * s, weight: .semibold))
                    .foregroundStyle(Color(red: 1.0, green: 0.78, blue: 0.18))
                    .padding(.top, 1 * s)
                Text("不知道选哪个？告诉我你的情况，我帮你判断~")
                    .gameFont(.caption, scale: s)
                    .foregroundStyle(Color(red: 0.34, green: 0.38, blue: 0.44))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                CHM.haptic()
                isPresented = false
                onSelect(.freeChat)
            } label: {
                HStack(spacing: 5 * s) {
                    Image(systemName: "bubble.left.and.bubble.right.fill")
                        .font(.system(size: 13 * s, weight: .semibold))
                    Text("随便聊聊")
                        .gameFont(.chipBold, scale: s)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 14 * s)
                .padding(.vertical, 9 * s)
                .background(
                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 1.0, green: 0.64, blue: 0.28),
                                    CHM.chatOrange
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .shadow(color: CHM.chatOrange.opacity(0.35), radius: 8 * s, y: 3 * s)
                )
            }
            .buttonStyle(CHMPressStyle())
        }
        .padding(.horizontal, 14 * s)
        .padding(.vertical, 12 * s)
        .background(
            UnevenRoundedRectangle(
                cornerRadii: .init(
                    bottomLeading: 28 * s,
                    bottomTrailing: 28 * s
                ),
                style: .continuous
            )
            .fill(CHM.footerFill)
        )
    }
}

/// 宠物 orb：UIKit 统一处理拖拽 + 单击 / 双击，避免 SwiftUI `DragGesture` / `.offset` 与 hit-test 错位。
struct CompanionOrbTapGestureBridge: UIViewRepresentable {
    var onSingleTap: () -> Void
    var onDoubleTap: () -> Void
    var onDragChanged: (CGSize) -> Void = { _ in }
    var onDragEnded: (CGSize) -> Void = { _ in }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> CompanionOrbGestureHostView {
        let v = CompanionOrbGestureHostView()
        v.backgroundColor = .clear
        v.isUserInteractionEnabled = true
        v.isMultipleTouchEnabled = false

        let panG = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.didPan(_:)))
        panG.minimumNumberOfTouches = 1
        panG.maximumNumberOfTouches = 1
        panG.cancelsTouchesInView = true

        let doubleG = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.didDouble))
        doubleG.numberOfTapsRequired = 2
        let singleG = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.didSingle))
        singleG.numberOfTapsRequired = 1
        singleG.require(toFail: doubleG)
        singleG.require(toFail: panG)
        doubleG.require(toFail: panG)

        panG.delegate = context.coordinator
        v.addGestureRecognizer(panG)
        v.addGestureRecognizer(doubleG)
        v.addGestureRecognizer(singleG)
        context.coordinator.panRecognizer = panG
        return v
    }

    func updateUIView(_ uiView: CompanionOrbGestureHostView, context: Context) {
        context.coordinator.onSingle = onSingleTap
        context.coordinator.onDouble = onDoubleTap
        context.coordinator.onDragChanged = onDragChanged
        context.coordinator.onDragEnded = onDragEnded
        uiView.isUserInteractionEnabled = true
    }

    /// 勿占满 overlay 提案的全屏尺寸，只跟随宠物 VStack 的实际大小。
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: CompanionOrbGestureHostView, context: Context) -> CGSize? {
        guard let width = proposal.width, let height = proposal.height, width > 0, height > 0 else {
            return nil
        }
        return CGSize(width: width, height: height)
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var onSingle: () -> Void = {}
        var onDouble: () -> Void = {}
        var onDragChanged: (CGSize) -> Void = { _ in }
        var onDragEnded: (CGSize) -> Void = { _ in }
        weak var panRecognizer: UIPanGestureRecognizer?

        @objc func didSingle() { onSingle() }
        @objc func didDouble() { onDouble() }

        @objc func didPan(_ recognizer: UIPanGestureRecognizer) {
            let t = recognizer.translation(in: recognizer.view)
            let delta = CGSize(width: t.x, height: t.y)
            switch recognizer.state {
            case .changed:
                onDragChanged(delta)
            case .ended, .cancelled:
                onDragEnded(delta)
                recognizer.setTranslation(.zero, in: recognizer.view)
            default:
                break
            }
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
        ) -> Bool {
            false
        }
    }
}

/// 确保 UIKit 手势层铺满 SwiftUI 分配的交互区域。
final class CompanionOrbGestureHostView: UIView {
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        bounds.contains(point)
    }
}

private struct CompanionBubbleTail: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.midY),
            control: CGPoint(x: rect.midX, y: rect.minY - rect.height * 0.2)
        )
        p.addQuadCurve(
            to: CGPoint(x: rect.minX, y: rect.maxY),
            control: CGPoint(x: rect.maxX * 0.75, y: rect.maxY)
        )
        p.closeSubpath()
        return p
    }
}
