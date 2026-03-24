import SceneKit
import simd

// MARK: - BrainScene

/// The entire 3D scene — a procedural, stylised brain with animated neural pathways.
/// Designed to be updated from AppState; has no reference back to any view model.
final class BrainScene: SCNScene {

    // MARK: - Public nodes (read by BrainAnimator)

    private(set) var brainRootNode  = SCNNode()   // parent for all brain geometry
    private(set) var hemisphereNodes: [SCNNode] = []
    private(set) var addictionPathwayNodes: [SCNNode] = []
    private(set) var healthyPathwayNodes:   [SCNNode] = []

    // MARK: - Private constants

    private let addictionColor = UIColor(red: 1.00, green: 0.22, blue: 0.10, alpha: 1.0)
    private let healthyColor   = UIColor(red: 0.25, green: 0.65, blue: 1.00, alpha: 1.0)

    // MARK: - Init

    override init() {
        super.init()
        background.contents = UIColor.clear
        buildBrain()
        buildPathways()
        buildLighting()
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Brain Geometry

    private func buildBrain() {
        // The brain is a cluster of overlapping semi-transparent spheres.
        // Each has a PBR-style material with a strong emissive channel
        // driven by a surface-level GLSL shader modifier.

        let parts: [(radius: CGFloat, pos: SCNVector3, scale: SCNVector3, opacity: Float)] = [
            // Left hemisphere
            (0.54, SCNVector3(-0.22, 0.05,  0.00), SCNVector3(1.00, 0.88, 0.90), 0.82),
            // Right hemisphere
            (0.52, SCNVector3( 0.22, 0.05,  0.00), SCNVector3(1.00, 0.88, 0.90), 0.80),
            // Frontal lobe bulk
            (0.34, SCNVector3( 0.00, 0.16,  0.28), SCNVector3(1.30, 0.78, 0.72), 0.70),
            // Occipital lobe
            (0.28, SCNVector3( 0.00,-0.05, -0.32), SCNVector3(1.10, 0.74, 0.80), 0.68),
            // Parietal bridge
            (0.30, SCNVector3( 0.00, 0.30,  0.00), SCNVector3(1.10, 0.65, 0.85), 0.62),
            // Cerebellum
            (0.30, SCNVector3( 0.00,-0.44, -0.28), SCNVector3(1.20, 0.64, 0.92), 0.72),
        ]

        for part in parts {
            let sphere = SCNSphere(radius: part.radius)
            sphere.segmentCount = 36
            sphere.materials = [makeBrainMaterial()]

            let node = SCNNode(geometry: sphere)
            node.position = part.pos
            node.scale    = part.scale
            node.opacity  = CGFloat(part.opacity)

            hemisphereNodes.append(node)
            brainRootNode.addChildNode(node)
        }

        // Brain stem (capsule)
        let stem = SCNCapsule(capRadius: 0.082, height: 0.32)
        stem.materials = [makeBrainMaterial()]
        let stemNode = SCNNode(geometry: stem)
        stemNode.position = SCNVector3(0, -0.70, -0.18)
        stemNode.opacity  = 0.60
        brainRootNode.addChildNode(stemNode)

        // Apply surface glow shader to all hemisphere geometry
        let glowModifier = surfaceGlowShader()
        for node in hemisphereNodes {
            node.geometry?.shaderModifiers = [.surface: glowModifier]
        }
        stemNode.geometry?.shaderModifiers = [.surface: glowModifier]

        rootNode.addChildNode(brainRootNode)
    }

    private func makeBrainMaterial() -> SCNMaterial {
        let mat = SCNMaterial()
        mat.lightingModel  = .physicallyBased
        mat.diffuse.contents  = UIColor(white: 0.18, alpha: 1.0)
        mat.metalness.contents = NSNumber(value: 0.15)
        mat.roughness.contents = NSNumber(value: 0.55)
        // Emission colour is overridden per-stage in update()
        mat.emission.contents  = UIColor(red: 0.7, green: 0.15, blue: 0.10, alpha: 1.0)
        mat.isDoubleSided      = true
        mat.transparencyMode   = .dualLayer
        mat.blendMode          = .alpha
        return mat
    }

    /// A GLSL surface shader modifier that adds a smooth pulsing fresnel rim glow.
    /// `u_time` is a built-in SceneKit uniform (elapsed seconds).
    private func surfaceGlowShader() -> String {
        """
        #pragma body
        // Slow breathing pulse
        float pulse = 0.5 + 0.5 * sin(u_time * 1.6);

        // Fresnel rim: brighter at silhouette edges
        vec3  viewDir = normalize(u_eyePosition - _surface.position);
        float rim     = 1.0 - max(dot(viewDir, _surface.normal), 0.0);
        rim = pow(rim, 2.5);

        // Boost emission at rim with breathing pulse
        _surface.emission.rgb *= (0.6 + 0.4 * pulse) + rim * 0.5;
        """
    }

    // MARK: - Neural Pathways

    private func buildPathways() {
        // Generate addiction pathways (red, initially bright, fade with progress)
        let addictionPairs = generatePathwayPairs(count: 18, seed: 42)
        for (a, b) in addictionPairs {
            let node = makePathway(from: a, to: b, color: addictionColor)
            addictionPathwayNodes.append(node)
            brainRootNode.addChildNode(node)
        }

        // Generate healthy pathways (blue, initially dim, brighten with progress)
        let healthyPairs = generatePathwayPairs(count: 24, seed: 137)
        for (a, b) in healthyPairs {
            let node = makePathway(from: a, to: b, color: healthyColor)
            healthyPathwayNodes.append(node)
            brainRootNode.addChildNode(node)
        }
    }

    /// Deterministic pseudo-random point pairs on the brain surface.
    private func generatePathwayPairs(count: Int, seed: UInt64) -> [(SCNVector3, SCNVector3)] {
        var rng = SeededRandom(seed: seed)
        var pairs: [(SCNVector3, SCNVector3)] = []

        for _ in 0..<count {
            let a = rng.pointOnBrainSurface()
            // Second point is nearby (within 60° of arc)
            let b = rng.nearbyPoint(from: a, maxAngle: 0.9)
            pairs.append((a, b))
        }
        return pairs
    }

    /// A glowing line segment represented by a thin cylinder between two points.
    private func makePathway(from p1: SCNVector3, to p2: SCNVector3, color: UIColor) -> SCNNode {
        let dx = p2.x - p1.x
        let dy = p2.y - p1.y
        let dz = p2.z - p1.z
        let length = max(CGFloat(sqrt(dx*dx + dy*dy + dz*dz)), 0.001)

        let cylinder = SCNCylinder(radius: 0.007, height: length)
        cylinder.radialSegmentCount = 6

        let mat = SCNMaterial()
        mat.lightingModel = .constant        // self-illuminated, no lighting math
        mat.diffuse.contents  = UIColor.clear
        mat.emission.contents = color
        cylinder.materials = [mat]

        let node = SCNNode(geometry: cylinder)

        // Position at midpoint
        node.position = SCNVector3(
            (p1.x + p2.x) / 2,
            (p1.y + p2.y) / 2,
            (p1.z + p2.z) / 2
        )

        // Rotate so the cylinder's Y axis aligns with the direction vector
        let dir = simd_normalize(simd_float3(dx, dy, dz))
        let yAxis = simd_float3(0, 1, 0)
        let dot   = simd_dot(yAxis, dir)

        if abs(dot) < 0.9999 {
            let axis  = simd_normalize(simd_cross(yAxis, dir))
            let angle = acos(dot)
            node.rotation = SCNVector4(axis.x, axis.y, axis.z, angle)
        } else if dot < 0 {
            node.rotation = SCNVector4(1, 0, 0, Float.pi)
        }

        // Add glowing endpoint spheres
        let dotGeo = SCNSphere(radius: 0.018)
        let dotMat = SCNMaterial()
        dotMat.lightingModel      = .constant
        dotMat.diffuse.contents   = UIColor.clear
        dotMat.emission.contents  = color
        dotGeo.materials = [dotMat]

        for point in [p1, p2] {
            let dot = SCNNode(geometry: dotGeo)
            // Position relative to the cylinder node's parent (brainRootNode)
            dot.position = point
            brainRootNode.addChildNode(dot)
        }

        return node
    }

    // MARK: - Lighting

    private func buildLighting() {
        func light(type: SCNLight.LightType,
                   color: UIColor,
                   intensity: CGFloat,
                   position: SCNVector3) -> SCNNode {
            let l = SCNLight()
            l.type      = type
            l.color     = color
            l.intensity = intensity
            let n = SCNNode()
            n.light    = l
            n.position = position
            return n
        }

        // Key light — warm from upper-right-front
        rootNode.addChildNode(light(
            type: .omni,
            color: UIColor(white: 0.95, alpha: 1),
            intensity: 900,
            position: SCNVector3(2.5, 2.5, 2.5)
        ))

        // Fill light — cool blue from lower-left
        rootNode.addChildNode(light(
            type: .omni,
            color: UIColor(red: 0.35, green: 0.45, blue: 0.85, alpha: 1),
            intensity: 500,
            position: SCNVector3(-2.5, -1.5, 1.0)
        ))

        // Rim/back light — subtle glow from behind
        rootNode.addChildNode(light(
            type: .omni,
            color: UIColor(white: 0.55, alpha: 1),
            intensity: 350,
            position: SCNVector3(0, 0.5, -3.5)
        ))

        // Ambient — keeps shadow areas from going pitch black
        rootNode.addChildNode(light(
            type: .ambient,
            color: UIColor(white: 0.08, alpha: 1),
            intensity: 250,
            position: .init(0, 0, 0)
        ))
    }

    // MARK: - State Updates

    /// Called whenever AppState changes. Runs on the main thread.
    func update(day: Int, stage: Stage, relapseIntensity: Double) {
        let progress = Double(min(day, 90)) / 90.0

        // Brain emission colour interpolated across stages
        let emissionColor = brainEmission(stage: stage, relapseIntensity: relapseIntensity)

        SCNTransaction.begin()
        SCNTransaction.animationDuration = 1.8
        SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeInEaseOut)

        for node in hemisphereNodes {
            node.geometry?.materials.first?.emission.contents = emissionColor
        }

        // Addiction pathways: bright at day 0, gone by day 60
        let addictionAlpha = CGFloat(max(0, 1.0 - (progress * 1.5))) + CGFloat(relapseIntensity * 0.6)
        for node in addictionPathwayNodes {
            node.opacity = min(1.0, addictionAlpha)
        }

        // Healthy pathways: invisible at day 0, fully visible by day 45
        let healthyAlpha = CGFloat(min(1.0, progress * 2.2))
        for node in healthyPathwayNodes {
            node.opacity = healthyAlpha
        }

        SCNTransaction.commit()
    }

    // MARK: - Color helpers

    private func brainEmission(stage: Stage, relapseIntensity: Double) -> UIColor {
        let base: UIColor
        switch stage {
        case .notStarted:
            base = UIColor(red: 0.45, green: 0.10, blue: 0.08, alpha: 1)
        case .withdrawal:
            base = UIColor(red: 0.90, green: 0.20, blue: 0.08, alpha: 1)
        case .earlyRewiring:
            base = UIColor(red: 0.75, green: 0.38, blue: 0.08, alpha: 1)
        case .deepRewiring:
            base = UIColor(red: 0.12, green: 0.42, blue: 0.88, alpha: 1)
        case .rewired:
            base = UIColor(red: 0.30, green: 0.62, blue: 1.00, alpha: 1)
        }

        guard relapseIntensity > 0 else { return base }

        let relapseColor = UIColor(red: 1.0, green: 0.08, blue: 0.04, alpha: 1)
        return UIColor.blend(base, with: relapseColor, t: CGFloat(relapseIntensity))
    }
}

// MARK: - UIColor blend helper

extension UIColor {
    static func blend(_ c1: UIColor, with c2: UIColor, t: CGFloat) -> UIColor {
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        c1.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        c2.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        let clamp: (CGFloat) -> CGFloat = { max(0, min(1, $0)) }
        return UIColor(
            red:   clamp(r1 + (r2 - r1) * t),
            green: clamp(g1 + (g2 - g1) * t),
            blue:  clamp(b1 + (b2 - b1) * t),
            alpha: 1
        )
    }
}

// MARK: - Seeded deterministic RNG (no Foundation randomness)

/// A simple xorshift64 PRNG for reproducible procedural geometry.
private struct SeededRandom {
    private var state: UInt64

    init(seed: UInt64) { state = seed == 0 ? 1 : seed }

    mutating func next() -> Double {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return Double(state) / Double(UInt64.max)
    }

    /// Random point on the surface of a brain-shaped ellipsoid.
    mutating func pointOnBrainSurface() -> SCNVector3 {
        let theta = next() * Double.pi * 2
        let phi   = next() * Double.pi * 0.75      // bias toward upper hemisphere
        let r     = 0.55 + next() * 0.10

        let x = Float(r * sin(phi) * cos(theta) * 0.90)
        let y = Float(r * cos(phi) * 0.80 + 0.06)
        let z = Float(r * sin(phi) * sin(theta) * 0.80)
        return SCNVector3(x, y, z)
    }

    /// A second point within `maxAngle` radians of `p` on the same ellipsoid.
    mutating func nearbyPoint(from p: SCNVector3, maxAngle: Double) -> SCNVector3 {
        let theta = next() * Double.pi * 2
        let phi   = next() * maxAngle

        let rotated = SCNVector3(
            p.x + Float(sin(phi) * cos(theta) * 0.45),
            p.y + Float(cos(phi) * 0.35),
            p.z + Float(sin(phi) * sin(theta) * 0.45)
        )
        return rotated
    }
}
