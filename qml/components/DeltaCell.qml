// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick 2.6
import Sailfish.Silica 1.0
import "Format.js" as Format

// The ± of a week, month or year (D-045). Worked time and target cover every recorded day up
// to today, the ± only the days from the flexitime start on; when days before that start hold
// data, the periods up to it say below the ± from when it counts.
SummaryCell {
    property string countedFrom   // the summary's counted_from: "" or "YYYY-MM-DD"
    property string periodEnd     // the period's last day, "YYYY-MM-DD"

    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: text !== ""
        font.pixelSize: Theme.fontSizeTiny
        color: Theme.secondaryHighlightColor
        //% "from %1"
        text: countedFrom === "" ? ""
              : qsTrId("timerecord-delta-cell-from").arg(
                    Qt.formatDate(Format.parseDate(countedFrom),
                                  countedFrom.substr(0, 4) === periodEnd.substr(0, 4) ? "d MMM" : "d MMM yyyy"))
    }
}
