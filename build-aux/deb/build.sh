#!/bin/sh
# Build a .deb that replaces the distribution gnome-clocks package.
# Usage: build-aux/deb/build.sh [output-directory]   (run from the repository root)
set -eu
out=$(realpath -m "${1:-dist}")
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
root=$work/root

meson setup "$work/build" --prefix=/usr --buildtype=release
DESTDIR="$root" meson install -C "$work/build"

version=$(meson introspect "$work/build" --projectinfo | python3 -c 'import json,sys; print(json.load(sys.stdin)["version"])')
arch=$(dpkg --print-architecture)

# dpkg-shlibdeps only runs next to a debian/control file
mkdir -p "$work/debian" "$root/DEBIAN" "$out"
printf 'Source: better-clocks\n\nPackage: better-clocks\nArchitecture: any\n' > "$work/debian/control"
libs=$(cd "$work" && dpkg-shlibdeps -O root/usr/bin/gnome-clocks | sed 's/^shlibs:Depends=//')

cat > "$root/DEBIAN/control" <<CONTROL
Package: better-clocks
Version: $version
Architecture: $arch
Maintainer: josefl03 <116733998+josefl03@users.noreply.github.com>
Installed-Size: $(du -ks "$root/usr" | cut -f1)
Depends: $libs, geoclue-2.0, dconf-gsettings-backend | gsettings-backend
Provides: gnome-clocks
Conflicts: gnome-clocks
Replaces: gnome-clocks
Section: utils
Priority: optional
Homepage: https://github.com/josefl03/better-clocks
Description: GNOME Clocks with alarms and timers that do not give up
 Alarms and timers ring until you stop them, timers show when they end,
 and the count goes on while the computer is suspended.
CONTROL

dpkg-deb --build --root-owner-group "$root" "$out/better-clocks_${version}_${arch}.deb"
