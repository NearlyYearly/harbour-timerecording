// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick 2.6
import Sailfish.Silica 1.0

// A row that opens the next level up: the week's month, the month's year (D-032 update
// 2026-12-11). In the page itself, so it is found without knowing the pulley.
BackgroundItem {
    id: row
    property alias text: label.text

    width: parent.width
    height: Theme.itemSizeSmall

    Label {
        id: label
        anchors {
            left: parent.left; leftMargin: Theme.horizontalPageMargin
            right: arrow.left; rightMargin: Theme.paddingMedium
            verticalCenter: parent.verticalCenter
        }
        horizontalAlignment: Text.AlignRight
        color: row.highlighted ? Theme.highlightColor : Theme.primaryColor
        truncationMode: TruncationMode.Fade
    }
    HighlightImage {
        id: arrow
        anchors {
            right: parent.right; rightMargin: Theme.horizontalPageMargin - Theme.paddingMedium
            verticalCenter: parent.verticalCenter
        }
        source: "image://theme/icon-m-right"
        highlighted: row.highlighted
    }
}
