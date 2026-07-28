import SwiftUI

struct PlanningMockStageSelectionPage: View {
    let presentation: PlanningMockStageSelectionPresentation
    let onSelect: (String?) -> Void

    var body: some View {
        PlanningMockPageShell(
            eyebrow: "起点定位",
            title: "你现在更接近哪一阶段？",
            subtitle: "选择最符合当前证据的一项。"
        ) {
            ForEach(presentation.stages, id: \.id) { stage in
                Button { onSelect(stage.id) } label: {
                    PlanningMockCard {
                        VStack(alignment: .leading, spacing: 7) {
                            HStack {
                                Text(stage.title).font(.system(size: 17, weight: .black)).foregroundStyle(.white)
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(PlanningMockFlowPalette.cyan)
                            }
                            Text(stage.evidenceDescription)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(.white.opacity(0.7))
                        }
                    }
                }
                .buttonStyle(.plain)
            }
            Button { onSelect(nil) } label: {
                Text(presentation.noneOptionLabel)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
        }
    }
}
