import SwiftUI

struct PlanningMockMilestonesPage: View {
    let presentation: PlanningMockMilestonesPresentation
    let onOpen: (String) -> Void

    var body: some View {
        PlanningMockPageShell(
            eyebrow: "通关目标",
            title: "这一关怎样算完成？",
            subtitle: "先打开一个通关目标，再生成其中的关键步骤。"
        ) {
            ForEach(Array(presentation.milestones.enumerated()), id: \.element.id) { index, milestone in
                Button { onOpen(milestone.id) } label: {
                    PlanningMockCard {
                        HStack(alignment: .top, spacing: 13) {
                            Text("\(index + 1)")
                                .font(.system(size: 13, weight: .black))
                                .foregroundStyle(PlanningMockFlowPalette.deepBlue)
                                .frame(width: 30, height: 30)
                                .background(PlanningMockFlowPalette.gold, in: Circle())
                            VStack(alignment: .leading, spacing: 6) {
                                Text(milestone.title).font(.system(size: 16, weight: .black)).foregroundStyle(.white)
                                Text(milestone.objective).font(.system(size: 13, weight: .medium)).foregroundStyle(.white.opacity(0.7))
                            }
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(PlanningMockFlowPalette.cyan)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }
}
