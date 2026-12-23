/*
 * Copyright (C) 2013  Paolo Borelli <pborelli@gnome.org>
 * Copyright (C) 2020  Bilal Elmoussaoui <bilal.elmoussaoui@gnome.org>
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
namespace Timer {

[GtkTemplate (ui = "/org/gnome/clocks/ui/timer-face.ui")]
public class Face : Adw.Bin, Clocks.Clock {
    private Setup timer_setup;
    [GtkChild]
    private unowned Gtk.ListBox timers_list;
    [GtkChild]
    private unowned Gtk.Viewport viewport;
    [GtkChild]
    private unowned Gtk.Button start_button;
    [GtkChild]
    private unowned Adw.ViewStack stack;
    [GtkChild]
    private unowned Adw.Bin timer_bin;

    public PanelId panel_id { get { return TIMER; } }
    public ButtonMode button_mode { get; set; default = NONE; }
    public bool is_running { get; set; default = false; }
    // Translators: Tooltip for the + button
    public string? new_label { get; default = _("New Timer or Stopwatch"); }

    // Timers and stopwatches, in the order chosen by the user
    private ContentStore items;
    private GLib.Settings settings;
    private Utils.Bell bell;

    public signal void ring ();

    construct {
        timer_setup = new Setup ();

        settings = new GLib.Settings ("org.gnome.clocks");
        items = new ContentStore ();

        timers_list.bind_model (items, (item) => create_row ((ContentItem) item));

        bell = new Utils.Bell (Alarm.SoundModel.build_default_file ());

        var app = GLib.Application.get_default ();
        ((SimpleAction) app.lookup_action ("stop-timer")).activate.connect ((action, param) => {
            find_timer ((string) param)?.stop ();
        });
        ((SimpleAction) app.lookup_action ("snooze-timer")).activate.connect ((action, param) => {
            find_timer ((string) param)?.snooze ();
        });

        timer_bin.child = timer_setup;

        start_button.set_sensitive (false);
        timer_setup.duration_changed.connect ((duration) => {
            start_button.set_sensitive (duration != 0);
        });
        timer_setup.start_timer.connect (() => add_timer (timer_setup.get_timer ()));
        start_button.clicked.connect (() => add_timer (timer_setup.get_timer ()));

        load ();
        items_updated ();
        items.items_changed.connect (() => {
            items_updated ();
            save ();
        });
    }

    private void items_updated () {
        var empty = items.get_n_items () == 0;
        stack.visible_child_name = empty ? "empty" : "timers";
        button_mode = empty ? ButtonMode.NONE : ButtonMode.NEW_MENU;
        update_status ();
    }

    private void update_status () {
        var running = false;
        var ringing = false;
        items.foreach ((item) => {
            if (item is Item) {
                var state = ((Item) item).state;
                running |= state == Item.State.RUNNING || state == Item.State.RINGING;
                ringing |= state == Item.State.RINGING;
            } else {
                running |= ((Stopwatch.Item) item).state == Stopwatch.Item.State.RUNNING;
            }
        });
        is_running = running;

        // A single bell for all the ringing timers
        if (ringing) {
            bell.ring ();
        } else {
            bell.stop ();
        }
    }

    private Gtk.Widget create_row (ContentItem item) {
        Gtk.ListBoxRow row;
        if (item is Item) {
            var timer_row = new Row ((Item) item);
            timer_row.deleted.connect (() => remove_item (item));
            row = timer_row;
        } else {
            var stopwatch_row = new Stopwatch.Row ((Stopwatch.Item) item);
            stopwatch_row.deleted.connect (() => remove_item (item));
            row = stopwatch_row;
        }
        make_reorderable (row, item);
        return row;
    }

    // The handlers use the controller's widget instead of capturing the row,
    // which would leak it
    private void make_reorderable (Gtk.ListBoxRow new_row, ContentItem item) {
        var source = new Gtk.DragSource ();
        source.actions = Gdk.DragAction.MOVE;
        source.prepare.connect ((drag_source, x, y) => {
            // Leave the drags on the entry (text selection) and buttons alone
            var target = drag_source.widget.pick (x, y, Gtk.PickFlags.DEFAULT);
            if (target == null || target.get_ancestor (typeof (Gtk.Entry)) != null ||
                target.get_ancestor (typeof (Gtk.Button)) != null) {
                return null;
            }
            drag_source.set_icon (new Gtk.WidgetPaintable (drag_source.widget), (int) x, (int) y);

            var value = Value (typeof (ContentItem));
            value.set_object (item);
            return new Gdk.ContentProvider.for_value (value);
        });
        new_row.add_controller (source);

        var target = new Gtk.DropTarget (typeof (ContentItem), Gdk.DragAction.MOVE);
        target.motion.connect ((drop_target, x, y) => {
            var row = drop_target.widget;
            var below = y > row.get_height () / 2;
            row.add_css_class (below ? "drop-below" : "drop-above");
            row.remove_css_class (below ? "drop-above" : "drop-below");
            return Gdk.DragAction.MOVE;
        });
        target.leave.connect ((drop_target) => clear_drop_highlight (drop_target.widget));
        target.drop.connect ((drop_target, value, x, y) => {
            var row = drop_target.widget;
            clear_drop_highlight (row);

            var from = items.index_of ((ContentItem) value.get_object ());
            var to = items.index_of (item);
            if (from < 0 || to < 0) {
                return false;
            }
            if (y > row.get_height () / 2) {
                to++;
            }
            if (from < to) {
                to--;
            }
            // Moving rebuilds the rows, not while the drag is still using them
            Idle.add (() => {
                items.move (from, to);
                return Source.REMOVE;
            });
            return true;
        });
        new_row.add_controller (target);

        var keys = new Gtk.EventControllerKey ();
        keys.key_pressed.connect ((keyval, keycode, modifiers) => {
            var mask = Gdk.ModifierType.CONTROL_MASK | Gdk.ModifierType.ALT_MASK | Gdk.ModifierType.SHIFT_MASK;
            if ((modifiers & mask) != Gdk.ModifierType.ALT_MASK) {
                return false;
            }
            if (keyval == Gdk.Key.Up || keyval == Gdk.Key.KP_Up) {
                move_by (item, -1);
                return true;
            }
            if (keyval == Gdk.Key.Down || keyval == Gdk.Key.KP_Down) {
                move_by (item, 1);
                return true;
            }
            return false;
        });
        new_row.add_controller (keys);
    }

    private static void clear_drop_highlight (Gtk.Widget row) {
        row.remove_css_class ("drop-above");
        row.remove_css_class ("drop-below");
    }

    private void move_by (ContentItem item, int offset) {
        var from = items.index_of (item);
        var to = from + offset;
        if (from < 0 || to < 0 || to >= items.get_n_items ()) {
            return;
        }
        items.move (from, to);
        timers_list.get_row_at_index (to).grab_focus ();
    }

    private void remove_item (ContentItem item) {
        // Silences it and withdraws its notification
        if (item is Item) {
            ((Item) item).stop ();
        }
        items.remove (item);
    }

    private Item? find_timer (string id) {
        return (Item?) items.find ((item) => item is Item && ((Item) item).id == id);
    }

    private void add_timer (Item timer) {
        connect_item (timer);
        items.prepend (timer);
        timer.state = Item.State.RUNNING;
        scroll_to (timer);
    }

    public void add_stopwatch () {
        var stopwatch = new Stopwatch.Item ();
        connect_item (stopwatch);
        items.prepend (stopwatch);
        scroll_to (stopwatch);
    }

    public void activate_new () {
        var dialog = new SetupDialog ();
        dialog.done.connect ((dialog) => {
            add_timer (((SetupDialog) dialog).timer_setup.get_timer ());
            dialog.close ();
        });
        dialog.present (this);
    }

    // Scrolls without grabbing the focus
    private void scroll_to (ContentItem item) {
        // Give the row a chance to be allocated first
        Timeout.add (100, () => {
            var position = items.index_of (item);
            if (position >= 0) {
                viewport.scroll_to (timers_list.get_row_at_index (position), null);
            }
            return Source.REMOVE;
        });
    }

    // The handlers take the item from the arguments: capturing it in a closure
    // connected to itself would leak it
    private void connect_item (ContentItem item) {
        item.notify["name"].connect (() => save ());
        item.notify["state"].connect (on_item_state_changed);
    }

    private void on_item_state_changed (Object object, ParamSpec pspec) {
        var timer = object as Item;
        if (timer != null) {
            var app = (Clocks.Application) GLib.Application.get_default ();
            if (timer.state == Item.State.RINGING) {
                // Don't send a notification if the window is focused.
                if (!((Clocks.Window) get_root ()).is_active) {
                    app.send_notification (timer.id, create_notification (timer));
                }
                ring ();
                scroll_to (timer);
            } else {
                app.withdraw_notification (timer.id);
            }
        }
        update_status ();
    }

    private static GLib.Notification create_notification (Item timer) {
        var notification = new GLib.Notification (_("Time is up!"));
        var name = timer.name ?? "";
        notification.set_body (name != "" ? name : _("Timer countdown finished"));
        notification.set_priority (URGENT);
        notification.add_button (_("Stop"), "app.stop-timer::".concat (timer.id));
        if (timer.snooze_count < Item.MAX_SNOOZES) {
            notification.add_button (_("+5 min"), "app.snooze-timer::".concat (timer.id));
        }
        return notification;
    }

    private static ContentItem? deserialize_item (Variant variant) {
        ContentItem? item = Stopwatch.Item.deserialize (variant);
        return item ?? Item.deserialize (variant);
    }

    private void load () {
        items.deserialize (settings.get_value ("timers"), deserialize_item);
        items.foreach (connect_item);
    }

    private void save () {
        settings.set_value ("timers", items.serialize ());
    }

    public override bool grab_focus () {
        if (items.get_n_items () == 0) {
            start_button.grab_focus ();
            return true;
        }

        return false;
    }

    // Pauses what is running, never touches ringing timers
    public bool escape_pressed () {
        var res = false;
        items.foreach ((item) => {
            if (item is Item) {
                var timer = (Item) item;
                if (timer.state == Item.State.RUNNING) {
                    timer.state = Item.State.PAUSED;
                    res = true;
                }
            } else if (((Stopwatch.Item) item).state == Stopwatch.Item.State.RUNNING) {
                ((Stopwatch.Item) item).pause ();
                res = true;
            }
        });
        return res;
    }
}

} // namespace Timer
} // namespace Clocks
