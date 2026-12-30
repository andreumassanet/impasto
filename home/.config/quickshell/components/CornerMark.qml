// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C O R N E R   M A R K                                                  │
// │   the bracket on a handle that resizes from the bottom right             │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../theme"

Item {
    id: root

    property color color: Theme.text

    implicitWidth: 9
    implicitHeight: 9

    Rectangle {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        width: parent.width
        height: 2
        radius: 1
        color: root.color
    }

    Rectangle {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        width: 2
        height: parent.height
        radius: 1
        color: root.color
    }
}
