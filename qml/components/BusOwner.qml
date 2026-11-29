// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick 2.6
import Nemo.DBus 2.0
import "Bus.js" as Bus

// Whether the app's bus name has an owner, asked from the bus itself (D-037). Nemo.DBus's
// watchServiceStatus only reports changes, so a name that is free from the start never showed
// as free (0.9.1-0.test7 on the phone). This asks NameHasOwner at once, on check(), and every
// `interval` ms while `polling`.
Item {
    id: owner

    property bool polling: false
    property int interval: 15000

    signal answered(bool owned)

    function check() {
        driver.call("NameHasOwner", [Bus.service], function(owned) { owner.answered(owned) })
    }

    DBusInterface {
        id: driver
        service: "org.freedesktop.DBus"
        path: "/org/freedesktop/DBus"
        iface: "org.freedesktop.DBus"
    }

    Timer {
        running: owner.polling
        repeat: true
        interval: owner.interval
        onTriggered: owner.check()
    }

    Component.onCompleted: check()
}
