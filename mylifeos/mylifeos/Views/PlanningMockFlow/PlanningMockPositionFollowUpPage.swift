import SwiftUI

struct PlanningMockPositionFollowUpPage: View {
    let presentation: PlanningMockPositionFollowUpPresentation
    let onAnswer: (_ questionId: String, _ optionId: String) -> Void

    var body: some View {
        PlanningMockPageShell(
            eyebrow: "补充证据 \(presentation.questionNumber)/\(presentation.maximumQuestions)",
            title: "还需要确认一件事",
            subtitle: presentation.prompt
        ) {
            ForEach(presentation.options, id: \.id) { option in
                Button { onAnswer(presentation.questionId, option.id) } label: {
                    PlanningMockCard {
                        HStack {
                            Text(option.label).font(.system(size: 16, weight: .bold)).foregroundStyle(.white)
                            Spacer()
                            Image(systemName: "arrow.right.circle.fill").foregroundStyle(PlanningMockFlowPalette.cyan)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }
}
