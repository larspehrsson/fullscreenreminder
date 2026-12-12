import SwiftUI
import EventKit

/// The meeting a reminder is for, for backgrounds that show its name or count down to it.
struct ReminderMeeting {
    let title: String
    let start: Date
    let end: Date?

    init(title: String, start: Date, end: Date?) {
        self.title = title
        self.start = start
        self.end = end
    }

    init(event: EKEvent) {
        let title = event.title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        self.title = title.isEmpty ? "Meeting" : title
        start = event.startDate
        end = event.endDate
    }

    /// How much of the wait is left: 1 when the reminder appeared, 0 at the start. The wait counts
    /// as at least a minute, so a reminder that appears just before the start still moves.
    func waitLeft(at now: Date, appeared: Date) -> Double {
        let total = max(start.timeIntervalSince(appeared), 60)
        return clamp01(start.timeIntervalSince(now) / total)
    }

    /// How much of the meeting is left once it has started: 1 at the start, 0 at the end.
    func meetingLeft(at now: Date) -> Double {
        guard let end, end > start else { return 0 }
        return clamp01(end.timeIntervalSince(now) / end.timeIntervalSince(start))
    }
}

/// Repeatable numbers in 0..<1 (xorshift), so a scene is laid out the same every time.
struct SeededRandom {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> Double {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return Double(state % 1_000_000) / 1_000_000
    }
}

private func clamp01(_ value: Double) -> Double { min(max(value, 0), 1) }

private func wrapped(_ value: Double, _ span: Double) -> Double {
    let r = value.truncatingRemainder(dividingBy: span)
    return r < 0 ? r + span : r
}

private func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(red: r, green: g, blue: b) }

/// `a` at 0, `b` at 1.
private func mix(_ a: (Double, Double, Double), _ b: (Double, Double, Double), _ f: Double) -> Color {
    rgb(a.0 + (b.0 - a.0) * f, a.1 + (b.1 - a.1) * f, a.2 + (b.2 - a.2) * f)
}

// MARK: - Coffee

struct CoffeeBackground: View {
    let meeting: ReminderMeeting
    /// When this reminder appeared, so the cup fills from then until the start.
    @State private var appeared = Date()

    var body: some View {
        AnimatedBackground(withClock: { t, _, now in
            CoffeeCup(
                time: t,
                // From a splash in the bottom to nearly the brim at the start.
                fill: 0.12 + 0.76 * (1 - meeting.waitLeft(at: now, appeared: appeared)),
                // Hot until the start, then cold over the first ten minutes.
                warmth: 1 - clamp01(now.timeIntervalSince(meeting.start) / 600)
            )
        })
    }
}

private struct CoffeeCup: View {
    let time: Double
    /// 0 empty ... 1 full.
    let fill: Double
    /// 1 hot ... 0 cold.
    let warmth: Double

    private static let bubbles: [(x: Double, y: Double, r: Double, speed: Double)] = {
        var random = SeededRandom(seed: 0xC0FF_EE01)
        return (0..<40).map { _ in (random.next(), random.next(), 1.5 + random.next() * 3, 0.01 + random.next() * 0.03) }
    }()

    var body: some View {
        Canvas { context, size in
            let w = size.width, h = size.height
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(
                Gradient(colors: [rgb(0.10, 0.06, 0.05), rgb(0.22, 0.14, 0.10)]),
                startPoint: .zero, endPoint: CGPoint(x: 0, y: h)
            ))

            let level = h * (1 - fill)
            let cold = 1 - warmth
            func surface(_ x: Double) -> Double {
                level + 6 * sin(x / w * 2 * .pi * 1.5 + time * 0.9) + 3 * sin(x / w * 2 * .pi * 3.7 - time * 1.3)
            }
            var liquid = Path()
            liquid.move(to: CGPoint(x: 0, y: h))
            for step in 0...100 {
                let x = w * Double(step) / 100
                liquid.addLine(to: CGPoint(x: x, y: surface(x)))
            }
            liquid.addLine(to: CGPoint(x: w, y: h))
            liquid.closeSubpath()
            context.fill(liquid, with: .linearGradient(
                Gradient(colors: [mix((0.42, 0.24, 0.12), (0.36, 0.29, 0.23), cold),
                                  mix((0.16, 0.08, 0.04), (0.20, 0.15, 0.12), cold)]),
                startPoint: CGPoint(x: 0, y: level), endPoint: CGPoint(x: 0, y: h)
            ))

            // Crema on top: a band along the surface, fading as the coffee cools.
            var crema = Path()
            crema.move(to: CGPoint(x: 0, y: surface(0)))
            for step in 0...100 {
                let x = w * Double(step) / 100
                crema.addLine(to: CGPoint(x: x, y: surface(x)))
            }
            for step in (0...100).reversed() {
                let x = w * Double(step) / 100
                crema.addLine(to: CGPoint(x: x, y: surface(x) + 16))
            }
            crema.closeSubpath()
            context.fill(crema, with: .color(rgb(0.80, 0.58, 0.34).opacity(0.25 + 0.55 * warmth)))

            // Bubbles drifting up through the coffee.
            let depth = h - level
            if depth > 40 {
                for bubble in Self.bubbles {
                    let y = h - wrapped(bubble.y + time * bubble.speed, 1) * (depth - 24)
                    let x = bubble.x * w + 4 * sin(time + bubble.x * 20)
                    let rect = CGRect(x: x - bubble.r, y: y - bubble.r, width: bubble.r * 2, height: bubble.r * 2)
                    context.stroke(Path(ellipseIn: rect), with: .color(.white.opacity(0.12)), lineWidth: 1)
                }
            }

            // Steam curling up from the surface while it is hot.
            guard warmth > 0 else { return }
            context.drawLayer { steam in
                steam.addFilter(.blur(radius: 12))
                let rise = min(h * 0.4, level + 20)
                for wisp in 0..<6 {
                    let base = w * (0.12 + 0.15 * Double(wisp))
                    let phase = Double(wisp) * 1.7
                    var previous = CGPoint(x: base, y: level)
                    for k in 1...16 {
                        let f = Double(k) / 16
                        let point = CGPoint(
                            x: base + (14 + 40 * f) * sin(phase + f * 5 - time * 1.1),
                            y: level - rise * f
                        )
                        var segment = Path()
                        segment.move(to: previous)
                        segment.addLine(to: point)
                        steam.stroke(segment, with: .color(.white.opacity(0.22 * warmth * (1 - f))),
                                     style: StrokeStyle(lineWidth: 18, lineCap: .round))
                        previous = point
                    }
                }
            }
        }
    }
}

// MARK: - Hourglass

struct HourglassBackground: View {
    let meeting: ReminderMeeting
    /// When this reminder appeared, so the sand runs from then until the start.
    @State private var appeared = Date()

    var body: some View {
        AnimatedBackground(withClock: { t, size, now in
            ZStack {
                LinearGradient(
                    colors: [rgb(0.06, 0.05, 0.12), rgb(0.15, 0.09, 0.15)],
                    startPoint: .top, endPoint: .bottom
                )
                Glow(color: rgb(1.0, 0.7, 0.35), opacity: 0.16, diameter: size.height * 1.1)
                    .position(x: size.width / 2, y: size.height / 2)
                Hourglass(state: state(at: now), time: t)
            }
        })
    }

    private func state(at now: Date) -> Hourglass.State {
        let sinceStart = now.timeIntervalSince(meeting.start)
        if sinceStart < 0 {
            return .init(sandLeft: meeting.waitLeft(at: now, appeared: appeared), turn: 0, inProgress: false)
        }
        // Turning over at the start, all the sand at the bottom; only if it was open to see it run.
        if sinceStart < Hourglass.turnSeconds && appeared < meeting.start {
            let p = sinceStart / Hourglass.turnSeconds
            return .init(sandLeft: 0, turn: p * p * (3 - 2 * p), inProgress: false)
        }
        return .init(sandLeft: meeting.meetingLeft(at: now), turn: 0, inProgress: true)
    }
}

private struct Hourglass: View {
    struct State {
        /// Share of the sand still in the top bulb.
        var sandLeft: Double
        /// 0 upright ... 1 turned over.
        var turn: Double
        var inProgress: Bool
    }

    static let turnSeconds = 1.5
    let state: State
    let time: Double

    var body: some View {
        Canvas { context, size in
            let height = size.height * 0.84
            let half = height / 2
            let capHeight = height * 0.04
            let bulb = half - capHeight  // Neck to cap.
            let widest = height * 0.25
            let neck = height * 0.012

            var ctx = context
            ctx.translateBy(x: size.width / 2, y: size.height / 2)
            ctx.rotate(by: .radians(.pi * state.turn))

            // Half the glass's width at u: 0 at the neck, 1 at a cap, rounding in at the cap.
            func halfWidth(_ u: Double) -> Double {
                let swell = pow(sin(min(max(u, 0), 1) * .pi / 2), 1.6)
                let shoulder = u > 0.85 ? 0.75 + 0.25 * sqrt(max(0, 1 - pow((u - 0.85) / 0.15, 2))) : 1
                return neck + (widest - neck) * swell * shoulder
            }

            // Area from the neck to u, to share the sand out between the bulbs.
            let steps = 200
            var area = [0.0]
            for i in 1...steps {
                area.append(area[i - 1] + 2 * halfWidth(Double(i) / Double(steps)) * bulb / Double(steps))
            }
            let sand = area[steps] * 0.8
            func u(forAreaFromNeck target: Double) -> Double {
                Double(area.firstIndex { $0 >= target } ?? steps) / Double(steps)
            }
            let topSand = sand * state.sandLeft
            let uTop = u(forAreaFromNeck: topSand)
            let uBottom = u(forAreaFromNeck: area[steps] - (sand - topSand))

            let sandColor = state.inProgress ? rgb(1.0, 0.42, 0.36) : rgb(0.98, 0.78, 0.42)
            let sandShade = state.inProgress ? rgb(0.75, 0.22, 0.2) : rgb(0.8, 0.56, 0.26)

            // The frame: caps top and bottom, joined by two posts.
            let wood = GraphicsContext.Shading.linearGradient(
                Gradient(colors: [rgb(0.5, 0.31, 0.17), rgb(0.3, 0.18, 0.1)]),
                startPoint: CGPoint(x: 0, y: -half), endPoint: CGPoint(x: 0, y: half)
            )
            for x in [-widest * 1.1, widest * 1.1] {
                ctx.fill(Path(roundedRect: CGRect(x: x - height * 0.008, y: -bulb, width: height * 0.016, height: bulb * 2),
                              cornerRadius: height * 0.008), with: wood)
            }

            // Sand in the top bulb, sitting on the neck with a dip where it drains.
            if topSand > 0 {
                var path = Path()
                path.move(to: CGPoint(x: 0, y: 0))
                for i in 0...40 {
                    let v = uTop * Double(i) / 40
                    path.addLine(to: CGPoint(x: -halfWidth(v), y: -v * bulb))
                }
                let w = halfWidth(uTop)
                path.addQuadCurve(to: CGPoint(x: w, y: -uTop * bulb),
                                  control: CGPoint(x: 0, y: -uTop * bulb + min(w * 0.5, uTop * bulb)))
                for i in (0...40).reversed() {
                    let v = uTop * Double(i) / 40
                    path.addLine(to: CGPoint(x: halfWidth(v), y: -v * bulb))
                }
                path.closeSubpath()
                ctx.fill(path, with: .linearGradient(Gradient(colors: [sandColor, sandShade]),
                                                     startPoint: CGPoint(x: 0, y: -uTop * bulb), endPoint: .zero))
            }

            // The pile in the bottom bulb, heaped in the middle.
            let mound = topSand < sand ? halfWidth(uBottom) * 0.35 : 0
            if topSand < sand {
                var path = Path()
                let w = halfWidth(uBottom)
                path.move(to: CGPoint(x: -w, y: uBottom * bulb))
                path.addQuadCurve(to: CGPoint(x: w, y: uBottom * bulb), control: CGPoint(x: 0, y: uBottom * bulb - 2 * mound))
                for i in 0...40 {
                    let v = uBottom + (1 - uBottom) * Double(i) / 40
                    path.addLine(to: CGPoint(x: halfWidth(v), y: v * bulb))
                }
                for i in (0...40).reversed() {
                    let v = uBottom + (1 - uBottom) * Double(i) / 40
                    path.addLine(to: CGPoint(x: -halfWidth(v), y: v * bulb))
                }
                path.closeSubpath()
                ctx.fill(path, with: .linearGradient(Gradient(colors: [sandColor, sandShade]),
                                                     startPoint: CGPoint(x: 0, y: uBottom * bulb - mound), endPoint: CGPoint(x: 0, y: bulb)))
            }

            // The falling stream, with grains running down it when the background moves.
            if state.sandLeft > 0 && state.sandLeft < 1 && state.turn == 0 {
                let bottom = uBottom * bulb - mound
                var stream = Path()
                stream.move(to: .zero)
                stream.addLine(to: CGPoint(x: 0, y: bottom))
                ctx.stroke(stream, with: .color(sandColor.opacity(0.8)), lineWidth: neck * 1.2)
                if time != 0 {
                    for i in 0..<14 {
                        let y = wrapped(time * 1.4 + Double(i) / 14, 1) * bottom
                        let r = neck * 0.9
                        ctx.fill(Path(ellipseIn: CGRect(x: -r, y: y - r, width: 2 * r, height: 2 * r)), with: .color(sandColor))
                    }
                }
            }

            // The glass, over the sand.
            var glass = Path()
            glass.move(to: CGPoint(x: -halfWidth(1), y: -bulb))
            for i in (0...80).reversed() { glass.addLine(to: CGPoint(x: -halfWidth(Double(i) / 80), y: -Double(i) / 80 * bulb)) }
            for i in 0...80 { glass.addLine(to: CGPoint(x: -halfWidth(Double(i) / 80), y: Double(i) / 80 * bulb)) }
            for i in (0...80).reversed() { glass.addLine(to: CGPoint(x: halfWidth(Double(i) / 80), y: Double(i) / 80 * bulb)) }
            for i in 0...80 { glass.addLine(to: CGPoint(x: halfWidth(Double(i) / 80), y: -Double(i) / 80 * bulb)) }
            glass.closeSubpath()
            ctx.fill(glass, with: .color(.white.opacity(0.05)))
            ctx.stroke(glass, with: .color(.white.opacity(0.45)), lineWidth: 3)
            // A shine down the left of each bulb.
            for sign in [-1.0, 1.0] {
                var shine = Path()
                for i in 0...20 {
                    let v = 0.3 + 0.5 * Double(i) / 20
                    let point = CGPoint(x: -halfWidth(v) * 0.8, y: sign * v * bulb)
                    if i == 0 { shine.move(to: point) } else { shine.addLine(to: point) }
                }
                ctx.stroke(shine, with: .color(.white.opacity(0.22)), style: StrokeStyle(lineWidth: 6, lineCap: .round))
            }

            for y in [-half, half - capHeight] {
                ctx.fill(Path(roundedRect: CGRect(x: -widest * 1.25, y: y, width: widest * 2.5, height: capHeight),
                              cornerRadius: capHeight * 0.35), with: wood)
            }
        }
    }
}

// MARK: - Starfield

struct StarfieldBackground: View {
    let meeting: ReminderMeeting

    var body: some View {
        AnimatedBackground { t, _ in
            ZStack {
                Color(red: 0.0, green: 0.0, blue: 0.03)
                Starfield(distance: distance(at: t), speed: speed(at: t))
            }
        }
    }

    // In depth units a second: cruising, then up to five times as fast as the start nears, keeping
    // the top speed once it is under way. Distance is the speed added up, so stars never jump.
    private static let cruise = 0.12
    private static let boost = 30.0
    private static let ease = 60.0

    private func secondsLeft(at time: Double) -> Double {
        meeting.start.timeIntervalSinceReferenceDate - time
    }

    private func speed(at time: Double) -> Double {
        guard time > 0 else { return Self.cruise }
        return Self.cruise + Self.boost / (max(secondsLeft(at: time), 0) + Self.ease)
    }

    private func distance(at time: Double) -> Double {
        guard time > 0 else { return 0 }
        let left = secondsLeft(at: time)
        if left >= 0 {
            return Self.cruise * time - Self.boost * log(left + Self.ease)
        }
        return Self.cruise * time - Self.boost * log(Self.ease) - left * Self.boost / Self.ease
    }
}

private struct Starfield: View {
    let distance: Double
    let speed: Double

    private static let stars: [(x: Double, y: Double, z: Double)] = {
        var random = SeededRandom(seed: 0x57A2_F1E1)
        return (0..<420).map { _ in (random.next() * 2 - 1, random.next() * 2 - 1, random.next()) }
    }()

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let scale = max(size.width, size.height) * 0.35
            let trail = min(speed * 0.08, 0.15)
            func project(_ x: Double, _ y: Double, _ z: Double) -> CGPoint {
                CGPoint(x: center.x + x / z * scale, y: center.y + y / z * scale)
            }
            for star in Self.stars {
                let z = 0.03 + 0.97 * wrapped(star.z - distance, 1)
                let head = project(star.x, star.y, z)
                guard head.x > -20, head.x < size.width + 20, head.y > -20, head.y < size.height + 20 else { continue }
                let near = 1 - z
                var streak = Path()
                streak.move(to: project(star.x, star.y, min(z + trail, 1)))
                streak.addLine(to: head)
                context.stroke(streak, with: .color(rgb(0.85, 0.92, 1.0).opacity(min(1, near * 1.3))),
                               style: StrokeStyle(lineWidth: 0.6 + near * 2.6, lineCap: .round))
            }
        }
    }
}

// MARK: - Fish tank

struct FishTankBackground: View {
    var body: some View {
        AnimatedBackground { t, _ in
            ZStack {
                LinearGradient(
                    colors: [rgb(0.10, 0.46, 0.66), rgb(0.04, 0.26, 0.45), rgb(0.02, 0.14, 0.28)],
                    startPoint: .top, endPoint: .bottom
                )
                FishTank(time: t)
            }
        }
    }
}

private struct FishTank: View {
    let time: Double

    private struct Fish {
        let x: Double, y: Double
        let size: Double
        let speed: Double      // Points a second
        let direction: Double  // 1 right, -1 left
        let color: (Double, Double, Double)
        let striped: Bool
        let phase: Double
    }

    private static let palette: [(Double, Double, Double)] = [
        (1.0, 0.55, 0.15), (1.0, 0.85, 0.2), (0.35, 0.65, 1.0), (1.0, 0.45, 0.6), (0.55, 0.9, 0.5), (0.75, 0.5, 1.0),
    ]

    private static let fish: [Fish] = {
        var random = SeededRandom(seed: 0xF15F_7A4C)
        return (0..<11).map { index in
            let depth = random.next()
            return Fish(
                x: random.next(), y: 0.28 + random.next() * 0.55,
                size: 35 + depth * 55, speed: 20 + depth * 30,
                direction: random.next() < 0.5 ? -1 : 1,
                color: palette[index % palette.count],
                // Orange ones stay plain: an orange fish with white stripes is a famous one.
                striped: index % palette.count != 0 && random.next() < 0.4,
                phase: random.next() * 2 * .pi
            )
        }
        .sorted { $0.size < $1.size }
    }()

    private static let weeds: [(x: Double, height: Double, phase: Double, dark: Bool)] = {
        var random = SeededRandom(seed: 0x5EA_00EED)
        return (0..<10).map { _ in (random.next(), 0.14 + random.next() * 0.22, random.next() * 6, random.next() < 0.5) }
    }()

    private static let bubbleColumns: [(x: Double, speed: Double)] = {
        var random = SeededRandom(seed: 0xB0BB_1E5)
        return (0..<5).map { _ in (0.05 + random.next() * 0.9, 0.05 + random.next() * 0.05) }
    }()

    var body: some View {
        Canvas { context, size in
            let w = size.width, h = size.height

            // Light coming down from the surface.
            for ray in 0..<4 {
                let x = w * (0.15 + 0.23 * Double(ray)) + 30 * sin(time * 0.2 + Double(ray))
                var path = Path()
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x + w * 0.06, y: 0))
                path.addLine(to: CGPoint(x: x + w * 0.18, y: h))
                path.addLine(to: CGPoint(x: x + w * 0.04, y: h))
                path.closeSubpath()
                context.fill(path, with: .linearGradient(
                    Gradient(colors: [.white.opacity(0.08), .white.opacity(0)]),
                    startPoint: .zero, endPoint: CGPoint(x: 0, y: h * 0.9)
                ))
            }

            // Sand along the bottom.
            let floor = h * 0.93
            var sand = Path()
            sand.move(to: CGPoint(x: 0, y: h))
            for step in 0...60 {
                let x = w * Double(step) / 60
                sand.addLine(to: CGPoint(x: x, y: floor + 6 * sin(x / w * 9) + 4 * sin(x / w * 23)))
            }
            sand.addLine(to: CGPoint(x: w, y: h))
            sand.closeSubpath()
            context.fill(sand, with: .linearGradient(
                Gradient(colors: [rgb(0.86, 0.77, 0.56), rgb(0.66, 0.56, 0.38)]),
                startPoint: CGPoint(x: 0, y: floor), endPoint: CGPoint(x: 0, y: h)
            ))

            // Swaying weed.
            for weed in Self.weeds {
                var path = Path()
                let base = CGPoint(x: weed.x * w, y: floor + 8)
                path.move(to: base)
                for k in 1...14 {
                    let f = Double(k) / 14
                    path.addLine(to: CGPoint(
                        x: base.x + 22 * pow(f, 1.5) * sin(time * 0.7 + weed.phase + f * 2.5),
                        y: base.y - weed.height * h * f
                    ))
                }
                context.stroke(path, with: .color(weed.dark ? rgb(0.1, 0.45, 0.25) : rgb(0.25, 0.62, 0.3)),
                               style: StrokeStyle(lineWidth: 9, lineCap: .round, lineJoin: .round))
            }

            for fish in Self.fish {
                let margin = fish.size * 1.2
                let span = w + 2 * margin
                let x = wrapped(fish.x * span + fish.direction * fish.speed * time, span) - margin
                let y = fish.y * h + 12 * sin(time * 0.5 + fish.phase)
                var local = context
                local.translateBy(x: x, y: y)
                local.scaleBy(x: fish.direction, y: 1)
                Self.drawFish(in: &local, size: fish.size, color: fish.color, striped: fish.striped,
                         wag: sin(time * (2 + fish.speed / 15) + fish.phase))
            }

            // Bubbles rising in a few columns.
            for column in Self.bubbleColumns {
                for i in 0..<8 {
                    let f = wrapped(Double(i) / 8 + time * column.speed, 1)
                    let r = 2.5 + 4 * f
                    let x = column.x * w + 5 * sin(time * 2 + Double(i))
                    let y = floor - f * floor
                    context.stroke(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)),
                                   with: .color(.white.opacity(0.5 * (1 - f * 0.6))), lineWidth: 1.2)
                }
            }
        }
    }

    /// A round cartoon fish facing right, centred on the origin, its tail wagging.
    static func drawFish(in context: inout GraphicsContext, size s: Double, color: (Double, Double, Double),
                          striped: Bool, wag: Double) {
        let main = rgb(color.0, color.1, color.2)
        let dark = rgb(color.0 * 0.7, color.1 * 0.7, color.2 * 0.7)

        var tail = context
        tail.translateBy(x: -s * 0.42, y: 0)
        tail.rotate(by: .radians(0.35 * wag))
        var fin = Path()
        fin.move(to: CGPoint(x: 0.04 * s, y: 0))
        fin.addLine(to: CGPoint(x: -0.34 * s, y: -0.3 * s))
        fin.addQuadCurve(to: CGPoint(x: -0.34 * s, y: 0.3 * s), control: CGPoint(x: -0.24 * s, y: 0))
        fin.closeSubpath()
        tail.fill(fin, with: .color(dark))

        var dorsal = Path()
        dorsal.move(to: CGPoint(x: -0.2 * s, y: -0.2 * s))
        dorsal.addQuadCurve(to: CGPoint(x: 0.15 * s, y: -0.26 * s), control: CGPoint(x: -0.15 * s, y: -0.5 * s))
        dorsal.closeSubpath()
        context.fill(dorsal, with: .color(dark))

        let body = Path(ellipseIn: CGRect(x: -s / 2, y: -0.3 * s, width: s, height: 0.6 * s))
        context.fill(body, with: .linearGradient(
            Gradient(colors: [main, dark]), startPoint: CGPoint(x: 0, y: -0.3 * s), endPoint: CGPoint(x: 0, y: 0.3 * s)
        ))
        if striped {
            var stripes = context
            stripes.clip(to: body)
            for x in [-0.15 * s, 0.1 * s] {
                stripes.fill(Path(CGRect(x: x - 0.05 * s, y: -0.4 * s, width: 0.1 * s, height: 0.8 * s)),
                             with: .color(.white.opacity(0.75)))
            }
        }
        let eye = CGRect(x: 0.2 * s, y: -0.14 * s, width: 0.16 * s, height: 0.16 * s)
        context.fill(Path(ellipseIn: eye), with: .color(.white))
        context.fill(Path(ellipseIn: CGRect(x: 0.27 * s, y: -0.1 * s, width: 0.08 * s, height: 0.08 * s)), with: .color(.black))
    }
}

/// A fish swimming to and fro across the screen at `row` (0 top ... 1 bottom), towing `content` on
/// a short line. It slows to turn at each side, and holds still while the pointer is over what it
/// tows, so a button can be clicked. Stands still with the background when animation is off.
struct TowingFish<Content: View>: View {
    let row: Double
    /// Points a second, at full speed in the middle.
    let speed: Double
    /// 0...1: where along its swim it starts, so fish on different lines aren't in step.
    let start: Double
    let color: (Double, Double, Double)
    @ViewBuilder let content: () -> Content

    @AppStorage(ReminderPreferences.animateBackgroundKey) private var animate: Bool?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var contentSize: CGSize = .zero
    /// Seconds spent held still so far, and when the current hold began.
    @State private var held: Double = 0
    @State private var holdStart: Double?

    private let fishSize = 70.0
    private let line = 34.0

    var body: some View {
        let moving = animate ?? !reduceMotion
        GeometryReader { proxy in
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !moving || holdStart != nil)) { context in
                let clock = context.date.timeIntervalSinceReferenceDate
                let time = moving ? (holdStart ?? clock) - held : 0
                let pose = pose(at: time, in: proxy.size)
                ZStack {
                    Canvas { canvas, _ in draw(pose, time: time, in: &canvas) }
                        .allowsHitTesting(false)
                    content()
                        .fixedSize()
                        .background(GeometryReader { inner in
                            Color.clear
                                .onAppear { contentSize = inner.size }
                                .onChange(of: inner.size) { _, newSize in contentSize = newSize }
                        })
                        .onHover { hold($0) }
                        .position(pose.anchor)
                }
            }
        }
    }

    private struct Pose {
        /// Centre of what is towed.
        var anchor: CGPoint
        var fish: CGPoint
        /// 1 swimming right, -1 left.
        var facing: Double
    }

    private func pose(at time: Double, in size: CGSize) -> Pose {
        let half = contentSize.width / 2
        let reach = half + line + fishSize / 2  // From the middle of what is towed to the fish.
        let low = 20 + reach + fishSize / 2
        let span = max(size.width - 2 * low, 1)
        // Along and back as a smooth swing, at `speed` in the middle and slowing to turn at each side.
        let angle = 2 * time * speed / span + start * 2 * .pi
        let x = low + span * (1 - cos(angle)) / 2
        let heading = sin(angle)
        // The fish leads; near a turn it swims back past behind what it tows.
        let lead = min(max(heading * 3, -1), 1)
        let y = size.height * row + 8 * sin(time * 0.8 + start * 10)
        return Pose(anchor: CGPoint(x: x, y: y),
                    fish: CGPoint(x: x + lead * reach, y: y + 4 * sin(time * 1.7 + start * 5)),
                    facing: heading >= 0 ? 1 : -1)
    }

    private func draw(_ pose: Pose, time: Double, in context: inout GraphicsContext) {
        let tail = CGPoint(x: pose.fish.x - pose.facing * fishSize * 0.75, y: pose.fish.y)
        var rope = Path()
        rope.move(to: tail)
        rope.addQuadCurve(to: pose.anchor,
                          control: CGPoint(x: (tail.x + pose.anchor.x) / 2, y: max(tail.y, pose.anchor.y) + 12))
        context.stroke(rope, with: .color(.white.opacity(0.55)), lineWidth: 1.5)

        var fish = context
        fish.translateBy(x: pose.fish.x, y: pose.fish.y)
        fish.scaleBy(x: pose.facing, y: 1)
        FishTank.drawFish(in: &fish, size: fishSize, color: color, striped: false, wag: sin(time * 6 + start * 9))
    }

    private func hold(_ hovering: Bool) {
        let clock = Date().timeIntervalSinceReferenceDate
        if hovering, holdStart == nil {
            holdStart = clock
        } else if !hovering, let began = holdStart {
            held += clock - began
            holdStart = nil
        }
    }
}

// MARK: - Tricky

struct TrickyBackground: View {
    var body: some View {
        AnimatedBackground { t, _ in
            ZStack {
                Color(red: 0.2, green: 0.08, blue: 0.32)
                TrickyStripes(time: t)
                RadialGradient(colors: [.clear, .black.opacity(0.5)], center: .center, startRadius: 200, endRadius: 1200)
            }
        }
    }
}

/// Wide diagonal stripes in purple and magenta, sliding slowly sideways.
private struct TrickyStripes: View {
    let time: Double

    var body: some View {
        Canvas { context, size in
            let stripe = 90.0
            let shift = wrapped(time * 20, stripe * 2)
            let reach = size.width + size.height
            var x = -size.height - stripe * 2 + shift
            var light = false
            while x < reach {
                var path = Path()
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x + stripe, y: 0))
                path.addLine(to: CGPoint(x: x + stripe + size.height, y: size.height))
                path.addLine(to: CGPoint(x: x + size.height, y: size.height))
                path.closeSubpath()
                context.fill(path, with: .color(light ? rgb(0.55, 0.15, 0.55).opacity(0.55) : rgb(0.3, 0.1, 0.5).opacity(0.4)))
                light.toggle()
                x += stripe
            }
        }
    }
}
