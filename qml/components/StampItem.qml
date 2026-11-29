// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick 2.6
import Sailfish.Silica 1.0
import "Format.js" as Format

// One time line. Tap to edit, hold for the context menu. Auto breaks are computed, not stored.
// While several lines are selected (D-039) a tap selects or unselects the line instead.
ListItem {
    id: item

    property var line
    property bool selecting: false
    property bool selected: false
    readonly property bool auto: line.kind === "auto_break"
    readonly property bool isBreak: line.kind !== "work"

    signal editRequested()
    signal timeRequested(string which)
    signal deleteRequested()
    signal autoBreakTapped()
    signal selectRequested()
    signal toggleRequested()

    contentHeight: Theme.itemSizeMedium
    menu: auto || selecting ? null : contextMenu
    highlighted: down || menuOpen || selected
    onClicked: {
        if (selecting) {
            if (!auto) toggleRequested()
        } else if (auto) {
            autoBreakTapped()
        } else {
            editRequested()
        }
    }

    Rectangle {
        id: stripe
        width: Theme.paddingSmall
        height: parent.height - Theme.paddingSmall
        anchors.verticalCenter: parent.verticalCenter
        x: Theme.horizontalPageMargin - Theme.paddingMedium
        color: item.isBreak ? Theme.rgba(Theme.secondaryColor, Theme.opacityLow)
                            : (line.task_color || Theme.highlightColor)
    }

    Column {
        anchors {
            left: stripe.right; leftMargin: Theme.paddingMedium
            right: duration.left; rightMargin: Theme.paddingMedium
            verticalCenter: parent.verticalCenter
        }
        Label {
            width: parent.width
            //% "now"
            text: Format.time(line.check_in) + " – " + (line.running ? qsTrId("timerecord-stamp-item-now") : Format.time(line.check_out))
                  + (line.check_out && line.check_out.substr(0, 10) !== line.check_in.substr(0, 10) ? " +1" : "")
            color: item.highlighted ? Theme.highlightColor : (item.auto ? Theme.secondaryColor : Theme.primaryColor)
            font.italic: item.auto
            truncationMode: TruncationMode.Fade
        }
        Label {
            width: parent.width
            text: item.auto ? (line.planned ? /*% "Planned break" */ qsTrId("timerecord-stamp-item-planned-break") : /*% "Automatic break" */ qsTrId("timerecord-stamp-item-automatic-break"))
                            //% "Break"
                            : [line.kind === "break" ? qsTrId("timerecord-stamp-item-break") : line.task_name, line.comment]
                                .filter(function(s) { return !!s }).join(" · ")
            visible: text.length > 0
            font.pixelSize: Theme.fontSizeExtraSmall
            color: item.highlighted ? Theme.secondaryHighlightColor : Theme.secondaryColor
            truncationMode: TruncationMode.Fade
        }
    }

    Label {
        id: duration
        anchors {
            right: parent.right; rightMargin: Theme.horizontalPageMargin
            verticalCenter: parent.verticalCenter
        }
        text: (item.isBreak ? "−" : "") + Format.duration(line.duration_min)
        color: line.running ? Theme.highlightColor
             : item.highlighted ? (item.isBreak ? Theme.secondaryHighlightColor : Theme.highlightColor)
             : (item.isBreak ? Theme.secondaryColor : Theme.primaryColor)
        font.italic: item.auto
    }

    Component {
        id: contextMenu
        ContextMenu {
            MenuItem {
                //% "Change check-in (%1)"
                text: qsTrId("timerecord-stamp-item-change-check-in").arg(Format.time(line.check_in))
                onClicked: item.timeRequested("check_in")
            }
            MenuItem {
                visible: !line.running
                //% "Change check-out (%1)"
                text: qsTrId("timerecord-stamp-item-change-check-out").arg(Format.time(line.check_out))
                onClicked: item.timeRequested("check_out")
            }
            MenuItem {
                //% "Edit"
                text: qsTrId("timerecord-stamp-item-edit")
                onClicked: item.editRequested()
            }
            MenuItem {
                //% "Delete"
                text: qsTrId("timerecord-stamp-item-delete")
                onClicked: item.deleteRequested()
            }
            MenuItem {
                //% "Select several"
                text: qsTrId("timerecord-stamp-item-select-several")
                onClicked: item.selectRequested()
            }
        }
    }
}
