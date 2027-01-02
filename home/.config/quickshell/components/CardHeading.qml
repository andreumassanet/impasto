// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C A R D   H E A D I N G                                                │
// │   a group's title on a card, in the height of a row                      │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts

import "../theme"

// Over a group of rows. `note` is a reading at its far end, `action` a word
// to press there.
Text {
    id: root

    property string note: ""
    property string action: ""

    signal acted()

    Layout.fillWidth: true
    Layout.preferredHeight: Theme.cardHeading
    width: parent ? parent.width : implicitWidth
    height: Theme.cardHeading
    leftPadding: 6
    verticalAlignment: Text.AlignVCenter
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSizeSmall
    font.weight: Font.DemiBold
    color: Theme.textMuted

    Text {
        anchors.right: parent.right
        anchors.rightMargin: 6
        height: root.height
        verticalAlignment: Text.AlignVCenter
        textFormat: Text.PlainText
        text: root.action !== "" ? root.action : root.note
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        font.weight: root.action !== "" ? Font.DemiBold : Font.Medium
        font.features: ({ "tnum": 1 })
        color: root.action === "" ? Theme.textMuted : press.containsMouse ? Theme.text : Theme.accentInk

        Behavior on color { ColorAnimation { duration: Theme.durationFast } }

        MouseArea {
            id: press

            anchors.fill: parent
            anchors.margins: -6
            enabled: root.action !== ""
            hoverEnabled: true
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: root.acted()
        }
    }
}
