//
//  ExpeditionHeaderView.swift
//  mylifeos
//

import SwiftUI

struct ExpeditionHeaderView: View {
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "list.clipboard.fill")
                .font(.title2)
                .foregroundStyle(Color(red: 0.45, green: 0.30, blue: 0.18))
            VStack(alignment: .leading, spacing: 4) {
                Text("今日远征")
                    .font(.system(size: 17, weight: .heavy))
                    .foregroundStyle(AppTheme.titleGreen)
                Text("(AI根据你的主线“财务自由”推荐)")
                    .font(.system(size: 11))
                    .foregroundStyle(AppTheme.subtitleGray)
            }
            Spacer(minLength: 4)
            blimp
        }
    }

    private var blimp: some View {
        ZStack {
            Capsule()
                .fill(
                    LinearGradient(
                        colors: [Color.blue.opacity(0.9), Color(red: 0.88, green: 0.95, blue: 1)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(width: 56, height: 22)
                .overlay {
                    ForEach(0..<6, id: \.self) { i in
                        Rectangle()
                            .fill(Color.white.opacity(0.35))
                            .frame(width: 1)
                            .offset(x: CGFloat(i - 2) * 8)
                    }
                }
            Capsule()
                .fill(Color.white.opacity(0.85))
                .frame(width: 40, height: 8)
                .offset(y: 12)
            Rectangle()
                .fill(Color.gray.opacity(0.5))
                .frame(width: 1, height: 10)
                .offset(y: 20)
        }
        .frame(width: 58, height: 44)
    }
}

#Preview {
    ExpeditionHeaderView()
        .padding()
        .glassCard()
}
