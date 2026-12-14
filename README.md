# FullscreenReminder

A macOS menu bar application that reminds you about upcoming meetings from your calendar. It's designed to grab your attention by showing a full-screen reminder, ensuring you never miss a meeting again.

![The full-screen reminder (Glassmorphism theme)](docs/screenshots/reminder-glassmorphism.png)

## Who it's for

The usual meeting notification is a small banner in the corner of the screen that slides away after a few seconds. If you are deep in focus, it is easy to miss, and just as easy to dismiss on reflex and forget a moment later.

That happens to everyone, but it is especially common for people with **ADHD** or **autism**, where hyperfocus, time blindness and switching between tasks can make a passing banner almost invisible. The result is the same each time: you look up and the meeting started ten minutes ago.

FullscreenReminder takes the whole screen instead. It can't slide out of view, it tells you how long until the meeting starts, and the button to join is right there. You decide what happens next: join, snooze for a few minutes, or dismiss it on purpose.

## Features

- **Full-Screen Reminders:** A reminder that covers the screen, so it can't be overlooked.
- **Customizable Reminder Times:** 1, 5 and/or 15 minutes before the meeting.
- **Join in One Click:** Join the meeting (Google Meet links and meeting URLs) straight from the reminder or the menu.
- **Snooze:** Bring the reminder back a few minutes later, but never after the meeting has started.
- **Themes:** Six looks for the reminder, from calm to loud, with gently moving backgrounds, or Random for a different one each time (see below).
- **Menu Bar Integration:** See your next meeting at a glance in the menu bar, and the coming days' meetings in a list.
- **Calendar Integration:** Works with the macOS Calendar app and any calendars you have connected to it.

## Screenshots

### Reminder themes

Pick a theme under **Settings → Reminder Style**; the eye button next to it shows a preview.

| Glassmorphism | Classic |
| --- | --- |
| ![Glassmorphism](docs/screenshots/reminder-glassmorphism.png) | ![Classic](docs/screenshots/reminder-classic.png) |
| **Sunset** | **Neon** |
| ![Sunset](docs/screenshots/reminder-sunset.png) | ![Neon](docs/screenshots/reminder-neon.png) |
| **Ocean** | **Paper** |
| ![Ocean](docs/screenshots/reminder-ocean.png) | ![Paper](docs/screenshots/reminder-paper.png) |

Glassmorphism and Classic show a blurred, darkened view of your desktop behind the reminder; the other themes cover it completely. Paper is a light theme, for anyone who finds dark, high-contrast screens too intense. **Christmas** is a snowy winter night with snow falling and Santa trotting past on his reindeer sleigh. **Toasters** is a nod to the 1990s screensavers: winged chrome toasters and slices of toast flying across a starry night. **Coffee** fills the screen with coffee as the meeting gets closer; once it starts, the steam stops and the coffee goes cold. **Hourglass** runs out by the start, then turns over and runs red through the meeting. **Starfield** flies through the stars, faster and faster as the meeting nears. **Fish Tank** is an aquarium where nothing stands still: fish tow the meeting's name, the time and countdown, and the buttons to and fro across the screen, and stop while the pointer is over what they tow. **Castaway** is a painterly nod to the 1990s *Johnny Castaway* screensaver: a lone castaway on a tiny tropical sandbar beneath a swaying coconut palm, fishing, pacing, napping until a coconut drops, tending a driftwood fire, and waving at a passing steamer with a signal bonfire as the meeting begins. **Tricky** is a prank: the Dismiss button runs away from the pointer for a while before giving up. Escape always closes the reminder.

**Random**, the default, gives you a different theme for every reminder, never the same one twice in a row. Tick the themes you like under it and Random picks only from those; with none or all ticked it picks from every theme, and then Christmas only comes up in December and Tricky only on 1 April. Ticked, or chosen yourself, they show any time. (Random (Solid) is gone: if you used it, Random now starts with the themes that cover the desktop ticked.)

In Sunset, Neon and Ocean the light moves slowly: the sun sways, the neon glows circle each other, and the ocean swells to and fro. In Christmas, snow falls. In Toasters, the toasters fly past, flapping their wings; the steam, sand, stars and fish move in the others. Coffee and Hourglass still follow the countdown when the background stands still. Switch it off under **Settings → Reminders → Animate background**. Until you set that switch, the backgrounds stand still when **Reduce Motion** is on in macOS's Accessibility settings; once you turn it on, they move even with Reduce Motion on.

### Meetings in the menu bar

Click the menu bar item to see today's and the coming days' meetings, join one, or search them.

<img src="docs/screenshots/meetings.png" alt="Meetings list" width="360">

### Settings

Settings are grouped in a sidebar: General, Reminders (style, when to remind, snooze and sound), Calendars, Updates and About.

<img src="docs/screenshots/settings.png" alt="Settings, Reminders pane" width="640">

The screenshots use made-up meetings.

## Development

Building, signing, releases and in-app updates are described in [DEVELOPMENT.md](DEVELOPMENT.md).
