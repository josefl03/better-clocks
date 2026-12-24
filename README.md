<div align="center">

<img src="data/icons/hicolor/scalable/apps/org.gnome.clocks.svg" width="112" alt="">

# Better Clocks

**GNOME Clocks, with alarms and timers that don't give up.**

[![CI](https://github.com/josefl03/better-clocks/actions/workflows/ci.yml/badge.svg)](https://github.com/josefl03/better-clocks/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/josefl03/better-clocks)](https://github.com/josefl03/better-clocks/releases/latest)
[![License: GPL v2+](https://img.shields.io/badge/license-GPL--2.0--or--later-blue.svg)](LICENSE.md)

<img src="data/screenshots/ringing.png" width="360" alt="A finished tea timer highlighted in red with Stop and +5 min buttons, above a running timer and a stopwatch">
&nbsp;&nbsp;
<img src="data/screenshots/timers.png" width="360" alt="Timers showing their end time, one of them with 5 extra minutes">

</div>

A timer that beeps once while you are in another room is easy to miss. Better Clocks keeps
ringing until you answer it, tells you when each timer ends, and keeps counting while the
computer sleeps. It is a fork of [GNOME Clocks](https://gitlab.gnome.org/GNOME/gnome-clocks)
50.0 and keeps its world clocks, alarms, stopwatches and timers.

## What it changes

| | GNOME Clocks 50.0 | Better Clocks |
|---|---|---|
| Finished timer | Sounds once | Rings and flashes until you press Stop |
| Unanswered alarm | Stops after a set time (5 min by default) | Rings until you press Stop |
| Snooze | Alarms only, length configurable | Alarms and timers, +5 min, up to 3 times |
| End time of a timer | Not shown | On every running timer |
| After snoozing a timer | Not available | Shows the duration plus the extra time |
| Computer suspended | Timers and stopwatches stop counting | They keep counting |
| Timers and stopwatches | Separate tabs, one stopwatch | One list, several named stopwatches |
| Order | Sorted by the app | Yours: drag and drop, or Alt+Up and Alt+Down |
| Smallest window | 360 x 294 | 240 x 180 |
| Alarm sound | Stock sounds | Adds a soft chime, used by default |

The snooze length is fixed at 5 minutes: the settings for ring and snooze duration are gone.

<div align="center">
<img src="data/screenshots/compact.png" width="240" alt="Better Clocks shrunk to a small window showing one running timer">
</div>

## Install

Ubuntu 26.04 on amd64: download the `.deb` from the
[latest release](https://github.com/josefl03/better-clocks/releases/latest), then:

    sudo apt install ./better-clocks_*_amd64.deb

It replaces the `gnome-clocks` package and keeps your alarms, timers and cities, because both
use the same settings. To go back:

    sudo apt install gnome-clocks

Quit a running instance after installing or removing: `gapplication action org.gnome.clocks quit`.

### Build from source

Needs GTK 4.15 or newer and libadwaita.

    sudo apt install meson valac libadwaita-1-dev libgweather-4-dev libgeocode-glib-dev \
        libgnome-desktop-4-dev libgeoclue-2-dev libicu-dev gettext itstool vorbis-tools \
        desktop-file-utils appstream
    meson setup _build --prefix=/usr/local
    meson compile -C _build
    meson test -C _build
    sudo meson install -C _build

Other distributions and versions are untested.

## Good to know

- Alarms ring only while the app runs. Closing the window keeps it running.
- A running timer is not saved if you quit the app.
- The new strings are in English only.

## Contributing

Bug reports and pull requests are welcome: see [CONTRIBUTING.md](CONTRIBUTING.md).
[ARCHITECTURE.md](ARCHITECTURE.md) explains how the code is organised.

## Credits and license

GNOME Clocks was written by the people listed in [AUTHORS.md](AUTHORS.md). Better Clocks is an
independent fork: it is not affiliated with or endorsed by the GNOME Project. Please report
its bugs here, not to GNOME.

[GPL-2.0-or-later](LICENSE.md).
