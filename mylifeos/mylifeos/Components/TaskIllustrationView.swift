//
//  TaskIllustrationView.swift
//  mylifeos
//
//  右侧插画：剪贴板草地 / 蓝顶小屋 / 箭靶（纯 SwiftUI 形状，可换 Asset）
//

import SwiftUI
import UIKit

struct TaskIllustrationView: View {
    let kind: TaskIllustration
    /// 右侧插画占位边长（远征列表与预览可调大）。
    var sideLength: CGFloat = 76

    var body: some View {
        Group {
            switch kind {
            case .clipboardInField:
                clipboardInField
            case .cottageHill:
                cottageHill
            case .archeryTarget:
                archeryTarget
            case .asset(let name):
                assetIllustration(named: name)
            }
        }
        .frame(width: sideLength, height: sideLength)
    }

    @ViewBuilder
    private func assetIllustration(named name: String) -> some View {
        if UIImage(named: name) != nil {
            Image(name)
                .renderingMode(.original)
                .interpolation(.high)
                .resizable()
                .scaledToFit()
        } else {
            Color.clear
        }
    }

    private var clipboardInField: some View {
        ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(Color(red: 0.55, green: 0.36, blue: 0.20))
                .frame(width: 44, height: 52)
                .overlay(alignment: .top) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color(red: 0.35, green: 0.22, blue: 0.12))
                        .frame(width: 26, height: 6)
                        .offset(y: -4)
                }
            ZStack {
                Circle()
                    .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                    .frame(width: 22, height: 22)
                Path { p in
                    p.move(to: CGPoint(x: 33, y: 22))
                    p.addArc(center: CGPoint(x: 22, y: 22), radius: 11, startAngle: .degrees(-90), endAngle: .degrees(0), clockwise: false)
                    p.closeSubpath()
                }
                .fill(AppTheme.actionBlue.opacity(0.85))
                Path { p in
                    p.move(to: CGPoint(x: 11, y: 22))
                    p.addArc(center: CGPoint(x: 22, y: 22), radius: 11, startAngle: .degrees(180), endAngle: .degrees(-90), clockwise: false)
                    p.closeSubpath()
                }
                .fill(Color.green.opacity(0.55))
            }
            .offset(y: -6)
            Ellipse()
                .fill(Color.green.opacity(0.45))
                .frame(width: 64, height: 14)
                .offset(y: 22)
        }
    }

    private var cottageHill: some View {
        ZStack(alignment: .bottom) {
            Ellipse()
                .fill(Color.green.opacity(0.5))
                .frame(width: 72, height: 18)
                .offset(y: 10)
            Path { p in
                p.move(to: CGPoint(x: 10, y: 52))
                p.addLine(to: CGPoint(x: 38, y: 22))
                p.addLine(to: CGPoint(x: 66, y: 52))
                p.closeSubpath()
            }
            .fill(Color(red: 0.45, green: 0.55, blue: 0.95))
            RoundedRectangle(cornerRadius: 2)
                .fill(Color(red: 0.12, green: 0.25, blue: 0.55))
                .frame(width: 12, height: 16)
                .offset(y: -4)
            RoundedRectangle(cornerRadius: 1)
                .fill(Color.cyan.opacity(0.5))
                .frame(width: 8, height: 6)
                .offset(x: 14, y: -8)
        }
    }

    private var archeryTarget: some View {
        ZStack {
            ForEach(0..<4, id: \.self) { i in
                Circle()
                    .stroke(Color.red.opacity(1 - Double(i) * 0.18), lineWidth: 2)
                    .frame(width: CGFloat(52 - i * 12), height: CGFloat(52 - i * 12))
            }
            Circle()
                .fill(Color.red.opacity(0.85))
                .frame(width: 8, height: 8)
            Path { p in
                p.move(to: CGPoint(x: 4, y: 8))
                p.addLine(to: CGPoint(x: 30, y: 28))
            }
            .stroke(Color.brown, lineWidth: 1.2)
            Path { p in
                p.move(to: CGPoint(x: 72, y: 18))
                p.addLine(to: CGPoint(x: 40, y: 30))
            }
            .stroke(Color.brown.opacity(0.8), lineWidth: 1)
        }
    }
}

#Preview {
    HStack {
        TaskIllustrationView(kind: .clipboardInField)
        TaskIllustrationView(kind: .cottageHill)
        TaskIllustrationView(kind: .archeryTarget)
        TaskIllustrationView(kind: .asset("6b4a2"))
    }
}
