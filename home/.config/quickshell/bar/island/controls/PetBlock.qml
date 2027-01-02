// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P E T   B L O C K                                                      │
// │   pet block · feed and play                                              │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../../theme"
import "../../../services"
import "../../../components"

// The pet, how it is, and feeding and playing; three rows tall adds the
// family. The pet opens its panel.
Card {
    id: root

    property int rows: 2

    signal panelRequested(string panel)

    Presence { service: PetService }

    Item {
        id: top

        width: parent.width
        height: 52

        PetFace {
            id: face

            anchors.verticalCenter: parent.verticalCenter
            size: 56
            lively: true
            scale: door.containsMouse ? 1.08 : 1

            Behavior on scale { Move { duration: Theme.durationMedium } }
        }

        Column {
            anchors.left: face.right
            anchors.leftMargin: 14
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
                width: parent.width
                textFormat: Text.PlainText
                text: PetService.titleOf(PetService.pet)
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeRegular
                font.weight: Font.DemiBold
                color: Theme.text
            }

            Text {
                width: parent.width
                textFormat: Text.PlainText
                text: PetService.statusLine
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeLabel
                font.features: ({ "tnum": 1 })
                color: Theme.textMuted
            }

            Item {
                visible: PetService.hatched
                width: 1
                height: 5
            }

            UsageBar {
                visible: PetService.hatched
                width: parent.width
                progress: PetService.progress
                fillColor: face.coat
            }
        }

        MouseArea {
            id: door

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.panelRequested("pet")
        }
    }

    PetCare {
        id: care

        onCard: true
        anchors.bottom: root.rows >= 3 ? shelf.top : parent.bottom
        anchors.bottomMargin: root.rows >= 3 ? 14 : 0
        width: parent.width
    }

    PetShelf {
        id: shelf

        anchors.bottom: parent.bottom
        width: parent.width
        visible: root.rows >= 3
    }
}
