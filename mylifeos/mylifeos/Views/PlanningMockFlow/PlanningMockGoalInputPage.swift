import SwiftUI

struct PlanningMockGoalInputPage: View {
    let presentation: PlanningMockGoalInputPresentation
    let onSubmit: (_ goal: String, _ deadline: String, _ context: String?) -> Void

    @State private var goal: String
    @State private var deadline: String
    @State private var context: String

    init(
        presentation: PlanningMockGoalInputPresentation,
        onSubmit: @escaping (_ goal: String, _ deadline: String, _ context: String?) -> Void
    ) {
        self.presentation = presentation
        self.onSubmit = onSubmit
        _goal = State(initialValue: presentation.initialGoal)
        _deadline = State(initialValue: presentation.initialDeadline)
        _context = State(initialValue: presentation.optionalContext ?? "")
    }

    var body: some View {
        PlanningMockPageShell(
            eyebrow: "目标",
            title: "你想实现什么？",
            subtitle: "先说清终点，复杂的规划交给后台。"
        ) {
            PlanningMockCard {
                VStack(alignment: .leading, spacing: 14) {
                    field("目标", text: $goal, prompt: "描述你真正想完成的结果")
                    field("截止时间", text: $deadline, prompt: "例如 2027-01-11")
                    field("补充背景（可选）", text: $context, prompt: "资源、限制或已有进展")
                }
            }
            PlanningMockPrimaryButton(
                title: "让 AI 理解目标",
                systemImage: "sparkles",
                enabled: presentation.canSubmit && !goal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ) {
                let optional = context.trimmingCharacters(in: .whitespacesAndNewlines)
                onSubmit(goal, deadline, optional.isEmpty ? nil : optional)
            }
        }
    }

    private func field(_ label: String, text: Binding<String>, prompt: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(label).font(.system(size: 13, weight: .bold)).foregroundStyle(.white.opacity(0.8))
            TextField(prompt, text: text, axis: .vertical)
                .lineLimit(1...3)
                .textInputAutocapitalization(.never)
                .foregroundStyle(.white)
                .padding(13)
                .background(Color.black.opacity(0.18), in: RoundedRectangle(cornerRadius: 13))
        }
    }
}
