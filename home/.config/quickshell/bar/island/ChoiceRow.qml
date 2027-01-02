// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C H O I C E   R O W                                                    │
// │   one of a list to pick from · tinted and ticked when it is in use       │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../components"

// `place` and `count` are its place in the list; `note` a figure on the right.
JoinedRow {
    id: root

    property int place: 0
    property int count: 1
    property string note: ""

    width: parent ? parent.width : 0
    first: root.place === 0
    last: root.place === root.count - 1

    Text {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.note !== ""
        textFormat: Text.PlainText
        text: root.note
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        font.features: ({ "tnum": 1 })
        color: root.active ? Theme.accentInk : Theme.textMuted
    }

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.active
        name: "check"
        size: Theme.iconBar
        color: Theme.accentInk
    }
}
