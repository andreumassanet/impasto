// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P E T   F A M I L Y                                                    │
// │   pet family · a tile for each of the five, found or not                 │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../theme"
import "../services"

// The collection: a tile per species in the order found. A press brings that
// one out. After them the next egg, with how far off it is, and a bare one
// for each still to come.
Row {
    id: root

    spacing: Theme.panelGap

    // Where in the panel's arrival its first tile is.
    property int order: 0

    readonly property int count: PetService.species.length
    readonly property int tileWidth: Math.floor((root.width - (root.count - 1) * root.spacing) / root.count)

    Repeater {
        model: root.count

        Rise {
            id: rise

            required property int index

            readonly property var record: PetService.recordAt(rise.index)
            readonly property bool found: rise.record !== null
            readonly property bool egg: rise.found && rise.record.hatchedAt <= 0
            readonly property bool out: rise.index === PetService.activeIndex
            readonly property bool next: rise.index === PetService.family.length

            order: root.order + rise.index
            width: root.tileWidth
            height: root.height

            Rectangle {
                width: rise.width
                height: rise.height
                radius: Theme.radiusMedium
                color: rise.out ? Theme.accentTint
                    : press.containsMouse ? Theme.surfaceHoverIn(QsWindow.window)
                    : Theme.surfaceIn(QsWindow.window)
                scale: press.pressed ? Theme.pressed : 1

                Behavior on color { ColorAnimation { duration: Theme.durationFast } }
                Behavior on scale { Move { duration: Theme.durationMedium } }

                PetFace {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 14
                    visible: rise.found
                    size: 52
                    record: rise.record
                    mood: PetService.moodAt(rise.index)
                }

                Icon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 14 + (52 - height) / 2
                    visible: !rise.found
                    name: "egg"
                    size: 34
                    color: Theme.textFaint
                    opacity: rise.next ? 1 : Theme.disabled
                }

                Column {
                    x: 8
                    y: 74
                    width: parent.width - 16
                    visible: rise.found || rise.next
                    spacing: 1

                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        textFormat: Text.PlainText
                        text: rise.found ? PetService.titleOf(rise.record) : Tr.t("Next egg")
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: Font.DemiBold
                        color: rise.found ? Theme.text : Theme.textMuted
                    }

                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        textFormat: Text.PlainText
                        text: rise.egg ? Tr.tIn("pet", "New")
                            : rise.found ? Tr.t("Lv %1").arg(rise.record.level)
                            : PetService.levelsToNextEgg === 1 ? Tr.t("1 level")
                            : Tr.t("%1 levels").arg(PetService.levelsToNextEgg)
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLabel
                        font.features: ({ "tnum": 1 })
                        color: rise.out ? Theme.accentInk : rise.found ? Theme.textMuted : Theme.textFaint
                    }
                }

                MouseArea {
                    id: press

                    anchors.fill: parent
                    enabled: rise.found && !rise.out
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: PetService.bringOut(rise.index)
                }
            }
        }
    }
}
