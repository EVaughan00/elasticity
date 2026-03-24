import SwiftUI

struct NeuronNetworkView: View {
    let progress: Double
    let relapseIntensity: Double
    let progressFlashDate: Date
    let relapseFlashDate: Date

    @State private var physics = NeuralPhysicsState()

    var body: some View {
        TimelineView(.animation) { timeline in
            let now = timeline.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                physics.step(now: now)
                render(ctx: &ctx, size: size, now: now)
            }
            .gesture(neuronDragGesture)
        }
    }

    // MARK: - Drag Gesture

    private var neuronDragGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                if physics.draggedIndex == nil {
                    // Begin drag — find nearest neuron
                    if let idx = physics.hitTest(at: value.startLocation,
                                                 size: physics.lastSize) {
                        physics.beginDrag(index: idx)
                        HapticEngine.lightTap()
                    }
                }
                if physics.draggedIndex != nil {
                    physics.updateDrag(screenPos: value.location)
                }
            }
            .onEnded { _ in
                physics.endDrag()
            }
    }

    // MARK: - Render Pipeline

    private func render(ctx: inout GraphicsContext, size: CGSize, now: Double) {
        physics.lastSize = size

        let pFlash = max(0, 1 - Date().timeIntervalSince(progressFlashDate) / 1.2)
        let rFlash = max(0, 1 - Date().timeIntervalSince(relapseFlashDate) / 1.5)

        let effectiveProgress = max(0, progress - relapseIntensity * 0.3)
        let colorT = min(1, max(0, effectiveProgress))

        let brightness = min(1, 1.0 - 0.48 * sin(progress * .pi)
                             + relapseIntensity * 0.25)

        let ambientC = lerpColor(colorT: colorT,
                                 gold: (1.00, 0.88, 0.68),
                                 blue: (0.55, 0.68, 1.00))
        let neuronGlowC = lerpColor(colorT: colorT,
                                    gold: (1.00, 0.82, 0.58),
                                    blue: (0.55, 0.70, 1.00))
        let neuronCoreC = lerpColor(colorT: colorT,
                                    gold: (1.00, 0.93, 0.80),
                                    blue: (0.75, 0.86, 1.00))

        drawAmbient(ctx: &ctx, size: size, now: now, color: ambientC)
        drawConnectionGlow(ctx: &ctx, size: size,
                           colorT: colorT, brightness: brightness)
        drawConnectionLines(ctx: &ctx, size: size,
                            colorT: colorT, brightness: brightness)
        drawTravelingParticles(ctx: &ctx, size: size, now: now,
                               colorT: colorT, brightness: brightness)
        drawNeuronGlow(ctx: &ctx, size: size, now: now,
                       color: neuronGlowC, pFlash: pFlash, rFlash: rFlash)
        drawNeuronCores(ctx: &ctx, size: size, now: now,
                        color: neuronCoreC, pFlash: pFlash, rFlash: rFlash)
    }

    // MARK: - Per-Connection Color

    private func connLineColor(colorT: Double, idx: Int) -> Color {
        let t = localColorT(colorT, idx: idx)
        return Color(red:   1.00 * (1 - t) + 0.28 * t,
                     green: 0.72 * (1 - t) + 0.52 * t,
                     blue:  0.25 * (1 - t) + 0.95 * t)
    }

    private func connParticleColor(colorT: Double, idx: Int) -> Color {
        let t = localColorT(colorT, idx: idx)
        return Color(red:   1.00 * (1 - t) + 0.40 * t,
                     green: 0.82 * (1 - t) + 0.68 * t,
                     blue:  0.35 * (1 - t) + 1.00 * t)
    }

    private func localColorT(_ colorT: Double, idx: Int) -> Double {
        let speed = 0.6 + abs(sin(Double(idx) * 2.17 + 0.83)) * 0.8
        return min(1, max(0, colorT * speed))
    }

    // MARK: - Ambient Particles

    private func drawAmbient(ctx: inout GraphicsContext, size: CGSize,
                             now: Double, color: Color) {
        for i in 0..<Layout.ambientCount {
            let s = Double(i)
            let bx = (s * 0.618034 + 0.1).truncatingRemainder(dividingBy: 1.0)
            let by = (s * 0.381966 + 0.05).truncatingRemainder(dividingBy: 1.0)
            let x = (bx + sin(now * 0.10 + s * 2.1) * 0.022) * size.width
            let y = (by + cos(now * 0.08 + s * 1.7) * 0.022) * size.height
            let r: CGFloat = 1.2 + abs(sin(s * 3.1)) * 0.8
            let a = 0.045 + sin(now * 0.4 + s * 1.4) * 0.02

            let rect = CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)
            ctx.fill(Circle().path(in: rect),
                     with: .color(color.opacity(max(0.01, a))))
        }
    }

    // MARK: - Connection Drawing

    private func drawConnectionGlow(ctx: inout GraphicsContext, size: CGSize,
                                     colorT: Double, brightness: Double) {
        for (idx, conn) in Layout.connections.enumerated() {
            let (from, to) = endpoints(conn, size: size)
            let mid = midpoint(idx, from: from, to: to)

            var path = Path()
            path.move(to: from)
            path.addQuadCurve(to: to, control: mid)

            let color = connLineColor(colorT: colorT, idx: idx)
            ctx.stroke(path,
                       with: .color(color.opacity(brightness * 0.10)),
                       lineWidth: 7)
        }
    }

    private func drawConnectionLines(ctx: inout GraphicsContext, size: CGSize,
                                      colorT: Double, brightness: Double) {
        for (idx, conn) in Layout.connections.enumerated() {
            let (from, to) = endpoints(conn, size: size)
            let mid = midpoint(idx, from: from, to: to)

            var path = Path()
            path.move(to: from)
            path.addQuadCurve(to: to, control: mid)

            let color = connLineColor(colorT: colorT, idx: idx)
            ctx.stroke(path,
                       with: .color(color.opacity(brightness * 0.48)),
                       lineWidth: 0.9 + brightness * 0.7)
        }
    }

    // MARK: - Traveling Particles

    private func drawTravelingParticles(ctx: inout GraphicsContext, size: CGSize,
                                         now: Double,
                                         colorT: Double, brightness: Double) {
        guard brightness > 0.08 else { return }

        for p in Layout.particles {
            let conn = Layout.connections[p.connIdx]

            var t = ((now * p.speed + p.phase)
                .truncatingRemainder(dividingBy: 1.0) + 1.0)
                .truncatingRemainder(dividingBy: 1.0)
            if p.reversed { t = 1 - t }

            let fade = min(t / 0.12, (1 - t) / 0.12, 1.0)
            guard fade > 0.01 else { continue }

            let (from, to) = endpoints(conn, size: size)
            let mid = midpoint(p.connIdx, from: from, to: to)
            let pos = quadBezier(from: from, control: mid, to: to, t: t)

            let color = connParticleColor(colorT: colorT, idx: p.connIdx)
            let alpha = brightness * fade * 0.88
            let sz = p.size * (0.7 + brightness * 0.5)

            let glowSz = sz * 3.0
            ctx.fill(
                Circle().path(in: CGRect(x: pos.x - glowSz / 2,
                                         y: pos.y - glowSz / 2,
                                         width: glowSz, height: glowSz)),
                with: .color(color.opacity(alpha * 0.20)))

            ctx.fill(
                Circle().path(in: CGRect(x: pos.x - sz / 2,
                                         y: pos.y - sz / 2,
                                         width: sz, height: sz)),
                with: .color(color.opacity(alpha)))
        }
    }

    // MARK: - Neuron Drawing

    private func drawNeuronGlow(ctx: inout GraphicsContext, size: CGSize,
                                 now: Double, color: Color,
                                 pFlash: Double, rFlash: Double) {
        for (idx, neuron) in Layout.neurons.enumerated() {
            let pos = screenPos(physics.positions[idx], size: size)
            let breathe = 1.0 + sin(now * 1.5 + Double(idx) * 0.9) * 0.1
            let flashScale = 1.0 + pFlash * 0.45 + rFlash * 0.35
            let sz: CGFloat = 24 * neuron.size * breathe * flashScale
            let alpha = 0.09 + pFlash * 0.16 + rFlash * 0.10

            ctx.fill(
                Circle().path(in: CGRect(x: pos.x - sz / 2,
                                         y: pos.y - sz / 2,
                                         width: sz, height: sz)),
                with: .color(color.opacity(alpha)))
        }
    }

    private func drawNeuronCores(ctx: inout GraphicsContext, size: CGSize,
                                  now: Double, color: Color,
                                  pFlash: Double, rFlash: Double) {
        for (idx, neuron) in Layout.neurons.enumerated() {
            let pos = screenPos(physics.positions[idx], size: size)
            let breathe = 1.0 + sin(now * 1.5 + Double(idx) * 0.9) * 0.1
            let flashScale = 1.0 + pFlash * 0.3 + rFlash * 0.22
            let baseSz: CGFloat = 6.5 * neuron.size * breathe * flashScale
            let alpha = min(1, 0.80 + pFlash * 0.20 + rFlash * 0.12)

            let innerSz = baseSz * 1.8
            ctx.fill(
                Circle().path(in: CGRect(x: pos.x - innerSz / 2,
                                         y: pos.y - innerSz / 2,
                                         width: innerSz, height: innerSz)),
                with: .color(color.opacity(alpha * 0.32)))

            ctx.fill(
                Circle().path(in: CGRect(x: pos.x - baseSz / 2,
                                         y: pos.y - baseSz / 2,
                                         width: baseSz, height: baseSz)),
                with: .color(color.opacity(alpha)))
        }
    }

    // MARK: - Geometry Helpers

    private func screenPos(_ raw: CGPoint, size: CGSize) -> CGPoint {
        let b = Layout.bounds
        let nx = b.spanX > 0 ? (raw.x - b.minX) / b.spanX : 0.5
        let ny = b.spanY > 0 ? (raw.y - b.minY) / b.spanY : 0.5
        let padH: CGFloat = -0.06
        let padV: CGFloat = -0.05
        return CGPoint(
            x: (padH + nx * (1 - 2 * padH)) * size.width,
            y: (padV + ny * (1 - 2 * padV)) * size.height
        )
    }

    private func endpoints(_ conn: Layout.ConnDef,
                           size: CGSize) -> (CGPoint, CGPoint) {
        return (screenPos(physics.positions[conn.from], size: size),
                screenPos(physics.positions[conn.to], size: size))
    }

    private func midpoint(_ idx: Int, from: CGPoint, to: CGPoint) -> CGPoint {
        CGPoint(
            x: (from.x + to.x) / 2 + sin(Double(idx) * 1.7 + 0.3) * 12,
            y: (from.y + to.y) / 2 + cos(Double(idx) * 2.3 + 0.7) * 12
        )
    }

    private func quadBezier(from: CGPoint, control: CGPoint,
                            to: CGPoint, t: Double) -> CGPoint {
        let mt = 1 - t
        return CGPoint(
            x: mt * mt * from.x + 2 * mt * t * control.x + t * t * to.x,
            y: mt * mt * from.y + 2 * mt * t * control.y + t * t * to.y
        )
    }

    private func lerpColor(colorT: Double,
                           gold: (Double, Double, Double),
                           blue: (Double, Double, Double)) -> Color {
        Color(red:   gold.0 * (1 - colorT) + blue.0 * colorT,
              green: gold.1 * (1 - colorT) + blue.1 * colorT,
              blue:  gold.2 * (1 - colorT) + blue.2 * colorT)
    }
}

// MARK: - Neural Physics State

/// Force-directed physics simulation for the neuron graph.
/// Runs in normalized coordinate space (matching Layout.neurons).
///
/// Forces:
/// - Anchor spring: pulls each node back to its Layout rest position
/// - Edge spring: maintains natural distance between connected nodes
/// - Damping: decays velocity to settle the graph
/// - Drag: pinned node follows the user's finger
@Observable
final class NeuralPhysicsState {

    var positions: [CGPoint]
    var lastSize: CGSize = .zero

    private var velocities: [(x: Double, y: Double)]
    private(set) var draggedIndex: Int?
    private var dragNormalized: CGPoint = .zero
    private var lastStepTime: Double = 0

    // Physics constants (tuned for normalized 0–1 coordinate space)
    private let anchorStiffness: Double  = 14.0
    private let edgeStiffness: Double    = 22.0
    private let damping: Double          = 7.5
    private let dragStiffness: Double    = 60.0
    private let maxVelocity: Double      = 1.5

    init() {
        positions = Layout.neurons.map(\.pos)
        velocities = Array(repeating: (0, 0), count: Layout.neurons.count)
    }

    // MARK: - Simulation

    func step(now: Double) {
        guard lastStepTime > 0 else {
            lastStepTime = now
            return
        }

        let dt = min(now - lastStepTime, 1.0 / 30.0)
        lastStepTime = now
        guard dt > 0.0001 else { return }

        for i in positions.indices {
            if i == draggedIndex {
                // Pinned: spring toward drag target
                let toTarget = (x: dragNormalized.x - positions[i].x,
                                y: dragNormalized.y - positions[i].y)
                velocities[i] = (toTarget.x * dragStiffness,
                                 toTarget.y * dragStiffness)
            } else {
                var fx = 0.0, fy = 0.0

                // 1. Anchor spring — pull back to rest position
                let rest = Layout.neurons[i].pos
                fx += (rest.x - positions[i].x) * anchorStiffness
                fy += (rest.y - positions[i].y) * anchorStiffness

                // 2. Edge springs — connected neighbors
                for conn in Layout.connections {
                    let other: Int
                    if conn.from == i { other = conn.to }
                    else if conn.to == i { other = conn.from }
                    else { continue }

                    let dx = positions[other].x - positions[i].x
                    let dy = positions[other].y - positions[i].y
                    let dist = sqrt(dx * dx + dy * dy)

                    let restDx = Layout.neurons[other].pos.x - Layout.neurons[i].pos.x
                    let restDy = Layout.neurons[other].pos.y - Layout.neurons[i].pos.y
                    let restDist = sqrt(restDx * restDx + restDy * restDy)

                    guard dist > 0.0001 else { continue }
                    let stretch = dist - restDist
                    fx += (dx / dist) * stretch * edgeStiffness
                    fy += (dy / dist) * stretch * edgeStiffness
                }

                // 3. Damping
                fx -= velocities[i].x * damping
                fy -= velocities[i].y * damping

                // Integrate
                velocities[i].x += fx * dt
                velocities[i].y += fy * dt
            }

            // Clamp velocity
            let speed = sqrt(velocities[i].x * velocities[i].x +
                             velocities[i].y * velocities[i].y)
            if speed > maxVelocity {
                velocities[i].x = velocities[i].x / speed * maxVelocity
                velocities[i].y = velocities[i].y / speed * maxVelocity
            }

            // Update position
            positions[i] = CGPoint(
                x: positions[i].x + velocities[i].x * dt,
                y: positions[i].y + velocities[i].y * dt
            )
        }
    }

    // MARK: - Drag interaction

    func hitTest(at screenPoint: CGPoint, size: CGSize) -> Int? {
        guard size.width > 0, size.height > 0 else { return nil }

        let hitRadius: CGFloat = 44 // points — generous touch target
        var bestIdx: Int?
        var bestDist: CGFloat = .greatestFiniteMagnitude

        for (i, pos) in positions.enumerated() {
            let sp = Self.toScreen(pos, size: size)
            let dx = sp.x - screenPoint.x
            let dy = sp.y - screenPoint.y
            let dist = sqrt(dx * dx + dy * dy)
            if dist < hitRadius && dist < bestDist {
                bestDist = dist
                bestIdx = i
            }
        }
        return bestIdx
    }

    func beginDrag(index: Int) {
        draggedIndex = index
        dragNormalized = positions[index]
        velocities[index] = (0, 0)
    }

    func updateDrag(screenPos: CGPoint) {
        guard lastSize.width > 0 else { return }
        dragNormalized = Self.toNormalized(screenPos, size: lastSize)
    }

    func endDrag() {
        if let idx = draggedIndex {
            velocities[idx] = (0, 0)
        }
        draggedIndex = nil
    }

    // MARK: - Coordinate conversion

    /// Normalized (Layout) → screen, matching NeuronNetworkView.screenPos
    static func toScreen(_ raw: CGPoint, size: CGSize) -> CGPoint {
        let b = Layout.bounds
        let nx = b.spanX > 0 ? (raw.x - b.minX) / b.spanX : 0.5
        let ny = b.spanY > 0 ? (raw.y - b.minY) / b.spanY : 0.5
        let padH: CGFloat = -0.06
        let padV: CGFloat = -0.05
        return CGPoint(
            x: (padH + nx * (1 - 2 * padH)) * size.width,
            y: (padV + ny * (1 - 2 * padV)) * size.height
        )
    }

    /// Screen → normalized (Layout), inverse of toScreen
    static func toNormalized(_ screen: CGPoint, size: CGSize) -> CGPoint {
        let padH: CGFloat = -0.06
        let padV: CGFloat = -0.05
        let b = Layout.bounds

        let nx = (screen.x / size.width - padH) / (1 - 2 * padH)
        let ny = (screen.y / size.height - padV) / (1 - 2 * padV)

        return CGPoint(
            x: b.minX + nx * b.spanX,
            y: b.minY + ny * b.spanY
        )
    }
}

// MARK: - HapticEngine extension

extension HapticEngine {
    static func lightTap() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred(intensity: 0.5)
    }
}

// MARK: - Layout Data

enum Layout {

    struct NeuronDef {
        let pos: CGPoint
        let size: CGFloat
    }

    struct ConnDef {
        let from: Int
        let to: Int
    }

    struct ParticleDef {
        let connIdx: Int
        let phase: Double
        let speed: Double
        let size: CGFloat
        let reversed: Bool
    }

    static let ambientCount = 36

    static let neurons: [NeuronDef] = [
        // ── Original core neurons (0–15) ──
        NeuronDef(pos: CGPoint(x: 0.15, y: 0.08), size: 0.85),
        NeuronDef(pos: CGPoint(x: 0.50, y: 0.05), size: 1.0),
        NeuronDef(pos: CGPoint(x: 0.83, y: 0.11), size: 0.90),
        NeuronDef(pos: CGPoint(x: 0.30, y: 0.19), size: 1.1),
        NeuronDef(pos: CGPoint(x: 0.67, y: 0.21), size: 0.95),
        NeuronDef(pos: CGPoint(x: 0.08, y: 0.33), size: 0.88),
        NeuronDef(pos: CGPoint(x: 0.42, y: 0.30), size: 1.25),
        NeuronDef(pos: CGPoint(x: 0.78, y: 0.35), size: 1.0),
        NeuronDef(pos: CGPoint(x: 0.22, y: 0.44), size: 1.05),
        NeuronDef(pos: CGPoint(x: 0.56, y: 0.42), size: 0.95),
        NeuronDef(pos: CGPoint(x: 0.90, y: 0.46), size: 0.82),
        NeuronDef(pos: CGPoint(x: 0.12, y: 0.58), size: 0.90),
        NeuronDef(pos: CGPoint(x: 0.44, y: 0.55), size: 1.15),
        NeuronDef(pos: CGPoint(x: 0.74, y: 0.56), size: 0.95),
        NeuronDef(pos: CGPoint(x: 0.32, y: 0.67), size: 1.0),
        NeuronDef(pos: CGPoint(x: 0.63, y: 0.65), size: 0.88),
        // ── Edge neurons extending beyond the screen (16–29) ──
        // Top edge
        NeuronDef(pos: CGPoint(x: -0.10, y: -0.12), size: 0.90),  // 16
        NeuronDef(pos: CGPoint(x: 0.32,  y: -0.14), size: 0.85),  // 17
        NeuronDef(pos: CGPoint(x: 0.68,  y: -0.10), size: 0.92),  // 18
        NeuronDef(pos: CGPoint(x: 1.05,  y: -0.06), size: 0.82),  // 19
        // Left edge
        NeuronDef(pos: CGPoint(x: -0.14, y: 0.18),  size: 0.88),  // 20
        NeuronDef(pos: CGPoint(x: -0.11, y: 0.52),  size: 0.92),  // 21
        NeuronDef(pos: CGPoint(x: -0.08, y: 0.78),  size: 0.85),  // 22
        // Right edge
        NeuronDef(pos: CGPoint(x: 1.08,  y: 0.20),  size: 0.90),  // 23
        NeuronDef(pos: CGPoint(x: 1.10,  y: 0.50),  size: 0.88),  // 24
        NeuronDef(pos: CGPoint(x: 1.06,  y: 0.72),  size: 0.84),  // 25
        // Bottom edge
        NeuronDef(pos: CGPoint(x: 0.05,  y: 0.84),  size: 0.90),  // 26
        NeuronDef(pos: CGPoint(x: 0.38,  y: 0.86),  size: 0.95),  // 27
        NeuronDef(pos: CGPoint(x: 0.72,  y: 0.82),  size: 0.88),  // 28
        NeuronDef(pos: CGPoint(x: 1.02,  y: 0.80),  size: 0.85),  // 29
    ]

    struct Bounds {
        let minX: CGFloat, maxX: CGFloat
        let minY: CGFloat, maxY: CGFloat
        var spanX: CGFloat { maxX - minX }
        var spanY: CGFloat { maxY - minY }
    }

    static let bounds: Bounds = {
        let xs = neurons.map(\.pos.x)
        let ys = neurons.map(\.pos.y)
        return Bounds(minX: xs.min()!, maxX: xs.max()!,
                      minY: ys.min()!, maxY: ys.max()!)
    }()

    static let connections: [ConnDef] = [
        // ── Original core connections (0–33) ──
        ConnDef(from: 0,  to: 1),
        ConnDef(from: 0,  to: 3),
        ConnDef(from: 0,  to: 5),
        ConnDef(from: 1,  to: 2),
        ConnDef(from: 1,  to: 3),
        ConnDef(from: 1,  to: 4),
        ConnDef(from: 2,  to: 4),
        ConnDef(from: 2,  to: 7),
        ConnDef(from: 3,  to: 5),
        ConnDef(from: 3,  to: 6),
        ConnDef(from: 3,  to: 8),
        ConnDef(from: 4,  to: 6),
        ConnDef(from: 4,  to: 7),
        ConnDef(from: 4,  to: 9),
        ConnDef(from: 5,  to: 6),
        ConnDef(from: 5,  to: 8),
        ConnDef(from: 6,  to: 8),
        ConnDef(from: 6,  to: 9),
        ConnDef(from: 7,  to: 9),
        ConnDef(from: 7,  to: 10),
        ConnDef(from: 8,  to: 9),
        ConnDef(from: 8,  to: 11),
        ConnDef(from: 8,  to: 12),
        ConnDef(from: 9,  to: 10),
        ConnDef(from: 9,  to: 12),
        ConnDef(from: 9,  to: 13),
        ConnDef(from: 10, to: 13),
        ConnDef(from: 11, to: 12),
        ConnDef(from: 11, to: 14),
        ConnDef(from: 12, to: 13),
        ConnDef(from: 12, to: 14),
        ConnDef(from: 12, to: 15),
        ConnDef(from: 13, to: 15),
        ConnDef(from: 14, to: 15),
        // ── Edge-to-core connections ──
        // Top edge neurons reaching into the core
        ConnDef(from: 16, to: 0),   // top-left → core 0
        ConnDef(from: 16, to: 20),  // top-left corner chain
        ConnDef(from: 17, to: 0),   // top-center-left → core 0
        ConnDef(from: 17, to: 1),   // top-center-left → core 1
        ConnDef(from: 17, to: 3),   // top-center-left → core 3
        ConnDef(from: 18, to: 1),   // top-center-right → core 1
        ConnDef(from: 18, to: 2),   // top-center-right → core 2
        ConnDef(from: 18, to: 4),   // top-center-right → core 4
        ConnDef(from: 19, to: 2),   // top-right → core 2
        ConnDef(from: 19, to: 23),  // top-right corner chain
        // Left edge neurons reaching into the core
        ConnDef(from: 20, to: 0),   // left-upper → core 0
        ConnDef(from: 20, to: 5),   // left-upper → core 5
        ConnDef(from: 21, to: 5),   // left-middle → core 5
        ConnDef(from: 21, to: 8),   // left-middle → core 8
        ConnDef(from: 21, to: 11),  // left-middle → core 11
        ConnDef(from: 22, to: 11),  // left-lower → core 11
        ConnDef(from: 22, to: 14),  // left-lower → core 14
        ConnDef(from: 22, to: 26),  // left-lower → bottom-left chain
        // Right edge neurons reaching into the core
        ConnDef(from: 23, to: 2),   // right-upper → core 2
        ConnDef(from: 23, to: 7),   // right-upper → core 7
        ConnDef(from: 24, to: 7),   // right-middle → core 7
        ConnDef(from: 24, to: 10),  // right-middle → core 10
        ConnDef(from: 24, to: 13),  // right-middle → core 13
        ConnDef(from: 25, to: 10),  // right-lower → core 10
        ConnDef(from: 25, to: 13),  // right-lower → core 13
        ConnDef(from: 25, to: 15),  // right-lower → core 15
        ConnDef(from: 25, to: 29),  // right-lower → bottom-right chain
        // Bottom edge neurons reaching into the core
        ConnDef(from: 26, to: 11),  // bottom-left → core 11
        ConnDef(from: 26, to: 14),  // bottom-left → core 14
        ConnDef(from: 27, to: 14),  // bottom-center → core 14
        ConnDef(from: 27, to: 12),  // bottom-center → core 12
        ConnDef(from: 27, to: 15),  // bottom-center → core 15
        ConnDef(from: 28, to: 15),  // bottom-center-right → core 15
        ConnDef(from: 28, to: 13),  // bottom-center-right → core 13
        ConnDef(from: 29, to: 13),  // bottom-right → core 13
        ConnDef(from: 29, to: 10),  // bottom-right → core 10
        // ── Edge-to-edge connections (perimeter chain) ──
        ConnDef(from: 16, to: 17),  // top chain
        ConnDef(from: 17, to: 18),
        ConnDef(from: 18, to: 19),
        ConnDef(from: 20, to: 21),  // left chain
        ConnDef(from: 21, to: 22),
        ConnDef(from: 23, to: 24),  // right chain
        ConnDef(from: 24, to: 25),
        ConnDef(from: 26, to: 27),  // bottom chain
        ConnDef(from: 27, to: 28),
        ConnDef(from: 28, to: 29),
    ]

    static let particles: [ParticleDef] = {
        var result: [ParticleDef] = []
        for ci in connections.indices {
            for i in 0..<2 {
                let seed = Double(ci * 2 + i)
                result.append(ParticleDef(
                    connIdx: ci,
                    phase: (seed * 0.618034).truncatingRemainder(dividingBy: 1.0),
                    speed: 0.16 + abs(sin(seed * 1.3 + 0.5)) * 0.15,
                    size: 2.6 + sin(seed * 2.7) * 1.0,
                    reversed: i == 1
                ))
            }
        }
        return result
    }()
}
