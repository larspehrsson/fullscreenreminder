import Foundation

/// Meeting occurrences the user dismissed from the meetings list (ended early, cancelled, ...).
/// A dismissed occurrence is greyed out in the popover, hidden from the status bar and gets no
/// reminders.
/// Stored in UserDefaults as `ReminderOccurrenceID.rawValue` -> end date, so entries expire
/// on their own once the meeting would have ended.
enum DismissedMeetings {
    private static let key = "dismissedMeetingOccurrences"

    private static var stored: [String: Date] {
        get { UserDefaults.standard.dictionary(forKey: key) as? [String: Date] ?? [:] }
        set { UserDefaults.standard.set(newValue, forKey: key) }
    }

    static func dismiss(_ occurrenceID: ReminderOccurrenceID, endDate: Date) {
        var entries = stored
        entries[occurrenceID.rawValue] = endDate
        stored = entries
    }

    static func restore(_ occurrenceID: ReminderOccurrenceID) {
        var entries = stored
        entries.removeValue(forKey: occurrenceID.rawValue)
        stored = entries
    }

    /// Raw values of the dismissed occurrences whose meeting has not ended yet; drops expired entries.
    static func activeRawValues(now: Date = Date()) -> Set<String> {
        let entries = stored
        let active = entries.filter { $0.value > now }
        if active.count != entries.count {
            stored = active
        }
        return Set(active.keys)
    }
}
