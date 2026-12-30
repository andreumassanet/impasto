// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   H O U R G L A S S                                                      │
// │   the time left as sand                                                  │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Shapes

import "../../theme"
import "../../services"

// What is left in the top bulb, what has run in the bottom one, and a thread
// between them while it counts.
Item {
    id: root

    property var ink: DesktopService.inkFor(null)
    property real fraction: 0
    property bool running: false
    property color tint: Theme.indicatorTimer

    readonly property real above: Math.max(0, Math.min(1, root.fraction))
    readonly property real line: Math.max(2, root.height * 0.026)
    readonly property real cap: root.line / 2 + 1
    readonly property real wall: root.width * 0.1
    readonly property real neck: root.width * 0.035
    readonly property real middle: root.height / 2
    readonly property real centre: root.width / 2

    width: root.height * 0.66

    // Half the glass's width at `down`, 0 at the cap and 1 at the neck: the
    // two curves the walls are drawn with, by eye.
    function halfAt(down: real): real {
        const t = Math.max(0, Math.min(1, down))
        const outer = root.centre - root.wall - root.line * 1.4
        return outer * Math.pow(1 - Math.pow(t, 2.6), 0.75) + root.neck * t
    }

    // The sand from `from` to `to`, as fractions of the bulb from its cap.
    function sand(from: real, to: real, below: bool): var {
        const points = []
        const height = root.middle - root.cap - root.line
        const y = t => below ? root.height - root.cap - root.line - t * height : root.cap + root.line + t * height
        for (let step = 0; step <= 16; step++) {
            const t = from + (to - from) * step / 16
            points.push(Qt.point(root.centre + root.halfAt(t), y(t)))
        }
        for (let step = 16; step >= 0; step--) {
            const t = from + (to - from) * step / 16
            points.push(Qt.point(root.centre - root.halfAt(t), y(t)))
        }
        points.push(points[0])
        return points
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: -1
            fillColor: root.above > 0.01 ? root.tint : "transparent"
            PathPolyline { path: root.sand(0.94 - 0.78 * root.above, 0.97, false) }
        }

        ShapePath {
            strokeWidth: -1
            fillColor: root.above < 0.99 ? root.tint : "transparent"
            PathPolyline { path: root.sand(0, Math.max(0.02, 0.62 * (1 - root.above)), true) }
        }

        ShapePath {
            strokeColor: root.ink.text
            strokeWidth: root.line
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            capStyle: ShapePath.RoundCap
            startX: root.wall
            startY: root.cap

            PathCubic {
                x: root.centre - root.neck; y: root.middle
                control1X: root.wall; control1Y: root.middle * 0.62
                control2X: root.centre - root.neck; control2Y: root.middle * 0.74
            }
            PathCubic {
                x: root.wall; y: root.height - root.cap
                control1X: root.centre - root.neck; control1Y: root.middle * 1.26
                control2X: root.wall; control2Y: root.middle * 1.38
            }
            PathMove { x: root.width - root.wall; y: root.cap }
            PathCubic {
                x: root.centre + root.neck; y: root.middle
                control1X: root.width - root.wall; control1Y: root.middle * 0.62
                control2X: root.centre + root.neck; control2Y: root.middle * 0.74
            }
            PathCubic {
                x: root.width - root.wall; y: root.height - root.cap
                control1X: root.centre + root.neck; control1Y: root.middle * 1.26
                control2X: root.width - root.wall; control2Y: root.middle * 1.38
            }
            PathMove { x: root.line; y: root.cap }
            PathLine { x: root.width - root.line; y: root.cap }
            PathMove { x: root.line; y: root.height - root.cap }
            PathLine { x: root.width - root.line; y: root.height - root.cap }
        }
    }

    Rectangle {
        visible: root.running && root.above > 0.01
        x: root.centre - width / 2
        y: root.middle - root.line
        width: Math.max(1.5, root.line * 0.6)
        height: root.middle - root.cap - root.line
        radius: width / 2
        color: root.tint
    }
}
