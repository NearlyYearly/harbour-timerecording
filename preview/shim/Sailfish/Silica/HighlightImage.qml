// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick 2.6

// Stand-in: the preview has no theme image provider, so a theme icon shows as a "›" of the
// icon's size (enough to see where it sits).
Item {
    property url source
    property bool highlighted: false

    implicitWidth: Theme.iconSizeMedium
    implicitHeight: Theme.iconSizeMedium

    Text {
        anchors.centerIn: parent
        text: "›"
        font.pixelSize: Theme.fontSizeLarge
        color: parent.highlighted ? Theme.highlightColor : Theme.primaryColor
    }
}
