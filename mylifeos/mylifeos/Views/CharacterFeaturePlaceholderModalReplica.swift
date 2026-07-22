import SwiftUI

struct CharacterFeaturePlaceholderModalReplica: View {
    let title: String
    let onClose: () -> Void

    private let ink = Color(red: 0.45, green: 0.39, blue: 0.31)
    private let parchment = Color(red: 0.95, green: 0.89, blue: 0.81)

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(parchment)
                .overlay(
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .stroke(Color(red: 0.49, green: 0.42, blue: 0.33), lineWidth: 4)
                )
                .frame(width: 1142, height: 1326)
                .position(x: 583, y: 674)

            VStack(spacing: 26) {
                Image(systemName: title == "冒险" ? "map.fill" : "building.columns.fill")
                    .font(.system(size: 104, weight: .bold))
                    .foregroundStyle(Color(red: 0.72, green: 0.58, blue: 0.34))
                Text("功能开发中")
                    .font(.system(size: 50, weight: .black, design: .rounded))
                    .foregroundStyle(ink)
            }
            .frame(width: 700, height: 260)
            .position(x: 583, y: 650)

            placeholderTitleBar
        }
        .frame(
            width: CharacterInfoModalReplica.referenceSize.width,
            height: CharacterInfoModalReplica.referenceSize.height,
            alignment: .topLeading
        )
        .clipped()
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
    }

    private var placeholderTitleBar: some View {
        ZStack {
            UnevenRoundedRectangle(
                topLeadingRadius: 26,
                bottomLeadingRadius: 0,
                bottomTrailingRadius: 0,
                topTrailingRadius: 26,
                style: .continuous
            )
            .fill(
                LinearGradient(
                    colors: [Color(red: 0.04, green: 0.32, blue: 0.58), Color(red: 0.04, green: 0.27, blue: 0.51)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )

            Text(title)
                .font(.system(size: 50, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.28), radius: 2, y: 2)

            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 50, weight: .black))
                    .foregroundStyle(.white)
                    .frame(width: 94, height: 94)
                    .background(
                        LinearGradient(
                            colors: [Color(red: 0.94, green: 0.20, blue: 0.15), Color(red: 0.64, green: 0.04, blue: 0.04)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: RoundedRectangle(cornerRadius: 24, style: .continuous)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("关闭\(title)")
            .position(x: 1098, y: 47)
        }
        .frame(width: 1142, height: 96)
        .position(x: 583, y: 54)
    }
}
