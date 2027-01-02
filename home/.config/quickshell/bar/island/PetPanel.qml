// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P E T   P A N E L                                                      │
// │   pet panel · the pet that is out and its family                         │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// The pet: the creature that is out, fed, played with and named, and under it
// the family, where another is brought out. The module's detail is this too.
Item {
    id: root

    signal closed()

    Component.onCompleted: PetService.subscribe()
    Component.onDestruction: PetService.release()

    Column {
        anchors.fill: parent
        spacing: Theme.panelGap

        Rise {
            order: 0
            width: root.width
            height: PetService.heroHeight

            Card {
                anchors.fill: parent
                padding: 0

                PetFace {
                    id: face

                    x: 22
                    anchors.verticalCenter: parent.verticalCenter
                    size: 112
                    lively: true
                    bobs: true
                }

                Column {
                    anchors.left: face.right
                    anchors.leftMargin: 24
                    anchors.right: parent.right
                    anchors.rightMargin: 18
                    anchors.verticalCenter: parent.verticalCenter

                    // The name is edited in place. An egg has none and says so.
                    Item {
                        width: parent.width
                        height: 34

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: !PetService.hatched
                            text: Tr.t("Egg")
                            font: named.font
                            color: Theme.text
                        }

                        TextInput {
                            id: named

                            // What Escape goes back to.
                            property string before: ""

                            anchors.left: parent.left
                            anchors.right: pencil.left
                            anchors.rightMargin: 6
                            anchors.verticalCenter: parent.verticalCenter
                            visible: PetService.hatched
                            text: PetService.name
                            maximumLength: 24
                            font.family: Theme.fontDisplay
                            font.pixelSize: Theme.fontSizeTitle
                            font.weight: Font.DemiBold
                            color: Theme.text
                            selectByMouse: true
                            selectionColor: Theme.accentFill
                            selectedTextColor: Theme.accentOn
                            clip: true

                            onActiveFocusChanged: if (named.activeFocus) named.before = PetService.name
                            onTextEdited: PetService.rename(named.text)
                            onAccepted: named.focus = false
                            Keys.onEscapePressed: {
                                PetService.rename(named.before)
                                named.text = Qt.binding(() => PetService.name)
                                named.focus = false
                            }

                            // Unnamed, the species as a greyed placeholder.
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: named.text === ""
                                textFormat: Text.PlainText
                                text: PetService.speciesInfo.label
                                font: named.font
                                color: named.activeFocus ? Theme.textFaint : Theme.text
                            }

                            HoverHandler { cursorShape: Qt.IBeamCursor }
                        }

                        IconButton {
                            id: pencil

                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            visible: PetService.hatched
                            icon: "pencil"
                            iconColor: named.activeFocus ? Theme.accentInk : Theme.textMuted
                            onClicked: {
                                named.forceActiveFocus()
                                named.selectAll()
                            }
                        }
                    }

                    Text {
                        width: parent.width
                        textFormat: Text.PlainText
                        text: PetService.statusLine
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeRegular
                        font.features: ({ "tnum": 1 })
                        color: Theme.textMuted
                    }

                    Item {
                        visible: PetService.hatched
                        width: 1
                        height: 16
                    }

                    // How far to the next level.
                    UsageBar {
                        visible: PetService.hatched
                        width: parent.width
                        progress: PetService.progress
                        fillColor: face.coat
                    }
                }
            }
        }

        Rise {
            order: 1
            width: root.width
            height: Theme.controlHeight

            PetCare { width: root.width }
        }

        PetFamily {
            width: root.width
            height: PetService.familyHeight
            order: 2
        }
    }
}
