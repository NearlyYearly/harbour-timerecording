// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components"
import "../components/Format.js" as Format

// CSV export (datum;typ;von;bis) of one month or several, with a type per task (D-028).
// Opened from the pulley of the week, month and year pages (that period) and from Settings
// (this month).
SettingsBase {
    id: page

    // Any day of the first month; today when opened from Settings.
    property string date: Format.isoDate(new Date())
    // "YYYY-MM"; the last month only counts when several months are chosen.
    property string firstMonth: date.substr(0, 7)
    property string lastMonth: firstMonth
    // 0 one month, 1 several months, 2 a week (Monday to Sunday, the week of weekDay).
    property int period: 0
    readonly property bool severalMonths: period === 1
    // Any day of the week; this week when the page opens.
    property string weekDay: Format.isoDate(new Date())
    property var tasks: []
    property string message: ""

    function monthName(month) {
        return Format.parseDate(month + "-01").toLocaleDateString(Qt.locale(), "MMMM yyyy")
    }

    function weekStart(day) {
        var d = Format.parseDate(day)
        return Format.addDays(day, -((d.getDay() + 6) % 7))
    }

    function weekName(day) {
        var start = weekStart(day)
        return Format.parseDate(start).toLocaleDateString(Qt.locale(), "d MMM") + " – "
             + Format.parseDate(Format.addDays(start, 6)).toLocaleDateString(Qt.locale(), "d MMM yyyy")
    }

    // Any day of the week picks the week.
    function pickWeek() {
        var picker = pageStack.push("Sailfish.Silica.DatePickerDialog", { date: Format.parseDate(page.weekDay) })
        picker.accepted.connect(function() { page.weekDay = Format.isoDate(picker.date) })
    }

    // Any day of the month picks the month.
    function pickMonth(month, done) {
        var picker = pageStack.push("Sailfish.Silica.DatePickerDialog", { date: Format.parseDate(month + "-01") })
        picker.accepted.connect(function() { done(Format.isoDate(picker.date).substr(0, 7)) })
    }

    function pickTime(key) {
        var parts = page.values[key].split(":")
        var picker = pageStack.push("Sailfish.Silica.TimePickerDialog",
                                    { hour: Number(parts[0]), minute: Number(parts[1]),
                                      hourMode: DateTime.TwentyFourHours })
        picker.accepted.connect(function() {
            page.save(key, Format.pad(picker.hour) + ":" + Format.pad(picker.minute))
        })
    }

    function saveTaskType(taskId, text) {
        var types = {}
        var current = page.values["export.csv_task_types"]
        for (var key in current) types[key] = current[key]
        types[String(taskId)] = text
        page.save("export.csv_task_types", types)
    }

    function exportCsv() {
        var done = function(result) {
            //% "Saved %n line(s) to %1"
            if (page) page.message = qsTrId("timerecord-csv-export-saved-line-s-to", result.rows).arg(result.path)
        }
        if (page.period === 2) {
            backend.run("export_csv_week", [page.weekDay], done)
        } else {
            backend.run("export_csv", [page.firstMonth, page.severalMonths ? page.lastMonth : page.firstMonth], done)
        }
    }

    Component.onCompleted: backend.run("tasks", [], function(t) { if (page) page.tasks = t })

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height

        PullDownMenu {
            MenuItem {
                //% "Export CSV"
                text: qsTrId("timerecord-csv-export-export-csv")
                onClicked: page.exportCsv()
            }
        }

        Column {
            id: column
            width: parent.width

            //% "CSV export"
            PageHeader { title: qsTrId("timerecord-csv-export-csv-export") }

            Label {
                visible: page.message.length > 0
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.WrapAnywhere
                color: Theme.highlightColor
                font.pixelSize: Theme.fontSizeSmall
                text: page.message
            }

            ComboBox {
                //% "Period"
                label: qsTrId("timerecord-csv-export-period")
                currentIndex: page.period
                menu: ContextMenu {
                    MenuItem {
                        //% "One month"
                        text: qsTrId("timerecord-csv-export-one-month")
                        onClicked: page.period = 0
                    }
                    MenuItem {
                        //% "Several months"
                        text: qsTrId("timerecord-csv-export-several-months")
                        onClicked: page.period = 1
                    }
                    MenuItem {
                        //% "Week"
                        text: qsTrId("timerecord-csv-export-week")
                        onClicked: page.period = 2
                    }
                }
            }

            ValueButton {
                visible: page.period === 2
                //% "Week"
                label: qsTrId("timerecord-csv-export-week")
                value: page.weekName(page.weekDay)
                onClicked: page.pickWeek()
            }

            ValueButton {
                visible: page.period !== 2
                label: page.severalMonths ? /*% "From month" */ qsTrId("timerecord-csv-export-from-month") : /*% "Month" */ qsTrId("timerecord-csv-export-month")
                value: page.monthName(page.firstMonth)
                onClicked: page.pickMonth(page.firstMonth, function(m) {
                    page.firstMonth = m
                    if (page.lastMonth < m) page.lastMonth = m
                })
            }

            ValueButton {
                visible: page.severalMonths
                //% "Through month"
                label: qsTrId("timerecord-csv-export-through-month")
                value: page.monthName(page.lastMonth)
                onClicked: page.pickMonth(page.lastMonth, function(m) {
                    page.lastMonth = m
                    if (page.firstMonth > m) page.firstMonth = m
                })
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.secondaryHighlightColor
                //% "One line per interval, saved in Documents/timerecord. Work lines are cut around breaks; days still checked in are left out."
                text: qsTrId("timerecord-csv-export-one-line-per-interval-saved-in")
            }

            //% "CSV types"
            SectionHeader { text: qsTrId("timerecord-csv-export-csv-types") }

            Repeater {
                model: page.values ? [
                    //% "Work"
                    { key: "export.csv_work_type", label: qsTrId("timerecord-csv-export-work") },
                    //% "Breaks"
                    { key: "export.csv_break_type", label: qsTrId("timerecord-csv-export-breaks") }
                ] : []
                TextSettingField {
                    label: modelData.label
                    value: page.values[modelData.key]
                    required: true
                    onCommitted: page.save(modelData.key, entered)
                }
            }

            // A task left empty uses the work type.
            Repeater {
                model: page.values ? page.tasks : []
                TextSettingField {
                    //% "Task: %1"
                    label: qsTrId("timerecord-csv-export-task").arg(modelData.name)
                    // Silica shows the label only with text, so the empty field names the task.
                    //% "%1: %2"
                    placeholderText: qsTrId("timerecord-csv-export-text").arg(modelData.name).arg(page.values["export.csv_work_type"])
                    value: page.values["export.csv_task_types"][String(modelData.id)] || ""
                    onCommitted: page.saveTaskType(modelData.id, entered)
                }
            }

            //% "Business trip"
            SectionHeader { text: qsTrId("timerecord-csv-export-business-trip") }

            TextSettingField {
                visible: !!page.values
                //% "Day type or note"
                label: qsTrId("timerecord-csv-export-day-type-or-note")
                //% "Day type or note (empty = off)"
                placeholderText: qsTrId("timerecord-csv-export-day-type-or-note-empty-off")
                value: page.values ? page.values["export.csv_trip_note"] : ""
                onCommitted: page.save("export.csv_trip_note", entered)
            }

            Repeater {
                model: page.values && page.values["export.csv_trip_note"] ? [
                    //% "Work from"
                    { key: "export.csv_trip_start", label: qsTrId("timerecord-csv-export-work-from") },
                    //% "Break from"
                    { key: "export.csv_trip_break_start", label: qsTrId("timerecord-csv-export-break-from") },
                    //% "Break until"
                    { key: "export.csv_trip_break_end", label: qsTrId("timerecord-csv-export-break-until") },
                    //% "Work until"
                    { key: "export.csv_trip_end", label: qsTrId("timerecord-csv-export-work-until") }
                ] : []
                ValueButton {
                    label: modelData.label
                    value: page.values[modelData.key]
                    onClicked: page.pickTime(modelData.key)
                }
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.secondaryHighlightColor
                //% "Replaces the day's work and breaks. Lines of a task with its own type stay."
                text: qsTrId("timerecord-csv-export-replaces-the-day-s-work-and")
            }

            //% "On-call standby"
            SectionHeader { text: qsTrId("timerecord-csv-export-on-call-standby") }

            TextSettingField {
                visible: !!page.values
                //% "Day type or note"
                label: qsTrId("timerecord-csv-export-day-type-or-note")
                //% "Day type or note (empty = off)"
                placeholderText: qsTrId("timerecord-csv-export-day-type-or-note-empty-off")
                value: page.values ? page.values["export.csv_oncall_note"] : ""
                onCommitted: page.save("export.csv_oncall_note", entered)
            }

            TextSettingField {
                visible: !!page.values && !!page.values["export.csv_oncall_note"]
                //% "CSV type"
                label: qsTrId("timerecord-csv-export-csv-type")
                value: page.values ? page.values["export.csv_oncall_type"] : ""
                required: true
                onCommitted: page.save("export.csv_oncall_type", entered)
            }

            ValueButton {
                visible: !!page.values && !!page.values["export.csv_oncall_note"]
                //% "Handover"
                label: qsTrId("timerecord-csv-export-handover")
                value: page.values ? page.values["export.csv_oncall_handover"] : ""
                onClicked: page.pickTime("export.csv_oncall_handover")
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.secondaryHighlightColor
                //% "Mon–Fri from the day's last work to the next day's first work, Sat and Sun from handover to handover. A day without work starts or ends at handover."
                text: qsTrId("timerecord-csv-export-mon-fri-from-the-day-s")
            }
        }
        VerticalScrollDecorator { }
    }
}
