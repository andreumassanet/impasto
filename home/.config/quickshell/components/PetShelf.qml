// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P E T   S H E L F                                                      │
// │   pet shelf · one slot per species                                       │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../theme"
import "../services"

// The collection in one line, for a card with no room for `PetFamily`: a round
// slot per species across the width, an egg in it until it is found. Pressing
// a sleeping pet brings it out.
Row {
    id: root

    readonly property int count: PetService.species.length
    readonly property int slot: Math.floor((root.width - (root.count - 1) * root.spacing) / root.count)

    height: root.slot
    spacing: Theme.panelGap

    Repeater {
        model: root.count

        Rectangle {
            id: slot

            required property int index

            readonly property bool filled: slot.index < PetService.family.length
            readonly property bool out: slot.index === PetService.activeIndex

            width: root.slot
            height: root.slot
            radius: width / 2
            // The one that is out on the accent's tint, the sleepers on a
            // control's fill, and the ones still to come barely there.
            color: slot.out ? Theme.accentTint
                : slot.filled ? (press.containsMouse ? Theme.surfaceRaisedIn(QsWindow.window)
                    : Theme.surfaceHoverIn(QsWindow.window))
                : Qt.alpha(Theme.surfaceHoverIn(QsWindow.window),
                    Theme.surfaceHoverIn(QsWindow.window).a * Theme.disabled)

            Behavior on color { ColorAnimation { duration: Theme.durationFast } }

            PetFace {
                anchors.centerIn: parent
                visible: slot.filled
                size: Math.round(root.slot * 0.7)
                record: PetService.recordAt(slot.index)
                mood: PetService.moodAt(slot.index)
            }

            Icon {
                anchors.centerIn: parent
                visible: !slot.filled
                name: "egg"
                size: Theme.iconLarge
                color: Theme.textFaint
            }

            MouseArea {
                id: press

                anchors.fill: parent
                enabled: slot.filled && !slot.out
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: PetService.bringOut(slot.index)
            }
        }
    }
}
