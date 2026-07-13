import SwiftUI

struct BeastGalleryView: View {
    @AppStorage("insightTamingMonsters.v1") private var tamingMonstersData: Data = Data()
    @AppStorage("action_tasks_v2") private var tasksStore: String = ""
    @State private var selectedBeast: GuardianBeast?

    private var allBeasts: [GuardianBeast] {
        let monsters = (try? JSONDecoder().decode([InsightTamingMonster].self, from: tamingMonstersData)) ?? []
        let tasks = (try? JSONDecoder().decode([TaskItem].self, from: Data(tasksStore.utf8))) ?? []
        return GuardianBeast.resolvedBeasts(from: monsters, tasks: tasks)
    }

    private var tamedCount: Int { allBeasts.filter { $0.status == .tamed }.count }
    private var tamingCount: Int { allBeasts.filter { $0.status == .taming }.count }

    var body: some View {
        let s = max(UIScreen.main.bounds.width / 473.0, 0.82)
        ScrollView(showsIndicators: false) {
            VStack(spacing: 10 * s) {
                topStatBar(scale: s)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8 * s), count: 3), spacing: 10 * s) {
                    ForEach(allBeasts) { beast in
                        beastCard(beast, scale: s)
                    }
                }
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
        .navigationTitle("🐾 守护兽图鉴")
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: Binding(
            get: { selectedBeast != nil },
            set: { if !$0 { selectedBeast = nil } }
        )) {
            if let beast = selectedBeast {
                NavigationStack {
                    BeastDetailView(beast: beast)
                }
            }
        }
    }

    private func topStatBar(scale: CGFloat) -> some View {
        HStack {
            Text("已驯服 \(tamedCount) 只")
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(Color(red: 0.42, green: 0.72, blue: 0.25))
            Spacer(minLength: 0)
            Text("驯服中 \(tamingCount) 只")
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(Color.orange)
        }
        .padding(.horizontal, 14 * scale)
        .padding(.vertical, 10 * scale)
        .background(Color.white.opacity(0.86), in: RoundedRectangle(cornerRadius: 14 * scale, style: .continuous))
    }

    @ViewBuilder
    private func beastCard(_ beast: GuardianBeast, scale: CGFloat) -> some View {
        let card = VStack(alignment: .leading, spacing: 6 * scale) {
            Text(beast.name)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(Color(red: 0.2, green: 0.22, blue: 0.26))
                .lineLimit(1)

            RoundedRectangle(cornerRadius: 10 * scale, style: .continuous)
                .fill(beast.status == .locked ? Color.gray.opacity(0.25) : Color.white.opacity(0.9))
                .frame(height: 68 * scale)
                .overlay {
                    if beast.status == .locked {
                        Text(icon(for: beast.status))
                            .font(.system(size: 30 * scale))
                    } else {
                        Image(beast.imageAsset)
                            .resizable()
                            .scaledToFit()
                            .padding(6 * scale)
                    }
                }

            Text(statusText(beast.status))
                .gameFont(.chip, scale: scale)
                .foregroundStyle(statusColor(beast.status))

            if beast.status == .taming {
                ProgressView(value: beast.tamingProgress)
                    .tint(Color.orange)
                    .scaleEffect(y: 1.1)
            }

            if beast.status == .tamed {
                Text(beast.droppedCardName ?? "已掉落认知卡")
                    .gameFont(.micro, scale: scale)
                    .foregroundStyle(Color(red: 0.62, green: 0.47, blue: 0.16))
                    .lineLimit(1)
            }
        }
        .padding(9 * scale)
        .background(Color.white.opacity(0.9), in: RoundedRectangle(cornerRadius: 14 * scale, style: .continuous))
        .overlay {
            if beast.status == .tamed {
                RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                    .stroke(Color(red: 0.87, green: 0.71, blue: 0.35), lineWidth: 1.2)
                    .shadow(color: Color(red: 0.87, green: 0.71, blue: 0.35).opacity(0.35), radius: 4 * scale)
            }
        }

        if beast.status == .locked {
            card
        } else {
            Button {
                selectedBeast = beast
            } label: {
                card
            }
            .buttonStyle(.plain)
        }
    }

    private func icon(for status: BeastStatus) -> String {
        switch status {
        case .locked: return "🔒"
        case .taming: return "⏳"
        case .tamed: return "✅"
        }
    }

    private func statusText(_ status: BeastStatus) -> String {
        switch status {
        case .locked: return "🔒 未解锁"
        case .taming: return "⏳ 驯服中"
        case .tamed: return "✅ 已驯服"
        }
    }

    private func statusColor(_ status: BeastStatus) -> Color {
        switch status {
        case .locked: return .gray
        case .taming: return .orange
        case .tamed: return Color(red: 0.42, green: 0.72, blue: 0.25)
        }
    }
}
