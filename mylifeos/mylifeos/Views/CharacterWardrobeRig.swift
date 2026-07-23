import SwiftUI

enum CharacterWardrobeRig {
    static let baseAssetName = "7bd6"
    static let sourceCanvas = CGSize(width: 1024, height: 1536)
    static let previewViewport = CGSize(width: 540, height: 850)
    static let previewCanvas = CGSize(width: 540, height: 810)
    static let previewCenter = CGPoint(x: 270, y: 425)

    static let layerOrder: [CharacterAppearanceCategory] = [
        .back,
        .pants,
        .top,
        .shoes,
        .accessory,
        .hair,
    ]
}
