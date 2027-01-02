// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   K E Y   C A P                                                          │
// │   one key as it is on the keyboard · a word, a letter or an arrow        │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../theme"

Rectangle {
    id: root

    property string label: ""
    property color ground: Theme.surfaceHoverIn(QsWindow.window)
    property color ink: Theme.text
    // Arrows come as characters of the icon font.
    readonly property bool drawn: root.label !== "" && root.label.codePointAt(0) >= 0xE000

    implicitWidth: Math.max(implicitHeight, word.implicitWidth + 14)
    implicitHeight: 24
    radius: Theme.radiusCap
    color: root.ground

    Text {
        id: word

        anchors.centerIn: parent
        visible: !root.drawn
        textFormat: Text.PlainText
        text: root.drawn ? "" : root.label
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeLabel
        font.weight: Font.DemiBold
        color: root.ink
    }

    Icon {
        anchors.centerIn: parent
        visible: root.drawn
        name: root.drawn ? root.label : ""
        size: Theme.iconSmall
        color: root.ink
    }
}
