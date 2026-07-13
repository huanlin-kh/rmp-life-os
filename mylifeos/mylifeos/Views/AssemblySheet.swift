//
//  AssemblySheet.swift
//  mylifeos
//
//  认知卡牌「一键装配」：选择活跃任务并追加 SOP 步骤。
//

import SwiftUI
import UIKit

struct AssemblySheet: View {
    @ObservedObject var taskViewModel: TaskViewModel
    let cardDisplayName: String
    let stepLines: [String]
    let scale: CGFloat
    let onCancel: () -> Void
    let onConfirmSuccess: () -> Void

    @State private var selectedTaskId: String?

    private var candidates: [TaskItem] {
        taskViewModel.activeTasksForAssembly.sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Text("请选择要装配的任务")
                    .gameFont(.body, scale: scale)
                    .foregroundStyle(Color(red: 0.45, green: 0.48, blue: 0.52))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20 * scale)
                    .padding(.top, 8 * scale)
                    .padding(.bottom, 12 * scale)

                if candidates.isEmpty {
                    ContentUnavailableView(
                        "暂无活跃任务",
                        systemImage: "tray",
                        description: Text("请先在行动页添加或保留未完成任务。")
                    )
                    .padding(.top, 24 * scale)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 10 * scale) {
                            ForEach(candidates) { task in
                                Button {
                                    selectedTaskId = task.id
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                } label: {
                                    HStack(alignment: .top, spacing: 12 * scale) {
                                        assemblyRow(task)
                                        Spacer(minLength: 0)
                                        Image(systemName: selectedTaskId == task.id ? "checkmark.circle.fill" : "circle")
                                            .gameFont(.statValue, scale: scale)
                                            .foregroundStyle(selectedTaskId == task.id ? Color(red: 0.92, green: 0.62, blue: 0.12) : Color.secondary.opacity(0.55))
                                            .padding(.top, 2 * scale)
                                    }
                                    .padding(14 * scale)
                                    .background(
                                        RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                                            .fill(selectedTaskId == task.id ? Color(red: 1, green: 0.97, blue: 0.88) : Color(red: 0.96, green: 0.97, blue: 0.99))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16 * scale, style: .continuous)
                                            .stroke(
                                                selectedTaskId == task.id ? Color(red: 0.92, green: 0.72, blue: 0.22).opacity(0.85) : Color.black.opacity(0.06),
                                                lineWidth: 1
                                            )
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16 * scale)
                        .padding(.bottom, 12 * scale)
                    }
                }

                HStack(spacing: 12 * scale) {
                    Button("取消") {
                        onCancel()
                    }
                    .buttonStyle(.bordered)
                    .frame(maxWidth: .infinity)

                    Button("确认装配") {
                        confirm()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color(red: 0.92, green: 0.62, blue: 0.12))
                    .frame(maxWidth: .infinity)
                    .disabled(selectedTaskId == nil || stepLines.isEmpty)
                }
                .padding(.horizontal, 20 * scale)
                .padding(.vertical, 16 * scale)
                .background(.ultraThinMaterial)
            }
            .navigationTitle("装配认知卡牌 · \(cardDisplayName)")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .onAppear {
            taskViewModel.reloadFromStore()
            if selectedTaskId == nil {
                selectedTaskId = candidates.first?.id
            }
        }
    }

    private func assemblyRow(_ task: TaskItem) -> some View {
        VStack(alignment: .leading, spacing: 6 * scale) {
            Text(task.name)
                .gameFont(.subtitle, scale: scale)
                .foregroundStyle(Color(red: 0.12, green: 0.16, blue: 0.22))
            HStack(spacing: 8 * scale) {
                Text("来源领地：\(task.territoryLabel)")
                    .gameFont(.hint, scale: scale)
                    .foregroundStyle(Color(red: 0.38, green: 0.42, blue: 0.48))
                Text("·")
                    .foregroundStyle(.secondary)
                Text(task.assemblyStatusLine)
                    .gameFont(.chip, scale: scale)
                    .foregroundStyle(task.status == .inProgress ? Color(red: 0.2, green: 0.55, blue: 0.92) : Color(red: 0.45, green: 0.50, blue: 0.55))
            }
        }
        .padding(.vertical, 6 * scale)
    }

    private func confirm() {
        guard let tid = selectedTaskId else { return }
        let ok = taskViewModel.appendCognitionCardAssembly(
            taskId: tid,
            cardDisplayName: cardDisplayName,
            stepLines: stepLines
        )
        guard ok else { return }
        onConfirmSuccess()
        onCancel()
    }
}
