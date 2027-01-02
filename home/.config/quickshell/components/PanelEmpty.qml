// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P A N E L   E M P T Y                                                  │
// │   a panel with nothing in it · a mark and why                            │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../theme"

// What a panel shows while it has nothing: one card, its mark and a line.
Rectangle {
    id: root

    property string icon: ""
    property string text: ""

    radius: Theme.radiusMedium
    color: Theme.surfaceIn(QsWindow.window)

    Column {
        anchors.centerIn: parent
        width: parent.width - 2 * 24
        spacing: 12

        Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            name: root.icon
            size: Theme.iconHuge
            color: Theme.textFaint
        }

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
            text: root.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.textMuted
        }
    }
}
