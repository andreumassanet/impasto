// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   V I N Y L                                                              │
// │   a record with the cover on its label                                   │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell.Widgets

import "../../theme"
import "../../services"
import "../../components"

// Turns while the music plays and stops where it was. A RotationAnimator runs
// on the render thread, and only while the record is on screen.
Item {
    id: root

    property var ink: DesktopService.inkFor(null)
    property bool playing: MediaService.playing

    height: root.width

    // Where it stopped, to go on from there.
    property real rest: 0

    Item {
        id: disc

        anchors.fill: parent

        RotationAnimator on rotation {
            running: root.playing && root.visible && root.enabled && Theme.lively && Theme.motion > 0
            onRunningChanged: if (!running) root.rest = disc.rotation % 360
            from: root.rest
            to: root.rest + 360
            duration: 9000
            loops: Animation.Infinite
        }

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: Theme.islandSurface
        }

        Repeater {
            model: 7

            Rectangle {
                required property int index

                anchors.centerIn: parent
                width: root.width * (0.965 - index * 0.066)
                height: width
                radius: width / 2
                color: "transparent"
                border.width: 1
                border.color: Theme.vinylGroove
            }
        }

        ClippingRectangle {
            anchors.centerIn: parent
            width: Math.round(root.width * 0.46)
            height: width
            radius: width / 2
            color: sleeve.shown ? "transparent" : root.ink.raised

            Image {
                id: sleeve

                readonly property bool shown: String(source) !== "" && status === Image.Ready

                anchors.fill: parent
                source: MediaService.artUrl
                visible: shown
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize: Qt.size(300, 300)
            }

            Icon {
                anchors.centerIn: parent
                visible: !sleeve.shown
                name: "music"
                size: Math.round(parent.width * 0.42)
                active: true
                color: root.ink.accent
            }
        }

        Rectangle {
            anchors.centerIn: parent
            visible: sleeve.shown
            width: root.width * 0.06
            height: width
            radius: width / 2
            color: root.ink.ground
        }
    }
}
