// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S E T T I N G   C O L O U R S                                          │
// │   the palette's colour, or one of the fixed ones                         │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../theme"

// The palette's accent, which follows the wallpaper, then the fixed colours
// (`Theme.fixedColours`). `current` is "palette" or a colour's id.
Row {
    id: root

    property string current: "palette"

    signal chosen(string id)

    spacing: 6

    PillButton {
        text: Tr.t("Palette")
        icon: "palette"
        active: root.current === "palette"
        onClicked: root.chosen("palette")
    }

    Repeater {
        model: Theme.fixedColours

        Rectangle {
            id: swatch

            required property var modelData
            readonly property bool taken: root.current === swatch.modelData.id

            width: Theme.controlSmall
            height: width
            radius: width / 2
            // A ring round it: black would be a hole in the card.
            color: mouse.containsMouse ? Theme.surfaceRaisedIn(QsWindow.window)
                : Theme.surfaceHoverIn(QsWindow.window)
            scale: mouse.pressed ? Theme.pressed : 1

            Behavior on color { ColorAnimation { duration: Theme.durationFast } }
            Behavior on scale { Move { duration: Theme.durationMedium } }

            Rectangle {
                anchors.fill: parent
                anchors.margins: 2
                radius: width / 2
                color: swatch.modelData.id
            }

            Icon {
                anchors.centerIn: parent
                visible: swatch.taken
                name: "check"
                size: Theme.iconSmall
                color: Qt.color(swatch.modelData.id).hslLightness > 0.7 ? Theme.island : Theme.scrimText
            }

            MouseArea {
                id: mouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.chosen(swatch.modelData.id)
            }
        }
    }
}
