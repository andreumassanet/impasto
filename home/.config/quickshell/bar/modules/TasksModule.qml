// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   T A S K S   M O D U L E                                                │
// │   tasks · open count and the next few                                    │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../../theme"
import "../../services"
import "../../components"

// The next three tasks by due date with their ticks, plus New and the board. A
// row opens the board on that task; editing happens in the panel.
Item {
    id: root

    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

    readonly property int pending: TasksService.pending

    function openOn(key: string): void {
        TasksService.open(key)
        ModuleService.requestPanel("board")
    }

    ModuleCard {
        id: card

        reading: false
        title: root.pending === 0 ? "" : root.pending === 1 ? Tr.t("1 task") : Tr.t("%1 tasks").arg(root.pending)
        subtitle: root.pending > 0 ? TasksService.summary : ""
        subtitleColor: TasksService.overdue.length > 0 ? Theme.red : Theme.textMuted

        actions: [
            RoundButton {
                icon: "plus"
                onClicked: {
                    TasksService.create()
                    ModuleService.requestPanel("board")
                }
            },
            RoundButton {
                icon: "tasks"
                onClicked: root.openOn("")
            }
        ]

        CardRows {
            CardFact {
                visible: root.pending === 0
                icon: "check"
                name: TasksService.count === 0 ? Tr.t("Nothing on the board") : Tr.t("All done")
            }

            // Soonest first.
            Repeater {
                model: ScriptModel {
                    values: TasksService.queue.slice(0, 3)
                    objectProp: "key"
                }

                TaskLine {
                    required property var modelData

                    task: modelData
                    onOpened: root.openOn(modelData.key)
                }
            }
        }
    }
}
