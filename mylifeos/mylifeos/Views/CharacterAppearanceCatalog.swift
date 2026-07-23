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

    func wearableAssetName(for assetName: String) -> String {
        "wear_\(assetPrefix)_\(assetName)"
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
    var top = "01_gree"
    var pants = "05_"
    var shoes = "08_br"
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
            item("01_gree", "绿色探险夹克"),
            item("02_bro", "棕色冒险马甲"),
            item("03_b", "蓝色海岛衫"),
            item("09_teal", "青色制服夹克"),
            item("11_or", "橙色探险外套"),
        ],
        .pants: [
            item("04_bei", "米色工装短裤"),
            item("05_", "棕色工装裤"),
            item("06_pl", "格纹短裤"),
            item("10_t", "工具工装裤"),
            item("12_da", "深色短裤"),
        ],
        .shoes: [
            item("08_br", "棕色长靴"),
            item("13_b", "蓝色甲板鞋"),
            item("15_b", "搭扣皮鞋"),
            item("17_br", "棕色正装鞋"),
            item("18_m", "金属头靴"),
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

    var body: some View {
        ZStack {
            wearableLayer(selection.back, category: .back)

            wardrobeBody
            wearableShoulderUnderlay(selection.top)

            wearableLayer(selection.pants, category: .pants)
            wearableLayer(selection.top, category: .top)
            wearableLayer(selection.shoes, category: .shoes)
            wearableLayer(selection.accessory, category: .accessory)
            wearableLayer(selection.hair, category: .hair)
        }
        .frame(width: 540, height: 850)
    }

    /// One unbroken anatomical model is the rig for every outfit. Only the part physically
    /// inside the selected footwear is occluded so bare toes cannot leak around shoe art.
    private var wardrobeBody: some View {
        Image("character_wardrobe_base_v3")
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(width: 500, height: 850)
            .mask(alignment: .top) {
                Rectangle()
                    .frame(width: 500, height: bodyVisibleHeight)
            }
            .allowsHitTesting(false)
    }

    private var bodyVisibleHeight: CGFloat {
        selection.shoes == "08_br" || selection.shoes == "18_m" ? 690 : 730
    }

    private func wearableShoulderUnderlay(_ topAssetName: String) -> some View {
        Image("wear_underlay_top_\(topAssetName)")
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(width: 500, height: 850)
            .position(x: 270, y: 425)
            .allowsHitTesting(false)
    }

    private func wearableLayer(
        _ assetName: String,
        category: CharacterAppearanceCategory
    ) -> some View {
        Image(wearableAssetName(for: category, assetName: assetName))
            .renderingMode(.original)
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(width: 500, height: 850)
            .position(x: 270, y: 425)
            .allowsHitTesting(false)
    }

    private func wearableAssetName(
        for category: CharacterAppearanceCategory,
        assetName: String
    ) -> String {
        category.wearableAssetName(for: assetName)
    }
}
