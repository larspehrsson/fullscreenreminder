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
