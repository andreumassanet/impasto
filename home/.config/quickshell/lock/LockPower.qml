// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L O C K   P O W E R                                                    │
// │   power actions on the lock screen                                       │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../theme"
import "../services"
import "../components"

// Power off and restart on the lock screen, matching the login screen. No
// suspend: it already has a shortcut and a button in the session panel.
//
// Armed on the first click and run on the second, SessionService's rule for
// anything that ends a session: there is unsaved work behind this surface.
Row {
    id: root

    property string armed: ""

    spacing: Theme.panelGap

    readonly property Timer disarm: Timer {
        interval: 3000
        onTriggered: root.armed = ""
    }

    component Chip: Rectangle {
        id: chip

        property string action: ""
        property string glyph: ""
        property string caption: ""

        readonly property bool isArmed: root.armed === chip.action

        width: chip.isArmed ? name.implicitWidth + Theme.controlHeight + 20
                            : Theme.controlHeight
        height: Theme.controlHeight
        radius: height / 2
        scale: area.pressed ? Theme.pressed : 1

        // Pure black, like the island: opaque over a photograph.
        color: {
            if (chip.isArmed)
                return Theme.indicatorBad
            return area.containsMouse ? Theme.islandSurfaceHover : Theme.island
        }

        Behavior on width { Move {} }
        Behavior on scale { Move { duration: Theme.durationMedium } }
        Behavior on color { ColorAnimation { duration: Theme.durationFast } }

        Row {
            anchors.centerIn: parent
            spacing: 8

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                name: chip.glyph
            }

            Text {
                id: name

                anchors.verticalCenter: parent.verticalCenter
                visible: chip.isArmed
                textFormat: Text.PlainText
                text: chip.caption
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                color: Theme.text
            }
        }

        MouseArea {
            id: area

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (chip.isArmed) {
                    root.armed = ""
                    root.disarm.stop()
                    SessionService.run(chip.action)
                    return
                }
                root.armed = chip.action
                root.disarm.restart()
            }
        }
    }

    Chip {
        action: "reboot"
        glyph: "restart"
        caption: Tr.t("Restart")
    }

    Chip {
        action: "shutdown"
        glyph: "power"
        caption: Tr.t("Shut down")
    }
}
