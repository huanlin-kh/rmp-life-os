//
//  CottageDecorationModePageLayout.swift
//  mylifeos
//
//  小屋装饰模式 — 设计稿 473pt 基准一比一（室内页「装饰模式」入口）。
//  场景底图 5ec7；商品图 eaf6a、98b、951e、987 等。
//

import SwiftUI
import UIKit
import AudioToolbox

// MARK: - Tokens

private enum DM {
    static func scale(_ w: CGFloat) -> CGFloat { GamePageTypography.scale(for: w) }

    static let titleWhite = Color.white
    static let accentBlue = Color(red: 0.22, green: 0.52, blue: 0.92)
    static let tabInactive = Color(red: 0.45, green: 0.48, blue: 0.52)
    static let ink = Color(red: 0.12, green: 0.14, blue: 0.18)
    static let cardFill = Color.white
    static let cardBorder = Color(red: 0.88, green: 0.90, blue: 0.92)
    static let ownedBarFill = Color(red: 0.93, green: 0.94, blue: 0.96)
    static let ownedBarText = Color(red: 0.55, green: 0.58, blue: 0.62)
    static let panelFill = Color(red: 0.99, green: 0.99, blue: 1.0)
    static let hintFill = Color.white.opacity(0.88)
    static let glassFill = Color.white.opacity(0.82)
    static let saveGradientTop = Color(red: 1.0, green: 0.93, blue: 0.45)
    static let saveGradientBottom = Color(red: 1.0, green: 0.72, blue: 0.22)
    static let selectionStroke = Color(red: 0.22, green: 0.52, blue: 0.92)
    static let dragHandleFill = Color(red: 0.92, green: 0.95, blue: 1.0)

    static let pagePad: CGFloat = 14
    static let bottomPanelRatio: CGFloat = 0.30
    static let minPieceScale: CGFloat = 0.65
    static let maxPieceScale: CGFloat = 2.2
    static let catalogCardWidth: CGFloat = 118
}

// MARK: - SFX

private enum CottageDecorationSFX {
    private static let pickUpImpact = UIImpactFeedbackGenerator(style: .medium)
    private static let placeImpact = UIImpactFeedbackGenerator(style: .rigid)
    private static let lightImpact = UIImpactFeedbackGenerator(style: .light)

    static func playPickUp() {
        pickUpImpact.prepare()
        pickUpImpact.impactOccurred(intensity: 0.85)
        AudioServicesPlaySystemSound(1519)
    }

    static func playPlace() {
        placeImpact.prepare()
        placeImpact.impactOccurred(intensity: 1.0)
        AudioServicesPlaySystemSound(1104)
    }

    static func playRotate() {
        lightImpact.prepare()
        lightImpact.impactOccurred(intensity: 0.6)
        AudioServicesPlaySystemSound(1105)
    }

    static func playResize() {
        lightImpact.prepare()
        lightImpact.impactOccurred(intensity: 0.55)
        AudioServicesPlaySystemSound(1103)
    }

    static func playStash() {
        AudioServicesPlaySystemSound(1053)
    }
}

// MARK: - Place burst

private struct DecorationPlaceBurst: View {
    let scale: CGFloat
    @State private var animate = false

    var body: some View {
        ZStack {
            ForEach(0..<8, id: \.self) { i in
                Circle()
                    .fill(Color(red: 0.92, green: 0.84, blue: 0.55).opacity(0.55))
                    .frame(width: 7 * scale, height: 7 * scale)
                    .offset(
                        x: cos(Double(i) * .pi / 4) * (animate ? 26 * scale : 4 * scale),
                        y: sin(Double(i) * .pi / 4) * (animate ? 26 * scale : 4 * scale)
                    )
                    .opacity(animate ? 0 : 0.9)
            }
            Circle()
                .stroke(Color.white.opacity(0.75), lineWidth: 2 * scale)
                .frame(width: animate ? 54 * scale : 8 * scale, height: animate ? 54 * scale : 8 * scale)
                .opacity(animate ? 0 : 0.85)
        }
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.easeOut(duration: 0.42)) {
                animate = true
            }
        }
    }
}

// MARK: - Models

private enum DecorationCategory: String, CaseIterable, Identifiable {
    case furniture = "家具"
    case wall = "墙饰"
    case lighting = "灯饰"
    case rug = "地毯"

    var id: String { rawValue }
}

private enum DecorationLayer: Int, Codable, Comparable {
    case rug = 0
    case floor = 1
    case furniture = 2
    case lighting = 3
    case wall = 4

    static func < (lhs: DecorationLayer, rhs: DecorationLayer) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

private struct DecorationCatalogItem: Identifiable {
    let id: String
    let name: String
    let asset: String
    let categories: [DecorationCategory]
    let layer: DecorationLayer
    let defaultScale: CGFloat
    let owned: Bool

    static let all: [DecorationCatalogItem] = [
        DecorationCatalogItem(id: "eaf6a", name: "海风床", asset: "eaf6a", categories: [.furniture], layer: .furniture, defaultScale: 1.22, owned: true),
        DecorationCatalogItem(id: "98b", name: "原木书桌", asset: "98b", categories: [.furniture], layer: .furniture, defaultScale: 1.15, owned: true),
        DecorationCatalogItem(id: "951e", name: "暖光台灯", asset: "951e", categories: [.furniture, .lighting], layer: .lighting, defaultScale: 1.08, owned: true),
        DecorationCatalogItem(id: "987", name: "蓝色地毯", asset: "987", categories: [.furniture, .rug], layer: .rug, defaultScale: 1.35, owned: true),
        DecorationCatalogItem(id: "97d", name: "条纹木床", asset: "97d", categories: [.furniture], layer: .furniture, defaultScale: 1.18, owned: true),
        DecorationCatalogItem(id: "b64", name: "复古书桌", asset: "b64", categories: [.furniture], layer: .furniture, defaultScale: 1.12, owned: true),
        DecorationCatalogItem(id: "362", name: "床头台灯", asset: "362", categories: [.lighting], layer: .lighting, defaultScale: 1.05, owned: true),
        DecorationCatalogItem(id: "1e51", name: "圆形地毯", asset: "1e51", categories: [.rug], layer: .rug, defaultScale: 1.32, owned: true),
        DecorationCatalogItem(id: "73a", name: "海景墙画", asset: "73a", categories: [.wall], layer: .wall, defaultScale: 1.12, owned: true),
    ]

    func matches(_ category: DecorationCategory) -> Bool {
        categories.contains(category)
    }
}

private struct PlacedDecoration: Identifiable, Codable, Equatable {
    let id: String
    let catalogId: String
    let asset: String
    let name: String
    var normX: CGFloat
    var normY: CGFloat
    var rotationDegrees: Double
    var scale: CGFloat
    var layer: Int

    static func new(from item: DecorationCatalogItem, at norm: CGPoint) -> PlacedDecoration {
        PlacedDecoration(
            id: UUID().uuidString,
            catalogId: item.id,
            asset: item.asset,
            name: item.name,
            normX: norm.x,
            normY: norm.y,
            rotationDegrees: 0,
            scale: item.defaultScale,
            layer: item.layer.rawValue
        )
    }

    var decorationLayer: DecorationLayer {
        DecorationLayer(rawValue: layer) ?? .furniture
    }

    enum CodingKeys: String, CodingKey {
        case id, catalogId, asset, name, normX, normY, rotationDegrees, scale, layer
    }

    init(
        id: String,
        catalogId: String,
        asset: String,
        name: String,
        normX: CGFloat,
        normY: CGFloat,
        rotationDegrees: Double,
        scale: CGFloat,
        layer: Int
    ) {
        self.id = id
        self.catalogId = catalogId
        self.asset = asset
        self.name = name
        self.normX = normX
        self.normY = normY
        self.rotationDegrees = rotationDegrees
        self.scale = scale
        self.layer = layer
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        catalogId = try c.decode(String.self, forKey: .catalogId)
        asset = try c.decode(String.self, forKey: .asset)
        name = try c.decode(String.self, forKey: .name)
        normX = try c.decode(CGFloat.self, forKey: .normX)
        normY = try c.decode(CGFloat.self, forKey: .normY)
        rotationDegrees = try c.decode(Double.self, forKey: .rotationDegrees)
        scale = try c.decodeIfPresent(CGFloat.self, forKey: .scale) ?? 1.0
        let catalogKey = catalogId
        let assetKey = asset
        if let savedLayer = try c.decodeIfPresent(Int.self, forKey: .layer) {
            layer = savedLayer
        } else if let match = DecorationCatalogItem.all.first(where: { $0.id == catalogKey || $0.asset == assetKey }) {
            layer = match.layer.rawValue
        } else {
            layer = Self.fallbackLayer(for: assetKey).rawValue
        }
    }

    private static func fallbackLayer(for asset: String) -> DecorationLayer {
        switch asset {
        case "987", "1e51": return .rug
        case "951e", "362": return .lighting
        case "73a": return .wall
        default: return .furniture
        }
    }
}

private struct SavedDecorationLayout: Codable {
    var items: [PlacedDecoration]
}

private struct RoomPlacementRect {
    let minX: CGFloat
    let minY: CGFloat
    let width: CGFloat
    let height: CGFloat

    var maxX: CGFloat { minX + width }
    var maxY: CGFloat { minY + height }

    func contains(_ point: CGPoint) -> Bool {
        point.x >= minX && point.x <= maxX && point.y >= minY && point.y <= maxY
    }

    func clampedNormalized(x: CGFloat, y: CGFloat) -> CGPoint {
        CGPoint(
            x: min(max(x, 0.06), 0.94),
            y: min(max(y, 0.08), 0.92)
        )
    }

    func normalized(from point: CGPoint) -> CGPoint {
        guard width > 1, height > 1 else { return CGPoint(x: 0.5, y: 0.5) }
        return clampedNormalized(
            x: (point.x - minX) / width,
            y: (point.y - minY) / height
        )
    }

    func globalPoint(normX: CGFloat, normY: CGFloat) -> CGPoint {
        CGPoint(x: minX + normX * width, y: minY + normY * height)
    }
}

private enum CatalogDragPayload {
    case catalog(DecorationCatalogItem)
    case placed(String)
}

private struct LandingBurstToken: Identifiable {
    let id = UUID()
    let point: CGPoint
}

// MARK: - Page

struct CottageDecorationModePageView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.applicationIntent) private var applicationIntent
    private var totalCoins: Int { applicationIntent.productionFlowViewState.totalCoins }
    private var layoutJSON: String { applicationIntent.productionFlowViewState.cottageDecorationLayout }

    @State private var selectedCategory: DecorationCategory = .furniture
    @State private var showSaveConfirmation = false
    @State private var placedItems: [PlacedDecoration] = []
    @State private var selectedPlacedId: String?
    @State private var activeDrag: CatalogDragPayload?
    @State private var dragLocation: CGPoint = .zero
    @State private var landingPulseIds: Set<String> = []
    @State private var landingBurstPoints: [LandingBurstToken] = []
    @State private var pinchBaseScale: CGFloat?
    @State private var didSeedDemoLayout = false

    private var draggingPlacedId: String? {
        if case .placed(let id) = activeDrag { return id }
        return nil
    }

    private var sortedPlacedItems: [PlacedDecoration] {
        placedItems.sorted {
            if $0.layer != $1.layer { return $0.layer < $1.layer }
            return $0.id < $1.id
        }
    }

    private var filteredItems: [DecorationCatalogItem] {
        DecorationCatalogItem.all.filter { $0.matches(selectedCategory) }
    }

    var body: some View {
        GeometryReader { geo in
            let s = DM.scale(geo.size.width)
            let safeTop = AppSafeAreaInset.keyWindowTop()
            let safeBottom = AppSafeAreaInset.keyWindowBottom()
            let panelH = geo.size.height * DM.bottomPanelRatio
            let room = roomRect(
                canvasSize: geo.size,
                panelHeight: panelH,
                safeTop: safeTop,
                scale: s
            )

            ZStack(alignment: .top) {
                roomBackdrop

                roomInteractionOverlay(room: room)

                placedFurnitureLayer(scale: s, room: room)

                ForEach(landingBurstPoints) { burst in
                    DecorationPlaceBurst(scale: s)
                        .position(burst.point)
                        .zIndex(150)
                }

                VStack(spacing: 0) {
                    topBar(scale: s, safeTop: safeTop)
                        .padding(.top, safeTop + 4 * s)

                    instructionBanner(scale: s)
                        .padding(.top, 8 * s)

                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .allowsHitTesting(activeDrag == nil)

                sideActionButtons(scale: s, panelHeight: panelH)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
                    .allowsHitTesting(activeDrag == nil)

                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    bottomPanel(scale: s, safeBottom: safeBottom, room: room)
                        .frame(height: panelH)
                }

                if let activeDrag {
                    dragPreview(scale: s, payload: activeDrag)
                        .position(dragLocation)
                        .scaleEffect(1.12)
                        .shadow(color: .black.opacity(0.28), radius: 18 * s, y: 10 * s)
                        .animation(.interactiveSpring(response: 0.2, dampingFraction: 0.76), value: dragLocation)
                        .allowsHitTesting(false)
                        .zIndex(200)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .coordinateSpace(name: "decorationRoot")
            .contentShape(Rectangle())
            .onTapGesture {
                if activeDrag == nil {
                    selectedPlacedId = nil
                }
            }
        }
        .ignoresSafeArea()
        .onAppear {
            loadSavedLayout()
            seedDemoLayoutIfNeeded()
        }
        .alert("布置已保存", isPresented: $showSaveConfirmation) {
            Button("好的", role: .cancel) {}
        } message: {
            Text("当前摆放方案已记录，下次进入装饰模式会自动恢复。")
        }
    }

    // MARK: - Room geometry

    private func roomRect(
        canvasSize: CGSize,
        panelHeight: CGFloat,
        safeTop: CGFloat,
        scale s: CGFloat
    ) -> RoomPlacementRect {
        let top = safeTop + 108 * s
        let bottom = canvasSize.height - panelHeight - 8 * s
        let height = max(120 * s, bottom - top)
        return RoomPlacementRect(
            minX: 12 * s,
            minY: top,
            width: canvasSize.width - 24 * s,
            height: height
        )
    }

    // MARK: - Room tap (cycle stacked pieces, e.g. rug under bed)

    private func roomInteractionOverlay(room: RoomPlacementRect) -> some View {
        Color.clear
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .named("decorationRoot"))
                    .onEnded { value in
                        guard activeDrag == nil else { return }
                        guard room.contains(value.location) else { return }
                        selectPiece(at: value.location, room: room)
                    }
            )
            .allowsHitTesting(activeDrag == nil)
    }

    private func selectPiece(at point: CGPoint, room: RoomPlacementRect) {
        let norm = room.normalized(from: point)
        let hits = placedItems.filter { placed in
            let radius = hitRadius(for: placed)
            let dx = abs(placed.normX - norm.x)
            let dy = abs(placed.normY - norm.y)
            return dx <= radius && dy <= radius
        }
        .sorted { lhs, rhs in
            if lhs.layer != rhs.layer { return lhs.layer > rhs.layer }
            if lhs.id == selectedPlacedId { return false }
            if rhs.id == selectedPlacedId { return true }
            return lhs.id > rhs.id
        }

        guard let first = hits.first else {
            selectedPlacedId = nil
            return
        }
        if selectedPlacedId == first.id, hits.count > 1, let idx = hits.firstIndex(where: { $0.id == first.id }), idx + 1 < hits.count {
            selectedPlacedId = hits[idx + 1].id
        } else {
            selectedPlacedId = first.id
        }
    }

    private func hitRadius(for placed: PlacedDecoration) -> CGFloat {
        switch placed.decorationLayer {
        case .rug: return 0.22
        case .wall: return 0.14
        case .lighting: return 0.12
        default: return 0.16
        }
    }

    // MARK: - Placed furniture

    private func placedFurnitureLayer(scale s: CGFloat, room: RoomPlacementRect) -> some View {
        ZStack {
            ForEach(sortedPlacedItems) { placed in
                placedPieceView(placed: placed, scale: s, room: room)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func placedPieceView(placed: PlacedDecoration, scale s: CGFloat, room: RoomPlacementRect) -> some View {
        let selected = placed.id == selectedPlacedId
        let point = room.globalPoint(normX: placed.normX, normY: placed.normY)
        let pieceSize = placedPieceSize(scale: s, placed: placed)
        let isDragging = draggingPlacedId == placed.id
        let isLanding = landingPulseIds.contains(placed.id)

        return ZStack {
            if selected, !isDragging {
                RoundedRectangle(cornerRadius: 10 * s, style: .continuous)
                    .strokeBorder(DM.selectionStroke, lineWidth: 2.5 * s)
                    .frame(width: pieceSize + 16 * s, height: pieceSize + 16 * s)
            }

            decorationAssetImage(placed.asset, size: pieceSize)
                .rotationEffect(.degrees(placed.rotationDegrees))
                .shadow(color: .black.opacity(isDragging ? 0.08 : 0.24), radius: 8 * s, y: 5 * s)
        }
        .scaleEffect(isLanding ? 1.1 : 1)
        .position(point)
        .opacity(isDragging ? 0.35 : 1)
        .zIndex(selected ? 120 : Double(placed.layer) + 1)
        .highPriorityGesture(placedDragGesture(placedId: placed.id, room: room))
        .simultaneousGesture(placedPinchGesture(placedId: placed.id))
        .onTapGesture {
            selectPiece(at: point, room: room)
        }
        .animation(.spring(response: 0.34, dampingFraction: 0.72), value: placed.normX)
        .animation(.spring(response: 0.34, dampingFraction: 0.72), value: placed.normY)
        .animation(.spring(response: 0.34, dampingFraction: 0.72), value: placed.scale)
        .animation(.spring(response: 0.28, dampingFraction: 0.68), value: isLanding)
    }

    private func basePieceSize(scale s: CGFloat, asset: String) -> CGFloat {
        switch asset {
        case "987", "1e51": return 290 * s
        case "eaf6a", "97d": return 320 * s
        case "98b", "b64": return 280 * s
        case "951e", "362": return 200 * s
        case "73a": return 230 * s
        default: return 250 * s
        }
    }

    private func placedPieceSize(scale s: CGFloat, placed: PlacedDecoration) -> CGFloat {
        basePieceSize(scale: s, asset: placed.asset) * placed.scale
    }

    private func placedDragGesture(placedId: String, room: RoomPlacementRect) -> some Gesture {
        DragGesture(minimumDistance: 2, coordinateSpace: .named("decorationRoot"))
            .onChanged { value in
                if activeDrag == nil {
                    CottageDecorationSFX.playPickUp()
                }
                activeDrag = .placed(placedId)
                dragLocation = value.location
                selectedPlacedId = placedId
            }
            .onEnded { value in
                withAnimation(.spring(response: 0.36, dampingFraction: 0.78)) {
                    updatePlacedPosition(id: placedId, point: value.location, room: room)
                }
                if let placed = placedItems.first(where: { $0.id == placedId }) {
                    triggerLandingPulse(for: placedId, at: room.globalPoint(normX: placed.normX, normY: placed.normY))
                }
                CottageDecorationSFX.playPlace()
                activeDrag = nil
            }
    }

    private func placedPinchGesture(placedId: String) -> some Gesture {
        MagnificationGesture()
            .onChanged { value in
                guard selectedPlacedId == placedId,
                      let idx = placedItems.firstIndex(where: { $0.id == placedId }) else { return }
                if pinchBaseScale == nil {
                    pinchBaseScale = placedItems[idx].scale
                    CottageDecorationSFX.playResize()
                }
                let base = pinchBaseScale ?? placedItems[idx].scale
                let next = min(DM.maxPieceScale, max(DM.minPieceScale, base * value))
                placedItems[idx].scale = next
            }
            .onEnded { _ in
                pinchBaseScale = nil
            }
    }

    private func updatePlacedPosition(id: String, point: CGPoint, room: RoomPlacementRect) {
        guard let idx = placedItems.firstIndex(where: { $0.id == id }) else { return }
        let norm = room.normalized(from: point)
        placedItems[idx].normX = norm.x
        placedItems[idx].normY = norm.y
    }

    private func triggerLandingPulse(for id: String, at point: CGPoint) {
        landingPulseIds.insert(id)
        let token = LandingBurstToken(point: point)
        landingBurstPoints.append(token)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            landingPulseIds.remove(id)
            landingBurstPoints.removeAll { $0.id == token.id }
        }
    }

    @ViewBuilder
    private func dragPreview(scale s: CGFloat, payload: CatalogDragPayload) -> some View {
        switch payload {
        case .catalog(let item):
            let preview = previewPlaced(from: item)
            decorationAssetImage(item.asset, size: placedPieceSize(scale: s, placed: preview))
                .shadow(color: .black.opacity(0.34), radius: 14 * s, y: 7 * s)
        case .placed(let id):
            if let placed = placedItems.first(where: { $0.id == id }) {
                decorationAssetImage(placed.asset, size: placedPieceSize(scale: s, placed: placed))
                    .rotationEffect(.degrees(placed.rotationDegrees))
                    .shadow(color: .black.opacity(0.34), radius: 14 * s, y: 7 * s)
            }
        }
    }

    private func previewPlaced(from item: DecorationCatalogItem) -> PlacedDecoration {
        PlacedDecoration.new(from: item, at: CGPoint(x: 0.5, y: 0.5))
    }

    // MARK: - Catalog drag

    private func catalogDragGesture(item: DecorationCatalogItem, room: RoomPlacementRect) -> some Gesture {
        DragGesture(minimumDistance: 6, coordinateSpace: .named("decorationRoot"))
            .onChanged { value in
                if activeDrag == nil {
                    CottageDecorationSFX.playPickUp()
                }
                activeDrag = .catalog(item)
                dragLocation = value.location
            }
            .onEnded { value in
                defer { activeDrag = nil }
                guard room.contains(value.location) else { return }
                let norm = room.normalized(from: value.location)
                let placed = PlacedDecoration.new(from: item, at: norm)
                let dropPoint = room.globalPoint(normX: norm.x, normY: norm.y)
                withAnimation(.spring(response: 0.4, dampingFraction: 0.72)) {
                    placedItems.append(placed)
                    selectedPlacedId = placed.id
                }
                triggerLandingPulse(for: placed.id, at: dropPoint)
                CottageDecorationSFX.playPlace()
            }
    }

    // MARK: - Background

    private var roomBackdrop: some View {
        Group {
            if UIImage(named: "5ec7") != nil {
                Image("5ec7")
                    .resizable()
                    .renderingMode(.original)
                    .interpolation(.high)
                    .scaledToFill()
            } else {
                Color(red: 0.72, green: 0.58, blue: 0.42)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .ignoresSafeArea()
    }

    // MARK: - Top bar

    private func topBar(scale s: CGFloat, safeTop: CGFloat) -> some View {
        ZStack {
            Text("装饰模式")
                .gameFont(.hero, scale: s)
                .foregroundStyle(DM.titleWhite)
                .shadow(color: .black.opacity(0.4), radius: 4 * s, y: 2 * s)

            HStack(spacing: 0) {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .gameFont(.rowTitle, scale: s)
                        .foregroundStyle(DM.accentBlue)
                        .frame(width: 40 * s, height: 40 * s)
                        .background(Circle().fill(Color.white.opacity(0.96)))
                        .shadow(color: .black.opacity(0.12), radius: 5 * s, y: 2 * s)
                }
                .buttonStyle(.plain)

                Spacer(minLength: 0)

                coinCapsule(scale: s)
            }
            .padding(.horizontal, DM.pagePad * s)
        }
        .padding(.bottom, 2 * s)
    }

    private func coinCapsule(scale s: CGFloat) -> some View {
        HStack(spacing: 5 * s) {
            decorationAssetImage("628", size: 18 * s)
            Text(formattedNumber(totalCoins))
                .gameFont(.hint, scale: s)
                .foregroundStyle(DM.titleWhite)
        }
        .padding(.horizontal, 12 * s)
        .padding(.vertical, 7 * s)
        .background(
            Capsule(style: .continuous)
                .fill(Color(red: 0.10, green: 0.22, blue: 0.42).opacity(0.55))
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(Color.white.opacity(0.28), lineWidth: 1)
                }
        )
    }

    private func instructionBanner(scale s: CGFloat) -> some View {
        Text("列表左右滑动浏览；拖住右下角把手放入房间。选中后可双指缩放、侧栏调节大小")
            .gameFont(.chip, scale: s)
            .foregroundStyle(DM.ink.opacity(0.85))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16 * s)
            .padding(.vertical, 9 * s)
            .background {
                Capsule(style: .continuous)
                    .fill(DM.hintFill)
                    .shadow(color: .black.opacity(0.08), radius: 6 * s, y: 2 * s)
            }
            .padding(.horizontal, 16 * s)
            .frame(maxWidth: .infinity)
    }

    // MARK: - Side actions

    private func sideActionButtons(scale s: CGFloat, panelHeight: CGFloat) -> some View {
        let roomH = UIScreen.main.bounds.height - panelHeight
        return VStack(spacing: 12 * s) {
            sideActionButton(scale: s, icon: "plus.magnifyingglass", label: "放大") {
                scaleSelectedPiece(by: 1.08)
            }
            sideActionButton(scale: s, icon: "minus.magnifyingglass", label: "缩小") {
                scaleSelectedPiece(by: 0.92)
            }
            sideActionButton(scale: s, icon: "arrow.triangle.2.circlepath", label: "旋转") {
                rotateSelectedPiece()
            }
            sideActionButton(scale: s, icon: "archivebox", label: "收纳") {
                stashSelectedPiece()
            }
        }
        .padding(.trailing, 10 * s)
        .padding(.top, roomH * 0.30)
    }

    private func scaleSelectedPiece(by factor: CGFloat) {
        guard let id = selectedPlacedId,
              let idx = placedItems.firstIndex(where: { $0.id == id }) else { return }
        let next = min(DM.maxPieceScale, max(DM.minPieceScale, placedItems[idx].scale * factor))
        guard abs(next - placedItems[idx].scale) > 0.001 else { return }
        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
            placedItems[idx].scale = next
        }
        CottageDecorationSFX.playResize()
    }

    private func rotateSelectedPiece() {
        guard let id = selectedPlacedId,
              let idx = placedItems.firstIndex(where: { $0.id == id }) else { return }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
            placedItems[idx].rotationDegrees = (placedItems[idx].rotationDegrees + 90).truncatingRemainder(dividingBy: 360)
        }
        CottageDecorationSFX.playRotate()
    }

    private func stashSelectedPiece() {
        guard let id = selectedPlacedId else { return }
        withAnimation(.easeOut(duration: 0.22)) {
            placedItems.removeAll { $0.id == id }
            selectedPlacedId = nil
        }
        CottageDecorationSFX.playStash()
    }

    private func sideActionButton(scale s: CGFloat, icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 5 * s) {
                Image(systemName: icon)
                    .font(.system(size: 17 * s, weight: .semibold))
                    .foregroundStyle(DM.accentBlue)
                    .frame(width: 44 * s, height: 44 * s)
                    .background {
                        Circle()
                            .fill(DM.glassFill)
                            .shadow(color: .black.opacity(0.1), radius: 5 * s, y: 2 * s)
                    }

                Text(label)
                    .gameFont(.microHeavy, scale: s)
                    .foregroundStyle(DM.titleWhite)
                    .shadow(color: .black.opacity(0.45), radius: 2 * s, y: 1 * s)
            }
        }
        .buttonStyle(.plain)
        .disabled(selectedPlacedId == nil)
        .opacity(selectedPlacedId == nil ? 0.45 : 1)
    }

    // MARK: - Bottom panel

    private func bottomPanel(scale s: CGFloat, safeBottom: CGFloat, room: RoomPlacementRect) -> some View {
        VStack(spacing: 0) {
            categoryTabs(scale: s)
                .padding(.top, 10 * s)
                .padding(.horizontal, 10 * s)

            ScrollView(.horizontal, showsIndicators: true) {
                HStack(spacing: 14 * s) {
                    ForEach(filteredItems) { item in
                        catalogCard(scale: s, item: item, room: room)
                    }
                }
                .padding(.horizontal, 16 * s)
                .padding(.vertical, 10 * s)
                .padding(.trailing, 24 * s)
            }
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            .scrollIndicators(.visible, axes: .horizontal)

            saveLayoutButton(scale: s)
                .padding(.horizontal, 16 * s)
                .padding(.bottom, max(safeBottom, 8) + 8 * s)
        }
        .frame(maxWidth: .infinity)
        .background {
            UnevenRoundedRectangle(topLeadingRadius: 22 * s, topTrailingRadius: 22 * s)
                .fill(DM.panelFill)
                .shadow(color: .black.opacity(0.12), radius: 12 * s, y: -4 * s)
        }
    }

    private func categoryTabs(scale s: CGFloat) -> some View {
        HStack(spacing: 0) {
            ForEach(DecorationCategory.allCases) { cat in
                let active = cat == selectedCategory
                Button {
                    withAnimation(.easeOut(duration: 0.18)) {
                        selectedCategory = cat
                    }
                } label: {
                    Text(cat.rawValue)
                        .gameFont(.hint, scale: s)
                        .foregroundStyle(active ? Color.white : DM.tabInactive)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8 * s)
                        .background {
                            if active {
                                RoundedRectangle(cornerRadius: 10 * s, style: .continuous)
                                    .fill(DM.accentBlue)
                            }
                        }
                }
                .buttonStyle(.plain)

                if cat != DecorationCategory.allCases.last {
                    Rectangle()
                        .fill(Color(red: 0.88, green: 0.89, blue: 0.91))
                        .frame(width: 1, height: 20 * s)
                }
            }
        }
        .padding(4 * s)
        .background {
            RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                .fill(Color(red: 0.96, green: 0.97, blue: 0.98))
        }
    }

    private func catalogCard(scale s: CGFloat, item: DecorationCatalogItem, room: RoomPlacementRect) -> some View {
        VStack(spacing: 0) {
            Text(item.name)
                .gameFont(.rowTitle, scale: s)
                .foregroundStyle(DM.ink)
                .lineLimit(1)
                .padding(.top, 10 * s)
                .padding(.horizontal, 8 * s)

            ZStack(alignment: .bottomTrailing) {
                decorationAssetImage(item.asset, size: 88 * s)
                    .frame(height: 92 * s)
                    .padding(.vertical, 4 * s)
                    .frame(maxWidth: .infinity)

                catalogDragHandle(scale: s, item: item, room: room)
                    .padding(6 * s)
            }
            .frame(height: 100 * s)

            Text("拖右下角把手放入")
                .gameFont(.micro, scale: s)
                .foregroundStyle(DM.accentBlue.opacity(0.9))
                .padding(.bottom, 4 * s)

            Text(item.owned ? "✓ 已拥有" : "× 未拥有")
                .gameFont(.caption, scale: s)
                .foregroundStyle(DM.ownedBarText)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6 * s)
                .background(DM.ownedBarFill)
        }
        .frame(width: DM.catalogCardWidth * s)
        .background {
            RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                .fill(DM.cardFill)
                .overlay {
                    RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                        .strokeBorder(DM.cardBorder, lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.06), radius: 4 * s, y: 2 * s)
        }
        .clipShape(RoundedRectangle(cornerRadius: 14 * s, style: .continuous))
    }

    private func catalogDragHandle(
        scale s: CGFloat,
        item: DecorationCatalogItem,
        room: RoomPlacementRect
    ) -> some View {
        Image(systemName: "arrow.up.left.and.arrow.down.right")
            .font(.system(size: 13 * s, weight: .bold))
            .foregroundStyle(DM.accentBlue)
            .frame(width: 30 * s, height: 30 * s)
            .background {
                Circle()
                    .fill(DM.dragHandleFill)
                    .overlay {
                        Circle()
                            .strokeBorder(DM.accentBlue.opacity(0.35), lineWidth: 1)
                    }
            }
            .contentShape(Circle())
            .highPriorityGesture(catalogDragGesture(item: item, room: room))
    }

    private func saveLayoutButton(scale s: CGFloat) -> some View {
        Button {
            persistLayout()
            CottageDecorationSFX.playPlace()
            showSaveConfirmation = true
        } label: {
            Text("保存布置")
                .gameFont(.rowTitle, scale: s)
                .foregroundStyle(DM.ink)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14 * s)
                .background {
                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [DM.saveGradientTop, DM.saveGradientBottom],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .shadow(color: Color(red: 1.0, green: 0.7, blue: 0.2).opacity(0.45), radius: 8 * s, y: 3 * s)
                }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Persistence

    private func loadSavedLayout() {
        guard !layoutJSON.isEmpty,
              let data = layoutJSON.data(using: .utf8),
              let saved = try? JSONDecoder().decode(SavedDecorationLayout.self, from: data) else { return }
        placedItems = saved.items
        if !placedItems.isEmpty {
            didSeedDemoLayout = true
        }
    }

    private func seedDemoLayoutIfNeeded() {
        guard !didSeedDemoLayout, placedItems.isEmpty else { return }
        didSeedDemoLayout = true
        guard let rug = DecorationCatalogItem.all.first(where: { $0.asset == "987" }),
              let bed = DecorationCatalogItem.all.first(where: { $0.asset == "eaf6a" }) else { return }
        var rugPlaced = PlacedDecoration.new(from: rug, at: CGPoint(x: 0.50, y: 0.70))
        rugPlaced.scale = 1.38
        var bedPlaced = PlacedDecoration.new(from: bed, at: CGPoint(x: 0.40, y: 0.58))
        bedPlaced.scale = 1.2
        placedItems = [rugPlaced, bedPlaced]
    }

    private func persistLayout() {
        let payload = SavedDecorationLayout(items: placedItems)
        guard let data = try? JSONEncoder().encode(payload),
              let json = String(data: data, encoding: .utf8) else { return }
        Task { _ = await applicationIntent.saveCottageDecorationLayout(json) }
    }

    // MARK: - Helpers

    @ViewBuilder
    private func decorationAssetImage(_ name: String, size: CGFloat) -> some View {
        if UIImage(named: name) != nil {
            Image(name)
                .resizable()
                .renderingMode(.original)
                .interpolation(.high)
                .scaledToFit()
                .frame(width: size, height: size)
        }
    }

    private func formattedNumber(_ value: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        return f.string(from: NSNumber(value: value)) ?? "\(value)"
    }
}

#if DEBUG
#Preview("Cottage Decoration Mode") {
    CottageDecorationModePageView()
}
#endif
