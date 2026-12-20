# FullscreenReminder

A macOS menu bar application that reminds you about upcoming meetings from your calendar. It's designed to grab your attention by showing a full-screen reminder, ensuring you never miss a meeting again.

![The full-screen reminder (Glassmorphism theme)](docs/screenshots/reminder-glassmorphism.png)

## Who it's for

The usual meeting notification is a small banner in the corner of the screen that slides away after a few seconds. If you are deep in focus, it is easy to miss, and just as easy to dismiss on reflex and forget a moment later.

That happens to everyone, but it is especially common for people with **ADHD** or **autism**, where hyperfocus, time blindness and switching between tasks can make a passing banner almost invisible. The result is the same each time: you look up and the meeting started ten minutes ago.

FullscreenReminder takes the whole screen instead. It can't slide out of view, it tells you how long until the meeting starts, and the button to join is right there. You decide what happens next: join, snooze for a few minutes, or dismiss it on purpose.

## Features

- **Full-Screen Reminders:** A reminder that covers the screen so it can't be overlooked, while staying quiet when your screen is locked (and briefly after launch or unlock).
- **Customisable Reminder Times & Sound:** Get reminded 1, 5 and/or 15 minutes before a meeting, with your choice of notification sound.
- **Join Now or Automatically at Start:** Join Google Meet calls and meeting URLs in one click from the reminder or menu bar, or hold **Shift** on the reminder (**Automatically join**) to open the call right as the meeting starts.
- **Snooze & Dismiss Controls:** Snooze brings the reminder back a few minutes later, clamped so it never fires after the meeting has started. Hold **Shift** when dismissing (**Dismiss All**) to skip remaining reminders for that meeting, or press **Esc** at any time.
- **Dismiss Cancelled or Ended-Early Meetings:** Hover a meeting in the menu bar list for its close button (or right-click → **Dismiss**) to grey it out, clear it from the menu bar, and silence its reminders until it would have ended; restore it whenever you like.
- **Fourteen Themes & Customisable Random Mode:** Fourteen looks — from subtle frosted glass and calm light paper to animated scenes that track your countdown or nod to classic 1990s screensavers — or **Random** (the default), where you can tick your favourites and preview any theme full-screen.
- **Tailored Menu Bar:** Choose from five menu bar icons (**Ribbon**, **Bell**, **Calendar**, **Clock**, **Alarm**) in **Color** or **Monochrome**, set how early the next meeting appears (1–24 hours before), and optionally show **only today's meetings** once your day is done.
- **Calendar Integration & Background Sync:** Works with macOS Calendar and any calendars connected to it, refreshing calendar sources in the background even when Calendar.app isn't open, with per-calendar selection and click-to-open in Calendar.
- **Launch at Login & Automatic Updates:** Registers as a standard macOS Login Item (`System Settings → General → Login Items`) and updates itself in the background with [Sparkle](https://sparkle-project.org).

## Screenshots

### Reminder themes

Pick a theme under **Settings → Reminders → Reminder Style**; the eye button next to the picker (or on the corner of any theme card) opens a full-screen preview.

| Glassmorphism | Classic |
| --- | --- |
| ![Glassmorphism](docs/screenshots/reminder-glassmorphism.png) | ![Classic](docs/screenshots/reminder-classic.png) |
| **Sunset** | **Neon** |
| ![Sunset](docs/screenshots/reminder-sunset.png) | ![Neon](docs/screenshots/reminder-neon.png) |
| **Ocean** | **Paper** |
| ![Ocean](docs/screenshots/reminder-ocean.png) | ![Paper](docs/screenshots/reminder-paper.png) |
| **Christmas** | **Toasters** |
| ![Christmas](docs/screenshots/reminder-christmas.png) | ![Toasters](docs/screenshots/reminder-toasters.png) |
| **Coffee** | **Hourglass** |
| ![Coffee](docs/screenshots/reminder-coffee.png) | ![Hourglass](docs/screenshots/reminder-hourglass.png) |
| **Starfield** | **Fish Tank** |
| ![Starfield](docs/screenshots/reminder-starfield.png) | ![Fish Tank](docs/screenshots/reminder-fish-tank.png) |
| **Castaway** | **Tricky** |
| ![Castaway](docs/screenshots/reminder-castaway.png) | ![Tricky](docs/screenshots/reminder-tricky.png) |

Glassmorphism and Classic show a blurred, darkened view of your desktop behind the reminder; the other themes cover it completely. **Paper** is a light theme, for anyone who finds dark, high-contrast screens too intense. **Christmas** is a snowy winter night with snow building up in drifts along the bottom while Santa trots past on his reindeer sleigh. **Toasters** is a nod to the 1990s screensavers: winged chrome toasters popping their toast and slices of toast flying across a starry night. **Coffee** fills the screen with steaming coffee as the meeting gets closer; once it starts, the steam stops and the coffee goes cold. **Hourglass** runs out by the start, then turns over and runs red through the meeting. **Starfield** flies through the stars, faster and faster as the meeting nears. **Fish Tank** is an aquarium where nothing stands still: textured tropical fish tow the meeting's name, the time and countdown, and the buttons to and fro across the screen, and pause while the pointer is over what they tow. **Castaway** is a painterly nod to the 1990s *Johnny Castaway* screensaver: a lone castaway on a tiny tropical sandbar beneath a swaying coconut palm, fishing, pacing, napping until a coconut drops, tending a driftwood fire, and waving at a passing steamer with a signal bonfire as the meeting begins. **Tricky** is a prank: the Dismiss button runs away from the pointer for a while before giving up. Escape always closes the reminder.

**Random**, the default, gives you a different theme for every reminder, never the same one twice in a row. Under **Settings → Reminders**, each theme appears as a preview card you can click to tick or untick (with an eye button on every card to try it full-screen). Random picks only from the ticked themes; with none or all ticked it picks from every theme, and then Christmas only comes up in December and Tricky only on 1 April. Ticked, or chosen yourself, they show any time.

In Sunset, Neon and Ocean the light moves slowly: the sun sways, the neon glows circle each other, and the ocean swells to and fro. In Christmas, snow falls and drifts. In Toasters, the toasters flap their wings and pop their toast; steam, sand, stars, fish and the castaway animate in the others. Coffee and Hourglass still follow the countdown when the background stands still. Switch motion off under **Settings → Reminders → Animate background**. Until you set that switch, the backgrounds stand still when **Reduce Motion** is on in macOS's Accessibility settings; once you turn it on, they move even with Reduce Motion on.

### Meetings in the menu bar

Click the menu bar item to see **Today** (always listed, showing *"Nothing more today"* once your day is clear) and the coming days' meetings, join a call, search by title or location, click an event to open it in Calendar, or hover a card (or right-click) to dismiss a meeting that ended early or was cancelled.

<img src="docs/screenshots/meetings.png" alt="Meetings list" width="360">

### Settings

The resizable Settings window is grouped in a sidebar: **General** (Launch at Login, colour and monochrome menu bar icons, menu bar lookahead, and today-only filtering), **Reminders** (style, Random theme picker, background animation, reminder lead times, snooze and sound), **Calendars**, **Updates** and **About**.

<img src="docs/screenshots/settings.png" alt="Settings, Reminders pane" width="640">

<img src="docs/screenshots/settings-general.png" alt="Settings, General pane" width="640">

## Development

Building, signing, releases and in-app updates are described in [DEVELOPMENT.md](DEVELOPMENT.md).
