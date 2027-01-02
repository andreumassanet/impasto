// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P E T   C A R E                                                        │
// │   feed it and play with it                                               │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../theme"
import "../services"

// The two things done for the pet that is out, or that each is done for now.
Row {
    id: root

    // On a card rather than on the island's ground.
    property bool onCard: false

    spacing: Theme.panelGap

    component Care: Rectangle {
        id: care

        property string icon: ""
        property string label: ""
        property bool available: true

        signal clicked()

        width: (root.width - root.spacing) / 2
        height: Theme.controlHeight
        radius: height / 2
        color: !care.available
                ? (root.onCard ? Theme.surfaceHoverIn(QsWindow.window) : Theme.surfaceIn(QsWindow.window))
            : press.containsMouse ? Theme.accentTintHigh : Theme.accentTint
        scale: press.pressed ? Theme.pressed : 1

        Behavior on color { ColorAnimation { duration: Theme.durationFast } }
        Behavior on scale { Move { duration: Theme.durationMedium } }

        Row {
            anchors.centerIn: parent
            spacing: 8
            opacity: care.available ? 1 : Theme.disabled

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                name: care.available ? care.icon : "check"
                size: Theme.iconMedium
                active: care.available
                color: care.available ? Theme.accentInk : Theme.text
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: care.label
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeRegular
                font.weight: Font.DemiBold
                color: Theme.text
            }
        }

        MouseArea {
            id: press

            anchors.fill: parent
            enabled: care.available
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: care.clicked()
        }
    }

    Care {
        icon: "bowl"
        label: Tr.t(PetService.canFeed ? "Feed" : "Fed")
        available: PetService.canFeed
        onClicked: PetService.feed()
    }

    Care {
        icon: "ball"
        label: Tr.t(PetService.canPlay ? "Play" : "Played")
        available: PetService.canPlay
        onClicked: PetService.play()
    }
}
