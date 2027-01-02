// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   G A M E S   B L O C K                                                  │
// │   arcade block · best scores and play                                    │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts
import Quickshell

import "../../../theme"
import "../../../services"
import "../../../components"

// Arcade block. One row: the mark, the last best and Play. Two rows: the last
// four games under it, each opened where it is pressed.
Card {
    id: root

    property int rows: 1

    padding: root.rows >= 2 ? 14 : 12

    signal panelRequested(string panel)

    readonly property string last: GamesService.lastPlayed
    readonly property var lastEntry: GamesService.entry(root.last)

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: root.rows < 2
            spacing: 12

            Icon {
                Layout.leftMargin: 2
                name: "game"
                size: Theme.iconLarge
                active: true
                color: Theme.accentInk
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    text: Tr.t("Games")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.DemiBold
                    color: Theme.text
                }

                Text {
                    Layout.fillWidth: true
                    textFormat: Text.PlainText
                    text: root.lastEntry
                        ? Tr.t("%1 · best %2").arg(root.lastEntry.name).arg(GamesService.bestText(root.last))
                        : Tr.t("Nothing played yet")
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeLabel
                    color: Theme.textMuted
                }
            }

            PillButton {
                text: Tr.t("Play")
                onClicked: root.panelRequested("games")
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.rows >= 2
            spacing: Theme.panelGap

            Repeater {
                model: ScriptModel {
                    values: GamesService.recent.slice(0, 4)
                }

                Rectangle {
                    id: tile

                    required property var modelData

                    readonly property color tint: GamesService.tintOf(tile.modelData.id)

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    // Equal shares, whatever each holds.
                    Layout.preferredWidth: 1
                    radius: Theme.radiusSmall
                    color: Qt.alpha(tile.tint, press.containsMouse ? 0.3 : 0.2)
                    scale: press.pressed ? Theme.pressed : 1

                    Behavior on color { ColorAnimation { duration: Theme.durationFast } }
                    Behavior on scale { Move { duration: Theme.durationMedium } }

                    Icon {
                        anchors.centerIn: parent
                        name: tile.modelData.icon
                        size: Theme.iconHuge
                        active: true
                        color: tile.tint
                    }

                    MouseArea {
                        id: press

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            GamesService.open(tile.modelData.id)
                            root.panelRequested("games")
                        }
                    }
                }
            }
        }
    }
}
