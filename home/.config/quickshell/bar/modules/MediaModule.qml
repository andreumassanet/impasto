// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   M E D I A   M O D U L E                                                │
// │   media · the artwork in a ring that follows the audio                   │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell
import Quickshell.Widgets

import "../../theme"
import "../../services"
import "../../components"

// The chip announces playback: the artwork inside a ring that follows the
// audio, from cava, and stops on silence. There is no detail: the piece opens
// the player's panel (`Bar.activate`).
Item {
    id: root

    property bool compact: false

    implicitWidth: holder.implicitWidth
    implicitHeight: holder.implicitHeight

    Component.onCompleted: {
        MediaService.subscribe()
        CavaService.subscribe()
    }
    Component.onDestruction: {
        MediaService.release()
        CavaService.release()
    }

    Loader {
        id: holder
        anchors.fill: parent
        sourceComponent: root.compact ? chip : null
    }

    // ── CHIP ────────────────────────────────────────────────────────────────

    // Ring face: the artwork as a disc inside a ring driven by loudness. The
    // title is the figure, drawn by `ChipFace`.
    Component {
        id: chip

        Item {
            id: chipRoot

            readonly property real artSize: Math.round(Theme.capsuleHeight * 0.62)

            Item {
                id: mark

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.capsuleHeight
                height: Theme.capsuleHeight

                RingIndicator {
                    anchors.fill: parent
                    thickness: 2.5
                    progress: MediaService.playing ? CavaService.level : 0
                    trackColor: Theme.indicatorDim
                    // White: loudness has no level worth colouring, unlike
                    // charge or a countdown.
                    fillColor: Theme.indicator
                    // Short enough to track the audio.
                    sweepDuration: 90
                }

                // ClippingRectangle, because `clip` is rectangular and would
                // square the artwork's corners.
                ClippingRectangle {
                    anchors.centerIn: parent
                    width: chipRoot.artSize
                    height: chipRoot.artSize
                    radius: width / 2
                    // None behind a picture: a player may send its logo on transparency.
                    color: chipArt.visible ? "transparent" : Theme.surfaceHoverIn(QsWindow.window)

                    Image {
                        id: chipArt
                        anchors.fill: parent
                        source: MediaService.artUrl
                        visible: source != "" && status === Image.Ready
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize.width: 44
                        sourceSize.height: 44
                    }

                    Icon {
                        anchors.centerIn: parent
                        visible: !chipArt.visible
                        name: "music"
                        size: Math.round(chipRoot.artSize * 0.72)
                        active: true
                        color: Theme.indicator
                    }
                }
            }
        }
    }
}
