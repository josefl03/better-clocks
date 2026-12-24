// Timer and stopwatch items, and the manual order of the list

using Clocks;

void test_move () {
    var store = new ContentStore ();
    foreach (var name in new string[] { "a", "b", "c", "d" }) {
        store.add (new Stopwatch.Item (name));
    }
    var changes = 0;
    store.items_changed.connect (() => changes++);

    store.move (0, 2);
    assert (order (store) == "bcad");
    store.move (3, 0);
    assert (order (store) == "dbca");
    store.move (1, 1);
    store.move (0, 9);
    assert (order (store) == "dbca");
    // One signal per move: the items never leave the store
    assert (changes == 2);
}

string order (ContentStore store) {
    var result = "";
    store.foreach ((item) => result += (string) item.name);
    return result;
}

void test_persistence () {
    var store = new ContentStore ();
    store.add (new Clocks.Timer.Item.from_seconds (600, "adl"));
    store.add (new Stopwatch.Item ("run"));
    var variant = store.serialize ();
    assert (variant.print (false) ==
            "[{'duration': <600>, 'name': <'adl'>}, {'type': <'stopwatch'>, 'name': <'run'>}]");

    assert (Stopwatch.Item.deserialize (variant.get_child_value (0)) == null);
    assert (Clocks.Timer.Item.deserialize (variant.get_child_value (0)).name == "adl");
    // The stock app relies on this to skip stopwatches
    assert (Clocks.Timer.Item.deserialize (variant.get_child_value (1)) == null);
    assert (Stopwatch.Item.deserialize (variant.get_child_value (1)).name == "run");
}

void test_snooze () {
    var timer = new Clocks.Timer.Item (0, 1, 0, null);
    for (var i = 1; i <= Clocks.Timer.Item.MAX_SNOOZES; i++) {
        timer.state = Clocks.Timer.Item.State.RINGING;
        timer.snooze ();
        assert (timer.state == Clocks.Timer.Item.State.RUNNING);
        assert (timer.snooze_count == i);
        assert (timer.get_stored_minute () == 5);
        assert (timer.extra_seconds == i * 300);
        var left = timer.end_time.difference (new DateTime.now_utc ()) / (double) TimeSpan.SECOND;
        assert (left > 299 && left <= 300);
    }

    timer.state = Clocks.Timer.Item.State.PAUSED;
    assert (timer.end_time == null && timer.extra_seconds == 900);

    timer.state = Clocks.Timer.Item.State.RINGING;
    timer.snooze ();
    assert (timer.state == Clocks.Timer.Item.State.RINGING);

    timer.stop ();
    assert (timer.snooze_count == 0 && timer.extra_seconds == 0 && timer.end_time == null);
    assert (timer.get_stored_minute () == 1);
}

void test_stopwatch () {
    var stopwatch = new Stopwatch.Item ();
    assert (stopwatch.elapsed () == 0);
    stopwatch.lap ();
    assert (stopwatch.laps.get_n_items () == 0);

    stopwatch.start ();
    Thread.usleep (20000);
    stopwatch.lap ();
    Thread.usleep (20000);
    stopwatch.lap ();
    stopwatch.pause ();
    var elapsed = stopwatch.elapsed ();

    assert (stopwatch.laps.get_n_items () == 2);
    var last = (Stopwatch.Lap) stopwatch.laps.get_item (0);
    var first = (Stopwatch.Lap) stopwatch.laps.get_item (1);
    assert (last.index == 2);
    assert (first.duration >= 0.02 && last.duration >= 0.02);
    assert (first.duration + last.duration <= elapsed);

    stopwatch.reset ();
    assert (stopwatch.state == Stopwatch.Item.State.RESET);
    assert (stopwatch.elapsed () == 0 && stopwatch.laps.get_n_items () == 0);
}

int main (string[] args) {
    Test.init (ref args);
    Test.add_func ("/items/move", test_move);
    Test.add_func ("/items/persistence", test_persistence);
    Test.add_func ("/items/snooze", test_snooze);
    Test.add_func ("/items/stopwatch", test_stopwatch);
    return Test.run ();
}
