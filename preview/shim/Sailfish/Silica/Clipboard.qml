// SPDX-License-Identifier: GPL-3.0-or-later
pragma Singleton
import QtQuick 2.6

// Preview stand-in for Silica's Clipboard singleton: text and hasText, kept in memory.
QtObject {
    property string text: ""
    readonly property bool hasText: text !== ""
}
