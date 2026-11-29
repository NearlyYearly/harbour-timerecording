// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick 2.6
import Sailfish.Silica 1.0

// About: name, version (from Python, equal to the spec's), license and the source code link.
// A tap hands the link to the browser; the app itself opens no connection. Holding it copies
// the link, as Qt.openUrlExternally may do nothing in the sandbox (D-035, PLATFORM.md).
Page {
    id: page

    readonly property string sourceUrl: "https://github.com/NearlyYearly/harbour-timerecording"
    property string version: ""

    Component.onCompleted: backend.run("about", [], function(a) { if (page) page.version = a.version })

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        Column {
            id: column
            width: parent.width

            //% "About"
            PageHeader { title: qsTrId("timerecord-about-about") }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                //% "Time Recording"
                text: qsTrId("timerecord-about-time-recording")
                font.pixelSize: Theme.fontSizeLarge
                color: Theme.highlightColor
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                //% "Time recording with automatic breaks for Sailfish OS"
                text: qsTrId("timerecord-about-time-recording-with-automatic-breaks")
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.secondaryHighlightColor
            }

            Item { width: 1; height: Theme.paddingLarge }

            DetailItem {
                //% "Version"
                label: qsTrId("timerecord-about-version")
                value: page.version
            }

            DetailItem {
                //% "License"
                label: qsTrId("timerecord-about-license")
                value: "GPL-3.0-or-later"
            }

            Item { width: 1; height: Theme.paddingSmall }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                //% "Free software: you can share and change it under the GNU General Public License, version 3 or later. It comes without any warranty."
                text: qsTrId("timerecord-about-free-software-share-and-change")
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.secondaryHighlightColor
            }

            //% "Source code"
            SectionHeader { text: qsTrId("timerecord-about-source-code") }

            ListItem {
                id: link
                contentHeight: Math.max(Theme.itemSizeMedium, linkText.height + 2 * Theme.paddingMedium)
                onClicked: Qt.openUrlExternally(page.sourceUrl)
                menu: ContextMenu {
                    MenuItem {
                        //% "Copy link"
                        text: qsTrId("timerecord-about-copy-link")
                        onClicked: {
                            Clipboard.text = page.sourceUrl
                            //% "Link copied"
                            backend.notice(qsTrId("timerecord-about-link-copied"))
                        }
                    }
                }

                Column {
                    id: linkText
                    x: Theme.horizontalPageMargin
                    width: parent.width - 2 * x
                    anchors.verticalCenter: parent.verticalCenter
                    Label {
                        width: parent.width
                        text: page.sourceUrl.replace("https://", "")
                        wrapMode: Text.WrapAnywhere
                        color: link.highlighted ? Theme.highlightColor : Theme.primaryColor
                    }
                    Label {
                        width: parent.width
                        //% "Tap to open in the browser, hold to copy the link"
                        text: qsTrId("timerecord-about-tap-to-open-in-the")
                        wrapMode: Text.Wrap
                        font.pixelSize: Theme.fontSizeExtraSmall
                        color: link.highlighted ? Theme.secondaryHighlightColor : Theme.secondaryColor
                    }
                }
            }
        }

        VerticalScrollDecorator { }
    }
}
