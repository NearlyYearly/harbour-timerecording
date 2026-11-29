// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick 2.6
import Sailfish.Silica 1.0

// Text button with an optional second line (e.g. what undo will revert).
BackgroundItem {
    id: button

    property alias text: label.text
    property alias hint: hintLabel.text

    height: Theme.itemSizeMedium
    opacity: enabled ? 1 : Theme.opacityLow

    Rectangle {
        anchors.fill: parent
        anchors.margins: Theme.paddingSmall
        radius: Theme.paddingSmall
        color: Theme.rgba(Theme.highlightBackgroundColor, Theme.opacityFaint)
    }
    Column {
        anchors.centerIn: parent
        width: parent.width - 2 * Theme.paddingMedium
        Label {
            id: label
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            // A long word ("Rückgängig") shrinks to the button's width instead of spilling over.
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: Theme.fontSizeExtraSmall
            color: button.highlighted ? Theme.highlightColor : Theme.primaryColor
        }
        Label {
            id: hintLabel
            width: parent.width
            visible: text.length > 0
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: Theme.fontSizeTiny
            color: button.highlighted ? Theme.secondaryHighlightColor : Theme.secondaryColor
            truncationMode: TruncationMode.Fade
        }
    }
}
