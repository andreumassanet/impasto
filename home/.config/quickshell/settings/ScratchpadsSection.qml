// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S C R A T C H P A D S   S E C T I O N                                  │
// │   scratchpads · a special workspace, its key, icon and command           │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts
import Quickshell

import "../theme"
import "../services"
import "../components"

// A scratchpad is a special workspace with a name: its key shows or hides it,
// and starts its command on it first when it holds no window. They are stored
// in `overviewScratchpads`; `ShortcutService` writes them for Hyprland, and
// the overview shows each as a tile.
SettingsSection {
    id: root

    // Unused: this page has no parts, but `SettingsPanel` sets it on all pages.
    property string tab: ""

    readonly property var pads: Array.from(SettingsService.overviewScratchpads ?? [])

    function edit(index: int, field: string, value: string): void {
        const next = root.pads.map(pad => Object.assign({}, pad))
        next[index][field] = value
        SettingsService.set("overviewScratchpads", next)
    }

    // The one just added, which arrives open.
    property int fresh: -1

    function remove(index: int): void {
        SettingsService.set("overviewScratchpads", root.pads.filter((pad, at) => at !== index))
    }

    function add(): void {
        let number = root.pads.length + 1
        while (root.pads.some(pad => pad.name === `pad${number}`))
            number++
        const next = root.pads.map(pad => Object.assign({}, pad))
        root.fresh = next.length
        next.push({ name: `pad${number}`, label: `Scratchpad ${number}`, glyph: "󰐕",
                    keys: "", command: "" })
        SettingsService.set("overviewScratchpads", next)
    }

    // The name is what Hyprland calls the workspace (`special:NAME`), so only
    // letters, digits, - and _ are kept, and no two share one.
    function clean(text: string): string {
        return text.replace(/[^A-Za-z0-9_-]/g, "")
    }

    SettingGroup {
        SettingRow {
            label: Tr.t("A new scratchpad")
            reading: Tr.t("A workspace over the others, that a key shows and hides")

            PillButton {
                text: Tr.t("Add")
                icon: "plus"
                active: true
                onClicked: root.add()
            }
        }
    }

    // By their number: with the pads themselves as the model, every letter
    // typed in a field would build the field again.
    SettingGroup {
        visible: root.pads.length > 0

        Repeater {
            model: root.pads.length

            SettingFold {
                id: card

                required property int index
                readonly property var pad: root.pads[card.index] ?? ({})
                readonly property string combination: ShortcutService.spell(card.pad.keys ?? "")
                readonly property bool twice:
                    root.pads.some((pad, at) => at !== card.index && pad.name === card.pad.name)

                label: card.pad.label || card.pad.name || ""
                reading: card.twice ? Tr.t("Another one has this workspace name")
                    : card.pad.command || ""
                alarm: card.twice
                open: false

                Component.onCompleted: card.open = card.index === root.fresh

                lead: PadIcon {
                    value: card.pad.glyph ?? ""
                    size: 22
                    color: Theme.text
                }

                control: [
                    Repeater {
                        model: card.combination.split("+").map(part => part.trim()).filter(part => part !== "")

                        KeyCap {
                            required property string modelData

                            anchors.verticalCenter: parent.verticalCenter
                            label: modelData
                        }
                    },
                    Item { width: 8; height: 1 },
                    PillButton {
                        text: Tr.t("Open")
                        onClicked: HyprlandService.toggleScratchpad(card.pad.name, card.pad.command ?? "")
                    },
                    PillButton {
                        text: Tr.t("Remove")
                        icon: "trash"
                        confirm: true
                        onClicked: {
                            card.open = false
                            root.remove(card.index)
                        }
                    }
                ]

                SettingField {
                    label: Tr.t("Name")
                    value: card.pad.label ?? ""
                    placeholder: card.pad.name ?? ""
                    onEdited: value => root.edit(card.index, "label", value)
                }

                SettingField {
                    label: Tr.t("Icon")
                    reading: Tr.t("An application's name, an image's path or a glyph")
                    value: card.pad.glyph ?? ""
                    onEdited: value => root.edit(card.index, "glyph", value)
                }

                ShortcutRow {
                    Layout.minimumHeight: Theme.rowTall
                    label: "Key"
                    own: true
                    description: `Workspaces · Scratchpad ${card.pad.label || card.pad.name}`
                    current: card.combination
                    onApplied: combination => root.edit(card.index, "keys", combination)
                }

                SettingField {
                    label: Tr.t("Command")
                    reading: Tr.t("Started when it is empty; without one, send windows to it")
                    placeholder: Tr.t("An app or the path of a script")
                    value: card.pad.command ?? ""
                    onEdited: value => root.edit(card.index, "command", value)
                }

                SettingField {
                    label: Tr.t("Workspace name")
                    reading: Tr.t("What Hyprland calls it: letters, digits, - and _")
                    alarm: card.twice
                    value: card.pad.name ?? ""
                    placeholder: card.pad.name ?? ""
                    onEdited: value => {
                        const cleaned = root.clean(value)
                        if (cleaned !== "")
                            root.edit(card.index, "name", cleaned)
                    }
                }
            }
        }
    }
}
