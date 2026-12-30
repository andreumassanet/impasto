// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   T A S K S   F A C E                                                    │
// │   what is pending · the list, or how far along it is                     │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../../theme"
import "../../services"
import "../../components"

WidgetFace {
    id: root

    readonly property int done: TasksService.count - TasksService.pending
    readonly property real share: TasksService.count > 0 ? root.done / TasksService.count : 0
    readonly property bool late: TasksService.overdue.length > 0
    readonly property bool ringed: root.variant === "ring"

    title: TasksService.pending === 0 || root.ringed && root.small ? "" : Tr.t("Tasks")
    icon: "tasks"
    aside: root.title === "" || root.ringed && root.large ? "" : root.ringed || root.late && !root.small ? TasksService.summary : `${TasksService.pending}`
    asideTint: root.late ? root.ink.bad : root.ink.faint

    Loader {
        anchors.fill: parent
        sourceComponent: TasksService.pending === 0 ? none : root.ringed ? ring : list
    }

    Component {
        id: none

        Empty {
            ink: root.ink
            icon: TasksService.count === 0 ? "tasks" : "check"
            title: TasksService.count === 0 ? Tr.t("No tasks") : Tr.t("All done")
            action: Tr.t("New task")
            onChosen: {
                TasksService.create()
                ModuleService.requestPanel("board")
            }
        }
    }

    component Queue: Item {
        id: queue

        property bool dated: true

        readonly property int fits: Math.max(1, Math.floor((queue.height + 2) / 32))
        readonly property int shown: TasksService.queue.length > queue.fits ? queue.fits - 1 : TasksService.queue.length

        Column {
            width: parent.width
            spacing: 2

            Repeater {
                model: ScriptModel {
                    values: TasksService.queue.slice(0, queue.shown)
                    objectProp: "key"
                }

                Todo {
                    required property var modelData

                    width: queue.width
                    ink: root.ink
                    task: modelData
                    dated: queue.dated
                }
            }

            Words {
                visible: TasksService.queue.length > queue.shown
                height: 28
                verticalAlignment: Text.AlignVCenter
                leftPadding: 30
                text: Tr.t("and %1 more").arg(TasksService.queue.length - queue.shown)
                color: root.ink.faint
            }
        }
    }

    Component {
        id: list

        Item {
            Queue {
                x: root.pad
                y: root.body + 2
                width: parent.width - 2 * root.pad
                height: parent.height - y - root.pad + 8
                dated: !root.small
            }
        }
    }

    Component {
        id: ring

        Item {
            RingIndicator {
                id: circle

                x: root.small ? 14 : root.pad
                y: root.small ? 14 : root.body + 2
                width: root.small ? parent.height - 28 : root.large ? root.side - root.body : parent.height - y - 16
                height: width
                thickness: Math.round(width * 0.075)
                progress: root.share
                trackColor: root.ink.raised
                fillColor: root.ink.accent

                Column {
                    anchors.centerIn: parent
                    spacing: 0

                    Reading {
                        anchors.horizontalCenter: parent.horizontalCenter
                        size: Math.round(circle.width * 0.32)
                        text: `${TasksService.pending}`
                        color: root.ink.text
                    }

                    Words {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Tr.t("to do")
                        font.pixelSize: Theme.fontSizeLabel
                        color: root.ink.muted
                    }
                }
            }

            Queue {
                visible: root.wide
                x: root.side + 4
                y: root.body + 4
                width: parent.width - x - root.pad
                height: parent.height - y - root.pad + 6
                dated: false
            }

            Column {
                visible: root.large
                x: circle.x + circle.width + 24
                y: circle.y + (circle.height - height) / 2
                width: parent.width - x - root.pad
                spacing: 14

                Repeater {
                    model: [
                        { name: Tr.t("Overdue"), count: TasksService.overdue.length, bad: root.late },
                        { name: Tr.t("Due today"), count: TasksService.pendingOn(TasksService.todayKey), bad: false },
                        { name: Tr.t("Done"), count: root.done, bad: false }
                    ]

                    Item {
                        required property var modelData

                        width: parent.width
                        height: 22

                        Words {
                            text: parent.modelData.name
                            font.pixelSize: Theme.fontSizeRegular
                            color: root.ink.muted
                        }

                        Words {
                            anchors.right: parent.right
                            text: `${parent.modelData.count}`
                            font.pixelSize: Theme.fontSizeMedium
                            font.weight: Font.DemiBold
                            color: parent.modelData.bad ? root.ink.bad : root.ink.text
                        }
                    }
                }
            }

            Queue {
                visible: root.large
                x: root.pad
                y: circle.y + circle.height + 18
                width: parent.width - 2 * root.pad
                height: parent.height - y - root.pad + 6
            }
        }
    }
}
