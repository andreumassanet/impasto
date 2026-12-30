// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   U S A G E   B A R                                                      │
// │   a track and how much of it has gone                                    │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import Quickshell
import "../theme"

// A thin horizontal gauge: a fraction and a colour. The fill keeps rounded
// ends even when empty.
Rectangle {
    id: root

    property real progress: 0
    property color fillColor: Theme.accentFill
    property color trackColor: Theme.surfaceRaisedIn(QsWindow.window)

    readonly property real clamped: Math.max(0, Math.min(1, root.progress))

    implicitWidth: 120
    implicitHeight: 6
    radius: height / 2
    color: root.trackColor

    Rectangle {
        // The share moves and not the width, which grows with the panel.
        property real share: root.clamped

        height: parent.height
        // Never narrower than it is tall, so the end stays round.
        width: share <= 0 ? 0 : Math.max(parent.height, parent.width * share)
        radius: height / 2
        color: root.fillColor

        Behavior on share { Fade {} }
        Behavior on color { ColorAnimation { duration: Theme.durationMedium } }
    }
}
