import SwiftUI

struct BeastDetailView: View {
    let beast: GuardianBeast
    var onAssembleToCurrentTask: ((GuardianBeast) -> Void)? = nil

    private var statusText: String {
        switch beast.status {
        case .locked: return "🔒 未解锁"
        case .taming: return "⏳ 驯服中"
        case .tamed: return "✅ 已驯服"
        }
    }

    private var statusColor: Color {
        switch beast.status {
        case .locked: return .gray
        case .taming: return Color.orange
        case .tamed: return Color(red: 0.49, green: 0.72, blue: 0.24)
        }
    }

    private var tamedDateText: String {
        guard let t = beast.tamedDate else { return "尚未驯服完成" }
        let f = DateFormatter()
        f.dateFormat = "yyyy.MM.dd"
        return f.string(from: t)
    }

    var body: some View {
        let s = max(UIScreen.main.bounds.width / 473.0, 0.82)
        ScrollView(showsIndicators: false) {
            VStack(spacing: 10 * s) {
                topCard(scale: s)
                weaknessCard(scale: s)
                cognitionCard(scale: s)
                timelineCard(scale: s)
            }
            .padding(.horizontal, 12 * s)
            .padding(.top, 8 * s)
            .padding(.bottom, AppSafeAreaInset.keyWindowBottom() + 12 * s)
        }
        .background(
            LinearGradient(
                colors: [Color(red: 0.91, green: 0.95, blue: 0.99), Color(red: 0.96, green: 0.98, blue: 0.95)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
        )
        .navigationTitle("\(beast.name) · 专属档案")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func topCard(scale: CGFloat) -> some View {
        HStack(spacing: 10 * scale) {
            RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                .fill(Color.white.opacity(0.88))
                .frame(width: 160 * scale, height: 140 * scale)
                .overlay {
                    Image(beast.imageAsset)
                        .resizable()
                        .scaledToFit()
                        .padding(8 * scale)
                }
            VStack(alignment: .leading, spacing: 6 * scale) {
                Text(beast.name)
                    .font(.system(size: 23 * scale, weight: .heavy))
                Text("状态：\(statusText)")
                    .gameFont(.subtitle, scale: scale)
                    .foregroundStyle(statusColor)
                Text("驯服达成日期：\(tamedDateText)")
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(Color(red: 0.42, green: 0.58, blue: 0.24))
            }
            Spacer(minLength: 0)
        }
        .padding(12 * scale)
        .background(Color.white.opacity(0.92), in: RoundedRectangle(cornerRadius: 18 * scale, style: .continuous))
    }

    private func weaknessCard(scale: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 8 * scale) {
            Text("⚔️ 核心弱点剖析")
                .gameFont(.section, scale: scale)
            Text(beast.weakness)
                .gameFont(.chip, scale: scale)
                .padding(10 * scale)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white.opacity(0.8), in: RoundedRectangle(cornerRadius: 10 * scale, style: .continuous))
        }
        .padding(12 * scale)
        .background(Color.white.opacity(0.92), in: RoundedRectangle(cornerRadius: 16 * scale, style: .continuous))
    }

    private func cognitionCard(scale: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 8 * scale) {
            Text("🧠 认知经验 · 智慧沉淀")
                .gameFont(.section, scale: scale)
            Text("💡 认知卡牌：\(beast.droppedCardName ?? "尚未掉落")")
                .gameFont(.subtitle, scale: scale)
            Text("核心洞察：\(beast.droppedCardInsight ?? "完成驯服后生成专属洞察")")
                .gameFont(.body, scale: scale)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 4 * scale) {
                Text("📋 关联专属 SOP")
                    .gameFont(.subtitle, scale: scale)
                if beast.associatedSOP.isEmpty {
                    Text("暂无关联 SOP")
                        .gameFont(.body, scale: scale)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(beast.associatedSOP.enumerated()), id: \.offset) { _, step in
                        Text("• \(step)")
                            .gameFont(.body, scale: scale)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Button {
                onAssembleToCurrentTask?(beast)
            } label: {
                Text("装配到当前任务")
                    .gameFont(.rowTitle, scale: scale)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10 * scale)
                    .background(
                        RoundedRectangle(cornerRadius: 12 * scale, style: .continuous)
                            .fill(Color(red: 0.45, green: 0.74, blue: 0.25))
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(12 * scale)
        .background(Color.white.opacity(0.92), in: RoundedRectangle(cornerRadius: 16 * scale, style: .continuous))
    }

    private func timelineCard(scale: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 8 * scale) {
            Text("📜 完整驯服时间轴")
                .gameFont(.section, scale: scale)
            if beast.tamingHistory.isEmpty {
                Text("暂无历程记录")
                    .gameFont(.body, scale: scale)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(beast.tamingHistory.sorted(by: { $0.date < $1.date })) { event in
                    HStack(spacing: 8 * scale) {
                        Circle()
                            .fill(event.type == .tamed ? Color.green : Color.blue.opacity(0.7))
                            .frame(width: 8 * scale, height: 8 * scale)
                        Text(dateText(event.date))
                            .gameFont(.bodyBold, scale: scale)
                            .frame(width: 44 * scale, alignment: .leading)
                        Text(event.description)
                            .gameFont(.body, scale: scale)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 8 * scale)
                    .padding(.vertical, 7 * scale)
                    .background(Color.white.opacity(0.8), in: RoundedRectangle(cornerRadius: 10 * scale, style: .continuous))
                }
            }
        }
        .padding(12 * scale)
        .background(Color.white.opacity(0.92), in: RoundedRectangle(cornerRadius: 16 * scale, style: .continuous))
    }

    private func dateText(_ d: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "MM.dd"
        return f.string(from: d)
    }
}
