import SceneKit

// MARK: - BrainAnimator

/// Owns all SCNAction-based animations on the brain scene.
/// Separated from BrainScene so scene-setup and animation concerns stay distinct.
final class BrainAnimator {

    private weak var scene: BrainScene?

    init(scene: BrainScene) {
        self.scene = scene
    }

    // MARK: - Idle Animations

    func startIdleAnimations() {
        guard let scene = scene else { return }
        let root = scene.brainRootNode

        // 1. Slow Y-axis rotation (one full turn every 28 s)
        let rotate = SCNAction.rotate(
            by: .pi * 2,
            around: SCNVector3(0, 1, 0),
            duration: 28
        )
        root.runAction(.repeatForever(rotate), forKey: "idle.rotate")

        // 2. Gentle floating bob (±0.04 units over 3.2 s)
        let bobUp = SCNAction.moveBy(x: 0, y: 0.04, z: 0, duration: 3.2)
        bobUp.timingMode = .easeInEaseOut
        let bobDown = SCNAction.moveBy(x: 0, y: -0.04, z: 0, duration: 3.2)
        bobDown.timingMode = .easeInEaseOut
        root.runAction(
            .repeatForever(.sequence([bobUp, bobDown])),
            forKey: "idle.bob"
        )

        // 3. Subtle breathing scale (0.97 ↔ 1.02 over 4 s)
        let breatheOut = SCNAction.scale(to: 1.02, duration: 4.0)
        breatheOut.timingMode = .easeInEaseOut
        let breatheIn  = SCNAction.scale(to: 0.97, duration: 4.0)
        breatheIn.timingMode  = .easeInEaseOut
        root.runAction(
            .repeatForever(.sequence([breatheOut, breatheIn])),
            forKey: "idle.breathe"
        )
    }

    // MARK: - Progress Animation

    /// A quick, satisfied pulse — confirms the day was logged.
    func triggerProgress() {
        guard let root = scene?.brainRootNode else { return }

        let expand   = SCNAction.scale(to: 1.09, duration: 0.18)
        expand.timingMode   = .easeOut
        let contract = SCNAction.scale(to: 1.00, duration: 0.36)
        contract.timingMode = .easeIn
        let flash    = SCNAction.sequence([expand, contract])

        // Run alongside idle; restore breathe afterward so it keeps working
        root.removeAction(forKey: "idle.breathe")
        root.runAction(flash) { [weak self] in
            self?.restartBreathe()
        }
    }

    // MARK: - Relapse Animation

    /// Addiction pathways flare, brain shakes briefly, then calms.
    func triggerRelapse() {
        guard let scene = scene else { return }
        let root = scene.brainRootNode

        // Brief shake
        let shakeSequence: [SCNAction] = stride(from: 0.05, through: 0.005, by: -0.01).flatMap { amp in
            [
                SCNAction.moveBy(x: CGFloat(amp),  y: 0, z: 0, duration: 0.04),
                SCNAction.moveBy(x: -CGFloat(amp), y: 0, z: 0, duration: 0.04),
            ]
        }
        root.runAction(.sequence(shakeSequence + [SCNAction.moveBy(x: 0, y: 0, z: 0, duration: 0)]),
                       forKey: "relapse.shake")

        // Flare addiction pathways to full opacity then fade
        for node in scene.addictionPathwayNodes {
            node.removeAllActions()
            let peak = SCNAction.fadeOpacity(to: 1.0, duration: 0.15)
            let calm = SCNAction.fadeOpacity(to: min(node.opacity, 0.3), duration: 2.5)
            calm.timingMode = .easeOut
            node.runAction(.sequence([peak, calm]))
        }

        // Aggressive scale throb: 4 quick pulses
        root.removeAction(forKey: "idle.breathe")
        var throb: [SCNAction] = []
        for i in 0..<4 {
            let scale = 1.0 + Double(4 - i) * 0.025
            let up    = SCNAction.scale(to: scale, duration: 0.12)
            let down  = SCNAction.scale(to: 1.00,  duration: 0.12)
            throb.append(contentsOf: [up, down])
        }
        root.runAction(.sequence(throb)) { [weak self] in
            self?.restartBreathe()
        }
    }

    // MARK: - Private helpers

    private func restartBreathe() {
        guard let root = scene?.brainRootNode else { return }
        let breatheOut = SCNAction.scale(to: 1.02, duration: 4.0)
        breatheOut.timingMode = .easeInEaseOut
        let breatheIn  = SCNAction.scale(to: 0.97, duration: 4.0)
        breatheIn.timingMode  = .easeInEaseOut
        root.runAction(
            .repeatForever(.sequence([breatheOut, breatheIn])),
            forKey: "idle.breathe"
        )
    }
}
