import SwiftUI

struct PlanningMockGoalUnderstandingPage: View {
    let presentation: PlanningMockGoalUnderstandingPresentation
    let onConfirm: () -> Void
    let onReinterpret: () -> Void

    var body: some View {
        PlanningMockPageShell(
            eyebrow: "AI 理解",
            title: "我理解对了吗？",
            subtitle: presentation.normalizedGoal
        ) {
            PlanningMockCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("成功标准").font(.system(size: 12, weight: .black)).foregroundStyle(PlanningMockFlowPalette.cyan)
                    Text(presentation.successDefinition).font(.system(size: 17, weight: .bold)).foregroundStyle(.white)
                }
            }
            PlanningMockCard {
                VStack(alignment: .leading, spacing: 13) {
                    Text("成长路径").font(.system(size: 15, weight: .black)).foregroundStyle(.white)
                    ForEach(Array(presentation.summaryPath.enumerated()), id: \.element.id) { index, node in
                        HStack(alignment: .top, spacing: 12) {
                            Text("\(index + 1)")
                                .font(.system(size: 12, weight: .black))
                                .foregroundStyle(PlanningMockFlowPalette.deepBlue)
                                .frame(width: 28, height: 28)
                                .background(PlanningMockFlowPalette.cyan, in: Circle())
                            VStack(alignment: .leading, spacing: 3) {
                                Text(node.title).font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                                Text(node.summary).font(.system(size: 12, weight: .medium)).foregroundStyle(.white.opacity(0.68))
                            }
                        }
                    }
                }
            }
            PlanningMockPrimaryButton(title: "理解正确，定位起点", systemImage: "location.fill", enabled: true, action: onConfirm)
            Button("重新理解目标", action: onReinterpret)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.white.opacity(0.72))
                .frame(maxWidth: .infinity)
        }
    }
}
