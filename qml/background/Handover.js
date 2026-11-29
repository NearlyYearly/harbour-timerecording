.pragma library
// SPDX-License-Identifier: GPL-3.0-or-later

// Who holds the app's bus name (D-037). The background stand-in holds it while the app is
// closed and reminds; it lets go when the app starts or a notification is tapped, and takes it
// back once the app has quit. One copy at a time works on the data.
//
// state: holding   - the stand-in owns the name (and reminds)
//        waiting   - it let go for the app and waits for the app to take the name
//        startApp  - set by "tap": call the name once it is free, so D-Bus starts the app
//        startWait - set when waiting begins: start the timeout for it, once; repeated
//                    events while waiting must not restart it (0.9.1-0.test8 waited forever)
//
// events: "free"    the name has no owner
//         "taken"   the name has an owner (the stand-in itself while holding)
//         "release" the app asks the stand-in to let go
//         "tap"     a notification was tapped while the stand-in held the name
//         "timeout" waited too long for the app; give up waiting
function next(state, event) {
    var s = { holding: state.holding, waiting: state.waiting, startApp: false, startWait: false }
    switch (event) {
    case "free":
        if (!s.holding && !s.waiting) s.holding = true
        break
    case "taken":
        if (!s.holding) s.waiting = false   // the app has it now; wait for it to go
        break
    case "release":
        s.holding = false
        s.waiting = true
        break
    case "tap":
        if (s.holding) {
            s.holding = false
            s.waiting = true
            s.startApp = true
        }
        break
    case "timeout":
        s.waiting = false
        break
    }
    s.startWait = s.waiting && !state.waiting
    return s
}
