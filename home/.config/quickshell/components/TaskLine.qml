// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   T A S K   L I N E                                                      │
// │   one task in a joined list · its name, its day, its tick                │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../theme"
import "../services"

// The tick finishes the task, or sends it back to the first lane; the rest of
// the row emits `opened`.
JoinedRow {
    id: root

    property var task: null
    // Whether the day is written under the name.
    property bool dated: true
    property bool tall: false

    signal opened()

    readonly property bool done: root.task?.state === "done"
    readonly property bool late: TasksService.isOverdue(root.task)

    width: parent ? parent.width : 0
    implicitHeight: root.tall ? Theme.rowTall : Theme.rowHeight
    onClicked: root.opened()

    media: Item {
        width: root.width - 2 * root.padding - tick.width - Theme.rowGap
        height: Theme.iconLarge

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - (day.visible ? day.width + 12 : 0)
            textFormat: Text.PlainText
            text: root.task?.text ?? ""
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeRegular
            font.weight: Font.Medium
            font.strikeout: root.done
            color: root.done ? Theme.textMuted : Theme.text
        }

        Text {
            id: day

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: root.dated && (root.task?.due ?? "") !== ""
            textFormat: Text.PlainText
            text: visible ? TasksService.dueLabel(root.task.due) : ""
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            font.features: ({ "tnum": 1 })
            color: root.late ? Theme.red : Theme.textMuted
        }
    }

    Tick {
        id: tick

        size: Theme.iconMedium
        checked: root.done
        onToggled: {
            if (root.task)
                TasksService.toggle(root.task.key)
        }
    }
}
