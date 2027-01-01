// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P A D L O C K                                                          │
// │   the lock drawn in two parts, so it can open                            │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Shapes

import "."

// The shell's Padlock: the shackle lifts and swings out on its left leg.
Item {
    id: root

    property bool opened: false
    property color tint: Theme.text
    property real size: Theme.iconBar

    property real lift: root.opened ? 1 : 0

    Behavior on lift { Move {} }
    Behavior on tint { ColorAnimation { duration: Theme.durationFast } }

    implicitWidth: root.size
    implicitHeight: root.size

    component Part: Shape {
        width: 24
        height: 24
        preferredRendererType: Shape.CurveRenderer
    }

    component Line: ShapePath {
        strokeWidth: 2.1
        strokeColor: root.tint
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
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

            Line { PathSvg { path: "M8 10.4V7.6a4 4 0 0 1 8 0v2.8" } }
        }

        Part {
            Line {
                PathSvg { path: "M8.2 10.4h7.6a3.4 3.4 0 0 1 3.4 3.4v3.2a3.4 3.4 0 0 1 -3.4 3.4h-7.6a3.4 3.4 0 0 1 -3.4 -3.4v-3.2a3.4 3.4 0 0 1 3.4 -3.4z" }
            }

            ShapePath {
                strokeWidth: -1
                fillColor: root.tint

                PathSvg { path: "M10.65 15.4a1.35 1.35 0 1 0 2.7 0a1.35 1.35 0 1 0 -2.7 0z" }
            }
        }
    }
}
