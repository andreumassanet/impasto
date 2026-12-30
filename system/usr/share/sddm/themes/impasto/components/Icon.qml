// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   I C O N                                                                │
// │   the shell's drawings this screen needs, on its 24 grid                 │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Shapes

import "."

// The shell's `Icon` and its drawings, for the few names used here: a body
// (`b`) and lines (`l`). `battery` is the one with moving parts.
Item {
    id: root

    property string name: ""
    property real size: Theme.iconMedium
    property color color: Theme.text

    // Struck through.
    property bool off: false
    // The battery's charge, 0 to 1.
    property real level: 1
    property bool charging: false

    readonly property bool battery: root.name === "battery"
    readonly property var paths: root.drawings[root.name] ?? ({})
    readonly property real unit: root.size / 24
    readonly property real stroke: root.size < 18 ? 2.1 : 1.85

    property real slash: root.off ? 1 : 0

    Behavior on slash {
        NumberAnimation { duration: Theme.durationMedium; easing.type: Theme.easing }
    }

    implicitWidth: root.size
    implicitHeight: root.size

    readonly property var drawings: ({
        "arrowright": { l: "M4 12h15.6M13.2 5.6L19.6 12l-6.4 6.4" },
        "check": { l: "M4.8 12.6l4.8 4.8L19.4 7" },
        "down": { l: "M5.4 9.4L12 16l6.6-6.6" },
        "eye": { b: "M2.8 12C4.7 8.2 8.1 6 12 6s7.3 2.2 9.2 6c-1.9 3.8-5.3 6-9.2 6s-7.3-2.2-9.2-6z", l: "M9.2 12a2.8 2.8 0 1 0 5.6 0a2.8 2.8 0 1 0 -5.6 0z" },
        "monitor": { b: "M6.5 4h11a3.6 3.6 0 0 1 3.6 3.6v5.4a3.6 3.6 0 0 1 -3.6 3.6h-11a3.6 3.6 0 0 1 -3.6 -3.6v-5.4a3.6 3.6 0 0 1 3.6 -3.6z", l: "M12 16.6v3.6M8.4 20.2h7.2" },
        "power": { l: "M12 3.3v8.2M17.6 6.8a8 8 0 1 1-11.2 0" },
        "restart": { l: "M4.4 12.6a7.7 7.7 0 1 0 2-5.9l-2 2.2M4.4 4.3v4.6H9" }
    })

    component Grid24: Shape {
        width: 24
        height: 24
        scale: root.unit
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
    }

    component Line: ShapePath {
        strokeWidth: root.stroke
        strokeColor: root.color
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
    }

    Grid24 {
        visible: !root.battery
        // A struck icon steps back so the stroke across it reads.
        opacity: 1 - 0.5 * root.slash

        Line { PathSvg { path: root.paths.b ?? "" } }
        Line { PathSvg { path: root.paths.l ?? "" } }
    }

    Grid24 {
        visible: root.slash > 0

        Line {
            startX: 4
            startY: 4
            PathLine { x: 4 + 16 * root.slash; y: 4 + 16 * root.slash }
        }
    }

    // ── BATTERY ─────────────────────────────────────────────────────────────

    Item {
        visible: root.battery

        Grid24 {
            Line { PathSvg { path: "M6.2 5.8H16a4 4 0 0 1 4 4v4.4a4 4 0 0 1-4 4H6.2a4 4 0 0 1-4-4V9.8a4 4 0 0 1 4-4z" } }
            Line { PathSvg { path: "M22.6 10.6v2.8" } }
        }

        Rectangle {
            visible: root.level > 0
            x: 4.6 * root.unit
            y: 8.2 * root.unit
            width: Math.max(2, 13 * Math.min(1, root.level)) * root.unit
            height: 7.6 * root.unit
            radius: 2 * root.unit
            color: Qt.alpha(root.color, root.charging ? Theme.iconCoat : 1)
        }

        Grid24 {
            visible: root.charging

            ShapePath {
                strokeWidth: -1
                fillColor: root.color

                PathSvg { path: "M12.3 7.9L8 12.7h2.9l-.7 3.7 4.6-5.3h-3.1z" }
            }
        }
    }
}
