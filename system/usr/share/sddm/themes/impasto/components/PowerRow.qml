// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P O W E R   R O W                                                      │
// │   reboot and shut down buttons                                           │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "."

// Restart and shut down; no suspend, since there is no session yet.
//
// The first click arms a button and the second confirms, as in the shell;
// it disarms after 3 s. Buttons logind does not allow are hidden, so under
// --test-mode, where both report false, the row is empty.
Row {
    id: root

    property bool canReboot: false
    property bool canPowerOff: false

    property string armed: ""

    signal rebootRequested()
    signal powerOffRequested()

    spacing: Theme.panelGap

    readonly property Timer disarm: Timer {
        interval: 3000
        onTriggered: root.armed = ""
    }

    component Chip: Capsule {
        id: chip

        property string action: ""
        property string glyph: ""
        property string caption: ""

        readonly property bool isArmed: root.armed === chip.action

        signal confirmed()

        width: chip.isArmed ? name.implicitWidth + Theme.controlHeight + 20
                            : Theme.controlHeight
        height: Theme.controlHeight
        radius: height / 2
        scale: area.pressed ? Theme.pressed : 1
        hovered: area.containsMouse

        color: {
            if (chip.isArmed)
                return Theme.indicatorBad
            return area.containsMouse ? Theme.islandSurfaceHover : Theme.island
        }

        Behavior on width { Move {} }
        Behavior on scale { Move { duration: Theme.durationMedium } }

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
                    chip.confirmed()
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
        caption: qsTr("Restart")
        visible: root.canReboot
        onConfirmed: root.rebootRequested()
    }

    Chip {
        action: "shutdown"
        glyph: "power"
        caption: qsTr("Shut down")
        visible: root.canPowerOff
        onConfirmed: root.powerOffRequested()
    }
}
