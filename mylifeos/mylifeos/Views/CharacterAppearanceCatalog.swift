import Foundation
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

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

    func wearableAssetName(for assetName: String) -> String {
        switch self {
        case .top:
            switch assetName {
            case "4b8d": "wear_top_4b8d"
            case "0877f": "wear_top_0877f"
            case "4326": "wear_top_4326"
            case "a3075": "wear_top_a3075"
            case "c198f": "wear_top_c198f"
            case "cd96": "wear_top_cd96"
            default: "wear_top_4b8d"
            }
        case .hair:
            switch assetName {
            case "6bd": "6bd"
            case "27e": "27e"
            case "50f": "50f"
            case "62": "62 1"
            case "51": "51"
            case "df": "df"
            default: "6bd"
            }
        case .shoes:
            switch assetName {
            case "1cb6": "wear_shoes_1cb6"
            case "3079": "wear_shoes_3079"
            case "a3a": "wear_shoes_a3a"
            case "cc04": "wear_shoes_cc04"
            case "d6fb": "wear_shoes_d6fb"
            default: "wear_shoes_\(assetName)"
            }
        case .accessory:
            switch assetName {
            case "3b": "wear_accessory_3b"
            case "9a": "wear_accessory_9a"
            case "a0": "wear_accessory_a0"
            case "a4": "wear_accessory_a4"
            case "f3": "wear_accessory_f3"
            default: "wear_accessory_a0"
            }
        case .back:
            switch assetName {
            case "6bbf": "wear_back_6bbf"
            case "8eb7": "wear_back_8eb7"
            case "059c2": "wear_back_059c2"
            case "417c": "wear_back_417c"
            case "fe60": "wear_back_fe60"
            default: "wear_back_6bbf"
            }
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
    var hair = "6bd"
    var top = "4b8d"
    var pants = "1fc4"
    var shoes = "1cb6"
    var accessory = "a0"
    var back = ""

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
            item("6bd", "风语凌乱"),
            item("27e", "海风中分"),
            item("50f", "潮流背头"),
            item("62", "勇者精神"),
            item("51", "阳光少年"),
            item("df", "冒险短发"),
        ],
        .top: [
            item("4b8d", "绿色探险夹克"),
            item("0877f", "橙色探险外套"),
            item("4326", "紫晶暗影外套"),
            item("a3075", "蓝色海岛衫"),
            item("c198f", "青色制服夹克"),
            item("cd96", "棕色冒险马甲"),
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
            item("1cb6", "棕色系带鞋"),
            item("3079", "棕色搭扣鞋"),
            item("a3a", "蓝色甲板鞋"),
            item("cc04", "深棕长靴"),
            item("d6fb", "金属头靴"),
        ],
        .accessory: [
            item("3b", "飞行护目镜"),
            item("9a", "贝壳项链"),
            item("a0", "罗盘项链"),
            item("a4", "圆框眼镜"),
            item("f3", "黄色围巾"),
        ],
        .back: [
            item("6bbf", "蓝色探险背包", locked: true),
            item("8eb7", "卷毯旅行背包", locked: true),
            item("059c2", "锚纹皮革背包", locked: true),
            item("417c", "望远镜探险背包", locked: true),
            item("fe60", "罗盘旅行背包", locked: true),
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

        defaults.removeObject(
            forKey: storagePrefix + CharacterAppearanceCategory.back.rawValue
        )

        for category in CharacterAppearanceCategory.allCases where category != .hair && category != .back {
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
        for category in CharacterAppearanceCategory.allCases where category != .back {
            guard let item = CharacterAppearanceCatalog.item(
                named: selection[category],
                in: category
            ), !item.locked else {
                return false
            }
        }

        guard CharacterHairSelectionStore.save(selection.hair, in: defaults) else { return false }

        defaults.removeObject(
            forKey: storagePrefix + CharacterAppearanceCategory.back.rawValue
        )

        for category in CharacterAppearanceCategory.allCases where category != .hair && category != .back {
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
                if layer != .back || !selection.back.isEmpty {
                    if headScale != 1.0, shouldScaleHead(for: layer) {
                        headAdjustedLayer(image(for: layer), layer: layer)
                    } else {
                        fixedLayer(image(for: layer), layer: layer)
                    }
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
            ["3b", "a4"].contains(selection.accessory)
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
        let assetName = category.wearableAssetName(for: selection[category])
#if canImport(UIKit)
        if category == .shoes, UIImage(named: assetName) == nil {
            print("[CharacterAppearance] Missing shoe overlay: \(assetName)")
        }
#endif
        return Image(assetName)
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
            base.mask(baseVisibilityMask(removingHead: headScale == 1.0))
        case .shoes:
            base
                .offset(
                    x: CharacterWardrobeRig.shoeOffsetX(for: selection.shoes),
                    y: CharacterWardrobeRig.shoeOffsetY(for: selection.shoes)
                )
        case .top:
            base
                .scaleEffect(
                    x: CharacterWardrobeRig.topScaleX(for: selection.top),
                    y: CharacterWardrobeRig.topScaleY(for: selection.top),
                    anchor: .top
                )
                .offset(y: CharacterWardrobeRig.topOffsetY(for: selection.top))
                .mask(topCoverageMask)
        case .hair:
            directHeadLayer(image)
        case .pants:
            base
                .scaleEffect(
                    x: 1,
                    y: CharacterWardrobeRig.legacyPantsScaleY,
                    anchor: .top
                )
                .offset(
                    x: CharacterWardrobeRig.pantsOffsetX(for: selection.pants),
                    y: CharacterWardrobeRig.legacyPantsOffsetY
                )
        case .back:
            base
                .scaleEffect(CharacterWardrobeRig.backScale, anchor: .center)
                .offset(y: CharacterWardrobeRig.backOffsetY)
        default:
            base
        }
    }

    private func directHeadLayer(_ image: Image) -> some View {
        image
            .renderingMode(.original)
            .resizable()
            .interpolation(.high)
            .antialiased(true)
            .scaledToFit()
            .frame(
                width: CharacterWardrobeRig.directHeadFrame.width,
                height: CharacterWardrobeRig.directHeadFrame.height
            )
            .mask(directHeadVisibilityMask)
            .scaleEffect(CharacterWardrobeRig.directHeadScale(for: selection.hair))
            .position(CharacterWardrobeRig.directHeadCenter)
            .allowsHitTesting(false)
    }

    @ViewBuilder
    private var directHeadVisibilityMask: some View {
        if ["51", "62"].contains(selection.hair) {
            ZStack {
                Rectangle()
                    .frame(
                        width: CharacterWardrobeRig.directHeadFrame.width,
                        height: 165
                    )
                    .position(x: 100, y: 82.5)

                RoundedRectangle(cornerRadius: 12)
                    .frame(width: 34, height: 36)
                    .position(
                        x: selection.hair == "51" ? 105 : 100,
                        y: 180
                    )
            }
            .frame(
                width: CharacterWardrobeRig.directHeadFrame.width,
                height: CharacterWardrobeRig.directHeadFrame.height
            )
        } else {
            Rectangle()
        }
    }

    private var topCoverageMask: some View {
        let mask = CharacterWardrobeRig.topCoverageMask

        return Path { path in
            path.addRect(mask)
        }
        .fill(Color.white, style: FillStyle(eoFill: true))
        .frame(
            width: CharacterWardrobeRig.previewViewport.width,
            height: CharacterWardrobeRig.previewViewport.height
        )
    }

    private func baseVisibilityMask(removingHead: Bool) -> some View {
        Path { path in
            path.addRect(
                CGRect(origin: .zero, size: CharacterWardrobeRig.previewViewport)
            )
            path.addRect(
                CharacterWardrobeRig.baseFootCutout(for: selection.shoes)
            )
            if removingHead {
                path.addRect(
                    CharacterWardrobeRig.baseHeadCutout(
                        for: selection.hair,
                        topAsset: selection.top
                    )
                )
            }
        }
        .fill(Color.white, style: FillStyle(eoFill: true))
        .frame(
            width: CharacterWardrobeRig.previewViewport.width,
            height: CharacterWardrobeRig.previewViewport.height
        )
    }

}
