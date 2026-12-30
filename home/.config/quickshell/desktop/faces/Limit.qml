// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L I M I T                                                              │
// │   a named level, its bar and its figure                                  │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"

Item {
    id: root

    property var ink: DesktopService.inkFor(null)
    property string name: ""
    property string figure: ""
    property string note: ""
    property real value: 0
    property color tint: root.ink.accent

    implicitHeight: root.note !== "" ? 48 : 32

    Words {
        width: parent.width - reading.width - 8
        text: root.name
        font.weight: Font.DemiBold
        color: root.ink.text
    }

    Words {
        id: reading

        anchors.right: parent.right
        text: root.figure
        font.weight: Font.DemiBold
        color: root.ink.muted
    }

    Bar {
        y: 22
        width: parent.width
        ink: root.ink
        fillColor: root.tint
        progress: root.value
    }

    Words {
        y: 32
        visible: root.note !== ""
        width: parent.width
        text: root.note
        font.pixelSize: Theme.fontSizeLabel
        color: root.ink.faint
    }
}
