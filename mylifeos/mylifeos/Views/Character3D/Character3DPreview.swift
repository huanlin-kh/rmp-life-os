import SceneKit
import SwiftUI

struct Character3DPreview: UIViewRepresentable {
    let selection: CharacterAppearanceSelection

    final class Coordinator {
        let controller: Character3DSceneController

        init() {
            controller = Character3DSceneController()
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView(frame: .zero)
        view.scene = context.coordinator.controller.scene
        view.pointOfView = context.coordinator.controller.cameraNode
        view.backgroundColor = .clear
        view.isOpaque = false
        view.antialiasingMode = .multisampling4X
        view.allowsCameraControl = false
        view.preferredFramesPerSecond = 30
        view.rendersContinuously = false
        context.coordinator.controller.update(selection: selection)
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        context.coordinator.controller.update(selection: selection)
    }
}
