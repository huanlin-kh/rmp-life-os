//
//  WorldMapReplicaPage.swift
//  mylifeos
//
//  世界地图全屏页。背景使用 0825，横屏按 1774 × 887 参考稿布局。
//

import SwiftUI

private enum WorldMapUI {
    static let referenceWidth: CGFloat = 1774
    static let referenceHeight: CGFloat = 887
    static let mapAspectRatio: CGFloat = 1846 / 852
    static let minimumMapScale: CGFloat = 1
    static let maximumMapScale: CGFloat = 4
    static let navy = Color(red: 0.03, green: 0.16, blue: 0.29)
    static let cyan = Color(red: 0.18, green: 0.78, blue: 1.0)
    static let panelBlue = Color(red: 0.00, green: 0.26, blue: 0.48)
    static let selectedBlue = Color(red: 0.05, green: 0.62, blue: 0.96)
}

private struct WorldMapMenuItem: Identifiable {
    let title: String
    let icon: String
    let badge: String?

    var id: String { title }
}

private struct WorldMapRegion: Identifiable {
    let name: String
    let unlockLevel: String?
    let icon: String
    let x: CGFloat
    let y: CGFloat
    let isActive: Bool

    var id: String { name }
}

struct WorldMapReplicaPage: View {
    let onDismiss: () -> Void

    @State private var selectedMenu = "世界地图"
    @State private var searchText = ""
    @State private var showChinaMainland = false
    @State private var mapScale: CGFloat = 1
    @State private var mapOffset: CGSize = .zero
    @GestureState private var gestureScale: CGFloat = 1
    @GestureState private var dragTranslation: CGSize = .zero

    private let menuItems = [
        WorldMapMenuItem(title: "世界地图", icon: "globe.asia.australia.fill", badge: nil),
        WorldMapMenuItem(title: "世界事件", icon: "scope", badge: "NEW"),
        WorldMapMenuItem(title: "我的位置", icon: "location.circle.fill", badge: nil),
        WorldMapMenuItem(title: "事业方向", icon: "arrow.triangle.branch", badge: nil),
        WorldMapMenuItem(title: "文明观察", icon: "circle.hexagongrid.fill", badge: nil),
        WorldMapMenuItem(title: "全球景观", icon: "sparkles", badge: nil),
    ]

    private let regions = [
        WorldMapRegion(name: "北美洲", unlockLevel: "Lv.10 解锁", icon: "🔒", x: 472, y: 284, isActive: false),
        WorldMapRegion(name: "南美洲", unlockLevel: "Lv.15 解锁", icon: "🔒", x: 584, y: 574, isActive: false),
        WorldMapRegion(name: "欧洲", unlockLevel: "Lv.16 解锁", icon: "🔒", x: 912, y: 284, isActive: false),
        WorldMapRegion(name: "非洲", unlockLevel: "Lv.14 解锁", icon: "🔒", x: 925, y: 530, isActive: false),
        WorldMapRegion(name: "俄罗斯", unlockLevel: "Lv.20 解锁", icon: "🔒", x: 1252, y: 232, isActive: false),
        WorldMapRegion(name: "中国", unlockLevel: nil, icon: "🇨🇳", x: 1220, y: 387, isActive: true),
        WorldMapRegion(name: "大洋洲", unlockLevel: "Lv.16 解锁", icon: "🔒", x: 1385, y: 661, isActive: false),
    ]

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Image("0825")
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                    .blur(radius: 18)
                    .overlay(Color(red: 0.01, green: 0.18, blue: 0.34).opacity(0.30))
                    .ignoresSafeArea()

                interactiveMap(size: geo.size)
                landscapeLayout(size: geo.size, safeArea: geo.safeAreaInsets)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .ignoresSafeArea()
            .onAppear {
                configureInitialViewport(for: geo.size)
                WorldMapOrientationController.requestLandscape()
            }
            .onChange(of: geo.size) { _, newSize in
                configureInitialViewport(for: newSize)
            }
        }
        .statusBarHidden(true)
        .ignoresSafeArea()
        .onDisappear {
            WorldMapOrientationController.restorePortrait()
        }
        .fullScreenCover(isPresented: $showChinaMainland) {
            ChinaMainlandReplicaPage(onDismiss: { showChinaMainland = false })
        }
    }

    private func interactiveMap(size: CGSize) -> some View {
        let baseSize = fittedMapSize(in: size)
        let activeScale = clampedMapScale(mapScale * gestureScale)
        let proposedOffset = CGSize(
            width: mapOffset.width + dragTranslation.width,
            height: mapOffset.height + dragTranslation.height
        )
        let activeOffset = clampedMapOffset(
            proposedOffset,
            scale: activeScale,
            viewportSize: size,
            baseSize: baseSize
        )
        let markerScale = baseSize.width / WorldMapUI.referenceWidth
        let cardScale = markerScale * activeScale

        return ZStack {
            Image("0825")
                .renderingMode(.original)
                .resizable()
                .scaledToFit()
                .frame(width: baseSize.width, height: baseSize.height)
                .background(Color(red: 0.02, green: 0.43, blue: 0.68))
                .clipShape(RoundedRectangle(cornerRadius: 12 * markerScale, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12 * markerScale, style: .continuous)
                        .stroke(Color.white.opacity(0.32), lineWidth: max(1, markerScale * 2))
                )
                .shadow(color: WorldMapUI.navy.opacity(0.36), radius: 15, y: 6)
                .scaleEffect(activeScale)
                .offset(activeOffset)

            ForEach(regions.filter { region in
                region.isActive || activeScale <= 2
            }) { region in
                let screenX = size.width / 2
                    + (region.x / WorldMapUI.referenceWidth * baseSize.width - baseSize.width / 2) * activeScale
                    + activeOffset.width
                let screenY = size.height / 2
                    + (region.y / WorldMapUI.referenceHeight * baseSize.height - baseSize.height / 2) * activeScale
                    + activeOffset.height

                regionMarker(region, scale: cardScale)
                    .position(x: screenX, y: screenY)
            }
        }
        .frame(width: size.width, height: size.height)
        .contentShape(Rectangle())
        .gesture(mapDragGesture(viewportSize: size, baseSize: baseSize))
        .simultaneousGesture(mapMagnificationGesture(viewportSize: size, baseSize: baseSize))
        .onTapGesture(count: 2) {
            if mapScale > WorldMapUI.minimumMapScale {
                resetMap()
            } else {
                zoomMap(by: 1, viewportSize: size, baseSize: baseSize)
            }
        }
        .clipped()
        .accessibilityLabel("可缩放移动的世界地图")
        .accessibilityHint("双指缩放，单指拖动，双击放大或重置")
    }

    private func landscapeLayout(size: CGSize, safeArea: EdgeInsets) -> some View {
        let scale = min(size.width / WorldMapUI.referenceWidth, size.height / WorldMapUI.referenceHeight)

        return ZStack(alignment: .topLeading) {
            brandHeader(scale: 1)
                .position(x: 141, y: 59)

            searchBar(scale: 1)
                .position(x: 1185, y: 59)

            resourceHeader(scale: 1)
                .position(x: 1583, y: 61)

            sideMenu(scale: 1)
                .position(x: 134, y: 418)

            mapTools(scale: 1, viewportSize: size)
                .position(x: 190, y: 825)
        }
        .frame(width: WorldMapUI.referenceWidth, height: WorldMapUI.referenceHeight, alignment: .topLeading)
        .scaleEffect(scale)
        .frame(width: size.width, height: size.height)
        .accessibilityElement(children: .contain)
    }

    private func brandHeader(scale s: CGFloat) -> some View {
        Button(action: onDismiss) {
            HStack(spacing: 12 * s) {
                Text("🌍")
                    .font(.system(size: 50 * s))
                    .frame(width: 72 * s, height: 72 * s)
                    .background(
                        Circle()
                            .fill(Color.white.opacity(0.2))
                            .overlay(Circle().stroke(Color.white.opacity(0.72), lineWidth: 2 * s))
                    )
                    .shadow(color: Color.black.opacity(0.24), radius: 6 * s, y: 3 * s)

                VStack(alignment: .leading, spacing: 2 * s) {
                    Text("地球 online")
                        .font(.system(size: 31 * s, weight: .semibold))
                    Text("探索世界，发现机会，定位自己")
                        .font(.system(size: 17 * s, weight: .medium))
                }
                .foregroundStyle(.white)
                .shadow(color: WorldMapUI.navy.opacity(0.46), radius: 2 * s, y: 2 * s)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("返回我的世界")
    }

    private func searchBar(scale s: CGFloat) -> some View {
        HStack(spacing: 10 * s) {
            TextField("搜索国家、城市、行业、事件、趋势...", text: $searchText)
                .font(.system(size: 17 * s, weight: .medium))
                .foregroundStyle(WorldMapUI.navy)
                .textInputAutocapitalization(.never)
            Image(systemName: "magnifyingglass")
                .font(.system(size: 25 * s, weight: .bold))
                .foregroundStyle(WorldMapUI.navy)
        }
        .padding(.horizontal, 25 * s)
        .frame(width: 420 * s, height: 62 * s)
        .background(Capsule().fill(Color.white.opacity(0.93)))
        .overlay(Capsule().stroke(Color(red: 0.16, green: 0.60, blue: 0.83), lineWidth: 3 * s))
        .shadow(color: WorldMapUI.navy.opacity(0.18), radius: 8 * s, y: 3 * s)
    }

    private func resourceHeader(scale s: CGFloat) -> some View {
        HStack(spacing: 28 * s) {
            resource(icon: "💎", value: "12.8K", scale: s)
            resource(icon: "🪙", value: "3560", scale: s)
            ZStack(alignment: .topTrailing) {
                Image(systemName: "bell.fill")
                    .font(.system(size: 26 * s, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.88))
                Circle().fill(Color.red).frame(width: 9 * s, height: 9 * s)
            }
            VStack(spacing: 1 * s) {
                Text("👩🏻")
                    .font(.system(size: 42 * s))
                    .frame(width: 62 * s, height: 62 * s)
                    .background(Circle().fill(Color(red: 0.91, green: 0.72, blue: 0.48)))
                    .overlay(Circle().stroke(Color.white.opacity(0.65), lineWidth: 2 * s))
                Text("Lv.28")
                    .font(.system(size: 18 * s, weight: .bold))
                    .foregroundStyle(Color(red: 1.0, green: 0.84, blue: 0.42))
                    .shadow(color: WorldMapUI.navy.opacity(0.7), radius: 2 * s, y: 1 * s)
            }
        }
    }

    private func resource(icon: String, value: String, scale s: CGFloat) -> some View {
        HStack(spacing: 6 * s) {
            Text(icon).font(.system(size: 25 * s))
            Text(value)
                .font(.system(size: 17 * s, weight: .bold))
                .foregroundStyle(.white)
                .shadow(color: WorldMapUI.navy.opacity(0.8), radius: 2 * s, y: 1 * s)
        }
    }

    private func sideMenu(scale s: CGFloat) -> some View {
        VStack(spacing: 0) {
            ForEach(menuItems) { item in
                menuButton(item, scale: s)
            }

            Button {
            } label: {
                HStack(spacing: 20 * s) {
                    Image(systemName: "chevron.down")
                    Text("展开")
                    Spacer(minLength: 0)
                }
                .font(.system(size: 22 * s, weight: .medium))
                .foregroundStyle(.white)
                .padding(.horizontal, 28 * s)
                .frame(width: 214 * s, height: 72 * s)
            }
            .buttonStyle(.plain)
        }
        .background(
            RoundedRectangle(cornerRadius: 17 * s, style: .continuous)
                .fill(WorldMapUI.panelBlue.opacity(0.83))
                .overlay(RoundedRectangle(cornerRadius: 17 * s).stroke(WorldMapUI.cyan.opacity(0.5), lineWidth: 2 * s))
                .shadow(color: WorldMapUI.navy.opacity(0.30), radius: 10 * s, y: 4 * s)
        )
        .clipShape(RoundedRectangle(cornerRadius: 17 * s, style: .continuous))
    }

    private func menuButton(_ item: WorldMapMenuItem, scale s: CGFloat) -> some View {
        let selected = item.title == selectedMenu
        return Button {
            selectedMenu = item.title
        } label: {
            HStack(spacing: 18 * s) {
                Image(systemName: item.icon)
                    .font(.system(size: 31 * s, weight: .semibold))
                    .frame(width: 45 * s)
                Text(item.title)
                    .font(.system(size: 22 * s, weight: selected ? .bold : .medium))
                Spacer(minLength: 0)
            }
            .foregroundStyle(.white)
            .frame(width: 214 * s, height: 84 * s)
            .background(selected ? WorldMapUI.selectedBlue.opacity(0.88) : Color.clear)
            .overlay {
                Rectangle()
                    .fill(Color.white.opacity(0.12))
                    .frame(height: 1 * s)
                    .frame(maxHeight: .infinity, alignment: .bottom)
            }
            .overlay(alignment: .topTrailing) {
                if let badge = item.badge {
                    Text(badge)
                        .font(.system(size: 11 * s, weight: .black))
                        .padding(.horizontal, 5 * s)
                        .padding(.vertical, 2 * s)
                        .background(Capsule().fill(Color(red: 1.0, green: 0.27, blue: 0.22)))
                        .offset(x: -5 * s, y: 7 * s)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(item.title)
    }

    private func regionCard(_ region: WorldMapRegion, scale s: CGFloat) -> some View {
        VStack(spacing: 4 * s) {
            HStack(spacing: 8 * s) {
                Text(region.icon)
                    .font(.system(size: 22 * s))
                Text(region.name)
                    .font(.system(size: 23 * s, weight: .bold))
            }
            if region.isActive {
                Text("已解锁")
                    .font(.system(size: 15 * s, weight: .medium))
                Text("探索中")
                    .font(.system(size: 16 * s, weight: .bold))
                    .foregroundStyle(Color(red: 0.18, green: 1.0, blue: 0.43))
            } else {
                Text("尚未解锁")
                    .font(.system(size: 15 * s, weight: .medium))
                if let unlockLevel = region.unlockLevel {
                    Text(unlockLevel)
                        .font(.system(size: 14 * s, weight: .medium))
                }
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 18 * s)
        .padding(.vertical, 10 * s)
        .frame(minWidth: 128 * s, minHeight: region.isActive ? 104 * s : 88 * s)
        .background(
            RoundedRectangle(cornerRadius: 11 * s, style: .continuous)
                .fill(region.isActive ? Color(red: 0.00, green: 0.25, blue: 0.48).opacity(0.92) : Color.black.opacity(0.67))
                .shadow(color: region.isActive ? WorldMapUI.cyan.opacity(0.75) : Color.black.opacity(0.24), radius: region.isActive ? 14 * s : 5 * s)
        )
        .overlay {
            if region.isActive {
                RoundedRectangle(cornerRadius: 11 * s)
                    .stroke(WorldMapUI.cyan.opacity(0.72), lineWidth: 2 * s)
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func regionMarker(_ region: WorldMapRegion, scale s: CGFloat) -> some View {
        if region.isActive {
            Button {
                showChinaMainland = true
            } label: {
                regionCard(region, scale: s)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("进入中国大陆")
        } else {
            regionCard(region, scale: s)
        }
    }

    private func mapTools(scale s: CGFloat, viewportSize: CGSize) -> some View {
        let baseSize = fittedMapSize(in: viewportSize)
        return HStack(spacing: 9 * s) {
            toolButton(icon: "location.circle", scale: s) {
                resetMap()
            }
            HStack(spacing: 0) {
                toolButton(icon: "minus", scale: s) {
                    zoomMap(by: -0.5, viewportSize: viewportSize, baseSize: baseSize)
                }
                Divider().frame(height: 38 * s)
                toolButton(icon: "plus", scale: s) {
                    zoomMap(by: 0.5, viewportSize: viewportSize, baseSize: baseSize)
                }
            }
            .background(RoundedRectangle(cornerRadius: 12 * s).fill(Color.white.opacity(0.94)))
            Text("\(Int(mapScale * 100))%")
                .font(.system(size: 13 * s, weight: .black))
                .foregroundStyle(Color(red: 0.03, green: 0.24, blue: 0.39))
                .frame(width: 58 * s, height: 58 * s)
                .background(RoundedRectangle(cornerRadius: 12 * s).fill(Color.white.opacity(0.94)))
        }
    }

    private func fittedMapSize(in viewportSize: CGSize) -> CGSize {
        let widthFromHeight = viewportSize.height * WorldMapUI.mapAspectRatio
        if widthFromHeight <= viewportSize.width {
            return CGSize(width: widthFromHeight, height: viewportSize.height)
        }
        return CGSize(width: viewportSize.width, height: viewportSize.width / WorldMapUI.mapAspectRatio)
    }

    private func configureInitialViewport(for size: CGSize) {
        mapScale = WorldMapUI.minimumMapScale
        mapOffset = .zero
    }

    private func clampedMapScale(_ scale: CGFloat) -> CGFloat {
        min(max(scale, WorldMapUI.minimumMapScale), WorldMapUI.maximumMapScale)
    }

    private func clampedMapOffset(
        _ proposedOffset: CGSize,
        scale: CGFloat,
        viewportSize: CGSize,
        baseSize: CGSize
    ) -> CGSize {
        let maximumX = max(0, (baseSize.width * scale - viewportSize.width) / 2)
        let maximumY = max(0, (baseSize.height * scale - viewportSize.height) / 2)
        return CGSize(
            width: min(max(proposedOffset.width, -maximumX), maximumX),
            height: min(max(proposedOffset.height, -maximumY), maximumY)
        )
    }

    private func mapDragGesture(viewportSize: CGSize, baseSize: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 8)
            .updating($dragTranslation) { value, state, _ in
                state = value.translation
            }
            .onEnded { value in
                let proposedOffset = CGSize(
                    width: mapOffset.width + value.translation.width,
                    height: mapOffset.height + value.translation.height
                )
                mapOffset = clampedMapOffset(
                    proposedOffset,
                    scale: mapScale,
                    viewportSize: viewportSize,
                    baseSize: baseSize
                )
            }
    }

    private func mapMagnificationGesture(viewportSize: CGSize, baseSize: CGSize) -> some Gesture {
        MagnificationGesture()
            .updating($gestureScale) { value, state, _ in
                state = value
            }
            .onEnded { value in
                mapScale = clampedMapScale(mapScale * value)
                mapOffset = clampedMapOffset(
                    mapOffset,
                    scale: mapScale,
                    viewportSize: viewportSize,
                    baseSize: baseSize
                )
            }
    }

    private func zoomMap(by delta: CGFloat, viewportSize: CGSize, baseSize: CGSize) {
        withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
            mapScale = clampedMapScale(mapScale + delta)
            mapOffset = clampedMapOffset(
                mapOffset,
                scale: mapScale,
                viewportSize: viewportSize,
                baseSize: baseSize
            )
        }
    }

    private func resetMap() {
        withAnimation(.spring(response: 0.32, dampingFraction: 0.88)) {
            mapScale = WorldMapUI.minimumMapScale
            mapOffset = .zero
        }
    }

    private func toolButton(icon: String, scale s: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 22 * s, weight: .bold))
                .foregroundStyle(Color(red: 0.03, green: 0.24, blue: 0.39))
                .frame(width: 58 * s, height: 58 * s)
                .background(RoundedRectangle(cornerRadius: 12 * s).fill(Color.white.opacity(0.94)))
        }
        .buttonStyle(.plain)
    }
}

#if DEBUG
#Preview("World Map Landscape", traits: .landscapeLeft) {
    WorldMapReplicaPage(onDismiss: {})
}

#endif
