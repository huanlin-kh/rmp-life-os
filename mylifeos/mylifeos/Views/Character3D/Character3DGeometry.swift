import SceneKit
import UIKit

struct Character3DBodyMetrics {
    static let groundY: CGFloat = 0

    static let headCenter = SCNVector3(0, 3.72, 0)
    static let headRadius: CGFloat = 0.37
    static let faceCenter = SCNVector3(0, 3.68, 0.285)
    static let faceRadius: CGFloat = 0.30

    static let neckCenter = SCNVector3(0, 3.29, 0)
    static let neckRadius: CGFloat = 0.135
    static let neckHeight: CGFloat = 0.30

    static let chestCenter = SCNVector3(0, 2.78, 0)
    static let chestWidth: CGFloat = 0.82
    static let chestHeight: CGFloat = 0.96
    static let chestDepth: CGFloat = 0.40
    static let hipsCenter = SCNVector3(0, 2.16, 0)
    static let hipsWidth: CGFloat = 0.60
    static let hipsHeight: CGFloat = 0.42
    static let hipsDepth: CGFloat = 0.34

    static let leftShoulderCenter = SCNVector3(-0.45, 3.02, 0)
    static let rightShoulderCenter = SCNVector3(0.45, 3.02, 0)
    static let shoulderRadius: CGFloat = 0.19

    static let leftUpperArmCenter = SCNVector3(-0.55, 2.72, 0)
    static let rightUpperArmCenter = SCNVector3(0.55, 2.72, 0)
    static let upperArmRadius: CGFloat = 0.145
    static let upperArmHeight: CGFloat = 0.68
    static let shortSleeveUpperArmCenterY: CGFloat = 2.56
    static let shortSleeveUpperArmHeight: CGFloat = 0.36

    static let leftLowerArmCenter = SCNVector3(-0.55, 2.12, 0)
    static let rightLowerArmCenter = SCNVector3(0.55, 2.12, 0)
    static let lowerArmRadius: CGFloat = 0.125
    static let lowerArmHeight: CGFloat = 0.66
    static let leftHandCenter = SCNVector3(-0.55, 1.72, 0.02)
    static let rightHandCenter = SCNVector3(0.55, 1.72, 0.02)
    static let handRadius: CGFloat = 0.145

    static let leftThighCenter = SCNVector3(-0.18, 1.56, 0)
    static let rightThighCenter = SCNVector3(0.18, 1.56, 0)
    static let thighRadius: CGFloat = 0.175
    static let thighHeight: CGFloat = 1.12
    static let shortsThighCenterY: CGFloat = 1.30
    static let shortsThighHeight: CGFloat = 0.62

    static let leftShinCenter = SCNVector3(-0.18, 0.67, 0)
    static let rightShinCenter = SCNVector3(0.18, 0.67, 0)
    static let shinRadius: CGFloat = 0.135
    static let shinHeight: CGFloat = 0.98
    static let shinTopY: CGFloat = 1.16
    static let croppedPantsHemY: CGFloat = 0.36

    static let footWidth: CGFloat = 0.31
    static let footHeight: CGFloat = 0.20
    static let footLength: CGFloat = 0.58
    static let footCenterY: CGFloat = groundY + footHeight / 2
    static let leftFootCenter = SCNVector3(-0.18, Float(footCenterY), 0.13)
    static let rightFootCenter = SCNVector3(0.18, Float(footCenterY), 0.13)
    static let footTopY: CGFloat = groundY + footHeight
}

enum Character3DGeometry {
    static func material(
        color: UIColor,
        roughness: CGFloat = 0.62,
        metalness: CGFloat = 0
    ) -> SCNMaterial {
        let material = SCNMaterial()
        material.lightingModel = .physicallyBased
        material.diffuse.contents = color
        material.roughness.contents = roughness
        material.metalness.contents = metalness
        return material
    }

    static func sphere(
        radius: CGFloat,
        color: UIColor,
        scale: SCNVector3 = SCNVector3(1, 1, 1)
    ) -> SCNNode {
        let geometry = SCNSphere(radius: radius)
        geometry.segmentCount = 40
        geometry.materials = [material(color: color)]
        let node = SCNNode(geometry: geometry)
        node.scale = scale
        return node
    }

    static func capsule(radius: CGFloat, height: CGFloat, color: UIColor) -> SCNNode {
        let geometry = SCNCapsule(capRadius: radius, height: height)
        geometry.radialSegmentCount = 32
        geometry.capSegmentCount = 16
        geometry.heightSegmentCount = 6
        geometry.materials = [material(color: color)]
        return SCNNode(geometry: geometry)
    }

    static func cylinder(radius: CGFloat, height: CGFloat, color: UIColor) -> SCNNode {
        let geometry = SCNCylinder(radius: radius, height: height)
        geometry.radialSegmentCount = 32
        geometry.heightSegmentCount = 4
        geometry.materials = [material(color: color)]
        return SCNNode(geometry: geometry)
    }

    static func roundedBox(
        width: CGFloat,
        height: CGFloat,
        length: CGFloat,
        cornerRadius: CGFloat,
        color: UIColor
    ) -> SCNNode {
        let geometry = SCNBox(
            width: width,
            height: height,
            length: length,
            chamferRadius: cornerRadius
        )
        geometry.widthSegmentCount = 8
        geometry.heightSegmentCount = 8
        geometry.lengthSegmentCount = 8
        geometry.chamferSegmentCount = 8
        geometry.materials = [material(color: color)]
        return SCNNode(geometry: geometry)
    }
}
