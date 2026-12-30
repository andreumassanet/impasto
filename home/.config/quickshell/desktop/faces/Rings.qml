// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   R I N G S                                                              │
// │   one ring inside another, and what they are about in the middle         │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../services"
import "../../components"

// `levels` is [{ value, color }], the outermost first.
Item {
    id: root

    property var ink: DesktopService.inkFor(null)
    property var levels: []
    property int thickness: Math.max(5, Math.round(root.width * 0.072))
    default property alias content: middle.data

    height: root.width

    Repeater {
        // Counted, so a new reading moves the rings rather than building them.
        model: root.levels.length

        RingIndicator {
            required property int index
            readonly property var level: root.levels[index] ?? ({ value: 0, color: "transparent" })

            anchors.fill: parent
            anchors.margins: index * (root.thickness + Math.max(3, root.thickness * 0.4))
            thickness: root.thickness
            progress: level.value
            trackColor: root.ink.raised
            fillColor: level.color
        }
    }

    Item {
        id: middle

        anchors.fill: parent
        anchors.margins: root.levels.length * (root.thickness + 4)
    }
}
