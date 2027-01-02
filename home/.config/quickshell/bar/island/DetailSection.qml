// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   D E T A I L   S E C T I O N                                            │
// │   a titled group of rows on a control-centre page                        │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"

// A heading, `Theme.detailTitle` tall, over joined rows, or over levels with
// `levels`. Its height is `Theme.detailRows` or `Theme.detailLevels`, which the
// services declare their pages with. `aside` goes on the heading's right.
Column {
    id: root

    property string title: ""
    property bool levels: false
    property alias aside: tail.data
    default property alias rows: list.data

    width: parent ? parent.width : 0

    Item {
        width: parent.width
        height: Theme.detailTitle

        Text {
            anchors.left: parent.left
            anchors.leftMargin: 6
            anchors.right: tail.left
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: root.title
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.DemiBold
            color: Theme.textMuted
        }

        Row {
            id: tail

            anchors.right: parent.right
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.panelGap
        }
    }

    Column {
        id: list

        width: parent.width
        spacing: root.levels ? Theme.panelGap : Theme.joinGap
    }
}
