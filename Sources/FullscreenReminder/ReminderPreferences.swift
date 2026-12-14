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
    case castaway = "Castaway"
    /// The Dismiss button runs away from the pointer for a while. Escape always closes.
    case tricky = "Tricky"
    /// A different one of the ticked styles (`ReminderPreferences.randomStyles`) for every reminder.
    case random = "Random"

    var id: String { rawValue }

    /// Whether the style picks another style for each reminder.
    var isRandom: Bool { self == .random }

    /// The styles Random can pick from.
    static var pickable: [ReminderStyle] { allCases.filter { !$0.isRandom } }

    /// When Random picks from every style, seasonal ones come up only in their season (Tricky only
    /// on 1 April). Ticked for Random, or picked yourself, they show any time.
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

    /// One of the styles ticked for Random; with none or all of them ticked, any style in season.
    /// Never the one picked last time.
    static func randomPick() -> ReminderStyle {
        let ticked = pickable.filter(ReminderPreferences.randomStyles.contains)
        let pool = ticked.isEmpty || ticked.count == pickable.count
            ? pickable.filter { isInSeason($0) }
            : ticked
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
    /// Names of the styles ticked for Random.
    static let randomStylesKey = "randomStyles"
    static let selectedCalendarIDsKey = "selectedCalendarIDs"
    static let daysToDisplayKey = "daysToDisplay"
    /// How many hours before it starts a meeting shows up in the menu bar.
    static let menuBarLookaheadHoursKey = "menuBarLookaheadHours"
    /// When on, the menu bar never shows a meeting from tomorrow or later.
    static let menuBarTodayOnlyKey = "menuBarTodayOnly"
    static let menuBarIconKey = "menuBarIcon"
    static let menuBarIconAppearanceKey = "menuBarIconAppearance"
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
            reminderStyleKey: ReminderStyle.random.rawValue,
            selectedCalendarIDsKey: [],
            daysToDisplayKey: defaultDaysToDisplay,
            menuBarLookaheadHoursKey: defaultMenuBarLookaheadHours,
            menuBarTodayOnlyKey: true,
            menuBarIconKey: MenuBarIcon.ribbon.rawValue,
            menuBarIconAppearanceKey: MenuBarIconAppearance.color.rawValue,
            snoozeMinutesKey: defaultSnoozeMinutes
        ])
        migrateLeadTimesIfNeeded()
        migrateRandomSolid()
    }

    /// Random (Solid) is gone: Random with the styles that cover the desktop ticked does the same.
    private static func migrateRandomSolid() {
        let defaults = UserDefaults.standard
        guard defaults.string(forKey: reminderStyleKey) == "Random (Solid)" else { return }
        let solid: [ReminderStyle] = [.sunset, .neon, .ocean, .paper, .christmas, .toasters, .coffee,
                                      .hourglass, .starfield, .fishTank, .castaway]
        randomStyles = Set(solid)
        reminderStyle = .random
    }

    /// The styles ticked for Random. None or all ticked means any.
    static var randomStyles: Set<ReminderStyle> {
        get {
            let names = UserDefaults.standard.stringArray(forKey: randomStylesKey) ?? []
            return Set(names.compactMap(ReminderStyle.init(rawValue:)))
        }
        set {
            let names = ReminderStyle.pickable.filter(newValue.contains).map(\.rawValue)
            UserDefaults.standard.set(names, forKey: randomStylesKey)
        }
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
            let raw = UserDefaults.standard.string(forKey: reminderStyleKey) ?? ReminderStyle.random.rawValue
            return ReminderStyle(rawValue: raw) ?? .random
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

    static var menuBarTodayOnly: Bool {
        get { UserDefaults.standard.bool(forKey: menuBarTodayOnlyKey) }
        set { UserDefaults.standard.set(newValue, forKey: menuBarTodayOnlyKey) }
    }

    static var showMeetingTitleInMenu: Bool {
        get { UserDefaults.standard.bool(forKey: showMeetingTitleInMenuKey) }
        set { UserDefaults.standard.set(newValue, forKey: showMeetingTitleInMenuKey) }
    }

    static var menuBarIcon: MenuBarIcon {
        get {
            let raw = UserDefaults.standard.string(forKey: menuBarIconKey) ?? MenuBarIcon.ribbon.rawValue
            return MenuBarIcon(rawValue: raw) ?? .ribbon
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: menuBarIconKey)
        }
    }

    static var menuBarIconAppearance: MenuBarIconAppearance {
        get {
            let raw = UserDefaults.standard.string(forKey: menuBarIconAppearanceKey) ?? MenuBarIconAppearance.color.rawValue
            return MenuBarIconAppearance(rawValue: raw) ?? .color
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: menuBarIconAppearanceKey)
        }
    }

    static var currentMenuBarImage: NSImage {
        menuBarIcon.image(appearance: menuBarIconAppearance)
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
