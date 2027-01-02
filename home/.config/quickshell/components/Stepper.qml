// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S T E P P E R                                                          │
// │   a number with an arrow either side of it                               │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../theme"

// A value nudged with arrows, or the wheel, wrapping at both ends. Compact
// enough to fit two across in the island.
Rectangle {
    id: root

    property int value: 0
    property int maximum: 59
    property string unit: ""

    signal changed(int value)

    implicitWidth: 72
    implicitHeight: Theme.controlSmall
    radius: height / 2
    color: Theme.surfaceHoverIn(QsWindow.window)

    function step(delta: int): void {
        root.changed((root.value + delta + root.maximum + 1) % (root.maximum + 1))
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse
        onWheel: event => root.step(event.angleDelta.y > 0 ? 1 : -1)
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: `${root.value < 10 ? "0" : ""}${root.value} ${root.unit}`
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        font.weight: Font.DemiBold
        font.features: ({ "tnum": 1 })
        color: Theme.text
    }

    Column {
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter

        Repeater {
            model: [{ icon: "up", delta: 1 }, { icon: "down", delta: -1 }]

            Item {
                required property var modelData

                width: 16
                height: Math.floor(root.height / 2)

                Icon {
                    anchors.centerIn: parent
                    name: parent.modelData.icon
                    size: 11
                    color: arrow.containsMouse ? Theme.accentInk : Theme.textMuted
                }

                MouseArea {
                    id: arrow
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.step(parent.modelData.delta)
                }
            }
        }
    }
}
