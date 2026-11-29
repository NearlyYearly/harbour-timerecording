// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick 2.6

// The background stand-in of the add-on (D-037) with the preview stand-ins: it must load
// without warnings, take the bus name (always free here) and start the Python side.
Item {
    Loader {
        id: standin
        source: "file:///tmp/app/qml/background/Background.qml"
    }
    Timer {
        running: true
        interval: 4000
        onTriggered: {
            console.log("SMOKE background holding=" + standin.item.state.holding + " ready=" + standin.item.ready)
            Qt.quit()
        }
    }
}
