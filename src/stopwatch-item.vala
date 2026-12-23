/*
 * Copyright (C) 2026  Better Clocks contributors
 *
 * This program is free software; you can redistribute it and/or
 * modify it under the terms of the GNU General Public License
 * as published by the Free Software Foundation; either version 2
 * of the License, or (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program; if not, write to the Free Software
 * Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301, USA.
 */

namespace Clocks {
namespace Stopwatch {

public class Item : Object, ContentItem {
    public enum State {
        RESET,
        RUNNING,
        STOPPED
    }

    public string? name { get; set; default = ""; }
    public State state { get; private set; default = State.RESET; }
    // Newest lap first
    public ListStore laps { get; private set; }

    private Utils.Chronometer chronometer;

    construct {
        laps = new ListStore (typeof (Lap));
        chronometer = new Utils.Chronometer ();
        chronometer.stop ();
        chronometer.reset ();
    }

    public Item (string name = "") {
        Object (name: name);
    }

    public double elapsed () {
        return chronometer.elapsed ();
    }

    public void start () {
        if (state == State.RESET) {
            chronometer.start ();
        } else {
            chronometer.continue ();
        }
        state = State.RUNNING;
    }

    public void pause () {
        if (state == State.RUNNING) {
            chronometer.stop ();
            state = State.STOPPED;
        }
    }

    public void reset () {
        chronometer.stop ();
        chronometer.reset ();
        laps.remove_all ();
        state = State.RESET;
    }

    public void lap () {
        if (state != State.RUNNING) {
            return;
        }

        double previous = 0;
        for (var i = 0; i < laps.get_n_items (); i++) {
            previous += ((Lap) laps.get_item (i)).duration;
        }
        laps.insert (0, new Lap ((int) laps.get_n_items () + 1, elapsed () - previous));
    }

    // Only the name is persisted. Entries without duration are skipped by
    // the stock gnome-clocks.
    public void serialize (GLib.VariantBuilder builder) {
        builder.open (new GLib.VariantType ("a{sv}"));
        builder.add ("{sv}", "type", new GLib.Variant.string ("stopwatch"));
        builder.add ("{sv}", "name", new GLib.Variant.string (name ?? ""));
        builder.close ();
    }

    // Returns null if the entry is not a stopwatch
    public static Item? deserialize (Variant variant) {
        string type;
        if (!variant.lookup ("type", "s", out type) || type != "stopwatch") {
            return null;
        }

        string name;
        if (!variant.lookup ("name", "s", out name)) {
            name = "";
        }
        return new Item (name);
    }
}

} // namespace Stopwatch
} // namespace Clocks
