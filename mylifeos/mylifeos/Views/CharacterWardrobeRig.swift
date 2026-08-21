import SwiftUI

enum CharacterWardrobeLayer: String, CaseIterable, Hashable {
    case back
    case base
    case pants
    case top
    case shoes
    case accessory
    case hair
}

enum CharacterWardrobeRig {
    static let baseAssetName = "49b"
    static let sourceCanvas = CGSize(width: 1024, height: 1536)
    static let childSourceCanvas = CGSize(width: 1086, height: 1448)
    static let previewViewport = CGSize(width: 540, height: 850)
    static let previewCanvas = CGSize(width: 540, height: 810)
    static let previewCenter = CGPoint(x: 270, y: 425)
    static let headCutout = CGRect(x: 136, y: 20, width: 268, height: 188)
    static let enlargedHeadMask = CGRect(x: 120, y: 0, width: 300, height: 210)
    static let headScaleAnchor = UnitPoint(x: 0.5, y: 190.0 / 850.0)
    static let topCoverageMask = CGRect(x: 130, y: 155, width: 280, height: 330)
    static let legacyHairScale: CGFloat = 1.25
    static let legacyHairOffsetY: CGFloat = 50
    static let legacyPantsScaleY: CGFloat = 0.62
    static let legacyPantsOffsetY: CGFloat = 170
    static let legacyShoesScaleX: CGFloat = 1.08
    static let legacyShoesScaleY: CGFloat = 0.70
    static let legacyShoesOffsetY: CGFloat = -52
    static let baseFootCutout = CGRect(x: 140, y: 710, width: 260, height: 100)

    static let layerOrder: [CharacterWardrobeLayer] = [
        .back,
        .base,
        .top,
        .pants,
        .shoes,
        .accessory,
        .hair,
    ]
}
