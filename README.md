# Celestune Bar for Omarchy

A unified Omarchy bar widget containing a calendar with your real events,
weather summary and forecast, and MPRIS media controls. Celestune Bar is
built natively for Omarchy and uses Omarchy's existing weather and media
facilities.

Events come from `~/.local/state/omarchy/calendar-events.json`, written by
Celestune's own sync. Connect a calendar with:

```bash
~/.config/omarchy/plugins/celestune-bar/sync/setup
```

Press Enter at the first question to use a secret iCal address. No Cloud
project, no website, and the feed does not expire after seven days. That path
is read only. Options 2 and 3 are the Google Cloud login, for creating and
editing events from the panel.

![Celestune preview](preview.png)

## Features

- Current weather and a three-day forecast.
- Monthly calendar with today highlighting and event dots from your calendars.
- Click a day to slide in that day's agenda, quick add, and next-up card.
- Event details, edit/delete, Join, and desktop reminders.
- MPRIS album art, track details, playback controls, seek, and volume.
- Compact bar label combining time, weather, and the active track.
- Theme-aware styling using Omarchy Shell colors and spacing.

## Requirements

- Omarchy Shell with its built-in weather and media services.
- An MPRIS-compatible player for media information and controls.

Connecting a calendar uses `sync/setup` inside this plugin. The secret iCal
path needs `python-icalendar` and `python-recurring-ical-events`, which the
setup installs. The Google Cloud path needs `gcloud` and the Google Workspace
CLI (`gws`).

## Installation

```bash
omarchy plugin add https://github.com/FlipZ3ro/celestune-bar.git --enable
```

Celestune Bar is placed in the center section by default. You can reposition
it through Omarchy's bar configuration.

## Controls

- Left click: open or close the dashboard.
- Middle click: play or pause media.
- Right click: refresh weather.
- Scroll: previous or next track.
- In the dashboard: click a day for the agenda; click the month title to
  return to today and collapse it; gear opens calendar settings; Esc backs
  out one step at a time.

## Removal

```bash
omarchy plugin remove celestune-bar
```

## License

Celestune Bar is licensed under the GNU General Public License v3.0 only.

Calendar event logic and several agenda/event components are derived from
[tmn73.calendar](https://github.com/tmn73/omarchy-calendar) (MIT), including
`sync/`. See `NOTICE` and `LICENSE.MIT`.
