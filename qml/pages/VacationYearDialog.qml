// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components/Format.js" as Format

// Add or edit one year's vacation: days and carryover, plus the days taken that year.
Dialog {
    id: dialog

    property var entry: null      // a row of vacation_years() or null for a new year
    property var years: []
    property var days: []
    readonly property bool isNew: !entry || !entry.own_entry
    readonly property int year: yearField.acceptableInput ? Number(yearField.text) : 0

    function suggestedYear() {
        if (entry) return entry.year
        // Adding goes back in time: one year before the oldest entry.
        var own = years.filter(function(y) { return y.own_entry })
        if (own.length === 0) return new Date().getFullYear()
        return Math.min.apply(null, own.map(function(y) { return y.year })) - 1
    }

    function find(y) {
        for (var i = 0; i < years.length; i++)
            if (years[i].year === y) return years[i]
        return null
    }

    function decimal(field) {
        return Number(field.text.replace(",", "."))
    }

    function loadDays() {
        if (year > 0) backend.run("vacation_days", [year], function(d) { if (dialog) dialog.days = d })
        else dialog.days = []
    }

    // A new year starts with the days it would get anyway and what the year before left.
    function prefill() {
        if (year <= 0 || (entry && entry.own_entry)) return
        backend.run("vacation", [year], function(v) { if (daysField) daysField.text = String(v.days) })
        var previous = find(year - 1)
        carryField.text = String(previous ? Math.round(previous.remaining * 10) / 10 : 0)
    }

    onYearChanged: {
        prefill()
        loadDays()
    }
    Component.onCompleted: {
        if (entry && entry.own_entry) {
            daysField.text = String(entry.days)
            carryField.text = String(entry.carryover)
        }
        yearField.text = String(suggestedYear())
    }

    canAccept: yearField.acceptableInput && daysField.acceptableInput && carryField.acceptableInput
    onAccepted: backend.mutate("set_vacation_year", [year, decimal(daysField), decimal(carryField)])

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height

        Column {
            id: column
            width: parent.width

            DialogHeader { title: dialog.entry && dialog.entry.own_entry ? /*% "Vacation %1" */ qsTrId("timerecord-vacation-year-dialog-vacation").arg(dialog.entry.year) : /*% "Add year" */ qsTrId("timerecord-vacation-year-dialog-add-year") }

            TextField {
                id: yearField
                width: parent.width
                readOnly: !!dialog.entry
                //% "Year"
                label: qsTrId("timerecord-vacation-year-dialog-year")
                placeholderText: label
                inputMethodHints: Qt.ImhDigitsOnly
                validator: IntValidator { bottom: 1900; top: 2200 }
                EnterKey.iconSource: "image://theme/icon-m-enter-next"
                EnterKey.onClicked: daysField.focus = true
            }

            TextField {
                id: daysField
                width: parent.width
                //% "Vacation days"
                label: qsTrId("timerecord-vacation-year-dialog-vacation-days")
                placeholderText: label
                inputMethodHints: Qt.ImhFormattedNumbersOnly
                validator: DoubleValidator { bottom: 0; top: 366; decimals: 1; notation: DoubleValidator.StandardNotation }
                EnterKey.iconSource: "image://theme/icon-m-enter-next"
                EnterKey.onClicked: carryField.focus = true
            }

            TextField {
                id: carryField
                width: parent.width
                //% "Carried over (may be negative)"
                label: qsTrId("timerecord-vacation-year-dialog-carried-over-may-be-negative")
                placeholderText: label
                description: {
                    var previous = dialog.find(dialog.year - 1)
                    //% "%1 days were left at the end of %2"
                    return previous ? qsTrId("timerecord-vacation-year-dialog-days-were-left-at-the-end").arg(Format.days(previous.remaining)).arg(previous.year) : ""
                }
                inputMethodHints: Qt.ImhFormattedNumbersOnly
                validator: DoubleValidator { bottom: -366; top: 366; decimals: 1; notation: DoubleValidator.StandardNotation }
                EnterKey.iconSource: "image://theme/icon-m-enter-accept"
                EnterKey.enabled: dialog.canAccept
                EnterKey.onClicked: dialog.accept()
            }

            SectionHeader {
                text: dialog.days.length > 0 ? /*% "Taken and planned" */ qsTrId("timerecord-vacation-year-dialog-taken-and-planned") : /*% "No vacation days recorded" */ qsTrId("timerecord-vacation-year-dialog-no-vacation-days-recorded")
            }

            Repeater {
                model: dialog.days
                DetailItem {
                    label: Qt.formatDate(new Date(modelData.date + "T12:00"), "ddd d MMM")
                    value: (modelData.days === 1 ? "" : modelData.days + " · ") + modelData.name
                }
            }
        }

        VerticalScrollDecorator { }
    }
}
