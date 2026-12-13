import SwiftUI

// MARK: - Castaway

/// A nod to Sierra's 1992 "Johnny Castaway" screensaver, redrawn as a crisp, painterly tropical
/// scene: a lone castaway on a tiny sandbar beneath a swaying coconut palm, cycling through small
/// island vignettes — fishing, pacing and scanning the horizon, napping until a coconut drops,
/// tending a driftwood fire, and waving frantically with a signal bonfire when a ship passes or
/// the meeting begins.
struct CastawayBackground: View {
    let meeting: ReminderMeeting
    @State private var appeared = Date()

    var body: some View {
        AnimatedBackground(withClock: { t, _, now in
            CastawayScene(
                time: t,
                dusk: dusk(at: now, still: t == 0),
                urgent: t != 0 && now.timeIntervalSince(meeting.start) >= -45,
                inProgress: now >= meeting.start
            )
        })
    }

    /// 0 is bright afternoon, 0.55 is golden sunset at the meeting's start, and 0.88 is tropical
    /// twilight once the meeting is under way. Still previews stay in warm afternoon light.
    private func dusk(at now: Date, still: Bool) -> Double {
        if still { return 0.14 }
        let sinceStart = now.timeIntervalSince(meeting.start)
        if sinceStart < 0 {
            let progress = 1 - meeting.waitLeft(at: now, appeared: appeared)
            return 0.08 + 0.47 * progress
        }
        return 0.55 + 0.33 * min(max(sinceStart / 90, 0), 1)
    }
}

private struct CastawayScene: View {
    let time: Double
    let dusk: Double
    let urgent: Bool
    let inProgress: Bool

    private enum Act: Int, CaseIterable {
        case fishing = 0
        case pacing
        case napping
        case campfire
        case waving
    }

    private struct CloudSpec {
        let x: Double
        let y: Double
        let scale: Double
        let speed: Double
        let puffs: [(dx: Double, dy: Double, r: Double)]
    }

    /// Positioned so at `time == 0` clouds frame the upper corners and leave deep azure sky behind
    /// the centred meeting title.
    private static let clouds: [CloudSpec] = {
        var rng = SeededRandom(seed: 0xCA57_C10E)
        let anchors: [(x: Double, y: Double, s: Double)] = [
            (0.11, 0.16, 118),
            (0.86, 0.13, 132),
            (0.24, 0.36, 92),
            (0.68, 0.32, 98),
            (0.95, 0.42, 86),
        ]
        return anchors.enumerated().map { idx, a in
            let count = 5 + idx % 3
            var puffs: [(Double, Double, Double)] = []
            for p in 0..<count {
                let u = Double(p) / Double(count - 1) - 0.5
                let arch = max(1 - 2.3 * u * u, 0.12)
                puffs.append((
                    u * 1.48 + (rng.next() - 0.5) * 0.12,
                    -0.17 * arch - rng.next() * 0.10,
                    0.23 + 0.21 * arch + rng.next() * 0.05
                ))
            }
            return CloudSpec(
                x: a.x,
                y: a.y,
                scale: a.s,
                speed: 4.0 + rng.next() * 5.0,
                puffs: puffs
            )
        }
    }()

    private static let stars: [(x: Double, y: Double, r: Double, phase: Double)] = {
        var rng = SeededRandom(seed: 0xCA57_57A2)
        return (0..<80).map { _ in
            (rng.next(), rng.next() * 0.48, 0.7 + rng.next() * 1.2, rng.next() * 2 * .pi)
        }
    }()

    private static let gulls: [(x: Double, y: Double, span: Double, speed: Double, phase: Double)] = {
        var rng = SeededRandom(seed: 0x5EA6_0115)
        return (0..<4).map { i in
            (
                0.14 + Double(i) * 0.23 + rng.next() * 0.07,
                0.15 + rng.next() * 0.22,
                13 + rng.next() * 11,
                9 + rng.next() * 9,
                rng.next() * 2 * .pi
            )
        }
    }()

    var body: some View {
        Canvas { context, size in
            let w = Double(size.width)
            let h = Double(size.height)
            guard w > 10, h > 10 else { return }

            let horizonY = h * 0.64
            let scene = currentVignette()

            drawSky(in: &context, w: w, h: h, horizonY: horizonY)
            drawClouds(in: &context, w: w, h: h)
            drawGulls(in: &context, w: w, h: h)
            drawOcean(in: &context, w: w, h: h, horizonY: horizonY)
            drawHorizonVessel(in: &context, w: w, h: h, horizonY: horizonY, scene: scene)
            drawSharkFin(in: &context, w: w, h: h, horizonY: horizonY, scene: scene)
            drawBottle(in: &context, w: w, h: h)
            drawIslandAndCastaway(in: &context, w: w, h: h, scene: scene)
        }
        .allowsHitTesting(false)
    }

    // MARK: - Vignette Timeline

    private struct Vignette {
        var act: Act
        /// Seconds into this 14-second vignette (0...14).
        var into: Double
    }

    private static let stretchDuration = 14.0

    private func currentVignette() -> Vignette {
        if time == 0 {
            return Vignette(act: .fishing, into: 3.2)
        }
        let stretch = Int((time / Self.stretchDuration).rounded(.down))
        let into = time - Double(stretch) * Self.stretchDuration
        if urgent || inProgress {
            return Vignette(act: .waving, into: into)
        }
        // Shuffle all 5 acts per 5-stretch epoch so every antic is seen before any repeats.
        let epoch = UInt64(bitPattern: Int64(stretch / 5))
        let slot = ((stretch % 5) + 5) % 5
        var order = Act.allCases
        var rng = SeededRandom(seed: mixedSeed(0xCA57_A0A1, epoch))
        for i in stride(from: order.count - 1, through: 1, by: -1) {
            let j = Int(rng.next() * Double(i + 1)) % (i + 1)
            order.swapAt(i, j)
        }
        return Vignette(act: order[slot], into: into)
    }

    // MARK: - Sky, Sun & Clouds

    private func sunPosition(w: Double, h: Double, horizonY: Double) -> CGPoint {
        let sway = time == 0 ? 0 : 0.012 * sin(time * 2 * .pi / 55)
        let x = w * (0.78 + sway)
        let y = h * 0.20 + (horizonY - h * 0.22) * pow(dusk, 1.1)
        return CGPoint(x: x, y: y)
    }

    private func drawSky(in context: inout GraphicsContext, w: Double, h: Double, horizonY: Double) {
        let zenith = lerpColor((0.06, 0.31, 0.67), (0.05, 0.07, 0.22), dusk)
        let upper = lerpColor((0.15, 0.52, 0.84), (0.18, 0.14, 0.38), dusk)
        let mid = lerpColor((0.46, 0.78, 0.88), (0.68, 0.29, 0.40), dusk)
        let horizon = lerpColor((0.99, 0.90, 0.68), (0.99, 0.52, 0.24), dusk)

        let skyRect = CGRect(x: 0, y: 0, width: w, height: horizonY + 2)
        context.fill(
            Path(skyRect),
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: zenith, location: 0.0),
                    .init(color: upper, location: 0.42),
                    .init(color: mid, location: 0.76),
                    .init(color: horizon, location: 1.0),
                ]),
                startPoint: .zero,
                endPoint: CGPoint(x: 0, y: horizonY)
            )
        )

        // Twinkling twilight stars.
        let starAlpha = clamp((dusk - 0.38) / 0.45)
        if starAlpha > 0.01 {
            for star in Self.stars {
                let twinkle = 0.65 + 0.35 * sin(time * 2.2 + star.phase)
                let rect = CGRect(
                    x: star.x * w - star.r, y: star.y * h - star.r,
                    width: star.r * 2, height: star.r * 2
                )
                context.fill(
                    Path(ellipseIn: rect),
                    with: .color(.white.opacity(starAlpha * twinkle * 0.85))
                )
            }
        }

        // Sun halo, soft sunbeams, and solar disc clipped cleanly above the sea horizon.
        var skyLayer = context
        skyLayer.clip(to: Path(skyRect))
        let sun = sunPosition(w: w, h: h, horizonY: horizonY)
        let haloR = max(w, h) * 0.38
        let haloColor = lerpColor((1.0, 0.94, 0.72), (1.0, 0.52, 0.22), dusk)
        skyLayer.fill(
            Path(ellipseIn: CGRect(x: sun.x - haloR, y: sun.y - haloR, width: haloR * 2, height: haloR * 2)),
            with: .radialGradient(
                Gradient(stops: [
                    .init(color: haloColor.opacity(0.52), location: 0),
                    .init(color: haloColor.opacity(0.16), location: 0.35),
                    .init(color: haloColor.opacity(0), location: 1),
                ]),
                center: sun, startRadius: 0, endRadius: haloR
            )
        )

        for ray in 0..<5 {
            let baseAngle = 1.66 + Double(ray) * 0.21 + 0.02 * sin(time * 0.25 + Double(ray))
            let spread = 0.052
            let reach = max(w, h) * 0.82
            var beam = Path()
            beam.move(to: sun)
            beam.addLine(to: CGPoint(x: sun.x + cos(baseAngle - spread) * reach, y: sun.y + sin(baseAngle - spread) * reach))
            beam.addLine(to: CGPoint(x: sun.x + cos(baseAngle + spread) * reach, y: sun.y + sin(baseAngle + spread) * reach))
            beam.closeSubpath()
            skyLayer.fill(
                beam,
                with: .radialGradient(
                    Gradient(colors: [haloColor.opacity(0.08), haloColor.opacity(0)]),
                    center: sun, startRadius: 10, endRadius: reach * 0.72
                )
            )
        }

        let sunR = min(w, h) * 0.036
        let discCore = lerpColor((1.0, 0.99, 0.90), (1.0, 0.86, 0.48), dusk)
        let discEdge = lerpColor((1.0, 0.88, 0.52), (1.0, 0.45, 0.18), dusk)
        skyLayer.fill(
            Path(ellipseIn: CGRect(x: sun.x - sunR, y: sun.y - sunR, width: sunR * 2, height: sunR * 2)),
            with: .radialGradient(
                Gradient(colors: [discCore, discEdge]),
                center: sun, startRadius: 0, endRadius: sunR
            )
        )
    }

    private func drawClouds(in context: inout GraphicsContext, w: Double, h: Double) {
        let topTint = lerpColor((1.0, 0.99, 0.97), (1.0, 0.76, 0.56), dusk)
        let midTint = lerpColor((0.91, 0.95, 0.99), (0.72, 0.44, 0.54), dusk)
        let shadowTint = lerpColor((0.70, 0.80, 0.92), (0.36, 0.25, 0.44), dusk)
        let rimLight = lerpColor((1.0, 1.0, 0.98), (1.0, 0.85, 0.65), dusk)

        for cloud in Self.clouds {
            let s = cloud.scale * (w / 1440.0 * 0.65 + 0.35)
            let span = w + s * 4
            let cx = wrap(cloud.x * span + time * cloud.speed, span) - s * 2
            let cy = cloud.y * h

            var shape = Path()
            shape.addRoundedRect(
                in: CGRect(x: cx - s * 0.86, y: cy - s * 0.12, width: s * 1.72, height: s * 0.25),
                cornerSize: CGSize(width: s * 0.13, height: s * 0.13)
            )
            for puff in cloud.puffs {
                let r = puff.r * s
                let px = cx + puff.dx * s
                let py = cy + puff.dy * s
                shape.addEllipse(in: CGRect(x: px - r, y: py - r, width: r * 2, height: r * 2))
            }

            context.fill(
                shape,
                with: .linearGradient(
                    Gradient(stops: [
                        .init(color: topTint.opacity(0.95), location: 0),
                        .init(color: midTint.opacity(0.92), location: 0.62),
                        .init(color: shadowTint.opacity(0.88), location: 1),
                    ]),
                    startPoint: CGPoint(x: cx + s * 0.2, y: cy - s * 0.50),
                    endPoint: CGPoint(x: cx - s * 0.1, y: cy + s * 0.15)
                )
            )

            // Single non-overlapping sunlit upper-crest highlight clipped to the cloud silhouette.
            var inner = context
            inner.clip(to: shape)
            var crest = Path()
            for puff in cloud.puffs {
                let r = puff.r * s * 0.88
                let px = cx + puff.dx * s + r * 0.16
                let py = cy + puff.dy * s - r * 0.18
                crest.addEllipse(in: CGRect(x: px - r, y: py - r, width: r * 2, height: r * 1.85))
            }
            inner.fill(crest, with: .color(rimLight.opacity(0.42)))
        }
    }

    private func drawGulls(in context: inout GraphicsContext, w: Double, h: Double) {
        let gullColor = lerpColor((0.16, 0.25, 0.38), (0.14, 0.10, 0.20), dusk)
        for gull in Self.gulls {
            let span = w + 160
            let gx = wrap(gull.x * span - time * gull.speed, span) - 80
            let gy = gull.y * h + 10 * sin(time * 0.65 + gull.phase)
            let flap = sin(time * 4.2 + gull.phase)
            let s = gull.span * (min(w, h) / 900.0 * 0.5 + 0.5)

            var bird = context
            bird.translateBy(x: gx, y: gy)
            bird.rotate(by: .radians(0.08 * cos(time * 0.65 + gull.phase)))

            var wings = Path()
            let tipY = -s * 0.22 * flap
            let elbowY = -s * (0.28 + 0.16 * flap)
            wings.move(to: CGPoint(x: -s, y: tipY))
            wings.addQuadCurve(to: .zero, control: CGPoint(x: -s * 0.45, y: elbowY))
            wings.addQuadCurve(to: CGPoint(x: s, y: tipY), control: CGPoint(x: s * 0.45, y: elbowY))
            bird.stroke(
                wings,
                with: .color(gullColor.opacity(0.72)),
                style: StrokeStyle(lineWidth: max(1.4, s * 0.11), lineCap: .round, lineJoin: .round)
            )
        }
    }

    // MARK: - Ocean, Horizon Ship, Shark & Bottle

    private func drawOcean(in context: inout GraphicsContext, w: Double, h: Double, horizonY: Double) {
        let deepHorizon = lerpColor((0.02, 0.32, 0.58), (0.08, 0.12, 0.30), dusk)
        let midSea = lerpColor((0.03, 0.55, 0.70), (0.10, 0.24, 0.42), dusk)
        let nearSea = lerpColor((0.02, 0.42, 0.58), (0.05, 0.17, 0.32), dusk)

        let seaRect = CGRect(x: 0, y: horizonY, width: w, height: h - horizonY)
        context.fill(
            Path(seaRect),
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: deepHorizon, location: 0),
                    .init(color: midSea, location: 0.46),
                    .init(color: nearSea, location: 1.0),
                ]),
                startPoint: CGPoint(x: 0, y: horizonY),
                endPoint: CGPoint(x: 0, y: h)
            )
        )

        let horizonGlow = lerpColor((0.72, 0.95, 0.98), (1.0, 0.62, 0.34), dusk)
        context.fill(
            Path(CGRect(x: 0, y: horizonY - 1, width: w, height: 2.2)),
            with: .color(horizonGlow.opacity(0.55))
        )

        let seaDepth = h - horizonY
        let crestTint = lerpColor((0.40, 0.88, 0.92), (0.55, 0.42, 0.52), dusk)
        for band in 0..<7 {
            let f = pow(Double(band + 1) / 7.5, 1.55)
            let baseY = horizonY + seaDepth * f
            let amp = 1.5 + 5.5 * f
            let freq = 3.5 - 1.4 * f
            let dir = band.isMultiple(of: 2) ? 1.0 : -1.0
            var wave = Path()
            let steps = 80
            for step in 0...steps {
                let u = Double(step) / Double(steps)
                let x = u * w
                let y = baseY
                    + amp * sin(u * 2 * .pi * freq + dir * time * 0.85 + Double(band) * 1.3)
                    + amp * 0.4 * sin(u * 2 * .pi * (freq * 2.3) - dir * time * 1.2 + Double(band))
                if step == 0 { wave.move(to: CGPoint(x: x, y: y)) } else { wave.addLine(to: CGPoint(x: x, y: y)) }
            }
            context.stroke(
                wave,
                with: .color(crestTint.opacity(0.15 + 0.10 * (1 - f))),
                style: StrokeStyle(lineWidth: 1.2 + 2.2 * f, lineCap: .round)
            )
        }

        // Shimmering sun-path ribbons on the water below the sun.
        let sun = sunPosition(w: w, h: h, horizonY: horizonY)
        let glitterColor = lerpColor((1.0, 0.97, 0.78), (1.0, 0.66, 0.32), dusk)
        for row in 0..<20 {
            let f = Double(row) / 19.0
            let y = horizonY + 4 + pow(f, 1.45) * (seaDepth * 0.82)
            let spread = (16 + 135 * f) * (w / 1440.0 * 0.6 + 0.4)
            let drift = sin(time * 2.1 + Double(row) * 1.9) * spread * 0.28
            let segW = (14 + 50 * f) * (0.65 + 0.35 * cos(time * 2.9 + Double(row) * 2.7))
            let rect = CGRect(x: sun.x + drift - segW / 2, y: y, width: segW, height: 1.6 + 2.2 * f)
            context.fill(
                Path(roundedRect: rect, cornerRadius: 2),
                with: .color(glitterColor.opacity((0.52 - 0.34 * f)))
            )
        }
    }

    private func drawHorizonVessel(in context: inout GraphicsContext, w: Double, h: Double, horizonY: Double, scene: Vignette) {
        if scene.act == .waving || urgent || inProgress {
            let progress = time == 0 ? 0.5 : (inProgress ? 0.5 + 0.08 * sin(time * 0.35) : scene.into / Self.stretchDuration)
            let x = w * (0.84 - 0.16 * progress)
            let s = min(w, h) * (inProgress ? 0.086 : 0.070)
            drawSteamer(in: &context, at: CGPoint(x: x, y: horizonY + s * 0.08), scale: s)
        } else if scene.act == .pacing || time == 0 {
            let frac = time == 0 ? 0.30 : scene.into / Self.stretchDuration
            let x = time == 0 ? w * 0.20 : w * (0.60 + 0.14 * frac)
            let s = min(w, h) * 0.038
            var boat = context
            boat.translateBy(x: x, y: horizonY)
            var hull = Path()
            hull.move(to: CGPoint(x: -s * 0.55, y: -s * 0.08))
            hull.addLine(to: CGPoint(x: s * 0.55, y: -s * 0.08))
            hull.addLine(to: CGPoint(x: s * 0.38, y: s * 0.08))
            hull.addLine(to: CGPoint(x: -s * 0.42, y: s * 0.08))
            hull.closeSubpath()
            boat.fill(hull, with: .color(rgb(0.22, 0.28, 0.38)))

            let sailTint = lerpColor((0.99, 0.98, 0.96), (1.0, 0.82, 0.68), dusk)
            var mainSail = Path()
            mainSail.move(to: CGPoint(x: -s * 0.04, y: -s * 0.12))
            mainSail.addLine(to: CGPoint(x: -s * 0.04, y: -s * 1.15))
            mainSail.addQuadCurve(to: CGPoint(x: -s * 0.48, y: -s * 0.14), control: CGPoint(x: -s * 0.34, y: -s * 0.62))
            mainSail.closeSubpath()
            boat.fill(mainSail, with: .color(sailTint))

            var jib = Path()
            jib.move(to: CGPoint(x: 0.02 * s, y: -s * 0.12))
            jib.addLine(to: CGPoint(x: -s * 0.02, y: -s * 0.98))
            jib.addQuadCurve(to: CGPoint(x: s * 0.44, y: -s * 0.14), control: CGPoint(x: s * 0.28, y: -s * 0.50))
            jib.closeSubpath()
            boat.fill(jib, with: .color(sailTint.opacity(0.92)))
        }
    }

    private func drawSteamer(in context: inout GraphicsContext, at pos: CGPoint, scale s: Double) {
        var ship = context
        ship.translateBy(x: pos.x, y: pos.y + 1.5 * sin(time * 1.6))

        for i in 0..<5 {
            let f = wrap(time * 0.45 + Double(i) / 5.0, 1)
            let px = s * (0.06 + f * 0.85)
            let py = -s * (0.68 + f * 0.48)
            let r = s * (0.07 + f * 0.14)
            ship.fill(
                Path(ellipseIn: CGRect(x: px - r, y: py - r, width: r * 2, height: r * 1.5)),
                with: .color(rgb(0.88, 0.90, 0.94).opacity(0.42 * (1 - f)))
            )
        }

        var funnel = Path()
        funnel.move(to: CGPoint(x: -s * 0.04, y: -s * 0.36))
        funnel.addLine(to: CGPoint(x: 0.0, y: -s * 0.64))
        funnel.addLine(to: CGPoint(x: s * 0.16, y: -s * 0.64))
        funnel.addLine(to: CGPoint(x: s * 0.12, y: -s * 0.36))
        funnel.closeSubpath()
        ship.fill(funnel, with: .color(rgb(0.82, 0.22, 0.18)))
        ship.fill(Path(CGRect(x: -s * 0.005, y: -s * 0.64, width: s * 0.165, height: s * 0.08)), with: .color(rgb(0.14, 0.15, 0.18)))

        let cabin = Path(roundedRect: CGRect(x: -s * 0.34, y: -s * 0.38, width: s * 0.68, height: s * 0.22), cornerRadius: s * 0.03)
        ship.fill(cabin, with: .color(rgb(0.95, 0.96, 0.98)))

        var hull = Path()
        hull.move(to: CGPoint(x: -s * 0.72, y: -s * 0.20))
        hull.addLine(to: CGPoint(x: s * 0.62, y: -s * 0.16))
        hull.addLine(to: CGPoint(x: s * 0.52, y: s * 0.06))
        hull.addLine(to: CGPoint(x: -s * 0.56, y: s * 0.06))
        hull.closeSubpath()
        ship.fill(hull, with: .color(rgb(0.12, 0.18, 0.28)))

        let lightGlow = rgb(1.0, 0.86, 0.42).opacity(0.45 + 0.55 * dusk)
        for p in -2...2 {
            let px = Double(p) * s * 0.16
            let r = s * 0.026
            ship.fill(Path(ellipseIn: CGRect(x: px - r, y: -s * 0.10 - r, width: r * 2, height: r * 2)), with: .color(lightGlow))
        }

        var wake = Path()
        wake.move(to: CGPoint(x: -s * 0.62, y: s * 0.05))
        wake.addLine(to: CGPoint(x: s * 0.70, y: s * 0.07))
        ship.stroke(wake, with: .color(.white.opacity(0.65)), style: StrokeStyle(lineWidth: max(1.5, s * 0.04), lineCap: .round))
    }

    private func drawSharkFin(in context: inout GraphicsContext, w: Double, h: Double, horizonY: Double, scene: Vignette) {
        guard time != 0, scene.act == .napping || scene.act == .campfire else { return }
        let u = scene.into / Self.stretchDuration
        guard u > 0.10, u < 0.90 else { return }
        let p = (u - 0.10) / 0.80
        let emerge = sin(.pi * min(p / 0.15, 1) * 0.5) * sin(.pi * min((1 - p) / 0.15, 1) * 0.5)
        let dir = scene.act == .napping ? 1.0 : -1.0
        let x = w * (dir > 0 ? (0.14 + 0.20 * p) : (0.86 - 0.20 * p))
        let y = horizonY + (h - horizonY) * 0.38 + 3 * sin(time * 2.4)
        let s = min(w, h) * 0.032 * emerge
        guard s > 1 else { return }

        var finCtx = context
        finCtx.translateBy(x: x, y: y)
        finCtx.scaleBy(x: dir, y: 1)

        // Swimming towards +x: a rounded leading edge at the front, the tip swept back and the
        // hollow trailing edge behind it.
        var fin = Path()
        fin.move(to: CGPoint(x: s * 0.7, y: s * 0.1))
        fin.addQuadCurve(to: CGPoint(x: -s * 0.35, y: -s * 1.15), control: CGPoint(x: s * 0.1, y: -s * 0.85))
        fin.addQuadCurve(to: CGPoint(x: -s * 0.55, y: s * 0.1), control: CGPoint(x: -s * 0.12, y: -s * 0.35))
        fin.closeSubpath()
        finCtx.fill(
            fin,
            with: .linearGradient(
                Gradient(colors: [rgb(0.38, 0.45, 0.52), rgb(0.18, 0.24, 0.30)]),
                startPoint: CGPoint(x: 0, y: -s), endPoint: CGPoint(x: 0, y: s * 0.1)
            )
        )

        var wake = Path()
        wake.move(to: CGPoint(x: -s * 1.25, y: s * 0.14))
        wake.addLine(to: CGPoint(x: s * 0.65, y: s * 0.08))
        finCtx.stroke(wake, with: .color(.white.opacity(0.58)), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
    }

    private func drawBottle(in context: inout GraphicsContext, w: Double, h: Double) {
        let bx = w * 0.16 + 8 * sin(time * 0.55 + 1.2)
        let by = h * 0.90 + 4 * sin(time * 1.8 + 0.4)
        let s = min(w, h) * 0.032

        let rippleW = s * (1.35 + 0.18 * sin(time * 2.2))
        context.stroke(
            Path(ellipseIn: CGRect(x: bx - rippleW, y: by - s * 0.12, width: rippleW * 2, height: s * 0.32)),
            with: .color(.white.opacity(0.32)),
            lineWidth: 1.2
        )

        var b = context
        b.translateBy(x: bx, y: by)
        b.rotate(by: .radians(-0.42 + 0.14 * sin(time * 1.6)))

        let note = Path(roundedRect: CGRect(x: -s * 0.36, y: -s * 0.10, width: s * 0.58, height: s * 0.18), cornerRadius: s * 0.05)
        b.fill(note, with: .color(rgb(0.95, 0.88, 0.70)))

        var glass = Path()
        glass.addRoundedRect(in: CGRect(x: -s * 0.52, y: -s * 0.22, width: s * 0.88, height: s * 0.44),
                             cornerSize: CGSize(width: s * 0.16, height: s * 0.16))
        glass.addRoundedRect(in: CGRect(x: s * 0.30, y: -s * 0.10, width: s * 0.32, height: s * 0.20),
                             cornerSize: CGSize(width: s * 0.05, height: s * 0.05))
        b.fill(glass, with: .color(rgb(0.18, 0.68, 0.52).opacity(0.68)))
        b.stroke(glass, with: .color(rgb(0.75, 0.98, 0.88).opacity(0.65)), lineWidth: 1.1)

        b.fill(
            Path(roundedRect: CGRect(x: s * 0.58, y: -s * 0.08, width: s * 0.14, height: s * 0.16), cornerRadius: s * 0.03),
            with: .color(rgb(0.72, 0.50, 0.28))
        )
    }

    // MARK: - Island, Palm Tree & Castaway

    private func islandPath(islandX: Double, baseY: Double, halfW: Double, moundH: Double) -> Path {
        let crestY = baseY - moundH
        var sand = Path()
        sand.move(to: CGPoint(x: islandX - halfW, y: baseY))
        sand.addCurve(
            to: CGPoint(x: islandX - halfW * 0.10, y: crestY),
            control1: CGPoint(x: islandX - halfW * 0.92, y: baseY - moundH * 0.78),
            control2: CGPoint(x: islandX - halfW * 0.50, y: crestY - moundH * 0.04)
        )
        sand.addCurve(
            to: CGPoint(x: islandX + halfW, y: baseY),
            control1: CGPoint(x: islandX + halfW * 0.36, y: crestY + moundH * 0.02),
            control2: CGPoint(x: islandX + halfW * 0.92, y: baseY - moundH * 0.65)
        )
        sand.addQuadCurve(
            to: CGPoint(x: islandX - halfW, y: baseY),
            control: CGPoint(x: islandX, y: baseY + moundH * 0.36)
        )
        sand.closeSubpath()
        return sand
    }

    private func drawIslandAndCastaway(in context: inout GraphicsContext, w: Double, h: Double, scene: Vignette) {
        let islandX = w * 0.50
        let baseY = h * 0.89
        let halfW = min(w * 0.21, h * 0.33)
        let moundH = h * 0.090
        let crestY = baseY - moundH

        // 1. Glowing turquoise lagoon shallows around the sandbar.
        let shoalColor = lerpColor((0.12, 0.84, 0.82), (0.14, 0.42, 0.54), dusk)
        context.fill(
            Path(ellipseIn: CGRect(
                x: islandX - halfW * 1.52, y: baseY - moundH * 0.44,
                width: halfW * 3.04, height: moundH * 1.40
            )),
            with: .radialGradient(
                Gradient(stops: [
                    .init(color: shoalColor.opacity(0.68), location: 0.2),
                    .init(color: shoalColor.opacity(0.30), location: 0.65),
                    .init(color: shoalColor.opacity(0), location: 1.0),
                ]),
                center: CGPoint(x: islandX, y: baseY + moundH * 0.1),
                startRadius: halfW * 0.3,
                endRadius: halfW * 1.52
            )
        )

        // 2. Animated shore surf & lacy foam rings lapping the beach.
        for ring in 0..<2 {
            let cycle = time == 0 ? (ring == 0 ? 0.32 : 0.74) : wrap(time * 0.28 + Double(ring) * 0.5, 1)
            let expand = 1.02 + 0.20 * cycle
            let alpha = sin(.pi * cycle) * 0.65
            let rx = halfW * expand
            let ry = moundH * (0.34 + 0.14 * cycle)
            var surf = Path()
            let steps = 64
            for step in 0...steps {
                let a = Double(step) / Double(steps) * 2 * .pi
                let scallop = 1 + 0.025 * sin(a * 14 + Double(ring) * 2)
                let px = islandX + cos(a) * rx * scallop
                let py = baseY + moundH * 0.06 + sin(a) * ry * scallop
                if step == 0 { surf.move(to: CGPoint(x: px, y: py)) } else { surf.addLine(to: CGPoint(x: px, y: py)) }
            }
            surf.closeSubpath()
            context.stroke(surf, with: .color(.white.opacity(alpha)), style: StrokeStyle(lineWidth: 2.4 + 2.4 * (1 - cycle)))
        }

        // 3. Seamless wet-sand shoreline rim + sculpted golden sandbar mound.
        let wetSand = lerpColor((0.75, 0.56, 0.33), (0.45, 0.30, 0.22), dusk)
        let wetRim = islandPath(islandX: islandX, baseY: baseY + moundH * 0.06, halfW: halfW * 1.035, moundH: moundH * 0.96)
        context.fill(wetRim, with: .color(wetSand))

        let sand = islandPath(islandX: islandX, baseY: baseY, halfW: halfW, moundH: moundH)
        let sandLight = lerpColor((0.99, 0.91, 0.65), (0.86, 0.56, 0.34), dusk)
        let sandMid = lerpColor((0.93, 0.77, 0.47), (0.64, 0.39, 0.26), dusk)
        let sandShade = lerpColor((0.79, 0.61, 0.35), (0.44, 0.26, 0.20), dusk)
        context.fill(
            sand,
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: sandLight, location: 0),
                    .init(color: sandMid, location: 0.58),
                    .init(color: sandShade, location: 1),
                ]),
                startPoint: CGPoint(x: islandX + halfW * 0.4, y: crestY),
                endPoint: CGPoint(x: islandX - halfW * 0.5, y: baseY + moundH * 0.25)
            )
        )

        // Cast shadow of the palm across the sand.
        context.fill(
            Path(ellipseIn: CGRect(
                x: islandX - halfW * 0.76, y: baseY - moundH * 0.58,
                width: halfW * 0.78, height: moundH * 0.32
            )),
            with: .color(rgb(0.32, 0.22, 0.12).opacity(0.20))
        )

        // 4. Curved segmented coconut palm tree arching gracefully to the left of the text.
        let palmBase = CGPoint(x: islandX - halfW * 0.50, y: baseY - moundH * 0.52)
        let windSway = time == 0 ? 0 : sin(time * 1.15) * min(w, h) * 0.009
        let palmCrown = CGPoint(
            x: islandX - halfW * 0.86 + windSway,
            y: baseY - min(h * 0.35, halfW * 1.26)
        )
        let rootSand = lerpColor((0.83, 0.65, 0.38), (0.50, 0.30, 0.22), dusk)
        drawPalmTree(in: &context, base: palmBase, crown: palmCrown, scale: min(w, h), sandColor: rootSand, scene: scene)

        // Shore boulders, fallen coconuts, driftwood, and conch shell.
        drawIslandProps(in: &context, islandX: islandX, baseY: baseY, halfW: halfW, moundH: moundH, palmBase: palmBase)

        // 5. Act-specific props + Johnny Castaway!
        let unit = min(w, h) * 0.122
        drawActAndJohnny(
            in: &context,
            islandX: islandX,
            crestY: crestY,
            baseY: baseY,
            halfW: halfW,
            moundH: moundH,
            palmBase: palmBase,
            palmCrown: palmCrown,
            unit: unit,
            scene: scene
        )
    }

    private func drawIslandProps(
        in context: inout GraphicsContext,
        islandX: Double,
        baseY: Double,
        halfW: Double,
        moundH: Double,
        palmBase: CGPoint
    ) {
        let rockDark = lerpColor((0.36, 0.34, 0.32), (0.22, 0.18, 0.20), dusk)
        let rockLight = lerpColor((0.58, 0.55, 0.50), (0.42, 0.32, 0.30), dusk)

        for (dx, dy, rw, rh) in [(-0.78, -0.16, 0.13, 0.24), (-0.68, -0.10, 0.09, 0.18), (-0.84, -0.07, 0.07, 0.14)] {
            let rect = CGRect(
                x: islandX + dx * halfW - rw * halfW,
                y: baseY + dy * moundH - rh * moundH,
                width: rw * halfW * 2,
                height: rh * moundH * 2
            )
            context.fill(
                Path(ellipseIn: rect),
                with: .linearGradient(
                    Gradient(colors: [rockLight, rockDark]),
                    startPoint: CGPoint(x: rect.midX, y: rect.minY),
                    endPoint: CGPoint(x: rect.midX, y: rect.maxY)
                )
            )
        }

        // Two fallen coconuts nestled near the base of the palm trunk.
        let cr = moundH * 0.12
        for (ox, oy) in [(0.16, 0.06), (0.30, 0.11)] {
            let cx = palmBase.x + ox * halfW * 0.35
            let cy = palmBase.y + oy * moundH
            context.fill(
                Path(ellipseIn: CGRect(x: cx - cr, y: cy - cr * 0.9, width: cr * 2, height: cr * 1.8)),
                with: .radialGradient(
                    Gradient(colors: [rgb(0.54, 0.35, 0.18), rgb(0.28, 0.16, 0.08)]),
                    center: CGPoint(x: cx + cr * 0.25, y: cy - cr * 0.25),
                    startRadius: 0,
                    endRadius: cr * 1.2
                )
            )
        }

        // Weathered driftwood log near the front beach.
        var logCtx = context
        logCtx.translateBy(x: islandX - halfW * 0.12, y: baseY - moundH * 0.11)
        logCtx.rotate(by: .radians(0.14))
        let logRect = CGRect(x: -halfW * 0.12, y: -moundH * 0.055, width: halfW * 0.24, height: moundH * 0.11)
        logCtx.fill(
            Path(roundedRect: logRect, cornerRadius: moundH * 0.055),
            with: .linearGradient(
                Gradient(colors: [rgb(0.68, 0.56, 0.42), rgb(0.44, 0.34, 0.24)]),
                startPoint: CGPoint(x: 0, y: logRect.minY),
                endPoint: CGPoint(x: 0, y: logRect.maxY)
            )
        )

        // Rosy conch shell on the right sand.
        let sx = islandX + halfW * 0.54
        let sy = baseY - moundH * 0.10
        let sr = moundH * 0.085
        context.fill(
            Path(ellipseIn: CGRect(x: sx - sr * 1.3, y: sy - sr, width: sr * 2.6, height: sr * 1.9)),
            with: .radialGradient(
                Gradient(colors: [rgb(1.0, 0.78, 0.74), rgb(0.86, 0.48, 0.46)]),
                center: CGPoint(x: sx, y: sy), startRadius: 0, endRadius: sr * 1.4
            )
        )
    }

    // MARK: - Coconut Palm Tree

    private func drawPalmTree(
        in context: inout GraphicsContext,
        base: CGPoint,
        crown: CGPoint,
        scale: Double,
        sandColor: Color,
        scene: Vignette
    ) {
        let spanY = base.y - crown.y
        let ctrl1 = CGPoint(x: base.x - spanY * 0.34, y: base.y - spanY * 0.35)
        let ctrl2 = CGPoint(x: crown.x - spanY * 0.14, y: crown.y + spanY * 0.35)

        func trunkPoint(_ t: Double) -> CGPoint {
            cubicBezier(t, p0: base, p1: ctrl1, p2: ctrl2, p3: crown)
        }

        let barkSun = lerpColor((0.68, 0.50, 0.31), (0.50, 0.32, 0.22), dusk)
        let barkMid = lerpColor((0.48, 0.34, 0.21), (0.32, 0.20, 0.15), dusk)
        let barkShade = lerpColor((0.30, 0.20, 0.13), (0.18, 0.11, 0.10), dusk)

        let segments = 18
        let baseHalfW = scale * 0.021
        let topHalfW = scale * 0.0085
        for i in 0..<segments {
            let t0 = Double(i) / Double(segments)
            let t1 = Double(i + 1) / Double(segments) + 0.012
            let p0 = trunkPoint(t0)
            let p1 = trunkPoint(min(t1, 1))
            let dx = p1.x - p0.x
            let dy = p1.y - p0.y
            let len = max(hypot(dx, dy), 0.001)
            let nx = -dy / len
            let ny = dx / len

            let flare = i == 0 ? 1.24 : 1.0
            let w0 = (baseHalfW + (topHalfW - baseHalfW) * t0) * flare
            let w1 = (baseHalfW + (topHalfW - baseHalfW) * min(t1, 1)) * 1.09

            var seg = Path()
            seg.move(to: CGPoint(x: p0.x - nx * w0, y: p0.y - ny * w0))
            seg.addLine(to: CGPoint(x: p1.x - nx * w1, y: p1.y - ny * w1))
            seg.addQuadCurve(
                to: CGPoint(x: p1.x + nx * w1, y: p1.y + ny * w1),
                control: CGPoint(x: p1.x + dx * 0.15, y: p1.y + dy * 0.15)
            )
            seg.addLine(to: CGPoint(x: p0.x + nx * w0, y: p0.y + ny * w0))
            seg.closeSubpath()

            context.fill(
                seg,
                with: .linearGradient(
                    Gradient(stops: [
                        .init(color: barkShade, location: 0),
                        .init(color: barkMid, location: 0.48),
                        .init(color: barkSun, location: 1),
                    ]),
                    startPoint: CGPoint(x: p0.x - nx * w0, y: p0.y),
                    endPoint: CGPoint(x: p0.x + nx * w0, y: p0.y)
                )
            )
        }

        // Soft sand blend overlapping the base of the trunk so it sits planted in the dune.
        let moundCenter = CGPoint(x: base.x, y: base.y + baseHalfW * 0.15)
        context.fill(
            Path(ellipseIn: CGRect(
                x: moundCenter.x - baseHalfW * 1.8, y: moundCenter.y - baseHalfW * 0.55,
                width: baseHalfW * 3.6, height: baseHalfW * 1.1
            )),
            with: .radialGradient(
                Gradient(colors: [sandColor, sandColor.opacity(0)]),
                center: moundCenter,
                startRadius: baseHalfW * 0.5,
                endRadius: baseHalfW * 1.8
            )
        )

        // Back layer of shaded emerald palm frondsarching up and drooping down under gravity.
        let frondSpan = spanY * 0.56
        let backFronds: [(dirX: Double, riseY: Double, dropY: Double, length: Double)] = [
            (-0.92, -0.32, 0.52, 0.92),
            (-0.58, -0.68, 0.18, 0.88),
            (0.55, -0.70, 0.16, 0.88),
            (0.94, -0.30, 0.54, 0.94),
        ]
        for (idx, f) in backFronds.enumerated() {
            let sway = time == 0 ? 0 : 0.045 * sin(time * 1.6 + Double(idx) * 1.4)
            drawPalmFrond(
                in: &context,
                origin: crown,
                dirX: f.dirX + sway * 0.5,
                riseY: f.riseY,
                dropY: f.dropY + sway,
                length: frondSpan * f.length,
                lit: false
            )
        }

        // Cluster of coconuts tucked right beneath the crown.
        let cocoLight = lerpColor((0.58, 0.38, 0.19), (0.42, 0.24, 0.14), dusk)
        let cocoDark = lerpColor((0.28, 0.17, 0.08), (0.18, 0.10, 0.07), dusk)
        let cocoR = scale * 0.013
        let cocoOffsets: [(Double, Double)] = [(-0.95, 0.85), (0.95, 0.75), (0.0, 1.40)]
        for (idx, (ox, oy)) in cocoOffsets.enumerated() {
            if scene.act == .napping && idx == 1 && scene.into > 7.6 { continue }
            var wobble = 0.0
            if scene.act == .napping && idx == 1 && scene.into > 6.6 {
                wobble = sin((scene.into - 6.6) * 28) * cocoR * 0.45
            }
            let cx = crown.x + ox * cocoR + wobble
            let cy = crown.y + oy * cocoR
            let rect = CGRect(x: cx - cocoR, y: cy - cocoR, width: cocoR * 2, height: cocoR * 2.1)
            context.fill(
                Path(ellipseIn: rect),
                with: .radialGradient(
                    Gradient(colors: [cocoLight, cocoDark]),
                    center: CGPoint(x: cx + cocoR * 0.3, y: cy - cocoR * 0.3),
                    startRadius: 0,
                    endRadius: cocoR * 1.3
                )
            )
        }

        // Front layer of lush sunlit tropical fronds arching out and drooping gracefully downward.
        let frontFronds: [(dirX: Double, riseY: Double, dropY: Double, length: Double)] = [
            (-1.04, -0.08, 0.74, 0.98),
            (-0.84, -0.50, 0.34, 1.05),
            (-0.44, -0.78, -0.08, 0.94),
            (0.40, -0.80, -0.10, 0.94),
            (0.82, -0.52, 0.32, 1.05),
            (1.04, -0.08, 0.72, 1.00),
        ]
        for (idx, f) in frontFronds.enumerated() {
            let sway = time == 0 ? 0 : 0.055 * sin(time * 1.85 + Double(idx) * 1.15 + 0.5)
            drawPalmFrond(
                in: &context,
                origin: crown,
                dirX: f.dirX + sway * 0.5,
                riseY: f.riseY,
                dropY: f.dropY + sway,
                length: frondSpan * f.length,
                lit: true
            )
        }
    }

    /// Draws an arching coconut palm frond whose spine rises via `riseY` and droops downward under
    /// gravity at `dropY`, fringed with lush hanging tropical leaflets.
    private func drawPalmFrond(
        in context: inout GraphicsContext,
        origin: CGPoint,
        dirX: Double,
        riseY: Double,
        dropY: Double,
        length: Double,
        lit: Bool
    ) {
        let ctrl = CGPoint(
            x: origin.x + dirX * length * 0.52,
            y: origin.y + riseY * length * 0.52
        )
        let tip = CGPoint(
            x: origin.x + dirX * length,
            y: origin.y + dropY * length
        )

        let leafBase = lit
            ? lerpColor((0.20, 0.64, 0.25), (0.14, 0.34, 0.20), dusk)
            : lerpColor((0.09, 0.42, 0.22), (0.07, 0.20, 0.15), dusk)
        let leafTip = lit
            ? lerpColor((0.50, 0.82, 0.28), (0.32, 0.46, 0.22), dusk)
            : lerpColor((0.16, 0.52, 0.26), (0.11, 0.26, 0.17), dusk)

        let count = 16
        var leaflets = Path()
        for i in 1...count {
            let u = Double(i) / Double(count + 1)
            let p = quadBezier(u, p0: origin, p1: ctrl, p2: tip)
            let tangent = quadTangent(u, p0: origin, p1: ctrl, p2: tip)
            let tLen = max(hypot(tangent.x, tangent.y), 0.001)
            let tx = tangent.x / tLen
            let ty = tangent.y / tLen

            let env = sin(.pi * pow(u, 0.68))
            let bladeL = length * 0.30 * env
            let bladeW = bladeL * 0.22

            // Upper & lower pinnae, both pulled downward by gravity like real coconut palm blades.
            for side in [-1.0, 1.0] {
                let nx = -ty * side
                let ny = tx * side
                let dx = tx * 0.38 + nx * 0.55
                let dy = abs(ny) * 0.55 + 0.62 + ty * 0.25
                let dLen = max(hypot(dx, dy), 0.001)
                let end = CGPoint(x: p.x + dx / dLen * bladeL, y: p.y + dy / dLen * bladeL)
                let perpX = -dy / dLen
                let perpY = dx / dLen

                leaflets.move(to: p)
                leaflets.addQuadCurve(
                    to: end,
                    control: CGPoint(x: (p.x + end.x) / 2 + perpX * bladeW, y: (p.y + end.y) / 2 + perpY * bladeW)
                )
                leaflets.addQuadCurve(
                    to: p,
                    control: CGPoint(x: (p.x + end.x) / 2 - perpX * bladeW * 0.55, y: (p.y + end.y) / 2 - perpY * bladeW * 0.55)
                )
            }
        }

        context.fill(
            leaflets,
            with: .linearGradient(
                Gradient(colors: [leafBase, leafTip]),
                startPoint: origin,
                endPoint: tip
            )
        )

        var spine = Path()
        spine.move(to: origin)
        spine.addQuadCurve(to: tip, control: ctrl)
        let spineColor = lit
            ? lerpColor((0.56, 0.76, 0.30), (0.34, 0.42, 0.22), dusk)
            : lerpColor((0.14, 0.46, 0.22), (0.10, 0.24, 0.15), dusk)
        context.stroke(spine, with: .color(spineColor), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
    }

    // MARK: - Castaway Character & Vignettes

    private struct Pose {
        var footX: Double
        var groundY: Double
        var facing: Double = 1
        var crouch: Double = 0
        var torsoLean: Double = 0
        var headTilt: Double = 0
        var backThigh: Double = -0.12
        var backShin: Double = 0.08
        var frontThigh: Double = 0.14
        var frontShin: Double = -0.06
        var backUpperArm: Double = -0.2
        var backForearm: Double = 0.3
        var frontUpperArm: Double = 0.25
        var frontForearm: Double = 0.45
        var eyesClosed: Bool = false
        var mouthOpen: Bool = false
    }

    private func drawActAndJohnny(
        in context: inout GraphicsContext,
        islandX: Double,
        crestY: Double,
        baseY: Double,
        halfW: Double,
        moundH: Double,
        palmBase: CGPoint,
        palmCrown: CGPoint,
        unit u: Double,
        scene: Vignette
    ) {
        let t = scene.into

        switch scene.act {
        case .fishing:
            let bite = time != 0 && t > 5.2 && t < 10.6
            let tug = bite ? sin((t - 5.2) * 9.0) : 0
            let haul = time != 0 && t >= 8.4 && t < 11.4 ? clamp((t - 8.4) / 1.1) : 0
            let pose = Pose(
                footX: islandX + halfW * 0.30,
                groundY: baseY - moundH * 0.56,
                facing: 1,
                crouch: 0.06 + 0.05 * haul,
                torsoLean: bite ? -0.22 - 0.08 * tug : 0.14,
                headTilt: bite ? -0.05 : 0.10,
                backThigh: -0.18,
                backShin: 0.22,
                frontThigh: 0.28,
                frontShin: -0.20,
                backUpperArm: 0.72 + (bite ? 0.25 : 0),
                backForearm: 0.55,
                frontUpperArm: 0.88 + (bite ? 0.30 + 0.08 * tug : 0.03 * sin(time * 1.5)),
                frontForearm: 0.65,
                mouthOpen: bite
            )
            let hands = drawJohnny(in: &context, pose: pose, unit: u)
            drawFishingGear(in: &context, hand: hands.front, islandX: islandX, baseY: baseY, halfW: halfW, moundH: moundH, unit: u, scene: scene)

        case .pacing:
            let xOffset: Double
            let facing: Double
            let walking: Bool
            let scanning: Bool
            if t < 4.6 {
                xOffset = -0.16 + 0.50 * (t / 4.6)
                facing = 1
                walking = true
                scanning = false
            } else if t < 9.0 {
                xOffset = 0.34
                facing = 1
                walking = false
                scanning = true
            } else {
                xOffset = 0.34 - 0.50 * ((t - 9.0) / 5.0)
                facing = -1
                walking = true
                scanning = false
            }
            let stride = walking ? sin(t * 6.8) : 0
            let bob = walking ? abs(cos(t * 6.8)) * 0.04 : 0
            let ground = crestY + moundH * (0.20 + 0.32 * xOffset * xOffset)
            let pose = Pose(
                footX: islandX + halfW * xOffset,
                groundY: ground,
                facing: facing,
                crouch: bob,
                torsoLean: scanning ? 0.16 : 0.06,
                headTilt: scanning ? -0.12 : 0.04 * sin(t * 3),
                backThigh: walking ? -0.45 * stride : -0.14,
                backShin: walking ? max(0, 0.55 * stride) : 0.06,
                frontThigh: walking ? 0.45 * stride : 0.18,
                frontShin: walking ? max(0, -0.55 * stride) : -0.08,
                backUpperArm: walking ? 0.40 * stride : -0.22,
                backForearm: 0.35,
                frontUpperArm: scanning ? 1.85 : -0.40 * stride,
                frontForearm: scanning ? 1.35 : 0.40
            )
            _ = drawJohnny(in: &context, pose: pose, unit: u)

        case .napping:
            let bonked = t >= 8.35
            let startled = bonked ? exp(-max(t - 8.35, 0) * 1.6) : 0
            let breathe = sin(t * 2.0)
            let pose = Pose(
                footX: palmBase.x + u * 0.44,
                groundY: palmBase.y + u * 0.04,
                facing: 1,
                crouch: 0.32 - 0.14 * startled,
                torsoLean: bonked ? (0.12 - 0.25 * startled) : (-0.38 + 0.02 * breathe),
                headTilt: bonked ? -0.16 : 0.24,
                backThigh: 1.05,
                backShin: -1.25,
                frontThigh: 1.18,
                frontShin: -1.15,
                backUpperArm: bonked ? -2.25 : -0.35,
                backForearm: bonked ? -0.55 : 0.85,
                frontUpperArm: bonked ? 2.25 : 0.45,
                frontForearm: bonked ? 0.95 : 0.75,
                eyesClosed: !bonked,
                mouthOpen: bonked && t < 10.5
            )
            let hands = drawJohnny(in: &context, pose: pose, unit: u)
            drawNapEffects(in: &context, headTop: hands.headTop, palmCrown: palmCrown, groundY: pose.groundY, unit: u, into: t)

        case .campfire:
            let firePos = CGPoint(x: islandX + halfW * 0.24, y: baseY - moundH * 0.44)
            let fan = sin(t * 5.2)
            let pose = Pose(
                footX: islandX - halfW * 0.06,
                groundY: baseY - moundH * 0.50,
                facing: 1,
                crouch: 0.24,
                torsoLean: 0.28,
                headTilt: 0.12,
                backThigh: 0.55,
                backShin: -1.10,
                frontThigh: 0.85,
                frontShin: -1.20,
                backUpperArm: 0.75 + 0.22 * fan,
                backForearm: 0.55 + 0.25 * fan,
                frontUpperArm: 0.92 - 0.22 * fan,
                frontForearm: 0.65 - 0.20 * fan
            )
            _ = drawJohnny(in: &context, pose: pose, unit: u)
            drawCampfire(in: &context, at: firePos, scale: u * 0.50, blaze: 0.78)

        case .waving:
            let firePos = CGPoint(x: islandX + halfW * 0.36, y: baseY - moundH * 0.42)
            drawCampfire(in: &context, at: firePos, scale: u * 0.60, blaze: 1.15)

            // Wide V-wave overhead (back arm sweeps behind head, front arm sweeps ahead) so both
            // arms clearly wave in excitement!
            let waveCycle = sin(time * 8.5)
            let hop = max(0, sin(time * 4.25)) * u * 0.14
            let pose = Pose(
                footX: islandX + halfW * 0.02,
                groundY: crestY + moundH * 0.22 - hop,
                facing: 1,
                crouch: hop > 0.01 ? -0.04 : 0.05,
                torsoLean: -0.04 + 0.08 * sin(time * 4.25),
                headTilt: -0.20,
                backThigh: hop > 0.01 ? -0.28 : -0.16,
                backShin: hop > 0.01 ? 0.35 : 0.08,
                frontThigh: hop > 0.01 ? 0.32 : 0.20,
                frontShin: hop > 0.01 ? -0.28 : -0.08,
                backUpperArm: -2.42 + 0.36 * waveCycle,
                backForearm: -0.25 + 0.22 * waveCycle,
                frontUpperArm: 2.48 + 0.36 * waveCycle,
                frontForearm: 0.25 + 0.22 * waveCycle,
                mouthOpen: true
            )
            _ = drawJohnny(in: &context, pose: pose, unit: u)
        }
    }

    private func drawJohnny(
        in context: inout GraphicsContext,
        pose: Pose,
        unit u: Double
    ) -> (front: CGPoint, back: CGPoint, headTop: CGPoint) {
        let skin = lerpColor((0.86, 0.60, 0.40), (0.64, 0.40, 0.28), dusk)
        let skinShade = lerpColor((0.70, 0.45, 0.28), (0.48, 0.28, 0.20), dusk)
        let pants = lerpColor((0.20, 0.42, 0.64), (0.14, 0.26, 0.44), dusk)
        let pantsShade = lerpColor((0.13, 0.28, 0.46), (0.09, 0.17, 0.30), dusk)
        let vest = lerpColor((0.92, 0.87, 0.74), (0.68, 0.58, 0.50), dusk)
        let hair = lerpColor((0.30, 0.19, 0.11), (0.19, 0.12, 0.09), dusk)
        let beardHi = lerpColor((0.44, 0.29, 0.17), (0.28, 0.18, 0.12), dusk)

        context.fill(
            Path(ellipseIn: CGRect(x: pose.footX - u * 0.24, y: pose.groundY - u * 0.04, width: u * 0.48, height: u * 0.10)),
            with: .color(rgb(0.25, 0.16, 0.08).opacity(0.32))
        )

        var c = context
        c.translateBy(x: pose.footX, y: pose.groundY)
        c.scaleBy(x: pose.facing, y: 1)

        let hip = CGPoint(x: 0, y: -u * (0.46 - pose.crouch))
        let shoulder = CGPoint(
            x: hip.x + sin(pose.torsoLean) * u * 0.31,
            y: hip.y - cos(pose.torsoLean) * u * 0.31
        )
        let neck = CGPoint(
            x: shoulder.x + sin(pose.torsoLean) * u * 0.05,
            y: shoulder.y - cos(pose.torsoLean) * u * 0.05
        )

        func limbEnd(from origin: CGPoint, angle: Double, length: Double) -> CGPoint {
            CGPoint(x: origin.x + sin(angle) * length, y: origin.y + cos(angle) * length)
        }

        func drawLeg(origin: CGPoint, thighA: Double, shinA: Double, shaded: Bool) {
            let knee = limbEnd(from: origin, angle: thighA, length: u * 0.23)
            let ankle = limbEnd(from: knee, angle: thighA + shinA, length: u * 0.22)
            let skinTint = shaded ? skinShade : skin
            let denimTint = shaded ? pantsShade : pants

            var calf = Path()
            calf.move(to: knee)
            calf.addLine(to: ankle)
            c.stroke(calf, with: .color(skinTint), style: StrokeStyle(lineWidth: u * 0.075, lineCap: .round))

            var foot = Path()
            foot.move(to: ankle)
            foot.addLine(to: CGPoint(x: ankle.x + u * 0.09, y: ankle.y + u * 0.015))
            c.stroke(foot, with: .color(skinTint), style: StrokeStyle(lineWidth: u * 0.055, lineCap: .round))

            let cuffEnd = limbEnd(from: knee, angle: thighA + shinA, length: u * 0.055)
            var trouser = Path()
            trouser.move(to: origin)
            trouser.addLine(to: knee)
            trouser.addLine(to: cuffEnd)
            c.stroke(trouser, with: .color(denimTint), style: StrokeStyle(lineWidth: u * 0.115, lineCap: .round, lineJoin: .round))
        }

        func drawArm(origin: CGPoint, upperA: Double, foreA: Double, shaded: Bool) -> CGPoint {
            let elbow = limbEnd(from: origin, angle: upperA, length: u * 0.19)
            let hand = limbEnd(from: elbow, angle: upperA + foreA, length: u * 0.18)
            let armTint = shaded ? skinShade : skin
            var arm = Path()
            arm.move(to: origin)
            arm.addLine(to: elbow)
            arm.addLine(to: hand)
            c.stroke(arm, with: .color(armTint), style: StrokeStyle(lineWidth: u * 0.068, lineCap: .round, lineJoin: .round))
            c.fill(Path(ellipseIn: CGRect(x: hand.x - u * 0.038, y: hand.y - u * 0.038, width: u * 0.076, height: u * 0.076)),
                   with: .color(armTint))
            return hand
        }

        let backHandLocal = drawArm(
            origin: CGPoint(x: shoulder.x - u * 0.02, y: shoulder.y + u * 0.02),
            upperA: pose.backUpperArm,
            foreA: pose.backForearm,
            shaded: true
        )
        drawLeg(origin: CGPoint(x: hip.x - u * 0.03, y: hip.y), thighA: pose.backThigh, shinA: pose.backShin, shaded: true)

        c.fill(
            Path(ellipseIn: CGRect(x: hip.x - u * 0.10, y: hip.y - u * 0.06, width: u * 0.20, height: u * 0.13)),
            with: .color(pants)
        )

        var torsoCtx = c
        torsoCtx.translateBy(x: hip.x, y: hip.y)
        torsoCtx.rotate(by: .radians(pose.torsoLean))
        let torsoPath = Path(roundedRect: CGRect(x: -u * 0.095, y: -u * 0.32, width: u * 0.19, height: u * 0.33), cornerRadius: u * 0.08)
        torsoCtx.fill(
            torsoPath,
            with: .linearGradient(
                Gradient(colors: [skin, skinShade]),
                startPoint: CGPoint(x: u * 0.08, y: -u * 0.3),
                endPoint: CGPoint(x: -u * 0.09, y: 0)
            )
        )

        var scrap = Path()
        scrap.move(to: CGPoint(x: -u * 0.09, y: -u * 0.30))
        scrap.addLine(to: CGPoint(x: u * 0.04, y: -u * 0.30))
        scrap.addLine(to: CGPoint(x: u * 0.01, y: -u * 0.08))
        scrap.addLine(to: CGPoint(x: -u * 0.06, y: -u * 0.13))
        scrap.addLine(to: CGPoint(x: -u * 0.12 - u * 0.02 * sin(time * 3.1), y: -u * 0.06))
        scrap.closeSubpath()
        torsoCtx.fill(scrap, with: .color(vest))

        drawLeg(origin: CGPoint(x: hip.x + u * 0.02, y: hip.y), thighA: pose.frontThigh, shinA: pose.frontShin, shaded: false)

        let headCenter = CGPoint(
            x: neck.x + sin(pose.torsoLean + pose.headTilt) * u * 0.11,
            y: neck.y - cos(pose.torsoLean + pose.headTilt) * u * 0.11
        )
        var hCtx = c
        hCtx.translateBy(x: headCenter.x, y: headCenter.y)
        hCtx.rotate(by: .radians(pose.torsoLean * 0.5 + pose.headTilt))

        var mane = Path()
        for tuft in 0..<7 {
            let a = -2.8 + Double(tuft) * 0.42
            let r = u * (0.085 + 0.02 * Double(tuft % 2))
            let px = cos(a) * u * 0.08 - u * 0.02
            let py = sin(a) * u * 0.09 - u * 0.03
            mane.addEllipse(in: CGRect(x: px - r, y: py - r, width: r * 2, height: r * 1.6))
        }
        hCtx.fill(mane, with: .color(hair))

        let headR = u * 0.095
        hCtx.fill(
            Path(ellipseIn: CGRect(x: -headR * 0.9, y: -headR, width: headR * 1.85, height: headR * 2.0)),
            with: .color(skin)
        )
        hCtx.fill(
            Path(ellipseIn: CGRect(x: headR * 0.68, y: -headR * 0.18, width: headR * 0.55, height: headR * 0.42)),
            with: .color(lerpColor((0.90, 0.50, 0.36), (0.68, 0.35, 0.26), dusk))
        )

        let bandana = lerpColor((0.84, 0.18, 0.16), (0.64, 0.14, 0.15), dusk)
        hCtx.fill(
            Path(roundedRect: CGRect(x: -headR * 0.98, y: -headR * 0.68, width: headR * 1.92, height: headR * 0.34), cornerRadius: headR * 0.12),
            with: .color(bandana)
        )
        let flutter = u * 0.025 * sin(time * 4.2)
        var tails = Path()
        tails.move(to: CGPoint(x: -headR * 0.92, y: -headR * 0.52))
        tails.addQuadCurve(to: CGPoint(x: -headR * 1.75, y: -headR * 0.25 + flutter), control: CGPoint(x: -headR * 1.35, y: -headR * 0.55))
        tails.addLine(to: CGPoint(x: -headR * 1.55, y: -headR * 0.02 + flutter))
        tails.closeSubpath()
        hCtx.fill(tails, with: .color(bandana))

        if pose.eyesClosed {
            var lid = Path()
            lid.move(to: CGPoint(x: headR * 0.25, y: -headR * 0.16))
            lid.addQuadCurve(to: CGPoint(x: headR * 0.62, y: -headR * 0.16), control: CGPoint(x: headR * 0.44, y: -headR * 0.04))
            hCtx.stroke(lid, with: .color(hair), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
        } else {
            let eyeRect = CGRect(x: headR * 0.30, y: -headR * 0.28, width: headR * 0.32, height: headR * 0.32)
            hCtx.fill(Path(ellipseIn: eyeRect), with: .color(.white))
            hCtx.fill(Path(ellipseIn: CGRect(x: headR * 0.44, y: -headR * 0.22, width: headR * 0.16, height: headR * 0.18)), with: .color(.black))
        }

        var beard = Path()
        beard.addEllipse(in: CGRect(x: -headR * 0.65, y: headR * 0.05, width: headR * 1.75, height: headR * 1.45))
        beard.addEllipse(in: CGRect(x: -headR * 0.20, y: headR * 0.45, width: headR * 1.45, height: headR * 1.25))
        beard.addEllipse(in: CGRect(x: headR * 0.15, y: -headR * 0.02, width: headR * 0.95, height: headR * 0.65))
        hCtx.fill(
            beard,
            with: .linearGradient(
                Gradient(colors: [beardHi, hair]),
                startPoint: CGPoint(x: headR * 0.6, y: 0),
                endPoint: CGPoint(x: -headR * 0.4, y: headR * 1.6)
            )
        )
        if pose.mouthOpen {
            hCtx.fill(
                Path(ellipseIn: CGRect(x: headR * 0.35, y: headR * 0.22, width: headR * 0.40, height: headR * 0.32)),
                with: .color(rgb(0.32, 0.08, 0.08))
            )
        }

        let frontHandLocal = drawArm(
            origin: CGPoint(x: shoulder.x + u * 0.02, y: shoulder.y + u * 0.02),
            upperA: pose.frontUpperArm,
            foreA: pose.frontForearm,
            shaded: false
        )

        func toWorld(_ local: CGPoint) -> CGPoint {
            CGPoint(x: pose.footX + local.x * pose.facing, y: pose.groundY + local.y)
        }

        return (
            front: toWorld(frontHandLocal),
            back: toWorld(backHandLocal),
            headTop: toWorld(CGPoint(x: headCenter.x, y: headCenter.y - headR * 1.25))
        )
    }

    // MARK: - Act Props (Fishing Rod, Coconut Bonk, Campfire)

    private func drawFishingGear(
        in context: inout GraphicsContext,
        hand: CGPoint,
        islandX: Double,
        baseY: Double,
        halfW: Double,
        moundH: Double,
        unit u: Double,
        scene: Vignette
    ) {
        let t = scene.into
        let bite = time != 0 && t > 5.2 && t < 10.6
        let bend = bite ? u * (0.20 + 0.06 * sin((t - 5.2) * 9.0)) : u * 0.05
        let butt = CGPoint(x: hand.x - u * 0.10, y: hand.y + u * 0.08)
        let tip = CGPoint(x: hand.x + u * 1.05, y: hand.y - u * 0.70 + bend)
        let mid = CGPoint(x: (butt.x + tip.x) / 2, y: (butt.y + tip.y) / 2 - u * 0.16)

        var rod = Path()
        rod.move(to: butt)
        rod.addQuadCurve(to: tip, control: mid)
        context.stroke(
            rod,
            with: .color(lerpColor((0.78, 0.62, 0.28), (0.52, 0.38, 0.18), dusk)),
            style: StrokeStyle(lineWidth: 3.2, lineCap: .round)
        )

        let waterSpot = CGPoint(
            x: islandX + halfW * 1.36,
            y: baseY + moundH * 0.02 + (bite ? 5 * sin(t * 14) : 2.5 * sin(time * 2.1))
        )

        let catchArc: Double? = (time != 0 && t >= 8.6 && t <= 11.2) ? (t - 8.6) / 2.6 : nil
        let lineEnd: CGPoint
        if let p = catchArc {
            lineEnd = CGPoint(
                x: waterSpot.x - (waterSpot.x - (islandX + halfW * 0.62)) * p,
                y: waterSpot.y - sin(.pi * p) * u * 0.95
            )
        } else {
            lineEnd = waterSpot
        }

        var line = Path()
        line.move(to: tip)
        line.addQuadCurve(
            to: lineEnd,
            control: CGPoint(x: (tip.x + lineEnd.x) / 2, y: max(tip.y, lineEnd.y) - (bite ? u * 0.25 : u * 0.02))
        )
        context.stroke(line, with: .color(.white.opacity(0.65)), lineWidth: 1.1)

        if catchArc != nil {
            var fish = context
            fish.translateBy(x: lineEnd.x, y: lineEnd.y)
            fish.rotate(by: .radians(0.4 * sin(time * 18)))
            let fs = u * 0.22
            fish.fill(
                Path(ellipseIn: CGRect(x: -fs * 0.5, y: -fs * 0.26, width: fs, height: fs * 0.52)),
                with: .linearGradient(
                    Gradient(colors: [rgb(0.45, 0.88, 0.95), rgb(0.88, 0.95, 1.0)]),
                    startPoint: CGPoint(x: 0, y: -fs * 0.26), endPoint: CGPoint(x: 0, y: fs * 0.26)
                )
            )
            var tail = Path()
            tail.move(to: CGPoint(x: -fs * 0.45, y: 0))
            tail.addLine(to: CGPoint(x: -fs * 0.78, y: -fs * 0.24))
            tail.addLine(to: CGPoint(x: -fs * 0.78, y: fs * 0.24))
            tail.closeSubpath()
            fish.fill(tail, with: .color(rgb(0.32, 0.74, 0.88)))
        } else {
            let rippleR = u * (bite ? 0.16 + 0.10 * abs(sin(t * 10)) : 0.12 + 0.03 * sin(time * 2))
            context.stroke(
                Path(ellipseIn: CGRect(x: waterSpot.x - rippleR, y: waterSpot.y - rippleR * 0.28, width: rippleR * 2, height: rippleR * 0.56)),
                with: .color(.white.opacity(bite ? 0.65 : 0.35)),
                lineWidth: 1.3
            )
            let br = u * 0.046
            context.fill(Path(ellipseIn: CGRect(x: waterSpot.x - br, y: waterSpot.y - br, width: br * 2, height: br * 2)), with: .color(.white))
            context.fill(Path(ellipseIn: CGRect(x: waterSpot.x - br, y: waterSpot.y - br, width: br * 2, height: br * 1.1)), with: .color(rgb(0.92, 0.20, 0.18)))
        }
    }

    private func drawNapEffects(
        in context: inout GraphicsContext,
        headTop: CGPoint,
        palmCrown: CGPoint,
        groundY: Double,
        unit u: Double,
        into t: Double
    ) {
        if t < 8.35 {
            for i in 0..<3 {
                let f = wrap(t * 0.38 + Double(i) / 3.0, 1)
                let zx = headTop.x + u * (0.10 + 0.28 * f) + 4 * sin(t * 2 + Double(i))
                let zy = headTop.y - u * (0.08 + 0.55 * f)
                let sz = u * (0.06 + 0.05 * f)
                var zPath = Path()
                zPath.move(to: CGPoint(x: zx - sz / 2, y: zy - sz / 2))
                zPath.addLine(to: CGPoint(x: zx + sz / 2, y: zy - sz / 2))
                zPath.addLine(to: CGPoint(x: zx - sz / 2, y: zy + sz / 2))
                zPath.addLine(to: CGPoint(x: zx + sz / 2, y: zy + sz / 2))
                context.stroke(
                    zPath,
                    with: .color(.white.opacity(0.75 * sin(.pi * f))),
                    style: StrokeStyle(lineWidth: 2.0, lineCap: .round, lineJoin: .round)
                )
            }
        }

        guard t > 7.6 else { return }
        let r = u * 0.11
        let start = CGPoint(x: palmCrown.x + r * 0.9, y: palmCrown.y + r * 0.7)
        let pos: CGPoint
        if t < 8.35 {
            let p = (t - 7.6) / 0.75
            pos = CGPoint(
                x: start.x + (headTop.x - start.x) * p,
                y: start.y + (headTop.y - start.y) * p * p
            )
        } else {
            let b = min((t - 8.35) / 1.4, 1)
            let arc = b < 0.65 ? sin(.pi * b / 0.65) * u * 0.36 : sin(.pi * (b - 0.65) / 0.35) * u * 0.08
            let restY = groundY - r * 0.6
            let base = headTop.y + (restY - headTop.y) * min(b / 0.65, 1)
            pos = CGPoint(x: headTop.x + u * 0.55 * b, y: base - arc)
        }
        context.fill(
            Path(ellipseIn: CGRect(x: pos.x - r, y: pos.y - r, width: r * 2, height: r * 2)),
            with: .radialGradient(
                Gradient(colors: [rgb(0.56, 0.36, 0.18), rgb(0.26, 0.15, 0.08)]),
                center: CGPoint(x: pos.x + r * 0.25, y: pos.y - r * 0.25),
                startRadius: 0,
                endRadius: r * 1.25
            )
        )

        if t >= 8.35 && t < 9.1 {
            let burst = (t - 8.35) / 0.75
            for k in 0..<5 {
                let a = Double(k) * 2 * .pi / 5 - 0.4
                let dist = u * (0.10 + 0.24 * burst)
                let p1 = CGPoint(x: headTop.x + cos(a) * dist * 0.55, y: headTop.y + sin(a) * dist * 0.55)
                let p2 = CGPoint(x: headTop.x + cos(a) * dist, y: headTop.y + sin(a) * dist)
                var ray = Path()
                ray.move(to: p1)
                ray.addLine(to: p2)
                context.stroke(ray, with: .color(rgb(1.0, 0.90, 0.35).opacity(1 - burst)), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
            }
        }
    }

    private func drawCampfire(in context: inout GraphicsContext, at pos: CGPoint, scale s: Double, blaze: Double) {
        let glowR = s * 2.6 * blaze
        context.fill(
            Path(ellipseIn: CGRect(x: pos.x - glowR, y: pos.y - glowR * 0.45, width: glowR * 2, height: glowR * 0.9)),
            with: .radialGradient(
                Gradient(colors: [rgb(1.0, 0.58, 0.16).opacity(0.40), rgb(1.0, 0.45, 0.10).opacity(0)]),
                center: pos, startRadius: 0, endRadius: glowR
            )
        )

        for i in 0..<8 {
            let f = wrap(time * 0.28 + Double(i) / 8.0, 1)
            let sx = pos.x + s * (0.15 + 1.8 * pow(f, 1.3)) + 6 * sin(time * 1.5 + Double(i))
            let sy = pos.y - s * (0.9 + 4.4 * f)
            let sr = s * (0.18 + 0.52 * f) * blaze
            let smokeTint = lerpColor((0.85, 0.86, 0.88), (0.52, 0.46, 0.54), dusk)
            context.fill(
                Path(ellipseIn: CGRect(x: sx - sr, y: sy - sr * 0.8, width: sr * 2, height: sr * 1.6)),
                with: .color(smokeTint.opacity(0.32 * (1 - f)))
            )
        }

        for angle in [-0.32, 0.32] {
            var log = context
            log.translateBy(x: pos.x, y: pos.y)
            log.rotate(by: .radians(angle))
            log.fill(
                Path(roundedRect: CGRect(x: -s * 0.55, y: -s * 0.09, width: s * 1.1, height: s * 0.18), cornerRadius: s * 0.08),
                with: .color(rgb(0.36, 0.22, 0.12))
            )
        }

        for tongue in 0..<3 {
            let offset = Double(tongue - 1) * s * 0.22
            let flicker = 0.82 + 0.24 * sin(time * 11 + Double(tongue) * 2.1)
            let fh = s * (0.85 + (tongue == 1 ? 0.30 : 0)) * blaze * flicker
            let fw = s * 0.34 * blaze
            let sway = s * 0.12 * sin(time * 7.5 + Double(tongue))
            var flame = Path()
            flame.move(to: CGPoint(x: pos.x + offset - fw, y: pos.y))
            flame.addQuadCurve(to: CGPoint(x: pos.x + offset + sway, y: pos.y - fh),
                               control: CGPoint(x: pos.x + offset - fw * 0.9, y: pos.y - fh * 0.55))
            flame.addQuadCurve(to: CGPoint(x: pos.x + offset + fw, y: pos.y),
                               control: CGPoint(x: pos.x + offset + fw * 0.9, y: pos.y - fh * 0.55))
            flame.closeSubpath()
            context.fill(
                flame,
                with: .linearGradient(
                    Gradient(colors: [rgb(1.0, 0.95, 0.45), rgb(1.0, 0.42, 0.10)]),
                    startPoint: CGPoint(x: pos.x, y: pos.y - fh),
                    endPoint: CGPoint(x: pos.x, y: pos.y)
                )
            )
        }
    }

    // MARK: - Math & Color Helpers

    private func clamp(_ v: Double) -> Double { min(max(v, 0), 1) }

    private func wrap(_ value: Double, _ span: Double) -> Double {
        let r = value.truncatingRemainder(dividingBy: span)
        return r < 0 ? r + span : r
    }

    private func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color {
        Color(red: r, green: g, blue: b)
    }

    private func lerpColor(_ a: (Double, Double, Double), _ b: (Double, Double, Double), _ f: Double) -> Color {
        let t = clamp(f)
        return Color(red: a.0 + (b.0 - a.0) * t, green: a.1 + (b.1 - a.1) * t, blue: a.2 + (b.2 - a.2) * t)
    }

    private func mixedSeed(_ a: UInt64, _ b: UInt64) -> UInt64 {
        var z = a &* 0x9E37_79B9_7F4A_7C15 &+ b &+ 0x632B_E59B_D9B4_E019
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        z ^= z >> 31
        return z == 0 ? 1 : z
    }

    private func quadBezier(_ t: Double, p0: CGPoint, p1: CGPoint, p2: CGPoint) -> CGPoint {
        let u = 1 - t
        return CGPoint(
            x: u * u * p0.x + 2 * u * t * p1.x + t * t * p2.x,
            y: u * u * p0.y + 2 * u * t * p1.y + t * t * p2.y
        )
    }

    private func quadTangent(_ t: Double, p0: CGPoint, p1: CGPoint, p2: CGPoint) -> CGPoint {
        let u = 1 - t
        return CGPoint(
            x: 2 * u * (p1.x - p0.x) + 2 * t * (p2.x - p1.x),
            y: 2 * u * (p1.y - p0.y) + 2 * t * (p2.y - p1.y)
        )
    }

    private func cubicBezier(_ t: Double, p0: CGPoint, p1: CGPoint, p2: CGPoint, p3: CGPoint) -> CGPoint {
        let u = 1 - t
        let uu = u * u
        let tt = t * t
        return CGPoint(
            x: uu * u * p0.x + 3 * uu * t * p1.x + 3 * u * tt * p2.x + tt * t * p3.x,
            y: uu * u * p0.y + 3 * uu * t * p1.y + 3 * u * tt * p2.y + tt * t * p3.y
        )
    }
}
