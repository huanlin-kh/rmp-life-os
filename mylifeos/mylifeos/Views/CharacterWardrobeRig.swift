import SwiftUI

enum CharacterWardrobeLayer: String, Hashable {
    case back
    case base
    case pants
    case top
    case shoes
    case accessory
    case hair
}

enum CharacterWardrobeRig {
    struct TopConfiguration: Equatable {
        let scaleX: CGFloat
        let scaleY: CGFloat
        let offsetY: CGFloat
    }

    struct ShoeConfiguration: Equatable {
        let sourceCutoffY: Int
        let previewCutoutY: CGFloat
    }

    static let sourceBodyAssetName = "4391"
    static let baseAssetName = "character_wardrobe_base_4391"
    static let sourceCanvas = CGSize(width: 1024, height: 1536)
    static let childSourceCanvas = CGSize(width: 1086, height: 1448)
    static let previewViewport = CGSize(width: 540, height: 850)
    static let previewCanvas = CGSize(width: 540, height: 810)
    static let previewCenter = CGPoint(x: 270, y: 425)
    static let headCutout = CGRect(x: 136, y: 20, width: 268, height: 188)
    static let enlargedHeadMask = CGRect(x: 120, y: 0, width: 300, height: 210)
    static let headScaleAnchor = UnitPoint(x: 0.5, y: 190.0 / 850.0)
    static let topCoverageMask = CGRect(x: 130, y: 155, width: 280, height: 330)
    static let topHeadExclusion = CGRect(x: 175, y: 35, width: 190, height: 145)
    static let fullCharacterTopHeadExclusion = CGRect(x: 145, y: 15, width: 250, height: 225)
    static let directHeadFrame = CGSize(width: 200, height: 230)
    static let directHeadCenter = CGPoint(x: 270, y: 160)
    static let directHeadBaseCutout = CGRect(x: 130, y: 0, width: 280, height: 270)
    static let connectedNeckBaseCutout = CGRect(x: 130, y: 0, width: 280, height: 230)
    static let legacyHairScale: CGFloat = 1.0
    static let legacyHairOffsetY: CGFloat = 0
    static let legacyPantsScaleY: CGFloat = 1.0
    static let legacyPantsOffsetY: CGFloat = 24
    static let backScale: CGFloat = 0.5
    static let backOffsetY: CGFloat = -105

    static func topConfiguration(for assetName: String) -> TopConfiguration {
        switch assetName {
        case "4b8d", "0877f", "4326":
            TopConfiguration(scaleX: 0.82, scaleY: 0.82, offsetY: 62)
        case "a3075", "cd96":
            TopConfiguration(scaleX: 0.82, scaleY: 0.82, offsetY: 64)
        case "c198f":
            TopConfiguration(scaleX: 0.82, scaleY: 0.82, offsetY: 63)
        default: TopConfiguration(scaleX: 0.82, scaleY: 0.82, offsetY: 63)
        }
    }

    static func topScaleX(for assetName: String) -> CGFloat {
        topConfiguration(for: assetName).scaleX
    }

    static func topScaleY(for assetName: String) -> CGFloat {
        topConfiguration(for: assetName).scaleY
    }

    static func topOffsetY(for assetName: String) -> CGFloat {
        topConfiguration(for: assetName).offsetY
    }

    static func directHeadScale(for hairAsset: String) -> CGFloat {
        switch hairAsset {
        case "6bd": 1.10
        case "50f": 0.94
        case "62": 1.10
        default: 1.0
        }
    }

    static func baseHeadCutout(for hairAsset: String, topAsset: String) -> CGRect {
        guard topAsset == "cd96", ["51", "62"].contains(hairAsset) else {
            return directHeadBaseCutout
        }
        return connectedNeckBaseCutout
    }

    static func pantsOffsetX(for assetName: String) -> CGFloat {
        switch assetName {
        case "96a6", "262b": 6
        default: 0
        }
    }

    static func shoeConfiguration(for assetName: String) -> ShoeConfiguration {
        switch assetName {
        case "1cb6": ShoeConfiguration(sourceCutoffY: 1310, previewCutoutY: 720)
        case "3079": ShoeConfiguration(sourceCutoffY: 1320, previewCutoutY: 716)
        case "a3a": ShoeConfiguration(sourceCutoffY: 1235, previewCutoutY: 671)
        case "cc04": ShoeConfiguration(sourceCutoffY: 1225, previewCutoutY: 666)
        case "d6fb": ShoeConfiguration(sourceCutoffY: 1370, previewCutoutY: 748)
        default: ShoeConfiguration(sourceCutoffY: 1280, previewCutoutY: 695)
        }
    }

    static func shoeOffsetX(for assetName: String) -> CGFloat {
        switch assetName {
        case "1cb6": -8
        default: 0
        }
    }

    static func shoeOffsetY(for assetName: String) -> CGFloat {
        switch assetName {
        case "d6fb": -18
        default: 0
        }
    }

    static func baseFootCutout(for shoeAsset: String) -> CGRect {
        let top = shoeConfiguration(for: shoeAsset).previewCutoutY
            + shoeOffsetY(for: shoeAsset)
        return CGRect(
            x: 140,
            y: top,
            width: 260,
            height: previewViewport.height - top
        )
    }

    static let layerOrder: [CharacterWardrobeLayer] = [
        .base,
        .pants,
        .top,
        .shoes,
        .accessory,
        .hair,
        .back,
    ]
}
