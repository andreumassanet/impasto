// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L O C K   S C E N E                                                    │
// │   the lock screen as it would come up now                                │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// The lock at rest, whole, with what plays at its foot and its words where the
// lock puts them, drawn as lines.
Item {
    id: root

    readonly property bool playing: SettingsService.lockMusic !== "off"
    readonly property bool sung: SettingsService.lockMusic === "lyrics" && SettingsService.lyrics

    LockGround {
        id: ground

        anchors.fill: parent
        clock: SettingsService.lockClock
        whole: true
        covered: root.playing && SettingsService.lockCover && LyricsService.song && MediaService.artUrl !== ""
        ceiling: 12
        floor: root.playing ? player.y - 8 : root.height - 12
        words: root.sung ? verses : null
    }

    Component {
        id: verses

        Item {
            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                spacing: 5

                Repeater {
                    // How long each line is, and how lit: the third is sung.
                    model: [[0.46, 0.25], [0.62, 0.25], [0.54, 1], [0.7, 0.5], [0.4, 0.5]]

                    Rectangle {
                        required property var modelData

                        x: ground.aside ? 0 : (parent.width - width) / 2
                        width: modelData[0] * Math.min(parent.width, 260)
                        height: 4
                        radius: height / 2
                        color: Theme.text
                        opacity: modelData[1]
                    }
                }
            }
        }
    }

    Rectangle {
        id: player

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 6
        visible: root.playing
        width: 116
        height: 24
        radius: 9
        color: Theme.island

        Rectangle {
            id: tile

            x: 4
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16
            radius: width * Theme.pictureCorner
            color: Theme.accentFill

            Icon { anchors.centerIn: parent; name: "music"; size: 10; color: Theme.accentOn }

            // Clips its own picture to the cover's shape.
            CoverArt { anchors.fill: parent; visible: MediaService.artUrl !== "" }
        }

        Column {
            anchors.left: tile.right
            anchors.leftMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3

            Repeater {
                model: [[50, 1], [32, 0.4]]

                Rectangle {
                    required property var modelData

                    width: modelData[0]
                    height: 3
                    radius: 1.5
                    color: Theme.text
                    opacity: modelData[1]
                }
            }
        }

        Icon {
            anchors.right: parent.right
            anchors.rightMargin: 7
            anchors.verticalCenter: parent.verticalCenter
            name: "play"
            size: 11
        }
    }
}
