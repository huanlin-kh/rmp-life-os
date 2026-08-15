//
//  AlliancePageContent.swift
//  mylifeos
//
//  联盟 tab：无顶栏；全屏底图 `2cb2` + 可纵向拖动的透明内容层；底栏由 GamePageContainer 提供。
//

import SwiftUI
import UIKit

struct AlliancePageContent: View {
    @Environment(\.applicationIntent) private var applicationIntent
    private var screenH: CGFloat { UIScreen.main.bounds.height }

    var body: some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text("身价榜 · 我的综合实力")
                    .font(.system(size: 17, weight: .heavy))
                Text(applicationIntent.actionGameState.scoreWealthModule.wealthFormula)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
                Text("\(applicationIntent.actionGameState.userStats.wealth)")
                    .font(.system(size: 34, weight: .black))
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)

            // 略高出一屏，保证 ScrollView 能吃到纵向拖动手势，插画上移即可看到更多风景
            Color.clear
                .frame(maxWidth: .infinity)
                .frame(minHeight: screenH * 1.25)
        }
        .frame(maxWidth: .infinity)
    }
}

#if DEBUG
#Preview("Alliance") {
    struct H: View {
        @State private var tab = MainTab.alliance
        var body: some View {
            GamePageContainer(fullBackgroundName: "2cb2", selectedTab: $tab) {
                AlliancePageContent()
            }
            .environmentObject(GameState())
        }
    }
    return H()
}
#endif
