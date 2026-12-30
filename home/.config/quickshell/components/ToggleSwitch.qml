// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   T O G G L E   S W I T C H                                              │
// │   an on/off control for a settings row                                   │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import Quickshell
import "../theme"

// The knob slides, grows as it is switched on, and carries a tick there, so
// the state never rests on colour alone. Disabled, it fades.
Rectangle {
    id: root

    property bool checked: false

    signal toggled(bool checked)

    implicitWidth: 46
    implicitHeight: 26
    radius: height / 2
    opacity: root.enabled ? 1 : Theme.disabled
    color: root.checked ? Theme.accentFill : Theme.surfaceRaisedIn(QsWindow.window)

    Behavior on opacity { Fade {} }
    Behavior on color { ColorAnimation { duration: Theme.durationFast } }

    Rectangle {
        id: knob

        readonly property int inset: 3

        anchors.verticalCenter: parent.verticalCenter
        x: root.checked ? root.width - width - inset : mouse.pressed ? inset : inset + 2
        height: mouse.pressed || root.checked ? root.height - 2 * inset : root.height - 10
        width: mouse.pressed ? height + 4 : height
        radius: height / 2
        color: root.checked ? Theme.accentOn : Theme.textMuted

        Behavior on x { Move { duration: Theme.durationMedium } }
        Behavior on width { Fade { duration: Theme.durationFast } }
        Behavior on height { Fade { duration: Theme.durationFast } }
        Behavior on color { ColorAnimation { duration: Theme.durationFast } }

        Icon {
            anchors.centerIn: parent
            name: "check"
            size: 14
            color: Theme.accentFill
            opacity: root.checked ? 1 : 0

            Behavior on opacity { Fade {} }
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        enabled: root.enabled
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.toggled(!root.checked)
    }
}
