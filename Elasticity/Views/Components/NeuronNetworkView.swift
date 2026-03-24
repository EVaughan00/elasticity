import SwiftUI

struct NeuronNetworkView: View {
    let progress: Double
    let relapseIntensity: Double
    let progressFlashDate: Date
    let relapseFlashDate: Date

    var body: some View {
        TimelineView(.animation) { timeline in
            let now = timeline.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                render(ctx: &ctx, size: size, now: now)
            }
        }
    }

    // MARK: - Render Pipeline

    private func render(ctx: inout GraphicsContext, size: CGSize, now: Double) {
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
            let pos = screenPos(neuron.pos, size: size)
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
            let pos = screenPos(neuron.pos, size: size)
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
        let padH: CGFloat = 0.15
        let padV: CGFloat = 0.14
        return CGPoint(
            x: (padH + nx * (1 - 2 * padH)) * size.width,
            y: (padV + ny * (1 - 2 * padV)) * size.height
        )
    }

    private func endpoints(_ conn: Layout.ConnDef,
                           size: CGSize) -> (CGPoint, CGPoint) {
        let n = Layout.neurons
        return (screenPos(n[conn.from].pos, size: size),
                screenPos(n[conn.to].pos, size: size))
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

// MARK: - Layout Data

private enum Layout {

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

    static let ambientCount = 22

    static let neurons: [NeuronDef] = [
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
