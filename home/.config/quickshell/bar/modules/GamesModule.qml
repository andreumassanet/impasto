// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   G A M E S   M O D U L E                                                │
// │   arcade · best scores when open                                         │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../../theme"
import "../../services"
import "../../components"

// Recent games with their bests and a button that opens the arcade. Games need
// keyboard focus, which the resting island doesn't hold, so none runs here.
Item {
    id: root

    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

    ModuleCard {
        id: card

        reading: false

        // The last three, most recent first, with their bests.
        CardRows {
            Repeater {
                model: ScriptModel {
                    values: GamesService.ranked.slice(0, 3)
                }

                CardFact {
                    required property var modelData

                    beside: true
                    icon: modelData.icon
                    iconColor: GamesService.tintOf(modelData.id)
                    name: modelData.name
                    value: modelData.unit === "seconds" ? GamesService.bestText(modelData.id)
                        : `${GamesService.bestText(modelData.id)} ${Tr.t(modelData.unit)}`
                }
            }

            JoinedRow {
                width: parent.width
                icon: "play"
                title: Tr.t("Play")
                active: true
                onClicked: ModuleService.requestPanel("games")

                Icon {
                    name: "right"
                    size: Theme.iconMedium
                    color: Theme.textMuted
                }
            }
        }
    }
}
