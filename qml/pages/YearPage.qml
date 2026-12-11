// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"
import "../components/Format.js" as Format

// A year at a glance (D-040): per month the worked time, target, day ± and the flexitime
// balance at the month's end; the year's totals, vacation and minutes per task. Opened from
// the month page pulley.
Page {
    id: page

    property int year: new Date().getFullYear()
    property var summary: null
    readonly property var totals: summary ? summary.totals : null

    function load() {
        var wanted = page.year
        backend.run("year", [wanted], function(s) { if (page && page.year === wanted) page.summary = s })
    }

    onYearChanged: load()
    Component.onCompleted: load()

    Connections {
        target: backend
        onDataChanged: page.load()
    }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height

        PullDownMenu {
            MenuItem {
                //% "Next year"
                text: qsTrId("timerecord-year-next-year")
                onClicked: page.year += 1
            }
            MenuItem {
                //% "Previous year"
                text: qsTrId("timerecord-year-previous-year")
                onClicked: page.year -= 1
            }
            MenuItem {
                //% "CSV export"
                text: qsTrId("timerecord-year-csv-export")
                // January up to this month, or the whole of another year.
                onClicked: {
                    var now = new Date()
                    var last = page.year === now.getFullYear() ? Format.isoDate(now).substr(0, 7) : page.year + "-12"
                    pageStack.push(Qt.resolvedUrl("CsvExportPage.qml"),
                                   { date: page.year + "-01-01", period: 1, firstMonth: page.year + "-01", lastMonth: last })
                }
            }
        }

        Column {
            id: column
            width: parent.width

            PageHeader {
                title: String(page.year)
                //% "Year at a glance"
                description: qsTrId("timerecord-year-year-at-a-glance")
            }

            // Two by two: a year's totals run to several digits of hours.
            Grid {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                columns: 2
                rowSpacing: Theme.paddingMedium
                readonly property real cell: width / 2
                SummaryCell {
                    width: parent.cell
                    //% "worked"
                    label: qsTrId("timerecord-year-worked")
                    value: page.totals ? Format.duration(page.totals.net_min) : ""
                }
                SummaryCell {
                    width: parent.cell
                    //% "target"
                    label: qsTrId("timerecord-year-target")
                    value: page.totals ? Format.duration(page.totals.target_min) : ""
                    valueColor: Theme.secondaryHighlightColor
                }
                DeltaCell {
                    width: parent.cell
                    countedFrom: page.summary ? page.summary.counted_from : ""
                    periodEnd: page.year + "-12-31"
                    //% "±"
                    label: qsTrId("timerecord-year-delta")
                    value: page.totals ? Format.signedDuration(page.totals.delta_min) : ""
                    valueColor: page.totals && page.totals.delta_min < 0 ? Theme.errorColor : Theme.highlightColor
                }
                SummaryCell {
                    width: parent.cell
                    //% "flexitime"
                    label: qsTrId("timerecord-year-flexitime")
                    value: page.summary ? Format.signedDuration(page.summary.balance_min) : ""
                    valueColor: page.summary && page.summary.balance_min < 0 ? Theme.errorColor : Theme.highlightColor
                }
            }

            Item { width: 1; height: Theme.paddingMedium }

            Label {
                visible: !!page.summary
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.secondaryHighlightColor
                //% "Vacation: %1 taken · %2 planned · %3 left"
                text: page.summary ? qsTrId("timerecord-year-vacation").arg(Format.days(page.summary.vacation.taken))
                                                                           .arg(Format.days(page.summary.vacation.planned))
                                                                           .arg(Format.days(page.summary.vacation.remaining)) : ""
            }

            //% "Months"
            SectionHeader { text: qsTrId("timerecord-year-months"); visible: months.count > 0 }

            Repeater {
                id: months
                model: page.summary ? page.summary.months : []

                Item {
                    width: column.width
                    height: Theme.itemSizeSmall

                    Column {
                        anchors {
                            left: parent.left; leftMargin: Theme.horizontalPageMargin
                            right: delta.left; rightMargin: Theme.paddingMedium
                            verticalCenter: parent.verticalCenter
                        }
                        Label {
                            width: parent.width
                            text: Qt.locale().monthName(modelData.month - 1, Locale.LongFormat)
                            color: Theme.highlightColor
                            truncationMode: TruncationMode.Fade
                        }
                        Label {
                            width: parent.width
                            //% "%1 of %2"
                            text: qsTrId("timerecord-year-of").arg(Format.duration(modelData.net_min)).arg(Format.duration(modelData.target_min))
                            font.pixelSize: Theme.fontSizeExtraSmall
                            color: Theme.secondaryHighlightColor
                            truncationMode: TruncationMode.Fade
                        }
                    }

                    Column {
                        id: delta
                        anchors {
                            right: parent.right; rightMargin: Theme.horizontalPageMargin
                            verticalCenter: parent.verticalCenter
                        }
                        Label {
                            anchors.right: parent.right
                            text: Format.signedDuration(modelData.delta_min)
                            color: modelData.delta_min < 0 ? Theme.errorColor : Theme.highlightColor
                        }
                        Label {
                            anchors.right: parent.right
                            //% "flexitime %1"
                            text: qsTrId("timerecord-year-flexitime-balance").arg(Format.signedDuration(modelData.balance_min))
                            font.pixelSize: Theme.fontSizeExtraSmall
                            color: Theme.secondaryHighlightColor
                        }
                    }
                }
            }

            TaskTotals {
                width: parent.width
                tasks: page.summary ? page.summary.tasks : []
            }

            Item { width: 1; height: Theme.paddingLarge }
        }

        ViewPlaceholder {
            enabled: !!page.summary && page.summary.months.length === 0
            //% "Not started yet"
            text: qsTrId("timerecord-year-not-started-yet")
            //% "Pull down for the previous year"
            hintText: qsTrId("timerecord-year-pull-down-for-the-previous-year")
        }

        VerticalScrollDecorator { }
    }
}
