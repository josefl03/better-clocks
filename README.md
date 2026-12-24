# Better Clocks

A private fork of gnome-clocks 50.0. Differences from upstream:

- Alarms and timers ring until you press Stop or "+5 min" (at most 3 times).
- Each timer shows its end time and, after "+5 min", the duration plus the extra time.
- Stopwatches and timers are in one tab, with names and manual ordering.
- Suspending the computer does not stop the count.
- The window can shrink to 240x180.

Build and install over the distribution package (dependencies as for gnome-clocks):

    meson setup _build --prefix=/usr/local
    ninja -C _build
    sudo meson install -C _build

Details and uninstall steps are in [ARCHITECTURE.md](ARCHITECTURE.md).

# GNOME Clocks

A simple clock application for GNOME. It includes world clocks, alarms,
a stopwatch and a timer.

<a href='https://flathub.org/apps/details/org.gnome.clocks'><img width='190px' alt='Download on Flathub' src='https://flathub.org/api/badge?svg&locale=en'/></a>

## Useful links

- Homepage: <https://apps.gnome.org/Clocks>
- Report issues: <https://gitlab.gnome.org/GNOME/gnome-clocks/issues/>
- Donate: <https://www.gnome.org/donate/>
- Translate: <https://l10n.gnome.org/module/gnome-clocks/>
