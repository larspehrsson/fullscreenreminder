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
    @AppStorage(ReminderPreferences.reminderStyleKey) private var style = ReminderStyle.glassmorphism
    @AppStorage(ReminderPreferences.snoozeMinutesKey) private var snoozeMinutes =
        ReminderPreferences.defaultSnoozeMinutes
    @State private var infoLine: String?
    @State private var timer: Timer?
    @State private var isHovering = false
    @State private var isShiftPressed = false
    @State private var modifierFlagsMonitor: Any?
    /// Drawn once per reminder window, so a random style keeps one look while it is open.
    @State private var randomStyle: ReminderStyle?

    init(event: EKEvent) {
        self.event = event
        let style = ReminderPreferences.reminderStyle
        _randomStyle = State(initialValue: style.isRandom ? ReminderStyle.randomPick(for: style) : nil)
    }

    /// The style to draw, with Random and Random (Solid) resolved to this window's pick.
    private var displayedStyle: ReminderStyle {
        guard style.isRandom else { return style }
        return randomStyle ?? .glassmorphism
    }

    var body: some View {
        Group {
            switch displayedStyle {
            case .classic:
                classicBody
            case .glassmorphism, .sunset, .neon, .ocean, .paper, .christmas, .toasters, .random, .randomSolid:
                themedBody(ReminderTheme.theme(for: displayedStyle))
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

            // Content
            VStack(spacing: 32) {
                // Header: Icon
                if let icon = appIcon {
                    Image(nsImage: icon)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 80, height: 80)
                        .cornerRadius(20)
                        .shadow(color: .black.opacity(0.3), radius: 10, x: 0, y: 5)
                }

                // Main Info
                VStack(spacing: 12) {
                    Text(event.title)
                        .font(.system(size: 42, weight: .bold, design: theme.titleDesign))
                        .multilineTextAlignment(.center)
                        .foregroundColor(theme.titleColor)
                        .shadow(color: theme.glowColor ?? .black.opacity(0.33), radius: theme.glowColor == nil ? 2 : 14)
                        .padding(.horizontal)

                    Text(timeRange)
                        .font(.system(size: 24, weight: .medium, design: .rounded))
                        .foregroundColor(theme.secondaryColor)
                }

                // Countdown / Status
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

                // Actions
                HStack(spacing: 24) {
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

                    if canSnooze {
                        ActionButton(title: snoozeLabel, icon: "zzz", color: .orange, fillOpacity: theme.buttonOpacity) {
                            snoozeReminder()
                            closeWindow()
                        }
                    }

                    ActionButton(title: isShiftPressed ? "Dismiss All" : "Dismiss", icon: "xmark", color: .gray, fillOpacity: theme.buttonOpacity) {
                        dismissReminder()
                    }
                }
                .padding(.top, 16)
            }
            .padding(40)
        }
        .environment(\.colorScheme, theme.colorScheme)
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
