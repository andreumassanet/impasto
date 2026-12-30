// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   T I C K                                                                │
// │   checkbox · empty until checked, then filled with a check               │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../theme"

// Takes the press on the box itself, so the row under it does not open too.
Item {
    id: root

    property bool checked: false
    property int size: 22
    property color line: Theme.textFaint
    property color fill: Theme.accentFill
    property color mark: Theme.accentOn

    signal toggled()

    implicitWidth: root.size
    implicitHeight: root.size

    Rectangle {
        anchors.centerIn: parent
        width: root.size
        height: root.size
        radius: Math.round(root.size * 0.32)
        color: root.checked ? root.fill : Qt.alpha(root.fill, 0)
        border.width: root.checked ? 0 : 1.5
        border.color: root.line
        scale: tap.pressed ? Theme.pressed : 1

        Behavior on color { ColorAnimation { duration: Theme.durationFast } }
        Behavior on scale { Move { duration: Theme.durationMedium } }

        Icon {
            anchors.centerIn: parent
            name: "check"
            size: Math.round(root.size * 0.7)
            color: root.mark
            opacity: root.checked ? 1 : 0

            Behavior on opacity { Fade {} }
        }
    }

    HoverHandler { cursorShape: Qt.PointingHandCursor }

    TapHandler {
        id: tap

        gesturePolicy: TapHandler.ReleaseWithinBounds
        onTapped: root.toggled()
    }
}
