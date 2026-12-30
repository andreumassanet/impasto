// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C A P S U L E                                                          │
// │   black capsule surface                                                  │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "."

// The surface for every control: pure black, a step lighter under the
// pointer.
Rectangle {
    id: root

    property bool hovered: false

    implicitHeight: Theme.capsuleHeight
    radius: Math.min(height / 2, Theme.radiusLarge)
    color: root.hovered ? Theme.islandSurfaceHover : Theme.island

    Behavior on color { ColorAnimation { duration: Theme.durationFast } }
}
