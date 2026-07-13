import SwiftUI

struct StarterGuideGrowthPathConfirmationView: View {
    let goal: String
    let completionPeriod: String
    let summaryPath: SummaryGrowthPath
    let isStartingPositioning: Bool
    let onStartPositioning: () -> Void

    private let islandBuildingClearance: CGFloat = 78

    private let pathSymbols = [
        "scope",
        "puzzlepiece.extension.fill",
        "gearshape.fill",
        "flask.fill",
        "paperplane.fill",
    ]

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            let s = min(width / 393, height / 852)
            let topInset = max(proxy.safeAreaInsets.top, 47 * s)
            let bottomInset = max(proxy.safeAreaInsets.bottom, 12 * s)

            ZStack {
                growthPathBackground(width: width, height: height)

                VStack(alignment: .leading, spacing: 9 * s) {
                    titleSection(scale: s)

                    Color.clear
                        .frame(height: islandBuildingClearance * s)

                    goalCard(scale: s)
                    growthPathCard(scale: s)
                    nextStepCard(scale: s)
                    startPositioningButton(scale: s)

                    HStack(spacing: 6 * s) {
                        Image(systemName: "hourglass")
                        Text("预计回答 2～5 个问题")
                    }
                    .font(.system(size: 11 * s, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.76))
                    .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 17 * s)
                .padding(.top, topInset + 15 * s)
                .padding(.bottom, bottomInset + 3 * s)
                .frame(width: width, height: height, alignment: .top)
            }
            .frame(width: width, height: height)
        }
        .ignoresSafeArea()
    }

    private func growthPathBackground(width: CGFloat, height: CGFloat) -> some View {
        Image("5aa")
            .resizable()
            .scaledToFill()
            .frame(width: width, height: height)
            .clipped()
            .ignoresSafeArea()
    }

    private func titleSection(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 5 * s) {
            HStack(alignment: .top, spacing: 6 * s) {
                HStack(spacing: 6 * s) {
                    Text("AI 已理解你的目标")
                        .font(.system(size: 24 * s, weight: .black))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                    Text("✦")
                        .font(.system(size: 14 * s, weight: .black))
                        .foregroundStyle(Color(red: 1.0, green: 0.91, blue: 0.37))
                }

                Spacer(minLength: 4 * s)

                Text("第 3 步 / 共 4 步")
                    .font(.system(size: 11 * s, weight: .black))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 9 * s)
                    .frame(height: 30 * s)
                    .background(
                        Capsule(style: .continuous)
                            .fill(Color.white.opacity(0.16))
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.22), lineWidth: 1)
                            )
                    )
            }

            Text("终点已经确定，\n接下来让我们找到真正的起点。")
                .font(.system(size: 13 * s, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.82))
                .lineSpacing(2 * s)
        }
        .padding(.horizontal, 7 * s)
    }

    private func goalCard(scale s: CGFloat) -> some View {
        HStack(spacing: 8 * s) {
            VStack(alignment: .leading, spacing: 7 * s) {
                cardTitle(symbol: "scope", title: "你的目标", scale: s)

                Text(goal)
                    .font(.system(size: 18 * s, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.72)

                HStack(spacing: 5 * s) {
                    Image(systemName: "calendar")
                    Text("预计完成时间：")
                    Text(completionPeriod)
                        .foregroundStyle(Color(red: 0.26, green: 0.86, blue: 1.0))
                }
                .font(.system(size: 11 * s, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.74))
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Image("3f30")
                .resizable()
                .scaledToFit()
                .frame(width: 68 * s, height: 68 * s)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 15 * s)
        .padding(.vertical, 11 * s)
        .frame(height: 105 * s)
        .background(glassCardBackground(cornerRadius: 17 * s))
    }

    private func growthPathCard(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 8 * s) {
            cardTitle(symbol: "point.3.connected.trianglepath.dotted", title: "AI 理解的成长路径", scale: s)

            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(summaryPath.summaryPath.enumerated()), id: \.element.id) { index, node in
                    growthPathNode(
                        title: node.title,
                        description: node.description,
                        symbol: pathSymbols[index % pathSymbols.count],
                        isLast: index == summaryPath.summaryPath.count - 1,
                        scale: s
                    )
                }
            }
            .padding(.leading, 7 * s)
        }
        .padding(.horizontal, 15 * s)
        .padding(.vertical, 11 * s)
        .background(glassCardBackground(cornerRadius: 17 * s))
    }

    private func growthPathNode(
        title: String,
        description: String,
        symbol: String,
        isLast: Bool,
        scale s: CGFloat
    ) -> some View {
        HStack(spacing: 12 * s) {
            ZStack {
                Circle()
                    .fill(Color(red: 0.04, green: 0.30, blue: 0.55).opacity(0.92))
                    .overlay(Circle().strokeBorder(Color(red: 0.56, green: 0.94, blue: 1.0).opacity(0.72), lineWidth: 1 * s))
                    .shadow(color: Color(red: 0.16, green: 0.77, blue: 1.0).opacity(0.72), radius: 5 * s)

                Image(systemName: symbol)
                    .font(.system(size: 15 * s, weight: .black))
                    .foregroundStyle(Color(red: 0.75, green: 0.97, blue: 1.0))
            }
            .frame(width: 36 * s, height: 36 * s)
            .overlay(alignment: .bottom) {
                if !isLast {
                    Rectangle()
                        .fill(Color(red: 0.45, green: 0.89, blue: 1.0).opacity(0.86))
                        .frame(width: 1.2 * s, height: 8 * s)
                        .offset(y: 8 * s)
                }
            }

            VStack(alignment: .leading, spacing: 1 * s) {
                Text(title)
                    .font(.system(size: 14 * s, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)

                Text(description)
                    .font(.system(size: 10 * s, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.66))
                    .lineLimit(1)
            }

            Spacer(minLength: 0)
        }
        .frame(height: 43 * s)
    }

    private func nextStepCard(scale s: CGFloat) -> some View {
        HStack(spacing: 9 * s) {
            VStack(alignment: .leading, spacing: 6 * s) {
                cardTitle(symbol: "scope", title: "下一步", scale: s)

                Text("AI 已经理解你的目标。\n通过几个简单问题，\n定位你现在的真实起点。")
                    .font(.system(size: 11 * s, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.76))
                    .lineSpacing(2 * s)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            compassIllustration(scale: s)
        }
        .padding(.horizontal, 15 * s)
        .padding(.vertical, 10 * s)
        .frame(height: 101 * s)
        .background(glassCardBackground(cornerRadius: 17 * s))
    }

    private func compassIllustration(scale s: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(Color(red: 0.02, green: 0.30, blue: 0.58).opacity(0.78))
                .overlay(Circle().strokeBorder(Color(red: 0.56, green: 0.96, blue: 1.0).opacity(0.72), lineWidth: 1.5 * s))
                .shadow(color: Color(red: 0.17, green: 0.80, blue: 1.0).opacity(0.65), radius: 7 * s)

            Circle()
                .strokeBorder(Color.white.opacity(0.52), lineWidth: 1 * s)
                .padding(7 * s)

            Image(systemName: "location.north.fill")
                .font(.system(size: 23 * s, weight: .black))
                .foregroundStyle(.white)
                .rotationEffect(.degrees(28))
        }
        .frame(width: 56 * s, height: 56 * s)
        .opacity(0.94)
    }

    private func startPositioningButton(scale s: CGFloat) -> some View {
        Button(action: onStartPositioning) {
            HStack(spacing: 10 * s) {
                if isStartingPositioning {
                    ProgressView()
                        .tint(.white)
                }

                Text("开始定位我的起点")
                    .font(.system(size: 17 * s, weight: .black))

                Image(systemName: "arrow.right")
                    .font(.system(size: 16 * s, weight: .black))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 50 * s)
            .background(
                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.18, green: 0.73, blue: 1.0),
                                Color(red: 0.03, green: 0.33, blue: 0.91),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(Capsule().strokeBorder(Color(red: 0.60, green: 0.96, blue: 1.0), lineWidth: 1.1 * s))
                    .shadow(color: Color(red: 0.08, green: 0.69, blue: 1.0).opacity(0.68), radius: 9 * s, y: 2 * s)
            )
        }
        .buttonStyle(.plain)
        .disabled(isStartingPositioning || summaryPath.summaryPath.isEmpty)
        .opacity(isStartingPositioning || summaryPath.summaryPath.isEmpty ? 0.76 : 1)
    }

    private func cardTitle(symbol: String, title: String, scale s: CGFloat) -> some View {
        HStack(spacing: 7 * s) {
            Image(systemName: symbol)
                .font(.system(size: 15 * s, weight: .black))
                .foregroundStyle(Color(red: 0.70, green: 0.96, blue: 1.0))
                .shadow(color: Color(red: 0.16, green: 0.77, blue: 1.0), radius: 3 * s)
            Text(title)
                .font(.system(size: 16 * s, weight: .black))
                .foregroundStyle(.white)
        }
    }

    private func glassCardBackground(cornerRadius: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [
                        Color(red: 0.03, green: 0.31, blue: 0.58).opacity(0.78),
                        Color(red: 0.01, green: 0.10, blue: 0.25).opacity(0.90),
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Color(red: 0.56, green: 0.94, blue: 1.0).opacity(0.78), lineWidth: 1.1)
            )
            .shadow(color: Color(red: 0.14, green: 0.70, blue: 1.0).opacity(0.42), radius: 7)
    }
}
