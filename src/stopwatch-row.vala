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

[GtkTemplate (ui = "/org/gnome/clocks/ui/stopwatch-row.ui")]
public class Row : Gtk.ListBoxRow {
    public Item item { get; construct; }

    private uint tick_id = 0;

    [GtkChild]
    private unowned Gtk.Label time_label;
    [GtkChild]
    private unowned Gtk.Label name_label;
    [GtkChild]
    private unowned Gtk.Stack name_stack;
    [GtkChild]
    private unowned Gtk.Revealer name_revealer;
    [GtkChild]
    private unowned Gtk.Entry title;
    [GtkChild]
    private unowned Gtk.Stack start_stack;
    [GtkChild]
    private unowned Gtk.Stack reset_stack;
    [GtkChild]
    private unowned Gtk.Stack delete_stack;
    [GtkChild]
    private unowned Gtk.ListBox laps_list;

    public signal void deleted ();

    construct {
        // Force LTR since we do not want to reverse [hh] : [mm] : [ss]
        time_label.set_direction (Gtk.TextDirection.LTR);

        item.bind_property ("name", name_label, "label", BindingFlags.SYNC_CREATE);
        item.bind_property ("name", title, "text", BindingFlags.SYNC_CREATE | BindingFlags.BIDIRECTIONAL);
        item.notify["state"].connect (update_state);

        bind_laps (laps_list, item.laps);
        item.laps.items_changed.connect (update_laps_visibility);
        update_laps_visibility ();

        map.connect (update_state);
        unmap.connect (remove_tick);

        update_state ();
    }

    public Row (Item item) {
        Object (item: item);
    }

    // Static so that the closure does not hold a reference to the row, which
    // would leak it
    private static void bind_laps (Gtk.ListBox list, ListStore laps) {
        list.bind_model (laps, (lap) => create_lap_row (laps, (Lap) lap));
    }

    private static Gtk.Widget create_lap_row (ListStore laps, Lap lap) {
        // Laps are stored newest first, numbered from 1
        Lap? before = null;
        if (lap.index > 1) {
            before = (Lap) laps.get_item (laps.get_n_items () - lap.index + 1);
        }
        return new LapsRow (lap, before);
    }

    private void update_laps_visibility () {
        laps_list.visible = item.laps.get_n_items () > 0;
    }

    [GtkCallback]
    private void on_start_button_clicked () {
        item.start ();
    }

    [GtkCallback]
    private void on_pause_button_clicked () {
        item.pause ();
    }

    [GtkCallback]
    private void on_reset_button_clicked () {
        item.reset ();
    }

    [GtkCallback]
    private void on_lap_button_clicked () {
        item.lap ();
    }

    [GtkCallback]
    private void on_delete_button_clicked () {
        deleted ();
    }

    private void update_state () {
        var running = item.state == Item.State.RUNNING;
        var reset = item.state == Item.State.RESET;

        start_stack.visible_child_name = running ? "pause" : "start";
        reset_stack.visible_child_name = running ? "lap" : (reset ? "empty" : "reset");
        delete_stack.visible_child_name = running ? "empty" : "button";
        name_stack.visible_child_name = reset ? "edit" : "display";
        name_revealer.reveal_child = reset || name_label.label != "";

        if (running) {
            time_label.add_css_class ("accent");
        } else {
            time_label.remove_css_class ("accent");
        }
        if (reset) {
            time_label.add_css_class ("dimmed");
        } else {
            time_label.remove_css_class ("dimmed");
        }

        update_time ();

        if (running && get_mapped ()) {
            if (tick_id == 0) {
                tick_id = add_tick_callback (tick_cb);
            }
        } else {
            remove_tick ();
        }
    }

    private bool tick_cb (Gtk.Widget widget, Gdk.FrameClock frame_clock) {
        update_time ();
        return Source.CONTINUE;
    }

    private void remove_tick () {
        if (tick_id != 0) {
            remove_tick_callback (tick_id);
            tick_id = 0;
        }
    }

    private void update_time () {
        int h;
        int m;
        int s;
        double r;
        Utils.time_to_hms (item.elapsed (), out h, out m, out s, out r);

        // Note that the format uses unicode RATIO character
        time_label.label = "%02i\u200A∶\u200A%02i\u200A∶\u200A%02i.%i".printf (h, m, s, (int) (r * 10));
    }
}

} // namespace Stopwatch
} // namespace Clocks
