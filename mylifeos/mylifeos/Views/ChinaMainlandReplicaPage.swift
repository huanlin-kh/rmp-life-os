//
//  ChinaMainlandReplicaPage.swift
//  mylifeos
//
//  中国大陆横屏探索页，按 1774 × 887 参考稿布局。
//

import SwiftUI

private enum ChinaMapUI {
    static let referenceWidth: CGFloat = 1774
    static let referenceHeight: CGFloat = 887
    static let navy = Color(red: 0.01, green: 0.17, blue: 0.31)
    static let ocean = Color(red: 0.00, green: 0.32, blue: 0.62)
    static let panel = Color(red: 0.00, green: 0.27, blue: 0.50)
    static let cyan = Color(red: 0.10, green: 0.68, blue: 0.96)
}

private struct ChinaMetric: Identifiable {
    let title: String
    let value: String
    let icon: String
    let tint: Color

    var id: String { title }
}

private struct ChinaDomain: Identifiable {
    let title: String
    let value: String
    let icon: String
    let tint: Color

    var id: String { title }
}

private struct ChinaFocus: Identifiable {
    let title: String
    let icon: String
    let tint: Color

    var id: String { title }
}

struct ChinaMainlandReplicaPage: View {
    let onDismiss: () -> Void

    private let metrics = [
        ChinaMetric(title: "探索进度", value: "18%", icon: "◒", tint: .green),
        ChinaMetric(title: "已解锁城市", value: "6 / 34", icon: "mappin.circle.fill", tint: .cyan),
        ChinaMetric(title: "发展机会", value: "23", icon: "star.fill", tint: .yellow),
        ChinaMetric(title: "知识碎片", value: "68", icon: "◆", tint: .cyan),
    ]

    private let domains = [
        ChinaDomain(title: "科技创新", value: "32%", icon: "atom", tint: .blue),
        ChinaDomain(title: "先进制造", value: "18%", icon: "gearshape.fill", tint: .green),
        ChinaDomain(title: "金融发展", value: "12%", icon: "banknote.fill", tint: .orange),
        ChinaDomain(title: "文化观察", value: "25%", icon: "book.closed.fill", tint: .purple),
        ChinaDomain(title: "医疗健康", value: "14%", icon: "heart.text.square.fill", tint: .red),
    ]

    private let focuses = [
        ChinaFocus(title: "AI产业爆发", icon: "brain.head.profile", tint: .purple),
        ChinaFocus(title: "新能源转型", icon: "leaf.fill", tint: .green),
        ChinaFocus(title: "银发经济崛起", icon: "person.3.fill", tint: .orange),
        ChinaFocus(title: "企业数字转型", icon: "building.2.fill", tint: .blue),
    ]

    var body: some View {
        GeometryReader { geo in
            let scale = min(
                geo.size.width / ChinaMapUI.referenceWidth,
                geo.size.height / ChinaMapUI.referenceHeight
            )

            ZStack {
                referenceBackground(width: geo.size.width, height: geo.size.height)
                Color(red: 0.00, green: 0.32, blue: 0.62).opacity(0.10)

                referenceLayout
                    .frame(width: ChinaMapUI.referenceWidth, height: ChinaMapUI.referenceHeight)
                    .scaleEffect(scale)
                    .frame(width: geo.size.width, height: geo.size.height)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .ignoresSafeArea()
        }
        .statusBarHidden(true)
        .ignoresSafeArea()
        .onAppear {
            WorldMapOrientationController.requestLandscape()
        }
    }

    private var referenceLayout: some View {
        ZStack(alignment: .topLeading) {
            topBar
            sideMenu
                .position(x: 86, y: 417)
            countryHeader
                .position(x: 431, y: 211)
            metricStrip
                .position(x: 1066, y: 151)
            focusPanel
                .position(x: 330, y: 677)
            locationPanel
                .position(x: 1600, y: 260)
            domainPanel
                .position(x: 1607, y: 674)

            cityLabel("北京", x: 990, y: 335)
            cityLabel("北京", x: 1321, y: 412)
            cityLabel("成都", x: 638, y: 508)
            cityLabel("武汉", x: 953, y: 526)
            cityLabel("杭州", x: 1246, y: 548)
            cityLabel("杭州", x: 1144, y: 702)
            cityLabel("广州", x: 868, y: 765)
        }
        .clipped()
    }

    private func referenceBackground(width: CGFloat, height: CGFloat) -> some View {
        Image("fa63")
            .renderingMode(.original)
            .resizable()
            .scaledToFill()
            .frame(width: width, height: height)
            .clipped()
    }

    private var topBar: some View {
        ZStack(alignment: .leading) {
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            ChinaMapUI.ocean.opacity(0.72),
                            ChinaMapUI.ocean.opacity(0.38),
                            Color.clear,
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: ChinaMapUI.referenceWidth, height: 80)

            HStack(spacing: 12) {
                Text("🌍")
                    .font(.system(size: 43))
                    .frame(width: 62, height: 62)
                    .background(Circle().fill(Color.white.opacity(0.18)))
                    .overlay(Circle().stroke(Color.white.opacity(0.58), lineWidth: 1.5))
                VStack(alignment: .leading, spacing: 2) {
                    Text("地球 online")
                        .font(.system(size: 24, weight: .bold))
                    Text("探索世界，发现机会，定位自己")
                        .font(.system(size: 14, weight: .medium))
                }
            }
            .foregroundStyle(.white)
            .offset(x: 27, y: 8)

            HStack(spacing: 31) {
                resource("💎", "12.8K")
                resource("🪙", "3560")
                resource("⚡", "86/120")
                Text("＋").font(.system(size: 25, weight: .medium))
                Image(systemName: "bell.fill")
                    .font(.system(size: 23))
                    .overlay(alignment: .topTrailing) {
                        Circle().fill(.red).frame(width: 8, height: 8)
                    }
                Text("👩🏻")
                    .font(.system(size: 37))
                    .frame(width: 53, height: 53)
                    .background(Circle().fill(Color.orange.opacity(0.62)))
                    .overlay(Circle().stroke(Color.white.opacity(0.7), lineWidth: 2))
                Text("Lv.28")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Color.yellow)
            }
            .foregroundStyle(.white)
            .offset(x: 1070, y: 14)
        }
        .frame(width: ChinaMapUI.referenceWidth, height: 80, alignment: .topLeading)
    }

    private func resource(_ icon: String, _ value: String) -> some View {
        HStack(spacing: 7) {
            Text(icon).font(.system(size: 25))
            Text(value).font(.system(size: 17, weight: .bold))
        }
    }

    private var countryHeader: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack(spacing: 10) {
                Text("世界探索地图")
                Image(systemName: "chevron.right")
                Text("中国大陆")
                Image(systemName: "info.circle.fill")
                    .font(.system(size: 17))
            }
            .font(.system(size: 22, weight: .bold))

            HStack(spacing: 10) {
                Text("🇨🇳").font(.system(size: 37))
                Text("中国大陆")
                    .font(.system(size: 40, weight: .bold))
                Text("已解锁")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.green)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(RoundedRectangle(cornerRadius: 5).fill(Color.green.opacity(0.16)))
            }

            Text("毅力文明与璀璨创新交织的土地，\n14亿人的巨大市场，正在创造无限可能。")
                .font(.system(size: 17, weight: .medium))
                .lineSpacing(7)

            Button {} label: {
                Label("文明档案", systemImage: "book.closed.fill")
                    .font(.system(size: 17, weight: .bold))
                    .padding(.horizontal, 18)
                    .frame(height: 48)
                    .background(RoundedRectangle(cornerRadius: 8).fill(ChinaMapUI.panel.opacity(0.92)))
                    .overlay(alignment: .trailing) {
                        Image(systemName: "chevron.right").padding(.trailing, 12)
                    }
            }
            .buttonStyle(.plain)
        }
        .foregroundStyle(.white)
        .frame(width: 505, height: 260, alignment: .topLeading)
    }

    private var metricStrip: some View {
        HStack(spacing: 10) {
            ForEach(metrics) { metric in
                HStack(spacing: 12) {
                    Group {
                        if metric.icon.count == 1 {
                            Text(metric.icon)
                        } else {
                            Image(systemName: metric.icon)
                        }
                    }
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(metric.tint)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(metric.title).font(.system(size: 15, weight: .semibold))
                        Text(metric.value).font(.system(size: 25, weight: .medium))
                    }
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 17)
                .frame(width: 166, height: 82, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 10).fill(ChinaMapUI.panel.opacity(0.88)))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.10), lineWidth: 1))
            }
        }
    }

    private var sideMenu: some View {
        VStack(spacing: 0) {
            sideButton("世界事件", "globe.asia.australia.fill", action: onDismiss)
            sideButton("理解变化", "scope", badge: "NEW")
            sideButton("世界规律", "location.circle.fill")
            sideButton("关系网络", "hexagon.fill")
            sideButton("我的世界位置", "shippingbox.fill")
            sideButton("我的判断预测", "circle.hexagongrid.fill")
            sideButton("行动反馈", "ellipsis")
        }
        .frame(width: 116)
        .background(RoundedRectangle(cornerRadius: 12).fill(ChinaMapUI.panel.opacity(0.90)))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func sideButton(
        _ title: String,
        _ icon: String,
        badge: String? = nil,
        action: @escaping () -> Void = {}
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 29, weight: .semibold))
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
            }
            .foregroundStyle(.white)
            .frame(width: 116, height: 86)
            .overlay(alignment: .topTrailing) {
                if let badge {
                    Text(badge)
                        .font(.system(size: 9, weight: .black))
                        .padding(.horizontal, 4)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(.red))
                        .offset(x: -4, y: 6)
                }
            }
            .overlay(alignment: .bottom) {
                Rectangle().fill(Color.white.opacity(0.10)).frame(height: 1)
            }
        }
        .buttonStyle(.plain)
    }

    private var focusPanel: some View {
        VStack(spacing: 0) {
            panelTitle("🔥 国家推荐焦点", trailing: "更多 ›")
            ForEach(focuses) { focus in
                HStack(spacing: 13) {
                    Image(systemName: focus.icon)
                        .font(.system(size: 21, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .background(RoundedRectangle(cornerRadius: 9).fill(focus.tint))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(focus.title).font(.system(size: 16, weight: .bold))
                        Text("★★★★★").font(.system(size: 13, weight: .bold)).foregroundStyle(.yellow)
                    }
                    Spacer()
                    Image(systemName: "arrow.up")
                        .font(.system(size: 23, weight: .black))
                        .foregroundStyle(.orange)
                }
                .padding(.horizontal, 17)
                .frame(height: 65)
            }
        }
        .foregroundStyle(.white)
        .frame(width: 304, height: 356)
        .background(panelBackground)
    }

    private var locationPanel: some View {
        VStack(alignment: .leading, spacing: 13) {
            panelTitle("我的位置", trailing: "›")
            Text("深圳 · 南山区")
                .font(.system(size: 19, weight: .bold))
            Divider().overlay(Color.white.opacity(0.25))
            Text("探索方向")
                .font(.system(size: 16, weight: .medium))
            HStack {
                Text("创业机会").font(.system(size: 18, weight: .bold))
                Spacer()
                Text("40%").foregroundStyle(.green).font(.system(size: 17, weight: .bold))
            }
            Spacer()
            Text("下一站：杭州")
                .font(.system(size: 17, weight: .bold))
        }
        .foregroundStyle(.white)
        .padding(18)
        .frame(width: 284, height: 252)
        .background(panelBackground)
    }

    private var domainPanel: some View {
        VStack(spacing: 0) {
            panelTitle("可探索领域", trailing: "更多 ›")
            ForEach(domains) { domain in
                HStack(spacing: 13) {
                    Image(systemName: domain.icon)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(Circle().fill(domain.tint))
                    Text(domain.title).font(.system(size: 16, weight: .bold))
                    Spacer()
                    Text(domain.value).font(.system(size: 14, weight: .bold))
                }
                .padding(.horizontal, 17)
                .frame(height: 59)
            }
        }
        .foregroundStyle(.white)
        .frame(width: 270, height: 364)
        .background(panelBackground)
    }

    private func panelTitle(_ title: String, trailing: String) -> some View {
        HStack {
            Text(title).font(.system(size: 17, weight: .bold))
            Spacer()
            Text(trailing).font(.system(size: 14, weight: .semibold))
        }
        .padding(.horizontal, 17)
        .frame(height: 54)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color.white.opacity(0.14)).frame(height: 1)
        }
    }

    private var panelBackground: some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(ChinaMapUI.panel.opacity(0.88))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(ChinaMapUI.cyan.opacity(0.42), lineWidth: 1.5))
            .shadow(color: ChinaMapUI.navy.opacity(0.35), radius: 12, y: 5)
    }

    private func cityLabel(_ name: String, x: CGFloat, y: CGFloat) -> some View {
        Text(name)
            .font(.system(size: 27, weight: .bold))
            .foregroundStyle(.white)
            .frame(minWidth: 130, minHeight: 62)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(ChinaMapUI.navy.opacity(0.90))
                    .shadow(color: Color.black.opacity(0.22), radius: 7, y: 3)
            )
            .position(x: x, y: y)
    }
}

#if DEBUG
#Preview("China Mainland Landscape", traits: .landscapeLeft) {
    ChinaMainlandReplicaPage(onDismiss: {})
}
#endif
