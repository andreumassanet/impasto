// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S P A R K L I N E                                                      │
// │   a series over time · filled area and stroke                            │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Shapes

import "../theme"

// Oldest value on the left, newest on the right. A line on its own, with a
// dot on the current reading, or `filled`: the ground of a card, eased between
// readings and washed underneath. Redrawn when a reading arrives and at no
// other time.
Item {
    id: root

    property var values: []
    // Zero scales to the series maximum, for rates with no natural ceiling;
    // otherwise this is a fixed ceiling.
    property real maximum: 1
    property color stroke: Theme.accentInk
    property real thickness: root.filled ? 2 : 1.6
    property bool filled: false
    property real wash: 0.3
    property bool showDot: !root.filled

    readonly property real ceiling: {
        if (root.maximum > 0)
            return root.maximum
        let highest = 0
        for (const value of root.values)
            highest = Math.max(highest, value)
        return highest > 0 ? highest : 1
    }

    // Filled, each reading leans on its neighbours, so noise reads as a curve.
    readonly property var drawn: !root.filled ? root.values : root.values.map((value, at, all) =>
        (all[Math.max(0, at - 2)] + 2 * all[Math.max(0, at - 1)] + 3 * value
            + 2 * all[Math.min(all.length - 1, at + 1)] + all[Math.min(all.length - 1, at + 2)]) / 9)

    function pointAt(index: int): point {
        const count = Math.max(2, root.drawn.length)
        const x = index / (count - 1) * root.width
        const fraction = Math.max(0, Math.min(1, root.drawn[index] / root.ceiling))
        const room = root.height - root.thickness
        return Qt.point(x, root.thickness / 2 + (1 - fraction) * room)
    }

    readonly property var points: {
        const points = []
        for (let index = 0; index < root.drawn.length; index++)
            points.push(root.pointAt(index))
        return points
    }

    Shape {
        anchors.fill: parent
        visible: root.values.length > 1
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: -1
            fillGradient: LinearGradient {
                y1: 0
                y2: root.height

                GradientStop { position: 0; color: Qt.alpha(root.stroke, root.wash) }
                GradientStop { position: 1; color: Qt.alpha(root.stroke, 0) }
            }

            PathPolyline {
                path: root.filled && root.points.length > 1
                    ? [Qt.point(0, root.height)].concat(root.points,
                        [Qt.point(root.width, root.height), Qt.point(0, root.height)]) : []
            }
        }

        ShapePath {
            strokeWidth: root.thickness
            strokeColor: root.stroke
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin

            PathPolyline { path: root.points }
        }
    }

    Rectangle {
        id: dot

        readonly property point head: root.points.length > 1
            ? root.points[root.points.length - 1] : Qt.point(0, 0)

        visible: root.showDot && root.values.length > 1
        x: dot.head.x - width / 2
        y: dot.head.y - height / 2
        width: 5
        height: 5
        radius: width / 2
        color: root.stroke
    }
}
