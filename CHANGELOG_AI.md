# Changelog

## 2026-12-24: public release as Better Clocks (50.0-better.2)

- Visible name "Better Clocks" and a new icon. App id, binary and settings unchanged.
- README, community files, screenshots, GitHub Actions CI and a `.deb` release.
- The title is hidden in compact windows: it did not fit at 240 px.

## 2026-12-24: end time and extra time on timers

- A running timer shows when it ends ("Ends at 13:50"); a ringing one shows when
  it ended.
- After "+5 min" the row also shows the programmed duration plus the added time
  ("30:00 + 5:00 extra"), instead of looking like a new 5 minute timer.

## 2026-12-24: softer alarm sound

- The default sound is now a soft mallet chime (C5 E5 G5 C6, peak -9 dBFS). The
  previous 2048 Hz beep hurt the ears. File name and resource URI do not change,
  so saved alarms use the new sound.

## 2026-12-24: maintenance notes

- `ARCHITECTURE.md`: build dependencies, updating from GNOME and manual checks.

## 2026-12-24: Better Clocks 50.0-better.1 (from gnome-clocks 50.0)

- **Suspend no longer pauses the count.** Cause: `GLib.Timer` uses CLOCK_MONOTONIC, which
  does not advance while the machine is suspended. Replaced by `Utils.Chronometer` on
  CLOCK_BOOTTIME.
- **Alarms and timers ring until answered**, with "+5 min" at most 3 times, so that one
  cannot be missed because the sound stopped by itself. New default "Digital Alarm" sound.
- Alarms: the full-screen ringing panel is gone (it hid the list and showed one alarm at a
  time); the row itself flashes. Ring and snooze duration settings removed.
- **Stopwatches and timers share the Timers tab**: several named stopwatches, manual order
  by drag and drop or Alt+Up/Down, no automatic sorting.
- **Minimum window 240x180** (was 360x294), with a compact style, to keep a timer in a corner.
- Fixed: a segfault when a `Gtk.MediaFile` was finalized after ringing (files are reused),
  and timer rows that were never freed.
