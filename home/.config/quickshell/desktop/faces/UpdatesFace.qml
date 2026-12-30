// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   U P D A T E S   F A C E                                                │
// │   the pending packages · how many, or which                              │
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

    readonly property bool known: UpdatesService.available || UpdatesService.checking
    readonly property bool none: UpdatesService.count === 0
    readonly property bool listed: root.variant === "list" && root.known && !root.none
    readonly property string note: UpdatesService.checking ? Tr.t("checking")
        : root.none ? Tr.t("up to date") : UpdatesService.count === 1 ? Tr.t("update pending") : Tr.t("updates pending")

    title: root.known && (!root.none || UpdatesService.checking) ? Tr.t("Updates") : ""
    icon: "package"
    aside: root.small ? "" : UpdatesService.age

    Loader {
        anchors.fill: parent
        sourceComponent: root.title === "" ? clear : root.listed ? list : count
    }

    // Nothing to do is an answer as good as any, and looks like one.
    Component {
        id: clear

        Empty {
            ink: root.ink
            icon: root.known ? "check" : "package"
            title: root.known ? Tr.t("Up to date") : Tr.t("Updates")
            note: root.known ? UpdatesService.age : Tr.t("cannot check")
        }
    }

    component Package: Item {
        id: line

        required property var modelData
        property bool versioned: false

        height: root.scaled(26)

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 8
            height: 8
            radius: 4
            color: line.modelData.source === "aur" ? root.ink.warm : root.ink.accent
        }

        Words {
            x: 18
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - x - (to.visible ? to.width + 10 : 0)
            text: line.modelData.name ?? ""
            color: root.ink.text
        }

        Words {
            id: to

            visible: line.versioned && text !== ""
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, line.width * 0.4)
            text: line.modelData.to ?? ""
            font.pixelSize: Theme.fontSizeLabel
            color: root.ink.faint
        }
    }

    component Packages: Item {
        id: packages

        property int most: 4

        readonly property var rows: UpdatesService.updates.length > 0 ? UpdatesService.updates
            : UpdatesService.packages.map(name => ({ name: name }))
        readonly property int fits: Math.max(1, Math.floor(packages.height / root.scaled(26)))
        readonly property int shown: packages.rows.length > packages.fits ? packages.fits - 1 : packages.rows.length

        Column {
            width: parent.width

            Repeater {
                model: ScriptModel {
                    values: packages.rows.slice(0, packages.shown)
                }

                Package {
                    width: packages.width
                    versioned: !root.small
                }
            }

            Words {
                visible: packages.rows.length > packages.shown
                height: root.scaled(26)
                verticalAlignment: Text.AlignVCenter
                leftPadding: 18
                text: Tr.t("and %1 more").arg(UpdatesService.count - packages.shown)
                color: root.ink.muted
            }
        }
    }

    Component {
        id: count

        Item {
            Reading {
                id: figure

                x: root.pad - 2
                y: root.small ? root.body + 4 : root.body - 2
                width: Math.min(implicitWidth, root.side - 2 * root.pad)
                size: root.scaled(84)
                text: `${UpdatesService.count}`
                color: root.none ? root.ink.muted : root.ink.text
            }

            Words {
                x: root.pad
                y: parent.height - height - root.pad + 1
                width: root.side - 2 * root.pad
                text: root.note
                font.pixelSize: Theme.fontSizeRegular
                color: root.ink.muted
            }

            Packages {
                visible: root.wide
                x: root.half - 10
                y: root.body + 4
                width: parent.width - x - root.pad
                height: parent.height - y - root.pad + 4
            }
        }
    }

    Component {
        id: list

        Item {
            Packages {
                x: root.pad
                y: root.body + 2
                width: parent.width - 2 * root.pad
                height: parent.height - y - root.pad + 6
            }
        }
    }
}
