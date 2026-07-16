import SwiftUI

struct PlanningMockStepsPage: View {
    let presentation: PlanningMockStepsPresentation
    let onAddToToday: (String) -> Void

    var body: some View {
        PlanningMockPageShell(
            eyebrow: "关键步骤",
            title: "今天从哪一步开始？",
            subtitle: "选一个清晰、可完成的动作加入今日行动。"
        ) {
            ForEach(presentation.steps, id: \.id) { step in
                PlanningMockCard {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text(step.title).font(.system(size: 16, weight: .black)).foregroundStyle(.white)
                            Spacer()
                            Text("\(step.estimatedMinutes) 分钟")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(PlanningMockFlowPalette.cyan)
                        }
                        Text(step.instruction).font(.system(size: 13, weight: .medium)).foregroundStyle(.white.opacity(0.74))
                        PlanningMockPrimaryButton(
                            title: step.isRecommended ? "推荐：加入今日行动" : "加入今日行动",
                            systemImage: "calendar.badge.plus", enabled: true
                        ) { onAddToToday(step.id) }
                    }
                }
            }
        }
    }
}
