// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick 2.6
import Nemo.DBus 2.0
import "Bus.js" as Bus

// Lets a tapped notification bring the app to the front. When the app is not running,
// D-Bus starts it through /usr/share/dbus-1/services/org.timerecord.harbour-timerecord.service.
// The sandbox allows owning <OrganizationName>.<ApplicationName> from the desktop file. With
// the background add-on, the app registers it only after the stand-in let go (BusHandover.qml).
DBusAdaptor {
    id: adaptor

    signal activated()

    service: Bus.service
    path: Bus.path
    iface: Bus.iface
    xml: '<interface name="org.timerecord.TimeRecording">\n'
       + '  <method name="activate"/>\n'
       + '</interface>\n'

    function activate() {
        adaptor.activated()
    }
}
