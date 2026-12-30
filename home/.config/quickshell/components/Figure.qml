// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   F I G U R E                                                            │
// │   a value with its caption                                               │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts

import "../theme"

// One reading in three lines: a label, the number, and a note. Tabular digits,
// so nothing shifts as it changes.
ColumnLayout {
    id: root

    property string label: ""
    property string value: ""
    property string note: ""

    spacing: 1

    Text {
        text: root.label
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        font.weight: Font.DemiBold
        color: Theme.textMuted
    }

    Text {
        Layout.fillWidth: true
        text: root.value
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeLarge
        font.features: ({ "tnum": 1 })
        font.weight: Font.DemiBold
        color: Theme.text
    }

    Text {
        Layout.fillWidth: true
        visible: root.note !== ""
        text: root.note
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.textMuted
    }
}
