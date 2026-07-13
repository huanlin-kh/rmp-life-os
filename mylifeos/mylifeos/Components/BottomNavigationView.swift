//
//  BottomNavigationView.swift
//  mylifeos
//
//  五键：蓝图 / 认知 / 行动 / 荣耀 / 基地
//

import SwiftUI

struct BottomNavigationView: View {
    @Binding var selected: MainTab
    private let visibleTabs: [MainTab] = [.blueprint, .insight, .action, .honor, .base]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(visibleTabs) { tab in
                let on = selected == tab
                Button {
                    print("点击了\(tab.title)按钮")
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                        selected = tab
                    }
                } label: {
                    VStack(spacing: 3) {
                        tabIconView(tab, selected: on)
                        Text(tab.title)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(on ? tabTitleColor(tab) : Color(red: 0.45, green: 0.48, blue: 0.52))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 4)
                    .background {
                        if on {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(tabSelectionFill(tab))
                        }
                    }
                    .scaleEffect(on ? 1.03 : 1.0)
                }
                .buttonStyle(TabPressStyle())
            }
        }
        .frame(height: 74)
        .padding(.horizontal, 12)
        .background {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color(red: 0.98, green: 0.97, blue: 0.94))
                .shadow(color: .black.opacity(0.22), radius: 10, y: 3)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(Color(red: 0.86, green: 0.84, blue: 0.78), lineWidth: 1)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 6)
    }

    @ViewBuilder
    private func tabIconView(_ tab: MainTab, selected on: Bool) -> some View {
        if tab == .base {
            Text("🏠")
                .font(.system(size: 20))
                .frame(width: 23, height: 23)
                .opacity(on ? 1.0 : 0.72)
        } else {
            Image(tabIconAsset(tab))
                .resizable()
                .scaledToFit()
                .frame(width: 23, height: 23)
                .opacity(on ? 1.0 : 0.72)
        }
    }

    private func tabIconAsset(_ tab: MainTab) -> String {
        switch tab {
        case .blueprint:
            return "77e09f99"
        case .insight:
            return "92c58f18"
        case .action:
            return "99dac63c"
        case .honor:
            return "7700321d"
        case .alliance:
            return "eba576f6"
        case .base:
            return "lantutab"
        }
    }

    private func tabSelectionFill(_ tab: MainTab) -> Color {
        switch tab {
        case .base:
            return Color(red: 0.98, green: 0.90, blue: 0.72)
        default:
            return Color(red: 0.96, green: 0.94, blue: 0.88)
        }
    }

    private func tabTitleColor(_ tab: MainTab) -> Color {
        switch tab {
        case .blueprint, .insight:
            return Color(red: 0.17, green: 0.45, blue: 0.60)
        case .action, .honor, .base:
            return Color(red: 0.31, green: 0.23, blue: 0.20)
        case .alliance:
            return Color(red: 0.69, green: 0.20, blue: 0.29)
        }
    }
}

private struct TabPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1.0)
            .opacity(configuration.isPressed ? 0.9 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

#Preview {
    struct Wrap: View {
        @State var t: MainTab = .insight
        var body: some View {
            ZStack(alignment: .bottom) {
                Color.blue.opacity(0.2)
                BottomNavigationView(selected: $t)
            }
        }
    }
    return Wrap()
        .environmentObject(GameState())
}
