import SwiftUI

struct PlanningMockCurrentQuestPage: View {
    let presentation: PlanningMockCurrentQuestPresentation
    let onEnter: (String) -> Void

    var body: some View {
        PlanningMockPageShell(
            eyebrow: "第一关",
            title: presentation.quest.title,
            subtitle: presentation.quest.whyNow
        ) {
            PlanningMockCard {
                VStack(alignment: .leading, spacing: 13) {
                    label("本关目标", value: presentation.quest.objective)
                    label("预计投入", value: presentation.quest.estimatedEffort)
                    VStack(alignment: .leading, spacing: 7) {
                        Text("通关标准").font(.system(size: 12, weight: .black)).foregroundStyle(PlanningMockFlowPalette.cyan)
                        ForEach(presentation.quest.completionCriteria, id: \.self) { criterion in
                            Label(criterion, systemImage: "checkmark.circle")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.84))
                        }
                    }
                }
            }
            PlanningMockPrimaryButton(
                title: "进入这一关", systemImage: "flag.checkered", enabled: true
            ) { onEnter(presentation.quest.id) }
        }
    }

    private func label(_ title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.system(size: 12, weight: .black)).foregroundStyle(PlanningMockFlowPalette.cyan)
            Text(value).font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
        }
    }
}
