// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   I C O N                                                                │
// │   one drawing in one box · line at rest, painted in when on              │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Shapes

import "../theme"

// Any icon, by its name in `Icons` or by the icon font's character for it.
// Always `size` square, whatever is drawn: a level or a state changes parts
// of the drawing and never the box. A character with no drawing of its own (a
// logo) is the font's, fitted to the same box by its ink.
Item {
    id: root

    property string name: ""
    property real size: Theme.iconMedium
    property color color: Theme.text

    // Painted in behind its line.
    property bool active: false
    // Struck through. Follows the character when it is a struck one.
    property bool off: root.art !== null && root.art.off === true
    // 0 to 1: waves, bars, charge, rays.
    property real level: root.art !== null && root.art.level !== undefined ? root.art.level : 1
    property bool charging: root.art !== null && root.art.charging === true

    readonly property var art: Icons.find(root.name)
    readonly property string drawing: root.art === null ? "" : root.art.n
    readonly property bool live: Icons.live.indexOf(root.drawing) >= 0
    readonly property var paths: Icons.drawings[root.drawing] ?? ({})
    readonly property real unit: root.size / 24
    // Thinner as it grows, so small ones hold and large ones stay light.
    property real stroke: root.size < 18 ? 2.1 : root.size < 34 ? 1.85 : 1.55

    property real paint: root.active ? 1 : 0
    property real slash: root.off ? 1 : 0

    Behavior on paint { NumberAnimation { duration: Theme.durationMedium; easing.type: Easing.OutCubic } }
    Behavior on slash { NumberAnimation { duration: Theme.durationMedium; easing.type: Easing.OutCubic } }

    implicitWidth: root.size
    implicitHeight: root.size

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

    component Coat: ShapePath {
        strokeWidth: -1
        fillColor: Qt.alpha(root.color, root.color.a * Theme.iconCoat * root.paint)
    }

    component Solid: ShapePath {
        strokeWidth: -1
        fillColor: root.color
    }

    // A part drawn in as the level passes it, all or nothing: a level that
    // wavers in between would never let the surface rest.
    component Wave: Grid24 {
        id: wave

        property string path: ""
        property real from: 0
        property real to: 1
        property real rest: 0
        property real reached: root.level > (wave.from + wave.to) / 2 ? 1 : 0

        opacity: (wave.rest + (1 - wave.rest) * wave.reached)
        Behavior on reached { NumberAnimation { duration: Theme.durationMedium; easing.type: Easing.OutCubic } }

        Line { PathSvg { path: wave.path } }
    }

    Item {
        width: root.size
        height: root.size
        // A struck icon steps back so the stroke across it reads.
        opacity: root.drawing === "volume" ? 1 : 1 - 0.5 * root.slash

        Loader {
            active: root.drawing !== "" && !root.live
            sourceComponent: Component {
                Grid24 {
                    Coat { PathSvg { path: root.paths.b ?? "" } }
                    Line { PathSvg { path: root.paths.b ?? "" } }
                    Line { PathSvg { path: root.paths.l ?? "" } }
                    Solid { PathSvg { path: root.paths.d ?? "" } }
                }
            }
        }

        Loader {
            active: root.live
            sourceComponent: root.drawing === "volume" ? volume
                : root.drawing === "wifi" ? wifi
                : root.drawing === "battery" ? battery
                : root.drawing === "sun" ? sun
                : root.drawing === "bell" ? bell : microphone
        }

        Loader {
            active: root.art === null && root.name !== ""
            sourceComponent: glyph
        }
    }

    Grid24 {
        visible: root.slash > 0 && root.drawing !== "volume"

        Line {
            startX: 4
            startY: 4
            PathLine { x: 4 + 16 * root.slash; y: 4 + 16 * root.slash }
        }
    }

    // ── LIVE ────────────────────────────────────────────────────────────────

    Component {
        id: volume

        Item {
            readonly property string body: "M4.7 9h2l4-3.4a.9.9 0 0 1 1.5.7v11.4a.9.9 0 0 1-1.5.7L6.7 15h-2a1.9 1.9 0 0 1-1.9-1.9v-2.2A1.9 1.9 0 0 1 4.7 9z"

            Grid24 {
                Coat { PathSvg { path: body } }
                Line { PathSvg { path: body } }
            }
            Wave { path: "M15.4 9.5a3.6 3.6 0 0 1 0 5"; from: 0; to: 0; visible: root.slash < 1 }
            Wave { path: "M18 6.8a7.4 7.4 0 0 1 0 10.4"; from: 0.42; to: 0.58; visible: root.slash < 1 }
            Grid24 {
                opacity: root.slash
                Line { PathSvg { path: "M16 9.7l4.6 4.6M20.6 9.7L16 14.3" } }
            }
        }
    }

    Component {
        id: wifi

        Item {
            Grid24 { Solid { PathSvg { path: "M10.5 18.3a1.5 1.5 0 1 0 3 0a1.5 1.5 0 1 0-3 0z" } } }
            Wave { path: "M8.8 14.9a4.6 4.6 0 0 1 6.4 0"; from: 0; to: 0.2; rest: 0.28 }
            Wave { path: "M5.9 11.9a8.7 8.7 0 0 1 12.2 0"; from: 0.3; to: 0.45; rest: 0.28 }
            Wave { path: "M3 8.9a12.8 12.8 0 0 1 18 0"; from: 0.6; to: 0.75; rest: 0.28 }
        }
    }

    Component {
        id: battery

        Item {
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
                color: Qt.alpha(root.color, root.color.a * (root.charging ? Theme.iconCoat : 1))

                Behavior on width { NumberAnimation { duration: Theme.durationMedium; easing.type: Easing.OutCubic } }
            }
            Grid24 {
                visible: root.charging
                Solid { PathSvg { path: "M12.3 7.9L8 12.7h2.9l-.7 3.7 4.6-5.3h-3.1z" } }
            }
        }
    }

    Component {
        id: sun

        Item {
            width: root.size
            height: root.size

            Grid24 {
                Coat { PathSvg { path: "M8 12a4 4 0 1 0 8 0a4 4 0 1 0-8 0z" } }
                Line { PathSvg { path: "M8 12a4 4 0 1 0 8 0a4 4 0 1 0-8 0z" } }
            }
            Repeater {
                model: 8

                Item {
                    id: ray

                    required property int index
                    readonly property real reach: Math.round(4 * Math.max(0, Math.min(1, root.level * 1.3 - (ray.index % 2) * 0.3))) / 4

                    width: root.size
                    height: root.size
                    rotation: ray.index * 45

                    Rectangle {
                        x: (root.size - width) / 2
                        y: 5 * root.unit - height
                        width: root.stroke * root.unit
                        height: Math.max(width, (0.4 + 2.2 * ray.reach) * root.unit + width / 2)
                        radius: width / 2
                        color: root.color
                        antialiasing: true

                        Behavior on height { NumberAnimation { duration: Theme.durationMedium; easing.type: Easing.OutCubic } }
                    }
                }
            }
        }
    }

    Component {
        id: bell

        Grid24 {
            readonly property string body: "M6.3 10.2a5.7 5.7 0 0 1 11.4 0c0 3.200.8 4.6 1.7 5.6a.9.9 0 0 1-.7 1.5H5.3a.9.9 0 0 1-.7-1.5c.9-1 1.7-2.4 1.7-5.6z"

            Coat { PathSvg { path: body } }
            Line { PathSvg { path: body } }
            Line { PathSvg { path: "M10 20.3a2.3 2.3 0 0 0 4 0" } }
        }
    }

    Component {
        id: microphone

        Grid24 {
            readonly property string body: "M12 3a3.3 3.3 0 0 0-3.3 3.3v4.9a3.3 3.3 0 0 0 6.6 0V6.3A3.3 3.3 0 0 0 12 3z"

            Coat { PathSvg { path: body } }
            Line { PathSvg { path: body } }
            Line { PathSvg { path: "M5.6 11.2a6.4 6.4 0 0 0 12.8 0M12 17.6V21" } }
        }
    }

    // ── LOGO ────────────────────────────────────────────────────────────────

    Component {
        id: glyph

        Item {
            width: root.size
            height: root.size

            TextMetrics {
                id: ink

                font.family: Theme.fontMono
                font.pixelSize: 100
                text: root.name
            }

            Text {
                readonly property rect box: ink.tightBoundingRect
                readonly property real fit: root.size * 0.84 / Math.max(1, box.width, box.height)

                x: root.size / 2 - (box.x + box.width / 2) * fit
                y: root.size / 2 - (baselineOffset + (box.y + box.height / 2) * fit)
                textFormat: Text.PlainText
                text: root.name
                font.family: Theme.fontMono
                font.pixelSize: Math.max(1, Math.round(100 * fit))
                color: root.color
            }
        }
    }
}
