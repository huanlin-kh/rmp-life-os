//
//  SeaBreezeShopPageLayout.swift
//  mylifeos
//
//  海风商店 — 设计稿 473pt 基准一比一（基地「商城」入口打开）。
//  顶图 b8e；精选 a26；商品 c06/882/94e/c67f、c8a/4b15/996/79a、d35/17b/10fd/2f72
//

import Combine
import SwiftUI
import UIKit

// MARK: - Tokens

private enum SP {
    static func scale(_ w: CGFloat) -> CGFloat { GamePageTypography.scale(for: w) }

    static let primary = Color(red: 0x4A / 255, green: 0x90 / 255, blue: 0xE2 / 255)
    static let primaryDeep = Color(red: 0x2E / 255, green: 0x6B / 255, blue: 0xB8 / 255)
    static let ink = Color(red: 0x1A / 255, green: 0x3A / 255, blue: 0x5C / 255)
    static let inkSoft = Color(red: 0x4A / 255, green: 0x6A / 255, blue: 0x88 / 255)
    static let muted = Color(red: 0x7A / 255, green: 0x8E / 255, blue: 0xA8 / 255)
    static let cardFill = Color(red: 0xF5 / 255, green: 0xF0 / 255, blue: 0xE6 / 255)
    static let panelFill = Color(red: 0xFA / 255, green: 0xF7 / 255, blue: 0xF2 / 255)
    static let orangeTag = Color(red: 0xF5 / 255, green: 0x7A / 255, blue: 0x18 / 255)
    static let discountRed = Color(red: 0xE8 / 255, green: 0x3A / 255, blue: 0x2A / 255)
    static let priceBorder = Color(red: 0xE8 / 255, green: 0xA8 / 255, blue: 0x48 / 255)
    static let pointsFill = Color(red: 0xF8 / 255, green: 0xF4 / 255, blue: 0xEC / 255)

    static let pagePad: CGFloat = 12
    static let headerH: CGFloat = 200
    static let sidebarW: CGFloat = 72
}

// MARK: - Models

private enum ShopCategory: String, CaseIterable, Identifiable {
    case recommended = "推荐"
    case cabin = "小屋装饰"
    case landscape = "海岛景观"
    case pet = "宠物用品"
    case functional = "功能道具"
    case avatar = "头像框"
    case medal = "称号勋章"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .recommended: return "star.fill"
        case .cabin: return "house.fill"
        case .landscape: return "tree.fill"
        case .pet: return "pawprint.fill"
        case .functional: return "flask.fill"
        case .avatar: return "person.crop.square"
        case .medal: return "shield.fill"
        }
    }
}

private struct ShopProduct: Identifiable {
    let id: String
    let name: String
    let price: Int
    let originalPrice: Int?
    let asset: String
    let tag: String?
    let discount: String?
    let dailyLimit: String?

    static let recommended: [ShopProduct] = [
        ShopProduct(id: "r1", name: "海蓝贝壳台灯", price: 2880, originalPrice: nil, asset: "c06", tag: "新品", discount: nil, dailyLimit: nil),
        ShopProduct(id: "r2", name: "原木书架", price: 1680, originalPrice: nil, asset: "882", tag: nil, discount: nil, dailyLimit: nil),
        ShopProduct(id: "r3", name: "海风沙发", price: 2450, originalPrice: nil, asset: "94e", tag: nil, discount: nil, dailyLimit: nil),
        ShopProduct(id: "r4", name: "圆形海景窗", price: 1980, originalPrice: nil, asset: "c67f", tag: nil, discount: nil, dailyLimit: nil),
    ]

    static let daily: [ShopProduct] = [
        ShopProduct(id: "d1", name: "椰树盆栽", price: 720, originalPrice: 900, asset: "c8a", tag: nil, discount: "-20%", dailyLimit: "每日限购 1/1"),
        ShopProduct(id: "d2", name: "海星挂饰", price: 640, originalPrice: 800, asset: "4b15", tag: nil, discount: "-20%", dailyLimit: "每日限购 1/1"),
        ShopProduct(id: "d3", name: "贝壳风铃", price: 560, originalPrice: 700, asset: "996", tag: nil, discount: "-30%", dailyLimit: "每日限购 1/1"),
        ShopProduct(id: "d4", name: "海岛挂画", price: 480, originalPrice: 600, asset: "79a", tag: nil, discount: "-20%", dailyLimit: "每日限购 1/1"),
    ]

    static let hot: [ShopProduct] = [
        ShopProduct(id: "h1", name: "迷你灯塔", price: 3200, originalPrice: nil, asset: "d35", tag: nil, discount: nil, dailyLimit: nil),
        ShopProduct(id: "h2", name: "木质露台", price: 2100, originalPrice: nil, asset: "17b", tag: nil, discount: nil, dailyLimit: nil),
        ShopProduct(id: "h3", name: "吊篮椅", price: 1680, originalPrice: nil, asset: "10fd", tag: nil, discount: nil, dailyLimit: nil),
        ShopProduct(id: "h4", name: "海滩吧台", price: 2880, originalPrice: nil, asset: "2f72", tag: nil, discount: nil, dailyLimit: nil),
    ]
}

private enum ShopBottomTab: String, CaseIterable, Identifiable {
    case shop = "海风商店"
    case records = "兑换记录"
    case favorites = "我的收藏"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .shop: return "storefront.fill"
        case .records: return "doc.text.fill"
        case .favorites: return "star.fill"
        }
    }
}

// MARK: - Page

struct SeaBreezeShopPageView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.applicationIntent) private var applicationIntent
    private var totalCoins: Int { applicationIntent.productionFlowViewState.totalCoins }
    private var totalGems: Int { applicationIntent.productionFlowViewState.totalGems }
    private var seaBreezePoints: Int { applicationIntent.productionFlowViewState.seaBreezePoints }

    @State private var selectedCategory: ShopCategory = .recommended
    @State private var selectedBottomTab: ShopBottomTab = .shop
    @State private var refreshCountdown: TimeInterval = 18_512

    private let refreshTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        GeometryReader { geo in
            let s = SP.scale(geo.size.width)
            let headerH = SP.headerH * s

            ZStack(alignment: .top) {
                Color(SP.panelFill).ignoresSafeArea()

                VStack(spacing: 0) {
                    ZStack(alignment: .top) {
                        shopHeaderBackground(scale: s, height: headerH + AppSafeAreaInset.keyWindowTop() + 8 * s)
                        headerOverlay(scale: s)
                            .padding(.top, AppSafeAreaInset.keyWindowTop() + 4 * s)
                    }
                    .frame(height: headerH + AppSafeAreaInset.keyWindowTop())

                    mainPanel(scale: s)

                    bottomBar(scale: s)
                        .padding(.bottom, max(AppSafeAreaInset.keyWindowBottom(), 4))
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
        .onReceive(refreshTimer) { _ in
            if refreshCountdown > 0 { refreshCountdown -= 1 }
        }
    }

    // MARK: Header（b8e）

    private func shopHeaderBackground(scale s: CGFloat, height: CGFloat) -> some View {
        Group {
            if UIImage(named: "b8e") != nil {
                Image("b8e")
                    .resizable()
                    .scaledToFill()
            } else {
                LinearGradient(
                    colors: [Color(red: 0.45, green: 0.78, blue: 0.96), Color(red: 0.62, green: 0.86, blue: 0.98)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
        .frame(width: UIScreen.main.bounds.width, height: height)
        .clipped()
    }

    private func headerOverlay(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 8 * s) {
                VStack(alignment: .leading, spacing: 8 * s) {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.left")
                            .gameFont(.subtitle, scale: s)
                            .foregroundStyle(SP.primaryDeep)
                            .frame(width: 38 * s, height: 38 * s)
                            .background(Circle().fill(Color.white.opacity(0.95)))
                            .shadow(color: .black.opacity(0.1), radius: 4 * s, y: 2 * s)
                    }
                    .buttonStyle(.plain)

                    titleBlock(scale: s)
                }

                Spacer(minLength: 0)

                HStack(spacing: 6 * s) {
                    currencyCapsule(scale: s, asset: "628", value: formattedNumber(totalCoins))
                    currencyCapsule(scale: s, asset: "dcfc", value: formattedNumber(totalGems), showsPlus: true)
                }
                .padding(.top, 2 * s)
            }
            .padding(.horizontal, SP.pagePad * s)
            .padding(.top, 4 * s)

            Spacer(minLength: 0)

            HStack(alignment: .bottom) {
                dailyRefreshBubble(scale: s)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, SP.pagePad * s)
            .padding(.bottom, 22 * s)
        }
        .frame(height: SP.headerH * s, alignment: .topLeading)
    }

    /// 标题固定在页面顶部左侧（非居中）
    private func titleBlock(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 4 * s) {
            HStack(spacing: 6 * s) {
                Image(systemName: "sparkle")
                    .gameFont(.chip, scale: s)
                    .foregroundStyle(.white.opacity(0.92))
                Text("海风商店")
                    .font(.system(size: 30 * s, weight: .heavy))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.18), radius: 2, y: 1)
                Image(systemName: "sparkle")
                    .gameFont(.chip, scale: s)
                    .foregroundStyle(.white.opacity(0.92))
            }
            Text("用金币兑换小屋装饰和海岛好物")
                .gameFont(.hint, scale: s)
                .foregroundStyle(.white.opacity(0.9))
                .multilineTextAlignment(.leading)
        }
    }

    private func dailyRefreshBubble(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 4 * s) {
            HStack(spacing: 6 * s) {
                Text("每日刷新")
                    .gameFont(.chip, scale: s)
                    .foregroundStyle(SP.ink)
                Text(refreshTimeText)
                    .gameFont(.chip, scale: s)
                    .foregroundStyle(SP.primary)
                    .monospacedDigit()
                Button {} label: {
                    Image(systemName: "arrow.clockwise")
                        .gameFont(.chip, scale: s)
                        .foregroundStyle(SP.primary)
                        .frame(width: 24 * s, height: 24 * s)
                        .background(Circle().fill(Color(red: 0.91, green: 0.96, blue: 1.0)))
                }
                .buttonStyle(.plain)
            }
            Text("每日0点刷新商品 部分商品限时出售哦~")
                .font(.system(size: 9 * s, weight: .medium))
                .foregroundStyle(SP.muted)
                .lineLimit(2)
        }
        .padding(.horizontal, 12 * s)
        .padding(.vertical, 10 * s)
        .frame(maxWidth: 210 * s, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                .fill(Color.white.opacity(0.94))
                .shadow(color: .black.opacity(0.08), radius: 6 * s, y: 3 * s)
        )
    }

    private var refreshTimeText: String {
        let t = max(0, Int(refreshCountdown))
        let h = t / 3600
        let m = (t % 3600) / 60
        let sec = t % 60
        return String(format: "%02d:%02d:%02d", h, m, sec)
    }

    private func currencyCapsule(scale s: CGFloat, asset: String, value: String, showsPlus: Bool = false) -> some View {
        HStack(spacing: 4 * s) {
            shopAsset(asset, size: 15 * s)
            Text(value)
                .gameFont(.chip, scale: s)
                .foregroundStyle(SP.ink)
            if showsPlus {
                Text("+")
                    .gameFont(.micro, scale: s)
                    .foregroundStyle(.white)
                    .frame(width: 17 * s, height: 17 * s)
                    .background(Circle().fill(SP.primary))
            }
        }
        .padding(.horizontal, 8 * s)
        .padding(.vertical, 5 * s)
        .background(
            Capsule()
                .fill(Color.black.opacity(0.22))
                .overlay(Capsule().fill(Color.white.opacity(0.14)))
        )
    }

    // MARK: Main panel

    private func mainPanel(scale s: CGFloat) -> some View {
        HStack(alignment: .top, spacing: 0) {
            categorySidebar(scale: s)
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14 * s) {
                    featuredBanner(scale: s)
                    productSection(scale: s, title: "推荐商品", products: ShopProduct.recommended, showsRefresh: false)
                    productSection(scale: s, title: "每日特惠", products: ShopProduct.daily, showsRefresh: true)
                    productSection(scale: s, title: "热门商品", products: ShopProduct.hot, showsRefresh: false)
                }
                .padding(.horizontal, 10 * s)
                .padding(.top, 14 * s)
                .padding(.bottom, 20 * s)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 22 * s, style: .continuous)
                .fill(SP.panelFill)
                .shadow(color: .black.opacity(0.06), radius: 8 * s, y: -2 * s)
        )
        .padding(.top, -16 * s)
    }

    private func categorySidebar(scale s: CGFloat) -> some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 2 * s) {
                ForEach(ShopCategory.allCases) { cat in
                    let on = selectedCategory == cat
                    Button {
                        withAnimation(.easeOut(duration: 0.18)) { selectedCategory = cat }
                    } label: {
                        HStack(spacing: 0) {
                            if on {
                                RoundedRectangle(cornerRadius: 2 * s)
                                    .fill(SP.primary)
                                    .frame(width: 3 * s, height: 28 * s)
                            }
                            VStack(spacing: 4 * s) {
                                Image(systemName: cat.icon)
                                    .gameFont(.subtitle, scale: s)
                                    .foregroundStyle(on ? SP.primary : SP.muted)
                                Text(cat.rawValue)
                                    .font(.system(size: 9 * s, weight: .heavy))
                                    .foregroundStyle(on ? SP.primary : SP.inkSoft)
                                    .multilineTextAlignment(.center)
                                    .lineLimit(2)
                                    .minimumScaleFactor(0.8)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10 * s)
                            .padding(.horizontal, 4 * s)
                            .background {
                                if on {
                                    RoundedRectangle(cornerRadius: 10 * s, style: .continuous)
                                        .fill(Color(red: 0.90, green: 0.96, blue: 1.0))
                                }
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 12 * s)
        }
        .frame(width: SP.sidebarW * s)
        .background(Color(red: 0.98, green: 0.99, blue: 1.0))
    }

    /// 海风精选横幅（a26 素材已含文案，不再叠字避免重影）
    private func featuredBanner(scale s: CGFloat) -> some View {
        Group {
            if UIImage(named: "a26") != nil {
                Image("a26")
                    .resizable()
                    .scaledToFit()
            } else {
                RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                    .fill(Color(red: 0.5, green: 0.75, blue: 0.95))
                    .frame(height: 100 * s)
            }
        }
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 14 * s, style: .continuous))
        .shadow(color: .black.opacity(0.06), radius: 5 * s, y: 2 * s)
    }

    private func productSection(
        scale s: CGFloat,
        title: String,
        products: [ShopProduct],
        showsRefresh: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: 10 * s) {
            HStack(alignment: .center) {
                Text(title)
                    .gameFont(.chip, scale: s)
                    .foregroundStyle(SP.ink)
                Spacer(minLength: 0)
                if showsRefresh {
                    HStack(spacing: 4 * s) {
                        Text("刷新倒计时")
                            .gameFont(.micro, scale: s)
                            .foregroundStyle(SP.muted)
                        Text(refreshTimeText)
                            .gameFont(.microBold, scale: s)
                            .foregroundStyle(SP.primary)
                            .monospacedDigit()
                    }
                } else {
                    HStack(spacing: 2 * s) {
                        Text("更多")
                            .gameFont(.captionBold, scale: s)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9 * s, weight: .bold))
                    }
                    .foregroundStyle(SP.muted)
                }
            }

            HStack(alignment: .top, spacing: 8 * s) {
                ForEach(products) { product in
                    productCard(scale: s, product: product)
                }
            }
        }
    }

    private func productCard(scale s: CGFloat, product: ShopProduct) -> some View {
        let imageH: CGFloat = 86 * s
        let iconSize: CGFloat = 72 * s
        return VStack(spacing: 0) {
            ZStack(alignment: .topLeading) {
                shopAsset(product.asset, size: iconSize)
                    .frame(maxWidth: .infinity)
                    .frame(height: imageH)
                    .padding(.top, 6 * s)
                if let tag = product.tag {
                    Text(tag)
                        .gameFont(.microHeavy, scale: s)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6 * s)
                        .padding(.vertical, 3 * s)
                        .background(Capsule().fill(SP.orangeTag))
                        .padding(6 * s)
                } else if let discount = product.discount {
                    Text(discount)
                        .gameFont(.microHeavy, scale: s)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6 * s)
                        .padding(.vertical, 3 * s)
                        .background(Capsule().fill(SP.discountRed))
                        .padding(6 * s)
                }
            }
            Text(product.name)
                .gameFont(.captionBold, scale: s)
                .foregroundStyle(SP.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .padding(.top, 5 * s)
                .padding(.horizontal, 4 * s)
            if let limit = product.dailyLimit {
                Text(limit)
                    .gameFont(.micro, scale: s)
                    .foregroundStyle(SP.muted)
                    .padding(.top, 2 * s)
            }
            HStack(spacing: 4 * s) {
                shopAsset("628", size: 14 * s)
                Text(formattedNumber(product.price))
                    .gameFont(.captionHeavy, scale: s)
                    .foregroundStyle(SP.ink)
                if let orig = product.originalPrice {
                    Text(formattedNumber(orig))
                        .gameFont(.caption, scale: s)
                        .foregroundStyle(SP.muted)
                        .strikethrough(true, color: SP.muted)
                }
            }
            .padding(.horizontal, 8 * s)
            .padding(.vertical, 6 * s)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 8 * s, style: .continuous)
                    .stroke(SP.priceBorder, lineWidth: 1)
            )
            .padding(.horizontal, 6 * s)
            .padding(.bottom, 8 * s)
            .padding(.top, 5 * s)
        }
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                .fill(SP.cardFill)
                .shadow(color: .black.opacity(0.05), radius: 4 * s, y: 2 * s)
        )
    }

    // MARK: Bottom bar

    private func bottomBar(scale s: CGFloat) -> some View {
        HStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(ShopBottomTab.allCases) { tab in
                    let on = selectedBottomTab == tab
                    Button {
                        withAnimation(.easeOut(duration: 0.15)) { selectedBottomTab = tab }
                    } label: {
                        VStack(spacing: 3 * s) {
                            Image(systemName: tab.icon)
                                .gameFont(.section, scale: s)
                                .foregroundStyle(on ? SP.primary : SP.muted)
                            Text(tab.rawValue)
                                .gameFont(.microBold, scale: s)
                                .foregroundStyle(on ? SP.primary : SP.muted)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8 * s)
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(maxWidth: .infinity)

            pointsBox(scale: s)
                .padding(.trailing, SP.pagePad * s)
        }
        .background(
            Rectangle()
                .fill(Color.white)
                .shadow(color: .black.opacity(0.06), radius: 6 * s, y: -2 * s)
        )
    }

    private func pointsBox(scale s: CGFloat) -> some View {
        HStack(spacing: 6 * s) {
            VStack(alignment: .leading, spacing: 2 * s) {
                Text("海风积分")
                    .gameFont(.microBold, scale: s)
                    .foregroundStyle(SP.inkSoft)
                HStack(spacing: 4 * s) {
                    Image(systemName: "seal.fill")
                        .gameFont(.chip, scale: s)
                        .foregroundStyle(Color(red: 0.95, green: 0.72, blue: 0.35))
                    Text("\(seaBreezePoints)")
                        .gameFont(.subtitle, scale: s)
                        .foregroundStyle(SP.ink)
                }
            }
            Button {} label: {
                Image(systemName: "info.circle.fill")
                    .gameFont(.subtitle, scale: s)
                    .foregroundStyle(SP.primary.opacity(0.7))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12 * s)
        .padding(.vertical, 8 * s)
        .background(
            RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                .fill(SP.pointsFill)
                .overlay(
                    RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                        .stroke(Color(red: 0.92, green: 0.88, blue: 0.78), lineWidth: 1)
                )
        )
    }

    // MARK: Helpers

    @ViewBuilder
    private func shopAsset(_ name: String, size: CGFloat) -> some View {
        if UIImage(named: name) != nil {
            Image(name)
                .resizable()
                .renderingMode(.original)
                .interpolation(.high)
                .scaledToFit()
                .frame(width: size, height: size)
        } else {
            Image(systemName: "cube.box.fill")
                .font(.system(size: size * 0.55, weight: .semibold))
                .foregroundStyle(SP.primary)
        }
    }

    private func formattedNumber(_ value: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        return f.string(from: NSNumber(value: value)) ?? "\(value)"
    }
}

#if DEBUG
#Preview("Sea Breeze Shop") {
    SeaBreezeShopPageView()
}
#endif
