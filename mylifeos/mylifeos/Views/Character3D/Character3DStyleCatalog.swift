import SceneKit
import UIKit

enum Character3DArmCoverage {
    case full
    case forearmVisible
    case shortSleeve
}

enum Character3DLegCoverage {
    case shorts
    case cropped
}

enum Character3DFootCoverage {
    case low
    case boot
}

enum Character3DHairSilhouette {
    case cropped
    case centerPart
    case sweptUp
    case texturedCrop
    case tousled
    case pompadour
}

enum Character3DTopConstruction {
    case jacket
    case vest
    case campShirt
    case uniformJacket
    case hoodedVest
}

enum Character3DCollarShape {
    case open
    case standing
    case folded
    case lapel
    case hood
}

enum Character3DPantsConstruction {
    case utilityShorts
    case cargoTrousers
    case plaidShorts
    case toolTrousers
    case tailoredShorts
}

enum Character3DShoeConstruction {
    case workBoot
    case deckShoe
    case buckleShoe
    case dressShoe
    case reinforcedBoot
}

enum Character3DAccessoryConstruction {
    case pendant
    case goggles
    case scarf
    case glasses
    case shellNecklace
}

enum Character3DBackConstruction {
    case adventurerPack
    case anchorPack
    case travelBag
    case telescopePack
    case rollTopPack
}

struct Character3DHairStyle {
    let silhouette: Character3DHairSilhouette
    let baseColor: UIColor
    let highlightColor: UIColor
    let crownScale: SCNVector3
    let crownHeight: CGFloat
    let sideVolume: CGFloat
    let backLength: CGFloat
    let fringeCount: Int
    let fringeSweep: CGFloat
}

struct Character3DTopStyle {
    let construction: Character3DTopConstruction
    let armCoverage: Character3DArmCoverage
    let collar: Character3DCollarShape
    let primaryColor: UIColor
    let secondaryColor: UIColor
    let torsoScale: SCNVector3
    let hemLength: CGFloat
    let sleeveRadius: CGFloat
    let openingWidth: CGFloat
    let pocketCount: Int
}

struct Character3DPantsStyle {
    let construction: Character3DPantsConstruction
    let legCoverage: Character3DLegCoverage
    let primaryColor: UIColor
    let secondaryColor: UIColor
    let waistScale: SCNVector3
    let legRadius: CGFloat
    let hemHeight: CGFloat
    let pocketCount: Int
    let hasCuffs: Bool
}

struct Character3DShoeStyle {
    let construction: Character3DShoeConstruction
    let footCoverage: Character3DFootCoverage
    let primaryColor: UIColor
    let soleColor: UIColor
    let toeColor: UIColor
    let footScale: SCNVector3
    let soleHeight: CGFloat
    let shaftHeight: CGFloat
    let toeRoundness: CGFloat
}

struct Character3DAccessoryStyle {
    let construction: Character3DAccessoryConstruction
    let primaryColor: UIColor
    let accentColor: UIColor
    let scale: SCNVector3
    let radius: CGFloat
    let thickness: CGFloat
    let verticalOffset: CGFloat
    let segmentCount: Int
}

struct Character3DBackStyle {
    let construction: Character3DBackConstruction
    let primaryColor: UIColor
    let secondaryColor: UIColor
    let hardwareColor: UIColor
    let packScale: SCNVector3
    let cornerRadius: CGFloat
    let depth: CGFloat
    let strapWidth: CGFloat
    let attachmentCount: Int
}

struct Character3DStyleCatalog {
    static let hairStyles: [String: Character3DHairStyle] = [
        "0205": .init(
            silhouette: .cropped,
            baseColor: UIColor(red: 0.16, green: 0.10, blue: 0.07, alpha: 1),
            highlightColor: UIColor(red: 0.35, green: 0.22, blue: 0.12, alpha: 1),
            crownScale: SCNVector3(1.02, 0.72, 1.00),
            crownHeight: 0.16,
            sideVolume: 0.07,
            backLength: 0.05,
            fringeCount: 4,
            fringeSweep: -0.18
        ),
        "6b8a": .init(
            silhouette: .centerPart,
            baseColor: UIColor(red: 0.25, green: 0.13, blue: 0.07, alpha: 1),
            highlightColor: UIColor(red: 0.48, green: 0.29, blue: 0.15, alpha: 1),
            crownScale: SCNVector3(1.07, 0.78, 1.02),
            crownHeight: 0.18,
            sideVolume: 0.11,
            backLength: 0.08,
            fringeCount: 6,
            fringeSweep: 0.00
        ),
        "8fca": .init(
            silhouette: .sweptUp,
            baseColor: UIColor(red: 0.12, green: 0.08, blue: 0.06, alpha: 1),
            highlightColor: UIColor(red: 0.30, green: 0.18, blue: 0.10, alpha: 1),
            crownScale: SCNVector3(1.00, 0.88, 0.98),
            crownHeight: 0.25,
            sideVolume: 0.06,
            backLength: 0.04,
            fringeCount: 5,
            fringeSweep: 0.28
        ),
        "6176": .init(
            silhouette: .texturedCrop,
            baseColor: UIColor(red: 0.30, green: 0.17, blue: 0.08, alpha: 1),
            highlightColor: UIColor(red: 0.57, green: 0.36, blue: 0.17, alpha: 1),
            crownScale: SCNVector3(1.04, 0.76, 1.01),
            crownHeight: 0.19,
            sideVolume: 0.08,
            backLength: 0.05,
            fringeCount: 7,
            fringeSweep: -0.08
        ),
        "cc6c": .init(
            silhouette: .tousled,
            baseColor: UIColor(red: 0.10, green: 0.07, blue: 0.05, alpha: 1),
            highlightColor: UIColor(red: 0.28, green: 0.16, blue: 0.09, alpha: 1),
            crownScale: SCNVector3(1.10, 0.84, 1.05),
            crownHeight: 0.23,
            sideVolume: 0.13,
            backLength: 0.10,
            fringeCount: 9,
            fringeSweep: -0.24
        ),
        "c2c1": .init(
            silhouette: .pompadour,
            baseColor: UIColor(red: 0.13, green: 0.09, blue: 0.07, alpha: 1),
            highlightColor: UIColor(red: 0.33, green: 0.22, blue: 0.14, alpha: 1),
            crownScale: SCNVector3(1.02, 0.94, 1.03),
            crownHeight: 0.29,
            sideVolume: 0.05,
            backLength: 0.06,
            fringeCount: 3,
            fringeSweep: 0.34
        ),
    ]

    static let topStyles: [String: Character3DTopStyle] = [
        "01_gree": .init(
            construction: .jacket,
            armCoverage: .full,
            collar: .folded,
            primaryColor: UIColor(red: 0.19, green: 0.35, blue: 0.20, alpha: 1),
            secondaryColor: UIColor(red: 0.72, green: 0.55, blue: 0.27, alpha: 1),
            torsoScale: SCNVector3(1.10, 1.02, 1.08),
            hemLength: 0.78,
            sleeveRadius: 0.17,
            openingWidth: 0.08,
            pocketCount: 4
        ),
        "02_bro": .init(
            construction: .vest,
            armCoverage: .forearmVisible,
            collar: .open,
            primaryColor: UIColor(red: 0.35, green: 0.20, blue: 0.10, alpha: 1),
            secondaryColor: UIColor(red: 0.68, green: 0.46, blue: 0.22, alpha: 1),
            torsoScale: SCNVector3(1.08, 0.98, 1.05),
            hemLength: 0.70,
            sleeveRadius: 0.13,
            openingWidth: 0.15,
            pocketCount: 4
        ),
        "03_b": .init(
            construction: .campShirt,
            armCoverage: .forearmVisible,
            collar: .open,
            primaryColor: UIColor(red: 0.12, green: 0.39, blue: 0.54, alpha: 1),
            secondaryColor: UIColor(red: 0.83, green: 0.83, blue: 0.62, alpha: 1),
            torsoScale: SCNVector3(1.06, 0.94, 1.02),
            hemLength: 0.68,
            sleeveRadius: 0.15,
            openingWidth: 0.18,
            pocketCount: 1
        ),
        "09_teal": .init(
            construction: .uniformJacket,
            armCoverage: .full,
            collar: .standing,
            primaryColor: UIColor(red: 0.08, green: 0.39, blue: 0.38, alpha: 1),
            secondaryColor: UIColor(red: 0.81, green: 0.64, blue: 0.25, alpha: 1),
            torsoScale: SCNVector3(1.07, 1.03, 1.04),
            hemLength: 0.75,
            sleeveRadius: 0.16,
            openingWidth: 0.04,
            pocketCount: 2
        ),
        "11_or": .init(
            construction: .hoodedVest,
            armCoverage: .shortSleeve,
            collar: .hood,
            primaryColor: UIColor(red: 0.84, green: 0.37, blue: 0.07, alpha: 1),
            secondaryColor: UIColor(red: 0.86, green: 0.82, blue: 0.70, alpha: 1),
            torsoScale: SCNVector3(1.11, 1.01, 1.08),
            hemLength: 0.72,
            sleeveRadius: 0.16,
            openingWidth: 0.16,
            pocketCount: 4
        ),
    ]

    static let pantsStyles: [String: Character3DPantsStyle] = [
        "04_bei": .init(
            construction: .utilityShorts,
            legCoverage: .shorts,
            primaryColor: UIColor(red: 0.69, green: 0.58, blue: 0.40, alpha: 1),
            secondaryColor: UIColor(red: 0.37, green: 0.28, blue: 0.17, alpha: 1),
            waistScale: SCNVector3(1.08, 1.00, 1.04),
            legRadius: 0.22,
            hemHeight: 0.52,
            pocketCount: 4,
            hasCuffs: true
        ),
        "05_": .init(
            construction: .cargoTrousers,
            legCoverage: .cropped,
            primaryColor: UIColor(red: 0.31, green: 0.20, blue: 0.12, alpha: 1),
            secondaryColor: UIColor(red: 0.52, green: 0.37, blue: 0.21, alpha: 1),
            waistScale: SCNVector3(1.10, 1.00, 1.07),
            legRadius: 0.19,
            hemHeight: 0.12,
            pocketCount: 6,
            hasCuffs: false
        ),
        "06_pl": .init(
            construction: .plaidShorts,
            legCoverage: .shorts,
            primaryColor: UIColor(red: 0.35, green: 0.24, blue: 0.18, alpha: 1),
            secondaryColor: UIColor(red: 0.76, green: 0.61, blue: 0.39, alpha: 1),
            waistScale: SCNVector3(1.05, 1.00, 1.02),
            legRadius: 0.21,
            hemHeight: 0.49,
            pocketCount: 2,
            hasCuffs: false
        ),
        "10_t": .init(
            construction: .toolTrousers,
            legCoverage: .cropped,
            primaryColor: UIColor(red: 0.27, green: 0.29, blue: 0.25, alpha: 1),
            secondaryColor: UIColor(red: 0.75, green: 0.47, blue: 0.15, alpha: 1),
            waistScale: SCNVector3(1.12, 1.00, 1.08),
            legRadius: 0.20,
            hemHeight: 0.14,
            pocketCount: 7,
            hasCuffs: true
        ),
        "12_da": .init(
            construction: .tailoredShorts,
            legCoverage: .shorts,
            primaryColor: UIColor(red: 0.12, green: 0.15, blue: 0.18, alpha: 1),
            secondaryColor: UIColor(red: 0.34, green: 0.38, blue: 0.39, alpha: 1),
            waistScale: SCNVector3(1.03, 1.00, 1.01),
            legRadius: 0.19,
            hemHeight: 0.46,
            pocketCount: 2,
            hasCuffs: true
        ),
    ]

    static let shoeStyles: [String: Character3DShoeStyle] = [
        "08_br": .init(
            construction: .workBoot,
            footCoverage: .boot,
            primaryColor: UIColor(red: 0.30, green: 0.17, blue: 0.09, alpha: 1),
            soleColor: UIColor(red: 0.10, green: 0.08, blue: 0.06, alpha: 1),
            toeColor: UIColor(red: 0.36, green: 0.22, blue: 0.13, alpha: 1),
            footScale: SCNVector3(1.11, 1.08, 1.18),
            soleHeight: 0.08,
            shaftHeight: 0.42,
            toeRoundness: 0.78
        ),
        "13_b": .init(
            construction: .deckShoe,
            footCoverage: .low,
            primaryColor: UIColor(red: 0.11, green: 0.28, blue: 0.45, alpha: 1),
            soleColor: UIColor(red: 0.83, green: 0.80, blue: 0.68, alpha: 1),
            toeColor: UIColor(red: 0.15, green: 0.34, blue: 0.52, alpha: 1),
            footScale: SCNVector3(1.04, 0.91, 1.10),
            soleHeight: 0.05,
            shaftHeight: 0.10,
            toeRoundness: 0.92
        ),
        "15_b": .init(
            construction: .buckleShoe,
            footCoverage: .low,
            primaryColor: UIColor(red: 0.07, green: 0.08, blue: 0.09, alpha: 1),
            soleColor: UIColor(red: 0.04, green: 0.04, blue: 0.04, alpha: 1),
            toeColor: UIColor(red: 0.18, green: 0.19, blue: 0.20, alpha: 1),
            footScale: SCNVector3(1.06, 0.95, 1.12),
            soleHeight: 0.05,
            shaftHeight: 0.13,
            toeRoundness: 0.66
        ),
        "17_br": .init(
            construction: .dressShoe,
            footCoverage: .low,
            primaryColor: UIColor(red: 0.29, green: 0.13, blue: 0.07, alpha: 1),
            soleColor: UIColor(red: 0.08, green: 0.05, blue: 0.03, alpha: 1),
            toeColor: UIColor(red: 0.45, green: 0.23, blue: 0.12, alpha: 1),
            footScale: SCNVector3(1.03, 0.92, 1.15),
            soleHeight: 0.045,
            shaftHeight: 0.11,
            toeRoundness: 0.58
        ),
        "18_m": .init(
            construction: .reinforcedBoot,
            footCoverage: .boot,
            primaryColor: UIColor(red: 0.14, green: 0.15, blue: 0.15, alpha: 1),
            soleColor: UIColor(red: 0.05, green: 0.05, blue: 0.05, alpha: 1),
            toeColor: UIColor(red: 0.47, green: 0.49, blue: 0.48, alpha: 1),
            footScale: SCNVector3(1.14, 1.11, 1.20),
            soleHeight: 0.09,
            shaftHeight: 0.38,
            toeRoundness: 0.60
        ),
    ]

    static let accessoryStyles: [String: Character3DAccessoryStyle] = [
        "24_c": .init(
            construction: .pendant,
            primaryColor: UIColor(red: 0.72, green: 0.52, blue: 0.15, alpha: 1),
            accentColor: UIColor(red: 0.19, green: 0.42, blue: 0.48, alpha: 1),
            scale: SCNVector3(1.00, 1.00, 1.00),
            radius: 0.09,
            thickness: 0.025,
            verticalOffset: -0.23,
            segmentCount: 28
        ),
        "22_go": .init(
            construction: .goggles,
            primaryColor: UIColor(red: 0.33, green: 0.20, blue: 0.09, alpha: 1),
            accentColor: UIColor(red: 0.43, green: 0.70, blue: 0.72, alpha: 1),
            scale: SCNVector3(1.08, 0.92, 1.02),
            radius: 0.10,
            thickness: 0.035,
            verticalOffset: 0.04,
            segmentCount: 2
        ),
        "16_y": .init(
            construction: .scarf,
            primaryColor: UIColor(red: 0.91, green: 0.66, blue: 0.10, alpha: 1),
            accentColor: UIColor(red: 0.70, green: 0.38, blue: 0.06, alpha: 1),
            scale: SCNVector3(1.12, 1.00, 1.08),
            radius: 0.24,
            thickness: 0.075,
            verticalOffset: -0.08,
            segmentCount: 3
        ),
        "14_ro": .init(
            construction: .glasses,
            primaryColor: UIColor(red: 0.31, green: 0.16, blue: 0.08, alpha: 1),
            accentColor: UIColor(red: 0.73, green: 0.85, blue: 0.85, alpha: 0.45),
            scale: SCNVector3(1.00, 1.00, 1.00),
            radius: 0.095,
            thickness: 0.018,
            verticalOffset: 0.01,
            segmentCount: 2
        ),
        "07_shell": .init(
            construction: .shellNecklace,
            primaryColor: UIColor(red: 0.88, green: 0.79, blue: 0.58, alpha: 1),
            accentColor: UIColor(red: 0.36, green: 0.54, blue: 0.56, alpha: 1),
            scale: SCNVector3(1.03, 1.00, 1.00),
            radius: 0.035,
            thickness: 0.018,
            verticalOffset: -0.20,
            segmentCount: 11
        ),
    ]

    static let backStyles: [String: Character3DBackStyle] = [
        "25_a": .init(
            construction: .adventurerPack,
            primaryColor: UIColor(red: 0.34, green: 0.22, blue: 0.12, alpha: 1),
            secondaryColor: UIColor(red: 0.28, green: 0.38, blue: 0.22, alpha: 1),
            hardwareColor: UIColor(red: 0.70, green: 0.54, blue: 0.24, alpha: 1),
            packScale: SCNVector3(0.68, 0.88, 0.36),
            cornerRadius: 0.10,
            depth: 0.27,
            strapWidth: 0.07,
            attachmentCount: 3
        ),
        "19_a": .init(
            construction: .anchorPack,
            primaryColor: UIColor(red: 0.16, green: 0.27, blue: 0.36, alpha: 1),
            secondaryColor: UIColor(red: 0.71, green: 0.62, blue: 0.42, alpha: 1),
            hardwareColor: UIColor(red: 0.67, green: 0.69, blue: 0.66, alpha: 1),
            packScale: SCNVector3(0.64, 0.80, 0.33),
            cornerRadius: 0.12,
            depth: 0.24,
            strapWidth: 0.065,
            attachmentCount: 1
        ),
        "20_b": .init(
            construction: .travelBag,
            primaryColor: UIColor(red: 0.09, green: 0.30, blue: 0.48, alpha: 1),
            secondaryColor: UIColor(red: 0.18, green: 0.43, blue: 0.58, alpha: 1),
            hardwareColor: UIColor(red: 0.61, green: 0.66, blue: 0.65, alpha: 1),
            packScale: SCNVector3(0.78, 0.62, 0.38),
            cornerRadius: 0.16,
            depth: 0.29,
            strapWidth: 0.08,
            attachmentCount: 2
        ),
        "21_tel": .init(
            construction: .telescopePack,
            primaryColor: UIColor(red: 0.29, green: 0.20, blue: 0.12, alpha: 1),
            secondaryColor: UIColor(red: 0.15, green: 0.36, blue: 0.43, alpha: 1),
            hardwareColor: UIColor(red: 0.72, green: 0.55, blue: 0.20, alpha: 1),
            packScale: SCNVector3(0.62, 0.86, 0.35),
            cornerRadius: 0.08,
            depth: 0.26,
            strapWidth: 0.07,
            attachmentCount: 2
        ),
        "23_r": .init(
            construction: .rollTopPack,
            primaryColor: UIColor(red: 0.38, green: 0.15, blue: 0.10, alpha: 1),
            secondaryColor: UIColor(red: 0.56, green: 0.31, blue: 0.15, alpha: 1),
            hardwareColor: UIColor(red: 0.23, green: 0.18, blue: 0.12, alpha: 1),
            packScale: SCNVector3(0.66, 0.92, 0.34),
            cornerRadius: 0.09,
            depth: 0.25,
            strapWidth: 0.075,
            attachmentCount: 2
        ),
    ]
}
