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

    /// Warm purple-to-orange evening sky with a low sun.
    static let sunset = ReminderTheme(
        background: AnyView(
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
                GeometryReader { proxy in
                    Circle()
                        .fill(Color(red: 1.0, green: 0.86, blue: 0.55))
                        .frame(width: proxy.size.width * 0.45)
                        .blur(radius: 90)
                        .opacity(0.7)
                        .position(x: proxy.size.width / 2, y: proxy.size.height * 1.02)
                }
                Color.black.opacity(0.2)
            }
        ),
        upcomingColor: Color(red: 1.0, green: 0.93, blue: 0.62),
        inProgressColor: Color(red: 1.0, green: 0.55, blue: 0.55),
        pillFill: .black.opacity(0.3)
    )

    /// Near-black with magenta and cyan glows; the countdown glows too.
    static let neon = ReminderTheme(
        background: AnyView(
            ZStack {
                Color(red: 0.03, green: 0.02, blue: 0.08)
                GeometryReader { proxy in
                    ZStack {
                        Circle()
                            .fill(Color(red: 1.0, green: 0.1, blue: 0.6))
                            .frame(width: proxy.size.width * 0.5)
                            .blur(radius: 160)
                            .opacity(0.45)
                            .position(x: proxy.size.width * 0.15, y: proxy.size.height * 0.15)
                        Circle()
                            .fill(Color(red: 0.0, green: 0.85, blue: 1.0))
                            .frame(width: proxy.size.width * 0.5)
                            .blur(radius: 160)
                            .opacity(0.4)
                            .position(x: proxy.size.width * 0.85, y: proxy.size.height * 0.85)
                    }
                }
            }
        ),
        secondaryColor: Color(red: 0.55, green: 0.95, blue: 1.0),
        upcomingColor: Color(red: 0.3, green: 1.0, blue: 0.9),
        inProgressColor: Color(red: 1.0, green: 0.25, blue: 0.65),
        pillFill: .black.opacity(0.6),
        titleDesign: .rounded,
        glowColor: Color(red: 1.0, green: 0.2, blue: 0.7).opacity(0.9)
    )

    /// Deep-sea blues and teals.
    static let ocean = ReminderTheme(
        background: AnyView(
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.00, green: 0.10, blue: 0.22),
                        Color(red: 0.00, green: 0.30, blue: 0.45),
                        Color(red: 0.05, green: 0.55, blue: 0.60),
                    ],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
                GeometryReader { proxy in
                    Ellipse()
                        .fill(Color(red: 0.4, green: 0.9, blue: 0.85))
                        .frame(width: proxy.size.width * 1.2, height: proxy.size.height * 0.35)
                        .blur(radius: 120)
                        .opacity(0.35)
                        .position(x: proxy.size.width * 0.5, y: proxy.size.height * 0.95)
                }
            }
        ),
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
