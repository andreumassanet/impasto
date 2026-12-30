// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L I D   P R E V I E W                                                  │
// │   a laptop and a monitor, and which of them is lit                       │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../theme"

// A laptop beside a monitor, showing which screen stays lit when the lid
// closes. Not to scale.
Item {
    id: root

    // Whether the laptop's own panel is lit behind the closed lid.
    property bool lit: false

    // Whether a second screen is drawn. The "let the system decide" tile shows
    // the laptop alone.
    property bool external: true
    property color ink: Theme.textMuted

    readonly property color unlit: Theme.surfaceRaisedIn(QsWindow.window)

    implicitWidth: 112
    implicitHeight: 52

    Row {
        anchors.centerIn: parent
        spacing: 14

        // The laptop, its lid shut on a line across the screen; a side-on
        // hinge is unreadable at this size.
        Column {
            anchors.bottom: parent.bottom
            spacing: 2

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 40
                height: 25
                radius: Theme.radiusJoin
                color: root.lit ? root.ink : root.unlit

                Behavior on color { ColorAnimation { duration: Theme.durationFast } }
            }

            Rectangle {
                width: 48
                height: 4
                radius: 2
                color: root.unlit
            }
        }

        // The monitor, always lit when present.
        Column {
            anchors.bottom: parent.bottom
            visible: root.external
            spacing: 2

            Rectangle {
                width: 50
                height: 31
                radius: Theme.radiusJoin
                color: root.ink
            }

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 18
                height: 4
                radius: 2
                color: root.unlit
            }
        }
    }
}
