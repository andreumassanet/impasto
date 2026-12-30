// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   G A M E S   F A C E                                                    │
// │   the arcade · the last one played, or the ones played most              │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// A game pressed opens in the island.
WidgetFace {
    id: root

    readonly property var last: GamesService.entry(GamesService.lastPlayed)

    function play(id: string): void {
        GamesService.open(id)
        ModuleService.requestPanel("games")
    }

    Loader {
        anchors.fill: parent
        sourceComponent: root.variant === "shelf" ? shelf : root.last ? best : none
    }

    Component {
        id: none

        Empty {
            ink: root.ink
            icon: "game"
            title: Tr.t("Games")
            note: Tr.t("nothing played yet")
            action: Tr.t("Play")
            onChosen: ModuleService.requestPanel("games")
        }
    }

    component Tile: Rectangle {
        id: tile

        property string game: ""

        readonly property color tint: GamesService.tintOf(tile.game)

        height: width
        radius: width * 0.3
        color: Qt.alpha(tile.tint, 0.2)
        scale: press.pressed ? Theme.pressed : 1

        Behavior on scale { Move { duration: Theme.durationMedium } }

        Icon {
            anchors.centerIn: parent
            name: GamesService.entry(tile.game)?.icon ?? "game"
            size: Math.round(parent.width * 0.52)
            active: true
            color: tile.tint
        }

        MouseArea {
            id: press

            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.play(tile.game)
        }
    }

    Component {
        id: best

        Item {
            Tile {
                id: tile

                x: root.small ? root.pad : 22
                y: root.small ? root.pad : 22
                width: root.small ? root.scaled(64) : parent.height - 44
                game: root.last.id
            }

            Reading {
                visible: root.small
                x: root.pad - 1
                y: tile.y + tile.height + root.scaled(8)
                width: Math.min(implicitWidth, parent.width - 2 * root.pad)
                size: root.scaled(42)
                text: GamesService.bestText(root.last.id)
                color: root.ink.text
            }

            Words {
                visible: root.small
                x: root.pad
                y: parent.height - height - root.pad + 2
                width: parent.width - 2 * root.pad
                text: `${root.last.name} · ${Tr.t("best")}`
                color: root.ink.muted
            }

            Column {
                visible: root.wide
                x: root.half + 8
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - x - root.pad
                spacing: 0

                Words {
                    width: parent.width
                    text: root.last.name
                    font.pixelSize: Theme.fontSizeLarge
                    font.weight: Font.DemiBold
                    color: root.ink.text
                }

                Reading {
                    width: Math.min(implicitWidth, parent.width)
                    size: root.scaled(48)
                    text: GamesService.bestText(root.last.id)
                    color: root.ink.text
                }

                Words {
                    width: parent.width
                    text: Tr.t("best")
                    color: root.ink.muted
                }

                Item { width: 1; height: 12 }

                PillButton {
                    text: Tr.t("Play")
                    icon: "play"
                    active: true
                    onClicked: root.play(root.last.id)
                }
            }
        }
    }

    Component {
        id: shelf

        Item {
            Grid {
                id: tiles

                readonly property int across: root.small ? 2 : 4
                readonly property int side: root.small ? Math.round((root.width - 32 - 12) / 2)
                    : Math.min(root.scaled(82), Math.round((root.width - 2 * root.pad - 3 * 16) / 4))

                x: (parent.width - width) / 2
                y: (parent.height - height) / 2
                columns: tiles.across
                spacing: root.small ? 12 : 16

                Repeater {
                    model: GamesService.recent.slice(0, 4)

                    Item {
                        id: place

                        required property var modelData

                        width: tiles.side
                        height: tiles.side + (root.small ? 0 : 48)

                        Tile {
                            width: tiles.side
                            game: place.modelData.id
                        }

                        Words {
                            visible: root.wide
                            y: tiles.side + 9
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: place.modelData.name
                            font.pixelSize: Theme.fontSizeLabel
                            color: root.ink.muted
                        }

                        Words {
                            visible: root.wide
                            y: tiles.side + 27
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: GamesService.played(place.modelData.id) ? GamesService.bestText(place.modelData.id)
                                : Tr.tIn("games", "New")
                            font.pixelSize: Theme.fontSizeRegular
                            font.weight: Font.DemiBold
                            color: root.ink.text
                        }
                    }
                }
            }
        }
    }
}
