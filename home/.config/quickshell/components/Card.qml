// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C A R D                                                                │
// │   the surface every control centre section sits on                       │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import Quickshell
import "../theme"

// The rounded surface every section uses: a fill a step up from the ground,
// never an outline. `bare` drops the surface and keeps the contents, for
// module details shown directly on the island.
Rectangle {
    id: root

    default property alias content: inner.data
    property int padding: 16
    property bool bare: false

    radius: Theme.radiusMedium
    color: root.bare ? "transparent" : Theme.surfaceIn(QsWindow.window)

    Behavior on color { ColorAnimation { duration: Theme.paletteTransition } }

    Item {
        id: inner
        anchors.fill: parent
        anchors.margins: root.padding
    }
}
