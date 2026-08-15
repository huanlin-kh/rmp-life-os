//
//  BackpackPageLayout.swift
//  mylifeos
//
//  背包页 — 设计稿 473pt 基准一比一布局（基地入口打开）。
//

import SwiftUI
import UIKit

// MARK: - Design tokens

private enum BP {
    static let refW: CGFloat = 473
    static func scale(_ w: CGFloat) -> CGFloat { max(w / refW, 0.82) }

    static let primary = Color(red: 0x4A / 255, green: 0x90 / 255, blue: 0xE2 / 255)
    static let primaryDeep = Color(red: 0x2E / 255, green: 0x6B / 255, blue: 0xB8 / 255)
    static let skyTop = Color(red: 0x7E / 255, green: 0xC8 / 255, blue: 0xF0 / 255)
    static let skyMid = Color(red: 0xB8 / 255, green: 0xE4 / 255, blue: 0xFA / 255)
    static let ink = Color(red: 0x1A / 255, green: 0x3A / 255, blue: 0x5C / 255)
    static let inkSoft = Color(red: 0x4A / 255, green: 0x6A / 255, blue: 0x88 / 255)
    static let muted = Color(red: 0x7A / 255, green: 0x8E / 255, blue: 0xA8 / 255)
    static let goldSel = Color(red: 1.0, green: 0.78, blue: 0.22)
    static let tileFill = Color(red: 0xE8 / 255, green: 0xF4 / 255, blue: 0xFF / 255)
    static let pagePad: CGFloat = 14

    static let glassFill = Color.white.opacity(0.88)
    static let glassStroke = Color.white.opacity(0.95)
}

/// 物品库 4 列网格尺寸
private struct BackpackGridMetrics {
    let tileHeight: CGFloat
    let iconSize: CGFloat
    let nameFont: CGFloat
    let qtyFont: CGFloat
    let labelBlockHeight: CGFloat
    let corner: CGFloat
    let rowSpacing: CGFloat
    let colSpacing: CGFloat
    let padding: CGFloat
}

private enum BackpackCategory: String, CaseIterable, Identifiable {
    case all = "全部"
    case resource = "资源"
    case item = "道具"
    case decor = "装饰"
    case pet = "宠物"
    case collection = "珍藏"

    var id: String { rawValue }
}

private struct BackpackItem: Identifiable, Equatable {
    let id: String
    let name: String
    let quantity: Int
    let category: BackpackCategory
    let asset: String
    let tag: String
    let detail: String

    /// 参考稿 5×4 网格顺序（金币/钻石沿用原素材，其余为用户提供的图标）
    static let catalog: [BackpackItem] = [
        BackpackItem(id: "coin", name: "金币袋", quantity: 128, category: .resource, asset: "628", tag: "资源", detail: "打开后可获得大量金币，用于商店兑换与升级。"),
        BackpackItem(id: "gem", name: "钻石", quantity: 1240, category: .resource, asset: "dcfc", tag: "资源", detail: "稀有货币，可在海风商店兑换限定道具。"),
        BackpackItem(id: "bronze_key", name: "青铜宝箱钥匙", quantity: 15, category: .item, asset: "fd6", tag: "道具", detail: "开启青铜宝箱的钥匙，蕴藏着惊喜的宝藏。"),
        BackpackItem(id: "combo", name: "连击火焰", quantity: 12, category: .item, asset: "ab", tag: "道具", detail: "维持行动连击时额外获得经验加成。"),
        BackpackItem(id: "xp", name: "经验星尘", quantity: 86, category: .resource, asset: "未标题-3", tag: "资源", detail: "吸收后转化为伙伴与角色经验值。"),
        BackpackItem(id: "egg", name: "宠物蛋碎片", quantity: 35, category: .pet, asset: "未标题-4", tag: "宠物", detail: "集齐碎片可在孵化台唤醒新伙伴。"),
        BackpackItem(id: "shell", name: "海风贝壳", quantity: 210, category: .resource, asset: "a95c", tag: "资源", detail: "岛屿特产，用于装饰与兑换。"),
        BackpackItem(id: "coupon", name: "家具兑换券", quantity: 18, category: .decor, asset: "f214", tag: "装饰", detail: "在小屋中兑换限定家具套装。"),
        BackpackItem(id: "wall", name: "小屋墙纸", quantity: 8, category: .decor, asset: "未标题-8", tag: "装饰", detail: "更换小屋墙面主题风格。"),
        BackpackItem(id: "floor", name: "木地板", quantity: 22, category: .decor, asset: "未标题-6", tag: "装饰", detail: "升级小屋地面材质。"),
        BackpackItem(id: "crystal", name: "传送水晶", quantity: 5, category: .item, asset: "aba3", tag: "道具", detail: "快速前往已解锁的海域节点。"),
        BackpackItem(id: "medal", name: "勋章兑换券", quantity: 9, category: .collection, asset: "5b30", tag: "珍藏", detail: "在荣誉殿堂兑换纪念勋章。"),
        BackpackItem(id: "starfish", name: "海星", quantity: 66, category: .resource, asset: "f6c", tag: "资源", detail: "海滩拾取，可合成稀有材料。"),
        BackpackItem(id: "stamina", name: "体力药水", quantity: 14, category: .item, asset: "6ec", tag: "道具", detail: "立即恢复少量行动体力。"),
        BackpackItem(id: "speed", name: "加速券", quantity: 7, category: .item, asset: "f5c", tag: "道具", detail: "缩短当前行动卡冷却时间。"),
        BackpackItem(id: "iron", name: "铁锭", quantity: 48, category: .resource, asset: "ce0", tag: "资源", detail: "建造与升级建筑的基础材料。"),
        BackpackItem(id: "rope", name: "粗绳", quantity: 36, category: .resource, asset: "未标题-2", tag: "资源", detail: "修复码头与船只时使用。"),
        BackpackItem(id: "paint", name: "白色涂料", quantity: 11, category: .decor, asset: "未标题-1", tag: "装饰", detail: "刷新小屋外墙颜色。"),
        BackpackItem(id: "blueprint", name: "建筑蓝图", quantity: 6, category: .item, asset: "未标题-5", tag: "道具", detail: "解锁新建筑或升级现有设施。"),
        BackpackItem(id: "puzzle", name: "拼图碎片", quantity: 23, category: .collection, asset: "未标题-7", tag: "珍藏", detail: "集齐可兑换限定纪念画框。"),
    ]
}

// MARK: - Page

struct BackpackPageView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.applicationIntent) private var applicationIntent
    private var totalCoins: Int { applicationIntent.productionFlowViewState.totalCoins }
    private var totalGems: Int { applicationIntent.productionFlowViewState.totalGems }
    private var displayName: String { applicationIntent.productionFlowViewState.baseDisplayName }

    @State private var selectedCategory: BackpackCategory = .all
    @State private var selectedItemId: String = "bronze_key"

    var body: some View {
        GeometryReader { geo in
            let s = BP.scale(geo.size.width)
            let items = filteredItems
            let safeTop = AppSafeAreaInset.keyWindowTop()
            let gridMetrics = Self.gridMetricsForScroll(scale: s)

            ZStack(alignment: .top) {
                backpackBackdrop

                VStack(spacing: 0) {
                    navBar(scale: s, screenWidth: geo.size.width)
                        .padding(.top, safeTop + 2 * s)

                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(spacing: 8 * s) {
                            topProfileSection(scale: s)
                            categoryTabs(scale: s)
                            gridCard(scale: s, items: items, metrics: gridMetrics)
                            if let item = selectedItem {
                                detailPanel(scale: s, item: item)
                            }
                        }
                        .padding(.horizontal, BP.pagePad * s)
                        .padding(.top, 4 * s)
                        .padding(.bottom, 16 * s)
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
            }
        }
        .ignoresSafeArea()
    }

    private static let gridColumnCount = 4

    private static func gridMetricsForScroll(scale s: CGFloat) -> BackpackGridMetrics {
        let tileBody: CGFloat = 74 * s
        return BackpackGridMetrics(
            tileHeight: tileBody,
            iconSize: tileBody * 0.84,
            nameFont: 10.5 * s,
            qtyFont: 9 * s,
            labelBlockHeight: 14 * s,
            corner: 12 * s,
            rowSpacing: 10 * s,
            colSpacing: 9 * s,
            padding: 12 * s
        )
    }

    private var filteredItems: [BackpackItem] {
        guard selectedCategory != .all else { return BackpackItem.catalog }
        return BackpackItem.catalog.filter { $0.category == selectedCategory }
    }

    private var selectedItem: BackpackItem? {
        BackpackItem.catalog.first { $0.id == selectedItemId }
            ?? filteredItems.first
    }

    // MARK: Background

    private var backpackBackdrop: some View {
        ZStack {
            Image("73a")
                .resizable()
                .scaledToFill()
                .frame(width: UIScreen.main.bounds.width, height: UIScreen.main.bounds.height)
                .clipped()
            LinearGradient(
                colors: [BP.skyTop, BP.skyMid, Color.white.opacity(0.55), Color.clear],
                startPoint: .top,
                endPoint: UnitPoint(x: 0.5, y: 0.38)
            )
        }
        .ignoresSafeArea()
    }

    // MARK: Nav

    private func navBar(scale s: CGFloat, screenWidth: CGFloat) -> some View {
        ZStack {
            HStack(spacing: 0) {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .gameFont(.rowTitle, scale: s)
                        .foregroundStyle(BP.primaryDeep)
                        .frame(width: 36 * s, height: 36 * s)
                        .background(Circle().fill(Color.white.opacity(0.92)))
                        .shadow(color: .black.opacity(0.08), radius: 4 * s, y: 2 * s)
                }
                .buttonStyle(.plain)

                Spacer(minLength: 0)

                HStack(spacing: 6 * s) {
                    currencyCapsule(scale: s, asset: "628", value: formattedNumber(totalCoins))
                    currencyCapsule(scale: s, asset: "dcfc", value: formattedNumber(totalGems), showsPlus: true)
                }
            }
            .padding(.horizontal, BP.pagePad * s)

            HStack(spacing: 4 * s) {
                Image(systemName: "sparkle")
                    .gameFont(.microBold, scale: s)
                    .foregroundStyle(BP.ink.opacity(0.55))
                Text("背包")
                    .gameFont(.statValue, scale: s)
                    .foregroundStyle(Color.black)
                Image(systemName: "sparkle")
                    .gameFont(.microBold, scale: s)
                    .foregroundStyle(BP.ink.opacity(0.55))
            }
            .frame(width: screenWidth)
        }
        .frame(height: 40 * s)
    }

    private func currencyCapsule(scale s: CGFloat, asset: String, value: String, showsPlus: Bool = false) -> some View {
        HStack(spacing: 3 * s) {
            backpackAsset(asset, size: 14 * s)
            Text(value)
                .gameFont(.captionHeavy, scale: s)
                .foregroundStyle(BP.ink)
            if showsPlus {
                Text("+")
                    .gameFont(.micro, scale: s)
                    .foregroundStyle(.white)
                    .frame(width: 16 * s, height: 16 * s)
                    .background(Circle().fill(BP.primary))
            }
        }
        .padding(.horizontal, 7 * s)
        .padding(.vertical, 4 * s)
        .background(Capsule().fill(Color.white.opacity(0.9)))
    }

    // MARK: Top profile block（参考稿：资料卡 + 容量条同一白透框，位置上移）

    /// 参考稿：资料区无外层白框，直接叠在背景上
    private func topProfileSection(scale s: CGFloat) -> some View {
        VStack(spacing: 4 * s) {
            profileCardBody(scale: s)
            capacityBarBody(scale: s)
        }
    }

    private func profileCardBody(scale s: CGFloat) -> some View {
        let rank = rankDisplay(forRankIndex: applicationIntent.actionGameState.rankIndex)
        let progress = rankProgressFraction
        return HStack(alignment: .center, spacing: 10 * s) {
            ZStack(alignment: .bottomLeading) {
                Image("bc69")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 52 * s, height: 52 * s)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color.white, lineWidth: 2 * s))
                Text("Lv.\(max(1, applicationIntent.actionGameState.level))")
                    .font(.system(size: 9 * s, weight: .heavy))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 5 * s)
                    .padding(.vertical, 2 * s)
                    .background(Capsule().fill(Color(red: 0.95, green: 0.72, blue: 0.18)))
                    .offset(x: -2 * s, y: 4 * s)
            }

            VStack(alignment: .leading, spacing: 4 * s) {
                HStack(spacing: 4 * s) {
                    Text(displayName)
                        .gameFont(.section, scale: s)
                        .foregroundStyle(BP.ink)
                        .lineLimit(1)
                    Image(systemName: "pencil")
                        .gameFont(.hint, scale: s)
                        .foregroundStyle(BP.muted)
                }
                HStack(spacing: 4 * s) {
                    Image(systemName: "shield.fill")
                        .gameFont(.bodyBold, scale: s)
                        .foregroundStyle(BP.primary)
                    Text(rank.title)
                        .gameFont(.bodyBold, scale: s)
                        .foregroundStyle(BP.inkSoft)
                }
                HStack(spacing: 6 * s) {
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color(red: 0.88, green: 0.93, blue: 0.98))
                        Capsule()
                            .fill(LinearGradient(colors: [BP.primary, BP.primaryDeep], startPoint: .leading, endPoint: .trailing))
                            .scaleEffect(x: progress, anchor: .leading)
                    }
                    .frame(height: 6 * s)
                    .frame(maxWidth: 128 * s)
                    Text(rankProgressLabel)
                        .gameFont(.caption, scale: s)
                        .foregroundStyle(BP.muted)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9 * s, weight: .bold))
                        .foregroundStyle(BP.muted)
                }
            }

            Spacer(minLength: 0)

            VStack(spacing: 10 * s) {
                profileSideAction(scale: s, icon: "briefcase.fill", title: "分解")
                profileSideAction(scale: s, icon: "clock.fill", title: "最近获得", showsBadge: true)
            }
        }
        .padding(.horizontal, 4 * s)
    }

    private func profileSideAction(scale s: CGFloat, icon: String, title: String, showsBadge: Bool = false) -> some View {
        VStack(spacing: 3 * s) {
            ZStack(alignment: .topTrailing) {
                Image(systemName: icon)
                    .gameFont(.subtitle, scale: s)
                    .foregroundStyle(BP.primary)
                    .frame(width: 34 * s, height: 34 * s)
                    .background(Circle().fill(Color(red: 0.91, green: 0.96, blue: 1.0)))
                if showsBadge {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 7 * s, height: 7 * s)
                        .offset(x: 2 * s, y: -2 * s)
                }
            }
            Text(title)
                .gameFont(.captionBold, scale: s)
                .foregroundStyle(BP.inkSoft)
        }
    }

    private func capacityBarBody(scale s: CGFloat) -> some View {
        HStack(spacing: 8 * s) {
            Image(systemName: "backpack.fill")
                .gameFont(.rowTitle, scale: s)
                .foregroundStyle(BP.primary)
            Text("背包容量 42/80")
                .gameFont(.bodyBold, scale: s)
                .foregroundStyle(BP.ink)
            Rectangle()
                .fill(BP.muted.opacity(0.35))
                .frame(width: 1, height: 16 * s)
            Image(systemName: "shippingbox.fill")
                .gameFont(.chip, scale: s)
                .foregroundStyle(BP.primary)
            Text("已获得 126 件")
                .gameFont(.bodyBold, scale: s)
                .foregroundStyle(BP.ink)
            Spacer(minLength: 0)
            Image(systemName: "info.circle")
                .gameFont(.chip, scale: s)
                .foregroundStyle(BP.muted)
        }
        .padding(.horizontal, 10 * s)
        .padding(.vertical, 8 * s)
        .background(
            RoundedRectangle(cornerRadius: 10 * s, style: .continuous)
                .fill(Color(red: 0.91, green: 0.96, blue: 1.0).opacity(0.85))
        )
    }

    // MARK: Tabs

    private func categoryTabs(scale s: CGFloat) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6 * s) {
                ForEach(BackpackCategory.allCases) { cat in
                    let on = selectedCategory == cat
                    Button {
                        withAnimation(.easeOut(duration: 0.2)) { selectedCategory = cat }
                    } label: {
                        ZStack(alignment: .topTrailing) {
                            Text(cat.rawValue)
                                .gameFont(.chip, scale: s)
                                .foregroundStyle(on ? .white : BP.inkSoft)
                                .padding(.horizontal, 14 * s)
                                .padding(.vertical, 8 * s)
                                .background {
                                    if on {
                                        Capsule()
                                            .fill(
                                                LinearGradient(
                                                    colors: [BP.primary, BP.primaryDeep],
                                                    startPoint: .leading,
                                                    endPoint: .trailing
                                                )
                                            )
                                    }
                                }
                            if on && cat == .all {
                                Image(systemName: "star.fill")
                                    .font(.system(size: 7 * s))
                                    .foregroundStyle(Color(red: 1.0, green: 0.85, blue: 0.2))
                                    .offset(x: 2 * s, y: -2 * s)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 4 * s)
            .padding(.vertical, 6 * s)
        }
        .backpackGlassCard(corner: 16 * s)
    }

    // MARK: Grid（5 列，随内容高度自然撑开，页面可纵向滑动）

    private func gridCard(scale s: CGFloat, items: [BackpackItem], metrics m: BackpackGridMetrics) -> some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: m.colSpacing), count: Self.gridColumnCount)
        let rowCount = max(1, Int(ceil(Double(items.count) / Double(Self.gridColumnCount))))
        let gridH = m.padding * 2
            + CGFloat(rowCount) * (m.tileHeight + m.labelBlockHeight + 5)
            + CGFloat(max(0, rowCount - 1)) * m.rowSpacing
        return LazyVGrid(columns: columns, spacing: m.rowSpacing) {
            ForEach(items) { item in
                gridCell(item: item, selected: item.id == selectedItemId, metrics: m)
            }
        }
        .padding(m.padding)
        .frame(height: gridH, alignment: .top)
        .backpackGlassCard(corner: 20 * s)
    }

    private func gridCell(item: BackpackItem, selected: Bool, metrics m: BackpackGridMetrics) -> some View {
        Button {
            selectedItemId = item.id
        } label: {
            VStack(spacing: 6) {
                ZStack(alignment: .bottomTrailing) {
                    RoundedRectangle(cornerRadius: m.corner, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.white, BP.tileFill],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(height: m.tileHeight)
                        .overlay {
                            backpackAsset(item.asset, size: m.iconSize)
                        }
                        .overlay {
                            if selected {
                                RoundedRectangle(cornerRadius: m.corner, style: .continuous)
                                    .stroke(BP.goldSel, lineWidth: 2.5)
                                    .shadow(color: BP.goldSel.opacity(0.45), radius: 5)
                            }
                        }
                    Text("\(item.quantity)")
                        .font(.system(size: m.qtyFont, weight: .heavy))
                        .foregroundStyle(BP.inkSoft)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.white.opacity(0.92)))
                        .padding(4)
                }
                Text(item.name)
                    .font(.system(size: m.nameFont, weight: .bold))
                    .foregroundStyle(BP.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: Detail

    private func detailPanel(scale s: CGFloat, item: BackpackItem) -> some View {
        VStack(alignment: .leading, spacing: 6 * s) {
            HStack(alignment: .top, spacing: 8 * s) {
                backpackAsset(item.asset, size: 48 * s)
                    .frame(width: 52 * s, height: 52 * s)
                VStack(alignment: .leading, spacing: 3 * s) {
                    HStack(spacing: 5 * s) {
                        Text(item.name)
                            .gameFont(.chip, scale: s)
                            .foregroundStyle(BP.ink)
                        Text(item.tag)
                            .font(.system(size: 8 * s, weight: .bold))
                            .foregroundStyle(BP.muted)
                            .padding(.horizontal, 5 * s)
                            .padding(.vertical, 2 * s)
                            .background(Capsule().fill(Color(red: 0.93, green: 0.95, blue: 0.98)))
                    }
                    Text("拥有数量：\(item.quantity)")
                        .gameFont(.micro, scale: s)
                        .foregroundStyle(BP.inkSoft)
                    Text(item.detail)
                        .font(.system(size: 9 * s, weight: .medium))
                        .foregroundStyle(BP.muted)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Image("ca57")
                    .resizable()
                    .renderingMode(.original)
                    .scaledToFit()
                    .frame(width: 58 * s, height: 46 * s)
            }

            HStack(spacing: 6 * s) {
                detailButton(scale: s, title: "使用", style: .primary)
                detailButton(scale: s, title: "前往获取", style: .secondary)
                detailButton(scale: s, title: "整理", style: .neutral)
            }
        }
        .padding(.horizontal, 10 * s)
        .padding(.vertical, 8 * s)
        .backpackGlassCard(corner: 16 * s)
    }

    private enum DetailBtnStyle { case primary, secondary, neutral }

    private func detailButton(scale s: CGFloat, title: String, style: DetailBtnStyle) -> some View {
        Text(title)
            .gameFont(.chip, scale: s)
            .foregroundStyle(style == .neutral ? BP.inkSoft : .white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7 * s)
            .background {
                switch style {
                case .primary:
                    RoundedRectangle(cornerRadius: 10 * s, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 1.0, green: 0.78, blue: 0.32), Color(red: 0.98, green: 0.55, blue: 0.12)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                case .secondary:
                    RoundedRectangle(cornerRadius: 10 * s, style: .continuous)
                        .fill(
                            LinearGradient(colors: [BP.primary, BP.primaryDeep], startPoint: .top, endPoint: .bottom)
                        )
                case .neutral:
                    RoundedRectangle(cornerRadius: 10 * s, style: .continuous)
                        .fill(Color.white.opacity(0.92))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10 * s, style: .continuous)
                                .stroke(BP.muted.opacity(0.25), lineWidth: 1)
                        )
                }
            }
    }

    // MARK: Helpers

    private var rankProgressFraction: CGFloat {
        let cur = applicationIntent.actionGameState.competitiveScore
        let low = applicationIntent.actionGameState.currentRank.currentThreshold
        let high = applicationIntent.actionGameState.currentRank.nextThreshold ?? max(low + 1, cur + 1)
        let span = max(1, high - low)
        return CGFloat(min(max(0, cur - low), span)) / CGFloat(span)
    }

    private var rankProgressLabel: String {
        let cur = applicationIntent.actionGameState.competitiveScore
        let high = applicationIntent.actionGameState.currentRank.nextThreshold ?? cur
        return "\(cur)/\(high)"
    }

    private func formattedNumber(_ value: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        return f.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    @ViewBuilder
    private func backpackAsset(_ name: String, size: CGFloat) -> some View {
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
                .foregroundStyle(BP.primary)
        }
    }
}

private extension View {
    func backpackGlassCard(corner: CGFloat) -> some View {
        background {
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.94), Color.white.opacity(0.72)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .shadow(color: .black.opacity(0.08), radius: 8, y: 3)
        }
        .overlay {
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .stroke(BP.glassStroke, lineWidth: 1)
        }
    }
}

#if DEBUG
#Preview("Backpack") {
    BackpackPageView()
        .environmentObject(GameState())
}
#endif
