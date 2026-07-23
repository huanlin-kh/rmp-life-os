import SceneKit
import UIKit

final class Character3DSceneController {
    let scene = SCNScene()
    let characterRoot = SCNNode()
    let cameraNode = SCNNode()
    let keyLightNode = SCNNode()
    let fillLightNode = SCNNode()
    let rimLightNode = SCNNode()
    let platformNode = SCNNode()

    init(selection: CharacterAppearanceSelection) {
        characterRoot.name = "characterRoot"
        scene.rootNode.addChildNode(characterRoot)

        configureCamera()
        configureLights()
        configurePlatform()
        update(selection: selection)
    }

    func update(selection: CharacterAppearanceSelection) {
        characterRoot.childNodes.forEach { $0.removeFromParentNode() }
        characterRoot.addChildNode(Character3DBodyFactory.makeBody(selection: selection))
        characterRoot.addChildNode(Character3DOutfitFactory.makeOutfit(selection: selection))
    }

    private func configureCamera() {
        let camera = SCNCamera()
        camera.usesOrthographicProjection = true
        camera.orthographicScale = 4.8
        camera.zNear = 0.1
        camera.zFar = 30

        cameraNode.name = "camera"
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(0, 2.2, 8)
        scene.rootNode.addChildNode(cameraNode)
    }

    private func configureLights() {
        configureLight(
            keyLightNode,
            name: "keyLight",
            type: .omni,
            color: UIColor(red: 1, green: 0.93, blue: 0.82, alpha: 1),
            intensity: 1_050,
            position: SCNVector3(-3.2, 5.8, 5.5),
            castsShadow: true
        )
        configureLight(
            fillLightNode,
            name: "fillLight",
            type: .omni,
            color: UIColor(red: 0.64, green: 0.78, blue: 1, alpha: 1),
            intensity: 430,
            position: SCNVector3(3.6, 3.5, 4.2)
        )
        configureLight(
            rimLightNode,
            name: "rimLight",
            type: .omni,
            color: UIColor(red: 1, green: 0.79, blue: 0.56, alpha: 1),
            intensity: 650,
            position: SCNVector3(1.8, 4.8, -3.8)
        )
    }

    private func configureLight(
        _ node: SCNNode,
        name: String,
        type: SCNLight.LightType,
        color: UIColor,
        intensity: CGFloat,
        position: SCNVector3,
        castsShadow: Bool = false
    ) {
        let light = SCNLight()
        light.type = type
        light.color = color
        light.intensity = intensity
        light.castsShadow = castsShadow
        light.shadowRadius = 8
        light.shadowColor = UIColor.black.withAlphaComponent(0.28)

        node.name = name
        node.light = light
        node.position = position
        scene.rootNode.addChildNode(node)
    }

    private func configurePlatform() {
        let platform = SCNCylinder(radius: 1.35, height: 0.12)
        platform.radialSegmentCount = 64
        platform.heightSegmentCount = 2
        platform.materials = [Character3DGeometry.material(
            color: UIColor(white: 0.72, alpha: 1),
            roughness: 0.92
        )]

        platformNode.name = "platform"
        platformNode.geometry = platform
        platformNode.position = SCNVector3(0, Float(Character3DBodyMetrics.groundY - 0.07), 0)
        scene.rootNode.addChildNode(platformNode)
    }
}
