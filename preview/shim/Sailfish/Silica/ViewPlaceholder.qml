// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick 2.6
import QtQuick.Window 2.3

// Preview stand-in for Silica's ViewPlaceholder, placed like the 5.0.0.43 one: inside the
// flickable's content, a third down the window, moved by verticalOffset. Like Silica's, it does
// not make room for the view's header.
Item {
    id: placeholder

    property alias text: mainLabel.text
    property alias hintText: hintLabel.text
    property real verticalOffset
    property Item flickable: null

    visible: enabled
    x: flickable ? flickable.originX : 0
    y: (flickable ? flickable.originY : 0) + Window.height / 3 - height / 2 + verticalOffset
    width: flickable ? flickable.width : 0
    height: column.height

    Component.onCompleted: {
        var f = parent
        while (f && f.contentY === undefined) f = f.parent
        if (f) {
            flickable = f
            parent = f.contentItem
        }
    }

    Column {
        id: column
        x: Theme.horizontalPageMargin
        width: parent.width - 2 * x
        Label {
            id: mainLabel
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            color: Theme.highlightColor
            font.pixelSize: Theme.fontSizeExtraLarge
        }
        Label {
            id: hintLabel
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            color: Theme.highlightColor
            opacity: Theme.opacityLow
            font.pixelSize: Theme.fontSizeLarge
        }
    }
}
