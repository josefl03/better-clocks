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

class FakeChronometer : Clocks.Utils.Chronometer {
    public int64 time;

    protected override int64 now () {
        return time;
    }

    public void advance (int seconds) {
        time += seconds * TimeSpan.SECOND;
    }
}

void test_start_stop_continue_reset () {
    var c = new FakeChronometer ();

    c.start ();
    c.advance (10);
    assert_true (c.elapsed () == 10);
    assert_true (c.elapsed () == 10);

    c.stop ();
    c.advance (100);
    assert_true (c.elapsed () == 10);

    c.@continue ();
    c.advance (5);
    assert_true (c.elapsed () == 15);

    c.reset ();
    assert_true (c.elapsed () == 0);
    c.advance (2);
    assert_true (c.elapsed () == 2);

    c.stop ();
    c.reset ();
    c.advance (3);
    assert_true (c.elapsed () == 0);

    c.start ();
    c.advance (4);
    assert_true (c.elapsed () == 4);
}

// A suspend: the clock jumps and nothing ticks in between
void test_jump () {
    var c = new FakeChronometer ();

    c.start ();
    c.advance (1);
    assert_true (c.elapsed () == 1);
    c.advance (3600);
    assert_true (c.elapsed () == 3601);
}

void test_real_clock () {
    var c = new Clocks.Utils.Chronometer ();

    Thread.usleep (20000);
    var e = c.elapsed ();
    assert_true (e >= 0.02 && e < 5);
}

int main (string[] args) {
    Test.init (ref args);
    Test.add_func ("/chronometer/start-stop-continue-reset", test_start_stop_continue_reset);
    Test.add_func ("/chronometer/jump", test_jump);
    Test.add_func ("/chronometer/real-clock", test_real_clock);
    return Test.run ();
}
