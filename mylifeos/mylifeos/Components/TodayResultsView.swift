//
//  TodayResultsView.swift
//  mylifeos
//

import SwiftUI

struct TodayResultsView: View {
    var results: TodayResults

    var body: some View {
        HStack(alignment: .bottom, spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 6) {
                    Image(systemName: "chart.bar.fill")
                        .font(.title3)
                        .foregroundStyle(AppTheme.actionBlue)
                    Text("今日成果")
                        .font(.system(size: 17, weight: .heavy))
                        .foregroundStyle(AppTheme.titleGreen)
                }
                VStack(alignment: .leading, spacing: 8) {
                    line("累计专注：\(results.totalFocusMinutes)分钟")
                    line("战利品倍率：\(results.lootMultiplier)")
                }
                .font(.system(size: 14))
                .foregroundStyle(Color(red: 0.2, green: 0.28, blue: 0.24))
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(AppTheme.fieldGreenInner.opacity(0.95))
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Color.green.opacity(0.25), lineWidth: 1)
                }
                .padding(.top, 8)
            }
            treasureChest
        }
        .padding(14)
        .glassCard()
    }

    private func line(_ s: String) -> some View {
        Text(s)
    }

    private var treasureChest: some View {
        ZStack(alignment: .bottom) {
            Ellipse()
                .fill(Color.green.opacity(0.35))
                .frame(width: 56, height: 12)
                .offset(y: 4)
            RoundedRectangle(cornerRadius: 3)
                .fill(
                    LinearGradient(
                        colors: [Color(red: 0.9, green: 0.65, blue: 0.15), Color(red: 0.6, green: 0.38, blue: 0.1)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 52, height: 32)
                .overlay {
                    Circle()
                        .fill(Color.yellow)
                        .frame(width: 6, height: 6)
                }
            RoundedRectangle(cornerRadius: 2)
                .fill(Color(red: 0.75, green: 0.5, blue: 0.12))
                .frame(width: 50, height: 10)
                .offset(y: -18)
        }
        .frame(width: 64, height: 56)
    }
}

#Preview {
    TodayResultsView(results: TodayResults())
        .padding()
}
