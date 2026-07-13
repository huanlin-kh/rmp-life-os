//
//  RankBadgeView.swift
//  mylifeos
//
//  银杯 + III + 绿色月桂 + 「白银 III」衬线白字与柔影
//

import SwiftUI

struct RankBadgeView: View {
    @EnvironmentObject private var gameState: GameState

    var body: some View {
        let unlocked = privileges(forRankIndex: gameState.rankIndex, accumulatedActiveDays: gameState.accumulatedActiveDays)
        let rankTitle = rankDisplay(forRankIndex: gameState.rankIndex).title
        HStack(spacing: 6) {
            laurelBranch(flip: false)
            Image(rankBadgeAsset(forRankIndex: gameState.rankIndex))
                .renderingMode(.original)
                .resizable()
                .scaledToFit()
                .frame(width: 36, height: 36)
                .kingBreathingEffect(enabled: unlocked.hasKingBreathingEffect)
            laurelBranch(flip: true)
            Text(rankTitle)
                .font(.system(size: 19, weight: .heavy, design: .serif))
                .foregroundStyle(.white)
                .shadow(color: Color(red: 0.45, green: 0.65, blue: 1).opacity(0.75), radius: 8, y: 0)
                .shadow(color: .black.opacity(0.35), radius: 1, y: 1)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background {
            Capsule(style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.45, green: 0.70, blue: 0.95).opacity(0.38),
                            Color(red: 0.55, green: 0.80, blue: 1).opacity(0.28)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .background(.ultraThinMaterial, in: Capsule(style: .continuous))
        }
        .overlay {
            Capsule(style: .continuous)
                .strokeBorder(.white.opacity(0.45), lineWidth: 1)
        }
    }

    private func laurelBranch(flip: Bool) -> some View {
        HStack(spacing: -3) {
            ForEach(0..<5, id: \.self) { i in
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.22, green: 0.58, blue: 0.32),
                                Color(red: 0.42, green: 0.80, blue: 0.48)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 3, height: 8 + CGFloat(i) * 1.6)
                    .rotationEffect(.degrees(Double(i - 2) * 11))
            }
        }
        .scaleEffect(x: flip ? -1 : 1, y: 1)
    }
}

#Preview {
    ZStack {
        Color.blue.opacity(0.3)
        RankBadgeView()
    }
    .environmentObject(GameState())
}
