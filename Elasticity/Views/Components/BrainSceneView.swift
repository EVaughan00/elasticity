import SwiftUI
import SceneKit

// MARK: - BrainSceneView

/// Wraps an SCNView in SwiftUI. Owns the SceneKit scene lifecycle and wires
/// it up to BrainController so MainView can trigger animations imperatively.
struct BrainSceneView: UIViewRepresentable {

    let appState:       AppState
    let brainController: BrainController

    // MARK: - UIViewRepresentable

    func makeUIView(context: Context) -> SCNView {
        let scnView = SCNView()

        // Scene
        let scene    = BrainScene()
        let animator = BrainAnimator(scene: scene)

        scnView.scene                  = scene
        scnView.backgroundColor        = .clear
        scnView.allowsCameraControl    = false
        scnView.antialiasingMode       = .multisampling4X
        scnView.rendersContinuously    = true
        scnView.preferredFramesPerSecond = 60
        scnView.isTemporalAntialiasingEnabled = true

        // Camera: slightly elevated, looking at origin
        let camera = SCNCamera()
        camera.fieldOfView         = 58
        camera.zNear               = 0.1
        camera.zFar                = 50
        camera.wantsHDR            = true
        camera.bloomIntensity      = 0.8          // subtle lens bloom on emissive
        camera.bloomBlurRadius     = 6
        camera.bloomThreshold      = 0.4

        let cameraNode = SCNNode()
        cameraNode.camera   = camera
        cameraNode.position = SCNVector3(0, 0.15, 3.6)
        scene.rootNode.addChildNode(cameraNode)
        scnView.pointOfView = cameraNode

        // Wire up controller
        brainController.setup(scene: scene, animator: animator)

        // Start idle animations
        animator.startIdleAnimations()

        // Sync initial visual state
        scene.update(
            day:              appState.currentDay,
            stage:            appState.stage,
            relapseIntensity: appState.relapseIntensity
        )

        return scnView
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        // Called whenever AppState publishes a change.
        // Scene updates are animated internally via SCNTransaction.
        brainController.syncState(
            day:              appState.currentDay,
            stage:            appState.stage,
            relapseIntensity: appState.relapseIntensity
        )
    }

    func makeCoordinator() -> Void { () }
}
