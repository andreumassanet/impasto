// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C O L O U R   S W A T C H                                              │
// │   palette preview · four colours in a grid                               │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../theme"

// A 2×2 palette preview.
Item {
    id: root

    property var colors: []
    property int swatchSize: 12

    implicitWidth: grid.implicitWidth
    implicitHeight: grid.implicitHeight

    Grid {
        id: grid
        columns: 2
        spacing: 3

        Repeater {
            model: root.colors ? root.colors.slice(0, 4) : []

            Rectangle {
                required property var modelData

                width: root.swatchSize
                height: root.swatchSize
                radius: 3
                color: modelData ?? Theme.surface

                Behavior on color { ColorAnimation { duration: Theme.paletteTransition } }
            }
        }
    }
}
