// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P I L L   B U T T O N                                                  │
// │   capsule action · fills with the accent when active                     │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../theme"

// Every button with words on it. `active` fills it with the accent: the one
// thing to do here, or a choice that is on.
Rectangle {
    id: root

    property string text: ""
    property string icon: ""
    property bool active: false
    property bool enabled: true
    // For what cannot be undone: red under the pointer.
    property bool warn: false
    // For what would throw something away: the first press asks, in red, and
    // the second within three seconds does it.
    property bool confirm: false
    property int horizontalPadding: 14

    signal clicked()

    property bool armed: false

    Timer {
        id: disarm

        interval: 3000
        onTriggered: root.armed = false
    }

    readonly property bool filled: root.active || root.armed
    readonly property color foreground: root.filled ? Theme.accentOn
        : root.warn && mouse.containsMouse ? Theme.red : Theme.text

    implicitHeight: Theme.controlSmall
    implicitWidth: layout.implicitWidth + root.horizontalPadding * 2
    radius: height / 2
    opacity: root.enabled ? 1 : Theme.disabled
    scale: mouse.pressed ? 0.96 : 1

    color: root.armed ? Theme.redFill : root.filled
        ? (mouse.containsMouse ? Qt.lighter(Theme.accentFill, 1.12) : Theme.accentFill)
        : (mouse.containsMouse ? Theme.surfaceRaisedIn(QsWindow.window) : Theme.surfaceHoverIn(QsWindow.window))

    Behavior on color { ColorAnimation { duration: Theme.durationFast } }
    Behavior on opacity { Fade { duration: Theme.durationFast } }
    Behavior on scale { Move { duration: Theme.durationMedium } }

    Row {
        id: layout

        anchors.centerIn: parent
        spacing: 7

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.icon !== ""
            name: root.icon
            size: Theme.iconSmall
            active: root.filled
            color: root.foreground
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.text !== ""
            textFormat: Text.PlainText
            text: root.armed ? Tr.t("%1?").arg(root.text) : root.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            font.weight: root.filled ? Font.DemiBold : Font.Medium
            color: root.foreground
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (root.confirm && !root.armed) {
                root.armed = true
                disarm.restart()
                return
            }
            root.armed = false
            disarm.stop()
            root.clicked()
        }
    }
}
