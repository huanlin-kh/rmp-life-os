import SwiftUI

enum PlanningMockFlowPalette {
    static let deepBlue = Color(red: 0.01, green: 0.10, blue: 0.27)
    static let ocean = Color(red: 0.03, green: 0.34, blue: 0.64)
    static let cyan = Color(red: 0.28, green: 0.86, blue: 1.0)
    static let gold = Color(red: 1.0, green: 0.82, blue: 0.26)
}

struct PlanningMockPageShell<Content: View>: View {
    let eyebrow: String
    let title: String
    let subtitle: String
    @ViewBuilder let content: Content

    var body: some View {
        GeometryReader { proxy in
            let scale = min(proxy.size.width / 393, proxy.size.height / 852)
            ZStack {
                LinearGradient(
                    colors: [PlanningMockFlowPalette.ocean, PlanningMockFlowPalette.deepBlue],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18 * scale) {
                        VStack(alignment: .leading, spacing: 7 * scale) {
                            Text(eyebrow.uppercased())
                                .font(.system(size: 11 * scale, weight: .black))
                                .tracking(1.4 * scale)
                                .foregroundStyle(PlanningMockFlowPalette.cyan)
                            Text(title)
                                .font(.system(size: 29 * scale, weight: .black))
                                .foregroundStyle(.white)
                            Text(subtitle)
                                .font(.system(size: 14 * scale, weight: .medium))
                                .foregroundStyle(.white.opacity(0.76))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        content
                    }
                    .padding(.horizontal, 18 * scale)
                    .padding(.top, max(proxy.safeAreaInsets.top, 24 * scale) + 18 * scale)
                    .padding(.bottom, max(proxy.safeAreaInsets.bottom, 18 * scale) + 20 * scale)
                }
            }
        }
    }
}

struct PlanningMockCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color.white.opacity(0.12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                    )
            )
    }
}

struct PlanningMockPrimaryButton: View {
    let title: String
    let systemImage: String
    let enabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text(title)
                Spacer()
                Image(systemName: systemImage)
            }
            .font(.system(size: 16, weight: .black))
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(
                LinearGradient(
                    colors: enabled
                        ? [PlanningMockFlowPalette.cyan, Color.blue]
                        : [Color.gray.opacity(0.55), Color.gray.opacity(0.4)],
                    startPoint: .leading,
                    endPoint: .trailing
                ),
                in: RoundedRectangle(cornerRadius: 17, style: .continuous)
            )
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }
}

struct PlanningMockStatusOverlay: View {
    let status: PlanningMockFlowStatus
    let error: PlanningMockFlowError?
    let onRetry: () -> Void

    var body: some View {
        if status == .failed || status == .stale || status == .empty {
            VStack(spacing: 12) {
                Image(systemName: status == .stale ? "clock.arrow.circlepath" : "exclamationmark.triangle.fill")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(PlanningMockFlowPalette.gold)
                Text(error?.message ?? "暂时没有可显示的内容")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                if error?.retryable == true || status == .stale {
                    Button("重试", action: onRetry)
                        .font(.system(size: 14, weight: .black))
                        .foregroundStyle(PlanningMockFlowPalette.deepBlue)
                        .padding(.horizontal, 22)
                        .frame(height: 42)
                        .background(.white, in: Capsule())
                }
            }
            .padding(22)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22))
            .padding(24)
        }
    }
}
