// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L O A D   B A R                                                        │
// │   how full something is · a pill filling from the left                   │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../theme"

Rectangle {
    id: root

    property real fraction: 0
    property color fill: Theme.accentFill

    radius: height / 2
    color: Theme.surfaceRaisedIn(QsWindow.window)

    Rectangle {
        // The share moves and not the width, which grows with the panel.
        property real share: Math.min(1, root.fraction)

        width: share > 0 ? Math.max(height, parent.width * share) : 0
        height: parent.height
        radius: parent.radius
        color: root.fill

        Behavior on share { Fade {} }
        Behavior on color { ColorAnimation { duration: Theme.durationFast } }
    }
}
