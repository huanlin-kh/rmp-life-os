import SwiftUI

struct PlanningMockTodayActionPage: View {
    let presentation: PlanningMockTodayActionPresentation
    let onFinish: () -> Void

    var body: some View {
        PlanningMockPageShell(
            eyebrow: "今日行动",
            title: "第一步已经安排好",
            subtitle: "规划到这里结束，接下来只需要行动。"
        ) {
            PlanningMockCard {
                VStack(alignment: .leading, spacing: 12) {
                    Label("已加入今日行动", systemImage: "checkmark.seal.fill")
                        .font(.system(size: 14, weight: .black))
                        .foregroundStyle(PlanningMockFlowPalette.gold)
                    Text(presentation.step.title)
                        .font(.system(size: 20, weight: .black))
                        .foregroundStyle(.white)
                    if let link = presentation.link {
                        Text("行动编号：\(link.taskItemId)")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.white.opacity(0.58))
                    }
                }
            }
            PlanningMockPrimaryButton(
                title: "开始今日行动", systemImage: "arrow.right", enabled: !presentation.canAdd,
                action: onFinish
            )
        }
    }
}
