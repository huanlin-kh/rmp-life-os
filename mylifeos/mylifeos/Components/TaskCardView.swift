//
//  TaskCardView.swift
//  mylifeos
//

import AudioToolbox
import SwiftUI

private enum TaskCardSelectionFeedback {
    /// 短促提示音；触感由 `.sensoryFeedback(.selection)` 提供，避免叠加重。
    static func playSelectSound() {
        AudioServicesPlaySystemSound(1519)
    }
}

struct TaskCardView: View {
    let task: ExpeditionTask
    /// 与设计稿远征列表一致：`ActionTodayResultCard` 使用同款 `scale`。
    var layoutScale: CGFloat = 1
    /// 远征列表等场景改为底部统一按钮开始；为 `false` 时隐藏单行「开始作战」。
    var showsStartBattleButton: Bool = true
    /// 是否在列表中高亮为当前所选任务。
    var isSelected: Bool = false
    /// 点击整张卡片（用于列表统一「开始作战」前的选中）。
    var onTapCard: (() -> Void)? = nil
    /// 长按整张卡片（如「查看全部远征任务」列表升主线）。
    var onLongPressCard: (() -> Void)? = nil
    var onStartBattle: () -> Void = {}
    /// 「查看全部远征任务」列表：压缩插画与内边距，降低单行高度。
    var useCompactListLayout: Bool = false

    private var s: CGFloat { layoutScale }

    private var c: Bool { useCompactListLayout }

    /// 右侧素材：与今日成果宝箱高度量级接近，便于对齐视觉稿。紧凑模式显著降低卡高。
    private var illustrationSide: CGFloat { (c ? 76 : 114) * s }

    /// 远征列表卡：大圆角白底 + 轻阴影（无彩色粗描边）。
    private var cardCornerRadius: CGFloat { (c ? 17 : 22) * s }

    private var cardShadow: (color: Color, radius: CGFloat, y: CGFloat) {
        if isSelected {
            return (Color.black.opacity(0.09), (c ? 10 : 14) * s, (c ? 3 : 5) * s)
        }
        return (Color.black.opacity(0.055), (c ? 7 : 10) * s, (c ? 3 : 4) * s)
    }

    var body: some View {
        HStack(alignment: .center, spacing: (c ? 8 : 10) * s) {
            VStack(alignment: .leading, spacing: (c ? 5 : 8) * s) {
                HStack {
                    Text(task.type.rawValue)
                        .font(.system(size: (c ? 10 : 11) * s, weight: .semibold))
                        .foregroundStyle(Color(red: 0.35, green: 0.38, blue: 0.44))
                        .padding(.horizontal, (c ? 7 : 9) * s)
                        .padding(.vertical, (c ? 3 : 4) * s)
                        .background(
                            Capsule(style: .continuous)
                                .fill(Color(red: 0.96, green: 0.97, blue: 0.98))
                        )
                    Spacer()
                }

                VStack(alignment: .leading, spacing: (c ? 4 : 6) * s) {
                    Text(task.title)
                        .font(.system(size: (c ? 14 : 15) * s, weight: .bold))
                        .foregroundStyle(Color(red: 0.1, green: 0.12, blue: 0.16))
                        .lineLimit(c ? 2 : nil)
                    Text(task.subtitle)
                        .font(.system(size: (c ? 11 : 12) * s))
                        .foregroundStyle(AppTheme.subtitleGray)
                        .fixedSize(horizontal: false, vertical: true)
                        .lineLimit(c ? 2 : nil)
                    statsRow
                    if showsStartBattleButton {
                        Button(action: onStartBattle) {
                            HStack(spacing: 6 * s) {
                                Image(systemName: "play.fill")
                                    .gameFont(.chip, scale: s)
                                Text("开始作战")
                                    .gameFont(.rowTitle, scale: s)
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11 * s)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [AppTheme.actionBlue, AppTheme.actionBlue.opacity(0.88)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                            )
                            .shadow(color: AppTheme.actionBlue.opacity(0.45), radius: 10 * s, y: 4 * s)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.top, (c ? 1 : 2) * s)
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            TaskIllustrationView(kind: task.illustration, sideLength: illustrationSide)
        }
        .padding((c ? 10 : 14) * s)
        .background {
            if c {
                InsightPanelChrome.mainCardBackground(cornerRadius: cardCornerRadius, scale: s)
            } else {
                RoundedRectangle(cornerRadius: cardCornerRadius, style: .continuous)
                    .fill(Color.white)
                    .shadow(color: cardShadow.color, radius: cardShadow.radius, x: 0, y: cardShadow.y)
            }
        }
        .scaleEffect(isSelected ? (c ? 1.006 : 1.012) : 1.0)
        .animation(.spring(response: 0.44, dampingFraction: 0.72), value: isSelected)
        .sensoryFeedback(.selection, trigger: isSelected)
        .contentShape(RoundedRectangle(cornerRadius: cardCornerRadius, style: .continuous))
        .onTapGesture {
            onTapCard?()
        }
        .onLongPressGesture(minimumDuration: 0.45) {
            onLongPressCard?()
        }
        .onChange(of: isSelected) { _, selected in
            if selected {
                TaskCardSelectionFeedback.playSelectSound()
            }
        }
    }

    private var statsRow: some View {
        let statSize = (c ? 10 : 11) * s
        return HStack(spacing: (c ? 8 : 10) * s) {
            Label(task.durationMinutes, systemImage: "clock.fill")
                .font(.system(size: statSize, weight: .medium))
                .foregroundStyle(AppTheme.actionBlue)
            Label("消耗\(task.cost)", systemImage: "bolt.fill")
                .font(.system(size: statSize, weight: .medium))
                .foregroundStyle(Color(red: 0.9, green: 0.75, blue: 0.1))
            Label(task.growthLabel, systemImage: "chart.line.uptrend.xyaxis")
                .font(.system(size: statSize, weight: .medium))
                .foregroundStyle(Color(red: 0.22, green: 0.62, blue: 0.38))
        }
        .labelStyle(.titleAndIcon)
    }
}

#Preview {
    TaskCardView(
        task: ExpeditionTask(
            id: "preview",
            type: .mainLine,
            title: "财务自由",
            subtitle: "阅读《穷查理宝典》并记录一条投资原则。",
            durationMinutes: "25min",
            cost: 15,
            growthLabel: "+2% 成长",
            illustration: .clipboardInField
        ),
        onStartBattle: {}
    )
    .padding()
}
