// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   R O U N D B U T T O N                                                  │
// │   the one round button · a circle at rest, squared and painted when on   │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../theme"

// Every icon-only button in the shell. `quiet` has no ground until hovered.
Item {
    id: root

    property string icon: ""
    property int size: Theme.controlHeight
    property int iconSize: Math.round(root.size * 0.5)
    property bool active: false
    property bool available: true
    property bool quiet: false
    property bool off: false
    property real level: -1
    property color ground: Theme.surfaceIn(QsWindow.window)
    property color fill: Theme.accentFill
    property color iconColor: root.active ? Theme.accentOn : Theme.text
    readonly property alias hovered: mouse.containsMouse

    signal clicked()

    implicitWidth: root.size
    implicitHeight: root.size
    opacity: root.available ? 1 : Theme.disabled

    Rectangle {
        id: shape

        anchors.fill: parent
        // The way from round to square, so that being given a size moves nothing.
        property real squared: root.active ? 1 : 0

        radius: height / 2 + (Math.round(height * 0.32) - height / 2) * squared
        color: root.active ? root.fill
            : mouse.containsMouse ? Theme.surfaceHoverIn(QsWindow.window)
            : root.quiet ? Qt.alpha(root.ground, 0) : root.ground
        scale: mouse.pressed ? Theme.pressed : 1

        Behavior on squared { Move {} }
        Behavior on scale { Move { duration: Theme.durationMedium } }
        Behavior on color { ColorAnimation { duration: Theme.durationFast } }

        Icon {
            anchors.centerIn: parent
            name: root.icon
            size: root.iconSize
            active: root.active
            color: root.iconColor

            Binding on off { when: root.off; value: true }
            Binding on level { when: root.level >= 0; value: root.level }
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        enabled: root.available
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
