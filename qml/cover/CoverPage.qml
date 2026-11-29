// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick 2.6
import Sailfish.Silica 1.0
import "../components/Format.js" as Format

// Today at a glance: state and task, worked vs. target with a progress bar, day ± and
// flexitime, the next planned break. Actions: check in/out, next task.
CoverBackground {
    id: cover

    readonly property var st: backend.status
    readonly property var running: st.running || null
    readonly property real progress: st.today_target_min > 0 ? Math.min(1, st.today_net_min / st.today_target_min) : 0
    property var tasks: []
    // Checked in, the next-task action only previews the task; the switch follows the setting
    // cover.switch_delay_sec after the last tap, as one line.
    property var pendingTask: null
    // Checked out, the picked task (for the next check-in) is highlighted for a moment.
    property bool justPicked: false

    function loadTasks() {
        backend.run("tasks", [false], function(t) { cover.tasks = t })
    }

    function taskAfter(id) {
        var i = 0
        for (; i < tasks.length; i++) if (tasks[i].id === id) break
        return tasks[(i + 1) % tasks.length]
    }

    function nextTask() {
        if (!tasks.length) return
        if (running) {
            pendingTask = taskAfter(pendingTask ? pendingTask.id : running.task_id)
            switchTimer.restart()
        } else {
            backend.mutate("select_task", [taskAfter(st.last_task_id).id])
            justPicked = true
            pickedTimer.restart()
        }
    }

    function cancelSwitch() {
        switchTimer.stop()
        pendingTask = null
    }

    Timer {
        id: switchTimer
        interval: 1000 * (cover.st.cover_switch_delay_sec || 3)
        onTriggered: {
            var task = cover.pendingTask
            cover.pendingTask = null
            // Cycled back to the running task, or checked out meanwhile: nothing to switch.
            if (task && cover.running && task.id !== cover.running.task_id)
                backend.mutate("select_task", [task.id])
        }
    }

    Timer {
        id: pickedTimer
        interval: switchTimer.interval
        onTriggered: cover.justPicked = false
    }

    Connections {
        target: backend
        onReadyChanged: if (backend.ready) cover.loadTasks()
        onDataChanged: cover.loadTasks()
    }

    Column {
        x: Theme.paddingLarge
        y: Theme.paddingLarge
        width: parent.width - 2 * x
        spacing: Theme.paddingSmall

        Row {
            spacing: Theme.paddingSmall
            Rectangle {
                width: Theme.paddingMedium
                height: width
                radius: width / 2
                anchors.verticalCenter: parent.verticalCenter
                color: cover.running ? Theme.highlightColor : Theme.secondaryColor
            }
            Label {
                text: cover.running ? /*% "in since %1" */ qsTrId("timerecord-cover-in-since").arg(Format.time(cover.running.check_in)) : /*% "checked out" */ qsTrId("timerecord-cover-checked-out")
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.highlightColor
            }
        }
        Label {
            width: parent.width
            //% "next: %1"
            text: cover.running ? cover.st.running_task_name : qsTrId("timerecord-cover-next").arg(cover.st.last_task_name || "–")
            font.pixelSize: Theme.fontSizeExtraSmall
            color: cover.justPicked ? Theme.highlightColor : Theme.secondaryHighlightColor
            truncationMode: TruncationMode.Fade
        }
        Label {
            visible: !!cover.pendingTask
            width: parent.width
            //% "→ %1"
            text: cover.pendingTask ? qsTrId("timerecord-cover-switch-to").arg(cover.pendingTask.name) : ""
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.highlightColor
            truncationMode: TruncationMode.Fade
        }

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Format.duration(cover.st.today_net_min || 0)
            font.pixelSize: Theme.fontSizeHuge
            color: cover.running ? Theme.highlightColor : Theme.primaryColor
        }

        Rectangle {
            width: parent.width
            height: Theme.paddingSmall
            radius: height / 2
            color: Theme.rgba(Theme.primaryColor, Theme.opacityFaint)
            Rectangle {
                width: parent.width * cover.progress
                height: parent.height
                radius: parent.radius
                color: Theme.highlightColor
            }
        }

        Label {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            //% "of %1 · %2"
            text: qsTrId("timerecord-cover-of").arg(Format.duration(cover.st.today_target_min || 0))
                                     .arg(Format.signedDuration(cover.st.today_delta_min || 0))
            font.pixelSize: Theme.fontSizeExtraSmall
            color: Theme.secondaryColor
        }
        Label {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            //% "flexitime %1"
            text: qsTrId("timerecord-cover-flexitime").arg(Format.signedDuration(cover.st.balance_min || 0))
            font.pixelSize: Theme.fontSizeExtraSmall
            color: Theme.secondaryColor
        }
        Label {
            visible: !!cover.st.next_break && !!cover.running
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            //% "break %1"
            text: qsTrId("timerecord-cover-break").arg(cover.st.next_break)
            font.pixelSize: Theme.fontSizeExtraSmall
            color: Theme.highlightColor
            truncationMode: TruncationMode.Fade
        }
    }

    CoverActionList {
        enabled: backend.ready
        CoverAction {
            iconSource: cover.running ? "image://theme/icon-cover-pause" : "image://theme/icon-cover-play"
            onTriggered: {
                cover.cancelSwitch()
                backend.mutate("punch", [backend.optId(cover.st.last_task_id)], function(r) {
                    //% "Ignored: you just pressed it."
                    if (r && r.ignored) backend.notice(qsTrId("timerecord-cover-ignored-you-just-pressed-it"))
                })
            }
        }
        CoverAction {
            iconSource: "image://theme/icon-cover-next"
            onTriggered: cover.nextTask()
        }
    }
}
