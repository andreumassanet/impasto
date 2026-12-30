// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S E T T I N G   G R O U N D                                            │
// │   what one row of a settings group stands on                             │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../theme"

// Fills the row it is put in. The rows of a `SettingGroup` sit a hair apart;
// the first one showing and the last carry the group's corners, whichever
// those are now, so a row hidden by a condition needs nothing said about it.
// Rows either side of a strip of tiles are ends too.
Rectangle {
    id: root

    property bool lit: false
    // Under the pointer, for a row that is a button all over.
    property bool over: false

    // The list this row is somewhere inside, and how far down it.
    readonly property Item list: {
        let node = root.parent
        while (node && node.joinsRows !== true)
            node = node.parent
        return node
    }
    readonly property real head: {
        let sum = 0
        let node = root.parent
        while (node && node !== root.list) {
            sum += node.y
            node = node.parent
        }
        return sum
    }
    readonly property real foot: root.head + root.height
    readonly property var breaks: root.list ? root.list.breaks : []

    readonly property bool first: !root.list || root.head < 1
        || root.breaks.some(item => Math.abs(root.head - item.y - item.height) < 12)
    readonly property bool last: !root.list || root.foot > root.list.height - 1
        || root.breaks.some(item => Math.abs(item.y - root.foot) < 12)

    anchors.fill: parent
    z: -1
    topLeftRadius: root.first ? Theme.radiusMedium : Theme.radiusJoin
    topRightRadius: topLeftRadius
    bottomLeftRadius: root.last ? Theme.radiusMedium : Theme.radiusJoin
    bottomRightRadius: bottomLeftRadius
    color: root.lit ? Theme.accentTint
        : root.over ? Theme.surfaceHoverIn(QsWindow.window) : Theme.surfaceIn(QsWindow.window)

    Behavior on color { ColorAnimation { duration: root.over ? Theme.durationFast : Theme.durationMedium } }
}
