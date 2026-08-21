import Foundation
import SwiftUI

enum CharacterAppearanceCategory: String, CaseIterable, Hashable {
    case hair = "发型"
    case top = "上衣"
    case pants = "裤子"
    case shoes = "鞋子"
    case accessory = "饰品"
    case back = "背饰"

    private var assetPrefix: String {
        switch self {
        case .hair: "hair"
        case .top: "top"
        case .pants: "pants"
        case .shoes: "shoes"
        case .accessory: "accessory"
        case .back: "back"
        }
    }

    var accessibilityKey: String { assetPrefix }

    func wearableAssetName(for assetName: String) -> String {
        switch self {
        case .top: assetName
        default: "wear_\(assetPrefix)_\(assetName)"
        }
    }
}

struct CharacterAppearanceItem: Identifiable, Equatable {
    let assetName: String
    let title: String
    let rating: Int
    let locked: Bool

    var id: String { assetName }
}

struct CharacterAppearanceSelection: Equatable {
    var hair = "0205"
    var top = "ad4ca"
    var pants = "1fc4"
    var shoes = "1aa9"
    var accessory = "24_c"
    var back = "25_a"

    subscript(category: CharacterAppearanceCategory) -> String {
        get {
            switch category {
            case .hair: hair
            case .top: top
            case .pants: pants
            case .shoes: shoes
            case .accessory: accessory
            case .back: back
            }
        }
        set {
            switch category {
            case .hair: hair = newValue
            case .top: top = newValue
            case .pants: pants = newValue
            case .shoes: shoes = newValue
            case .accessory: accessory = newValue
            case .back: back = newValue
            }
        }
    }
}

struct CharacterAppearanceCatalog {
    private static let catalog: [CharacterAppearanceCategory: [CharacterAppearanceItem]] = [
        .hair: [
            item("0205", "冒险短发"),
            item("6b8a", "海风中分"),
            item("8fca", "勇者精神"),
            item("6176", "阳光少年"),
            item("cc6c", "风语凌乱", rating: 0, locked: true),
            item("c2c1", "潮流背头", rating: 0, locked: true),
        ],
        .top: [
            item("7ac1", "棕色冒险马甲"),
            item("ad4ca", "绿色探险夹克"),
            item("b149", "橙色探险外套"),
            item("c24b", "蓝色海岛衫"),
            item("d395", "青色制服夹克"),
            item("f2a3", "紫晶暗影外套"),
        ],
        .pants: [
            item("1fc4", "棕色束带工装裤"),
            item("5e33", "深青工具工装裤"),
            item("96a6", "棕色格纹工装裤"),
            item("262b", "紫晶暗影工装裤"),
            item("833", "棕色工具工装裤"),
            item("f93ff", "米色束带工装裤"),
        ],
        .shoes: [
            item("2f3c", "紫晶长靴"),
            item("7dc9", "蓝色甲板鞋"),
            item("1aa9", "棕色长靴"),
            item("ea23", "搭扣皮鞋"),
            item("f900", "金属头靴"),
        ],
        .accessory: [
            item("24_c", "罗盘项链"),
            item("22_go", "飞行护目镜"),
            item("16_y", "黄色围巾"),
            item("14_ro", "圆框眼镜"),
            item("07_shell", "贝壳项链"),
        ],
        .back: [
            item("25_a", "探险背包"),
            item("19_a", "锚纹背包"),
            item("20_b", "蓝色旅行包"),
            item("21_tel", "望远镜背包"),
            item("23_r", "卷盖背包"),
        ],
    ]

    static func items(for category: CharacterAppearanceCategory) -> [CharacterAppearanceItem] {
        catalog[category] ?? []
    }

    static func item(
        named assetName: String,
        in category: CharacterAppearanceCategory
    ) -> CharacterAppearanceItem? {
        items(for: category).first { $0.assetName == assetName }
    }

    static func contains(_ assetName: String, in category: CharacterAppearanceCategory) -> Bool {
        item(named: assetName, in: category) != nil
    }

    private static func item(
        _ assetName: String,
        _ title: String,
        rating: Int = 4,
        locked: Bool = false
    ) -> CharacterAppearanceItem {
        CharacterAppearanceItem(
            assetName: assetName,
            title: title,
            rating: rating,
            locked: locked
        )
    }
}

enum CharacterAppearanceSelectionStore {
    private static let storagePrefix = "character_appearance_v1_"

    static func selectedSelection(
        in defaults: UserDefaults = .standard
    ) -> CharacterAppearanceSelection {
        var selection = CharacterAppearanceSelection()
        selection.hair = CharacterHairSelectionStore.selectedHairAsset(in: defaults)

        for category in CharacterAppearanceCategory.allCases where category != .hair {
            guard let stored = defaults.string(forKey: storagePrefix + category.rawValue),
                  CharacterAppearanceCatalog.contains(stored, in: category) else {
                continue
            }
            selection[category] = stored
        }
        return selection
    }

    @discardableResult
    static func save(
        _ selection: CharacterAppearanceSelection,
        in defaults: UserDefaults = .standard
    ) -> Bool {
        for category in CharacterAppearanceCategory.allCases {
            guard let item = CharacterAppearanceCatalog.item(
                named: selection[category],
                in: category
            ), !item.locked else {
                return false
            }
        }

        guard CharacterHairSelectionStore.save(selection.hair, in: defaults) else { return false }

        for category in CharacterAppearanceCategory.allCases where category != .hair {
            defaults.set(selection[category], forKey: storagePrefix + category.rawValue)
        }
        return true
    }
}

struct CharacterAppearancePreview: View {
    let selection: CharacterAppearanceSelection
    let headScale: CGFloat

    init(selection: CharacterAppearanceSelection, headScale: CGFloat = 1.0) {
        self.selection = selection
        self.headScale = headScale
    }

    var body: some View {
        fixedLayerStack
    }

    private var fixedLayerStack: some View {
        ZStack {
            ForEach(CharacterWardrobeRig.layerOrder, id: \.self) { layer in
                if headScale != 1.0, shouldScaleHead(for: layer) {
                    headAdjustedLayer(image(for: layer), layer: layer)
                } else {
                    fixedLayer(image(for: layer), layer: layer)
                }
            }
        }
        .frame(
            width: CharacterWardrobeRig.previewViewport.width,
            height: CharacterWardrobeRig.previewViewport.height
        )
    }

    private func shouldScaleHead(for layer: CharacterWardrobeLayer) -> Bool {
        switch layer {
        case .base, .hair:
            true
        case .accessory:
            ["22_go", "14_ro"].contains(selection.accessory)
        case .back, .top, .pants, .shoes:
            false
        }
    }

    private func headAdjustedLayer(
        _ image: Image,
        layer: CharacterWardrobeLayer
    ) -> some View {
        ZStack {
            fixedLayer(image, layer: layer)
                .mask(bodyWithoutHeadMask)

            fixedLayer(image, layer: layer)
                .mask(headSourceRegionMask)
                .scaleEffect(
                    headScale,
                    anchor: CharacterWardrobeRig.headScaleAnchor
                )
                .mask(enlargedHeadRegionMask)
        }
    }

    private var bodyWithoutHeadMask: some View {
        Path { path in
            path.addRect(
                CGRect(origin: .zero, size: CharacterWardrobeRig.previewViewport)
            )
            path.addRect(CharacterWardrobeRig.enlargedHeadMask)
        }
        .fill(Color.white, style: FillStyle(eoFill: true))
        .frame(
            width: CharacterWardrobeRig.previewViewport.width,
            height: CharacterWardrobeRig.previewViewport.height
        )
    }

    private var headSourceRegionMask: some View {
        let mask = CharacterWardrobeRig.headCutout

        return ZStack {
            Color.clear

            Rectangle()
                .fill(Color.white)
                .frame(width: mask.width, height: mask.height)
                .position(x: mask.midX, y: mask.midY)
        }
        .frame(
            width: CharacterWardrobeRig.previewViewport.width,
            height: CharacterWardrobeRig.previewViewport.height
        )
    }

    private var enlargedHeadRegionMask: some View {
        let mask = CharacterWardrobeRig.enlargedHeadMask

        return ZStack {
            Color.clear

            Rectangle()
                .fill(Color.white)
                .frame(width: mask.width, height: mask.height)
                .position(x: mask.midX, y: mask.midY)
        }
        .frame(
            width: CharacterWardrobeRig.previewViewport.width,
            height: CharacterWardrobeRig.previewViewport.height
        )
    }

    private func image(for layer: CharacterWardrobeLayer) -> Image {
        switch layer {
        case .base:
            Image(CharacterWardrobeRig.baseAssetName)
        case .back:
            wearableImage(for: .back)
        case .pants:
            wearableImage(for: .pants)
        case .top:
            wearableImage(for: .top)
        case .shoes:
            wearableImage(for: .shoes)
        case .accessory:
            wearableImage(for: .accessory)
        case .hair:
            wearableImage(for: .hair)
        }
    }

    private func wearableImage(for category: CharacterAppearanceCategory) -> Image {
        Image(category.wearableAssetName(for: selection[category]))
    }

    @ViewBuilder
    private func fixedLayer(
        _ image: Image,
        layer: CharacterWardrobeLayer
    ) -> some View {
        let base = image
            .renderingMode(.original)
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(
                width: CharacterWardrobeRig.previewCanvas.width,
                height: CharacterWardrobeRig.previewCanvas.height
            )
            .position(CharacterWardrobeRig.previewCenter)
            .allowsHitTesting(false)

        switch layer {
        case .base:
            base.mask(baseWithoutFeetMask)
        case .shoes:
            base
                .scaleEffect(
                    x: CharacterWardrobeRig.legacyShoesScaleX,
                    y: CharacterWardrobeRig.legacyShoesScaleY,
                    anchor: .bottom
                )
                .offset(y: CharacterWardrobeRig.legacyShoesOffsetY)
        case .top:
            base.mask(topCoverageMask)
        case .hair:
            base
                .scaleEffect(CharacterWardrobeRig.legacyHairScale, anchor: .top)
                .offset(y: CharacterWardrobeRig.legacyHairOffsetY)
        case .pants:
            base
                .scaleEffect(
                    x: 1,
                    y: CharacterWardrobeRig.legacyPantsScaleY,
                    anchor: .top
                )
                .offset(y: CharacterWardrobeRig.legacyPantsOffsetY)
        default:
            base
        }
    }

    private var topCoverageMask: some View {
        let mask = CharacterWardrobeRig.topCoverageMask

        return ZStack {
            Color.clear

            Rectangle()
                .fill(Color.white)
                .frame(width: mask.width, height: mask.height)
                .position(x: mask.midX, y: mask.midY)
        }
        .frame(
            width: CharacterWardrobeRig.previewViewport.width,
            height: CharacterWardrobeRig.previewViewport.height
        )
    }

    private var baseWithoutFeetMask: some View {
        Path { path in
            path.addRect(
                CGRect(origin: .zero, size: CharacterWardrobeRig.previewViewport)
            )
            path.addRect(CharacterWardrobeRig.baseFootCutout)
        }
        .fill(Color.white, style: FillStyle(eoFill: true))
        .frame(
            width: CharacterWardrobeRig.previewViewport.width,
            height: CharacterWardrobeRig.previewViewport.height
        )
    }

}
