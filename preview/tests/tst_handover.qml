// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick 2.6
import QtTest 1.0
import "../../qml/background/Handover.js" as Handover

// The background stand-in's rules for the app's bus name (D-037).
TestCase {
    name: "Handover"

    function run(events) {
        var s = { holding: false, waiting: false, startApp: false }
        for (var i = 0; i < events.length; i++) s = Handover.next(s, events[i])
        return s
    }

    function test_takes_a_free_name() {
        compare(run(["free"]).holding, true)
    }

    function test_leaves_the_name_to_a_running_app() {
        var s = run(["taken"])
        compare(s.holding, false)
        compare(run(["taken", "free"]).holding, true)   // the app quit
    }

    function test_lets_go_when_the_app_starts_and_does_not_grab_it_back() {
        var s = run(["free", "taken", "release"])        // holding, own name, app asks
        compare([s.holding, s.waiting], [false, true])
        s = Handover.next(s, "free")                      // own release: still waiting
        compare([s.holding, s.waiting], [false, true])
        s = Handover.next(s, "taken")                     // the app has it
        compare([s.holding, s.waiting], [false, false])
        s = Handover.next(s, "free")                      // the app quit
        compare(s.holding, true)
    }

    function test_a_tap_starts_the_app() {
        var s = run(["free", "taken", "tap"])
        compare([s.holding, s.waiting, s.startApp], [false, true, true])
        compare(Handover.next(s, "free").startApp, false)  // only once
    }

    function test_a_tap_without_the_name_does_nothing() {
        var s = run(["taken", "tap"])
        compare([s.holding, s.waiting, s.startApp], [false, false, false])
    }

    function test_the_wait_starts_once() {
        var s = run(["free", "release"])
        compare(s.startWait, true)
        s = Handover.next(s, "free")      // the 15 s checks while waiting
        compare(s.startWait, false)
        s = Handover.next(s, "free")
        compare(s.startWait, false)
        compare(s.waiting, true)
    }

    function test_an_app_that_came_and_went_unseen_is_left_after_the_wait() {
        // The app opened and quit between two checks: the stand-in only ever sees "free".
        var s = run(["free", "release", "free", "free", "free", "timeout", "free"])
        compare([s.holding, s.waiting], [true, false])
    }

    function test_gives_up_waiting_for_an_app_that_never_comes() {
        var s = run(["free", "release", "free", "timeout", "free"])
        compare(s.holding, true)
    }
}
