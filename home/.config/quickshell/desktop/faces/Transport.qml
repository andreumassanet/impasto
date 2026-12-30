// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   T R A N S P O R T                                                      │
// │   back, play and next                                                    │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

Row {
    id: root

    property var ink: DesktopService.inkFor(null)
    property int size: 44
    property color color: root.ink.text

    component Skip: RoundButton {
        anchors.verticalCenter: parent.verticalCenter
        size: Math.round(root.size * 0.86)
        iconSize: Math.round(root.size * 0.5)
        quiet: true
        iconColor: root.color
    }

    Skip {
        icon: "prev"
        available: MediaService.canPrevious
        onClicked: MediaService.previous()
    }

    PlayButton {
        anchors.verticalCenter: parent.verticalCenter
        width: root.size
        ink: root.ink
    }

    Skip {
        icon: "next"
        available: MediaService.canNext
        onClicked: MediaService.next()
    }
}
