// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   T A S K S   B L O C K                                                  │
// │   tasks block · the next open tasks                                      │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts
import Quickshell

import "../../../theme"
import "../../../services"
import "../../../components"

// Square (1×2): the count and the next task. Larger: a header with Open, then
// the next tasks by due date, more with each extra row. A row opens the board
// on that task.
Card {
    id: root

    property int cols: 2
    property int rows: 2

    signal panelRequested(string panel)

    readonly property bool square: root.cols === 1
    readonly property int pending: TasksService.pending
    readonly property int late: TasksService.overdue.length

    // Two grid rows hold the header and two tasks; each further row holds two
    // more.
    readonly property int capacity: Math.max(0, root.rows * 2 - 2)

    function openOn(key: string): void {
        TasksService.open(key)
        root.panelRequested("board")
    }

    // ── SQUARE ──────────────────────────────────────────────────────────────

    Item {
        anchors.fill: parent
        visible: root.square

        Icon {
            anchors.left: parent.left
            anchors.top: parent.top
            name: "tasks"
            size: Theme.iconLarge
            active: true
            color: root.late > 0 ? Theme.red : Theme.accentInk
        }

        Text {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.topMargin: 3
            text: Tr.t("Tasks")
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.DemiBold
            color: Theme.textMuted
        }

        Column {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            spacing: 0

            Text {
                textFormat: Text.PlainText
                text: `${root.pending}`
                font.family: Theme.fontDisplay
                font.pixelSize: Theme.fontSizeWidget
                font.weight: Font.DemiBold
                color: Theme.text
            }

            Text {
                width: parent.width
                textFormat: Text.PlainText
                text: root.pending === 0
                    ? (TasksService.count === 0 ? Tr.t("nothing yet") : Tr.t("all done"))
                    : TasksService.summary
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeLabel
                color: root.late > 0 ? Theme.red : Theme.textMuted
            }
        }

        HoverHandler { cursorShape: Qt.PointingHandCursor }

        TapHandler {
            gesturePolicy: TapHandler.ReleaseWithinBounds
            onTapped: root.openOn("")
        }
    }

    // ── LIST ────────────────────────────────────────────────────────────────

    ColumnLayout {
        anchors.fill: parent
        visible: !root.square
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Icon {
                Layout.leftMargin: 2
                name: "tasks"
                size: Theme.iconLarge
                active: true
                color: root.late > 0 ? Theme.red : Theme.accentInk
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    text: Tr.t("Tasks")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.DemiBold
                    color: Theme.text
                }

                Text {
                    Layout.fillWidth: true
                    textFormat: Text.PlainText
                    text: root.pending === 0
                        ? (TasksService.count === 0 ? Tr.t("Nothing on the board") : Tr.t("All done"))
                        : Tr.t("%1 to do · %2").arg(root.pending).arg(TasksService.summary)
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeLabel
                    color: root.late > 0 ? Theme.red : Theme.textMuted
                }
            }

            PillButton {
                text: Tr.t("Open")
                onClicked: root.openOn("")
            }
        }

        Repeater {
            model: ScriptModel {
                values: TasksService.queue.slice(0, root.capacity)
                objectProp: "key"
            }

            TaskRow {
                required property var modelData

                Layout.fillWidth: true
                task: modelData
                onOpened: root.openOn(modelData.key)
            }
        }

        Item { Layout.fillHeight: true }
    }
}
