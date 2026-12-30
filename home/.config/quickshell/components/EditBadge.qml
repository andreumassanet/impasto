// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   E D I T   B A D G E                                                    │
// │   the minus in the corner of what is being arranged                      │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../theme"

// On the top left corner of a widget, a block or a button while it is
// arranged: a click takes it off. Shown all along, so there is nothing to find.
Rectangle {
    id: root

    property int size: 24

    signal clicked()

    x: -Math.round(root.size / 3)
    y: -Math.round(root.size / 3)
    z: 3
    width: root.size
    height: root.size
    radius: width / 2
    color: hover.hovered ? Theme.redFill : Theme.islandRaised

    Behavior on color { ColorAnimation { duration: Theme.durationFast } }

    Icon {
        anchors.centerIn: parent
        name: "minus"
        size: Math.round(root.size * 0.62)
        color: hover.hovered ? Theme.accentOn : Theme.text
    }

    HoverHandler {
        id: hover

        cursorShape: Qt.PointingHandCursor
    }

    // Exclusive from the press, or it starts a drag of what it is on.
    TapHandler {
        gesturePolicy: TapHandler.ReleaseWithinBounds
        onTapped: root.clicked()
    }
}
