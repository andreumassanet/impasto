// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   N O T E S   M O D U L E                                                │
// │   notes · recent notes when open                                         │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../../theme"
import "../../services"
import "../../components"

// The latest notes, a row each, and buttons for a new one and the deck; a row
// opens its note. Editing needs the keyboard, so it happens in the panel.
Item {
    id: root

    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

    readonly property int count: NotesService.count

    function openOn(key: string): void {
        NotesService.open(key)
        ModuleService.requestPanel("notes")
    }

    ModuleCard {
        id: card

        reading: false
        title: root.count === 0 ? "" : root.count === 1 ? Tr.t("1 note") : Tr.t("%1 notes").arg(root.count)

        actions: [
            RoundButton {
                icon: "plus"
                onClicked: {
                    NotesService.create()
                    ModuleService.requestPanel("notes")
                }
            },
            RoundButton {
                icon: "grid"
                onClicked: root.openOn("")
            }
        ]

        CardRows {
            CardFact {
                visible: root.count === 0
                icon: "note"
                name: Tr.t("Nothing written down yet")
            }

            // The last three, most recently edited first.
            Repeater {
                model: ScriptModel {
                    values: NotesService.live.slice(0, 3)
                    objectProp: "key"
                }

                JoinedRow {
                    id: row

                    required property var modelData

                    width: parent.width
                    icon: "note"
                    iconColor: NotesService.tintColor(row.modelData.tint)
                    title: NotesService.titleOf(row.modelData)
                    onClicked: root.openOn(row.modelData.key)

                    Text {
                        textFormat: Text.PlainText
                        text: NotesService.ageOf(row.modelData.edited)
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.features: ({ "tnum": 1 })
                        color: Theme.textMuted
                    }
                }
            }
        }
    }
}
