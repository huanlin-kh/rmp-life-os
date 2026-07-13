import SwiftUI

struct StarterGuideGoalClarificationView: View {
    let question: GoalClarificationQuestion
    let scale: CGFloat
    let isSubmitting: Bool
    let onSelect: (GoalClarificationOption) -> Void
    let onCustomAnswer: (String) -> Void

    @State private var customAnswer = ""
    @State private var showsCustomAnswer = false

    var body: some View {
        VStack(alignment: .leading, spacing: 9 * scale) {
            HStack(spacing: 7 * scale) {
                Image(systemName: "sparkles")
                    .foregroundStyle(Color(red: 0.38, green: 0.87, blue: 1))
                Text("还需要确认一件事")
                    .font(.system(size: 13 * scale, weight: .bold))
                    .foregroundStyle(.white.opacity(0.82))
            }

            Text(question.question)
                .font(.system(size: 17 * scale, weight: .bold))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)

            ForEach(question.options) { option in
                Button {
                    onSelect(option)
                } label: {
                    HStack(spacing: 8 * scale) {
                        Text(option.title)
                            .font(.system(size: 13 * scale, weight: .semibold))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 4 * scale)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11 * scale, weight: .bold))
                            .foregroundStyle(.white.opacity(0.62))
                    }
                    .padding(.horizontal, 13 * scale)
                    .frame(maxWidth: .infinity, minHeight: 37 * scale)
                    .background(
                        RoundedRectangle(cornerRadius: 11 * scale, style: .continuous)
                            .fill(Color.white.opacity(0.10))
                            .overlay(
                                RoundedRectangle(cornerRadius: 11 * scale, style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.16), lineWidth: 0.8 * scale)
                            )
                    )
                }
                .buttonStyle(.plain)
                .disabled(isSubmitting)
            }

            if question.customAnswerAllowed {
                if showsCustomAnswer {
                    HStack(spacing: 8 * scale) {
                        TextField("输入你的实际情况", text: $customAnswer)
                            .textInputAutocapitalization(.never)
                            .font(.system(size: 13 * scale, weight: .medium))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12 * scale)
                            .frame(height: 38 * scale)
                            .background(Color.black.opacity(0.20), in: RoundedRectangle(cornerRadius: 11 * scale))

                        Button("确认") {
                            let value = customAnswer.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !value.isEmpty else { return }
                            onCustomAnswer(value)
                        }
                        .font(.system(size: 13 * scale, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 56 * scale, height: 38 * scale)
                        .background(Color(red: 0.08, green: 0.55, blue: 0.98), in: RoundedRectangle(cornerRadius: 11 * scale))
                        .disabled(customAnswer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSubmitting)
                    }
                } else {
                    Button("以上都不符合，我自己填写") {
                        withAnimation(.easeOut(duration: 0.18)) { showsCustomAnswer = true }
                    }
                    .font(.system(size: 12 * scale, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.72))
                    .disabled(isSubmitting)
                }
            }
        }
        .padding(16 * scale)
        .background(
            RoundedRectangle(cornerRadius: 20 * scale, style: .continuous)
                .fill(Color(red: 0.02, green: 0.22, blue: 0.48).opacity(0.92))
                .overlay(
                    RoundedRectangle(cornerRadius: 20 * scale, style: .continuous)
                        .strokeBorder(Color(red: 0.27, green: 0.80, blue: 1).opacity(0.65), lineWidth: 1.2 * scale)
                )
        )
        .shadow(color: Color(red: 0.05, green: 0.55, blue: 1).opacity(0.22), radius: 14 * scale)
        .id(question.questionId)
    }
}
