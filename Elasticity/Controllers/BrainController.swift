import SceneKit
import Observation

// MARK: - BrainController

/// Bridges SwiftUI state changes to SceneKit animations.
/// Held by MainView as an @State object; passed into BrainSceneView via binding.
@Observable
final class BrainController {

    // Set by BrainSceneView once the SCNView is ready
    var scene:    BrainScene?
    var animator: BrainAnimator?

    // MARK: - Setup

    func setup(scene: BrainScene, animator: BrainAnimator) {
        self.scene    = scene
        self.animator = animator
    }

    // MARK: - Reactions

    func handleProgressAnimation() {
        animator?.triggerProgress()
    }

    func handleRelapseAnimation() {
        animator?.triggerRelapse()
    }

    func syncState(day: Int, stage: Stage, relapseIntensity: Double) {
        scene?.update(day: day, stage: stage, relapseIntensity: relapseIntensity)
    }
}
