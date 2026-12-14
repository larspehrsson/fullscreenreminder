import AppKit
import EventKit
import SwiftUI

struct SettingsView: View {
    @ObservedObject var calendarSelectionViewModel: CalendarSelectionViewModel
    @ObservedObject private var appUpdater = AppUpdater.shared
    @AppStorage(ReminderPreferences.notifyOneMinuteKey) private var notifyOneMinute = true
    @AppStorage(ReminderPreferences.notifyFiveMinutesKey) private var notifyFiveMinutes = false
    @AppStorage(ReminderPreferences.notifyFifteenMinutesKey) private var notifyFifteenMinutes = false
    @AppStorage(ReminderPreferences.notificationSoundNameKey) private var selectedSoundName =
        ReminderPreferences.defaultSoundName
    @AppStorage(ReminderPreferences.snoozeMinutesKey) private var snoozeMinutes =
        ReminderPreferences.defaultSnoozeMinutes
    @AppStorage(ReminderPreferences.showAllDayEventsKey) private var showAllDayEvents = true
    @AppStorage(ReminderPreferences.menuBarTodayOnlyKey) private var menuBarTodayOnly = true
    @AppStorage(ReminderPreferences.showMeetingTitleInMenuKey) private var showMeetingTitleInMenu =
        true
    @AppStorage(ReminderPreferences.menuBarIconKey) private var menuBarIcon = MenuBarIcon.ribbon
    @AppStorage(ReminderPreferences.menuBarIconAppearanceKey) private var menuBarIconAppearance =
        MenuBarIconAppearance.color
    @AppStorage(ReminderPreferences.reminderStyleKey) private var reminderStyle = ReminderStyle.random
    @AppStorage(ReminderPreferences.daysToDisplayKey) private var daysToDisplay =
        ReminderPreferences.defaultDaysToDisplay
    @AppStorage(ReminderPreferences.menuBarLookaheadHoursKey) private var menuBarLookaheadHours =
        ReminderPreferences.defaultMenuBarLookaheadHours

    @AppStorage("settingsPane") private var selectedPane = SettingsPane.general
    @AppStorage(ReminderPreferences.animateBackgroundKey) private var animateBackground: Bool?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var previewSound: NSSound?
    @State private var randomStyles = ReminderPreferences.randomStyles
    @State private var launchAtLoginEnabled = LaunchAtLoginManager.isEnabled()
    @State private var launchAtLoginErrorMessage: String?
    @State private var isShowingLaunchAtLoginError = false
    @State private var isHandlingLaunchAtLoginChange = false

    private var soundOptions: [String] {
        var names = ReminderPreferences.availableSoundNames
        if !names.contains(selectedSoundName) {
            names.insert(selectedSoundName, at: 0)
        }
        return names
    }

    init(
        calendarSelectionViewModel: CalendarSelectionViewModel = CalendarSelectionViewModel(
            eventStore: EKEventStore())
    ) {
        self._calendarSelectionViewModel = ObservedObject(wrappedValue: calendarSelectionViewModel)
    }

    var body: some View {
        HStack(spacing: 0) {
            List(SettingsPane.allCases, selection: paneSelection) { pane in
                Label(pane.title, systemImage: pane.icon)
                    .tag(pane)
            }
            .listStyle(.sidebar)
            .frame(width: 180)

            Divider()

            Form {
                switch selectedPane {
                case .general: generalPane
                case .reminders: remindersPane
                case .calendars: calendarsPane
                case .updates: updatesPane
                case .about: aboutPane
                }
            }
            .formStyle(.grouped)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(minWidth: 640, idealWidth: 640, maxWidth: .infinity,
               minHeight: 460, idealHeight: 460, maxHeight: .infinity)
        .alert(
            "Unable to Update Launch at Login", isPresented: $isShowingLaunchAtLoginError,
            actions: {
                Button("OK", role: .cancel) {}
            },
            message: {
                Text(launchAtLoginErrorMessage ?? "An unknown error occurred.")
            })
    }

    /// The sidebar's selection: a List wants an optional, and a pane is always shown.
    private var paneSelection: Binding<SettingsPane?> {
        Binding(
            get: { selectedPane },
            set: { if let pane = $0 { selectedPane = pane } }
        )
    }

    @ViewBuilder private var generalPane: some View {
        Section {
            Toggle("Launch at Login", isOn: $launchAtLoginEnabled)
                .onChange(of: launchAtLoginEnabled) { _, newValue in
                    guard !isHandlingLaunchAtLoginChange else { return }
                    isHandlingLaunchAtLoginChange = true

                    do {
                        try LaunchAtLoginManager.setEnabled(newValue)
                    } catch {
                        launchAtLoginErrorMessage = error.localizedDescription
                        launchAtLoginEnabled.toggle()
                        isShowingLaunchAtLoginError = true
                    }

                    isHandlingLaunchAtLoginChange = false
                }
        }

        Section("Menu Bar") {
            menuBarIconPicker

            Toggle("Show Meeting Title in Menu Bar", isOn: $showMeetingTitleInMenu)
                .onChange(of: showMeetingTitleInMenu) { _, _ in
                    NotificationCenter.default.post(name: .refreshMeetings, object: nil)
                }

            Stepper(value: $menuBarLookaheadHours, in: ReminderPreferences.menuBarLookaheadHoursRange, step: 1) {
                HStack {
                    Text("Show next meeting")
                    Spacer()
                    Text("\(menuBarLookaheadHours) \(menuBarLookaheadHours == 1 ? "hour" : "hours") before")
                        .font(.body.monospacedDigit())
                        .foregroundColor(.secondary)
                }
            }
            .help("How long before it starts a meeting appears in the menu bar")
            .onChange(of: menuBarLookaheadHours) { _, newValue in
                ReminderPreferences.menuBarLookaheadHours = newValue
                NotificationCenter.default.post(name: .refreshMeetings, object: nil)
            }

            Toggle(isOn: $menuBarTodayOnly) {
                Text("Only today's meetings")
                Text("Show nothing in the menu bar once today is done, rather than tomorrow's first meeting.")
            }
            .onChange(of: menuBarTodayOnly) { _, _ in
                NotificationCenter.default.post(name: .refreshMeetings, object: nil)
            }

            Toggle("Show All-Day Events", isOn: $showAllDayEvents)
                .onChange(of: showAllDayEvents) { _, _ in
                    NotificationCenter.default.post(name: .refreshMeetings, object: nil)
                }

            Stepper(value: $daysToDisplay, in: 1...30, step: 1) {
                HStack {
                    Text("Days to show")
                    Spacer()
                    Text("\(daysToDisplay) \(daysToDisplay == 1 ? "day" : "days")")
                        .font(.body.monospacedDigit())
                        .foregroundColor(.secondary)
                }
            }
            .onChange(of: daysToDisplay) { _, newValue in
                ReminderPreferences.daysToDisplay = newValue
                NotificationCenter.default.post(name: .refreshMeetings, object: nil)
            }
        }
    }

    private var menuBarIconPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Icon")
                Spacer()
                Picker("Icon Appearance", selection: $menuBarIconAppearance) {
                    ForEach(MenuBarIconAppearance.allCases) { appearance in
                        Text(appearance.rawValue).tag(appearance)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                .onChange(of: menuBarIconAppearance) { _, _ in
                    NotificationCenter.default.post(name: .updateStatusBar, object: nil)
                }
            }

            HStack(spacing: 8) {
                ForEach(MenuBarIcon.allCases) { icon in
                    menuBarIconCard(icon)
                }
            }
        }
        .padding(.vertical, 2)
    }

    private func menuBarIconCard(_ icon: MenuBarIcon) -> some View {
        let isSelected = menuBarIcon == icon
        let nsImage = icon.image(appearance: menuBarIconAppearance)
        return Button {
            menuBarIcon = icon
            NotificationCenter.default.post(name: .updateStatusBar, object: nil)
        } label: {
            VStack(spacing: 6) {
                Image(nsImage: nsImage)
                    .renderingMode(menuBarIconAppearance.isMonochrome ? .template : .original)
                    .foregroundStyle(.primary)
                    .id("\(icon.rawValue)-\(menuBarIconAppearance.rawValue)")
                    .frame(width: 24, height: 22)
                Text(icon.rawValue)
                    .font(.caption)
                    .foregroundStyle(isSelected ? .primary : .secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isSelected ? Color.accentColor.opacity(0.14) : Color.primary.opacity(0.04))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(isSelected ? Color.accentColor : Color.primary.opacity(0.10),
                                  lineWidth: isSelected ? 2 : 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(icon.rawValue) (\(menuBarIconAppearance.rawValue))")
    }

    /// Tick boxes for the styles Random picks from.
    private var randomStylePicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Pick from")
                Spacer()
                Button("All") { setRandomStyles(Set(ReminderStyle.pickable)) }
                Button("None") { setRandomStyles([]) }
            }
            // As many columns as fit: three at the smallest window size, more when it's wider.
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 12, alignment: .top)],
                      alignment: .leading, spacing: 12) {
                ForEach(ReminderStyle.pickable) { style in
                    randomStyleCard(style)
                }
            }
            Text(randomStyles.isEmpty || randomStyles.count == ReminderStyle.pickable.count
                 ? "None or all ticked: any theme. Christmas comes up only in December and Tricky only on 1 April."
                 : "A different ticked theme for every reminder.")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }

    /// A theme's preview with its tick box and name under it; clicking the preview ticks it too.
    private func randomStyleCard(_ style: ReminderStyle) -> some View {
        let ticked = Binding(
            get: { randomStyles.contains(style) },
            set: { isTicked in
                var styles = randomStyles
                if isTicked { styles.insert(style) } else { styles.remove(style) }
                setRandomStyles(styles)
            }
        )
        return VStack(alignment: .leading, spacing: 4) {
            ThemePreview(style: style)
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(Color.accentColor, lineWidth: ticked.wrappedValue ? 2 : 0)
                )
                .contentShape(Rectangle())
                .onTapGesture { ticked.wrappedValue.toggle() }
                .overlay(alignment: .bottomTrailing) {
                    Button {
                        NotificationCenter.default.post(
                            name: .previewReminder, object: nil, userInfo: ["style": style.rawValue]
                        )
                    } label: {
                        Image(systemName: "eye.fill")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 20, height: 20)
                            .background(Circle().fill(Color.black.opacity(0.55)))
                    }
                    .buttonStyle(.plain)
                    .padding(4)
                    .help("Preview \(style.rawValue)")
                }
            Toggle(style.rawValue, isOn: ticked)
                .toggleStyle(.checkbox)
                .lineLimit(1)
        }
    }

    private func setRandomStyles(_ styles: Set<ReminderStyle>) {
        randomStyles = styles
        ReminderPreferences.randomStyles = styles
    }

    @ViewBuilder private var remindersPane: some View {
        Section("Look") {
            HStack {
                Picker("Reminder Style", selection: $reminderStyle) {
                    ForEach(ReminderStyle.allCases) { style in
                        Text(style.rawValue).tag(style)
                    }
                }

                Button {
                    NotificationCenter.default.post(name: .previewReminder, object: nil)
                } label: {
                    Image(systemName: "eye.fill")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .help("Preview Reminder")
            }

            if reminderStyle == .random {
                randomStylePicker
            }

            Toggle(isOn: Binding(
                get: { animateBackground ?? !reduceMotion },
                set: { animateBackground = $0 }
            )) {
                Text("Animate background")
                Text(animateBackground == nil && reduceMotion
                     ? "Off because Reduce Motion is on. Turn on to animate anyway."
                     : "Moving light in Sunset, Neon and Ocean; snow, toasters, steam, sand, stars, fish and the castaway in the others.")
            }
        }

        Section("Remind Me") {
            Toggle("1 minute before", isOn: $notifyOneMinute)
                .onChange(of: notifyOneMinute) { _, _ in
                    NotificationCenter.default.post(name: .refreshMeetings, object: nil)
                }
            Toggle("5 minutes before", isOn: $notifyFiveMinutes)
                .onChange(of: notifyFiveMinutes) { _, _ in
                    NotificationCenter.default.post(name: .refreshMeetings, object: nil)
                }
            Toggle("15 minutes before", isOn: $notifyFifteenMinutes)
                .onChange(of: notifyFifteenMinutes) { _, _ in
                    NotificationCenter.default.post(name: .refreshMeetings, object: nil)
                }
        }

        Section {
            Stepper(value: $snoozeMinutes, in: 1...30, step: 1) {
                HStack {
                    Text("Snooze for")
                    Spacer()
                    Text("\(snoozeMinutes) \(snoozeMinutes == 1 ? "minute" : "minutes")")
                        .font(.body.monospacedDigit())
                        .foregroundColor(.secondary)
                }
            }

            HStack {
                Picker("Sound", selection: $selectedSoundName) {
                    ForEach(soundOptions, id: \.self) { name in
                        Text(name).tag(name)
                    }
                }
                .onChange(of: selectedSoundName) { _, _ in
                    playSelectedSound()  // Preview the newly chosen sound.
                }

                Button(action: playSelectedSound) {
                    Image(systemName: "speaker.wave.2.fill")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .help("Play Sound")
            }
        }
    }

    @ViewBuilder private var calendarsPane: some View {
        Section {
            if calendarSelectionViewModel.calendarOptions.isEmpty {
                Text("No calendars available")
                    .foregroundColor(.secondary)
            } else {
                ForEach(calendarSelectionViewModel.calendarOptions) { option in
                    calendarToggle(for: option)
                }
            }
        } header: {
            Text("Show meetings from these calendars")
        }
    }

    @ViewBuilder private var updatesPane: some View {
        Section {
            Toggle("Automatically check for updates", isOn: Binding(
                get: { appUpdater.automaticallyChecksForUpdates },
                set: { appUpdater.automaticallyChecksForUpdates = $0 }
            ))
            Toggle("Automatically install updates", isOn: Binding(
                get: { appUpdater.automaticallyDownloadsUpdates },
                set: { appUpdater.automaticallyDownloadsUpdates = $0 }
            ))
            .disabled(!appUpdater.automaticallyChecksForUpdates)
        }

        Section {
            HStack {
                Spacer()
                Button("Check for Updates…") {
                    appUpdater.checkForUpdates()
                }
                .disabled(!appUpdater.canCheckForUpdates)
            }
        }
    }

    @ViewBuilder private var aboutPane: some View {
        Section {
            VStack(spacing: 10) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 96, height: 96)
                Text("FullscreenReminder")
                    .font(.title2.weight(.semibold))
                Text(versionLabel)
                    .font(.callout)
                    .foregroundColor(.secondary)
                    .textSelection(.enabled)
                Text("Full-screen reminders for your meetings, so they can't be overlooked.")
                    .font(.callout)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
        }
    }

    private var versionLabel: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String
        if let version, let build, build != version {
            return "Version \(version) (\(build))"
        }
        if let version {
            return "Version \(version)"
        }
        return ""
    }

    private func playSelectedSound() {
        previewSound?.stop()

        if let url = ReminderPreferences.soundURL(for: selectedSoundName),
            let sound = NSSound(contentsOf: url, byReference: true)
        {
            previewSound = sound
            if sound.play() == false {
                NSSound.beep()
            }
        } else if let sound = NSSound(named: NSSound.Name(selectedSoundName)) {
            previewSound = sound
            if sound.play() == false {
                NSSound.beep()
            }
        } else {
            NSSound.beep()
        }
    }

    private func calendarToggle(for option: CalendarOption) -> some View {
        Button {
            calendarSelectionViewModel.toggleSelection(for: option.id)
        } label: {
            HStack(spacing: 12) {
                Circle()
                    .fill(option.color.flatMap { Color(nsColor: $0) } ?? Color.secondary)
                    .frame(width: 10, height: 10)
                Text(option.name)
                    .foregroundColor(.primary)
                Spacer()
                Image(systemName: option.isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(option.isSelected ? .accentColor : .secondary)
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }
}

/// The categories in the Settings sidebar.
enum SettingsPane: String, CaseIterable, Identifiable {
    case general, reminders, calendars, updates, about

    var id: String { rawValue }

    var title: String {
        switch self {
        case .general: return "General"
        case .reminders: return "Reminders"
        case .calendars: return "Calendars"
        case .updates: return "Updates"
        case .about: return "About"
        }
    }

    var icon: String {
        switch self {
        case .general: return "gearshape"
        case .reminders: return "bell.badge"
        case .calendars: return "calendar"
        case .updates: return "arrow.down.circle"
        case .about: return "info.circle"
        }
    }
}
