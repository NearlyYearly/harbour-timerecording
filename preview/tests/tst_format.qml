// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick 2.6
import QtTest 1.0
import "../../qml/components/Format.js" as Format

// Number formats of the app's pages.
TestCase {
    name: "Format"

    function test_days_round_to_one_decimal() {
        var en = Qt.locale("en_GB")
        compare(Format.days(33.46, en), "33.5")
        compare(Format.days(30, en), "30")
        compare(Format.days(-1.25, en), "-1.2")
        compare(Format.days(0, en), "0")
    }

    function test_days_use_the_locale_decimal_point() {
        compare(Format.days(33.5, Qt.locale("de_DE")), "33,5")
        compare(Format.days(0.5, Qt.locale("de_DE")), "0,5")
    }

    function test_duration() {
        compare(Format.duration(125), "2:05")
        compare(Format.duration(-5), "-0:05")
    }
}
