import SwiftUI

/// A small, still picture of a reminder theme for the settings: its real background, drawn at a
/// screen-like size and scaled down, with bars in the theme's colours where the title, time and
/// countdown would be.
struct ThemePreview: View {
    let style: ReminderStyle

    /// The size the theme is drawn at before scaling, so flakes, stars and fish keep their
    /// proportions instead of filling a tiny frame.
    private static let canvas = CGSize(width: 480, height: 300)

    /// An example meeting for the scenes that count down to one.
    private static let sampleMeeting = ReminderMeeting(
        title: "Team Sync",
        start: Date().addingTimeInterval(5 * 60),
        end: Date().addingTimeInterval(35 * 60)
    )

    var body: some View {
        GeometryReader { proxy in
            let scale = proxy.size.width / Self.canvas.width
            ZStack(alignment: .topLeading) {
                // A native blur view doesn't scale down with the rest, so it fills the preview
                // at its own size instead.
                if style == .glassmorphism {
                    VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
                    Color.black.opacity(0.5)
                }
                content
                    .frame(width: Self.canvas.width, height: Self.canvas.height)
                    .environment(\.reminderBackgroundStill, true)
                    .scaleEffect(scale, anchor: .topLeading)
                    .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
            }
            .allowsHitTesting(false)
        }
        .aspectRatio(Self.canvas.width / Self.canvas.height, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.15), lineWidth: 1)
        )
        .accessibilityHidden(true)
    }

    @ViewBuilder private var content: some View {
        if style == .classic {
            ZStack {
                Color(nsColor: .windowBackgroundColor)
                sketch(title: .primary, secondary: .secondary, pillFill: .white.opacity(0.15), countdown: .green)
            }
        } else {
            let theme = ReminderTheme.theme(for: style, meeting: Self.sampleMeeting)
            ZStack {
                if style != .glassmorphism {
                    theme.background
                }
                sketch(title: theme.titleColor, secondary: theme.secondaryColor,
                       pillFill: theme.pillFill, countdown: theme.upcomingColor)
            }
            .environment(\.colorScheme, theme.colorScheme)
        }
    }

    /// Where the reminder's title, time and countdown sit, as plain bars.
    private func sketch(title: Color, secondary: Color, pillFill: Color, countdown: Color) -> some View {
        VStack(spacing: 18) {
            Capsule().fill(title).frame(width: 220, height: 26)
            Capsule().fill(secondary.opacity(0.8)).frame(width: 130, height: 16)
            Capsule()
                .fill(pillFill)
                .frame(width: 190, height: 46)
                .overlay(Capsule().fill(countdown).frame(width: 130, height: 16))
        }
        .shadow(color: .black.opacity(0.25), radius: 6, y: 3)
    }
}

private struct ReminderBackgroundStillKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// When true, moving backgrounds are drawn as one still frame and never redrawn: for previews.
    var reminderBackgroundStill: Bool {
        get { self[ReminderBackgroundStillKey.self] }
        set { self[ReminderBackgroundStillKey.self] = newValue }
    }
}
