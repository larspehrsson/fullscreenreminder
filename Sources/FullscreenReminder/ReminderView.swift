import SwiftUI
import EventKit
import AppKit

struct VisualEffectView: NSViewRepresentable {
    var material: NSVisualEffectView.Material
    var blendingMode: NSVisualEffectView.BlendingMode
    var state: NSVisualEffectView.State = .active

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = state
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
        nsView.state = state
    }
}

struct ReminderView: View {
    var event: EKEvent
    @AppStorage(ReminderPreferences.reminderStyleKey) private var style = ReminderStyle.random
    @AppStorage(ReminderPreferences.snoozeMinutesKey) private var snoozeMinutes =
        ReminderPreferences.defaultSnoozeMinutes
    @State private var infoLine: String?
    @State private var timer: Timer?
    @State private var isHovering = false
    @State private var isShiftPressed = false
    @State private var modifierFlagsMonitor: Any?
    /// Drawn once per reminder window, so a random style keeps one look while it is open.
    @State private var randomStyle: ReminderStyle?
    // Tricky: where the Dismiss button has run to, and how many times.
    @State private var dodgeOffset: CGSize = .zero
    @State private var dodges = 0
    @State private var dodgeLimit = Int.random(in: 6...9)
    /// The Dismiss button's size, and where its centre sat before it first ran.
    @State private var dismissFrame: CGRect = .zero
    @State private var dismissHome: CGPoint?
    @State private var screenSize: CGSize = .zero

    /// A style to show instead of the one in the settings: a preview of one particular theme.
    private let styleOverride: ReminderStyle?

    init(event: EKEvent, style styleOverride: ReminderStyle? = nil) {
        self.event = event
        self.styleOverride = styleOverride
        let style = ReminderPreferences.reminderStyle
        _randomStyle = State(initialValue: styleOverride == nil && style.isRandom ? ReminderStyle.randomPick() : nil)
    }

    /// The style to draw, with Random resolved to this window's pick.
    private var displayedStyle: ReminderStyle {
        if let styleOverride { return styleOverride }
        guard style.isRandom else { return style }
        return randomStyle ?? .glassmorphism
    }

    var body: some View {
        Group {
            switch displayedStyle {
            case .classic:
                classicBody
            case .glassmorphism, .sunset, .neon, .ocean, .paper, .christmas, .toasters, .coffee, .hourglass,
                 .starfield, .fishTank, .tricky, .random:
                themedBody(ReminderTheme.theme(for: displayedStyle, meeting: ReminderMeeting(event: event)))
            }
        }
        .onAppear {
            updateInfoLine()
            timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
                updateInfoLine()
            }
            isShiftPressed = NSEvent.modifierFlags.contains(.shift)
            modifierFlagsMonitor = NSEvent.addLocalMonitorForEvents(matching: [.flagsChanged]) { event in
                isShiftPressed = event.modifierFlags.contains(.shift)
                return event
            }
        }
        .onDisappear {
            timer?.invalidate()
            timer = nil
            if let monitor = modifierFlagsMonitor {
                NSEvent.removeMonitor(monitor)
                modifierFlagsMonitor = nil
            }
        }
    }

    /// The layout shared by Glassmorphism and the other themes; `theme` supplies backdrop and colours.
    func themedBody(_ theme: ReminderTheme) -> some View {
        let infoColor = isInProgress ? theme.inProgressColor : theme.upcomingColor
        return ZStack {
            theme.background
                .edgesIgnoringSafeArea(.all)
                .background(GeometryReader { proxy in
                    Color.clear
                        .onAppear { screenSize = proxy.size }
                        .onChange(of: proxy.size) { _, newSize in screenSize = newSize }
                })

            if displayedStyle == .fishTank {
                swimmingContent(theme, infoColor: infoColor)
            } else {
                VStack(spacing: 32) {
                    if let icon = appIcon {
                        Image(nsImage: icon)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 80, height: 80)
                            .cornerRadius(20)
                            .shadow(color: .black.opacity(0.3), radius: 10, x: 0, y: 5)
                    }

                    VStack(spacing: 12) {
                        titleText(theme)
                            .padding(.horizontal)
                        timeRangeText(theme)
                    }

                    countdownPill(theme, infoColor: infoColor)

                    HStack(spacing: 24) {
                        joinButtons(theme)
                        if canSnooze {
                            snoozeButton(theme)
                        }
                        dismissButton(theme)
                            .background(GeometryReader { proxy in
                                Color.clear
                                    .onAppear { noteDismissFrame(proxy.frame(in: .named(Self.space))) }
                                    .onChange(of: proxy.frame(in: .named(Self.space))) { _, frame in noteDismissFrame(frame) }
                            })
                            .offset(dodgeOffset)
                            .zIndex(1)
                    }
                    .padding(.top, 16)

                    if isTricky && dodges >= 3 && dodges < dodgeLimit {
                        Text("Psst: Esc works too.")
                            .font(.callout)
                            .foregroundColor(theme.secondaryColor.opacity(0.8))
                            .transition(.opacity)
                    }
                }
                .padding(40)
            }
        }
        .coordinateSpace(name: Self.space)
        .onContinuousHover(coordinateSpace: .named(Self.space)) { phase in
            if case .active(let location) = phase {
                dodgeIfNeeded(from: location)
            }
        }
        .environment(\.colorScheme, theme.colorScheme)
    }

    // MARK: Pieces, shared by the usual layout and Fish Tank's

    private func titleText(_ theme: ReminderTheme) -> some View {
        Text(event.title)
            .font(.system(size: 42, weight: .bold, design: theme.titleDesign))
            .multilineTextAlignment(.center)
            .foregroundColor(theme.titleColor)
            .shadow(color: theme.glowColor ?? .black.opacity(0.33), radius: theme.glowColor == nil ? 2 : 14)
    }

    private func timeRangeText(_ theme: ReminderTheme) -> some View {
        Text(timeRange)
            .font(.system(size: 24, weight: .medium, design: .rounded))
            .foregroundColor(theme.secondaryColor)
    }

    @ViewBuilder
    private func countdownPill(_ theme: ReminderTheme, infoColor: Color) -> some View {
        if let infoLine {
            Text(infoLine)
                .font(.system(size: 20, weight: .semibold, design: .monospaced))
                .foregroundColor(infoColor)
                .padding(.horizontal, 24)
                .padding(.vertical, 10)
                .background(
                    Capsule()
                        .fill(theme.pillFill)
                )
                .overlay(
                    Capsule()
                        .stroke(infoColor.opacity(theme.glowColor == nil ? 0.5 : 0.9), lineWidth: theme.glowColor == nil ? 1 : 2)
                )
                .shadow(color: theme.glowColor == nil ? .clear : infoColor.opacity(0.8), radius: 12)
        }
    }

    private var hasJoinButton: Bool {
        event.url != nil || googleMeetURL(from: event) != nil
    }

    @ViewBuilder
    private func joinButtons(_ theme: ReminderTheme) -> some View {
        if let url = event.url {
            ActionButton(title: "Join Meeting", icon: "video.fill", color: .green, fillOpacity: theme.buttonOpacity) {
                NSWorkspace.shared.open(url)
                closeWindow()
            }
        }

        if let googleMeetURL = googleMeetURL(from: event) {
            ActionButton(title: isShiftPressed ? "Automatically join" : "Join Google Meet", icon: "video.circle.fill", color: .blue, fillOpacity: theme.buttonOpacity) {
                if isShiftPressed {
                    scheduleAutoJoin(googleMeetURL)
                } else {
                    NSWorkspace.shared.open(googleMeetURL)
                }
                closeWindow()
            }
        }
    }

    private func snoozeButton(_ theme: ReminderTheme) -> some View {
        ActionButton(title: snoozeLabel, icon: "zzz", color: .orange, fillOpacity: theme.buttonOpacity) {
            snoozeReminder()
            closeWindow()
        }
    }

    private func dismissButton(_ theme: ReminderTheme) -> some View {
        ActionButton(title: isShiftPressed ? "Dismiss All" : dismissTitle, icon: "xmark", color: .gray, fillOpacity: theme.buttonOpacity) {
            dismissReminder()
        }
    }

    // MARK: Fish Tank

    /// Nothing stands still: fish tow the name, the time and countdown, and the buttons to and fro,
    /// each on its own line across the screen, and stop while the pointer is over what they tow.
    private func swimmingContent(_ theme: ReminderTheme, infoColor: Color) -> some View {
        ZStack {
            TowingFish(row: 0.2, speed: 38, start: 0.1, color: (1.0, 0.8, 0.2)) {
                titleText(theme)
                    .lineLimit(2)
                    .frame(maxWidth: 640)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(RoundedRectangle(cornerRadius: 18).fill(theme.pillFill))
            }
            TowingFish(row: 0.4, speed: 30, start: 0.55, color: (1.0, 0.45, 0.6)) {
                VStack(spacing: 10) {
                    timeRangeText(theme)
                    countdownPill(theme, infoColor: infoColor)
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 18).fill(theme.pillFill))
            }
            if hasJoinButton {
                TowingFish(row: 0.58, speed: 26, start: 0.3, color: (0.55, 0.9, 0.5)) {
                    HStack(spacing: 16) { joinButtons(theme) }
                }
            }
            if canSnooze {
                TowingFish(row: 0.73, speed: 34, start: 0.8, color: (0.35, 0.65, 1.0)) {
                    snoozeButton(theme)
                }
            }
            TowingFish(row: 0.87, speed: 29, start: 0.05, color: (0.75, 0.5, 1.0)) {
                dismissButton(theme)
            }
        }
    }

    // MARK: Tricky

    private static let space = "reminder"
    private static let dodgeTitles = ["Dismiss", "Nope", "Too slow!", "Over here!", "Missed me", "Almost…",
                                      "Try again", "So close", "Getting warmer"]

    private var isTricky: Bool { displayedStyle == .tricky }

    private var dismissTitle: String {
        guard isTricky else { return "Dismiss" }
        if dodges >= dodgeLimit { return "Fine. Dismiss" }
        return Self.dodgeTitles[min(dodges, Self.dodgeTitles.count - 1)]
    }

    private func noteDismissFrame(_ frame: CGRect) {
        dismissFrame = frame
        // Before it has run, the reading is its home; the window can also move to another screen.
        if dodgeOffset == .zero {
            dismissHome = CGPoint(x: frame.midX, y: frame.midY)
        }
    }

    /// In Tricky, when the pointer comes near the Dismiss button, jump somewhere else on the
    /// screen, well away from the pointer and the text. Gives up after `dodgeLimit` jumps.
    private func dodgeIfNeeded(from pointer: CGPoint) {
        guard isTricky, dodges < dodgeLimit, let home = dismissHome, screenSize != .zero else { return }
        // Worked out from home and the offset, not read back, so it is right whether or not a
        // reading taken inside the offset includes it.
        let current = CGRect(x: home.x + dodgeOffset.width - dismissFrame.width / 2,
                             y: home.y + dodgeOffset.height - dismissFrame.height / 2,
                             width: dismissFrame.width, height: dismissFrame.height)
        guard current.insetBy(dx: -60, dy: -60).contains(pointer) else { return }

        let halfWidth = dismissFrame.width / 2 + 30
        let halfHeight = dismissFrame.height / 2 + 30
        let middle = CGRect(x: screenSize.width * 0.25, y: screenSize.height * 0.25,
                            width: screenSize.width * 0.5, height: screenSize.height * 0.5)
        var target: CGPoint?
        for _ in 0..<40 {
            let candidate = CGPoint(
                x: CGFloat.random(in: halfWidth...max(halfWidth, screenSize.width - halfWidth)),
                y: CGFloat.random(in: halfHeight...max(halfHeight, screenSize.height - halfHeight))
            )
            let spot = CGRect(x: candidate.x - halfWidth, y: candidate.y - halfHeight,
                              width: halfWidth * 2, height: halfHeight * 2)
            if hypot(candidate.x - pointer.x, candidate.y - pointer.y) > 320, !spot.intersects(middle) {
                target = candidate
                break
            }
        }
        guard let target else { return }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.65)) {
            dodgeOffset = CGSize(width: target.x - home.x, height: target.y - home.y)
            dodges += 1
        }
    }

    var classicBody: some View {
        VStack(spacing: 20) {
            if let icon = appIcon {
                Image(nsImage: icon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 72, height: 72)
                    .cornerRadius(16)
                    .shadow(radius: 8)
            }
            Text("Meeting Reminder")
                .font(.largeTitle)
            Text(event.title)
                .font(.title)
            Text(timeRange)
                .font(.title)
                .fontWeight(.semibold)
                .foregroundColor(Color.green)
                .padding(.horizontal, 24)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(Color.white.opacity(0.15))
                )
            if let infoLine {
                Text(infoLine)
                    .font(.title2)
                    .foregroundColor(infoColor)
                    .multilineTextAlignment(.center)
            }
            HStack(spacing: 16) {
                if let url = event.url {
                    Button("Join Meeting") {
                        NSWorkspace.shared.open(url)
                        closeWindow()
                    }
                }
                if let googleMeetURL = googleMeetURL(from: event) {
                    Button(isShiftPressed ? "Automatically join" : "Join Google Meeting") {
                        if isShiftPressed {
                            scheduleAutoJoin(googleMeetURL)
                        } else {
                            NSWorkspace.shared.open(googleMeetURL)
                        }
                        closeWindow()
                    }
                }
                if canSnooze {
                    Button(snoozeLabel) {
                        snoozeReminder()
                        closeWindow()
                    }
                }
                Button(isShiftPressed ? "Dismiss All" : "Dismiss") {
                    dismissReminder()
                }
            }
            .buttonStyle(ClassicReminderButtonStyle())
            .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.8))
        .foregroundColor(.white)
    }

    private func closeWindow() {
        NotificationCenter.default.post(name: .closeReminderWindow, object: nil)
    }

    private func dismissReminder() {
        if isShiftPressed, let reminderEventIdentifier {
            NotificationCenter.default.post(
                name: .cancelFutureReminders,
                object: nil,
                userInfo: ["eventIdentifier": reminderEventIdentifier]
            )
        }
        closeWindow()
    }

    private func snoozeReminder() {
        guard let reminderEventIdentifier else { return }
        NotificationCenter.default.post(
            name: .snoozeReminder,
            object: nil,
            userInfo: [
                "eventIdentifier": reminderEventIdentifier,
                "seconds": snoozeDelaySeconds
            ]
        )
    }

    private func scheduleAutoJoin(_ url: URL) {
        guard let reminderEventIdentifier else { return }
        NotificationCenter.default.post(
            name: .scheduleAutoJoin,
            object: nil,
            userInfo: [
                "eventIdentifier": reminderEventIdentifier,
                "url": url.absoluteString
            ]
        )
    }

    private func googleMeetURL(from event: EKEvent) -> URL? {
        let notes = event.notes ?? ""
        let pattern = "https://meet.google.com/[a-zA-Z-]+"
        let regex = try? NSRegularExpression(pattern: pattern)
        let range = NSRange(location: 0, length: notes.utf16.count)
        if let match = regex?.firstMatch(in: notes, options: [], range: range) {
            if let urlRange = Range(match.range, in: notes) {
                return URL(string: String(notes[urlRange]))
            }
        }
        return nil
    }
}

/// The Classic reminder's buttons: one size and look for all of them.
struct ClassicReminderButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title3.weight(.semibold))
            .padding(.horizontal, 32)
            .padding(.vertical, 12)
            .background(Color.white.opacity(configuration.isPressed ? 0.25 : 0.15))
            .cornerRadius(16)
            .contentShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct ActionButton: View {
    let title: String
    let icon: String
    let color: Color
    var fillOpacity: Double = 0.7
    let action: () -> Void
    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title3)
                Text(title)
                    .font(.title3)
                    .fontWeight(.semibold)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(color.opacity(isHovering ? min(fillOpacity + 0.2, 1) : fillOpacity))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
            )
            .foregroundColor(.white)
            .shadow(color: color.opacity(0.4), radius: 8, x: 0, y: 4)
            .scaleEffect(isHovering ? 1.05 : 1.0)
            .animation(.easeInOut(duration: 0.2), value: isHovering)
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovering = hovering
        }
    }
}

extension Notification.Name {
    static let closeReminderWindow = Notification.Name("closeReminderWindow")
    static let cancelFutureReminders = Notification.Name("cancelFutureReminders")
    static let snoozeReminder = Notification.Name("snoozeReminder")
    static let scheduleAutoJoin = Notification.Name("scheduleAutoJoin")
    static let previewReminder = Notification.Name("previewReminder")
}

private extension ReminderView {
    var timingMessage: String? {
        let now = Date()

        if event.startDate > now {
            let interval = event.startDate.timeIntervalSince(now)
            return countdownString(prefix: "Starts in", interval: interval)
        } else if let endDate = event.endDate, endDate > now {
            let interval = now.timeIntervalSince(event.startDate)
            if interval < 60 {
                return "Started just now"
            }
            return countdownString(prefix: "Started", interval: interval, suffix: "ago")
        }

        return nil
    }

    var combinedInfoLine: String? {
        let timing = timingMessage
        let location = sanitizedLocation

        switch (timing, location) {
        case (nil, nil):
            return nil
        case (let timing?, nil):
            return timing
        case (nil, let location?):
            return location
        case (let timing?, let location?):
            return "\(location) — \(timing)"
        }
    }

    var sanitizedLocation: String? {
        guard let raw = event.location?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
            return nil
        }
        return raw
    }

    func countdownString(prefix: String, interval: TimeInterval, suffix: String? = nil) -> String {
        let totalSeconds = max(interval, 0)
        if totalSeconds < 1 {
            return suffix == nil ? "Starts now" : "Started just now"
        }

        let wholeSeconds = Int(totalSeconds)
        if wholeSeconds < 60 {
            if let suffix {
                return "Started \(wholeSeconds)s \(suffix)"
            }
            return "Starts in \(wholeSeconds)s"
        }

        let minutes = wholeSeconds / 60
        let seconds = wholeSeconds % 60
        let roundedMinutes = minutes + (seconds > 30 ? 1 : 0)
        let hours = roundedMinutes / 60
        let minutesRemainder = roundedMinutes % 60

        var components: [String] = []
        if hours > 0 {
            components.append("\(hours)h")
        }
        if minutesRemainder > 0 {
            components.append("\(minutesRemainder)m")
        }

        let detail = components.joined(separator: " ")
        if let suffix {
            return "\(prefix) \(detail) \(suffix)"
        }
        return "\(prefix) \(detail)"
    }

    func updateInfoLine() {
        infoLine = combinedInfoLine
    }

    var reminderEventIdentifier: String? {
        ReminderOccurrenceID(event: event)?.rawValue
    }

    var timeRange: String {
        let formatter = ReminderView.timeFormatter
        return "\(formatter.string(from: event.startDate)) - \(formatter.string(from: event.endDate))"
    }

    var canSnooze: Bool {
        event.startDate.timeIntervalSinceNow > 0
    }

    var snoozeDelaySeconds: Int {
        let secondsUntilStart = max(event.startDate.timeIntervalSinceNow, 0)
        let configuredSeconds = TimeInterval(snoozeMinutes * 60)
        let clamped = min(secondsUntilStart, configuredSeconds)
        return max(Int(ceil(clamped)), 1)
    }

    var snoozeLabel: String {
        if snoozeDelaySeconds < 60 {
            return "Snooze \(snoozeDelaySeconds)s"
        }
        let minutes = Int(ceil(TimeInterval(snoozeDelaySeconds) / 60))
        return "Snooze \(minutes)m"
    }

    var infoColor: Color {
        isInProgress ? .red : .yellow
    }

    var isInProgress: Bool {
        let now = Date()
        guard let endDate = event.endDate else { return event.startDate <= now }
        return event.startDate <= now && now < endDate
    }

    var appIcon: NSImage? {
        if let url = Bundle.main.url(forResource: "appicon", withExtension: "png"),
           let image = NSImage(contentsOf: url) {
            return image
        }
        return NSApp.applicationIconImage
    }

    static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        return formatter
    }()
}
