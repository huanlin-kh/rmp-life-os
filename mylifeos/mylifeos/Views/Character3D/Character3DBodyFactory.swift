import SceneKit
import UIKit

struct Character3DBodyFactory {
    private static let skinColor = UIColor(
        red: 0.46,
        green: 0.25,
        blue: 0.15,
        alpha: 1
    )
    private static let eyeWhiteColor = UIColor(red: 0.78, green: 0.75, blue: 0.67, alpha: 1)
    private static let eyeColor = UIColor(red: 0.018, green: 0.025, blue: 0.030, alpha: 1)
    private static let browColor = UIColor(red: 0.13, green: 0.07, blue: 0.035, alpha: 1)
    private static let mouthColor = UIColor(red: 0.32, green: 0.075, blue: 0.065, alpha: 1)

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
        attachFaceFeatures(to: face)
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
            attachShortsThigh(to: leftThigh, pantsStyle: pantsStyle)
            attachShortsThigh(to: rightThigh, pantsStyle: pantsStyle)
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

    private static func attachFaceFeatures(to face: SCNNode) {
        for (side, sign) in [("left", -1.0), ("right", 1.0)] {
            let eye = Character3DGeometry.sphere(
                radius: 0.060,
                color: eyeWhiteColor,
                scale: SCNVector3(1.0, 0.88, 0.38)
            )
            eye.name = "\(side)Eye"
            eye.position = SCNVector3(Float(sign * 0.105), 0.070, 0.108)
            face.addChildNode(eye)

            let pupil = Character3DGeometry.sphere(
                radius: 0.030,
                color: eyeColor,
                scale: SCNVector3(0.78, 1.0, 0.38)
            )
            pupil.name = "\(side)Pupil"
            pupil.position = SCNVector3(Float(sign * 0.105), 0.067, 0.137)
            face.addChildNode(pupil)

            let brow = Character3DGeometry.capsule(radius: 0.012, height: 0.092, color: browColor)
            brow.name = "\(side)Brow"
            brow.position = SCNVector3(Float(sign * 0.105), 0.151, 0.112)
            brow.eulerAngles.z = Float(sign * 0.10 + .pi / 2)
            face.addChildNode(brow)

            let ear = Character3DGeometry.sphere(
                radius: 0.075,
                color: skinColor,
                scale: SCNVector3(0.48, 1.0, 0.62)
            )
            ear.name = "\(side)Ear"
            ear.position = SCNVector3(Float(sign * 0.288), -0.005, -0.185)
            face.addChildNode(ear)
        }

        let nose = Character3DGeometry.sphere(
            radius: 0.040,
            color: skinColor,
            scale: SCNVector3(0.72, 1.0, 0.90)
        )
        nose.name = "nose"
        nose.position = SCNVector3(0, -0.014, 0.142)
        face.addChildNode(nose)

        let mouth = Character3DGeometry.capsule(radius: 0.012, height: 0.105, color: mouthColor)
        mouth.name = "mouth"
        mouth.position = SCNVector3(0, -0.112, 0.119)
        mouth.eulerAngles.z = .pi / 2
        face.addChildNode(mouth)
    }

    private static func attachLowerArm(to anchor: SCNNode) {
        let handTop = CGFloat(Character3DBodyMetrics.leftHandCenter.y)
            + Character3DBodyMetrics.handRadius * 1.12
        let lowerBound = handTop - 0.03
        let upperBound = Character3DBodyMetrics.shortSleeveUpperArmCenterY
            - Character3DBodyMetrics.shortSleeveUpperArmHeight / 2 + 0.02
        let skin = Character3DGeometry.capsule(
            radius: Character3DBodyMetrics.lowerArmRadius,
            height: upperBound - lowerBound,
            color: skinColor
        )
        skin.name = anchor.name == "leftLowerArm" ? "leftVisibleLowerArm" : "rightVisibleLowerArm"
        skin.position.y = Float((lowerBound + upperBound) / 2) - anchor.position.y
        attach(skin, to: anchor)

        let side = anchor.name == "leftLowerArm" ? "left" : "right"
        let elbow = Character3DGeometry.sphere(radius: Character3DBodyMetrics.lowerArmRadius + 0.008, color: skinColor)
        elbow.name = "\(side)ElbowJoint"
        elbow.position.y = Float(upperBound - 0.012) - anchor.position.y
        attach(elbow, to: anchor)

        let wrist = Character3DGeometry.cylinder(
            radius: Character3DBodyMetrics.lowerArmRadius * 0.90,
            height: 0.16,
            color: skinColor
        )
        wrist.name = "\(side)WristJoint"
        wrist.position.y = Float(handTop - 0.045) - anchor.position.y
        attach(wrist, to: anchor)
    }

    private static func attachShortSleeveUpperArm(to anchor: SCNNode) {
        let sleeveHeight = max(
            0.34,
            CGFloat(Character3DBodyMetrics.leftShoulderCenter.y)
                - Character3DBodyMetrics.shortSleeveUpperArmCenterY + 0.12
        )
        let sleeveCenter = CGFloat(Character3DBodyMetrics.leftShoulderCenter.y) - sleeveHeight * 0.43
        let upperBound = sleeveCenter - sleeveHeight / 2 + 0.025
        let lowerArmTop = Character3DBodyMetrics.shortSleeveUpperArmCenterY
            - Character3DBodyMetrics.shortSleeveUpperArmHeight / 2 + 0.02
        let lowerBound = lowerArmTop - 0.025
        let skin = Character3DGeometry.cylinder(
            radius: Character3DBodyMetrics.upperArmRadius,
            height: upperBound - lowerBound,
            color: skinColor
        )
        skin.name = anchor.name == "leftUpperArm" ? "leftVisibleUpperArm" : "rightVisibleUpperArm"
        skin.position.y = Float((upperBound + lowerBound) / 2) - anchor.position.y
        attach(skin, to: anchor)
    }

    private static func attachShortsThigh(
        to anchor: SCNNode,
        pantsStyle: Character3DPantsStyle
    ) {
        let pantHem = CGFloat(Character3DBodyMetrics.hipsCenter.y)
            - pantsStyle.hemHeight - Character3DBodyMetrics.hipsHeight * 0.12
        let upperBound = pantHem + 0.025
        let lowerBound = Character3DBodyMetrics.shinTopY - 0.025
        let skin = Character3DGeometry.capsule(
            radius: Character3DBodyMetrics.thighRadius,
            height: upperBound - lowerBound,
            color: skinColor
        )
        let side = anchor.name == "leftThigh" ? "left" : "right"
        skin.name = "\(side)VisibleThigh"
        skin.position.y = Float((upperBound + lowerBound) / 2) - anchor.position.y
        attach(skin, to: anchor)

        let hip = Character3DGeometry.sphere(radius: Character3DBodyMetrics.thighRadius * 0.94, color: skinColor)
        hip.name = "\(side)HipJoint"
        hip.position.y = Float(upperBound - 0.012) - anchor.position.y
        attach(hip, to: anchor)

        let knee = Character3DGeometry.sphere(radius: Character3DBodyMetrics.thighRadius * 0.94, color: skinColor)
        knee.name = "\(side)KneeJoint"
        knee.position.y = Float(lowerBound + 0.012) - anchor.position.y
        attach(knee, to: anchor)
    }

    private static func attachShinsAboveLowShoes(
        left: SCNNode,
        right: SCNNode,
        pantsCoverage: Character3DLegCoverage,
        shoeStyle: Character3DShoeStyle
    ) {
        let lowerBound = shoeUpperTopY(shoeStyle) - 0.025
        let upperBound: CGFloat
        switch pantsCoverage {
        case .shorts:
            upperBound = Character3DBodyMetrics.shinTopY
        case .cropped:
            upperBound = Character3DBodyMetrics.croppedPantsHemY + 0.025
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
        let lowerBound = shoeUpperTopY(shoeStyle) - 0.025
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
        skin.name = anchor.name == "leftShin" ? "leftVisibleShin" : "rightVisibleShin"
        skin.position.y = Float((lowerBound + upperBound) / 2) - anchor.position.y
        attach(skin, to: anchor)

        let side = anchor.name == "leftShin" ? "left" : "right"
        let ankle = Character3DGeometry.cylinder(
            radius: Character3DBodyMetrics.shinRadius * 0.92,
            height: 0.15,
            color: skinColor
        )
        ankle.name = "\(side)AnkleJoint"
        ankle.position.y = Float(lowerBound + 0.035) - anchor.position.y
        attach(ankle, to: anchor)
    }

    private static func shoeUpperTopY(_ style: Character3DShoeStyle) -> CGFloat {
        let width = Character3DBodyMetrics.footWidth * CGFloat(style.footScale.x) + 0.004
        let upperHeight = Character3DBodyMetrics.footHeight * CGFloat(style.footScale.y) + 0.035
        let upperTop = Character3DBodyMetrics.groundY + style.soleHeight + upperHeight
        let toeTop = Character3DBodyMetrics.groundY + style.soleHeight + upperHeight / 2
            + max(width, upperHeight) / 2 * max(0.58, style.toeRoundness)
        return style.footCoverage == .boot
            ? max(style.shaftHeight, max(upperTop, toeTop))
            : max(upperTop, toeTop)
    }
}
