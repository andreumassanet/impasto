// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P A D L O C K                                                          │
// │   the lock's glyph · a shackle that lifts and swings open                │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Shapes

import "../theme"
import "../components"

// The `lock` icon in two parts, so the shackle can open: it lifts and swings
// out on its left leg.
Item {
    id: root

    property bool opened: false
    property color tint: Theme.text
    property real size: Theme.iconBar

    property real lift: root.opened ? 1 : 0

    // `Icon`'s own widths, on the same 24 grid.
    readonly property real stroke: root.size < 34 ? 2.1 : 1.7

    Behavior on lift { Move {} }
    Behavior on tint { ColorAnimation { duration: Theme.durationFast } }

    implicitWidth: root.size
    implicitHeight: root.size

    component Part: Shape {
        width: 24
        height: 24
        preferredRendererType: Shape.CurveRenderer
    }

    Item {
        width: 24
        height: 24
        scale: root.size / 24
        transformOrigin: Item.TopLeft

        Part {
            transform: [
                Translate { y: -2.4 * root.lift },
                Rotation { origin.x: 8; origin.y: 10.4; angle: -16 * root.lift }
            ]

            ShapePath {
                strokeWidth: root.stroke
                strokeColor: root.tint
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                PathSvg { path: "M8 10.4V7.6a4 4 0 0 1 8 0v2.8" }
            }
        }

        Part {
            ShapePath {
                strokeWidth: root.stroke
                strokeColor: root.tint
                fillColor: "transparent"
                joinStyle: ShapePath.RoundJoin

                PathSvg { path: Icons.drawings.lock.b }
            }

            ShapePath {
                strokeWidth: -1
                fillColor: root.tint

                PathSvg { path: Icons.drawings.lock.d }
            }
        }
    }
}
