// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P A N E L   N O T E                                                    │
// │   the top of a panel · a note, its buttons                               │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../theme"

// The line over a panel, for what cannot be seen under it: an `alert` in red,
// then a `note`. No panel says its own name. Children are its controls, at
// the far end.
Item {
    id: root

    property string alert: ""
    property string note: ""

    default property alias controls: tail.data

    implicitHeight: Theme.panelHeader

    component Said: Text {
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeRegular
        font.weight: Font.Medium
        font.features: ({ "tnum": 1 })
    }

    Said {
        id: warning

        x: 6
        width: Math.min(implicitWidth, tail.x - x - 10)
        visible: text !== ""
        text: root.alert
        color: Theme.red
    }

    Said {
        anchors.left: parent.left
        anchors.leftMargin: 6 + (warning.visible ? warning.width + 10 : 0)
        anchors.right: tail.left
        anchors.rightMargin: 10
        text: root.note
        color: Theme.textMuted
    }

    Row {
        id: tail

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6
    }
}
