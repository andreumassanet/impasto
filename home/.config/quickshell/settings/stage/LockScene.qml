// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L O C K   S C E N E                                                    │
// │   the lock screen as it would come up now                                │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Effects

import "../../theme"
import "../../services"
import "../../components"
import "../../lock"

// The lock's own clock over what it would blur, by as much as it would, with
// what is playing beside it.
Item {
    id: root

    readonly property string ground: SettingsService.lockMusicGround
    readonly property bool playing: SettingsService.lockMusic !== "off"
    readonly property real zoom: Math.min(0.2, root.height / 900)

    Item {
        id: behind

        anchors.fill: parent
        visible: false
        layer.enabled: true

        Loader {
            anchors.fill: parent
            sourceComponent: root.ground === "cover" && MediaService.artUrl !== "" ? cover
                : root.ground === "wallpaper" ? paper : desk
        }
    }

    Component { id: paper; Wallpaper {} }

    Component {
        id: cover

        Image {
            source: MediaService.artUrl
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: 96
        }
    }

    Component {
        id: desk

        Item {
            WindowsPreview {
                width: parent.width / 0.72
                height: parent.height / 0.72
                scale: 0.72
                transformOrigin: Item.TopLeft
            }
        }
    }

    MultiEffect {
        anchors.fill: parent
        source: behind
        autoPaddingEnabled: false
        blurEnabled: true
        blur: 1
        // The stage is a smaller screen, so the same blur reaches less far.
        blurMax: Math.max(2, SettingsService.lockBlur * 0.6)
        brightness: -0.05
    }

    Row {
        id: middle

        anchors.centerIn: parent
        anchors.verticalCenterOffset: -10
        spacing: 26

        Item {
            anchors.verticalCenter: parent.verticalCenter
            width: clock.implicitWidth * root.zoom
            height: clock.implicitHeight * root.zoom

            LockClock {
                id: clock

                anchors.centerIn: parent
                scale: root.zoom
            }
        }

        Row {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.playing
            spacing: 14

            Rectangle {
                width: 56
                height: 56
                radius: width * Theme.pictureCorner
                color: Theme.accentFill

                Icon { anchors.centerIn: parent; name: "music"; size: Theme.iconHuge; color: Theme.accentOn }

                // Clips its own picture to the cover's shape.
                CoverArt { anchors.fill: parent; visible: MediaService.artUrl !== "" }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                visible: SettingsService.lockMusic === "lyrics"
                spacing: 9

                Repeater {
                    model: [[90, 0.35], [130, 1], [104, 0.35]]

                    Rectangle {
                        required property var modelData

                        width: modelData[0]
                        height: 6
                        radius: 3
                        color: Theme.text
                        opacity: modelData[1]
                    }
                }
            }
        }
    }

    // To judge how text on it reads at this blur.
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 10
        width: hint.implicitWidth + 32
        height: 28
        radius: height / 2
        color: Theme.island

        Text {
            id: hint

            anchors.centerIn: parent
            text: Tr.t("Type to unlock")
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeLabel
            color: Theme.textMuted
        }
    }
}
