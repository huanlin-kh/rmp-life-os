import SceneKit
import UIKit

struct Character3DBodyFactory {
    private static let skinColor = UIColor(
        red: 0.84,
        green: 0.64,
        blue: 0.49,
        alpha: 1
    )

    static func makeBody(selection: CharacterAppearanceSelection) -> SCNNode {
        let root = SCNNode()
        root.name = "body"

        let head = anchor(root: root, named: "head", at: Character3DBodyMetrics.headCenter)
        let face = anchor(root: root, named: "face", at: Character3DBodyMetrics.faceCenter)
        let neck = anchor(root: root, named: "neck", at: Character3DBodyMetrics.neckCenter)
        _ = anchor(root: root, named: "chest", at: Character3DBodyMetrics.chestCenter)
        _ = anchor(root: root, named: "hips", at: Character3DBodyMetrics.hipsCenter)
        _ = anchor(root: root, named: "leftShoulder", at: Character3DBodyMetrics.leftShoulderCenter)
        _ = anchor(root: root, named: "rightShoulder", at: Character3DBodyMetrics.rightShoulderCenter)

        let leftUpperArm = anchor(
            root: root,
            named: "leftUpperArm",
            at: Character3DBodyMetrics.leftUpperArmCenter
        )
        let rightUpperArm = anchor(
            root: root,
            named: "rightUpperArm",
            at: Character3DBodyMetrics.rightUpperArmCenter
        )
        let leftLowerArm = anchor(
            root: root,
            named: "leftLowerArm",
            at: Character3DBodyMetrics.leftLowerArmCenter
        )
        let rightLowerArm = anchor(
            root: root,
            named: "rightLowerArm",
            at: Character3DBodyMetrics.rightLowerArmCenter
        )
        let leftHand = anchor(root: root, named: "leftHand", at: Character3DBodyMetrics.leftHandCenter)
        let rightHand = anchor(root: root, named: "rightHand", at: Character3DBodyMetrics.rightHandCenter)

        let leftThigh = anchor(root: root, named: "leftThigh", at: Character3DBodyMetrics.leftThighCenter)
        let rightThigh = anchor(root: root, named: "rightThigh", at: Character3DBodyMetrics.rightThighCenter)
        let leftShin = anchor(root: root, named: "leftShin", at: Character3DBodyMetrics.leftShinCenter)
        let rightShin = anchor(root: root, named: "rightShin", at: Character3DBodyMetrics.rightShinCenter)
        _ = anchor(root: root, named: "leftFoot", at: Character3DBodyMetrics.leftFootCenter)
        _ = anchor(root: root, named: "rightFoot", at: Character3DBodyMetrics.rightFootCenter)

        attach(
            Character3DGeometry.sphere(radius: Character3DBodyMetrics.headRadius, color: skinColor),
            to: head
        )
        attach(
            Character3DGeometry.sphere(
                radius: Character3DBodyMetrics.faceRadius,
                color: skinColor,
                scale: SCNVector3(0.86, 1.02, 0.38)
            ),
            to: face
        )
        attach(
            Character3DGeometry.cylinder(
                radius: Character3DBodyMetrics.neckRadius,
                height: Character3DBodyMetrics.neckHeight,
                color: skinColor
            ),
            to: neck
        )
        attachHand(to: leftHand)
        attachHand(to: rightHand)

        let topStyle = resolvedStyle(
            selectedID: selection.top,
            styles: Character3DStyleCatalog.topStyles,
            fallbackID: "01_gree",
            category: "top"
        )
        switch topStyle.armCoverage {
        case .full:
            break
        case .forearmVisible:
            attachLowerArm(to: leftLowerArm)
            attachLowerArm(to: rightLowerArm)
        case .shortSleeve:
            attachShortSleeveUpperArm(to: leftUpperArm)
            attachShortSleeveUpperArm(to: rightUpperArm)
            attachLowerArm(to: leftLowerArm)
            attachLowerArm(to: rightLowerArm)
        }

        let pantsStyle = resolvedStyle(
            selectedID: selection.pants,
            styles: Character3DStyleCatalog.pantsStyles,
            fallbackID: "05_",
            category: "pants"
        )
        switch pantsStyle.legCoverage {
        case .shorts:
            attachShortsThigh(to: leftThigh)
            attachShortsThigh(to: rightThigh)
        case .cropped:
            break
        }

        let shoeStyle = resolvedStyle(
            selectedID: selection.shoes,
            styles: Character3DStyleCatalog.shoeStyles,
            fallbackID: "08_br",
            category: "shoes"
        )
        switch shoeStyle.footCoverage {
        case .low:
            attachShinsAboveLowShoes(
                left: leftShin,
                right: rightShin,
                pantsCoverage: pantsStyle.legCoverage,
                shoeStyle: shoeStyle
            )
        case .boot:
            attachShinsExposedAboveBoot(
                left: leftShin,
                right: rightShin,
                pantsCoverage: pantsStyle.legCoverage,
                shoeStyle: shoeStyle
            )
        }

        return root
    }

    private static func resolvedStyle<Value>(
        selectedID: String,
        styles: [String: Value],
        fallbackID: String,
        category: String
    ) -> Value {
        if let selectedStyle = styles[selectedID] {
            return selectedStyle
        }

        assertionFailure("Unknown 3D style ID for \(category): \(selectedID)")
        if let catalogFallback = styles[fallbackID] {
            return catalogFallback
        }
        if let firstAvailableStyle = styles.values.first {
            return firstAvailableStyle
        }
        preconditionFailure("3D style catalog is empty for category: \(category)")
    }

    private static func anchor(root: SCNNode, named name: String, at position: SCNVector3) -> SCNNode {
        let node = SCNNode()
        node.name = name
        node.position = position
        root.addChildNode(node)
        return node
    }

    private static func attach(_ skin: SCNNode, to anchor: SCNNode) {
        anchor.addChildNode(skin)
    }

    private static func attachHand(to anchor: SCNNode) {
        attach(
            Character3DGeometry.sphere(
                radius: Character3DBodyMetrics.handRadius,
                color: skinColor,
                scale: SCNVector3(0.82, 1.12, 0.72)
            ),
            to: anchor
        )
    }

    private static func attachLowerArm(to anchor: SCNNode) {
        attach(
            Character3DGeometry.capsule(
                radius: Character3DBodyMetrics.lowerArmRadius,
                height: Character3DBodyMetrics.lowerArmHeight,
                color: skinColor
            ),
            to: anchor
        )
    }

    private static func attachShortSleeveUpperArm(to anchor: SCNNode) {
        let skin = Character3DGeometry.capsule(
            radius: Character3DBodyMetrics.upperArmRadius,
            height: Character3DBodyMetrics.shortSleeveUpperArmHeight,
            color: skinColor
        )
        skin.position.y = Float(Character3DBodyMetrics.shortSleeveUpperArmCenterY) - anchor.position.y
        attach(skin, to: anchor)
    }

    private static func attachShortsThigh(to anchor: SCNNode) {
        let skin = Character3DGeometry.capsule(
            radius: Character3DBodyMetrics.thighRadius,
            height: Character3DBodyMetrics.shortsThighHeight,
            color: skinColor
        )
        skin.position.y = Float(Character3DBodyMetrics.shortsThighCenterY) - anchor.position.y
        attach(skin, to: anchor)
    }

    private static func attachShinsAboveLowShoes(
        left: SCNNode,
        right: SCNNode,
        pantsCoverage: Character3DLegCoverage,
        shoeStyle: Character3DShoeStyle
    ) {
        let lowerBound = max(Character3DBodyMetrics.footTopY, shoeStyle.shaftHeight)
        let upperBound: CGFloat
        switch pantsCoverage {
        case .shorts:
            upperBound = Character3DBodyMetrics.shinTopY
        case .cropped:
            upperBound = Character3DBodyMetrics.croppedPantsHemY
        }
        attachVisibleShin(to: left, lowerBound: lowerBound, upperBound: upperBound)
        attachVisibleShin(to: right, lowerBound: lowerBound, upperBound: upperBound)
    }

    private static func attachShinsExposedAboveBoot(
        left: SCNNode,
        right: SCNNode,
        pantsCoverage: Character3DLegCoverage,
        shoeStyle: Character3DShoeStyle
    ) {
        guard pantsCoverage == .shorts else { return }
        let lowerBound = max(Character3DBodyMetrics.footTopY, shoeStyle.shaftHeight)
        attachVisibleShin(
            to: left,
            lowerBound: lowerBound,
            upperBound: Character3DBodyMetrics.shinTopY
        )
        attachVisibleShin(
            to: right,
            lowerBound: lowerBound,
            upperBound: Character3DBodyMetrics.shinTopY
        )
    }

    private static func attachVisibleShin(
        to anchor: SCNNode,
        lowerBound: CGFloat,
        upperBound: CGFloat
    ) {
        let height = upperBound - lowerBound
        guard height > 0 else { return }

        let skin: SCNNode
        if height >= Character3DBodyMetrics.shinRadius * 2 {
            skin = Character3DGeometry.capsule(
                radius: Character3DBodyMetrics.shinRadius,
                height: height,
                color: skinColor
            )
        } else {
            skin = Character3DGeometry.cylinder(
                radius: Character3DBodyMetrics.shinRadius,
                height: height,
                color: skinColor
            )
        }
        skin.position.y = Float((lowerBound + upperBound) / 2) - anchor.position.y
        attach(skin, to: anchor)
    }
}
