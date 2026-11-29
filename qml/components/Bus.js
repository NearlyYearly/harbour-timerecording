.pragma library
// SPDX-License-Identifier: GPL-3.0-or-later

// The app's session-bus name and object, shared by the app (DBusActivation.qml) and the
// background stand-in of the optional add-on (background/Background.qml, D-037). The name
// must stay <OrganizationName>.<ApplicationName> for the sandbox (D-015).
var service = "org.timerecord.harbour-timerecord"
var path = "/org/timerecord/TimeRecording"
var iface = "org.timerecord.TimeRecording"

// Default action of a notification: a tap calls `activate` on the name. The app opens on
// today; the stand-in, when it holds the name, lets go so that D-Bus starts the app.
function action(displayName) {
    return {
        "name": "default",
        "displayName": displayName,
        "icon": "harbour-timerecord",
        "service": service,
        "path": path,
        "iface": iface,
        "method": "activate",
        "arguments": []
    }
}
