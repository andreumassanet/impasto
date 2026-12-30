// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   A G E N D A                                                            │
// │   what is left of a day · its events, then its tasks                     │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../../theme"
import "../../services"
import "../../components"

// As many rows as there is room for, and how many more under them. With
// nothing left it says so.
Column {
    id: root

    property var ink: DesktopService.inkFor(null)
    property string day: TasksService.todayKey
    property date now: new Date()
    property int most: 3

    readonly property string hour: Qt.formatTime(root.now, "HH:mm")
    readonly property var events: AgendaService.on(root.day)
        // An end before the start runs past midnight.
        .filter(event => event.allDay || (event.endTime || event.time) > root.hour
            || (event.endTime !== "" && event.endTime < event.time))
        .map((event, index) => ({ key: `event-${index}`, event: event, task: null }))
    readonly property var rows: root.events.concat(TasksService.on(root.day)
        .filter(task => task.state !== "done")
        .map(task => ({ key: task.key, event: null, task: task })))
    readonly property bool empty: root.rows.length === 0
    readonly property int shown: root.rows.length > root.most ? root.most - 1 : root.rows.length

    spacing: 6

    Component.onCompleted: AgendaService.subscribe()
    Component.onDestruction: AgendaService.release()

    Repeater {
        model: ScriptModel {
            values: root.rows.slice(0, root.shown)
            objectProp: "key"
        }

        Item {
            id: line

            required property var modelData

            width: root.width
            height: 34

            Rectangle {
                y: 1
                width: 4
                height: 32
                radius: 2
                color: line.modelData.event ? root.ink.warm : root.ink.accent
            }

            Words {
                x: 14
                width: parent.width - x
                text: line.modelData.event ? line.modelData.event.title : line.modelData.task.text
                font.weight: Font.DemiBold
                color: root.ink.text
            }

            Words {
                x: 14
                y: 18
                width: parent.width - x
                text: !line.modelData.event ? Tr.t("Due today")
                    : line.modelData.event.allDay ? Tr.t("All day") : line.modelData.event.time
                font.pixelSize: Theme.fontSizeLabel
                color: root.ink.muted
            }

            MouseArea {
                anchors.fill: parent
                enabled: line.modelData.task !== null
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    TasksService.open(line.modelData.task.key)
                    ModuleService.requestPanel("board")
                }
            }
        }
    }

    Words {
        visible: root.rows.length > root.shown
        leftPadding: 14
        text: Tr.t("and %1 more").arg(root.rows.length - root.shown)
        font.pixelSize: Theme.fontSizeLabel
        color: root.ink.muted
    }

    Words {
        visible: root.empty
        width: root.width
        text: Tr.t("Nothing due today")
        color: root.ink.muted
    }
}
