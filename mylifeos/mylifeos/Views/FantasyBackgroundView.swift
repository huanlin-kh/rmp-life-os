//
//  FantasyBackgroundView.swift
//  mylifeos
//
//  分层：蓝天、柔云、悬浮绿星/岛、前景草坡与小黄花
//

import SwiftUI

struct FantasyBackgroundView: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack {
                skyGradient
                cloudsLayer(width: w, height: h)
                floatingPlanet(size: min(w * 0.98, 420), top: h * 0.05)
                bottomMeadow(height: h * 0.32)
                flowerDots(width: w, height: h)
            }
            .frame(width: w, height: h)
            .ignoresSafeArea()
        }
    }

    private var skyGradient: some View {
        LinearGradient(
            colors: [
                Color(red: 0.53, green: 0.81, blue: 0.98),
                Color(red: 0.68, green: 0.90, blue: 0.98),
                Color(red: 0.78, green: 0.94, blue: 0.90),
                Color(red: 0.55, green: 0.88, blue: 0.65)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    private func cloudsLayer(width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            cloudBlob(x: -width * 0.05, y: height * 0.08, w: width * 0.45, scale: 1.0)
            cloudBlob(x: width * 0.42, y: height * 0.10, w: width * 0.42, scale: 0.85)
            cloudBlob(x: width * 0.12, y: height * 0.04, w: width * 0.22, scale: 0.5)
        }
    }

    private func cloudBlob(x: CGFloat, y: CGFloat, w: CGFloat, scale: CGFloat) -> some View {
        Ellipse()
            .fill(Color.white.opacity(0.48))
            .frame(width: w, height: w * 0.28 * scale)
            .blur(radius: 18)
            .offset(x: x, y: y)
    }

    private func floatingPlanet(size: CGFloat, top: CGFloat) -> some View {
        ZStack {
            Ellipse()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(red: 0.65, green: 0.92, blue: 0.65),
                            Color(red: 0.28, green: 0.65, blue: 0.38),
                            Color(red: 0.08, green: 0.35, blue: 0.22)
                        ],
                        center: .init(x: 0.35, y: 0.28),
                        startRadius: 0,
                        endRadius: size * 0.55
                    )
                )
                .frame(width: size, height: size * 0.68)
                .shadow(color: .black.opacity(0.18), radius: 28, y: 18)
                .offset(y: top)
            Ellipse()
                .fill(Color.white.opacity(0.12))
                .frame(width: size * 0.2, height: size * 0.08)
                .offset(x: size * 0.12, y: top - size * 0.08)
                .blur(radius: 4)
            // 简笔「树」占位
            HStack(spacing: 4) {
                ForEach(0..<5, id: \.self) { i in
                    Capsule()
                        .fill(Color(red: 0.05, green: 0.35, blue: 0.20).opacity(0.35))
                        .frame(width: 5, height: 16 + CGFloat(i % 3) * 4)
                }
            }
            .offset(x: -size * 0.08, y: top + size * 0.06)
        }
        .frame(maxWidth: .infinity)
    }

    private func bottomMeadow(height: CGFloat) -> some View {
        VStack {
            Spacer()
            LinearGradient(
                colors: [
                    Color.green.opacity(0),
                    Color(red: 0.45, green: 0.78, blue: 0.45).opacity(0.55),
                    Color(red: 0.32, green: 0.62, blue: 0.32).opacity(0.92)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: height)
        }
    }

    private func flowerDots(width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            ForEach(0..<12, id: \.self) { i in
                Circle()
                    .fill(Color(red: 1, green: 0.92, blue: 0.35).opacity(0.9))
                    .frame(width: 4, height: 4)
                    .offset(
                        x: CGFloat(i * 31 % Int(max(width, 1))) - width * 0.35,
                        y: height * 0.48 + CGFloat(i % 4) * 6
                    )
            }
        }
    }
}

#Preview {
    FantasyBackgroundView()
}
