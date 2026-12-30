// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P L A Y   B U T T O N                                                  │
// │   play and pause, on a solid disc                                        │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

Rectangle {
    id: root

    property var ink: DesktopService.inkFor(null)
    property color ground: root.ink.text
    property color mark: root.ink.ground

    width: 42
    height: root.width
    radius: width / 2
    color: root.ground
    opacity: MediaService.available ? 1 : Theme.disabled
    scale: mouse.pressed ? Theme.pressed : 1

    Behavior on scale { Move { duration: Theme.durationMedium } }

    Icon {
        anchors.centerIn: parent
        name: MediaService.playing ? "pause" : "play"
        size: Math.round(root.width * 0.52)
        active: true
        color: root.mark
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        enabled: MediaService.available
        cursorShape: Qt.PointingHandCursor
        onClicked: MediaService.toggle()
    }
}
