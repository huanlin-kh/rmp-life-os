import SceneKit
import UIKit

struct Character3DOutfitFactory {
    private static let garmentFrontOffset = Character3DBodyMetrics.chestDepth / 2 + 0.03
    private static let accessoryFrontOffset = garmentFrontOffset

    static func makeOutfit(selection: CharacterAppearanceSelection) -> SCNNode {
        let root = SCNNode()
        root.name = "outfit"

        root.addChildNode(makeHair(resolvedStyle(
            selectedID: selection.hair,
            styles: Character3DStyleCatalog.hairStyles,
            fallbackID: "0205",
            category: "hair"
        )))
        root.addChildNode(makeTop(resolvedStyle(
            selectedID: selection.top,
            styles: Character3DStyleCatalog.topStyles,
            fallbackID: "01_gree",
            category: "top"
        )))
        root.addChildNode(makePants(resolvedStyle(
            selectedID: selection.pants,
            styles: Character3DStyleCatalog.pantsStyles,
            fallbackID: "05_",
            category: "pants"
        )))
        root.addChildNode(makeShoes(resolvedStyle(
            selectedID: selection.shoes,
            styles: Character3DStyleCatalog.shoeStyles,
            fallbackID: "08_br",
            category: "shoes"
        )))
        root.addChildNode(makeAccessory(resolvedStyle(
            selectedID: selection.accessory,
            styles: Character3DStyleCatalog.accessoryStyles,
            fallbackID: "24_c",
            category: "accessory"
        )))
        root.addChildNode(makeBack(resolvedStyle(
            selectedID: selection.back,
            styles: Character3DStyleCatalog.backStyles,
            fallbackID: "25_a",
            category: "back"
        )))
        return root
    }

    private static func makeHair(_ style: Character3DHairStyle) -> SCNNode {
        let root = named("hair")
        let crown = sphere(
            radius: Character3DBodyMetrics.headRadius + style.crownHeight * 0.18,
            color: style.baseColor
        )
        crown.name = "crown"
        crown.position = Character3DBodyMetrics.headCenter
        crown.position.y += Float(style.crownHeight * 0.52)
        crown.position.z -= Float(Character3DBodyMetrics.headRadius * 0.48)
        crown.scale = style.crownScale
        root.addChildNode(crown)

        let sideY = CGFloat(Character3DBodyMetrics.headCenter.y) + style.crownHeight * 0.08
        for (name, sign) in [("leftHairSide", -1.0), ("rightHairSide", 1.0)] {
            let side = capsule(
                radius: Character3DBodyMetrics.headRadius * 0.42 + style.sideVolume,
                height: Character3DBodyMetrics.headRadius * 0.85 + style.backLength,
                color: style.baseColor
            )
            side.name = name
            side.position = SCNVector3(
                Float(sign * (Character3DBodyMetrics.headRadius * 0.58)),
                Float(sideY),
                -Float(Character3DBodyMetrics.headRadius * 0.13)
            )
            side.scale.z = 0.55
            root.addChildNode(side)
        }

        let marker = named(hairConstructionName(style.silhouette))
        root.addChildNode(marker)
        let fringeRadius = max(0.025, style.sideVolume * 0.45)
        for index in 0..<style.fringeCount {
            let strand = capsule(
                radius: fringeRadius,
                height: style.crownHeight + CGFloat(index % 3) * 0.012,
                color: index.isMultiple(of: 2) ? style.highlightColor : style.baseColor
            )
            strand.name = "fringe-\(index)"
            let normalized = style.fringeCount == 1 ? 0 : CGFloat(index) / CGFloat(style.fringeCount - 1) - 0.5
            strand.position = SCNVector3(
                Float(normalized * Character3DBodyMetrics.headRadius * 1.15 + style.fringeSweep * 0.12),
                Character3DBodyMetrics.headCenter.y + Float(Character3DBodyMetrics.headRadius * 0.66),
                Character3DBodyMetrics.headCenter.z + Float(Character3DBodyMetrics.headRadius * 0.57)
            )
            strand.eulerAngles.z = Float(style.fringeSweep + normalized * 0.22)
            marker.addChildNode(strand)
        }
        return root
    }

    private static func makeTop(_ style: Character3DTopStyle) -> SCNNode {
        let root = named("top")
        root.addChildNode(named(topConstructionName(style.construction)))

        if style.construction == .hoodedVest {
            let underlayer = box(
                width: Character3DBodyMetrics.chestWidth * 1.04,
                height: style.hemLength * 0.96,
                length: Character3DBodyMetrics.chestDepth * 1.04,
                cornerRadius: Character3DBodyMetrics.chestDepth * 0.16,
                color: style.secondaryColor
            )
            underlayer.name = "ivoryUnderlayer"
            underlayer.position = torsoCenter(height: style.hemLength * 0.96)
            root.addChildNode(underlayer)
        }

        let torso = box(
            width: Character3DBodyMetrics.chestWidth * CGFloat(style.torsoScale.x),
            height: style.hemLength,
            length: Character3DBodyMetrics.chestDepth * CGFloat(style.torsoScale.z),
            cornerRadius: Character3DBodyMetrics.chestDepth * 0.18,
            color: style.primaryColor
        )
        torso.name = "torsoShell"
        torso.position = torsoCenter(height: style.hemLength)
        torso.scale.y = style.torsoScale.y
        root.addChildNode(torso)

        let (collarTransition, collar) = makeCollar(style)
        root.addChildNode(collarTransition)
        root.addChildNode(collar)
        root.addChildNode(makeSleeve(style, left: true))
        root.addChildNode(makeSleeve(style, left: false))

        for index in 0..<style.pocketCount {
            let pocket = box(
                width: 0.11 + CGFloat(index % 2) * 0.018,
                height: 0.10,
                length: 0.035,
                cornerRadius: 0.018,
                color: style.secondaryColor
            )
            pocket.name = "topPocket-\(index)"
            pocket.position = SCNVector3(
                Float((index.isMultiple(of: 2) ? -1.0 : 1.0) * (0.16 + CGFloat(index / 2) * 0.025)),
                torso.position.y - Float(style.hemLength * 0.16) + Float(index / 2) * 0.07,
                torso.position.z + Float(Character3DBodyMetrics.chestDepth * CGFloat(style.torsoScale.z) / 2 + 0.012)
            )
            root.addChildNode(pocket)
        }
        return root
    }

    private static func makeCollar(_ style: Character3DTopStyle) -> (SCNNode, SCNNode) {
        let transition = cylinder(
            radius: Character3DBodyMetrics.neckRadius + 0.04,
            height: 0.08,
            color: style.primaryColor
        )
        transition.name = "collarTransition"
        transition.position = SCNVector3(
            Character3DBodyMetrics.neckCenter.x,
            Character3DBodyMetrics.neckCenter.y - 0.12,
            Character3DBodyMetrics.neckCenter.z
        )

        let collar = torus(
            ringRadius: Character3DBodyMetrics.neckRadius + style.openingWidth * 0.28,
            pipeRadius: 0.025 + style.openingWidth * 0.07,
            color: style.secondaryColor
        )
        collar.name = "collar"
        collar.position = SCNVector3(
            Character3DBodyMetrics.neckCenter.x,
            Character3DBodyMetrics.neckCenter.y - 0.09,
            Character3DBodyMetrics.neckCenter.z
        )

        switch style.collar {
        case .open:
            addCollarPanels(to: collar, width: style.openingWidth, color: style.secondaryColor)
        case .standing:
            let stand = cylinder(radius: Character3DBodyMetrics.neckRadius + 0.035, height: 0.13, color: style.primaryColor)
            stand.name = "standingCollar"
            stand.position.y = 0.08
            collar.addChildNode(stand)
        case .folded:
            addCollarPanels(to: collar, width: max(0.10, style.openingWidth), color: style.secondaryColor)
        case .lapel:
            addCollarPanels(to: collar, width: max(0.16, style.openingWidth), color: style.secondaryColor)
        case .hood:
            let hood = torus(
                ringRadius: Character3DBodyMetrics.headRadius * 0.58,
                pipeRadius: 0.085,
                color: style.primaryColor
            )
            hood.name = "hoodVolume"
            hood.position = SCNVector3(0, 0.17, -0.16)
            hood.eulerAngles.x = .pi / 2
            collar.addChildNode(hood)
        }
        return (transition, collar)
    }

    private static func addCollarPanels(to root: SCNNode, width: CGFloat, color: UIColor) {
        for (name, sign) in [("leftCollarPanel", -1.0), ("rightCollarPanel", 1.0)] {
            let panel = box(width: max(0.07, width * 0.62), height: 0.18, length: 0.055, cornerRadius: 0.02, color: color)
            panel.name = name
            panel.position = SCNVector3(Float(sign * width * 0.44), -0.04, Float(garmentFrontOffset))
            panel.eulerAngles.z = Float(sign * 0.22)
            root.addChildNode(panel)
        }
    }

    private static func makeSleeve(_ style: Character3DTopStyle, left: Bool) -> SCNNode {
        let shoulder = left ? Character3DBodyMetrics.leftShoulderCenter : Character3DBodyMetrics.rightShoulderCenter
        let upperArm = left ? Character3DBodyMetrics.leftUpperArmCenter : Character3DBodyMetrics.rightUpperArmCenter
        let lowerArm = left ? Character3DBodyMetrics.leftLowerArmCenter : Character3DBodyMetrics.rightLowerArmCenter
        let root = named(left ? "leftSleeve" : "rightSleeve")
        root.position = shoulder

        let shoulderShell = sphere(radius: Character3DBodyMetrics.shoulderRadius + 0.025, color: style.construction == .hoodedVest ? style.secondaryColor : style.primaryColor)
        shoulderShell.name = "shoulderShell"
        shoulderShell.scale = SCNVector3(1.02, 1.10, 1.05)
        root.addChildNode(shoulderShell)

        let upperHeight: CGFloat
        switch style.armCoverage {
        case .shortSleeve:
            upperHeight = max(0.34, CGFloat(shoulder.y) - Character3DBodyMetrics.shortSleeveUpperArmCenterY + 0.12)
        case .full, .forearmVisible:
            upperHeight = Character3DBodyMetrics.upperArmHeight + 0.05
        }
        let upperShell = capsule(radius: max(style.sleeveRadius, Character3DBodyMetrics.upperArmRadius + 0.015), height: upperHeight, color: style.construction == .hoodedVest ? style.secondaryColor : style.primaryColor)
        upperShell.name = "upperArmShell"
        upperShell.position = SCNVector3(upperArm.x - shoulder.x, upperArm.y - shoulder.y, upperArm.z - shoulder.z)
        if style.armCoverage == .shortSleeve {
            upperShell.position.y = -Float(upperHeight * 0.43)
        }
        root.addChildNode(upperShell)

        if style.armCoverage == .full {
            let lowerShell = capsule(radius: max(style.sleeveRadius * 0.88, Character3DBodyMetrics.lowerArmRadius + 0.015), height: Character3DBodyMetrics.lowerArmHeight + 0.05, color: style.primaryColor)
            lowerShell.name = "lowerArmShell"
            lowerShell.position = SCNVector3(lowerArm.x - shoulder.x, lowerArm.y - shoulder.y, lowerArm.z - shoulder.z)
            root.addChildNode(lowerShell)
        }
        return root
    }

    private static func makePants(_ style: Character3DPantsStyle) -> SCNNode {
        let root = named("pants")
        root.addChildNode(named(pantsConstructionName(style.construction)))
        let waist = box(
            width: Character3DBodyMetrics.hipsWidth * CGFloat(style.waistScale.x) + 0.06,
            height: Character3DBodyMetrics.hipsHeight * CGFloat(style.waistScale.y) + 0.04,
            length: Character3DBodyMetrics.hipsDepth * CGFloat(style.waistScale.z) + 0.04,
            cornerRadius: 0.10,
            color: style.primaryColor
        )
        waist.name = "waistShell"
        waist.position = Character3DBodyMetrics.hipsCenter
        root.addChildNode(waist)

        root.addChildNode(makePantLeg(style, left: true))
        root.addChildNode(makePantLeg(style, left: false))

        for index in 0..<style.pocketCount {
            let pocket = box(width: 0.10, height: 0.12, length: 0.035, cornerRadius: 0.018, color: style.secondaryColor)
            pocket.name = "pantsPocket-\(index)"
            pocket.position = SCNVector3(
                Float((index.isMultiple(of: 2) ? -1.0 : 1.0) * (0.18 + CGFloat(index / 4) * 0.025)),
                Character3DBodyMetrics.hipsCenter.y - Float(0.05 + CGFloat(index / 2) * 0.12),
                Character3DBodyMetrics.hipsCenter.z + Float(Character3DBodyMetrics.hipsDepth * 0.58)
            )
            root.addChildNode(pocket)
        }
        return root
    }

    private static func makePantLeg(_ style: Character3DPantsStyle, left: Bool) -> SCNNode {
        let root = named(left ? "leftLeg" : "rightLeg")
        let x = left ? Character3DBodyMetrics.leftThighCenter.x : Character3DBodyMetrics.rightThighCenter.x
        let topY = CGFloat(Character3DBodyMetrics.hipsCenter.y) + Character3DBodyMetrics.hipsHeight * 0.10
        let bottomY: CGFloat
        switch style.legCoverage {
        case .shorts:
            bottomY = CGFloat(Character3DBodyMetrics.hipsCenter.y) - style.hemHeight - Character3DBodyMetrics.hipsHeight * 0.12
        case .cropped:
            bottomY = Character3DBodyMetrics.croppedPantsHemY
        }
        let height = topY - bottomY
        let shell = capsule(radius: max(style.legRadius, Character3DBodyMetrics.thighRadius + 0.012), height: height, color: style.primaryColor)
        shell.name = "legShell"
        shell.position = SCNVector3(x, Float((topY + bottomY) / 2), Character3DBodyMetrics.hipsCenter.z)
        root.addChildNode(shell)

        if style.hasCuffs {
            let cuff = cylinder(radius: max(style.legRadius + 0.012, Character3DBodyMetrics.shinRadius + 0.02), height: max(0.045, style.hemHeight * 0.12), color: style.secondaryColor)
            cuff.name = "cuff"
            cuff.position = SCNVector3(x, Float(bottomY + max(0.045, style.hemHeight * 0.12) / 2), Character3DBodyMetrics.hipsCenter.z)
            root.addChildNode(cuff)
        }
        return root
    }

    private static func makeShoes(_ style: Character3DShoeStyle) -> SCNNode {
        let root = named("shoes")
        root.addChildNode(named(shoeConstructionName(style.construction)))
        root.addChildNode(makeShoe(style, left: true))
        root.addChildNode(makeShoe(style, left: false))
        return root
    }

    private static func makeShoe(_ style: Character3DShoeStyle, left: Bool) -> SCNNode {
        let root = named(left ? "leftShoe" : "rightShoe")
        root.position = left ? Character3DBodyMetrics.leftFootCenter : Character3DBodyMetrics.rightFootCenter

        let width = Character3DBodyMetrics.footWidth * CGFloat(style.footScale.x) + 0.004
        let length = Character3DBodyMetrics.footLength * CGFloat(style.footScale.z) + 0.035
        let upperHeight = Character3DBodyMetrics.footHeight * CGFloat(style.footScale.y) + 0.035

        let sole = box(width: width, height: style.soleHeight, length: length, cornerRadius: min(style.soleHeight * 0.42, 0.035), color: style.soleColor)
        sole.name = "sole"
        sole.position = SCNVector3(0, Float(Character3DBodyMetrics.groundY + style.soleHeight / 2 - Character3DBodyMetrics.footCenterY), 0)
        root.addChildNode(sole)

        let upper = box(width: width, height: upperHeight, length: length * 0.72, cornerRadius: min(0.10, style.toeRoundness * 0.08), color: style.primaryColor)
        upper.name = "upper"
        upper.position = SCNVector3(0, Float(Character3DBodyMetrics.groundY + style.soleHeight + upperHeight / 2 - Character3DBodyMetrics.footCenterY), -Float(length * 0.10))
        root.addChildNode(upper)

        let toe = sphere(radius: max(width, upperHeight) / 2, color: style.toeColor)
        toe.name = "toe"
        toe.scale = SCNVector3(1, Float(max(0.58, style.toeRoundness)), Float(length / max(width, 0.001) * 0.48))
        toe.position = SCNVector3(0, upper.position.y, Float(length * 0.30))
        root.addChildNode(toe)

        if style.footCoverage == .boot {
            let shaftHeight = max(style.shaftHeight - Character3DBodyMetrics.footTopY, 0.16)
            let shaft = cylinder(radius: max(Character3DBodyMetrics.shinRadius + 0.025, width * 0.47), height: shaftHeight, color: style.primaryColor)
            shaft.name = "shaft"
            shaft.position = SCNVector3(0, Float(style.shaftHeight - shaftHeight / 2 - Character3DBodyMetrics.footCenterY), -Float(length * 0.15))
            root.addChildNode(shaft)
        }
        return root
    }

    private static func makeAccessory(_ style: Character3DAccessoryStyle) -> SCNNode {
        let root = named("accessory")
        root.addChildNode(named(accessoryConstructionName(style.construction)))
        switch style.construction {
        case .pendant:
            let chain = torus(ringRadius: Character3DBodyMetrics.neckRadius + style.radius, pipeRadius: style.thickness, color: style.primaryColor)
            chain.name = "pendantChain"
            chain.position = SCNVector3(
                Character3DBodyMetrics.neckCenter.x,
                Character3DBodyMetrics.neckCenter.y + Float(style.verticalOffset),
                Character3DBodyMetrics.neckCenter.z + Float(accessoryFrontOffset)
            )
            chain.scale = style.scale
            root.addChildNode(chain)
            let pendant = cylinder(radius: style.radius, height: style.thickness * 1.8, color: style.accentColor)
            pendant.name = "pendant"
            pendant.position = SCNVector3(
                Character3DBodyMetrics.chestCenter.x,
                Character3DBodyMetrics.chestCenter.y + Float(style.verticalOffset),
                Character3DBodyMetrics.chestCenter.z + Float(accessoryFrontOffset + style.thickness)
            )
            pendant.eulerAngles.x = .pi / 2
            root.addChildNode(pendant)
        case .goggles, .glasses:
            for index in 0..<style.segmentCount {
                let lens = torus(ringRadius: style.radius, pipeRadius: style.thickness, color: style.primaryColor)
                lens.name = "lens-\(index)"
                lens.position = SCNVector3(Float((CGFloat(index) - CGFloat(style.segmentCount - 1) / 2) * style.radius * 1.75), Character3DBodyMetrics.faceCenter.y + Float(style.verticalOffset), Character3DBodyMetrics.faceCenter.z + 0.08)
                lens.scale = style.scale
                root.addChildNode(lens)
            }
        case .scarf:
            for index in 0..<style.segmentCount {
                let wrap = torus(ringRadius: style.radius + CGFloat(index) * 0.012, pipeRadius: style.thickness, color: index.isMultiple(of: 2) ? style.primaryColor : style.accentColor)
                wrap.name = "scarfWrap-\(index)"
                wrap.position = SCNVector3(
                    Character3DBodyMetrics.neckCenter.x,
                    Character3DBodyMetrics.neckCenter.y + Float(style.verticalOffset - CGFloat(index) * style.thickness),
                    Character3DBodyMetrics.neckCenter.z
                )
                wrap.scale = style.scale
                root.addChildNode(wrap)
            }
        case .shellNecklace:
            for index in 0..<style.segmentCount {
                let shell = sphere(radius: style.radius, color: index.isMultiple(of: 3) ? style.accentColor : style.primaryColor)
                shell.name = "shell-\(index)"
                let angle = CGFloat(index) / CGFloat(max(1, style.segmentCount - 1)) * .pi
                shell.position = SCNVector3(
                    Character3DBodyMetrics.neckCenter.x + Float(cos(angle) * 0.25),
                    Character3DBodyMetrics.neckCenter.y + Float(style.verticalOffset - sin(angle) * 0.13),
                    Character3DBodyMetrics.neckCenter.z + Float(accessoryFrontOffset)
                )
                shell.scale = style.scale
                root.addChildNode(shell)
            }
        }
        return root
    }

    private static func makeBack(_ style: Character3DBackStyle) -> SCNNode {
        let root = named("back")
        root.addChildNode(named(backConstructionName(style.construction)))
        let pack = box(
            width: Character3DBodyMetrics.chestWidth * CGFloat(style.packScale.x),
            height: Character3DBodyMetrics.chestHeight * CGFloat(style.packScale.y),
            length: max(style.depth, Character3DBodyMetrics.chestDepth * CGFloat(style.packScale.z)),
            cornerRadius: style.cornerRadius,
            color: style.primaryColor
        )
        pack.name = "packShell"
        pack.position = SCNVector3(
            Character3DBodyMetrics.chestCenter.x,
            Character3DBodyMetrics.chestCenter.y,
            Character3DBodyMetrics.chestCenter.z - Float(Character3DBodyMetrics.chestDepth / 2 + style.depth / 2)
        )
        root.addChildNode(pack)

        for (name, sign) in [("leftStrap", -1.0), ("rightStrap", 1.0)] {
            let strap = capsule(radius: style.strapWidth / 2, height: Character3DBodyMetrics.chestHeight * 0.72, color: style.secondaryColor)
            strap.name = name
            strap.position = SCNVector3(Float(sign * Character3DBodyMetrics.chestWidth * 0.30), Character3DBodyMetrics.chestCenter.y, Character3DBodyMetrics.chestCenter.z - 0.03)
            root.addChildNode(strap)
        }
        for index in 0..<style.attachmentCount {
            let attachment = cylinder(radius: 0.035 + CGFloat(index) * 0.006, height: style.depth * 0.8, color: style.hardwareColor)
            attachment.name = "backAttachment-\(index)"
            attachment.position = SCNVector3(Float((CGFloat(index) - CGFloat(style.attachmentCount - 1) / 2) * 0.13), pack.position.y - 0.24, pack.position.z - Float(style.depth * 0.55))
            attachment.eulerAngles.x = .pi / 2
            root.addChildNode(attachment)
        }
        return root
    }

    private static func torsoCenter(height: CGFloat) -> SCNVector3 {
        let top = CGFloat(Character3DBodyMetrics.chestCenter.y) + Character3DBodyMetrics.chestHeight / 2 + 0.02
        return SCNVector3(Character3DBodyMetrics.chestCenter.x, Float(top - height / 2), Character3DBodyMetrics.chestCenter.z)
    }

    private static func named(_ name: String) -> SCNNode {
        let node = SCNNode()
        node.name = name
        return node
    }

    private static func material(_ color: UIColor) -> SCNMaterial {
        let material = SCNMaterial()
        material.lightingModel = .physicallyBased
        material.diffuse.contents = color
        material.roughness.contents = 0.58
        return material
    }

    private static func box(width: CGFloat, height: CGFloat, length: CGFloat, cornerRadius: CGFloat, color: UIColor) -> SCNNode {
        let geometry = SCNBox(width: width, height: height, length: length, chamferRadius: min(cornerRadius, min(width, min(height, length)) / 2))
        geometry.chamferSegmentCount = 8
        geometry.materials = [material(color)]
        return SCNNode(geometry: geometry)
    }

    private static func capsule(radius: CGFloat, height: CGFloat, color: UIColor) -> SCNNode {
        let geometry = SCNCapsule(capRadius: radius, height: max(height, radius * 2))
        geometry.radialSegmentCount = 32
        geometry.capSegmentCount = 16
        geometry.materials = [material(color)]
        return SCNNode(geometry: geometry)
    }

    private static func cylinder(radius: CGFloat, height: CGFloat, color: UIColor) -> SCNNode {
        let geometry = SCNCylinder(radius: radius, height: height)
        geometry.radialSegmentCount = 32
        geometry.materials = [material(color)]
        return SCNNode(geometry: geometry)
    }

    private static func torus(ringRadius: CGFloat, pipeRadius: CGFloat, color: UIColor) -> SCNNode {
        let geometry = SCNTorus(ringRadius: ringRadius, pipeRadius: pipeRadius)
        geometry.ringSegmentCount = 40
        geometry.pipeSegmentCount = 16
        geometry.materials = [material(color)]
        return SCNNode(geometry: geometry)
    }

    private static func sphere(radius: CGFloat, color: UIColor) -> SCNNode {
        let geometry = SCNSphere(radius: radius)
        geometry.segmentCount = 40
        geometry.materials = [material(color)]
        return SCNNode(geometry: geometry)
    }

    private static func resolvedStyle<Value>(
        selectedID: String,
        styles: [String: Value],
        fallbackID: String,
        category: String
    ) -> Value {
        if let selectedStyle = styles[selectedID] { return selectedStyle }
        assertionFailure("Unknown 3D style ID for \(category): \(selectedID)")
        if let fallback = styles[fallbackID] { return fallback }
        if let first = styles.values.first { return first }
        preconditionFailure("3D style catalog is empty for category: \(category)")
    }

    private static func hairConstructionName(_ value: Character3DHairSilhouette) -> String {
        switch value { case .cropped: return "cropped"; case .centerPart: return "centerPart"; case .sweptUp: return "sweptUp"; case .texturedCrop: return "texturedCrop"; case .tousled: return "tousled"; case .pompadour: return "pompadour" }
    }
    private static func topConstructionName(_ value: Character3DTopConstruction) -> String {
        switch value { case .jacket: return "jacket"; case .vest: return "vest"; case .campShirt: return "campShirt"; case .uniformJacket: return "uniformJacket"; case .hoodedVest: return "hoodedVest" }
    }
    private static func pantsConstructionName(_ value: Character3DPantsConstruction) -> String {
        switch value { case .utilityShorts: return "utilityShorts"; case .cargoTrousers: return "cargoTrousers"; case .plaidShorts: return "plaidShorts"; case .toolTrousers: return "toolTrousers"; case .tailoredShorts: return "tailoredShorts" }
    }
    private static func shoeConstructionName(_ value: Character3DShoeConstruction) -> String {
        switch value { case .workBoot: return "workBoot"; case .deckShoe: return "deckShoe"; case .buckleShoe: return "buckleShoe"; case .dressShoe: return "dressShoe"; case .reinforcedBoot: return "reinforcedBoot" }
    }
    private static func accessoryConstructionName(_ value: Character3DAccessoryConstruction) -> String {
        switch value { case .pendant: return "pendantConstruction"; case .goggles: return "goggles"; case .scarf: return "scarf"; case .glasses: return "glasses"; case .shellNecklace: return "shellNecklace" }
    }
    private static func backConstructionName(_ value: Character3DBackConstruction) -> String {
        switch value { case .adventurerPack: return "adventurerPack"; case .anchorPack: return "anchorPack"; case .travelBag: return "travelBag"; case .telescopePack: return "telescopePack"; case .rollTopPack: return "rollTopPack" }
    }
}
