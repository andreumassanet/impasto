// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   T O D O                                                                │
// │   a task or an event as one line of a widget                             │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// The tick finishes the task; the rest of the line opens it on the board. An
// event has its hour where the tick would be, and nothing to press.
Item {
    id: root

    property var ink: DesktopService.inkFor(null)
    property var task: null
    property var event: null
    property bool dated: true

    readonly property bool done: root.task?.state === "done"

    implicitHeight: 30

    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: -6
        anchors.rightMargin: -6
        radius: Theme.radiusSmall
        color: Qt.alpha(root.ink.raised, press.containsMouse ? root.ink.raised.a : 0)

        Behavior on color { ColorAnimation { duration: Theme.durationFast } }
    }

    MouseArea {
        id: press

        anchors.fill: parent
        enabled: root.task !== null
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            TasksService.open(root.task.key)
            ModuleService.requestPanel("board")
        }
    }

    Tick {
        id: tick

        visible: root.task !== null
        anchors.verticalCenter: parent.verticalCenter
        size: 20
        checked: root.done
        line: root.ink.faint
        fill: root.ink.fill
        mark: root.ink.on
        onToggled: TasksService.toggle(root.task.key)
    }

    Rectangle {
        visible: root.event !== null
        anchors.verticalCenter: parent.verticalCenter
        x: 8
        width: 4
        height: 20
        radius: 2
        color: root.ink.warm
    }

    Words {
        x: 30
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - x - (when.visible ? when.width + 10 : 0)
        text: root.event?.title ?? root.task?.text ?? ""
        font.strikeout: root.done
        color: root.done ? root.ink.muted : root.ink.text
    }

    Words {
        id: when

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: text !== ""
        text: root.event ? (root.event.allDay ? Tr.t("All day") : root.event.time)
            : root.dated && (root.task?.due ?? "") !== "" ? TasksService.dueLabel(root.task.due) : ""
        font.pixelSize: Theme.fontSizeLabel
        color: TasksService.isOverdue(root.task) ? root.ink.bad : root.ink.muted
    }
}
