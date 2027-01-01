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
// (`b`), lines (`l`) and dots (`d`). `battery` is the one with moving parts.
Item {
    id: root

    property string name: ""
    property real size: Theme.iconMedium
    property color color: Theme.text

    // Painted in behind its line.
    property bool active: false
    // Struck through.
    property bool off: false
    // The battery's charge, 0 to 1.
    property real level: 1
    property bool charging: false

    readonly property bool battery: root.name === "battery"
    readonly property var paths: root.drawings[root.name] ?? ({})
    readonly property real unit: root.size / 24
    property real stroke: root.size < 18 ? 2.1 : 1.85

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
        "restart": { l: "M4.4 12.6a7.7 7.7 0 1 0 2-5.9l-2 2.2M4.4 4.3v4.6H9" },
        "bolt": { b: "M13.2 3.2L5.4 13.2h5.7l-1 7.6 8.5-11h-6z" },
        "brush": { b: "M4 20.2c0.4-3.8 1.8-6 4.3-6 1.9 0 3.2 1.2 3.2 2.9 0 2.3-2.5 3.3-7.5 3.1z", l: "M9.8 14.2c1.6-4.6 5.2-8.5 9-10.2a0.90.9 0 0 1 1.2 1.2c-1.7 3.8-5.1 7.7-9 10.2" },
        "cloud": { b: "M7.2 18.4a4.4 4.4 0 0 1-0.5-8.8 5.6 5.6 0 0 1 10.7-0.9 4.9 4.9 0 0 1-0.4 9.7z" },
        "drop": { b: "M12 3.2c3.8 4.4 6 7.6 6 10.7a6 6 0 0 1-12 0c0-3.1 2.2-6.3 6-10.7z" },
        "leaf": { b: "M5.2 13.6C5.2 7.6 10 4.3 19.8 4.2c0.5 9.6-3.3 15.2-9 15.2-3.4 0-5.6-2.4-5.6-5.8z", l: "M4.2 20.8c1.6-4.8 4.8-8 9-9.8" },
        "moon": { b: "M20.2 14.4A8.7 8.7 0 1 1 9.6 3.8a0.60.6 0 0 1 0.70.9 7 7 0 0 0 9 9 0.60.6 0 0 1 0.90.7z" },
        "music": { l: "M9.2 17.4V6.6a1.4 1.4 0 0 1 1.1-1.4l7.4-1.6a1.2 1.2 0 0 1 1.5 1.2v10.4", b: "M4 17.4a2.6 2.6 0 1 0 5.2 0a2.6 2.6 0 1 0 -5.2 0zM14 15.2a2.6 2.6 0 1 0 5.2 0a2.6 2.6 0 1 0 -5.2 0z" },
        "palette": { b: "M12 3.3c-5 0-8.9 3.8-8.9 8.6 0 4.9 4 8.8 8.9 8.8 1.6 0 2.2-1.1 1.7-2.3-0.6-1.40.2-2.8 1.9-2.8h1.8c2.1 0 3.5-1.4 3.5-3.6 0-4.9-3.9-8.7-8.9-8.7z", d: "M6.35 11.6a1.25 1.25 0 1 0 2.5 0a1.25 1.25 0 1 0 -2.5 0zM9.15 7.6a1.25 1.25 0 1 0 2.5 0a1.25 1.25 0 1 0 -2.5 0zM13.95 7.9a1.25 1.25 0 1 0 2.5 0a1.25 1.25 0 1 0 -2.5 0z" },
        "paw": { b: "M12 12.2c2.6 0 5.2 2.9 5.2 5.3 0 1.8-1.4 2.7-2.8 2.7-1 0-1.5-0.4-2.4-0.4s-1.40.4-2.40.4c-1.4 0-2.8-0.9-2.8-2.7 0-2.4 2.6-5.3 5.2-5.3z", d: "M3.15 11.4a1.75 1.75 0 1 0 3.5 0a1.75 1.75 0 1 0 -3.5 0zM7.15 6.3a1.95 1.95 0 1 0 3.9 0a1.95 1.95 0 1 0 -3.9 0zM12.95 6.3a1.95 1.95 0 1 0 3.9 0a1.95 1.95 0 1 0 -3.9 0zM17.35 11.4a1.75 1.75 0 1 0 3.5 0a1.75 1.75 0 1 0 -3.5 0z" },
        "star": { b: "M12 3.5L14.47 9.3L20.75 9.86L15.99 14L17.41 20.14L12 16.9L6.59 20.14L8.01 14L3.25 9.86L9.53 9.3z" }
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

        ShapePath {
            strokeWidth: -1
            fillColor: root.active ? Qt.alpha(root.color, root.color.a * Theme.iconCoat) : "transparent"
            PathSvg { path: root.paths.b ?? "" }
        }

        Line { PathSvg { path: root.paths.b ?? "" } }
        Line { PathSvg { path: root.paths.l ?? "" } }

        ShapePath {
            strokeWidth: -1
            fillColor: root.color
            PathSvg { path: root.paths.d ?? "" }
        }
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
