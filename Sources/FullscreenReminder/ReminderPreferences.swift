import Foundation
import AppKit
import EventKit

enum ReminderLeadTime: Int, CaseIterable {
    case one = 1
    case five = 5
    case fifteen = 15

    var minutesDescription: String {
        switch self {
        case .one:
            return "1 minute before"
        case .five:
            return "5 minutes before"
        case .fifteen:
            return "15 minutes before"
        }
    }
}

enum ReminderStyle: String, CaseIterable, Identifiable {
    case classic = "Classic"
    case glassmorphism = "Glassmorphism"
    case sunset = "Sunset"
    case neon = "Neon"
    case ocean = "Ocean"
    case paper = "Paper"
    case christmas = "Christmas"
    case toasters = "Toasters"
    case coffee = "Coffee"
    case hourglass = "Hourglass"
    case starfield = "Starfield"
    case fishTank = "Fish Tank"
    /// The Dismiss button runs away from the pointer for a while. Escape always closes.
    case tricky = "Tricky"
    /// A different one of the other styles for every reminder.
    case random = "Random"
    /// Like Random, but only the styles that cover the desktop completely.
    case randomSolid = "Random (Solid)"

    var id: String { rawValue }

    /// Whether the style picks another style for each reminder.
    var isRandom: Bool { self == .random || self == .randomSolid }

    /// Styles with an opaque background: the desktop doesn't show through.
    static let solidStyles: [ReminderStyle] = [.sunset, .neon, .ocean, .paper, .christmas, .toasters, .coffee, .hourglass, .starfield, .fishTank]

    /// Seasonal styles join the random picks only in their season (Tricky only on 1 April); pick
    /// them yourself any time.
    private static func isInSeason(_ style: ReminderStyle, on date: Date = Date()) -> Bool {
        switch style {
        case .christmas:
            return Calendar.current.component(.month, from: date) == 12
        case .tricky:
            // A prank: only on April Fools' Day.
            let day = Calendar.current.dateComponents([.month, .day], from: date)
            return day.month == 4 && day.day == 1
        default:
            return true
        }
    }

    private static var lastRandomPick: ReminderStyle?

    /// For Random, any style that isn't random itself; for Random (Solid), one of `solidStyles`.
    /// Never the one picked last time.
    static func randomPick(for style: ReminderStyle) -> ReminderStyle {
        let pool = (style == .randomSolid ? solidStyles : allCases.filter { !$0.isRandom })
            .filter { isInSeason($0) }
        let choices = pool.filter { $0 != lastRandomPick }
        let pick = choices.randomElement() ?? pool.first ?? .glassmorphism
        lastRandomPick = pick
        return pick
    }
}

struct ReminderPreferences {
    static let notifyOneMinuteKey = "notifyOneMinute"
    static let notifyFiveMinutesKey = "notifyFiveMinutes"
    static let notifyFifteenMinutesKey = "notifyFifteenMinutes"
    static let notificationSoundNameKey = "notificationSoundName"
    static let showAllDayEventsKey = "showAllDayEvents"
    static let showMeetingTitleInMenuKey = "showMeetingTitleInMenu"
    static let preferredLeadTimeKey = "preferredLeadTime"
    private static let leadTimeMigrationKey = "leadTimeMigrationV2"
    static let reminderStyleKey = "reminderStyle"
    static let selectedCalendarIDsKey = "selectedCalendarIDs"
    static let daysToDisplayKey = "daysToDisplay"
    /// How many hours before it starts a meeting shows up in the menu bar.
    static let menuBarLookaheadHoursKey = "menuBarLookaheadHours"
    static let snoozeMinutesKey = "snoozeMinutes"
    /// Unset until the user flips the switch: until then, backgrounds move unless Reduce Motion is on.
    static let animateBackgroundKey = "animateBackground"

    static let defaultSoundName = "Glass"
    static let defaultDaysToDisplay = 7
    static let defaultMenuBarLookaheadHours = 3
    static let menuBarLookaheadHoursRange = 1...24
    static let defaultSnoozeMinutes = 5
    private static let minDaysToDisplay = 1
    private static let maxDaysToDisplay = 30
    private static let minSnoozeMinutes = 1
    private static let maxSnoozeMinutes = 30
    private static let supportedExtensions: [String] = ["aiff", "aif", "caf", "wav", "mp3", "m4a"]

    static func registerDefaults() {
        UserDefaults.standard.register(defaults: [
            notifyOneMinuteKey: true,
            notifyFiveMinutesKey: false,
            notifyFifteenMinutesKey: false,
            notificationSoundNameKey: defaultSoundName,
            showAllDayEventsKey: true,
            showMeetingTitleInMenuKey: true,
            preferredLeadTimeKey: ReminderLeadTime.one.rawValue,
            reminderStyleKey: ReminderStyle.glassmorphism.rawValue,
            selectedCalendarIDsKey: [],
            daysToDisplayKey: defaultDaysToDisplay,
            menuBarLookaheadHoursKey: defaultMenuBarLookaheadHours,
            snoozeMinutesKey: defaultSnoozeMinutes
        ])
        migrateLeadTimesIfNeeded()
    }

    static func isEnabled(for leadTime: ReminderLeadTime) -> Bool {
        switch leadTime {
        case .one:
            return notifyOneMinute
        case .five:
            return notifyFiveMinutes
        case .fifteen:
            return notifyFifteenMinutes
        }
    }

    static func setEnabled(_ enabled: Bool, for leadTime: ReminderLeadTime) {
        switch leadTime {
        case .one:
            notifyOneMinute = enabled
        case .five:
            notifyFiveMinutes = enabled
        case .fifteen:
            notifyFifteenMinutes = enabled
        }
    }

    static var notifyOneMinute: Bool {
        get { UserDefaults.standard.bool(forKey: notifyOneMinuteKey) }
        set { UserDefaults.standard.set(newValue, forKey: notifyOneMinuteKey) }
    }

    static var notifyFiveMinutes: Bool {
        get { UserDefaults.standard.bool(forKey: notifyFiveMinutesKey) }
        set { UserDefaults.standard.set(newValue, forKey: notifyFiveMinutesKey) }
    }

    static var notifyFifteenMinutes: Bool {
        get { UserDefaults.standard.bool(forKey: notifyFifteenMinutesKey) }
        set { UserDefaults.standard.set(newValue, forKey: notifyFifteenMinutesKey) }
    }

    static var preferredLeadTime: ReminderLeadTime {
        get {
            let raw = UserDefaults.standard.integer(forKey: preferredLeadTimeKey)
            return ReminderLeadTime(rawValue: raw) ?? .one
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: preferredLeadTimeKey)
        }
    }

    private static func migrateLeadTimesIfNeeded() {
        let defaults = UserDefaults.standard
        if defaults.bool(forKey: leadTimeMigrationKey) {
            return
        }

        let rawValue = defaults.integer(forKey: preferredLeadTimeKey)
        let preferred = ReminderLeadTime(rawValue: rawValue) ?? .one

        notifyOneMinute = preferred == .one
        notifyFiveMinutes = preferred == .five
        notifyFifteenMinutes = preferred == .fifteen

        defaults.set(true, forKey: leadTimeMigrationKey)
    }

    static var reminderStyle: ReminderStyle {
        get {
            let raw = UserDefaults.standard.string(forKey: reminderStyleKey) ?? ReminderStyle.glassmorphism.rawValue
            return ReminderStyle(rawValue: raw) ?? .glassmorphism
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: reminderStyleKey)
        }
    }

    static var selectedSoundName: String {
        get {
            UserDefaults.standard.string(forKey: notificationSoundNameKey) ?? defaultSoundName
        }
        set {
            UserDefaults.standard.set(newValue, forKey: notificationSoundNameKey)
        }
    }

    static var availableSoundNames: [String] {
        var names = Set(soundResources().keys)
        names.insert(defaultSoundName)
        return names.sorted()
    }

    static func soundURL(for name: String) -> URL? {
        soundResources()[name]
    }

    static var showAllDayEvents: Bool {
        get { UserDefaults.standard.bool(forKey: showAllDayEventsKey) }
        set { UserDefaults.standard.set(newValue, forKey: showAllDayEventsKey) }
    }

    static var showMeetingTitleInMenu: Bool {
        get { UserDefaults.standard.bool(forKey: showMeetingTitleInMenuKey) }
        set { UserDefaults.standard.set(newValue, forKey: showMeetingTitleInMenuKey) }
    }

    static var selectedCalendarIDs: Set<String> {
        get {
            let stored = UserDefaults.standard.array(forKey: selectedCalendarIDsKey) as? [String] ?? []
            return Set(stored)
        }
        set {
            if newValue.isEmpty {
                UserDefaults.standard.removeObject(forKey: selectedCalendarIDsKey)
            } else {
                UserDefaults.standard.set(Array(newValue), forKey: selectedCalendarIDsKey)
            }
        }
    }

    static func isCalendarSelected(_ calendar: EKCalendar) -> Bool {
        let selected = selectedCalendarIDs
        guard !selected.isEmpty else { return true }
        return selected.contains(calendar.calendarIdentifier)
    }

    static func filteredCalendars(from calendars: [EKCalendar]) -> [EKCalendar] {
        let selected = selectedCalendarIDs
        guard !selected.isEmpty else { return calendars }
        let filtered = calendars.filter { selected.contains($0.calendarIdentifier) }
        return filtered.isEmpty ? calendars : filtered
    }

    static var daysToDisplay: Int {
        get {
            let value = UserDefaults.standard.integer(forKey: daysToDisplayKey)
            if value == 0 {
                return defaultDaysToDisplay
            }
            return max(min(value, maxDaysToDisplay), minDaysToDisplay)
        }
        set {
            let clamped = max(min(newValue, maxDaysToDisplay), minDaysToDisplay)
            UserDefaults.standard.set(clamped, forKey: daysToDisplayKey)
        }
    }

    static var menuBarLookaheadHours: Int {
        get {
            let value = UserDefaults.standard.integer(forKey: menuBarLookaheadHoursKey)
            if value == 0 {
                return defaultMenuBarLookaheadHours
            }
            return min(max(value, menuBarLookaheadHoursRange.lowerBound), menuBarLookaheadHoursRange.upperBound)
        }
        set {
            let clamped = min(max(newValue, menuBarLookaheadHoursRange.lowerBound), menuBarLookaheadHoursRange.upperBound)
            UserDefaults.standard.set(clamped, forKey: menuBarLookaheadHoursKey)
        }
    }

    static var snoozeMinutes: Int {
        get {
            let value = UserDefaults.standard.integer(forKey: snoozeMinutesKey)
            if value == 0 {
                return defaultSnoozeMinutes
            }
            return max(min(value, maxSnoozeMinutes), minSnoozeMinutes)
        }
        set {
            let clamped = max(min(newValue, maxSnoozeMinutes), minSnoozeMinutes)
            UserDefaults.standard.set(clamped, forKey: snoozeMinutesKey)
        }
    }

    private static func soundResources() -> [String: URL] {
        var resources: [String: URL] = [:]
        let fileManager = FileManager.default

        for directory in soundDirectories() where fileManager.fileExists(atPath: directory.path) {
            guard let contents = try? fileManager.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil) else {
                continue
            }

            for url in contents {
                let ext = url.pathExtension.lowercased()
                guard supportedExtensions.contains(ext) else { continue }

                let name = url.deletingPathExtension().lastPathComponent
                if resources[name] == nil {
                    resources[name] = url
                }
            }
        }

        return resources
    }

    private static func soundDirectories() -> [URL] {
        var directories: [URL] = [
            URL(fileURLWithPath: "/System/Library/Sounds"),
            URL(fileURLWithPath: "/Library/Sounds")
        ]

        if let userLibrary = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first {
            directories.append(userLibrary.appendingPathComponent("Sounds"))
        }

        return directories
    }
}
