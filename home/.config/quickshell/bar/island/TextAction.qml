// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   T E X T   A C T I O N                                                  │
// │   a word to press, in a heading or a row                                 │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../components"

// `spinning` turns the icon while what it asked for is under way.
Item {
    id: root

    property string text: ""
    property string icon: ""
    property bool spinning: false

    signal clicked()

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    opacity: root.enabled ? 1 : Theme.disabled

    Row {
        id: row

        spacing: 6

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.icon !== ""
            name: root.icon
            size: Theme.iconSmall
            color: label.color

            RotationAnimation on rotation {
                running: root.spinning && Theme.motion > 0
                loops: Animation.Infinite
                from: 0
                to: 360
                duration: 2 * Theme.durationMorph
                alwaysRunToEnd: true
            }
        }

        Text {
            id: label

            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: root.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.DemiBold
            color: mouse.containsMouse ? Theme.text : Theme.accentInk

            Behavior on color { ColorAnimation { duration: Theme.durationFast } }
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        anchors.margins: -8
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
