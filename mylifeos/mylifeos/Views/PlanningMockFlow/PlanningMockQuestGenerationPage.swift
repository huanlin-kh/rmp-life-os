import SwiftUI

struct PlanningMockQuestGenerationPage: View {
    let presentation: PlanningMockQuestGenerationPresentation

    var body: some View {
        PlanningMockPageShell(
            eyebrow: "当前关卡",
            title: presentation.title,
            subtitle: "只生成现在最该推进的一关。"
        ) {
            PlanningMockCard {
                VStack(spacing: 18) {
                    ProgressView().tint(PlanningMockFlowPalette.cyan).scaleEffect(1.3)
                    Text("正在结合你的目标与起点…")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                    Text("最少展示 \(presentation.minimumDurationMilliseconds / 1000) 秒")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.6))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 34)
            }
        }
    }
}
