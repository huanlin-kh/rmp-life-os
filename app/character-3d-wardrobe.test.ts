import { spawnSync } from "node:child_process";
import {
  existsSync,
  mkdtempSync,
  readdirSync,
  readFileSync,
  rmSync,
  writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { describe, expect, it } from "vitest";

const character3DDirectory = "mylifeos/mylifeos/Views/Character3D";
const requiredCharacter3DFiles = [
  "Character3DPreview.swift",
  "Character3DStyleCatalog.swift",
  "Character3DGeometry.swift",
  "Character3DBodyFactory.swift",
  "Character3DOutfitFactory.swift",
  "Character3DSceneController.swift",
];

const catalogPath = "mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift";
const catalogSource = existsSync(catalogPath) ? readFileSync(catalogPath, "utf8") : "";
const styleCatalogPath = `${character3DDirectory}/Character3DStyleCatalog.swift`;
const styleCatalogSource = existsSync(styleCatalogPath)
  ? readFileSync(styleCatalogPath, "utf8")
  : "";
const geometryPath = `${character3DDirectory}/Character3DGeometry.swift`;
const geometrySource = existsSync(geometryPath) ? readFileSync(geometryPath, "utf8") : "";
const bodyFactoryPath = `${character3DDirectory}/Character3DBodyFactory.swift`;
const bodyFactorySource = existsSync(bodyFactoryPath)
  ? readFileSync(bodyFactoryPath, "utf8")
  : "";
const outfitFactoryPath = `${character3DDirectory}/Character3DOutfitFactory.swift`;
const outfitFactorySource = existsSync(outfitFactoryPath)
  ? readFileSync(outfitFactoryPath, "utf8")
  : "";
const sceneControllerPath = `${character3DDirectory}/Character3DSceneController.swift`;
const sceneControllerSource = existsSync(sceneControllerPath)
  ? readFileSync(sceneControllerPath, "utf8")
  : "";
const character3DPreviewPath = `${character3DDirectory}/Character3DPreview.swift`;
const character3DPreviewSource = existsSync(character3DPreviewPath)
  ? readFileSync(character3DPreviewPath, "utf8")
  : "";

function catalystSwiftArchitecture(nodeArchitecture: NodeJS.Architecture) {
  switch (nodeArchitecture) {
    case "arm64":
      return "arm64";
    case "x64":
      return "x86_64";
    default:
      throw new Error(`Unsupported Catalyst test architecture: ${nodeArchitecture}`);
  }
}

const wardrobeCategoryContracts = [
  {
    appearanceGroup: ".hair:",
    styleMap: "hairStyles",
    swiftType: "Character3DHairStyle",
    expectedCount: 6,
  },
  {
    appearanceGroup: ".top:",
    styleMap: "topStyles",
    swiftType: "Character3DTopStyle",
    expectedCount: 5,
  },
  {
    appearanceGroup: ".pants:",
    styleMap: "pantsStyles",
    swiftType: "Character3DPantsStyle",
    expectedCount: 5,
  },
  {
    appearanceGroup: ".shoes:",
    styleMap: "shoeStyles",
    swiftType: "Character3DShoeStyle",
    expectedCount: 5,
  },
  {
    appearanceGroup: ".accessory:",
    styleMap: "accessoryStyles",
    swiftType: "Character3DAccessoryStyle",
    expectedCount: 5,
  },
  {
    appearanceGroup: ".back:",
    styleMap: "backStyles",
    swiftType: "Character3DBackStyle",
    expectedCount: 5,
  },
] as const;

function swiftStructSource(source: string, structName: string) {
  const declarationStart = source.indexOf(`struct ${structName}`);
  if (declarationStart === -1) return "";

  const bodyStart = source.indexOf("{", declarationStart);
  if (bodyStart === -1) return "";

  let braceDepth = 0;
  for (let index = bodyStart; index < source.length; index += 1) {
    if (source[index] === "{") braceDepth += 1;
    if (source[index] === "}") braceDepth -= 1;
    if (braceDepth === 0) return source.slice(declarationStart, index + 1);
  }

  return "";
}

function swiftAssignedCollectionSource(source: string, assignmentMarker: string) {
  const assignmentStart = source.indexOf(assignmentMarker);
  if (assignmentStart === -1) return "";

  const equalsIndex = source.indexOf("=", assignmentStart);
  if (equalsIndex === -1) return "";

  const collectionStart = source.indexOf("[", equalsIndex);
  if (collectionStart === -1) return "";

  let bracketDepth = 0;
  for (let index = collectionStart; index < source.length; index += 1) {
    if (source[index] === "[") bracketDepth += 1;
    if (source[index] === "]") bracketDepth -= 1;
    if (bracketDepth === 0) return source.slice(collectionStart, index + 1);
  }

  return "";
}

function swiftLabeledArraySource(source: string, label: string) {
  const labelStart = source.indexOf(label);
  if (labelStart === -1) return "";

  const arrayStart = source.indexOf("[", labelStart + label.length);
  if (arrayStart === -1) return "";

  let bracketDepth = 0;
  for (let index = arrayStart; index < source.length; index += 1) {
    if (source[index] === "[") bracketDepth += 1;
    if (source[index] === "]") bracketDepth -= 1;
    if (bracketDepth === 0) return source.slice(arrayStart, index + 1);
  }

  return "";
}

function regexCaptures(source: string, pattern: RegExp) {
  return [...source.matchAll(pattern)].map((match) => match[1]);
}

function swiftDictionaryEntrySource(dictionarySource: string, key: string) {
  const keyStart = dictionarySource.indexOf(`"${key}"`);
  if (keyStart === -1) return "";

  const initializerStart = dictionarySource.indexOf(".init(", keyStart);
  if (initializerStart === -1) return "";

  const argumentsStart = dictionarySource.indexOf("(", initializerStart);
  let parenthesisDepth = 0;
  for (let index = argumentsStart; index < dictionarySource.length; index += 1) {
    if (dictionarySource[index] === "(") parenthesisDepth += 1;
    if (dictionarySource[index] === ")") parenthesisDepth -= 1;
    if (parenthesisDepth === 0) return dictionarySource.slice(keyStart, index + 1);
  }

  return "";
}

describe("native 3D character wardrobe contract", () => {
  it("provides the six native 3D wardrobe components", () => {
    for (const fileName of requiredCharacter3DFiles) {
      const filePath = `${character3DDirectory}/${fileName}`;
      expect.soft(existsSync(filePath), `${filePath} should exist`).toBe(true);
    }
  });

  it("makes CharacterAppearancePreview a 3D-only rendering boundary", () => {
    const previewSource = swiftStructSource(catalogSource, "CharacterAppearancePreview");

    expect.soft(previewSource).toContain("Character3DPreview(selection: selection)");
    for (const legacy2DImplementation of [
      "Image(",
      "wearableLayer(",
      "wardrobeBody",
      "wear_underlay_top_",
      "character_wardrobe_base_v3",
    ]) {
      expect.soft(previewSource).not.toContain(legacy2DImplementation);
    }
  });

  it("maps every wardrobe asset to explicit strongly typed 3D style parameters", () => {
    expect(styleCatalogSource, `${styleCatalogPath} should exist`).not.toBe("");

    for (const requiredDeclaration of [
      "enum Character3DArmCoverage",
      "case full",
      "case forearmVisible",
      "enum Character3DLegCoverage",
      "case shorts",
      "case cropped",
      "enum Character3DFootCoverage",
      "case low",
      "case boot",
      "struct Character3DHairStyle",
      "struct Character3DTopStyle",
      "struct Character3DPantsStyle",
      "struct Character3DShoeStyle",
      "struct Character3DAccessoryStyle",
      "struct Character3DBackStyle",
      "struct Character3DStyleCatalog",
    ]) {
      expect.soft(styleCatalogSource).toContain(requiredDeclaration);
    }

    const appearanceCatalog = swiftAssignedCollectionSource(
      catalogSource,
      "private static let catalog:",
    );
    let totalStyleCount = 0;

    for (const {
      appearanceGroup,
      styleMap,
      swiftType,
      expectedCount,
    } of wardrobeCategoryContracts) {
      expect
        .soft(styleCatalogSource, `${styleMap} should be a typed style dictionary`)
        .toContain(`static let ${styleMap}: [String: ${swiftType}] = [`);

      const appearanceGroupSource = swiftLabeledArraySource(
        appearanceCatalog,
        appearanceGroup,
      );
      const appearanceAssetIDs = regexCaptures(
        appearanceGroupSource,
        /\bitem\(\s*"([^"]+)"/g,
      );
      const styleMapSource = swiftAssignedCollectionSource(
        styleCatalogSource,
        `static let ${styleMap}:`,
      );
      const styleAssetIDs = regexCaptures(
        styleMapSource,
        /"([^"]+)"\s*:\s*\.init\s*\(/g,
      );

      expect.soft(appearanceAssetIDs).toHaveLength(expectedCount);
      expect.soft(styleAssetIDs).toHaveLength(expectedCount);
      expect.soft(new Set(appearanceAssetIDs).size).toBe(appearanceAssetIDs.length);
      expect.soft(new Set(styleAssetIDs).size).toBe(styleAssetIDs.length);
      expect.soft([...styleAssetIDs].sort()).toEqual([...appearanceAssetIDs].sort());

      totalStyleCount += styleAssetIDs.length;
    }

    expect(totalStyleCount).toBe(31);
  });

  it("models the orange hooded vest as a short-sleeve layered top", () => {
    const topStyles = swiftAssignedCollectionSource(
      styleCatalogSource,
      "static let topStyles:",
    );
    const orangeVest = swiftDictionaryEntrySource(topStyles, "11_or");

    expect(orangeVest).toContain("construction: .hoodedVest");
    expect(orangeVest).toContain("armCoverage: .shortSleeve");
    expect(orangeVest).toContain("collar: .hood");
    expect(orangeVest).not.toContain("construction: .fieldCoat");
    expect(orangeVest).not.toContain("armCoverage: .full");
    expect(orangeVest).not.toContain("collar: .lapel");
  });

  it("keeps the entire Character3D production directory free of 2D fallbacks", () => {
    const productionSwiftFiles = existsSync(character3DDirectory)
      ? readdirSync(character3DDirectory, { recursive: true, encoding: "utf8" }).filter(
          (fileName) => fileName.endsWith(".swift"),
        )
      : [];

    for (const forbiddenFallback of ["UIImage", "Image(", ".png", "SCNPlane"]) {
      for (const fileName of productionSwiftFiles) {
        const fileSource = readFileSync(`${character3DDirectory}/${fileName}`, "utf8");
        expect.soft(fileSource, `${fileName} must not use ${forbiddenFallback}`).not.toContain(
          forbiddenFallback,
        );
      }
    }
  });

  it("defines reusable PBR volume geometry and centralized anatomical anchors", () => {
    expect(geometrySource, `${geometryPath} should exist`).not.toBe("");

    for (const declaration of [
      "struct Character3DBodyMetrics",
      "static let groundY",
      "static let headCenter",
      "static let neckCenter",
      "static let chestCenter",
      "static let hipsCenter",
      "static let leftUpperArmCenter",
      "static let rightUpperArmCenter",
      "static let leftLowerArmCenter",
      "static let rightLowerArmCenter",
      "static let leftHandCenter",
      "static let rightHandCenter",
      "static let leftThighCenter",
      "static let rightThighCenter",
      "static let leftShinCenter",
      "static let rightShinCenter",
      "static let leftFootCenter",
      "static let rightFootCenter",
      "static let headRadius",
      "static let neckRadius",
      "static let chestWidth",
      "static let chestHeight",
      "static let chestDepth",
      "static let hipsWidth",
      "static let upperArmRadius",
      "static let lowerArmRadius",
      "static let handRadius",
      "static let thighRadius",
      "static let shinRadius",
      "static let footWidth",
      "static let footHeight",
      "static let footLength",
      "static let footCenterY: CGFloat = groundY + footHeight / 2",
      "SCNVector3(-0.18, Float(footCenterY)",
      "SCNVector3(0.18, Float(footCenterY)",
      "SCNSphere(",
      "SCNCapsule(",
      "SCNCylinder(",
      "SCNBox(",
      "lightingModel = .physicallyBased",
    ]) {
      expect.soft(geometrySource).toContain(declaration);
    }

    expect(geometrySource).toMatch(/segmentCount\s*=\s*(?:2[4-9]|[3-9]\d)/);
    expect(geometrySource).toContain("static let shortSleeveUpperArmCenterY: CGFloat");
    expect(geometrySource).toContain("static let shortsThighCenterY: CGFloat");
    expect(geometrySource).not.toContain("shortSleeveUpperArmCenterY: Float");
    expect(geometrySource).not.toContain("shortsThighCenterY: Float");
    for (const forbidden2D of ["SCNPlane", "UIImage", "Image(", ".png"]) {
      expect.soft(geometrySource).not.toContain(forbidden2D);
    }
  });

  it("returns a named body hierarchy and omits skin geometry by wardrobe coverage", () => {
    expect(bodyFactorySource, `${bodyFactoryPath} should exist`).not.toBe("");
    const factorySource = swiftStructSource(bodyFactorySource, "Character3DBodyFactory");

    expect(factorySource).toContain("static func makeBody(selection: CharacterAppearanceSelection) -> SCNNode");
    expect(factorySource).toContain('root.name = "body"');
    for (const permanentNode of ["head", "face", "neck", "leftHand", "rightHand"]) {
      expect.soft(factorySource).toContain(`named: "${permanentNode}"`);
    }

    for (const coveredNode of [
      "chest",
      "hips",
      "leftUpperArm",
      "rightUpperArm",
      "leftLowerArm",
      "rightLowerArm",
      "leftThigh",
      "rightThigh",
      "leftShin",
      "rightShin",
      "leftFoot",
      "rightFoot",
    ]) {
      expect.soft(factorySource).toContain(`named: "${coveredNode}"`);
    }

    const armCoverage = factorySource.slice(
      factorySource.indexOf("switch topStyle.armCoverage"),
      factorySource.indexOf("switch pantsStyle.legCoverage"),
    );
    expect(armCoverage).toMatch(/case \.full:\s*break/);
    expect(armCoverage).toMatch(/case \.forearmVisible:[\s\S]*leftLowerArm[\s\S]*rightLowerArm/);
    expect(armCoverage).toMatch(/case \.shortSleeve:[\s\S]*leftUpperArm[\s\S]*rightUpperArm[\s\S]*leftLowerArm[\s\S]*rightLowerArm/);

    const legCoverage = factorySource.slice(
      factorySource.indexOf("switch pantsStyle.legCoverage"),
      factorySource.indexOf("switch shoeStyle.footCoverage"),
    );
    expect(legCoverage).toMatch(/case \.shorts:[\s\S]*leftThigh[\s\S]*rightThigh/);
    expect(legCoverage).toMatch(/case \.cropped:\s*break/);

    const footCoverage = factorySource.slice(factorySource.indexOf("switch shoeStyle.footCoverage"));
    expect(footCoverage).toMatch(/case \.low:[\s\S]*attachShinsAboveLowShoes/);
    expect(footCoverage).toMatch(/case \.boot:[\s\S]*attachShinsExposedAboveBoot/);
    expect(factorySource).not.toContain("attachFoot(");
    expect(factorySource).toContain("selectedID: selection.top");
    expect(factorySource).toContain("styles: Character3DStyleCatalog.topStyles");
    expect(factorySource).toContain("selectedID: selection.pants");
    expect(factorySource).toContain("styles: Character3DStyleCatalog.pantsStyles");
    expect(factorySource).toContain("selectedID: selection.shoes");
    expect(factorySource).toContain("styles: Character3DStyleCatalog.shoeStyles");
    expect(factorySource).toContain("assertionFailure(");
    expect(factorySource).toContain("Unknown 3D style ID");
    expect(factorySource).toContain("styles.values.first");
    expect(factorySource).toContain("preconditionFailure(");
    expect(factorySource).not.toMatch(/Styles\["[^"]+"\]!/);
  });

  it("builds fitted volumetric outfit meshes from shared body metrics", () => {
    expect(outfitFactorySource, `${outfitFactoryPath} should exist`).not.toBe("");
    const factory = swiftStructSource(outfitFactorySource, "Character3DOutfitFactory");

    expect(factory).toContain("static func makeOutfit(selection: CharacterAppearanceSelection) -> SCNNode");
    expect(factory).toContain('root.name = "outfit"');
    for (const stableNode of [
      "hair", "top", "torsoShell", "collar", "leftSleeve", "rightSleeve",
      "pants", "waistShell", "leftLeg", "rightLeg", "shoes", "leftShoe",
      "rightShoe", "upper", "toe", "sole", "accessory", "back",
    ]) {
      expect.soft(factory).toContain(`"${stableNode}"`);
    }
    for (const sharedMetric of [
      "headCenter", "chestCenter", "hipsCenter", "leftShoulderCenter",
      "rightShoulderCenter", "leftFootCenter", "rightFootCenter", "groundY",
    ]) {
      expect.soft(factory).toContain(`Character3DBodyMetrics.${sharedMetric}`);
    }
    expect(factory).toContain("SCNTorus");
    for (const forbidden2D of ["SCNPlane", "UIImage", "Image(", ".png"]) {
      expect.soft(factory).not.toContain(forbidden2D);
    }
    expect(factory).toContain("Unknown 3D style ID");
    expect(factory).toContain("accessoryFrontOffset");
    expect(factory).toContain("layerSeparation");
    for (const sharedFactory of ["roundedBox", "capsule", "cylinder", "sphere", "material"]) {
      expect.soft(factory).toContain(`Character3DGeometry.${sharedFactory}`);
    }
    expect(factory).not.toContain("private static func material(");
    expect(factory).not.toMatch(/position\s*=\s*SCNVector3\([^\n]+,\s*0\.(?:19|23|25)\)/);
    expect(factory).toContain("assertionFailure(");
    expect(factory).toContain("styles.values.first");
    expect(factory).not.toMatch(/Styles\["[^"]+"\]!/);
  });

  it("maps supported Node architectures to Catalyst Swift targets", () => {
    expect(catalystSwiftArchitecture("arm64")).toBe("arm64");
    expect(catalystSwiftArchitecture("x64")).toBe("x86_64");
    expect(() => catalystSwiftArchitecture("ia32")).toThrow(
      "Unsupported Catalyst test architecture: ia32",
    );
  });

  it("owns one stable SceneKit scene and replaces only the character subtree", () => {
    expect(sceneControllerSource, `${sceneControllerPath} should exist`).not.toBe("");
    const controller = swiftStructSource(
      sceneControllerSource.replace("final class Character3DSceneController", "struct Character3DSceneController"),
      "Character3DSceneController",
    );

    for (const contract of [
      "let scene = SCNScene()",
      "let characterRoot",
      "private(set) var currentSelection: CharacterAppearanceSelection?",
      'characterRoot.name = "characterRoot"',
      'cameraNode.name = "camera"',
      'name: "keyLight"',
      'name: "fillLight"',
      'name: "rimLight"',
      'platformNode.name = "platform"',
      "usesOrthographicProjection = true",
      "SCNCylinder(",
      "Character3DBodyFactory.makeBody(selection: selection)",
      "Character3DOutfitFactory.makeOutfit(selection: selection)",
      "guard currentSelection != selection else { return }",
      "SCNTransaction.disableActions = true",
      "static let platformHeight",
      "init()",
      "func update(selection: CharacterAppearanceSelection)",
    ]) {
      expect.soft(controller).toContain(contract);
    }
    expect(controller).not.toContain("SCNPlane");
    expect(controller).not.toContain("scene.rootNode.childNodes.forEach");
    expect(controller).not.toContain("init(selection:");
  });

  it("bridges the controller through one transparent noninteractive SCNView", () => {
    expect(character3DPreviewSource, `${character3DPreviewPath} should exist`).not.toBe("");
    const preview = swiftStructSource(character3DPreviewSource, "Character3DPreview");

    for (const contract of [
      "UIViewRepresentable",
      "let selection: CharacterAppearanceSelection",
      "final class Coordinator",
      "let controller: Character3DSceneController",
      "controller = Character3DSceneController()",
      "func makeCoordinator() -> Coordinator",
      "func makeUIView(context: Context) -> SCNView",
      "view.scene = context.coordinator.controller.scene",
      "view.pointOfView = context.coordinator.controller.cameraNode",
      "view.backgroundColor = .clear",
      "view.isOpaque = false",
      "view.antialiasingMode = .multisampling4X",
      "view.allowsCameraControl = false",
      "context.coordinator.controller.update(selection: selection)",
      "func updateUIView(_ view: SCNView, context: Context)",
      "context.coordinator.controller.update(selection: selection)",
    ]) {
      expect.soft(preview).toContain(contract);
    }
    expect(preview).not.toContain("SCNScene()");
  });

  it("builds the real SceneKit hierarchy and coverage combinations at runtime", () => {
    const temporaryDirectory = mkdtempSync(join(tmpdir(), "character-3d-body-runtime-"));
    const harnessPath = join(temporaryDirectory, "main.swift");
    const executablePath = join(temporaryDirectory, "character-3d-body-runtime");
    const repositoryRoot = process.cwd();
    const catalystArchitecture = catalystSwiftArchitecture(process.arch);

    const run = (command: string, args: string[], environment = process.env) => {
      const result = spawnSync(command, args, {
        cwd: repositoryRoot,
        encoding: "utf8",
        env: environment,
      });
      if (result.status !== 0) {
        throw new Error(
          [
            `${command} ${args.join(" ")} failed with status ${result.status}`,
            result.stdout,
            result.stderr,
          ]
            .filter(Boolean)
            .join("\n"),
        );
      }
      return result.stdout.trim();
    };

    try {
      writeFileSync(
        harnessPath,
        `import Foundation
import SceneKit

struct CharacterAppearanceSelection {
    var hair = "0205"
    var top: String
    var pants: String
    var shoes: String
    var accessory = "24_c"
    var back = "25_a"
}

enum RuntimeBodyTestFailure: Error, CustomStringConvertible {
    case assertion(String)

    var description: String {
        switch self {
        case let .assertion(message): return message
        }
    }
}

func require(_ condition: Bool, _ message: String) throws {
    guard condition else { throw RuntimeBodyTestFailure.assertion(message) }
}

func near(_ lhs: CGFloat, _ rhs: CGFloat, tolerance: CGFloat = 0.001) -> Bool {
    abs(lhs - rhs) <= tolerance
}

func anchor(_ root: SCNNode, _ name: String) throws -> SCNNode {
    guard let node = root.childNodes.first(where: { $0.name == name }) else {
        throw RuntimeBodyTestFailure.assertion("missing direct body anchor: \\(name)")
    }
    return node
}

func hasSkin(_ root: SCNNode, _ name: String) throws -> Bool {
    try anchor(root, name).childNodes.contains(where: { $0.geometry != nil })
}

func skinWorldBounds(_ root: SCNNode, _ name: String) throws -> (CGFloat, CGFloat) {
    let bodyAnchor = try anchor(root, name)
    guard let skin = bodyAnchor.childNodes.first(where: { $0.geometry != nil }) else {
        throw RuntimeBodyTestFailure.assertion("missing skin geometry for \\(name)")
    }
    let bounds = skin.boundingBox
    return (
        CGFloat(bodyAnchor.position.y + skin.position.y + bounds.min.y),
        CGFloat(bodyAnchor.position.y + skin.position.y + bounds.max.y)
    )
}

func selection(top: String, pants: String, shoes: String) -> CharacterAppearanceSelection {
    CharacterAppearanceSelection(top: top, pants: pants, shoes: shoes)
}

func verifyPermanentHierarchy(_ root: SCNNode) throws {
    try require(root.name == "body", "body factory must name its root body")
    let requiredAnchors = [
        "head", "face", "neck", "chest", "hips",
        "leftUpperArm", "rightUpperArm", "leftLowerArm", "rightLowerArm",
        "leftHand", "rightHand", "leftThigh", "rightThigh",
        "leftShin", "rightShin", "leftFoot", "rightFoot",
    ]
    for name in requiredAnchors { _ = try anchor(root, name) }
    for name in ["head", "face", "neck", "leftHand", "rightHand"] {
        try require(try hasSkin(root, name), "permanent skin geometry missing: \\(name)")
    }
}

func verifyFaceVolumes() throws {
    let body = Character3DBodyFactory.makeBody(
        selection: selection(top: "01_gree", pants: "05_", shoes: "08_br")
    )
    let face = try anchor(body, "face")
    let head = try anchor(body, "head")
    let neck = try anchor(body, "neck")
    let requiredFeatures = [
        "leftEye", "rightEye", "leftPupil", "rightPupil",
        "leftBrow", "rightBrow", "nose", "mouth", "leftEar", "rightEar",
    ]
    for name in requiredFeatures {
        guard let feature = face.childNode(withName: name, recursively: true) else {
            throw RuntimeBodyTestFailure.assertion("missing volumetric face feature: \\(name)")
        }
        try require(feature.geometry != nil, "face feature has no volume geometry: \\(name)")
    }

    for (leftName, rightName) in [
        ("leftEye", "rightEye"), ("leftPupil", "rightPupil"),
        ("leftBrow", "rightBrow"), ("leftEar", "rightEar"),
    ] {
        let left = try descendant(face, leftName).convertPosition(SCNVector3Zero, to: face)
        let right = try descendant(face, rightName).convertPosition(SCNVector3Zero, to: face)
        try require(near(CGFloat(left.x), -CGFloat(right.x)), "face pair is not horizontally symmetric: \\(leftName)")
        try require(near(CGFloat(left.y), CGFloat(right.y)), "face pair is not vertically aligned: \\(leftName)")
        try require(near(CGFloat(left.z), CGFloat(right.z)), "face pair has inconsistent depth: \\(leftName)")
    }

    let eye = try descendant(face, "leftEye")
    let pupil = try descendant(face, "leftPupil")
    let nose = try descendant(face, "nose")
    let mouth = try descendant(face, "mouth")
    for (name, feature) in [("eye", eye), ("pupil", pupil), ("nose", nose), ("mouth", mouth)] {
        try require(feature.position.z > 0, "\\(name) is not placed on the forward face surface")
    }
    try require(pupil.position.z > eye.position.z, "pupil is buried behind the eye volume")
    try require(nose.position.y < eye.position.y && mouth.position.y < nose.position.y, "eye/nose/mouth corridor is vertically disordered")

    guard let faceColor = face.childNodes.first(where: { $0.geometry != nil })?.geometry?.firstMaterial?.diffuse.contents as? UIColor,
          let pupilColor = pupil.geometry?.firstMaterial?.diffuse.contents as? UIColor else {
        throw RuntimeBodyTestFailure.assertion("face and pupil materials must expose colors")
    }
    var fr: CGFloat = 0, fg: CGFloat = 0, fb: CGFloat = 0, fa: CGFloat = 0
    var pr: CGFloat = 0, pg: CGFloat = 0, pb: CGFloat = 0, pa: CGFloat = 0
    try require(faceColor.getRed(&fr, green: &fg, blue: &fb, alpha: &fa), "face color is not RGB")
    try require(pupilColor.getRed(&pr, green: &pg, blue: &pb, alpha: &pa), "pupil color is not RGB")
    let contrast = abs(fr - pr) + abs(fg - pg) + abs(fb - pb)
    try require(contrast > 0.65, "facial features do not contrast with warm skin")
    try require(fr < 0.90 && fg < 0.78 && fb < 0.70, "skin material is too close to overexposed white")

    let faceBounds = worldBounds(face, relativeTo: body)
    let headBounds = worldBounds(head, relativeTo: body)
    let neckBounds = worldBounds(neck, relativeTo: body)
    try require(faceBounds.min.y < headBounds.max.y && faceBounds.max.y > headBounds.min.y, "face volume is disconnected from head")
    try require(headBounds.min.y <= neckBounds.max.y + 0.001, "head and neck volumes are disconnected")
}

func verifyCoverage() throws {
    let full = Character3DBodyFactory.makeBody(
        selection: selection(top: "01_gree", pants: "05_", shoes: "08_br")
    )
    try verifyPermanentHierarchy(full)
    for name in ["leftUpperArm", "rightUpperArm", "leftLowerArm", "rightLowerArm"] {
        try require(try !hasSkin(full, name), "full sleeve leaked skin at \\(name)")
    }

    let forearm = Character3DBodyFactory.makeBody(
        selection: selection(top: "02_bro", pants: "05_", shoes: "08_br")
    )
    for name in ["leftUpperArm", "rightUpperArm"] {
        try require(try !hasSkin(forearm, name), "forearm-visible top leaked upper-arm skin")
    }
    for name in ["leftLowerArm", "rightLowerArm"] {
        try require(try hasSkin(forearm, name), "forearm-visible top hid lower-arm skin")
    }

    let shortSleeve = Character3DBodyFactory.makeBody(
        selection: selection(top: "11_or", pants: "05_", shoes: "08_br")
    )
    for name in ["leftUpperArm", "rightUpperArm", "leftLowerArm", "rightLowerArm"] {
        try require(try hasSkin(shortSleeve, name), "short sleeve hid exposed skin at \\(name)")
    }
    let upperArmBounds = try skinWorldBounds(shortSleeve, "leftUpperArm")
    let lowerArmBounds = try skinWorldBounds(shortSleeve, "leftLowerArm")
    try require(upperArmBounds.0 <= lowerArmBounds.1, "short-sleeve arm geometry is disconnected")

    let lowShorts = Character3DBodyFactory.makeBody(
        selection: selection(top: "01_gree", pants: "04_bei", shoes: "13_b")
    )
    for name in ["leftThigh", "rightThigh", "leftShin", "rightShin"] {
        try require(try hasSkin(lowShorts, name), "low-shoe shorts hid exposed skin at \\(name)")
    }
    for name in ["leftFoot", "rightFoot"] {
        try require(try !hasSkin(lowShorts, name), "low shoe leaked foot skin at \\(name)")
    }
    let lowShinBounds = try skinWorldBounds(lowShorts, "leftShin")
    let shortsThighBounds = try skinWorldBounds(lowShorts, "leftThigh")
    try require(lowShinBounds.0 > Character3DBodyMetrics.footTopY, "low shoe shin does not enter the fitted shoe opening")
    try require(near(lowShinBounds.1, Character3DBodyMetrics.shinTopY), "low shoe shin ends at wrong height")
    try require(shortsThighBounds.0 <= lowShinBounds.1, "shorts thigh and shin geometry is disconnected")

    let lowCropped = Character3DBodyFactory.makeBody(
        selection: selection(top: "01_gree", pants: "05_", shoes: "13_b")
    )
    try require(try !hasSkin(lowCropped, "leftThigh"), "cropped pants leaked thigh skin")
    try require(try hasSkin(lowCropped, "leftShin"), "low shoe and cropped pants must leave an ankle gap")
    let ankleBounds = try skinWorldBounds(lowCropped, "leftShin")
    try require(ankleBounds.0 > Character3DBodyMetrics.footTopY, "ankle begins below the fitted shoe opening")
    try require(near(ankleBounds.1, Character3DBodyMetrics.croppedPantsHemY + 0.025), "ankle does not overlap the pants hem by 0.025")

    let bootShorts = Character3DBodyFactory.makeBody(
        selection: selection(top: "01_gree", pants: "04_bei", shoes: "08_br")
    )
    try require(try hasSkin(bootShorts, "leftShin"), "shorts and boots must expose shin above the shaft")
    let bootShinBounds = try skinWorldBounds(bootShorts, "leftShin")
    guard let bootStyle = Character3DStyleCatalog.shoeStyles["08_br"] else {
        throw RuntimeBodyTestFailure.assertion("missing runtime boot fixture: 08_br")
    }
    try require(near(bootShinBounds.0, bootStyle.shaftHeight - 0.025), "boot shaft does not overlap the lower shin by 0.025")
    try require(near(bootShinBounds.1, Character3DBodyMetrics.shinTopY), "boot hid shin above its shaft")

    let bootCropped = Character3DBodyFactory.makeBody(
        selection: selection(top: "01_gree", pants: "05_", shoes: "08_br")
    )
    for name in ["leftThigh", "rightThigh", "leftShin", "rightShin", "leftFoot", "rightFoot"] {
        try require(try !hasSkin(bootCropped, name), "boot/cropped coverage leaked skin at \\(name)")
    }

    let unknown = Character3DBodyFactory.makeBody(
        selection: selection(top: "unknown", pants: "unknown", shoes: "unknown")
    )
    try verifyPermanentHierarchy(unknown)
    for name in ["leftUpperArm", "rightUpperArm", "leftLowerArm", "rightLowerArm", "leftThigh", "rightThigh", "leftShin", "rightShin", "leftFoot", "rightFoot"] {
        try require(try !hasSkin(unknown, name), "unknown ID fallback is not deterministic at \\(name)")
    }
}

func verifyMetrics() throws {
    try require(
        near(Character3DBodyMetrics.footCenterY - Character3DBodyMetrics.footHeight / 2, Character3DBodyMetrics.groundY),
        "feet do not rest on groundY"
    )
    let verticalCenters = [
        CGFloat(Character3DBodyMetrics.headCenter.y),
        CGFloat(Character3DBodyMetrics.neckCenter.y),
        CGFloat(Character3DBodyMetrics.chestCenter.y),
        CGFloat(Character3DBodyMetrics.hipsCenter.y),
        CGFloat(Character3DBodyMetrics.leftThighCenter.y),
        CGFloat(Character3DBodyMetrics.leftShinCenter.y),
        CGFloat(Character3DBodyMetrics.leftFootCenter.y),
    ]
    for pair in zip(verticalCenters, verticalCenters.dropFirst()) {
        try require(pair.0 > pair.1, "anatomical centers are not ordered head-to-foot")
    }
    let symmetricPairs = [
        (Character3DBodyMetrics.leftUpperArmCenter, Character3DBodyMetrics.rightUpperArmCenter),
        (Character3DBodyMetrics.leftLowerArmCenter, Character3DBodyMetrics.rightLowerArmCenter),
        (Character3DBodyMetrics.leftHandCenter, Character3DBodyMetrics.rightHandCenter),
        (Character3DBodyMetrics.leftThighCenter, Character3DBodyMetrics.rightThighCenter),
        (Character3DBodyMetrics.leftShinCenter, Character3DBodyMetrics.rightShinCenter),
        (Character3DBodyMetrics.leftFootCenter, Character3DBodyMetrics.rightFootCenter),
    ]
    for (left, right) in symmetricPairs {
        try require(near(CGFloat(left.x), -CGFloat(right.x)), "left/right x anchors are asymmetric")
        try require(near(CGFloat(left.y), CGFloat(right.y)), "left/right y anchors are asymmetric")
        try require(near(CGFloat(left.z), CGFloat(right.z)), "left/right z anchors are asymmetric")
    }

    let headBottom = CGFloat(Character3DBodyMetrics.headCenter.y) - Character3DBodyMetrics.headRadius
    let neckTop = CGFloat(Character3DBodyMetrics.neckCenter.y) + Character3DBodyMetrics.neckHeight / 2
    let neckBottom = CGFloat(Character3DBodyMetrics.neckCenter.y) - Character3DBodyMetrics.neckHeight / 2
    let chestTop = CGFloat(Character3DBodyMetrics.chestCenter.y) + Character3DBodyMetrics.chestHeight / 2
    let chestBottom = CGFloat(Character3DBodyMetrics.chestCenter.y) - Character3DBodyMetrics.chestHeight / 2
    let hipsTop = CGFloat(Character3DBodyMetrics.hipsCenter.y) + Character3DBodyMetrics.hipsHeight / 2
    let hipsBottom = CGFloat(Character3DBodyMetrics.hipsCenter.y) - Character3DBodyMetrics.hipsHeight / 2
    let thighTop = CGFloat(Character3DBodyMetrics.leftThighCenter.y) + Character3DBodyMetrics.thighHeight / 2
    let thighBottom = CGFloat(Character3DBodyMetrics.leftThighCenter.y) - Character3DBodyMetrics.thighHeight / 2
    let shinTop = CGFloat(Character3DBodyMetrics.leftShinCenter.y) + Character3DBodyMetrics.shinHeight / 2
    try require(neckTop >= headBottom, "head and neck metrics are disconnected")
    try require(chestTop >= neckBottom, "neck and chest metrics are disconnected")
    try require(hipsTop >= chestBottom, "chest and hips metrics are disconnected")
    try require(thighTop >= hipsBottom, "hips and thighs metrics are disconnected")
    try require(shinTop >= thighBottom, "thighs and shins metrics are disconnected")
}

func descendant(_ root: SCNNode, _ name: String) throws -> SCNNode {
    if root.name == name { return root }
    if let found = root.childNode(withName: name, recursively: true) { return found }
    throw RuntimeBodyTestFailure.assertion("missing outfit node: \\(name)")
}

func geometryNodes(_ root: SCNNode) -> [SCNNode] {
    let own = root.geometry == nil ? [] : [root]
    return own + root.childNodes.flatMap(geometryNodes)
}

func geometrySignature(_ root: SCNNode) -> String {
    geometryNodes(root).map { node in
        let descriptor: String
        switch node.geometry {
        case let geometry as SCNBox:
            descriptor = "box:\\(geometry.width):\\(geometry.height):\\(geometry.length):\\(geometry.chamferRadius)"
        case let geometry as SCNCapsule:
            descriptor = "capsule:\\(geometry.capRadius):\\(geometry.height)"
        case let geometry as SCNCylinder:
            descriptor = "cylinder:\\(geometry.radius):\\(geometry.height)"
        case let geometry as SCNTorus:
            descriptor = "torus:\\(geometry.ringRadius):\\(geometry.pipeRadius)"
        case let geometry as SCNSphere:
            descriptor = "sphere:\\(geometry.radius)"
        default:
            descriptor = "unsupported"
        }
        let nodeName = node.name ?? "unnamed"
        return "\\(nodeName):\\(descriptor):\\(node.position.x):\\(node.position.y):\\(node.position.z):\\(node.scale.x):\\(node.scale.y):\\(node.scale.z):\\(node.childNodes.count)"
    }.sorted().joined(separator: "|")
}

func worldBounds(_ node: SCNNode, relativeTo root: SCNNode) -> (min: SCNVector3, max: SCNVector3) {
    let bounds = node.boundingBox
    let corners = [
        SCNVector3(bounds.min.x, bounds.min.y, bounds.min.z), SCNVector3(bounds.min.x, bounds.min.y, bounds.max.z),
        SCNVector3(bounds.min.x, bounds.max.y, bounds.min.z), SCNVector3(bounds.min.x, bounds.max.y, bounds.max.z),
        SCNVector3(bounds.max.x, bounds.min.y, bounds.min.z), SCNVector3(bounds.max.x, bounds.min.y, bounds.max.z),
        SCNVector3(bounds.max.x, bounds.max.y, bounds.min.z), SCNVector3(bounds.max.x, bounds.max.y, bounds.max.z),
    ].map { node.convertPosition($0, to: root) }
    var worldMin = corners[0]
    var worldMax = corners[0]
    for corner in corners.dropFirst() {
        worldMin = SCNVector3(Swift.min(worldMin.x, corner.x), Swift.min(worldMin.y, corner.y), Swift.min(worldMin.z, corner.z))
        worldMax = SCNVector3(Swift.max(worldMax.x, corner.x), Swift.max(worldMax.y, corner.y), Swift.max(worldMax.z, corner.z))
    }
    return (worldMin, worldMax)
}

func verifyOutfit(_ selection: CharacterAppearanceSelection) throws -> SCNNode {
    let outfit = Character3DOutfitFactory.makeOutfit(selection: selection)
    try require(outfit.name == "outfit", "outfit factory must name its root")
    for name in ["hair", "top", "pants", "shoes", "accessory", "back"] {
        _ = try descendant(outfit, name)
    }
    let torso = try descendant(outfit, "torsoShell")
    try require(torso.geometry is SCNBox, "torso is not a rounded volume shell")
    if selection.top != "11_or" {
        try require(CGFloat(torso.boundingBox.max.z - torso.boundingBox.min.z) > Character3DBodyMetrics.chestDepth, "torso is a front-mounted plate")
        try require(near(CGFloat(torso.position.z), CGFloat(Character3DBodyMetrics.chestCenter.z)), "torso shell is not centered on the body")
    }
    for name in ["collarTransition", "collar", "leftSleeve", "rightSleeve", "waistShell", "leftLeg", "rightLeg"] {
        try require(!geometryNodes(try descendant(outfit, name)).isEmpty, "missing volume geometry at \\(name)")
    }
    let transition = try descendant(outfit, "collarTransition")
    let collar = try descendant(outfit, "collar")
    try require(transition.geometry != nil && collar.geometry != nil, "collar hierarchy must expose two independent volume nodes")
    let transitionWorld = transition.convertPosition(SCNVector3Zero, to: outfit)
    let collarWorld = collar.convertPosition(SCNVector3Zero, to: outfit)
    try require(near(CGFloat(transitionWorld.y), CGFloat(Character3DBodyMetrics.neckCenter.y) - 0.12, tolerance: 0.08), "collar transition is not neck anchored")
    try require(near(CGFloat(collarWorld.y), CGFloat(Character3DBodyMetrics.neckCenter.y) - 0.09, tolerance: 0.08), "collar is not neck anchored")
    return outfit
}

func verifyOutfitGeometry() throws {
    let fullSelection = selection(top: "01_gree", pants: "05_", shoes: "08_br")
    let full = try verifyOutfit(fullSelection)
    for sleeveName in ["leftSleeve", "rightSleeve"] {
        let sleeve = try descendant(full, sleeveName)
        try require(sleeve.childNode(withName: "upperArmShell", recursively: true) != nil, "full sleeve lacks upper arm shell")
        try require(sleeve.childNode(withName: "lowerArmShell", recursively: true) != nil, "full sleeve lacks lower arm shell")
    }

    let forearm = try verifyOutfit(selection(top: "02_bro", pants: "05_", shoes: "08_br"))
    try require(try descendant(forearm, "leftSleeve").childNode(withName: "lowerArmShell", recursively: true) == nil, "forearm-visible top covers forearm")

    let shortSleeve = try verifyOutfit(selection(top: "11_or", pants: "04_bei", shoes: "13_b"))
    for sleeveName in ["leftSleeve", "rightSleeve"] {
        let sleeve = try descendant(shortSleeve, sleeveName)
        try require(sleeve.childNode(withName: "shoulderShell", recursively: true) != nil, "short sleeve leaves shoulder bare")
        try require(sleeve.childNode(withName: "upperArmShell", recursively: true) != nil, "short sleeve misses upper arm top")
    }
    try require(try descendant(shortSleeve, "top").childNode(withName: "ivoryUnderlayer", recursively: true) != nil, "orange vest lacks ivory underlayer")
    let ivoryBounds = worldBounds(try descendant(shortSleeve, "ivoryUnderlayer"), relativeTo: shortSleeve)
    let leftVestBounds = worldBounds(try descendant(shortSleeve, "leftVestPanel"), relativeTo: shortSleeve)
    let rightVestBounds = worldBounds(try descendant(shortSleeve, "rightVestPanel"), relativeTo: shortSleeve)
    try require(leftVestBounds.max.x < 0 && rightVestBounds.min.x > 0, "orange vest panels do not leave a center opening")
    try require(ivoryBounds.min.x < 0 && ivoryBounds.max.x > 0, "ivory underlayer does not fill the vest opening")
    let panelFront = Swift.min(leftVestBounds.max.z, rightVestBounds.max.z)
    let ivoryFront = ivoryBounds.max.z
    try require(panelFront > ivoryFront + 0.004, "orange vest panels are coplanar with the ivory underlayer")
    try require(panelFront - ivoryFront < 0.05, "orange vest panels float too far in front of the ivory underlayer")

    let connectedSelection = selection(top: "11_or", pants: "06_pl", shoes: "15_b")
    let connectedBody = Character3DBodyFactory.makeBody(selection: connectedSelection)
    let connectedOutfit = Character3DOutfitFactory.makeOutfit(selection: connectedSelection)
    for jointName in [
        "leftElbowJoint", "rightElbowJoint", "leftWristJoint", "rightWristJoint",
        "leftHipJoint", "rightHipJoint", "leftKneeJoint", "rightKneeJoint",
        "leftAnkleJoint", "rightAnkleJoint",
    ] {
        try require((try descendant(connectedBody, jointName)).geometry != nil, "missing volumetric body bridge: \\(jointName)")
    }
    for garmentJointName in ["elbowShell", "cuffShell"] {
        try require((try descendant(full, garmentJointName)).geometry != nil, "full sleeve lacks fitted joint bridge: \\(garmentJointName)")
    }

    let visibleThigh = try descendant(connectedBody, "leftVisibleThigh")
    let visibleShin = try descendant(connectedBody, "leftVisibleShin")
    let pantLeg = try descendant(try descendant(connectedOutfit, "leftLeg"), "legShell")
    let shoe = try descendant(connectedOutfit, "leftShoe")
    let thighBounds = worldBounds(visibleThigh, relativeTo: connectedBody)
    let shinBounds = worldBounds(visibleShin, relativeTo: connectedBody)
    let pantBounds = worldBounds(pantLeg, relativeTo: connectedOutfit)
    let shoeBounds = worldBounds(shoe, relativeTo: connectedOutfit)
    let pantThighOverlap = CGFloat(thighBounds.max.y - pantBounds.min.y)
    let thighShinOverlap = CGFloat(shinBounds.max.y - thighBounds.min.y)
    let shinShoeOverlap = CGFloat(shoeBounds.max.y - shinBounds.min.y)
    for (overlap, seam) in [
        (pantThighOverlap, "pants-to-thigh"),
        (thighShinOverlap, "thigh-to-shin"),
        (shinShoeOverlap, "shin-to-shoe"),
    ] {
        try require(overlap >= 0.01 && overlap <= 0.04, "\\(seam) seam does not have a fitted 0.01...0.04 overlap")
    }

    let fittedCombinations = [
        ("01_gree", "04_bei"), ("02_bro", "05_"), ("03_b", "06_pl"),
        ("09_teal", "10_t"), ("11_or", "12_da"),
    ]
    for (topID, pantsID) in fittedCombinations {
        let fitted = try verifyOutfit(selection(top: topID, pants: pantsID, shoes: "13_b"))
        let garmentName = topID == "11_or" ? "ivoryUnderlayer" : "torsoShell"
        let garmentBounds = worldBounds(try descendant(fitted, garmentName), relativeTo: fitted)
        let waistBounds = worldBounds(try descendant(fitted, "waistShell"), relativeTo: fitted)
        let overlap = CGFloat(waistBounds.max.y - garmentBounds.min.y)
        try require(overlap >= 0.02, "top \\(topID) leaves a visible gap above pants \\(pantsID)")
        try require(overlap <= 0.10, "top \\(topID) overlaps pants \\(pantsID) excessively")
    }

    for outfit in [full, shortSleeve] {
        for side in ["left", "right"] {
            let shoe = try descendant(outfit, "\\(side)Shoe")
            let expected = side == "left" ? Character3DBodyMetrics.leftFootCenter : Character3DBodyMetrics.rightFootCenter
            try require(near(CGFloat(shoe.position.x), CGFloat(expected.x)) && near(CGFloat(shoe.position.y), CGFloat(expected.y)) && near(CGFloat(shoe.position.z), CGFloat(expected.z)), "shoe root is not at foot center")
            for part in ["upper", "toe", "sole"] {
                try require((try descendant(shoe, part)).geometry != nil, "shoe lacks \\(part) volume")
            }
            let shoeBounds = shoe.boundingBox
            try require(CGFloat(shoeBounds.max.x - shoeBounds.min.x) > Character3DBodyMetrics.footWidth, "shoe is narrower than hidden foot")
            try require(CGFloat(shoeBounds.max.y - shoeBounds.min.y) > Character3DBodyMetrics.footHeight, "shoe is shorter than hidden foot")
            try require(CGFloat(shoeBounds.max.z - shoeBounds.min.z) > Character3DBodyMetrics.footLength, "shoe is shallower than hidden foot")
            let sole = try descendant(shoe, "sole")
            let bottom = CGFloat(shoe.position.y + sole.position.y + sole.boundingBox.min.y)
            try require(near(bottom, Character3DBodyMetrics.groundY), "sole does not rest on groundY")
        }
    }
    let bootShaft = try descendant(full, "leftShoe").childNode(withName: "shaft", recursively: true)
    try require(bootShaft != nil, "boot lacks calf shaft")
    if let shaft = bootShaft, let bootStyle = Character3DStyleCatalog.shoeStyles["08_br"] {
        let shaftBottom = CGFloat((try descendant(full, "leftShoe")).position.y + shaft.position.y + shaft.boundingBox.min.y)
        let shaftTop = CGFloat((try descendant(full, "leftShoe")).position.y + shaft.position.y + shaft.boundingBox.max.y)
        try require(shaftBottom <= Character3DBodyMetrics.footTopY + 0.001 && shaftTop + 0.001 >= bootStyle.shaftHeight, "boot shaft does not enclose the lower calf")
    }
    let lowShaft = try descendant(shortSleeve, "leftShoe").childNode(withName: "shaft", recursively: true)
    try require(lowShaft == nil, "low shoe incorrectly has a boot shaft")
    let lowShoe = try descendant(shortSleeve, "leftShoe")
    try require(CGFloat(lowShoe.position.y + lowShoe.boundingBox.max.y) < Character3DBodyMetrics.croppedPantsHemY, "low shoe rises above the ankle")
    let leftShoe = try descendant(full, "leftShoe")
    let rightShoe = try descendant(full, "rightShoe")
    try require(CGFloat(leftShoe.position.x + leftShoe.boundingBox.max.x) < CGFloat(rightShoe.position.x + rightShoe.boundingBox.min.x), "left and right shoes overlap")

    guard let croppedLeg = try descendant(full, "leftLeg").childNode(withName: "legShell", recursively: true),
          let shortsLeg = try descendant(shortSleeve, "leftLeg").childNode(withName: "legShell", recursively: true),
          let shortsStyle = Character3DStyleCatalog.pantsStyles["04_bei"] else {
        throw RuntimeBodyTestFailure.assertion("missing pants runtime fixture")
    }
    try require(near(CGFloat(croppedLeg.position.y + croppedLeg.boundingBox.min.y), Character3DBodyMetrics.croppedPantsHemY), "cropped pants hem ignores BodyMetrics")
    let expectedShortsHem = CGFloat(Character3DBodyMetrics.hipsCenter.y) - shortsStyle.hemHeight - Character3DBodyMetrics.hipsHeight * 0.12
    try require(near(CGFloat(shortsLeg.position.y + shortsLeg.boundingBox.min.y), expectedShortsHem), "shorts hem ignores style and BodyMetrics")
    try require(CGFloat(shortsLeg.position.y + shortsLeg.boundingBox.max.y) >= CGFloat(Character3DBodyMetrics.hipsCenter.y) - Character3DBodyMetrics.hipsHeight / 2, "shorts leg is disconnected from hips")

    for hairID in Character3DStyleCatalog.hairStyles.keys {
        var hairSelection = fullSelection
        hairSelection.hair = hairID
        let hairOutfit = Character3DOutfitFactory.makeOutfit(selection: hairSelection)
        let hair = try descendant(hairOutfit, "hair")
        let eyeNoseBottom = CGFloat(Character3DBodyMetrics.faceCenter.y) - Character3DBodyMetrics.faceRadius * 0.48
        let eyeNoseTop = CGFloat(Character3DBodyMetrics.faceCenter.y) + Character3DBodyMetrics.faceRadius * 0.34
        for node in geometryNodes(hair) {
            let bounds = worldBounds(node, relativeTo: hairOutfit)
            let overlapsEyeNose = CGFloat(bounds.min.y) < eyeNoseTop && CGFloat(bounds.max.y) > eyeNoseBottom
            let entersFaceFront = CGFloat(bounds.max.z) >= CGFloat(Character3DBodyMetrics.faceCenter.z)
            try require(!(overlapsEyeNose && entersFaceFront), "hair \\(hairID) invades the world-space eye/nose corridor")
        }
    }

    var pendantSelection = fullSelection
    pendantSelection.accessory = "24_c"
    let pendantOutfit = Character3DOutfitFactory.makeOutfit(selection: pendantSelection)
    let chainWorld = try descendant(pendantOutfit, "pendantChain").convertPosition(SCNVector3Zero, to: pendantOutfit)
    let pendantWorld = try descendant(pendantOutfit, "pendant").convertPosition(SCNVector3Zero, to: pendantOutfit)
    try require(chainWorld.z > Character3DBodyMetrics.neckCenter.z && pendantWorld.z > Character3DBodyMetrics.chestCenter.z, "pendant is not derived in front of neck/chest anchors")
    var shellSelection = fullSelection
    shellSelection.accessory = "07_shell"
    let shellOutfit = Character3DOutfitFactory.makeOutfit(selection: shellSelection)
    let shellWorld = try descendant(shellOutfit, "shell-0").convertPosition(SCNVector3Zero, to: shellOutfit)
    try require(shellWorld.z > Character3DBodyMetrics.neckCenter.z, "shell necklace is not neck anchored")
    let packWorld = try descendant(full, "packShell").convertPosition(SCNVector3Zero, to: full)
    try require(packWorld.z < Character3DBodyMetrics.chestCenter.z, "back attachment is not behind chest anchor")
    let bodyChestFront = CGFloat(Character3DBodyMetrics.chestCenter.z) + Character3DBodyMetrics.chestDepth / 2
    for strapName in ["leftStrap", "rightStrap"] {
        let strapBounds = worldBounds(try descendant(full, strapName), relativeTo: full)
        try require(CGFloat(strapBounds.min.z) > bodyChestFront, "backpack strap is buried inside chest/outfit")
    }

    for accessoryID in ["22_go", "14_ro"] {
        var eyewearSelection = fullSelection
        eyewearSelection.accessory = accessoryID
        let eyewearOutfit = Character3DOutfitFactory.makeOutfit(selection: eyewearSelection)
        let lensBounds = worldBounds(try descendant(eyewearOutfit, "lens-0"), relativeTo: eyewearOutfit)
        let width = CGFloat(lensBounds.max.x - lensBounds.min.x)
        let height = CGFloat(lensBounds.max.y - lensBounds.min.y)
        let depth = CGFloat(lensBounds.max.z - lensBounds.min.z)
        try require(width > depth * 2 && height > depth * 2, "eyewear \\(accessoryID) torus is not facing forward in the XY plane")
    }

    let constructionFixtures: [(WritableKeyPath<CharacterAppearanceSelection, String>, String, [(String, String)])] = [
        (\\CharacterAppearanceSelection.top, "top", [("01_gree", "jacket"), ("02_bro", "vest"), ("03_b", "campShirt"), ("09_teal", "uniformJacket"), ("11_or", "hoodedVest")]),
        (\\CharacterAppearanceSelection.pants, "pants", [("04_bei", "utilityShorts"), ("05_", "cargoTrousers"), ("06_pl", "plaidShorts"), ("10_t", "toolTrousers"), ("12_da", "tailoredShorts")]),
        (\\CharacterAppearanceSelection.shoes, "shoes", [("08_br", "workBoot"), ("13_b", "deckShoe"), ("15_b", "buckleShoe"), ("17_br", "dressShoe"), ("18_m", "reinforcedBoot")]),
        (\\CharacterAppearanceSelection.back, "back", [("25_a", "adventurerPack"), ("19_a", "anchorPack"), ("20_b", "travelBag"), ("21_tel", "telescopePack"), ("23_r", "rollTopPack")]),
    ]
    for (keyPath, categoryName, fixtures) in constructionFixtures {
        for (id, constructionName) in fixtures {
            var candidate = fullSelection
            candidate[keyPath: keyPath] = id
            let category = try descendant(Character3DOutfitFactory.makeOutfit(selection: candidate), categoryName)
            let construction = try descendant(category, constructionName)
            try require(!geometryNodes(construction).isEmpty, "construction \\(constructionName) is only an empty marker")
        }
    }

    let shoeDetailFixtures = [
        ("08_br", "workBoot", "leftBootLace"),
        ("13_b", "deckShoe", "leftDeckSeam"),
        ("15_b", "buckleShoe", "leftBuckle"),
        ("17_br", "dressShoe", "leftDressVamp"),
        ("18_m", "reinforcedBoot", "leftToeGuard"),
    ]
    for (shoeID, constructionName, detailName) in shoeDetailFixtures {
        var candidate = fullSelection
        candidate.shoes = shoeID
        let shoeOutfit = Character3DOutfitFactory.makeOutfit(selection: candidate)
        let upperBounds = worldBounds(try descendant(try descendant(shoeOutfit, "leftShoe"), "upper"), relativeTo: shoeOutfit)
        let detailBounds = worldBounds(try descendant(try descendant(shoeOutfit, constructionName), detailName), relativeTo: shoeOutfit)
        let protrudesTop = detailBounds.max.y > upperBounds.max.y + 0.001
        let touchesTop = detailBounds.min.y <= upperBounds.max.y + 0.003 && detailBounds.max.y >= upperBounds.max.y
        let protrudesFront = detailBounds.max.z > upperBounds.max.z + 0.001
        let touchesFront = detailBounds.min.z <= upperBounds.max.z + 0.003 && detailBounds.max.z >= upperBounds.max.z
        try require((protrudesTop && touchesTop) || (protrudesFront && touchesFront), "shoe detail \\(detailName) is buried in upper or floating")
    }

    let body = Character3DBodyFactory.makeBody(selection: fullSelection)
    for name in ["chest", "hips", "leftUpperArm", "rightUpperArm", "leftLowerArm", "rightLowerArm", "leftThigh", "rightThigh", "leftFoot", "rightFoot"] {
        try require(try !hasSkin(body, name), "covered body anchor leaked skin at \\(name)")
    }

    let idsByCategory: [(WritableKeyPath<CharacterAppearanceSelection, String>, [String])] = [
        (\\CharacterAppearanceSelection.hair, Array(Character3DStyleCatalog.hairStyles.keys)),
        (\\CharacterAppearanceSelection.top, Array(Character3DStyleCatalog.topStyles.keys)),
        (\\CharacterAppearanceSelection.pants, Array(Character3DStyleCatalog.pantsStyles.keys)),
        (\\CharacterAppearanceSelection.shoes, Array(Character3DStyleCatalog.shoeStyles.keys)),
        (\\CharacterAppearanceSelection.accessory, Array(Character3DStyleCatalog.accessoryStyles.keys)),
        (\\CharacterAppearanceSelection.back, Array(Character3DStyleCatalog.backStyles.keys)),
    ]
    var visited = 0
    for (keyPath, ids) in idsByCategory {
        var signatures = Set<String>()
        for id in ids {
            var candidate = fullSelection
            candidate[keyPath: keyPath] = id
            let categoryName = keyPath == \\CharacterAppearanceSelection.hair ? "hair" : keyPath == \\CharacterAppearanceSelection.top ? "top" : keyPath == \\CharacterAppearanceSelection.pants ? "pants" : keyPath == \\CharacterAppearanceSelection.shoes ? "shoes" : keyPath == \\CharacterAppearanceSelection.accessory ? "accessory" : "back"
            signatures.insert(geometrySignature(try descendant(Character3DOutfitFactory.makeOutfit(selection: candidate), categoryName)))
            visited += 1
        }
        try require(signatures.count == ids.count, "styles in a category collapse to identical construction")
    }
    try require(visited == 31, "runtime did not traverse all 31 wardrobe styles")
    let unknown = CharacterAppearanceSelection(
        hair: "unknown", top: "unknown", pants: "unknown", shoes: "unknown",
        accessory: "unknown", back: "unknown"
    )
    _ = try verifyOutfit(unknown)
}

do {
    try verifyCoverage()
    try verifyFaceVolumes()
    try verifyMetrics()
    try verifyOutfitGeometry()
    print("Character3DBodyRuntimeHarness: PASS")
} catch {
    fputs("Character3DBodyRuntimeHarness: FAIL: \\(error)\\n", stderr)
    exit(1)
}
`,
        "utf8",
      );

      const sdkPath = run("xcrun", ["--sdk", "macosx", "--show-sdk-path"]);
      const catalystFrameworks = join(
        sdkPath,
        "System/iOSSupport/System/Library/Frameworks",
      );
      run("xcrun", [
        "--sdk",
        "macosx",
        "swiftc",
        "-O",
        "-target",
        `${catalystArchitecture}-apple-ios17.0-macabi`,
        "-sdk",
        sdkPath,
        "-F",
        catalystFrameworks,
        resolve(styleCatalogPath),
        resolve(geometryPath),
        resolve(bodyFactoryPath),
        resolve(outfitFactoryPath),
        harnessPath,
        "-o",
        executablePath,
      ]);
      const output = run(executablePath, [], {
        ...process.env,
        DYLD_FRAMEWORK_PATH: catalystFrameworks,
      });
      expect(output).toContain("Character3DBodyRuntimeHarness: PASS");
    } finally {
      rmSync(temporaryDirectory, { recursive: true, force: true });
    }
  }, 30_000);

  it("keeps static scene ownership stable across real controller updates", () => {
    const temporaryDirectory = mkdtempSync(join(tmpdir(), "character-3d-scene-runtime-"));
    const harnessPath = join(temporaryDirectory, "main.swift");
    const executablePath = join(temporaryDirectory, "character-3d-scene-runtime");
    const repositoryRoot = process.cwd();
    const catalystArchitecture = catalystSwiftArchitecture(process.arch);

    const run = (command: string, args: string[], environment = process.env) => {
      const result = spawnSync(command, args, {
        cwd: repositoryRoot,
        encoding: "utf8",
        env: environment,
      });
      if (result.status !== 0) {
        throw new Error(
          [
            `${command} ${args.join(" ")} failed with status ${result.status}`,
            result.stdout,
            result.stderr,
          ]
            .filter(Boolean)
            .join("\n"),
        );
      }
      return result.stdout.trim();
    };

    try {
      writeFileSync(
        harnessPath,
        `import Foundation
import SceneKit

struct CharacterAppearanceSelection: Equatable {
    var hair = "0205"
    var top = "01_gree"
    var pants = "05_"
    var shoes = "08_br"
    var accessory = "24_c"
    var back = "25_a"
}

enum RuntimeSceneTestFailure: Error, CustomStringConvertible {
    case assertion(String)
    var description: String {
        switch self { case let .assertion(message): return message }
    }
}

func require(_ condition: Bool, _ message: String) throws {
    guard condition else { throw RuntimeSceneTestFailure.assertion(message) }
}

func near(_ lhs: CGFloat, _ rhs: CGFloat, tolerance: CGFloat = 0.001) -> Bool {
    abs(lhs - rhs) <= tolerance
}

func descendant(_ root: SCNNode, _ name: String) throws -> SCNNode {
    if root.name == name { return root }
    if let found = root.childNode(withName: name, recursively: true) { return found }
    throw RuntimeSceneTestFailure.assertion("missing node: \\(name)")
}

func corners(min: SCNVector3, max: SCNVector3) -> [SCNVector3] {
    [
        SCNVector3(min.x, min.y, min.z), SCNVector3(min.x, min.y, max.z),
        SCNVector3(min.x, max.y, min.z), SCNVector3(min.x, max.y, max.z),
        SCNVector3(max.x, min.y, min.z), SCNVector3(max.x, min.y, max.z),
        SCNVector3(max.x, max.y, min.z), SCNVector3(max.x, max.y, max.z),
    ]
}

func worldBoundingCorners(_ node: SCNNode, in sceneRoot: SCNNode) -> [SCNVector3] {
    let localBounds = node.boundingBox
    let worldPoints = corners(min: localBounds.min, max: localBounds.max).map {
        node.convertPosition($0, to: sceneRoot)
    }
    let worldMin = worldPoints.reduce(worldPoints[0]) {
        SCNVector3(Swift.min($0.x, $1.x), Swift.min($0.y, $1.y), Swift.min($0.z, $1.z))
    }
    let worldMax = worldPoints.reduce(worldPoints[0]) {
        SCNVector3(Swift.max($0.x, $1.x), Swift.max($0.y, $1.y), Swift.max($0.z, $1.z))
    }
    return corners(min: worldMin, max: worldMax)
}

func verifyCameraFits(_ controller: Character3DSceneController, aspect: CGFloat) throws {
    let sceneRoot = controller.scene.rootNode
    let cameraNode = controller.cameraNode
    guard let camera = cameraNode.camera else {
        throw RuntimeSceneTestFailure.assertion("camera missing")
    }
    let worldCorners = worldBoundingCorners(controller.characterRoot, in: sceneRoot)
    let cameraCorners = worldCorners.map { cameraNode.convertPosition($0, from: sceneRoot) }
    let verticalHalf = Float(camera.orthographicScale)
    let horizontalHalf = verticalHalf * Float(aspect)
    let margin: Float = 0.05

    for corner in cameraCorners {
        try require(abs(corner.x) <= horizontalHalf - margin, "orthographic projection clips character width")
        try require(abs(corner.y) <= verticalHalf - margin, "orthographic projection clips character height")
        try require(corner.z < -Float(camera.zNear), "character is not in front of camera")
        try require(corner.z > -Float(camera.zFar), "character lies beyond camera far plane")
    }

    let forward = cameraNode.convertVector(SCNVector3(0, 0, -1), to: sceneRoot)
    try require(abs(forward.x) < 0.001 && forward.y < -0.02 && forward.z < -0.95, "camera does not look slightly downward from the model front")
    try require(Character3DBodyMetrics.faceCenter.z > Character3DBodyMetrics.headCenter.z, "model front does not face +Z")
    let characterMaxZ = worldCorners.map { $0.z }.max() ?? 0
    try require(cameraNode.worldPosition.z > characterMaxZ, "camera is not on the model's front +Z side")
    let cameraY = cameraCorners.map { $0.y }
    try require((cameraY.min() ?? 0) > -verticalHalf + margin, "camera center clips the lower character bound")
    try require((cameraY.max() ?? 0) < verticalHalf - margin, "camera center clips the upper character bound")
    let projectedHeight = (cameraY.max() ?? 0) - (cameraY.min() ?? 0)
    let viewportFill = projectedHeight / (verticalHalf * 2)
    try require(viewportFill >= 0.78 && viewportFill <= 0.92, "character does not fill 78...92 percent of viewport height")
    try require(camera.orthographicScale >= 2.4 && camera.orthographicScale <= 2.6, "camera scale does not match SceneKit half-height semantics")
}

func verifySceneUpdates() throws {
    let selectionA = CharacterAppearanceSelection()
    let controller = Character3DSceneController()
    let sceneRoot = controller.scene.rootNode
    let camera = try descendant(sceneRoot, "camera")
    let key = try descendant(sceneRoot, "keyLight")
    let fill = try descendant(sceneRoot, "fillLight")
    let rim = try descendant(sceneRoot, "rimLight")
    let platform = try descendant(sceneRoot, "platform")

    try require(camera === controller.cameraNode, "point-of-view camera identity is ambiguous")
    try require(camera.camera?.usesOrthographicProjection == true, "camera is not orthographic")
    try require(key.light != nil && fill.light != nil && rim.light != nil, "three-point lighting is incomplete")
    try require(platform.geometry is SCNCylinder || platform.geometry is SCNBox, "platform is not volumetric")
    try require(controller.characterRoot.name == "characterRoot", "character root name is unstable")
    try require(controller.currentSelection == nil, "scene initialization cached a dynamic selection")
    try require(controller.characterRoot.childNodes.isEmpty, "scene initialization created dynamic character nodes")
    try require(sceneRoot.childNodes.count == 6, "unexpected initial scene root hierarchy")

    let bridge = Character3DPreview(selection: selectionA)
    let bridgeCoordinator = bridge.makeCoordinator()
    try require(bridgeCoordinator.controller.currentSelection == nil, "bridge coordinator eagerly built a character")

    controller.update(selection: selectionA)
    try require(controller.currentSelection == selectionA, "first update did not cache selection A")
    try require(controller.characterRoot.childNodes.count == 2, "first update did not create body/outfit")
    let bodyA = try descendant(controller.characterRoot, "body")
    let outfitA = try descendant(controller.characterRoot, "outfit")
    _ = try descendant(outfitA, "cropped")
    _ = try descendant(outfitA, "jacket")
    let boundsA = controller.characterRoot.boundingBox
    try require(CGFloat(boundsA.min.y) >= Character3DBodyMetrics.groundY - 0.001, "character falls below ground")
    try require(CGFloat(boundsA.max.y) > CGFloat(Character3DBodyMetrics.headCenter.y) + Character3DBodyMetrics.headRadius, "hair top missing from character bounds")
    let platformTop = CGFloat(platform.position.y + platform.boundingBox.max.y)
    let sole = try descendant(outfitA, "sole")
    let soleBottom = CGFloat(worldBoundingCorners(sole, in: sceneRoot).map { $0.y }.min() ?? .infinity)
    try require(near(platformTop, Character3DBodyMetrics.groundY), "platform top is not exactly groundY")
    try require(near(soleBottom, platformTop), "shoe sole floats above the platform")
    try verifyCameraFits(controller, aspect: 540.0 / 850.0)

    controller.update(selection: selectionA)
    try require(bodyA === (try descendant(controller.characterRoot, "body")), "same selection rebuilt body A")
    try require(outfitA === (try descendant(controller.characterRoot, "outfit")), "same selection rebuilt outfit A")
    try require(controller.characterRoot.childNodes.count == 2, "same selection changed character child count")

    let selectionB = CharacterAppearanceSelection(
        hair: "6b8a", top: "02_bro", pants: "04_bei", shoes: "13_b",
        accessory: "22_go", back: "19_a"
    )
    controller.update(selection: selectionB)
    let bodyB = try descendant(controller.characterRoot, "body")
    let outfitB = try descendant(controller.characterRoot, "outfit")

    try require(bodyB !== bodyA && outfitB !== outfitA, "dynamic character nodes were reused")
    try require(controller.currentSelection == selectionB, "selection B was not cached")
    try require(bodyA.parent == nil && outfitA.parent == nil, "old character nodes remain attached")
    try require(camera === (try descendant(sceneRoot, "camera")), "camera was rebuilt")
    try require(key === (try descendant(sceneRoot, "keyLight")), "key light was rebuilt")
    try require(fill === (try descendant(sceneRoot, "fillLight")), "fill light was rebuilt")
    try require(rim === (try descendant(sceneRoot, "rimLight")), "rim light was rebuilt")
    try require(platform === (try descendant(sceneRoot, "platform")), "platform was rebuilt")
    try require(controller.characterRoot.childNodes.count == 2, "updated character root leaked children")
    try require(sceneRoot.childNodes.count == 6, "scene root grew after update")
    for changedNode in ["centerPart", "vest", "utilityShorts", "deckShoe", "goggles", "anchorPack"] {
        _ = try descendant(outfitB, changedNode)
    }
    try require(try descendant(bodyB, "leftLowerArm").childNodes.count > 0, "body was not rebuilt for exposed forearms")
    try verifyCameraFits(controller, aspect: 540.0 / 850.0)

    controller.update(selection: selectionB)
    try require(bodyB === (try descendant(controller.characterRoot, "body")), "same selection rebuilt body B")
    try require(outfitB === (try descendant(controller.characterRoot, "outfit")), "same selection rebuilt outfit B")
    try require(controller.characterRoot.childNodes.count == 2, "second selection no-op changed child count")

    let visualAcceptanceSelections = [
        CharacterAppearanceSelection(hair: "0205", top: "01_gree", pants: "04_bei", shoes: "08_br", accessory: "24_c", back: "25_a"),
        CharacterAppearanceSelection(hair: "6b8a", top: "02_bro", pants: "05_", shoes: "13_b", accessory: "22_go", back: "19_a"),
        CharacterAppearanceSelection(hair: "8fca", top: "03_b", pants: "06_pl", shoes: "15_b", accessory: "16_y", back: "20_b"),
        CharacterAppearanceSelection(hair: "6176", top: "09_teal", pants: "10_t", shoes: "17_br", accessory: "14_ro", back: "21_tel"),
        CharacterAppearanceSelection(hair: "c2c1", top: "11_or", pants: "12_da", shoes: "18_m", accessory: "07_shell", back: "23_r"),
    ]
    for fittedSelection in visualAcceptanceSelections {
        controller.update(selection: fittedSelection)
        try verifyCameraFits(controller, aspect: 540.0 / 850.0)
    }

    for _ in 0..<5 {
        controller.update(selection: selectionA)
        try require(controller.characterRoot.childNodes.count == 2, "repeated updates leaked character children")
        try require(sceneRoot.childNodes.count == 6, "repeated updates leaked scene children")
    }
}

do {
    try verifySceneUpdates()
    print("Character3DSceneRuntimeHarness: PASS")
} catch {
    fputs("Character3DSceneRuntimeHarness: FAIL: \\(error)\\n", stderr)
    exit(1)
}
`,
        "utf8",
      );

      const sdkPath = run("xcrun", ["--sdk", "macosx", "--show-sdk-path"]);
      const catalystFrameworks = join(
        sdkPath,
        "System/iOSSupport/System/Library/Frameworks",
      );
      run("xcrun", [
        "--sdk", "macosx", "swiftc", "-O", "-target",
        `${catalystArchitecture}-apple-ios17.0-macabi`, "-sdk", sdkPath,
        "-F", catalystFrameworks,
        resolve(styleCatalogPath), resolve(geometryPath), resolve(bodyFactoryPath),
        resolve(outfitFactoryPath), resolve(sceneControllerPath), resolve(character3DPreviewPath),
        harnessPath,
        "-o", executablePath,
      ]);
      const output = run(executablePath, [], {
        ...process.env,
        DYLD_FRAMEWORK_PATH: catalystFrameworks,
      });
      expect(output).toContain("Character3DSceneRuntimeHarness: PASS");
    } finally {
      rmSync(temporaryDirectory, { recursive: true, force: true });
    }
  }, 30_000);
});
