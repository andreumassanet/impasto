// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   T A S K   R O W                                                        │
// │   one task on one line · the tick, the words, the day                    │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import Quickshell
import "../theme"
import "../services"

// A task outside the board (module detail, control centre, calendar day).
// The tick toggles done / back to the first lane and takes the press; the
// rest of the row emits `opened`.
Item {
    id: root

    property var task: null

    // Whether the day is written at the end of the line.
    property bool dated: true

    signal opened()

    readonly property bool done: root.task ? root.task.state === "done" : false
    readonly property bool late: TasksService.isOverdue(root.task)

    implicitHeight: 24

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusSmall
        color: rowHover.hovered ? Theme.surfaceHoverIn(QsWindow.window)
            : Qt.alpha(Theme.surfaceHoverIn(QsWindow.window), 0)

        Behavior on color { ColorAnimation { duration: Theme.durationFast } }
    }

    Row {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 4
        anchors.rightMargin: 6
        spacing: 8

        Tick {
            id: tick

            anchors.verticalCenter: parent.verticalCenter
            size: 16
            checked: root.done
            line: Theme.textMuted
            fill: Theme.accentFill
            mark: Theme.accentOn
            onToggled: {
                if (root.task)
                    TasksService.toggle(root.task.key)
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - tick.width - 8 - (day.visible ? day.width + 8 : 0)
            textFormat: Text.PlainText
            text: root.task ? root.task.text : ""
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            font.strikeout: root.done
            color: root.done ? Theme.textMuted : Theme.text
        }

        Text {
            id: day

            anchors.verticalCenter: parent.verticalCenter
            visible: root.dated && root.task && root.task.due !== ""
            textFormat: Text.PlainText
            text: root.task ? TasksService.dueLabel(root.task.due) : ""
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeLabel
            font.features: ({ "tnum": 1 })
            color: root.late ? Theme.red : Theme.textMuted
        }
    }

    HoverHandler {
        id: rowHover
        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        gesturePolicy: TapHandler.ReleaseWithinBounds
        onTapped: root.opened()
    }
}
