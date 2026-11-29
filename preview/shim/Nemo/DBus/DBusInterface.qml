// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick 2.6

// Preview stand-in: there is no bus, so every watched name is free and calls only log.
QtObject {
    enum Status { Unknown, Unavailable, Available }

    property string service
    property string path
    property string iface
    property int bus: 0
    property bool watchServiceStatus: false
    property bool signalsEnabled: false
    property int status: watchServiceStatus ? 1 : 0

    function call(method, args, callback, errorCallback) {
        console.log("DBUS call " + service + " " + method)
    }
}
