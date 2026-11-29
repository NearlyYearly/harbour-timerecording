// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick 2.6
import Nemo.DBus 2.0
import "../components"
import "../components/Bus.js" as Bus
import "Handover.js" as Handover

// The background stand-in of the optional add-on (D-037): reminders while the app is closed.
// The add-on's program loads this file without a window (no compositor connection) inside the
// app's sandbox. It holds the app's bus name while the app is closed and reminds; it lets go
// when the app starts or a notification is tapped, and takes the name back once the app quit.
Item {
    id: root

    property var state: ({ holding: false, waiting: false, startApp: false, startWait: false })
    readonly property bool ready: backend.ready

    function handle(event) {
        var s = Handover.next(root.state, event)
        root.state = s
        if (s.startApp) starter.restart()
        if (s.startWait) waitTimer.restart()
        if (!s.waiting) waitTimer.stop()
    }

    Backend {
        id: backend
        autoBackup: false
    }

    Reminders {
        active: root.state.holding
        //% "Open"
        action: Bus.action(qsTrId("timerecord-d-bus-activation-open"))
    }

    // Owning the name is having this adaptor: removing it gives the name back.
    Loader {
        active: root.state.holding
        sourceComponent: Component {
            DBusAdaptor {
                service: Bus.service
                path: Bus.path
                iface: Bus.iface
                xml: '<interface name="org.timerecord.TimeRecording">\n'
                   + '  <method name="activate"/>\n'
                   + '  <method name="release"/>\n'
                   + '</interface>\n'

                // Both reply first; the adaptor goes only after the call has returned.
                function activate() { later.post("tap") }
                function release() { later.post("release") }
            }
        }
    }

    // Asks whether the name is free: at start, and every 15 s while the stand-in does not hold it.
    BusOwner {
        id: owner
        polling: !root.state.holding
        onAnswered: root.handle(owned ? "taken" : "free")
    }

    // The app's name, called after a tap so that D-Bus starts the app.
    DBusInterface {
        id: name
        service: Bus.service
        path: Bus.path
        iface: Bus.iface
    }

    Timer {
        id: later
        property string event
        function post(e) { event = e; restart() }
        interval: 0
        onTriggered: root.handle(event)
    }

    // After a tap: once the name is free, calling it makes D-Bus start the app through its
    // service file; the app then takes the name and opens on today.
    Timer {
        id: starter
        interval: 300
        onTriggered: name.call("activate", [])
    }

    // An app that does not take the name within a minute is not coming (or came and went
    // between two checks): stop waiting and take the name if it is free.
    Timer {
        id: waitTimer
        interval: 60000
        onTriggered: {
            root.handle("timeout")
            owner.check()
        }
    }

}
