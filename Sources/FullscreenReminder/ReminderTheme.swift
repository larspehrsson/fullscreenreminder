import SwiftUI

/// Backdrop and colours for the full-screen reminder. Every style except Classic is drawn by
/// `ReminderView.themedBody(_:)` from one of these.
struct ReminderTheme {
    var background: AnyView
    var titleColor: Color = .white
    var secondaryColor: Color = .white.opacity(0.9)
    /// Countdown colour before the meeting starts.
    var upcomingColor: Color = .yellow
    /// Countdown colour once the meeting is under way.
    var inProgressColor: Color = .red
    var pillFill: Color = .black.opacity(0.4)
    var titleDesign: Font.Design = .default
    /// When set, the title and countdown glow in this colour instead of a plain drop shadow.
    var glowColor: Color?
    var buttonOpacity: Double = 0.7
    var colorScheme: ColorScheme = .dark

    static func theme(for style: ReminderStyle, meeting: ReminderMeeting) -> ReminderTheme {
        switch style {
        case .classic, .glassmorphism, .random:
            return glassmorphism
        case .sunset:
            return sunset
        case .neon:
            return neon
        case .ocean:
            return ocean
        case .paper:
            return paper
        case .christmas:
            return christmas
        case .toasters:
            return toasters
        case .coffee:
            return coffee(meeting)
        case .hourglass:
            return hourglass(meeting)
        case .starfield:
            return starfield(meeting)
        case .fishTank:
            return fishTank
        case .castaway:
            return castaway(meeting)
        case .tricky:
            return tricky
        }
    }

    /// Frosted, darkened view of whatever is behind the window.
    static let glassmorphism = ReminderTheme(
        background: AnyView(
            ZStack {
                VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
                Color.black.opacity(0.5)
            }
        )
    )

    /// Warm purple-to-orange evening sky; the sun sways and a pink glow drifts.
    static let sunset = ReminderTheme(
        background: AnyView(SunsetBackground()),
        upcomingColor: Color(red: 1.0, green: 0.93, blue: 0.62),
        inProgressColor: Color(red: 1.0, green: 0.55, blue: 0.55),
        pillFill: .black.opacity(0.3)
    )

    /// Near-black with magenta and cyan glows circling each other; the countdown glows too.
    static let neon = ReminderTheme(
        background: AnyView(NeonBackground()),
        secondaryColor: Color(red: 0.55, green: 0.95, blue: 1.0),
        upcomingColor: Color(red: 0.3, green: 1.0, blue: 0.9),
        inProgressColor: Color(red: 1.0, green: 0.25, blue: 0.65),
        pillFill: .black.opacity(0.6),
        titleDesign: .rounded,
        glowColor: Color(red: 1.0, green: 0.2, blue: 0.7).opacity(0.9)
    )

    /// Deep-sea blues and teals, with light swelling to and fro like waves.
    static let ocean = ReminderTheme(
        background: AnyView(OceanBackground()),
        upcomingColor: Color(red: 1.0, green: 0.88, blue: 0.5),
        inProgressColor: Color(red: 1.0, green: 0.5, blue: 0.45),
        pillFill: .black.opacity(0.3)
    )

    /// A snowy winter night: snow falls and drifts, with warm red and gold lights glowing.
    static let christmas = ReminderTheme(
        background: AnyView(ChristmasBackground()),
        upcomingColor: Color(red: 1.0, green: 0.84, blue: 0.4),
        inProgressColor: Color(red: 1.0, green: 0.35, blue: 0.35),
        pillFill: Color(red: 0.0, green: 0.12, blue: 0.08).opacity(0.55),
        titleDesign: .serif
    )

    /// A nod to the 1990s screensavers: winged chrome toasters and slices of toast flying across
    /// a night sky.
    static let toasters = ReminderTheme(
        background: AnyView(ToastersBackground()),
        upcomingColor: Color(red: 1.0, green: 0.78, blue: 0.35),
        inProgressColor: Color(red: 1.0, green: 0.4, blue: 0.35),
        pillFill: .black.opacity(0.65),
        titleDesign: .rounded
    )

    /// The screen is a cup filling with coffee as the meeting nears, steaming; once the meeting
    /// is under way the coffee goes cold.
    static func coffee(_ meeting: ReminderMeeting) -> ReminderTheme {
        ReminderTheme(
            background: AnyView(CoffeeBackground(meeting: meeting)),
            upcomingColor: Color(red: 1.0, green: 0.86, blue: 0.62),
            inProgressColor: Color(red: 1.0, green: 0.48, blue: 0.4),
            pillFill: .black.opacity(0.45),
            titleDesign: .serif
        )
    }

    /// A big hourglass running out by the start; then it turns over and runs red through the meeting.
    static func hourglass(_ meeting: ReminderMeeting) -> ReminderTheme {
        ReminderTheme(
            background: AnyView(HourglassBackground(meeting: meeting)),
            upcomingColor: Color(red: 1.0, green: 0.82, blue: 0.45),
            inProgressColor: Color(red: 1.0, green: 0.45, blue: 0.4),
            pillFill: .black.opacity(0.5),
            titleDesign: .serif
        )
    }

    /// Flying through the stars, faster and faster as the meeting nears.
    static func starfield(_ meeting: ReminderMeeting) -> ReminderTheme {
        ReminderTheme(
            background: AnyView(StarfieldBackground(meeting: meeting)),
            secondaryColor: Color(red: 0.78, green: 0.86, blue: 1.0),
            upcomingColor: Color(red: 0.55, green: 0.9, blue: 1.0),
            inProgressColor: Color(red: 1.0, green: 0.45, blue: 0.5),
            pillFill: .black.opacity(0.6)
        )
    }

    /// An aquarium. `ReminderView` has fish tow the name, countdown and buttons around in it.
    static var fishTank: ReminderTheme {
        ReminderTheme(
            background: AnyView(FishTankBackground()),
            upcomingColor: Color(red: 1.0, green: 0.9, blue: 0.5),
            inProgressColor: Color(red: 1.0, green: 0.5, blue: 0.45),
            pillFill: Color(red: 0.0, green: 0.08, blue: 0.18).opacity(0.55),
            titleDesign: .rounded
        )
    }

    /// A lone castaway on a tiny desert island beneath a swaying coconut palm, cycling through
    /// small island antics and lighting a signal fire as the meeting starts.
    static func castaway(_ meeting: ReminderMeeting) -> ReminderTheme {
        ReminderTheme(
            background: AnyView(CastawayBackground(meeting: meeting)),
            secondaryColor: .white.opacity(0.95),
            upcomingColor: Color(red: 1.0, green: 0.90, blue: 0.48),
            inProgressColor: Color(red: 1.0, green: 0.48, blue: 0.40),
            pillFill: Color(red: 0.02, green: 0.16, blue: 0.28).opacity(0.62),
            titleDesign: .rounded
        )
    }

    /// Playful drifting stripes. The fun is in `ReminderView`: the Dismiss button runs away.
    static let tricky = ReminderTheme(
        background: AnyView(TrickyBackground()),
        upcomingColor: Color(red: 1.0, green: 0.85, blue: 0.3),
        inProgressColor: Color(red: 1.0, green: 0.45, blue: 0.45),
        pillFill: .black.opacity(0.45),
        titleDesign: .rounded
    )

    /// Light and calm: dark text on warm off-white.
    static let paper = ReminderTheme(
        background: AnyView(Color(red: 0.97, green: 0.96, blue: 0.93)),
        titleColor: Color(red: 0.1, green: 0.1, blue: 0.12),
        secondaryColor: Color(red: 0.3, green: 0.3, blue: 0.33),
        upcomingColor: Color(red: 0.72, green: 0.38, blue: 0.0),
        inProgressColor: Color(red: 0.8, green: 0.1, blue: 0.1),
        pillFill: .black.opacity(0.06),
        titleDesign: .serif,
        glowColor: nil,
        buttonOpacity: 0.95,
        colorScheme: .light
    )
}

// MARK: - Moving backgrounds

/// Gives a moving background the time in seconds and the screen size. The time stands still at 0
/// when "Animate background" is off, so the picture doesn't move. Until the user sets that switch,
/// it follows macOS's Reduce Motion; once set, it wins, so someone who keeps Reduce Motion on for
/// the system's animations can still have moving backgrounds.
struct AnimatedBackground<Content: View>: View {
    @AppStorage(ReminderPreferences.animateBackgroundKey) private var animate: Bool?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.reminderBackgroundStill) private var still
    private let followsClock: Bool
    private let content: (_ time: Double, _ size: CGSize, _ now: Date) -> Content

    init(@ViewBuilder content: @escaping (_ time: Double, _ size: CGSize) -> Content) {
        followsClock = false
        self.content = { time, size, _ in content(time, size) }
    }

    /// For a scene that also follows the meeting's clock (sand running out, a cup filling): it is
    /// given the real time too, and redraws every second even when the background stands still.
    init(withClock content: @escaping (_ time: Double, _ size: CGSize, _ now: Date) -> Content) {
        followsClock = true
        self.content = content
    }

    var body: some View {
        let moving = !still && (animate ?? !reduceMotion)
        GeometryReader { proxy in
            // 30 frames a second is plenty for motion this slow, and half the work of 60.
            TimelineView(.animation(minimumInterval: moving ? 1.0 / 30 : 1, paused: still || (!moving && !followsClock))) { context in
                content(moving ? context.date.timeIntervalSinceReferenceDate : 0, proxy.size, context.date)
            }
        }
        .drawingGroup()  // Drawn in one GPU pass.
    }
}

/// A soft round light: full colour in the middle, fading to nothing at the edge. Cheaper to move
/// every frame than a blurred circle, and looks much the same.
struct Glow: View {
    let color: Color
    let opacity: Double
    let diameter: CGFloat

    var body: some View {
        Circle()
            .fill(
                RadialGradient(
                    stops: [
                        .init(color: color.opacity(opacity), location: 0),
                        .init(color: color.opacity(opacity * 0.55), location: 0.45),
                        .init(color: color.opacity(0), location: 1),
                    ],
                    center: .center, startRadius: 0, endRadius: diameter / 2
                )
            )
            .frame(width: diameter, height: diameter)
    }
}

/// A slow wave between -1 and 1 that repeats every `period` seconds.
private func wave(_ time: Double, period: Double, phase: Double = 0) -> CGFloat {
    CGFloat(sin(time * 2 * .pi / period + phase))
}

struct SunsetBackground: View {
    var body: some View {
        AnimatedBackground { t, size in
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.16, green: 0.07, blue: 0.32),
                        Color(red: 0.62, green: 0.16, blue: 0.42),
                        Color(red: 0.97, green: 0.47, blue: 0.27),
                        Color(red: 1.00, green: 0.74, blue: 0.38),
                    ],
                    startPoint: .top, endPoint: .bottom
                )
                // A pink haze drifting through the upper sky.
                Glow(color: Color(red: 1.0, green: 0.4, blue: 0.65), opacity: 0.3, diameter: size.width * 0.7)
                    .position(
                        x: size.width * (0.28 + 0.12 * wave(t, period: 37, phase: 1)),
                        y: size.height * (0.32 + 0.08 * wave(t, period: 29, phase: 2))
                    )
                // The sun, low on the horizon, swaying a little and rising and setting slightly.
                Glow(color: Color(red: 1.0, green: 0.86, blue: 0.55), opacity: 0.8, diameter: size.width * 0.75)
                    .position(
                        x: size.width * (0.5 + 0.08 * wave(t, period: 41)),
                        y: size.height * (1.0 - 0.05 * wave(t, period: 27, phase: 0.5))
                    )
                Color.black.opacity(0.2)
            }
        }
    }
}

struct NeonBackground: View {
    var body: some View {
        AnimatedBackground { t, size in
            // The two glows sit opposite each other on a slow circle (top-left and bottom-right
            // when still), and a violet one wanders between them.
            let angle = t * 2 * .pi / 48 + 1.25 * .pi
            let radius = 0.36
            ZStack {
                Color(red: 0.03, green: 0.02, blue: 0.08)
                Glow(color: Color(red: 1.0, green: 0.1, blue: 0.6), opacity: 0.5, diameter: size.width * 0.9)
                    .position(
                        x: size.width * (0.5 + radius * cos(angle)),
                        y: size.height * (0.5 + radius * sin(angle))
                    )
                Glow(color: Color(red: 0.0, green: 0.85, blue: 1.0), opacity: 0.45, diameter: size.width * 0.9)
                    .position(
                        x: size.width * (0.5 + radius * cos(angle + .pi)),
                        y: size.height * (0.5 + radius * sin(angle + .pi))
                    )
                Glow(color: Color(red: 0.55, green: 0.25, blue: 1.0), opacity: 0.25, diameter: size.width * 0.5)
                    .position(
                        x: size.width * (0.5 + 0.3 * wave(t, period: 31, phase: 0.7)),
                        y: size.height * (0.5 + 0.25 * wave(t, period: 23, phase: 2.1))
                    )
            }
        }
    }
}

struct OceanBackground: View {
    var body: some View {
        AnimatedBackground { t, size in
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.00, green: 0.10, blue: 0.22),
                        Color(red: 0.00, green: 0.30, blue: 0.45),
                        Color(red: 0.05, green: 0.55, blue: 0.60),
                    ],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
                // Light from the surface, high up, drifting slowly.
                Glow(color: Color(red: 0.5, green: 0.85, blue: 1.0), opacity: 0.18, diameter: size.width * 0.6)
                    .position(
                        x: size.width * (0.7 + 0.1 * wave(t, period: 43, phase: 1.3)),
                        y: size.height * (0.15 + 0.05 * wave(t, period: 31))
                    )
                // Two swells along the bottom, moving against each other.
                Glow(color: Color(red: 0.4, green: 0.9, blue: 0.85), opacity: 0.35, diameter: size.width * 0.55)
                    .scaleEffect(x: 2.2, y: 0.8)
                    .position(
                        x: size.width * (0.5 + 0.15 * wave(t, period: 19)),
                        y: size.height * (0.97 + 0.03 * wave(t, period: 13, phase: 1))
                    )
                Glow(color: Color(red: 0.2, green: 0.75, blue: 0.9), opacity: 0.25, diameter: size.width * 0.45)
                    .scaleEffect(x: 2.4, y: 0.7)
                    .position(
                        x: size.width * (0.5 - 0.18 * wave(t, period: 23, phase: 0.8)),
                        y: size.height * (0.9 + 0.04 * wave(t, period: 17, phase: 2))
                    )
            }
        }
    }
}

struct ChristmasBackground: View {
    /// When this reminder appeared, so the snow on the ground can build up from then. Set on
    /// appear: the view itself is made once and kept in `ReminderTheme.christmas`.
    @State private var appeared: Double?

    var body: some View {
        AnimatedBackground { t, size in
            ZStack {
                // Night sky fading down to deep pine green.
                LinearGradient(
                    colors: [
                        Color(red: 0.02, green: 0.05, blue: 0.16),
                        Color(red: 0.03, green: 0.14, blue: 0.20),
                        Color(red: 0.02, green: 0.22, blue: 0.14),
                    ],
                    startPoint: .top, endPoint: .bottom
                )
                // Warm red and gold lights, glowing softly as if through falling snow.
                Glow(color: Color(red: 0.9, green: 0.1, blue: 0.15), opacity: 0.3, diameter: size.width * 0.6)
                    .position(
                        x: size.width * (0.18 + 0.05 * wave(t, period: 37, phase: 0.4)),
                        y: size.height * (0.78 + 0.04 * wave(t, period: 23))
                    )
                Glow(color: Color(red: 1.0, green: 0.75, blue: 0.3), opacity: 0.25, diameter: size.width * 0.55)
                    .position(
                        x: size.width * (0.84 + 0.05 * wave(t, period: 41, phase: 2)),
                        y: size.height * (0.25 + 0.05 * wave(t, period: 29, phase: 1))
                    )
                Snowfall(time: t)
                // Drawn over the flakes, so they land in it. Time stands at 0 when the background
                // is still: then show a settled layer instead of growing one.
                SnowDrift(depth: t == 0 ? 0.7 : SnowDrift.depth(after: t - (appeared ?? t)))
            }
        }
        .onAppear { appeared = Date().timeIntervalSinceReferenceDate }
    }
}

/// Snowflakes falling at their own speed and size, swaying from side to side. Each flake's place
/// is worked out from the time alone, so there is nothing to keep between frames; when the
/// background stands still the flakes hang where they are.
private struct Snowfall: View {
    let time: Double

    private struct Flake {
        let x: Double          // Start position across, 0...1
        let y: Double          // Start position down, 0...1
        let radius: Double     // Points
        let speed: Double      // Screen heights a second
        let swayPeriod: Double
        let swayPhase: Double
        let opacity: Double
    }

    /// Fixed flakes, the same every time. Small flakes fall slower and look further away.
    private static let flakes: [Flake] = {
        var seed: UInt64 = 0x5EED_CAFE
        func random() -> Double {
            // xorshift: cheap, repeatable numbers in 0..<1.
            seed ^= seed << 13
            seed ^= seed >> 7
            seed ^= seed << 17
            return Double(seed % 1_000_000) / 1_000_000
        }
        return (0..<220).map { _ in
            let depth = random()  // 0 far, 1 near
            return Flake(
                x: random(),
                y: random(),
                radius: 1.0 + depth * 3.5,
                speed: 0.025 + depth * 0.06,
                swayPeriod: 4 + random() * 6,
                swayPhase: random() * 2 * .pi,
                opacity: 0.45 + depth * 0.5
            )
        }
    }()

    var body: some View {
        Canvas { context, size in
            for flake in Self.flakes {
                let margin = flake.radius * 2
                let fallen = (flake.y + time * flake.speed).truncatingRemainder(dividingBy: 1)
                let y = fallen * (size.height + 2 * margin) - margin
                let sway = sin(time * 2 * .pi / flake.swayPeriod + flake.swayPhase) * (8 + flake.radius * 4)
                let x = flake.x * size.width + sway
                let rect = CGRect(
                    x: x - flake.radius, y: y - flake.radius,
                    width: flake.radius * 2, height: flake.radius * 2
                )
                context.fill(Path(ellipseIn: rect), with: .color(.white.opacity(flake.opacity)))
            }
        }
    }
}

/// Snow lying on the ground, in soft drifts, building up while the reminder is open.
private struct SnowDrift: View {
    /// 0 bare ground ... 1 fully built up.
    let depth: Double

    /// Grows quickly at first, then more slowly: about two-thirds built after a minute.
    static func depth(after seconds: Double) -> Double {
        0.08 + 0.92 * (1 - exp(-max(seconds, 0) / 60))
    }

    var body: some View {
        Canvas { context, size in
            let maxHeight = size.height * 0.12 * depth
            // A back layer a little lower and greyer, then the front layer, for some depth.
            draw(in: &context, size: size, height: maxHeight * 0.8, phase: 1.7,
                 color: Color(red: 0.78, green: 0.84, blue: 0.92))
            draw(in: &context, size: size, height: maxHeight, phase: 0,
                 color: Color(red: 0.96, green: 0.98, blue: 1.0))
        }
        .allowsHitTesting(false)
    }

    private func draw(in context: inout GraphicsContext, size: CGSize, height: Double, phase: Double, color: Color) {
        guard height > 0.5 else { return }
        var path = Path()
        path.move(to: CGPoint(x: 0, y: size.height))
        let steps = 120
        for step in 0...steps {
            let x = Double(step) / Double(steps)
            // Rolling drifts: a few slow waves added together, never below half the height.
            let shape = 0.72
                + 0.16 * sin(x * 2 * .pi * 1.3 + phase)
                + 0.08 * sin(x * 2 * .pi * 3.1 + phase * 2.3)
                + 0.04 * sin(x * 2 * .pi * 7.7 + phase * 0.6)
            path.addLine(to: CGPoint(x: x * size.width, y: size.height - height * shape))
        }
        path.addLine(to: CGPoint(x: size.width, y: size.height))
        path.closeSubpath()
        context.fill(path, with: .linearGradient(
            Gradient(colors: [color, color.opacity(0.85)]),
            startPoint: CGPoint(x: 0, y: size.height - height),
            endPoint: CGPoint(x: 0, y: size.height)
        ))
    }
}

struct ToastersBackground: View {
    var body: some View {
        AnimatedBackground { t, _ in
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.01, green: 0.01, blue: 0.05),
                        Color(red: 0.03, green: 0.03, blue: 0.12),
                    ],
                    startPoint: .top, endPoint: .bottom
                )
                ToasterFlight(time: t)
            }
        }
    }
}

/// Winged toasters and slices of toast flying from the top right to the bottom left, flapping as
/// they go. As with the snow, every position comes from the time alone.
private struct ToasterFlight: View {
    let time: Double

    private struct Flyer {
        let id: Int
        let isToast: Bool
        let x: Double          // Start position across, 0...1
        let y: Double          // Start position down, 0...1
        let size: Double       // Width in points
        let speed: Double      // Points a second
        let flapPeriod: Double
        let flapPhase: Double
        /// A toaster's pop rhythm: in each stretch this long it may pop its toast once.
        let popPeriod: Double
        let popPhase: Double
    }

    /// Fixed flyers, the same every time, far ones first so near ones are drawn over them.
    private static let flyers: [Flyer] = {
        var seed: UInt64 = 0x7045_7E25
        func random() -> Double {
            seed ^= seed << 13
            seed ^= seed >> 7
            seed ^= seed << 17
            return Double(seed % 1_000_000) / 1_000_000
        }
        return (0..<16).map { index in
            let depth = random()  // 0 far, 1 near
            return Flyer(
                id: index,
                isToast: index % 4 == 3,
                x: random(),
                y: random(),
                size: 55 + depth * 65,
                speed: 35 + depth * 45,
                flapPeriod: 0.7 + random() * 0.5,
                flapPhase: random() * 2 * .pi,
                popPeriod: 5 + random() * 6,
                popPhase: random()
            )
        }
        .sorted { $0.size < $1.size }
    }()

    private static let stars: [(x: Double, y: Double, r: Double, o: Double)] = {
        var seed: UInt64 = 0x57A2_5EED
        func random() -> Double {
            seed ^= seed << 13
            seed ^= seed >> 7
            seed ^= seed << 17
            return Double(seed % 1_000_000) / 1_000_000
        }
        return (0..<120).map { _ in (random(), random(), 0.5 + random(), 0.2 + random() * 0.5) }
    }()

    var body: some View {
        Canvas { context, size in
            for star in Self.stars {
                let rect = CGRect(x: star.x * size.width, y: star.y * size.height, width: star.r * 2, height: star.r * 2)
                context.fill(Path(ellipseIn: rect), with: .color(.white.opacity(star.o)))
            }
            for flyer in Self.flyers {
                let margin = flyer.size * 1.5
                let spanX = size.width + 2 * margin
                let spanY = size.height + 2 * margin
                // Leftwards and down, about one step down for every two across.
                let travel = time * flyer.speed
                let x = positiveRemainder(flyer.x * spanX - travel, spanX) - margin
                let y = positiveRemainder(flyer.y * spanY + travel * 0.5, spanY) - margin

                var local = context
                local.translateBy(x: x, y: y)
                if flyer.isToast {
                    local.rotate(by: .radians(0.15 * sin(time * 0.8 + flyer.flapPhase)))
                    drawToast(in: &local, width: flyer.size * 0.6)
                } else {
                    let flap = sin(time * 2 * .pi / flyer.flapPeriod + flyer.flapPhase)
                    local.rotate(by: .radians(-0.12 + 0.04 * flap))
                    drawToaster(in: &local, width: flyer.size, flap: flap, pop: pop(of: flyer))
                }
            }
        }
        .allowsHitTesting(false)
    }

    /// How far a toaster's toast is up: 0 down in the slot (lever pressed), 1 popped up, a
    /// little over 1 while it jumps. Each stretch of `popPeriod` seconds picks, from the stretch's
    /// number alone, whether it pops, when and for how long, so the pops come at random-looking
    /// times without anything being kept between frames.
    private func pop(of flyer: Flyer) -> Double {
        let local = time + flyer.popPhase * flyer.popPeriod
        let stretch = (local / flyer.popPeriod).rounded(.down)
        let into = local - stretch * flyer.popPeriod
        var rng = SeededRandom(seed: mixedSeed(UInt64(flyer.id), UInt64(bitPattern: Int64(stretch))))
        guard rng.next() < 0.7 else { return 0 }  // Some stretches it just keeps toasting.
        let start = rng.next() * flyer.popPeriod * 0.35
        let hold = 1.5 + rng.next() * flyer.popPeriod * 0.35
        let dt = into - start
        switch dt {
        case ..<0:
            return 0
        case ..<0.12:  // Shooting up...
            return dt / 0.12
        case ..<0.5:  // ...over the top and back down onto the springs.
            return 1 + 0.9 * sin(.pi * (dt - 0.12) / 0.38)
        case ..<hold:
            return 1
        case ..<(hold + 0.6):  // Lowered back in for another round.
            let p = (dt - hold) / 0.6
            return 1 - p * p * (3 - 2 * p)
        default:
            return 0
        }
    }

    /// Two numbers scrambled into a well-spread, never-zero seed (splitmix64), so neighbouring
    /// stretches and toasters don't get similar random numbers.
    private func mixedSeed(_ a: UInt64, _ b: UInt64) -> UInt64 {
        var z = a &* 0x9E37_79B9_7F4A_7C15 &+ b &+ 0x632B_E59B_D9B4_E019
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        z ^= z >> 31
        return z == 0 ? 1 : z
    }

    private func positiveRemainder(_ value: Double, _ divisor: Double) -> Double {
        let r = value.truncatingRemainder(dividingBy: divisor)
        return r < 0 ? r + divisor : r
    }

    /// A rounded chrome toaster seen from the side, facing left, with a slice peeking out of the
    /// slot, a lever at the back and a wing on each side. Centred on the origin.
    private func drawToaster(in context: inout GraphicsContext, width s: Double, flap: Double, pop: Double) {
        let h = s * 0.62
        let wingRoot = CGPoint(x: s * 0.08, y: -h / 2 + s * 0.04)

        // The far wing, behind everything, a little behind the near one and in shadow.
        drawWing(in: &context, root: CGPoint(x: wingRoot.x + s * 0.1, y: wingRoot.y - s * 0.02),
                 length: s * 0.6, flap: flap, shade: 0.6)

        // Toast in the slot: its top just showing while it toasts, sticking out when popped.
        let toast = CGRect(x: -s * 0.3, y: -h / 2 - s * 0.07 - pop * s * 0.26, width: s * 0.42, height: s * 0.3)
        context.fill(Path(roundedRect: toast, cornerRadius: s * 0.06),
                     with: .color(Color(red: 0.86, green: 0.6, blue: 0.3)))

        // Body: brushed chrome, lighter at the top.
        let body = Path(roundedRect: CGRect(x: -s / 2, y: -h / 2, width: s, height: h), cornerRadius: s * 0.16)
        context.fill(body, with: .linearGradient(
            Gradient(colors: [
                Color(white: 0.95), Color(white: 0.72), Color(white: 0.5), Color(white: 0.78),
            ]),
            startPoint: CGPoint(x: 0, y: -h / 2), endPoint: CGPoint(x: 0, y: h / 2)
        ))
        context.stroke(body, with: .color(Color(white: 0.3)), lineWidth: max(1, s * 0.02))

        // A shine along the top and a dark base strip.
        var shine = Path()
        shine.move(to: CGPoint(x: -s * 0.34, y: -h / 2 + s * 0.08))
        shine.addLine(to: CGPoint(x: s * 0.1, y: -h / 2 + s * 0.08))
        context.stroke(shine, with: .color(.white.opacity(0.8)),
                       style: StrokeStyle(lineWidth: s * 0.035, lineCap: .round))
        context.fill(Path(roundedRect: CGRect(x: -s * 0.46, y: h / 2 - s * 0.09, width: s * 0.92, height: s * 0.07),
                          cornerRadius: s * 0.03),
                     with: .color(Color(white: 0.25)))

        // Lever at the back (pressed down while toasting, up once popped) and a dial on the side.
        let lever = min(max(pop, 0), 1)
        context.fill(Path(roundedRect: CGRect(x: s * 0.47, y: s * 0.1 - lever * s * 0.22, width: s * 0.09, height: s * 0.07),
                          cornerRadius: s * 0.02),
                     with: .color(Color(white: 0.15)))
        let dial = CGRect(x: s * 0.24, y: h / 2 - s * 0.24, width: s * 0.1, height: s * 0.1)
        context.fill(Path(ellipseIn: dial), with: .color(Color(white: 0.2)))

        drawWing(in: &context, root: wingRoot, length: s * 0.65, flap: flap, shade: 1)
    }

    /// A fan of four white feathers from `root`, swinging between raised (flap -1) and lowered
    /// (flap 1). Swept back, since the toaster flies to the left.
    private func drawWing(in context: inout GraphicsContext, root: CGPoint, length: Double, flap: Double, shade: Double) {
        var wing = context
        wing.translateBy(x: root.x, y: root.y)
        wing.rotate(by: .radians(-1.0 + 0.85 * flap))
        let fill = Color(white: 0.98 * shade)
        let edge = Color(white: 0.55 * shade)
        for feather in 0..<4 {
            let i = Double(feather)
            var f = wing
            f.rotate(by: .radians(i * 0.24))
            let l = length * (1 - i * 0.16)
            let w = length * 0.22
            let path = Path(ellipseIn: CGRect(x: 0, y: -w / 2, width: l, height: w))
            f.fill(path, with: .color(fill))
            f.stroke(path, with: .color(edge), lineWidth: max(0.75, length * 0.02))
        }
    }

    /// A slice of golden toast with a darker crust, centred on the origin.
    private func drawToast(in context: inout GraphicsContext, width s: Double) {
        let rect = CGRect(x: -s / 2, y: -s / 2, width: s, height: s * 0.95)
        let slice = Path(roundedRect: rect, cornerRadius: s * 0.22)
        context.fill(slice, with: .color(Color(red: 0.62, green: 0.36, blue: 0.14)))
        let inner = Path(roundedRect: rect.insetBy(dx: s * 0.09, dy: s * 0.09), cornerRadius: s * 0.15)
        context.fill(inner, with: .radialGradient(
            Gradient(colors: [Color(red: 0.98, green: 0.82, blue: 0.5), Color(red: 0.9, green: 0.64, blue: 0.3)]),
            center: .zero, startRadius: 0, endRadius: s * 0.5
        ))
    }
}
