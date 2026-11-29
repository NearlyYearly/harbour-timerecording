// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick 2.6
import Nemo.DBus 2.0
import "Bus.js" as Bus

// The optional background add-on (D-037) holds the app's bus name while the app is closed. At
// start the app asks its stand-in to let go and registers the name once it is free (`ready`).
// Without the add-on the name is free at once.
Item {
    id: handover

    property bool ready: false
    property bool asked: false

    BusOwner {
        polling: !handover.ready
        interval: 300
        onAnswered: {
            if (handover.ready) return
            if (!owned) {
                handover.ready = true
            } else if (!handover.asked) {
                handover.asked = true
                standin.call("release", [])
            }
        }
    }

    DBusInterface {
        id: standin
        service: Bus.service
        path: Bus.path
        iface: Bus.iface
    }

    // No answer (a stand-in that hangs): register anyway, the app works without the name.
    Timer {
        running: !handover.ready
        interval: 5000
        onTriggered: handover.ready = true
    }
}
