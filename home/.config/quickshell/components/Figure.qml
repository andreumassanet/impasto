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

// One reading in three lines: a small-caps label, the number, and a note.
// The number is monospaced so digits do not shift as it changes.
ColumnLayout {
    id: root

    property string label: ""
    property string value: ""
    property string note: ""
    property color valueColor: Theme.text

    spacing: 1

    Text {
        textFormat: Text.PlainText
        text: root.label
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeLabel
        font.weight: Font.DemiBold
        font.letterSpacing: 0.6
        color: Theme.textMuted
    }

    Text {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        text: root.value
        elide: Text.ElideRight
        font.family: Theme.fontMono
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.DemiBold
        color: root.valueColor
    }

    Text {
        Layout.fillWidth: true
        visible: root.note !== ""
        textFormat: Text.PlainText
        text: root.note
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeLabel
        color: Theme.textMuted
    }
}
