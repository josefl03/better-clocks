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

extern int64 clocks_cutils_get_boottime ();

namespace Clocks {
namespace Utils {

// Replacement for GLib.Timer that keeps counting while the system is suspended.
public class Chronometer : Object {
    private int64 start_time;
    private int64 stop_time;
    private bool running;

    construct {
        start ();
    }

    protected virtual int64 now () {
        return clocks_cutils_get_boottime ();
    }

    public void start () {
        start_time = now ();
        running = true;
    }

    public void stop () {
        if (running) {
            stop_time = now ();
            running = false;
        }
    }

    public void @continue () {
        if (!running) {
            start_time = now () - (stop_time - start_time);
            running = true;
        }
    }

    public void reset () {
        start_time = now ();
        stop_time = start_time;
    }

    public double elapsed () {
        return ((running ? now () : stop_time) - start_time) / (double) TimeSpan.SECOND;
    }
}

} // namespace Utils
} // namespace Clocks
