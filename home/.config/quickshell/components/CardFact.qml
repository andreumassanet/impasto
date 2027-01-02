// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C A R D   F A C T                                                      │
// │   one fact on a card · its name, then its value on the right             │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../theme"

// A reading that is not a share: a wattage, a count, a place. The value goes
// under its name, or, `beside` it, at the end of a shorter row.
JoinedRow {
    id: root

    property string name: ""
    property string value: ""
    property bool beside: false

    width: parent ? parent.width : 0
    interactive: false
    title: root.name
    detail: root.beside ? "" : root.value

    Text {
        visible: root.beside
        width: visible ? Math.min(implicitWidth, root.width / 2) : 0
        textFormat: Text.PlainText
        text: root.value
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        font.weight: Font.DemiBold
        font.features: ({ "tnum": 1 })
        color: Theme.text
    }
}
