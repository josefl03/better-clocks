/*
 * Copyright (C) 2013  Paolo Borelli <pborelli@gnome.org>
 * Copyright (C) 2020  Zander Brown <zbrown@gnome.org>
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
namespace Alarm {

private struct AlarmTime {
    public int hour;
    public int minute;

    public bool is_eq (AlarmTime other) {
        return this.hour == other.hour && this.minute == other.minute;
    }

    public int compare (AlarmTime other) {
        int this_minutes = hour * 60 + minute;
        int other_minutes = other.hour * 60 + other.minute;

        if (this_minutes < other_minutes)
            return -1;

        if (this_minutes > other_minutes)
            return 1;

        return 0;
    }
}

private class Item : Object, ContentItem {
    public enum State {
        READY,
        RINGING,
        SNOOZING,
        MISSED
    }

    public const int SNOOZE_MINUTES = 5;
    private const int MAX_SNOOZES = 3;
    // How late an alarm may still ring when it is loaded
    private const int LOAD_GRACE_MINUTES = 5;

    public string id { get; construct; }

    private int snooze_count = 0;

    public int snoozes_left {
        get {
            return MAX_SNOOZES - snooze_count;
        }
    }

    public File sound_file { get; set; default = SoundModel.build_default_file (); }

    public string? name { get; set; }

    public AlarmTime time { get; set; }
    private GLib.DateTime? _ring_time;

    [CCode (notify = false)]
    public GLib.DateTime? ring_time {
        get {
            return _ring_time;
        }
        private set {
            if (value == _ring_time) {
                return;
            }

            var prev_active = active;
            _ring_time = value;

            if (prev_active != active) {
                notify_property ("active");
            }
            notify_property ("ring-time");
        }
    }

    private Utils.Weekdays? _days;
    public Utils.Weekdays? days {
        get {
            return _days;
        }

        set {
            _days = value;
            notify_property ("days-label");
        }
    }

    private State _state = State.READY;

    [CCode (notify = false)]
    public State state {
        get {
            return _state;
        }
        private set {
            if (value == _state) {
                return;
            }

            var prev_state = _state;
            _state = value;

            if (prev_state == State.RINGING) {
                silence_ringing ();
            }

            if (_state == State.RINGING) {
                ring ();
            }

            notify_property ("state");
        }
    }

    public string time_label {
         owned get {
            // FIXME: Format the time without creating GLib.DateTime
            var wallclock = Utils.WallClock.get_default ();
            var now = wallclock.date_time;
            var dt = new GLib.DateTime (wallclock.timezone,
                                        now.get_year (),
                                        now.get_month (),
                                        now.get_day_of_month (),
                                        time.hour,
                                        time.minute,
                                        0);

            return wallclock.format_time (dt, false);
         }
    }

    public string ring_time_label {
         owned get {
            return Utils.WallClock.get_default ().format_time (ring_time, false);
         }
    }

    public string? days_label {
         owned get {
            return days != null ? (string?) ((Utils.Weekdays) days).get_label () : null;
         }
    }

    [CCode (notify = false)]
    public bool active {
        get {
            return ring_time != null;
        }
        set {
            if (value == active) {
                return;
            }

            snooze_count = 0;

            if (value) {
                ring_time = next_ring_time ();
            } else {
                ring_time = null;
            }

            state = State.READY;
        }
    }

    private Utils.Bell? bell;

    private string notification_id {
        owned get {
            return "alarm-".concat (id);
        }
    }

    construct {
        if (id == null) {
            id = GLib.DBus.generate_guid ();
        }
    }

    public Item (string? id = null) {
        Object (id: id);
    }

    private static GLib.DateTime get_now () {
        // WallClock.date_time only advances once a minute, too coarse here
        return new GLib.DateTime.now (Utils.WallClock.get_default ().timezone);
    }

    public void reset () {
        snooze_count = 0;
        ring_time = next_ring_time ();
        state = State.READY;
    }

    private GLib.DateTime next_ring_time () {
        var wallclock = Utils.WallClock.get_default ();
        var now = get_now ();
        var dt = new GLib.DateTime (wallclock.timezone,
                                    now.get_year (),
                                    now.get_month (),
                                    now.get_day_of_month (),
                                    time.hour,
                                    time.minute,
                                    0);

        if (days == null || ((Utils.Weekdays) days).empty) {
            // Alarm without days.
            if (dt.compare (now) <= 0) {
                // Time already passed, ring tomorrow.
                dt = dt.add_days (1);
            }
        } else {
            // Alarm with at least one day set.
            // Find the next possible day for ringing
            while (dt.compare (now) <= 0 || ! ((Utils.Weekdays) days).get ((Utils.Weekdays.Day) (dt.get_day_of_week () - 1))) {
                dt = dt.add_days (1);
            }
        }

        return dt;
    }

    // Sound and notification are built here so they use the current
    // sound file, name and number of snoozes left
    private void ring () {
        var notification = new GLib.Notification (_("Alarm"));
        notification.set_body (name);
        notification.set_priority (URGENT);
        notification.add_button (_("Stop"), "app.stop-alarm::".concat (id));
        if (snoozes_left > 0) {
            notification.add_button (_("Snooze"), "app.snooze-alarm::".concat (id));
        }

        var app = (Clocks.Application) GLib.Application.get_default ();
        app.send_notification (notification_id, notification);

        bell = new Utils.Bell (sound_file);
        bell.ring ();
    }

    private void silence_ringing () {
        bell.stop ();
        GLib.Application.get_default ().withdraw_notification (notification_id);
    }

    // Stop ringing without rescheduling, for alarms being removed
    public void silence () {
        state = State.READY;
    }

    public void snooze () {
        if (state != State.RINGING || snoozes_left <= 0) {
            return;
        }

        snooze_count++;
        ring_time = get_now ().add_minutes (SNOOZE_MINUTES);
        state = State.SNOOZING;
    }

    public void stop (bool missed = false) {
        // Stale notification buttons must not touch an alarm that isn't ringing
        if (!missed && state != State.RINGING) {
            return;
        }

        snooze_count = 0;

        // Disable the alarm if it doesn't have repeat days
        if (days == null || ((Utils.Weekdays) days).empty) {
            ring_time = null;
        } else {
            ring_time = next_ring_time ();
        }

        if (missed) {
            state = State.MISSED;
        } else {
            state = State.READY;
        }
    }

    private bool compare_with_item (Item i) {
        return (this.time.is_eq (i.time) && this.active && i.active);
    }

    public bool check_duplicate_alarm (List<Item> alarms) {
        foreach (var item in alarms) {
            if (this.compare_with_item (item)) {
                return true;
            }
        }
        return false;
    }

    // Start ringing when due, however late. Time never stops a ringing
    // alarm, only the user does.
    public void tick () {
        if (active && state != State.RINGING && get_now ().compare (ring_time) >= 0) {
            state = State.RINGING;
        }
    }

    public void serialize (GLib.VariantBuilder builder) {
        builder.open (new GLib.VariantType ("a{sv}"));
        builder.add ("{sv}", "name", new GLib.Variant.string ((string) name));
        builder.add ("{sv}", "id", new GLib.Variant.string (id));
        builder.add ("{sv}", "hour", new GLib.Variant.int32 (time.hour));
        builder.add ("{sv}", "minute", new GLib.Variant.int32 (time.minute));
        if (ring_time != null)
            builder.add ("{sv}", "ring_time", new GLib.Variant.string (((!) ring_time).format_iso8601 ()));
        builder.add ("{sv}", "days", ((Utils.Weekdays) days).serialize ());
        if (snooze_count > 0)
            builder.add ("{sv}", "snooze_count", new GLib.Variant.int32 (snooze_count));
        builder.add ("{sv}", "sound_uri", new GLib.Variant.take_string (sound_file.get_uri ()));
        builder.close ();
    }

    public static ContentItem? deserialize (Variant alarm_variant) {
        string key;
        Variant val;
        string? name = null;
        string? id = null;
        bool active = false;
        int hour = -1;
        int minute = -1;
        GLib.DateTime? ring_time = null;
        int snooze_count = 0;
        File? sound_file = null;
        Utils.Weekdays? days = null;

        var iter = alarm_variant.iterator ();
        while (iter.next ("{sv}", out key, out val)) {
            if (key == "name") {
                name = (string) val;
            } else if (key == "id") {
                id = (string) val;
            } else if (key == "active") {
                active = (bool) val;
            } else if (key == "hour") {
                hour = (int32) val;
            } else if (key == "minute") {
                minute = (int32) val;
            } else if (key == "ring_time") {
                ring_time = new GLib.DateTime.from_iso8601 ((string) val, null);
            } else if (key == "days") {
                days = Utils.Weekdays.deserialize (val);
            } else if (key == "snooze_count") {
                snooze_count = (int32) val;
            } else if (key == "sound_uri") {
                sound_file = File.new_for_uri ((string) val);
            }
        }

        if (hour >= 0 && minute >= 0) {
            Item alarm = new Item (id);
            alarm.name = name;
            alarm.time = { hour, minute };
            alarm.days = days ?? new Utils.Weekdays ();
            // Keep compatibility with older versions
            if (active && ring_time == null) {
                alarm.active = true;
            } else {
                alarm.ring_time = ring_time;
            }
            // Prior to 50 alarms only had one sound. If there is no
            // sound stored, fall back to it.
            alarm.sound_file = sound_file ?? SoundModel.build_fallback_file ();

            if (alarm.ring_time != null) {
                alarm.snooze_count = snooze_count.clamp (0, MAX_SNOOZES);
                var late = get_now ().difference ((!) alarm.ring_time);
                if (late > LOAD_GRACE_MINUTES * GLib.TimeSpan.MINUTE) {
                    alarm.stop (true);
                } else if (late < 0 && alarm.snooze_count > 0) {
                    alarm.state = State.SNOOZING;
                }
            }
            return alarm;
        } else {
            warning ("Invalid alarm %s", name != null ? (string) name : "[unnamed]");
        }

        return null;
    }

    public static int compare (Item a, Item b) {
        return a.time.compare (b.time);
    }
}

} // namespace Alarm
} // namespace Clocks
