# Better Clocks: architecture

A private fork of gnome-clocks 50.0 (Vala, GTK 4, libadwaita) with alarms and timers that
ring until the user answers, stopwatches and timers in one list, counting that survives
suspend, and a smaller minimum window.

## Build, test, install

    meson setup _build --prefix=/usr/local
    ninja -C _build
    meson test -C _build
    sudo meson install -C _build

The install under `/usr/local` takes precedence over the distribution package, which
stays installed. Uninstall:

    sudo ninja -C _build uninstall
    sudo glib-compile-schemas /usr/local/share/glib-2.0/schemas

## Parts this fork touches

| Path | Contents |
|---|---|
| `src/chronometer.vala`, `src/cutils.c` | elapsed time on CLOCK_BOOTTIME |
| `src/utils.vala` | `Bell` (looping sound) |
| `src/timer-face.vala` | the Timers tab: list, reordering, bell, notifications |
| `src/timer-{item,row,setup}.vala` | countdown timers |
| `src/stopwatch-{item,row,lap,laps-row}.vala` | stopwatches and laps |
| `src/alarm-{item,face,row}.vala` | alarms: ringing, snooze, missed |
| `src/widgets.vala` | `ContentStore` (ordered list, `move`, serialization) |
| `src/window.vala`, `data/ui/window.ui` | tabs, shortcuts, breakpoints |
| `data/css/gnome-clocks.css` | ringing highlight, row spacing, compact style |
| `data/sounds/alarms/digital-alarm.flac` | default sound, from `build-aux/make-digital-alarm.py` |
| `tests/` | chronometer and item tests |

## Data in GSettings (`org.gnome.clocks`)

`timers`: the Timers tab, in the user's order.

- Timer: `{'duration': <int32 seconds>, 'name': <string>}`, the same as upstream.
- Stopwatch: `{'type': <'stopwatch'>, 'name': <string>}`. Stock gnome-clocks skips entries
  without a duration, so going back to it is safe (it drops them when it next saves).
- Running state, laps and a timer's snooze count are not persisted.

`alarms`: upstream keys, minus ring and snooze durations (ignored on load). `ring_time`
is present while the alarm is active. `snooze_count` (int32, omitted when 0) is the
number of snoozes used in the current occurrence.

`org.gnome.clocks.state.window` `panel-id`: the stored value `stopwatch` opens the Timers tab.

## Behaviour

- Ringing never times out. Only Stop or "+5 min" ends it, at most 3 snoozes of 5 minutes.
- An alarm more than 5 minutes late when loaded is marked missed instead of ringing.
- Alarms ring only while the app runs; closing the window keeps it running.
- Snoozed alarms are polled every second, because `WallClock` ticks once a minute.
- A timer notifies only if the window is not focused; an alarm always does.

## Decisions that are not obvious

- **CLOCK_BOOTTIME** for timers and stopwatches. `GLib.Timer` uses CLOCK_MONOTONIC, which
  stops during suspend. Wall clock time would jump on manual or NTP changes.
  Elapsed time is always `now - start`, never added up per tick.
- **One bell for all timers**, owned by the face: it rings while any timer is ringing.
  Each alarm has its own.
- **MediaFile objects are reused.** Finalizing a `Gtk.MediaFile` can segfault inside
  GstPlay, so `Bell` keeps stopped ones in a static pool and never releases them.
- **Focus is cleared when something starts ringing**, so Space or Enter on a previously
  focused button cannot reach Stop. Escape pauses running items and ignores ringing ones.
  Stop is also not in the same `GtkStack` as Pause, which would hand it the focus.
- **No automatic sorting in the Timers tab**: it would undo the manual order.
  Alarms stay sorted by time.
- **Rows are rebuilt on reorder**, so a row must render any item state from the item alone.
- **Closures must not keep a row alive.** A Vala closure block in an instance method holds
  a reference to `self`; if the row owns the closure, it is never freed. Use a static
  helper, or `controller.widget` instead of capturing the row.
- **Breakpoint order in `window.ui` matters**: only the last matching one applies, so each
  one lists every setter it needs.
- **`Window.compact` has a getter** because `AdwBreakpoint` reads the old value to restore it.
