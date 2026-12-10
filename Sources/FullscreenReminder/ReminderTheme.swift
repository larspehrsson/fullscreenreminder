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

    static func theme(for style: ReminderStyle) -> ReminderTheme {
        switch style {
        case .classic, .glassmorphism, .random, .randomSolid:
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
    @ViewBuilder let content: (_ time: Double, _ size: CGSize) -> Content

    var body: some View {
        let moving = animate ?? !reduceMotion
        GeometryReader { proxy in
            // 30 frames a second is plenty for motion this slow, and half the work of 60.
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !moving)) { context in
                content(moving ? context.date.timeIntervalSinceReferenceDate : 0, proxy.size)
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
